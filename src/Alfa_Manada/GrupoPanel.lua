-- Alfa - La Jauría: el panel del grupo (1.5.0, oleada 3). toxic3000 / La Jauría. GPL-3.0.
--
-- Un panel chico que se arrastra, con una fila por cada quien de tu grupo que
-- usa Alfa (Grupo.lua): su nombre con el color de su clase, nivel y
-- experiencia, el paso de la guía en que va (u «Otra guía») y si está caído,
-- lejos o desconectado. Clic en una fila: la flecha lo sigue (Seguir.lua).
-- Sale solo cuando el grupo oye a alguien con Alfa, salvo que lo hayas
-- cerrado (party.panel en falso); se esconde con Alfa oculto y en combate si
-- así lo pides (ui.combat = "hide"; con «fade», 1.5.1, tenue y sin tomar el ratón). Su lugar: party.panelPos (como siempre:
-- { "CENTER", x, y }), y «Acomodar la pantalla» lo mueve (AlfaPartyPanel).
-- /alfa party lo abre o lo cierra; /alfa party debug, lo que el grupo oye.
--
-- Mientras el motor traiga su Party, su panel manda y este no se arma.
--   Gp.Pintar() ; Gp.Alternar(texto) ; Gp.Marco() ; Gp.Filas(lista) -> { { nombre, nivel, paso } }

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local U, L = M.U, M.L

local type, ipairs, floor, concat = type, ipairs, math.floor, table.concat

local Gp = {}
M.GrupoPanel = Gp

local ANCHO, MARGEN, CABEZA = 260, 10, 26
local PUNTO = "  \194\183  "
local CADA = 2

local F
local enPelea = false

local function G() return M.GrupoAlfa end
local function propio() return not (G() and G().Motor and G().Motor()) end
local function ajuste(r) return N.Ajuste(r) end

local function lista()
	local g = G()
	return g and g.Lista and g.Lista() or {}
end

local function quiere()
	if not (propio() and ajuste("party.panel") and G() and G().Activo()) then return false end
	if N.Oculto and N.Oculto() then return false end
	if enPelea and ajuste("ui.combat") == "hide" then return false end
	local l = lista()
	return #l > 0 and l
end

-- Los textos de una fila: nombre (con su color), nivel, paso.
function Gp.Filas(l)
	local out = {}
	for i, e in ipairs(l or lista()) do
		local nombre = e.nombre
		if e.clase then
			local r, g, b = U.ColorTexto(e.clase)
			nombre = ("|cff%02x%02x%02x"):format(floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5)) .. nombre .. "|r"
		end
		local nivel = e.nivel and L["Nivel %d"]:format(e.nivel) or ""
		if e.xp then nivel = nivel .. PUNTO .. L["%d %% de exp."]:format(e.xp) end
		local partes = {}
		if e.paso then partes[#partes + 1] = e.paso elseif e.otraGuia then partes[#partes + 1] = L["Otra guía"] end
		if e.desconectado then partes[#partes + 1] = L["Desconectado"] end
		if e.caido then partes[#partes + 1] = L["Caído"] end
		if e.lejos then partes[#partes + 1] = L["Lejos"] end
		out[i] = { nombre = nombre, nivel = nivel, paso = concat(partes, PUNTO) }
	end
	return out
end

local function colocar()
	if not F then return end
	F:ClearAllPoints()
	local p = ajuste("party.panelPos")
	if type(p) == "table" and type(p[1]) == "string" then
		F:SetPoint(p[1], UIParent, p[1], p[2] or 0, p[3] or 0)
	else
		F:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 280, -220)
	end
end

local function seguir(fila)
	local S = M.Seguir
	if fila and fila.nombre and S and S.A then
		-- 1.5.1: la clave completa de la fila (Grupo.lua): el nombre corto no lleva el
		-- apellido de Forever y con él la flecha nunca encontraba a nadie.
		S.A({ clave = fila.clave or U.Clave(fila.nombre), nombre = fila.nombre, tipo = "grupo" })
	end
end

local function fila(i)
	local r = F.filas[i]
	if r then return r end
	r = CreateFrame("Button", nil, F)
	r.velo = K.Velo(r, K.CORTE.chico, 0.07)
	r.velo:Hide()
	r.Nombre = K.Texto(r, "cuerpo", "texto")
	r.Nombre:SetPoint("TOPLEFT", r, "TOPLEFT", 0, -3)
	r.Nivel = K.Texto(r, "pequeno", "textoSuave")
	r.Nivel:SetPoint("TOPRIGHT", r, "TOPRIGHT", 0, -4)
	r.Nivel:SetJustifyH("RIGHT")
	r.Nombre:SetPoint("RIGHT", r.Nivel, "LEFT", -6, 0)
	r.Paso = K.Texto(r, "pequeno", "textoSuave")
	r.Paso:SetPoint("TOPLEFT", r.Nombre, "BOTTOMLEFT", 0, -2)
	r.Paso:SetPoint("RIGHT", r, "RIGHT", 0, 0)
	r:SetScript("OnClick", function(self) seguir(self.alfaFila) end)
	r:SetScript("OnEnter", function(self)
		self.velo:Show()
		local e = self.alfaFila
		local donde = e and e.unidad and U.PosUnidad and U.PosUnidad(e.unidad)
		K.MostrarInfo(self, e and e.nombre or "", donde and L["Clic: la flecha te lleva con esa persona."]
			or L["El juego no dice dónde está (en una instancia, o muy lejos)."])
	end)
	r:SetScript("OnLeave", function(self) self.velo:Hide() K.OcultarInfo(self) end)
	F.filas[i] = r
	return r
end

local function armar()
	if F then return end
	F = CreateFrame("Frame", "AlfaPartyPanel", N.Capa or UIParent)
	F:SetFrameStrata("MEDIUM")
	F:SetClampedToScreen(true)
	F:SetMovable(true)
	F:EnableMouse(true)
	F:RegisterForDrag("LeftButton")
	F:SetWidth(ANCHO)
	F.caja = K.Caja(F, { corte = K.CORTE.panel })
	F.Titulo = K.Texto(F, "pequeno", "textoSuave")
	F.Titulo:SetPoint("TOPLEFT", F, "TOPLEFT", MARGEN, -8)
	F.Titulo:SetText(L["Grupo"])
	F.X = K.BotonIcono(F, "ic-cerrar", function() N.PonerAjuste("party.panel", false) end, { tam = 18, icono = 10, ayuda = L["Cerrar"] })
	F.X:SetPoint("TOPRIGHT", F, "TOPRIGHT", -4, -4)
	F.filas = {}
	local moviendo = false
	F:SetScript("OnDragStart", function(self)
		if N.ArrastreBloqueado and N.ArrastreBloqueado() then return end
		moviendo = true
		self:StartMoving()
	end)
	F:SetScript("OnDragStop", function(self)
		if not moviendo then return end
		moviendo = false
		self:StopMovingOrSizing()
		local cx, cy = self:GetCenter()
		local ux, uy = UIParent:GetCenter()
		local s = (self:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
		if cx and ux then N.PonerAjuste("party.panelPos", { "CENTER", floor(cx * s - ux + 0.5), floor(cy * s - uy + 0.5) }) end
	end)
	F.Place = colocar
	colocar()
	F:Hide()
end

local function repintar(l)
	if not (F and F:IsShown()) then return end
	l = l or lista()
	if #l == 0 then return F:Hide() end
	local textos = Gp.Filas(l)
	local y = CABEZA
	for i, e in ipairs(l) do
		local r = fila(i)
		local t = textos[i]
		r.alfaFila = e
		r.Nombre:SetText(t.nombre)
		r.Nivel:SetText(t.nivel)
		r.Paso:SetText(t.paso)
		r.Paso:SetShown(t.paso ~= "")
		local h = 6 + (K.AlDia(r.Nombre):GetStringHeight() or 13)
		if t.paso ~= "" then h = h + 2 + (K.AlDia(r.Paso):GetStringHeight() or 11) end
		h = floor(h + 4 + 0.5)
		r:SetHeight(h)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", F, "TOPLEFT", MARGEN, -y)
		r:SetPoint("RIGHT", F, "RIGHT", -MARGEN, 0)
		r:Show()
		y = y + h + 2
	end
	for i = #l + 1, #F.filas do F.filas[i]:Hide() end
	-- 1.8.8 (grupo, M12): una línea con quienes del grupo no usan Alfa (o no comparten), para que no parezca que faltan
	local sin = G() and G().SinAlfa and G().SinAlfa() or {}
	if #sin > 0 then
		if not F.Pie then
			F.Pie = K.Texto(F, "pequeno", "textoTenue")
			F.Pie:SetJustifyH("LEFT")
		end
		K.Escribir(F.Pie, string.format(L["Sin Alfa: %s"], concat(sin, ", ")))
		F.Pie:ClearAllPoints()
		F.Pie:SetPoint("TOPLEFT", F, "TOPLEFT", MARGEN, -y)
		F.Pie:SetWidth(ANCHO - MARGEN * 2)
		if K.Encajar then K.Encajar(F.Pie, ANCHO - MARGEN * 2, { "pequeno" }) end
		F.Pie:Show()
		y = y + (K.AlDia(F.Pie):GetStringHeight() or 11) + 4
	elseif F.Pie then
		F.Pie:Hide()
	end
	F:SetHeight(floor(y + MARGEN - 2 + 0.5))
	if Gp.Atenuar then Gp.Atenuar() end -- (una fila nueva en combate tampoco toma el ratón)
end

-- 1.5.1: «Atenuar» en combate (ui.combat = "fade"): tenue y sin tomar el ratón
-- (ni la X ni las filas: el clic pasa al mundo).
local ATENUADO = 0.35
local function atenuar()
	if not F then return end
	local si = enPelea and ajuste("ui.combat") == "fade"
	F:SetAlpha(si and ATENUADO or 1)
	F:EnableMouse(not si)
	if F.X then F.X:EnableMouse(not si) end
	for _, r in ipairs(F.filas or {}) do r:EnableMouse(not si) end
end
Gp.Atenuar = atenuar

function Gp.Pintar()
	local l = quiere()
	if not l then
		if F then F:Hide() end
		N.Quitar("manada.grupoPanel")
		return
	end
	armar()
	F:Show()
	repintar(l)
	atenuar()
	N.Cada("manada.grupoPanel", CADA, function() repintar(nil) end)
end

local function porQueNo()
	if not (ajuste("party.share") or ajuste("party.show")) then
		return L["Compartir con tu grupo está apagado: préndelo en Ajustes > Misiones > Grupo."]
	end
	if not (G() and G().Activo()) then return L["El panel del grupo sale en grupo (no en banda)."] end
	if #lista() == 0 then
		return L["Nadie de tu grupo ha dicho todavía que usa Alfa. El panel se abre solo en cuanto alguien lo diga."]
	end
	if N.Oculto and N.Oculto() then return L["Alfa está oculto: muéstralo para ver el panel del grupo."] end
	if enPelea and ajuste("ui.combat") == "hide" then return L["El panel del grupo vuelve al terminar la pelea."] end
	return nil
end

function Gp.Alternar(texto)
	if type(texto) == "string" and texto:lower():match("^%s*debug") then
		for _, l in ipairs(G().Diagnostico()) do N.Imprimir(l) end
		return
	end
	if F and F:IsShown() then return N.PonerAjuste("party.panel", false) end
	N.PonerAjuste("party.panel", true)
	Gp.Pintar()
	if not (F and F:IsShown()) then
		local por = porQueNo()
		if por then N.Imprimir(por) end
	end
end

function Gp.Marco() return F end

N.Escuchar("PARTY_LIVE", function() if propio() then Gp.Pintar() end end)
N.Escuchar("PARTY_PROGRESS", function() if propio() then Gp.Pintar() end end)
N.Escuchar("PARTY_PANEL", function() if propio() then Gp.Pintar() end end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if not propio() then return end
	if ruta == "party.panelPos" then colocar()
	elseif ruta == "" or ruta == "party" or ruta == "party.panel" or ruta == "party.show" or ruta == "party.share"
		or ruta == "ui.shown" or ruta == "ui.combat" or ruta == "ui.hidden" then
		Gp.Pintar()
	end
end)
N.Evento("PLAYER_REGEN_DISABLED", function() enPelea = true if F and F:IsShown() then Gp.Pintar() end end)
N.Evento("PLAYER_REGEN_ENABLED", function() enPelea = false if propio() and ajuste("party.panel") then Gp.Pintar() end end)
N.AlConectar(function()
	if propio() then
		-- /alfa party: el del motor mientras esté; sin él, este.
		N.Comando("party", Gp.Alternar, L["muestra o esconde el panel del grupo"])
		Gp.Pintar()
	end
end)
