-- Prueba de la 1.5.0 (pedido de Toxic: «el mapa de Alfa tiene que verse como en la 1.4.6 o
-- mejor, no acepto otra cosa»): el estilo «terreno» de vuelta, de fábrica. Los mosaicos del
-- minimapa del propio juego cosidos sin costura (la tabla de mosaicos de TerrainWorldMap, MIT,
-- en Alfa_Mundo/TerrenoDatos.lua), colocados por N.Cliente (el marco del continente en yardas,
-- aquí el de tools/mapas.json) sin A.Compat.
-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- El banco no tiene las imágenes del minimapa (render.py las dibuja como un suelo de tono
-- parejo con su orilla marcada, para ver la rejilla); todo se revisa con números:
--   1. de fábrica, el estilo es el terreno y el terreno se puede ver (988 + 736 mosaicos);
--   2. cada mosaico cae en su lugar del mundo: su rectángulo en el lienzo es el de la fórmula
--      de la 1.4.6 con el marco del continente de tools/mapas.json, y el mosaico bajo el centro
--      de Elwynn (su marco en tools/mapas.json) cae bajo el centro de Elwynn en el mapa;
--   3. sin huecos entre vecinos: cada lado con vecino se mete medio texel bajo él (ni raya ni
--      escalón) y la tierra de la vista (la rejilla que midió el juego) queda cubierta;
--   4. solo se cargan los de la vista (más un margen) y los lejanos se sueltan;
--   5. se piden unos pocos por cuadro (POR_CUADRO), con su fundido;
--   6. en combate también se carga (1.7.1), de menos en menos por cuadro, y no queda un hueco;
--   7. nada estirado: ni el mundo, ni el continente (a ningún zoom), ni un mosaico (el tope del zoom);
--   8. el estilo clásico sigue (el arte de las zonas, sin mosaicos);
--   9. las ciudades encima del terreno, con su tono;
--  10. los nombres de las salidas y los portales nunca se enciman ni quedan bajo la tarjeta
--      «Así se usa» (los de la captura de paridad: «Hacia Ventormenta» y «Hacia Bosque de
--      Elwynn (niv. 1-11)»).
-- Con BANCO_FOTOS_MAPA=sufijo deja tools/banco/shot-150-terreno-<vista>-<sufijo>.png.
PRUEBA_AREA("1.5.0 mapa: el terreno")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Lz, Geo, Mc = Mu.Lienzo, Mu.Geo, Mu.Marcas
local foto = os.getenv("BANCO_FOTOS_MAPA")
SNAPSHOTS = SNAPSHOTS or {}
local W
local function snap(nombre)
  if not foto or not W then return end
  local entries, l, b, w, h = DUMP(W)
  SNAPSHOTS["150-terreno-" .. nombre .. "-" .. foto] = { entries = entries, l = l, b = b, w = w, h = h }
end

local YARDAS = 1600 / 3
local TOPE_POR_CUADRO = 40
N.Datos("mundo").atajosVistos = true -- (la tarjeta «Así se usa» solo en el paso 10)

-- Los mosaicos cargados ahora: { t, reg, col, fila }
local function cargados()
  local out = {}
  for _, reg in ipairs(Lz.Terreno and Lz.Terreno() or {}) do
    for k, t in pairs(reg.tex or {}) do
      if t.alfaCargado then out[#out + 1] = { t = t, reg = reg, col = math.floor(k / 64), fila = k % 64 } end
    end
  end
  return out
end

-- El rectángulo de un mosaico en el lienzo (sus anclas: TOPLEFT sobre el marco del continente,
-- que está en la esquina del lienzo). -> x0, y0, x1, y1
local function rectLienzo(t)
  local p = rawget(t, "_points")[1]
  local x0, y0 = p[4], -p[5]
  local w, h = rawget(t, "_w") or t:GetWidth(), rawget(t, "_h") or t:GetHeight()
  return x0, y0, x0 + w, y0 + h
end

-- El rectángulo esperado del mosaico (col, fila) en el lienzo, sin A.Compat ni Lienzo: el
-- marco del continente de tools/mapas.json (yardas) y su rectángulo en 947.
local function esperado(cont, col, fila)
  local m = BANCO_MAPAS_MARCOS and BANCO_MAPAS_MARCOS[cont]
  local l, r, t, b = Geo.Rect(cont)
  if not (m and l) then return nil end
  local Wl, Hl = Lz.Tamano()
  local function x(wy) return (l + (r - l) * (wy - m.left) / (m.right - m.left)) * Wl end
  local function y(wx) return (t + (b - t) * (wx - m.top) / (m.bottom - m.top)) * Hl end
  local xa, xb = x((32 - col) * YARDAS), x((31 - col) * YARDAS)
  local ya, yb = y((32 - fila) * YARDAS), y((31 - fila) * YARDAS)
  return math.min(xa, xb), math.min(ya, yb), math.max(xa, xb), math.max(ya, yb)
end

---------------------------------------------------------------------------
PASO("1. de fábrica, el terreno (y se puede ver)", function()
  REVISA(rawget(_G, "BANCO_FIEL"), "esta prueba es del banco fiel (BANCO_FIEL=1)")
  REVISA(N.Ajuste("mundo.estiloMapa") == "terreno", "el estilo de fábrica no es el terreno: " .. tostring(N.Ajuste("mundo.estiloMapa")))
  local T = Mu.TERRENO
  REVISA(type(T) == "table" and T[1414] and T[1415], "falta la tabla de mosaicos (TerrenoDatos.lua)")
  local cuenta = {}
  for cont, l in pairs(T or {}) do
    local n = 0
    for i = 3, #l, 4 do n = n + l[i] end
    cuenta[cont] = n
  end
  REVISA(cuenta[1414] == 988 and cuenta[1415] == 736, ("los mosaicos no son los de la 1.4.6: Kalimdor %s, Reinos del Este %s"):format(tostring(cuenta[1414]), tostring(cuenta[1415])))
  Mu.Ventana.Abrir()
  W = rawget(_G, "AlfaMundoMapa")
  REVISA(W and W:IsShown(), "no se abrió el mapa de Alfa")
  TIEMPO(1.5)
  REVISA(Lz.Estilo() == "terreno", "el lienzo no está en el estilo terreno")
  REVISA(not Lz.TerrenoRoto(), "el lienzo dice que el terreno no se puede ver")
  REVISA(not Lz.ArteDeZonas(), "con el terreno se pintan las piezas de las zonas (del continente se pasa directo al terreno)")
  REVISA(#cargados() > 0, "al abrir el mapa sobre ti no se cargó ningún mosaico")
  snap("abrir")
end)

---------------------------------------------------------------------------
PASO("2. cada mosaico cae en su lugar del mundo", function()
  Mu.Ventana.IrAZona(1429)
  TIEMPO(1.5)
  local lista = cargados()
  REVISA(#lista > 0, "sobre Elwynn no hay mosaicos cargados")
  local malos, peor, ejemplo = 0, 0, nil
  for _, m in ipairs(lista) do
    local ex0, ey0, ex1, ey1 = esperado(m.reg.cont, m.col, m.fila)
    if ex0 then
      local x0, y0, x1, y1 = rectLienzo(m.t)
      -- (cada lado con vecino se mete medio texel; uno recortado por el continente queda en su orilla)
      local tol = math.max(ex1 - ex0, ey1 - ey0) / 256 * 0.5 + 1e-3
      local reg = m.reg
      local function cerca(a, b, borde) return math.abs(a - b) <= tol or (borde and math.abs(a - borde) <= 1e-3) end
      local d = math.max(math.abs(x0 - ex0), math.abs(x1 - ex1), math.abs(y0 - ey0), math.abs(y1 - ey1))
      if not (cerca(x0, ex0, reg.x0) and cerca(x1, ex1, reg.x1) and cerca(y0, ey0, reg.y0) and cerca(y1, ey1, reg.y1)) then
        malos = malos + 1
        if d > peor then
          peor = d
          ejemplo = ("%d:%d_%d en %.2f,%.2f-%.2f,%.2f (esperado %.2f,%.2f-%.2f,%.2f)"):format(reg.cont, m.col, m.fila, x0, y0, x1, y1, ex0, ey0, ex1, ey1)
        end
      end
    end
  end
  REVISA(malos == 0, ("%d de %d mosaicos fuera de su lugar (el peor por %.2f unidades): %s"):format(malos, #lista, peor, tostring(ejemplo)))
  -- El centro de Elwynn (su marco en yardas, de tools/mapas.json) está en el mosaico que cae bajo
  -- el centro de Elwynn en el mapa de Alfa.
  local m = BANCO_MAPAS_MARCOS and BANCO_MAPAS_MARCOS[1429]
  REVISA(m, "falta el marco de Elwynn (tools/mapas.json)")
  if not m then return end
  local wx, wy = (m.top + m.bottom) / 2, (m.left + m.right) / 2
  local col, fila = math.floor(32 - wy / YARDAS), math.floor(32 - wx / YARDAS)
  local l, t, w, h = Lz.RectZona(1429)
  local Wl, Hl = Lz.Tamano()
  local cx, cy = (l + w / 2) * Wl, (t + h / 2) * Hl
  local hay
  for _, c in ipairs(lista) do
    if c.reg.cont == 1415 and c.col == col and c.fila == fila then hay = c end
  end
  REVISA(hay, ("el mosaico del centro de Elwynn (%d_%d) no está cargado"):format(col, fila))
  if hay then
    local x0, y0, x1, y1 = rectLienzo(hay.t)
    REVISA(cx >= x0 - 0.01 and cx <= x1 + 0.01 and cy >= y0 - 0.01 and cy <= y1 + 0.01,
      ("el centro de Elwynn (%.2f, %.2f) no cae en su mosaico %d_%d (%.2f,%.2f-%.2f,%.2f)"):format(cx, cy, col, fila, x0, y0, x1, y1))
  end
  snap("elwynn")
end)

---------------------------------------------------------------------------
PASO("3. sin huecos entre vecinos y la tierra cubierta", function()
  local lista = cargados()
  local por = {}
  for _, m in ipairs(lista) do por[m.reg.cont .. ":" .. m.col .. ":" .. m.fila] = m end
  local pares, huecos, gordos, ejemplo = 0, 0, 0, nil
  for _, m in ipairs(lista) do
    local x0, y0, x1, y1 = rectLienzo(m.t)
    local texel = math.abs(m.reg.bx) / 256
    local texelY = math.abs(m.reg.by) / 256
    local e = por[m.reg.cont .. ":" .. (m.col + 1) .. ":" .. m.fila]
    if e then
      pares = pares + 1
      local a0 = rectLienzo(e.t)
      -- (la columna crece hacia la derecha: el vecino empieza donde este termina, medio texel cada uno)
      local encima = x1 - a0
      if encima < 0.5 * texel then huecos = huecos + 1 ejemplo = ejemplo or ("%d_%d|%d_%d: %.3f"):format(m.col, m.fila, e.col, e.fila, encima) end
      if encima > 1.01 * texel then gordos = gordos + 1 end
    end
    local s = por[m.reg.cont .. ":" .. m.col .. ":" .. (m.fila + 1)]
    if s then
      pares = pares + 1
      local _, b0 = rectLienzo(s.t)
      local encima = y1 - b0
      if encima < 0.5 * texelY then huecos = huecos + 1 ejemplo = ejemplo or ("%d_%d/%d_%d: %.3f"):format(m.col, m.fila, s.col, s.fila, encima) end
      if encima > 1.01 * texelY then gordos = gordos + 1 end
    end
  end
  REVISA(pares > 20, "casi no hay vecinos cargados que revisar (" .. pares .. ")")
  REVISA(huecos == 0, huecos .. " de " .. pares .. " costuras sin meterse bajo el vecino (raya): " .. tostring(ejemplo))
  REVISA(gordos == 0, gordos .. " costuras se meten más de un texel (escalón)")
  -- La tierra de la vista (la rejilla de zonas que midió el juego) cubierta por un mosaico.
  local R = Mu.REJILLA
  local g = type(R) == "table" and R[1415]
  REVISA(g, "falta la rejilla de zonas (RejillaDatos.lua)")
  if not g then return end
  local a = Lz.Ahora()
  local Wl, Hl = Lz.Tamano()
  local l, r, t, b = Geo.Rect(1415)
  local tierra, sin, ejemploT = 0, 0, nil
  -- (1.5.8, bordes) Una casilla sobre un mosaico de puro mar (CostaDatos.lua: ni se carga) no es
  -- tierra: el juego dice la zona de esa agua (el puerto de Ventormenta), pero ahí no hay nada que pintar.
  local mar, regR = {}, nil
  for _, rr in ipairs(Lz.Terreno()) do if rr.cont == 1415 then regR = rr end end
  local C = Mu.COSTA and Mu.COSTA[1415]
  for q, n in tostring(C and C.mar or ""):gmatch("(%d+):%d+:(%d+)") do
    for j = 0, tonumber(n) - 1 do mar[tonumber(q) + j] = true end
  end
  local function deMar(x, y)
    if not regR then return false end
    return mar[math.floor((x - regR.ax) / regR.bx) * 64 + math.floor((y - regR.ay) / regR.by)] or false
  end
  for j = 0, g.lado - 1 do
    for i = 0, g.lado - 1 do
      local u, v = l + (i + 0.5) / g.lado * (r - l), t + (j + 0.5) / g.lado * (b - t)
      local x, y = u * Wl, v * Hl
      if x > a.x0 and x < a.x1 and y > a.y0 and y < a.y1 then
        local zona = N.Mapas.ZonaEn(g, g.lado, (i + 0.5) / g.lado, (j + 0.5) / g.lado)
        if zona and zona > 0 and not deMar(x, y) then
          tierra = tierra + 1
          local cubre = false
          for _, m in ipairs(lista) do
            if m.reg.cont == 1415 and m.t:IsShown() then
              local x0, y0, x1, y1 = rectLienzo(m.t)
              if x >= x0 and x < x1 and y >= y0 and y < y1 then cubre = true break end
            end
          end
          if not cubre then sin = sin + 1 ejemploT = ejemploT or ("zona %d en %.3f, %.3f"):format(zona, u, v) end
        end
      end
    end
  end
  REVISA(tierra > 50, "casi no hay tierra en la vista (" .. tierra .. ")")
  REVISA(sin <= tierra * 0.02, ("%d de %d casillas de tierra de la vista sin mosaico (se ve el agua): %s"):format(sin, tierra, tostring(ejemploT)))
end)

---------------------------------------------------------------------------
PASO("4. solo los de la vista (y un margen); los lejanos se sueltan", function()
  local a = Lz.Ahora()
  local gx, gy = (a.x1 - a.x0) * 0.35, (a.y1 - a.y0) * 0.35
  local lejos, faltan = 0, 0
  for _, m in ipairs(cargados()) do
    local t = m.t
    if t.alfaCx < a.x0 - gx or t.alfaCx > a.x1 + gx or t.alfaCy < a.y0 - gy or t.alfaCy > a.y1 + gy then lejos = lejos + 1 end
  end
  REVISA(lejos == 0, lejos .. " mosaicos cargados lejos de la vista")
  -- todos los de la vista, cargados
  for _, reg in ipairs(Lz.Terreno()) do
    for k in pairs(reg.id) do
      local ex0, ey0, ex1, ey1 = esperado(reg.cont, math.floor(k / 64), k % 64)
      if ex0 and ex1 > a.x0 and ex0 < a.x1 and ey1 > a.y0 and ey0 < a.y1 and ex1 > reg.x0 and ex0 < reg.x1 and ey1 > reg.y0 and ey0 < reg.y1
        and not reg.malo[k] then
        local t = reg.tex[k]
        if not (t and t.alfaCargado and t:IsShown()) then faltan = faltan + 1 end
      end
    end
  end
  REVISA(faltan == 0, faltan .. " mosaicos de la vista sin cargar")
  -- a Kalimdor: los de Elwynn quedan lejos y se sueltan
  Mu.Ventana.IrAZona(1411)
  TIEMPO(1.5)
  local quedan = 0
  for _, m in ipairs(cargados()) do if m.reg.cont == 1415 then quedan = quedan + 1 end end
  REVISA(quedan == 0, quedan .. " mosaicos de los Reinos del Este siguen cargados viendo Durotar")
  REVISA(Lz.Mosaicos() == #cargados(), "la cuenta de cargados no cuadra")
end)

---------------------------------------------------------------------------
PASO("5. unos pocos por cuadro, con su fundido", function()
  -- de golpe a Los Baldíos (nada cargado ahí): la cola los pide de POR_CUADRO en POR_CUADRO
  local antes = {}
  for _, m in ipairs(cargados()) do antes[m.t] = true end
  local l, t, w, h = Lz.RectZona(1413)
  local a = Lz.Ahora()
  Lz.Colocar(l + w / 2, t + h / 2, a.k, a.vw, a.vh, a.z)
  local pedidos = 0
  for _, m in ipairs(cargados()) do if not antes[m.t] then pedidos = pedidos + 1 end end
  REVISA(pedidos > TOPE_POR_CUADRO, "muy pocos mosaicos nuevos para probar la cola (" .. pedidos .. ")")
  local function puestos()
    local n = 0
    for _, m in ipairs(cargados()) do if not antes[m.t] and type(rawget(m.t, "_tex")) == "number" then n = n + 1 end end
    return n
  end
  REVISA(puestos() == 0, "se pusieron archivos en el mismo cuadro en que se pidieron (" .. puestos() .. ")")
  local n0 = puestos()
  Lz.Prueba.Cargar()
  local n1 = puestos()
  REVISA(n1 - n0 > 0 and n1 - n0 <= TOPE_POR_CUADRO, ("en un cuadro se pusieron %d mosaicos (tope %d)"):format(n1 - n0, TOPE_POR_CUADRO))
  -- recién puestos aparecen con fundido (empiezan transparentes)
  local opacos = 0
  for _, m in ipairs(cargados()) do
    if not antes[m.t] and type(rawget(m.t, "_tex")) == "number" and (m.t:GetAlpha() or 0) > 0.99 then opacos = opacos + 1 end
  end
  REVISA(opacos == 0, opacos .. " mosaicos aparecieron de golpe, sin fundido")
  TIEMPO(2)
  REVISA(puestos() == pedidos, ("tras unos cuadros quedaron %d de %d sin poner"):format(pedidos - puestos(), pedidos))
end)

---------------------------------------------------------------------------
PASO("6. en combate el terreno también llega, de menos en menos", function()
  -- (hasta la 1.7.0 no se pedía nada: el mapa abierto en pelea era la pintura del continente, borrosa)
  local pelea = InCombatLockdown
  InCombatLockdown = function() return true end
  local function enVista()
    local a, n = Lz.Ahora(), 0
    for _, m in ipairs(cargados()) do
      local x0, y0, x1, y1 = rectLienzo(m.t)
      if m.t:IsShown() and x1 > a.x0 and x0 < a.x1 and y1 > a.y0 and y0 < a.y1 then n = n + 1 end
    end
    return n
  end
  -- (primero a los Reinos del Este: lo de Kalimdor se suelta)
  Mu.Ventana.IrAZona(1420)
  TIEMPO(1.5)
  local ok, e = pcall(function()
    -- Vallefresno: nada cargado ahí; el mapa va hasta allá en pleno combate
    local l, t, w, h = Lz.RectZona(1440)
    local a = Lz.Ahora()
    Lz.Colocar(l + w / 2, t + h / 2, a.k, a.vw, a.vh, a.z)
    local function faltan() -- (los que esperan su archivo en la cola)
      local n = 0
      for _, m in ipairs(cargados()) do if rawget(m.t, "alfaArchivo") then n = n + 1 end end
      return n
    end
    local peor, cola = 0, faltan()
    local cuadros, antes = 0, cola
    while antes > 0 and cuadros < 200 do
      Lz.Prueba.Cargar()
      cuadros = cuadros + 1
      local n = faltan()
      peor = math.max(peor, antes - n)
      antes = n
    end
    TIEMPO(2)
    print(("MIDE [terreno] en combate: %d mosaicos en la cola, %d cuadros, hasta %d por cuadro"):format(cola, cuadros, peor))
    REVISA(cola > 0 and antes == 0, ("en combate el terreno de la vista no llega: %d en la cola, %d sin poner"):format(cola, antes))
    REVISA(enVista() > 0, "en combate no hay terreno en la vista")
    REVISA(peor > 0 and peor <= 12, "en combate se piden " .. peor .. " mosaicos en un cuadro (tope 12)")
    REVISA(Lz.Tapa() > 0.99, "en combate el terreno no terminó de tapar al continente (tapa " .. tostring(Lz.Tapa()) .. ")")
  end)
  InCombatLockdown = pelea
  if not ok then error(e, 0) end
end)

---------------------------------------------------------------------------
PASO("7. nada estirado, a ningún zoom", function()
  local ppu = FIEL_PIXELES_POR_UNIDAD and FIEL_PIXELES_POR_UNIDAD() or 1
  local a = Lz.Ahora()
  local Wl = Lz.Tamano()
  local l, r, t, b = Geo.Rect(1415)
  local cu, cv = (l + r) / 2, (t + b) / 2
  local peorMosaico, dondeMosaico = 0, nil
  for _, z in ipairs({ 1.2, 1.8, 2.4, 3, 3.6, 4.5, 6, 8, 12, 18 }) do
    local k = a.vw / Wl * z
    Lz.Colocar(cu, cv, k, a.vw, a.vh, z)
    TIEMPO_CORTO(1.5)
    Lz.Colocar(cu, cv, k, a.vw, a.vh, z)
    if rawget(_G, "FIEL_ARTE_ESTIRADO") then
      local lista = FIEL_ARTE_ESTIRADO(W)
      REVISA(#lista == 0, ("a zoom %.1f: %d piezas del mundo o del continente estiradas: %s"):format(z, #lista, tostring(lista[1])))
    end
  end
  -- el tope del zoom: de cerca hasta donde deja la rueda, ningún mosaico a más de 2 píxeles por texel
  Mu.Ventana.IrAZona(1429)
  TIEMPO(1)
  for _ = 1, 12 do
    Mu.Ventana.Rueda(nil, 1)
    TIEMPO_CORTO(0.3)
  end
  TIEMPO(1.5)
  for _, m in ipairs(cargados()) do
    if m.t:IsVisible() then
      local _, _, w, h = RECT_PANTALLA(m.t)
      local tc = rawget(m.t, "_tc4") or { 0, 1, 0, 1 }
      local veces = math.max(w / math.max(1e-6, tc[2] - tc[1]), h / math.max(1e-6, tc[4] - tc[3])) * ppu / 256
      if veces > peorMosaico then peorMosaico, dondeMosaico = veces, m.col .. "_" .. m.fila end
    end
  end
  REVISA(peorMosaico > 0, "de cerca no se ve ningún mosaico")
  REVISA(peorMosaico <= 2.05, ("de cerca un mosaico se ve a %.2f píxeles por texel (%s): el tope del zoom no lo cuida"):format(peorMosaico, tostring(dondeMosaico)))
  local lista = rawget(_G, "FIEL_ARTE_ESTIRADO") and FIEL_ARTE_ESTIRADO(W) or {}
  REVISA(#lista == 0, "de cerca hay arte del mundo o del continente estirado: " .. tostring(lista[1]))
  snap("cerca")
end)

---------------------------------------------------------------------------
PASO("8. el estilo clásico sigue", function()
  N.PonerAjuste("mundo.estiloMapa", "clasico")
  TIEMPO(1.5)
  REVISA(Lz.Estilo() == "clasico", "no cambió al estilo clásico")
  REVISA(Lz.ArteDeZonas(), "con el estilo clásico no se pinta el arte de las zonas")
  REVISA(Lz.Mosaicos() == 0, "con el estilo clásico quedaron " .. Lz.Mosaicos() .. " mosaicos cargados")
  local armadas = 0
  for _, z in ipairs(Lz.Zonas()) do if z.visible and z.armada then armadas = armadas + 1 end end
  REVISA(armadas > 0, "con el estilo clásico ninguna zona a la vista tiene su arte")
  N.PonerAjuste("mundo.estiloMapa", nil)
  TIEMPO(1.5)
  REVISA(Lz.Estilo() == "terreno" and Lz.Mosaicos() > 0, "al volver al terreno no volvieron los mosaicos")
end)

---------------------------------------------------------------------------
PASO("9. las ciudades encima del terreno, con su tono", function()
  Mu.Ventana.IrAZona(1453) -- Ventormenta
  TIEMPO(2)
  local c
  for _, z in ipairs(Lz.Ciudades()) do if z.id == 1453 then c = z end end
  REVISA(c and c.visible and c.marco:IsVisible(), "Ventormenta no se ve sobre el terreno")
  if not (c and c.visible) then return end
  local terreno = Lz.Terreno()[1].marco:GetParent()
  REVISA(c.marco:GetFrameLevel() > terreno:GetFrameLevel(), "la ciudad queda debajo del terreno")
  local t = c.arte and c.arte[1]
  local r, g, b = t and t:GetVertexColor()
  REVISA(r and r < 1 and r >= 0.8, "la ciudad no lleva el tono que la junta con el terreno (" .. tostring(r) .. ")")
  snap("ciudad")
end)

---------------------------------------------------------------------------
-- Los nombres a la vista (pines con nombre y nombres de zona) y los marcos que no se deben
-- tapar, en la pantalla, medidos aquí (sin preguntarle a Marcas).
local function encimados()
  local cajas, malos = {}, {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "amPin") and f:IsVisible() and f.nombre and f.nombre:IsVisible() and (f.nombre:GetText() or "") ~= "" then
      local l, b, w, h = RECT_PANTALLA(f.nombre)
      cajas[#cajas + 1] = { l, b, l + w, b + h, f.nombre:GetText() }
    end
  end
  local tapan = {}
  local atajos = Mu.Ventana.AtajosVisibles and Mu.Ventana.AtajosVisibles()
  if atajos then
    for _, f in ipairs(ALL_FRAMES()) do
      if rawget(f, "Ok") and rawget(f, "Lineas") and f:IsVisible() then
        local l, b, w, h = RECT_PANTALLA(f)
        tapan[#tapan + 1] = { l, b, l + w, b + h }
      end
    end
  end
  for i = 1, #cajas do
    local a = cajas[i]
    for j = i + 1, #cajas do
      local c = cajas[j]
      if a[1] < c[3] - 0.5 and c[1] < a[3] - 0.5 and a[2] < c[4] - 0.5 and c[2] < a[4] - 0.5 then malos[#malos + 1] = "«" .. a[5] .. "» y «" .. c[5] .. "»" end
    end
    for _, t in ipairs(tapan) do
      if a[1] < t[3] and t[1] < a[3] and a[2] < t[4] and t[2] < a[4] then malos[#malos + 1] = "«" .. a[5] .. "» bajo la tarjeta «Así se usa»" end
    end
  end
  return malos, #cajas
end

PASO("10. los nombres de las salidas y los portales nunca se enciman", function()
  -- como la captura de paridad: Elwynn, el botón «+» tres veces, con la tarjeta «Así se usa»
  N.Datos("mundo").atajosVistos = false
  Mu.Ventana.IrAZona(1429)
  TIEMPO(1)
  if Mu.Ventana.MostrarAtajos then Mu.Ventana.MostrarAtajos() end
  for _ = 1, 3 do
    Mu.Ventana.Rueda(nil, 1)
    TIEMPO_CORTO(0.5)
  end
  TIEMPO(1.5)
  local malos, n = encimados()
  REVISA(#malos == 0, #malos .. " nombres encimados (" .. n .. " a la vista): " .. table.concat(malos, ", ", 1, math.min(#malos, 4)))
  snap("nombres")
  -- Dos salidas en el mismo lugar (las de la captura) y otra junto a la tarjeta: nunca encimadas.
  local Pn = N.Pines
  local antes = Pn.Lista("mundo.salidas")
  local a = Lz.Ahora()
  local Wl, Hl = Lz.Tamano()
  -- (a un cuarto de la vista desde la izquierda y arriba, bajo la tarjeta; separadas unos
  -- píxeles para que los pines no se junten en uno, pero sus nombres sí chocarían)
  local function salida(texto, px, py)
    local u = (a.x0 + (a.x1 - a.x0) * 0.3) / Wl + px / (a.k * Wl)
    local v = (a.y0 + (a.y1 - a.y0) * 0.3) / Hl + py / (a.k * Hl)
    local x, y = Geo.AMapa(1415, u, v)
    return { map = 1415, x = x, y = y, icon = "map:pass", size = 13, priority = 1, label = texto, etiqueta = texto, alfaPrueba = true }
  end
  Pn.Capa("mundo.salidas", {
    salida("Hacia Ventormenta", 0, 0), salida("Hacia Bosque de Elwynn (niv. 1-11)", 24, 8),
    salida("Hacia Las Estepas Ardientes", -20, -16),
  })
  TIEMPO(1)
  local malos2, n2 = encimados()
  REVISA(n2 >= 1, "no salió ningún nombre de las salidas de prueba")
  REVISA(#malos2 == 0, "salidas juntas: " .. table.concat(malos2, ", ", 1, math.min(#malos2, 4)))
  local hay
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "amPin") and f.amPin.alfaPrueba and f:IsVisible() and f.nombre:IsVisible() then hay = true end
  end
  REVISA(hay, "ninguna de las salidas juntas conservó su nombre")
  snap("salidas")
  if antes then Pn.Capa("mundo.salidas", antes) else Pn.Limpiar("mundo.salidas") end
  if Mu.Ventana.OcultarAtajos then Mu.Ventana.OcultarAtajos(true) end
end)

---------------------------------------------------------------------------
-- 11. El tope de mosaicos («óptimo en toda PC»): recorriendo rápido cada continente de lado
-- a lado a cada zoom (de 1 a 9, x1,12 cada vez; 15 lugares por zoom; dos cuadros de carga en
-- cada uno), el máximo de mosaicos cargados a la vez. Medido el 30/11/2026 en este banco:
--   sin el tope: 1573 (1365x768) y 1212 (1920x1080); con el tope: 599 y 530;
--   la 1.4.6 (su banco y su build): 424 y 412, pero dejaba el continente estirado hasta ~3,7
--   píxeles por texel. El piso de 599 / 530 es lo que pide la vista sin margen con el continente
--   en su techo de 2 píxeles por texel (nunca se ve estirado).
-- No puede crecer: si un cambio sube el pico, esta prueba falla.
-- 1.5.8 (bordes): los mosaicos de puro mar ya no se cargan (CostaDatos.lua): 599 -> 464 y 530 -> 439.
local PICO = { ["1365x768"] = 464, ["1920x1080"] = 439 }
local function barrido()
  local a = Lz.Ahora()
  local Wl, Hl = Lz.Tamano()
  local vw, vh = a.vw, a.vh
  local base = math.min(vw / Wl, vh / Hl)
  Lz.PicoMosaicos(true)
  for _, cont in ipairs({ 1414, 1415 }) do
    local l, r, t, b = Geo.Rect(cont)
    local z = 1
    while z <= 9 do
      local k = base * z
      for j = 1, 3 do
        for i = 1, 5 do
          Lz.Colocar(l + (r - l) * (0.1 + 0.2 * (i - 1)), t + (b - t) * (0.3 + 0.2 * (j - 1)), k, vw, vh, z)
          Lz.Prueba.Cargar()
          Lz.Prueba.Cargar()
        end
      end
      z = z * 1.12
    end
  end
  return Lz.PicoMosaicos(), vw, vh
end

PASO("11. el tope de mosaicos: el pico al recorrer rápido cada continente no crece", function()
  REVISA(Lz.PicoMosaicos, "falta Lz.PicoMosaicos")
  if not Lz.PicoMosaicos then return end
  Mu.Ventana.IrAZona(1429)
  TIEMPO(1)
  local p1, w1, h1 = barrido()
  print(("MEDIDA pico de mosaicos 1365x768 (vista %dx%d): %d (tope %d)"):format(w1, h1, p1, PICO["1365x768"]))
  REVISA(p1 <= PICO["1365x768"], ("a 1365x768 llegó a %d mosaicos cargados a la vez (tope %d)"):format(p1, PICO["1365x768"]))
  -- 1920x1080: la interfaz a esa medida (escala 768/1080) y la ventana del tamaño que tiene ahí
  local ancho, alto = W:GetSize()
  UIParent:SetScale(768 / 1080)
  W:SetSize(1120, 761)
  Mu.Ventana.Repintar()
  TIEMPO(1)
  local p2, w2, h2 = barrido()
  print(("MEDIDA pico de mosaicos 1920x1080 (vista %dx%d, %.2f px por unidad): %d (tope %d)"):format(w2, h2, Lz.Pixeles(), p2, PICO["1920x1080"]))
  REVISA(p2 <= PICO["1920x1080"], ("a 1920x1080 llegó a %d mosaicos cargados a la vez (tope %d)"):format(p2, PICO["1920x1080"]))
  UIParent:SetScale(1)
  W:SetSize(ancho, alto)
  Mu.Ventana.Repintar()
  TIEMPO(1)
end)

if Mu.Ventana.Cerrar then Mu.Ventana.Cerrar() elseif W then W:Hide() end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(3) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
