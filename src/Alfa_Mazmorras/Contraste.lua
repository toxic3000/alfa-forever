-- Alfa - Mazmorras: ¿el plano y tu lugar coinciden? (1.7.2, punto 35). toxic3000 / La Jauría. GPL-3.0.
--
-- Dos dudas que solo el juego contesta: si las coordenadas de UnitPosition dentro de una mazmorra son las mismas del plano
-- de Alfa, y si con ellas tu flecha sale donde de verdad estás (la parte y el piso que tocan). Se contestan solas la próxima
-- vez que entres a una, sin pedirte nada y sin nada en pantalla: se anota tu lugar
--   * al entrar por la puerta, contra la entrada que el plano conoce;
--   * al empezar la pelea con un jefe y al caer, contra el lugar de ese jefe (vale el que quede más cerca),
-- y el resultado, con números, sale en /alfa confirmar («El plano y tu lugar coinciden»). En la pelea solo se lee
-- UnitPosition y se guardan tres números; comparar se hace después, fuera de combate y con los datos ya cargados.
-- Si el juego no da tu lugar (nada, secreto o de otro mapa), eso también queda anotado.
--
--   AlfaNucleoDB.mazmorras.contraste[mazmorra] = { t, l = { [cual] = m } }     cual: "e" | "i<encuentro>" | "f<encuentro>"
--       m = { x, y, z }                          lo que dio el juego (yardas), o { q = "nada" | "secreto" | "otro" }
--       m.d, m.dz                                a cuántas yardas queda del lugar del plano, y cuántas de altura
--       m.v = true | false                       ¿la parte o el piso donde saldría tu flecha es el que toca?
--       m.fuera = true                           caería fuera del plano
--       m.giro = "cambiadas" | "espejo"          lejos tal cual, pero cerca con norte y oeste cambiados o con otro signo
--
--   Ct.Medir("entrada" | "jefe" | "fin", encuentro)      (Brujula.lua, Bj.Sonda, y ENCOUNTER_END)
--   Ct.Resumen() -> { n, bien, mal, media, peor, peorKey, piso, giro, nada, secreto, otro, mazmorras }
--   Ct.Veredicto() -> "si" | "no" | nil, texto

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, tonumber, tostring, pcall, rawget, format = type, ipairs, pairs, tonumber, tostring, pcall, rawget, string.format
local floor, sqrt, max, min = math.floor, math.sqrt, math.max, math.min

local Ct = {}
M.Contraste = Ct

Ct.CERCA = { e = 40, i = 60, f = 60 } -- yardas: 2 s de camino desde la puerta; un jefe que se movió o al que le tiras de lejos
Ct.MAZMORRAS = 30                     -- cuántas se guardan
Ct.DE_UNA = 2                         -- mazmorras que se comparan por vez (armar su plano cuesta ~2 ms); las demás, al rato

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function guardado()
	local d = N.Datos(D.ID or "mazmorras")
	if type(d.contraste) ~= "table" then d.contraste = {} end
	return d.contraste
end
local function redondo(v) return type(v) == "number" and floor(v + 0.5) or nil end

-- Lo que da el juego, sin arreglarle nada. -> x, y, z | nil, "nada" | "secreto" | "otro"
local function lugar(inst)
	local f = rawget(_G, "UnitPosition")
	if type(f) ~= "function" then return nil, "nada" end
	local ok, x, y, z, c = pcall(f, "player")
	if not ok then return nil, "nada" end
	if N.Secreto(x) or N.Secreto(y) or N.Secreto(z) or N.Secreto(c) then return nil, "secreto" end
	x, y, z, c = tonumber(x), tonumber(y), tonumber(z), tonumber(c)
	if not (x and y) or (x == 0 and y == 0) then return nil, "nada" end
	if c and inst and c ~= inst then return nil, "otro" end
	return x, y, z
end

local CUAL = { entrada = "e", jefe = "i", fin = "f" }
function Ct.Medir(motivo, enc)
	local cual = CUAL[motivo]
	if not cual then return nil end -- (tras recargar no se sabe dónde deberías estar)
	enc = tonumber(enc)
	if cual ~= "e" then
		if not enc then return nil end
		cual = cual .. enc
	end
	local key = D.MazmorraActual and D.MazmorraActual()
	local inst = key and D.MapaDe and D.MapaDe(key)
	if not inst then return nil end
	local x, y, z = lugar(inst)
	local m = x and { x = redondo(x), y = redondo(y), z = redondo(z) } or { q = y }
	local g = guardado()
	if type(g[key]) ~= "table" then
		local n, viejo = 0, nil
		for k, v in pairs(g) do
			n = n + 1
			if not viejo or (v.t or 0) < (g[viejo].t or 0) then viejo = k end
		end
		if n >= Ct.MAZMORRAS and viejo then g[viejo] = nil end
		g[key] = { l = {} }
	end
	g[key].t = time and time() or 0
	g[key].l[cual] = m
	-- (al rato y fuera de combate: se compara y /alfa confirmar lo anota solo)
	N.Una("mazmorras.contraste", 5, N.RevisarPorProbar, { fueraDeCombate = true })
	return m
end

---------------------------------------------------------------------------
-- Comparar con el plano
---------------------------------------------------------------------------
local function lejos(m, p, x, y)
	x, y = x or m.x, y or m.y
	return sqrt((x - p.wx) ^ 2 + (y - p.wy) ^ 2)
end

-- El lugar que el plano conoce para ese punto -> { wx, wy, z }, el jefe de D.Jefes | nil
local function delPlano(plano, AD, key, cual, m)
	if cual == "e" then
		local mejor
		for _, e in ipairs(plano.entradas) do if not mejor or lejos(m, e) < lejos(m, mejor) then mejor = e end end
		return mejor
	end
	local enc = tonumber(cual:sub(2))
	local r = AD.EncuentroJuego and AD.EncuentroJuego(enc)
	local npc = r and r.npc
	for _, j in ipairs(plano.jefes) do
		local si = j.encuentro == enc or (npc and j.npc == npc)
		for _, g in ipairs(type(j.juego) == "table" and j.juego or {}) do si = si or g == enc end
		if si and j.wx then
			for _, x in ipairs(D.Jefes(key) or {}) do
				if (x.npc and tonumber(x.npc) == j.npc) or (x.encuentro and x.encuentro == j.encuentro) then return j, x end
			end
			return j
		end
	end
	return nil
end

local GIROS = {
	{ "cambiadas", function(x, y) return y, x end }, { "espejo", function(x, y) return -x, y end }, { "espejo", function(x, y) return x, -y end },
	{ "espejo", function(x, y) return -x, -y end }, { "cambiadas", function(x, y) return -y, -x end },
}

local function comparar(key, cual, m)
	local AD = rawget(_G, "AlfaDatos")
	local plano = AD and AD.PlanoMazmorra and AD.PlanoMazmorra(D.MapaDe(key) or key) -- (1.9.6: las partes comparten plano)
	if not plano then m.sin = true return end
	local p, jefe = delPlano(plano, AD, key, cual, m)
	if not p then m.sin = true return end
	m.d = redondo(lejos(m, p))
	m.dz = m.z and p.z and redondo(math.abs(m.z - p.z)) or nil
	-- ¿En qué parte o piso saldría tu flecha, y es el que toca?
	local Md = M.MapaDentro
	local pp = Md and Md.PlanoPropio and Md.PlanoPropio(key)
	if pp and Md.VistaDe then
		local i = Md.VistaDe(pp, m.x, m.y, m.z)
		local q = jefe and pp.jefes[jefe.id]
		local toca = q and q.vista or (cual == "e" and Md.VistaDe(pp, p.wx, p.wy, p.z)) or nil
		if i and toca then m.v = i == toca end
		local v = i and pp.vistas[i]
		if v then
			local x, y = Md.APlano(v.caja, m.x, m.y)
			m.fuera = (x < 0 or x > 1 or y < 0 or y > 1) or nil
		end
	end
	local cerca = Ct.CERCA[cual:sub(1, 1)]
	if m.d > cerca then
		for _, g in ipairs(GIROS) do
			if lejos(m, p, g[2](m.x, m.y)) <= cerca then m.giro = g[1] break end
		end
	end
end

function Ct.Resumen()
	local AD = rawget(_G, "AlfaDatos")
	local r = { n = 0, bien = 0, mal = 0, media = 0, peor = 0, piso = 0, nada = 0, secreto = 0, otro = 0, mazmorras = 0 }
	local quedan = not enCombate() and AD and AD.Listo and AD.Listo() and Ct.DE_UNA or 0
	local faltan = false
	for key, g in pairs(guardado()) do
		local deJefe, algo, conto = {}, false, false
		for cual, m in pairs(type(g) == "table" and type(g.l) == "table" and g.l or {}) do
			if m.q then
				r[m.q] = (r[m.q] or 0) + 1
			else
				if not m.d and not m.sin then
					if not conto and quedan > 0 then conto, quedan = true, quedan - 1 end
					if conto then N.Intentar("mazmorras.contraste", comparar, key, cual, m) else faltan = true end
				end
				if m.d then
					algo = true
					local id = cual == "e" and cual or cual:sub(2)
					-- (del jefe, el más cercano de los dos: al empezar o al caer)
					if not deJefe[id] or m.d < deJefe[id].d then deJefe[id] = m end
				end
			end
		end
		if algo then r.mazmorras = r.mazmorras + 1 end
		for id, m in pairs(deJefe) do
			local bien = m.d <= Ct.CERCA[id == "e" and "e" or "f"]
			-- (te invocaron adentro o reviviste: lejos de la puerta pero dentro del plano no dice nada)
			if bien or id ~= "e" or m.fuera or m.giro then
				r.n = r.n + 1
				r[bien and "bien" or "mal"] = r[bien and "bien" or "mal"] + 1
				r.media = r.media + m.d
				if m.d >= r.peor then r.peor, r.peorKey = m.d, key end
				if bien and m.v == false then r.piso = r.piso + 1 end
				if m.giro then r.giro = m.giro end
			end
		end
	end
	if r.n > 0 then r.media = floor(r.media / r.n + 0.5) end
	if faltan and AD and AD.Listo and AD.Listo() then N.Una("mazmorras.contraste", 1, N.RevisarPorProbar, { fueraDeCombate = true }) end
	return r
end

function Ct.Veredicto()
	local r = Ct.Resumen()
	if r.n == 0 then
		local sin = r.nada + r.secreto + r.otro
		if sin == 0 then return nil end
		return "no", format(L["El juego no dice tu lugar dentro, así que no hay qué comparar (sin dato: %d, secreto: %d, de otro mapa: %d)."], r.nada, r.secreto, r.otro)
	end
	local texto
	if r.bien > r.mal then
		texto = format(L["%d de %d lugares coinciden, a %d yardas en promedio (el más lejano, a %d)."], r.bien, r.n, r.media, r.peor)
	else
		texto = format(L["No coinciden: %d de %d lugares salen lejos (el peor, a %d yardas)."], r.mal, r.n, r.peor)
		if r.giro then texto = texto .. " " .. (r.giro == "cambiadas" and L["El juego da el norte y el oeste cambiados."] or L["El juego da las coordenadas con otro signo."]) end
	end
	if r.piso > 0 then texto = texto .. " " .. format(L["En %d, tu flecha saldría en otro piso."], r.piso) end
	return r.bien > r.mal and r.piso * 2 <= r.n and "si" or "no", texto
end

N.Evento("ENCOUNTER_END", function(_, encuentro, _, _, _, exito)
	if N.LeerNumero(exito) ~= 1 then return end
	encuentro = N.LeerNumero(encuentro)
	if encuentro then N.Intentar("mazmorras.contraste", Ct.Medir, "fin", encuentro) end
end)

if N.PorProbar then
	N.PorProbar({ id = "mazmorras.coincide", modulo = "mazmorras", orden = 22, solo = true, titulo = L["El plano y tu lugar coinciden"],
		paso = L["Se marca al entrar a una mazmorra por su puerta y al vencer a un jefe."], hecho = Ct.Veredicto })
end
