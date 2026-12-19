-- Alfa - Mazmorras: «Reiniciar la mazmorra» al salir (toxic3000 / La Jauría).
-- GPL-3.0. 1.4.0 (diario, 91)
--
-- Para repetir una mazmorra (subir de nivel, buscar una pieza) hay que
-- reiniciarla, y el juego lo esconde en el menú del clic derecho de tu
-- retrato. Al salir de una mazmorra de grupo, si vas solo o eres el líder,
-- un aviso chico lo ofrece con un botón: «Reiniciar». Dice cuántas instancias
-- llevas en esta hora (el límite del juego, Cronometro.lua) para que no te
-- quedes fuera. También `/alfa mazmorras reiniciar`.
-- Nunca solo (es tu clic), nunca en combate ni dentro de la instancia.
-- Ajuste mazmorras.ofrecerReiniciar (sí).
--
-- API: ResetInstances() y CanShowResetInstances() (InstanceDocumentation.lua,
-- sin restricciones; el menú del retrato del juego los usa:
-- Blizzard_UnitPopup/Camelot/UnitPopupMenus.lua), IsInGroup,
-- UnitIsGroupLeader, IsInInstance. El juego responde en el chat
-- (INSTANCE_RESET_SUCCESS), que Cronometro.lua ya lee.
--
--   Re.Puede() -> ok, motivo     ("combate" | "dentro" | "grupo" | "juego")
--   Re.Reiniciar() -> ok, motivo
--   Re.AlSalir(nombre) -> aviso | nil   (lo llama la salida de una instancia)

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D
local K = N.Kit

local Re = {}
M.Reiniciar = Re

local ID = D.ID
N.Fabrica(ID, { ofrecerReiniciar = true })

local type, pcall, format = type, pcall, string.format

local function encendido() return N.Get(ID, "ofrecerReiniciar") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function dentro()
	local Cr = M.Crono
	if Cr and Cr.Instancia then
		local ok, si = pcall(Cr.Instancia)
		return ok and si == true
	end
	return N.SiJuego(IsInInstance)
end

-- 1.5.6 (B10): el mapa de la instancia donde estabas (GetInstanceInfo, 8.º valor).
local mapaDeAdentro
local function mapaInstancia()
	local f = rawget(_G, "GetInstanceInfo")
	if type(f) ~= "function" then return nil end
	local r = { pcall(f) }
	return r[1] and N.LeerNumero(r[9]) or nil
end

-- 1.5.6 (B10): ¿alguien de tu grupo sigue en esa instancia? (UnitPosition da el mapa
-- en el que está cada quien; si no lo da, no se sabe y no frena).
function Re.GrupoDentro(mapa)
	mapa = tonumber(mapa) or mapaDeAdentro
	local pos = rawget(_G, "UnitPosition")
	if not (mapa and type(pos) == "function") then return false end
	local banda = N.SiJuego(rawget(_G, "IsInRaid"))
	local n = 0
	local cuantos = rawget(_G, "GetNumGroupMembers")
	if type(cuantos) == "function" then
		local ok, v = pcall(cuantos)
		n = ok and N.LeerNumero(v) or 0
	end
	for i = 1, banda and math.min(n, 40) or 4 do
		local u = (banda and "raid" or "party") .. i
		if N.SiJuego(rawget(_G, "UnitExists"), u) and not N.SiJuego(rawget(_G, "UnitIsUnit"), u, "player") then
			local r = { pcall(pos, u) }
			if r[1] and N.LeerNumero(r[5]) == mapa then return true end
		end
	end
	return false
end

local function muerto() return N.SiJuego(rawget(_G, "UnitIsDeadOrGhost"), "player") end

-- ¿Puedes reiniciar? Solo o como líder (el juego lo pide), fuera de la instancia.
-- 1.5.6 (B10): y vivo, sin nadie de tu grupo todavía adentro (caíste, liberaste el
-- espíritu y apareces afuera: tu grupo sigue en la mazmorra).
function Re.Puede()
	if enCombate() then return false, "combate" end
	if dentro() then return false, "dentro" end
	if muerto() then return false, "muerto" end
	if N.SiJuego(rawget(_G, "IsInGroup")) and Re.GrupoDentro() then return false, "grupoDentro" end
	if N.SiJuego(rawget(_G, "IsInGroup")) and not N.SiJuego(rawget(_G, "UnitIsGroupLeader"), "player") then return false, "grupo" end
	local puede = rawget(_G, "CanShowResetInstances")
	if type(puede) == "function" and not N.SiJuego(puede) then return false, "juego" end
	if type(rawget(_G, "ResetInstances")) ~= "function" then return false, "juego" end
	return true
end

local MOTIVO = {
	combate = "Se puede al salir de combate.",
	dentro = "Sal de la mazmorra para reiniciarla.",
	grupo = "En grupo, solo quien lo dirige puede reiniciar las mazmorras.",
	juego = "Ahora no hay ninguna mazmorra que reiniciar.",
	-- 1.5.6 (B10)
	muerto = "Primero revive: tu grupo puede seguir adentro.",
	grupoDentro = "Alguien de tu grupo sigue adentro: se puede reiniciar cuando todos salgan.",
}

function Re.Reiniciar()
	local ok, motivo = Re.Puede()
	if not ok then
		if K and K.Aviso then
			K.Aviso({ titulo = L["Reiniciar la mazmorra"], texto = L[MOTIVO[motivo] or MOTIVO.juego], icono = "ic-aviso", tono = "aviso", pedido = true })
		end
		return false, motivo
	end
	local bien = pcall(ResetInstances)
	return bien and true or false, bien and nil or "juego"
end

-- La línea de la hora (el límite del juego), si ya entraste a alguna.
local function lineaHora()
	local Cr = M.Crono
	if not (Cr and Cr.Estado) then return nil end
	local ok, e = pcall(Cr.Estado)
	if not ok or type(e) ~= "table" or not e.hora or e.hora == 0 then return nil end
	return format(L["Esta hora llevas %d de %d instancias."], e.hora, e.limite or 5)
end

local ultima -- el nombre de la última mazmorra que se ofreció (una vez por salida)

-- 1.8.8 (9, mazmorras): salir a la mitad no es acabar. Si tu vuelta sigue abierta con jefes vencidos y otros sin
-- vencer (Vuelta.lua, media hora para volver), el aviso lo dice con tu avance, porque reiniciar los borra: antes
-- ofrecía «reiníciala» como si ya hubieras terminado. -> texto | nil (nada a medias: el texto de siempre)
function Re.TextoAMedias()
	local Vu = M.Vuelta
	local v = Vu and Vu.Actual and Vu.Actual()
	if type(v) ~= "table" or type(v.key) ~= "string" then return nil end
	local n, total = Vu.Cuenta(v.key)
	n, total = tonumber(n), tonumber(total)
	if not (n and total and n > 0 and n < total) then return nil end
	local t = format(L["Tu vuelta sigue abierta: %d de %d jefes. Si vuelves pronto sigues donde ibas; si reinicias, empiezas de cero."], n, total)
	return t
end

function Re.AlSalir(nombre)
	if not encendido() or not (K and K.Aviso) then return nil end
	if not Re.Puede() then return nil end
	local t = Re.TextoAMedias()
		or nombre and format(L["Si vas a repetir %s, reiníciala: los enemigos y el botín vuelven."], nombre)
		or L["Si vas a repetir la mazmorra, reiníciala: los enemigos y el botín vuelven."]
	local h = lineaHora()
	if h then t = t .. " " .. h end
	return K.Aviso({
		id = "mazmorras.reiniciar", titulo = L["¿Reiniciar la mazmorra?"], texto = t, icono = "ic-mazmorra",
		tono = "acento", duracion = 15, prioridad = "util", caduca = 120,
		acciones = { { texto = L["Reiniciar"], alClic = function() Re.Reiniciar() end } },
	})
end

-- Saliste de una mazmorra de grupo (o de banda): se ofrece al llegar afuera.
local estaba -- nombre de la instancia de grupo donde estabas | false
N.Evento("PLAYER_ENTERING_WORLD", function()
	N.Una("mazmorras.reiniciar", 2, function()
		local si = dentro()
		if si then
			local nombre
			if GetInstanceInfo then
				local ok, n = pcall(GetInstanceInfo)
				nombre = ok and D.Legible(n) or nil
			end
			estaba = type(nombre) == "string" and nombre ~= "" and nombre or true
			mapaDeAdentro = mapaInstancia() -- 1.5.6 (B10)
			return
		end
		if estaba then
			local nombre = type(estaba) == "string" and estaba or nil
			estaba = false
			if ultima ~= nombre or nombre == nil then
				ultima = nombre
				N.FueraDeCombate("mazmorras.reiniciar", function() Re.AlSalir(nombre) end)
			end
		end
	end)
end)
-- Al entrar de nuevo, se puede volver a ofrecer al salir.
N.Evento("PLAYER_LEAVING_WORLD", function() if dentro() then ultima = nil end end)
