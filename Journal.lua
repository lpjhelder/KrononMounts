-- KrononMounts — Journal: engancha na aba de Montarias NATIVA (Blizzard_Collections).
-- (1) DECORA cada linha com o % de raridade  (2) DROPDOWN que filtra por expansão.
--
-- Caminho de MENOR taint (validado por pesquisa do código nativo + MountJournalEnhanced):
--   * hooksecurefunc("MountJournal_InitMountButton", ...)  -> decorar cada botão
--   * hooksecurefunc("MountJournal_UpdateMountList", ...)   -> reaplicar o filtro
--   * NÃO tocamos em invocar/SecureActionButton (protegido).
-- Sistema de lista = ScrollBox + DataProvider (11.x/12.x). Para filtrar, reconstruímos
-- um DataProvider a partir de C_MountJournal.GetDisplayedMountID (que já respeita os
-- filtros/busca nativos), mantendo só a expansão escolhida.
--
-- ⚠️ AJUSTE IN-GAME: a POSIÇÃO do texto de raridade e do dropdown, e a API exata do
-- dropdown (template do cliente), podem precisar de calibração — marcado abaixo.

local ADDON, KM = ...
local L = KM.L

local selectedExp = nil        -- nil = todas as expansões
local selectedSort = "default" -- "default" | "rarity" | "expansion"
local applying = false         -- guarda anti-reentrância

-- Resolve o mountID de um elementData — cobre as 2 formas do retail: {mountID=...}
-- ou {index=...} (derivando via GetDisplayedMountID). Blindagem A1.
local function ResolveMountID(ed)
  if not ed then return nil end
  if ed.mountID then return ed.mountID end
  if ed.index and C_MountJournal and C_MountJournal.GetDisplayedMountID then
    return C_MountJournal.GetDisplayedMountID(ed.index)
  end
  return nil
end

-- ---------------------------------------------------------------------------
-- Reconstrói o DataProvider aplicando FILTRO (expansão) + ORDENAÇÃO. Parte da
-- lista NATIVA já filtrada/buscada (GetDisplayedMountID). Se filtro E ordenação
-- estão em "tudo/padrão", NÃO mexe (deixa o provider nativo). Corpo em pcall pra
-- `applying` nunca travar em true (A2).
-- ---------------------------------------------------------------------------
local RARITY_NONE = 1e9  -- sem dado de raridade vai pro fim da ordenação

local function RebuildList()
  if applying then return end
  if selectedExp == nil and selectedSort == "default" then return end -- nada a fazer
  local mj = _G.MountJournal
  if not (mj and mj.ScrollBox and C_MountJournal and CreateDataProvider) then return end
  applying = true
  pcall(function()
    local items = {}
    local n = (C_MountJournal.GetNumDisplayedMounts and C_MountJournal.GetNumDisplayedMounts()) or 0
    for i = 1, n do
      local mountID = C_MountJournal.GetDisplayedMountID(i)
      if mountID then
        local exp = KM.ExpansionForMount(mountID)
        if selectedExp == nil or exp == selectedExp then
          -- exp desconhecida vira sentinela ALTO -> na ordenação "Por expansão" cai no FIM
          items[#items + 1] = { index = i, mountID = mountID, exp = exp or 999, rarity = KM.Rarity(mountID) }
        end
      end
    end

    if selectedSort == "rarity" then
      -- menor % = mais raro primeiro; sem-dado por último; empate mantém ordem nativa
      table.sort(items, function(a, b)
        local ra = a.rarity or RARITY_NONE
        local rb = b.rarity or RARITY_NONE
        if ra ~= rb then return ra < rb end
        return a.index < b.index
      end)
    elseif selectedSort == "expansion" then
      -- agrupa por expansão (Classic -> Midnight); dentro dela, mais raro primeiro
      table.sort(items, function(a, b)
        if a.exp ~= b.exp then return a.exp < b.exp end
        local ra = a.rarity or RARITY_NONE
        local rb = b.rarity or RARITY_NONE
        if ra ~= rb then return ra < rb end
        return a.index < b.index
      end)
    end

    local dp = CreateDataProvider()
    for _, it in ipairs(items) do
      dp:Insert({ index = it.index, mountID = it.mountID })
    end
    local retain = ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition
    mj.ScrollBox:SetDataProvider(dp, retain)
  end)
  applying = false
end
KM.RebuildList = RebuildList

-- ---------------------------------------------------------------------------
-- Decoração: % de raridade num FontString à direita do botão (pool-safe: cria 1x,
-- atualiza sempre). ⚠️ POSIÇÃO pode colidir com ícones nativos — calibrar in-game.
-- ---------------------------------------------------------------------------
local function DecorateButton(button, elementData)
  if not button then return end
  if not button.kmRarity then
    local fs = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetJustifyH("RIGHT"); fs:SetWordWrap(false)
    fs:SetPoint("RIGHT", button, "RIGHT", -6, 0)
    button.kmRarity = fs
  end
  local mountID = ResolveMountID(elementData)
  local txt = mountID and KM.RarityText(mountID)
  if txt then
    button.kmRarity:SetText(txt)
    button.kmRarity:SetTextColor(KM.RarityColor(KM.Rarity(mountID)))
    button.kmRarity:Show()
    -- tooltip de raridade ao passar o mouse (sem sobrescrever o OnEnter nativo)
    if not button.kmHooked then
      button.kmHooked = true
      button:HookScript("OnEnter", function(self)
        local ed = self.GetElementData and self:GetElementData()
        local id = ResolveMountID(ed)
        local s = id and KM.RarityPctStr(id)
        if s and GameTooltip:IsShown() then
          GameTooltip:AddLine(string.format(L.RARITY_TT, s), 0.8, 0.8, 0.8)
          GameTooltip:Show()
        end
      end)
    end
  else
    button.kmRarity:Hide()
  end
end

-- ---------------------------------------------------------------------------
-- Pede ao nativo pra reconstruir a lista -> nosso hook aplica filtro+ordenação.
-- ---------------------------------------------------------------------------
local function Repaint()
  if _G.MountJournal_UpdateMountList then
    pcall(_G.MountJournal_UpdateMountList)
  else
    pcall(RebuildList)
  end
end

local function SelectExpansion(exp)
  selectedExp = exp
  if KM.db then KM.db.expansion = exp end
  Repaint()
end
KM.SelectExpansion = SelectExpansion

local function SelectSort(mode)
  if mode ~= "rarity" and mode ~= "expansion" then mode = "default" end
  selectedSort = mode
  if KM.db then KM.db.sort = mode end
  Repaint()
end
KM.SelectSort = SelectSort

-- ---------------------------------------------------------------------------
-- Dropdown ÚNICO do Kronon: seção "Expansão" (filtro, radio) + seção "Ordenar"
-- (radio: Padrão/Raridade/Expansão). Uma UI só = menos sobreposição com o nativo.
--
-- ⚠️ CALIBRAR IN-GAME: a POSIÇÃO abaixo (SetPoint) pode sobrepor o retrato/nome da
-- montaria. Ajuste os offsets (x, y) na linha marcada. Tudo em pcall pra nunca
-- quebrar o resto do addon.
-- ---------------------------------------------------------------------------
local function BuildDropdown(mj)
  if mj.kmExpDropdown then return end
  local ok, dd = pcall(CreateFrame, "DropdownButton", "KrononMountsExpDropdown", mj, "WowStyle1DropdownTemplate")
  if not ok or not dd then return end
  dd:SetPoint("TOPLEFT", mj, "TOPLEFT", 110, -32) -- ⚠️ CALIBRAR (x pra direita do retrato)
  pcall(dd.SetWidth, dd, 190)

  local function setText(t) pcall(function() dd:SetDefaultText(t) end); pcall(function() dd:SetText(t) end) end
  local function currentExpText() return selectedExp == nil and L.DD_ALL or KM.ExpansionName(selectedExp) end
  setText(currentExpText())

  -- helper: radio que mantém o menu aberto após clicar (pra escolher filtro E ordem)
  local function radio(root, text, isSel, onSel)
    root:CreateRadio(text, isSel, function()
      onSel()
      return MenuResponse and MenuResponse.Refresh or nil
    end)
  end

  pcall(function()
    dd:SetupMenu(function(_, root)
      -- ----- Expansão (filtro) -----
      root:CreateTitle(L.DD_LABEL)
      radio(root, L.DD_ALL, function() return selectedExp == nil end,
            function() SelectExpansion(nil); setText(currentExpText()) end)
      for exp = KM.EXP_MAX, KM.EXP_MIN, -1 do
        local e = exp
        local nm = KM.ExpansionName(e)
        radio(root, nm, function() return selectedExp == e end,
              function() SelectExpansion(e); setText(nm) end)
      end

      -- ----- Ordenar -----
      root:CreateDivider()
      root:CreateTitle(L.SORT_LABEL)
      radio(root, L.SORT_DEFAULT,   function() return selectedSort == "default" end,   function() SelectSort("default") end)
      radio(root, L.SORT_RARITY,    function() return selectedSort == "rarity" end,    function() SelectSort("rarity") end)
      radio(root, L.SORT_EXPANSION, function() return selectedSort == "expansion" end, function() SelectSort("expansion") end)
    end)
  end)
  mj.kmExpDropdown = dd
end

-- ---------------------------------------------------------------------------
-- Setup ao carregar o Blizzard_Collections (MountJournal + globais já existem).
-- ---------------------------------------------------------------------------
local function SetupJournal()
  if KM._journalHooked then return end
  local mj = _G.MountJournal
  if not mj then return end
  KM._journalHooked = true

  if _G.MountJournal_InitMountButton then
    hooksecurefunc("MountJournal_InitMountButton", DecorateButton)
  end
  if _G.MountJournal_UpdateMountList then
    hooksecurefunc("MountJournal_UpdateMountList", function()
      RebuildList() -- só reconstrói se houver filtro/ordem ativos
    end)
  end

  -- restaura filtro + ordenação salvos ANTES de montar o dropdown
  if KM.db and type(KM.db.expansion) == "number" then selectedExp = KM.db.expansion end
  if KM.db and type(KM.db.sort) == "string" then selectedSort = KM.db.sort end

  pcall(BuildDropdown, mj)

  -- reaplica já agora (caso o Journal esteja aberto num /reload)
  if selectedExp ~= nil or selectedSort ~= "default" then pcall(RebuildList) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, _, name)
  if name == "Blizzard_Collections" then
    SetupJournal()
    ev:UnregisterEvent("ADDON_LOADED")
  end
end)
if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Blizzard_Collections") then
  SetupJournal()
end
