-- Alfa - Núcleo: lo que cada módulo pide confirmar en el juego (1.4.3, mejora 1).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- /alfa confirmar (la ventana vive en Alfa_Rutas/Confirmar.lua) recorre una
-- por una las cosas que el banco de pruebas no puede ver. Antes su lista
-- estaba escrita entera en ese archivo; desde la 1.4.3 cada módulo registra
-- sus propios puntos aquí, en el Núcleo, y la ventana los junta con los suyos:
--
--   N.Confirmar(modulo, lista [, version])
--     modulo  el id de su página («combate», «manada»...) o su nombre
--     lista   { { id, titulo, texto, abrir = fn | nil, area = nil }, ... }
--             id: corto y único dentro del módulo (se guarda como
--             «modulo.id»); titulo y texto ya traducidos (L["..."]); texto en
--             pasos cortos «1. ...\n2. ...\nFunciona si: ...»; abrir = lo que
--             Alfa hace con «Abrirlo» (abrir la página, poner la flecha).
--     version la versión que lo trae (de fábrica, la de ahora): la ventana
--             enseña primero lo de la última versión.
--   N.PuntosConfirmar([version]) -> { { id, modulo, area, titulo, texto, abrir, version }, ... }
--             en el orden en que se registraron; con version, solo esa.
--   N.ConfirmarModulos() -> { modulo, ... }
--
-- El mensaje ALFA_CONFIRMAR (id) avisa de cada punto nuevo, por si la ventana
-- ya estaba armada. Un módulo apagado no registra nada: su punto no sale.
-- Nada de esto corre solo: es una lista; probar es siempre un clic del jugador.

local _, N = ...
local A = N.A

local type, ipairs, tostring = type, ipairs, tostring

local PUNTOS, POR_ID, MODULOS = {}, {}, {}

local function versionDeAhora()
	local v = tostring(N.version or "")
	return v:match("^(%d+%.%d+%.%d+)") or v
end

function N.Confirmar(modulo, lista, version)
	if type(modulo) ~= "string" or modulo == "" or type(lista) ~= "table" then return 0 end
	version = type(version) == "string" and version or versionDeAhora()
	local n = 0
	for _, p in ipairs(lista) do
		if type(p) == "table" and type(p.id) == "string" and type(p.titulo) == "string" then
			local id = modulo .. "." .. p.id
			local punto = POR_ID[id]
			if not punto then
				punto = { id = id }
				POR_ID[id] = punto
				PUNTOS[#PUNTOS + 1] = punto
			end
			punto.modulo, punto.version = modulo, version
			punto.area = type(p.area) == "string" and p.area or nil
			punto.titulo, punto.texto = p.titulo, type(p.texto) == "string" and p.texto or ""
			punto.abrir = type(p.abrir) == "function" and p.abrir or nil
			n = n + 1
			if A and A.Fire then A.Fire("ALFA_CONFIRMAR", id) end
		end
	end
	if n > 0 and not MODULOS[modulo] then
		MODULOS[modulo] = true
		MODULOS[#MODULOS + 1] = modulo
	end
	return n
end

function N.PuntosConfirmar(version)
	local out = {}
	for _, p in ipairs(PUNTOS) do
		if not version or p.version == version then out[#out + 1] = p end
	end
	return out
end

function N.ConfirmarModulos()
	local out = {}
	for i, m in ipairs(MODULOS) do out[i] = m end
	return out
end
