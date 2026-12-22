-- Ayudantes comunes de las pruebas del banco (1.4.1). Lo carga run.py en todas
-- las escenas, después del juego simulado (mock.lua, api.lua) y del barrido
-- del ratón (raton.lua). Una prueba nueva ya no copia su step/check/T:
--
--   PRUEBA_ENTRAR()            entra al juego: PLAYER_LOGIN, PLAYER_ENTERING_WORLD,
--                              relojes; sin intro, sin bienvenida pendiente, Lya a la vista
--   PASO(nombre, fn, ...)      corre un paso; un error de Lua o una REVISA fallida
--                              sale como «FALLA EN: <nombre>» con sus detalles
--   REVISA(cond, mensaje)      anota un fallo si cond es falso
--   TIEMPO(seg)                pasa el tiempo (reloj del juego, OnUpdate, relojes)
--   RATON_LIMPIO(momento)      REVISA que nada de Alfa tape el ratón sin verse
--   PRUEBA_FIN(nombre)         la línea final que lee tools/prueba.py
--
-- Plantilla: tools/banco/plantilla_prueba.lua (tools/nueva_version.py la copia).

local pasos = 0
local area = "prueba"

function PRUEBA_AREA(nombre) area = tostring(nombre or "prueba") end

function REVISA(cond, msg)
  if not cond then NOTE(area, tostring(msg)) end
  return cond and true or false
end

function PASO(nombre, fn, ...)
  pasos = pasos + 1
  if AVISOS_REPETIDOS_PRENDER then AVISOS_REPETIDOS_PRENDER() end
  local antes = #ERRORS
  local ok, e = xpcall(fn, debug.traceback, ...)
  if not ok then NOTE("paso " .. nombre, e) end
  if #ERRORS > antes then
    print("FALLA EN: " .. nombre)
    for i = antes + 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 900)) end
  end
  return #ERRORS == antes
end

function TIEMPO(seg) RATON_ADELANTAR(seg or 1) end
-- Solo el reloj del juego y los OnUpdate, sin correr los temporizadores (que el
-- banco corre todos al instante): para mirar algo que se va solo a su tiempo.
function TIEMPO_CORTO(seg) RATON_ADELANTAR(seg or 0.3, nil, true) end
-- 1.7.2: hasta que Alfa_Rutas termine lo que arma en el fondo (la guía de un oficio, una ruta), con su alTerminar y lo que
-- dejó para el cuadro que sigue. -> false si a los `tope` cuadros (400) sigue.
function ESPERA_FONDO(tope)
  local T = NS_OF("Alfa_Rutas").Tareas
  local quieto = 0
  for _ = 1, tope or 400 do
    TIEMPO_CORTO(0.05)
    quieto = T.Alguna() and 0 or quieto + 1
    if quieto >= 3 then return true end
  end
  return false
end

function PRUEBA_ENTRAR()
  -- 1.5.0 (sin Polestar): sin el motor no hay Alfa.Hidden que tapar; lo oculto es de la base.
  if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
  FIRE_EVENT("PLAYER_LOGIN")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  RUN_TIMERS(10)
  local intro = rawget(_G, "AlfaIntro")
  if intro and intro:IsShown() then intro:Hide() end
  local B = rawget(_G, "AlfaBienvenida")
  if type(B) == "table" and B.Pendiente then B.Pendiente = function() return false end end
  local bv = rawget(_G, "AlfaBienvenidaVentana")
  if bv and bv.Hide then bv:Hide() end
  local Ly = NS_OF("Alfa_Lya")
  if Ly and Ly.UI and Ly.UI.Aplicar then Ly.UI.Aplicar() end
  RUN_TIMERS(5)
  if AVISOS_REPETIDOS_PRENDER then AVISOS_REPETIDOS_PRENDER() end
  print("errores al entrar:", #ERRORS)
  for i = 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 400)) end
end

-- 1.5.8 (banco): el guardián de lo guardado (src/Alfa_Nucleo/Guardado.lua, N.RevisarGuardado): REVISA
-- que nada de lo que Alfa guarda sea algo que el juego no puede guardar (un secreto, una función, un
-- marco, un ciclo, una clave rara, NaN...). Las tablas compartidas no cuentan (el juego las escribe dos
-- veces y no hacen daño). -> la tabla del guardián
function REVISA_GUARDADO(momento)
  local N = rawget(_G, "AlfaNucleo")
  local f = type(N) == "table" and N.RevisarGuardado
  if type(f) ~= "function" then return REVISA(false, "no existe N.RevisarGuardado (src/Alfa_Nucleo/Guardado.lua)") end
  local ok, g = pcall(f)
  if not REVISA(ok and type(g) == "table", "el guardián de lo guardado truena: " .. tostring(g)) then return nil end
  local l = {}
  for i = 1, math.min(#g.problemas, 12) do l[i] = g.problemas[i].tipo .. " " .. g.problemas[i].ruta end
  print(("PRUEBA: lo guardado (%s): %d valores, %d KB, %d problemas"):format(tostring(momento or "ahora"), g.valores,
    math.floor(g.total / 1024 + 0.5), #g.problemas))
  REVISA(#g.problemas == 0, #g.problemas .. " cosas que el juego no puede guardar: " .. table.concat(l, " | "))
  return g
end

function RATON_LIMPIO(momento)
  local p = RATON_BARRIDO(momento or "ahora")
  return REVISA(#p == 0, #p .. " problemas del ratón: " .. table.concat(p, " | ", 1, math.min(#p, 30)))
end

-- 1.7.8 (guardianes, ficha 6): «AVISO REPETIDO». Toxic (14/12, en una mazmorra): «sale un mensaje que dice
-- que algo de lo que tienes se puede abrir ... no para de mandar esa notificación». El freno de Alfa
-- (N.Repeticion, 3 veces) se salta con un botón seguro, prioridad 1 o importante = "siempre", y no cubre lo
-- que dice Lya ni lo que va al chat; el banco no contaba nada. Ahora cuenta, por texto (sin números ni
-- colores), lo que de verdad se ve sin que lo pidas: cada aviso que sale (ALFA_AVISO), cada globo de Lya
-- (UI.Hablar) y cada línea de Alfa en el chat (la salida única de B.LineaChat). PRUEBA_FIN imprime
-- «AVISO REPETIDO <texto> xN» y falla si algo sale más de N.REPETIR_MAX veces (3).
-- Solo vigila donde se pide: BANCO_AVISOS_REPETIDOS=1 (prueba.py corre así las escenas de un día:
-- AVISOS_DIA en tools/prueba.py) o AVISOS_REPETIDOS_VIGILAR = true en la escena. En todas daba falsos: una
-- escena llama a «Empezar la vuelta» diez veces sin clic, y eso para el banco no es «lo pediste».
-- AVISOS_REPETIDOS=ok (cabecera) lo calla en una escena que repite a propósito.
-- Lo que pides tú (o.pedido, un clic de hace 0,5 s, c.pedido de Lya, un /alfa) no cuenta.
-- Avisos y Lya se comparan sin números («Tienes 9 cosas» = «Tienes 17 cosas»); el chat, tal cual.
AVISOS_VISTOS = {}  -- clave -> { n, texto, de }
local avisosPrendido = false
local function normalAviso(s, conNumeros)
  if type(s) ~= "string" or issecretvalue(s) then return "" end
  s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h", ""):gsub("|h", "")
  if not conNumeros then s = s:gsub("%d+", "#") end
  s = s:gsub("%s+", " ")
  return (s:lower():gsub("^%s+", ""):gsub("%s+$", ""))
end
local function anotarAviso(de, titulo, texto)
  local clave = normalAviso(titulo, de == "chat") .. " | " .. normalAviso(texto, de == "chat")
  if clave == " | " then return end
  local v = AVISOS_VISTOS[clave]
  if not v then
    v = { n = 0, texto = (tostring(titulo or "") .. " " .. tostring(texto or "")):sub(1, 140), de = de }
    AVISOS_VISTOS[clave] = v
  end
  v.n = v.n + 1
end
function AVISOS_REPETIDOS_PRENDER()
  if avisosPrendido then return end
  if rawget(_G, "AVISOS_REPETIDOS_VIGILAR") ~= true and not (os and os.getenv and os.getenv("BANCO_AVISOS_REPETIDOS") == "1") then return end
  local N = rawget(_G, "AlfaNucleo")
  if type(N) ~= "table" or type(N.Escuchar) ~= "function" then return end
  avisosPrendido = true
  local function pidio() return N.PidioJugador and N.PidioJugador() and true or false end
  N.Escuchar("ALFA_AVISO", function(o)
    if type(o) ~= "table" or o.pedido == true or o.alfaPedido then return end
    anotarAviso("aviso", o.titulo, o.texto)
  end)
  local Ly = NS_OF and NS_OF("Alfa_Lya")
  local UI = type(Ly) == "table" and Ly.UI
  if type(UI) == "table" and type(UI.Hablar) == "function" then
    local hablar = UI.Hablar
    UI.Hablar = function(c, ...)
      if type(c) == "table" and not c.pedido and not pidio() then anotarAviso("lya", "Lya", c.texto) end
      return hablar(c, ...)
    end
  end
  -- Las líneas de Alfa en el chat: por la salida única (motor/Alfa/Base/Varios.lua, B.LineaChat -> cf:AddMessage).
  -- Sin tocar AlfaBase.LineaChat ni SlashCmdList (hay escenas que revisan que sean los de la base): se mira
  -- AddMessage de las ventanas del chat y quién lo llamó. Lo que sale de un comando (/alfa ...) lo pediste.
  local function deAlfa()
    local info = debug.getinfo(3, "S")
    return info and tostring(info.source):find("Varios%.lua") ~= nil
  end
  local function deComando()
    return tostring(debug.traceback("", 3)):find("Comandos%.lua") ~= nil
  end
  for i = 1, 10 do
    local cf = rawget(_G, "ChatFrame" .. i)
    if type(cf) == "table" and type(cf.AddMessage) == "function" and not cf.alfaBancoCuenta then
      local add = cf.AddMessage
      cf.alfaBancoCuenta = true
      cf.AddMessage = function(self, texto, ...)
        if deAlfa() and not pidio() and not deComando() then anotarAviso("chat", "", texto) end
        return add(self, texto, ...)
      end
    end
  end
end
function AVISOS_REPETIDOS_FIN()
  local tope = 3
  local N = rawget(_G, "AlfaNucleo")
  if type(N) == "table" and tonumber(N.REPETIR_MAX) then tope = N.REPETIR_MAX end
  local ok = os and os.getenv and os.getenv("AVISOS_REPETIDOS") == "ok"
  local lista = {}
  for _, v in pairs(AVISOS_VISTOS) do if v.n > tope then lista[#lista + 1] = v end end
  table.sort(lista, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.texto < b.texto end)
  for i = 1, math.min(#lista, 15) do
    local v = lista[i]
    print(("AVISO REPETIDO (%s) %s x%d"):format(v.de, v.texto, v.n))
  end
  if #lista > 0 and not ok then
    REVISA(false, ("%d avisos se repiten más de %d veces sin que los pidas (AVISO REPETIDO arriba; si es a propósito, "
      .. "«-- banco: AVISOS_REPETIDOS=ok» en la cabecera de la escena)"):format(#lista, tope))
  end
end

-- (n: los pasos de una escena vieja que los cuenta con su propio step(); sin él,
-- la línea decía «0 pasos» aunque la escena sí corría)
function PRUEBA_FIN(nombre, n)
  -- 1.5.8 (banco, analisis-guardado.md B): con BANCO_REVISA_GUARDADO=1 (tools/prueba.py lo pone en
  -- las escenas largas), el guardián de lo guardado al final.
  if os and os.getenv and os.getenv("BANCO_REVISA_GUARDADO") and REVISA_GUARDADO then REVISA_GUARDADO("al final") end
  -- 1.5.6 (C4): con BANCO_PELEA=azar (api.lua), cuántas veces entró y salió de pelea.
  if rawget(_G, "PELEA_AZAR") then
    if PELEA_AZAR_FIN then PELEA_AZAR_FIN() end
    print(("PRUEBA: pelea al azar, %d entradas y salidas, %d avisos, %d bloqueos"):format(PELEA_CAMBIOS or 0,
      PELEA_AVISOS or 0, #(rawget(_G, "BLOQUEOS_BANCO") or {})))
  end
  if AVISOS_REPETIDOS_FIN then AVISOS_REPETIDOS_FIN() end
  -- 1.8.3 (mejora 48): lo que nunca debe pasar, en todas las escenas (tools/banco/nunca.lua).
  if NUNCA_FIN then NUNCA_FIN(nombre) end
  print(("PRUEBA: %s, %d pasos, %d errores"):format(tostring(nombre or area), tonumber(n) or pasos, #ERRORS))
  print("errors: " .. #ERRORS)
end
-- 1.4.3 (calidad, tools/lenguas.py): el string.format del juego acepta huecos
-- con su posición («%2$d»), que usan las traducciones del motor en coreano y
-- chino; el Lua 5.1 del banco no. Solo con BANCO_FORMATO_POSICIONAL=1 (lo pone
-- tools/lenguas.py): las demás escenas siguen igual.
if os and os.getenv and os.getenv("BANCO_FORMATO_POSICIONAL") then
  local fmt = string.format
  local function posicional(f, ...)
    if type(f) ~= "string" or not f:find("%%%d+%$") then return fmt(f, ...) end
    local args = { ... }
    local out = f:gsub("%%(%d+)%$([-+ #0]*%d*%.?%d*[%a])", function(n, spec) return fmt("%" .. spec, args[tonumber(n)]) end)
    return out
  end
  string.format = posicional
  format = posicional
end

-- 1.5.0 (puente): el motor de guías propio simulado, para las pruebas que
-- antes simulaban el del motor (A.Engine). Lo que leen Hoy, Lya, La Jauría y
-- la Bienvenida por N.Guia (src/Alfa_Nucleo/Guia.lua):
--   local G = GUIA_FALSA({ id, titulo, pasos = { paso, ... }, vivo = i | nil,
--     indice = i, hechos = n, total = n, quiere = { [qid] = true }, lista = { ficha, ... } })
--   CON(_G, { AlfaGuia = G }, function() ... end)
-- paso = { texto, tipo, estado, metas = { { tipo, texto, estado, plegada } }, actual }
function GUIA_FALSA(o)
  o = o or {}
  local G = {}
  function G.Actual()
    if not o.id then return nil end
    return { id = o.id, titulo = o.titulo or o.id, total = o.total or #(o.pasos or {}) }
  end
  -- (como el de verdad, MotorPasos.lua: cada paso sabe su número, index)
  local function paso(i)
    local p = (o.pasos or {})[i]
    if type(p) == "table" and p.index == nil then p.index = i end
    return p
  end
  function G.PasoVivo()
    if not (o.id and o.vivo) then return nil end
    return o.vivo, paso(o.vivo)
  end
  function G.Vista(i) return paso(i) end
  function G.Indice() return o.indice or o.vivo end
  function G.Total() return o.total or #(o.pasos or {}) end
  function G.Avance()
    if not o.id then return 0, 0 end
    return o.hechos or 0, o.total or #(o.pasos or {})
  end
  function G.QuiereMision(q) return (o.quiere or {})[q] == true end
  function G.Lista() return o.lista or {} end
  G.datos = o
  return G
end

-- Cambia campos de una tabla mientras corre fn y los devuelve después
-- (CON_NADA quita el campo).
CON_NADA = {}
function CON(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do
    antes[k] = { v = rawget(t, k) }
    if v == CON_NADA then rawset(t, k, nil) else rawset(t, k, v) end
  end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e, 0) end
end

-- 1.5.0 (oleada 3, puente): los raros del motor si sigue cargado; si no, los
-- de Alfa con los nombres de antes (la tarjeta es AlfaBase.Tarjeta y el olfato,
-- AlfaRaros). Las pruebas viejas que leían ns.Rares usan esto.
function RAROS_MOTOR()
  local ns = NS_OF("Alfa")
  if type(ns.Rares) == "table" and ns.Rares.Toast then return ns.Rares end
  local B, R = rawget(_G, "AlfaBase"), rawget(_G, "AlfaRaros")
  local Tj = type(B) == "table" and B.Tarjeta or nil
  local t = {}
  if type(R) == "table" then t.FOUNDER, t.IsFounder, t.Nearby = R.FUNDADOR, R.EsFundador, R.Cerca end
  if Tj then
    t.Toast = setmetatable({ Show = Tj.Mostrar, Hide = Tj.Ocultar, Facts = Tj.Datos, Distance = Tj.Distancia,
      TargetMacro = Tj.Macro, Current = Tj.Actual }, { __index = function(_, k)
        if k == "frame" then return Tj.marco elseif k == "secure" then return Tj.seguro end
      end })
  end
  return t
end

-- 1.5.0 (oleada 3, D): una parte de una prueba vieja que probaba algo del motor que ya
-- no existe a propósito (Alfa sin Polestar). Se dice en la salida, con lo que lo cubre ahora
-- (docs/notas-1.5.0/oleada3-D.md, «Escenas retiradas»). Nunca para tapar un error de Alfa.
function CON_MOTOR() return PY_ADDON_EXISTS("Alfa_Codex") ~= "" end
function RETIRADO(que, cubre)
  print(("RETIRADO 1.5.0: %s%s"):format(tostring(que), cubre and (" (lo cubre: " .. tostring(cubre) .. ")") or ""))
end

-- 1.7.0 (R8): Alfa recuerda lo que entregaste en la sesión (N.Cliente.Entregadas). Una escena que empieza otro
-- mundo, u otro personaje, sin recargar la interfaz (en el juego no pasa) lo olvida con esto.
function OLVIDAR_ENTREGADAS()
  local C = type(AlfaBase) == "table" and AlfaBase.Cliente
  for q in pairs(C and C.Entregadas or {}) do C.Entregadas[q] = nil end
  -- (y la lista del juego que el motor de guías guarda: solo la relee al entregar otra)
  local Ru = NS_OF("Alfa_Rutas")
  if Ru and Ru.GuiaP and Ru.GuiaP.OlvidarCompletas then Ru.GuiaP.OlvidarCompletas() end
end

-- 1.5.6 (R8): la posición del jugador una vez por cuadro (motor/Alfa/Base/Cliente.lua,
-- N.MiPosicion) y UnitPosition afuera de instancias. En el banco las escenas mueven al
-- jugador sin mover NOW, así que está apagado salvo BANCO_POSICION_CUADRO (global o
-- variable de entorno). Quien lo prenda avanza NOW en cada cuadro.
if os and os.getenv and os.getenv("BANCO_POSICION_CUADRO") then BANCO_POSICION_CUADRO = true end

---------------------------------------------------------------------------
-- 1.5.8 (equipo 7, banco): que el banco vea lo que Toxic ve en el juego.
-- El jugador camina cuadro a cuadro (a pie o montado, a 30 o 60 cuadros/s) con el reloj
-- fiel, se vive la ventana de entrada (entrar, /reload, bajar de un barco), juega de la
-- Alianza o de la Horda, y en cada cuadro se mide la flecha contra su camino y contra lo
-- que dibujan la línea del mapa y el minimapa. Contrato: docs/notas-1.5.8/banco.md.
---------------------------------------------------------------------------
VEL_PIE, VEL_MONTADO = 7, 11.2
do
local sqrt, floor, abs, max, min, pi = math.sqrt, math.floor, math.abs, math.max, math.min, math.pi
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local format = string.format

local function V() return rawget(_G, "AlfaNucleo") and AlfaNucleo.Viaje end
local function VP() local v = V() return v and v._p end

---------------------------------------------------------------------------
-- Geometría (yardas del mundo; polilíneas planas {x1, y1, x2, y2, ...})
---------------------------------------------------------------------------
function LARGO(pts)
  local s = 0
  if type(pts) ~= "table" then return 0 end
  for k = 1, #pts - 3, 2 do s = s + sqrt((pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2) end
  return s
end
function RECTA(a, b) return sqrt((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2) end
-- La diferencia entre dos rumbos (rad), en grados (0-180)
function DIF_ANGULO(a, b)
  if not (a and b) then return nil end
  return abs(((a - b + pi) % (2 * pi)) - pi) * 180 / pi
end

-- La proyección de (x, y) sobre la polilínea: -> k (el tramo pts[k], pts[k+1] -> pts[k+2]), qx, qy,
-- distancia, avance (yardas desde el inicio hasta la proyección)
local function proyeccion(pts, x, y)
  local mejor, md, mq1, mq2, mav
  local acc = 0
  for k = 1, #pts - 3, 2 do
    local ax, ay, bx, by = pts[k], pts[k + 1], pts[k + 2], pts[k + 3]
    local vx, vy = bx - ax, by - ay
    local l2 = vx * vx + vy * vy
    local t = l2 > 0 and max(0, min(1, ((x - ax) * vx + (y - ay) * vy) / l2)) or 0
    local qx, qy = ax + vx * t, ay + vy * t
    local d = (qx - x) ^ 2 + (qy - y) ^ 2
    if not md or d < md then mejor, md, mq1, mq2, mav = k, d, qx, qy, acc + sqrt(l2) * t end
    acc = acc + sqrt(l2)
  end
  if not mejor then
    if #pts >= 2 then return 1, pts[1], pts[2], sqrt((pts[1] - x) ^ 2 + (pts[2] - y) ^ 2), 0 end
    return nil
  end
  return mejor, mq1, mq2, sqrt(md), mav
end
PROYECCION = proyeccion

-- El punto de la polilínea `adelante` yardas más allá de la proyección (k, qx, qy) -> x, y
local function masAlla(pts, k, qx, qy, adelante)
  local resto, x, y = adelante, qx, qy
  while k <= #pts - 3 do
    local bx, by = pts[k + 2], pts[k + 3]
    local l = sqrt((bx - x) ^ 2 + (by - y) ^ 2)
    if l >= resto and l > 0 then return x + (bx - x) * resto / l, y + (by - y) * resto / l end
    resto = resto - l
    x, y = bx, by
    k = k + 2
  end
  return x, y
end

-- Lo que queda de la polilínea desde tu proyección (una copia, de la proyección al final)
function RESTO_DESDE(pts, x, y)
  local k, qx, qy = proyeccion(pts, x, y)
  if not k then return nil end
  local out = { qx, qy }
  for i = k + 2, #pts - 1, 2 do out[#out + 1] = pts[i] out[#out + 1] = pts[i + 1] end
  return out
end

-- La flecha (rumbo, rad) contra el sentido de la ruta en tu proyección: -> grados (0 adelante,
-- 90 de vuelta a la ruta, 180 para atrás), yardas a la ruta, lo que falta por ella
function CONTRA_RUTA(pts, x, y, rumbo)
  if type(pts) ~= "table" or #pts < 4 or not rumbo then return nil end
  local k, qx, qy, d, av = proyeccion(pts, x, y)
  if not k then return nil end
  -- (el sentido de la ruta: de tu proyección a 20 yd más adelante, para no saltar en cada esquina)
  local ax, ay = masAlla(pts, k, qx, qy, 20)
  local dn, dw = ax - qx, ay - qy
  if dn == 0 and dw == 0 then return nil, d, LARGO(pts) - av end
  return DIF_ANGULO(rumbo, atan2(dw, dn)), d, LARGO(pts) - av
end

-- ¿Qué parte de la polilínea `a` (muestreada cada `paso` yd) queda a <= tol yd de la polilínea `b`? -> 0..1
-- (con una rejilla de 40 yd para `b`: las rutas largas tienen cientos de puntos)
local CELDA = 40
-- La rejilla de la polilínea b -> cerca(x, y): ¿(x, y) está a <= tol yd de b?
local function rejilla(b, tol)
  if type(b) ~= "table" or #b < 2 then return function() return false end end
  local rej = {}
  local function meter(cx, cy, k)
    local key = cx * 100003 + cy
    local l = rej[key]
    if not l then l = {} rej[key] = l end
    l[#l + 1] = k
  end
  if #b < 4 then
    for cx = floor((b[1] - tol) / CELDA), floor((b[1] + tol) / CELDA) do
      for cy = floor((b[2] - tol) / CELDA), floor((b[2] + tol) / CELDA) do meter(cx, cy, -1) end
    end
  end
  for k = 1, #b - 3, 2 do
    local x0, x1 = min(b[k], b[k + 2]) - tol, max(b[k], b[k + 2]) + tol
    local y0, y1 = min(b[k + 1], b[k + 3]) - tol, max(b[k + 1], b[k + 3]) + tol
    for cx = floor(x0 / CELDA), floor(x1 / CELDA) do
      for cy = floor(y0 / CELDA), floor(y1 / CELDA) do meter(cx, cy, k) end
    end
  end
  local function cerca(x, y)
    local l = rej[floor(x / CELDA) * 100003 + floor(y / CELDA)]
    if not l then return false end
    for i = 1, #l do
      local k = l[i]
      local d
      if k < 0 then
        d = sqrt((b[1] - x) ^ 2 + (b[2] - y) ^ 2)
      else
        local ax, ay, bx, by = b[k], b[k + 1], b[k + 2], b[k + 3]
        local vx, vy = bx - ax, by - ay
        local l2 = vx * vx + vy * vy
        local t = l2 > 0 and max(0, min(1, ((x - ax) * vx + (y - ay) * vy) / l2)) or 0
        d = sqrt((ax + vx * t - x) ^ 2 + (ay + vy * t - y) ^ 2)
      end
      if d <= tol then return true end
    end
    return false
  end
  return cerca
end
REJILLA = rejilla
function CERCA_DE(a, b, tol, paso)
  if type(a) ~= "table" or #a < 2 then return 1 end
  if type(b) ~= "table" or #b < 2 then return 0 end
  tol, paso = tol or 15, paso or 10
  local cerca = rejilla(b, tol)
  local si, total = 0, 0
  local function probar(x, y) total = total + 1 if cerca(x, y) then si = si + 1 end end
  probar(a[1], a[2])
  for k = 1, #a - 3, 2 do
    local ax, ay, bx, by = a[k], a[k + 1], a[k + 2], a[k + 3]
    local l = sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
    local n = max(1, floor(l / paso))
    for i = 1, n do probar(ax + (bx - ax) * i / n, ay + (by - ay) * i / n) end
  end
  return total > 0 and si / total or 1
end

---------------------------------------------------------------------------
-- Lo que dice y sigue la flecha, y lo que dibujan los mapas
---------------------------------------------------------------------------
-- -> est, yardas, rumbo (rad: 0 = norte, + hacia el oeste, como GetPlayerFacing), medido, norte, oeste
-- (V.Muestra(): lo mismo que pide la flecha en su OnUpdate; pedirla otra vez en el cuadro no cambia nada)
function FLECHA()
  local v = V()
  if not (v and v.Muestra) then return nil end
  local est, yd, _, dn, dw, medido = v.Muestra()
  local rumbo
  if type(dn) == "number" and type(dw) == "number" and (dn ~= 0 or dw ~= 0) then rumbo = atan2(dw, dn) end
  return est, yd, rumbo, medido and true or false, dn, dw
end

-- El camino que sigue la flecha: { pts, fuente, version } | nil (sin camino: derecho).
-- V.Geometria() es el contrato con el equipo 3 (1.5.8); sin ella, el de la 1.5.7 (S.camino).
function FLECHA_CAMINO()
  local v = V()
  if not v then return nil end
  local g = rawget(v, "CaminoFlecha") or rawget(v, "Geometria")
  if type(g) == "function" then
    local ok, r = pcall(g)
    if ok then
      if type(r) == "table" and type(r.pts) == "table" and #r.pts >= 4 then return r end
      return nil
    end
  end
  local S = VP() and VP().S
  local ca = S and S.camino
  if not (type(ca) == "table" and type(ca.pts) == "table" and #ca.pts >= 4) then return nil end
  local p = ca.pts
  return { pts = p, fuente = ca.fuente or "?", fuera = ca.fuera,
    version = format("%s:%d:%.0f:%.0f", tostring(p), #p, p[#p - 1] or 0, p[3] or 0) }
end

-- La línea de la ruta (Trayecto.Caminos: lo que dibujan el mapa de Alfa, el del juego y el minimapa):
-- -> { pts (el primer tramo que no es «después», en yardas del mundo), kind, todos (yd de todos) } | nil
function LINEA_MAPA()
  local Mu = NS_OF("Alfa_Mundo")
  local Tr = Mu and Mu.Trayecto
  if not (Tr and Tr.Caminos) then return nil end
  local ok, lst = pcall(Tr.Caminos)
  if not (ok and type(lst) == "table") then return nil end
  local p
  for _, x in ipairs(lst) do if not x.later then p = x break end end
  p = p or lst[1]
  if not p then return nil end
  local pts = {}
  for i = 1, p.n or #(p.x or {}) do pts[#pts + 1] = p.x[i] pts[#pts + 1] = p.y[i] end
  local todos, despues = 0, {}
  for _, x in ipairs(lst) do
    local q = {}
    for i = 1, x.n or #(x.x or {}) do q[#q + 1] = x.x[i] q[#q + 1] = x.y[i] end
    todos = todos + LARGO(q)
    if x ~= p then despues[#despues + 1] = q end
  end
  return { pts = pts, kind = p.kind, todos = todos, despues = despues }
end

-- Lo que el minimapa DIBUJÓ (LineaJuego: sus líneas o sus puntos, en píxeles desde el centro),
-- pasado al mundo al revés de Pines.Proyectar. -> piezas ({ x1, y1, x2, y2 } o { x, y }), n, radio | nil
function LINEA_MINIMAPA()
  local Mu = NS_OF("Alfa_Mundo")
  local Lj = Mu and Mu.LineaJuego
  local d = Lj and Lj.Mini and Lj.Mini()
  local Pn = AlfaNucleo and AlfaNucleo.Pines
  local mm = rawget(_G, "Minimap")
  if not (d and Pn and Pn.VistaMinimapa and mm) or not d:IsShown() then return nil end
  local radio, giro = Pn.VistaMinimapa()
  local mitad = (mm:GetWidth() or 140) / 2
  local _, px, py = AlfaNucleo.Cliente.MiPosicionMundo()
  if not (radio and px) then return nil end
  local k = mitad / radio
  local function alMundo(x, y)
    if giro then
      local co, s = math.cos(giro), math.sin(giro)
      x, y = co * x - s * y, s * x + co * y
    end
    return px + y / k, py - x / k
  end
  local out = {}
  for i = 1, d.uL or 0 do
    local l = d.lineas[i]
    if l and l:IsShown() and l._ini and l._fin then
      local a, b = alMundo(l._ini[3], l._ini[4])
      local e, f = alMundo(l._fin[3], l._fin[4])
      out[#out + 1] = { a, b, e, f }
    end
  end
  for i = 1, d.uP or 0 do
    local t = d.puntos[i]
    local p = t and t:IsShown() and t._points and t._points[1]
    if p then
      local a, b = alMundo(p[4], p[5])
      out[#out + 1] = { a, b }
    end
  end
  if #out == 0 then return nil end
  return out, #out, radio
end

-- Las piezas de LINEA_MINIMAPA como puntos sueltos (cada 5 yd) -> lista plana
local function puntosMini(piezas)
  local out = {}
  for _, p in ipairs(piezas) do
    if #p == 2 then
      out[#out + 1] = p[1] out[#out + 1] = p[2]
    else
      local l = sqrt((p[3] - p[1]) ^ 2 + (p[4] - p[2]) ^ 2)
      local n = max(1, floor(l / 5))
      for i = 0, n do
        out[#out + 1] = p[1] + (p[3] - p[1]) * i / n
        out[#out + 1] = p[2] + (p[4] - p[2]) * i / n
      end
    end
  end
  return out
end

-- ¿Qué parte de unos puntos sueltos queda a <= tol yd de la polilínea b? -> 0..1
local function puntosCerca(puntos, b, tol)
  if #puntos == 0 then return 1 end
  local cerca = rejilla(b, tol)
  local si = 0
  for i = 1, #puntos - 1, 2 do
    if cerca(puntos[i], puntos[i + 1]) then si = si + 1 end
  end
  return si / (#puntos / 2)
end

-- La línea contra la flecha: -> "igual" | "recta" | "otra" | "nada", detalle
--   igual  la flecha sigue un camino y la línea es ese camino (de tu proyección al final, ida y vuelta)
--   recta  la flecha va derecho (sin camino) y la línea no inventa (nada, o recta a donde va)
--   otra   lo demás (otro camino: la red de los bots, uno viejo...)
--   nada   la flecha sigue un camino y la línea no dibuja nada
local TOL_LINEA = 15
-- (la flecha «sigue» un camino solo si no es la recta: buscando, la línea puede no dibujar nada)
local function conCamino(fc) return fc and fc.pts and #fc.pts >= 4 and fc.fuente ~= "recta" end
function COMPARAR_LINEA(fc, linea, x, y, hacia)
  local lp = linea and linea.pts
  if not conCamino(fc) then
    if not lp or #lp < 4 then return "recta", "sin línea" end
    local resto = RESTO_DESDE(lp, x, y) or lp
    if #resto <= 6 then return "recta", "línea de 3 puntos o menos" end
    if hacia then
      local f = CERCA_DE(resto, { x, y, hacia.wx, hacia.wy }, 30)
      if f >= 0.9 then return "recta", format("línea recta (%.0f%%)", f * 100) end
    end
    return "otra", format("la flecha va derecho y la línea dibuja %d puntos, %.0f yd", #lp / 2, LARGO(lp))
  end
  if not lp or #lp < 4 then return "nada", "la flecha sigue un camino y la línea no dibuja nada" end
  local rf = RESTO_DESDE(fc.pts, x, y)
  local rl = RESTO_DESDE(lp, x, y)
  local a = CERCA_DE(rf, rl, TOL_LINEA)
  local b = CERCA_DE(rl, rf, TOL_LINEA)
  if a >= 0.95 and b >= 0.95 then return "igual", format("%.0f%%/%.0f%%", a * 100, b * 100) end
  return "otra", format("flecha %.0f yd (%s), en la línea el %.0f%%; línea %.0f yd, en la flecha el %.0f%%", LARGO(rf),
    tostring(fc.fuente), a * 100, LARGO(rl), b * 100)
end

-- 1.5.9 (banco): el camino de la flecha como lo dibujan sus líneas (Trayecto.Avance y LineaJuego: «de ti al punto
-- que sigue, y de ahí en adelante»): de ti RECTO al punto `fc.sigue` (el que sigue a tu proyección o, en campo
-- abierto, a la vista recta de la flecha: hasta 150 yd adelante) y de ahí el camino. Ese primer tramo recto es parte
-- del camino de la flecha (es a donde apunta); la 1.5.8 lo contaba como «otra» (27 de 90 muestras a 30 yd del
-- camino en prueba_158_desvio a). Sin `sigue` (la flecha de antes), el camino desde tu proyección. -> polilínea
function CAMINO_DIBUJADO(fc, x, y)
  local pts = fc and fc.pts
  if type(pts) ~= "table" or #pts < 4 then return {} end
  local k = tonumber(fc.sigue)
  if not k or k < 1 or 2 * k > #pts then return RESTO_DESDE(pts, x, y) or {} end
  local out = { x, y }
  for i = 2 * k - 1, #pts do out[#out + 1] = pts[i] end
  return out
end

-- Lo que dibujó el minimapa contra la flecha (solo lo que cabe en el minimapa). Mismos estados.
-- 1.5.9 (banco): contra CAMINO_DIBUJADO (con el tramo recto de ti al punto que sigue), no solo contra los
-- puntos del camino: lo dibujado vale si está sobre el camino de la flecha o sobre ese tramo, y lo que cabe en
-- el minimapa de ese camino (el tramo incluido) tiene que estar dibujado. Sigue siendo «otra» si dibuja otro
-- camino, uno viejo, la recta a la meta o solo un pedazo (prueba_159_banco.lua).
-- `recientes` (opcional): otros `sigue` del MISMO camino (misma versión) que la flecha tuvo hace un momento. El
-- minimapa se redibuja cada 1/15 s y solo si te moviste 1 yd (LineaJuego.lua, INTERVALO y MOVIDO2): a pie va
-- hasta ~0,2 s detrás cuando la vista de la flecha salta a otro punto del mismo camino, y la muestra del banco
-- mueve al seguidor justo antes de comparar. Un camino nuevo (otra versión) no tiene esa holgura: se dibuja en el
-- mismo cuadro (Lj.Redibujar, prueba_158_navegacion paso 3).
local function cubreMini(pts, rf, x, y, lim)
  local muestras = {}
  for k = 1, #rf - 3, 2 do
    local l = sqrt((rf[k + 2] - rf[k]) ^ 2 + (rf[k + 3] - rf[k + 1]) ^ 2)
    local m = max(1, floor(l / 10))
    for i = 0, m - 1 do
      local mx, my = rf[k] + (rf[k + 2] - rf[k]) * i / m, rf[k + 1] + (rf[k + 3] - rf[k + 1]) * i / m
      if (mx - x) ^ 2 + (my - y) ^ 2 <= lim * lim then muestras[#muestras + 1] = mx muestras[#muestras + 1] = my end
    end
  end
  if #muestras < 2 then return 1 end
  -- (los puntos dibujados en celdas de 20 yd: cada muestra mira su celda y las 8 de al lado)
  local cel = {}
  for j = 1, #pts - 1, 2 do
    local key = floor(pts[j] / 20) * 100003 + floor(pts[j + 1] / 20)
    local l = cel[key]
    if not l then l = {} cel[key] = l end
    l[#l + 1] = j
  end
  local si = 0
  for i = 1, #muestras - 1, 2 do
    local mx, my = muestras[i], muestras[i + 1]
    local cx, cy, ok = floor(mx / 20), floor(my / 20), false
    for ax = cx - 1, cx + 1 do
      for ay = cy - 1, cy + 1 do
        local l = not ok and cel[ax * 100003 + ay]
        if l then
          for _, j in ipairs(l) do
            if (pts[j] - mx) ^ 2 + (pts[j + 1] - my) ^ 2 <= 400 then ok = true break end
          end
        end
      end
    end
    if ok then si = si + 1 end
  end
  return si / (#muestras / 2)
end

function COMPARAR_MINIMAPA(fc, x, y, hacia, despues, recientes)
  local piezas, n, radio = LINEA_MINIMAPA()
  if not conCamino(fc) then
    if not piezas then return "recta", "sin línea" end
    local pts = puntosMini(piezas)
    if hacia and puntosCerca(pts, { x, y, hacia.wx, hacia.wy }, 30) >= 0.9 then return "recta", "recta" end
    return "otra", format("la flecha va derecho y el minimapa dibuja %d pedazos", n)
  end
  if not piezas then return "nada", "el minimapa no dibuja nada" end
  local pts = puntosMini(piezas)
  local lim = (radio or 150) * 0.8
  -- (el `sigue` de ahora primero; luego los de hace un momento, del mismo camino)
  local candidatos = { fc.sigue or false }
  for _, k in ipairs(recientes or {}) do
    if k ~= fc.sigue then candidatos[#candidatos + 1] = k end
  end
  local primero
  for _, k in ipairs(candidatos) do
    local dib = CAMINO_DIBUJADO({ pts = fc.pts, sigue = k or nil }, x, y)
    -- (lo dibujado, ¿sobre el camino de la flecha o su tramo recto? Lo de los tramos que siguen, el vuelo o el
    -- barco, también vale: es el plan)
    local rejas = { rejilla(fc.pts, 20), rejilla(dib, 20) }
    for _, q in ipairs(despues or {}) do rejas[#rejas + 1] = rejilla(q, 20) end
    local si = 0
    for i = 1, #pts - 1, 2 do
      for _, cerca in ipairs(rejas) do
        if cerca(pts[i], pts[i + 1]) then si = si + 1 break end
      end
    end
    local a = si / max(1, #pts / 2)
    -- (lo del camino de la flecha que cabe en el minimapa, ¿está dibujado? Desde ti: el tramo recto incluido)
    local b = cubreMini(pts, dib, x, y, lim)
    if a >= 0.9 and b >= 0.8 then
      return "igual", format("%.0f%%/%.0f%%%s", a * 100, b * 100, k ~= fc.sigue and " (el punto que seguía hace un momento)" or "")
    end
    primero = primero or format("lo dibujado sobre el camino de la flecha: %.0f%%; el camino dibujado: %.0f%%", a * 100, b * 100)
  end
  return "otra", primero
end

-- Las búsquedas de la flecha: -> empezadas, halladas, dejadas (las que se tiraron sin terminar)
-- El banco anota cada búsqueda que ve pasar por V.SenderosMedidas().ultima (una vez por cuadro) y cuenta
-- las que acabaron «dejada» (la 1.5.7 así marca la que tira al empezar otra; el buscador de la 1.5.8, la
-- de un destino soltado a medias). Una que sigue corriendo junto a otra (el buscador nuevo puede llevar
-- varias) no cuenta mientras no la tiren.
-- También cuenta como tirada la que no había terminado cuando empezó otra al MISMO destino (la 1.5.7 la
-- reemplazaba así; el buscador de la 1.5.8 no empieza otra al mismo destino mientras una corre).
local busq = { vista = nil, lista = {}, tiradas = {} }
local function mismoDestino(a, b)
  return tonumber(a.x2) and tonumber(b.x2) and math.abs(a.x2 - b.x2) < 1 and math.abs(a.y2 - b.y2) < 1
end
local function seguirBusquedas()
  local v = V()
  local m = v and v.SenderosMedidas and v.SenderosMedidas()
  if type(m) ~= "table" then return end
  local u = m.ultima
  if u ~= busq.vista then
    busq.vista = u
    if type(u) == "table" then
      for _, b in ipairs(busq.lista) do
        if not b.hecha and not busq.tiradas[b] and mismoDestino(b, u) then busq.tiradas[b] = true end
      end
      busq.lista[#busq.lista + 1] = u
    end
  end
end
SEGUIR_BUSQUEDAS = seguirBusquedas
function BUSQUEDAS()
  seguirBusquedas()
  local v = V()
  local m = v and v.SenderosMedidas and v.SenderosMedidas() or {}
  local vistas = 0
  for _, b in ipairs(busq.lista) do if b.motivo == "dejada" or busq.tiradas[b] then vistas = vistas + 1 end end
  -- (lo que cuenta el buscador, o lo que vio el banco: lo más)
  local dej = tonumber(m.dejadas) or tonumber(m.tiradas) or 0
  if vistas > dej then dej = vistas end
  return m.buscadas or 0, m.halladas or 0, dej
end

-- El camino entero de los Senderos, sin cuadros (como las herramientas): -> pts (copia), yardas | nil, motivo.
-- Olvida lo buscado (la flecha busca sola después).
function CAMINO_BUENO(desde, meta)
  local v, p = V(), VP()
  if not (v and p and v.Sendero) then return nil, "sinViaje" end
  local antes = p.sincrono
  p.sincrono = true
  local ok, pts, yd = pcall(v.Sendero, desde.c, desde.wx, desde.wy, meta.wx, meta.wy, nil, nil, meta.z)
  p.sincrono = antes
  if p.Senderos and p.Senderos.Olvidar then p.Senderos.Olvidar(true) end
  if not ok then error(pts, 0) end
  if type(pts) ~= "table" then return nil, yd end
  local out = {}
  for i = 1, #pts do out[i] = pts[i] end
  return out, LARGO(out)
end

-- Las muestras de la flecha (cam.m.flechaT, una cada 0,1 s) contra una ruta: -> segundos con la flecha
-- a más de `grados` (de fábrica 90) del sentido de la ruta en tu proyección
function SEGUNDOS_MAL(muestras, ruta, grados)
  local s = 0
  for _, x in ipairs(muestras or {}) do
    local g = x.est == "travel" and x.rumbo and CONTRA_RUTA(ruta, x.x, x.y, x.rumbo)
    if g and g > (grados or 90) then s = s + 0.1 end
  end
  return s
end

-- Entre dos casos de una misma prueba: suelta el destino y olvida lo buscado (como si llevaras
-- un rato sin flecha). Lo cargado (las franjas del mapa a pie) se queda, como en el juego.
function OLVIDAR_CAMINOS()
  local v, p = V(), VP()
  if v and v.Soltar then pcall(v.Soltar) end
  if v and type(rawget(v, "OlvidarCaminos")) == "function" then pcall(v.OlvidarCaminos)
  elseif p and p.Senderos and p.Senderos.Olvidar then pcall(p.Senderos.Olvidar, true) end
  RUN_TIMERS(3)
end

-- 1.5.9 (banco): el reloj del buscador CONTADO, sin azar. Con el reloj fiel, cuántos nodos busca la flecha en sus
-- 3 ms depende de la PC y de lo ocupada que esté: el camino rehecho desde ti llega uno o dos cuadros antes o después
-- y lo que depende de ese cuadro sale «a veces» (prueba_158_desvio a: 1 vez en ~12; con la máquina ocupada, 8 de 21).
-- RELOJ_CONTADO(ms) pone el reloj de los presupuestos del mapa a pie (P.Reloj de Viaje.lua: Buscador, Senderos,
-- Puertas) a sumar `ms` cada vez que se mira: los mismos nodos por cuadro en cualquier PC. Cambiar `ms` mueve el
-- cuadro en que llega cada búsqueda (así una prueba recorre varios a propósito, prueba_158_desvio a2). Lo demás de
-- Alfa sigue con el reloj fiel. -> una función que devuelve el reloj de antes. Solo para lo que no mide segundos.
function RELOJ_CONTADO(ms)
  local p = VP()
  if not p then return function() end end
  local antes = rawget(p, "Reloj")
  local cuenta = 0
  ms = tonumber(ms) or 0.01
  p.Reloj = function() cuenta = cuenta + ms return cuenta end
  return function() p.Reloj = antes end
end

---------------------------------------------------------------------------
-- El personaje
---------------------------------------------------------------------------
local RAZAS = {
  Humano = { "Humano", "Human", 1 }, Orco = { "Orco", "Orc", 2 }, Enano = { "Enano", "Dwarf", 3 },
  ElfoNoche = { "Elfo de la noche", "NightElf", 4 }, NoMuerto = { "No-muerto", "Scourge", 5 },
  Tauren = { "Tauren", "Tauren", 6 }, Gnomo = { "Gnomo", "Gnome", 7 }, Trol = { "Trol", "Troll", 8 },
}
local CLASES = { WARRIOR = { "Guerrero", 1 }, PALADIN = { "Paladín", 2 }, HUNTER = { "Cazador", 3 }, ROGUE = { "Pícaro", 4 },
  PRIEST = { "Sacerdote", 5 }, SHAMAN = { "Chamán", 7 }, MAGE = { "Mago", 8 }, WARLOCK = { "Brujo", 9 }, DRUID = { "Druida", 11 } }

-- o = { bando = "Alianza" | "Horda", raza, clase, nivel, oficios = { [línea] = { rango, tope } }, vuelos = { nodos },
--       piedra = { c, wx, wy, nombre } }. Antes de entrar (ENTRAR_FIEL / PRUEBA_ENTRAR).
function JUGADOR(o)
  o = o or {}
  local alianza = (o.bando or "Horda") == "Alianza"
  local raza = RAZAS[o.raza or (alianza and "Humano" or "Orco")] or RAZAS.Humano
  local clase = o.clase or "WARRIOR"
  local cl = CLASES[clase] or CLASES.WARRIOR
  local nivel = tonumber(o.nivel) or 23
  local fg, ra, ucl, ul = UnitFactionGroup, UnitRace, UnitClass, UnitLevel
  local function yo(u) return u == nil or u == "player" end
  UnitFactionGroup = function(u, ...) if yo(u) then return alianza and "Alliance" or "Horde", alianza and "Alianza" or "Horda" end return fg(u, ...) end
  UnitRace = function(u, ...) if yo(u) then return raza[1], raza[2], raza[3] end return ra(u, ...) end
  UnitClass = function(u, ...) if yo(u) then return cl[1], clase, cl[2] end return ucl(u, ...) end
  UnitClassBase = function() return clase, cl[2] end
  UnitLevel = function(u, ...) if yo(u) then return nivel end return ul(u, ...) end
  UnitEffectiveLevel = UnitLevel
  if o.oficios then
    C_SkillInfo = rawget(_G, "C_SkillInfo") or {}
    local antes = C_SkillInfo.GetSkillLineInfoByID
    C_SkillInfo.GetSkillLineInfoByID = function(id, ...)
      local h = o.oficios[id]
      if h then return { rank = h[1], maxRank = h[2], isHeader = false, name = "L" .. tostring(id) } end
      if type(antes) == "function" then return antes(id, ...) end
      return nil
    end
  end
  if type(rawget(_G, "AlfaCharDB")) ~= "table" then AlfaCharDB = {} end
  if type(AlfaCharDB.alfaViaje) ~= "table" then AlfaCharDB.alfaViaje = {} end
  local d = AlfaCharDB.alfaViaje
  if o.vuelos then
    d.conocidos = {}
    for _, id in ipairs(o.vuelos) do d.conocidos[id] = true end
    d.delMotor = true -- (lo heredado del motor no se mezcla)
  end
  if o.piedra then d.piedra = o.piedra end
  local p = VP()
  if p then
    p.version = (p.version or 0) + 1
    if p.Olvidar then pcall(p.Olvidar) end
  end
  JUGADOR_ES = { bando = alianza and "Alianza" or "Horda", raza = raza[2], clase = clase, nivel = nivel }
  return JUGADOR_ES
end

-- El personaje de Toxic (su WTF del 02/12/2026, solo números): humano guerrero 35 de la Alianza,
-- Cocina 225/225, sus vuelos conocidos y su piedra en Menethil.
function JUGADOR_TOXIC()
  return JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 35,
    oficios = { [185] = { 225, 225 }, [356] = { 225, 225 }, [129] = { 225, 300 }, [186] = { 122, 150 }, [164] = { 51, 75 } },
    vuelos = { 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 80 },
    piedra = { c = 0, wx = -3809, wy = -829, nombre = "Mesón Aguahonda" } })
end
-- Uno de la Horda de Kalimdor (Encrucijada, Cima del Trueno)
function JUGADOR_HORDA()
  return JUGADOR({ bando = "Horda", raza = "Tauren", clase = "WARRIOR", nivel = 30, vuelos = { 22, 23, 25 } })
end

---------------------------------------------------------------------------
-- Un cuadro del juego, la entrada y las pantallas de carga
---------------------------------------------------------------------------
-- Un cuadro: el tiempo avanza dt y corre el OnUpdate de todo marco visible (el reloj fiel con
-- los C_Timer, N.Reloj, la flecha, el minimapa...). antes(): lo que pasa al empezar el cuadro.
function CUADRO_JUEGO(dt, antes)
  dt = dt or 1 / 60
  NOW = NOW + dt
  if antes then antes() end
  local lista = CON_ONUPDATE or {}
  for i = 1, #lista do
    local f = lista[i]
    if f:IsVisible() then FIRE(f, "OnUpdate", dt) end
  end
end
function CUADROS_JUEGO(seg, fps)
  fps = fps or 60
  for _ = 1, floor(seg * fps + 0.5) do CUADRO_JUEGO(1 / fps) end
end

-- Lo de PRUEBA_ENTRAR que no es el tiempo: sin intro, sin bienvenida pendiente, Lya a la vista.
local function quitarEntrada()
  local intro = rawget(_G, "AlfaIntro")
  if intro and intro:IsShown() then intro:Hide() end
  local Bv = rawget(_G, "AlfaBienvenida")
  if type(Bv) == "table" and Bv.Pendiente then Bv.Pendiente = function() return false end end
  local bv = rawget(_G, "AlfaBienvenidaVentana")
  if bv and bv.Hide then bv:Hide() end
  local Ly = NS_OF("Alfa_Lya")
  if Ly and Ly.UI and Ly.UI.Aplicar then Ly.UI.Aplicar() end
end

-- Entrar como el juego, sin saltarse la ventana de entrada (en vez de PRUEBA_ENTRAR): el reloj
-- fiel ANTES, PLAYER_LOGIN, PLAYER_ENTERING_WORLD y 1,5 s de cuadros de verdad (nada de
-- RUN_TIMERS(15) ni NOW + 40). o.recarga: la vuelta 2 de un /reload (BANCO_RECARGA=2).
-- o.asentado: además pasan 35 s (de segundo en segundo, con sus relojes), para lo que no es
-- la entrada (ya llevas rato jugando). ENTRADA_EN = el GetTime() de la entrada.
function ENTRAR_FIEL(o)
  o = o or {}
  if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
  RELOJ_FIEL()
  BANCO_POSICION_CUADRO = true
  FIRE_EVENT("PLAYER_LOGIN")
  ENTRADA_EN = NOW
  FIRE_EVENT("PLAYER_ENTERING_WORLD", not o.recarga, o.recarga and true or false)
  CUADROS_JUEGO(1, 60)
  quitarEntrada()
  CUADROS_JUEGO(0.5, 60)
  if o.asentado then RUN_TIMERS(35) CUADROS_JUEGO(0.5, 60) end
  print("errores al entrar:", #ERRORS)
  for i = 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 400)) end
end

-- Una pantalla de carga sin /reload (barco, zepelín o portal a otro continente): te pone ahí,
-- PLAYER_ENTERING_WORLD(false, false) y ZONE_CHANGED_NEW_AREA. Nada de Alfa se olvida.
function PANTALLA_DE_CARGA(c, wx, wy)
  local cam = CAMINANTE_ACTUAL
  if cam then cam:Poner(c, wx, wy, true) elseif FIEL_POSICION then FIEL_POSICION(c, wx, wy) end
  ENTRADA_EN = NOW
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
end

---------------------------------------------------------------------------
-- El caminante
---------------------------------------------------------------------------
local Cam = {}
Cam.__index = Cam

local function nuevasMedidas()
  return { primerCamino = nil, porFuente = {}, linea = { igual = 0, recta = 0, otra = 0, nada = 0 },
    mini = { igual = 0, recta = 0, otra = 0, nada = 0 }, atras = 0, errores = {}, erroresRuta = {}, atrasRuta = 0,
    sube = 0, maxFlecha = 0, maxLinea = 0, muestras = 0, notas = {}, lineaOtra = {}, miniOtra = {}, caminos = 0,
    lineaT = {}, flechaT = {} }
end

local function aMundo(mapa, x, y)
  local ok, c, pos = pcall(C_Map.GetWorldPosFromMapPos, mapa, CreateVector2D(x / 100, y / 100))
  if ok and c and pos then local a, b = pos:GetXY() return c, a, b end
  return nil
end
A_MUNDO = aMundo

-- o = { c, wx, wy | mapa, x, y (0-100), fps = 60, vel = VEL_PIE, adentro = false, otrosMs = 0 }
function CAMINANTE(o)
  o = o or {}
  if not (BANCO_FIEL and FIEL_POSICION) then
    NOTE("banco", "CAMINANTE necesita BANCO_FIEL=1 (cabecera: -- banco: BANCO_FIEL=1)")
  end
  BANCO_POSICION_CUADRO = true
  local cam = setmetatable({ fps = o.fps or 60, vel = o.vel or VEL_PIE, adentro = o.adentro and true or false,
    otrosMs = o.otrosMs or 0, mira = 0, moviendo = false, t = 0, t0 = NOW, cuadros = 0, m = nuevasMedidas() }, Cam)
  local c, wx, wy = o.c, o.wx, o.wy
  if o.mapa then c, wx, wy = aMundo(o.mapa, o.x, o.y) end
  if not (c and wx and wy) then NOTE("banco", "CAMINANTE sin lugar") c, wx, wy = 1, 0, 0 end
  cam:Poner(c, wx, wy, true)
  local gus = GetUnitSpeed
  GetUnitSpeed = function(u, ...)
    if u == nil or u == "player" then return cam.moviendo and cam.vel or 0, cam.vel, cam.vel, 4.72 end
    return gus(u, ...)
  end
  GetPlayerFacing = function() return cam.mira end
  IsIndoors = function() return cam.adentro end
  IsOutdoors = function() return not cam.adentro end
  IsMounted = function() return cam.vel > VEL_PIE + 0.5 end
  IsFlying = function() return false end
  IsSwimming = function() return false end
  IsFalling = function() return false end
  CAMINANTE_ACTUAL = cam
  return cam
end

-- Te pone en (c, wx, wy) sin caminar (un salto). carga: viene de una pantalla de carga.
function Cam:Poner(c, wx, wy, carga)
  local antes = not carga and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil
  self.c, self.x, self.y = c, wx, wy
  if FIEL_POSICION then FIEL_POSICION(c, wx, wy) end
  local Cl = rawget(_G, "AlfaNucleo") and AlfaNucleo.Cliente
  if Cl and Cl.OlvidarPosicion then Cl.OlvidarPosicion() end
  if antes and C_Map.GetBestMapForUnit("player") ~= antes then FIRE_EVENT("ZONE_CHANGED_NEW_AREA") end
end

-- Pone el destino de la flecha (V.Destino con el punto del mundo, como la guía) y empieza a medir.
-- meta = { c, wx, wy, z, mapa, x, y (0-100), nombre, pnj }
function Cam:Destino(meta)
  local v = V()
  local mapa, x, y = meta.mapa, meta.x, meta.y
  if not mapa then
    local ok, id, pos = pcall(C_Map.GetMapPosFromWorldPos, meta.c, CreateVector2D(meta.wx, meta.wy))
    if ok and id and pos then mapa = id x, y = pos:GetXY() x, y = x * 100, y * 100 end
  end
  if not (meta.c and meta.wx) and mapa then meta.c, meta.wx, meta.wy = aMundo(mapa, x, y) end
  self.meta = meta
  self:Medir() -- (antes: poner el destino ya puede empezar una búsqueda)
  v.Destino(mapa, x, y, meta.nombre or "banco 1.5.8", { mundo = { c = meta.c, wx = meta.wx, wy = meta.wy }, pnj = meta.pnj }, nil, meta.z)
end

-- Empieza a medir de cero (sin tocar el destino: el de la guía o el que volvió tras el /reload).
function Cam:Medir()
  self.t0, self.t = NOW, 0
  self.m = nuevasMedidas()
  self.b0 = { BUSQUEDAS() }
  self.ultMuestra, self.f, self.llego = nil, nil, nil
end

local function ocupado(ms) local t = os.clock() + ms / 1000 while os.clock() < t do end end

-- Un cuadro del juego (con el trabajo ajeno de otrosMs dentro de N.Tarea, al empezar).
function Cam:Cuadro()
  local otros = self.otrosMs
  local Ta = rawget(_G, "AlfaNucleo") and AlfaNucleo.Tarea
  local antes = nil
  if otros > 0 and Ta then
    antes = function()
      local t = Ta.Abrir()
      ocupado(otros)
      Ta.Cerrar(t)
    end
  end
  CUADRO_JUEGO(1 / self.fps, antes)
  self.t = NOW - self.t0
  seguirBusquedas()
  self:_anotarSigue()
end

-- 1.5.9 (banco): el punto que sigue la flecha (V.CaminoFlecha().sigue) en cada cuadro y en cada muestra, con la
-- versión de su camino: para el minimapa, que puede ir hasta ~0,2 s detrás DEL MISMO camino (COMPARAR_MINIMAPA).
local RECIENTE_SIGUE = 0.3 -- s
function Cam:_anotarSigue()
  local g = FLECHA_CAMINO()
  if not (g and tonumber(g.sigue)) then return end
  local h = self.sigues
  if not h then h = {} self.sigues = h end
  local u = h[#h]
  if u and u.v == g.version and u.k == g.sigue then u.t = NOW return end
  h[#h + 1] = { t = NOW, v = g.version, k = g.sigue }
  if #h > 16 then table.remove(h, 1) end
end
-- Los `sigue` de hace un momento (RECIENTE_SIGUE s) del camino con esa versión
function Cam:_recientes(version)
  local out = {}
  for _, u in ipairs(self.sigues or {}) do
    if u.v == version and NOW - u.t <= RECIENTE_SIGUE + 1e-6 then out[#out + 1] = u.k end
  end
  return out
end

function Cam:RumboFlecha() return self.f and self.f.rumbo end

-- A dónde acaba lo que dice la flecha (el destino), para «recta»
local function hacia(self)
  local v = V()
  local c, wx, wy
  if v and v.MundoDestino then c, wx, wy = v.MundoDestino() end
  if wx then return { c = c, wx = wx, wy = wy } end
  return self.meta
end

-- Una muestra de la flecha (como su OnUpdate)
function Cam:_muestra(op)
  local m = self.m
  local est, yd, rumbo, medido = FLECHA()
  self:_anotarSigue()
  self.f = { est = est, yd = yd, rumbo = rumbo, medido = medido }
  m.muestras = m.muestras + 1
  local fc = FLECHA_CAMINO()
  local fuente = fc and tostring(fc.fuente) or "recta"
  m.porFuente[fuente] = (m.porFuente[fuente] or 0) + 0.1
  local real = fc and fuente ~= "red" and fuente ~= "recta"
  if real and not m.primerCamino then m.primerCamino = self.t end
  m.flechaT[#m.flechaT + 1] = { t = self.t, x = self.x, y = self.y, est = est, rumbo = rumbo, fuente = fuente, yd = yd }
  if fc then
    local L = LARGO(fc.pts)
    if L > m.maxFlecha then m.maxFlecha = L end
    if fc.version ~= m.versionVista then
      m.versionVista = fc.version
      m.caminos = m.caminos + 1
      if m.caminos <= 12 then
        m.notas[#m.notas + 1] = format("t=%.1f la flecha sigue un camino %s de %.0f yd (%d puntos) desde (%.0f, %.0f)", self.t,
          fuente, L, #fc.pts / 2, self.x, self.y)
      end
    end
  end
  if est == "travel" and rumbo then
    if fc then
      local g = CONTRA_RUTA(fc.pts, self.x, self.y, rumbo)
      if g then
        m.errores[#m.errores + 1] = g
        if g >= 90 then m.atras = m.atras + 1 end
      end
    end
    if op and op.ruta then
      local g = CONTRA_RUTA(op.ruta, self.x, self.y, rumbo)
      if g then
        m.erroresRuta[#m.erroresRuta + 1] = g
        if g >= 90 then m.atrasRuta = m.atrasRuta + 1 end
      end
    end
  end
  -- (la distancia que dice la flecha no debe subir mientras te acercas por el mismo camino)
  local u = self.ultMuestra
  if op and op.acercando and u and medido and u.medido and fc and u.version == fc.version
    and type(yd) == "number" and type(u.yd) == "number" and yd > u.yd + 1 then
    m.sube = m.sube + (yd - u.yd)
  end
  self.ultMuestra = { yd = yd, medido = medido, version = fc and fc.version }
  if op and op.muestra then op.muestra(self, est, yd, rumbo, fc) end
end

-- La línea del mapa y lo que dibujó el minimapa, contra la flecha (cada 0,5 s)
function Cam:_linea()
  local m = self.m
  local fc = FLECHA_CAMINO()
  local lm = LINEA_MAPA()
  local h = hacia(self)
  local e, det = COMPARAR_LINEA(fc, lm, self.x, self.y, h)
  m.linea[e] = (m.linea[e] or 0) + 1
  m.lineaT[#m.lineaT + 1] = { t = self.t, e = e }
  if (e == "otra" or e == "nada") and #m.lineaOtra < 6 then m.lineaOtra[#m.lineaOtra + 1] = format("t=%.1f %s: %s", self.t, e, det) end
  if lm then
    local L = lm.todos or LARGO(lm.pts)
    if L > m.maxLinea then m.maxLinea = L end
  end
  local e2, det2 = COMPARAR_MINIMAPA(fc, self.x, self.y, h, lm and lm.despues, fc and self:_recientes(fc.version))
  m.mini[e2] = (m.mini[e2] or 0) + 1
  if (e2 == "otra" or e2 == "nada") and #m.miniOtra < 6 then m.miniOtra[#m.miniOtra + 1] = format("t=%.1f %s: %s", self.t, e2, det2) end
end

function Cam:_moviendo(si)
  if si and not self.moviendo then FIRE_EVENT("PLAYER_STARTED_MOVING")
  elseif not si and self.moviendo then FIRE_EVENT("PLAYER_STOPPED_MOVING") end
  self.moviendo = si
end

-- Moverse un cuadro según el modo
function Cam:_mover(modo, op)
  local paso = self.vel / self.fps
  local dn, dw
  if modo == "flecha" then
    local f = self.f
    if f and f.est == "travel" and f.rumbo then dn, dw = math.cos(f.rumbo), math.sin(f.rumbo) end
  elseif modo == "rumbo" then
    if op.rumbo then dn, dw = math.cos(op.rumbo), math.sin(op.rumbo) end
  elseif modo == "hacia" then
    local ex, ey = op.wx - self.x, op.wy - self.y
    local l = sqrt(ex * ex + ey * ey)
    if l > 0.5 then dn, dw = ex / l, ey / l paso = min(paso, l) end
  elseif modo == "ruta" and op.ruta then
    -- Junto a la ruta, a op.lado yd a su izquierda. 1.5.8 (integración): dobla las esquinas en arco, como una
    -- persona. Antes el lado salía del sentido del tramo de ahora y en cada esquina el caminante saltaba de
    -- golpe al otro lado del giro (2·lado·sen(θ/2): de 15 a 30 yd en un cuadro), y lo que saltaba alejándose
    -- del destino subía cualquier distancia honesta de la flecha (`sube` en prueba_158_desvio a). Ahora el
    -- sentido se promedia en una ventana de 1,5·lado a cada lado (la curva paralela no hace pico ni en giros
    -- de 150°) y el caminante nunca se mueve más de su paso por cuadro: camina a su velocidad, sin saltos.
    local r = op.ruta
    local lado = op.lado or 0
    if not op._acc then
      local acc = { 0 }
      for k = 3, #r - 1, 2 do acc[#acc + 1] = acc[#acc] + sqrt((r[k] - r[k - 2]) ^ 2 + (r[k + 1] - r[k - 1]) ^ 2) end
      op._acc = acc
      local _, _, _, _, s = proyeccion(r, self.x, self.y)
      op._s = s or 0
    end
    local acc = op._acc
    local L = acc[#acc]
    -- (el punto de la ruta a `s` yd de su principio)
    local function en(s)
      if s <= 0 or #acc < 2 then return r[1], r[2] end
      if s >= L then return r[#r - 1], r[#r] end
      local i = 1
      while i < #acc - 1 and acc[i + 1] < s do i = i + 1 end
      local l = acc[i + 1] - acc[i]
      local f = l > 0 and (s - acc[i]) / l or 0
      local k = 2 * i - 1
      return r[k] + (r[k + 2] - r[k]) * f, r[k + 1] + (r[k + 3] - r[k + 1]) * f
    end
    local W = max(10, 1.5 * lado)
    local function objetivo(s)
      local qx, qy = en(s)
      local ax, ay = en(s - W)
      local bx, by = en(s + W)
      local tx, ty = bx - ax, by - ay
      local l = sqrt(tx * tx + ty * ty)
      if l <= 0 then return qx, qy end
      return qx - ty / l * lado, qy + tx / l * lado
    end
    local s = op._s
    local nx, ny = objetivo(s)
    if not op._puesto then
      -- (el primer cuadro te pone a un lado de la ruta: es el arreglo de la prueba, no una caminata)
      op._puesto = true
      self.mira = atan2(ny - self.y, nx - self.x) % (2 * pi)
      self:_moviendo(true)
      self:Poner(self.c, nx, ny)
      return
    end
    while s < L and (nx - self.x) ^ 2 + (ny - self.y) ^ 2 < paso * paso do
      s = min(L, s + 0.25)
      nx, ny = objetivo(s)
    end
    op._s = s
    local mx, my = nx - self.x, ny - self.y
    local d = sqrt(mx * mx + my * my)
    if d > 1e-2 then
      if d > paso then mx, my = mx / d * paso, my / d * paso end
      self.mira = atan2(my, mx) % (2 * pi)
      self:_moviendo(true)
      self:Poner(self.c, self.x + mx, self.y + my)
    else
      self:_moviendo(false)
    end
    return
  end
  if dn and dw then
    self.mira = atan2(dw, dn) % (2 * pi)
    self:_moviendo(true)
    self:Poner(self.c, self.x + dn * paso, self.y + dw * paso)
  else
    self:_moviendo(false)
  end
end

-- Andar `seg` segundos. modo = "flecha" | "ruta" (op.ruta, op.lado) | "rumbo" (op.rumbo) | "hacia" (op.wx, op.wy)
-- | "quieto". op.alCuadro(cam) en cada cuadro; op.muestra(cam, est, yd, rumbo, fc) en cada muestra;
-- op.acercando: la distancia de la flecha no debe subir. Para sola al llegar. -> true si llegó
function Cam:Andar(seg, modo, op)
  op = op or {}
  modo = modo or "quieto"
  local n = floor(seg * self.fps + 0.5)
  local cadaMuestra = max(1, floor(self.fps / 10 + 0.5))
  local cadaLinea = max(1, floor(self.fps / 2 + 0.5))
  for _ = 1, n do
    if modo ~= "quieto" then self:_mover(modo, op) else self:_moviendo(false) end
    self:Cuadro()
    self.cuadros = self.cuadros + 1
    if self.cuadros % cadaMuestra == 0 then self:_muestra(op) end
    if self.cuadros % cadaLinea == 0 then self:_linea() end
    if op.alCuadro then op.alCuadro(self) end
    local f = self.f
    if f and (f.est == "arrived" or f.est == "search") then
      self.llego = true
      self:_moviendo(false)
      return true
    end
    if modo == "flecha" and f and f.est == "instruction" and op.pararEnInstruccion ~= false then
      self:_moviendo(false)
      return false
    end
  end
  self:_moviendo(false)
  return false
end

local function percentil(l, p)
  if #l == 0 then return 0 end
  local c = {}
  for i = 1, #l do c[i] = l[i] end
  table.sort(c)
  return c[min(#c, floor(#c * p) + 1)]
end
PERCENTIL = percentil

-- Lo medido -> tabla (y lo imprime: «MIDE [nombre] ...»)
function Cam:Informe(nombre)
  local m = self.m
  local e, h, d = BUSQUEDAS()
  local b0 = self.b0 or { 0, 0, 0 }
  m.busquedas = { empezadas = e - b0[1], halladas = h - b0[2], dejadas = d - b0[3] }
  local fc = FLECHA_CAMINO()
  local est, yd = FLECHA()
  m.alFin = { est = est, yd = yd, fuente = fc and fc.fuente or "recta", largo = fc and LARGO(fc.pts) or 0 }
  local fu = {}
  for k, v in pairs(m.porFuente) do fu[#fu + 1] = format("%s %.1f s", k, v) end
  table.sort(fu)
  local nl = m.linea.igual + m.linea.recta + m.linea.otra + m.linea.nada
  local nm = m.mini.igual + m.mini.recta + m.mini.otra + m.mini.nada
  print(format("MIDE [%s] %.1f s a %d c/s, %.1f yd/s · primer camino %s · la flecha siguió: %s · camino más largo %.0f yd",
    tostring(nombre), self.t, self.fps, self.vel, m.primerCamino and format("a los %.1f s", m.primerCamino) or "NUNCA",
    table.concat(fu, ", "), m.maxFlecha))
  print(format("MIDE [%s] línea: igual %d, recta %d, otra %d, nada %d de %d (la más larga %.0f yd) · minimapa: igual %d, recta %d, otra %d, nada %d de %d",
    tostring(nombre), m.linea.igual, m.linea.recta, m.linea.otra, m.linea.nada, nl, m.maxLinea,
    m.mini.igual, m.mini.recta, m.mini.otra, m.mini.nada, nm))
  print(format("MIDE [%s] contra su camino: hacia atrás %d de %d (p90 %.0f°) · contra la ruta: hacia atrás %d de %d (mediana %.0f°, p90 %.0f°) · la distancia subió %.0f yd · búsquedas %d (halladas %d, dejadas %d) · al final: %s %s yd por %s (%.0f yd)",
    tostring(nombre), m.atras, #m.errores, percentil(m.errores, 0.9),
    m.atrasRuta, #m.erroresRuta, percentil(m.erroresRuta, 0.5), percentil(m.erroresRuta, 0.9), m.sube,
    m.busquedas.empezadas, m.busquedas.halladas, m.busquedas.dejadas, tostring(est), tostring(yd and floor(yd)),
    tostring(m.alFin.fuente), m.alFin.largo))
  for _, n in ipairs(m.notas) do print(format("MIDE [%s]   %s", tostring(nombre), n)) end
  for _, n in ipairs(m.lineaOtra) do print(format("MIDE [%s]   línea %s", tostring(nombre), n)) end
  for _, n in ipairs(m.miniOtra) do print(format("MIDE [%s]   minimapa %s", tostring(nombre), n)) end
  return m
end
end

---------------------------------------------------------------------------
-- 1.7.7 (B-6, mejora 17): un grupo de desconocidos, una sola ayuda para todas las escenas.
-- Hasta la 1.7.6 seis escenas armaban party1..N cada una a su manera, y casi siempre con lobos que
-- tenían Alfa. Toxic juega con desconocidos: ninguno manda nada por la Red de Alfa y el juego solo dice
-- qué misiones llevan (C_QuestLog.IsUnitOnQuest), a veces en secreto o con un «sí» a todo.
--   local g = GRUPO_DESCONOCIDOS(4, { [26] = { "party1", "party3" }, [27] = "todos" }, { secreto = { party2 = true },
--     siATodo = { party4 = true }, lider = "player" })
--   g.unidades = { "party1", ... }   g.nombres[unidad]   g.lineas (lo que se mandó al chat del grupo)
--   g.red (lo que Alfa mandó por la Red al grupo: con desconocidos nadie lo oye)   g.Tomar(u, qid) / g.Soltar(u, qid)
--   g.Salir() deshace todo (y dispara GROUP_ROSTER_UPDATE).
-- Los nombres son inventados (Cazador1..4) y las clases rotan. Ninguna respuesta de la Red llega nunca.
---------------------------------------------------------------------------
local CLASES_DESCONOCIDOS = { { "Pícaro", "ROGUE", 4 }, { "Sacerdote", "PRIEST", 5 }, { "Mago", "MAGE", 8 }, { "Cazador", "HUNTER", 3 } }
function GRUPO_DESCONOCIDOS(n, misiones, op)
  op = op or {}
  n = math.max(1, math.min(4, n or 4))
  local g = { unidades = {}, nombres = {}, lineas = {}, red = {}, lleva = {} }
  local es = {}
  for i = 1, n do
    local u = "party" .. i
    g.unidades[i], g.nombres[u], es[u] = u, "Cazador" .. i, i
    g.lleva[u] = {}
  end
  for qid, quien in pairs(misiones or {}) do
    if quien == "todos" then
      for _, u in ipairs(g.unidades) do g.lleva[u][qid] = true end
    else
      for _, u in ipairs(type(quien) == "table" and quien or { quien }) do if g.lleva[u] then g.lleva[u][qid] = true end end
    end
  end
  local secreto, siATodo = op.secreto or {}, op.siATodo or {}
  local antes = {}
  local function cambiar(t, k, v)
    if t == _G then antes[#antes + 1] = { t, k, rawget(_G, k) } rawset(_G, k, v)
    else antes[#antes + 1] = { t, k, t[k] } t[k] = v end
  end
  local function viejo(nombre) return rawget(_G, nombre) end
  local UN, UE, UC, UCB, UG, UL, ULv = viejo("UnitName"), viejo("UnitExists"), viejo("UnitClass"), viejo("UnitClassBase"),
    viejo("UnitGUID"), viejo("UnitIsGroupLeader"), viejo("UnitLevel")
  cambiar(_G, "IsInGroup", function() return true end)
  cambiar(_G, "IsInRaid", function() return false end)
  cambiar(_G, "GetNumGroupMembers", function() return n + 1 end)
  cambiar(_G, "GetNumSubgroupMembers", function() return n end)
  cambiar(_G, "UnitExists", function(u) if es[u] then return true end return UE and UE(u) end)
  cambiar(_G, "UnitIsConnected", function(u) return true end)
  cambiar(_G, "UnitIsVisible", function(u) return true end)
  cambiar(_G, "UnitInParty", function(u) return es[u] ~= nil or u == "player" end)
  cambiar(_G, "UnitIsPlayer", function(u) return es[u] ~= nil or u == "player" end)
  cambiar(_G, "UnitName", function(u) if es[u] then return g.nombres[u], nil end if UN then return UN(u) end end)
  cambiar(_G, "UnitLevel", function(u) if es[u] then return (ULv and ULv("player") or 20) + (es[u] % 3) - 1 end return ULv and ULv(u) end)
  -- (1.8.0: «if X then return X(u) end», no «return X and X(u)»: el «and» deja solo el primer valor
  -- y UnitClass("player") perdía su clase en inglés, que el juego sí da)
  cambiar(_G, "UnitClass", function(u) if es[u] then local c = CLASES_DESCONOCIDOS[(es[u] - 1) % #CLASES_DESCONOCIDOS + 1] return c[1], c[2], c[3] end if UC then return UC(u) end end)
  cambiar(_G, "UnitClassBase", function(u) if es[u] then local c = CLASES_DESCONOCIDOS[(es[u] - 1) % #CLASES_DESCONOCIDOS + 1] return c[2], c[3] end if UCB then return UCB(u) end end)
  cambiar(_G, "UnitGUID", function(u) if es[u] then return "Player-0-0000077" .. es[u] end return UG and UG(u) end)
  cambiar(_G, "UnitIsGroupLeader", function(u) return u == (op.lider or "player") end)
  local QL = rawget(_G, "C_QuestLog") or {}
  rawset(_G, "C_QuestLog", QL)
  local onQuest = QL.IsUnitOnQuest
  cambiar(QL, "IsUnitOnQuest", function(u, qid)
    if not es[u] then return onQuest and onQuest(u, qid) end
    if secreto[u] then return SECRETO(g.lleva[u][qid] == true) end
    if siATodo[u] then return true end
    return g.lleva[u][qid] == true
  end)
  -- Lo que sale al chat del grupo (las líneas) y por la Red de Alfa al grupo (nadie la oye).
  local send = rawget(_G, "SendChatMessage")
  local function aChat(texto, canal, ...)
    if canal == "PARTY" or canal == "RAID" or canal == "INSTANCE_CHAT" then g.lineas[#g.lineas + 1] = tostring(texto) end
    if send then return send(texto, canal, ...) end
  end
  cambiar(_G, "SendChatMessage", aChat)
  local CI = rawget(_G, "C_ChatInfo")
  if type(CI) == "table" then
    if CI.SendChatMessage then cambiar(CI, "SendChatMessage", aChat) end
    local addon = CI.SendAddonMessage
    cambiar(CI, "SendAddonMessage", function(prefijo, msg, canal, ...)
      if canal == "PARTY" or canal == "RAID" or canal == "INSTANCE_CHAT" then g.red[#g.red + 1] = tostring(prefijo) .. "|" .. tostring(msg):sub(1, 40) end
      if addon then return addon(prefijo, msg, canal, ...) end
    end)
  end
  function g.Tomar(u, qid) g.lleva[u][qid] = true FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", u) end
  function g.Soltar(u, qid) g.lleva[u][qid] = nil FIRE_EVENT("UNIT_QUEST_LOG_CHANGED", u) end
  function g.Salir()
    for i = #antes, 1, -1 do
      local a = antes[i]
      if a[1] == _G then rawset(_G, a[2], a[3]) else a[1][a[2]] = a[3] end
    end
    antes = {}
    FIRE_EVENT("GROUP_ROSTER_UPDATE")
    FIRE_EVENT("GROUP_LEFT")
  end
  FIRE_EVENT("GROUP_JOINED")
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  return g
end

---------------------------------------------------------------------------
-- 1.7.8 (secretos): una mazmorra como la del juego. Dentro de una mazmorra de Forever el juego da en
-- secreto lo que dice de los enemigos: el nombre (UnitName de lo que no eres tú ni tu grupo) y las
-- líneas de sus cuadros (C_TooltipInfo: leftText y rightText). El error real (14/12, guerrero 37 solo):
-- DatosPropios.lua:3646 «attempt to compare local 's' (a secret string value...)» al pedir el nombre
-- de un PNJ con C_TooltipInfo.GetHyperlink. Fuera de una escena nada cambia (es a pedido).
--   local m = MAZMORRA_SECRETA({ nombre = "El Salón de Señores Feudales", mapa = 9001, enemigo = "Señor feudal",
--     zona = false, guid = false, funciones = { "UnitHealth" } })
--   op.zona = true: también GetZoneText/GetRealZoneText/GetSubZoneText/GetMinimapZoneText en secreto
--   op.guid = true: también UnitGUID de los enemigos
--   op.funciones: más funciones del juego en secreto (SECRETOS_PRENDER)
--   m.lineas: los cuadros pedidos ({ que, arg })   m.Salir(): todo como antes
-- Con BANCO_MAZMORRA_SECRETA=1 una escena vieja entra así desde el principio (para barrer).
-- Lo que Lua 5.1 no deja atrapar (`s ~= ""` con un secreto: tipos distintos, no truena) lo busca
-- tools/trampas.py («usar antes de preguntar si es secreto») y prueba_178_secretos.lua en el código.
---------------------------------------------------------------------------
function MAZMORRA_SECRETA(op)
  op = op or {}
  local m = { lineas = {} }
  local antes = {}
  local function cambiar(t, k, v)
    if t == _G then antes[#antes + 1] = { t, k, rawget(_G, k) } rawset(_G, k, v)
    else antes[#antes + 1] = { t, k, t[k] } t[k] = v end
  end
  local nombre, mapa = op.nombre or "El Salón de Señores Feudales", op.mapa or 9001
  local enemigo = op.enemigo or "Señor feudal"
  local function viejo(n) return rawget(_G, n) end
  local UN, UG, UE = viejo("UnitName"), viejo("UnitGUID"), viejo("UnitExists")
  local function propia(u)
    if type(u) ~= "string" then return false end
    if u == "player" or u:find("^party%d") or u:find("^raid%d") or u == "pet" then return true end
    return false
  end
  cambiar(_G, "IsInInstance", function() return true, "party" end)
  cambiar(_G, "GetInstanceInfo", function() return nombre, "party", 1, "Normal", 5, 0, false, mapa, 5 end)
  cambiar(_G, "UnitExists", function(u) if u == "target" or u == "mouseover" or u == "boss1" then return true end return UE and UE(u) end)
  cambiar(_G, "UnitName", function(u)
    if propia(u) then return UN and UN(u) end
    if UE and UE(u) or u == "target" or u == "mouseover" or u == "boss1" or (type(u) == "string" and u:find("^nameplate")) then
      return SECRETO(enemigo), nil
    end
    return nil
  end)
  if op.guid then
    cambiar(_G, "UnitGUID", function(u)
      if propia(u) then return UG and UG(u) end
      return SECRETO("Creature-0-0-0-0-4000-0000000001")
    end)
  end
  if op.zona then
    for _, f in ipairs({ "GetZoneText", "GetRealZoneText", "GetSubZoneText", "GetMinimapZoneText" }) do
      cambiar(_G, f, function() return SECRETO(f == "GetSubZoneText" and "La sala del trono" or nombre) end)
    end
  end
  -- Los cuadros del juego: cada línea con su texto en secreto (como dentro de una mazmorra).
  local function cuadro(que, arg, titulo)
    m.lineas[#m.lineas + 1] = { que, arg }
    return { type = 2, lines = {
      { type = 2, leftText = SECRETO(titulo), leftColor = { r = 1, g = 1, b = 1 } },
      { type = 0, leftText = SECRETO("Nivel 37 Humanoide"), rightText = SECRETO("Élite") },
    } }
  end
  local T = rawget(_G, "C_TooltipInfo")
  if type(T) ~= "table" then cambiar(_G, "C_TooltipInfo", {}) T = rawget(_G, "C_TooltipInfo") end
  cambiar(T, "GetHyperlink", function(enlace)
    local id = type(enlace) == "string" and enlace:match("^unit:Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)")
    return cuadro("GetHyperlink", enlace, id and (enemigo .. " " .. id) or enemigo)
  end)
  cambiar(T, "GetUnit", function(u) return cuadro("GetUnit", u, propia(u) and "Lobato" or enemigo) end)
  if op.funciones then SECRETOS_PRENDER(op.funciones) end
  function m.Salir()
    if op.funciones then SECRETOS_APAGAR() end
    for i = #antes, 1, -1 do
      local a = antes[i]
      if a[1] == _G then rawset(_G, a[2], a[3]) else a[1][a[2]] = a[3] end
    end
    antes = {}
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  end
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  return m
end
if os and os.getenv and os.getenv("BANCO_MAZMORRA_SECRETA") == "1" then
  -- (antes de cargar Alfa: sin eventos todavía; la escena vieja entra ya dentro)
  local fire = FIRE_EVENT
  FIRE_EVENT = function() end
  MAZMORRA_ACTUAL = MAZMORRA_SECRETA({})
  FIRE_EVENT = fire
end

-- 1.9.1 (40 a 42): «Cómo voy», «Estilo y sonido» y «Mi manada» abren cortas. Las escenas de antes que miran lo que va detrás de
-- su «Ver» piden la página completa en su cabecera: «-- banco: BANCO_COMPLETAS=1».
if os.getenv("BANCO_COMPLETAS") then
  local fuego = FIRE_EVENT
  function FIRE_EVENT(ev, ...)
    if ev == "PLAYER_LOGIN" and type(rawget(_G, "AlfaNucleo")) == "table" then
      local B, M = NS_OF("Alfa_Bienvenida"), NS_OF("Alfa_Manada")
      if B then B.masResto = true end
      if M and M.Pagina then M.Pagina.verCompleta = true end
      local r = { fuego(ev, ...) }
      if AlfaNucleo.Set and NS_OF("Alfa_Inicio") then AlfaNucleo.Set("inicio", "diaTodo", true) end
      return unpack(r)
    end
    return fuego(ev, ...)
  end
end
