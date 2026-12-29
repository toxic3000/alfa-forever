-- Alfa - Combate: con la vida baja, con qué salvarte (1.9.7, punto 6). toxic3000 / La Jauría. GPL-3.0.
--
-- Un cuadro a la izquierda del ícono de la rotación (parte del mismo marco: se mueve y se apaga con él). Sale con la vida
-- bajo el 35 %, el mismo límite de «En peligro» de Curación, y enseña lo mejor que tienes LISTO:
--   en pelea      tu poción de vida; si no, tu piedra de salud; si no, tu defensa (Df.EMERGENCIA de Defensas.lua);
--   fuera, con un enemigo elegido      tu venda (en pelea el primer golpe la corta).
-- Qué llevas lo dice Alfa_Inicio/Comida.lua (la misma cuenta del botón «Curarte»). Una recarga que no se puede leer no
-- cuenta como lista. Solo muestra: nada se aprieta, no toma el ratón y no suena.
-- Tu vida, de dos formas:
--   * se puede leer: se compara y el cuadro sale entero, con su tecla si está en tus barras;
--   * llega en secreto: Alfa no sabe si está baja. El ícono se pinta sumando luz con el color de una curva del juego (la
--     técnica de Alfa_Curacion/Peligro.lua): blanco bajo el límite y NEGRO arriba, y sumar negro no se ve. Lo decide el
--     juego; por eso ahí no hay fondo ni tecla, que no se podrían esconder.
--   * sin curvas, sin Curación o si algo falla: no sale nada.
--
--   Vb.Pintar(marco, tam, ya)   Vb.Opcion(enPelea) -> { objeto | hechizo, nombre } | nil

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local Vb = {}
M.VidaBaja = Vb

local type, ipairs, rawget = type, ipairs, rawget
local ESP = K.ESP
local BLANCO = "Interface\\Buttons\\WHITE8x8"
Vb.CADA = 0.3          -- s entre miradas
Vb.BOLSAS_CADA = 1     -- s entre dos lecturas de tus bolsas, solo si cambiaron
Vb.LIMITE = 0.35
local VENDADO = 11196  -- «Vendado recientemente»

local function curacion()
	local C = rawget(_G, "AlfaCuracion")
	return type(C) == "table" and C or nil
end

---------------------------------------------------------------------------
-- Qué tienes listo
---------------------------------------------------------------------------
local pocion, venda, piedra
local sucio, leidoEn = true, -100
local op = {}

local function bolsas()
	local ahora = GetTime()
	if not sucio or ahora - leidoEn < Vb.BOLSAS_CADA then return end
	sucio, leidoEn = false, ahora
	local I = rawget(_G, "AlfaInicio")
	pocion, venda, piedra = M.Llamar(type(I) == "table" and I.ParaCurar or nil)
end

local function listo(id)
	if not id then return false end
	local C, CI = rawget(_G, "C_Container"), rawget(_G, "C_Item")
	local f = type(C) == "table" and C.GetItemCooldown or type(CI) == "table" and CI.GetItemCooldown or rawget(_G, "GetItemCooldown")
	if type(f) ~= "function" then return false end
	local ini, dur, corre = M.Llamar(f, id)
	if M.Secreto(corre) then return false end
	ini, dur = N.LeerNumero(ini), N.LeerNumero(dur)
	if not ini or not dur or corre == 0 or corre == false then return false end -- (0: espera a que acabe la pelea)
	return dur <= 1.6 or ini + dur <= GetTime()
end

local function objeto(id)
	op.objeto, op.hechizo = id, nil
	return op
end

-- Un efecto tuyo que impide usarla (Alma debilitada, Contención). Si el juego no lo deja leer, se cuenta como puesto.
local function impedida(d)
	for _, id in ipairs(d.sinBuff or {}) do
		local n = M.NombreHechizo(id)
		if n and M.Prioridad.Tiene(n) ~= false then return true end
	end
	return false
end

local function defensa()
	local P, Df = M.Prioridad, M.Defensas
	for _, d in ipairs(Df.EMERGENCIA[M.Clase() or ""] or {}) do
		if not (d.noTanque and Df.EsTanque()) and not (d.mundo and M.EnGrupo()) and not impedida(d) then
			local id, nombre = P.Resolver(d.id)
			if id and M.Legible(M.Llamar(C_Spell and C_Spell.IsSpellUsable, id)) == true and P.Falta(id, nombre) <= 0 then
				op.objeto, op.hechizo = nil, id
				return op
			end
		end
	end
	return nil
end

function Vb.Opcion(enPelea)
	bolsas()
	if not enPelea then
		local n = M.NombreHechizo(VENDADO)
		if listo(venda) and not (n and M.Prioridad.Tiene(n) == true) then return objeto(venda) end
		return nil
	end
	if listo(pocion) then return objeto(pocion) end
	if listo(piedra) then return objeto(piedra) end
	return defensa()
end

---------------------------------------------------------------------------
-- El cuadro
---------------------------------------------------------------------------
local c -- { Lleno (con caja y tecla), Suma (solo luz) }
local function crear(f)
	if c then return c end
	c = CreateFrame("Frame", nil, f)
	c:EnableMouse(false)
	local a = CreateFrame("Frame", nil, c)
	a:SetAllPoints(c)
	a.caja = K.Caja(a, { fondo = "hundido", borde = "peligro", corte = K.CORTE.casilla })
	a.Icono = a:CreateTexture(nil, "ARTWORK")
	a.Icono:SetPoint("TOPLEFT", a, "TOPLEFT", 2, -2)
	a.Icono:SetPoint("BOTTOMRIGHT", a, "BOTTOMRIGHT", -2, 2)
	a.Icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	a.Tecla = K.Texto(a, "numero", "texto")
	a.Tecla:SetPoint("BOTTOM", a, "BOTTOM", 0, 3)
	local s = CreateFrame("Frame", nil, c)
	s:SetAllPoints(c)
	s.Icono = s:CreateTexture(nil, "ARTWORK")
	s.Icono:SetPoint("TOPLEFT", s, "TOPLEFT", 3, -3)
	s.Icono:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", -3, 3)
	s.Icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	s.Icono:SetBlendMode("ADD")
	s.lados = {}
	for i, p in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
		local t = s:CreateTexture(nil, "OVERLAY")
		t:SetTexture(BLANCO)
		t:SetPoint(p[1])
		t:SetPoint(p[2])
		if i <= 2 then t:SetHeight(2) else t:SetWidth(2) end
		t:SetBlendMode("ADD")
		s.lados[i] = t
	end
	a:Hide()
	s:Hide()
	c.Lleno, c.Suma = a, s
	return c
end
function Vb.Marco() return c end

local function esconder()
	if c then c.Lleno:Hide() c.Suma:Hide() c.alfaBajo = nil end
end

local function icono(o)
	local Cl = N.Cliente
	if o.objeto then return Cl.IconoObjeto and Cl.IconoObjeto(o.objeto) end
	return M.IconoHechizo(o.hechizo)
end

local curvas
local function armarCurvas()
	local C = curacion()
	if not (C and C.CurvaVidaBaja) then return nil end
	local blanca, roja = M.Llamar(C.CurvaVidaBaja, 1, 1, 1), M.Llamar(C.CurvaVidaBaja, 0.78, 0.15, 0.11)
	return blanca and roja and { blanca, roja } or nil
end

-- Con la vida en secreto: el juego pone el color. -> true si lo aceptó
local function sumar(s)
	if curvas == nil then curvas = armarCurvas() or false end
	local f = rawget(_G, "UnitHealthPercent")
	if not curvas or type(f) ~= "function" then return false end
	local r, g, b = f("player", true, curvas[1]):GetRGB()
	s.Icono:SetVertexColor(r, g, b, 1)
	r, g, b = f("player", true, curvas[2]):GetRGB()
	for i = 1, 4 do s.lados[i]:SetVertexColor(r, g, b, 1) end
	return true
end

local mirado = -100
function Vb.Pintar(f, tam, ya)
	local ahora = GetTime()
	if not ya and ahora >= mirado and ahora - mirado < Vb.CADA then return end
	mirado = ahora
	if M.Desbloqueado() or M.Legible(M.Llamar(UnitIsDeadOrGhost, "player")) == true then return esconder() end
	local C = curacion()
	local limite = C and N.LeerNumero(M.Llamar(C.LimiteVidaBaja)) or Vb.LIMITE
	local v = M.Prioridad.VidaPct("player")
	if v and (v <= 0 or v >= limite * 100) then return esconder() end
	-- (nil también si no hay función o no contesta: sin curva que la lea, tampoco sale)
	local o = Vb.Opcion(M.EnCombate())
	if not o then return esconder() end
	crear(f)
	c:SetSize(tam, tam)
	c:ClearAllPoints()
	c:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", -ESP.s, 0)
	local parte = v and c.Lleno or c.Suma
	local otra = v and c.Suma or c.Lleno
	otra:Hide()
	local clave = (o.objeto and "o" or "h") .. (o.objeto or o.hechizo)
	if parte.alfaClave ~= clave then
		parte.alfaClave = clave
		parte.Icono:SetTexture(icono(o) or K.Lobo("atento"))
		if v then
			local R = M.Rotacion
			local t = M.Opt("tecla") and (o.objeto and R.TeclaObjeto(o.objeto) or o.hechizo and R.Tecla(o.hechizo)) or ""
			K.Escribir(parte.Tecla, t)
			if t ~= "" then R.CaberTecla(parte.Tecla, "numero", tam - 6) end
		end
	end
	if v then
		parte:Show()
		if not c.alfaBajo then
			c.alfaBajo = true
			M.Defensas.Salio("vida")
		end
	else
		c.alfaBajo = nil
		parte:SetShown(M.Llamar(sumar, parte) == true)
	end
end

-- Cambiaron tus barras o tus teclas.
function Vb.Olvidar() if c then c.Lleno.alfaClave = nil end end

N.Evento("BAG_UPDATE_DELAYED", function() sucio = true end)
N.Evento("PLAYER_REGEN_DISABLED", function() curvas = nil end) -- (la escala de la vida se averigua fuera de pelea)
