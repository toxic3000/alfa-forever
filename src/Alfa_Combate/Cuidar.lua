-- Alfa - Combate: «¡Va por tu curandero!» para el tanque (1.4.3, mejora 45).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Si tanqueas en grupo y un enemigo suelto se va contra quien cura, un aviso
-- rojo breve en el centro: «¡Va por Aullido!» y «Jálalo de vuelta». Así no
-- tienes que mirar los marcos de tu grupo en plena pelea.
-- De dónde sale: UnitThreatSituation(curandero) (sin segundo argumento: su
-- estado contra cualquier enemigo; 2 o 3 = un enemigo lo está atacando).
-- Quién cura: el papel del grupo (HEALER); sin papeles, las clases que curan
-- con maná como poder (un druida en forma de gato no cuenta).
-- Reglas:
--   * Solo en combate, en grupo y si tanqueas (Amenaza.lua, Am.Papel()).
--   * Ligero: un reloj de medio segundo (N.Cada) que solo corre en combate y
--     se quita al terminar; 1 a 4 preguntas al juego por vuelta.
--   * Valores secretos (en mazmorras el juego puede ocultarlos): si el estado
--     no se puede leer, no se avisa; un nombre secreto sale como «tu curandero».
--   * El aviso no tiene ratón (no atrapa clics) y se va solo; el mismo
--     curandero, como mucho una vez cada Cu.ENTRE s.
-- Ajuste combate.cuidarCura (sí).
--   Cu.Curanderos() -> { { unidad, nombre } }   Cu.Revisar() -> nombre | nil
--   Cu.Avisar(nombre)   Cu.Marco()

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local Cu = {}
M.Cuidar = Cu

local type, ipairs, pcall, tostring, format = type, ipairs, pcall, tostring, string.format

M.AJUSTES.cuidarCura = true

Cu.CADA = 0.5      -- s entre revisiones (solo en combate)
Cu.ENTRE = 5       -- s entre dos avisos por el mismo curandero
Cu.A_LA_VISTA = 2  -- s del aviso en pantalla

local CURAN = { PRIEST = true, DRUID = true, SHAMAN = true, PALADIN = true }

local function leer(fn, ...)
	if type(fn) ~= "function" then return nil end
	return M.Legible(M.Llamar(fn, ...))
end

local function activo()
	if not M.Opt("cuidarCura") then return false end
	if not (IsInGroup and IsInGroup()) then return false end
	return M.Amenaza and M.Amenaza.Papel() == "tanque" or false
end

-- Las unidades de tu grupo (sin ti). En banda, los de tu grupo de 5 no se
-- distinguen: se miran todos (como mucho 40 preguntas: aún ligero).
local function unidades()
	local out = {}
	if IsInRaid and IsInRaid() then
		local n = leer(GetNumGroupMembers) or 0
		for i = 1, math.min(40, type(n) == "number" and n or 0) do
			local u = "raid" .. i
			if leer(UnitIsUnit, u, "player") ~= true then out[#out + 1] = u end
		end
	else
		for i = 1, 4 do out[#out + 1] = "party" .. i end
	end
	return out
end

function Cu.Curanderos()
	local porRol, porClase, hayRoles = {}, {}, false
	for _, u in ipairs(unidades()) do
		if leer(UnitExists, u) == true then
			local rol = leer(UnitGroupRolesAssigned, u)
			if type(rol) == "string" and rol ~= "NONE" then hayRoles = true end
			local nombre = leer(UnitName, u)
			local d = { unidad = u, nombre = type(nombre) == "string" and nombre ~= "" and nombre or nil }
			if rol == "HEALER" then porRol[#porRol + 1] = d end
			local ok, _, clase = pcall(UnitClass, u)
			clase = ok and M.Legible(clase) or nil
			if clase and CURAN[clase] and leer(UnitPowerType, u) == 0 then porClase[#porClase + 1] = d end
		end
	end
	return hayRoles and porRol or porClase
end

---------------------------------------------------------------------------
-- El aviso (sin ratón)
---------------------------------------------------------------------------
-- 1.5.6 (N5): su lugar fijo en la columna del centro, justo arriba del aviso
-- para cortar (CENTER 0, 200): antes caía encima de él. Se mueve con el Kit
-- (K.Movible, «Acomodar la pantalla» y Mayús+arrastre); se arma al conectar
-- para poder moverlo antes del primer aviso.
Cu.PUNTO = { "CENTER", "CENTER", 0, 262 }
Cu.TAM = { 340, 60 }

local f
local function crear()
	if f then return f end
	f = CreateFrame("Frame", "AlfaCombateCuidar", K.Raiz())
	f:SetSize(Cu.TAM[1], Cu.TAM[2])
	f:SetPoint(Cu.PUNTO[1], UIParent, Cu.PUNTO[2], Cu.PUNTO[3], Cu.PUNTO[4])
	f:SetFrameStrata("HIGH")
	f:EnableMouse(false)
	f.Texto = K.Texto(f, "cifra", "peligro")
	f.Texto:SetJustifyH("CENTER")
	f.Texto:SetPoint("TOP", f, "TOP", 0, -4)
	f.Nota = K.Texto(f, "pequeno", "textoSuave")
	f.Nota:SetJustifyH("CENTER")
	f.Nota:SetPoint("TOP", f.Texto, "BOTTOM", 0, -4)
	f:Hide()
	if K.Movible then
		K.Movible(f, "cuidar", { nombre = L["«¡Va por tu curandero!»"], orden = 61, tam = { Cu.TAM[1], Cu.TAM[2] },
			muestra = L["Aquí sale «¡Va por tu curandero!»."] })
	end
	return f
end
Cu.Crear = crear

function Cu.Avisar(nombre)
	crear()
	K.Escribir(f.Texto, nombre and format(L["¡Va por %s!"], nombre) or L["¡Va por tu curandero!"])
	K.Escribir(f.Nota, L["Un enemigo suelto ataca a quien cura: jálalo de vuelta."])
	f:SetAlpha(1)
	f:Show()
	if M.Opt("amenazaSonido") then M.Sonar("RAID_WARNING", 8959) end
	N.Una("combate.cuidarOcultar", Cu.A_LA_VISTA, function() if f then f:Hide() end end)
	return true
end

function Cu.Marco() return f end

---------------------------------------------------------------------------
-- Revisar (solo en combate)
---------------------------------------------------------------------------
local ultimo = {} -- unidad -> GetTime() del último aviso

function Cu.Revisar()
	if not activo() then return nil end
	local ahora = GetTime()
	for _, d in ipairs(Cu.Curanderos()) do
		-- Lo secreto primero: si no se puede leer, no se compara ni se avisa.
		local st = leer(UnitThreatSituation, d.unidad)
		if type(st) == "number" and st >= 2 and leer(UnitIsDeadOrGhost, d.unidad) ~= true then
			if not ultimo[d.unidad] or ahora - ultimo[d.unidad] >= Cu.ENTRE then
				ultimo[d.unidad] = ahora
				Cu.Avisar(d.nombre)
				return d.nombre or L["tu curandero"]
			end
		end
	end
	return nil
end

local function empezar()
	if not activo() then return end
	if not N.HayTarea("combate.cuidar") then
		N.Cada("combate.cuidar", Cu.CADA, function() K.Llamar(Cu.Revisar) end)
	end
end
local function terminar()
	if N.HayTarea("combate.cuidar") then N.Quitar("combate.cuidar") end
	ultimo = {}
	if f then f:Hide() end
end
Cu.Empezar, Cu.Terminar = empezar, terminar

N.Evento("PLAYER_REGEN_DISABLED", function() K.Llamar(empezar) end)
N.Evento("PLAYER_REGEN_ENABLED", function() K.Llamar(terminar) end)

N.AlConectar(function()
	K.Llamar(crear)
	M.Ensenar({ id = "combate.cuidar", icono = "ic-manada",
		pregunta = L["¿Cómo sé si un enemigo va por el curandero?"],
		respuesta = L["Si tanqueas en grupo, Alfa te avisa en el centro de la pantalla cuando un enemigo suelto ataca a quien cura, para que lo jales de vuelta."] })
end)
