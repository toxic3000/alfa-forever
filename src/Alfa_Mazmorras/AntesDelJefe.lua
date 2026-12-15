-- Alfa - Mazmorras: antes de jalar a un jefe (1.4.3, mejoras 42 y 48).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Al apuntar a un jefe dentro de una mazmorra, fuera de combate:
--   * 42. Lya te dice, con su voz y en corto, lo que TE toca contra él (solo
--     los consejos de tu papel: tanque, cura o daño; Consejos/*.lua). Si no
--     hay consejos para tu papel, no dice nada (la línea en vivo ya da los de
--     todos). Una vez por jefe y por entrada. Sin Lya (o con lya apagada),
--     nada: no es un aviso más.
--   * 48. Si tanqueas o diriges el grupo, un aviso chico con dos botones
--     seguros: «Calavera» y «Cruz» (acción segura raidtarget con
--     action = "set": marcan a tu objetivo; 1.4.4: /tm era un interruptor
--     y le quitaba la marca si ya la tenía). SetRaidTarget es restringida (RaidMarkersDocumentation,
--     HasRestrictions): Alfa nunca marca solo, el clic es tuyo y lo hace el
--     juego, como Manada/Raro.lua. Apuntas a cada enemigo y lo marcas.
-- Nada en combate (ni se arma ni se dice); el jefe sale de los datos de la
-- mazmorra por el id del PNJ de tu objetivo (EnVivo.lua), nunca de su nombre
-- (en mazmorras puede ser secreto).
-- Ajustes mazmorras.lyaJefes (sí) y mazmorras.marcasJefe (sí).
--   Aj.Consejo(jefe, papel) -> texto | nil   Aj.Decir(key, jefe) -> true | false
--   Aj.Marcas(key, jefe) -> true | false     Aj.Olvidar()
-- 1.7.9 (72): yendo solo (Aj.Solo), el papel es "solo": de los consejos de todos y
-- de tanque, solo los que no hablan de tanque ni de grupo (Aj.ParaUno).
--   Aj.Solo() -> true si vas sin grupo   Aj.ParaUno(texto) -> true si sirve yendo solo

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pcall, format, rawget, tostring = type, ipairs, pcall, string.format, rawget, tostring

local Aj = {}
M.AntesDelJefe = Aj

local ID = D.ID
Aj.LETRAS = 120 -- un consejo más largo se queda en su primera frase

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function leer(v) return D.Legible(v) end
local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, v = pcall(fn, ...)
	if not ok then return nil end
	return leer(v)
end

local dichos, marcados = {}, {} -- key:jefe -> true (en esta entrada)

---------------------------------------------------------------------------
-- 1.7.9 (72): ¿vas solo?
---------------------------------------------------------------------------
Aj.ENTRANDO = 10 -- segundos tras entrar en que la lista del grupo todavía no llega
local entroEn = -1e9
local function reloj() return GetTime and GetTime() or 0 end
function Aj.Solo()
	if reloj() - entroEn < Aj.ENTRANDO then return false end
	local si = llamar(IsInGroup)
	if si then return false end
	local n = tonumber(llamar(GetNumGroupMembers)) or 0
	return n <= 1
end

-- Lo que habla de otros (tanque, grupo, quien cura...) no sirve yendo solo.
Aj.GRUPALES = { "tanque", "tanquea", "grupo", "sanador", "%f[%a]cura", "todos", "los demás", "compañer" }
function Aj.ParaUno(t)
	if type(t) ~= "string" then return false end
	local b = t:gsub("[A-Z]", string.lower)
	for _, p in ipairs(Aj.GRUPALES) do
		if b:find(p) then return false end
	end
	return true
end
-- ¿Este consejo es para ese papel? (solo: los de todos y de tanque que sirven para uno)
local function delPapel(c, papel)
	if papel == "solo" then return (not c.rol or c.rol == "tanque") and Aj.ParaUno(c[1]) end
	return c.rol == papel
end
local function papelAhora()
	if Aj.Solo() then return "solo" end
	return M.EnVivo and M.EnVivo.Papel and M.EnVivo.Papel() or "dano"
end
Aj.Papel = papelAhora

---------------------------------------------------------------------------
-- 42. La voz de Lya
---------------------------------------------------------------------------
local function corto(t)
	if type(t) ~= "string" then return nil end
	if #t <= Aj.LETRAS then return t end
	local primera = t:match("^(.-[%.!?])%s")
	if primera and #primera <= Aj.LETRAS then return primera end
	return t
end

-- El consejo de tu papel (solo el tuyo) con más peso (EnVivo.lua, Ev.Peso).
function Aj.Consejo(jefe, papel)
	local lista = type(jefe) == "table" and jefe.consejos or nil
	if type(lista) ~= "table" then return nil end
	local Ev = M.EnVivo
	local mejor, peso
	for _, c in ipairs(lista) do
		if type(c) == "table" and type(c[1]) == "string" and delPapel(c, papel) then
			local w = Ev and Ev.Peso and Ev.Peso(c[1]) or 0
			if not mejor or w > peso then mejor, peso = c, w end
		end
	end
	return mejor and corto(N.Traducir(mejor[1], mejor[2])) or nil
end

---------------------------------------------------------------------------
-- 1.4.5 (6): el consejo de un jefe para quien lo pida (el mapa de la
-- mazmorra al pasar el ratón por su pin, la brújula, Lya). Primero el de tu
-- papel; si no hay, el más importante para todos. Entero (no se corta).
--   Aj.ConsejoJefe(key, jefe, papel) -> texto, papel (el del consejo; nil si es para todos) | nil
--   jefe: la tabla de D.Jefes, o su id («11517»), su encuentro, su PNJ o su nombre.
---------------------------------------------------------------------------
local PAPELES = { tanque = true, cura = true, dano = true, solo = true }

local function buscarJefe(key, jefe)
	if type(jefe) == "table" then return jefe end
	if jefe == nil or type(key) ~= "string" then return nil end
	local s = tostring(jefe)
	local bajo = s:lower()
	local jefes = D.Jefes(key) or {}
	for _, j in ipairs(jefes) do
		if j.id == s or j.encuentro == jefe or j.npc == jefe or tostring(j.encuentro) == s or tostring(j.npc) == s
			or (type(j.nombre) == "string" and j.nombre:lower() == bajo) then return j end
	end
	-- 1.5.6 (B6): Lya (Lya/Jefes.lua) pregunta por el número del jefe en la mazmorra
	-- («el 2 de 7»); antes no se encontraba y ella daba un consejo de plantilla.
	local n = tonumber(jefe)
	if n and n >= 1 and n <= #jefes and n == math.floor(n) then
		for _, j in ipairs(jefes) do
			if j.indice == n then return j end
		end
	end
	return nil
end
Aj.BuscarJefe = buscarJefe

function Aj.ConsejoJefe(key, jefe, papel)
	jefe = buscarJefe(key, jefe)
	local lista = type(jefe) == "table" and jefe.consejos or nil
	if type(lista) ~= "table" then return nil end
	if not PAPELES[papel or ""] then papel = M.EnVivo and M.EnVivo.Papel and M.EnVivo.Papel() or "dano" end
	local Ev = M.EnVivo
	local mio, pMio, todos, pTodos
	for _, c in ipairs(lista) do
		if type(c) == "table" and type(c[1]) == "string" then
			local w = Ev and Ev.Peso and Ev.Peso(c[1]) or 0
			if delPapel(c, papel) then
				if not mio or w > pMio then mio, pMio = c, w end
			elseif not c.rol and papel ~= "solo" then
				if not todos or w > pTodos then todos, pTodos = c, w end
			end
		end
	end
	if mio then return N.Traducir(mio[1], mio[2]), papel end
	if todos then return N.Traducir(todos[1], todos[2]), nil end
	return nil
end

-- 1.5.6 (B6): ¿Lya ya lo dijo hace poco? (su «Ahora sigue X» de Lya/Jefes.lua usa este mismo
-- consejo: no se repite al apuntarle).
Aj.RECIENTE = 10 -- minutos
local function minutos(hhmm)
	local h, m = tostring(hhmm or ""):match("^(%d+):(%d+)")
	return h and (tonumber(h) * 60 + tonumber(m)) or nil
end
local function yaLoDijo(c)
	local Lya = rawget(_G, "AlfaLya")
	if type(Lya) ~= "table" or type(Lya.Historial) ~= "function" then return false end
	local ok, h = pcall(Lya.Historial, 6)
	if not ok or type(h) ~= "table" then return false end
	local ahora = minutos(date and date("%H:%M"))
	for _, x in ipairs(h) do
		local t = type(x) == "table" and x.texto
		local cuando = type(x) == "table" and minutos(x.hora) or nil
		if type(t) == "string" and t:find(c, 1, true) and ahora and cuando and (ahora - cuando) % 1440 <= Aj.RECIENTE then return true end
	end
	return false
end

-- 1.5.6 (B6): el consejo de verdad, dentro de la mazmorra. Antes nunca salía: Lya no habla
-- dentro de una instancia salvo que se lo pidan con enMazmorra, y además quedaba «dicho»
-- aunque ella no dijera nada. Ahora va con enMazmorra (Lya/Cerebro.lua lo deja pasar) y
-- solo queda dicho si habló: si no pudo, se intenta la próxima vez que le apuntes.
function Aj.Decir(key, jefe)
	if N.Get(ID, "lyaJefes") == false or enCombate() or type(jefe) ~= "table" then return false end
	local llave = tostring(key) .. ":" .. tostring(jefe.id or jefe.nombre)
	if dichos[llave] then return false end
	local Lya = rawget(_G, "AlfaLya")
	if type(Lya) ~= "table" or type(Lya.Decir) ~= "function" then return false end
	local papel = papelAhora()
	local c = Aj.Consejo(jefe, papel)
	if not c then return false end
	if yaLoDijo(c) then dichos[llave] = true return false end
	local nombre = type(jefe.nombre) == "string" and jefe.nombre or L["Este jefe"]
	local ok, dijo = pcall(Lya.Decir, format(L["%s: %s"], nombre, c), { id = "mazmorras.jefe", enMazmorra = true, cara = "atenta" })
	local hablo = ok and dijo ~= false and dijo ~= nil
	if hablo then dichos[llave] = true end
	return hablo
end

---------------------------------------------------------------------------
-- 48. Calavera y cruz (botones seguros)
---------------------------------------------------------------------------
Aj.CALAVERA, Aj.CRUZ = 8, 7

local function papel() return M.EnVivo and M.EnVivo.Papel and M.EnVivo.Papel() or "dano" end

-- ¿Te toca marcar? En grupo, si tanqueas o diriges; en banda, líder o ayudante.
function Aj.TeToca()
	if not llamar(IsInGroup) then return false end
	if llamar(IsInRaid) then
		return (llamar(UnitIsGroupLeader, "player") or llamar(UnitIsGroupAssistant, "player")) and true or false
	end
	return papel() == "tanque" or llamar(UnitIsGroupLeader, "player") == true
end

function Aj.Macro(marca) return "/tm " .. tostring(marca) end
-- 1.4.4: «/tm 8» quita la calavera si tu objetivo ya la tiene (es un
-- interruptor). La acción segura raidtarget con action = "set" solo la pone
-- (SecureTemplates.lua, SECURE_ACTIONS.raidtarget).
function Aj.Seguro(marca) return { type = "raidtarget", unit = "target", marker = marca, action = "set" } end

-- 1.5.7 (P7): una vez por vuelta (el primer jefe al que apuntas), no en cada jefe: los botones
-- son los mismos. Se recuerda en la vuelta (Vuelta.lua: v.marcas), así un /reload no lo repite
-- y la vuelta siguiente lo vuelve a ofrecer.
function Aj.Marcas(key, jefe)
	if N.Get(ID, "marcasJefe") == false or enCombate() or type(jefe) ~= "table" then return false end
	if not Aj.TeToca() then return false end
	local Vu = M.Vuelta
	local v = Vu and Vu.Abierta and Vu.Abierta(key) or nil
	if v and v.marcas then return false end
	local llave = v and "vuelta" or (tostring(key) .. ":" .. tostring(jefe.id or jefe.nombre))
	if not v and marcados[llave] then return false end
	marcados[llave] = true
	if v then v.marcas = true end
	local como = function() N.Imprimir(L["Para marcar: clic derecho en el retrato de tu objetivo y elige la marca."]) end
	K.Aviso({ id = "mazmorras.marcas", icono = "ic-mazmorra", tono = "acento", duracion = 15, prioridad = 3, agrupar = false,
		titulo = format(L["Marcas para %s"], type(jefe.nombre) == "string" and jefe.nombre or L["el jefe"]),
		texto = L["Apunta a cada enemigo y márcalo: la calavera cae primero, la cruz después."],
		acciones = {
			{ texto = L["Calavera"], seguro = Aj.Seguro(Aj.CALAVERA), alClic = como },
			{ texto = L["Cruz"], seguro = Aj.Seguro(Aj.CRUZ), alClic = como },
		} })
	return true
end

function Aj.Olvidar() dichos, marcados = {}, {} end

---------------------------------------------------------------------------
-- Al apuntar a un jefe (fuera de combate)
---------------------------------------------------------------------------
function Aj.AlObjetivo()
	if enCombate() then return end
	local Ev = M.EnVivo
	local actual = Ev and Ev.Actual and Ev.Actual()
	if type(actual) ~= "table" or type(actual.porNpc) ~= "table" then return end
	local npc = Ev.NpcDe and Ev.NpcDe(UnitGUID and UnitGUID("target"))
	local jefe = npc and actual.porNpc[npc]
	if not jefe or (D.Vencido and D.Vencido(actual.key, jefe.id)) then return end
	pcall(Aj.Decir, actual.key, jefe)
	pcall(Aj.Marcas, actual.key, jefe)
end

N.Evento("PLAYER_TARGET_CHANGED", function() pcall(Aj.AlObjetivo) end)
N.Evento("PLAYER_ENTERING_WORLD", function() entroEn = reloj() Aj.Olvidar() end)

-- 1.4.5 (6): para otros módulos (Lya, mejora 75 de la 1.4.3) y el mapa.
-- key: la mazmorra (de fábrica, en la que estás); papel: "tanque" | "cura" | "dano" | "solo" (de fábrica, el tuyo).
AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.ConsejoJefe = function(key, jefe, papel)
	local ok, texto, de = pcall(Aj.ConsejoJefe, key or D.MazmorraActual(), jefe, papel)
	if not ok then return nil end
	return texto, de
end
