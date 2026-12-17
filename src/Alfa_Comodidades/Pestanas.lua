-- Alfa - Comodidades: pestañas del chat con lo que quieras ver (1.7.7, frente P). toxic3000 / La Jauría. GPL-3.0.
--
-- Una pestaña del chat del juego solo para tu grupo (o tu hermandad, tus susurros, los canales, el botín, o lo que
-- marques a tu manera). Es una ventana del juego de verdad (FCF_OpenNewWindow): la mueves, la renombras y la
-- cierras como cualquier otra. Alfa solo la abre y le pone los tipos de mensaje; **los copia**: General sigue igual.
--
--   * «Grupo» se ofrece una vez por personaje, la primera vez que entras a un grupo (comodidades.pestanaGrupo):
--     «¿Te abro una pestaña solo para tu grupo?…» [Ábrela] [No, gracias]. «No» apaga la oferta. La pestaña se queda
--     (no se cierra al salir del grupo).
--   * Las demás, desde el clic derecho de una pestaña («Alfa: nueva pestaña ›», una sola línea de Alfa por menú:
--     AlfaMenuLinea), desde Ajustes > Comodidades > Tu chat, o con /alfa pestanas.
--   * «Déjalo como estaba» cierra solo lo de Alfa que aún lleva el nombre que Alfa le puso (si la renombraste, ya es
--     tuya) y devuelve a esa ranura su nombre y su tamaño de letra de antes.
--   * Un puntito con número sobre la pestaña que no ves cuando tu grupo o tu hermandad escribe ahí
--     (comodidades.pestanaSinLeer, mejora 11): cuenta las líneas que entran (hooksecurefunc de AddMessage: no lee el
--     texto ni reemplaza nada), solo si ninguna ventana a la vista recibe ese tipo. No toma el ratón.
--   * Tus líneas de misiones yendo solo pueden ir a una pestaña tuya (casilla «Tus misiones» de «A tu manera»):
--     N.DestinoChat("misiones", ...) de la salida única (motor/Alfa/Base/Varios.lua).
--
-- Reglas del juego (docs/notas-1.7.7/analisis-1-chat.md):
--   * Nada en pelea: abrir y cerrar esperan (N.FueraDeCombate). HideUIPanel (dentro de FCF_Close) se bloquea en pelea
--     sin ADDON_ACTION_BLOCKED; si el juego dejó una ventana a medio cerrar en pelea, se termina de esconder al salir.
--   * Nunca mientras escribes (ChatFrameUtil.GetActiveWindow): FCF_OpenNewWindow toma la caja y en «im» oculta la tuya.
--   * Sin lugar (10 ventanas, 3 del juego), un mensaje y nada más. Nunca una ventana del juego (IsBuiltinChatWindow).
--   * Vuelve a elegir la pestaña que veías. El canal oculto de Alfa (AlfaJauria…) nunca entra en «Canales».
--   * FCF_Close, HideUIPanel y FCF_ResetChatWindows solo aquí (tools/trampas.py).
--
--   Pt.PLANTILLAS, Pt.TIPOS
--   Pt.Abrir(def) -> "abierta", i | "ya", i | "pelea" | "espera" | "sinLugar" | false
--   Pt.Plantilla(id) -> def ; Pt.AlfaTiene(id) -> i | nil ; Pt.Lista() -> { {i, id, nombre} }
--   Pt.Volver() -> cuántas cerró (o "pelea") ; Pt.Menu(dueno) ; Pt.Ofrecer() ; Pt.SinLeer(i) -> n

local ADDON, M = ...
local N, L = M.N, M.L
local K = N.Kit

local Pt = {}
M.Pestanas = Pt

local type, pairs, ipairs, pcall, tonumber, tostring, format = type, pairs, ipairs, pcall, tonumber, tostring, string.format

N.Fabrica(M.ID, { pestanaGrupo = true, pestanaSinLeer = true })

local MAX = 10
local function g(nombre) return rawget(_G, nombre) end
local function fn(nombre) local f = rawget(_G, nombre) return type(f) == "function" and f or nil end
local function enPelea() local f = fn("InCombatLockdown") return f and f() and true or false end
local function marco(i) return g("ChatFrame" .. i) end
local function pestana(i) return g("ChatFrame" .. i .. "Tab") end

---------------------------------------------------------------------------
-- Qué va en cada una (los grupos de mensajes del juego: ChatTypeInfoConstants.lua)
---------------------------------------------------------------------------
local GRUPO = { "PARTY", "PARTY_LEADER", "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER" }
local BANDA = { "RAID", "RAID_LEADER", "RAID_WARNING" }
local HERMANDAD = { "GUILD", "OFFICER", "GUILD_ACHIEVEMENT" }
local SUSURROS = { "WHISPER", "BN_WHISPER" }
local BOTIN = { "LOOT", "MONEY", "CURRENCY" }
local CERCA = { "SAY", "YELL", "EMOTE" }
local function junta(...)
	local t = {}
	for i = 1, select("#", ...) do for _, x in ipairs((select(i, ...))) do t[#t + 1] = x end end
	return t
end

Pt.PLANTILLAS = {
	{ id = "grupo", nombre = L["Grupo"], icono = "ic-manada", grupos = junta(GRUPO, BANDA) },
	{ id = "hermandad", nombre = L["Hermandad"], icono = "ic-comunidad", grupos = HERMANDAD },
	{ id = "susurros", nombre = L["Susurros"], icono = "ic-personajes", grupos = SUSURROS },
	{ id = "canales", nombre = L["Canales"], icono = "ic-lista", grupos = {}, canales = true },
	{ id = "botin", nombre = L["Botín"], icono = "ic-bolsas", grupos = BOTIN },
}
-- «A tu manera»: las casillas.
Pt.TIPOS = {
	{ id = "grupo", texto = L["Tu grupo"], grupos = GRUPO },
	{ id = "banda", texto = L["Tu banda"], grupos = BANDA },
	{ id = "hermandad", texto = L["Tu hermandad"], grupos = HERMANDAD },
	{ id = "susurros", texto = L["Susurros"], grupos = SUSURROS },
	{ id = "canales", texto = L["Canales"], canales = true },
	{ id = "botin", texto = L["Botín"], grupos = BOTIN },
	{ id = "cerca", texto = L["Lo que dicen cerca de ti"], grupos = CERCA },
	{ id = "misiones", texto = L["Tus misiones (cuando vas solo)"], misiones = true },
}
function Pt.Plantilla(id)
	for _, p in ipairs(Pt.PLANTILLAS) do if p.id == id then return p end end
	return nil
end

---------------------------------------------------------------------------
-- El diario (por personaje: el chat del juego se guarda por personaje)
--   chat.pestanas[i] = { id, nombre, misiones, antes = { nombre, tam } } ; chat.grupoOfrecida = true
---------------------------------------------------------------------------
local function diario()
	local d = N.DatosPersonaje("chat")
	if type(d.pestanas) ~= "table" then d.pestanas = {} end
	return d
end
local function info(i)
	local f = fn("GetChatWindowInfo")
	if not f then return nil end
	local ok, nombre, tam, _, _, _, _, visible, _, acoplada = pcall(f, i)
	if not ok then return nil end
	return nombre, tam, visible, acoplada
end
local function activa(i)
	local f = fn("FCF_IsChatWindowIndexActive")
	if f then
		local ok, si = pcall(f, i)
		if ok then return si and true or false end
	end
	local _, _, visible, acoplada = info(i)
	return (visible or acoplada) and true or false
end
-- ¿La ventana i sigue siendo de Alfa? (abierta y con el nombre que Alfa le puso)
local function esDeAlfa(i, e)
	if type(e) ~= "table" or not activa(i) then return false end
	local nombre = info(i)
	return nombre == e.nombre
end
-- Lo que ya no existe o ya es tuyo se olvida (si usaste «Restablecer» del juego o la renombraste).
function Pt.Repasar()
	local p = diario().pestanas
	for i, e in pairs(p) do if not esDeAlfa(i, e) then p[i] = nil end end
end
function Pt.AlfaTiene(id)
	for i, e in pairs(diario().pestanas) do
		if e.id == id and esDeAlfa(i, e) then return i end
	end
	return nil
end
function Pt.Lista()
	local t = {}
	for i, e in pairs(diario().pestanas) do
		if esDeAlfa(i, e) then t[#t + 1] = { i = i, id = e.id, nombre = e.nombre } end
	end
	table.sort(t, function(a, b) return a.i < b.i end)
	return t
end

---------------------------------------------------------------------------
-- Avisos
---------------------------------------------------------------------------
local function aviso(o)
	o.lya = false
	if o.icono == nil then o.icono = "ic-comodidades" end
	if K and K.Aviso then return K.Aviso(o) end
	N.Imprimir(o.texto and (o.titulo .. " " .. o.texto) or o.titulo)
end
local function estiloIM()
	local f = fn("GetCVar")
	if not f then return false end
	local ok, v = pcall(f, "chatStyle")
	return ok and v == "im"
end

---------------------------------------------------------------------------
-- Abrir
---------------------------------------------------------------------------
local function escribiendo()
	local U = g("ChatFrameUtil")
	local f = type(U) == "table" and rawget(U, "GetActiveWindow") or nil
	if type(f) ~= "function" then return false end
	local ok, caja = pcall(f)
	return ok and caja ~= nil
end
local function elegida()
	local dock = g("GENERAL_CHAT_DOCK")
	local f = fn("FCFDock_GetSelectedWindow")
	if dock and f then
		local ok, v = pcall(f, dock)
		if ok and v then return v end
	end
	return g("SELECTED_CHAT_FRAME") or g("DEFAULT_CHAT_FRAME")
end
local function elegir(cf)
	if type(cf) ~= "table" then return end
	if cf.isDocked and fn("FCF_SelectDockFrame") then pcall(FCF_SelectDockFrame, cf) end
	local U = g("ChatFrameUtil")
	local f = type(U) == "table" and rawget(U, "SetLastActiveWindow") or nil
	if type(f) == "function" and cf.editBox then pcall(f, cf.editBox) end
end
-- Los canales a los que estás unido, sin el oculto de Alfa.
local function misCanales()
	local f = fn("GetChannelList")
	if not f then return {} end
	local r = { pcall(f) }
	local t = {}
	if not r[1] then return t end
	for k = 2, #r, 3 do
		local nombre = r[k + 1]
		if type(nombre) == "string" and not (N.Secreto and N.Secreto(nombre)) and nombre ~= ""
			and not nombre:find("^AlfaJauria") then
			t[#t + 1] = nombre
		end
	end
	return t
end

local esperaCaja = 0
function Pt.Abrir(def)
	if type(def) ~= "table" then return false end
	if enPelea() then
		N.FueraDeCombate("comodidades.pestana", function() Pt.Abrir(def) end)
		aviso({ titulo = L["Te abro la pestaña en cuanto termine la pelea."], icono = "ic-reloj", pedido = true })
		return "pelea"
	end
	-- Mientras escribes, nada: el juego te quitaría la caja.
	if escribiendo() then
		esperaCaja = esperaCaja + 1
		if esperaCaja <= 60 then N.Despues(1, function() Pt.Abrir(def) end) end
		return "espera"
	end
	esperaCaja = 0
	if def.id ~= "manera" then
		local ya = Pt.AlfaTiene(def.id)
		if ya then
			elegir(marco(ya))
			return "ya", ya
		end
	end
	local siguiente = fn("FCF_GetNextOpenChatWindowIndex")
	local abrir = fn("FCF_OpenNewWindow")
	local i = siguiente and siguiente()
	if not (i and abrir) then
		aviso({ titulo = L["No hay lugar para otra pestaña: cierra una"], icono = "ic-aviso", pedido = true })
		return "sinLugar"
	end
	local nombreAntes, tamAntes = info(i)
	local antes = elegida()
	local ok, f, idx = pcall(abrir, def.nombre, true)
	if not ok or type(f) ~= "table" then
		aviso({ titulo = L["No hay lugar para otra pestaña: cierra una"], icono = "ic-aviso", pedido = true })
		return "sinLugar"
	end
	i = tonumber(idx) or (f.GetID and f:GetID()) or i
	-- La letra y el color de General (la ranura guarda los de la ventana de antes).
	local general = g("DEFAULT_CHAT_FRAME")
	if general and fn("FCF_CopyChatSettings") then pcall(FCF_CopyChatSettings, f, general) end
	for _, grupo in ipairs(def.grupos or {}) do
		if not (f.ContainsMessageGroup and f:ContainsMessageGroup(grupo)) then f:AddMessageGroup(grupo) end
	end
	if def.canales then
		for _, c in ipairs(misCanales()) do
			if not (f.ContainsChannel and f:ContainsChannel(c)) then pcall(f.AddChannel, f, c) end
		end
	end
	diario().pestanas[i] = { id = def.id, nombre = def.nombre, misiones = def.misiones or nil,
		antes = { nombre = nombreAntes, tam = tamAntes } }
	-- Vuelves a ver lo que veías.
	if antes and antes ~= f then elegir(antes) end
	local texto = L["Ahí ves solo eso; General sigue igual. Para quitarla: clic derecho en ella o «Déjalo como estaba»."]
	if def.id == "grupo" and estiloIM() then texto = texto .. " " .. L["Para escribirle al grupo empieza con /p; si no, sale en /decir."] end
	aviso({ titulo = format(L["Pestaña «%s» lista"], def.nombre), texto = texto, icono = "ic-exito", pedido = true })
	if Pt.Pintar then Pt.Pintar() end
	return "abierta", i
end

---------------------------------------------------------------------------
-- «Déjalo como estaba»
---------------------------------------------------------------------------
function Pt.Volver()
	if enPelea() then
		N.FueraDeCombate("comodidades.pestanasVolver", Pt.Volver)
		aviso({ titulo = L["Lo hago en cuanto termine la pelea."], icono = "ic-reloj", pedido = true })
		return "pelea"
	end
	local cerrar, esJuego = fn("FCF_Close"), fn("IsBuiltinChatWindow")
	local p = diario().pestanas
	local n = 0
	for i, e in pairs(p) do
		local f = marco(i)
		if esDeAlfa(i, e) and f and cerrar and not (esJuego and esJuego(f)) then
			if pcall(cerrar, f) then
				n = n + 1
				local a = type(e.antes) == "table" and e.antes or {}
				if fn("SetChatWindowName") then pcall(SetChatWindowName, i, a.nombre or "") end
				if tonumber(a.tam) and fn("FCF_SetChatWindowFontSize") then pcall(FCF_SetChatWindowFontSize, nil, f, a.tam) end
			end
		end
		p[i] = nil
	end
	if n > 0 then
		aviso({ titulo = L["Tu chat quedó como estaba"], texto = N.Plural(n, L["Cerré %d pestaña de Alfa."], L["Cerré %d pestañas de Alfa."]),
			icono = "ic-exito", pedido = true })
	end
	if Pt.Pintar then Pt.Pintar() end
	return n
end

-- Si el juego dejó una ventana a medio cerrar en pelea (HideUIPanel bloqueado: sin pestaña, pero a la vista), al
-- terminar la pelea se esconde (Hide de una ventana de chat no es protegido; se espera solo para no pelear con el juego).
local function alCerrar(frame, otra)
	local cf = otra or frame
	if not (enPelea() and type(cf) == "table" and cf.IsShown and cf.GetID) then return end
	local i = cf:GetID()
	N.FueraDeCombate("comodidades.cerrar" .. tostring(i), function()
		local _, _, visible, acoplada = info(i)
		if not visible and not acoplada and cf:IsShown() then cf:Hide() end
	end)
end

---------------------------------------------------------------------------
-- El menú (K.Menu): plantillas, «A tu manera…» con casillas y «Déjalo como estaba»
---------------------------------------------------------------------------
local marcadas = {}
local function cuantasMarcadas()
	local n = 0
	for _, t in ipairs(Pt.TIPOS) do if marcadas[t.id] then n = n + 1 end end
	return n
end
local function aTuManera()
	local grupos, canales, misiones = {}, false, false
	for _, t in ipairs(Pt.TIPOS) do
		if marcadas[t.id] then
			for _, x in ipairs(t.grupos or {}) do grupos[#grupos + 1] = x end
			if t.canales then canales = true end
			if t.misiones then misiones = true end
		end
	end
	return { id = "manera", nombre = L["Mi pestaña"], grupos = grupos, canales = canales, misiones = misiones }
end

-- (revisión 1.7.7, como pide el plan) Hermandad solo con hermandad; Susurros solo si tus susurros salen en el chat
-- (con «En ventana aparte» del juego la pestaña quedaría vacía). -> motivo si no se puede | nil
local function noSePuede(id)
	if id == "hermandad" then
		local f = fn("IsInGuild")
		if f and not f() then return L["Primero únete a una hermandad."] end
	elseif id == "susurros" then
		local f = fn("GetCVar")
		local ok, v = false, nil
		if f then ok, v = pcall(f, "whisperMode") end
		if ok and v == "popout" then return L["Tus susurros ya salen en su propia ventana."] end
	end
	return nil
end
Pt.NoSePuede = noSePuede
local menuManera
local function menuPrincipal(dueno)
	local o = {}
	for _, p in ipairs(Pt.PLANTILLAS) do
		local ya = Pt.AlfaTiene(p.id)
		local motivo = not ya and noSePuede(p.id) or nil
		o[#o + 1] = { valor = p.id, texto = ya and format(L["%s (ya la tienes)"], p.nombre) or p.nombre, icono = ya and "ic-exito" or p.icono,
			apagada = motivo and true or nil, motivo = motivo }
	end
	o[#o + 1] = { valor = "manera", texto = L["A tu manera…"], icono = "ic-filtro" }
	if #Pt.Lista() > 0 then
		o[#o + 1] = { separador = true }
		o[#o + 1] = { valor = "volver", texto = L["Déjalo como estaba"], icono = "ic-cerrar" }
	end
	K.Menu(dueno, o, nil, function(v)
		if v == "manera" then return menuManera(dueno) end
		if v == "volver" then return Pt.Volver() end
		Pt.Abrir(Pt.Plantilla(v))
	end, 220)
end
menuManera = function(dueno)
	local o = {}
	for _, t in ipairs(Pt.TIPOS) do
		o[#o + 1] = { valor = t.id, texto = t.texto, icono = marcadas[t.id] and "ic-exito" or "ic-mas" }
	end
	o[#o + 1] = { separador = true }
	local n = cuantasMarcadas()
	o[#o + 1] = { valor = "abrir", texto = format(L["Abrir con lo marcado (%d)"], n), apagada = n == 0,
		motivo = L["Marca al menos una."] }
	o[#o + 1] = { valor = "atras", texto = L["‹ Volver"] }
	K.Menu(dueno, o, nil, function(v)
		if v == "atras" then return menuPrincipal(dueno) end
		if v == "abrir" then return Pt.Abrir(aTuManera()) end
		marcadas[v] = not marcadas[v] or nil
		menuManera(dueno)
	end, 240)
end
function Pt.Menu(dueno)
	if not (K and K.Menu) then return false end
	dueno = type(dueno) == "table" and dueno.GetWidth and dueno or pestana(1) or g("UIParent")
	Pt.Repasar()
	menuPrincipal(dueno)
	return true
end
Pt._ = { menuManera = menuManera, marcadas = marcadas }

-- El clic derecho de una pestaña del juego: una sola línea de Alfa.
local function lineaAlfa(raiz)
	local t = rawget(_G, "AlfaMenuLinea")
	if not t then t = setmetatable({}, { __mode = "k" }) AlfaMenuLinea = t end
	if t[raiz] then return end
	t[raiz] = true
	if raiz.CreateDivider then raiz:CreateDivider() end
end
function Pt.ArmarMenuPestana(dueno, raiz)
	if type(raiz) ~= "table" or type(raiz.CreateButton) ~= "function" then return end
	lineaAlfa(raiz)
	raiz:CreateButton(L["Alfa: nueva pestaña ›"], function() Pt.Menu(dueno) end)
end

---------------------------------------------------------------------------
-- «Grupo», ofrecida una vez (la primera vez que entras a un grupo)
---------------------------------------------------------------------------
local function enGrupo() local f = fn("IsInGroup") return f and f() and true or false end
-- ¿Ya ves lo del grupo en una ventana tuya aparte de General? (entonces no hace falta)
local function grupoAparte()
	for i = 2, MAX do
		local f = marco(i)
		if f and activa(i) and f.ContainsMessageGroup and f:ContainsMessageGroup("PARTY") then return true end
	end
	return false
end
if N.SirveSi then N.SirveSi("comodidades.pestanaGrupo", function() return enGrupo() and not Pt.AlfaTiene("grupo") end) end
function Pt.Ofrecer()
	local d = diario()
	if d.grupoOfrecida or not M.Get("pestanaGrupo") or not enGrupo() then return false end
	if Pt.AlfaTiene("grupo") or grupoAparte() then d.grupoOfrecida = true return false end
	if enPelea() then N.FueraDeCombate("comodidades.ofrecerGrupo", Pt.Ofrecer) return "pelea" end
	-- (revisión 1.7.7) Nunca con la caja abierta: se vuelve a pedir un momento tranquilo en unos segundos.
	if escribiendo() then N.Despues(5, function() if Pt._alGrupo then Pt._alGrupo() end end) return "espera" end
	d.grupoOfrecida = true
	aviso({ titulo = L["Una pestaña para tu grupo"],
		texto = L["¿Te abro una pestaña solo para tu grupo? Ahí ves solo lo que dice tu grupo; General sigue igual."],
		icono = "ic-manada", prioridad = 3, sirve = "comodidades.pestanaGrupo",
		acciones = {
			{ texto = L["Ábrela"], alClic = function() Pt.Abrir(Pt.Plantilla("grupo")) end },
			{ texto = L["No, gracias"], alClic = function() N.PonerAjuste(M.ID .. ".pestanaGrupo", false) end },
		} })
	return true
end
local function alGrupo()
	if not enGrupo() or diario().grupoOfrecida or not M.Get("pestanaGrupo") then return end
	if N.AlLibre then N.AlLibre("comodidades.ofrecerGrupo", Pt.Ofrecer, 3, { caduca = 300 })
	else Pt.Ofrecer() end
end
Pt._alGrupo = alGrupo

---------------------------------------------------------------------------
-- Mejora 11: el puntito con número sobre la pestaña que no ves
---------------------------------------------------------------------------
local SOCIAL = { "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER",
	"GUILD", "OFFICER" }
local porId -- id del tipo (ChatTypeInfo[tipo].id) -> grupo
local function tipoDe(id)
	if id == nil then return nil end
	if not porId then
		porId = {}
		local CTI = g("ChatTypeInfo")
		if type(CTI) == "table" then
			for _, t in ipairs(SOCIAL) do
				local x = rawget(CTI, t)
				if type(x) == "table" and x.id ~= nil then porId[x.id] = t end
			end
		end
	end
	return porId[id]
end
local sinLeer, puntos = {}, {}
local function puntoDe(i)
	if puntos[i] then return puntos[i] end
	local tab = pestana(i)
	if not (tab and K and K.Insignia) then return nil end
	-- Marco propio colgado de UIParent (la pestaña baja a 0,2 de opacidad), anclado a ella; nunca toma el ratón.
	local p = CreateFrame("Frame", nil, g("UIParent"))
	p:SetSize(18, 14)
	p:SetPoint("BOTTOMRIGHT", tab, "TOPRIGHT", -2, -6)
	if tab.GetFrameStrata then p:SetFrameStrata(tab:GetFrameStrata()) end
	if tab.GetFrameLevel then p:SetFrameLevel(tab:GetFrameLevel() + 5) end
	p.Insignia = K.Insignia(p, "", "acento", { lleno = true })
	p.Insignia:SetPoint("CENTER", p, "CENTER", 0, 0)
	if K.SinRaton then K.SinRaton(p, "AlfaPestanaPunto" .. i) K.SinRaton(p.Insignia, "AlfaPestanaPunto" .. i .. "Insignia") end
	p:Hide()
	puntos[i] = p
	return p
end
local function pintarPunto(i)
	local n = sinLeer[i] or 0
	local p = (n > 0 or puntos[i]) and puntoDe(i)
	if not p then return end
	local tab = pestana(i)
	local ver = n > 0 and M.Get("pestanaSinLeer") and tab and tab.IsVisible and tab:IsVisible() and true or false
	if ver then p.Insignia:Set(n > 99 and "99+" or tostring(n), "acento") end
	p:SetShown(ver)
end
function Pt.Pintar() for i = 1, MAX do if puntos[i] or (sinLeer[i] or 0) > 0 then pintarPunto(i) end end end
function Pt.SinLeer(i) return sinLeer[i] or 0 end
local function visible(cf) return cf and cf.IsVisible and cf:IsVisible() and true or false end
-- ¿Alguna ventana a la vista recibe este tipo? Entonces ya lo leíste.
local function seVe(grupo)
	for i = 1, MAX do
		local f = marco(i)
		if visible(f) and f.ContainsMessageGroup and f:ContainsMessageGroup(grupo) then return true end
	end
	return false
end
local function alLlegar(cf, _, _, _, _, id)
	if not M.Get("pestanaSinLeer") then return end
	if issecretvalue and issecretvalue(id) then return end -- (nunca como llave)
	local grupo = tipoDe(id)
	if not grupo or visible(cf) then return end
	local i = cf.GetID and cf:GetID()
	if not i or not cf.isDocked or seVe(grupo) then return end
	sinLeer[i] = (sinLeer[i] or 0) + 1
	pintarPunto(i)
end
local function alMostrar(cf)
	local i = cf.GetID and cf:GetID()
	if not i then return end
	if (sinLeer[i] or 0) > 0 then sinLeer[i] = 0 end
	Pt.Pintar()
end

---------------------------------------------------------------------------
-- Enganches (al entrar)
---------------------------------------------------------------------------
local enganchado = false
local function enganchar()
	if enganchado then return end
	enganchado = true
	Pt.Repasar()
	local hook = fn("hooksecurefunc")
	if hook then
		if fn("FCF_Close") then pcall(hook, "FCF_Close", alCerrar) end
		for i = 1, MAX do
			local cf = marco(i)
			if type(cf) == "table" and type(cf.AddMessage) == "function" then
				pcall(hook, cf, "AddMessage", alLlegar)
				if K and K.Enganchar then K.Enganchar(cf, "OnShow", alMostrar) end
			end
		end
		-- (las pestañas aparecen y se esconden con el acoplador: se repinta cada puntito)
		if fn("FCF_DockUpdate") then pcall(hook, "FCF_DockUpdate", function() Pt.Pintar() end) end
	end
	local Menu = g("Menu")
	if type(Menu) == "table" and type(Menu.ModifyMenu) == "function" and not (N.MandoActivo and N.MandoActivo()) then
		pcall(Menu.ModifyMenu, "MENU_FCF_TAB", function(dueno, raiz) pcall(Pt.ArmarMenuPestana, dueno, raiz) end)
	end
	-- La salida única: «misiones» va a la pestaña donde marcaste «Tus misiones».
	if N.DestinoChat then
		N.DestinoChat("misiones", function()
			for i, e in pairs(diario().pestanas) do
				if e.misiones and esDeAlfa(i, e) then return marco(i) end
			end
		end)
	end
	if N.Evento then N.Evento("GROUP_ROSTER_UPDATE", alGrupo) end
	alGrupo()
end
if N.AlConectar then N.AlConectar(enganchar) end

-- /alfa confirmar: lo que Toxic mira en el juego (la sonda lo marca sola).
if N.PorProbar then
	N.PorProbar({ id = "comodidades.pestanaGrupo", modulo = M.ID, orden = 60, minutos = 2, version = "1.7.7",
		titulo = L["Una pestaña solo para tu grupo"],
		paso = L["Entra a un grupo y dile «Ábrela»; luego que alguien escriba en el grupo."],
		hecho = function()
			local i = Pt.AlfaTiene("grupo")
			if not i then return nil end
			local general = marco(1)
			if general and general.ContainsMessageGroup and not general:ContainsMessageGroup("PARTY") then
				return "no", L["Se abrió «Grupo», pero General dejó de recibir lo del grupo."]
			end
			return "si", L["«Grupo» está abierta y General sigue igual."]
		end })
end

if N.Comando then
	N.Comando("pestanas", function(resto)
		local q = type(resto) == "string" and resto:lower():match("^%s*(%S*)") or ""
		if q == "volver" or q == "quitar" then return Pt.Volver() end
		local p = Pt.Plantilla(q)
		if p then
			local motivo = not Pt.AlfaTiene(p.id) and noSePuede(p.id)
			if motivo then return aviso({ titulo = motivo, icono = "ic-aviso", pedido = true }) end
			return Pt.Abrir(p)
		end
		Pt.Menu()
	end, L["pestañas del chat solo para tu grupo, tu hermandad, susurros… (/alfa pestanas volver las quita)"])
end

-- Para el buscador de la ventana (Options.lua, «Pestañas del chat»): el mismo menú de /alfa pestanas.
if type(AlfaComodidades) == "table" then AlfaComodidades.Pestanas = function() Pt.Menu() end end
