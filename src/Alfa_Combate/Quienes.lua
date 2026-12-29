-- Alfa - Combate: quiénes iban por ti en la pelea (1.9.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Una sola lista por pelea, para tres cosas: la tarjeta de «Lo que te tumbó» (quién era, de qué nivel y cuántos iban por
-- ti), «Cuidado con este» (la línea de «¿Puedo con esto?» en la criatura que ya te tumbó) y lo que de verdad aguantas.
-- De dónde sale (nada del registro de combate): cada enemigo con placa de nombre, tu objetivo o tu foco dice si te tiene en
-- su lista de amenaza como su blanco (UnitThreatSituation 2 o 3; con 0 o 1 va por otro) o si te apunta a ti. Su nombre y su
-- nivel se leen al ENTRAR a la lista: al morir ya puede no haber placa. Lo secreto no se compara: ese enemigo no entra.
-- Reglas:
--   * La amenaza dice quién iba por ti, no quién dio el golpe: con dos o más distintos se dice «uno de estos».
--   * El que te suelta en plena pelea ya no iba por ti. Al morir, el juego te quita de todas las listas de golpe: lo que te
--     soltó en los últimos Qu.SUELTA segundos sigue contando.
--   * De otro jugador solo se guarda su clase, nunca su nombre, y solo cuenta si te apuntaba hace Qu.JUGADOR segundos o menos.
--   * «Cuidado con este» va por nombre, solo si se supo con certeza quién fue; se olvida al vencerlo Qu.VENCIDO veces, al
--     subir Qu.SUBE niveles desde la última vez o a los Qu.DIAS días.
--   * Lo que aguantas se aprende de tus peleas a solas y afuera, con Qu.MIN_PELEAS o más: antes, el número de siempre.
--   * No depende del ajuste «Aviso si viene uno más». Todo lo de aquí es leer: nada se pinta ni se toca en pelea.
--
--   Qu.Foto() -> { iban, lista = { { n, nv, el, h } }, jugador = "ROGUE" | nil } | nil   (al caer; una vez por caída)
--   Qu.Nombres(lista) -> «Oráculo Murloc (36), 2 × Guerrero Murloc (35-36)»
--   Qu.Tumbo(nombre, nivel, hechizo, iban)     Qu.Cuidado(nombre) -> { n, nv, h, iban } | nil
--   Qu.Aguante(deFabrica) -> número            Qu.Hay() -> ¿hay alguien en la lista?

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local Qu = {}
M.Quienes = Qu

local type, pairs, ipairs, rawget, tonumber, format, floor, min, max = type, pairs, ipairs, rawget, tonumber, string.format, math.floor,
	math.min, math.max

Qu.PLACAS = 40
Qu.VALE = 12        -- s tras acabar la pelea en que la lista aún vale (una herida que te mata al salir)
Qu.TOPE = 30        -- enemigos por pelea
Qu.SUELTA = 2       -- s: el que te soltó justo al acabar (o al morir) sigue contando
Qu.JUGADOR = 10     -- s desde que otro jugador te apuntaba para decir que fue él
Qu.NOMBRES = 3      -- nombres distintos que se dicen
Qu.VENCIDO, Qu.SUBE, Qu.DIAS, Qu.TOPE_TUMBO = 3, 3, 14, 30
Qu.MIN_PELEAS, Qu.TOPE_PELEAS = 20, 60

local function ahora() return GetTime and GetTime() or 0 end
local function reloj() return time and time() or 0 end
local function leer(f, ...) return M.Legible(M.Llamar(rawget(_G, f), ...)) end
local function miNivel() return tonumber(leer("UnitLevel", "player")) or 1 end
local function enInstancia()
	local si, tipo = M.Llamar(rawget(_G, "IsInInstance"))
	return M.Legible(si) == true and M.Legible(tipo) ~= "none"
end

local function datos()
	local d = N.DatosPersonaje(M.ID)
	if type(d.quienes) ~= "table" then d.quienes = {} end
	local q = d.quienes
	if type(q.tumbo) ~= "table" then q.tumbo = {} end
	if type(q.peleas) ~= "table" then q.peleas = {} end
	return q
end
Qu.Datos = datos

local PROPIAS = { target = true, focus = true, softenemy = true }
local function sirve(u) return type(u) == "string" and not M.Secreto(u) and (PROPIAS[u] or u:find("^nameplate%d") ~= nil) end

---------------------------------------------------------------------------
-- La lista de la pelea
---------------------------------------------------------------------------
-- { fin, por = { guid = x }, n, jugador (clase), jugadorG, jugadorT }
-- x = { n, nv, el, h, va, fue (alguna vez), solto (cuándo te soltó), muerto, p (lo que pesa) }
local pelea

-- El que te apunta sin que el juego diga la amenaza.
local function teApunta(u) return leer("UnitIsUnit", u .. "target", "player") == true end

-- true: va por ti; false: va por otro; nil: el juego no deja saberlo.
local function vaPorTi(u)
	local s = M.Llamar(rawget(_G, "UnitThreatSituation"), "player", u)
	local oculta = M.Secreto(s)
	if not oculta and type(s) == "number" and s >= 2 then return true end
	local a = M.Llamar(rawget(_G, "UnitIsUnit"), u .. "target", "player")
	if M.Secreto(a) then return nil end
	if a == true then return true end
	if oculta then return nil end
	return false
end

-- Iba por ti al final: va, o te soltó cuando la pelea ya acababa.
local function sigue(x)
	return x.va or (x.solto ~= nil and (pelea.fin or ahora()) - x.solto <= Qu.SUELTA) or false
end

local ELITES = { elite = true, rareelite = true, worldboss = true }
-- seFue: se le quita la placa; lo último que se supo se queda.
local function mirar(u, seFue)
	if not pelea or pelea.fin or not sirve(u) then return nil end
	local g = leer("UnitGUID", u)
	if type(g) ~= "string" then return nil end
	local x = pelea.por[g]
	if x and x.muerto then return x end
	if leer("UnitIsDead", u) == true then
		if x then x.muerto = true end
		return x
	end
	if x then
		local va = vaPorTi(u)
		if va then x.va, x.fue, x.solto = true, true, nil
		elseif va == false and x.va and not seFue and leer("UnitExists", u) == true and leer("UnitIsDeadOrGhost", "player") ~= true then
			x.va, x.solto = nil, ahora()
		end
		return x
	end
	if g == pelea.jugadorG and teApunta(u) then pelea.jugadorT = ahora() return nil end -- (ya caído, no se le puede atacar: aún se ve si te apunta)
	if leer("UnitExists", u) ~= true or leer("UnitCanAttack", "player", u) ~= true then return nil end
	if leer("UnitIsPlayer", u) == true then
		if teApunta(u) then
			local _, clase = M.Llamar(rawget(_G, "UnitClass"), u)
			clase = M.Legible(clase)
			if type(clase) == "string" then pelea.jugador, pelea.jugadorG, pelea.jugadorT = clase, g, ahora() end
		end
		return nil
	end
	if pelea.n >= Qu.TOPE then return nil end
	local nombre = leer("UnitName", u)
	if type(nombre) ~= "string" or nombre == "" then return nil end
	local nv, clase = tonumber(leer("UnitLevel", u)), leer("UnitClassification", u)
	x = { n = nombre, nv = nv, el = ELITES[clase or ""] or nil }
	x.p = M.PuedoCon and M.PuedoCon.Peso(nv, x.el, miNivel()) or 1
	pelea.por[g], pelea.n = x, pelea.n + 1
	if vaPorTi(u) then x.va, x.fue = true, true end
	return x
end
Qu.Mirar = mirar

local function repasar()
	mirar("target")
	mirar("focus")
	for i = 1, Qu.PLACAS do
		local u = "nameplate" .. i
		if leer("UnitExists", u) == true then mirar(u) end
	end
end

function Qu.Empieza()
	pelea = { por = {}, n = 0 }
	repasar()
end

-- Lo que lanzó un enemigo de la lista (para «córtale …»). Lo que el juego dice que no se corta, no.
function Qu.Lanza(u, id)
	if not pelea or pelea.fin or not sirve(u) then return end
	local x = mirar(u)
	id = M.Legible(id)
	if not x or type(id) ~= "number" then return end
	local _, _, _, _, _, _, _, noSeCorta = M.Llamar(rawget(_G, "UnitCastingInfo"), u)
	if M.Legible(noSeCorta) == true then return end
	x.h = M.NombreHechizo(id) or x.h
end

function Qu.Hay()
	if not pelea or (pelea.fin and ahora() - pelea.fin > Qu.VALE) then return false end
	for _, x in pairs(pelea.por) do if not x.muerto and sigue(x) then return true end end
	return false
end

-- Al caer: los que iban por ti y seguían vivos.
function Qu.Foto()
	local p = pelea
	if not p or p.contada or (p.fin and ahora() - p.fin > Qu.VALE) then return nil end
	if not p.fin then repasar() end
	p.contada = true
	local r = { iban = 0, lista = {}, jugador = p.jugadorT and ahora() - p.jugadorT <= Qu.JUGADOR and p.jugador or nil }
	local suma = 0
	for _, x in pairs(p.por) do
		if x.muerto then
			if x.fue then suma = suma + x.p end
		elseif sigue(x) then
			suma = suma + x.p
			r.iban = r.iban + 1
			r.lista[r.iban] = { n = x.n, nv = x.nv, el = x.el, h = x.h }
		end
	end
	table.sort(r.lista, function(a, b)
		if a.n ~= b.n then return a.n < b.n end
		return (a.nv or 0) < (b.nv or 0)
	end)
	if r.iban > 0 and not r.jugador then Qu.AnotarPelea(suma, false) end
	if r.iban == 0 and not r.jugador then return nil end
	return r
end

---------------------------------------------------------------------------
-- Decir quiénes
---------------------------------------------------------------------------
local function nivelTexto(lo, hi)
	if not lo then return nil end
	return lo == hi and tostring(lo) or (lo .. "-" .. hi)
end

-- Los distintos, con su nivel (la calavera no se inventa: va sin nivel). -> texto, cuántos nombres distintos, nivel del primero
function Qu.Nombres(lista, letras)
	local orden, por = {}, {}
	for _, x in ipairs(type(lista) == "table" and lista or {}) do
		local g = por[x.n]
		if not g then g = { n = x.n, k = 0 } por[x.n] = g orden[#orden + 1] = g end
		g.k = g.k + 1
		local nv = tonumber(x.nv)
		if nv and nv > 0 then g.lo, g.hi = min(g.lo or nv, nv), max(g.hi or nv, nv) end
	end
	if #orden == 0 then return nil, 0 end
	local t = {}
	for i = 1, min(#orden, Qu.NOMBRES) do
		local g = orden[i]
		local s = M.Caida and M.Caida.Corto(g.n, letras or 22) or g.n
		if g.k > 1 then s = g.k .. " \195\151 " .. s end
		local nv = nivelTexto(g.lo, g.hi)
		t[i] = nv and (s .. " (" .. nv .. ")") or s
	end
	if #orden > Qu.NOMBRES then t[#t + 1] = format(L["y %d más"], #orden - Qu.NOMBRES) end
	return table.concat(t, ", "), #orden, nivelTexto(orden[1].lo, orden[1].hi)
end

-- El nivel de los que se llaman así en la lista | nil
function Qu.NivelDe(lista, nombre)
	local solo, h = {}, nil
	for _, x in ipairs(type(lista) == "table" and lista or {}) do
		if x.n == nombre then solo[#solo + 1] = x h = h or x.h end
	end
	if #solo == 0 then return nil end
	local _, _, nv = Qu.Nombres(solo)
	return nv, h
end

---------------------------------------------------------------------------
-- El que ya te tumbó
---------------------------------------------------------------------------
function Qu.Tumbo(nombre, nivel, hechizo, iban)
	if type(nombre) ~= "string" or nombre == "" then return end
	local t = datos().tumbo
	local x = type(t[nombre]) == "table" and t[nombre] or { n = 0 }
	t[nombre] = x
	x.n, x.g, x.t, x.yo = (tonumber(x.n) or 0) + 1, 0, reloj(), miNivel()
	x.nv, x.h, x.iban = nivel or x.nv, hechizo or x.h, iban
	local k, viejo = 0, nil
	for n, y in pairs(t) do
		k = k + 1
		if not viejo or (tonumber(y.t) or 0) < (tonumber(t[viejo].t) or 0) then viejo = n end
	end
	if k > Qu.TOPE_TUMBO then t[viejo] = nil end
end

function Qu.Cuidado(nombre)
	if type(nombre) ~= "string" then return nil end
	local t = datos().tumbo
	local x = t[nombre]
	if type(x) ~= "table" then return nil end
	if (tonumber(x.g) or 0) >= Qu.VENCIDO or miNivel() - (tonumber(x.yo) or 0) >= Qu.SUBE or reloj() - (tonumber(x.t) or 0) > Qu.DIAS * 86400 then
		t[nombre] = nil
		return nil
	end
	return x
end

---------------------------------------------------------------------------
-- Lo que aguantas
---------------------------------------------------------------------------
function Qu.AnotarPelea(suma, gane)
	if suma <= 0 or enInstancia() or M.EnGrupo() then return end
	local l = datos().peleas
	l[#l + 1] = { floor(suma * 100 + 0.5), gane and 1 or 0 }
	while #l > Qu.TOPE_PELEAS do table.remove(l, 1) end
end

-- De fábrica (2,2) hasta tener Qu.MIN_PELEAS. Solo se mueve con pruebas: sube al escalón más alto (hasta 3,5) con 3 o más
-- peleas así de pesadas y 8 de 10 ganadas; baja a 1,5 si las de «dos a la vez» las pierdes la mitad o más.
function Qu.Aguante(fabrica)
	local l = datos().peleas
	if #l < Qu.MIN_PELEAS then return fabrica end
	local function tramo(lo, hi)
		local n, g = 0, 0
		for _, x in ipairs(l) do
			local s = (tonumber(x[1]) or 0) / 100
			if s >= lo and s < hi then n, g = n + 1, g + (x[2] == 1 and 1 or 0) end
		end
		return n, g
	end
	local n, g = tramo(1.5, fabrica + 0.01)
	if n >= 3 and g * 2 <= n then return 1.5 end
	local r = fabrica
	for _, e in ipairs({ 2.5, 3, 3.5 }) do
		n, g = tramo(e - 0.25, e + 0.25)
		if n >= 3 then
			if g * 10 < n * 8 then break end
			r = e
		end
	end
	return r
end

function Qu.Termina()
	local p = pelea
	if not p or p.fin then return end
	repasar()
	p.fin = ahora()
	if p.contada or leer("UnitIsDeadOrGhost", "player") == true then return end
	local suma, vivos, muertos = 0, 0, 0
	local t = datos().tumbo
	for _, x in pairs(p.por) do
		if x.muerto then
			if x.fue then
				suma, muertos = suma + x.p, muertos + 1
				local y = t[x.n]
				if type(y) == "table" then y.g = (tonumber(y.g) or 0) + 1 end
			end
		elseif sigue(x) then vivos = vivos + 1 end
	end
	-- (irte corriendo no es ganar, y uno que no se vio morir no se sabe: esa pelea no enseña nada)
	if muertos > 0 and vivos == 0 then Qu.AnotarPelea(suma, true) end
end

---------------------------------------------------------------------------
-- El registro de tu muerte del juego: su forma no está documentada. Solo ayuda a elegir entre los que ya se vieron en la
-- lista (un nombre que no esté ahí se ignora: podría ser un jugador). Si el juego no lo trae, no pasa nada.
---------------------------------------------------------------------------
function Qu.DelRegistro(lista)
	local C = rawget(_G, "C_DeathRecap")
	if type(C) ~= "table" or type(lista) ~= "table" then return nil end
	local ev = M.Legible(M.Llamar(C.GetRecapEvents))
	if type(ev) ~= "table" then return nil end
	local e = M.Legible(ev[1])
	local quien = type(e) == "table" and M.Legible(e.sourceName) or nil
	if type(quien) ~= "string" then return nil end
	for _, x in ipairs(lista) do if x.n == quien then return quien end end
	return nil
end

N.Evento("PLAYER_REGEN_DISABLED", function() K.Llamar(Qu.Empieza) end)
N.Evento("PLAYER_REGEN_ENABLED", function() K.Llamar(Qu.Termina) end)
for _, ev in ipairs({ "UNIT_THREAT_LIST_UPDATE", "NAME_PLATE_UNIT_ADDED" }) do
	N.Evento(ev, function(_, u) if pelea and not pelea.fin then K.Llamar(mirar, u) end end)
end
N.Evento("NAME_PLATE_UNIT_REMOVED", function(_, u) if pelea and not pelea.fin then K.Llamar(mirar, u, true) end end)
N.Evento("PLAYER_TARGET_CHANGED", function() if pelea and not pelea.fin then K.Llamar(mirar, "target") end end)
for _, ev in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START" }) do
	N.Evento(ev, function(_, u, _, id) if pelea and not pelea.fin then K.Llamar(Qu.Lanza, u, id) end end)
end
