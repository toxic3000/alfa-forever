-- banco: BANCO_FIEL=1
-- Retrospectiva 1.5.9 (calma): ¿por qué no le avisó del peligro? La guía de Cocina manda a Toxic (35) a Tanaris
-- (42-50). Qué dice el rastreador (su único renglón de aviso) sin misiones listas y con 3 listas, y si sale algo suelto.
PRUEBA_AREA("calma peligro")
JUGADOR_TOXIC()
if FIEL_POSICION then FIEL_POSICION(0, -3795, -836) end
local LOG, ORDEN = {}, {}
local function poner(q, t) ORDEN[#ORDEN + 1] = q LOG[q] = { t = t } end
local QL = C_QuestLog
QL.IsOnQuest = function(q) return LOG[q] ~= nil end
QL.ReadyForTurnIn = function(q) return LOG[q] ~= nil end
QL.IsComplete = QL.ReadyForTurnIn
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q) return LOG[q] and { { text = "8/8 x", type = "monster", finished = true, numFulfilled = 8, numRequired = 8 } } or {} end
QL.GetNumQuestLogEntries = function() return #ORDEN, #ORDEN end
QL.GetInfo = function(i) local q = ORDEN[i] return q and { questID = q, title = LOG[q].t, isHeader = false, isHidden = false, level = 32 } or nil end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ORDEN) do if x == q then return i end end return nil end
QL.GetTitleForQuestID = function(q) return LOG[q] and LOG[q].t or nil end
ENTRAR_FIEL({ asentado = true })
if FIEL_POSICION then FIEL_POSICION(0, -3795, -836) end
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Of, G, P, Rs, Pg = Ru.OficiosGuia, Ru.Guia, Ru.GuiaP, Ru.Rastreador, Ru.Peligro
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()
local Gg = rawget(_G, "AlfaGuia")
while Gg and Gg.Pestanas and #Gg.Pestanas() > 0 do Gg.CerrarPestana(1, true) end
Of.Abrir(185)
RUN_TIMERS(5) P.Pedir(true) RUN_TIMERS(5) CUADROS_JUEGO(3, 20)
local function ver(q)
  local d = N.Viaje.DestinoActual()
  local a = Rs.AvisoDeAhora()
  local r, por = Pg.Camino()
  local ok, si, p2 = pcall(Pg.RevisarCamino)
  print(("%s: flecha=%s (mapa %s) · Peligro sabe: %s · el rastreador dice: %s · aviso suelto: %s (%s) · rastreador a la vista=%s"):format(q, tostring(d and d.label), tostring(d and d.map),
    r and (r.nombre .. " " .. r.rango) or tostring(por), a and (tostring(a.titulo) .. " / " .. tostring(a.texto)) or "nada", tostring(si), tostring(p2), tostring(Rs.Visible and Rs.Visible())))
end
ver("sin misiones listas")
poner(303, "Una") poner(294, "Dos") poner(465, "Tres")
FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(6) CUADROS_JUEGO(3, 20)
ver("con 3 listas")
-- la regla: zona peligrosa = su nivel MÁS BAJO es el tuyo + 4
for _, z in ipairs({ { 1434, "Vega de Tuercespina" }, { 1435, "Pantano de las Penas" }, { 1418, "Tierras Inhóspitas" }, { 1445, "Marjal Revolcafango" }, { 1443, "Desolace" }, { 1417, "Arathi" }, { 1416, "Alterac" }, { 1446, "Tanaris" }, { 1425, "Tierras del Interior" }, { 1444, "Feralas" }, { 1427, "Garganta de Fuego" }, { 1428, "Estepas Ardientes" }, { 1447, "Azshara" }, { 1411, "Durotar" }, { 1413, "Los Baldíos" }, { 1454, "Orgrimmar" }, { 1441, "Mil Agujas" } }) do
  local lo, hi = Pg.Niveles(z[1])
  print(("   %s %s-%s -> %s"):format(z[2], tostring(lo), tostring(hi), lo and (lo >= 35 + 4 and "AVISA" or "no avisa") or "sin datos"))
end
PRUEBA_FIN()
