-- Alfa - Núcleo: qué botones usas en Oficios y oro (1.7.0, E5; toxic3000 / La Jauría). GPL-3.0.
--
-- Como Planes en la 1.6.1 (Alfa_Rutas/UsoPlanes.lua): para saber qué se usa y
-- qué sobra sin adivinar. Aquí sin lista a mano: cada botón del Kit (K.Boton,
-- K.BotonIcono y las tarjetas K.Tarjeta que se pueden clicar) dice su clic a
-- N.Uso.Clic, que sube hasta su página; al verse una página vigilada se anotan
-- sus botones (con 0 si nunca se tocan). Las filas de las listas (elegir un
-- objeto) no son botones: no se cuentan. Solo en tu PC, en
--   N.Datos("nucleo").uso = { desde = time, v = versión,
--       p = { [página] = { n = visitas, t, b = { [clave] = { n, t } } } } }
-- y lo dice `/alfa rendimiento`. Nada sale de tu PC.
--
-- La clave de un botón: b.alfaUso (o el `uso` de los datos de una tarjeta) si
-- la tiene; si no, su texto (de una tarjeta, su título; sin colores ni
-- números: «Armar la ruta con 5» y «… con 7» son el mismo botón) o su ícono.
-- Hasta Us.TOPE claves por página (lo demás, «otros»).
--
--   N.Uso.Clic(boton) ; N.Uso.Vigilar(vista, pagina) ; N.Uso.Datos() ;
--   N.Uso.Pagina(p) -> { n, b } ; N.Uso.Lineas() ; N.Uso.Olvidar()

local N = AlfaNucleo
local type, pairs, ipairs, format, sort, concat, tostring = type, pairs, ipairs, string.format, table.sort, table.concat, tostring

local Us = {}
N.Uso = Us

Us.PAGINAS = { oficios = true, recoleccion = true, pesca = true, comercio = true }
Us.ORDEN = { "oficios", "recoleccion", "pesca", "comercio" }
Us.TOPE = 60
local OTROS = "otros"

local function ahora() return time and time() or 0 end
local function version()
	local v = rawget(_G, "C_AddOns") and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("Alfa", "Version")
	return type(v) == "string" and v or nil
end

function Us.Datos()
	local d = N.Datos("nucleo")
	local u = d.uso
	if type(u) ~= "table" or type(u.p) ~= "table" then
		u = { desde = ahora(), v = version(), p = {} }
		d.uso = u
	end
	return u
end

function Us.Pagina(p)
	local u = Us.Datos()
	local x = u.p[p]
	if type(x) ~= "table" or type(x.b) ~= "table" then
		x = { n = 0, b = {} }
		u.p[p] = x
	end
	return x
end

function Us.Olvidar() N.Datos("nucleo").uso = nil end

-- La clave de un botón (nil: no se puede decir cuál es).
function Us.Clave(b)
	if type(b) ~= "table" then return nil end
	if type(b.alfaUso) == "string" and b.alfaUso ~= "" then return b.alfaUso end
	local tarjeta = rawget(b, "alfaTarjeta")
	local d = tarjeta and b.alfaDatos
	if type(d) == "table" and type(d.uso) == "string" and d.uso ~= "" then return d.uso end
	local fs = tarjeta and b.Titulo or b.Texto
	local s = fs and fs.GetText and fs:GetText()
	if type(s) == "string" and not (issecretvalue and issecretvalue(s)) and s ~= "" then
		s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
		-- Rangos a mano: «%d» y «%s» pueden tomar un byte de una letra rusa, coreana o
		-- china; y el corte, siempre antes de una letra entera (nunca a la mitad).
		s = s:gsub("[0-9][0-9%.,]*", "#"):gsub("[ \t\r\n]+", " "):gsub("^ ", ""):gsub(" $", "")
		local fin = 48
		while #s > fin and fin > 0 do
			local sig = s:byte(fin + 1)
			if sig < 128 or sig > 191 then break end
			fin = fin - 1
		end
		if s ~= "" then return s:sub(1, fin) end
	end
	if type(b.alfaIcono) == "string" then return "[" .. b.alfaIcono .. "]" end
	return nil
end

-- ¿Lo cuenta N.Uso? Los botones del Kit y las tarjetas que hacen algo al clic.
function Us.EsBoton(f)
	if type(f) ~= "table" then return false end
	if rawget(f, "alfaBoton") then return true end
	if rawget(f, "alfaTarjeta") then
		local d = f.alfaDatos
		return type(d) == "table" and d.alClic ~= nil
	end
	return false
end

-- La página vigilada en la que está un marco (sube por sus padres). -> clave | nil
local function paginaDe(f)
	for _ = 1, 40 do
		if type(f) ~= "table" then return nil end
		local p = rawget(f, "alfaPagina")
		if p then return Us.PAGINAS[p] and p or nil end
		f = f.GetParent and f:GetParent() or nil
	end
	return nil
end

local function entrada(x, clave, crear)
	local e = x.b[clave]
	if type(e) == "table" then return e end
	if not crear then return nil end
	local k = 0
	for _ in pairs(x.b) do k = k + 1 end
	if k >= Us.TOPE then
		clave = OTROS
		e = x.b[clave]
		if type(e) == "table" then return e end
	end
	e = { n = 0 }
	x.b[clave] = e
	return e
end

-- Un clic en un botón del Kit.
function Us.Clic(b)
	local p = paginaDe(b)
	if not p then return end
	local clave = Us.Clave(b)
	if not clave then return end
	local e = entrada(Us.Pagina(p), clave, true)
	e.n, e.t = (e.n or 0) + 1, ahora()
end

-- Anota los botones que se ven en la página (con 0 si son nuevos).
local function anotarVistos(vista, p)
	local x = Us.Pagina(p)
	local function recorrer(f, nivel)
		if nivel > 12 then return end
		local hijos = { f:GetChildren() }
		for _, h in ipairs(hijos) do
			if type(h) == "table" and h.IsShown and h:IsShown() then
				if Us.EsBoton(h) then
					local clave = Us.Clave(h)
					if clave then entrada(x, clave, true) end
				end
				recorrer(h, nivel + 1)
			end
		end
	end
	recorrer(vista, 1)
end

-- La página se marca (N.Modulo lo hace con cada página propia) y, si es de
-- las vigiladas, cada vez que se ve suma una visita y anota sus botones.
function Us.Vigilar(vista, p)
	if type(vista) ~= "table" or type(p) ~= "string" then return end
	vista.alfaPagina = p
	if not Us.PAGINAS[p] or rawget(vista, "alfaUsoVigila") then return end
	vista.alfaUsoVigila = true
	local function alVer()
		local x = Us.Pagina(p)
		x.n, x.t = (x.n or 0) + 1, ahora()
		-- (las filas se llenan al refrescar: se miran un momento después)
		if N.Una then
			N.Una("uso.vistos." .. p, 0.5, function() if vista:IsVisible() then anotarVistos(vista, p) end end)
		else
			anotarVistos(vista, p)
		end
	end
	vista:HookScript("OnShow", alVer)
	if vista:IsVisible() then alVer() end
end

-- «recoleccion, desde el 10/12: 12 visitas; 4 de 9 botones usados (Llévame 6 · …); sin usar: …»
function Us.Lineas()
	local u = Us.Datos()
	local L = N.Kit and N.Kit.L or {}
	local fecha = (date and type(u.desde) == "number" and u.desde > 0) and date("%d/%m", u.desde) or "?"
	local out = {}
	for _, p in ipairs(Us.ORDEN) do
		local x = u.p[p]
		if type(x) == "table" and type(x.b) == "table" then
			local usados, sin = {}, {}
			for k, e in pairs(x.b) do
				if type(e) == "table" and (e.n or 0) > 0 then usados[#usados + 1] = { k, e.n } else sin[#sin + 1] = k end
			end
			sort(usados, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return tostring(a[1]) < tostring(b[1]) end)
			sort(sin, function(a, b) return tostring(a) < tostring(b) end)
			local partes = {}
			for i, e in ipairs(usados) do partes[i] = format("%s %d", e[1], e[2]) end
			local s = format(L["%s, desde el %s: %d visitas; %d de %d botones usados"], p, fecha, x.n or 0, #usados, #usados + #sin)
			if #partes > 0 then s = s .. " (" .. concat(partes, " · ") .. ")" end
			if #sin > 0 then s = s .. "; " .. format(L["sin usar: %s"], concat(sin, ", ")) end
			out[#out + 1] = s
		end
	end
	return out
end

if N.Medidas and N.Medidas.AgregarLineas then
	N.Medidas.AgregarLineas(function() return Us.Lineas() end)
end
