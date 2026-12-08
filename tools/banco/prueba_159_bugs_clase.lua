-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9 (equipo bugs): las misiones de tu clase (el arma del guerrero, la mascota del
-- cazador...). Las ofrecía el motor retirado: desde la 1.5.0 nadie las decía y casi ninguna viene en
-- la guía. Ahora, al subir de nivel, UN aviso con «Llévame», una vez.
PRUEBA_AREA("1.5.9 bugs: misiones de clase")
JUGADOR_TOXIC()
local nivel, clase, hechas, activas = 35, 1, {}, {}
local NOMBRE_CLASE = { [1] = "WARRIOR", [2] = "PALADIN", [3] = "HUNTER", [4] = "ROGUE", [5] = "PRIEST", [7] = "SHAMAN", [8] = "MAGE", [9] = "WARLOCK", [11] = "DRUID" }
UnitLevel = function() return nivel end
UnitClass = function() return NOMBRE_CLASE[clase], NOMBRE_CLASE[clase], clase end
C_QuestLog.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
C_QuestLog.IsOnQuest = function(q) return activas[q] == true end
C_QuestLog.GetTitleForQuestID = function(q) return q == 1718 and "El isleño" or ("Misión " .. q) end
FIEL_POSICION(0, -8833, 622) -- Ventormenta
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local K, V = N.Kit, N.Viaje
local Mb = NS_OF("Alfa_Builds")
N.Cliente.EnMision = function(q) return activas[q] == true end
local combate = false
InCombatLockdown = function() return combate end

local avisos = {}
K.PorLya = function() return false end
local de = K.Aviso
K.Aviso = function(o)
  if (tostring(o.titulo) .. tostring(o.texto)):find("isión de clase") then avisos[#avisos + 1] = o end
  return de(o)
end
local function dichas() return N.DatosPersonaje("builds") end
local function subir(lv, seg)
  avisos, nivel = {}, lv
  FIRE_EVENT("PLAYER_LEVEL_UP", lv)
  CUADROS_JUEGO(seg or 200, 4)
  return #avisos
end

PASO("al subir, un aviso con tu misión y «Llévame» pone la flecha", function()
  REVISA(subir(36) == 1, "al subir al 36 salieron " .. #avisos .. " avisos, no uno")
  local o = avisos[1]
  if not o then return end
  REVISA(o.titulo == "Misión de clase: El isleño", "dice «" .. tostring(o.titulo) .. "» y la que toca es la 1718")
  REVISA(type(o.texto) == "string" and o.texto:find("Ventormenta", 1, true), "no dice dónde: " .. tostring(o.texto))
  REVISA(o.accion and o.accion.texto == "Llévame", "no trae «Llévame»")
  if o.accion then o.accion.alClic() end
  CUADROS_JUEGO(1, 30)
  local t = V.DestinoActual()
  REVISA(type(t) == "table" and t.map == 1453, "«Llévame» no puso la flecha en Ventormenta")
end)

PASO("una sola vez: ni al siguiente nivel ni al volver a entrar; la del 50, sí", function()
  REVISA(subir(37) == 0, "la repitió en el 37")
  REVISA(subir(38) == 0, "la repitió en el 38")
  REVISA(subir(50) == 1, "la del nivel 50 no salió")
end)

PASO("si ya la llevas, si la apagaste o en plena pelea, no", function()
  dichas().misionClase = nil
  activas = { [1718] = true }
  REVISA(subir(36) == 0, "avisó de una que ya llevas")
  activas = {}
  hechas = { [1718] = true, [1719] = true }
  REVISA(subir(36) == 0, "avisó de una cadena que ya empezaste")
  hechas = {}
  N.PonerAjuste("behavior.offerClassQuests", false)
  REVISA(subir(36) == 0, "apagada, salió")
  N.PonerAjuste("behavior.offerClassQuests", true)
  combate = true
  REVISA(subir(36) == 0, "salió en plena pelea")
  combate = false
  CUADROS_JUEGO(60, 4)
  REVISA(#avisos == 1, "al acabar la pelea debía salir una y salieron " .. #avisos)
end)

-- Ninguna clase de ningún bando recibe una misión del enemigo.
PASO("a nadie lo manda con el otro bando", function()
  local AD = AlfaDatos
  local n, mal = 0, {}
  for _, b in ipairs({ { "Alliance", 1, { 1, 2, 4, 5, 8, 9 } }, { "Alliance", 8, { 1, 3, 4, 5, 11 } }, { "Alliance", 3, { 1, 2, 3, 4, 5 } },
    { "Horde", 2, { 1, 3, 4, 7, 9 } }, { "Horde", 5, { 1, 4, 5, 8, 9 } }, { "Horde", 6, { 1, 3, 7, 11 } }, { "Horde", 8, { 1, 3, 4, 5, 7, 8 } } }) do
    UnitFactionGroup = function() return b[1], b[1] end
    UnitRace = function() return "x", "x", b[2] end
    for _, c in ipairs(b[3]) do
      clase = c
      Mb.MisionClase.Olvidar()
      for _, lv in ipairs({ 5, 10, 12, 16, 20, 30, 40, 50, 60 }) do
        nivel = lv
        local x = Mb.MisionClase.Buscar(lv)
        if x then
          n = n + 1
          local i = AD.Info(x.lugar.ref)
          if i and i.lado and i.lado ~= b[1]:sub(1, 1) then mal[#mal + 1] = x.id end
        end
      end
    end
  end
  REVISA(n > 60, "solo hay " .. n .. " misiones de clase que ofrecer")
  REVISA(#mal == 0, "del otro bando: " .. table.concat(mal, ", "))
end)

PRUEBA_FIN()
