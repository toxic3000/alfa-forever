-- Alfa - Lya: lo esencial en un minuto (1.4.3, 22). toxic3000 / La Jauría. GPL-3.0.
--
--   Cuatro globos cortos (unos 15 s cada uno, con «Siguiente» y «Saltar»): la flecha del lobo, Inicio, ella misma y tu
--   mapa (tecla M). Nada se abre solo; «Abrir Inicio» está en su globo, por si quieres.
--   2.0.0: ya no se ofrece sola. Cuatro globos antes de que nada hiciera falta se olvidaban: cada cosa se explica cuando
--   pasa, en el mensaje que ya salía (Alfa_Nucleo/Lecciones.lua). Aquí queda para quien la pida.
--   El recorrido de la ventana de Alfa (Alfa_Bienvenida/Recorrido.lua) es otro:
--   enseña las partes de la ventana; este, lo de afuera.
--   Por personaje: N.DatosPersonaje("lya").esencial = "visto" | "no".
--   /alfa lya esencial (cuando quieras) y AlfaLya.Esencial().
--
--   Es.Empezar()   Es.Paso(n)   Es.Pendiente() -> bool

local ADDON, M = ...
local N = AlfaNucleo
local L = M.L
local ID = M.ID

local type, tonumber, pcall, rawget = type, tonumber, pcall, rawget

local Es = {}
M.Esencial = Es

local NIVEL = 2

local function datos() return N.DatosPersonaje(ID) end
local function nivel()
	local n = UnitLevel and UnitLevel("player")
	if issecretvalue and issecretvalue(n) then return nil end
	return tonumber(n)
end

local PASOS = {
	{ icono = "ic-flecha", texto = "Primero, la flecha del lobo: te lleva a cada paso de tu guía. Síguela y llegas. Si le das clic, te ofrece otro lugar cercano." },
	{ icono = "ic-hoy", texto = "Luego, Inicio: escribe /alfa o dale clic al lobo del minimapa. Ahí está lo que sigue, lo urgente y tus caminos.", hoy = true },
	{ icono = "ic-lobo", texto = "Y yo: dame clic y te doy un consejo; clic derecho y ves mis opciones. Si hablo mucho, ahí me bajas el volumen." },
	{ icono = "ic-mapa", texto = "Por último, tu mapa (tecla M): ahí ves tu ruta, tus misiones y tus marcas. ¡Eso es todo! Lo demás lo vamos viendo en el camino." },
}
Es.PASOS = PASOS

-- ¿Le toca? (nivel 1 o 2, sin verlo ni decir que no)
function Es.Pendiente()
	local lv = nivel()
	return lv ~= nil and lv <= NIVEL and datos().esencial == nil
end

local function Ce() return M.Cerebro end

function Es.Paso(n)
	local p = PASOS[n]
	if not p then return false end
	local ultimo = n == #PASOS
	local acciones = {}
	if ultimo then
		acciones[1] = { texto = L["¡Listo!"], fn = function() if M.UI then M.UI.Callar() end end }
	else
		acciones[1] = { texto = L["Siguiente"], fn = function() Es.Paso(n + 1) end }
		if p.hoy then
			acciones[2] = { texto = L["Abrir Inicio"], fn = function() N.Abrir("inicio") Es.Paso(n + 1) end }
		else
			acciones[2] = { texto = L["Saltar"], fn = function() if M.UI then M.UI.Callar() end end }
		end
	end
	datos().esencial = "visto"
	local ok = Ce().Decir({ texto = L[p.texto], pedido = true, cara = "atenta", segundos = 15, lineas = 5, ancho = 360, acciones = acciones,
		salto = ultimo or nil })
	if M.Avisar then M.Avisar() end
	return ok == true
end

function Es.Empezar()
	local C = Ce()
	if not (C and C.Decir) then return false end
	if not C.Activa() then C.Mostrar(true) end
	return Es.Paso(1)
end

-- 1.7.2 (50): si la configuración acaba de presentarla (su paso «Te presento a Lya»), no vuelve a decir
-- «¡Hola! Soy Lya» tres segundos después.
if N.Escuchar then
	N.Escuchar("ALFA_CONFIGURADO", function()
		if Es.Pendiente() then datos().presentada = true end
	end)
end

local Cer = M.Cerebro
if Cer and Cer.Comandos then Cer.Comandos.esencial = function() Es.Empezar() end end
