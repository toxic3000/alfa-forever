-- Alfa - Pesca: los eventos y los peces de horario (toxic3000 / La Jauría). GPL-3.0.
-- 1.4.3 (plan 59): «aviso de horario y lugar de los peces de evento o temporada».
--
-- Solo con datos que ya tiene Alfa o que salen del juego:
--   * Tm.EVENTOS: los eventos de pesca con su hora y su lugar. Hoy Alfa trae
--     uno, el concurso de Tuercespina (M.CONCURSO, M.Concurso, M.CONCURSO_PNJ);
--     la lista acepta más con la misma forma { id, cuando = fn() -> enCurso,
--     inicio, fin, titulo, texto, guiar = fn }.
--   * Los peces de horario los aprende Alfa de lo que TÚ pescas (el registro,
--     Registro.lua): un pez que sacaste al menos MIN veces, siempre dentro de
--     unas horas del día (12 o menos), mientras a otras horas sí pescabas
--     otras cosas, «pica de tal a tal hora» y dónde lo sacaste. Sin capturas
--     tuyas no se dice nada (no se inventa).
-- Avisos (ajuste pesca.avisoEventos): 15 minutos antes del concurso y al
-- empezar; al llegar a una zona donde pica un pez a su hora y es su hora
-- (una vez al día por pez). Nunca en combate ni con la pesca dormida.
--
--   Tm.Horario(id) -> { desde, hasta, n, zonas = { nombre, ... } } | nil
--   Tm.Horarios() -> { { id, nombre, desde, hasta, n, zonas }, ... }
--   Tm.Tarjeta() -> datos de K.Tarjeta para la Guía | nil
--   Tm.Revisar(ahora)  (el reloj de cada minuto)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local Tm = {}
M.Temporada = Tm

local type, ipairs, pairs, tonumber, format, floor, min = type, ipairs, pairs, tonumber, string.format, math.floor, math.min

Tm.MIN = 6           -- capturas de ese pez para hablar de su horario
Tm.FUERA = 10        -- capturas de otros peces fuera de esas horas (sí pescabas entonces)
Tm.VENTANA = 12      -- horas como mucho
Tm.ANTES = 15 * 60   -- el aviso del concurso, tantos segundos antes
Tm.RECIEN = 10 * 60  -- «¡Empezó!» solo si empezó hace menos que esto (entrar a media hora no es noticia)

local function datos() return N.DatosPersonaje(M.ID) end

local function hora(t)
	local d = date and date("*t", tonumber(t) or 0)
	return d and d.hour or nil
end

---------------------------------------------------------------------------
-- Los eventos (con los datos que Alfa ya trae)
---------------------------------------------------------------------------
Tm.EVENTOS = {
	{ id = "concurso", mapa = function() return M.CONCURSO and M.CONCURSO.mapa end,
		cuando = function() if M.Concurso then return M.Concurso() end end,
		titulo = function(min) return format(L["El concurso de pesca empieza en %d min"], min) end,
		empezo = function() return L["¡Empezó el concurso de pesca!"] end,
		texto = function() return L["En Tuercespina, dos horas: el primero en llevar 40 pescados sabrosos gana."] end,
		guiar = function() if M.V and M.V.Guiar and M.CONCURSO_PNJ then M.V.Guiar("npc", M.CONCURSO_PNJ[1]) end end },
}

---------------------------------------------------------------------------
-- Los peces de horario (de tus capturas)
---------------------------------------------------------------------------

-- La ventana circular más corta de horas que cubre todas las de `h` (0-23). -> desde, largo
local function ventana(h)
	local mejor, desde
	for a = 0, 23 do
		if (h[a] or 0) > 0 then
			-- desde a, ¿cuántas horas hasta cubrir todas?
			local largo = 0
			for l = 1, 24 do
				local fin = (a + l - 1) % 24
				if (h[fin] or 0) > 0 then largo = l end
			end
			if not mejor or largo < mejor then mejor, desde = largo, a end
		end
	end
	return desde, mejor
end
Tm.Ventana = ventana

local cache, cacheN
local function calcular()
	local reg = M.Registro and M.Registro() or {}
	if cache and cacheN == #reg then return cache end
	local porPez, total = {}, {}
	for _, r in ipairs(reg) do
		local h = hora(r.t)
		if h and r.id then
			local p = porPez[r.id]
			if not p then
				p = { h = {}, n = 0, zonas = {} }
				porPez[r.id] = p
			end
			p.h[h] = (p.h[h] or 0) + (tonumber(r.n) or 1)
			p.n = p.n + (tonumber(r.n) or 1)
			if r.z then p.zonas[r.z] = true end
			total[h] = (total[h] or 0) + (tonumber(r.n) or 1)
		end
	end
	local out = {}
	for id, p in pairs(porPez) do
		if p.n >= Tm.MIN then
			local desde, largo = ventana(p.h)
			if desde and largo <= Tm.VENTANA then
				local fuera = 0
				for hh = 0, 23 do
					local dentro = ((hh - desde) % 24) < largo
					if not dentro then fuera = fuera + (total[hh] or 0) end
				end
				if fuera >= Tm.FUERA then
					local zonas = {}
					for z in pairs(p.zonas) do
						local nombre = M.NombreLugar and M.NombreLugar(z)
						if nombre then zonas[#zonas + 1] = nombre end
					end
					table.sort(zonas)
					out[id] = { id = id, desde = desde, hasta = (desde + largo) % 24, largo = largo, n = p.n, zonas = zonas }
				end
			end
		end
	end
	cache, cacheN = out, #reg
	return out
end
function Tm.Olvidar() cache = nil end

function Tm.Horario(id) return calcular()[tonumber(id) or id] end

local function nombrePez(id)
	local e = datos().diario
	e = type(e) == "table" and e[id] or nil
	if type(e) == "table" and type(e.nombre) == "string" then return e.nombre end
	if M.V and M.V.NombreObjeto then return M.V.NombreObjeto(id) end
	return tostring(id)
end

function Tm.Horarios()
	local out = {}
	for id, x in pairs(calcular()) do
		out[#out + 1] = { id = id, nombre = nombrePez(id), desde = x.desde, hasta = x.hasta, largo = x.largo, n = x.n, zonas = x.zonas }
	end
	table.sort(out, function(a, b) if a.n ~= b.n then return a.n > b.n end return tostring(a.id) < tostring(b.id) end)
	return out
end

local function enVentana(x, h) return ((h - x.desde) % 24) < x.largo end
Tm.EnVentana = enVentana

local function textoHoras(x) return format(L["de %d:00 a %d:00"], x.desde, x.hasta) end

-- La tarjeta de la Guía: los peces de horario que has visto (o nada).
function Tm.Tarjeta()
	local lista = Tm.Horarios()
	if #lista == 0 then return nil end
	local lineas = {}
	for i = 1, min(3, #lista) do
		local x = lista[i]
		lineas[#lineas + 1] = format(L["%s: %s (tu hora)%s"], x.nombre, textoHoras(x), x.zonas[1] and (", " .. table.concat(x.zonas, ", ", 1, min(2, #x.zonas))) or "")
	end
	return { icono = "ic-reloj", tono = "acento", sobre = L["Peces de horario"], titulo = L["Lo que has visto picar solo a ciertas horas"],
		texto = table.concat(lineas, "\n") .. "\n" .. L["Sale de tus propias capturas: entre más pescas, mejor lo sé."] }
end

---------------------------------------------------------------------------
-- Los avisos
---------------------------------------------------------------------------

local function puedeAvisar()
	if M.Opt and M.Opt("avisoEventos") == false then return false end
	if M.Dormido and M.Dormido() then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	return K and K.Aviso ~= nil
end

local function dicho(clave)
	local d = datos()
	d.temporada = type(d.temporada) == "table" and d.temporada or {}
	return d.temporada, d.temporada[clave]
end

function Tm.Revisar(ahora)
	if not puedeAvisar() then return end
	ahora = ahora or time()
	local t = dicho("x")
	-- Los eventos.
	for _, ev in ipairs(Tm.EVENTOS) do
		local enCurso, inicio = ev.cuando()
		if inicio then
			local clave = ev.id .. ":" .. tostring(inicio)
			local falta = inicio - ahora
			if not enCurso and falta > 0 and falta <= Tm.ANTES and not t[clave .. ":antes"] then
				t[clave .. ":antes"] = ahora
				K.Aviso({ id = "pesca." .. ev.id, titulo = ev.titulo(math.max(1, floor(falta / 60 + 0.5))), texto = ev.texto(), icono = "ic-pesca", tono = "acento",
					duracion = 12, accion = ev.guiar and { texto = L["Guíame"], alClic = ev.guiar } or nil })
			elseif enCurso and not t[clave .. ":empezo"] then
				t[clave .. ":empezo"] = ahora
				t[clave .. ":antes"] = t[clave .. ":antes"] or ahora
				-- 1.5.0: si entras (o despiertas la pesca) con el concurso ya andando, no es
				-- que «empezó»: se anota sin avisar (el próximo sí se avisa antes y al empezar).
				if ahora - inicio <= Tm.RECIEN then
					K.Aviso({ id = "pesca." .. ev.id, titulo = ev.empezo(), texto = ev.texto(), icono = "ic-pesca", tono = "exito",
						duracion = 12, accion = ev.guiar and { texto = L["Guíame"], alClic = ev.guiar } or nil })
				end
			end
		end
	end
	-- Los peces de horario, en la zona donde los sacaste y a su hora.
	local zona = M.Lugar and (M.Lugar())
	local h = hora(ahora)
	local hoy = date and date("%Y-%m-%d", ahora) or ""
	for _, x in ipairs(Tm.Horarios()) do
		local clave = "pez:" .. tostring(x.id) .. ":" .. hoy
		local aqui = false
		for _, z in ipairs(x.zonas) do if z == zona then aqui = true end end
		if aqui and h and enVentana(x, h) and not t[clave] then
			t[clave] = ahora
			-- 1.9.1 (36): sin nada que tocar y casi nunca vas a pescar en ese momento: a la campanita, sin aviso
			N.AvisoReciente({ id = "pesca.horario", titulo = format(L["Es la hora de %s"], x.nombre), icono = "ic-pesca", tono = "acento", duracion = 10,
				texto = format(L["Aquí lo has sacado %s (tu hora). Según tus capturas, a otras horas no pica."], textoHoras(x)) }, "callado")
		end
	end
	-- Lo viejo se olvida (más de 8 días).
	for k, v in pairs(t) do if type(v) == "number" and ahora - v > 8 * 86400 then t[k] = nil end end
end

-- Cada minuto (el reloj de Alfa) y al cambiar de zona; la pesca dormida no hace nada.
if N.Cada then N.Cada("pesca.temporada", 60, function() Tm.Revisar() end) end
N.Evento("ZONE_CHANGED_NEW_AREA", function() if not (M.Dormido and M.Dormido()) then N.Despues(2, function() Tm.Revisar() end) end end)
M.Escuchar(function(m) if m.registro or m.todo then Tm.Olvidar() end end)

AlfaPesca = type(rawget(_G, "AlfaPesca")) == "table" and rawget(_G, "AlfaPesca") or {}
AlfaPesca.Horarios = function() return Tm.Horarios() end
