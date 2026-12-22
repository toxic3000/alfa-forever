-- Alfa - Rutas: «Zona peligrosa» (toxic3000 / La Jauría). GPL-3.0.
-- 1.2.8
--
-- Al entrar a una zona cuyos enemigos están muy por encima de ti (su nivel
-- más bajo es el tuyo + 4 o más),
-- un aviso corto una vez por zona y sesión: «Cuidado: aquí los enemigos son
-- nivel 30–35». Los niveles son los de Alfa (AlfaMundo.NivelesZona, solo se
-- leen) y, si faltan, los del cliente (C_Map.GetMapLevels). Una subzona sin
-- niveles propios toma los de su zona. Nunca en instancias ni en combate (lo
-- de una pelea se dice al terminarla). Ajuste rutas.zonaPeligrosa.
--
-- 1.8.2 (14): antes y con salida. Este aviso (el que más le tocaba a Toxic) salía ya adentro. Ahora
-- Alfa mira lo que tienes por delante cada 2 s (Pg.Adelante: el camino de la flecha, N.Viaje.CaminoFlecha,
-- o sin flecha hacia donde vas) y avisa unos Pg.ADELANTE yd antes de cruzar, con «Una misión de tu nivel»
-- (la más cercana de tu registro fuera de esa zona) o «Llévame a una zona de tu nivel». Al entrar ya no
-- lo repite; si entras sin aviso (piedra, portal) sale el de siempre. KPI: rutas.peligroAvisos =
-- { antes, dentro } (tools/leer_juego.py). «Llévame por otro lado» no está: la flecha no sabe rodear una
-- zona (N.Viaje no tiene zonas prohibidas; notas en docs/notas-1.8.2/sobrevivir.md).
--
--   Peligro.Revisar() -> dijo, por qué   lo mira ahora (el banco lo llama)
--   Peligro.Niveles(uiMapID) -> min, max, uiMapID de la zona | nil
--   Peligro.Adelante() -> { zona, nombre, rango, yd } | nil, motivo   Peligro.MirarAdelante() -> dijo

local ADDON, M = ...
local L = M.L
local N = M.N
local Pg = {}
M.Peligro = Pg

N.Fabrica(M.ID, { zonaPeligrosa = true })

local type, tonumber, pcall = type, tonumber, pcall
local format = string.format

local ARRIBA = 4  -- niveles: la zona empieza así de arriba del tuyo
local SUBIR = 6   -- cuántos mapas padre se miran (subzona -> zona)

local function enCombate() return InCombatLockdown and InCombatLockdown() or false end
local function secreto(v) return issecretvalue and issecretvalue(v) or false end

local function num(v)
	if secreto(v) then return nil end
	v = tonumber(v)
	return v and v > 0 and v or nil
end

local dichas = {}  -- uiMapID de zona -> true (esta sesión)
local esperaAnuncio = {} -- uiMapID -> true: se espera a ver si salió el anuncio de zona (1.3.8 revisión)
local esperando = false -- llegó en combate: se mira al terminar

-- 1.5.0: los niveles de zona de Alfa (AlfaMundo.NivelesZona) y, sin ellos, los del juego.
local function nivelesDe(id)
	local Mu = rawget(_G, "AlfaMundo")
	if type(Mu) == "table" and type(Mu.NivelesZona) == "function" then
		local ok, lo, hi = pcall(Mu.NivelesZona, id)
		lo, hi = ok and num(lo), ok and num(hi)
		if lo and hi then return lo, hi end
	end
	local f = C_Map and C_Map.GetMapLevels
	if type(f) == "function" then
		local ok, lo, hi = pcall(f, id)
		lo, hi = ok and num(lo), ok and num(hi)
		if lo and hi and hi >= lo then return lo, hi end
	end
	return nil
end

function Pg.Niveles(id)
	id = num(id)
	for _ = 1, SUBIR do
		if not id then return nil end
		local lo, hi = nivelesDe(id)
		if lo then return lo, hi, id end
		local info = C_Map and C_Map.GetMapInfo and select(2, pcall(C_Map.GetMapInfo, id))
		id = type(info) == "table" and num(info.parentMapID) or nil
	end
	return nil
end

local function mapaJugador()
	local f = C_Map and C_Map.GetBestMapForUnit
	if type(f) ~= "function" then return nil end
	local ok, id = pcall(f, "player")
	return ok and num(id) or nil
end

local function enInstancia()
	if not IsInInstance then return false end
	local ok, dentro = pcall(IsInInstance)
	return ok and N.Si(dentro) -- 1.3.7: secretos
end

local function nivelJugador()
	local ok, n = pcall(UnitLevel, "player")
	return ok and num(n) or nil
end

local function nombreZona(id)
	local n = M.Zona(id)
	if n then return n end
	local f = rawget(_G, "GetZoneText")
	local ok, z = false, nil
	if type(f) == "function" then ok, z = pcall(f) end
	if ok and type(z) == "string" and not secreto(z) and z ~= "" then return z end
	return L["Esta zona"]
end

function Pg.Revisar()
	if N.Ajuste(M.ID .. ".zonaPeligrosa") == false then return false, "apagado" end
	if enInstancia() then return false, "instancia" end
	if enCombate() then esperando = true return false, "combate" end
	esperando = false
	local nivel = nivelJugador()
	local lo, hi, zona = Pg.Niveles(mapaJugador())
	if not (nivel and lo) then return false, "sinDatos" end
	if dichas[zona] then return false, "dicha" end
	if lo < nivel + ARRIBA then return false, "segura" end
	-- (1.3.8 revisión) El anuncio de zona apartó el suceso: se espera a ver si
	-- sale. Si se pierde (combate, caduca), Zonas.lua lo olvida y a la vuelta
	-- este aviso sí lo dice; si salió, ya está dicho.
	local Zs0 = N and N.Zonas
	local suc = Zs0 and Zs0.SucesoPeligro and Zs0.SucesoPeligro(nombreZona(zona))
	if suc and N.SucesoDicho and N.SucesoDicho(suc, 600) then
		if not esperaAnuncio[zona] then
			esperaAnuncio[zona] = true
			N.Una("rutas.peligro.anuncio", 40, function() pcall(Pg.Revisar) end)
			return false, "anuncio"
		end
		esperaAnuncio[zona] = nil
		dichas[zona] = true
		Pg.Contar("dentro") -- 1.8.2 (14): lo dijo el anuncio de la zona, ya adentro
		return false, "dicha"
	end
	esperaAnuncio[zona] = nil
	dichas[zona] = true
	Pg.Contar("dentro") -- 1.8.2 (14): este llega ya adentro
	local rango = lo == hi and tostring(lo) or (lo .. "–" .. hi)
	-- 1.3.3: con salida: la guía que mejor te queda (Siguiente.lua) te lleva.
	local o = { icono = "ic-aviso", tono = "aviso", duracion = 12 }
	-- 1.3.8: un solo aviso por zona peligrosa: si el anuncio de zona ya lo
	-- dijo en grande (Alfa_Nucleo/Zonas.lua), este se calla.
	local Zs = N and N.Zonas
	if Zs and Zs.SucesoPeligro then o.suceso, o.ventana = Zs.SucesoPeligro(nombreZona(zona)), 600 end
	if M.Siguiente and M.Siguiente.Buscar then
		o.accion = { texto = L["Llévame a una zona de tu nivel"], alClic = function() Pg.Salida() end }
	end
	M.Aviso(nombreZona(zona), format(L["Cuidado: aquí los enemigos son nivel %s."], rango), o)
	return true, "aviso"
end

-- 1.3.3: la guía para tu nivel que sugiere el motor (la de tu zona no:
-- es la peligrosa), abierta como cualquier guía: la flecha te lleva.
function Pg.Salida()
	local Sg = M.Siguiente
	local actual = M.Guia.Actual()
	local p = Sg and Sg.Buscar(type(actual) == "table" and actual.id or nil)
	if not p then
		M.Aviso(L["Zona peligrosa"], L["No encontré una guía para tu nivel: abre la biblioteca de guías."], { icono = "ic-aviso", tono = "aviso" })
		return false
	end
	Sg.Seguir(p)
	M.Aviso(L["Zona peligrosa"], format(L["Vamos a una zona de tu nivel: %s."], p.nombre), { icono = "ic-huella" })
	return true
end

-- Para el banco.
function Pg.Reiniciar() dichas, esperando, esperaAnuncio = {}, false, {} if Pg.OlvidarAdelante then Pg.OlvidarAdelante() end end

-- 1.3.8: el anuncio de zona peligrosa ofrece esta misma salida con un clic.
if N then N.SalidaPeligro = function() return Pg.Salida() end end

local pendiente = false
local function pronto(seg)
	if pendiente then return end
	pendiente = true
	N.Despues(seg or 2, function()
		pendiente = false
		pcall(Pg.Revisar)
	end)
end

---------------------------------------------------------------------------
-- 1.3.8: antes de llegar. La flecha mira tu camino (las piernas a pie de la
-- ruta del motor, Nav.GetRoute; sin ruta, la línea recta a tu destino) cada
-- MUESTRA yardas, y si pasa por una zona peligrosa para tu nivel (la misma
-- regla de arriba) que no es en la que estás, el rastreador lo dice antes de
-- entrar: «Tu camino pasa por Bosque del Ocaso» o «Tu destino está en...».
-- Los vuelos no cuentan (no te tocan). La zona de un punto: la del motor
-- (Nav.danger.ZoneAt, el mapa de caminos) o, sin ella, la del planificador
-- (Nav.travel.ZoneOf). Se mira una vez por destino y versión de la ruta, y
-- solo al pintar el rastreador. «Entendido» lo calla para ese destino. Ajuste
-- rutas.peligroCamino. 1.5.9: ya no solo en el rastreador (su único renglón casi
-- siempre lo ganaba otra cosa): sale en un aviso, antes de salir (abajo).
--
--   Peligro.Camino() -> { zona, nombre, rango, destino = bool } | nil, motivo
--   Peligro.AvisoCamino() -> el aviso del rastreador | nil
---------------------------------------------------------------------------

N.Fabrica(M.ID, { peligroCamino = true })

local MUESTRA = 150   -- yardas entre los puntos que se miran
local MUESTRAS = 90   -- puntos como mucho por camino
local sqrt, ceil, floor = math.sqrt, math.ceil, math.floor

-- 1.4.9: la zona en un punto del mundo, la que dice el juego: el punto sobre
-- el mapa del continente (cont: su uiMapID) y C_Map.GetMapInfoAtPosition.
local function zonaEn(c, wx, wy, cont)
	local Cp, CM = N.Cliente, C_Map
	if not (cont and Cp and Cp.MundoAMapa and CM and type(CM.GetMapInfoAtPosition) == "function") then return nil end
	local okM, x, y = pcall(Cp.MundoAMapa, c, wx, wy, cont)
	if not (okM and type(x) == "number" and type(y) == "number") or x < 0 or x > 100 or y < 0 or y > 100 then return nil end
	local ok, info = pcall(CM.GetMapInfoAtPosition, cont, x / 100, y / 100)
	local id = ok and type(info) == "table" and num(info.mapID) or nil
	if id and id ~= cont then return id end
	return nil
end
Pg.ZonaEn = zonaEn

local function mundo(p)
	if type(p) ~= "table" then return nil end
	if p.c and p.wx and p.wy then return p.c, p.wx, p.wy end
	local Cp = N.Cliente
	if not (Cp and Cp.MapaAMundo and p.map and p.x and p.y) then return nil end
	local ok, c, wx, wy = pcall(Cp.MapaAMundo, p.map, p.x, p.y, p.f)
	if ok and c and type(wx) == "number" and type(wy) == "number" then return c, wx, wy end
	return nil
end

-- Los tramos a pie que quedan: { { c, x1, y1, x2, y2 }, ... }
local function tramos(yo, destino, legs, ci)
	local out = {}
	local yc, yx, yy = mundo(yo)
	if type(legs) == "table" and ci and legs[ci] then
		for k = ci, #legs do
			local leg = legs[k]
			if type(leg) == "table" and leg.kind == "walk" then
				local ac, ax, ay
				if k == ci then ac, ax, ay = yc, yx, yy else ac, ax, ay = mundo(leg.from) end
				local bc, bx, by = mundo(leg.to)
				if ac and bc and ac == bc then out[#out + 1] = { ac, ax, ay, bx, by } end
			end
		end
		return out
	end
	local tc, tx, ty = mundo(destino)
	if yc and tc and yc == tc then out[1] = { yc, yx, yy, tx, ty } end
	return out
end

local camino = { clave = nil, r = nil }

local function nombreDe(zona) return M.Zona(zona) or L["Una zona peligrosa"] end

-- El destino (para «Entendido»: no vuelve aunque la ruta se rehaga).
local function claveCamino(t)
	return format("%s:%s:%s:%s", tostring(t.label or ""), tostring(t.map or 0), tostring(t.x or 0), tostring(t.y or 0))
end

-- 1.4.9: la ruta de ahora, en corto (cuando cambia, el camino se vuelve a mirar).
local function firmaRuta(legs, ci)
	if type(legs) ~= "table" then return "-" end
	local partes = { tostring(ci or 0) }
	for k = ci or 1, #legs do
		local leg = legs[k]
		local hasta = type(leg) == "table" and (leg.to or leg.hasta)
		partes[#partes + 1] = (type(leg) == "table" and tostring(leg.kind) or "?") .. (type(hasta) == "table"
			and format("%.0f,%.0f", tonumber(hasta.wx or hasta.x) or 0, tonumber(hasta.wy or hasta.y) or 0) or "")
	end
	return table.concat(partes, ";")
end

-- El continente (su uiMapID) de cada mundo del camino: el tuyo y el del destino.
local function continentes(yo, t)
	local Cp, out = N.Cliente, {}
	if not (Cp and Cp.Continente) then return out end
	for _, p in ipairs({ yo, t }) do
		if type(p) == "table" and p.map then
			local c = mundo(p)
			local okC, cont = pcall(Cp.Continente, p.map)
			if c and okC and cont and out[c] == nil then out[c] = cont end
		end
	end
	return out
end

function Pg.Camino()
	if N.Ajuste(M.ID .. ".peligroCamino") == false then return nil, "apagado" end
	if enInstancia() then return nil, "instancia" end
	local Nav = N.Viaje
	local t = Nav and Nav.DestinoActual and Nav.DestinoActual()
	if type(t) ~= "table" then return nil, "sinDestino" end
	local nivel = nivelJugador()
	if not nivel then return nil, "sinDatos" end
	local _, _, aqui = Pg.Niveles(mapaJugador())
	local legs, ci
	if type(Nav.Tramos) == "function" then
		local okR, l, i = pcall(Nav.Tramos)
		if okR then legs, ci = l, i end
	end
	local clave = claveCamino(t) .. ":" .. nivel .. ":" .. tostring(aqui) .. ":" .. firmaRuta(legs, ci)
	if camino.clave == clave then return camino.r, camino.por end
	local yo = M.Aqui()
	local conts = continentes(yo, t)
	local r, por = nil, "segura"
	local _, _, zonaDestino = Pg.Niveles(t.map)
	local vistas, n = {}, 0
	for _, s in ipairs(tramos(yo, t, legs, ci)) do
		local c, x1, y1, x2, y2 = s[1], s[2], s[3], s[4], s[5]
		local dx, dy = x2 - x1, y2 - y1
		local pasos = ceil(sqrt(dx * dx + dy * dy) / MUESTRA)
		for i = 1, pasos do
			if n >= MUESTRAS then break end
			n = n + 1
			local f = i / pasos
			local z = zonaEn(c, x1 + dx * f, y1 + dy * f, conts[c])

			if z and not vistas[z] then
				vistas[z] = true
				local lo, hi, zona = Pg.Niveles(z)
				if lo and zona ~= aqui and not vistas["z" .. zona] then
					vistas["z" .. zona] = true
					if lo >= nivel + ARRIBA then
						r = { zona = zona, nombre = nombreDe(zona), rango = lo == hi and tostring(lo) or (lo .. "–" .. hi), destino = zona == zonaDestino }
						break
					end
				end
			end
		end
		if r then break end
	end
	-- El destino mismo (sin camino que mirar o si no salió en él).
	if not r and zonaDestino and zonaDestino ~= aqui then
		local lo, hi = Pg.Niveles(zonaDestino)
		if lo and lo >= nivel + ARRIBA then
			r = { zona = zonaDestino, nombre = nombreDe(zonaDestino), rango = lo == hi and tostring(lo) or (lo .. "–" .. hi), destino = true }
		end
	end
	if r then por = "peligro" end
	camino.clave, camino.r, camino.por = clave, r, por
	return r, por
end

local calladas = {} -- destino -> true («Entendido»)

local function textoCamino(r)
	local titulo = r.destino and format(L["Tu destino está en %s"], r.nombre) or format(L["Tu camino pasa por %s"], r.nombre)
	return titulo, format(L["Ahí los enemigos son nivel %s: ve con cuidado o con la manada."], r.rango)
end

function Pg.AvisoCamino()
	local r = Pg.Camino()
	if not r or Pg.Dicho("zona:" .. r.zona) or Pg.porMirar then return nil end -- (1.5.9: ya lo dijo, o lo va a decir, el aviso)
	local t = N.Viaje.DestinoActual and N.Viaje.DestinoActual()
	local clave = type(t) == "table" and claveCamino(t) .. ":" .. r.zona or nil
	if clave and calladas[clave] then return nil end
	local titulo, texto = textoCamino(r)
	return { tono = "aviso", icono = "ic-aviso", titulo = titulo, texto = texto,
		cerrar = function() if clave then calladas[clave] = true end end,
		uno = { L["Entendido"], function()
			if clave then calladas[clave] = true end
			if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
		end } }
end

---------------------------------------------------------------------------
-- 1.5.9: el aviso antes de salir. Toxic: «me mandas a zonas altas y no me
-- avisas». Al abrir una guía, en «Guíame», «Llévame» o un plan, si el destino
-- no es de tu nivel o es del otro bando (o si el camino pasa por una zona muy
-- alta), un aviso aparte del rastreador, una vez por ruta, con «Ir de todos
-- modos» y «Buscar otra». La flecha no espera: si lo ignoras, sigue.
-- La regla (la misma de «Guíame»: AlfaDatos.Alto): hasta MAS niveles arriba de
-- ti es lo normal. Una zona que en parte es de tu nivel no es peligro (si allá
-- cazas algo más alto, sí: npc). Donde ya estás no se dice.
--
--   AlfaRuta.Riesgo(destinos, op) -> nil | { texto, razon = "nivel" | "bando", indice, zona }
--       destinos = { { mapa = uiMapID, x = 0..100, y = 0..100, npc = id | nil }, ... }; op = { nivel }
--   AlfaRuta.AvisarRiesgo(destinos, op) -> true si avisó (una vez por op.clave)
--       op = { clave, otra = fn | nil, seguir = fn | nil }   seguir: para quien espera la respuesta;
--       se llama una vez, con «Ir de todos modos» o si el aviso se va solo (nunca con «Buscar otra»)
--   AlfaRuta.SinOtra()   lo que dice «Buscar otra» cuando a tu nivel no hay
---------------------------------------------------------------------------
local MAS = 2                  -- niveles arriba de ti que siguen siendo de tu nivel
local VALE = 12 * 3600         -- s: lo dicho no se repite en este rato
local VALE_GUIA = 14 * 86400   -- (la misma guía a la misma zona)
local PUEBLO = 300             -- yardas: un pueblo tuyo o neutral en tierra del otro bando

local function ahora() return type(time) == "function" and time() or 0 end
local function dichos()
	local p = M.Personaje()
	if type(p.riesgo) ~= "table" then p.riesgo = {} end
	return p.riesgo
end
function Pg.Dicho(clave, rato)
	local t = tonumber(dichos()[clave])
	return t ~= nil and ahora() - t < (rato or (clave:sub(1, 5) == "guia:" and VALE_GUIA or VALE))
end
local function anotar(clave)
	local d, viejas = dichos(), {}
	for k, t in pairs(d) do
		if ahora() - (tonumber(t) or 0) > VALE_GUIA then viejas[#viejas + 1] = k end
	end
	for _, k in ipairs(viejas) do d[k] = nil end
	d[clave] = ahora()
end

local function datosAlfa()
	local d = rawget(_G, "AlfaDatos")
	return type(d) == "table" and d or nil
end

-- ¿Un pueblo tuyo o neutral (su maestro de vuelo) ahí? (Trinquete, en Los Baldíos)
local function enPueblo(d)
	local V = N.Viaje
	if not (type(V) == "table" and type(V.LugaresDeViaje) == "function" and d.x and d.y) then return false end
	local c, wx, wy = mundo({ map = d.mapa or d.map, x = d.x, y = d.y })
	local ok, l = pcall(V.LugaresDeViaje)
	for _, n in ipairs(c and ok and type(l) == "table" and l.vuelos or {}) do
		if n.c == c and n.wx and (n.wx - wx) ^ 2 + (n.wy - wy) ^ 2 <= PUEBLO * PUEBLO then return true end
	end
	return false
end

-- De quién es esa tierra, si es del otro bando ("A" | "H").
local function tierraAjena(mapa, zona)
	local D = datosAlfa()
	local f = D and rawget(D, "TierraAjena")
	if type(f) ~= "function" then return nil end
	local ok, b = pcall(f, mapa)
	if ok and b then return b end
	ok, b = pcall(f, zona)
	return ok and b or nil
end

-- El nivel de una criatura que te queda alta (nil: de tu nivel, o no es de pelear).
local function criaturaAlta(npc, nivel)
	local D = datosAlfa()
	if not (npc and D and type(rawget(D, "Alto")) == "function" and D.Info) then return nil end
	local okI, i = pcall(D.Info, npc)
	if not (okI and type(i) == "table") then return nil end
	local okF, mio = pcall(UnitFactionGroup, "player")
	if okF and i.lado and i.lado == (mio == "Horde" and "H" or "A") then return nil end -- (de los tuyos)
	for _, sirve in pairs(i.es or {}) do if sirve then return nil end end -- (vende, entrena, da misiones...)
	local ok, n, elite = pcall(D.Alto, npc, nivel)
	if ok then return n, elite end
	return nil
end

function Pg.Riesgo(destinos, op)
	op = type(op) == "table" and op or {}
	if type(destinos) ~= "table" then return nil end
	if destinos.mapa or destinos.map then destinos = { destinos } end
	local nivel = num(op.nivel) or nivelJugador()
	if not nivel then return nil end
	local miMapa = mapaJugador()
	local _, _, aqui = Pg.Niveles(miMapa)
	for i, d in ipairs(destinos) do
		local mapa = type(d) == "table" and num(d.mapa or d.map)
		if mapa then
			local lo, hi, zona = Pg.Niveles(mapa)
			zona = zona or mapa
			if mapa ~= miMapa and zona ~= aqui then
				local b = tierraAjena(mapa, zona)
				if b and not enPueblo(d) then
					return { razon = "bando", indice = i, zona = zona,
						texto = format(b == "H" and L["%s es territorio de la Horda."] or L["%s es territorio de la Alianza."], nombreDe(zona)) }
				end
				if lo and lo > nivel + MAS then
					return { razon = "nivel", indice = i, zona = zona,
						texto = format(L["%s es nivel %s y eres %d."], nombreDe(zona), lo == hi and tostring(lo) or (lo .. "–" .. hi), nivel) }
				end
			end
			local n, elite = criaturaAlta(num(d.npc), nivel)
			if n then
				return { razon = "nivel", indice = i, zona = zona,
					texto = format(elite and L["Ahí los enemigos son de élite, nivel %d, y eres %d."] or L["Ahí los enemigos son nivel %d y eres %d."], n, nivel) }
			end
		end
	end
	return nil
end

function Pg.SinOtra()
	local V = N.Viaje
	local t = V and V.DestinoActual and V.DestinoActual()
	if t and V.DestinoPropio and V.DestinoPropio() and not M.Guia.EsMiDestino(t) and V.Soltar then V.Soltar() end
	M.Aviso(L["A tu nivel no hay otra"], L["Compra lo que falta en la subasta o vuelve cuando subas de nivel."],
		{ icono = "ic-info", pedido = true, lya = false, modulo = "ruta" })
end

-- «Buscar otra» de un destino cualquiera: en una guía de subir de nivel (o una ruta
-- tuya), la que te queda; en una de oficio u objeto, la verdad: no hay; en un «Llévame»,
-- la lista de lugares.
local function buscarOtra(t)
	local g = t and M.Guia.EsMiDestino(t) and M.Guia.Actual() or nil
	if not g then
		local V = N.Viaje
		if V and V.Soltar then V.Soltar() end
		if not (M.Viaje and M.Viaje.Abrir and M.Viaje.Abrir()) then Pg.SinOtra() end
		return
	end
	local f = M.Guia.Ficha(g.id)
	local oficio = (type(f) == "table" and f.categoria == "oficio") or (M.Guias and g.id == M.Guias.IdEspecial("objeto"))
	if oficio then Pg.SinOtra() else Pg.Salida() end
end

function Pg.AvisarRiesgo(destinos, op)
	op = type(op) == "table" and op or {}
	if N.Ajuste(M.ID .. ".peligroCamino") == false or enInstancia() or enCombate() then return false end
	local r = type(destinos) == "table" and (destinos.texto and destinos or Pg.Riesgo(destinos, op)) or nil
	if not r then return false end
	local clave = tostring(op.clave or ("zona:" .. tostring(r.zona)))
	if Pg.Dicho(clave) then return false end
	anotar(clave)
	Pg.Contar("antes") -- 1.8.2 (14)
	if r.zona then
		anotar("zona:" .. r.zona)
		dichas[r.zona] = true -- (al llegar ya no lo repite)
	end
	local V = N.Viaje
	local t = V and V.DestinoActual and V.DestinoActual()
	local resuelto = false
	local function seguir()
		if resuelto then return end
		resuelto = true
		if type(op.seguir) == "function" then M.K.Llamar(op.seguir) end
	end
	-- 1.9.1 (2): si el destino es seguro y lo peligroso es el camino, la salida es rodear, no buscar otra cosa.
	local primera = { texto = L["Buscar otra"], alClic = function()
		resuelto = true
		local otra = type(op.otra) == "function" and op.otra or function() buscarOtra(t) end
		N.FueraDeCombate("rutas.peligro.otra", function() M.K.Llamar(otra) end)
	end }
	if r.porCamino and Pg.PuedeRodear(r.zona) then
		primera = { texto = L["Llévame por otro lado"], alClic = function()
			seguir()
			N.Intentar("rutas.peligro", Pg.Rodear, r.zona)
		end }
	end
	M.K.Aviso({ id = "rutas.peligro", modulo = "ruta", titulo = L["Ojo antes de salir"], texto = r.texto, icono = "ic-alerta",
		importante = true, lya = false, queEs = false, agrupar = false, duracion = 30, alCerrar = seguir,
		acciones = {
			primera,
			{ texto = L["Ir de todos modos"], alClic = seguir },
		} })
	return true
end

---------------------------------------------------------------------------
-- 1.8.2 (14): lo que tienes por delante
---------------------------------------------------------------------------
Pg.ADELANTE = 320       -- yd que se miran por delante (a pie, unos 45 s)
Pg.PASO_ADELANTE = 80   -- yd entre punto y punto
Pg.MOVERSE = 4          -- yd en un latido para saber hacia dónde vas (sin flecha)
Pg.CADA = 2             -- s entre una mirada y otra

function Pg.Contar(que)
	local p = M.Personaje()
	if type(p.peligroAvisos) ~= "table" then p.peligroAvisos = { antes = 0, dentro = 0 } end
	p.peligroAvisos[que] = (tonumber(p.peligroAvisos[que]) or 0) + 1
end

local function si(f) return type(f) == "function" and N.SiJuego(f, "player") or false end

local antes -- { c, x, y } de la mirada anterior

-- Los puntos de adelante: el camino de la flecha (lo que falta: desde ti al punto que sigue y de ahí en
-- adelante) o, sin él, la recta hacia donde te moviste en el último latido.
Pg.SALTO = 60          -- yd en un latido: más es un salto (piedra, portal, pantalla de carga), no un rumbo
local function puntosAdelante(c, x, y)
	local out = {}
	local V = N.Viaje
	local g = V and type(V.CaminoFlecha) == "function" and V.CaminoFlecha() or nil
	local pts = type(g) == "table" and g.c == c and g.pts or nil
	if type(pts) == "table" and #pts >= 2 then
		local sig = tonumber(g.sigue) or 1
		local px, py, falta = x, y, Pg.ADELANTE
		local resto = Pg.PASO_ADELANTE
		for k = math.max(1, 2 * sig - 1), #pts - 1, 2 do
			local qx, qy = pts[k], pts[k + 1]
			local dx, dy = qx - px, qy - py
			local d = sqrt(dx * dx + dy * dy)
			local hecho = 0
			while d - hecho >= resto and falta > 0 do
				hecho = hecho + resto
				falta = falta - resto
				out[#out + 1] = { px + dx * hecho / d, py + dy * hecho / d }
				resto = Pg.PASO_ADELANTE
			end
			if falta <= 0 then break end
			resto = resto - (d - hecho)
			px, py = qx, qy
		end
		if #out > 0 or #pts >= 4 then return out, "camino" end
	end
	if not (antes and antes.c == c) then return out, "quieto" end
	local dx, dy = x - antes.x, y - antes.y
	local d = sqrt(dx * dx + dy * dy)
	if d < Pg.MOVERSE then return out, "quieto" end
	if d > Pg.SALTO then return out, "salto" end
	for paso = Pg.PASO_ADELANTE, Pg.ADELANTE, Pg.PASO_ADELANTE do
		out[#out + 1] = { x + dx * paso / d, y + dy * paso / d }
	end
	return out, "rumbo"
end

function Pg.Adelante()
	if N.Ajuste(M.ID .. ".zonaPeligrosa") == false then return nil, "apagado" end
	if enInstancia() then return nil, "instancia" end
	if enCombate() then return nil, "combate" end
	if si(rawget(_G, "UnitOnTaxi")) then antes = nil return nil, "vuelo" end
	if si(rawget(_G, "UnitIsDeadOrGhost")) or si(rawget(_G, "UnitIsGhost")) then antes = nil return nil, "muerto" end
	local Cp = N.Cliente
	local c, x, y
	if Cp and Cp.PosicionJugador then c, x, y = Cp.PosicionJugador() end
	if not (c and x and y) then return nil, "sinPosicion" end
	local pts, como = puntosAdelante(c, x, y)
	antes = { c = c, x = x, y = y }
	if #pts == 0 then return nil, como end
	local nivel = nivelJugador()
	local mapa = mapaJugador()
	if not (nivel and mapa) then return nil, "sinDatos" end
	local _, _, aqui = Pg.Niveles(mapa)
	local cont = Cp.Continente and Cp.Continente(mapa)
	local vistas = {}
	for i, p in ipairs(pts) do
		local z = zonaEn(c, p[1], p[2], cont)
		if z and z ~= mapa and not vistas[z] then
			vistas[z] = true
			local lo, hi, zona = Pg.Niveles(z)
			if lo and zona ~= aqui and lo >= nivel + ARRIBA then
				return { zona = zona, nombre = nombreDe(zona), rango = lo == hi and tostring(lo) or (lo .. "–" .. hi),
					yd = i * Pg.PASO_ADELANTE, como = como }
			end
		end
	end
	return nil, "segura"
end

-- La misión más cercana de tu registro que es de tu nivel y no está en esa zona (ni en otra alta).
local function misionFuera(zona, nivel)
	local Ir = M.IrMision
	if not (Ir and Ir.Cercanas) then return nil end
	local ok, lista = pcall(Ir.Cercanas, { mismoContinente = true, porDistancia = true, tope = 8, sinCargar = true })
	local Cp = N.Cliente
	for _, e in ipairs(ok and type(lista) == "table" and lista or {}) do
		local mapa = type(e.p) == "table" and num(e.p.map)
		local lo, _, z = Pg.Niveles(mapa)
		local nq = Cp and Cp.NivelMision and Cp.NivelMision(e.qid)
		if mapa and (z or mapa) ~= zona and not (lo and lo >= nivel + ARRIBA) and not (nq and nq > nivel + MAS) then
			local titulo = Cp and Cp.TituloMision and Cp.TituloMision(e.qid)
			return e.qid, type(titulo) == "string" and titulo ~= "" and titulo or nil
		end
	end
	return nil
end

-- 1.9.1 (2): «Llévame por otro lado». Los bloques de la zona (muestreando su rectángulo en el mapa del continente, por
-- pedazos) van al buscador como algo que rodear. Se olvida al llegar, con otro destino o al subir de nivel.
Pg.LADO_BLOQUE = 100 -- yd entre muestras (un bloque mide 133)
local rodeo -- { c, zona, clave }
local function celdasDe(zona, c, cont, listo)
	local Cp, V, CM = N.Cliente, N.Viaje, C_Map
	if not (Cp and Cp.MapaAMundo and V and V.BloqueDe and CM) then return false end
	local x0, x1, y0, y1
	for _, q in ipairs({ { 0, 0 }, { 100, 0 }, { 0, 100 }, { 100, 100 } }) do
		local ok, qc, wx, wy = pcall(Cp.MapaAMundo, zona, q[1], q[2])
		if not (ok and qc == c and wx and wy) then return false end
		x0, x1 = math.min(x0 or wx, wx), math.max(x1 or wx, wx)
		y0, y1 = math.min(y0 or wy, wy), math.max(y1 or wy, wy)
	end
	local bloques, x = {}, x0
	N.PorPedazos(function()
		local y = y0
		while y <= y1 do
			local z = zonaEn(c, x, y, cont)
			if z then
				local _, _, zz = Pg.Niveles(z)
				if z == zona or zz == zona then bloques[V.BloqueDe(x, y)] = true end
			end
			y = y + Pg.LADO_BLOQUE
		end
		x = x + Pg.LADO_BLOQUE
		if x <= x1 then return true end
		listo(bloques)
	end)
	return true
end
function Pg.OlvidarRodeo()
	if not rodeo then return end
	local c = rodeo.c
	rodeo = nil
	N.Viaje.RodearZona(c, nil)
end
function Pg.Rodear(zona)
	local V, Cp = N.Viaje, N.Cliente
	local t = V and V.DestinoActual and V.DestinoActual()
	local mapa = mapaJugador()
	local cont = mapa and Cp and Cp.Continente and Cp.Continente(mapa)
	local c = Cp and Cp.PosicionJugador and Cp.PosicionJugador()
	if not (type(t) == "table" and cont and c and V.RodearZona) then return false end
	local clave = claveCamino(t)
	return celdasDe(zona, c, cont, function(b)
		local a = V.DestinoActual and V.DestinoActual()
		if type(a) ~= "table" or claveCamino(a) ~= clave then return end
		rodeo = { c = c, zona = zona, clave = clave }
		V.RodearZona(c, b)
	end)
end
function Pg.Rodeando() return rodeo and rodeo.zona or nil end
if N.Escuchar then
	N.Escuchar("ALFA_VIAJE_RUTA", function()
		if not rodeo then return end
		local a = N.Viaje.DestinoActual and N.Viaje.DestinoActual()
		if type(a) ~= "table" or claveCamino(a) ~= rodeo.clave then Pg.OlvidarRodeo() end
	end)
end
N.Evento("PLAYER_LEVEL_UP", function() Pg.OlvidarRodeo() end)
-- (se puede si la flecha va a otro lado: con el destino adentro no hay rodeo)
function Pg.PuedeRodear(zona)
	local V = N.Viaje
	local t = V and V.DestinoActual and V.DestinoActual()
	if type(t) ~= "table" or rodeo or not V.RodearZona then return false end
	local _, _, zd = Pg.Niveles(t.map)
	return zd ~= zona
end

local function avisarAdelante(r)
	local nivel = nivelJugador() or 0
	dichas[r.zona] = true -- (al entrar ya no lo repite)
	anotar("zona:" .. r.zona)
	Pg.Contar("antes")
	-- (y el anuncio de la zona, al entrar, sale con su nombre, no otra vez en rojo: Alfa_Nucleo/Zonas.lua)
	local Zs = N.Zonas
	if Zs and Zs.SucesoAdelante and N.Suceso then N.Suceso(Zs.SucesoAdelante(r.nombre), 600) end
	local texto = format(L["%s es nivel %s y eres %d."], r.nombre, r.rango, nivel)
	local acciones = {}
	local qid, titulo = misionFuera(r.zona, nivel)
	if r.como == "camino" and Pg.PuedeRodear(r.zona) then
		acciones[1] = { texto = L["Llévame por otro lado"], alClic = function() N.Intentar("rutas.peligro", Pg.Rodear, r.zona) end }
	elseif qid then
		if titulo then texto = texto .. " " .. format(L["De tu nivel tienes «%s» cerca."], titulo) end
		acciones[1] = { texto = L["Una misión de tu nivel"], alClic = function()
			N.FueraDeCombate("rutas.peligro.mision", function() N.Intentar("rutas.peligro", M.IrMision.Ir, qid) end)
		end }
	elseif M.Siguiente and M.Siguiente.Buscar then
		acciones[1] = { texto = L["Llévame a una zona de tu nivel"], alClic = function()
			N.FueraDeCombate("rutas.peligro.otra", function() N.Intentar("rutas.peligro", Pg.Salida) end)
		end }
	end
	acciones[#acciones + 1] = { texto = L["Ir de todos modos"], alClic = function() end }
	M.K.Aviso({ id = "rutas.peligroAdelante", modulo = "ruta", titulo = L["Zona peligrosa adelante"], texto = texto,
		icono = "ic-alerta", tono = "aviso", importante = true, lya = false, queEs = false, agrupar = false,
		duracion = 20, sirve = 90, acciones = acciones })
	return true
end

function Pg.MirarAdelante()
	local r = Pg.Adelante()
	if not r or dichas[r.zona] then return false end
	-- (si «Ojo antes de salir» lo dijo hace poco, ya está avisado)
	if Pg.Dicho("zona:" .. r.zona, 600) then dichas[r.zona] = true return false end
	return avisarAdelante(r)
end

N.Cada("rutas.peligro.adelante", Pg.CADA, function() N.Intentar("rutas.peligro", Pg.MirarAdelante) end)

-- A dónde va la flecha ahora (la guía que abriste, «Llévame», un plan...): una vez por ruta.
function Pg.RevisarCamino()
	Pg.porMirar = nil
	if enCombate() then return false, "combate" end
	if N.Entrando and N.Entrando() then Pg.Luego(20) return false, "entrando" end
	local V = N.Viaje
	local t = V and V.DestinoActual and V.DestinoActual()
	if type(t) ~= "table" then return false, "nada" end
	if V.Retenido and V.Retenido() then return false, "retenido" end -- (el camino a tu cuerpo)
	local vj = V.ViajeActual and V.ViajeActual()
	if type(vj) == "table" and vj.ends == "follow" then return false, "siguiendo" end
	local r = Pg.Riesgo({ { mapa = t.map, x = t.x, y = t.y, npc = t.npc } })
	if not r then
		local c = Pg.Camino()
		if c and not dichas[c.zona] then
			r = { razon = "nivel", zona = c.zona, porCamino = true, texto = format(L["El camino pasa por %s, nivel %s, y eres %d."], c.nombre, c.rango, nivelJugador() or 0) }
		end
	end
	if not r then return false, "nada" end
	local g = M.Guia.EsMiDestino(t) and M.Guia.Actual() or nil
	local clave = g and ("guia:" .. g.id .. ":" .. r.zona) or ("zona:" .. r.zona)
	if g and Pg.Dicho("zona:" .. r.zona, 600) then
		anotar(clave) -- (lo acaba de decir «Guíame»)
		return false, "dicho"
	end
	if Pg.AvisarRiesgo(r, { clave = clave }) then return true end
	return false, "dicho"
end

-- (la ruta se rehace seguido: se mira un momento después de la última vez)
function Pg.Luego(seg)
	if not (N.Viaje and N.Viaje.DestinoActual and N.Viaje.DestinoActual()) then return end
	Pg.porMirar = seg == nil or nil
	N.Una("rutas.peligro.camino", seg or 1.5, function() N.Intentar("rutas.peligro", Pg.RevisarCamino) end)
end

function Pg.OlvidarAdelante() antes = nil end

function Pg.ReiniciarCamino()
	camino, calladas = { clave = nil }, {}
	Pg.porMirar = nil
	M.Personaje().riesgo = nil
end

-- 1.5.9: la ruta de Alfa ya lista (antes ROUTE_CHANGED, que ya nadie manda), un destino nuevo
-- o el final de una pelea.
if N.Escuchar then
	N.Escuchar("ALFA_VIAJE_RUTA", function() Pg.Luego() end)
	N.Escuchar("WAYPOINT_CHANGED", function() Pg.Luego() end)
end
N.Evento("PLAYER_REGEN_ENABLED", function() Pg.Luego(3) end)

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.Riesgo, AlfaRuta.AvisarRiesgo, AlfaRuta.SinOtra = Pg.Riesgo, Pg.AvisarRiesgo, Pg.SinOtra

N.Evento("ZONE_CHANGED_NEW_AREA", function() pronto(2) end)
N.Evento("ZONE_CHANGED", function() pronto(2) end)
N.Evento("PLAYER_ENTERING_WORLD", function() pronto(4) end)
N.Evento("PLAYER_REGEN_ENABLED", function() if esperando then pronto(2) end end)
