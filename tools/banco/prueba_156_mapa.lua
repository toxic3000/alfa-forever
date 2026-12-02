-- Prueba de la 1.5.6: el mapa y el minimapa (equipo «mapa»: B1, B3, R5, R8, L5).
--
-- Lo que vio Toxic en su juego (docs/notas-1.5.6/analisis-economia-mundo.md, A2, A3, A7, B6, C1,
-- C2; analisis-rendimiento.md, H5, H9):
--   B1  «Limpiar mapa» le dejó el MINIMAPA sin hierbas ni minas (y guardado así: en su WTF
--       recoleccion.* = false) y llenó «Lo más usado» con ~25 capas que nunca tocó.
--       Migración 10: repara lo guardado sin tocar lo que el jugador apagó a mano.
--   B3  Con hierbas y minería, el mapa de Alfa enseñaba 0 minerales: el tope de pines se
--       llenaba en el orden de la lista. Ahora cada capa tiene su parte, lo cercano primero.
--   R5  Abrir el mapa de Alfa: sin tirarlo todo al cerrar (la recolección se rearmaba en cada
--       apertura) y sin rearmar la ruta cada 2 s si no cambió.
--   L5  «Tu grupo», los tesoros y los barcos salían dos veces en el mapa.
-- Ayudantes: tools/banco/comun.lua.
PRUEBA_AREA("1.5.6 mapa")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Re = NS_OF("Alfa_Recoleccion")
local Bv = NS_OF("Alfa_Bienvenida")
local R = Re and Re.R
local Cl = N.Cliente
local Capas = Mu and Mu.Capas

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = t[k] } t[k] = v end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do t[k] = a.v end
  if not ok then error(e, 0) end
end

-- El mundo del banco (como prueba_150_recoleccion): cada mapa es un cuadro de 4000 x 4000 yardas.
local function mundo(mapa, x, y) if type(mapa) == "number" then return mapa, (y or 0) * 40, (x or 0) * 40 end end
local function conMundo(campos, fn)
  campos.MapaAMundo = mundo
  R.OlvidarLimites() R.OlvidarIndices()
  local ok, e = pcall(con, Cl, campos, fn)
  R.OlvidarLimites() R.OlvidarIndices()
  if not ok then error(e, 0) end
end

local function copia(t)
  if type(t) ~= "table" then return t end
  local o = {}
  for k, v in pairs(t) do o[k] = copia(v) end
  return o
end

local function cuenta(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end

-- Grupos de recolección que se ven (mapa o minimapa).
local function visibles(mini)
  local n = 0
  for g = 1, #(Re.GRUPOS or {}) do if R.GrupoVisible(g, mini) then n = n + 1 end end
  return n
end

-- Los puntos de recolección que el minimapa dibuja de verdad junto a ti (Elwynn, con su base).
local function puntosMinimapa()
  local n = 0
  conMundo({ PosicionJugador = function() return 1429, 2400, 1600 end }, function()
    Re.Mini.Dibujar(true)
    for _, f in pairs(Re.MinimapaPines() or {}) do if f:IsShown() then n = n + 1 end end
  end)
  return n
end

---------------------------------------------------------------------------
-- B1: «Limpiar mapa» es del mapa, no del minimapa
---------------------------------------------------------------------------
PASO("B1: «Limpiar mapa» no le quita al minimapa las hierbas y las minas", function()
  if not (R and Capas and AlfaMundo and AlfaMundo.PonerModoLimpio and Re.Mini) then
    REVISA(false, "falta Recolección o Mundo") return
  end
  R.CargarBase(true)
  R.Refiltrar()
  TIEMPO(1)
  local mapa0, mini0, pts0 = visibles(false), visibles(true), puntosMinimapa()
  REVISA(mini0 > 0 and pts0 > 0, "la prueba no prueba nada: sin nodos en el minimapa antes de limpiar (" .. mini0 .. ", " .. pts0 .. ")")
  AlfaMundo.PonerModoLimpio(true)
  TIEMPO(1)
  local mapa1, mini1, pts1 = visibles(false), visibles(true), puntosMinimapa()
  print(string.format("MEDIDA B1: grupos en el mapa %d -> %d, en el minimapa %d -> %d; puntos en el minimapa %d -> %d",
    mapa0, mapa1, mini0, mini1, pts0, pts1))
  REVISA(mapa1 == 0, "con el mapa limpio la recolección siguió en el mapa (" .. mapa1 .. " grupos)")
  REVISA(mini1 == mini0, "con «Limpiar mapa» los nodos desaparecen del minimapa (" .. mini0 .. " -> " .. mini1 .. " grupos)")
  REVISA(pts1 == pts0, "el minimapa dibuja menos puntos con el mapa limpio (" .. pts0 .. " -> " .. pts1 .. ")")
  for _, tipo in ipairs(Re.TIPOS) do
    REVISA(N.Get("recoleccion", tipo) ~= false, "«Limpiar mapa» guardó recoleccion." .. tipo .. " en false")
    REVISA(R.TipoElegido and R.TipoElegido(tipo), "la página Recolección enseña " .. tipo .. " apagado con el mapa limpio")
  end
  -- Lo que solo es del minimapa tampoco se toca (las misiones en el minimapa).
  REVISA(not Capas.Limpiable(Capas.PorId("misiones.minimapa")), "«Misiones en el minimapa» todavía la apaga el modo limpio")
  AlfaMundo.PonerModoLimpio(false)
  TIEMPO(1)
  REVISA(visibles(false) == mapa0 and visibles(true) == mini0, "al «Ver todo» no volvió todo como estaba")
end)

PASO("B1: apagar un tipo a mano sigue siendo tuyo (en el mapa y el minimapa)", function()
  if not (R and AlfaMundo and AlfaMundo.GuardarCapa) then REVISA(false, "falta AlfaMundo.GuardarCapa") return end
  -- (el interruptor de hierbas de la página Recolección)
  local c = { set = R.PonerTipo }
  REVISA(R.PonerTipo, "sin el interruptor de hierbas en Recolección") if not R.PonerTipo then return end
  local set = c.set
  c.set = function(v) set("hierbas", v) end
  AlfaMundo.PonerModoLimpio(true)
  TIEMPO(1)
  c.set(false)
  TIEMPO(1)
  REVISA(N.Get("recoleccion", "hierbas") == false and not R.TipoElegido("hierbas"), "apagar hierbas en la página no quedó guardado")
  REVISA(not R.TipoActivo("hierbas", "minimapa"), "apagadas a mano, las hierbas siguen en el minimapa")
  AlfaMundo.PonerModoLimpio(false)
  TIEMPO(1)
  REVISA(not R.TipoActivo("hierbas"), "al «Ver todo» volvieron las hierbas que apagaste a mano")
  c.set(true)
  TIEMPO(1)
  REVISA(R.TipoActivo("hierbas") and R.TipoActivo("hierbas", "minimapa"), "prenderlas otra vez no las devolvió")
end)

PASO("B1: «Limpiar mapa» cuenta como UNA cosa en «Lo más usado»", function()
  local Us = Bv and Bv.Usados
  if not Us then REVISA(false, "falta Usados.lua") return end
  Us.Olvidar()
  for _ = 1, 3 do SlashCmdList.ALFA("limpio") RUN_TIMERS(2) end
  local u = N.Datos("bienvenida").usados or {}
  local n = cuenta(u)
  print("MEDIDA B1: claves en «Lo más usado» tras 3 × /alfa limpio: " .. n)
  REVISA(n <= 1, "«Limpiar mapa» anotó " .. n .. " capas en «Lo más usado»")
  if AlfaMundo.ModoLimpio() then AlfaMundo.PonerModoLimpio(false) end
  -- Cualquier clic que mueve muchos ajustes a la vez (restablecer, un perfil) tampoco.
  Us.Olvidar()
  CON(N, { PidioJugador = function() return true end }, function()
    for i = 1, 8 do N.PonerAjuste("mundo.prueba" .. i, true) end
  end)
  RUN_TIMERS(1)
  REVISA(cuenta(N.Datos("bienvenida").usados) == 0, "un cambio de 8 ajustes de un clic contó como uso")
  for i = 1, 8 do N.PonerAjuste("mundo.prueba" .. i, nil) end
  -- Lo que tocas tú, uno a uno, sí.
  CON(N, { PidioJugador = function() return true end }, function() N.PonerAjuste("recoleccion.agrupar", false) end)
  RUN_TIMERS(1)
  CON(N, { PidioJugador = function() return true end }, function() N.PonerAjuste("recoleccion.agrupar", true) end)
  RUN_TIMERS(1)
  local x = N.Datos("bienvenida").usados["recoleccion.agrupar"]
  REVISA(x and x.n == 2, "un ajuste que tocaste dos veces no contó dos veces: " .. tostring(x and x.n))
  Us.Olvidar()
end)

---------------------------------------------------------------------------
-- B1: migración 10, sobre una COPIA de una cuenta como la de Toxic
---------------------------------------------------------------------------
-- (las claves y las cuentas de su WTF del 02/12, sin un solo nombre)
local CUENTA = {
  settings = {
    mundo = {
      limpio = true, raros = false, nombres = false, salidas = false, misionesColor = false, porDescubrir = false,
      rastro = false, vuelosFaltan = false, peligros = false, portales = false, entrenadores = false, provisiones = false,
      suprimidas = { ["rutas.barcos"] = true, ["rutas.grupo"] = true, ["manada.jauria"] = true, ["recoleccion.pesca"] = true,
        ["mazmorras.entradas"] = true, ["recoleccion.tesoros"] = true, ["recoleccion.mineria"] = true, ["recoleccion.hierbas"] = true },
      antes = { ["qol.mapObjectives"] = true, ["mundo.provisiones"] = true, ["mundo.salidas"] = true, ["qol.turnInMarkers"] = true,
        ["qol.availableQuests"] = true, ["mundo.rastro"] = true, ["mundo.nombres"] = true, ["mundo.misionesColor"] = true,
        ["mundo.porDescubrir"] = true, ["mundo.peligros"] = true, ["mundo.raros"] = true, ["maps.dockPins"] = true,
        ["mundo.vuelosFaltan"] = true, ["qol.minimapObjectives"] = true, ["maps.dungeonPins"] = true, ["maps.zoneLevels"] = true,
        ["mundo.entrenadores"] = true, ["mundo.portales"] = true, ["maps.taxiPins"] = true },
      capas = { manada_jauria = true, manada_amigos = true },
    },
    recoleccion = { tesoros = false, hierbas = false, pesca = false, mineria = false },
  },
}
local T = 1796184345
local USADOS = {
  ["pantallas.moverInterfaz"] = { n = 2, t = 1795495583 }, ["pantallas.auto"] = { n = 2, t = 1795495583 },
  ["pantallas.activo"] = { n = 1, t = 1795520168 }, ["pantallas.moverMundo"] = { n = 4, t = 1795495582 },
  ["ui.shown"] = { n = 45, t = 1796183836 }, ["pesca.jauria"] = { n = 1, t = 1795812574 },
  ["mundo.raros"] = { n = 1, t = T }, ["mundo.limpio"] = { n = 3, t = T },
}
for _, k in ipairs({ "mundo.salidas", "mundo.antes", "mundo.misionesColor", "mundo.nombres", "mundo.peligros",
  "qol.minimapObjectives", "manada.capaJauria", "mundo.provisiones", "mundo.vuelosFaltan", "qol.turnInMarkers",
  "qol.availableQuests", "recoleccion.tesoros", "mundo.rastro", "mundo.suprimidas", "maps.taxiPins", "mundo.porDescubrir",
  "rutas.horarios", "recoleccion.pesca", "qol.mapObjectives", "rutas.mapaGrupo", "maps.zoneLevels", "mundo.portales",
  "maps.dockPins", "maps.dungeonPins", "recoleccion.mineria", "mundo.entrenadores", "recoleccion.hierbas" }) do
  USADOS[k] = { n = 3, t = T }
end

PASO("B1: migración 10 sobre una copia de la cuenta de Toxic", function()
  REVISA(Capas and type(Capas.Reparar156) == "function", "falta la migración 10 (Capas.Reparar156)")
  if not (Capas and Capas.Reparar156) then return end
  -- Está registrada con su número (otro registro con el 10 truena).
  REVISA(not pcall(N.Migracion, 10, function() end), "la migración 10 no está registrada")
  local db, u = copia(CUENTA), copia(USADOS)
  local hecho = Capas.Reparar156(db, u)
  local s = db.settings
  print(string.format("MEDIDA migración 10: %d tipos de recolección, %d capas del minimapa, %d claves de «Lo más usado»",
    hecho.recoleccion, hecho.minimapa, hecho.usados))
  for _, tipo in ipairs(Re.TIPOS) do
    REVISA(s.recoleccion[tipo] ~= false, "recoleccion." .. tipo .. " sigue en false (el minimapa sin " .. tipo .. ")")
    REVISA(s.mundo.suprimidas and s.mundo.suprimidas["recoleccion." .. tipo] == true, "en el mapa limpio volvió " .. tipo)
  end
  REVISA(s.mundo.limpio == true, "la migración quitó el modo limpio del mapa")
  REVISA(s.qol and s.qol.minimapObjectives == true, "«Misiones en el minimapa» (la apagó el modo limpio) no volvió")
  REVISA(s.mundo.antes and s.mundo.antes["qol.minimapObjectives"] == nil and s.mundo.antes["qol.mapObjectives"] == true,
    "lo que el modo limpio recuerda del mapa no quedó igual")
  REVISA(s.mundo.suprimidas and s.mundo.suprimidas["mazmorras.entradas"] == nil and s.mundo.suprimidas["rutas.barcos"] == true,
    "«Entradas en el minimapa» sigue oculta por el modo limpio (o se perdió otra)")
  REVISA(cuenta(u) == 7, "«Lo más usado» no quedó con lo tuyo (7 claves): " .. cuenta(u))
  REVISA(u["ui.shown"] and u["ui.shown"].n == 45 and u["pantallas.moverMundo"] and u["mundo.limpio"], "se borró algo que sí usaste")
  REVISA(u["maps.taxiPins"] == nil and u["mundo.raros"] == nil, "quedaron capas que nunca tocaste")
  -- Otra vuelta no cambia nada.
  local otra = Capas.Reparar156(db, u)
  REVISA(otra.recoleccion == 0 and otra.minimapa == 0 and otra.usados == 0, "la migración no es estable (otra vuelta cambió algo)")
end)

PASO("B1: la migración no toca lo que apagaste tú", function()
  if not (Capas and Capas.Reparar156) then return end
  -- Hierbas apagadas a mano en las capas (su capa en false y fuera de suprimidas).
  local db = copia(CUENTA)
  db.settings.mundo.capas.recoleccion_hierbas = false
  db.settings.mundo.suprimidas["recoleccion.hierbas"] = nil
  Capas.Reparar156(db, {})
  REVISA(db.settings.recoleccion.hierbas == false, "volvió a prender las hierbas que apagaste tú")
  REVISA(db.settings.recoleccion.mineria == nil, "no reparó la minería (la apagó el modo limpio)")
  -- Sin modo limpio, un tipo apagado es tuyo.
  local db2 = copia(CUENTA)
  db2.settings.mundo.limpio = nil
  Capas.Reparar156(db2, {})
  REVISA(db2.settings.recoleccion.mineria == false, "sin el mapa limpio, prendió una minería que apagaste tú")
  -- Una «Misiones en el minimapa» que volviste a prender a mano ya no está en `antes`: nada que hacer.
  local db3 = copia(CUENTA)
  db3.settings.mundo.antes["qol.minimapObjectives"] = nil
  db3.settings.qol = { minimapObjectives = false }
  Capas.Reparar156(db3, {})
  REVISA(db3.settings.qol.minimapObjectives == false, "tocó «Misiones en el minimapa» sin que la hubiera apagado el modo limpio")
  -- Unos pocos usos en el mismo segundo son tuyos.
  local u = { a = { n = 2, t = 5 }, b = { n = 1, t = 5 }, c = { n = 1, t = 5 } }
  Capas.Reparar156({}, u)
  REVISA(cuenta(u) == 3, "borró usos de verdad (3 en el mismo segundo)")
end)

PASO("B1: la cuenta reparada enseña nodos en el minimapa", function()
  if not (Capas and Capas.Reparar156 and R) then return end
  -- La cuenta del banco, con lo que dejó el modo limpio de antes...
  local db = N.BaseAjustes()
  local s = db.settings
  s.mundo = s.mundo or {}
  s.mundo.limpio = true
  s.mundo.suprimidas = copia(CUENTA.settings.mundo.suprimidas)
  s.recoleccion = s.recoleccion or {}
  for _, tipo in ipairs(Re.TIPOS) do s.recoleccion[tipo] = false end
  -- (como al entrar con esa cuenta antes de esta versión: su ajuste propio manda sin Mundo)
  local mundoAntes = R.mundo
  R.mundo = false
  R.Refiltrar()
  REVISA(visibles(true) == 0, "la prueba no prueba nada: la cuenta rota ya enseñaba nodos")
  Capas.Reparar156(db, N.Datos("bienvenida").usados)
  R.Refiltrar()
  local n = visibles(true)
  R.mundo = mundoAntes
  R.Refiltrar()
  TIEMPO(1)
  REVISA(n > 0, "con la cuenta reparada el minimapa sigue sin nodos")
  REVISA(puntosMinimapa() > 0, "con la cuenta reparada el minimapa no dibuja nodos")
  REVISA(visibles(false) == 0, "con la cuenta reparada el mapa limpio enseña la recolección")
  AlfaMundo.PonerModoLimpio(false)
  TIEMPO(1)
end)

---------------------------------------------------------------------------
-- B3 y R5: el mapa de Alfa abierto sobre ti, con hierbas, minería y tesoros
---------------------------------------------------------------------------
local V, Mc, Pn = Mu.Ventana, Mu.Marcas, N.Pines
N.Datos("mundo").atajosVistos = true
local creadosMax = 0
local function cuadros(n)
  for _ = 1, n do
    RATON_ADELANTAR(0.05, 0.05, true)
    local c = Mc.CreadosUltimo and Mc.CreadosUltimo() or 999
    if c > creadosMax then creadosMax = c end
  end
end

PASO("B3: con hierbas y minería, el mapa enseña las dos (y lo cercano primero)", function()
  if AlfaMundo.ModoLimpio() then AlfaMundo.PonerModoLimpio(false) end
  R.CargarBase(true)
  R.Refiltrar()
  V.Abrir()
  cuadros(80)
  RUN_TIMERS(2)
  cuadros(40)
  local _, _, z = V.Vista()
  local h = Mc.Dibujados and Mc.Dibujados("recoleccion.hierbas") or 0
  local m = Mc.Dibujados and Mc.Dibujados("recoleccion.mineria") or 0
  local t = Mc.Dibujados and Mc.Dibujados("recoleccion.tesoros") or 0
  print(string.format("MEDIDA B3: zoom %.1f; hierbas %d, minería %d, tesoros %d; pines en uso %d",
    z or 0, h, m, t, Mc.CuantosPines()))
  REVISA(#(Pn.Lista("recoleccion.mineria") or {}) > 0, "la prueba no prueba nada: no hay minería publicada a la vista")
  REVISA(h > 0 and m > 0, "con hierbas y minería el mapa no enseña las dos (hierbas " .. h .. ", minería " .. m .. ")")
  REVISA(Mc.CuantosPines() <= 320, "el mapa pasó su tope de pines: " .. Mc.CuantosPines())
  -- Lo cercano primero: lo que se dibujó de minería está, en promedio, más cerca del centro
  -- de la vista que todo lo que había para repartir.
  local pc = Mc.Reparto and Mc.Reparto("recoleccion.mineria")
  if pc and pc.k and pc.k > m then
    local vw, vh = Mu.Lienzo.Ahora().vw, Mu.Lienzo.Ahora().vh
    local function d2(x, y) return (x - vw / 2) ^ 2 + (y - vh / 2) ^ 2 end
    local todos = 0
    for j = 1, pc.k do todos = todos + d2(pc.x[j], pc.y[j]) end
    local _, l = Mc.Dibujados("recoleccion.mineria")
    local dib = 0
    for j = 1, #l, 2 do dib = dib + d2(l[j], l[j + 1]) end
    print(string.format("MEDIDA B3: distancia media al centro (px²) dibujados %.0f, todos %.0f", dib / m, todos / pc.k))
    REVISA(dib / m < todos / pc.k, "los minerales dibujados no son los más cercanos")
  end
end)

PASO("R5: la primera apertura no crea todos los pines de golpe", function()
  print("MEDIDA R5: pines nuevos en un solo cuadro, a lo más: " .. creadosMax)
  REVISA(Mc.CreadosUltimo ~= nil and creadosMax <= 60, "un cuadro creó " .. creadosMax .. " pines nuevos")
  -- Un pin de recolección (sin nombre, flechita, aro ni texto) nace con lo que usa.
  local sobran = 0
  for _, f in ipairs(ALL_FRAMES()) do
    local p = rawget(f, "amPin")
    if p and p.tipo and rawget(f, "icono") and (rawget(f, "nombre") or rawget(f, "rumbo") or rawget(f, "aro") or rawget(f, "texto")) then
      sobran = sobran + 1
    end
  end
  REVISA(sobran == 0, sobran .. " pines de recolección nacieron con piezas que no usan (nombre, flechita, aro, texto)")
end)

PASO("R5: cerrar y abrir el mapa no rehace la recolección", function()
  local ver0 = Pn.Version("recoleccion.hierbas")
  local n0 = #(Pn.Lista("recoleccion.hierbas") or {})
  V.Cerrar()
  cuadros(10)
  RUN_TIMERS(2)
  local cerrado = #(Pn.Lista("recoleccion.hierbas") or {})
  V.Abrir()
  cuadros(40)
  RUN_TIMERS(2)
  cuadros(20)
  local ver1 = Pn.Version("recoleccion.hierbas")
  print(string.format("MEDIDA R5: hierbas publicadas %d; al cerrar %d; versión de la capa %d -> %d", n0, cerrado, ver0, ver1))
  REVISA(n0 > 0, "la prueba no prueba nada: sin hierbas publicadas")
  REVISA(ver1 == ver0, "al reabrir el mapa en el mismo lugar se volvió a armar la recolección (versión " .. ver0 .. " -> " .. ver1 .. ")")
  local h = Mc.Dibujados("recoleccion.hierbas")
  REVISA(h > 0, "al reabrir no salen las hierbas")
end)

PASO("R5: con el mapa abierto y quieto, nada se recoloca ni se vuelve a publicar", function()
  cuadros(40)
  RUN_TIMERS(5)
  local colocar0, capa0 = Mc.Colocar, Pn.Capa
  local colocadas, publicadas = 0, {}
  Mc.Colocar = function(...) colocadas = colocadas + 1 return colocar0(...) end
  Pn.Capa = function(nombre, pines, ...)
    if type(pines) == "table" and #pines == 0 and #(Pn.Lista(nombre) or { 1 }) == 0 then
      publicadas[#publicadas + 1] = nombre .. " (vacía otra vez)"
    end
    return capa0(nombre, pines, ...)
  end
  for _ = 1, 10 do cuadros(20) RUN_TIMERS(1) end
  Mc.Colocar, Pn.Capa = colocar0, capa0
  print("MEDIDA R5: en 10 s quieto, Mc.Colocar x" .. colocadas .. "; capas vacías publicadas otra vez: " .. #publicadas)
  REVISA(colocadas <= 1, "con el mapa quieto se recolocó todo " .. colocadas .. " veces en 10 s")
  V.Cerrar()
  cuadros(5)
end)

PASO("R5: la ruta no se rearma cada 2 s si no cambió", function()
  local Vj = N.Viaje
  local Tr = Mu.Trayecto
  if not (Vj and Tr and Tr.Caminos) then REVISA(false, "falta N.Viaje o Trayecto") return end
  -- Un viaje a pie (como prueba_155_mapa_vivo): la flecha ya halló su camino.
  local S = { version = 156001, ci = 1, Active = function() return false end,
    legs = { { kind = "walk", from = { c = 1, wx = 0, wy = 0 }, to = { c = 1, wx = 300, wy = 300 } } } }
  S.camino = { pts = { 0, 0, 150, 150, 300, 300 } }
  local TRAZOS = { { kind = "walk", puntos = { 1, 0, 0, 150, 150, 300, 300 }, actual = true } }
  local llamadas = 0
  local mirar = function() llamadas = 0 end
  CON(Vj, { DestinoActual = function() return { label = "Prueba" } end, MundoDestino = function() return 1, 300, 300 end,
    Seguimiento = function() return S end, Trazos = function() llamadas = llamadas + 1 return TRAZOS end }, function()
    N.PonerAjuste("nav.routeLines", true)
    Tr.Caminos()
    mirar()
    for _ = 1, 10 do NOW = NOW + 1 Tr.Caminos() end
    local quieta = llamadas
    -- La flecha rehace su camino: se mira en el momento.
    S.camino = { pts = { 5, 0, 150, 150, 300, 300 } }
    TRAZOS[1].puntos = { 1, 5, 0, 150, 150, 300, 300 }
    mirar()
    Tr.Caminos()
    local rehecha = llamadas
    -- Sin su camino todavía (va en recta): se mira cada 2 s, por si llega.
    S.camino = nil
    Tr.Caminos()
    mirar()
    for _ = 1, 10 do NOW = NOW + 1 Tr.Caminos() end
    local esperando = llamadas
    print(string.format("MEDIDA R5: ruta quieta, se miró x%d en 10 s; al rehacerla la flecha x%d; esperando su camino x%d en 10 s",
      quieta, rehecha, esperando))
    REVISA(quieta == 0, "la ruta se volvió a mirar " .. quieta .. " veces en 10 s sin cambiar")
    REVISA(rehecha == 1, "al rehacer la flecha su camino, el mapa no lo miró")
    REVISA(esperando >= 3 and esperando <= 6, "esperando el camino a pie se miró " .. esperando .. " veces en 10 s")
  end)
  Tr.Cambio()
end)

---------------------------------------------------------------------------
-- L5: lo mismo dos veces en el mapa
---------------------------------------------------------------------------
PASO("L5: «Tu grupo» sale una vez en el mapa de Alfa", function()
  local Ma = NS_OF("Alfa_Manada")
  if not (Ma and Ma.Mapa and Ma.Gente) then REVISA(false, "falta La Jauría") return end
  local Geo = Mu.Geo
  local u0, v0 = Geo.Jugador()
  local puntos, pin = 0, nil
  CON(_G, { IsInRaid = function() return false end, IsInGroup = function() return true end }, function()
    CON(Geo, { Unidad = function(unidad) if unidad == "party1" and u0 then return u0 + 0.0004, v0 + 0.0004 end return nil end }, function()
      local _, _, mapa, x, y = Geo.Jugador()
      CON(Ma.Gente, { ParaElMapa = function() return { { capa = "grupo", fila = { clave = "Lobo-Reino", nombre = "Lobo", clase = "HUNTER", map = mapa, x = x + 0.5, y = y + 0.5, tipo = "grupo" } } } end }, function()
        FIRE_EVENT("GROUP_ROSTER_UPDATE")
        Ma.Mapa.Refrescar(true)
        V.Abrir()
        cuadros(40)
        pin = (Pn.Lista("manada.grupo") or {})[1]
        for _, f in ipairs(ALL_FRAMES()) do
          local t = rawget(f, "t")
          if rawget(f, "_kind") == "Button" and t and not rawget(f, "icono") and tostring(rawget(f, "_origen")):find("Marcas", 1, true) and f:IsVisible() then puntos = puntos + 1 end
        end
        V.Cerrar()
        cuadros(5)
      end)
    end)
  end)
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  Ma.Mapa.Refrescar(true)
  print("MEDIDA L5: compañero con pin de La Jauría: " .. tostring(pin ~= nil) .. "; puntos de «Tu grupo» además: " .. puntos)
  REVISA(pin ~= nil, "la prueba no prueba nada: La Jauría no publicó al compañero")
  REVISA(puntos == 0, "el compañero sale dos veces (el pin de La Jauría y " .. puntos .. " punto(s))")
end)

PASO("L5: cada muelle sale una vez en el mapa del juego", function()
  -- El muelle de maps.docks («Barco a X») y el de rutas.barcos (el mismo, con su cuenta atrás)
  -- caían encimados. Un mapa del juego de prueba (como prueba_149_b_mundo) con los dos.
  local lienzo = CreateFrame("Frame", nil, UIParent)
  lienzo:SetSize(1000, 600)
  local mapa = CreateFrame("Frame", nil, UIParent)
  mapa.GetMapID = function() return 1411 end
  mapa.GetCanvas = function() return lienzo end
  mapa.GetCanvasScale = function() return 1 end
  mapa.GetGlobalPinScale = function() return 1 end
  mapa.GetGlobalAlpha = function() return 1 end
  mapa.GetPinFrameLevelsManager = function() return { GetValidFrameLevel = function() return 50 end } end
  REVISA(Pn._MapaDePrueba(mapa), "la vista propia no se armó sobre el mapa de prueba")
  local docks, barcos = Pn.Lista("maps.docks"), Pn.Lista("rutas.barcos")
  Pn.Capa("maps.docks", {
    { map = 1411, x = 30, y = 30, c = 1, wx = 100, wy = 100, icon = "map:boat" },
    { map = 1411, x = 60, y = 60, c = 1, wx = 5000, wy = 5000, icon = "map:boat" },
  }, { mundo = true, minimapa = false })
  Pn.Capa("rutas.barcos", { { map = 1411, x = 30.2, y = 30.2, c = 1, wx = 110, wy = 105, icon = "map:boat", badge = "1:20" } },
    { mundo = true, minimapa = false })
  TIEMPO(1)
  local W = Pn._Mundo()
  local barcos2, deDocks = 0, 0
  for k = 1, W.n or 0 do
    local p = W.lista[k] and W.lista[k].p
    if p and p.icon == "map:boat" then
      barcos2 = barcos2 + 1
      if not p.badge then deDocks = deDocks + 1 end
    end
  end
  print(string.format("MEDIDA L5: muelles en el mapa del juego: %d (de maps.docks: %d)", barcos2, deDocks))
  REVISA(barcos2 == 2 and deDocks == 1, "el muelle sale dos veces en el mapa del juego (" .. barcos2 .. " muelles, " .. deDocks .. " de maps.docks)")
  if docks then Pn.Capa("maps.docks", docks, { mundo = true, minimapa = false }) else Pn.Limpiar("maps.docks") end
  if barcos then Pn.Capa("rutas.barcos", barcos, { mundo = true, minimapa = false }) else Pn.Limpiar("rutas.barcos") end
  lienzo:Hide()
  mapa:Hide()
  TIEMPO(0.2)
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
