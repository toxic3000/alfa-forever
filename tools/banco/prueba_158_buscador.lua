-- Prueba de la 1.5.8: el buscador de caminos a pie (equipo 2).
-- banco: BANCO_FIEL=1
--
-- Lo que vio Toxic (02/12, Marjal Revolcafango → Dirge, Gadgetzan): «el navegador, la ruta y la flecha no
-- sirven». Las causas del buscador (docs/notas-1.5.8/analisis-*.md): una búsqueda larga se tiraba si te
-- movías 66 yd (a caballo y 30 c/s, Theramore → Gadgetzan tardaba 26,7 s; la 1.4.6, 6,1 s); tras cada
-- pantalla de carga se cortaba a 2 500 nodos y la flecha seguía 30 s la red de los bots (29 981 yd por media
-- Kalimdor); re-preguntar cerca del inicio te regresaba al inicio viejo (desde()); en Ventormenta el camino
-- iba por el suelo escondido bajo la ciudad; en Forjaz el instructor de Cocina no tenía camino; leer un
-- pedazo podía tomar 20 ms de un cuadro.
-- Aquí el jugador CAMINA cuadro a cuadro (30 c/s, reloj fiel, debugprofilestop de verdad), la flecha pregunta
-- como en el juego (V.Camino cada 0,1 s) y el mapa a pie es el de src/ (con las puertas entre pedazos: si el
-- paquete no las trae, se arman aquí antes de medir, con las reglas de Puertas.lua).
PRUEBA_AREA("1.5.8 buscador")
PRUEBA_ENTRAR()
local N, B = AlfaNucleo, AlfaBase
local V = N.Viaje
local VP = V._p
local Se = VP.Senderos
local Pu = VP.Puertas
local Bu = VP.Buscador
local Cl = N.Cliente
local format, sqrt, floor, max, min, abs = string.format, math.sqrt, math.floor, math.max, math.min, math.abs
local reloj = os.clock

local yo = { c = 1, wx = 0, wy = 0, vel = 0, adentro = false }
rawset(Cl, "PosicionJugador", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "MiPosicionMundo", function() return yo.c, yo.wx, yo.wy end)
rawset(Cl, "EnInstancia", function() return false end)
rawset(Cl, "EnVuelo", function() return false end)
rawset(Cl, "EnCombate", function() return false end)
UnitPosition = function() return yo.wx, yo.wy, 0, yo.c end
GetUnitSpeed = function() return yo.vel, 7, 7, 4.72 end
IsIndoors = function() return yo.adentro end
UnitFactionGroup = function() return "Alliance", "Alianza" end
NOW = NOW + 60
RELOJ_FIEL()
local motorFiel
for _, f in ipairs(ALL_FRAMES()) do
  local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
  if fn and (debug.getinfo(fn, "S").source or ""):find("api%.lua") then motorFiel = f end
end
local Nr = N.Reloj and N.Reloj.marco

local function limpio()
  -- (sin destino de la flecha: lo que se mide es solo lo que pide la prueba)
  if VP.OlvidarDestino then VP.OlvidarDestino() end
  local S = VP.S
  if S then S.legs, S.para, S.camino, S.caminoEn, S.red, S.llego, S.sucio, S.ci = nil, nil, nil, nil, nil, nil, false, 1 end
  if VP.OlvidarMuestra then VP.OlvidarMuestra() end
  if VP.OlvidarRodeo then VP.OlvidarRodeo() end
  Se.Olvidar(true)
  collectgarbage("collect")
end

-- Las puertas entre pedazos: si el paquete no las trae, se arman (y se guardan) para los pedazos que toca
-- cada caso, de una vez y sin medir (en el juego vienen hechas de tools/).
local function prepararPuertas(c, x1, y1, x2, y2)
  if not Pu then return end
  -- (con el paquete de puertas del equipo senderos no hace falta: se lee como en el juego)
  if Pu.Hay(c) and not Pu.armadosTabla and rawget(AlfaSenderos, "PUERTAS") and AlfaSenderos.PUERTAS[c] then return end
  Pu.armarSiFalta, Pu.guardarArmado = true, true
  VP.sincrono = true
  -- los pedazos de la caja de la caminata, con uno de margen (y lo que toque la búsqueda)
  local R1, C1 = Se.Celda(x1, y1)
  local R2, C2 = Se.Celda(x2, y2)
  for pr = floor(min(R1, R2) / 64) - 1, floor(max(R1, R2) / 64) + 1 do
    local k = Se.FranjaDeFila(c, pr)
    if k then Se.Cargar(c, k) end
    for pc = floor(min(C1, C2) / 64) - 1, floor(max(C1, C2) / 64) + 1 do
      if Se.TextoDe(c, pr * 64 + pc) then Pu.De(c, pr * 64 + pc) end
    end
  end
  yo.c, yo.wx, yo.wy = c, x1, y1
  V.Camino(c, x1, y1, x2, y2)
  VP.sincrono = nil
  Pu.armarSiFalta = false
  limpio()
end

-- Un cuadro del juego: el reloj, los temporizadores (B.Despues(0) = el cuadro que sigue) y el de Alfa.
-- -> ms de este cuadro
local function cuadro(dt)
  NOW = NOW + dt
  local t0 = reloj()
  if motorFiel then FIRE(motorFiel, "OnUpdate", dt) end
  if Nr then FIRE(Nr, "OnUpdate", dt) end
  return (reloj() - t0) * 1000
end

-- El jugador camina en recta hacia `meta` a `vel` yd/s (como con la flecha derecho mientras busca) y la flecha
-- pregunta V.Camino cada 0,1 s. -> { senderos = s del primer camino de senderos, red = s con la red > 1,6x,
--   peor = ms del peor cuadro, buscadas, pts (lo último), fuente }
local function caminar(o)
  local dt = 1 / (o.fps or 30)
  local res = { peor = 0, red = 0, cuadro = 0 }
  local med = V.SenderosMedidas()
  local m0 = med.buscadas or 0
  -- (el peor cuadro de la búsqueda: lo que mide su repartidor; en la 1.5.7, su pedazo más largo. El del
  -- cuadro entero del banco suma lo de todo Alfa y la carga de las franjas, que aquí es más lenta que en el juego)
  med.peorCuadro, med.peorPedazo, med.cuadros, med.cuadrosLargos = 0, 0, 0, 0
  local t, prox = 0, 0
  local recto0 = sqrt((o.meta.wx - yo.wx) ^ 2 + (o.meta.wy - yo.wy) ^ 2)
  while t < (o.seg or 30) do
    t = t + dt
    local ms = cuadro(dt)
    if t > 0.5 and ms > res.peor then res.peor = ms end
    if t >= prox then
      prox = t + 0.1
      local recto = sqrt((o.meta.wx - yo.wx) ^ 2 + (o.meta.wy - yo.wy) ^ 2)
      local pts, yd = V.Camino(yo.c, yo.wx, yo.wy, o.meta.wx, o.meta.wy, nil, o.meta.z)
      local fuente = V.FuenteCamino()
      if pts and fuente == "senderos" and not res.senderos then
        res.senderos, res.yd = t, yd
        res.pts = {}
        for k = 1, #pts do res.pts[k] = pts[k] end
      end
      if pts and fuente == "red" and yd and yd > recto * 1.6 then res.red = res.red + 0.1 end
      res.fuente = fuente
      if res.senderos and o.hastaCamino then break end
    end
    local l = sqrt((o.meta.wx - yo.wx) ^ 2 + (o.meta.wy - yo.wy) ^ 2)
    local paso = (o.vel or 0) * dt
    yo.vel = o.vel or 0
    if l > paso and paso > 0 then
      yo.wx, yo.wy = yo.wx + (o.meta.wx - yo.wx) / l * paso, yo.wy + (o.meta.wy - yo.wy) / l * paso
    end
  end
  res.buscadas = (V.SenderosMedidas().buscadas or 0) - m0
  res.recto = recto0
  res.cuadro = res.peor
  res.peor = med.peorCuadro ~= nil and med.peorCuadro > 0 and med.peorCuadro or med.peorPedazo or 0
  res.cuadros, res.largos = med.cuadros or 0, med.cuadrosLargos or 0
  return res
end

local THERAMORE = { c = 1, wx = -3825.4, wy = -4516.6 }
local DIRGE = { c = 1, wx = -7167.6, wy = -3848.15 }

PASO("Theramore → Gadgetzan montado (11,2 yd/s) a 30 c/s: el camino llega pronto y la búsqueda no se tira", function()
  prepararPuertas(1, THERAMORE.wx, THERAMORE.wy, DIRGE.wx, DIRGE.wy)
  yo.c, yo.wx, yo.wy, yo.adentro = 1, THERAMORE.wx, THERAMORE.wy, false
  local r = caminar({ meta = DIRGE, vel = 11.2, fps = 30, seg = 30, hastaCamino = true })
  print(format("MIDE theramore montado 30 c/s: camino de senderos a los %s s (%s yd), búsquedas %d, peor cuadro %.1f ms (todo el banco: %.1f)",
    r.senderos and format("%.1f", r.senderos) or "NUNCA", tostring(r.yd and floor(r.yd)), r.buscadas, r.peor, r.cuadro))
  if Bu then
    local m = V.SenderosMedidas()
    local pe = Bu.Pedidos()[1]
    print(format("MIDE   estado %s motivo %s fuente %s · por niveles %s, planas %s, cortas %s, franjas %s, peor pedazo %.1f en %s, incoherentes %s, plana por %s",
      tostring(pe and pe.estado), tostring(pe and pe.motivo), tostring(pe and pe.fuente), tostring(m.porNivel), tostring(m.planas),
      tostring(m.cortas), tostring(m.franjas), m.peorPedazo or 0, tostring(m.peorFase), tostring(m.incoherentes), tostring(m.porQuePlana)))
    local ar = m.arriba
    if ar then print(format("MIDE   arriba: %d puertas de salida, %d de llegada, %d vistas, hallada %s", ar.desde, ar.hasta, ar.vistos, tostring(ar.hallada))) end
    local um = m.ultimaMeta
    if um then print(format("MIDE   última llegada: pedazo %d con %d puertas, alcanzadas %d, %d nodos de llegada, árbol %s nodos (%s)", um.clave, um.puertas, um.alcanzadas, um.fin, tostring(um.vistos and um.vistos.vistos), tostring(um.vistos and um.vistos.motivo))) end
    print("MIDE   errores " .. tostring(m.errores) .. " " .. tostring(m.ultimoError))
    for i, q in ipairs(Bu.Pedidos()) do
      print(format("MIDE   pedido %d: a (%.0f, %.0f) %s urgente %s", i, q.tx, q.ty, tostring(q.estado), tostring(q.urgente)))
    end
    local R, C = Se.Celda(DIRGE.wx, DIRGE.wy)
    local cg = Se.ClaveDe(R, C)
    local g = Pu.De(1, cg)
    local fin = pe and pe.fin
    print(format("MIDE   llegada: pedazo %d, %s puertas, texto armado %s, fin %s nodos en pedazo %s, zona %s",
      cg, tostring(g and g.n), tostring(Pu.armadosTabla and Pu.armadosTabla[1] and Pu.armadosTabla[1][cg] ~= nil),
      tostring(fin and #fin), tostring(fin and fin[1] and Se.ClaveDe(fin[1][1], fin[1][2])),
      tostring(fin and fin[1] and Se.ZonaDe(1, fin[1][1], fin[1][2], fin[1][3]))))
    if g then
      local zs = {}
      for i = 1, g.n do local R2, C2, k2 = Se.DeId(g.ids[i]) zs[#zs + 1] = tostring(Se.ZonaDe(1, R2, C2, k2)) end
      print("MIDE   zonas de sus puertas: " .. table.concat(zs, ","))
    end
  end
  -- (1.5.7: 26,7 s y 4 búsquedas, dos tiradas; 1.4.6: 6,1 s)
  REVISA(r.senderos and r.senderos <= 7, "montado a 30 c/s el camino tardó " .. tostring(r.senderos) .. " s (la 1.4.6: 6,1 s)")
  REVISA(r.buscadas <= 3, "se empezaron " .. r.buscadas .. " búsquedas para el mismo destino (se tiraban al moverte)")
  REVISA(r.yd and r.yd < r.recto * 1.6, "el camino mide " .. tostring(r.yd) .. " yd (recta " .. floor(r.recto) .. ")")
  -- (el presupuesto de la flecha es de 3 ms; leer un pedazo cede a la mitad: antes hasta 20-25 ms)
  -- (en el banco el reloj es el de la PC, compartida: un cuadro suelto se puede pasar por otra cosa. Se mira
  -- que casi todos quepan en el presupuesto y que ninguno sea un tirón de verdad)
  print(format("MIDE   cuadros de la búsqueda: %d, de más de 4 ms: %d", r.cuadros, r.largos))
  REVISA(r.largos <= max(2, r.cuadros * 0.1), format("%d de %d cuadros de la búsqueda pasaron de 4 ms (presupuesto 3)", r.largos, r.cuadros))
  REVISA(r.peor <= 30, format("un cuadro de la búsqueda tomó %.1f ms (presupuesto 3)", r.peor))
end)

PASO("tras una pantalla de carga la flecha nunca sigue la vuelta de la red de los bots", function()
  limpio()
  yo.c, yo.wx, yo.wy, yo.adentro = 1, -3608, -4398, false -- (el Marjal, la captura de Toxic: 65,5 66,6)
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  local r = caminar({ meta = DIRGE, vel = 7, fps = 30, seg = 40 })
  print(format("MIDE tras entrar: camino de senderos a los %s s; %.1f s con la red de más de 1,6 veces la recta",
    r.senderos and format("%.1f", r.senderos) or "NUNCA", r.red))
  -- (1.5.7: 27 s con la red de 29 981 yd y luego senderos)
  REVISA(r.red == 0, format("tras entrar la flecha siguió %.1f s la red de los bots (la vuelta por media Kalimdor)", r.red))
  REVISA(r.senderos and r.senderos <= 15, "tras entrar el camino de senderos tardó " .. tostring(r.senderos) .. " s")
end)

PASO("re-preguntar cerca del inicio no te regresa a donde se pidió el camino", function()
  limpio()
  local P0 = { c = 0, wx = -9462.66, wy = 16.19 }
  local VILLANORTE = { c = 0, wx = -8902.59, wy = -162.61 }
  prepararPuertas(0, P0.wx, P0.wy, VILLANORTE.wx, VILLANORTE.wy)
  yo.c, yo.wx, yo.wy, yo.adentro = 0, P0.wx, P0.wy, false
  -- la primera pregunta y su camino (quieto)
  local r = caminar({ meta = VILLANORTE, vel = 0, fps = 30, seg = 10, hastaCamino = true })
  REVISA(r.pts, "no hubo camino de Villadorada a Villanorte")
  if not r.pts then return end
  -- caminas 40 yd por el camino y 30 de lado (como al cortar una curva)
  local ax, ay = r.pts[3] - P0.wx, r.pts[4] - P0.wy
  local l = sqrt(ax * ax + ay * ay)
  local ux, uy = ax / l, ay / l
  local destino = { wx = P0.wx + ux * 40 - uy * 30, wy = P0.wy + uy * 40 + ux * 30 }
  local pasos = floor(50 / 7 / (1 / 30))
  for _ = 1, pasos do
    local dx, dy = destino.wx - yo.wx, destino.wy - yo.wy
    local d = sqrt(dx * dx + dy * dy)
    if d > 0.3 then yo.wx, yo.wy = yo.wx + dx / d * min(d, 7 / 30), yo.wy + dy / d * min(d, 7 / 30) end
    cuadro(1 / 30)
  end
  local pts
  for _ = 1, 90 do
    pts = V.Camino(0, yo.wx, yo.wy, VILLANORTE.wx, VILLANORTE.wy)
    if pts then break end
    for _ = 1, 3 do cuadro(1 / 30) end
  end
  REVISA(pts, "tras moverte no hubo camino")
  if not pts then return end
  local d0 = sqrt((pts[3] - P0.wx) ^ 2 + (pts[4] - P0.wy) ^ 2)
  local atras = (pts[3] - yo.wx) * ux + (pts[4] - yo.wy) * uy
  print(format("MIDE alcanzar: tras moverte, el punto que sigue está a %.0f yd del inicio viejo y %.0f yd adelante", d0, atras))
  -- (1.5.7: el camino viejo con tu lugar delante: el punto que sigue ES el inicio viejo, 50 yd atrás)
  REVISA(d0 > 5, "la flecha te regresa al lugar donde se pidió el camino")
  REVISA(atras > -15, format("el punto que sigue queda %.0f yd atrás de ti", -atras))
end)

PASO("Ventormenta: del Distrito de Mercaderes al instructor de Cocina por la calle, no por el suelo escondido", function()
  limpio()
  local DESDE = { c = 0, wx = -8805, wy = 515 }
  local COCINA = { c = 0, wx = -8611, wy = 365 }
  prepararPuertas(0, DESDE.wx, DESDE.wy, COCINA.wx, COCINA.wy)
  yo.c, yo.wx, yo.wy, yo.adentro = 0, DESDE.wx, DESDE.wy, false
  local r = caminar({ meta = COCINA, vel = 0, fps = 30, seg = 10, hastaCamino = true })
  local R, C, capa, z = V.SenderoMeta()
  print(format("MIDE ventormenta: camino %s yd, llega a la capa %s, altura %s", tostring(r.yd and floor(r.yd)), tostring(capa), tostring(z)))
  REVISA(r.senderos, "no hubo camino a la cocina de Ventormenta")
  -- (1.5.7: por el suelo escondido, z 59; las calles de ahí van a 90-100)
  REVISA(z == nil or z > 70, "el camino llega por el suelo escondido bajo la ciudad (altura " .. tostring(z) .. ")")
end)

PASO("Forjaz: al instructor de Cocina sí hay camino (con su altura, como la da la guía)", function()
  limpio()
  local DESDE = { c = 0, wx = -4920, wy = -950 }
  -- (la altura del PNJ 5159, la de VMaNGOS: tools/banco/referencia/ciudades158.lua; la guía la da con AlfaDatos.Altura)
  local COCINA = { c = 0, wx = -4762, wy = -1189, z = 509.5 }
  prepararPuertas(0, DESDE.wx, DESDE.wy, COCINA.wx, COCINA.wy)
  yo.c, yo.wx, yo.wy, yo.adentro = 0, DESDE.wx, DESDE.wy, true
  local r = caminar({ meta = COCINA, vel = 0, fps = 30, seg = 10, hastaCamino = true })
  local _, _, _, zLlega = V.SenderoMeta()
  print(format("MIDE forjaz: camino de senderos %s (%s yd), fuente %s, llega a z %s", tostring(r.senderos), tostring(r.yd and floor(r.yd)),
    tostring(r.fuente), tostring(zLlega and floor(zLlega))))
  -- (1.5.7: «sin camino» al instante y la flecha seguía la red)
  REVISA(r.senderos, "en Forjaz no hubo camino al instructor de Cocina (fuente: " .. tostring(r.fuente) .. ")")
  REVISA(not zLlega or zLlega < 509.5 + 30, "en Forjaz el camino llega a la montaña de arriba (z " .. tostring(zLlega) .. ")")
  yo.adentro = false
end)

PASO("la búsqueda nueva: una por destino, la forma antes que el camino fino, cada versión con su tabla", function()
  if not V.PedirCamino then REVISA(false, "no hay V.PedirCamino") return end
  limpio()
  prepararPuertas(1, THERAMORE.wx, THERAMORE.wy, DIRGE.wx, DIRGE.wy)
  yo.c, yo.wx, yo.wy = 1, THERAMORE.wx, THERAMORE.wy
  local cambios = 0
  local r = V.PedirCamino(1, yo.wx, yo.wy, DIRGE.wx, DIRGE.wy, { alCambiar = function() cambios = cambios + 1 end })
  REVISA(r and r.estado == "buscando", "al pedir no dice «buscando»: " .. tostring(r and r.estado))
  local vista, ptsVistos, tForma, tListo, mutada = {}, {}, nil, nil, false
  local t = 0
  while t < 20 and r.estado ~= "listo" and r.estado ~= "fallo" do
    t = t + 1 / 30
    cuadro(1 / 30)
    yo.wx, yo.wy = yo.wx - 0.2, yo.wy + 0.1 -- (te mueves un poco)
    local r2 = V.PedirCamino(1, yo.wx, yo.wy, DIRGE.wx, DIRGE.wy)
    REVISA(r2 == r, "el mismo destino dio otra búsqueda")
    if r.estado == "forma" and not tForma then tForma = t end
    if r.pts and not vista[r.version] then
      vista[r.version] = true
      ptsVistos[#ptsVistos + 1] = { r.pts, #r.pts, r.pts[#r.pts] }
    end
  end
  tListo = r.estado == "listo" and t or nil
  for _, v in ipairs(ptsVistos) do if #v[1] ~= v[2] or v[1][#v[1]] ~= v[3] then mutada = true end end
  print(format("MIDE pedir: forma a los %s s, listo a los %s s, %d versiones, %d avisos", tostring(tForma and floor(tForma * 100) / 100),
    tostring(tListo and floor(tListo * 100) / 100), r.version, cambios))
  REVISA(tListo, "el camino nunca quedó listo: " .. tostring(r.estado) .. " " .. tostring(r.motivo))
  REVISA(tForma and tListo and tForma <= tListo, "la forma no llegó antes que el camino fino")
  REVISA(not mutada, "una versión del camino se cambió después de darla")
  REVISA(cambios >= 2, "alCambiar no avisó cada versión (" .. cambios .. ")")
  if tListo then
    local pts = V.CaminoDesde(r, yo.wx, yo.wy)
    REVISA(pts and abs(pts[1] - yo.wx) < 0.01, "V.CaminoDesde no empieza en tu lugar")
  end
end)

PASO("un destino sin camino: fallo honesto (recta), sin la red larga, y se reintenta al moverte", function()
  if not V.PedirCamino then REVISA(false, "no hay V.PedirCamino") return end
  limpio()
  -- (Isla de Theramore desde el otro lado de la bahía: a nado se llega; un risco cerrado no) un punto sin
  -- nodo cerca: en el agua profunda lejos de todo, «sinDatos»; dos zonas que no se unen: «sinCamino».
  yo.c, yo.wx, yo.wy = 1, THERAMORE.wx, THERAMORE.wy
  local r = V.PedirCamino(1, yo.wx, yo.wy, -20000, -20000)
  for _ = 1, 30 do cuadro(1 / 30) end
  REVISA(r and r.estado == "fallo", "un destino fuera del mapa a pie no dice «fallo»: " .. tostring(r and r.estado))
  local pts = V.Camino(1, yo.wx, yo.wy, -20000, -20000)
  REVISA(not pts or V.FuenteCamino() ~= "red", "un fallo manda la flecha por la red de los bots")
end)

PASO("memoria: una caminata larga no llena la memoria y lo que sobra se suelta solo", function()
  -- (el juego real: el addon Alfa pasó de 6,4 a 38,3 MB en 36 min. Cada búsqueda plana larga armaba tablas de
  -- 100 000 nodos y cada 2 s otra: basura de megas por minuto. Aquí: lo que se asigna en una caminata montada
  -- de Theramore a Gadgetzan hasta tener camino, y lo que queda tras 35 s sin buscar)
  limpio()
  yo.c, yo.wx, yo.wy = THERAMORE.c, THERAMORE.wx, THERAMORE.wy
  collectgarbage("collect")
  local k0 = collectgarbage("count")
  collectgarbage("stop")
  local a0 = collectgarbage("count")
  local r = caminar({ meta = DIRGE, vel = 11.2, fps = 30, seg = 20, hastaCamino = true })
  local a1 = collectgarbage("count")
  collectgarbage("restart")
  collectgarbage("collect")
  local k1 = collectgarbage("count")
  for _ = 1, 70 do cuadro(0.5) end -- (35 s sin buscar nada)
  collectgarbage("collect")
  local k2 = collectgarbage("count")
  print(format("MIDE memoria: %.0f KB asignados hasta el camino (%s s); retenido: +%.0f KB al llegar, +%.0f KB tras 35 s quieto",
    a1 - a0, tostring(r.senderos and floor(r.senderos * 10) / 10), k1 - k0, k2 - k0))
  REVISA(a1 - a0 < 16384, format("la caminata asignó %.0f KB hasta tener camino", a1 - a0))
  REVISA(k2 - k0 < 1536, format("tras 35 s sin buscar, el buscador retiene %.0f KB", k2 - k0))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
