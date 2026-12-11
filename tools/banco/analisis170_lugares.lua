-- banco: BANCO_FIEL=1
-- Analisis de la 1.7.0 (no es una prueba): cuanto se ahorra eligiendo el sitio de cada objetivo por lo que queda de
-- paso (Cerrar.lua, dePaso) contra el mas cercano a ti al armar la ruta. Mismos casos que analisis170_orden.lua.
PRUEBA_AREA("1.7.0 analisis de los lugares")
local CASOS = {
  { 1429, 0.43, 0.65, 7, "Goldshire" }, { 1436, 0.56, 0.47, 13, "Colina del Centinela" }, { 1433, 0.28, 0.46, 18, "Villa del Lago" },
  { 1431, 0.75, 0.46, 26, "Villa Oscura" }, { 1437, 0.10, 0.58, 25, "Menethil" }, { 1432, 0.36, 0.48, 14, "Thelsamar" },
  { 1417, 0.46, 0.46, 36, "Refugio de la Zaga" }, { 1434, 0.36, 0.11, 35, "Nesingwary" }, { 1439, 0.37, 0.44, 14, "Auberdine" },
  { 1440, 0.35, 0.49, 23, "Astranaar" }, { 1443, 0.66, 0.10, 34, "Punta de Nijel" }, { 1446, 0.52, 0.28, 44, "Gadgetzan" },
}
local NIVEL = 35
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = NIVEL,
  vuelos = { 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 39, 80 },
  piedra = { c = 0, wx = -3809, wy = -829, nombre = "Aguahonda" } })
local ul = UnitLevel
UnitLevel = function(u, ...) if u == nil or u == "player" then return NIVEL end return ul(u, ...) end
UnitEffectiveLevel = UnitLevel
local LOG, ORDEN = {}, {}
local QL = C_QuestLog
QL.IsOnQuest = function(q) return LOG[q] ~= nil end
QL.ReadyForTurnIn = function(q) return LOG[q] == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function() return {} end
QL.GetNumQuestLogEntries = function() return #ORDEN, #ORDEN end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ORDEN) do if x == q then return i end end return nil end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end
QL.GetQuestDifficultyLevel = function() return NIVEL end
QL.GetInfo = function(i) local q = ORDEN[i] return q and { questID = q, title = "Mision " .. q, isHeader = false, isHidden = false, level = NIVEL } or nil end
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
RUN_TIMERS(3)
AlfaDatos.Cargar()
if N.Viaje.Cargar then N.Viaje.Cargar() end
local Ru = NS_OF("Alfa_Rutas")
local H, Cr, I = Ru.Hacer, Ru.Cerrar, Ru.Indice
local function nada() end
N.Viaje._p.sincrono = true
local seed = 7
local function azar(n) seed = (seed * 16807) % 2147483647 return seed % n + 1 end
local cap
local orig = Cr.EnOrden
Cr.EnOrden = function(partes, desde, ceder, op) cap = cap or { Ru.Copia(partes), desde } return orig(partes, desde, ceder, op) end
local s0, s1, t0, t1, n, peor = 0, 0, 0, 0, 0, 0
-- cuantas paradas de hacer hay, cuantas con mas de un sitio
local paradasO, varios, juntas = 0, 0, 0
local function contar(partes)
  for _, s in ipairs(Ru.Plan.Paradas(Ru.Copia(partes), 60)) do
    if s.tipo == "O" then
      paradasO = paradasO + 1
      local l = I.Sitios(s.metas[1])
      if l then varios = varios + 1 end
      if #s.metas > 1 then juntas = juntas + 1 end
    end
  end
end
PASO("medir", function()
  for _, c in ipairs(CASOS) do
    NIVEL = c[4]
    for vuelta = 1, 4 do
      LOG, ORDEN = {}, {}
      FIEL_POSICION_MAPA(c[1], c[2], c[3])
      FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
      RUN_TIMERS(2)
      local pool = {}
      for _, q in ipairs(AlfaDatos.MisionesDeZona(c[1])) do
        local m = AlfaDatos.Mision(q)
        if m and m.nivel and m.nivel <= NIVEL + 2 and m.nivel >= NIVEL - 6 and not m.repetible then
          local bq = Ru.BD.Mision(q)
          local pm = bq and I.PasosMision(bq, Ru.Aqui())
          if pm and pm.fin and not pm.dentro and not pm.grupo then pool[#pool + 1] = q end
        end
      end
      table.sort(pool)
      for _ = 1, vuelta + 1 do
        if #pool > 0 then
          local q = table.remove(pool, azar(#pool))
          LOG[q] = azar(2) == 1
          ORDEN[#ORDEN + 1] = q
        end
      end
      FIRE_EVENT("QUEST_LOG_UPDATE")
      RUN_TIMERS(2)
      H.Olvidar()
      cap = nil
      H.Armar({ entregar = true, cerca = true }, nada)
      if cap and #cap[1] >= 2 then
        contar(cap[1])
        local function corre(vueltas)
          Cr.VUELTAS_DE_PASO = vueltas
          local a = os.clock()
          local pasos, _, calc = orig(Ru.Copia(cap[1]), cap[2], nada, { cupo = Ru.Cupo() })
          local trabajo = 0
          for _, s in ipairs(pasos) do trabajo = trabajo + (s.hace or 0) end
          return calc.segundos - trabajo, (os.clock() - a) * 1000, #pasos
        end
        local a, ma, na = corre(0)
        local b, mb, nb = corre(2)
        s0, s1, t0, t1, n = s0 + a, s1 + b, t0 + ma, t1 + mb, n + 1
        peor = math.max(peor, b - a)
        print(("%-20s v%d  cercano %5.0f s (%2d pasos, %4.0f ms)  de paso %5.0f s (%2d pasos, %4.0f ms)  %+.1f%%"):format(c[5], vuelta, a, na, ma, b, nb, mb, (b / math.max(1, a) - 1) * 100))
      end
    end
  end
  print(("paradas de hacer %d, con varios sitios %d, con varias metas %d"):format(paradasO, varios, juntas))
  print(("RESUMEN casos=%d: caminar %.0f s -> %.0f s (%+.1f%%), el peor %+.0f s; %.0f ms -> %.0f ms por ruta"):format(n, s0, s1, (s1 / s0 - 1) * 100, peor, t0 / n, t1 / n))
end)
PRUEBA_FIN("1.7.0 analisis de los lugares")
