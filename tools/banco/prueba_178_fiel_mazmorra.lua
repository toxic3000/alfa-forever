-- Prueba de la 1.7.8 (guardianes, ficha 4): FIEL_MAZMORRA hace lo que promete.
--
-- Los 4 reportes del 14/12 salieron dentro de dos mazmorras de Forever (guerrero 37, solo). Hasta la
-- 1.7.7 el banco decía siempre IsInInstance() = false y cada escena fingía la mazmorra a su manera.
-- FIEL_MAZMORRA (tools/banco/fiel.lua) entra como el juego: sin mapa de instancia, con los nombres,
-- GUID, clases, papeles, tu velocidad y el texto de los globos en secreto aun fuera de pelea, y los
-- números de encuentro del juego. Esta escena revisa al ayudante (las de los módulos lo usan).
PRUEBA_AREA("1.7.8 mazmorra fiel")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local D = NS_OF("Alfa_Mazmorras").D

local vistos = {}
local oido = CreateFrame("Frame")
for _, ev in ipairs({ "ENCOUNTER_START", "ENCOUNTER_END", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do
  oido:RegisterEvent(ev)
end
oido:SetScript("OnEvent", function(_, ev, a, b, c, d, e) vistos[#vistos + 1] = { ev = ev, a = a, e = e } end)
local function visto(ev, a)
  for _, v in ipairs(vistos) do if v.ev == ev and (a == nil or v.a == a) then return v end end
  return nil
end

local m
PASO("entrar: como el juego, sin mapa de instancia", function()
  m = FIEL_MAZMORRA(3065)
  TIEMPO(1)
  local dentro, tipo = IsInInstance()
  REVISA(dentro == true and tipo == "party", "IsInInstance no dice que estás dentro")
  REVISA(select(8, GetInstanceInfo()) == 3065, "GetInstanceInfo no da el mapa de la mazmorra")
  REVISA(C_Map.GetBestMapForUnit("player") == nil, "dentro hay mapa de instancia (Forever no tiene)")
  REVISA(visto("PLAYER_ENTERING_WORLD"), "entrar no lanza PLAYER_ENTERING_WORLD")
  REVISA(D and D.MazmorraActual and D.MazmorraActual() == "the-hall-of-thanes",
    "Alfa no reconoce la mazmorra fiel: " .. tostring(D and D.MazmorraActual and D.MazmorraActual()))
end)

PASO("dentro, fuera de pelea: lo de los demás y tu velocidad, en secreto", function()
  REVISA(not InCombatLockdown(), "entrar te pone en pelea")
  REVISA(issecretvalue(UnitName("target")), "el nombre del blanco no llega en secreto")
  REVISA(issecretvalue(UnitGUID("target")), "el GUID del blanco no llega en secreto")
  REVISA(issecretvalue((UnitClass("target"))), "la clase del blanco no llega en secreto")
  REVISA(issecretvalue((GetUnitSpeed("player"))), "tu velocidad no llega en secreto")
  REVISA(not issecretvalue(UnitName("player")), "tu propio nombre llega en secreto")
  local g = C_TooltipInfo.GetUnit("target")
  REVISA(type(g) == "table" and not issecretvalue(g) and type(g.lines) == "table", "el globo llega entero en secreto (el juego da la tabla)")
  REVISA(g and g.lines[1] and issecretvalue(g.lines[1].leftText), "el texto del globo no llega en secreto")
  local b = C_TooltipInfo.GetBagItem(0, 1)
  REVISA(b and b.lines[1] and issecretvalue(b.lines[1].leftText), "el globo de un objeto de tus bolsas no llega en secreto")
end)

PASO("una pelea con jefe: los números de encuentro del juego", function()
  local j = m.Jefes[1]
  REVISA(j and type(j.encuentro) == "number", "la mazmorra fiel no trae jefes con su número de encuentro")
  m.Pelea(5, { jefe = 1 })
  REVISA(visto("PLAYER_REGEN_DISABLED") and visto("PLAYER_REGEN_ENABLED"), "la pelea no entra ni sale")
  REVISA(visto("ENCOUNTER_START", j and j.encuentro), "no llega ENCOUNTER_START con el número del jefe")
  local fin = visto("ENCOUNTER_END", j and j.encuentro)
  REVISA(fin and fin.e == 1, "no llega ENCOUNTER_END con éxito")
  REVISA(not InCombatLockdown(), "al terminar la pelea sigues en pelea")
end)

PASO("salir: todo como antes", function()
  FIEL_MAZMORRA_SALIR()
  REVISA(not IsInInstance(), "al salir sigues dentro")
  REVISA(not issecretvalue(UnitName("target")), "al salir el nombre del blanco sigue en secreto")
  REVISA(not issecretvalue((GetUnitSpeed("player"))), "al salir tu velocidad sigue en secreto")
  REVISA(rawget(_G, "C_TooltipInfo") == nil, "al salir quedan los globos que la escena no prendió")
end)

PASO("BANCO_MAZMORRA_FIEL: una escena vieja que finge estar dentro recibe los secretos sola", function()
  local antes, ii = FIEL_MAZMORRA_SIEMPRE, IsInInstance
  FIEL_MAZMORRA_SIEMPRE = true
  IsInInstance = function() return true, "party" end -- (así lo hacen las 87 escenas viejas)
  UnitName = function(u) if u == "target" then return "Lobo de la escena" end return "Lobato" end -- y cambian UnitName
  FIEL_MAZMORRA_ENVOLVER()
  REVISA(issecretvalue(UnitName("target")), "con BANCO_MAZMORRA_FIEL el nombre del blanco no llega en secreto")
  IsInInstance = ii
  REVISA(not issecretvalue(UnitName("target")), "fuera, con BANCO_MAZMORRA_FIEL, el nombre llega en secreto")
  FIEL_MAZMORRA_SIEMPRE = antes
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
