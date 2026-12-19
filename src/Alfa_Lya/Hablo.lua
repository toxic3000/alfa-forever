-- Alfa - Lya: «¿Te hablo mucho?» (1.8.9, mejora 4). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo más útil de la página de Lya es cuánto habla, y esa página nunca se abrió mientras ella dijo 29 de 50 avisos.
-- Ahora, si ha dicho HABLO_VECES cosas sueltas (datos, ánimo, saludos) y tú no has hecho nada con ellas (ni un clic
-- en un botón de su globo), ella misma lo pregunta UNA vez por cuenta, en su globo:
--   «Solo lo importante» pasa su modo a «Lo importante» (lo mismo que en su página; se devuelve ahí) y
--   «Así está bien» no vuelve a preguntar.
-- No pregunta en «Lo importante» ni en «Cuando la llame» (ya habla poco), ni cuando acabas de pedirle algo.
--
--   Hb.Dijo(c)   lo llama Cerebro.lua al decir algo        Hb.Actuo()   hiciste algo con un globo suyo
--   Hb.Cuenta() -> n sueltos sin respuesta        Hb.Preguntar() -> bool       Hb.Preguntado() -> bool

local ADDON, M = ...
local N = AlfaNucleo
local L = M.L
local ID = M.ID

local type = type

local Hb = {}
M.Hablo = Hb

Hb.HABLO_VECES = 8

local sueltos = 0

local function datos() return N.Datos("lya") end
function Hb.Preguntado() return datos().preguntoMucho ~= nil end
function Hb.Cuenta() return sueltos end

local function habla()
	local f = M.Cerebro and M.Cerebro.Frecuencia and M.Cerebro.Frecuencia()
	return f == "muchos" or f == "pocos"
end

function Hb.Preguntar()
	local Ce = M.Cerebro
	if not Ce or Hb.Preguntado() or not habla() then return false end
	local ok = Ce.Decir({ importante = true, tope = false, aprende = false, hablo = false, cara = "atenta", segundos = 14, lineas = 3,
		texto = L["¿Te hablo mucho? Puedo decirte solo lo importante."],
		acciones = {
			{ texto = L["Solo lo importante"], fn = function()
				datos().preguntoMucho = "menos"
				Ce.AlternarImportante(true)
				if M.Avisar then M.Avisar() end
				Ce.Decir({ texto = L["Listo. Si me extrañas, vuelve a «Acompáñame» en mi página."], pedido = true, aprende = false, hablo = false,
					segundos = 7, lineas = 3 })
			end },
			{ texto = L["Así está bien"], fn = function() datos().preguntoMucho = "igual" end },
		} })
	if ok == false then return false end
	-- (salió, o quedó esperando su momento: no se pregunta dos veces)
	if datos().preguntoMucho == nil then datos().preguntoMucho = "preguntado" end
	return true
end

function Hb.Dijo(c)
	if type(c) ~= "table" or c.pedido or c.importante or c.hablo == false or c.aprende == false then return end
	if Hb.Preguntado() or not habla() then return end
	sueltos = sueltos + 1
	if sueltos >= Hb.HABLO_VECES then N.Una("lya.hablo", 8, Hb.Preguntar) end
end

function Hb.Actuo() sueltos = 0 end

-- Hacer algo con un globo suyo (un botón) cuenta como respuesta: es que lo lees y lo usas.
do
	local previo = M.AlActuarGlobo
	M.AlActuarGlobo = function(c, ...)
		Hb.Actuo()
		if previo then return previo(c, ...) end
	end
end
