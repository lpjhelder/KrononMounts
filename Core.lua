-- KrononMounts — Core: i18n, tabela de expansão (mountID -> expansão) e acessores
-- de raridade. Este addon NÃO cria janela: ele "turbina" a aba de Montarias NATIVA
-- (ver Journal.lua). Dados de raridade vêm de Rarity.lua (snapshot do Data for Azeroth).
--
-- Expansão NÃO vem da API do jogo. Os mountIDs são atribuídos em ORDEM CRONOLÓGICA,
-- então mapeamos por FAIXA de ID por expansão (+ exceções pra re-lançamentos/promoções
-- fora-de-faixa). Conteúdo novo cai sozinho na faixa aberta da expansão atual.

local ADDON, KM = ...

KM.version = "0.2.0"

-- ===========================================================================
-- i18n (PT/EN/ES). Nomes de expansão ficam nos títulos oficiais (nomes próprios)
-- pra evitar tradução errada; só a UI (rótulos/tooltip) é localizada.
-- ===========================================================================
local EXP_NAMES = {
  [0]  = "Classic",
  [1]  = "The Burning Crusade",
  [2]  = "Wrath of the Lich King",
  [3]  = "Cataclysm",
  [4]  = "Mists of Pandaria",
  [5]  = "Warlords of Draenor",
  [6]  = "Legion",
  [7]  = "Battle for Azeroth",
  [8]  = "Shadowlands",
  [9]  = "Dragonflight",
  [10] = "The War Within",
  [11] = "Midnight",
}
KM.EXP_NAMES = EXP_NAMES
KM.EXP_MIN, KM.EXP_MAX = 0, 11

local EN = {
  DD_ALL         = "All expansions",
  DD_LABEL       = "Expansion",
  DD_UNKNOWN     = "Unknown",
  RARITY_TT      = "%s%% of Data for Azeroth collectors have this mount",
  RARITY_NONE    = "Rarity: no data",
  SLASH_INFO     = "enhances the native Mount Journal — expansion filter + rarity %% per mount.",
  SORT_LABEL     = "Sort",
  SORT_DEFAULT   = "Default",
  SORT_RARITY    = "By rarity",
  SORT_EXPANSION = "By expansion",
}
local PT = {
  DD_ALL         = "Todas as expansões",
  DD_LABEL       = "Expansão",
  DD_UNKNOWN     = "Desconhecida",
  RARITY_TT      = "%s%% dos colecionadores do Data for Azeroth têm esta montaria",
  RARITY_NONE    = "Raridade: sem dado",
  SLASH_INFO     = "turbina a aba de Montarias nativa — filtro por expansão + %% de raridade por montaria.",
  SORT_LABEL     = "Ordenar",
  SORT_DEFAULT   = "Padrão",
  SORT_RARITY    = "Por raridade",
  SORT_EXPANSION = "Por expansão",
}
local ES = {
  DD_ALL         = "Todas las expansiones",
  DD_LABEL       = "Expansión",
  DD_UNKNOWN     = "Desconocida",
  RARITY_TT      = "%s%% de los coleccionistas de Data for Azeroth tienen esta montura",
  RARITY_NONE    = "Rareza: sin datos",
  SLASH_INFO     = "mejora la pestaña de Monturas nativa — filtro por expansión + %% de rareza por montura.",
  SORT_LABEL     = "Ordenar",
  SORT_DEFAULT   = "Predeterminado",
  SORT_RARITY    = "Por rareza",
  SORT_EXPANSION = "Por expansión",
}
local loc = GetLocale()
local L = EN
if loc == "ptBR" or loc == "ptPT" then L = PT
elseif loc == "esES" or loc == "esMX" then L = ES end
KM.L = L

-- Nome localizado da expansão (título oficial + fallback "Desconhecida").
function KM.ExpansionName(exp)
  if exp == nil then return L.DD_UNKNOWN end
  return EXP_NAMES[exp] or L.DD_UNKNOWN
end

-- ===========================================================================
-- Faixas de mountID por expansão (0..11) — limites data-minerados (fatos). Os
-- mountIDs são atribuídos em ordem cronológica, então a faixa ABERTA da Midnight
-- (2733+) captura conteúdo novo sozinha. As EXCEÇÕES abaixo cobrem re-lançamentos
-- e promoções fora da faixa natural. (Gap 992 entre Legion/BfA não é montaria.)
-- ===========================================================================
KM.EXP_RANGES = {
  [0]  = { 0,    122 },
  [1]  = { 123,  226 },
  [2]  = { 227,  382 },
  [3]  = { 383,  447 },
  [4]  = { 448,  571 },
  [5]  = { 572,  772 },
  [6]  = { 773,  991 },
  [7]  = { 993,  1329 },
  [8]  = { 1330, 1576 },
  [9]  = { 1577, 2115 },
  [10] = { 2116, 2732 },
  [11] = { 2733, 99999999 },
}

-- Exceções: mountID -> expansão (fora da faixa cronológica da própria expansão).
-- Prioridade sobre EXP_RANGES. O 1679 aparece em WotLK Classic e Shadowlands — no
-- retail vale Shadowlands (8). Validar/ajustar in-game conforme o dono notar.
KM.EXP_EXCEPTIONS = {
  -- TBC (1)
  [241]=1, [243]=1,
  -- WotLK (2)
  [211]=2, [212]=2, [221]=2,
  -- Cataclysm (3)
  [358]=3, [373]=3, [1812]=3,
  -- MoP (4)
  [2476]=4, [2477]=4, [2582]=4,
  -- WoD (5)
  [454]=5, [552]=5, [778]=5, [781]=5,
  -- Legion (6)
  [476]=6, [633]=6, [656]=6, [663]=6, [763]=6, [1006]=6, [1007]=6, [1008]=6, [1009]=6, [1011]=6,
  -- BfA (7)
  [926]=7, [928]=7, [933]=7, [956]=7, [958]=7, [963]=7, [1346]=7,
  -- Shadowlands (8)
  [803]=8, [1289]=8, [1298]=8, [1299]=8, [1302]=8, [1303]=8, [1304]=8, [1305]=8, [1306]=8, [1307]=8,
  [1309]=8, [1310]=8, [1580]=8, [1581]=8, [1584]=8, [1585]=8, [1587]=8, [1597]=8, [1599]=8, [1600]=8,
  [1602]=8, [1679]=8,
  -- Dragonflight (9)
  [1469]=9, [1478]=9, [1545]=9, [1546]=9, [1553]=9, [1556]=9, [1563]=9, [2118]=9, [2140]=9, [2142]=9,
  [2143]=9, [2152]=9, [2189]=9,
  -- War Within (10)
  [1550]=10, [1792]=10, [2795]=10, [2796]=10, [2797]=10, [2798]=10, [2802]=10, [2803]=10, [2804]=10,
  [2807]=10, [2808]=10, [2815]=10, [2823]=10, [2825]=10,
  -- Midnight (11)
  [16]=11, [1946]=11, [2161]=11, [2220]=11, [2492]=11, [2595]=11, [2607]=11, [2608]=11, [2614]=11,
  [2615]=11, [2693]=11, [2694]=11, [2708]=11, [2710]=11, [2713]=11,
}

-- Expansão de origem de uma montaria (índice 0..11), ou nil se não mapeável.
function KM.ExpansionForMount(mountID)
  if type(mountID) ~= "number" then return nil end
  local exc = KM.EXP_EXCEPTIONS[mountID]
  if exc ~= nil then return exc end
  for exp = KM.EXP_MAX, KM.EXP_MIN, -1 do -- do mais novo pro mais velho
    local r = KM.EXP_RANGES[exp]
    if r and mountID >= r[1] and mountID <= r[2] then return exp end
  end
  return nil
end

-- ===========================================================================
-- Raridade (dados em Rarity.lua -> KM.RarityData = { [mountID] = pct 0..100 }).
-- É "% entre colecionadores do Data for Azeroth", NÃO a base total do WoW.
-- ===========================================================================
function KM.Rarity(mountID)
  if type(mountID) ~= "number" then return nil end
  local d = KM.RarityData
  if type(d) ~= "table" then return nil end
  return d[mountID]
end

-- Cor por faixa de raridade (menor % = mais raro). Retorna r,g,b.
function KM.RarityColor(pct)
  if type(pct) ~= "number" then return 0.7, 0.72, 0.75 end
  if pct < 2   then return 1.00, 0.50, 0.00 end   -- ultra-raro (laranja forte)
  if pct < 10  then return 1.00, 0.82, 0.00 end   -- raro (dourado)
  if pct < 30  then return 0.20, 0.60, 1.00 end   -- incomum (azul)
  return 0.72, 0.74, 0.78                          -- comum (cinza)
end

-- Fração formatada SEM o "%": ">=10" vira inteiro ("64"), 0.1..10 uma casa ("3.2"),
-- e < 0.1% vira "<0.1" (preserva o sinal de ultra-raro em vez de virar "0.0").
local function pctStr(p)
  if p >= 10 then return tostring(math.floor(p + 0.5)) end
  if p >= 0.1 then return string.format("%.1f", p) end
  return "<0.1"
end

-- Texto curto da raridade ("64%", "3.2%", "<0.1%") ou nil.
function KM.RarityText(mountID)
  local p = KM.Rarity(mountID)
  if not p then return nil end
  return pctStr(p) .. "%"
end

-- Só o número (sem "%"), pro tooltip com L.RARITY_TT. nil se sem dado.
function KM.RarityPctStr(mountID)
  local p = KM.Rarity(mountID)
  if not p then return nil end
  return pctStr(p)
end

-- ===========================================================================
-- SavedVariables + slash
-- ===========================================================================
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, _, name)
  if name == ADDON then
    KrononMountsDB = KrononMountsDB or {}
    KM.db = KrononMountsDB
    -- valida expansão: rejeita não-número E número fora de 0..11 (EXP_NAMES cobre a faixa)
    if KM.db.expansion ~= nil and not EXP_NAMES[KM.db.expansion] then KM.db.expansion = nil end
    if KM.db.sort ~= "rarity" and KM.db.sort ~= "expansion" then KM.db.sort = "default" end
    -- Se o Journal já foi hookado ANTES do db existir (ex.: Blizzard_Collections
    -- pré-carregado no momento em que o KrononMounts carrega), re-aplica agora o
    -- filtro/ordenação salvos — senão ficariam silenciosamente ignorados na sessão.
    if KM._journalHooked then
      if KM.SelectExpansion then KM.SelectExpansion(KM.db.expansion) end
      if KM.SelectSort then KM.SelectSort(KM.db.sort) end
    end
    ev:UnregisterEvent("ADDON_LOADED")
  end
end)

SLASH_KRONONMOUNTS1 = "/kmounts"
SLASH_KRONONMOUNTS2 = "/km"
SlashCmdList["KRONONMOUNTS"] = function()
  print("|cffd9ad5aKrononMounts|r " .. L.SLASH_INFO)
end
