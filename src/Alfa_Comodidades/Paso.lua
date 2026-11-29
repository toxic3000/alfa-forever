-- Alfa - Comodidades: el paso vivo de la guía, sin el motor (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Las comodidades que van con la guía (los botones del paso, el vuelo y la
-- piedra que pide, lo que hay que comprar, la charla que hay que elegir, la
-- meta de nivel en la barra de experiencia) leen el paso de aquí, nunca del
-- motor. La guía de Alfa (AlfaGuia, src/Alfa_Rutas) da:
--
--   AlfaGuia.PasoVivo() -> indice, paso
--       paso.objetivos = { { tipo, mision, objeto, pnj, nodo, nivel, hecho,
--                            nombre, cuantos, dialogo, opcional }, ... }
--       tipo: "aceptar" | "hacer" | "entregar" | "ir" | "volar" | "barco" |
--             "piedra" | "entrenar" | "comprar" | "subir" | "posada" | "hablar" | "usar"
--       (nombre: el del PNJ, si la guía lo sabe; cuantos: para comprar;
--        dialogo: el gossipOptionID que hay que elegir; opcional: no lo hace solo)
--   y avisa «ALFA_GUIA_PASO» cuando el paso vivo o sus objetivos cambian
--   (también se oyen ALFA_GUIA y ALFA_GUIA_AVANCE). Lo de src/Alfa_Rutas/Motor*.lua
--   ya trae en cada objetivo su `estado` («abierta», «pendiente», «hecha»,
--   «omitida», «na»): «hecha», «omitida» y «na» no cuentan como abiertos.
--   La piedra con `fijar` es «vincúlala aquí» (la posada), no «úsala».
--
-- Sin AlfaGuia (o sin paso) todo lo de aquí da nada: las comodidades de la
-- guía no hacen nada y nunca truenan.
--
--   Pa.Actual() -> paso, indice | nil
--   Pa.Abiertos(paso?) -> { objetivo, ... }   los que faltan (una tabla que se reusa: solo leer)
--   Pa.Hay(tipo) -> objetivo | nil            el primero abierto de ese tipo
--   Pa.MetaNivel(nivel) -> meta, fraccion | nil   («subir» por encima de tu nivel)
--   Pa.AlCambiar(fn)                          fn() una vez por cuadro tras cualquier cambio

local ADDON, M = ...
local N = M.N

local type, pcall, rawget, ipairs, floor = type, pcall, rawget, ipairs, math.floor

local Pa = {}
M.Paso = Pa

local function guia()
	local G = rawget(_G, "AlfaGuia")
	return type(G) == "table" and type(G.PasoVivo) == "function" and G or nil
end

function Pa.Actual()
	local G = guia()
	if not G then return nil end
	local ok, i, paso = pcall(G.PasoVivo)
	if not ok or type(paso) ~= "table" or type(paso.objetivos) ~= "table" then return nil end
	return paso, i
end

local CERRADO = { hecha = true, omitida = true, na = true }
local function abierto(o) return type(o) == "table" and not o.hecho and not CERRADO[o.estado] end
Pa.Abierto = abierto

local abiertos = {}
function Pa.Abiertos(paso)
	for k = #abiertos, 1, -1 do abiertos[k] = nil end
	paso = paso or Pa.Actual()
	if not paso then return abiertos end
	for _, o in ipairs(paso.objetivos) do
		if abierto(o) then abiertos[#abiertos + 1] = o end
	end
	return abiertos
end

function Pa.Hay(tipo)
	local paso = Pa.Actual()
	if not paso then return nil end
	for _, o in ipairs(paso.objetivos) do
		if abierto(o) and o.tipo == tipo and not (tipo == "piedra" and o.fijar) then return o end
	end
	return nil
end

-- La meta de nivel del paso: un «subir» que aún no alcanzas. nivel 12.4 = el
-- 40 % del nivel 12.
function Pa.MetaNivel(nivel)
	local o = Pa.Hay("subir")
	local n = o and tonumber(o.nivel)
	if not (n and type(nivel) == "number") then return nil end
	local entero = floor(n)
	local frac = n - entero
	if entero < nivel then return nil end
	if entero == nivel and frac <= 0 then return nil end
	return entero, frac > 0 and frac or nil
end

local oyentes, pendiente = {}, false
local function avisar()
	pendiente = false
	for i = 1, #oyentes do N.LlamarProtegido(oyentes[i]) end
end
local function pronto()
	if pendiente then return end
	pendiente = true
	N.Despues(0, avisar)
end
function Pa.AlCambiar(fn)
	if type(fn) == "function" then oyentes[#oyentes + 1] = fn end
end
Pa.Pronto = pronto

N.Escuchar("ALFA_GUIA_PASO", pronto)
N.Escuchar("ALFA_GUIA_AVANCE", pronto)
N.Escuchar("ALFA_GUIA", pronto)
N.Escuchar("ALFA_VIAJE_RUTA", pronto)
if N.AlDiario then N.AlDiario("comodidades.paso", pronto) end
