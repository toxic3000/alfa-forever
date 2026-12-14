-- Alfa - Rutas: el botón del objeto de misión, más claro (toxic3000 / La
-- Jauría). GPL-3.0.
-- 1.3.0
--
-- Comodidades tiene el botón seguro del objeto de misión del paso de ahora
-- (AlfaQuestItemButton, Alfa_Comodidades/Botones.lua desde la 1.5.0, con los
-- nombres de siempre: Label, Icon, itemID, tint; se arma fuera de combate, se mueve
-- con el resto y se le pone tecla como «CLICK AlfaQuestItemButton:
-- LeftButton»). Alfa no hace otro: le suma, solo con texturas y texto (nada
-- seguro, así que también vale en combate):
--   * el nombre del objeto y cuánto llevas («Antorcha · 2 de 5») junto al
--     botón, en la etiqueta que Comodidades deja vacía para este botón;
--   * un aro de La Jauría que late cuando lo puedes usar ya (al alcance de
--     tu objetivo y sin espera), para que no se te pase;
--   * en el rastreador, la tecla que tiene (o cómo ponérsela).
-- Ajuste rutas.objetoBoton.
--
--   Objeto.Boton() -> el botón del motor | nil
--   Objeto.Tecla() -> texto de la tecla | nil
--   Objeto.Texto(itemID) -> «Nombre · 2 de 5»
--   Objeto.Listo(boton) -> bool   (se puede usar ya)
--   Objeto.Pintar()

local ADDON, M = ...
local L, K, N = M.L, M.K, M.N
local Ob = {}
M.Objeto = Ob

N.Fabrica(M.ID, { objetoBoton = true })

local type, ipairs, tonumber, pcall = type, ipairs, tonumber, pcall
local format = string.format

local NOMBRE = "AlfaQuestItemButton"
local BINDING = "CLICK " .. NOMBRE .. ":LeftButton"

local function encendido() return N.Ajuste(M.ID .. ".objetoBoton") ~= false end

function Ob.Boton() return rawget(_G, NOMBRE) end

function Ob.Tecla()
	if not GetBindingKey then return nil end
	local k = GetBindingKey(BINDING)
	if type(k) ~= "string" or k == "" then return nil end
	-- 1.5.0: en corto como la pone el botón (AlfaComodidades.TeclaDe, Comodidades/Botones.lua)
	local C, b = rawget(_G, "AlfaComodidades"), Ob.Boton()
	if b and type(C) == "table" and type(C.TeclaDe) == "function" then
		local ok, t = pcall(C.TeclaDe, b)
		if ok and type(t) == "string" and t ~= "" then return t end
	end
	return k
end

-- El objeto de usar de una misión de tu registro (el que el juego pone en su
-- registro) | nil.
local function objetoDelRegistro(q)
	local Q, especial = rawget(_G, "C_QuestLog"), rawget(_G, "GetQuestLogSpecialItemInfo")
	if not (type(Q) == "table" and type(Q.GetLogIndexForQuestID) == "function" and type(especial) == "function") then return nil end
	local ok, i = pcall(Q.GetLogIndexForQuestID, q)
	i = ok and N.LeerNumero(i, nil)
	if not i then return nil end
	local okE, enlace = pcall(especial, i)
	enlace = okE and N.Leer(enlace)
	return type(enlace) == "string" and tonumber(enlace:match("item:(%d+)")) or nil
end

-- ¿Pide la misión q usar (o juntar) este objeto? (los datos de Alfa: objetivos 2 y 3)
local function misionPide(q, item)
	local D = rawget(_G, "AlfaDatos")
	if not (type(D) == "table" and D.Listo and D.Listo() and D.Mision) then return false end
	local ok, m = pcall(D.Mision, q)
	local lst = ok and type(m) == "table" and m.objetivos or nil
	if type(lst) ~= "table" then return false end
	for i = 1, #lst - 1, 3 do
		if (lst[i] == 2 or lst[i] == 3) and lst[i + 1] == item then return true end
	end
	return false
end

-- 1.5.1: la meta del paso de ahora que lleva ese objeto | nil. Antes, sin una
-- meta de «juntar» con el objeto, la cuenta era la de la primera meta abierta
-- (otra misión del mismo paso). Ahora: la meta con el objeto, o la de la misión
-- que lo pone en tu registro o lo pide en sus objetivos; con una sola meta
-- abierta que cuenta, esa.
local function metaDe(item)
	local ok, _, view = pcall(M.Guia.PasoVivo)
	if not ok or type(view) ~= "table" then return nil end
	local metas = view.objetivos or {}
	for _, g in ipairs(metas) do
		if g.objeto == item and g.estado ~= "na" then return g end
	end
	for _, g in ipairs(metas) do
		local q = g.mision
		if q and g.estado ~= "na" and g.tipo ~= "aceptar" and (objetoDelRegistro(q) == item or misionPide(q, item)) then return g end
	end
	local una
	for _, g in ipairs(metas) do
		local a = g.avance
		if g.estado == "abierta" and a and tonumber(a.max) and a.max > 1 then
			if una then return nil end
			una = g
		end
	end
	return una
end
Ob.Meta = metaDe

-- El avance de la meta del paso de ahora con ese objeto (cur, max) | nil.
local function avance(item)
	local g = metaDe(item)
	local a = g and g.avance
	if a and tonumber(a.max) and a.max > 1 then return tonumber(a.cur) or 0, a.max end
	return nil
end

-- 1.5.1: ¿estás junto al lugar de la meta del objeto? (un objeto de usar en un
-- lugar: una hoguera, una tumba). -> bool, hay lugar
local CERCA_YD = 15
local function junto(item)
	local g = metaDe(item)
	local p = g and g.mundo
	if not (p and p.c and p.wx) then return false, false end
	local P = M.GuiaP
	local c, x, y
	if P and P.Aqui then c, x, y = P.Aqui() end
	if not (c and x and y) or c ~= p.c then return false, true end
	local dx, dy = p.wx - x, p.wy - y
	return (dx * dx + dy * dy) <= ((p.r or 20) + CERCA_YD) ^ 2, true
end

local function usable(item)
	local CI = rawget(_G, "C_Item")
	local f = (type(CI) == "table" and CI.IsUsableItem) or rawget(_G, "IsUsableItem")
	if type(f) ~= "function" then return true end
	local ok, si = pcall(f, item)
	if not ok or (issecretvalue and issecretvalue(si)) then return true end
	return si ~= false
end

function Ob.Texto(item)
	local nombre = M.NombreObjeto(item)
	local cur, max = avance(item)
	if cur then return format(L["%s · %d de %d"], nombre, cur, max) end
	return nombre
end

-- Al alcance (el motor lo pinta "near") y sin espera; 1.5.1: o, sin blanco, junto
-- al lugar de su meta (un objeto de usar en un lugar), si se puede usar.
-- -> listo, espera (1.4.8: los segundos que le faltan a su recarga, o nil)
-- (1.7.7: «lleva algo», b.alfaLleva, no «se ve»: con el recuadro cerrado el botón está guardado y su tecla sirve)
function Ob.Listo(b)
	if not (b and b.itemID and b.alfaLleva) then return false end
	local conBlanco = UnitExists and UnitExists("target")
	local enLugar = false
	if conBlanco then
		if b.tint == "far" then return false end
	else
		enLugar = junto(b.itemID)
		if not enLugar or not usable(b.itemID) then return false end
	end
	local f = (C_Container and C_Container.GetItemCooldown) or rawget(_G, "GetItemCooldown")
	if type(f) == "function" then
		local ok, inicio, dura = pcall(f, b.itemID)
		-- 1.4.1: en combate la recarga puede llegar secreta: no se compara.
		if ok and issecretvalue and (issecretvalue(inicio) or issecretvalue(dura)) then return false end
		if ok and type(dura) == "number" and dura > 1.5 and type(inicio) == "number" and inicio > 0 then
			local ahora = GetTime and GetTime() or 0
			local falta = inicio + dura - ahora
			return false, falta > 0 and falta or nil
		end
	end
	if enLugar then return true end
	return b.tint == "near"
end

local function armarAro(b)
	if b.alfaAro then return b.alfaAro end
	local aro = b:CreateTexture(nil, "OVERLAY", nil, 7)
	aro:SetTexture(K.Ruta("ic-huella"))
	aro:SetPoint("CENTER", b, "TOPRIGHT", -2, -2)
	aro:SetSize(16, 16)
	aro:Hide()
	local halo = b:CreateTexture(nil, "BACKGROUND", nil, -2)
	halo:SetTexture(K.Ruta("ic-huella"))
	halo:SetBlendMode("ADD")
	halo:Hide()
	local ag = halo:CreateAnimationGroup()
	local a = ag:CreateAnimation("Alpha")
	a:SetFromAlpha(0.9)
	a:SetToAlpha(0.25)
	a:SetDuration(0.8)
	ag:SetLooping("BOUNCE")
	aro.Halo, aro.Late = halo, ag
	b.alfaAro = aro
	return aro
end

-- El halo sale un poco del botón; dentro del recuadro de la guía (1.7.0) casi nada: no tapa lo que dice la fila.
local function acomodarAro(b)
	local aro = b.alfaAro
	local sale = b.alfaDentro and 5 or 10
	if aro.sale == sale then return end
	aro.sale = sale
	aro:SetSize(b.alfaDentro and 12 or 16, b.alfaDentro and 12 or 16)
	aro.Halo:ClearAllPoints()
	aro.Halo:SetPoint("TOPLEFT", b, "TOPLEFT", -sale, sale)
	aro.Halo:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", sale, -sale)
end

local listoAntes
local function pintarListo(b)
	local aro = b.alfaAro
	if not aro then return end
	local listo, espera = false, nil
	if encendido() then listo, espera = Ob.Listo(b) end
	-- 1.4.8 (O27): con recarga, se vuelve a mirar justo cuando termina (no cada cuadro).
	if espera and N.Una then
		N.Una("rutas.objetoRecarga", espera + 0.05, function() listoAntes = nil pintarListo(b) end)
	end
	if listo == listoAntes then return end
	listoAntes = listo
	aro:SetShown(listo)
	aro.Halo:SetShown(listo)
	if listo then
		aro:SetVertexColor(K.Color("acento"))
		aro.Halo:SetVertexColor(K.ConAlfa("acento", 0.5))
		if N.Ajuste("ui.reduceMotion") then aro.Late:Stop() else aro.Late:Play() end
	else
		aro.Late:Stop()
	end
end

function Ob.Pintar()
	local b = Ob.Boton()
	if not b then return end
	if not encendido() then
		if b.alfaEtiqueta and b.Label then b.Label:SetText("") end
		b.alfaEtiqueta = nil
		listoAntes = nil
		if b.alfaAro then pintarListo(b) end
		return
	end
	armarAro(b)
	acomodarAro(b)
	if b.Label and b.itemID then
		local t = Ob.Texto(b.itemID)
		if b.Label:GetText() ~= t then b.Label:SetText(t) end
		b.alfaEtiqueta = true
	elseif b.Label and b.alfaEtiqueta then
		b.Label:SetText("")
		b.alfaEtiqueta = nil
	end
	listoAntes = nil
	pintarListo(b)
	-- 1.5.1: con una meta en un lugar, se mira si llegas (una vez por segundo y solo
	-- mientras el botón se ve; nunca por cuadro).
	local _, hayLugar = junto(b.itemID)
	if hayLugar and b.alfaLleva and N.Cada then
		N.Cada("rutas.objetoLugar", 1, function()
			local bb = Ob.Boton()
			if not (bb and bb.alfaLleva and bb.alfaAro) then N.Quitar("rutas.objetoLugar") return end
			pintarListo(bb)
		end)
	elseif N.Quitar then
		N.Quitar("rutas.objetoLugar")
	end
end

-- 1.3.9 (30): ¿estás cerca de su objetivo? (el motor lo pinta "near"). El
-- rastreador muestra entonces el objeto con su clic (K.Seguro: hace clic en
-- el botón seguro del motor, solo fuera de combate y con tu clic).
function Ob.Cerca()
	local b = Ob.Boton()
	return (encendido() and b and b.itemID and b.alfaLleva and b.tint == "near") and true or false
end
local cercaAntes = false

-- Lo que cambia con el alcance, el objetivo o la recarga: la huella y, si
-- cambió «cerca», el rastreador.
local function revisar()
	local b = Ob.Boton()
	if not b then return end
	pintarListo(b)
	local cerca = Ob.Cerca()
	if cerca ~= cercaAntes then
		cercaAntes = cerca
		if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
	end
end
Ob.Revisar = revisar

local enganchado = false
local function enganchar()
	local b = Ob.Boton()
	if enganchado or not b then return end
	enganchado = true
	-- Texturas y texto (no seguros): los ganchos no cambian lo que hace el botón.
	-- 1.4.8 (O27): por eventos, no con un OnUpdate cada 0,25 s. El motor pinta
	-- el ícono al cambiar el alcance (rojo lejos, blanco cerca: solo cuando
	-- cambia), así que ese gancho es el aviso de «cerca / lejos».
	if b.Icon and hooksecurefunc then
		hooksecurefunc(b.Icon, "SetVertexColor", function() if b.alfaLleva then revisar() end end)
	end
	K.Enganchar(b, "OnShow", function() Ob.Pintar() revisar() end)
	K.Enganchar(b, "OnHide", function() listoAntes = nil revisar() end)
	Ob.Pintar()
	revisar()
end
Ob.Enganchar = enganchar

-- Fuera de combate se arma (el botón lo crea el motor al entrar al mundo).
N.Evento("PLAYER_ENTERING_WORLD", function()
	N.Despues(1, function() M.N.FueraDeCombate("rutas:objeto", enganchar) end)
end)
N.Escuchar("ALFA_GUIA_PASO", function() N.Despues(0.2, Ob.Pintar) end)
-- 1.5.1: la cuenta, cuando el motor ya evaluó (antes con el QUEST_LOG_UPDATE crudo,
-- que llega antes: «2 de 5» se quedaba una atrás).
N.Escuchar("ALFA_GUIA_AVANCE", function() if enganchado then Ob.Pintar() end end)
-- (una cuenta que sube no cambia el estado de ningún paso: no hay ALFA_GUIA_AVANCE. El
-- diario avisa primero al motor, rutas.guia en MotorFlecha.lua, que queda por evaluar:
-- la vista que se pide aquí ya sale al día)
M.AlDiario("objeto", function() if enganchado then Ob.Pintar() end end)
N.Escuchar("ALFA_GUIA_PASO", function() if enganchado then Ob.Pintar() end end)
N.Evento("PLAYER_TARGET_CHANGED", function() local b = Ob.Boton() if b and b.alfaAro then listoAntes = nil revisar() end end)
-- La recarga empezó o terminó (la de tus objetos).
N.Evento("BAG_UPDATE_COOLDOWN", function() local b = Ob.Boton() if enganchado and b and b.alfaAro and b.alfaLleva then revisar() end end)
