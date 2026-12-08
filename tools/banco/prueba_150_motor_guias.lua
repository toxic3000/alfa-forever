-- Prueba de la 1.5.0 (paquete 1, guías): el motor de guías propio de Alfa (AlfaGuia).
--
-- Con un paquete hecho a mano (tools/banco/guias_prueba.lua: Villanorte 1-6 con
-- misiones de verdad de Alfa_Datos) y un registro de misiones simulado, un
-- humano de nivel 1 sigue la guía: acepta, hace y entrega; el paso de ahora
-- avanza solo; omitir y volver; las pestañas; un /reload a mitad de un paso;
-- una pelea (nada se carga, todo sigue); la flecha va al PNJ correcto; la
-- migración 6 trae lo omitido del motor viejo. Falla con HEAD: AlfaGuia no existe.
PRUEBA_AREA("1.5.0 motor de guias")
PRUEBA_ENTRAR()
-- (Al entrar, Alfa eligió la guía de este orco, como en el juego: esta escena prueba el motor
-- con su propio paquete desde la pestaña 1, así que la cierra antes de empezar.)
do
  local G0 = rawget(_G, "AlfaGuia")
  while G0 and G0.Pestanas and #G0.Pestanas() > 0 do G0.CerrarPestana(1, true) end
  RUN_TIMERS(3)
end
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local floor, format = math.floor, string.format

PASO("existe el motor de guías propio (AlfaGuia)", function()
  REVISA(type(G) == "table" and type(G.Registrar) == "function" and type(G.PasoVivo) == "function",
    "no hay AlfaGuia: Alfa todavía depende del motor de guías de Polestar")
end)
if type(G) ~= "table" then PRUEBA_FIN() return end
local P = G._p
N.PonerAjuste("behavior.guideEnd", "ask") -- (1.5.9b: de fábrica sigue solo con la que toca; aquí se mira la terminada)

---------------------------------------------------------------------------
-- El mundo: Elwynn en yardas, un humano de nivel 1 y su registro de misiones
---------------------------------------------------------------------------
local ELWYNN = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 }
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local function XY(v) if v.GetXY then return v:GetXY() end return v.x, v.y end
local CM = C_Map
local viejo = { CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos, CM.GetBestMapForUnit, CM.GetPlayerMapPosition,
  UnitRace, UnitFactionGroup, UnitLevel, InCombatLockdown }
CM.GetMapPosFromWorldPos = function(c, pos)
  local wx, wy = XY(pos)
  local f = ELWYNN
  if c ~= f.c then return nil end
  local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
  if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
  return 1429, V2(px, py)
end
CM.GetWorldPosFromMapPos = function(ui, pos)
  if ui ~= 1429 then return nil end
  local x, y = XY(pos)
  local f = ELWYNN
  return f.c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
end
-- dónde estás (en el mundo) -> en Elwynn
local yo = { c = 0, wx = -8920, wy = -140 }
local function enMapa(wx, wy)
  local _, p = CM.GetMapPosFromWorldPos(0, V2(wx, wy))
  return p
end
CM.GetBestMapForUnit = function() return 1429 end
CM.GetPlayerMapPosition = function() local p = enMapa(yo.wx, yo.wy) return p or V2(0.5, 0.5) end
local nivel = 1
UnitRace = function() return "Humano", "Human", 1 end
UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return nivel end
local combate = false
InCombatLockdown = function() return combate end

-- El registro: log[q] = { lista = bool, objs = { { finished, numFulfilled, numRequired } } }
local log, hechas = {}, {}
local QL = C_QuestLog
local viejoQL = {}
for k, v in pairs(QL) do viejoQL[k] = v end
local orden = {}
local function enLog() local l = {} for q in pairs(log) do l[#l + 1] = q end table.sort(l) return l end
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.GetQuestObjectives = function(q)
  local m = log[q]
  if not m then return {} end
  local out = {}
  for i, o in ipairs(m.objs or {}) do
    out[i] = { text = "obj " .. i, type = "monster", finished = o[1], numFulfilled = o[2], numRequired = o[3] }
  end
  return out
end
QL.GetNumQuestLogEntries = function() return #enLog(), #enLog() end
QL.GetInfo = function(i) local q = enLog()[i] return q and { questID = q, isHeader = false } or nil end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end
local function diario()
  FIRE_EVENT("QUEST_LOG_UPDATE")
  if N.RevisarDiario then N.RevisarDiario() end
  RUN_TIMERS(3)
end
local function tomar(q, objs) log[q] = { objs = objs } diario() end
local function lista(q) if log[q] then log[q].lista = true end diario() end
local function entregar(q) log[q] = nil hechas[q] = true FIRE_EVENT("QUEST_TURNED_IN", q) diario() end

local AD = rawget(_G, "AlfaDatos")
PASO("los datos de Alfa se cargan (lugares de los PNJ)", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos")
  REVISA(AD and AD.Mision(783) and #AD.Mundo(823) > 0, "Alfa_Datos no trae la misión 783 ni el lugar del PNJ 823")
end)

PASO("el paquete de prueba se registra y se lista para un humano", function()
  local f = loadfile("tools/banco/guias_prueba.lua")
  REVISA(f ~= nil, "no se pudo leer tools/banco/guias_prueba.lua")
  REVISA(f and f() == true, "el paquete de prueba no se registró")
  local ids = {}
  for _, g in ipairs(G.Lista({ paraMi = true })) do ids[g.id] = true end
  REVISA(ids["prueba/villanorte"] and ids["prueba/elwynn"], "faltan guías para un humano en la lista")
  REVISA(not ids["prueba/horda"], "una guía de orcos salió para un humano")
  REVISA(G.Titulo("prueba/villanorte"):find("1%-6") ~= nil, "el título no dice los niveles: " .. tostring(G.Titulo("prueba/villanorte")))
  local P1 = P.Pasos("prueba/villanorte")
  REVISA(P1 and #P1 == 12, "la guía en texto no se leyó en 12 pasos: " .. tostring(P1 and #P1))
  REVISA(P.guias["prueba/villanorte"].raros == 0, "hay objetivos que el motor no entendió")
end)

---------------------------------------------------------------------------
PASO("abrir la guía: el paso de ahora es aceptar 783 de Deputy Willem y la flecha va hacia él", function()
  local i = G.Abrir("prueba/villanorte")
  REVISA(i == 1, "no abrió en la pestaña 1: " .. tostring(i))
  local a = G.Actual()
  REVISA(a and a.id == "prueba/villanorte" and a.titulo, "Actual() no da la guía con su título")
  local k, paso = G.PasoVivo()
  REVISA(k == 1 and paso and paso.tipo == "aceptar", "el paso vivo no es el 1 (aceptar): " .. tostring(k) .. " " .. tostring(paso and paso.tipo))
  local o = paso and paso.objetivos[1]
  REVISA(o and o.mision == 783 and o.pnj == 823 and o.hecho == false, "el objetivo no dice misión 783, PNJ 823")
  REVISA(paso and paso.metas == paso.objetivos and paso.actual == 1, "metas/actual no están")
  REVISA(paso and type(paso.texto) == "string" and paso.texto ~= "" and type(paso.por) == "string", "el paso no tiene texto o «por qué»")
  -- la flecha: el PNJ 823 está en -8934,-136 (Alfa_Datos)
  local mapa, x, y = G.Destino()
  local esperado = enMapa(-8934, -136)
  REVISA(mapa == 1429 and esperado and math.abs(x - esperado.x * 100) < 0.2 and math.abs(y - esperado.y * 100) < 0.2,
    format("la flecha no va a Deputy Willem: %s %s,%s (esperado %.1f,%.1f)", tostring(mapa), tostring(x), tostring(y), esperado.x * 100, esperado.y * 100))
  local V = N.Viaje
  local t = V and V.DestinoActual and V.DestinoActual()
  REVISA(t and G.EsMiDestino(t) and t.map == 1429, "la flecha de Alfa no tiene el destino de la guía")
  local h, tot = G.Avance()
  REVISA(h == 0 and tot == 11, "avance al empezar (la compra opcional no cuenta): " .. tostring(h) .. "/" .. tostring(tot))
end)

PASO("aceptar, entregar y aceptar otra: el paso avanza solo", function()
  tomar(783)
  local k = G.PasoVivo()
  REVISA(k == 2, "tras aceptar 783 el paso vivo debía ser el 2: " .. tostring(k))
  local _, paso = G.PasoVivo()
  REVISA(paso and paso.objetivos[1].estado == "pendiente", "entregar una misión sin terminar debía estar pendiente")
  lista(783)
  _, paso = G.PasoVivo()
  REVISA(paso and paso.objetivos[1].estado == "abierta" and paso.actual == 1, "lista para entregar: la meta de ahora es entregarla")
  local mapa = G.Destino()
  REVISA(mapa == 1429, "la flecha no va a Marshal McBride")
  entregar(783)
  tomar(7, { { false, 0, 10 } })
  k = G.PasoVivo()
  REVISA(k == 3, "tras entregar 783 y tomar 7 el paso vivo debía ser el 3: " .. tostring(k))
  REVISA(G.QuiereMision(7, "entregar") and not G.QuiereMision(783), "QuiereMision no sigue la guía")
  local h = G.Avance()
  REVISA(h == 2, "avance tras dos pasos: " .. tostring(h))
end)

PASO("omitir y volver a poner un paso", function()
  local k = G.Omitir()
  REVISA(k == 3, "Omitir no omitió el paso vivo")
  REVISA(G.PasoVivo() == 4, "tras omitir el 3, el vivo debía ser el 4: " .. tostring(G.PasoVivo()))
  REVISA(G.Vista(3).estado == "omitido" and G.Vista(3).skipped, "el paso omitido no lo dice")
  REVISA(G.Desomitir(3), "Desomitir no encontró el paso omitido")
  REVISA(G.PasoVivo() == 3, "tras volverlo a poner, el vivo debía ser otra vez el 3")
  -- mirar otro paso no cambia el vivo
  G.Ir(6)
  REVISA(G.Indice() == 6 and G.PasoVivo() == 3, "Ir(6) cambió el paso vivo o no lo miró")
  G.Siguiente()
  REVISA(G.Indice() == 7, "Siguiente no pasó al 7")
  tomar(5261)
  REVISA(G.Indice() == G.PasoVivo(), "al cambiar el paso vivo, la vista no volvió a él")
end)

PASO("hacer: el avance de los objetivos y el paso se cierra al terminarlos", function()
  lista(5261) entregar(5261)
  nivel = 3 FIRE_EVENT("PLAYER_LEVEL_UP", 3) -- (las de Echo Ridge piden nivel 2-3)
  tomar(33, { { false, 3, 8 } })
  local k, paso = G.PasoVivo()
  REVISA(k == 5, "el vivo debía ser «hacer 33 y 7»: " .. tostring(k))
  local o = paso and paso.objetivos[1]
  REVISA(o and o.avance and o.avance.cur == 3 and o.avance.max == 8, "el avance de 33 no dice 3/8")
  REVISA(paso and paso.actual == 1 and G.Destino() ~= nil, "la flecha no va a los lobos (objetivo de 33)")
  log[33].objs = { { true, 8, 8 } } lista(33)
  log[7].objs = { { true, 10, 10 } } lista(7)
  REVISA(G.PasoVivo() == 6, "terminados 33 y 7, el vivo debía ser el 6: " .. tostring(G.PasoVivo()))
  entregar(33) entregar(7) tomar(15, { { false, 0, 12 } }) tomar(18, { { false, 0, 12 } })
  REVISA(G.PasoVivo() == 7, "el vivo debía ser «ir»: " .. tostring(G.PasoVivo()))
end)

PASO("ir: llegar al punto lo cumple", function()
  local _, paso = G.PasoVivo()
  REVISA(paso and paso.tipo == "ir" and paso.objetivos[1].mapa == 1429, "el paso «ir» no tiene su lugar en Elwynn")
  yo.wx, yo.wy = -8700, -300
  TIEMPO(2)
  REVISA(G.PasoVivo() == 7, "lejos del punto, «ir» se cumplió")
  yo.wx, yo.wy = -8903, -151
  TIEMPO(2) RUN_TIMERS(3)
  REVISA(G.PasoVivo() == 8, "al llegar al punto, «ir» no se cumplió: " .. tostring(G.PasoVivo()))
end)

PASO("/reload a mitad de un paso: todo sigue donde estaba", function()
  G.Ir(10)
  local antes = G.PasoVivo()
  -- se olvida todo lo de la sesión; queda lo guardado (AlfaCharDB.guia) y el paquete vuelve a cargar
  P.guias["prueba/villanorte"].pasos = nil
  P.Olvidar()
  P.ev.id = nil
  local f = loadfile("tools/banco/guias_prueba.lua") if f then f() end
  P.AlEntrar()
  REVISA(G.Actual() and G.Actual().id == "prueba/villanorte", "tras el /reload no volvió la guía de la pestaña")
  REVISA(G.PasoVivo() == antes, "tras el /reload el paso vivo cambió: " .. tostring(G.PasoVivo()) .. " (era " .. tostring(antes) .. ")")
  REVISA(G.Vista(7).estado == "hecho", "tras el /reload se perdió que ya llegaste al punto del paso 7")
  REVISA(G.Indice() == 10, "tras el /reload no recuerda el paso que mirabas")
  G.Ir(antes)
end)

PASO("en combate: nada se carga y la guía sigue", function()
  combate = true
  local i, motivo = G.AbrirPestana("prueba/paquete")
  REVISA(i == nil and motivo == "combate", "en combate quiso cargar un paquete: " .. tostring(i) .. " " .. tostring(motivo))
  log[15].objs = { { true, 12, 12 } } lista(15)
  log[18].objs = { { true, 12, 12 } } lista(18)
  REVISA(G.PasoVivo() == 9, "en combate el paso no avanzó al terminar las misiones: " .. tostring(G.PasoVivo()))
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(3)
  REVISA(#G.Pestanas() == 1, "un paquete que no existe dejó una pestaña vacía")
end)

PASO("pestañas: abrir otra, cambiar, cerrar y reabrir", function()
  local i = G.AbrirPestana("prueba/elwynn", false)
  REVISA(i == 2 and G.Actual().id == "prueba/villanorte", "abrir sin activar cambió de guía")
  REVISA(G.ElegirPestana(2) and G.Actual().id == "prueba/elwynn", "ElegirPestana(2) no cambió a Elwynn")
  local k, paso = G.PasoVivo()
  REVISA(k == 1 and paso.objetivos[1].mision == 54, "la guía en tabla no da su primer paso")
  local tabs, activa = G.Pestanas()
  REVISA(#tabs == 2 and activa == 2 and tabs[1].hechos > 0, "Pestanas() no dice las dos con su avance")
  REVISA(G.CerrarPestana(2) and G.Actual().id == "prueba/villanorte", "al cerrar la 2 no volvió a Villanorte")
  REVISA(G.Cerradas()[1] == "prueba/elwynn", "la cerrada no quedó para reabrir")
  REVISA(G.ReabrirCerrada() == 2 and G.Actual().id == "prueba/elwynn", "no reabrió la cerrada")
  G.ElegirPestana(1)
end)

PASO("entregar, comprar (opcional), la piedra y subir de nivel", function()
  entregar(15) entregar(18)
  local k, paso = G.PasoVivo()
  -- comprar es opcional: no detiene; el siguiente es la piedra (hacer tu hogar)
  REVISA(k == 11 and paso.tipo == "piedra", "tras entregar, el vivo debía ser la piedra (11): " .. tostring(k) .. " " .. tostring(paso and paso.tipo))
  FIRE_EVENT("HEARTHSTONE_BOUND") RUN_TIMERS(3)
  k, paso = G.PasoVivo()
  REVISA(k == 12 and paso.tipo == "subir" and paso.objetivos[1].avance.max == 6, "el último paso no es «llega a nivel 6»")
  nivel = 6 FIRE_EVENT("PLAYER_LEVEL_UP", 6) RUN_TIMERS(3)
  REVISA(G.PasoVivo() == nil and G.Terminada(), "a nivel 6 la guía no terminó")
  REVISA(G.Siguientes("prueba/villanorte")[1] == "prueba/elwynn", "no dice qué guía sigue")
end)

PASO("saltar hasta y reiniciar", function()
  G.ElegirPestana(2)
  REVISA(G.SaltarHasta(3) == 2, "SaltarHasta(3) debía omitir 2 pasos")
  REVISA(G.PasoVivo() == 3, "tras saltar, el vivo debía ser el 3")
  G.Reiniciar()
  REVISA(G.PasoVivo() == 1, "Reiniciar no volvió al principio")
  G.ElegirPestana(1)
end)

PASO("omitir una misión la deja fuera en todas las guías", function()
  G.ElegirPestana(2)
  G.OmitirMision(54, true)
  local k, paso = G.PasoVivo()
  REVISA(k == 2 and paso.objetivos[1].estado == "omitida" and paso.objetivos[paso.actual].mision == 62,
    "la misión omitida sigue de meta de ahora: " .. tostring(k))
  G.OmitirMision(54, false)
  REVISA(G.PasoVivo() == 1, "al volver a ponerla no volvió")
  G.ElegirPestana(1)
end)

PASO("migración 6: lo omitido y fijado del motor viejo pasa a AlfaCharDB.guia", function()
  AlfaCharDB.skippedQuests = { [990077] = true }
  AlfaCharDB.pinnedQuests = { [990078] = true }
  AlfaCharDB.guia.heredado = nil
  local n = P.Heredar()
  REVISA(n == 2 and G.MisionOmitida(990077) and G.Fijada(990078), "la migración 6 no trajo lo del motor: " .. tostring(n))
  REVISA(AlfaCharDB.skippedQuests[990077], "la migración borró lo del motor (debe copiar)")
  REVISA(P.Heredar() == 0, "la migración corrió dos veces")
end)

PASO("costo: evaluar los pasos es barato", function()
  local m = P.medida
  print(format("evaluaciones: %d, %.3f ms en total, %.4f ms cada una", m.n, m.ms, m.n > 0 and m.ms / m.n or 0))
  REVISA(m.n == 0 or m.ms / m.n < 2, "una evaluación cuesta más de 2 ms")
  -- Una guía de 300 pasos (como una generada de una zona entera), evaluada de cero
  -- 200 veces (lo peor: nada «firme»). El motor viejo tardaba ~0,55 ms por ráfaga
  -- del registro en el banco (tools/perfil.py, «reloj Alfa\Core\Engine.lua:8260»).
  local lineas = { "Z1429" }
  for i = 1, 100 do
    local q = 990100 + i
    lineas[#lineas + 1] = "A" .. q
    lineas[#lineas + 1] = "H" .. q
    lineas[#lineas + 1] = "E" .. q
  end
  G.Registrar({ id = "prueba/grande", esquema = 1, faccion = "A", niveles = { 10, 20 }, zona = 1429, categoria = "prueba", pasos = table.concat(lineas, "\n") })
  G.AbrirPestana("prueba/grande", true)
  REVISA(G.Total() == 300, "la guía grande no tiene 300 pasos: " .. G.Total())
  local reloj = os and os.clock
  if reloj then
    local t0 = reloj()
    for _ = 1, 200 do P.Olvidar() P.Pedir(true) end
    local cero = (reloj() - t0) * 1000 / 200
    t0 = reloj()
    for _ = 1, 200 do P.Pedir(true) end
    local ms = (reloj() - t0) * 1000 / 200
    print(format("guía de 300 pasos: %.3f ms por evaluación (cambió el registro), %.3f ms de cero (al abrirla)", ms, cero))
    REVISA(ms < 0.55, format("evaluar 300 pasos cuesta %.3f ms (el motor viejo, ~0,55 por ráfaga)", ms))
    REVISA(cero < 2, format("abrir una guía de 300 pasos cuesta %.3f ms", cero))
    -- 1.5.0 (final): lo que no cambia en una evaluación se mira una vez antes de recorrer
    -- los pasos (los datos de Alfa, las marcas, lo omitido), no por cada meta.
    local D = rawget(_G, "AlfaDatos")
    if D and type(D.Listo) == "function" then
      local n, orig = 0, D.Listo
      D.Listo = function(...) n = n + 1 return orig(...) end
      P.Pedir(true)
      D.Listo = orig
      REVISA(n <= 2, format("evaluar 300 pasos pregunta %d veces si los datos están listos (una basta)", n))
    end
  end
  G.CerrarPestana(G.Pestanas() and #G.Pestanas(), true)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

CM.GetMapPosFromWorldPos, CM.GetWorldPosFromMapPos, CM.GetBestMapForUnit, CM.GetPlayerMapPosition,
  UnitRace, UnitFactionGroup, UnitLevel, InCombatLockdown = unpack(viejo, 1, 8)
for k, v in pairs(viejoQL) do QL[k] = v end
PRUEBA_FIN()
