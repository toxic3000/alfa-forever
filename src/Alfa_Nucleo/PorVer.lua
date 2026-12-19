-- Alfa - Núcleo: lo que falta por ver, a su hora (1.8.3, mejora 47). toxic3000 / La Jauría. GPL-3.0.
--
-- /alfa confirmar tenía 8 cosas sin ver y casi todas esperaban a que te acordaras tú: «Desencanta tres cosas verdes»
-- no se cumple jugando normal. Aquí Alfa mira DÓNDE estás: si estás donde se ve lo que falta (dentro de una mazmorra,
-- con tu ventana de oficio abierta, en grupo), primero repasa lo que ya vio (`N.RevisarPorProbar`: lo marca sola si
-- ya está) y, si de verdad hace falta un clic o tu ojo, dice UNA línea callada, una sola vez por cosa.
--
--   PV.REGLAS[id] = { donde = fn -> true | false, aviso = texto, [alEstar = fn] }
--     donde     ¿estás donde se puede ver? (nunca en combate: no se llama)
--     alEstar   opcional: lo que Alfa mira sola al llegar ahí (puede llamar N.Probado)
--   PV.Revisar() -> cuántas líneas dijo (0 o 1: nunca dos juntas)     PV.Dichas() -> cuántas ya dijo en total
--
-- Nada de esto manda nada al chat de otros ni toca restringidas: es un renglón en TU chat, una vez, y se guarda en
-- N.Datos("confirmar").dicho[id]. Lo que ya se vio (o `solo`: se marca jugando) no vuelve a decirse.

local _, N = ...
local K = N.Kit
local L = K and K.L or N.Textos(N.EN)

local type, pairs, ipairs, pcall = type, pairs, ipairs, pcall

local PV = {}
N.PorVer = PV

local function enInstancia()
	if N.EnInstancia and N.EnInstancia() then return true end
	local ok, dentro = pcall(function() return IsInInstance and IsInInstance() end)
	return ok and dentro and true or false
end
local function enGrupo() return IsInGroup and IsInGroup() and true or false end
local function ventanaDe(nombre)
	local f = rawget(_G, nombre)
	return type(f) == "table" and f.IsShown and f:IsShown() and true or false
end

PV.REGLAS = {
	["mazmorras.plano"] = { donde = enInstancia,
		aviso = L["Estás en una mazmorra: aprieta M para ver el plano de Alfa y dime en /alfa confirmar si te sirvió."] },
	["comercio.desencantar"] = { donde = function() return ventanaDe("TradeSkillFrame") or ventanaDe("ProfessionsFrame") end,
		aviso = L["Con tu ventana de oficio abierta: desencanta tres cosas verdes o mejores y Alfa anota lo que sale."] },
	["rutas.pidesela"] = { donde = enGrupo,
		aviso = L["Vas en grupo: si alguien lleva una misión que tú puedes tomar, pídesela en Mis misiones (/alfa confirmar)."] },
	["curacion.tonos"] = { donde = function() return enGrupo() and GetNumGroupMembers and GetNumGroupMembers() >= 3 end,
		aviso = L["Vas en grupo: mira si distingues a cada quien por su color y dímelo en /alfa confirmar."] },
}

local function dicho()
	local d = N.Datos("confirmar")
	if type(d.dicho) ~= "table" then d.dicho = {} end
	return d.dicho
end

function PV.Dichas()
	local n = 0
	for _ in pairs(dicho()) do n = n + 1 end
	return n
end

function PV.Revisar()
	if InCombatLockdown and InCombatLockdown() then return 0 end
	if not (N.PuntosPorProbar and N.FaltaProbar) then return 0 end
	-- (calma: la línea sale solo si ya abriste /alfa confirmar alguna vez; sin eso, quien no prueba nada no recibe ni una línea)
	if N.Datos("confirmar").abierto ~= true then return 0 end
	if N.RevisarPorProbar then N.RevisarPorProbar() end -- lo que ya se vio se marca antes de decir nada
	local ya = dicho()
	for _, p in ipairs(N.PuntosPorProbar()) do
		local r = PV.REGLAS[p.id]
		if r and not ya[p.id] and not p.estado and p.aplica ~= false and N.FaltaProbar(p.id) then
			local ok, ahi = pcall(r.donde)
			if ok and ahi then
				if r.alEstar then N.Intentar("porVer." .. p.id, r.alEstar) end
				if N.FaltaProbar(p.id) then
					ya[p.id] = (time and time()) or 1
					if N.Imprimir then N.Imprimir(r.aviso) end
					return 1
				end
			end
		end
	end
	return 0
end

local FUERA = { fueraDeCombate = true }
local function luego() if N.Una then N.Una("confirmar.porVer", 8, PV.Revisar, FUERA) end end
if N.Evento then
	N.Evento("PLAYER_ENTERING_WORLD", luego)
	N.Evento("ZONE_CHANGED_NEW_AREA", luego)
	N.Evento("GROUP_ROSTER_UPDATE", luego)
	N.Evento("TRADE_SKILL_SHOW", luego)
end

