-- Alfa - Lya: una frase con tu ritmo al entrar (1.8.3, mejora 26). toxic3000 / La Jauría. GPL-3.0.
--
-- Lya dijo 29 de los 50 avisos del 18/12 y casi nada era tuyo. Con «Su hora» (N.SuHora, Alfa_Nucleo/SuHora.lua,
-- la ÚNICA cuenta de lo ganado por día) ahora, una vez por día, el saludo de entrada lleva un dato tuyo:
-- «Ayer sacaste 36,000 de experiencia en 2 h: tu mejor ritmo.»
--
-- No se suma una frase: reemplaza UNA de las de hoy (el saludo de entrada, Cerebro.lua `saludoDeEntrada`). Solo
-- cuenta como dicha si Lya de verdad habló o la dejó en espera; si no pudo, mañana lo intenta de nuevo (y hoy el
-- saludo de siempre sale normal). Sin un día anterior medido (menos de 10 min), no hay frase.
--
--   Rt.Frase() -> texto | nil     la frase de hoy, sin decirla
--   Rt.Decir(c) -> true | false   la dice por Lya (c: opciones de Ce.Decir) si no la dijo ya hoy; true si habló
--   Rt.Dicha() -> bool            ya la dijo hoy

local ADDON, M = ...
local N = AlfaNucleo
local L = M.L
local ID = M.ID

local format = string.format

local Rt = {}
M.SuRitmo = Rt


local function hoy() return date and date("%Y%m%d") or "0" end

function Rt.Dicha()
	return N.DatosPersonaje(ID).suRitmoDia == hoy()
end

function Rt.Frase()
	local Sh = N.SuHora
	if type(Sh) ~= "table" or type(Sh.UltimoDia) ~= "function" then return nil end
	local ok, d = pcall(Sh.UltimoDia)
	if not ok or type(d) ~= "table" or not d.xp or d.xp <= 0 then return nil end
	local clave
	if d.ayer then
		clave = d.mejor and "Ayer sacaste %s de experiencia en %s, lobo: tu mejor ritmo."
			or "Ayer sacaste %s de experiencia en %s, lobo."
	else
		clave = d.mejor and "La última vez sacaste %s de experiencia en %s, lobo: tu mejor ritmo."
			or "La última vez sacaste %s de experiencia en %s, lobo."
	end
	return format(L[clave], N.Numero(d.xp), N.Duracion(d.seg, true))
end

function Rt.Decir(c)
	local Ce = M.Cerebro
	if not (Ce and Ce.Decir) or Rt.Dicha() then return false end
	local texto = Rt.Frase()
	if not texto then return false end
	c = c or {}
	c.texto = texto
	c.id = "suRitmo"
	c.cara = c.cara or "feliz"
	-- (una vez al día y corta: sale aun en «Lo importante», como el saludo de la llegada; «Cuando la llame» la calla)
	c.importante = true
	local r = Ce.Decir(c)
	if r and r ~= false then
		N.DatosPersonaje(ID).suRitmoDia = hoy()
		return true
	end
	return false
end
