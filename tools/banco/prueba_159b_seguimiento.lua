-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9b (seguimiento): seguir una guía se siente natural.
--
-- Toxic: «el seguimiento lo noto bastante raro». Una guía de nivel inventada (misiones 990001 y siguientes, en Costasur,
-- Arathi y Forjaz) y un jugador de nivel 35 parado en Costasur:
--   1. El viaje no es una meta: «Vuela a…» nunca es el paso de ahora ni cuenta en el avance, y nunca dice «punto marcado».
--   2. La guía va con él: entra por la estancia de su nivel donde está, se compromete (tras un /reload, el mismo paso), lo
--      gris y lo imposible quedan atrás solos, una entrega que no lleva no la detiene, lo que le queda a un brinco va
--      primero (sin parpadear) y en la pelea nada cambia. «Empezar desde este paso» y «Seguirla en su orden» mandan.
--   3. El rastreador: «Ahora · zona», la meta una vez, «Vuela a…» y «Luego: …»; sin avisos repetidos.
--   4. Al acabar sigue con la que toca, sin preguntar; al abrirla otra vez escoge por dónde te toca.
-- Falla con la 1.5.9 instalada: el paso de ahora es el primero que falta de la lista («Vuela al punto marcado»).
PRUEBA_AREA("1.5.9b seguimiento")
JUGADOR_TOXIC()
local nivel = 35
UnitLevel = function() return nivel end
UnitEffectiveLevel = UnitLevel
local log, hechas = {}, {}
local QL = C_QuestLog
QL.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
QL.GetAllCompletedQuestIDs = function() local l = {} for q in pairs(hechas) do l[#l + 1] = q end return l end
QL.IsOnQuest = function(q) return log[q] ~= nil end
QL.ReadyForTurnIn = function(q) return log[q] ~= nil and log[q].lista == true end
QL.IsComplete = QL.ReadyForTurnIn
QL.GetQuestObjectives = function(q) return log[q] and { { text = "Lobos: 0/8", type = "monster", finished = log[q].lista, numFulfilled = log[q].lista and 8 or 0, numRequired = 8 } } or {} end
local NOMBRE = { [990001] = "Lobos de Costasur", [990002] = "El jefe de los lobos", [990003] = "Cartas viejas", [990004] = "El paso de Thoradin",
  [990005] = "La cadena perdida", [990006] = "Pan para el muelle", [990007] = "Otra vez el muelle", [990008] = "Ratas de Forjaz", [990009] = "La gente de Forjaz" }
QL.GetTitleForQuestID = function(q) return NOMBRE[q] or ("Misión " .. q) end
PRUEBA_ENTRAR()

local N, G, AD = AlfaNucleo, rawget(_G, "AlfaGuia"), AlfaDatos
local M = NS_OF("Alfa_Rutas")
local P, V = G._p, N.Viaje
local Ad, Rs = M.AlDia, M.Rastreador
local L = M.L
if N.Entrando then N.Entrando = function() return false end end
AD.Cargar()

---------------------------------------------------------------------------
-- El mundo inventado
---------------------------------------------------------------------------
-- PNJ: 1 y 6 en Costasur, 2 (Costasur, 600 yd), 4 en Refugio de la Zaga, 8 en Forjaz; 11 = los lobos
local PNJ = { [990001] = { 0, -801, -530 }, [990006] = { 0, -801, -880, 41 }, [990002] = { 0, -801, 70 }, [990004] = { 0, -1240, -2530 },
  [990008] = { 0, -4900, -960 }, [990011] = { 0, -401, -530 } }
local MIS = {
  [990001] = { nivel = 35, min = 30, xp = 3000, inicio = { 990001 }, fin = { 990001 }, objetivos = { 1, 990011, 8 } },
  [990002] = { nivel = 36, min = 30, xp = 3000, inicio = { 990001 }, fin = { 990001 }, objetivos = { 1, 990011, 8 }, antes = { 990001 } },
  [990003] = { nivel = 20, min = 15, xp = 900, inicio = { 990002 }, fin = { 990002 } },
  [990004] = { nivel = 36, min = 30, xp = 3000, inicio = { 990004 }, fin = { 990004 }, objetivos = { 1, 990011, 8 } },
  [990005] = { nivel = 35, min = 30, xp = 3000, inicio = { 990001 }, fin = { 990001 }, antes = { 990099 } },
  [990006] = { nivel = 34, min = 30, xp = 2500, inicio = { 990006 }, fin = { 990006 }, objetivos = { 1, 990011, 8 } },
  [990007] = { nivel = 37, min = 30, xp = 3000, inicio = { 990006 }, fin = { 990006 }, objetivos = { 1, 990011, 8 } },
  [990008] = { nivel = 31, min = 25, xp = 2000, inicio = { 990008 }, fin = { 990008 }, objetivos = { 1, 990011, 8 } },
  [990009] = { nivel = 31, min = 25, xp = 2000, inicio = { 990001 }, fin = { 990008 } },
  [990099] = { nivel = 35, min = 30, xp = 2000, inicio = { 990001 }, fin = { 990001 } },
}
local misionReal, mundoReal, infoReal = AD.Mision, AD.Mundo, AD.Info
AD.Mision = function(q, ...) return MIS[q] or misionReal(q, ...) end
AD.Mundo = function(r, ...) local p = PNJ[r] if p then return { { c = p[1], wx = p[2], wy = p[3], r = 0, alt = p[4] } } end return mundoReal(r, ...) end
AD.Info = function(r, ...) if PNJ[r] then return { nivel = { 35, 35 } } end return infoReal(r, ...) end

local PASOS = [[
Z1424 30
V99999
E990009@990001
A990003@990002
A990005@990001
Z1455 31
V6
E990009@990008
A990008@990008
H990008
E990008@990008
Z1424 35
V14
A990001@990001
H990001
E990001@990001 A990002@990001
H990002
E990002@990001
A990006@990006
H990006
E990006@990006
Z1417 36
V16
A990004@990004
H990004
E990004@990004
Z1424 36
V14
A990007@990006
H990007
E990007@990006
]]
local I = { vuela = 1, gris = 3, previas = 4, forjaz = 7, a1 = 11, h1 = 12, e1 = 13, a6 = 16, a4 = 20 }
G.Registrar({ id = "zz/seg/1", esquema = 1, niveles = { 30, 40 }, zona = 1424, titulo = "Guía de prueba", siguiente = "zz/seg/2", pasos = PASOS })
G.Registrar({ id = "zz/seg/2", esquema = 1, niveles = { 40, 45 }, zona = 1434, titulo = "La que sigue", siguiente = "zz/seg/3", pasos = "Z1434 41\nS45\n" })
G.Registrar({ id = "zz/seg/3", esquema = 1, niveles = { 45, 50 }, zona = 1434, titulo = "La de más adelante", pasos = "Z1434 46\nS50\n" })

local function evaluar() P.OlvidarCompletas() P.Pedir(true) end
local function ir(p, d) FIEL_POSICION(p[1], p[2] + (d or 0), p[3]) end
local function vivo() evaluar() return (G.PasoVivo()) end
local function meta() local i, v = G.PasoVivo() local o = v and v.objetivos[v.flecha or v.actual or 0] return o and o.tipo, o and o.mision, i end
local function tomar(q) log[q] = { lista = not MIS[q].objetivos } FIRE_EVENT("QUEST_ACCEPTED", q) evaluar() end
local function terminar(q) log[q].lista = true FIRE_EVENT("QUEST_LOG_UPDATE") evaluar() end
local function entregar(q) log[q], hechas[q] = nil, true FIRE_EVENT("QUEST_TURNED_IN", q, 0, 0) evaluar() end
local function limpio(n)
  for q in pairs(log) do log[q] = nil end
  for q in pairs(hechas) do hechas[q] = nil end
  OLVIDAR_ENTREGADAS()
  nivel = n or 35
  for i = #G.Pestanas(), 1, -1 do G.CerrarPestana(i, true) end
  P.estado.guias["zz/seg/1"], P.estado.guias["zz/seg/2"] = nil, nil
  P.Olvidar() P.OlvidarCompletas()
  ir(PNJ[990001], 20)
  REVISA(G.Abrir("zz/seg/1"), "no abrió la guía de prueba")
  evaluar()
end
-- lo mismo que un /reload para la guía: solo queda lo guardado
local function recargar()
  P.actual, P.ev.id, P.ev.vivo, P.ev.firmes, P.vistas = nil, nil, nil, {}, {}
  evaluar()
end

---------------------------------------------------------------------------
-- 1. El viaje no es una meta
---------------------------------------------------------------------------
PASO("1: el viaje nunca es el paso de ahora, ni cuenta en el avance", function()
  limpio()
  local tipo, q, i = meta()
  REVISA(tipo == "aceptar" and q == 990001, format("la primera meta es [%s %s] (paso %s), no «Acepta Lobos de Costasur»", tostring(tipo), tostring(q), tostring(i)))
  local _, total = G.Avance()
  -- (4 viajes, la gris y la imposible fuera; las de atrás, hasta que las hagas)
  REVISA(total <= 15, "el avance cuenta viajes o lo que quedó atrás: " .. tostring(total) .. " pasos")
end)
PASO("1: nunca «Vuela al punto marcado»", function()
  for k = 1, G.Total() do
    for _, o in ipairs(G.Vista(k).objetivos) do
      REVISA(not tostring(o.texto):find("punto marcado", 1, true), "el paso " .. k .. " dice «" .. tostring(o.texto) .. "»")
    end
  end
end)

---------------------------------------------------------------------------
-- 2. La guía sigue al jugador
---------------------------------------------------------------------------
PASO("2: lo gris y lo que no se puede quedan atrás solos", function()
  limpio()
  REVISA(G.EstadoPaso(I.gris) == "na", "la misión gris que no llevas sigue pendiente: " .. tostring(G.EstadoPaso(I.gris)))
  REVISA(G.EstadoPaso(I.previas) == "na", "la que depende de otra que la guía no toma sigue pendiente: " .. tostring(G.EstadoPaso(I.previas)))
end)
PASO("2: entra por la estancia de tu nivel donde estás, y al subir se queda ahí", function()
  limpio()
  REVISA(vivo() == I.a1, "no entró por Costasur de 35: paso " .. tostring(vivo()))
  tomar(990001)
  REVISA(vivo() == I.h1, "tomada, no sigue hacerla: paso " .. tostring(vivo()))
  ir(PNJ[990004], 300)
  REVISA(vivo() == I.h1, "caminar a otra zona te cambió de estancia: paso " .. tostring(vivo()))
  nivel = 36
  FIRE_EVENT("PLAYER_LEVEL_UP", 36)
  REVISA(vivo() == I.h1, "subir un nivel te cambió de estancia: paso " .. tostring(vivo()))
end)
PASO("2: después de un /reload sigue el mismo paso", function()
  limpio()
  tomar(990001) terminar(990001)
  ir(PNJ[990004], 300) -- (junto a Arathi)
  local antes = vivo()
  REVISA(antes == I.e1, "no va a entregar: paso " .. tostring(antes))
  recargar()
  REVISA(vivo() == antes, format("antes del /reload el paso %s, después el %s", tostring(antes), tostring(vivo())))
end)
PASO("2: lo que llevas terminado y lo que sigue, hasta acabar la zona; luego Arathi", function()
  limpio()
  local orden = {}
  for k = 1, 30 do
    local tipo, q = meta()
    if not q then orden[#orden + 1] = tostring(tipo) break end
    orden[#orden + 1] = tipo:sub(1, 1):upper() .. q
    local v = select(2, G.PasoVivo())
    local w = v.objetivos[v.flecha or v.actual].mundo
    if w and w.c then FIEL_POSICION(w.c, w.wx, w.wy) end
    if tipo == "aceptar" then tomar(q) elseif tipo == "hacer" then terminar(q) else entregar(q) end
  end
  local t = table.concat(orden, " ")
  REVISA(t:find("^A990001 H990001 E990001 A990002 H990002 E990002 A990006 A990007 H990006 E990006 H990007 E990007 A990004 H990004 E990004"),
    "el recorrido es: " .. t)
end)
PASO("2: lo que te queda a un brinco va primero, y no parpadea", function()
  limpio()
  tomar(990001)
  local va = vivo()
  REVISA(va == I.h1, "no está haciendo la primera: paso " .. tostring(va))
  ir(PNJ[990006], 50)
  P.AlMoverte()
  REVISA(vivo() == I.a6, "a 50 yd de quien da la misión de más adelante, no la ofrece: paso " .. tostring(vivo()))
  ir(PNJ[990006], 100)
  P.AlMoverte()
  REVISA(vivo() == I.a6, "a 100 yd ya la soltó (parpadea)")
  ir(PNJ[990006], 140)
  P.AlMoverte()
  REVISA(vivo() == va, "te fuiste y no volvió a lo tuyo: paso " .. tostring(vivo()))
  ir(PNJ[990006], 100)
  P.AlMoverte()
  REVISA(vivo() == va, "a 100 yd, sin haber llegado, te desvió")
end)
PASO("2: en la pelea nada cambia", function()
  limpio()
  tomar(990001)
  local c0 = InCombatLockdown
  InCombatLockdown = function() return true end
  ir(PNJ[990006], 20)
  local movio = P.AlMoverte()
  evaluar()
  REVISA(not movio and (G.PasoVivo()) == I.h1, "en la pelea cambió de paso: " .. tostring((G.PasoVivo())))
  InCombatLockdown = c0
  P.AlMoverte()
  REVISA(vivo() == I.a6, "al acabar la pelea no la ofrece")
end)
PASO("2: «Empezar desde este paso» manda; y no se suelta al moverte", function()
  limpio()
  REVISA(M.Restablecer.EmpezarDesde(I.a4, true), "no pudo empezar desde Arathi")
  REVISA(vivo() == I.a4, "pediste Arathi y va en el paso " .. tostring(vivo()))
  recargar()
  REVISA(vivo() == I.a4, "tras un /reload ya no va en lo que pediste: " .. tostring(vivo()))
  tomar(990004)
  REVISA(vivo() == I.a4 + 1, "no sigue en la estancia que pediste: " .. tostring(vivo()))
end)
PASO("2: «Seguirla en su orden» y de vuelta", function()
  limpio()
  REVISA(Ad.PuedeDeshacer(), "no ofrece seguirla en su orden")
  Ad.Deshacer()
  evaluar()
  local i = vivo()
  REVISA(i and i < I.a1 and i ~= I.vuela, "en su orden no va en lo primero que falta: " .. tostring(i))
  Ad.Aplicar()
  REVISA(vivo() == I.a1, "«Ponerte al día» no volvió a escoger: " .. tostring(vivo()))
end)
PASO("2: lo que deja atrás no baja el avance, y si lo haces suma", function()
  limpio()
  local h0, t0 = G.Avance()
  hechas[990008] = true
  evaluar()
  local h1, t1 = G.Avance()
  REVISA(h1 > h0 and h1 / t1 >= h0 / math.max(1, t0), format("de %d/%d a %d/%d", h0, t0, h1, t1))
  nivel = 38
  evaluar()
  local h2, t2 = G.Avance()
  REVISA(h2 / t2 >= h1 / t1, format("al subir el avance bajó: de %d/%d a %d/%d", h1, t1, h2, t2))
end)
PASO("2: mirar el paso es barato (lo mismo, sin volver a pensar)", function()
  limpio()
  local gen = P.ev.gen
  for _ = 1, 50 do G.PasoVivo() Ad.Proximos(2) P.AlMoverte() end
  REVISA(P.ev.gen == gen, "mirar el paso vuelve a evaluar la guía " .. (P.ev.gen - gen) .. " veces")
end)

---------------------------------------------------------------------------
-- 3. El rastreador
---------------------------------------------------------------------------
local function textos()
  Rs.Pintar()
  local F = rawget(_G, "AlfaRastreador")
  local t = {}
  if not F then return t end
  for _, e in ipairs((DUMP(F))) do
    if e.text and e.text ~= "" then t[#t + 1] = (e.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
  end
  return t
end
local function cuantos(t, que) local n = 0 for _, s in ipairs(t) do if s:find(que, 1, true) then n = n + 1 end end return n end
N.PonerAjuste("ui.shown", true)
FIRE_EVENT("PLAYER_REGEN_ENABLED")
RUN_TIMERS(5)

PASO("3: dice dónde, qué y qué sigue; sin número de paso ni «N de M»", function()
  limpio()
  local t = textos()
  local todo = table.concat(t, " | ")
  print("   " .. todo)
  REVISA(cuantos(t, "AHORA") == 1, "no dice «Ahora · zona»: " .. todo)
  REVISA(cuantos(t, "Lobos de Costasur") == 2 or cuantos(t, "Acepta “Lobos de Costasur”") == 1, "la meta sale repetida: " .. todo)
  REVISA(cuantos(t, "Luego: ") == 1, "no dice qué sigue: " .. todo)
  REVISA(cuantos(t, "PASO ") == 0 and cuantos(t, " pasos") == 0, "dice un número de paso que no va en orden: " .. todo)
end)
PASO("3: un paso con varias metas no repite su título", function()
  limpio()
  tomar(990001) terminar(990001)
  local t = textos()
  local todo = table.concat(t, " | ")
  REVISA(cuantos(t, "Entrega “Lobos de Costasur”") == 1, "«Entrega “Lobos de Costasur”» sale " .. cuantos(t, "Entrega “Lobos de Costasur”") .. " veces: " .. todo)
end)
PASO("3: con el mismo PNJ, la flecha dice lo de ahora", function()
  limpio()
  tomar(990001) terminar(990001)
  P.Flecha()
  local d = V.DestinoActual()
  REVISA(d and G.EsMiDestino(d) and tostring(d.label):find("Entrega", 1, true), "la flecha no va a entregar: " .. tostring(d and d.label))
  entregar(990001)
  P.Flecha()
  d = V.DestinoActual()
  local _, v = G.PasoVivo()
  REVISA(d and tostring(d.label):find("El jefe de los lobos", 1, true), "entregada, la flecha sigue diciendo «" .. tostring(d and d.label) .. "»")
  REVISA(Rs.MetaDeLaFlecha(v) ~= nil, "el rastreador cree que la flecha va a otro lado")
  REVISA(cuantos(textos(), "La flecha va a") == 0, "sale «La flecha va a: …» yendo a la meta de ahora")
end)
PASO("3: cómo llegas: «Vuela a…» del viaje, y no otro aviso con lo mismo", function()
  limpio()
  REVISA(M.Restablecer.EmpezarDesde(I.a4, true), "no pudo empezar desde Arathi")
  evaluar()
  P.Flecha()
  local tramos = { { kind = "walk", seconds = 20 }, { kind = "fly", seconds = 90, label = "Vuela a otro lado" }, { kind = "walk", seconds = 10 } }
  local Gf = M.Grifo
  local avisoReal, caReal, ahoraReal = Gf.Aviso, rawget(V, "Tramos"), rawget(V, "TramoAhora")
  Gf.Aviso = function() return { tono = "neutro", icono = "ic-info", titulo = "Vuela desde el maestro de vuelo", texto = "Ahorras 4 min", clave = "grifo:prueba" } end
  V.Tramos = function() return tramos, 1 end
  -- (con las palabras de la tarjeta de viaje)
  V.TramoAhora = function() return { haz = "Ve con el maestro de vuelo", toma = "Vuelo a Refugio de la Zaga", kind = "fly", caminando = true } end
  local t = textos()
  local todo = table.concat(t, " | ")
  V.Tramos, V.TramoAhora, Gf.Aviso = caReal, ahoraReal, avisoReal
  REVISA(cuantos(t, "Vuelo a Refugio de la Zaga") == 1, "no dice cómo llegas, como la tarjeta de viaje: " .. todo)
  REVISA(cuantos(t, " yd al ") == 0 and cuantos(t, "Lejos de aquí") == 0, "y además la distancia en línea recta: " .. todo)
  REVISA(cuantos(t, "Vuela desde el maestro de vuelo") == 0, "y además propone volar: " .. todo)
end)
PASO("3: una que aún no se puede no tapa la que sí", function()
  limpio()
  local real = M.Disp.Estado
  M.Disp.Estado = function(q) if q == 990002 then return false, "previas", nil end return true end
  local v = { index = (G.PasoVivo()), goals = { { t = "accept", quest = 990001, status = "active" }, { t = "accept", quest = 990002, status = "pending" } } }
  local d = Rs._aceptarBloqueado and Rs._aceptarBloqueado(v)
  M.Disp.Estado = real
  REVISA(Rs._aceptarBloqueado ~= nil, "no se puede mirar")
  REVISA(d == nil, "avisa «Aún no puedes tomar» con otra que sí se puede")
end)
PASO("3: lo que aún no puedes entregar no sale junto a lo de ahora", function()
  limpio()
  G.Registrar({ id = "zz/seg/4", esquema = 1, niveles = { 30, 40 }, zona = 1424, titulo = "Otra de prueba", pasos = "Z1424 35\nA990006@990006 E990001@990001\nH990001\n" })
  tomar(990001)
  ir(PNJ[990006], 20)
  REVISA(G.Abrir("zz/seg/4"), "no abrió")
  evaluar()
  local t = textos()
  REVISA(cuantos(t, "Entrega “Lobos de Costasur”") == 0, "dice «Entrega…» de una que no has terminado: " .. table.concat(t, " | "))
  REVISA(cuantos(t, "Acepta “Pan para el muelle”") == 1, "no dice lo de ahora: " .. table.concat(t, " | "))
end)

PASO("3: la flecha lleva la altura del lugar (edificios de pisos)", function()
  limpio()
  REVISA(G.ApuntarMeta(I.a6, 1), "no apuntó a la meta")
  local d = V.DestinoActual()
  REVISA(d and d.z == 41, "al tocar una meta, la flecha no sabe en qué piso está: " .. tostring(d and d.z))
  -- «Siguiente lugar»: la altura es la del lugar nuevo, no la del de antes
  d.spots = { { map = d.map, x = d.x, y = d.y, alt = 41 }, { map = d.map, x = d.x + 1, y = d.y, alt = 12 }, { map = d.map, x = d.x + 2, y = d.y } }
  REVISA(G.OtroPunto(d, 2), "no pasó al otro lugar")
  REVISA(V.DestinoActual().z == 12, "el otro lugar se quedó con la altura de antes: " .. tostring(V.DestinoActual().z))
  REVISA(G.OtroPunto(V.DestinoActual(), 3) and V.DestinoActual().z == nil, "uno a ras del suelo se quedó con la altura de antes")
end)

---------------------------------------------------------------------------
-- 4. Abrir a media altura, y acabar
---------------------------------------------------------------------------
PASO("4: al volver a abrirla escoge por dónde te toca", function()
  limpio(31)
  ir(PNJ[990008], 20)
  for i = #G.Pestanas(), 1, -1 do G.CerrarPestana(i, true) end
  G.Abrir("zz/seg/1")
  REVISA(vivo() == I.forjaz, "con 31 en Forjaz no entra por Forjaz: " .. tostring(vivo()))
  for i = #G.Pestanas(), 1, -1 do G.CerrarPestana(i, true) end
  nivel = 35
  ir(PNJ[990001], 20)
  G.Abrir("zz/seg/1")
  REVISA(vivo() == I.a1, "de 35 en Costasur la abre y sigue en Forjaz de 31: " .. tostring(vivo()))
end)
PASO("4: al acabarla sigue con la que toca, sin preguntar", function()
  REVISA(N.Ajuste("behavior.guideEnd") == "continue", "de fábrica pregunta al acabar cada guía")
  limpio(39)
  for q in pairs(MIS) do if q ~= 990007 and q ~= 990099 then hechas[q] = true end end
  evaluar()
  REVISA((select(2, meta())) == 990007, "no queda la última: " .. tostring(select(2, meta())))
  nivel = 40
  hechas[990007] = true
  FIRE_EVENT("QUEST_TURNED_IN", 990007, 0, 0)
  evaluar()
  RUN_TIMERS(5)
  local g = G.Actual()
  REVISA(g and g.id == "zz/seg/2", "acabaste y sigues en " .. tostring(g and g.id))
  REVISA(Rs.Fin() == nil, "y además pregunta con la tarjeta de «Final de…»")
end)
PASO("4: si ya pasaste también la que sigue, va a la tuya", function()
  limpio(39)
  for q in pairs(MIS) do if q ~= 990007 and q ~= 990099 then hechas[q] = true end end
  evaluar()
  nivel = 46
  hechas[990007] = true
  FIRE_EVENT("QUEST_TURNED_IN", 990007, 0, 0)
  evaluar()
  RUN_TIMERS(5)
  local g = G.Actual()
  REVISA(g and g.id == "zz/seg/3", "con 46 te lleva a " .. tostring(g and g.id) .. " (40-45)")
end)
PASO("4: con todas las pestañas llenas, la que se va es la terminada", function()
  limpio(39)
  local max = G.MAX_PESTANAS or 12
  for k = 1, max - 1 do
    G.Registrar({ id = "zz/llena/" .. k, esquema = 1, niveles = { 30, 60 }, zona = 1424, titulo = "Llena " .. k, pasos = "Z1424 35\nS60\n" })
    REVISA(G.Abrir("zz/llena/" .. k), "no abrió la llena " .. k)
  end
  local function hay(id) for i, t in ipairs(G.Pestanas()) do if t.id == id then return i end end end
  REVISA(#G.Pestanas() == max, "no quedaron llenas: " .. #G.Pestanas())
  for q in pairs(MIS) do if q ~= 990007 and q ~= 990099 then hechas[q] = true end end
  G.ElegirPestana(hay("zz/seg/1"))
  evaluar()
  nivel = 40
  hechas[990007] = true
  FIRE_EVENT("QUEST_TURNED_IN", 990007, 0, 0)
  evaluar()
  RUN_TIMERS(5)
  REVISA(G.Actual() and G.Actual().id == "zz/seg/2", "acabaste y sigues en " .. tostring(G.Actual() and G.Actual().id))
  REVISA(not hay("zz/seg/1"), "la terminada sigue en su pestaña")
  for k = 1, max - 1 do REVISA(hay("zz/llena/" .. k), "te cerró una que sigues (Llena " .. k .. ")") end
end)

PRUEBA_FIN()
