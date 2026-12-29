-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.5 (punto 2): sigue una misión y haz las de al lado.
--
-- Toxic elige una misión de su lista y va; el recuadro solo enseñaba esa, y para las otras que ya llevaba del mismo lugar
-- volvía otro día. Ahora, estando ahí, la línea de abajo dice lo que piden las otras, con su cuenta al día.
-- Arathi: 691 (juntar de los trols Secacorteza) y 677 (matar a esos mismos trols); 642 y 703 dan lugares lejos de ahí.
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.9.5 las de al lado")
local T = R170
local SIGO, TROLS, LEJOS, SIN_DATOS = 691, 677, 1199, 940001
T.nivel = 38
T.TITULOS[TROLS], T.TITULOS[SIN_DATOS] = "Llamado a las armas", "Encargo de Forever"
T.metas[SIGO] = { { "Cinturón raído", 1, 10, "item" }, { "Vara de trol", 0, 4, "item" }, { "Amuleto", 0, 1, "item" } }
T.metas[TROLS] = { { "Trol Secacorteza", 3, 8 }, { "Hachero Secacorteza", 10, 10 }, { "Médico Secacorteza", 8, 8 } }
T.metas[LEJOS] = { { "Capa del Crepúsculo", 2, 10, "item" } }
T.Poner({ SIGO, TROLS, LEJOS, 642 })
local candado = false
InCombatLockdown = function() return candado end
local grupo = false
IsInGroup = function() return grupo end
local N = T.Entrar()
local Ru = T.Ru
local Rs, G, P = Ru.Rastreador, Ru.Guia, Ru.GuiaP
local V, AD = N.Viaje, AlfaDatos
Rs.Mostrar()
N.Datos("comodidades").teclaPasoRespuesta = "no"
AlfaRecoleccion = nil
local function pintar() Rs.Pintar() RUN_TIMERS(1) end
local function pasa(s) T.Correr() TIEMPO(s or 4) T.Correr() pintar() end
local function linea() local x = T.Dice(T.Recuadro(), "Aquí también") return x and x.t end
local function uso(k) local u = N.Uso.Pagina("recuadro") return u and u.b and u.b[k] and u.b[k].n or 0 end
-- un lugar donde se hace la que sigues con lo de la otra a menos de 60 yardas; y uno a más de 600 de todo lo de las dos
local function puntos(q) return P.PuntosAbiertos({ tipo = "hacer", mision = q }) end
local function cerca(p, l, r) for _, o in ipairs(l) do if o.c == p.c and (o.wx - p.wx) ^ 2 + (o.wy - p.wy) ^ 2 <= r * r then return true end end return false end
local AQUI, AFUERA
for _, p in ipairs(puntos(SIGO)) do if not AQUI and cerca(p, puntos(TROLS), 60) then AQUI = p end end
for _, q in ipairs({ 703, 672, 642, 671 }) do
  T.log[q] = T.log[q] or false
  for _, p in ipairs(puntos(q)) do if not AFUERA and not cerca(p, puntos(SIGO), 600) and not cerca(p, puntos(TROLS), 600) then AFUERA = p end end
  if q ~= 642 then T.log[q] = nil end
end
local function ir(p) FIEL_POSICION(p.c, p.wx, p.wy) FIRE_EVENT("ZONE_CHANGED") pasa() end

PASO("lejos de ahí no dice nada; al llegar, lo que pide la otra misión en ese lugar, con su cuenta", function()
  REVISA(AQUI and AFUERA, "la escena no halló los lugares")
  ir(AFUERA)
  AlfaRuta.LlevameMision(SIGO)
  pasa()
  REVISA(Ru.Seguida.Actual() == SIGO, "no sigue la misión")
  REVISA(not linea(), "lejos ya lo dice: " .. tostring(linea()))
  ir(AQUI)
  print("   " .. tostring(linea()))
  REVISA(linea() and linea():find("Trol Secacorteza 3/8", 1, true), "ahí mismo no dice lo que pide la otra: " .. tostring(linea()))
  REVISA(not (linea() or ""):find("Capa", 1, true), "dice lo de una misión de otra zona")
  REVISA(Ru.Seguida.Actual() == SIGO and G.EsMiDestino(V.DestinoActual()), "cambió la misión que sigues o su flecha")
  local n = 0
  for _, e in ipairs(G.Cerca()) do if e.mision == TROLS then n = n + 1 end end
  REVISA(n > 0, "«Mientras estás aquí» no trae las de tu registro")
end)

PASO("la cuenta va al día, y se va al completarla", function()
  T.metas[TROLS][1][2] = 5 T.Diario() pasa(2)
  REVISA(linea() and linea():find("5/8", 1, true), "avanzó y no lo dice: " .. tostring(linea()))
  REVISA(uso("alLadoAvance") == 1 and uso("alLadoOfrecida") >= 1, "no se cuenta lo que avanzó")
  T.metas[TROLS][1][2] = 8 T.Diario() pasa(2)
  REVISA(not (linea() or ""):find("Secacorteza", 1, true), "ya completa, la sigue pidiendo: " .. tostring(linea()))
  T.Terminar(TROLS) pasa(2)
  REVISA(not linea(), "la misión ya está lista y la línea sigue: " .. tostring(linea()))
  T.log[TROLS] = false T.metas[TROLS][1][2] = 3 T.Diario() pasa(2)
end)

PASO("en la pelea se guarda; te alejas y se va", function()
  REVISA(linea(), "no volvió para seguir la prueba")
  candado = true FIRE_EVENT("PLAYER_REGEN_DISABLED") pintar()
  REVISA(not linea(), "sigue en plena pelea")
  candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED") pintar()
  REVISA(linea(), "terminó la pelea y no volvió")
  ir(AFUERA)
  REVISA(not linea(), "te alejaste y sigue: " .. tostring(linea()))
  ir(AQUI)
  REVISA(linea(), "regresaste y no lo dice")
end)

PASO("«Llévame» pone la flecha en eso sin cambiar la que sigues; al acabarlo, la flecha regresa sola", function()
  local d = Rs.AvisoDeAhora()
  if not REVISA(d and d.uno and d.uno[1] == "Llévame", "no trae «Llévame»") then return end
  local b = Rs.Piezas().aviso.Uno
  b:Click() pasa(3)
  REVISA(Ru.Seguida.Actual() == SIGO, "el clic cambió la misión que sigues")
  local t = V.DestinoActual()
  REVISA(t and not G.EsMiDestino(t), "la flecha no fue a lo de al lado")
  T.Terminar(TROLS) pasa(3)
  REVISA(G.EsMiDestino(V.DestinoActual()), "lo acabaste y la flecha no regresó a la que sigues")
  T.log[TROLS] = false T.Diario() pasa(3)
end)

PASO("una de Forever, que no está en los datos: con la marca del juego también", function()
  T.metas[SIN_DATOS] = { { "Runa antigua", 1, 6, "item" } }
  local antes = P.DelJuego
  P.DelJuego = function(o) if o.mision == SIN_DATOS then return { c = AQUI.c, wx = AQUI.wx + 40, wy = AQUI.wy, r = 30, juego = true } end return antes(o) end
  T.Abandonar(TROLS)
  T.Tomar(SIN_DATOS) pasa()
  REVISA(linea() and linea():find("Runa antigua 1/6", 1, true), "la de Forever no sale: " .. tostring(linea()))
  P.DelJuego = antes
  T.Abandonar(SIN_DATOS) T.Tomar(TROLS) pasa()
end)

PASO("lo de élite no se ofrece si vas solo; en grupo sí", function()
  local pg = P.Grupo
  P.Grupo = function(q) if q == TROLS then return { kind = "elite" } end return pg(q) end
  Ru.AlLado.Olvidar() Ru.AlLado.Buscar() pasa()
  REVISA(not linea(), "solo, te manda por lo de élite")
  grupo = true FIRE_EVENT("GROUP_ROSTER_UPDATE") Ru.AlLado.Buscar() pasa()
  REVISA(linea(), "en grupo no lo ofrece")
  grupo = false P.Grupo = pg
end)

PASO("terminas la que sigues: ya vas a entregar, y no estorba", function()
  T.Terminar(SIGO) pasa()
  REVISA(not linea(), "vas a entregarla y sigue ofreciendo: " .. tostring(linea()))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
