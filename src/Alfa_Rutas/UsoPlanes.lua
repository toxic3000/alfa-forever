-- Alfa - Rutas: qué botones de Planes usas (1.6.1; 1.7.1, U1: con la cuenta de toda Alfa). toxic3000 / La Jauría. GPL-3.0.
--
-- Para saber qué se usa y qué sobra en Planes sin adivinar. Desde la 1.7.1 va en la misma cuenta que
-- las demás páginas (N.Uso, Alfa_Nucleo/Uso.lua: solo en tu PC; la dicen `/alfa rendimiento` y
-- `/alfa uso`): las visitas las cuenta la ventana y aquí solo van los botones de Planes, cada uno con
-- su clave (también los de sus menús y enlaces, que no son botones del Kit). Lo que ya se había
-- contado desde la 1.6.1 (N.Datos("rutas").usoPlanes) pasa a esa cuenta una vez y se borra de aquí.
--
--   Up.Anotar(clave) ; Up.Con(clave, fn) -> fn que anota antes ;
--   Up.Datos() -> { desde, b = { pagina = { n, t }, [clave] = { n, t } } } (para leer) ; Up.Olvidar()

local ADDON, M = ...
local N, L = M.N, M.L

local type, pairs, ipairs, max = type, pairs, ipairs, math.max

local Up = {}
M.UsoPlanes = Up

Up.PAGINA = "planes"
-- (en el orden de la página, de arriba abajo; «pagina» son las visitas)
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

-- Cómo se lee cada uno en `/alfa uso`: { la sección de la página, el texto del botón } (sin el suyo, su clave).
local NOMBRE = {
	["armar"] = { nil, "Armar mi plan" }, ["blanco"] = { nil, "Un plan en blanco" },
	["otroPlan"] = { "Ahora sigues", "Elegir otro plan de Alfa" }, ["vacio.elegir"] = { "Ahora sigues", "Elegir un plan de Alfa" },
	["guia.mapa"] = { "Ahora sigues", "Ver en el mapa" }, ["guia.saltar"] = { "Ahora sigues", "Saltar este paso" },
	["guia.yaNo"] = { "Ahora sigues", "Ya no lo quiero" },
	["espera.seguir"] = { "En espera", "Seguir" }, ["espera.mas"] = { "En espera", "…" }, ["espera.mapa"] = { "En espera", "Ver en el mapa" },
	["espera.fijar"] = { "En espera", "Fijar" }, ["espera.quitar"] = { "En espera", "Quitar" }, ["espera.editar"] = { "En espera", "Editar" },
	["espera.quitarOtras"] = { "En espera", "Quitar los planes que no sigo" },
}

local function pagina() return N.Uso.Pagina(Up.PAGINA) end

-- Los botones de Planes, con 0 si nunca se tocan (para saber cuáles sobran).
local function sembrar()
	local claves = {}
	for _, k in ipairs(Up.BOTONES) do if k ~= "pagina" then claves[#claves + 1] = k end end
	N.Uso.Sembrar(Up.PAGINA, claves)
end

-- Lo contado desde la 1.6.1 (en «rutas») pasa a la cuenta de toda Alfa, una vez. -> true si había algo
function Up.Migrar()
	local d = N.Datos(M.ID)
	local viejo = d.usoPlanes
	if type(viejo) ~= "table" then return false end
	d.usoPlanes = nil
	local x = pagina()
	for clave, e in pairs(type(viejo.b) == "table" and viejo.b or {}) do
		local n = type(e) == "table" and tonumber(e.n) or 0
		if VALE[clave] and n > 0 then
			if clave == "pagina" then
				x.n, x.t = (tonumber(x.n) or 0) + n, max(tonumber(x.t) or 0, tonumber(e.t) or 0)
			else
				local b = type(x.b[clave]) == "table" and x.b[clave] or { n = 0 }
				b.n, b.t = (tonumber(b.n) or 0) + n, max(tonumber(b.t) or 0, tonumber(e.t) or 0)
				x.b[clave] = b
			end
		end
	end
	x.desde = tonumber(viejo.desde) or x.desde
	return true
end

function Up.Datos()
	local x = pagina()
	local b = { pagina = { n = tonumber(x.n) or 0, t = x.t } }
	for k, e in pairs(x.b) do if VALE[k] then b[k] = e end end
	return { desde = x.desde or N.Uso.Datos().desde, v = N.Uso.Datos().v, b = b }
end

-- (las visitas a la página las cuenta la ventana: «pagina» aquí no suma otra vez)
function Up.Anotar(clave)
	if not VALE[clave] or clave == "pagina" then return end
	N.Uso.Anotar(Up.PAGINA, clave)
end

function Up.Con(clave, fn)
	return function(...)
		Up.Anotar(clave)
		if type(fn) == "function" then return fn(...) end
	end
end

function Up.Olvidar()
	N.Datos(M.ID).usoPlanes = nil
	N.Uso.Datos().p[Up.PAGINA] = nil
end

N.Uso.Nombrar(Up.PAGINA, function(clave)
	local x = NOMBRE[clave]
	if not x then return nil end
	local s = x[2] == "…" and "…" or L[x[2]]
	return x[1] and L[x[1]] .. " › " .. s or s
end)
N.AlConectar(function()
	Up.Migrar()
	sembrar()
end)
