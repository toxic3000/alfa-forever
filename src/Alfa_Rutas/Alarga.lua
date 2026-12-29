-- Alfa - Rutas: «Este paso se alarga» (1.9.5, punto 6). toxic3000 / La Jauría. GPL-3.0.
--
-- Una misión que no suelta lo que pide se come media hora sin que nadie lo diga. Aquí se mira, solo mientras estás donde se
-- hace, cuánto llevas y cuánto avanzas. Si se alarga, la línea de sugerencia del recuadro lo dice con su razón y te deja
-- salidas de un clic; nada se hace solo y la misión se queda en tu registro:
--   «Otro lugar»    la flecha va a otro campamento donde también sale (AlfaGuia.OtroLugar), si hay uno a la mano;
--   «Otra misión»   en «Tu ruta» y la tanda, la parada que sigue; con una misión elegida, la más cercana de las que llevas;
--   «Saltarla»      en tu guía: se omite, con su «Deshacer».
-- Se alarga cuando pasa una de estas dos:
--   * casi no cae: revisaste muchos cuerpos de los que lo sueltan y salió la mitad o menos de lo normal (lo de las bases o lo
--     que tú ya viste, p.pct), o 1 de cada 10 o menos en Aa.CUERPOS cuerpos o más; y ya llevas Aa.MINIMO segundos en eso;
--   * lleva el doble de lo estimado (M.Rinde.Completa, a tu ritmo) y Aa.QUIETO segundos sin avanzar nada.
-- El reloj solo corre en el lugar (a Aa.LUGAR yardas de lo que falta), jugando: ni ausente, ni volando, ni en la subasta
-- (Hora.Pausa), ni caído, ni en la ciudad, ni parado sin hacer nada, ni en una mazmorra. Los cuerpos son los que abriste
-- (N.Aprende.AlAbrir, lo mismo que cuenta «de cada cuántos cae»): uno que no deja nada no se puede abrir y no cuenta.
-- Una vez por paso. Con el recuadro cerrado, va por el aviso único del día (Pt.UnaAlDia), no por otro.
--
--   M.Alarga.Ahora() -> { clave, mision, t, sin, cuerpos, salieron, cur, max, estimado } | nil    lo que se mide
--   M.Alarga.PorQue(x) -> "cuerpos" | "tiempo" | nil
--   M.Alarga.Tic()                      lo llama el reloj cada Aa.CADA segundos (y el banco)

local ADDON, M = ...
local L, N = M.L, M.N
local G, P = M.Guia, M.GuiaP
local Aa = {}
M.Alarga = Aa

local type, ipairs, pairs, tonumber, tostring, max, format, concat = type, ipairs, pairs, tonumber, tostring, math.max, string.format, table.concat

Aa.CADA = 10       -- segundos entre una mirada y otra
Aa.LUGAR = 250     -- yardas: a esto o menos de lo que falta, estás en eso
Aa.MINIMO = 300    -- segundos en el lugar antes de decir nada
Aa.LARGO = 600     -- por tiempo, nunca antes de esto
Aa.VECES = 2       -- ...ni antes del doble de lo estimado
Aa.QUIETO = 300    -- segundos sin avanzar
Aa.ESPERABA = 3    -- con el % sabido: ya debieron salir al menos estas
Aa.CUERPOS = 20    -- sin saberlo (o si es muy bajo): cuerpos sin que caiga casi nada
Aa.DURA = 600      -- segundos que se queda la línea
Aa.PASOS = 20      -- pasos que se recuerdan en la sesión

local pasos, orden = {}, {} -- clave -> lo que se mide de ese paso (vuelves a él: sigue donde iba)
local va                    -- el de ahora
local ultima                -- { t, pausa, c, x, y }: la mirada de antes

local function Cp() return N.Cliente end
local function reloj() return GetTime and GetTime() or 0 end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function si(f, u) return N.SiJuego(rawget(_G, f), u) end
local function contar(clave) if M.Rastreador and M.Rastreador.Uso then M.Rastreador.Uso(clave) end end

-- Lo que llevas de lo que pide el paso: cuántas, de cuántas, y qué partes faltan.
local function cuenta(q, partes)
	local cur, tope, faltan, todas = 0, 0, {}, 0
	for k, o in ipairs(Cp().ObjetivosMision(q) or {}) do
		local mia = partes == nil
		for _, n in ipairs(partes or {}) do if n == k then mia = true end end
		if not o.finished then todas = todas + 1 end
		if mia then
			cur, tope = cur + M.num(o.numFulfilled, 0), tope + M.num(o.numRequired, 1)
			if not o.finished then faltan[#faltan + 1] = k end
		end
	end
	return cur, tope, faltan, todas
end

-- El paso de ahora, si es hacer una misión (con su lugar) -> lo que se mide | nil
local function mirarPaso()
	local a = G.Actual()
	local _, _, _, _, m, i = G.Destino()
	local o = a and m and i and m.t == "complete" and m.quest and a.pasos[i].objetivos[m.indice]
	if not o then return nil end
	local clave = "alarga:" .. m.quest .. ":" .. concat(o.partes or {}, "+")
	local x = pasos[clave]
	local cur, tope, faltan, todas = cuenta(m.quest, o.partes)
	if #faltan == 0 then return nil end
	if not x then
		x = { clave = clave, mision = m.quest, partes = o.partes, t = 0, sin = 0, cuerpos = 0, esperaba = 0, antes = cur, cur = cur }
		x.estimado = M.Rinde.Completa(m.quest, nil, { sola = true }).seg * #faltan / max(1, todas)
		pasos[clave] = x
		orden[#orden + 1] = clave
		if #orden > Aa.PASOS then pasos[table.remove(orden, 1)] = nil end
	end
	if cur > x.cur then x.sin = 0 end
	x.cur, x.max, x.guia, x.paso, x.objetivo, x.mundo = cur, tope, a.id, i, o, m.mundo
	-- de quién sale lo que falta juntar, y cada cuánto (los que se matan sin más no llevan pct: no cuentan como cuerpos)
	local puntos = P.PuntosAbiertos(o)
	if x.puntos ~= puntos then
		x.puntos, x.sueltan = puntos, {}
		for _, p in ipairs(puntos or {}) do
			if p.pnj and p.espera and not p.vende then x.sueltan[p.pnj] = max(x.sueltan[p.pnj] or 0, tonumber(p.pct) or 0) end
		end
	end
	return x
end

local function enElLugar(x, c, px, py)
	for _, p in ipairs(x.puntos or { x.mundo }) do
		local d = P.Dist(c, px, py, p)
		if d and d <= Aa.LUGAR then return true end
	end
	return false
end

function Aa.PorQue(x)
	local salieron = x.cur - x.antes
	if x.t >= Aa.MINIMO and x.cuerpos > 0 and ((x.esperaba >= Aa.ESPERABA and salieron <= x.esperaba / 2)
		or (x.cuerpos >= Aa.CUERPOS and salieron <= x.cuerpos / 10)) then return "cuerpos" end
	if x.sin >= Aa.QUIETO and x.t >= max(Aa.LARGO, Aa.VECES * x.estimado) then return "tiempo" end
	return nil
end

---------------------------------------------------------------------------
-- Lo que se ofrece
---------------------------------------------------------------------------
local function otraMision(x)
	local H, Se = M.Hacer, M.Seguida
	local ruta = H.Ruta()
	if ruta then
		if ruta.i >= ruta.total then return nil end
		return { L["Otra misión"], function() contar("alargaMision") H.Saltar() end }
	end
	if Se.Actual() == x.mision then
		if #(Cp().MisionesDelDiario() or {}) < 2 then return nil end
		return { L["Otra misión"], function()
			contar("alargaMision")
			local otra = M.IrMision.Cercanas({ sin = x.mision, mismoContinente = true, tope = 1 })[1]
			if otra then AlfaRuta.LlevameMision(otra.qid) else Se.Dejar() end -- (ninguna a la mano: de vuelta a tu guía)
		end }
	end
	return { L["Saltarla"], function()
		contar("alargaMision")
		M.Rastreador.OmitirMision(x.mision, M.TituloMision(x.mision))
	end }
end

local function titulo(x, por)
	return format(L["Este paso se alarga: %s, %s"], por == "cuerpos" and M.Plural(x.cuerpos, L["%d cuerpo revisado"], L["%d cuerpos revisados"])
		or format(L["%s aquí"], M.Minutos(x.t)), format(L["llevas %d de %d"], x.cur, x.max))
end

local function linea(x, por)
	local d = { tono = "aviso", icono = "ic-aviso", clave = x.clave, titulo = titulo(x, por),
		texto = L["La misión se queda en tu registro: puedes volver por ella después."] }
	local botones = {}
	if G.HayOtroLugar() then botones[1] = { L["Otro lugar"], function() contar("alargaLugar") G.OtroLugar() end } end
	botones[#botones + 1] = otraMision(x)
	for _, b in ipairs(botones) do
		local hace = b[2]
		b[2] = function() M.Lineas.Quitar("alarga") hace() end
	end
	d.uno, d.dos = botones[1], botones[2]
	return d.uno and d or nil
end

local function ofrecer(x, por)
	local Ln = M.Lineas
	if x.ofrecida then -- (ya está a la vista: solo su cuenta, al día)
		if x.linea then x.linea.titulo = titulo(x, x.por) end
		return
	end
	local visible = Ln.ALaVista("alarga")
	if visible and not Ln.Puede("alarga", x.clave) then return end
	local d = linea(x, por)
	if not d then return end
	if visible then
		local desde = x.cur
		-- (se va si cambias de paso o si ya volvió a caer)
		x.linea, x.por = d, por
		Ln.Poner("alarga", d, function() return va == x and x.cur < desde + 2 end, Aa.DURA)
	elseif not M.ParaTi.UnaAlDia(d.titulo, d.texto, "rutas.alarga", { texto = d.uno[1], alClic = d.uno[2] }) then
		return -- (hoy ya hubo uno: si abres el recuadro, ahí lo verás)
	end
	x.ofrecida = true
	contar("alargaOfrecida")
	M.Personaje().alargaDijo = d.titulo
end

---------------------------------------------------------------------------
-- El reloj
---------------------------------------------------------------------------
function Aa.Tic()
	local ahora, pausa = reloj(), M.Hora.Pausa()
	local c, x, y = P.Aqui()
	local u = ultima
	ultima = { t = ahora, pausa = pausa, c = c, x = x, y = y }
	local pelea = enCombate()
	if not pelea then va = mirarPaso() end -- (en la pelea, el de antes: nada pesado)
	if not (va and u and c) then return end
	local quieto = not pelea and u.c == c and (u.x - x) ^ 2 + (u.y - y) ^ 2 < 4 and not va.abrio
	va.abrio = nil
	local dt = ahora - u.t - (pausa - u.pausa)
	if dt <= 0 or dt > Aa.CADA * 3 or quieto or si("IsResting") or si("UnitIsDeadOrGhost", "player") or not enElLugar(va, c, x, y) then return end
	va.t, va.sin = va.t + dt, va.sin + dt
	if pelea then return end
	local por = va.ofrecida or Aa.PorQue(va)
	if por then ofrecer(va, por) end
end

function Aa.Ahora()
	local x = va
	if not x then return nil end
	return { clave = x.clave, mision = x.mision, t = x.t, sin = x.sin, cuerpos = x.cuerpos, salieron = x.cur - x.antes, cur = x.cur,
		max = x.max, estimado = x.estimado }
end

N.Aprende.AlAbrir(function(ref)
	local pct = va and va.sueltan and va.sueltan[ref]
	if not pct then return end
	va.cuerpos, va.esperaba, va.abrio = va.cuerpos + 1, va.esperaba + pct / 100, true
end)

-- Solo con un paso vivo de hacer algo (el reloj duerme si no).
local function vigilar()
	local _, v = G.PasoVivo()
	local hay = false
	for _, m in ipairs(v and v.objetivos or {}) do if m.t == "complete" and m.estado == "abierta" then hay = true end end
	if hay then N.Cada("rutas.alarga", Aa.CADA, Aa.Tic) else N.Quitar("rutas.alarga") va, ultima = nil, nil end
end
local function luego() N.UnaSiNo("rutas.alarga.vigilar", 1, vigilar, { fueraDeCombate = true }) end
N.Escuchar("ALFA_GUIA_PASO", luego)
N.Escuchar("ALFA_GUIA", luego)

if N.PorProbar then
	N.PorProbar({ id = "rutas.alarga", modulo = "rutas", orden = 16, solo = true, version = "1.9.5", titulo = L["El paso que se alarga"],
		paso = L["Si revisas muchos cuerpos y casi no cae lo que pide la misión, la línea del recuadro te da otras salidas."],
		hecho = function()
			local t = M.Personaje().alargaDijo
			if t then return "si", t end
		end })
end

function Aa.Olvidar() pasos, orden, va, ultima = {}, {}, nil, nil end -- (el banco)
