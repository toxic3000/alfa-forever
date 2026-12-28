-- Alfa - Núcleo: preguntas calladas al juego, para lo que viene después (1.9.4, punto 9). toxic3000 / La Jauría. GPL-3.0.
--
-- Varias mejoras dependen de lo que Forever deje leer, y el banco solo sabe lo que se supone. Aquí se pregunta jugando,
-- sin avisos ni ventanas, y lo que conteste queda en N.Datos("sondas").s194, en /alfa confirmar y en tools/leer_juego.py:
--   nucleo.vida     ¿tu propia vida (UnitHealth, UnitHealthPercent) se puede leer fuera de pelea, en pelea y en pelea dentro de
--                   una mazmorra?
--   nucleo.curva    con la vida en secreto, ¿una textura acepta la opacidad que da una curva del juego? (UnitHealthPercent con
--                   curva y SetAlpha.) Se sabe si la ACEPTÓ (su opacidad pasa a ser secreta); cómo se ve solo lo dice el ojo.
--   nucleo.actitud  en pelea, ¿se lee tu actitud (GetBonusBarOffset) y contesta C_Spell.IsSpellUsable de una habilidad que pide
--                   otra? Solo guerrero.
--   nucleo.pideGrupo  ¿se pide grupo para mazmorras en los canales del chat? Solo cuenta mensajes por canal: ni quién ni qué.
--                   Un canal que armó alguien se cuenta como «propio», sin su nombre.
--   nucleo.quintaBolsa  ¿la quinta ranura lleva una bolsa normal? Solo se sabe si ya hay una puesta: el juego no lo dice de otra
--                   forma sin intentar ponerla, y Alfa no intenta nada.
-- Y lo de la 1.9.3 que nadie ha jugado: la tanda, tu meta y el peligro que eliges (se marcan solos con lo guardado; no piden nada).
--
-- Costo: una mirada a los ESPERA s de empezar o acabar una pelea, TOPE por sitio y sesión; el chat, una suma por mensaje. Nada
-- por cuadro. Todo pasa primero por N.Secreto; una función que no exista se anota como «sin respuesta» y no pasa nada más.
--
--   N.Sondas194.Datos() -> lo guardado      N.Sondas194.Mirar(donde)   donde = "fuera" | "pelea" | "dentro"
--   N.Sondas194.Oir(texto, tipoCanal, nombreCanal)                     N.Sondas194.PideGrupo(texto) -> bool
--   N.Sondas194.Bolsa() -> "normal" | "componentes" | "vacia" | nil

local _, N = ...
local L = N.Kit and N.Kit.L or N.Textos(N.EN)
local type, pairs, ipairs, pcall, rawget, tostring, format, abs = type, pairs, ipairs, pcall, rawget, tostring, string.format, math.abs

local So = {}
N.Sondas194 = So

So.ESPERA = 3       -- s después de empezar o acabar una pelea
So.TOPE = 40        -- miradas por sitio en una sesión
So.BASTAN = 5       -- miradas para contestar
So.CANALES = 12     -- canales distintos que se cuentan; los demás, «otros»
So.PEDIDOS = 5      -- mensajes pidiendo grupo para decir que sí...
So.MENSAJES = 500   -- ...y mensajes oídos para decir que no

-- La habilidad y la actitud que pide (1 batalla, 2 defensiva, 3 rabiosa: la barra que pone el juego).
So.HABILIDADES = { { 7384, 1 }, { 100, 1 }, { 6572, 2 }, { 355, 2 }, { 6552, 3 }, { 1680, 3 }, { 20252, 3 } }

local secreto = N.Secreto
local function enPelea() return InCombatLockdown and InCombatLockdown() and true or false end
local function sub(t, k)
	if type(t[k]) ~= "table" then t[k] = {} end
	return t[k]
end
local function mas(t, k) t[k] = (N.LeerNumero(t[k]) or 0) + 1 end
local function n(t, k) return type(t) == "table" and N.LeerNumero(t[k]) or 0 end

function So.Datos()
	local s = sub(N.Datos("sondas"), "s194")
	s.v = tostring(N.version or "dev"):match("^(%d+%.%d+%.%d+)") or tostring(N.version or "dev")
	return s
end

-- "l" se puede leer, "s" en secreto, "n" sin respuesta (no existe, falla o no da nada); y el valor
local function preguntar(fn, ...)
	if type(fn) ~= "function" then return "n" end
	local ok, v, w = pcall(fn, ...)
	if not ok then return "n" end
	if secreto(v) then return "s", v, w end
	if v == nil then return "n" end
	return "l", v, w
end

---------------------------------------------------------------------------
-- Tu vida
---------------------------------------------------------------------------
local VIDA = { "UnitHealth", "UnitHealthMax", "UnitHealthPercent" }
local function mirarVida(s, donde)
	local t = sub(sub(s, "vida"), donde)
	for _, f in ipairs(VIDA) do
		mas(sub(t, f), (preguntar(rawget(_G, f), "player")))
	end
end

---------------------------------------------------------------------------
-- La curva: una textura que nunca se ve, en un marco escondido
---------------------------------------------------------------------------
local curva, textura
local function armarCurva()
	if curva ~= nil or enPelea() then return end
	curva = false
	local CU = rawget(_G, "C_CurveUtil")
	if type(CU) ~= "table" or type(CU.CreateCurve) ~= "function" then return end
	local ok, c = pcall(CU.CreateCurve)
	if not (ok and c) then return end
	-- (nunca 1, que es la opacidad de fábrica: así se nota si el juego no la puso. Sirve con la vida de 0 a 1 y de 0 a 100)
	if not pcall(function() c:AddPoint(0, 0.25) c:AddPoint(100, 0.75) end) then return end
	local f = CreateFrame("Frame")
	f:Hide()
	textura = f:CreateTexture()
	curva = c
end

-- a: la aceptó en secreto; l: la vida se leía y la puso bien; i: no le hizo caso; e: tronó; n: no hay con qué
local function mirarCurva(s, donde)
	if donde == "fuera" then armarCurva() end
	if curva == nil then return end
	local t = sub(s, "curva")
	if not curva then return mas(t, "n") end
	local e, v = preguntar(rawget(_G, "UnitHealthPercent"), "player", true, curva)
	if e == "n" then return mas(t, "n") end
	if not pcall(textura.SetAlpha, textura, v) then return mas(t, "e") end
	local ea, a = preguntar(textura.GetAlpha, textura)
	if e == "s" then return mas(t, ea == "s" and "a" or "i") end
	a, v = N.LeerNumero(a), N.LeerNumero(v)
	if ea == "s" or (a and v and abs(a - v) < 0.02) then mas(t, "l") else mas(t, "i") end
end

---------------------------------------------------------------------------
-- La actitud
---------------------------------------------------------------------------
local function guerrero()
	local _, _, clase = preguntar(rawget(_G, "UnitClass"), "player")
	return not secreto(clase) and clase == "WARRIOR"
end
local function mirarActitud(s)
	if not guerrero() then return end
	local t = sub(s, "actitud")
	local CA, CS, Cl = rawget(_G, "C_ActionBar"), rawget(_G, "C_Spell"), N.Cliente
	local e, forma = preguntar(type(CA) == "table" and CA.GetBonusBarOffset or rawget(_G, "GetBonusBarOffset"))
	mas(sub(t, "forma"), e)
	forma = e == "l" and N.LeerNumero(forma) or nil
	if not forma or forma < 1 then return end
	local usable = type(CS) == "table" and CS.IsSpellUsable
	for _, h in ipairs(So.HABILIDADES) do
		if h[2] ~= forma and Cl and Cl.HechizoDelJugador and Cl.HechizoDelJugador(h[1]) then
			local eu, si, falta = preguntar(usable, h[1])
			-- (si: «se puede»; ira: «te falta ira»; no: «no se puede»)
			local que = eu
			if eu == "l" then que = si == true and "si" or (N.Si(falta) and "ira" or "no") end
			mas(sub(t, "otra"), que)
			mas(sub(sub(t, "h"), tostring(h[1])), que)
		end
	end
end

---------------------------------------------------------------------------
-- El chat: ¿se pide grupo para mazmorras?
---------------------------------------------------------------------------
local function lista(s)
	local t = {}
	for p in s:gmatch("%S+") do t[p] = true end
	return t
end
local PIDE = lista("lfg lfm lf busco buscamos busca falta faltan necesito necesitamos need tank tanque heal healer healers procuro")
local MAZMORRA = lista("rfc wc dm vc sfk bfd stockades stocks gnomer gnomeregan rfk rfd sm uld ulda uldaman zf mara maraudon brd lbrs ubrs strat stratholme "
	.. "scholo scholomance zulfarrak deadmines mazmorra mazmorras dungeon dungeons masmorra monasterio monastery escarlata scarlet minas")
function So.PideGrupo(texto)
	if secreto(texto) or type(texto) ~= "string" then return false end
	local pide, donde = false, false
	for p in texto:lower():gsub("'", ""):gmatch("%w+") do
		if PIDE[p] or p:find("^lf%d+m?$") then pide = true end
		if MAZMORRA[p] then donde = true end
		if pide and donde then return true end
	end
	return false
end

-- tipoCanal: el número que el juego da a sus canales (0: uno que armó alguien)
function So.Oir(texto, tipoCanal, nombreCanal)
	local c = sub(So.Datos(), "chat")
	if secreto(texto) then return mas(c, "s") end
	local clave = "propio"
	if (N.LeerNumero(tipoCanal) or 0) > 0 then
		nombreCanal = N.Leer(nombreCanal)
		clave = type(nombreCanal) == "string" and nombreCanal:gsub("%s+%-%s.*$", ""):sub(1, 30) or "?"
	end
	local t = sub(c, "c")
	if type(t[clave]) ~= "table" then
		local cuantos = 0
		for _ in pairs(t) do cuantos = cuantos + 1 end
		if cuantos >= So.CANALES then clave = "otros" end
	end
	local x = sub(t, clave)
	mas(x, "m")
	mas(c, "m")
	if So.PideGrupo(texto) then mas(x, "g") mas(c, "g") end
end

---------------------------------------------------------------------------
-- La quinta bolsa
---------------------------------------------------------------------------
local QUINTA = 5
function So.Bolsa()
	local C, CI = rawget(_G, "C_Container"), rawget(_G, "C_Item")
	if type(C) ~= "table" then return nil end
	local e, casillas = preguntar(C.GetContainerNumSlots, QUINTA)
	casillas = e == "l" and N.LeerNumero(casillas) or nil
	if not casillas then return nil end
	if casillas == 0 then return "vacia" end
	local e2, ranura = preguntar(C.ContainerIDToInventoryID, QUINTA)
	if e2 ~= "l" then return nil end
	local e3, id = preguntar(rawget(_G, "GetInventoryItemID"), "player", ranura)
	if e3 ~= "l" or type(CI) ~= "table" or type(CI.GetItemInfoInstant) ~= "function" then return nil end
	local ok, _, _, _, _, _, clase, subclase = pcall(CI.GetItemInfoInstant, id)
	clase, subclase = ok and N.LeerNumero(clase), ok and N.LeerNumero(subclase)
	if clase ~= 1 then return nil end
	return subclase == 0 and "normal" or "componentes"
end

---------------------------------------------------------------------------
-- Cuándo se mira
---------------------------------------------------------------------------
local veces = {}
function So.Mirar(donde)
	veces[donde] = (veces[donde] or 0) + 1
	if veces[donde] > So.TOPE then return false end
	local s = So.Datos()
	mirarVida(s, donde)
	mirarCurva(s, donde)
	if donde ~= "fuera" then mirarActitud(s) end
	return true
end
local function mirar(pelea)
	if enPelea() ~= pelea then return end -- (acabó o empezó otra: no es lo que se quería mirar)
	if not pelea then return So.Mirar("fuera") end
	So.Mirar(N.SiJuego(rawget(_G, "IsInInstance")) and "dentro" or "pelea")
end
N.Evento("PLAYER_REGEN_DISABLED", function() N.Una("sondas194.mirar", So.ESPERA, function() N.Intentar("sondas194", mirar, true) end) end)
N.Evento("PLAYER_REGEN_ENABLED", function() N.Una("sondas194.mirar", So.ESPERA, function() N.Intentar("sondas194", mirar, false) end) end)
N.Evento("CHAT_MSG_CHANNEL", function(_, texto, _, _, _, _, _, tipo, _, nombre) So.Oir(texto, tipo, nombre) end)

---------------------------------------------------------------------------
-- /alfa confirmar
---------------------------------------------------------------------------
if not N.PorProbar then return end
local NADA = L["Nada que hacer: Alfa lo mira mientras juegas."]

N.PorProbar({ id = "nucleo.vida", modulo = "nucleo", orden = 61, solo = true, version = "1.9.4", titulo = L["¿Alfa puede leer tu vida en pelea?"], paso = NADA,
	hecho = function()
		local v = So.Datos().vida
		local f, p = type(v) == "table" and v.fuera, type(v) == "table" and v.pelea
		f, p = type(f) == "table" and f.UnitHealth, type(p) == "table" and p.UnitHealth
		local tf, tp = n(f, "l") + n(f, "s") + n(f, "n"), n(p, "l") + n(p, "s") + n(p, "n")
		if tp < So.BASTAN then return nil end
		return n(p, "l") == tp and "si" or "no", format(L["Se leyó %d de %d veces fuera de pelea y %d de %d en pelea."], n(f, "l"), tf, n(p, "l"), tp)
	end })
N.PorProbar({ id = "nucleo.curva", modulo = "nucleo", orden = 62, solo = true, version = "1.9.4", titulo = L["Un ícono que se aclara con tu vida escondida"], paso = NADA,
	hecho = function()
		local c = So.Datos().curva
		if n(c, "a") >= So.BASTAN then return "si", format(L["El juego aceptó la opacidad %d veces. Falta ver cómo se ve."], n(c, "a")) end
		local mal = n(c, "i") + n(c, "e") + n(c, "n")
		if mal >= So.BASTAN then return "no", format(L["El juego no la aceptó (%d veces)."], mal) end
	end })
N.PorProbar({ id = "nucleo.actitud", modulo = "nucleo", orden = 63, solo = true, version = "1.9.4", titulo = L["Habilidades que piden otra actitud"], paso = NADA,
	aplica = function() return guerrero(), L["Solo para guerreros."] end,
	hecho = function()
		local t = So.Datos().actitud
		local f, o = type(t) == "table" and t.forma, type(t) == "table" and t.otra
		if n(f, "s") + n(f, "n") >= So.BASTAN and n(f, "l") == 0 then return "no", L["En pelea, el juego no dice tu actitud."] end
		local leidas = n(o, "si") + n(o, "ira") + n(o, "no")
		if leidas >= So.BASTAN then
			return "si", format(L["En otra actitud, el juego dijo «se puede» %d veces, «falta ira» %d y «no se puede» %d."], n(o, "si"), n(o, "ira"), n(o, "no"))
		end
		if n(o, "s") + n(o, "n") >= So.BASTAN then return "no", L["En pelea, el juego no contesta por las habilidades de otra actitud."] end
	end })
N.PorProbar({ id = "nucleo.pideGrupo", modulo = "nucleo", orden = 64, solo = true, version = "1.9.4", titulo = L["¿Se pide grupo para mazmorras por el chat?"],
	paso = L["Nada que hacer: Alfa solo cuenta mensajes, sin guardar quién ni qué dijo."],
	hecho = function()
		local c = So.Datos().chat
		local m, g = n(c, "m"), n(c, "g")
		if g >= So.PEDIDOS then return "si", format(L["%d de %d mensajes pedían grupo."], g, m) end
		if m >= So.MENSAJES then return "no", format(L["%d de %d mensajes pedían grupo."], g, m) end
	end })
N.PorProbar({ id = "nucleo.quintaBolsa", modulo = "nucleo", orden = 65, solo = true, version = "1.9.4", titulo = L["¿Cabe una bolsa normal en la quinta ranura?"],
	paso = L["Si ya llevas una bolsa ahí, Alfa mira de qué tipo es."],
	hecho = function()
		local b = So.Bolsa()
		if b then So.Datos().bolsa = b end
		if b == "normal" then return "si", L["Llevas una bolsa normal ahí."] end
	end })

-- La 1.9.3, que aún no tiene ninguna partida guardada.
N.PorProbar({ id = "nucleo.tanda193", modulo = "rutas", orden = 7, solo = true, titulo = L["Una tanda completa"],
	paso = L["Empieza una tanda y acábala: se marca sola."],
	hecho = function()
		local te, ta = 0, 0
		for _, f in pairs(type(N.Datos("medidas").versiones) == "table" and N.Datos("medidas").versiones or {}) do te, ta = te + n(f, "te"), ta + n(f, "ta") end
		if ta > 0 then return "si", format(L["Tandas: empezaste %d y acabaste %d."], te, ta) end
	end })
N.PorProbar({ id = "nucleo.tramos193", modulo = "rutas", orden = 8, solo = true, titulo = L["Tu meta, de dos en dos niveles"],
	paso = L["Se marca sola al abrir «Para ti»."],
	hecho = function()
		local m = N.DatosPersonaje("rutas").tandaMeta
		local desde, hasta = n(m, "desde"), n(m, "hasta")
		if desde > 0 and hasta > desde then return hasta - desde <= 2 and "si" or "no", format(L["Tu meta va del nivel %d al %d."], desde, hasta) end
	end })
N.PorProbar({ id = "nucleo.peligro193", modulo = "rutas", orden = 9, solo = true, titulo = L["El peligro que eliges"],
	paso = L["Se marca solo al elegir Tranquilo o Arriesgado en «Para ti»."],
	hecho = function()
		local p = N.DatosPersonaje("rutas").paratiPeligro
		if p == "tranquilo" then return "si", L["Elegiste Tranquilo y Alfa lo guardó."] end
		if p == "arriesgado" then return "si", L["Elegiste Arriesgado y Alfa lo guardó."] end
	end })
