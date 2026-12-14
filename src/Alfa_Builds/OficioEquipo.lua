-- Alfa - Builds: lo que tu oficio te puede hacer (1.7.7, punto 38). toxic3000 / La Jauría. GPL-3.0.
--
-- Una línea en «Equipo y estadísticas»: «Con tu Herrería puedes hacerte: X (+12 %).» De las recetas que ya sabes
-- o que tu instructor te enseña con la habilidad que tienes (la misma regla que «tu pieza más floja», Floja.lua),
-- la pieza que más gana sobre lo que llevas, con los pesos de tu plan (el buscador de «Equipo», E.Buscar, solo
-- con esas piezas). Solo oficios que hacen equipo: Herrería, Peletería, Sastrería e Ingeniería.
--
-- Se arma en pedazos, fuera de combate, solo con la vista abierta; lo hallado se guarda con la firma de tu nivel,
-- tus oficios y lo que llevas, y no se vuelve a buscar hasta que algo de eso cambie (o al día).
--
--   Ox.Linea(alCambiar) -> texto | nil      (nil: aún no se sabe —alCambiar() cuando se sepa— o no hay nada que ganar)
--   Ox.Actual() -> { id, linea, mejora } | false | nil ; Ox.Buscar(alListo) ; Ox.Olvidar()

local ADDON, M = ...
local N, L = M.N, M.L

local type, ipairs, pairs, tonumber, tostring, pcall, rawget = type, ipairs, pairs, tonumber, tostring, pcall, rawget
local floor, max, format = math.floor, math.max, string.format

local Ox = {}
M.OficioEquipo = Ox

Ox.LINEAS = { 164, 165, 197, 202 } -- Herrería, Peletería, Sastrería, Ingeniería
Ox.MINIMO = 5        -- % que gana al menos
Ox.VIGENTE = 86400   -- s que vale lo hallado con la misma firma
Ox.POR_CUADRO = 40   -- recetas que se miran por cuadro

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function llamar(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
	return nil
end
local function datosAlfa()
	local AD = rawget(_G, "AlfaDatos")
	return type(AD) == "table" and type(AD.RecetasDe) == "function" and type(AD.Receta) == "function" and AD or nil
end
local function rango(linea) return N.Cliente.RangoOficio and N.LeerNumero((llamar(N.Cliente.RangoOficio, linea))) or nil end

-- Tus oficios que hacen equipo -> { linea... }
local function misLineas()
	local out = {}
	for _, l in ipairs(Ox.LINEAS) do
		local r = rango(l)
		if r and r > 0 then out[#out + 1] = l end
	end
	return out
end

-- La firma: nivel, rango de cada oficio de equipo y lo que llevas.
local function firma()
	local f = { tostring(M.Equipo and M.Equipo.MiNivel and M.Equipo.MiNivel() or 0) }
	for _, l in ipairs(Ox.LINEAS) do f[#f + 1] = tostring(rango(l) or 0) end
	local g = rawget(_G, "GetInventoryItemID")
	for r = 1, 18 do f[#f + 1] = tostring(type(g) == "function" and N.LeerNumero((llamar(g, "player", r))) or 0) end
	return table.concat(f, ",")
end
Ox.Firma = firma

local function guardado()
	local d = N.DatosPersonaje(M.ID)
	d.oficioEquipo = type(d.oficioEquipo) == "table" and d.oficioEquipo or {}
	return d.oficioEquipo
end

function Ox.Actual()
	local g = guardado()
	if g.firma ~= firma() then return nil end
	if (time and time() or 0) - (tonumber(g.fecha) or 0) > Ox.VIGENTE then return nil end
	return g.r or false
end

function Ox.Olvidar()
	local g = guardado()
	g.firma, g.fecha, g.r = nil, nil, nil
end

-- ¿La sabes o te la enseña tu instructor con la habilidad que ya tienes? (un plano que falta, no)
local function tuya(rc, h)
	local r = rc and rc.oficio and rango(rc.oficio)
	return r and not rc.pide and (llamar(N.Cliente.ConoceHechizo, h) or rc.alAprender
		or (rc.instructor and r >= max(rc.aprende or 999, rc.rango or 0))) and true or false
end

local buscando = false
function Ox.Buscando() return buscando end

-- alListo(r | false | nil)
function Ox.Buscar(alListo)
	if buscando then return false end
	local AD, E, Eq = datosAlfa(), M.Equipo, N.Equipo
	if not (AD and E and E.Buscar and Eq) or enCombate() then return false end
	local lineas = misLineas()
	if #lineas == 0 then
		local g = guardado()
		g.firma, g.fecha, g.r = firma(), time and time() or 0, false
		if alListo then alListo(false) end
		return true
	end
	buscando = true
	local f0 = firma()
	local function fin(r)
		buscando = false
		if r ~= nil then
			local g = guardado()
			g.firma, g.fecha, g.r = f0, time and time() or 0, r
		end
		if alListo then alListo(r) end
	end
	local hechos, lista, i, li = {}, nil, 0, 0
	local function piezas()
		local ok, razon = E.Buscar({ id = "oficio" }, function(res)
			if not res then return fin(nil) end
			local mejor
			for _, gr in ipairs(res.grupos or {}) do
				for _, it in ipairs(gr.items or {}) do
					local m = it.vacio and 100 or it.mejora
					if m and m >= Ox.MINIMO and (not mejor or m > mejor.mejora) then
						mejor = { id = it.id, linea = hechos[it.id], mejora = floor(m + 0.5), req = it.req }
					end
				end
			end
			fin(mejor or false)
		end, nil, { pesos = Eq.Pesos(), porGrupo = 3, vale = function(id) return hechos[id] ~= nil end })
		if ok then return end
		buscando = false
		if razon == "ocupado" then N.Una("builds.oficioEquipo.otra", 2, function() Ox.Buscar(alListo) end, { fueraDeCombate = true }) else fin(nil) end
	end
	-- Las recetas, unas cuantas por cuadro; después, el buscador con solo esas piezas.
	N.PorPedazos(function()
		if enCombate() then buscando = false return nil end
		if not lista then
			if not (AD.Cargar(true) and AD.CargarObjetos and AD.CargarObjetos()) then fin(nil) return nil end
			li, lista, i = 1, AD.RecetasDe(lineas[1]) or {}, 0
			return true
		end
		local hasta = i + Ox.POR_CUADRO
		while i < #lista and i < hasta do
			i = i + 1
			local h = lista[i]
			local rc = AD.Receta(h)
			if rc and rc.objeto and tuya(rc, h) then hechos[rc.objeto] = hechos[rc.objeto] or rc.oficio end
		end
		if i < #lista then return true end
		li = li + 1
		if lineas[li] then
			lista, i = AD.RecetasDe(lineas[li]) or {}, 0
			return true
		end
		if not next(hechos) then fin(false) return nil end
		piezas()
		return nil
	end)
	return true
end

function Ox.Linea(alCambiar)
	local r = Ox.Actual()
	if r == nil then
		if not buscando and not enCombate() then
			Ox.Buscar(function(x) if x ~= nil and alCambiar then alCambiar() end end)
		end
		return nil
	end
	if not r then return nil end
	local nombre = M.Equipo.Nombre and M.Equipo.Nombre(r.id) or tostring(r.id)
	local oficio = N.Cliente.NombreOficio and llamar(N.Cliente.NombreOficio, r.linea) or nil
	return format(L["Con tu %s puedes hacerte: %s (+%d %%)."], oficio or L["oficio"], nombre, r.mejora)
end

AlfaBuilds = AlfaBuilds or {}
AlfaBuilds.OficioEquipo = Ox.Linea
