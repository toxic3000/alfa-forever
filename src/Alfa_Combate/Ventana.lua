-- Alfa - Combate: la ventana del medidor de daño (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.3.7 (pedido de Toxic: «una gráfica de barras con los de tu grupo, por
-- default y que no sea tan invasivo»). Una gráfica pequeña de 220 px con
-- barras de 16 px del color de cada clase:
--   * De fábrica en «automático» (combate.medidorModo = "auto"): sale sola en
--     grupo, en banda o dentro de una mazmorra. 1.9.1 (pedido de Toxic): yendo
--     solo por el mundo sale al pelear y se esconde 20 s después.
--     "siempre" la deja a la vista y "apagado" no la saca nunca sola.
--   * Arriba, una línea: «DPS · 1:23». Lo demás (qué se mide, qué pelea,
--     anunciar, empezar de cero, ajustes) va en su clic derecho.
--   * En grupo, 5 filas (tu grupo entero); en banda, combate.filasBanda. Tu
--     fila siempre se ve: si no estás en el top, sale al final, aparte.
--   * De fábrica abajo a la derecha, arriba de tus barras (sin taparlas, con
--     M.SinTapar de Resumen.lua). Se arrastra fuera de combate y también con
--     «Mover marcos» o «Acomodar la pantalla» (es un marco de M.Marco).
--   * Se atenúa 10 s después de la pelea; al pasar el ratón vuelve.
--   * En combate no atrapa clics: ni ella, ni su X, ni sus filas.
--   * Su X la esconde hasta tu próximo grupo (AlfaNucleoCharDB.combate.
--     medidorCerrado guarda si estabas en grupo al cerrarla). Para apagarla
--     del todo, Ajustes. /alfa dps la abre o la cierra a mano.
--   * Sin C_DamageMeter en el cliente nunca sale sola (la página explica
--     por qué). Con el registro del juego apagado, Lya lo dice una vez.
--   * Solo se repinta si algo cambió (fuera de combate, por una firma de lo
--     que se ve); en combate los números llegan secretos y se pintan tal cual.
-- También da las filas del top a la página (M.CrearFila, M.PintarFila).

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local D = M.Medidor
local V = {}
M.Ventana = V

local type, ipairs, pairs, pcall, floor, max, min, format, tonumber, tostring = type, ipairs, pairs, pcall, math.floor, math.max, math.min, string.format, tonumber, tostring
local ESP = K.ESP

---------------------------------------------------------------------------
-- Una fila del top (la usa también la página)
---------------------------------------------------------------------------
local BLANCO = "Interface\\Buttons\\WHITE8X8"

local function infoFila(self)
	local x, r = self.alfaDato, self.alfaLectura
	if not (x and r) then return nil end
	if M.Secreto(x.nombre) or M.Secreto(x.valor) or M.Secreto(x.porSeg) then
		return L["En combate"], L["El juego oculta los números exactos mientras peleas: la barra y la cifra se ven, el detalle al salir de combate."]
	end
	local t = r.tipo
	local lineas = {}
	-- 1.4.2: cortes y limpiezas son veces; el daño recibido, sin «por segundo».
	if t.cuenta then
		lineas[#lineas + 1] = format(L["%s: %s veces"], t.texto, D.Numero(x.valor))
	elseif t.recibido then
		lineas[#lineas + 1] = format("%s: %s", t.texto, D.Numero(x.valor))
	elseif t.porSeg then
		lineas[#lineas + 1] = format("%s: %s", t.texto, D.Numero(x.porSeg))
		lineas[#lineas + 1] = format("%s: %s", t.curacion and L["Curación"] or L["Daño"], D.Numero(x.valor))
	else
		lineas[#lineas + 1] = format("%s: %s", t.texto, D.Numero(x.valor))
		lineas[#lineas + 1] = format("%s: %s", t.curacion and L["CPS"] or L["DPS"], D.Numero(x.porSeg))
	end
	local total = r.total
	if not M.Secreto(total) and type(total) == "number" and total > 0 and type(x.valor) == "number" then
		lineas[#lineas + 1] = format(L["%d %% del total"], floor(x.valor * 100 / total + 0.5))
	end
	-- 1.3.7: en la gráfica, el clic abre su detalle (Detalle.lua).
	if self.alfaCompacta then lineas[#lineas + 1] = L["Clic: sus hechizos y su parte del grupo."] end
	return tostring(x.nombre or "?"), lineas
end

-- compacta (1.3.7): la de la gráfica, con letra chica y sin la otra cifra.
function M.CrearFila(padre, alto, compacta)
	local f = CreateFrame("Frame", nil, padre)
	f:SetHeight(alto or 22)
	f:EnableMouse(true)
	f.alfaCompacta = compacta and true or nil
	f.Pista = K.Plano(f, "hundido", "BACKGROUND", 0)
	f.Pista:SetAllPoints(f)
	f.Barra = CreateFrame("StatusBar", nil, f)
	f.Barra:SetAllPoints(f)
	f.Barra:SetStatusBarTexture(BLANCO)
	f.Barra:SetMinMaxValues(0, 1)
	f.Barra:SetValue(0)
	f.Yo = K.Plano(f.Barra, "acento", "OVERLAY", 2)
	f.Yo:SetWidth(compacta and 2 or 3)
	f.Yo:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.Yo:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	local letra = compacta and "pequeno" or "cuerpo"
	f.Pos = K.Texto(f.Barra, compacta and "pequeno" or "numero", "textoSuave")
	f.Pos:SetJustifyH("RIGHT")
	f.Pos:SetWidth(compacta and 14 or 20)
	f.Pos:SetPoint("LEFT", f, "LEFT", compacta and 2 or 4, 0)
	f.Valor = K.Texto(f.Barra, compacta and "pequeno" or "numero", "texto")
	f.Valor:SetJustifyH("RIGHT")
	f.Valor:SetPoint("RIGHT", f, "RIGHT", compacta and -ESP.xs or -ESP.s, 0)
	f.Otro = K.Texto(f.Barra, "pequeno", "textoTenue")
	f.Otro:SetJustifyH("RIGHT")
	f.Otro:SetPoint("RIGHT", f.Valor, "LEFT", compacta and 0 or -ESP.s, 0)
	f.Nombre = K.Texto(f.Barra, letra, "texto")
	f.Nombre:SetPoint("LEFT", f.Pos, "RIGHT", compacta and ESP.xs or ESP.s, 0)
	f.Nombre:SetPoint("RIGHT", f.Otro, "LEFT", -ESP.xs, 0)
	if compacta then f.Otro:Hide() end
	K.ConInfo(f, infoFila)
	return f
end

-- x: una fila de D.Leer; r: la lectura completa.
function M.PintarFila(f, x, r)
	f.alfaDato, f.alfaLectura = x, r
	f.Pos:SetText(tostring(x.pos))
	if M.Secreto(x.nombre) then
		f.Nombre:SetText(x.nombre)
	else
		local n = type(x.nombre) == "string" and x.nombre or "?"
		K.Escribir(f.Nombre, (n:gsub("%-.*$", "")))
	end
	local cr, cg, cb = D.Color(x.clase)
	f.Barra:SetStatusBarColor(cr, cg, cb, 0.55)
	local tope = r.max
	if not M.Secreto(tope) and (type(tope) ~= "number" or tope <= 0) then tope = 1 end
	pcall(f.Barra.SetMinMaxValues, f.Barra, 0, tope)
	-- Un secreto va tal cual a SetValue (sin `or`, que lo compararía).
	local valor = x.valor
	if not M.Secreto(valor) and type(valor) ~= "number" then valor = 0 end
	pcall(f.Barra.SetValue, f.Barra, valor)
	local t = r.tipo
	local principal, otro = x.valor, x.porSeg
	if t.porSeg then principal, otro = x.porSeg, x.valor end
	f.Valor:SetText(D.Numero(principal))
	-- 1.4.2: lo que se cuenta en veces o lo que recibes no lleva la otra cifra.
	if f.alfaCompacta or t.cuenta or t.recibido then f.Otro:SetText("") else f.Otro:SetText(D.Numero(otro)) end
	f.Yo:SetShown(x.yo and true or false)
	K.ColorTexto(f.Pos, x.aparte and "acento" or "textoSuave")
end

-- El estado sin filas: -> titulo, texto, boton (o nil)
function M.EstadoMedidor(r)
	if not r.ok then
		return L["El medidor no está disponible"], r.motivo
	end
	if D.Apagado() then
		return L["El registro de daño del juego está apagado"],
			L["Alfa lee el medidor oficial del juego. Enciéndelo y aquí verás el daño de tu grupo; su ventana puedes ocultarla en el Modo de edición."],
			D.AccionEncender()
	end
	if r.sinAnterior then
		return L["Todavía no hay una pelea anterior"], L["Después de tu segunda pelea, aquí ves la de antes."]
	end
	return L["Todavía no hay peleas"], L["Cuando tú o tu grupo peleen, aquí sale quién hace más daño."]
end

-- El subtítulo: "Grupo · pelea actual · 1:23".
function M.SubtituloMedidor(r)
	local _, ctx = D.Contexto()
	local partes = { ctx }
	for _, s in ipairs(D.SESIONES) do if s.clave == r.sesion then partes[#partes + 1] = s.texto end end
	local dur = D.Tiempo(r.dur)
	if dur then partes[#partes + 1] = dur end
	return table.concat(partes, "  \194\183  ")
end

---------------------------------------------------------------------------
-- La gráfica
---------------------------------------------------------------------------
V.ANCHO, V.FILA = 220, 16
local ANCHO, FILA, GAP, CAB, BORDE = V.ANCHO, V.FILA, 1, 20, 4
local ATENUA, TENUE = 10, 0.4
local PUNTO = { "BOTTOMRIGHT", "BOTTOMRIGHT", -16, 150 }
-- Abajo a la derecha, arriba de las barras; si tapa alguna, más a la izquierda o más arriba.
local LUGARES = { PUNTO, { "BOTTOMRIGHT", "BOTTOMRIGHT", -16, 200 }, { "BOTTOMRIGHT", "BOTTOMRIGHT", -100, 150 },
	{ "BOTTOMRIGHT", "BOTTOMRIGHT", -140, 150 }, { "BOTTOMRIGHT", "BOTTOMRIGHT", -190, 150 },
	{ "BOTTOMRIGHT", "BOTTOMRIGHT", -100, 220 }, { "BOTTOMRIGHT", "BOTTOMRIGHT", -240, 150 },
	{ "BOTTOMRIGHT", "BOTTOMRIGHT", -290, 180 } }

local v
local enGrupoAntes = false -- (1.9.1)
local aMano = false   -- la abriste tú (/alfa dps, el menú): sale aunque vayas solo
local verHasta        -- 1.9.1: yendo solo, hasta cuándo se queda tras la pelea (GetTime)
local SOLO_DESPUES = 20
local dichoX = false  -- «vuelve en tu próximo grupo», una vez por sesión

local function datos() return N.DatosPersonaje(M.ID) end

local function peleando()
	if M.enPelea then return true end
	return InCombatLockdown and InCombatLockdown() and true or false
end

local function base() return max(0.3, min(1, tonumber(M.Opt("opacidad")) or 1)) end

-- Lo que reciben el ratón: fuera de combate sí (se arrastra y tiene menú),
-- en combate nada.
local function raton(on)
	if not v then return end
	on = on and true or false
	v:EnableMouse(on)
	-- 1.4.2: la rueda (cambiar lo que mide) también se suelta en combate: la
	-- cámara es del jugador.
	if v.EnableMouseWheel then v:EnableMouseWheel(on) end
	v.Cerrar:EnableMouse(on)
	for _, f in ipairs(v.filas) do f:EnableMouse(on) end
	if v.Vacio.Boton then v.Vacio.Boton:EnableMouse(on) end
end

local function brillar()
	if not v then return end
	N.Quitar("combate.medidorAtenuar")
	v.alfaTenue = nil
	v:SetAlpha(base())
end

local function atenuar()
	if not (v and v:IsShown()) or peleando() then return end
	if v.IsMouseOver and v:IsMouseOver() then
		N.Una("combate.medidorAtenuar", ATENUA, atenuar)
		return
	end
	v.alfaTenue = true
	v:SetAlpha(max(0.2, base() * TENUE))
end

local function pedirAtenuar()
	if peleando() then brillar() return end
	if v and v.alfaTenue then return end
	N.Una("combate.medidorAtenuar", ATENUA, atenuar)
end

local function colocar()
	if not v then return end
	M.SinTapar(v, "Medidor", LUGARES)
end

local function crearVacio(padre)
	local e = CreateFrame("Frame", nil, padre)
	e.Titulo = K.Texto(e, "pequeno", "texto")
	e.Texto = K.Texto(e, "pequeno", "textoSuave")
	e.Boton = K.Boton(e, "", nil, { tipo = "acento", tam = "chico" })
	return e
end

local function pintarVacio(e, w, titulo, texto, boton)
	local y = 0
	K.Escribir(e.Titulo, titulo)
	e.Titulo:ClearAllPoints()
	e.Titulo:SetPoint("TOPLEFT", e, "TOPLEFT", 0, 0)
	y = K.Parrafo(e.Titulo, w, 2)
	K.Escribir(e.Texto, texto or "")
	e.Texto:ClearAllPoints()
	e.Texto:SetPoint("TOPLEFT", e, "TOPLEFT", 0, -(y + 2))
	y = y + 2 + K.Parrafo(e.Texto, w, 4)
	if boton then
		e.Boton:SetTexto(boton.texto)
		e.Boton.alClic = boton.alClic
		K.SeguroDe(e.Boton, boton)
		e.Boton:ClearAllPoints()
		e.Boton:SetPoint("TOPLEFT", e, "TOPLEFT", 0, -(y + ESP.xs))
		e.Boton:Show()
		y = y + ESP.xs + K.ALTO.botonChico
	else
		e.Boton:Hide()
	end
	e:SetSize(w, y)
	return y
end

local function crear()
	if v then return v end
	v = M.Marco("Medidor", L["Medidor de daño"], ANCHO, CAB + 40, PUNTO)
	v:SetScale(V.Escala()) -- 1.4.0 (42)
	v.Fondo = CreateFrame("Frame", nil, v)
	v.Fondo:SetAllPoints(v)
	v.Fondo:SetFrameLevel(v:GetFrameLevel())
	v.Fondo.caja = K.Caja(v.Fondo, { fondo = "fondo", alfaFondo = K.OPACIDAD.hud, borde = "linea", corte = K.CORTE.chico })
	v.Titulo = K.Texto(v.Fondo, "pequeno", "textoSuave")
	v.Titulo:SetPoint("TOPLEFT", v, "TOPLEFT", BORDE + 2, -4)
	v.Titulo:SetPoint("RIGHT", v, "RIGHT", -22, 0)
	v.Cerrar = K.BotonIcono(v.Fondo, "ic-cerrar", function() V.Cerrar() end,
		{ tam = 16, icono = 9, ayuda = L["Esconder hasta tu próximo grupo"], ayudaTexto = L["Para apagarlo del todo, en Ajustes de Combate."] })
	v.Cerrar:SetPoint("TOPRIGHT", v, "TOPRIGHT", -2, -2)
	v.filas = {}
	v.Vacio = crearVacio(v.Fondo)
	-- Se arrastra directo (fuera de combate) y recuerda dónde la dejas (el
	-- OnDragStop de M.Marco). Clic derecho: el menú.
	v:SetScript("OnDragStart", function(self) if not peleando() then self:StartMoving() end end)
	v:SetScript("OnMouseUp", function(self, boton)
		if boton == "RightButton" and not peleando() then V.Menu(self) end
	end)
	v:SetScript("OnEnter", function(self)
		if peleando() then return end
		brillar()
		if M.Desbloqueado() then return end
		K.MostrarInfo(self, L["Medidor de daño"], L["Arrástralo para moverlo. Clic en una barra: el detalle de esa persona. Rueda del ratón: cambia lo que mide. Clic derecho: anunciar y más."])
	end)
	v:SetScript("OnLeave", function(self)
		K.OcultarInfo(self)
		pedirAtenuar()
	end)
	-- 1.4.2: la rueda sobre la gráfica pasa a lo siguiente que mide (DPS,
	-- daño, curación, cortes...), sin abrir el menú. Solo fuera de combate:
	-- raton() la suelta al empezar a pelear. SetScript la prende: se apaga
	-- aquí mismo y raton() decide.
	v:SetScript("OnMouseWheel", function(_, delta)
		if peleando() or M.Desbloqueado() then return end
		V.CambiarTipo(delta and delta < 0 and 1 or -1)
	end)
	if v.EnableMouseWheel then v:EnableMouseWheel(false) end
	v:SetScript("OnHide", function()
		N.Quitar("combate.medidorAtenuar")
		if M.Detalle then M.Detalle.Cerrar() end
	end)
	v:Hide()
	return v
end

-- Cuántas filas: en grupo (o solo) 5, tu grupo entero; en banda, las que elijas.
function V.Filas()
	if D.Contexto() == "banda" then return max(5, min(20, floor(tonumber(M.Opt("filasBanda")) or 8))) end
	return 5
end

local function firma(r, filas)
	if r.secreto then return nil end
	local p = { tostring(r.ok), tostring(r.vacia), tostring(r.sinAnterior), tostring(r.motivo), r.tipo.clave, tostring(r.sesion),
		tostring(r.dur and floor(r.dur) or ""), tostring(r.max), filas, r.vacia and tostring(D.Apagado()) or "" }
	for _, x in ipairs(r.filas) do
		p[#p + 1] = format("%s|%s|%s|%s|%s|%s|%s", tostring(x.pos), tostring(x.nombre), tostring(x.clase), tostring(x.valor),
			tostring(x.porSeg), x.yo and "y" or "", x.aparte and "a" or "")
	end
	return table.concat(p, ";")
end

V.pintadas = 0 -- para el banco: cuántas veces se repintó de verdad

-- forzar: repinta aunque no haya cambiado nada (al abrirla, al cambiar un ajuste).
function V.Pintar(forzar)
	if not (v and v:IsShown()) then return end
	local filas = V.Filas()
	local r = D.Leer(M.Opt("sesion"), M.Opt("tipo"), filas)
	local fr = firma(r, filas)
	if not forzar and fr and fr == v.alfaFirma then return end
	v.alfaFirma = fr
	V.pintadas = V.pintadas + 1
	-- La cabecera: «DPS · 1:23» (y la pelea, si no es la de ahora).
	local partes = { r.tipo.texto }
	if r.sesion ~= "actual" then
		for _, s in ipairs(D.SESIONES) do if s.clave == r.sesion then partes[#partes + 1] = s.texto end end
	end
	local dur = D.Tiempo(r.dur)
	if dur then partes[#partes + 1] = dur end
	K.Escribir(v.Titulo, table.concat(partes, " \194\183 "))
	local w = ANCHO - 2 * BORDE
	local y = CAB
	local n = #r.filas
	local enCombate = peleando()
	for i = 1, n do
		local f = v.filas[i]
		if not f then
			f = M.CrearFila(v.Fondo, FILA, true)
			v.filas[i] = f
			-- Sobre una fila también se arrastra la gráfica y sale su menú.
			f:RegisterForDrag("LeftButton")
			f:SetScript("OnDragStart", function(self) self.alfaArrastre = true local s = v:GetScript("OnDragStart") if s then s(v) end end)
			f:SetScript("OnDragStop", function() local s = v:GetScript("OnDragStop") if s then s(v) end end)
			f:SetScript("OnMouseDown", function(self) self.alfaArrastre = nil end)
			-- 1.3.7: clic izquierdo (sin arrastrar), su detalle a un lado (Detalle.lua).
			f:SetScript("OnMouseUp", function(self, boton)
				if peleando() then return end
				if boton == "RightButton" then V.Menu(v)
				elseif boton == "LeftButton" and not self.alfaArrastre and M.Detalle and not M.Desbloqueado() then M.Detalle.Alternar(self, v) end
				self.alfaArrastre = nil
			end)
			f:HookScript("OnEnter", function() if not peleando() then brillar() end end)
			f:HookScript("OnLeave", function() pedirAtenuar() end)
		end
		M.PintarFila(f, r.filas[i], r)
		if r.filas[i].aparte then y = y + 2 end
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", v, "TOPLEFT", BORDE, -y)
		f:SetWidth(w)
		f:EnableMouse(not enCombate)
		f:Show()
		y = y + FILA + GAP
	end
	for i = n + 1, #v.filas do v.filas[i]:Hide() end
	-- 1.9.1: yendo solo, recién empezada la pelea todavía no hay números: solo la cabecera, sin el letrero.
	if n == 0 and select(2, V.Quiere()) == "pelea" then
		v.Vacio:Hide()
	elseif n == 0 then
		local titulo, texto, boton = M.EstadoMedidor(r)
		v.Vacio:ClearAllPoints()
		v.Vacio:SetPoint("TOPLEFT", v, "TOPLEFT", BORDE + 2, -y)
		y = y + pintarVacio(v.Vacio, w - 4, titulo, texto, boton) + 2
		v.Vacio.Boton:EnableMouse(not enCombate)
		v.Vacio:Show()
	else
		v.Vacio:Hide()
	end
	local alto = floor(y + BORDE + 0.5)
	if alto ~= v.alfaAlto then
		v.alfaAlto = alto
		v:SetSize(ANCHO, alto)
		colocar()
	end
end

---------------------------------------------------------------------------
-- Cuándo sale
---------------------------------------------------------------------------
local OTROS = { "Details", "Recount", "Skada" }
-- El nombre del otro medidor cargado, o nil.
function V.OtroMedidor()
	local cargado = (C_AddOns and C_AddOns.IsAddOnLoaded) or rawget(_G, "IsAddOnLoaded")
	if type(cargado) ~= "function" then return nil end
	for _, n in ipairs(OTROS) do
		if M.Legible(M.Llamar(cargado, n)) == true then return n end
	end
	return nil
end

-- -> sale, por qué (para la página y el banco): "mover", "mano", "apagado",
--    "sinMedidor", "cerrada", "siempre", "otroMedidor", "grupo", "pelea", "solo"
function V.Quiere()
	if M.Desbloqueado() then return true, "mover" end
	local d = datos()
	local g = M.EnGrupo()
	-- La X vale hasta tu próximo grupo: cambiaste de «en grupo» a «solo» (o al revés).
	-- 1.9.1: yendo solo se guarda "solo"; el «false» de antes (cuando solo no salía) ya no cuenta.
	-- (en «siempre» sí valía: se convierte).
	if d.medidorCerrado == false and M.ModoMedidor() == "siempre" then d.medidorCerrado = "solo" end
	if d.medidorCerrado ~= nil and d.medidorCerrado ~= (g and true or "solo") then d.medidorCerrado = nil end
	if aMano then return true, "mano" end
	local modo = M.ModoMedidor()
	if modo == "apagado" then return false, "apagado" end
	if not D.Existe() then return false, "sinMedidor" end
	if d.medidorCerrado ~= nil then return false, "cerrada" end
	if modo == "siempre" then return true, "siempre" end
	-- Con otro medidor (Details, Recount, Skada) el automático no sale: verías dos.
	if V.OtroMedidor() then return false, "otroMedidor" end
	if g then return true, "grupo" end
	-- 1.9.1: solo por el mundo, mientras peleas y un rato después (si el juego de verdad registra el daño).
	if (peleando() or (verHasta and GetTime() < verHasta)) and not D.Apagado() then return true, "pelea" end
	return false, "solo"
end

-- 27: el registro del juego apagado, una sola vez por cuenta (Lya lo dice si
-- está a la vista: K.Aviso pasa por ella).
local function avisarRegistro()
	if not D.Existe() or not D.Apagado() then return end
	local d = N.Datos(M.ID)
	if d.avisoRegistro then return end
	d.avisoRegistro = true
	local libre = N.AlLibre or function(_, f) f() end
	libre("combate.avisoRegistro", function()
		K.Aviso({ titulo = L["El medidor del juego está apagado"], icono = "ic-manada", duracion = 14,
			texto = L["Alfa lee el medidor oficial del juego para mostrarte el daño de tu grupo."] .. " " .. D.ComoEncender() })
	end, 3)
end

function V.Ver()
	local quiere, porque = V.Quiere()
	-- 1.9.1: en tu primera pelea el juego puede no tener números todavía: al llegar los primeros se vuelve a ver.
	V.espera = porque == "solo" and peleando()
	if not quiere then
		if v then v:Hide() end
		return
	end
	crear()
	if not v:IsShown() then
		v.alfaFirma, v.alfaAlto = nil, nil
		v.alfaTenue = nil -- 1.9.1: se escondió atenuada; al volver sale con toda su luz
		v:Show()
	end
	raton(not peleando())
	if peleando() then brillar() elseif not v.alfaTenue then v:SetAlpha(base()) pedirAtenuar() end
	V.Pintar(true)
	avisarRegistro()
end

-- Al empezar y al terminar la pelea (Combate.lua): el ratón y la luz.
-- 1.9.1: yendo solo, además sale al empezar y se esconde un rato después.
local function esconderSolo()
	if peleando() then return end
	-- Con el ratón encima, su menú abierto o mirando un detalle, espera.
	local menu = rawget(_G, "AlfaKitMenu")
	if v and v:IsShown() and ((v.IsMouseOver and v:IsMouseOver()) or (M.Detalle and M.Detalle.Abierto and M.Detalle.Abierto())
		or (menu and menu:IsShown() and (menu.dueno == v))) then
		verHasta = GetTime() + 5
		N.Una("combate.medidorSolo", 5.1, esconderSolo)
		return
	end
	verHasta = nil
	local antes = V.Abierta()
	V.Ver()
	-- La página de Combate dice «Esconderla» o «Verla ahora».
	if antes ~= V.Abierta() then M.Avisar() end
end

function V.Pelea(empieza)
	N.Quitar("combate.medidorSolo")
	if empieza then
		verHasta = nil
		if not V.Abierta() then V.Ver() end
	else
		V.espera = false
		if V.Abierta() and not M.EnGrupo() then
			verHasta = GetTime() + SOLO_DESPUES
			N.Una("combate.medidorSolo", SOLO_DESPUES + 0.1, esconderSolo)
		end
	end
	if not (v and v:IsShown()) then return end
	raton(not empieza)
	if empieza and M.Detalle then M.Detalle.Cerrar() end
	if empieza then brillar() else pedirAtenuar() end
end

function V.Abierta() return v ~= nil and v:IsShown() end
function V.Marco() return v end
function V.Tenue() return v ~= nil and v.alfaTenue == true end

-- La X: hasta tu próximo grupo.
function V.Cerrar()
	aMano = false
	datos().medidorCerrado = M.EnGrupo() and true or "solo"
	if v then v:Hide() end
	if not dichoX then
		dichoX = true
		N.Imprimir(L["El medidor vuelve en tu próximo grupo. Para apagarlo del todo, en Ajustes de Combate."])
	end
	M.Avisar()
end

-- 1.4.2: lo siguiente (paso = 1) o lo de antes (paso = -1) que mide, en el
-- orden de D.TIPOS, dando la vuelta. -> la clave nueva
function V.CambiarTipo(paso)
	local lista = D.TIPOS
	local actual = M.Opt("tipo")
	local i = 1
	for k, t in ipairs(lista) do if t.clave == actual then i = k break end end
	i = ((i - 1 + (paso or 1)) % #lista) + 1
	local nuevo = lista[i].clave
	M.SetOpt("tipo", nuevo)
	return nuevo
end

-- /alfa dps y el menú de Alfa: a la vista o fuera.
function V.Alternar()
	if V.Abierta() then
		V.Cerrar()
	else
		aMano = true
		enGrupoAntes = M.EnGrupo() and true or false
		datos().medidorCerrado = nil
		V.Ver()
		M.Avisar()
	end
end

-- Salir de un grupo cuenta como «próximo grupo» para lo que abriste a mano.
function V.CambioDeGrupo()
	-- 1.9.1: solo al SALIR del grupo. Yendo solo, cada cambio de zona y cada pantalla de carga cerraban el que abriste.
	local g = M.EnGrupo() and true or false
	if aMano and enGrupoAntes and not g and M.ModoMedidor() ~= "siempre" then aMano = false end
	enGrupoAntes = g
	V.Ver()
end

---------------------------------------------------------------------------
-- El clic derecho
---------------------------------------------------------------------------
function V.Opciones()
	local o = {}
	for _, t in ipairs(D.TIPOS) do o[#o + 1] = { valor = "tipo:" .. t.clave, texto = t.texto } end
	o[#o + 1] = { separador = true }
	local actual = M.Opt("sesion")
	for _, s in ipairs(D.SESIONES) do
		o[#o + 1] = { valor = "sesion:" .. s.clave, texto = format(L["Pelea: %s"], s.texto), icono = s.clave == actual and "ic-exito" or nil }
	end
	o[#o + 1] = { separador = true }
	local puede, porque = D.PuedeAnunciar(M.Opt("sesion"), M.Opt("tipo"))
	o[#o + 1] = { valor = "anunciar", texto = L["Anunciar en el chat"], icono = "ic-manada", apagada = not puede, motivo = porque }
	o[#o + 1] = { valor = "cero", texto = L["Empezar de cero"], icono = "ic-cerrar" }
	-- 1.3.8: el resumen de tu última pelea, a pedido (ya no sale solo de fábrica).
	local hay = M.Resumen and M.Resumen.Ultima() ~= nil
	o[#o + 1] = { valor = "pelea", texto = L["Ver mi última pelea"], icono = "ic-lista", apagada = not hay,
		motivo = not hay and L["Todavía no hay una pelea que resumir."] or nil }
	-- 1.4.2: lo que te tumbó la última vez (Caida.lua).
	local cayo = M.Caida and M.Caida.Ultima() ~= nil
	o[#o + 1] = { valor = "caida", texto = L["Ver lo que me tumbó"], icono = "ic-alerta", apagada = not cayo,
		motivo = not cayo and L["Todavía no has caído en una pelea: aquí saldrá lo que te tumbó."] or nil }
	-- 1.4.0 (42): su tamaño, por personaje.
	local tam = V.Tamano()
	for _, t in ipairs(V.TAMANOS) do
		o[#o + 1] = { valor = "tam:" .. t.clave, texto = format(L["Tamaño: %s"], L[t.texto]), icono = t.clave == tam and "ic-exito" or nil }
	end
	o[#o + 1] = { valor = "ajustes", texto = L["Ajustes del medidor"], icono = "ic-ajustes" }
	o[#o + 1] = { valor = "esconder", texto = L["Esconder hasta tu próximo grupo"] }
	return o
end

-- 1.4.0 (42): el tamaño del medidor (su escala), guardado en el personaje.
V.TAMANOS = { { clave = "chico", texto = "Chico", escala = 0.85 }, { clave = "normal", texto = "Normal", escala = 1 },
	{ clave = "grande", texto = "Grande", escala = 1.2 } }
function V.Tamano()
	local t = N.DatosPersonaje(M.ID).medidorTam
	for _, x in ipairs(V.TAMANOS) do if x.clave == t then return t end end
	return "normal"
end
function V.Escala()
	local t = V.Tamano()
	for _, x in ipairs(V.TAMANOS) do if x.clave == t then return x.escala end end
	return 1
end
function V.FijarTamano(clave)
	if InCombatLockdown and InCombatLockdown() then return false end
	N.DatosPersonaje(M.ID).medidorTam = clave ~= "normal" and clave or nil
	if v then v:SetScale(V.Escala()) end
	return true
end

function V.Elegir(valor)
	if type(valor) ~= "string" then return end
	local tam = valor:match("^tam:(.+)$")
	if tam then V.FijarTamano(tam) return end
	local tipo = valor:match("^tipo:(.+)$")
	local sesion = valor:match("^sesion:(.+)$")
	if tipo then M.SetOpt("tipo", tipo)
	elseif sesion then M.SetOpt("sesion", sesion)
	elseif valor == "anunciar" then D.Anunciar(M.Opt("sesion"), M.Opt("tipo"))
	elseif valor == "cero" then D.PedirReiniciar()
	elseif valor == "pelea" then if M.Resumen then M.Resumen.VerDeNuevo() end
	elseif valor == "caida" then if M.Caida then M.Caida.Ver(true) end
	elseif valor == "ajustes" then N.Abrir(M.ID)
	elseif valor == "esconder" then V.Cerrar() end
end

function V.Menu(dueno)
	if peleando() then return end
	K.Menu(dueno or v, V.Opciones(), "tipo:" .. tostring(M.Opt("tipo")), V.Elegir, 190)
end

N.AlConectar(function()
	M.Ensenar({ id = "combate.medidor", icono = "ic-manada",
		pregunta = L["¿Dónde veo el daño de mi grupo?"],
		respuesta = L["En grupo o en mazmorra sale sola una gráfica chica, abajo a la derecha, con el daño de cada quien; si juegas solo, sale al pelear. Clic derecho: cambiar qué mide o anunciarlo. Su X la esconde. También /alfa dps."] })
end)
