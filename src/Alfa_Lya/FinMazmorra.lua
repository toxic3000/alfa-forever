-- Alfa - Lya: el fin de la mazmorra (1.2.8). toxic3000 / La Jauría. GPL-3.0.
--
--   Al salir de una mazmorra de grupo, Lya te cuenta cómo te fue: el tiempo
--   adentro, cuántas veces caíste (PLAYER_DEAD adentro) y lo mejor que
--   sacaste (CHAT_MSG_LOOT, solo lo tuyo, de la calidad más alta). Lo festeja
--   y lo apunta en tu historia como «Última mazmorra» (TuHistoria.lua).
--   1.3.1: si caes y sales como espíritu (o te revives afuera con el ángel
--   y vuelves), la corrida sigue: se cierra cuando sales vivo. Mientras
--   estás adentro, una tarea del reloj apunta cada minuto que sigues ahí
--   («lya.finMazmorra»); afuera no corre.
--   La corrida se guarda por personaje (una recarga adentro no la pierde) y
--   cuenta hasta tu último minuto adentro (si te desconectas, no suma horas).
--   Una visita de menos de 3 minutos no cuenta. En las instancias, los textos
--   y nombres pueden ser secretos: lo que no se puede leer, no se lee.
--   lya.finMazmorra lo apaga.
--
--   Fm.Entrar()  Fm.Salir() -> bool   Fm.AlMorir()   Fm.AlBotin(texto, guid)
--   Fm.Resumen(r) -> texto   Fm.Linea(entrada) -> texto (para tu historia)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ID = M.ID

local type, tonumber, pcall, format, floor, max = type, tonumber, pcall, string.format, math.floor, math.max

local Fm = {}
M.FinMazmorra = Fm

local MINIMO = 180 -- segundos adentro para que cuente
local ADENTRO = 60  -- cada cuánto se apunta que sigues adentro

local function secreto(v) return issecretvalue ~= nil and type(v) ~= "nil" and issecretvalue(v) and true or false end
local function num(v) if secreto(v) then return nil end return tonumber(v) end
local function texto(v) if secreto(v) or type(v) ~= "string" or v == "" then return nil end return v end
local function reloj() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end

local function datos() return N.DatosPersonaje(ID) end

-- 1.3.1: muerto o espíritu (un valor secreto no se lee: cuenta como vivo).
local function muerto()
	if not UnitIsDeadOrGhost then return false end
	local ok, v = pcall(UnitIsDeadOrGhost, "player")
	return ok and not secreto(v) and v == true
end
Fm.Muerto = muerto

local function tipoInstancia()
	if not IsInInstance then return nil end
	local ok, dentro, tipo = pcall(IsInInstance)
	if not ok or secreto(dentro) or secreto(tipo) or dentro ~= true then return nil end
	return type(tipo) == "string" and tipo or "?"
end

local function laMazmorra()
	local nombre, id
	if GetInstanceInfo then
		local ok, n, _, _, _, _, _, _, i = pcall(GetInstanceInfo)
		if ok then nombre, id = texto(n), num(i) end
	end
	return nombre, id
end

local function tiempo(seg)
	local min = floor((tonumber(seg) or 0) / 60 + 0.5)
	if min < 60 then return format(L["%d min"], min) end
	return format(L["%d h %d min"], floor(min / 60), min % 60)
end

---------------------------------------------------------------------------
-- Lo que se cuenta
---------------------------------------------------------------------------
function Fm.Corrida() local r = datos().corrida return type(r) == "table" and r or nil end

function Fm.Entrar()
	local nombre, id = laMazmorra()
	local marca = tostring(id or nombre or "?")
	local r = Fm.Corrida()
	if r and r.marca == marca then
		r.ultimo = reloj() -- la misma (una recarga, o saliste a reparar y volviste)
		return r
	end
	if r then Fm.Salir() end
	r = { marca = marca, nombre = nombre, inicio = reloj(), ultimo = reloj(), muertes = 0 }
	datos().corrida = r
	-- (1.5.6, N7: «Tu primera mazmorra» se escribe al SALIR, Fm.Salir: al entrar ya
	-- hablan la tarjeta de Mazmorras y el anuncio, y la página de Lya era una voz más.)
	return r
end

-- Tu primera mazmorra, en tu historia (al salir; callada: el festejo es el de
-- «Tu primera mazmorra terminada», Festejos.lua, si te quedaste lo suficiente).
local function anotarPrimera(r)
	if not (M.Diario and M.Diario.Anotar) then return end
	local nombre = type(r) == "table" and r.nombre or nil
	if nombre then
		M.Diario.Anotar({ clave = "mazmorra", icono = "ic-mazmorra", t = "Tu primera mazmorra: %s", a = { nombre },
			l = "Entramos juntos a lo oscuro. Yo te cuido la espalda.", festejo = false })
	else
		M.Diario.Anotar({ clave = "mazmorra", icono = "ic-mazmorra", t = "Tu primera mazmorra",
			l = "Entramos juntos a lo oscuro. Yo te cuido la espalda.", festejo = false })
	end
end

-- 1.5.6 (N7): ¿la tarjeta de la vuelta de Mazmorras ya contó este final? (hace menos de 15 min)
local function finYaContado()
	local Mz = rawget(_G, "AlfaMazmorras")
	if not (type(Mz) == "table" and type(Mz.UltimoFin) == "function") then return false end
	local ok, f = pcall(Mz.UltimoFin)
	return ok and type(f) == "table" and (tonumber(f.hace) or math.huge) < 900 or false
end
Fm.FinYaContado = finYaContado

function Fm.AlMorir()
	local r = Fm.Corrida()
	if not r or tipoInstancia() ~= "party" then return end
	r.muertes = (tonumber(r.muertes) or 0) + 1
	r.ultimo = reloj()
end

-- La calidad de un objeto (su enlace): la del color del enlace (siempre viene),
-- o la del juego si el color no es uno conocido.
-- 1.5.7 (P3): también la de Forever («|cnIQ2:»), con el lector único de enlaces (Alfa_Nucleo/Enlaces.lua).
local COLOR = { ["9d9d9d"] = 0, ["ffffff"] = 1, ["1eff00"] = 2, ["0070dd"] = 3, ["a335ee"] = 4, ["ff8000"] = 5 }
local function calidad(enlace)
	if N.CalidadDeEnlace then
		local q = N.CalidadDeEnlace(enlace)
		if q then return q end
	end
	local iq = enlace:match("|cnIQ(%d+):")
	if iq then return tonumber(iq) end
	local hex = enlace:match("|c%x%x(%x%x%x%x%x%x)")
	if hex and COLOR[hex:lower()] then return COLOR[hex:lower()] end
	local id = tonumber(enlace:match("|Hitem:(%d+)"))
	local Ci = C_Item
	if id and Ci and Ci.GetItemQualityByID then
		local ok, q = pcall(Ci.GetItemQualityByID, id)
		if ok and num(q) then return num(q) end
	end
	if GetItemInfo then
		local ok, _, _, q = pcall(GetItemInfo, enlace)
		if ok and num(q) then return num(q) end
	end
	return nil
end

-- "Recibes botín: [x]." con el texto del juego (LOOT_ITEM_SELF y _MULTIPLE).
local function esMio(t, guid)
	local yo = texto(UnitGUID and UnitGUID("player"))
	guid = texto(guid)
	if guid and yo then return guid == yo end
	for _, patron in ipairs({ LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_SELF, LOOT_ITEM_PUSHED_SELF_MULTIPLE, LOOT_ITEM_PUSHED_SELF }) do
		if type(patron) == "string" and patron ~= "" then
			local inicio = patron:match("^(.-)%%")
			if inicio and inicio ~= "" and t:sub(1, #inicio) == inicio then return true end
		end
	end
	return false
end

function Fm.AlBotin(t, guid)
	local r = Fm.Corrida()
	t = texto(t)
	if not (r and t) or tipoInstancia() ~= "party" or not esMio(t, guid) then return end
	local enlace = (N.Enlace and N.Enlace(t)) or t:match("|c%x+|Hitem:.-|h.-|h|r") or t:match("|cn[%w_]+:|Hitem:.-|h.-|h|r")
	if not enlace then return end
	local q = calidad(enlace)
	if not q then return end
	if not r.botin or q > (tonumber(r.calidad) or -1) then
		r.botin, r.calidad = enlace, q
	end
end

---------------------------------------------------------------------------
-- El resumen
---------------------------------------------------------------------------
function Fm.Resumen(r)
	local dur = max(0, (tonumber(r.ultimo) or 0) - (tonumber(r.inicio) or 0))
	local partes = {}
	if r.nombre then
		partes[1] = format(L["¡Salimos de %s! %s adentro."], r.nombre, tiempo(dur))
	else
		partes[1] = format(L["¡Salimos de la mazmorra! %s adentro."], tiempo(dur))
	end
	local caidas = tonumber(r.muertes) or 0
	if caidas == 0 then
		partes[#partes + 1] = L["Y sin caer ni una vez. ¡Qué manada!"]
	elseif caidas == 1 then
		partes[#partes + 1] = L["Caíste una vez, pero saliste de pie."]
	else
		partes[#partes + 1] = format(L["Caíste %d veces, pero saliste de pie."], caidas)
	end
	if r.botin and (tonumber(r.calidad) or 0) >= 2 then
		partes[#partes + 1] = format(L["Lo mejor que sacaste: %s."], r.botin)
	end
	return table.concat(partes, " ")
end

-- Para tu historia: la línea de tu última mazmorra.
function Fm.Linea(e)
	local x = type(e.datos) == "table" and e.datos or {}
	local caidas = tonumber(x.muertes) or 0
	local t = format(caidas == 1 and L["%s adentro y %d caída."] or L["%s adentro y %d caídas."], tiempo(x.segundos), caidas)
	if type(x.botin) == "string" then t = t .. " " .. format(L["Lo mejor: %s."], x.botin) end
	return t
end

-- 1.5.7 (P4): la misma vuelta que cuenta Mazmorras (Alfa_Mazmorras/Vuelta.lua): el tiempo, tus
-- caídas y lo mejor que sacaste salen de ahí, así Lya y la tarjeta del final dicen lo mismo. Sin
-- Mazmorras (o de otra mazmorra), lo que Lya llevó. -> la corrida con eso | r
local function conMazmorras(r)
	local Mz = rawget(_G, "AlfaMazmorras")
	if not (type(Mz) == "table" and type(Mz.Vuelta) == "function") then return r end
	local ok, v = pcall(Mz.Vuelta)
	if not ok or type(v) ~= "table" or v.mapa == nil or tostring(v.mapa) ~= tostring(r.marca) then return r end
	-- (solo si esa vuelta es esta visita: una que empezó en una visita de antes —saliste a reparar y
	-- volviste— suma tiempo de afuera; entonces, lo de esta visita, como siempre)
	if tonumber(v.inicio) and tonumber(r.inicio) and v.inicio < r.inicio - 60 then return r end
	local x = {}
	for k, val in pairs(r) do x[k] = val end
	if tonumber(v.seg) and v.seg > 0 then x.inicio, x.ultimo = 0, v.seg end
	x.muertes = tonumber(v.muertes) or x.muertes
	if type(v.mejor) == "table" and v.mejor.link then x.botin, x.calidad = v.mejor.link, v.mejor.q end
	return x
end
Fm.ConMazmorras = conMazmorras

-- -> true si Lya contó el resumen (o lo dirá en cuanto pueda).
function Fm.Salir()
	local r = Fm.Corrida()
	if not r then return false end
	-- 1.3.1: liberaste el espíritu adentro (caíste el grupo): la corrida sigue;
	-- se retoma al volver a entrar (Fm.Entrar, por su marca) y se cierra al salir vivo.
	if muerto() then
		r.ultimo = reloj()
		return false
	end
	datos().corrida = nil
	r = conMazmorras(r)
	anotarPrimera(r) -- 1.5.6 (N7): al salir, no al entrar
	local dur = max(0, (tonumber(r.ultimo) or 0) - (tonumber(r.inicio) or 0))
	if dur < MINIMO then return false end
	-- 1.3.8: tu primera mazmorra terminada, una página de tu historia (Festejos.lua).
	if M.Festejos then pcall(M.Festejos.Mazmorra, r) end
	if M.Temporada and M.Temporada.Sumar then pcall(M.Temporada.Sumar, "mazmorras", 1) end -- 1.4.0 (11)
	if M.Diario then
		M.Diario.Anotar({ clave = "corrida", icono = "ic-mazmorra", reemplaza = true, festejo = false,
			t = r.nombre and "Última mazmorra: %s" or "Última mazmorra", a = r.nombre and { r.nombre } or nil,
			datos = { segundos = dur, muertes = tonumber(r.muertes) or 0,
				botin = (tonumber(r.calidad) or 0) >= 2 and r.botin or nil } })
	end
	if N.Get(ID, "finMazmorra") == false then return false end
	-- 1.5.6 (N7): si la tarjeta de la vuelta (Mazmorras, AlfaMazmorras.UltimoFin) ya
	-- contó el final, Lya no lo cuenta otra vez (salía 3 veces); queda en tu historia.
	if finYaContado() then return false end
	local Ce = M.Cerebro
	if not Ce then return false end
	local ok = Ce.Decir({ texto = Fm.Resumen(r), importante = true, aullar = true, segundos = 14, lineas = 5, ancho = 360 })
	return ok == true or ok == "espera"
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
-- Mientras estás adentro, cada minuto se apunta que sigues ahí (un solo
-- reloj, 1.2.9); afuera, la tarea no corre (1.3.1).
local function seguirAdentro()
	local r = Fm.Corrida()
	if r and tipoInstancia() == "party" then r.ultimo = reloj() end
end
local function vigilar()
	if tipoInstancia() == "party" then
		if not N.HayTarea("lya.finMazmorra") then N.Cada("lya.finMazmorra", ADENTRO, seguirAdentro) end
	else
		N.Quitar("lya.finMazmorra")
	end
end
Fm.Vigilar = vigilar

-- Afuera (o en otra clase de instancia) con una corrida: tras un respiro, el resumen.
-- (1.5.7: 4 s, uno después de Mazmorras: si al salir cuenta la vuelta como completa, la
-- tarjeta del final ya salió y Lya no la repite)
local function salirPronto()
	if not Fm.Corrida() then return end
	N.Despues(4, function()
		if tipoInstancia() == "party" then return end
		local ok, e = pcall(Fm.Salir)
		if not ok and geterrorhandler then geterrorhandler()(e) end
	end)
end

N.Evento("PLAYER_ENTERING_WORLD", function()
	local tipo = tipoInstancia()
	if tipo == "party" then
		Fm.Entrar()
	else
		salirPronto()
	end
	vigilar()
end)
-- 1.3.1: revivir afuera (el ángel, o una resurrección fuera de la mazmorra)
-- cierra la corrida que quedó abierta al caer.
N.Evento("PLAYER_UNGHOST", function() if tipoInstancia() ~= "party" then salirPronto() end end)
N.Evento("PLAYER_ALIVE", function() if tipoInstancia() ~= "party" then salirPronto() end end)
N.Evento("PLAYER_DEAD", function() Fm.AlMorir() end)
N.Evento("CHAT_MSG_LOOT", function(_, t, _, _, _, _, _, _, _, _, _, _, guid)
	local ok, e = pcall(Fm.AlBotin, t, guid)
	if not ok and geterrorhandler then geterrorhandler()(e) end
end)
