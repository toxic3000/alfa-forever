-- Alfa - Núcleo: las piezas viejas de Alfa que alguien dejó en AddOns (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Desde la 1.5.0 Alfa ya no trae los paquetes que armaba a partir de Polestar
-- (Alfa_Codex*, Alfa_Guides*, Alfa_Nav*, Alfa_QuestDB, Alfa_ItemDB y los de
-- idioma Alfa_deDE, Alfa_esMX, …). El instalador los quita; quien copió el zip
-- a mano encima de una versión vieja todavía los tiene, y Alfa_Guides incluso
-- carga al entrar. Al entrar, Alfa apaga cada uno que siga encendido
-- (C_AddOns.DisableAddOn: no está restringida) y lo dice una sola vez, con
-- calma. Nunca borra archivos: eso es del jugador o del instalador.
--
--   N.PiezasViejas() -> { nombre, ... }   las que hay en AddOns y siguen encendidas
--   N.ApagarPiezasViejas() -> apagadas, cargadas   (lo que corre al entrar)

local _, N = ...

local type, pcall, rawget, tostring = type, pcall, rawget, tostring
local find, lower = string.find, string.lower

-- Las carpetas del camino de Polestar (tools/build.py, CARPETAS_VIEJAS).
local IDIOMAS = { deDE = true, esES = true, esMX = true, frFR = true, koKR = true,
	ptBR = true, ruRU = true, zhCN = true, zhTW = true, itIT = true }
local function esVieja(nombre)
	if type(nombre) ~= "string" then return false end
	if nombre == "Alfa_QuestDB" or nombre == "Alfa_ItemDB" then return true end
	if find(nombre, "^Alfa_Codex$") or find(nombre, "^Alfa_Codex_") then return true end
	if find(nombre, "^Alfa_Guides$") or find(nombre, "^Alfa_Guides_") then return true end
	if find(nombre, "^Alfa_Nav$") or find(nombre, "^Alfa_Nav_") then return true end
	local loc = nombre:match("^Alfa_(%a%a%u%u)$")
	return loc ~= nil and IDIOMAS[loc] == true
end
N.EsPiezaVieja = esVieja

local function api()
	local C = rawget(_G, "C_AddOns")
	return type(C) == "table" and C or nil
end

-- Solo lo que es de Alfa: su autor lo dice (las viejas decían «Alfa»).
local function deAlfa(C, nombre)
	local meta = C.GetAddOnMetadata
	if type(meta) ~= "function" then return true end
	local ok, autor = pcall(meta, nombre, "Author")
	if not ok or N.Secreto(autor) or type(autor) ~= "string" then return true end
	autor = lower(autor)
	return find(autor, "alfa", 1, true) ~= nil or find(autor, "toxic", 1, true) ~= nil or find(autor, "jaur", 1, true) ~= nil
end

local function encendida(C, nombre)
	local estado = C.GetAddOnEnableState
	if type(estado) ~= "function" then return true end
	local quien = rawget(_G, "UnitName") and N.Leer(UnitName("player")) or nil
	local ok, v = pcall(estado, nombre, quien)
	v = ok and N.LeerNumero(v) or nil
	return v == nil or v > 0
end

local function cargada(C, nombre)
	local f = C.IsAddOnLoaded
	if type(f) ~= "function" then return false end
	local ok, v = pcall(f, nombre)
	return ok and N.Si(v)
end

function N.PiezasViejas()
	local C = api()
	local out = {}
	if not (C and type(C.GetNumAddOns) == "function" and type(C.GetAddOnInfo) == "function") then return out end
	local ok, n = pcall(C.GetNumAddOns)
	n = ok and N.LeerNumero(n) or 0
	for i = 1, n do
		local bien, nombre = pcall(C.GetAddOnInfo, i)
		nombre = bien and N.Leer(nombre) or nil
		if esVieja(nombre) and deAlfa(C, nombre) and (encendida(C, nombre) or cargada(C, nombre)) then
			out[#out + 1] = nombre
		end
	end
	return out
end

function N.ApagarPiezasViejas()
	local C = api()
	if not (C and type(C.DisableAddOn) == "function") then return 0, 0 end
	local lista = N.PiezasViejas()
	local apagadas, cargadas = 0, 0
	local d = N.Datos("viejas")
	d.dichas = type(d.dichas) == "table" and d.dichas or {}
	local nuevas = 0
	for i = 1, #lista do
		local nombre = lista[i]
		if cargada(C, nombre) then cargadas = cargadas + 1 end
		if encendida(C, nombre) and pcall(C.DisableAddOn, nombre) then
			apagadas = apagadas + 1
			if not d.dichas[nombre] then nuevas = nuevas + 1 end
			d.dichas[nombre] = true
		end
	end
	if apagadas > 0 then
		d.ultima = { apagadas = apagadas, cargadas = cargadas, cuando = rawget(_G, "time") and time() or nil }
	end
	-- Una sola vez: lo que ya se dijo de esa carpeta no se repite.
	if nuevas > 0 then
		local K = N.Kit
		local L = (K and K.L) or N.Textos(N.EN)
		local texto = nuevas == 1 and L["Quité una pieza vieja de Alfa; se va del todo al reiniciar."]
			or L["Quité unas piezas viejas de Alfa; se van del todo al reiniciar."]
		if K and K.Aviso then
			K.Aviso({ titulo = L["Alfa está al día"], texto = texto, icono = "ic-info", lya = false, duracion = 12 })
		else
			N.Imprimir(texto)
		end
	end
	return apagadas, cargadas
end

if N.AlConectar then
	N.AlConectar(function() N.LlamarProtegido(N.ApagarPiezasViejas) end)
end
