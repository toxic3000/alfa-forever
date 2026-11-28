-- Alfa - Lya: tu descanso (1.4.3, 79). toxic3000 / La Jauría. GPL-3.0.
--
--   El descanso del juego (la experiencia descansada: lo que cazas da el
--   doble) se junta en una posada o en una ciudad. Lya te lo cuenta en tres
--   momentos, una vez cada uno, sin insistir:
--     * al entrar, si traes descanso para medio nivel o más: que lo aproveches;
--     * cuando se te acaba jugando (con 45 minutos de sesión o más, fuera de
--       una posada): que al salir lo hagas en una posada, con «Llévame a la
--       posada» (AlfaCerca.Ir("innkeeper"), la más cercana);
--     * en una posada, cuando ya está lleno (150 % de un nivel): ¡a cazar!
--   Nada en combate ni en instancias (lo cuida Cerebro). En el nivel máximo,
--   nada. Ajuste lya.descanso (de fábrica, sí). /alfa lya descanso: cómo vas.
--
--   De.Leer() -> { pct (0-150, de un nivel), lleno, descansando, nivel } | nil
--   De.Revisar() -> true si habló (el latido de Lya)   De.Contar() (pedido)

local ADDON, M = ...
local N = AlfaNucleo
local A = N.A
local L = M.L
local ID = M.ID

local type, tonumber, pcall, rawget, format, floor = type, tonumber, pcall, rawget, string.format, math.floor

local De = {}
M.Descanso = De

A.RegisterDefaults(ID, { descanso = true })

local NIVEL_MAX = 60
local MEDIO = 50          -- % de un nivel que ya vale la pena contar
local SESION = 45 * 60    -- s de juego antes de «se te acabó»
local LLENO = 150

local function reloj() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end
local function num(v) if issecretvalue and issecretvalue(v) then return nil end return tonumber(v) end
local function si(v) if issecretvalue and issecretvalue(v) then return false end return v == true end
local function encendido() return N.Get(ID, "descanso") ~= false end

function De.Leer()
	local nivel = num(UnitLevel and UnitLevel("player"))
	if not nivel or nivel >= NIVEL_MAX then return nil end
	local max = num(UnitXPMax and UnitXPMax("player"))
	if not max or max <= 0 then return nil end
	local desc = num(GetXPExhaustion and GetXPExhaustion()) or 0
	local pct = floor(desc / max * 100 + 0.5)
	local descansando = false
	if IsResting then
		local ok, r = pcall(IsResting)
		descansando = ok and si(r)
	end
	return { pct = pct, lleno = pct >= LLENO - 1, descansando = descansando, nivel = nivel }
end

-- Lo de esta sesión (cada aviso, una vez): inicio, tenía, dichos.
local sesion = { inicio = reloj(), tenia = nil, dicho = {} }
function De.Reiniciar(t) sesion = { inicio = t or reloj(), tenia = nil, dicho = {} } end -- (para el banco)

local function posada()
	local Cerca = rawget(_G, "AlfaCerca")
	if type(Cerca) == "table" and type(Cerca.Ir) == "function" then return Cerca end
	return nil
end

local function irPosada()
	local Cerca = posada()
	if Cerca then pcall(Cerca.Ir, "innkeeper") end
end

local function lineaPosada()
	local Cerca = posada()
	if not (Cerca and type(Cerca.Texto) == "function") then return nil end
	local ok, t = pcall(Cerca.Texto, "innkeeper")
	if ok and type(t) == "string" and t ~= "" then return format(L["La más cercana: %s."], t) end
	return nil
end

local function decir(clave, texto, acciones, pedido)
	local Ce = M.Cerebro
	if not (Ce and Ce.Decir) then return false end
	local ok = Ce.Decir({ texto = texto, pedido = pedido, acciones = acciones, cara = "normal", segundos = 12, lineas = 4, ancho = 340,
		alDecir = function() if clave then sesion.dicho[clave] = true end end })
	if ok == true and clave then sesion.dicho[clave] = true end
	return ok == true
end

function De.Revisar()
	if not encendido() then return false end
	local d = De.Leer()
	if not d then return false end
	if sesion.tenia == nil then sesion.tenia = d.pct end
	if d.pct > 0 then sesion.tenia = math.max(sesion.tenia, d.pct) end
	-- Al entrar: traes descanso.
	if not sesion.dicho.traes and sesion.tenia >= MEDIO and d.pct >= MEDIO and not d.descansando then
		return decir("traes", format(L["Traes descanso para el %d %% de un nivel: lo que cacemos da el doble hasta gastarlo. ¡A aprovecharlo!"], d.pct))
	end
	-- Se acabó jugando.
	if not sesion.dicho.acabo and (sesion.tenia or 0) > 0 and d.pct <= 0 and not d.descansando
		and reloj() - sesion.inicio >= SESION then
		local t = L["Se te acabó el descanso. Cuando vayas a salir, hazlo en una posada o en una ciudad: así la próxima vez cazamos al doble."]
		local cerca = lineaPosada()
		if cerca then t = t .. " " .. cerca end
		local acc = posada() and { { texto = L["Llévame a la posada"], fn = irPosada } } or nil
		return decir("acabo", t, acc)
	end
	-- Lleno en la posada.
	if d.lleno and d.descansando then
		local db = N.DatosPersonaje(ID)
		local hoy = date and date("%Y-%m-%d") or "?"
		if db.descansoLleno ~= hoy and not sesion.dicho.lleno then
			local ok = decir("lleno", L["Tu descanso ya está lleno: más no cabe. ¡Vámonos a cazar!"])
			if ok then db.descansoLleno = hoy end
			return ok
		end
	end
	return false
end

-- Lo que pides: cómo vas.
function De.Contar()
	local d = De.Leer()
	local t
	if not d then
		t = L["En el nivel máximo ya no hace falta descansar para cazar al doble. ¡Tú ya llegaste!"]
	elseif d.pct <= 0 then
		t = L["Ahora no traes descanso. Se junta solo mientras estás en una posada o en una ciudad, aunque salgas del juego."]
		local cerca = lineaPosada()
		if cerca then t = t .. " " .. cerca end
	elseif d.lleno then
		t = L["Tu descanso está lleno: lo que cacemos da el doble por un buen rato."]
	else
		t = format(L["Traes descanso para el %d %% de un nivel. Lo que cacemos da el doble hasta gastarlo."], d.pct)
	end
	local acc = (d and d.pct < LLENO and posada()) and { { texto = L["Llévame a la posada"], fn = irPosada } } or nil
	return decir(nil, t, acc, true)
end

local Ce = M.Cerebro
if Ce and Ce.EnLatido then Ce.EnLatido("descanso", De.Revisar) end
if Ce and Ce.Comandos then Ce.Comandos.descanso = function() De.Contar() end end
