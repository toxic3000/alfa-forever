-- banco: BANCO_FIEL=1
-- Análisis (1.5.9b, navegación): la flecha, caminada de verdad, en las caminatas de las guías (analisis159b_nav_caminatas).
-- El caminante sigue la flecha como una persona y CHOCA con lo que el mapa a pie dice que no se cruza (no hay lado entre
-- una celda y la otra): resbala por la pared y, si se atora, rodea hacia el punto del camino que sigue. Solo mide.
-- NAV_BANDO NAV_LISTA (archivo) NAV_CUANTAS=75 NAV_DESDE=0 NAV_DETALLE=1 NAV_UNA=n (solo la n)
PRUEBA_AREA("1.5.9b flecha")
local format, floor, sqrt, max, min, abs, pi = string.format, math.floor, math.sqrt, math.max, math.min, math.abs, math.pi
local atan2 = math.atan2
local BANDO = os.getenv("NAV_BANDO") or "Alianza"
local CUANTAS = tonumber(os.getenv("NAV_CUANTAS") or "75")
local UNA = tonumber(os.getenv("NAV_UNA") or "")
local TRAZA = tonumber(os.getenv("NAV_TRAZA") or "")
local SUAVE = os.getenv("NAV_SUAVE") == "1"
local IDEAL = os.getenv("NAV_IDEAL") == "1" -- (sigue el camino mismo, no la flecha: ¿el modelo de choque es justo?)
local DETALLE = os.getenv("NAV_DETALLE")
local FPS = tonumber(os.getenv("NAV_FPS") or "20")
local LLEGADA_VIEJA = os.getenv("NAV_LLEGADA_VIEJA") == "1"
local llegoNav = false
JUGADOR({ bando = BANDO, nivel = 60, vuelos = {} })
local todas = assert(loadfile(os.getenv("NAV_LISTA")))()
local cam = CAMINANTE({ c = todas[1][4], wx = todas[1][5], wy = todas[1][6], fps = FPS })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local Se = P.Senderos
cam._linea = function() end
if os.getenv("NAV_RELOJ") then RELOJ_CONTADO(tonumber(os.getenv("NAV_RELOJ"))) end
-- NAV_<CONSTANTE>=n cambia una constante del seguidor (para probar valores)
do
  local function poner(f, nombre, v, hondo, visto)
    visto = visto or {}
    if visto[f] then return end
    visto[f] = true
    local i = 1
    while true do
      local n, x = debug.getupvalue(f, i)
      if not n then break end
      if n == nombre then debug.setupvalue(f, i, v) print("constante", nombre, x, "->", v) end
      if type(x) == "function" and hondo > 0 then poner(x, nombre, v, hondo - 1, visto) end
      i = i + 1
    end
  end
  for _, n in ipairs({ "PASILLO", "COS_VUELTA", "APARTE", "HISTERESIS", "LLEGA_MIRA", "CORTE", "MIRA_LEJOS", "MIRA_ADELANTE", "FALTA_ATAJO" }) do
    local v = tonumber(os.getenv("NAV_" .. n) or "")
    if v then poner(P.Seguidor.Paso, n, v, 3) poner(P.Seguidor.Nuevo, n, v, 3) end
  end
end
AlfaBase.Escuchar("NAV_ARRIVED", function(t) if type(t) == "table" and t.label == "meta" then llegoNav = true end end)
N.PonerAjuste("nav.travel", false) -- (solo a pie: aquí se mide la flecha, no el plan)

-- la muestra: repartida por distancia
local CUBOS = { { 30, 100 }, { 100, 300 }, { 300, 700 }, { 700, 1501 } }
local lista = {}
if UNA then lista = { todas[UNA] } lista[1].n = UNA
else
  for _, cu in ipairs(CUBOS) do
    local de = {}
    for i, w in ipairs(todas) do w.n = i if w[10] >= cu[1] and w[10] < cu[2] and w[3] ~= "volar" and w[3] ~= "barco" and w[3] ~= "piedra" then de[#de + 1] = w end end
    local q = floor(CUANTAS / #CUBOS + 0.5)
    for k = 1, min(q, #de) do lista[#lista + 1] = de[floor((k - 0.5) * #de / min(q, #de)) + 1] end
  end
end

---------------------------------------------------------------------------
-- El cuerpo: choca con lo que el mapa a pie no une
---------------------------------------------------------------------------
local cu = {} -- R, C, S = { capas en que puedes estar } (todas las que se unen con por donde viniste) | nil: terreno sin nodo (libre)
local function con(fn)
  local a = P.sincrono
  P.sincrono = true
  local r = { fn() }
  P.sincrono = a
  return unpack(r)
end
local function capasEn(c, R, C)
  local capas, S = {}, nil
  for q = 1, Se.CapasDe(c, R, C, capas) do S = S or {} S[capas[q]] = true end
  return S
end
local function sembrarEn(c, x, y)
  con(function()
    local R, C = Se.Celda(x, y)
    cu.R, cu.C, cu.S = R, C, capasEn(c, R, C)
  end)
end
-- de (R, C, S) al punto (x, y) de al lado -> ok, R2, C2, S2
local function pasaDe(c, R0, C0, S0, x, y)
  local R, C = Se.Celda(x, y)
  if R == R0 and C == C0 then return true, R0, C0, S0 end
  if not S0 then return true, R, C, capasEn(c, R, C) end
  local S2
  -- (1.5.10: y se deja caer por las bajadas del mapa a pie)
  if Se.BajadasDeNodo then
    local ant, S1 = S0, {}
    for k in pairs(ant) do S1[k] = true end
    for k in pairs(ant) do
      Se.BajadasDeNodo(c, R0, C0, k, function(R2, C2, k2)
        if R2 == R0 and C2 == C0 then S1[k2] = true
        elseif R2 == R and C2 == C then S2 = S2 or {} S2[k2] = true
        elseif max(abs(R2 - R), abs(C2 - C)) < max(abs(R2 - R0), abs(C2 - C0)) then S2 = S2 or {} for q in pairs(capasEn(c, R, C) or {}) do S2[q] = true end end
      end)
    end
    S0 = S1
  end
  for k in pairs(S0) do
    Se.Vecinos(c, R0, C0, k, function(R2, C2, k2) if R2 == R and C2 == C then S2 = S2 or {} S2[k2] = true end end)
  end
  -- (NAV_SUAVE: el cuerpo se acomoda en media celda: vale si el lado existe dando la vuelta por una celda vecina)
  if not S2 and SUAVE then
    for k in pairs(S0) do
      Se.Vecinos(c, R0, C0, k, function(Ra, Ca, ka)
        if abs(Ra - R) <= 1 and abs(Ca - C) <= 1 then
          Se.Vecinos(c, Ra, Ca, ka, function(R2, C2, k2) if R2 == R and C2 == C then S2 = S2 or {} S2[k2] = true end end)
        end
      end)
    end
  end
  if not S2 then return false end
  return true, R, C, S2
end
local function pasa(c, x, y) return con(function() return pasaDe(c, cu.R, cu.C, cu.S, x, y) end) end
-- (1.8.0: como el juego, nadas si todo piso en que puedes estar es agua honda; antes el banco decía siempre que no y
-- Piso.lua te sacaba del agua al piso seco de abajo: la flecha te creía en otro piso)
if os.getenv("NAV_SIN_NADO") ~= "1" then
  IsSwimming = function()
    if not (cu.R and cu.S) then return false end
    return con(function()
      local alguna = false
      for k in pairs(cu.S) do
        local fl = Se.Bandera(cam.c, cu.R, cu.C, k)
        if not (fl and Se.ClaseDe(fl) == 2) then return false end
        alguna = true
      end
      return alguna
    end)
  end
end
local function entrar(R, C, S) cu.R, cu.C, cu.S = R, C, S end
-- ¿se va derecho (a pasos de 1 yd) de ti a (mx, my)?
local function seVaDerecho(c, x, y, mx, my)
  return con(function()
    local R, C, S = cu.R, cu.C, cu.S
    local d = sqrt((mx - x) ^ 2 + (my - y) ^ 2)
    local n = max(1, floor(d))
    for i = 1, n do
      local ok
      local qx, qy = x + (mx - x) * i / n, y + (my - y) * i / n
      ok, R, C, S = pasaDe(c, R, C, S, qx, qy)
      if not ok then
        -- (a un pelo de una esquina de celda: por los dos lados)
        return false
      end
    end
    return true
  end)
end

local med
local function moverFisico(self, dn, dw, paso)
  self.mira = atan2(dw, dn) % (2 * pi)
  self:_moviendo(true)
  local nx, ny = self.x + dn * paso, self.y + dw * paso
  local ok, R, C, k = pasa(self.c, nx, ny)
  if ok then entrar(R, C, k) self:Poner(self.c, nx, ny) return true end
  -- resbala por la pared: solo un eje (la mayor componente primero)
  local a, b = { self.x + dn * paso, self.y }, { self.x, self.y + dw * paso }
  if abs(dw) > abs(dn) then a, b = b, a end
  for _, q in ipairs({ a, b }) do
    local mv = abs(q[1] - self.x) + abs(q[2] - self.y)
    if mv > paso * 0.1 then
      ok, R, C, k = pasa(self.c, q[1], q[2])
      if ok then entrar(R, C, k) self:Poner(self.c, q[1], q[2]) return false end
    end
  end
  return false
end

local function dif(a, b) return DIF_ANGULO(a, b) end

-- cuánto gira el camino alrededor de tu lugar (de 25 yd atrás a 50 adelante), en grados
local function giroCamino(fc, x, y)
  local pts = fc.pts
  local mejor, md, kk = nil, 1e9, 1
  local ac = { 0 }
  for k = 1, #pts - 3, 2 do
    local ax, ay, bx, by = pts[k], pts[k + 1], pts[k + 2], pts[k + 3]
    local vx, vy = bx - ax, by - ay
    local l2 = vx * vx + vy * vy
    local t = l2 > 0 and max(0, min(1, ((x - ax) * vx + (y - ay) * vy) / l2)) or 0
    local d = sqrt((ax + vx * t - x) ^ 2 + (ay + vy * t - y) ^ 2)
    ac[#ac + 1] = ac[#ac] + sqrt(l2)
    if d < md then md, mejor = d, ac[#ac - 1] + t * sqrt(l2) end
  end
  local suma, ant = 0, nil
  for i = 1, #ac - 1 do
    if ac[i + 1] > mejor - 25 and ac[i] < mejor + 50 and ac[i + 1] > ac[i] then
      local k = 2 * i - 1
      local r = atan2(pts[k + 3] - pts[k + 1], pts[k + 2] - pts[k])
      if ant then suma = suma + dif(ant, r) end
      ant = r
    end
  end
  return suma
end

local function andar(w)
  local id, paso, tipo, c, x1, y1, x2, y2, z, d = unpack(w)
  if z == false then z = nil end
  OLVIDAR_CAMINOS()
  -- (1.8.0: cada caminata empieza sin los tramos cerrados de la anterior: Se.Cerrar)
  if Se.OlvidarCierres then Se.OlvidarCierres() end
  cam.vel = VEL_PIE
  cam._ik, cam._iv = nil, nil
  cam:Poner(c, x1, y1, true)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  cam:Andar(0.5, "quieto")
  sembrarEn(c, x1, y1)
  med = { andado = 0, choque = 0, atorado = 0, tiembla = 0, atras = 0, muestras = 0, pared = 0, conMira = 0, sube = 0, versiones = 0,
    lento = 0, lentoMax = 0, av_cueva = 0, av_cerro = 0 }
  cam:Destino({ c = c, wx = x2, wy = y2, z = z, nombre = "meta" })
  cam:Andar(1, "quieto") sembrarEn(c, cam.x, cam.y)
  llegoNav = false
  local m0 = V.MedidasFlecha and V.MedidasFlecha() or {}
  med.m0 = { atorado = m0.atorado or 0, atorado20 = m0.atorado20 or 0, cierres = m0.cierres or 0, rebuscas = m0.rebuscas or 0 }
  local rumbos = {}
  local px, py = cam.x, cam.y
  local quieto, qx, qy = 0, cam.x, cam.y
  -- (1.8.0: atorado de verdad = 20 s caminando sin salir de 10 yd a la redonda; el rodeo del caminante va y viene)
  local lento, lx, ly, lentoContado = 0, cam.x, cam.y, false
  local ultAviso -- (1.8.0: los avisos de cueva y cuesta de la flecha, al cambiar)
  local rodea
  local hist = {}
  cam._mover = function(self, modo)
    local paso1 = self.vel / self.fps
    local f = self.f
    local dn, dw
    if rodea and NOW < rodea.hasta then
      -- rodea: hacia el punto del camino que sigue
      local ex, ey = rodea.x - self.x, rodea.y - self.y
      local l = sqrt(ex * ex + ey * ey)
      if l < 1 then rodea = nil else dn, dw = ex / l, ey / l end
    end
    if not dn and IDEAL and f and f.est == "travel" then
      local fc = V.CaminoFlecha()
      if fc and fc.pts and fc.fuente == "senderos" then
        local pts, bd, bk, bt = fc.pts, 1e9, 1, 0
        for k = 1, #pts - 3, 2 do
          local ax, ay, vx, vy = pts[k], pts[k + 1], pts[k + 2] - pts[k], pts[k + 3] - pts[k + 1]
          local l2 = vx * vx + vy * vy
          local t = l2 > 0 and max(0, min(1, ((self.x - ax) * vx + (self.y - ay) * vy) / l2)) or 0
          local d = sqrt((ax + vx * t - self.x) ^ 2 + (ay + vy * t - self.y) ^ 2)
          if d < bd - 0.01 and (k >= (self._ik or 1)) and (k <= (self._ik or 1) + 8 or fc.version ~= self._iv) then bd, bk, bt = d, k, t end
        end
        if fc.version ~= self._iv then self._iv = fc.version end
        self._ik = bk
        local falta, k, qx, qy = 3, bk, nil, nil
        qx, qy = pts[k] + (pts[k + 2] - pts[k]) * bt, pts[k + 1] + (pts[k + 3] - pts[k + 1]) * bt
        while falta > 0 and k <= #pts - 3 do
          local l = sqrt((pts[k + 2] - qx) ^ 2 + (pts[k + 3] - qy) ^ 2)
          if l >= falta then qx, qy = qx + (pts[k + 2] - qx) * falta / l, qy + (pts[k + 3] - qy) * falta / l falta = 0
          else falta = falta - l qx, qy = pts[k + 2], pts[k + 3] k = k + 2 end
        end
        local ex, ey = qx - self.x, qy - self.y
        local l = sqrt(ex * ex + ey * ey)
        if l > 0.2 then dn, dw = ex / l, ey / l end
      end
    end
    if not dn and f and f.est == "travel" and f.rumbo then dn, dw = math.cos(f.rumbo), math.sin(f.rumbo) end
    if not dn then self:_moviendo(false) return end
    local ax, ay = self.x, self.y
    if not moverFisico(self, dn, dw, paso1) then med.choque = med.choque + 1 / self.fps end
    local m = sqrt((self.x - ax) ^ 2 + (self.y - ay) ^ 2)
    med.andado = med.andado + m
    local gav = V.CaminoFlecha and V.CaminoFlecha()
    gav = gav and gav.avisa
    if gav ~= ultAviso then
      if gav and med["av_" .. gav] then med["av_" .. gav] = med["av_" .. gav] + 1 end
      ultAviso = gav
    end
    if sqrt((self.x - lx) ^ 2 + (self.y - ly) ^ 2) > 10 then lx, ly, lento, lentoContado = self.x, self.y, 0, false
    else
      lento = lento + 1 / self.fps
      if lento > med.lentoMax then med.lentoMax = lento end
      if lento >= 20 and not lentoContado then lentoContado = true med.lento = med.lento + 1 end
    end
    -- ¿atorado? 2 s sin alejarte 3 yd
    if sqrt((self.x - qx) ^ 2 + (self.y - qy) ^ 2) > 3 then qx, qy, quieto = self.x, self.y, 0 else quieto = quieto + 1 / self.fps end
    if quieto > 2 then
      med.atorado = med.atorado + 1
      med.atoroEn = med.atoroEn or format("(%.0f, %.0f)", self.x, self.y)
      quieto = 0
      local fc = V.CaminoFlecha()
      if fc and fc.pts and fc.sigue then
        local k = fc.sigue
          if os.getenv("NAV_ATORO") and med.atorado <= 2 then
          local cs, l = {}, {} for k in pairs(cu.S or {}) do cs[#cs + 1] = k end
          for q = max(1, k - 3), min(#fc.pts / 2, k + 3) do l[#l + 1] = format("%s(%.0f,%.0f)", q == k and "*" or "", fc.pts[2 * q - 1], fc.pts[2 * q]) end
          local pR, pC, pk = V.MiPiso()
          print(format("ATORO W%s t %.0f yo (%.1f,%.1f) celda %d,%d capas %s (la flecha: %s,%s capa %s) mira (%.1f,%.1f) d %.1f :: %s", tostring(w.n), NOW, self.x, self.y, cu.R, cu.C, table.concat(cs, "/"), tostring(pR), tostring(pC), tostring(pk), fc.miraX or 0, fc.miraY or 0, fc.fuera or -1, table.concat(l, " ")))
        end
        rodea = { x = fc.pts[2 * k - 1], y = fc.pts[2 * k], hasta = NOW + 2 }
        if med.atorado % 2 == 0 and k > 1 then rodea.x, rodea.y = fc.pts[2 * k - 3], fc.pts[2 * k - 2] end
        if med.atorado % 3 == 0 and cu.R then rodea.x, rodea.y = Se.Centro(cu.R, cu.C) end
      end
    end
  end
  local op = { acercando = true }
  op.muestra = function(self, est, yd, rumbo, fc)
    if os.getenv("NAV_ATORO") and V.MedidasFlecha then
      local mf = V.MedidasFlecha()
      if mf.rebuscas ~= med.rebAnt then
        med.rebAnt = mf.rebuscas
        local cs = {} for k in pairs(cu.S or {}) do cs[#cs + 1] = k end
        local pR, pC, pk = V.MiPiso()
        local det = {}
        if cu.R then
          con(function()
            local cps = {}
            for q = 1, Se.CapasDe(self.c, cu.R, cu.C, cps) do
              local k = cps[q]
              local fl = Se.Bandera(self.c, cu.R, cu.C, k)
              det[#det + 1] = format("%d:z%s:cl%s:zona%s", k, tostring(Se.AlturaDe(self.c, cu.R, cu.C, k) and floor(Se.AlturaDe(self.c, cu.R, cu.C, k))), tostring(fl and Se.ClaseDe(fl)), tostring(Se.ZonaDe(self.c, cu.R, cu.C, k)))
            end
          end)
        end
        print("   celda:", table.concat(det, " "), "Pi.k", tostring(P.Piso.estado.k), "nado", tostring(IsSwimming()), "otroPiso", tostring(P.Piso.medidas.otroPiso))
        print(format("OTRO W%s t %.1f yo (%.1f,%.1f) celda %s,%s capas %s (la flecha: capa %s) cierres %d otroPiso %d rebuscas %d", tostring(w.n), self.t, self.x, self.y,
          tostring(cu.R), tostring(cu.C), table.concat(cs, "/"), tostring(pk), mf.cierres, mf.otroPiso or 0, mf.rebuscas))
      end
    end
    if est ~= "travel" or not rumbo then return end
    med.muestras = med.muestras + 1
    if med.rumboAnt then med.giro = (med.giro or 0) + dif(med.rumboAnt, rumbo) end
    med.rumboAnt = rumbo
    if TRAZA and self.t < TRAZA and fc then
      local cs = {} for k in pairs(cu.S or {}) do cs[#cs + 1] = k end
      print(format("t %.2f yo (%.1f,%.1f) celda %d,%d capas %s yd %.0f rumbo %.0f mira (%.1f,%.1f) sigue %s %s s=%.1f d=%.1f", self.t, self.x, self.y, cu.R, cu.C, table.concat(cs, "/"), yd, rumbo * 180 / pi, fc.miraX or 0, fc.miraY or 0, tostring(fc.sigue), fc.fuente, P.S.seg and P.S.seg.s or -1, fc.fuera or -1))
    end
    local real = fc and fc.fuente == "senderos"
    if real and not med.largo then
      med.largo, med.largoEn, med.primero = yd, med.andado, self.t
      local e2, y2b, m2, seg = V.UltimaMuestra()
      med.seg, med.segEn = seg, self.t
      local ant, suma, pts = nil, 0, fc.pts
      for k = 1, #pts - 3, 2 do
        if (pts[k + 2] - pts[k]) ^ 2 + (pts[k + 3] - pts[k + 1]) ^ 2 > 0.01 then
          local r = atan2(pts[k + 3] - pts[k + 1], pts[k + 2] - pts[k])
          if ant then suma = suma + dif(ant, r) end
          ant = r
        end
      end
      med.giroCam = suma
    end
    if not med.recta0 then
      local e2, y2b, m2, seg = V.UltimaMuestra()
      med.segRecta = seg
      med.recta0 = true
    end
    if fc and fc.version ~= med.ver then med.ver = fc.version med.versiones = med.versiones + 1 med.fuentes = (med.fuentes or "") .. (fc.fuente or "?"):sub(1, 2) .. "." end
    if real then
      local g = CONTRA_RUTA(fc.pts, self.x, self.y, rumbo)
      if g and g >= 100 then med.atras = med.atras + 1 end
      -- la mira: ¿se va derecho?
      if fc.miraX and cu.R then
        med.conMira = med.conMira + 1
        local ve = seVaDerecho(self.c, self.x, self.y, fc.miraX, fc.miraY)
        if not ve then med.pared = med.pared + 1 end
      end
      -- tiembla: > 60° en menos de 1 s y el camino casi no gira ahí
      hist[#hist + 1] = { NOW, rumbo }
      while hist[1] and NOW - hist[1][1] > 0.95 do table.remove(hist, 1) end
      local mx = 0
      for i = 1, #hist - 1 do mx = max(mx, dif(hist[i][2], rumbo)) end
      if mx > 60 then
        if giroCamino(fc, self.x, self.y) < 45 then
          med.tiembla = med.tiembla + 1
        end
        hist = { hist[#hist] }
      end
    end
  end
  local tope = d * 2 / VEL_PIE + 30
  local llego
  -- (1.8.0: llegar es NAV_ARRIVED de esta meta; antes solo se miraba la flecha en «arrived», y al llegar el destino
  -- se suelta en el mismo cuadro y sale el punto de la guía: 7 caminatas cortas que sí llegaban contaban como «NO(7)».
  -- NAV_LLEGADA_VIEJA=1 mide como antes)
  if not LLEGADA_VIEJA then op.alCuadro = function(self) if llegoNav then self.f = { est = "arrived" } end end end
  while not llego and cam.t < (med.largo and (med.largo * 1.5 / VEL_PIE + 40) or tope) do
    llego = cam:Andar(2, "flecha", op)
  end
  cam._mover = nil
  med.llego, med.t = llego, cam.t
  med.sube = cam.m.sube
  med.falta = sqrt((cam.x - x2) ^ 2 + (cam.y - y2) ^ 2)
  local m1 = V.MedidasFlecha and V.MedidasFlecha() or {}
  for k, v in pairs(med.m0) do med["v_" .. k] = (m1[k] or 0) - v end
  return med
end

local tot = { n = 0, llega = 0, choque = 0, atorado = 0, tiembla = 0, atras = 0, muestras = 0, pared = 0, conMira = 0, andado = 0, largo = 0, t = 0,
  lento = 0, v_atorado = 0, v_atorado20 = 0, v_cierres = 0, v_rebuscas = 0, av_cueva = 0, av_cerro = 0 }
local lentoMax = 0
local primeros, errores, extra, sinCam = {}, {}, {}, 0
local filas = {}
local giros, girosYd = 0, 0
for q, w in ipairs(lista) do
  local ok, m = pcall(andar, w)
  if not ok then print("FALLO", w.n, m)
  else
    tot.n = tot.n + 1
    if m.llego then tot.llega = tot.llega + 1 end
    if m.llego and m.choque < 1 then giros, girosYd = giros + (m.giro or 0), girosYd + m.andado end
    for _, k in ipairs({ "choque", "atorado", "tiembla", "atras", "muestras", "pared", "conMira", "andado", "t", "lento", "v_atorado", "v_atorado20", "v_cierres", "v_rebuscas", "av_cueva", "av_cerro" }) do tot[k] = tot[k] + (m[k] or 0) end
    lentoMax = max(lentoMax, m.lentoMax or 0)
    local err
    if m.largo and m.llego then
      tot.largo = tot.largo + m.largo + m.largoEn
      primeros[#primeros + 1] = m.primero
      extra[#extra + 1] = m.andado / max(1, m.largo + m.largoEn)
      if m.seg then err = (m.t - m.segEn - m.seg) / max(5, m.t - m.segEn) errores[#errores + 1] = abs(err) end
    end
    if not m.largo then sinCam = sinCam + 1 end
    local fila = format("W%-4d %-12s %3d %-8s c%d (%.0f,%.0f)>(%.0f,%.0f) recta %4d camino %s andado %4.0f t %3.0f %s primero %s choque %.1f atorado %d%s pared %d/%d atras %d tiembla %d sube %.0f err %s v%d %s giro %.0f camino gira %.0f lento %.0f cierres %d",
      w.n, w[1], w[2], w[3], w[4], w[5], w[6], w[7], w[8], w[10], m.largo and format("%4.0f", m.largo + m.largoEn) or "----", m.andado, m.t, m.llego and "LLEGA" or format("NO(%.0f)", m.falta),
      m.primero and format("%.1f", m.primero) or "-", m.choque, m.atorado, m.atoroEn or "", m.pared, m.conMira, m.atras, m.tiembla, m.sube, err and format("%+.0f%%", err * 100) or "-", m.versiones, m.fuentes or "", m.giro or 0, m.giroCam or 0, m.lentoMax or 0, m.v_cierres or 0)
    filas[#filas + 1] = fila
    if DETALLE then print(fila) end
  end
end
local f = io.open((os.getenv("NAV_INFORME") or "nav") .. ".txt", "wb")
f:write(table.concat(filas, "\n")) f:close()
print(format("TOTAL %s: %d caminatas, llegan %d, sin camino %d; andado %.0f yd en %.0f s; andado/camino p50 %.3f p90 %.3f max %.2f; primer camino p50 %.2f p90 %.2f max %.2f s",
  BANDO, tot.n, tot.llega, sinCam, tot.andado, tot.t, PERCENTIL(extra, 0.5), PERCENTIL(extra, 0.9), PERCENTIL(extra, 1), PERCENTIL(primeros, 0.5), PERCENTIL(primeros, 0.9), PERCENTIL(primeros, 1)))
print(format("TOTAL %s: contra la pared %.0f s (%.1f%% del tiempo), atorado %d; la mira por la pared %d de %d (%.1f%%); hacia atrás %d de %d; tiembla %d; error del tiempo p50 %.1f%% p90 %.1f%%",
  BANDO, tot.choque, 100 * tot.choque / max(1, tot.t), tot.atorado, tot.pared, tot.conMira, 100 * tot.pared / max(1, tot.conMira), tot.atras, tot.muestras, tot.tiembla, 100 * PERCENTIL(errores, 0.5), 100 * PERCENTIL(errores, 0.9)))
print(format("TOTAL %s: atorado más de 20 s (10 yd a la redonda) %d veces, lo más %.0f s; la flecha contó atorado %d (más de 20 s: %d), cerró %d tramos, volvió a buscar %d",
  BANDO, tot.lento, lentoMax, tot.v_atorado, tot.v_atorado20, tot.v_cierres, tot.v_rebuscas))
print(format("TOTAL %s: avisos de la flecha: «entra a la cueva» %d, «cuesta empinada» %d", BANDO, tot.av_cueva, tot.av_cerro))
print(format("TOTAL %s: la flecha gira %.0f grados cada 100 yd (en las que llegan sin chocar: %.0f yd)", BANDO, 100 * giros / max(1, girosYd), girosYd))
PRUEBA_FIN("1.5.9b flecha")
