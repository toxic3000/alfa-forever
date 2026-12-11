-- banco: BANCO_FIEL=1
-- Analisis de la 1.7.0 (no es una prueba): cuanto tarda de mas el orden de «Tu ruta» contra el mejor posible.
-- Para cada caso (zona, nivel, semilla) junta misiones listas, a medias y por tomar, deja que Hacer.lua las
-- ordene como hoy y compara ese camino con el optimo (programacion dinamica exacta, o por niveles con un tope
-- enorme cuando son muchas). Uso: python -I tools/escena.py analisis170_orden.lua
PRUEBA_AREA("1.7.0 analisis del orden")
local CASOS = {
  -- { mapa, x, y, nivel, nombre }
  { 1429, 0.43, 0.65, 7, "Goldshire" },
  { 1436, 0.56, 0.47, 13, "Colina del Centinela" },
  { 1433, 0.28, 0.46, 18, "Villa del Lago" },
  { 1431, 0.75, 0.46, 26, "Villa Oscura" },
  { 1437, 0.10, 0.58, 25, "Menethil" },
  { 1432, 0.36, 0.48, 14, "Thelsamar" },
  { 1417, 0.46, 0.46, 36, "Refugio de la Zaga" },
  { 1434, 0.36, 0.11, 35, "Nesingwary" },
  { 1439, 0.37, 0.44, 14, "Auberdine" },
  { 1440, 0.35, 0.49, 23, "Astranaar" },
  { 1443, 0.66, 0.10, 34, "Punta de Nijel" },
  { 1446, 0.52, 0.28, 44, "Gadgetzan" },
}
local NIVEL = 35
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = NIVEL,
  vuelos = { 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 39, 80 },
  piedra = { c = 0, wx = -3809, wy = -829, nombre = "Aguahonda" } })
local ulAntes = UnitLevel
UnitLevel = function(u, ...) if u == nil or u == "player" then return NIVEL end return ulAntes(u, ...) end
UnitEffectiveLevel = UnitLevel
local LOG, ORDEN = {}, {}
local QL = C_QuestLog
QL.IsOnQuest = function(q) return LOG[q] ~= nil end
QL.ReadyForTurnIn = function(q) return LOG[q] == true end
QL.IsComplete = function(q) return LOG[q] == true end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q)
  if LOG[q] == nil then return {} end
  return { { text = "Algo: " .. (LOG[q] and "5/5" or "1/5"), type = "monster", finished = LOG[q], numFulfilled = LOG[q] and 5 or 1, numRequired = 5 } }
end
QL.GetNumQuestLogEntries = function() return #ORDEN, #ORDEN end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ORDEN) do if x == q then return i end end return nil end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end
QL.GetQuestDifficultyLevel = function() return NIVEL end
QL.GetInfo = function(i) local q = ORDEN[i] return q and { questID = q, title = "Mision " .. q, isHeader = false, isHidden = false, level = NIVEL } or nil end
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
RUN_TIMERS(3)
AlfaDatos.Cargar()
if N.Viaje.Cargar then N.Viaje.Cargar() end

local Ru = NS_OF("Alfa_Rutas")
local H, Cr, I = Ru.Hacer, Ru.Cerrar, Ru.Indice
local function nada() end

-- Lo que Hacer manda ordenar: se captura.
local visto
do
  local Op = Ru.Optimo
  local orig = Op.Ordenar
  Op.Ordenar = function(paradas, desde, costo, op)
    local orden, seg = orig(paradas, desde, costo, op)
    visto = { paradas = paradas, desde = desde, costo = costo, orden = orden }
    return orden, seg
  end
end

local function total(v, orden, costo)
  costo = costo or v.costo
  local t, aqui = 0, v.desde
  for _, i in ipairs(orden) do
    local s = v.paradas[i]
    t = t + costo(aqui, s.inP)
    aqui = s.outP or s.inP or aqui
  end
  return t
end

-- El orden de las rutas de la 1.5.0 a la 1.6.1, tal cual: contra el se mide el de ahora (Optimo.lua).
--   1. Por zonas: se termina la zona donde estás y se pasa a la más cercana con
--      algo listo para hacer; nunca se vuelve a una zona ya dejada si se puede evitar.
--   2. Dentro de una zona, lo más cercano listo (sus dependencias hechas), y las
--      entregas («T») después de lo que falta hacer ahí (tomar «A», hacer «O»).
--   3. Luego se mejora moviendo cada parada a otro lugar del recorrido mientras
--      ahorre camino sin romper una dependencia ni lo de arriba (pocas vueltas).
local MEJORAR_VUELTAS, MEJORAR_TOPE = 3, 25
local function zonaDe(s) return s.inP and s.inP.map or nil end

local function ordenSimple(paradas, desde, costo)
	local n = #paradas
	local orden, hechas, aqui, zona = {}, {}, desde, nil
	local function lista(s)
		for _, d in ipairs(s.deps) do if not hechas[d] then return false end end
		return true
	end
	for _ = 1, n do
		local bi, bc, bt
		-- lo de esta zona primero (y en ella, lo que no es entrega primero)
		for i, s in ipairs(paradas) do
			if not hechas[i] and lista(s) and zona ~= nil and zonaDe(s) == zona then
				local t = s.tipo == "T" and 1 or 0
				local c = costo(aqui, s.inP)
				if not bi or t < bt or (t == bt and c < bc) then bi, bc, bt = i, c, t end
			end
		end
		-- La zona siguiente: la que menos paradas tiene esperando algo de otra zona
		-- (así no hay que volver), luego lo que no es entrega, luego lo más cerca.
		if not bi then
			local esperan = {}
			for _, s in ipairs(paradas) do
				local z = zonaDe(s)
				if z and not esperan[z] then
					local nz = 0
					for k, x in ipairs(paradas) do
						if not hechas[k] and zonaDe(x) == z then
							for _, d in ipairs(x.deps) do
								if not hechas[d] and zonaDe(paradas[d]) ~= z then nz = nz + 1 break end
							end
						end
					end
					esperan[z] = nz
				end
			end
			local be
			for i, s in ipairs(paradas) do
				if not hechas[i] and lista(s) then
					local e = esperan[zonaDe(s) or false] or 0
					local t = s.tipo == "T" and 1 or 0
					local c = costo(aqui, s.inP)
					if not bi or e < be or (e == be and (t < bt or (t == bt and c < bc))) then bi, bc, bt, be = i, c, t, e end
				end
			end
		end
		if not bi then break end
		hechas[bi] = true
		orden[#orden + 1] = bi
		aqui = paradas[bi].outP or aqui
		zona = zonaDe(paradas[bi]) or zona
	end
	if #orden < 3 or #orden > MEJORAR_TOPE or #orden ~= n then return orden end
	-- (cada costo una sola vez: el buscador de caminos es lo caro)
	local ini, entre = {}, {}
	for i, s in ipairs(paradas) do
		ini[i] = costo(desde, s.inP) or 0
		entre[i] = {}
		for j, t in ipairs(paradas) do
			if i ~= j then entre[i][j] = costo(s.outP or s.inP, t.inP) or 0 end
		end
	end
	local function total(o)
		local t = ini[o[1]]
		for k = 2, #o do t = t + entre[o[k - 1]][o[k]] end
		return t
	end
	-- Lo que no se rompe al mejorar: las dependencias, cada zona de una vez y,
	-- en cada zona, ninguna parada por hacer después de una entrega (salvo si
	-- depende de ella: una cadena).
	local function malas(o)
		local pos, cuenta = {}, 0
		for k, i in ipairs(o) do pos[i] = k end
		for k, i in ipairs(o) do
			for _, d in ipairs(paradas[i].deps) do if (pos[d] or 0) >= k then return nil end end
		end
		local vistas, ultima = {}, nil
		for _, i in ipairs(o) do
			local z = zonaDe(paradas[i])
			if z ~= ultima then
				if z and vistas[z] then cuenta = cuenta + 1 end
				if z then vistas[z] = true end
				ultima = z
			end
		end
		for k, i in ipairs(o) do
			if paradas[i].tipo == "T" then
				local z = zonaDe(paradas[i])
				for k2 = k + 1, #o do
					local j = o[k2]
					if zonaDe(paradas[j]) == z and paradas[j].tipo == "O" then
						local depende = false
						for _, d in ipairs(paradas[j].deps) do if pos[d] >= k then depende = true end end
						if not depende then cuenta = cuenta + 1 end
					end
				end
			end
		end
		return cuenta
	end
	local mejor, malasAhora = total(orden), malas(orden) or 0
	for _ = 1, MEJORAR_VUELTAS do
		local cambio = false
		for a = 1, #orden do
			for b = 1, #orden do
				if a ~= b then
					local prueba = {}
					for k, i in ipairs(orden) do if k ~= a then prueba[#prueba + 1] = i end end
					table.insert(prueba, b, orden[a])
					local m = malas(prueba)
					if m and m <= malasAhora then
						local t = total(prueba)
						if t < mejor - 1 or m < malasAhora then orden, mejor, malasAhora, cambio = prueba, t, m, true end
					end
				end
			end
		end
		if not cambio then break end
	end
	return orden
end

-- El optimo: por niveles (cuantas paradas van hechas), con los mejores TOPE estados de cada uno.
local TOPE = 6000
local floor = math.floor
local function optimo(v, costo)
  costo = costo or v.costo
  local P = v.paradas
  local n = #P
  local C = {}
  for i = 0, n do
    C[i] = {}
    local a = i == 0 and v.desde or (P[i].outP or P[i].inP)
    for j = 1, n do C[i][j] = (i == j) and 0 or costo(a, P[j].inP) end
  end
  local B = {} -- el banco corre Lua 5.1: sin operadores de bits
  for j = 1, n do B[j] = 2 ^ (j - 1) end
  local function tiene(m, j) return floor(m / B[j]) % 2 == 1 end
  local function libre(m, j)
    if tiene(m, j) then return false end
    for _, d in ipairs(P[j].deps) do if not tiene(m, d) then return false end end
    return true
  end
  local nivel = { [0] = { t = 0, m = 0, u = 0 } }
  local exacto = true
  for paso = 1, n do
    local sig = {}
    for _, e in pairs(nivel) do
      local cero
      for j = 1, n do
        if C[e.u][j] <= 0.01 and libre(e.m, j) then cero = j break end
      end
      for j = cero or 1, cero or n do
        if libre(e.m, j) then
          local m2, t2 = e.m + B[j], e.t + C[e.u][j]
          local k = m2 * 64 + j
          local x = sig[k]
          if not x or t2 < x.t then sig[k] = { t = t2, m = m2, u = j, de = e } end
        end
      end
    end
    local l = {}
    for _, e in pairs(sig) do l[#l + 1] = e end
    if #l > TOPE then
      exacto = false
      table.sort(l, function(a, b) return a.t < b.t end)
      local corta = {}
      for i = 1, TOPE do corta[i] = l[i] end
      l = corta
    end
    nivel = l
  end
  local mejor
  for _, e in pairs(nivel) do if not mejor or e.t < mejor.t then mejor = e end end
  local orden = {}
  local e = mejor
  while e and e.u ~= 0 do table.insert(orden, 1, e.u) e = e.de end
  return mejor and mejor.t or 0, orden, exacto
end

-- El camino de verdad: lo que mide el buscador por el mapa a pie (V.MedirCaminatas), a tu paso; lo que no
-- mide (otro continente, mas de 4000 yd), lo que ya decia el medidor.
local V = N.Viaje
local VP = V._p
local tMedir, nMedir = 0, 0
local function real(v)
  local pts, de = {}, {}
  local function pon(p)
    if p and not de[p] then
      local c, wx, wy = N.Cliente.MapaAMundo(p.map, p.x, p.y, p.f)
      local q
      for _, o in ipairs(pts) do if o.c == c and ((o.wx - wx) ^ 2 + (o.wy - wy) ^ 2) ^ 0.5 < 10 then q = o break end end
      if not q then q = { c = c, wx = wx, wy = wy } pts[#pts + 1] = q end
      de[p] = q
    end
  end
  pon(v.desde)
  for _, s in ipairs(v.paradas) do pon(s.inP) pon(s.outP) end
  local antes = VP.sincrono
  VP.sincrono = true
  local t0 = os.clock()
  for i, q in ipairs(pts) do
    local l = {}
    for j, o in ipairs(pts) do if j < i and o.c == q.c then l[#l + 1] = { o.wx, o.wy } end end
    if #l > 0 then V.MedirCaminatas(q.c, q.wx, q.wy, l) nMedir = nMedir + 1 end
  end
  tMedir = tMedir + (os.clock() - t0)
  VP.sincrono = antes
  local paso = Ru.SegundosRecta(1000) / 1000 / 1.25
  local function directo(a, b)
    if a == b then return 0 end
    local base = v.costo(a, b)
    local qa, qb = de[a], de[b]
    if not (qa and qb) or qa.c ~= qb.c or qa == qb then return base end
    local yd, medido = V.CostoCaminar(qa.c, qa.wx, qa.wy, qb.wx, qb.wy)
    if not (yd and medido) then return base end
    local s = yd * paso
    if s > 240 and base < s then return base end -- (un vuelo le gana: el medidor lo pregunta desde 240 s)
    return s
  end
  -- El camino mas corto de verdad nunca es mas largo que pasando por otro lugar de la lista (cierre).
  local puntos, num = {}, {}
  local function ap(q) if q and not num[q] then puntos[#puntos + 1] = q num[q] = #puntos end end
  ap(v.desde)
  for _, s in ipairs(v.paradas) do ap(s.inP) ap(s.outP) end
  local D = {}
  for i, a in ipairs(puntos) do D[i] = {} for j, b in ipairs(puntos) do D[i][j] = directo(a, b) end end
  -- (nunca por donde estabas al empezar: de ahi sale la piedra de hogar, y es una sola vez)
  for k = 2, #puntos do for i = 1, #puntos do for j = 1, #puntos do
    local x = D[i][k] + D[k][j]
    if x < D[i][j] then D[i][j] = x end
  end end end
  return function(a, b)
    local i, j = num[a], num[b]
    if not (i and j) then return directo(a, b) end
    return D[i][j]
  end
end

local function texto(v, orden)
  local out = {}
  for _, i in ipairs(orden) do out[#out + 1] = v.paradas[i].tipo .. v.paradas[i].pm.q.id end
  return table.concat(out, " ")
end

local seed = 7
local function azar(n) seed = (seed * 16807) % 2147483647 return seed % n + 1 end

-- 1.7.0 (R1): el buscador nuevo (Optimo.lua), con varios anchos: cuanto de mas y cuanto tarda.
local Op = Ru.Optimo
local ANCHOS = { 60 }
local nuevo = {}
for _, a in ipairs(ANCHOS) do nuevo[a] = { t = 0, ms = 0, peorMs = 0, peor = 0, malos = 0 } end
local function medirNuevo(v, costo, mejor)
  if not Op then return end
  for _, a in ipairs(ANCHOS) do
    local t0 = os.clock()
    local orden, seg = Op.Ordenar(v.paradas, v.desde, costo, { ancho = a })
    local ms = (os.clock() - t0) * 1000
    local x = nuevo[a]
    local t = orden and total(v, orden, costo) or 1e9
    if not orden or #orden ~= #v.paradas or not Op.Cumple(orden, v.paradas) then x.malos = x.malos + 1 end
    if seg and math.abs(seg - t) > 1 then x.malos = x.malos + 1 print("   MAL: dice " .. seg .. " y son " .. t) end
    x.t, x.ms, x.peorMs = x.t + t, x.ms + ms, math.max(x.peorMs, ms)
    local de = (t / math.max(1, mejor) - 1) * 100
    if a == 60 and de > 1.5 then print(("   NUEVO +%.1f%%: %.0f contra %.0f"):format(de, t, mejor)) end
    x.peor = math.max(x.peor, de)
  end
end

local rAntes = 0
-- (para probar variantes del buscador sin el juego: cada caso con sus costos y su mejor tiempo)
local function guardarCaso(v, costo, mejor)
  local f = assert(io.open(os.getenv("ORDEN_CASOS"), "a"))
  local n = #v.paradas
  f:write("CASO ", n, " ", ("%.3f"):format(mejor), "\n")
  for i, s in ipairs(v.paradas) do
    f:write(s.tipo, " ", table.concat(s.deps, ","), "|", ("%.3f"):format(costo(v.desde, s.inP)))
    for j = 1, n do f:write(" ", ("%.3f"):format(i == j and 0 or costo(s.outP or s.inP, v.paradas[j].inP))) end
    f:write("\n")
  end
  f:close()
end

local filas, sumaHoy, sumaOpt = {}, 0, 0
local rHoy, rRecta, rOpt = 0, 0, 0
PASO("medir", function()
  for _, c in ipairs(CASOS) do
    NIVEL = c[4]
    for vuelta = 1, 4 do
      LOG, ORDEN = {}, {}
      FIEL_POSICION_MAPA(c[1], c[2], c[3])
      FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
      RUN_TIMERS(2)
      -- del registro: hasta 5 misiones de la zona, a medias o listas
      local pool = {}
      for _, q in ipairs(AlfaDatos.MisionesDeZona(c[1])) do
        local m = AlfaDatos.Mision(q)
        if m and m.nivel and m.nivel <= NIVEL + 2 and m.nivel >= NIVEL - 6 and not m.repetible then
          local bq = Ru.BD.Mision(q)
          local pm = bq and I.PasosMision(bq, Ru.Aqui())
          if pm and pm.fin and not pm.dentro and not pm.grupo then pool[#pool + 1] = q end
        end
      end
      table.sort(pool)
      for _ = 1, vuelta + 1 do
        if #pool > 0 then
          local q = table.remove(pool, azar(#pool))
          LOG[q] = azar(2) == 1
          ORDEN[#ORDEN + 1] = q
        end
      end
      FIRE_EVENT("QUEST_LOG_UPDATE")
      RUN_TIMERS(2)
      H.Olvidar()
      visto = nil
      -- (en el juego la arma una tarea que espera a que el buscador mida: aqui, al momento)
      VP.sincrono = true
      local ok, res = pcall(H.Armar, { entregar = true, cerca = true }, nada)
      VP.sincrono = nil
      if not ok then print("ERROR ARMAR " .. tostring(res)) end
      if visto and #visto.paradas >= 3 then
        local hoy = total(visto, visto.orden)
        local opt, orden, exacto = optimo(visto)
        sumaHoy, sumaOpt = sumaHoy + hoy, sumaOpt + opt
        local f = { nombre = c[5], n = #visto.paradas, hoy = hoy, opt = opt, de = (hoy / math.max(1, opt) - 1) * 100, exacto = exacto }
        filas[#filas + 1] = f
        print(("MEDIDA %-20s v%d paradas=%2d hoy=%5.0f s mejor=%5.0f s de mas=%5.1f%% %s"):format(c[5], vuelta, f.n, hoy, opt, f.de, exacto and "exacto" or "con tope"))
        local cr = real(visto)
        local a, b, c2 = total(visto, visto.orden, cr), total(visto, orden, cr), (optimo(visto, cr))
        rHoy, rRecta, rOpt = rHoy + a, rRecta + b, rOpt + c2
        if os.getenv("ORDEN_TRAMOS") == c[5] and vuelta == (tonumber(os.getenv("ORDEN_VUELTA")) or 1) then
          local dif = {}
          local ps = { { inP = visto.desde, tipo = "@", pm = { q = { id = 0 } } } }
          for _, s in ipairs(visto.paradas) do ps[#ps + 1] = s end
          for i, x in ipairs(ps) do for j, y in ipairs(ps) do if i ~= j and j > 1 then
            local m, r = visto.costo(x.inP, y.inP), cr(x.inP, y.inP)
            dif[#dif + 1] = { x, y, m, r, math.abs(m - r) }
          end end end
          table.sort(dif, function(a1, b1) return a1[5] > b1[5] end)
          for k = 1, math.min(12, #dif) do
            local d = dif[k]
            print(("   medidor: %s%s > %s%s  %5.0f  verdad %5.0f   recta %5.0f yd"):format(d[1].tipo, d[1].pm.q.id, d[2].tipo, d[2].pm.q.id, d[3], d[4], Ru.Yardas(d[1].inP, d[2].inP) or -1))
          end
          local aqui = visto.desde
          for _, i in ipairs(visto.orden) do
            local s = visto.paradas[i]
            local p = s.inP
            local m, r = visto.costo(aqui, p), cr(aqui, p)
            local c0, x0, y0 = N.Cliente.MapaAMundo(aqui.map, aqui.x, aqui.y, aqui.f)
            local c1, x1, y1 = N.Cliente.MapaAMundo(p.map, p.x, p.y, p.f)
            local yd, med, sin = V.CostoCaminar(c0, x0, y0, x1, y1)
            print(("   %s%-6s medidor %5.0f  verdad %5.0f  recta %5.0f yd  caminando %s yd %s %s"):format(s.tipo, s.pm.q.id, m, r,
              Ru.Yardas(aqui, p) or -1, yd and ("%5.0f"):format(yd) or "-", tostring(med), tostring(sin)))
            aqui = s.outP or p
          end
        end
        medirNuevo(visto, cr, c2)
        -- el orden de antes de la 1.7.0 (por zonas, lo mas cercano, en linea recta), con la misma vara
        local viejo = ordenSimple(visto.paradas, visto.desde, I.Viaje)
        rAntes = rAntes + total(visto, viejo, cr)
        if os.getenv("ORDEN_CASOS") then -- (ORDEN_MEDIDOR=1: con los costos del medidor del juego)
          if os.getenv("ORDEN_MEDIDOR") then guardarCaso(visto, visto.costo, opt) else guardarCaso(visto, cr, c2) end
        end
        print(("   por el mapa a pie: hoy=%5.0f  mejor en recta=%5.0f (+%.1f%%)  mejor de verdad=%5.0f   (hoy +%.1f%%)"):format(a, b, (b / c2 - 1) * 100, c2, (a / c2 - 1) * 100))
        if f.de > 40 then
          print("   hoy:   " .. texto(visto, visto.orden))
          print("   mejor: " .. texto(visto, orden))
        end
      else
        print("SIN CASO " .. c[5] .. " v" .. vuelta .. " " .. tostring(res and res.porque or (visto and #visto.paradas)))
      end
    end
  end
  table.sort(filas, function(a, b) return a.de < b.de end)
  print(("ANTES DE LA 1.7.0: +%.1f%% sobre el mejor"):format((rAntes / rOpt - 1) * 100))
  print(("A PIE DE VERDAD hoy=%.0f  mejor en recta=%.0f  mejor de verdad=%.0f: hoy +%.1f%%, en recta +%.1f%%; medir: %d veces, %.0f ms en total, %.1f ms cada una"):format(rHoy, rRecta, rOpt,
    (rHoy / rOpt - 1) * 100, (rRecta / rOpt - 1) * 100, nMedir, tMedir * 1000, tMedir * 1000 / math.max(1, nMedir)))
  for _, a in ipairs(ANCHOS) do
    local x = nuevo[a]
    print(("NUEVO ancho %3d: +%.2f%% sobre el mejor (peor caso +%.1f%%), %.1f ms por ruta (la mas lenta %.1f), malos %d"):format(a,
      (x.t / rOpt - 1) * 100, x.peor, x.ms / math.max(1, #filas), x.peorMs, x.malos))
  end
  if #filas > 0 then
    print(("RESUMEN casos=%d  suma hoy=%.0f s  suma mejor=%.0f s  de mas=%.1f%%  mediana=%.1f%%  p90=%.1f%%  peor=%.1f%%"):format(#filas, sumaHoy, sumaOpt,
      (sumaHoy / sumaOpt - 1) * 100, filas[math.ceil(#filas / 2)].de, filas[math.ceil(#filas * 0.9)].de, filas[#filas].de))
  end
end)
PRUEBA_FIN()
