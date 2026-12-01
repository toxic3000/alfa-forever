-- Alfa - Comercio: «Siguiente de mi guía» en la ventana de oficios del juego (1.5.1).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Con una guía de oficio de Alfa abierta (Alfa_Rutas/Oficios.lua) y la ventana
-- de ese oficio abierta, una placa chica bajo la ventana dice qué receta pide el
-- paso en que vas («Haz Venda de lino hasta 40») y su botón la marca en la lista
-- del juego para que la tengas a la mano. Solo la marca: Alfa nunca fabrica por
-- ti, nada en combate, y la placa va bajo las pestañas de la ventana
-- (Pestanas.lua: M.BajoPestanas), sin tocar los marcos del juego.
--
--   Sg.Receta() -> { linea, spell, item, titulo } | nil   (la del paso vivo, si es de este oficio)
--   Sg.Marcar() -> ok, motivo ("combate" | "nada" | "ventana" | "lista")
--   Sg.Pintar()  ;  Sg.Placa()

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, pcall, rawget, tonumber, format = type, pcall, rawget, tonumber, string.format

local Sg = {}
M.SiguienteGuia = Sg

local abierta = false
local placa
local PLACA_W, PLACA_H = 340, 40

local function TS() local t = rawget(_G, "C_TradeSkillUI") return type(t) == "table" and t or nil end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

-- La ventana de oficios que se ve (la de ahora o la clásica).
function Sg.Ventana()
	for _, n in ipairs({ "ProfessionsFrame", "TradeSkillFrame" }) do
		local f = rawget(_G, n)
		if type(f) == "table" and f.IsShown and f:IsShown() then return f, n end
	end
	return nil
end

-- La línea del oficio abierto en la ventana del juego.
function Sg.LineaAbierta()
	local t = TS()
	if not (t and type(t.GetBaseProfessionInfo) == "function") then return nil end
	local ok, b = pcall(t.GetBaseProfessionInfo)
	if not (ok and type(b) == "table") then return nil end
	return M.LineaDeProfesion and M.LineaDeProfesion(b) or nil
end

function Sg.Receta()
	local AR = rawget(_G, "AlfaRuta")
	if not (type(AR) == "table" and type(AR.RecetaOficioViva) == "function") then return nil end
	local linea = Sg.LineaAbierta()
	if not linea then return nil end
	local ok, r = pcall(AR.RecetaOficioViva, linea)
	return ok and type(r) == "table" and r or nil
end

local function nombreReceta(r)
	local CS = rawget(_G, "C_Spell")
	local n = type(CS) == "table" and CS.GetSpellName and select(2, pcall(CS.GetSpellName, r.spell))
	if type(n) == "string" and n ~= "" and not N.Secreto(n) then return n end
	if r.item and M.NombreObjeto then return M.NombreObjeto(r.item) end
	return r.titulo or ("#" .. tostring(r.spell))
end
Sg.Nombre = nombreReceta

-- La respuesta del juego a OpenRecipe (OPEN_RECIPE_RESPONSE, síncrono).
local respuesta
N.Evento("OPEN_RECIPE_RESPONSE", function(_, receta)
	if not (issecretvalue and issecretvalue(receta)) then respuesta = tonumber(receta) end
end)

-- La ventana clásica: el renglón con ese nombre.
local function marcarClasica(nombre)
	local num, info, sel = rawget(_G, "GetNumTradeSkills"), rawget(_G, "GetTradeSkillInfo"), rawget(_G, "TradeSkillFrame_SetSelection")
	if not (type(num) == "function" and type(info) == "function" and type(sel) == "function") then return false end
	local okN, n = pcall(num)
	n = okN and N.LeerNumero and N.LeerNumero(n) or (okN and tonumber(n)) or 0
	for i = 1, n do
		local okI, nom, tipo = pcall(info, i)
		if okI and nom == nombre and tipo ~= "header" then
			pcall(sel, i)
			local idx = rawget(_G, "GetTradeSkillSelectionIndex")
			if type(idx) ~= "function" then return true end
			local okS, elegido = pcall(idx)
			return okS and N.LeerNumero(elegido) == i or false
		end
	end
	return false
end

function Sg.Marcar()
	if enCombate() then return false, "combate" end
	local r = Sg.Receta()
	if not r then return false, "nada" end
	if not Sg.Ventana() then return false, "ventana" end
	local t = TS()
	-- 1. La del juego, de C: la ventana responde sola (sin que Alfa toque sus marcos) y
	-- avisa OPEN_RECIPE_RESPONSE al momento (es síncrono). Solo con esa respuesta, y
	-- para esa receta, se da por marcada (1.5.1: antes bastaba con que no diera error).
	if t and type(t.OpenRecipe) == "function" then
		respuesta = nil
		pcall(t.OpenRecipe, r.spell)
		local listo = respuesta == r.spell
		respuesta = nil
		if listo then return true end
	end
	-- 2. La ventana clásica (y se revisa que el renglón quedó elegido).
	if marcarClasica(nombreReceta(r)) then return true end
	return false, "lista"
end

local function alClic()
	local ok, motivo = Sg.Marcar()
	if ok then return end
	local r = Sg.Receta()
	local texto
	if motivo == "combate" then texto = L["En combate no se puede: espera a que termine."]
	elseif motivo == "lista" and r then texto = format(L["No la encontré en la lista: búscala por su nombre, %s."], nombreReceta(r))
	else texto = L["Tu guía de oficio no pide una receta en este paso."] end
	if K and K.Aviso then
		K.Aviso({ titulo = L["Siguiente de mi guía"], texto = texto, icono = "ic-oficios", tono = "aviso" })
	else
		N.Imprimir(texto)
	end
end

local function armarPlaca()
	if placa then return placa end
	if not (K and K.Raiz) then return nil end
	placa = CreateFrame("Frame", nil, K.Raiz())
	placa:SetSize(PLACA_W, PLACA_H)
	placa.caja = K.Caja(placa, { fondo = "fondo", borde = "linea", corte = K.CORTE.panel })
	placa.Icono = K.Icono(placa, "ic-oficios", 16, "acento")
	placa.Icono:SetPoint("LEFT", placa, "LEFT", K.ESP.m, 0)
	placa.Boton = K.Boton(placa, L["Siguiente de mi guía"], alClic, { tipo = "secundario", tam = "chico",
		ayuda = L["Marca en la lista del juego la receta que pide tu guía ahora. Alfa nunca fabrica por ti."] })
	placa.Boton:SetPoint("RIGHT", placa, "RIGHT", -K.ESP.m, 0)
	placa.Texto = K.Texto(placa, "pequeno", "texto")
	placa.Texto:SetPoint("LEFT", placa.Icono, "RIGHT", K.ESP.s, 0)
	placa.Texto:SetPoint("RIGHT", placa.Boton, "LEFT", -K.ESP.s, 0)
	placa.Texto:SetWordWrap(true)
	if placa.Texto.SetMaxLines then placa.Texto:SetMaxLines(2) end
	placa.Texto:SetJustifyH("LEFT")
	placa:Hide()
	return placa
end

-- Bajo las pestañas de la ventana (nada de Alfa encima de ellas).
function Sg.Colocar()
	local f = Sg.Ventana()
	if not (placa and f) then return end
	local bajo = M.BajoPestanas and M.BajoPestanas(f, nil, nil, placa) or 2
	if placa.alfaBajo == bajo and placa.alfaPadre == f and placa:GetNumPoints() > 0 then return end
	placa.alfaBajo, placa.alfaPadre = bajo, f
	placa:ClearAllPoints()
	placa:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -bajo)
	if f.GetFrameStrata then placa:SetFrameStrata(f:GetFrameStrata()) end
end

function Sg.Pintar()
	local f = Sg.Ventana()
	local r = abierta and f and Sg.Receta() or nil
	if not r then
		if placa then placa:Hide() end
		return false
	end
	local p = armarPlaca()
	if not p then return false end
	K.Escribir(p.Texto, format(L["Tu guía: %s"], r.titulo or nombreReceta(r)))
	Sg.Colocar()
	p:Show()
	return true
end
function Sg.Placa() return placa end

local function luego() if N.Una then N.Una("comercio.siguienteGuia", 0.3, Sg.Pintar, { fueraDeCombate = true }) else Sg.Pintar() end end
N.Evento("TRADE_SKILL_SHOW", function() abierta = true luego() end)
N.Evento("TRADE_SKILL_CLOSE", function() abierta = false if placa then placa:Hide() end end)
N.Evento("TRADE_SKILL_DATA_SOURCE_CHANGED", luego)
N.Evento("SKILL_LINES_CHANGED", function() if abierta then luego() end end)
N.Escuchar("ALFA_GUIA", function() if abierta then luego() end end)
N.Escuchar("ALFA_GUIA_VISTA", function() if abierta then luego() end end)
N.Escuchar("ALFA_GUIAS", function() if abierta then luego() end end)
