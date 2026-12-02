-- Análisis 1.5.5 (navegación, solo medir; no es una prueba de la suite).
--
-- La captura de Toxic en Ventormenta (Casco Antiguo, 76.3, 53.8, Alianza, nivel 35):
--   * la flecha: «2494 yd · Compra 5 de Agua de manantial refrescante · ≈ 6 min a pie»
--   * el rastreador, bajo «Junta 41 de Serviola moteada cruda»: «584 yd al sureste · 1 min 23 s»
--   * el vendedor de agua elegido está en Elwynn, aunque dentro de Ventormenta hay varios.
-- Aquí se reproduce con los datos reales de Alfa y se imprime cada cifra con su origen
-- (líneas «MIDE: ...»). Lo que se espera ver está en docs/notas-1.5.5/analisis-navegacion.md.
--   ALFA_DIST=dist-analisis-nav python -I tools/escena.py analisis_nav_coherencia.lua
PRUEBA_AREA("análisis navegación: coherencia")
PRUEBA_ENTRAR()
do
  local G0 = rawget(_G, "AlfaGuia")
  while G0 and G0.Pestanas and #G0.Pestanas() > 0 do G0.CerrarPestana(1, true) end
  RUN_TIMERS(3)
end
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local Ru = NS_OF("Alfa_Rutas")
local AD = rawget(_G, "AlfaDatos")
local function MIDE(...) print("MIDE: " .. string.format(...)) end

---------------------------------------------------------------------------
-- El mundo: Elwynn (1429) contiene a Ventormenta; el jugador en Casco Antiguo
---------------------------------------------------------------------------
local ELWYNN = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 }
local MARCOS = { [1429] = ELWYNN,
  [1453] = { c = 0, top = -7995.83, left = 1722.92, bottom = -9154.17, right = -14.584 },
  [1424] = { c = 0, top = 1066.666, left = 1733.333, bottom = -2133.333, right = -866.666 } }
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local function XY(v) if v.GetXY then return v:GetXY() end return v.x, v.y end
local CM = C_Map
CM.GetMapPosFromWorldPos = function(c, pos, pedido)
  local wx, wy = XY(pos)
  for _, id in ipairs(pedido and { pedido } or { 1453, 1429, 1424 }) do
    local f = MARCOS[id]
    if f and c == f.c then
      local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
      if px >= 0 and px <= 1 and py >= 0 and py <= 1 then return id, V2(px, py) end
    end
  end
  return nil
end
CM.GetWorldPosFromMapPos = function(ui, pos)
  local f = MARCOS[ui]
  if not f then return nil end
  local x, y = XY(pos)
  return f.c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
end
local yo = { wx = -8619.0, wy = 397.2 } -- Casco Antiguo (Ventormenta 76.3, 53.8)
CM.GetBestMapForUnit = function() return 1453 end
CM.GetPlayerMapPosition = function() local _, p = CM.GetMapPosFromWorldPos(0, V2(yo.wx, yo.wy), 1453) return p or V2(0.5, 0.5) end
UnitRace = function() return "Humano", "Human", 1 end
UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitLevel = function() return 35 end
GetUnitSpeed = function() return 0, 7, 7, 4.72 end -- parado, a pie

PASO("los datos reales: quién vende el agua (159) y cuál queda más cerca", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargó Alfa_Datos")
  local objOk = AD.CargarObjetos and AD.CargarObjetos()
  local c, x, y = N.Cliente.PosicionJugador()
  MIDE("tu lugar en el mundo: c=%s wx=%.0f wy=%.0f", tostring(c), x or 0, y or 0)
  local function masCerca(lista)
    local mejor, dm
    for _, npc in ipairs(lista or {}) do
      for _, p in ipairs(AD.Mundo(npc)) do
        if p.c == c then
          local d = math.sqrt((p.wx - x) ^ 2 + (p.wy - y) ^ 2)
          if not dm or d < dm then mejor, dm = npc, d end
        end
      end
    end
    return mejor, dm
  end
  local f = AD.Fuentes(159)
  local fd = objOk and AD.FuentesDe and AD.FuentesDe(159) or nil
  local n1, d1 = masCerca(f and f.vende)
  MIDE("AlfaDatos.Fuentes(159).vende: %d vendedores; el más cercano en recta: PNJ %s a %.0f yd", f and #f.vende or 0, tostring(n1), d1 or -1)
  if fd then
    local n2, d2 = masCerca(fd.vende)
    MIDE("AlfaDatos.FuentesDe(159).vende (catálogo, lo que usan Oficios/Conseguir/Enciclopedia): %d vendedores (ids %s..%s); el más cercano en recta: PNJ %s a %.0f yd",
      #fd.vende, tostring(fd.vende[1]), tostring(fd.vende[#fd.vende]), tostring(n2), d2 or -1)
    -- lo que hace Oficios con esa lista (Of.MasCercano, al armar la guía)
    local Of = Ru.OficiosGuia
    if Of and Of.MasCercano then
      local npc = Of.MasCercano({ fac = "A" }, AD, fd.vende)
      MIDE("Oficios: compraDe -> Of.MasCercano(FuentesDe.vende) = PNJ %s (el de la captura: 152, Villanorte)", tostring(npc))
    end
  else
    MIDE("el catálogo de objetos no cargó en el banco (FuentesDe sin medir aquí)")
  end
  local mf = AD.MejorFuente and AD.MejorFuente(159)
  local mfp = mf and AD.Mundo(mf.id)[1]
  MIDE("AlfaDatos.MejorFuente(159) = %s %s (pct %s) en c=%s wx=%s wy=%s («Guíame» de Comercio, Pesca y Mis planes)",
    tostring(mf and mf.tipo), tostring(mf and mf.id), tostring(mf and mf.pct), tostring(mfp and mfp.c), tostring(mfp and mfp.wx), tostring(mfp and mfp.wy))
  if Ru.Guias and Ru.Guias.PasosObjeto then
    local pasos = Ru.Guias.PasosObjeto(159, 5)
    local g = pasos and pasos[1] and pasos[1].goals[1]
    MIDE("Guías.PasosObjeto(159, 5): la meta es «%s» (npc %s): %s", tostring(g and g.t), tostring(g and g.npc),
      (g and g.t == "collect") and "«junta» agua: el motor la busca en el botín de criaturas" or "comprar")
  end
end)

---------------------------------------------------------------------------
-- La guía de la captura: un paso de Cocina con «Junta 41 Serviola» y «Compra 5 agua»
---------------------------------------------------------------------------
PASO("el paso de la captura: ¿a qué meta va la flecha y qué dice el rastreador?", function()
  local danil = AD.Mundo(152)[1]
  local mapa, mx, my = AD.EnMapa(danil.c, danil.wx, danil.wy)
  G.Catalogo(1, { { "analisis/nav", nil, "A", nil, nil, 1, 60, 1453, "prueba" } })
  G.Registrar({ id = "analisis/nav", esquema = 1, faccion = "A", niveles = { 1, 60 }, zona = 1453, categoria = "prueba",
    pasos = { { objetivos = {
      { tipo = "juntar", objeto = 4603, cuantos = 41 },
      { tipo = "comprar", objeto = 159, cuantos = 5, pnj = 152, mapa = mapa, x = mx, y = my },
    } } } })
  REVISA(G.Abrir("analisis/nav") ~= nil, "no abrió la guía")
  RUN_TIMERS(3)
  local i, v = G.PasoVivo()
  local m1 = v and v.objetivos[1]
  MIDE("paso vivo %s; meta de ahora (v.actual) = %s «%s»; lugar de esa meta: %s", tostring(i), tostring(v and v.actual),
    tostring(m1 and m1.texto), tostring(m1 and m1.mapa))
  MIDE("AlfaDatos.Fuentes(4603) (Serviola) = %s -> «juntar» sin lugar", tostring(AD.Fuentes(4603)))
  local dm, dx, dy, et, meta = G.Destino()
  MIDE("G.Destino() -> meta %s «%s» en %s (%.1f, %.1f): la flecha va a OTRA meta que la que el rastreador pone arriba",
    tostring(meta and meta.indice), tostring(et), tostring(dm), dx or 0, dy or 0)
  local t = N.Viaje.DestinoActual()
  MIDE("N.Viaje.DestinoActual(): «%s» (paso %s, meta %s)", tostring(t and t.label), tostring(t and t.stepIndex), tostring(t and t.goalIndex))
  local Rs = Ru.Rastreador
  local txt, tono, label, seg = Rs.Distancia()
  MIDE("Rastreador (Rs.Distancia): «%s» · %s s (recta / velocidad de ahora o 7; sin ×1,25 ni camino)", tostring(txt), tostring(seg and math.floor(seg + 0.5)))
  MIDE("recta al destino: %.0f yd (V.DistanciaDestino); a 7 yd/s: %.0f s; ×1,25 a 7 yd/s (ficha del mapa 1.5.4): %.0f s",
    N.Viaje.DistanciaDestino() or -1, (N.Viaje.DistanciaDestino() or 0) / 7, (N.Viaje.DistanciaDestino() or 0) * 1.25 / 7)
end)

PASO("el mismo paso con «Compra» sin lugar fijo: el motor elige del botín antes que de los vendedores", function()
  G.Registrar({ id = "analisis/nav", esquema = 1, faccion = "A", niveles = { 1, 60 }, zona = 1453, categoria = "prueba",
    pasos = "C159x5\n" })
  RUN_TIMERS(3)
  local _, v = G.PasoVivo()
  local m = v and v.objetivos[1]
  local w = m and m.mundo
  local d = w and w.wx and math.sqrt((w.wx - yo.wx) ^ 2 + (w.wy - yo.wy) ^ 2)
  -- ¿es un vendedor o una criatura?
  local quien
  for _, npc in ipairs(AD.Fuentes(159).vende) do
    for _, p in ipairs(AD.Mundo(npc)) do if w and p.wx == w.wx and p.wy == w.wy then quien = "vendedor " .. npc end end
  end
  if not quien then
    for _, s in ipairs(AD.Fuentes(159).obj) do
      for _, p in ipairs(AD.Mundo(-s.id)) do if w and p.wx == w.wx and p.wy == w.wy then quien = "objeto del mundo que lo trae " .. s.id .. " (" .. s.pct .. " %)" end end
    end
  end
  if not quien then
    for _, s in ipairs(AD.Fuentes(159).pnj) do
      for _, p in ipairs(AD.Mundo(s.id)) do if w and p.wx == w.wx and p.wy == w.wy then quien = "criatura que lo suelta " .. s.id .. " (" .. s.pct .. " %)" end end
    end
  end
  MIDE("«%s» sin @ ni =: el lugar es %s a %.0f yd (el vendedor 1328 está a 7 yd)", tostring(m and m.texto), tostring(quien), d or -1)
end)

PASO("un destino puesto por otro módulo («Llévame», clic en el mapa) y la guía cambia de paso", function()
  local V = N.Viaje
  G.Registrar({ id = "analisis/nav", esquema = 1, faccion = "A", niveles = { 1, 60 }, zona = 1453, categoria = "prueba",
    pasos = "I=0,-8700,350,10\nI=0,-8800,600,10\n" })
  RUN_TIMERS(3)
  local guia = V.DestinoActual()
  local mano = V.Destino(1453, 50, 50, "Llévame (de otro módulo)")
  RUN_TIMERS(1)
  MIDE("antes: la flecha va a «%s» (puesto a mano: %s)", tostring(V.DestinoActual() and V.DestinoActual().label), tostring(V.DestinoPropio()))
  -- llegas a la meta del paso 1: la guía pasa al paso 2 (lo que emite el motor propio)
  yo.wx, yo.wy = -8700, 350
  local P = G._p
  if P and P.RevisarLlegada then P.RevisarLlegada() end
  RUN_TIMERS(3)
  MIDE("la guía va en el paso %s; la flecha sigue en «%s» (puesto a mano: %s) -> nadie emite STEP_CHANGED desde la 1.5.0",
    tostring(G.PasoVivo()), tostring(V.DestinoActual() and V.DestinoActual().label), tostring(V.DestinoPropio()))
  AlfaBase.Emitir("STEP_CHANGED")
  RUN_TIMERS(3)
  MIDE("con STEP_CHANGED (el mensaje del motor viejo) se suelta: la flecha va a «%s» (puesto a mano: %s)",
    tostring(V.DestinoActual() and V.DestinoActual().label), tostring(V.DestinoPropio()))
  yo.wx, yo.wy = -8619.0, 397.2
end)

PASO("se cierra", function()
  local G0 = rawget(_G, "AlfaGuia")
  while G0 and G0.Pestanas and #G0.Pestanas() > 0 do G0.CerrarPestana(1, true) end
  RUN_TIMERS(3)
  REVISA(true, "")
end)

PRUEBA_FIN()
