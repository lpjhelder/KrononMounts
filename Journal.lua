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

local selectedExp = nil   -- nil = todas as expansões
local applying = false    -- guarda anti-reentrância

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
-- Filtro de expansão: reconstrói o DataProvider só com a expansão escolhida.
-- Corpo INTEIRO em pcall pra `applying` nunca travar em true (A2).
-- ---------------------------------------------------------------------------
local function ApplyExpansionFilter()
  if applying or selectedExp == nil then return end
  local mj = _G.MountJournal
  if not (mj and mj.ScrollBox and C_MountJournal and CreateDataProvider) then return end
  applying = true
  pcall(function()
    local dp = CreateDataProvider()
    local n = (C_MountJournal.GetNumDisplayedMounts and C_MountJournal.GetNumDisplayedMounts()) or 0
    for i = 1, n do
      local mountID = C_MountJournal.GetDisplayedMountID(i)
      if mountID and KM.ExpansionForMount(mountID) == selectedExp then
        dp:Insert({ index = i, mountID = mountID })
      end
    end
    local retain = ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition
    mj.ScrollBox:SetDataProvider(dp, retain)
  end)
  applying = false
end
KM.ApplyExpansionFilter = ApplyExpansionFilter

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
-- Seleciona expansão (nil = todas) e repinta.
-- ---------------------------------------------------------------------------
local function SelectExpansion(exp)
  selectedExp = exp
  if KM.db then KM.db.expansion = exp end
  if _G.MountJournal_UpdateMountList then
    pcall(_G.MountJournal_UpdateMountList) -- nativo reconstrói -> nosso hook refiltra
  end
end
KM.SelectExpansion = SelectExpansion

-- ---------------------------------------------------------------------------
-- Dropdown de expansão. ⚠️ API/posição do dropdown podem precisar de ajuste no
-- cliente atual — tudo em pcall pra nunca quebrar o resto do addon.
-- ---------------------------------------------------------------------------
local function BuildDropdown(mj)
  if mj.kmExpDropdown then return end
  local ok, dd = pcall(CreateFrame, "DropdownButton", "KrononMountsExpDropdown", mj, "WowStyle1DropdownTemplate")
  if not ok or not dd then return end
  dd:SetPoint("TOPLEFT", mj, "TOPLEFT", 6, -30) -- ⚠️ calibrar
  pcall(dd.SetWidth, dd, 170)
  local function setText(t) pcall(function() dd:SetDefaultText(t) end); pcall(function() dd:SetText(t) end) end
  setText(L.DD_ALL)
  pcall(function()
    dd:SetupMenu(function(_, root)
      root:CreateButton(L.DD_ALL, function() SelectExpansion(nil); setText(L.DD_ALL) end)
      for exp = KM.EXP_MAX, KM.EXP_MIN, -1 do
        local nm = KM.ExpansionName(exp)
        root:CreateButton(nm, function() SelectExpansion(exp); setText(nm) end)
      end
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
      if selectedExp ~= nil then ApplyExpansionFilter() end
    end)
  end

  -- restaura a expansão salva ANTES de montar o dropdown
  if KM.db and type(KM.db.expansion) == "number" then selectedExp = KM.db.expansion end

  pcall(BuildDropdown, mj)

  -- reaplica o filtro salvo já agora (caso o Journal esteja aberto num /reload)
  if selectedExp ~= nil then pcall(ApplyExpansionFilter) end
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
