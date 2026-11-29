-- Alfa - Base: el registro de las páginas de la ventana de Alfa (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.Pagina(spec) -> true | false, por qué
--       spec = { page, key, icon, order, tab, section, controls = { { kind, key, label, help, search, ... } } }
--       page: el título; key (opcional): la clave estable de la página; la
--       `search` de un control: más palabras con que lo encuentra el buscador.
--   B.AlRegistrarPagina(fn)   fn(spec) por cada página ya registrada y cada una que llegue
--   B.Paginas() -> { spec, ... }   en el orden en que se registraron
--
-- Vive aquí, y no en la ventana, porque los módulos registran al cargar sus
-- archivos: la ventana (motor/Alfa/UI/Options.lua) las toma cuando existe.
-- Lo que la ventana hace con cada una (pestañas, Comodidades) se queda allá.

local B = AlfaBase
local type, ipairs, pcall, tostring = type, ipairs, pcall, tostring

local paginas = {}
local oyentes = {}

-- binding: una fila de tecla ({ kind = "binding", action = "ALFA_NEXT", label, help }).
local TIPOS = { toggle = true, slider = true, dropdown = true, color = true, button = true, binding = true }

-- (los mensajes, en inglés como los del motor: los lee quien programa)
local function revisar(spec)
	if type(spec) ~= "table" then return "RegisterOptions: spec must be a table" end
	if type(spec.page) ~= "string" or spec.page == "" then return "RegisterOptions: page must be a string" end
	if spec.key ~= nil and (type(spec.key) ~= "string" or spec.key == "") then return "RegisterOptions: key must be a string" end
	if type(spec.controls) ~= "table" then return "RegisterOptions: controls must be a list" end
	for i, c in ipairs(spec.controls) do
		if type(c) ~= "table" or not TIPOS[c.kind] then
			return ("RegisterOptions(%s): control %d has unknown kind %s"):format(spec.page, i, tostring(c and c.kind))
		end
		-- Un interruptor o deslizador sin clave puede guardar otra cosa (get/set).
		local propio = (c.kind == "toggle" or c.kind == "slider") and c.key == nil
			and type(c.get) == "function" and type(c.set) == "function"
		if c.kind ~= "button" and c.kind ~= "binding" and not propio and type(c.key) ~= "string" then
			return ("RegisterOptions(%s): control %d needs a settings key"):format(spec.page, i)
		end
		if c.kind == "binding" and type(c.action) ~= "string" then
			return ("RegisterOptions(%s): binding %d needs an action"):format(spec.page, i)
		end
		if c.kind == "button" and type(c.onClick) ~= "function" then
			return ("RegisterOptions(%s): button %d needs onClick"):format(spec.page, i)
		end
	end
	return nil
end

function B.Pagina(spec)
	local err = revisar(spec)
	if err then return false, err end
	paginas[#paginas + 1] = spec
	for i = 1, #oyentes do
		local ok, e = pcall(oyentes[i], spec)
		if not ok and geterrorhandler then geterrorhandler()(e) end
	end
	return true
end

function B.AlRegistrarPagina(fn)
	oyentes[#oyentes + 1] = fn
	for i = 1, #paginas do fn(paginas[i]) end
end

function B.Paginas() return paginas end

B.Publicar("Pagina")
