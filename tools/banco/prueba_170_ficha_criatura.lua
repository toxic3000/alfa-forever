-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0 (mazmorras, M7): «Mi blanco», la página de una criatura con todo lo que suelta.
--
--   Lo que pidió el jugador: «muéstrame un cerdo y dime: este cerdo puede soltar estos ítems con
--   porcentajes y todas las posibilidades». Antes la ficha decía lo que salía al revés de «quién suelta
--   cada objeto» (15 por objeto, y solo los jefes completos). Ahora: todo su botín con %, cuántos, valor,
--   lo que viste tú, lo que deja al matarla, su piel, dónde hay más y «Guíame». Se abre con el botón
--   «Mi blanco», su tecla o /alfa botin. En combate espera; un GUID secreto no se lee.
PRUEBA_AREA("1.7.0 ficha de la criatura")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local V = E.V
local AD = rawget(_G, "AlfaDatos")

local CI = C_Item
CI.GetItemNameByID = function(id) return "Pieza " .. tostring(id) end
CI.IsItemDataCachedByID = function() return true end
local C0 = rawget(_G, "AlfaComercio")
rawset(_G, "AlfaComercio", setmetatable({ Valor = function(id) return { neto = 25, conocido = true } end }, { __index = C0 }))

local blanco, secreta, nombreU = nil, false, "Jabalí colmillo de piedra"
local GUID0, UN0, COMB0 = UnitGUID, UnitName, InCombatLockdown
UnitGUID = function(u)
  if u == "target" then
    if not blanco then return nil end
    local g = "Creature-0-1-0-0-" .. blanco .. "-0000000001"
    return secreta and SECRETO(g) or g
  end
  if u == "mouseover" then return nil end
  return GUID0(u)
end
UnitName = function(u) if u == "target" and blanco then return secreta and SECRETO(nombreU) or nombreU end return UN0(u) end
local function sec(f, clave) for _, s in ipairs(f and f.secciones or {}) do if s.clave == clave then return s end end end
local function comando(resto)
  local fn = SlashCmdList and (SlashCmdList.ALFA or SlashCmdList["ALFA"])
  if fn then return fn(resto) end
end

---------------------------------------------------------------------------
PASO("hay tecla, comando y botón", function()
  REVISA(type(rawget(_G, "BINDING_NAME_ALFA_BOTIN_BLANCO")) == "string", "no hay tecla para «Mi blanco»")
  REVISA(type(AlfaEnciclopedia.MiBlanco) == "function", "no existe AlfaEnciclopedia.MiBlanco")
end)
if type(AlfaEnciclopedia.MiBlanco) ~= "function" then PRUEBA_FIN() return end

PASO("sin blanco o con un GUID secreto: nada y sin error", function()
  blanco = nil
  local ok, r = pcall(AlfaEnciclopedia.MiBlanco)
  REVISA(ok and r == nil and not V.Visible(), "sin blanco abrió algo o tronó: " .. tostring(r))
  blanco, secreta = 113, true
  ok, r = pcall(AlfaEnciclopedia.MiBlanco)
  REVISA(ok and r == nil and not V.Visible(), "con un GUID secreto abrió algo o tronó: " .. tostring(r))
  secreta = false
end)

PASO("en combate espera y abre al salir", function()
  InCombatLockdown = function() return true end
  REVISA(AlfaEnciclopedia.MiBlanco() == "combate" and not V.Visible(), "en combate abrió la ficha")
  REVISA(not C_AddOns.IsAddOnLoaded("Alfa_Datos_Botin"), "en combate cargó el botín")
  InCombatLockdown = COMB0
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(3)
  REVISA(V.Visible(), "al salir de la pelea no abrió la ficha")
end)

PASO("la ficha del jabalí: todo su botín con %, lo que deja y dónde hay más", function()
  TIEMPO(5)
  local f = V.est.ficha
  REVISA(f and f.id == 113 and (f.kind == "npc"), "no abrió la ficha del blanco: " .. tostring(f and f.id))
  local todo = AD.SueltaDe(113)
  local s = sec(f, "suelta")
  REVISA(s and todo and #s.filas == #todo.objetos, "la ficha no trae todo el botín: " .. tostring(s and #s.filas) .. " de " .. tostring(todo and #todo.objetos))
  if s then
    local conPct = 0
    for _, fl in ipairs(s.filas) do if type(fl.valor) == "string" and fl.valor:find("%%") then conPct = conPct + 1 end end
    REVISA(conPct == #s.filas, "hay objetos sin su %: " .. (#s.filas - conPct))
    REVISA(s.filas[1].texto:find("vale ", 1, true), "no dice lo que vale: " .. tostring(s.filas[1].texto))
  end
  REVISA(f.datos and f.datos.titulo == "Al matarla", "no dice lo que deja al matarla")
  if todo and #(todo.desuello or {}) > 0 then REVISA(sec(f, "desuello"), "no dice su piel") end
  REVISA(sec(f, "lugares"), "no dice dónde hay más")
  REVISA(f.acciones.guiar, "no ofrece «Guíame»")
  -- El botón y la misma tecla otra vez: la cierra.
  REVISA(V.ui.blanco ~= nil, "no hay botón «Mi blanco» en la ventana")
  REVISA(AlfaEnciclopedia.MiBlanco() == "cerrada" and not V.Visible(), "otra vez no la cierra")
end)

PASO("KPI: criaturas con ficha completa", function()
  local jefes = AD.Cuantos("botin")
  local todas = AD.Cuantos("suelta")
  print(string.format("KPI M7: criaturas con su botín completo en la ficha: %d, antes %d", todas, jefes))
  REVISA(todas > 4000 and jefes < 400, "la ficha completa no llega a todas: " .. todas)
end)

PASO("/alfa botin <nombre> la busca; una de Forever sin datos enseña lo que viste tú", function()
  comando("botin jabalí")
  TIEMPO(3)
  REVISA(V.Visible() and V.est.tipo == "pnj", "/alfa botin <nombre> no buscó entre las criaturas: " .. tostring(V.est.tipo))
  V.Cerrar()
  local d = N.Aprende.Datos()
  d.b = d.b or {}
  d.b[250123] = { k = 12, [818] = 6 }
  blanco, nombreU = 250123, "Cría de Zephras"
  AlfaEnciclopedia.MiBlanco()
  TIEMPO(3)
  local f = V.est.ficha
  local s = sec(f, "suelta")
  REVISA(f and f.id == 250123 and s and s.filas[1].ir.id == 818, "una de Forever no enseña lo que viste tú: " .. tostring(f and f.nota))
  REVISA(f and f.titulo == "Cría de Zephras", "no le puso su nombre: " .. tostring(f and f.titulo))
  REVISA(s and s.filas[1].texto:find("visto por ti: 6 de 12", 1, true), "no dice cuántas veces lo viste: " .. tostring(s and s.filas[1].texto))
  d.b[250123] = nil
end)

PASO("la foto: la ficha de un jabalí", function()
  blanco, nombreU = 113, "Jabalí colmillo de piedra"
  AlfaEnciclopedia.MiBlanco()
  TIEMPO(5)
  SNAPSHOTS = SNAPSHOTS or {}
  local v = rawget(_G, "AlfaEnciclopediaVentana")
  local entries, l, b, w, h = DUMP(v)
  SNAPSHOTS["170-ficha-criatura"] = { entries = entries, l = l, b = b, w = w, h = h }
  V.Cerrar()
end)

PASO("el ratón sigue siendo del jugador", function()
  UnitGUID, UnitName = GUID0, UN0
  rawset(_G, "AlfaComercio", C0)
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
