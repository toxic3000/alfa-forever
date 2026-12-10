-- Prueba de la 1.7.0 (frente G: G7, territorio T4): la sonda de /alfa confirmar que mira si el buscador
-- de grupos de Forever lista grupos por misión. Solo lee: si Alfa llamara a algo restringido de
-- C_LFGList (Search, CreateListing...) el juego lo bloquearía. Sin C_LFGList, lo dice y no truena.
PRUEBA_AREA("1.7.0 buscador de grupos del juego")
PRUEBA_ENTRAR()
dofile("tools/banco/manada170.lua")
local N = AlfaNucleo
local T = M170
local Gj = T.MN.GruposJuego
if not REVISA(Gj, "falta GruposJuego.lua") then PRUEBA_FIN() return end
T.Diario()
local function junto() return table.concat(Gj.Texto(), " / ") end
local restringidas = {}
local function LFG(o)
  local C = {
    IsPremadeGroupFinderEnabled = function() return o.activo end,
    CanCreateQuestGroup = function(q) return q == 101 end,
    GetSearchResults = function() return o.ids and #o.ids or 0, o.ids or {} end,
    GetSearchResultInfo = function(id) return o.info and o.info[id] or nil end,
  }
  for _, f in ipairs({ "Search", "CreateListing", "ApplyToGroup", "ClearSearchResults", "RemoveListing", "UpdateListing" }) do
    C[f] = function() restringidas[#restringidas + 1] = f NOTE("ADDON_ACTION_BLOCKED", "Alfa llamó a C_LFGList." .. f) end
  end
  return C
end

PASO("sin C_LFGList: lo dice y no truena", function()
  local d = N.Datos(T.MN.ID)
  d.gruposJuego = nil
  local antes = rawget(_G, "C_LFGList")
  rawset(_G, "C_LFGList", nil)
  REVISA(junto():find("no está en Forever", 1, true), "no dice que falta: " .. junto())
  Gj.AlResultados()
  rawset(_G, "C_LFGList", antes)
end)

PASO("con buscador: cuenta tus búsquedas y los grupos que dicen su misión", function()
  CON(_G, { C_LFGList = LFG({ activo = true, ids = { 11, 12, 13 }, info = { [11] = { questID = 101 }, [12] = { name = "x" }, [13] = { questID = 0 } } }) }, function()
    REVISA(junto():find("está prendido", 1, true) and junto():find("Aún no buscas", 1, true), "antes de buscar dice: " .. junto())
    REVISA(not Gj.Confirmado(), "dio por confirmado sin ver un grupo")
    Gj.AlResultados()
    REVISA(Gj.Confirmado() and junto():find("la última trajo 3 grupos; 1 grupos decían su misión", 1, true), "contó mal: " .. junto())
    REVISA(junto():find("1 de 3 misiones", 1, true), "no dice para cuántas de tus misiones deja: " .. junto())
  end)
end)

PASO("en combate no lee nada y nunca llama a lo restringido", function()
  local pedidos = 0
  local C = LFG({ activo = true })
  C.GetSearchResults = function() pedidos = pedidos + 1 return 0, {} end
  CON(_G, { C_LFGList = C, InCombatLockdown = function() return true end }, function() Gj.AlResultados() end)
  REVISA(pedidos == 0, "leyó los resultados en combate")
  REVISA(#restringidas == 0, "llamó a lo restringido: " .. table.concat(restringidas, ", "))
end)

PASO("está en /alfa confirmar", function()
  local hay
  for _, p in ipairs(N.PuntosConfirmar and N.PuntosConfirmar() or {}) do if p.id == "gruposJuego" or tostring(p.titulo):find("buscador de grupos de Forever", 1, true) then hay = p end end
  REVISA(hay and type(hay.abrir) == "function", "no sale en /alfa confirmar")
end)
PRUEBA_FIN()
