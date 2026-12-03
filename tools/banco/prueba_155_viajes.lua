-- Prueba de la 1.5.5: viajes sin pendientes (equipo B).
--
-- Lo que quedó pendiente de la 1.5.1 a la 1.5.4 en la red de viaje (docs/notas-1.5.5/viajes.md):
--   0. El barco directo de Menethil a Auberdine (176310) no se borra: viaja oculto (lo reemplazó la
--      ronda 11167) y las naves de la isla traen dónde se aborda (altura) y el área de cada parada.
--   1. Cruzar de Menethil a Auberdine sin parar en Costasur y en menos tiempo que la ronda vuelve
--      el directo a la red (y se comparte como lo demás aprendido); parar en Costasur confirma la ronda.
--   2. La facción de una nave de las dos se aprende: esperar dos vueltas sin que te lleve, dos
--      veces, la cierra a tu facción; usarla la abre.
--   3. La caminata a una nave lleva al piso donde se aborda (lo alto de la torre de Dalaran y de
--      Mulgore), no al suelo bajo la parada.
--   4. Las paradas nuevas se nombran con el área del juego (C_Map.GetAreaInfo) sin haberlas pisado.
--   5. Un vuelo con guion (el juego te sube a un grifo sin maestro de vuelo) se aprende como un salto.
--   6. «Teletransportes de tu clase» (nav.teleports) y «Avisar los rodeos» (nav.detourCaption).
--   7. Las tarjetas de la flecha y el aviso de transporte usan K.OPACIDAD.tarjeta (guardián).
-- Con HEAD fallan los pasos 0 a 6 (el 7 ya pasaba: lo hizo la 1.5.1; queda de guardián).
PRUEBA_AREA("1.5.5 viajes")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = AlfaBase
local V = N.Viaje
local Cl = N.Cliente
local VP = V and V._p
local S = VP and VP.S
local format, abs = string.format, math.abs

REVISA(V and VP and V.Cargar and V.Cargar(), "no cargó Alfa_Viajes: " .. tostring(V and V.Motivo and V.Motivo()))
if not (V and VP and V.Listo()) then PRUEBA_FIN() return end

local function p(c, x, y) return { c = c, wx = x, wy = y } end
local MUELLE_MENETHIL = p(0, -3721.4, -582.2)
local MUELLE_AUBERDINE = p(1, 6419.3, 818.9)
local MUELLE_COSTASUR = p(0, -1087.5, -554.2)
local MENETHIL = p(0, -3790, -780)
local AUBERDINE = p(1, 6410, 527)
local CIMA = p(1, -1197.2, 29.7)
local ISLA_META = p(2991, 2500, 600)
local DALARAN_PARADA = p(0, 544.8, 424.2)

local function transporte(id, lista)
  for _, t in ipairs(lista or VP.Red().transportes) do if t.id == id then return t end end
  return nil
end
local function cerca(a, b, yd) return a and b and a.c == b.c and abs(a.wx - b.wx) <= yd and abs(a.wy - b.wy) <= yd end

-- Lo aprendido de la cuenta, limpio para cada paso (y de vuelta al final).
local cuentaAntes = AlfaDB.alfaViaje
local function limpio()
  AlfaDB.alfaViaje = {}
  VP.Cuenta()
  if VP.Muelle then VP.Muelle(false) end
  VP.RedCambio()
  if VP.Olvidar then VP.Olvidar() end
end

local ahora, pos = 1800000000, nil
local servidor = VP.Servidor
local function viajar(puntos)
  -- puntos = { { lugar, segundos de espera antes }, ... }: dos muestras quietas en cada uno
  VP.Servidor = function() return ahora end
  Cl.PosicionJugador = function() return pos.c, pos.wx, pos.wy end
  Cl.EnInstancia = function() return false end
  for _, q in ipairs(puntos) do
    ahora = ahora + (q[2] or 0)
    pos = q[1]
    VP.Muestra()
    if q[3] ~= false then ahora = ahora + 3 VP.Muestra() end
  end
  VP.Servidor = servidor
end

local function ruta(faccion, desde, hasta)
  if VP.Olvidar then VP.Olvidar() end
  local r = V.Ruta(desde, hasta, { faccion = faccion })
  local ids = {}
  for _, l in ipairs(r or {}) do if l.transporte then ids[#ids + 1] = tostring(l.transporte) end end
  return r, table.concat(ids, ","), r and r[1] and (r[1].segundos + r[1].resto) or nil
end

PASO("0. El directo viaja oculto; las paradas nuevas traen altura y área", function()
  limpio()
  local red = VP.Red()
  REVISA(not transporte(176310), "el barco directo de Menethil a Auberdine está en la red sin haberlo visto correr")
  local oc = transporte(176310, red.ocultos or {})
  REVISA(oc and oc.oculto == 11167, "el barco directo no viaja oculto (lo reemplaza la ronda 11167)")
  REVISA(oc and cerca(oc.a, MUELLE_MENETHIL, 2) and cerca(oc.b, MUELLE_AUBERDINE, 2), "el directo no va de Menethil a Auberdine")
  local d, m = transporte(11398), transporte(11457)
  REVISA(d and d.a.z and abs(d.a.z - 110) <= 6, "la nave de Dalaran no dice a qué altura se aborda: " .. tostring(d and d.a.z))
  REVISA(m and m.a.z and abs(m.a.z - 190) <= 6, "la nave de Mulgore no dice a qué altura se aborda: " .. tostring(m and m.a.z))
  REVISA(d and cerca(d.a, DALARAN_PARADA, 15), "la nave de Dalaran se aborda lejos de su parada")
  REVISA(d and d.areaA and d.areaB and m and m.areaA, "las paradas nuevas no traen su área del juego")
  local c = transporte(111671)
  REVISA(c and c.areaB and not c.areaA, "Costasur (nueva) debía traer su área y Menethil (muelle de siempre) no")
end)

PASO("1. Cruzar directo de Menethil a Auberdine vuelve el directo; parar en Costasur confirma la ronda", function()
  limpio()
  local _, antes, tAntes = ruta(1, MENETHIL, AUBERDINE)
  REVISA(antes == "111673", "antes de verlo, de Menethil a Auberdine va por la ronda: " .. antes)
  -- Esperas en Menethil, el barco sale, y te paras en Auberdine 100 s después (sin Costasur).
  viajar({ { MUELLE_MENETHIL, 0 }, { p(0, -3000, -300), 40, false }, { MUELLE_AUBERDINE, 60 } })
  REVISA(transporte(176310), "cruzar directo (100 s, sin parar en Costasur) no volvió el directo a la red")
  local ap = V.Aprendido().barcos[176310]
  REVISA(ap and (ap.a or ap.b), "el directo no quedó anotado como un barco (no se compartiría)")
  local _, desp, tDesp = ruta(1, MENETHIL, AUBERDINE)
  REVISA(desp == "176310", "con el directo visto, «Llévame» de Menethil a Auberdine no lo toma: " .. desp)
  REVISA(tDesp and tAntes and tDesp < tAntes, format("el directo no ahorra tiempo (%s s contra %s s)", tostring(tDesp), tostring(tAntes)))
  -- Se comparte como lo demás aprendido (La Jauría manda lo que mediste tú).
  local Ma = NS_OF("Alfa_Manada")
  local Vj = Ma and Ma.Viajes
  if Vj and Vj.Propios then
    local hay = false
    for _, x in ipairs(Vj.Propios()) do if x[1]:find("^b:176310:") then hay = true end end
    REVISA(hay, "el directo aprendido no sale para compartir con la manada")
  end
  -- Lo que llega de la manada (V.Anotar de otro) también lo vuelve.
  limpio()
  V.Anotar("barco", { id = 176310, lado = "a", salida = ahora, viaje = 95 }, true)
  REVISA(transporte(176310), "el directo que te pasó la manada no volvió a la red")
  -- La ronda: de Menethil te paras en Costasur.
  limpio()
  viajar({ { MUELLE_MENETHIL, 0 }, { p(0, -2500, -700), 30, false }, { MUELLE_COSTASUR, 100 } })
  local r = VP.Cuenta().rondas and VP.Cuenta().rondas[11167]
  REVISA(r and (r.visto or 0) >= 1, "parar en Costasur no confirmó la ronda")
  REVISA(not transporte(176310), "parar en Costasur volvió el directo")
  -- Cruzar de Menethil a Auberdine tardando lo de la ronda (sin pararte en Costasur): es la ronda.
  limpio()
  viajar({ { MUELLE_MENETHIL, 0 }, { p(0, -2500, -700), 100, false }, { MUELLE_AUBERDINE, 190 } })
  REVISA(not transporte(176310), "un cruce tan largo como la ronda volvió el directo")
  r = VP.Cuenta().rondas[11167]
  REVISA(r and (r.visto or 0) >= 1, "un cruce por la ronda no la confirmó")
end)

PASO("2. La facción de una nave de las dos se aprende", function()
  limpio()
  local horda = function() return "Horde", "Horda" end
  local uf = UnitFactionGroup
  UnitFactionGroup = horda
  local t = transporte(11398)
  REVISA(t and t.faccion == 3, "la nave de Dalaran debía empezar de las dos facciones")
  local parada = t and { c = t.a.c, wx = t.a.wx, wy = t.a.wy }
  local function esperar()
    local puntos = { { parada, 0 } }
    for _ = 1, 30 do puntos[#puntos + 1] = { parada, 30 } end -- 15 min sin que te lleve
    viajar(puntos)
    if VP.Muelle then VP.Muelle(false) end
    viajar({ { p(0, 0, 0), 60 } })
  end
  esperar()
  REVISA(transporte(11398).faccion == 3, "una sola espera ya la cerró")
  esperar()
  REVISA(transporte(11398).faccion == 1, "dos esperas sin que te lleve no la cerraron a la Horda: " .. tostring(transporte(11398).faccion))
  local _, ids = ruta(2, CIMA, ISLA_META)
  REVISA(ids:find("11457", 1, true) and not ids:find("11398", 1, true), "la Horda sigue tomando la nave cerrada: " .. ids)
  -- Usarla la abre otra vez.
  VP.Usada(transporte(11398))
  REVISA(transporte(11398).faccion == 3, "usarla no la volvió a abrir para tu facción")
  UnitFactionGroup = uf
end)

local function flecha(faccion, desde, map, x, y, nombre, mundo)
  UnitFactionGroup = function() return faccion, faccion end
  local yo = { c = desde.c, wx = desde.wx, wy = desde.wy }
  Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
  Cl.EnInstancia = function() return false end
  if VP.Olvidar then VP.Olvidar() end
  if S then S.legs, S.para, S.camino, S.llego, S.sucio, S.ci = nil, nil, nil, nil, false, 1 end
  V.Destino(map, x, y, nombre, { mundo = mundo })
  V.Muestra()
  return V.Tramos() or {}, yo
end

PASO("3. La caminata a la nave lleva a lo alto de la torre", function()
  limpio()
  local legs, yo = flecha("Horde", CIMA, 2665, 60, 70, "Isla Zephras", ISLA_META)
  local nave, camina
  for i, leg in ipairs(legs) do
    if leg.kind == "zeppelin" and leg.to and leg.to.c == 2991 then nave, camina = leg, legs[i - 1] end
  end
  REVISA(camina and camina.kind == "walk", "no hay caminata a la nave de Mulgore")
  REVISA(camina and camina.to.z and abs(camina.to.z - 190) <= 6, "la caminata no sabe a qué piso va: " .. tostring(camina and camina.to.z))
  -- Y la flecha se lo pide al mapa a pie (Senderos) con esa altura.
  -- (1.5.8, integración: el seguidor pregunta con V.PedirCamino y la altura va en op.z2; V.Camino es lo
  -- de antes, para el seguidor sin el buscador nuevo)
  local viejo, viejoPedir, crudoPedir, pedida = V.Camino, V.PedirCamino, rawget(V, "PedirCamino"), nil
  V.Camino = function(c, x1, y1, x2, y2, out, z2) pedida = z2 return nil, "sinDatos" end
  if viejoPedir then
    V.PedirCamino = function(c, x1, y1, x2, y2, op)
      if type(op) == "table" and op.leer then return nil, "sinCache" end -- (leer sin buscar: el plan, el mapa)
      pedida = type(op) == "table" and op.z2 or nil
      return { estado = "fallo", motivo = "sinDatos", version = 1, reintento = NOW + 15, c = c, tx = x2, ty = y2,
        desde = { x = x1, y = y1 } }
    end
  end
  if S then S.ci, S.camino, S.caminoEn, S.busca = 1, nil, nil, nil end
  yo.wx, yo.wy = yo.wx + 10, yo.wy + 10
  NOW = NOW + 30
  V.Muestra()
  V.Camino = viejo
  if viejoPedir then rawset(V, "PedirCamino", crudoPedir) end
  REVISA(pedida and abs(pedida - 190) <= 6, "la flecha no pide el camino al piso de la torre: " .. tostring(pedida))
  if V.Soltar then V.Soltar() end
end)

PASO("4. Las paradas nuevas se nombran con el área del juego", function()
  limpio()
  local viejo = C_Map.GetAreaInfo
  C_Map.GetAreaInfo = function(id) return "Area" .. tostring(id) end
  local legs = flecha("Horde", CIMA, 2665, 60, 70, "Isla Zephras", ISLA_META)
  -- (y los pines de muelles y los horarios del mapa: V.LugaresDeViaje)
  local enMapa
  for _, t in ipairs((V.LugaresDeViaje() or {}).transportes or {}) do if t.id == 11457 then enMapa = t end end
  C_Map.GetAreaInfo = viejo
  REVISA(enMapa and enMapa.a.name == "Area" .. tostring(transporte(11457).areaA), "el pin de la parada de Mulgore no lleva su nombre: " .. tostring(enMapa and enMapa.a.name))
  local nave
  for _, leg in ipairs(legs) do if leg.kind == "zeppelin" and leg.to and leg.to.c == 2991 then nave = leg end end
  local t = transporte(11457)
  REVISA(nave and t and nave.from.name == "Area" .. tostring(t.areaA), "la parada de Mulgore no se nombra con su área: " .. tostring(nave and nave.from.name))
  REVISA(nave and t and nave.to.name == "Area" .. tostring(t.areaB), "la parada de la isla no se nombra con su área: " .. tostring(nave and nave.to.name))
  if V.Soltar then V.Soltar() end
end)

PASO("5. Un vuelo con guion se aprende como un salto", function()
  limpio()
  local enVuelo, yo = false, p(2991, 2400, 500)
  CON(Cl, { EnVuelo = function() return enVuelo end, PosicionJugador = function() return yo.c, yo.wx, yo.wy end }, function()
    VP.Servidor = function() return ahora end
    VP.AlPerderControl()
    enVuelo = true
    RUN_TIMERS(3)
    ahora = ahora + 40
    yo = p(2991, 3014.2, 134.7) -- el maestro de vuelo del pico (TaxiNodes 3361)
    enVuelo = false
    VP.AlAterrizar()
    VP.Servidor = servidor
  end)
  local s = VP.Cuenta().saltos[1]
  REVISA(s and s.guion and cerca(s.b, p(2991, 3014, 135), 3), "el vuelo con guion al pico de la isla no se anotó")
end)

PASO("6. «Teletransportes de tu clase» y «Avisar los rodeos»", function()
  limpio()
  -- Un mago lejos de Ventormenta con Teletransporte: Ventormenta listo.
  local campos = { ConoceHechizo = function(id) return id == 3561 end, CuantosObjetos = function() return 5 end,
    RecargaHechizo = function() return 0, 0 end, PosicionJugador = function() return 1, -3615.5, -4467.3 end,
    EnInstancia = function() return false end }
  CON(Cl, campos, function()
    UnitFactionGroup = function() return "Alliance", "Alianza" end
    V.Destino(1453, 50, 50, "Ventormenta", { mundo = p(0, -8913, 554) })
    local function usaHechizo()
      VP.Olvidar()
      for _, l in ipairs(V.Ruta() or {}) do if l.kind == "teleport" then return true end end
      return false
    end
    REVISA(usaHechizo(), "con «Teletransportes de tu clase» prendido la ruta no usa el hechizo")
    B.PonerAjuste("nav.teleports", false)
    REVISA(not usaHechizo(), "con «Teletransportes de tu clase» apagado la ruta sigue usando el hechizo")
    B.PonerAjuste("nav.teleports", true)
    if V.Soltar then V.Soltar() end
  end)
  -- El aviso de un pueblo enemigo bajo su tramo.
  local Arrow = Alfa and Alfa.Nav and Alfa.Nav.arrow
  REVISA(Arrow and Arrow.TomarAviso and Arrow.Aviso, "no encuentro el aviso de la flecha")
  if not (Arrow and Arrow.TomarAviso) then return end
  local T = { TakeWarning = function() return "Pueblo enemigo: Prueba" end }
  B.PonerAjuste("nav.detourCaption", false)
  Arrow.TomarAviso(T)
  local _, hasta = Arrow.Aviso()
  REVISA(hasta and hasta - GetTime() <= 10, "con «Avisar los rodeos» apagado el aviso no se va a los segundos")
  B.PonerAjuste("nav.detourCaption", true)
  Arrow.TomarAviso(T)
  _, hasta = Arrow.Aviso()
  REVISA(hasta == math.huge, "con «Avisar los rodeos» prendido el aviso no se queda toda la caminata")
  Arrow.TomarAviso({ TakeWarning = function() return nil end })
  REVISA(Arrow.Aviso() == nil, "con «Avisar los rodeos» prendido el aviso no se va con su tramo")
  B.PonerAjuste("nav.detourCaption", false)
end)

PASO("7. Las tarjetas usan K.OPACIDAD.tarjeta", function()
  for _, ruta in ipairs({ "motor/Alfa/Nav/Arrow.lua", "motor/Alfa/Nav/Alerts.lua" }) do
    local f = io.open(ruta, "rb")
    local t = f and f:read("*a") or ""
    if f then f:close() end
    for v in t:gmatch("alfaFondo%s*=%s*([^,}]+)") do
      REVISA(v:find("K.OPACIDAD", 1, true), ruta .. ": una tarjeta con su propia opacidad: " .. v)
    end
    REVISA(t:find("K.OPACIDAD.tarjeta", 1, true), ruta .. ": no usa K.OPACIDAD.tarjeta")
  end
end)

AlfaDB.alfaViaje = cuentaAntes
VP.RedCambio()
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
