-- Alfa - Rutas: cuántas veces usas cada botón de Planes (1.6.1, toxic3000 / La Jauría). GPL-3.0.
--
-- Para saber qué se usa y qué sobra en Planes (docs/PLAN-1.6.1.md, rama 3) sin adivinar. «Lo más usado»
-- (Alfa_Bienvenida/Usados.lua) es de ajustes: esto va aparte, por cuenta, en
--   N.Datos("rutas").usoPlanes = { desde = time, v = versión, b = { [clave] = { n, t } } }
-- Solo las claves de Up.BOTONES (no crece). Nada sale de tu PC: lo dice `/alfa rendimiento`.
--
--   Up.Anotar(clave) ; Up.Con(clave, fn) -> fn que anota antes ; Up.Datos() ; Up.Linea() ; Up.Olvidar()

local ADDON, M = ...
local N = M.N

local type, pairs, ipairs, format, sort, concat = type, pairs, ipairs, string.format, table.sort, table.concat

local Up = {}
M.UsoPlanes = Up

-- (en el orden de la página, de arriba abajo)
Up.BOTONES = {
	"pagina",
	"armar", "idea", "blanco",
	"otroPlan", "vacio.elegir",
	"guia.mapa", "guia.saltar", "guia.yaNo",
	"plan.accion", "plan.ver", "plan.tercera",
	"espera.seguir", "espera.mas", "espera.mapa", "espera.fijar", "espera.quitar", "espera.editar", "espera.quitarOtras",
}
local VALE = {}
for _, k in ipairs(Up.BOTONES) do VALE[k] = true end

local function version()
	local v = rawget(_G, "C_AddOns") and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("Alfa", "Version")
	return type(v) == "string" and v or nil
end

function Up.Datos()
	local d = N.Datos(M.ID)
	local u = d.usoPlanes
	if type(u) ~= "table" or type(u.b) ~= "table" then
		u = { desde = time and time() or 0, v = version(), b = {} }
		d.usoPlanes = u
	end
	return u
end

function Up.Anotar(clave)
	if not VALE[clave] then return end
	local b = Up.Datos().b
	local x = type(b[clave]) == "table" and b[clave] or { n = 0 }
	x.n, x.t = (x.n or 0) + 1, time and time() or 0
	b[clave] = x
end

function Up.Con(clave, fn)
	return function(...)
		Up.Anotar(clave)
		if type(fn) == "function" then return fn(...) end
	end
end

function Up.Olvidar() N.Datos(M.ID).usoPlanes = nil end

-- «Planes, desde el 09/12: 6 de 19 botones (pagina 12 · espera.seguir 8 · …); sin usar: …»
function Up.Linea()
	local u = Up.Datos()
	local usados, sin = {}, {}
	for _, k in ipairs(Up.BOTONES) do
		local x = u.b[k]
		if type(x) == "table" and (x.n or 0) > 0 then usados[#usados + 1] = { k, x.n } else sin[#sin + 1] = k end
	end
	sort(usados, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
	local partes = {}
	for i, x in ipairs(usados) do partes[i] = format("%s %d", x[1], x[2]) end
	local fecha = (date and type(u.desde) == "number" and u.desde > 0) and date("%d/%m", u.desde) or "?"
	local s = format(M.L["Planes, desde el %s: %d de %d botones usados"], fecha, #usados, #Up.BOTONES)
	if #partes > 0 then s = s .. " (" .. concat(partes, " · ") .. ")" end
	if #sin > 0 then s = s .. "; " .. format(M.L["sin usar: %s"], concat(sin, ", ")) end
	return s
end

if N.Medidas and N.Medidas.AgregarLineas then
	N.Medidas.AgregarLineas(function() return { Up.Linea() } end)
end

