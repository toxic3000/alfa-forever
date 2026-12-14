-- Alfa - La Jauría: la ventana «Cazan contigo» (1.7.0, frente G: G2, G5 y G6). toxic3000 / La
-- Jauría. GPL-3.0.
--
-- La única ventana nueva de la 1.7.0. Se abre con tu clic (el botón de la manada de un objetivo
-- del rastreador o su clic derecho «Buscar quién la hace») y pregunta a la manada quién lleva esa
-- misión (Buscador.lua). Cada lobo que contesta sale con:
--   * su nombre con el color de su clase, su nivel y su idioma;
--   * dónde está: las yardas solo de quien comparte su ubicación (y es fresca); de los demás,
--     «misma zona» u «otra zona»;
--   * su avance («4/10 Raptor del Risco», con los nombres de TUS objetivos) y «+2 misiones más
--     contigo» (lo que dijo por 1M);
--   * «Susurrar» (abre tu chat con su nombre: tú escribes y envías) e «Invitar» (tu clic:
--     C_PartyInfo.InviteUnit, que no es restringida).
-- Ordenados por cercanía. Abajo: «Buscar otra vez», «Dejar de buscar» y «Anunciar» (G6: a los
-- lobos de tu zona por la red, o el mensaje escrito en tu chat para que TÚ des Intro).
--
-- G5, tu grupo y el mando: en grupo, arriba va «Tu grupo» con el avance de cada uno en esta
-- misión. Si llevas el grupo, «¿Todos listos?» y «Pasar el mando» son botones seguros (el Kit
-- pone encima un botón del juego con la macro /readycheck o /promote: DoReadyCheck y
-- PromoteToLeader son restringidas y Alfa nunca las llama). En combate, con teclado o con mando,
-- el clic solo te dice que esperes. Al entregar la misión del grupo, «¿Salir del grupo?» con un
-- botón (LeaveParty, tu clic).
--
-- Nada en combate: la ventana no se abre en una pelea (se abre al terminar) y se mueve con la
-- cabecera o en «Acomodar la pantalla» (K.Movible). Cerrada, no toma el ratón.
--
--   Cc.Abrir(q) -> ok      Cc.Cerrar()     Cc.Pintar()     Cc.Ventana() -> marco | nil
--   Cc.Mision() -> q | nil (la de la ventana)
--   Cc.Filas() -> { fila, ... } (para el banco)   Cc.Grupo() -> { { nombre, unidad, lider } }
--
-- 1.7.7 (15): terminaron juntos, aunque el grupo no se armara aquí. En un grupo de desconocidos (sin
-- amigos ni gente de tu hermandad), fuera de instancias: entregas una misión que alguien del grupo
-- llevaba contigo y, DOS MINUTOS después, si ya no les queda ninguna en común (lo dice el juego:
-- RutaGrupo.QuienLleva; en un pueblo de misiones se llega a cero un momento hasta tomar las siguientes),
-- un solo aviso con «Salir del grupo» y «Gracias y salir» (dice «¡Gracias por el grupo!» en el chat del
-- grupo y te saca medio segundo después). Una vez por grupo; nada se manda solo.
--   Cc.Comunes() -> cuántas     Cc.Terminaron(clave) -> ofreció?     Cc.ClaveGrupo() -> texto | nil

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local U, L, ID = M.U, M.L, M.ID

local Cc = {}
M.CazanContigo = Cc

local type, pairs, ipairs, tonumber, tostring, pcall, format = type, pairs, ipairs, tonumber, tostring, pcall, string.format
local concat, floor, max, min = table.concat, math.floor, math.max, math.min

local ANCHO, ALTO = 460, 460
local MAX_FILAS = 30

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function Bu() return M.Buscador end

local mision        -- la misión de la ventana
local dejado = false -- «Dejar de buscar»
local grupoPara = {} -- q -> true: la hiciste en grupo con alguien de aquí (para «¿Salir del grupo?»)
Cc.grupoPara = grupoPara

---------------------------------------------------------------------------
-- Tu grupo
---------------------------------------------------------------------------

local function enGrupo()
	if IsInRaid and U.Leer(IsInRaid()) then return false end
	return IsInGroup and U.Leer(IsInGroup()) and true or false
end
local function soyLider()
	if not UnitIsGroupLeader then return false end
	local ok, si = pcall(UnitIsGroupLeader, "player")
	return ok and U.Leer(si) and true or false
end
Cc.SoyLider = soyLider

local function nombreDe(u)
	local C = N.Cliente
	if C and C.NombreCompleto then
		local ok, completo, corto = pcall(C.NombreCompleto, u)
		if ok and type(completo) == "string" and completo ~= "" then return completo, corto or completo end
		if ok then return nil end
	end
	local n = UnitName and UnitName(u)
	n = U.Texto(n)
	return n, n
end

-- Los de tu grupo (sin ti): { { nombre, corto, unidad, clase } }.
function Cc.Grupo()
	local out = {}
	if not enGrupo() then return out end
	local n = GetNumSubgroupMembers and U.Numero(GetNumSubgroupMembers()) or 0
	for i = 1, min(n or 0, 4) do
		local u = "party" .. i
		local completo, corto = nombreDe(u)
		if completo then
			local clase
			if UnitClass then clase = select(2, UnitClass(u)) end
			out[#out + 1] = { nombre = completo, corto = corto, unidad = u, clase = U.Texto(clase) }
		end
	end
	return out
end

-- «Ana 3/10 · Leo 10/10» de tu grupo en `q` (AlfaGrupo.Progreso: solo quien usa Alfa).
function Cc.TextoGrupo(q)
	local G = rawget(_G, "AlfaGrupo")
	if type(G) ~= "table" or type(G.Progreso) ~= "function" then return nil end
	local ok, lista = pcall(G.Progreso, q)
	if not ok or type(lista) ~= "table" or #lista == 0 then return nil end
	local partes = {}
	for _, p in ipairs(lista) do
		local cur, mx = 0, 0
		for _, c in ipairs(p.cuentas or {}) do
			cur, mx = cur + (tonumber(c[1] or c.cur) or 0), mx + (tonumber(c[2] or c.max) or 0)
		end
		local quien = U.Mostrar(p.nombre) or p.nombre
		partes[#partes + 1] = mx > 0 and format("%s %d/%d", quien, min(cur, mx), mx) or quien
	end
	return concat(partes, "  \194\183  ")
end

---------------------------------------------------------------------------
-- Textos de cada fila
---------------------------------------------------------------------------

-- "ES", "EN"... del idioma del juego de ese lobo.
function Cc.Idioma(loc)
	if type(loc) ~= "string" or #loc < 2 then return nil end
	return loc:sub(1, 2):upper()
end

function Cc.Lugar(r)
	if r.lugar == "cerca" and r.yardas then return U.TextoDistancia(r.yardas) end
	if r.lugar == "zona" then return L["misma zona"] end
	if r.yardas and r.nombreZona then return r.nombreZona .. " \194\183 " .. U.TextoDistancia(r.yardas) end
	if r.nombreZona then return format(L["otra zona: %s"], r.nombreZona) end
	return L["otra zona"]
end

function Cc.Avance(r, etiquetas)
	if r.listo then return L["Ya la puede entregar"] end
	local t = {}
	for i, c in ipairs(r.avance or {}) do
		local e = etiquetas and etiquetas[i]
		t[#t + 1] = e and format("%d/%d %s", c.cur, c.max, U.Cortar(e, 28)) or format("%d/%d", c.cur, c.max)
	end
	if #t == 0 then return nil end
	return concat(t, "  \194\183  ")
end

function Cc.Cabeza(r)
	local partes = {}
	if r.nivel then partes[#partes + 1] = format(L["Nivel %d"], r.nivel) end
	local i = Cc.Idioma(r.idioma)
	if i then partes[#partes + 1] = i end
	return concat(partes, "  \194\183  ")
end

function Cc.Mas(n)
	if not n or n <= 0 then return nil end
	return N.Plural(n, L["+%d misión más contigo"], L["+%d misiones más contigo"])
end

---------------------------------------------------------------------------
-- Acciones
---------------------------------------------------------------------------

local function invitar(r)
	if not r then return false end
	if U.Invitar(r.destino) then
		U.Decir(format(L["Invitaste a %s a tu grupo."], r.nombre or "?"))
		if mision then grupoPara[mision] = true end
		return true
	end
	return false
end
Cc.Invitar = invitar

local function buscar()
	local B = Bu()
	if not (B and mision) then return false end
	dejado = false
	local ok, por = B.Buscar(mision)
	if not ok and por and por ~= "espera" then
		local t = B.Motivo(por)
		if t then U.Decir(t) end
	end
	Cc.Pintar()
	return ok
end
Cc.Buscar = buscar

local function dejar()
	local B = Bu()
	dejado = true
	if B then B.Dejar() end
	Cc.Pintar()
end
Cc.Dejar = dejar

-- G6: «Anunciar»: dos maneras, las dos con tu clic.
local function anunciarRed()
	local B = Bu()
	if not (B and mision) then return false end
	dejado = false
	local ok, por = B.Anunciar(mision)
	if ok then
		U.Decir(format(L["Avisé a los lobos de tu zona que buscas grupo para «%s»."], B.Titulo(mision)))
	else
		local t = B.Motivo(por)
		if t then U.Decir(t) end
	end
	Cc.Pintar()
	return ok
end
local function anunciarChat()
	local B = Bu()
	if not (B and mision) then return false end
	return B.EscribirEnChat(mision)
end
Cc.AnunciarRed, Cc.AnunciarChat = anunciarRed, anunciarChat

local function menuAnunciar(dueno)
	local ops = {
		{ valor = 1, icono = "ic-manada", texto = L["A los lobos de mi zona (La Jauría)"] },
		{ valor = 2, icono = "ic-comunidad", texto = L["Escribirlo en mi chat (tú das Intro)"] },
	}
	K.Menu(dueno, ops, nil, function(v)
		if v == 1 then anunciarRed() elseif v == 2 then anunciarChat() end
	end, 300)
end
Cc.MenuAnunciar = menuAnunciar

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------

local v
local acomodando = false -- la ventana se está ensanchando para su pie (no se pinta dos veces)

local function nuevaFila(c, i)
	local f = CreateFrame("Frame", nil, c)
	f.Nombre = K.Texto(f, "texto", "texto")
	f.Nombre:SetWordWrap(false)
	f.Lugar = K.Texto(f, "nota", "textoSuave")
	f.Lugar:SetJustifyH("RIGHT")
	f.Lugar:SetWordWrap(false)
	f.Cabeza = K.Texto(f, "pequeno", "textoTenue")
	f.Cabeza:SetWordWrap(false)
	f.Avance = K.Texto(f, "nota", "textoSuave")
	f.Avance:SetWordWrap(true)
	f.Mas = K.Texto(f, "pequeno", "acento")
	f.Mas:SetWordWrap(false)
	f.Susurrar = K.Boton(f, L["Susurrar"], function(b)
		local r = b:GetParent().r
		if r then U.Susurrar(r.destino, "") end
	end, { tipo = "secundario", tam = "chico" })
	f.Invitar = K.Boton(f, L["Invitar"], function(b) invitar(b:GetParent().r) end, { tipo = "primario", tam = "chico" })
	f.Linea = K.Linea(f, "linea")
	f.Linea:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
	f.Linea:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
	return f
end

-- Una fila de «Tu grupo»: su nombre y «Pasar el mando» (seguro).
local function nuevaDeGrupo(c)
	local f = CreateFrame("Frame", nil, c)
	f.Nombre = K.Texto(f, "nota", "texto")
	f.Nombre:SetWordWrap(false)
	f.Mando = K.Boton(f, L["Pasar el mando"], function()
		-- En combate, con teclado o con mando, el seguro no cubre: el clic solo lo dice.
		U.Decir(L["«Pasar el mando» se usa con el ratón y fuera de combate."])
	end, { tipo = "secundario", tam = "chico", icono = "ic-lobo" })
	K.Seguro(f.Mando, function(b)
		local m = b:GetParent().m
		if enCombate() or not (m and m.nombre) or not soyLider() then return nil end
		return { type = "macro", macrotext = (rawget(_G, "SLASH_PROMOTE1") or "/promote") .. " " .. m.nombre }
	end)
	f.Mando.alfaTrasClic = function() N.Despues(0.5, function() Cc.Pintar() end) end
	return f
end

local function armar()
	if v then return v end
	v = K.Ventana({ nombre = "AlfaCazanContigo", titulo = L["Cazan contigo"], icono = "ic-manada", ancho = ANCHO, alto = ALTO,
		desplazar = true, alCerrar = function() Cc.AlCerrar() end })
	local c = v.Cuerpo
	v.Estado = K.Texto(c, "nota", "textoSuave")
	v.Estado:SetWordWrap(true)
	v.GrupoTitulo = K.Texto(c, "mayus", "textoTenue")
	K.Escribir(v.GrupoTitulo, K.Mayus and K.Mayus(L["Tu grupo"]) or L["Tu grupo"])
	v.GrupoAvance = K.Texto(c, "nota", "textoSuave")
	v.GrupoAvance:SetWordWrap(true)
	v.Listos = K.Boton(c, L["¿Todos listos?"], function()
		U.Decir(L["«¿Todos listos?» se usa con el ratón y fuera de combate."])
	end, { tipo = "secundario", tam = "chico", icono = "ic-exito" })
	K.Seguro(v.Listos, function()
		if enCombate() or not soyLider() then return nil end
		return { type = "macro", macrotext = rawget(_G, "SLASH_READYCHECK1") or "/readycheck" }
	end)
	v.LiderNota = K.Texto(c, "pequeno", "textoTenue")
	v.LiderNota:SetWordWrap(true)
	v.deGrupo = {}
	v.LobosTitulo = K.Texto(c, "mayus", "textoTenue")
	K.Escribir(v.LobosTitulo, K.Mayus and K.Mayus(L["La manada"]) or L["La manada"])
	v.filas = {}
	v.Buscar = K.Boton(v, L["Buscar otra vez"], buscar, { tipo = "primario", icono = "ic-buscar" })
	v.Dejar = K.Boton(v, L["Dejar de buscar"], dejar, { tipo = "secundario" })
	v.Anunciar = K.Boton(v, L["Anunciar"], function(b) menuAnunciar(b) end, { tipo = "secundario", icono = "ic-aviso" })
	v:SetPie({ v.Dejar, v.Buscar }, { v.Anunciar })
	-- (cada uno, pegado al de al lado: si el texto de uno crece, el otro se recorre)
	v.Dejar:ClearAllPoints()
	v.Dejar:SetPoint("RIGHT", v.Buscar, "LEFT", -K.ESP.s, 0)
	v.alAcomodar = function() if not acomodando then Cc.Pintar() end end
	-- (Acomodar la pantalla: se guarda como la cabecera, en el lugar de la ventana)
	if K.Movible then
		K.Movible(v, "manada.cazanContigo", { nombre = L["Cazan contigo"], mayus = false, orden = 56,
			guardar = function(f)
				local fn = f.Cabecera and f.Cabecera:GetScript("OnDragStop")
				if fn then fn(f.Cabecera) end
			end })
	end
	return v
end

-- El pie al ancho real de sus textos (en alemán y en ruso son más largos, y la cuenta «(28 s)» crece
-- el botón): «Buscar otra vez» aparta desde el principio el lugar de su cuenta más larga, para que
-- nada se recorra cada segundo, y si los tres no caben, la ventana se ensancha.
function Cc.AcomodarPie(espera)
	if not v then return end
	espera = tonumber(espera) or 0
	local corto, largo = L["Buscar otra vez"], L["Buscar otra vez (%d s)"]
	v.Buscar:SetAncho(nil)
	v.Buscar:SetTexto(format(largo, 88))
	local w = K.num(v.Buscar:AnchoNatural(), 120)
	v.Buscar:SetTexto(corto)
	w = math.ceil(max(w, K.num(v.Buscar:AnchoNatural(), 120)))
	v.Buscar:SetTexto(espera > 0 and format(largo, espera) or corto)
	v.Buscar:SetAncho(w)
	local pide = 2 * (v.margen or 24) + w + math.ceil(K.num(v.Dejar:GetWidth(), 80)) + math.ceil(K.num(v.Anunciar:GetWidth(), 80))
		+ K.ESP.s + K.ESP.m
	local quiere = max(ANCHO, pide)
	if math.abs(K.num(v:GetWidth(), ANCHO) - quiere) > 0.5 then
		acomodando = true
		v:SetTamano(quiere)
		acomodando = false
	end
end

local function poner(fs, texto, x, y, ancho, lineas)
	if not texto or texto == "" then fs:Hide() return y end
	K.Escribir(fs, texto)
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
	local h = K.Parrafo(fs, ancho, lineas or 4)
	fs:Show()
	return y + h + K.ESP.xs
end

-- El estado de arriba: qué pasa con la búsqueda.
local function textoEstado(B, n)
	if not B.Activo() then return B.Motivo("compartir") end
	if U.EnInstancia() then return B.Motivo("instancia") end
	if dejado then return L["Dejaste de buscar. «Buscar otra vez» pregunta de nuevo."] end
	local c = B.Consulta()
	if not (c and c.q == mision) then
		local e = B.Espera()
		if e > 0 then return format(L["Puedes buscar otra vez en %d s."], e) end
		return L["Pregunta a la manada quién lleva esta misión."]
	end
	local edad = U.Ahora() - c.at
	if n > 0 then
		return N.Plural(n, L["%d lobo la lleva."], L["%d lobos la llevan."])
	end
	if edad < (B.ESPERA_MAX + 2) then return L["Preguntando a la manada…"] end
	if edad > B.VIGENCIA then return L["La búsqueda terminó. «Buscar otra vez» pregunta de nuevo."] end
	return L["Nadie más de la manada la lleva por ahora. Prueba «Anunciar» o vuelve a buscar en un rato."]
end

function Cc.Pintar()
	if not (v and v:IsShown() and mision) then return end
	local B = Bu()
	if not B then return end
	-- En combate nada se mueve ni se rehace (los botones del mando llevan el seguro del juego encima):
	-- se pinta al terminar la pelea.
	if enCombate() then
		if N.FueraDeCombate then N.FueraDeCombate("manada.cazanContigoPintar", function() Cc.Pintar() end) end
		return
	end
	local espera = B.Espera()
	Cc.AcomodarPie(espera) -- (antes que nada: puede ensanchar la ventana)
	local m = v.margen or 24
	local ancho = v:AnchoCuerpo()
	local y = K.ESP.m
	v:SetTitulo(L["Cazan contigo"], B.Titulo(mision), "ic-manada")
	local res = dejado and {} or B.Resultados()
	y = poner(v.Estado, textoEstado(B, #res), m, y, ancho, 3) + K.ESP.xs

	-- G4/G5: tu grupo y el mando
	local grupo = Cc.Grupo()
	local conGrupo = #grupo > 0
	v.GrupoTitulo:SetShown(conGrupo)
	if conGrupo then
		y = poner(v.GrupoTitulo, v.GrupoTitulo:GetText(), m, y, ancho, 1)
		y = poner(v.GrupoAvance, Cc.TextoGrupo(mision) or L["Nadie de tu grupo con Alfa lleva esta misión."], m, y, ancho, 3)
		local lider = soyLider()
		v.Listos:SetShown(lider)
		if lider then
			v.Listos:ClearAllPoints()
			v.Listos:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
			y = y + K.ALTO.botonChico + K.ESP.s
			v.LiderNota:Hide()
		else
			y = poner(v.LiderNota, L["Quien lleva el grupo pregunta «¿Todos listos?» y puede pasar el mando."], m, y, ancho, 2)
		end
		for i, g in ipairs(grupo) do
			local f = v.deGrupo[i] or nuevaDeGrupo(v.Cuerpo)
			v.deGrupo[i] = f
			f.m = g
			K.Escribir(f.Nombre, U.Mostrar(g.nombre) or g.nombre)
			f.Nombre:SetTextColor(U.ColorTexto(g.clase))
			f.Nombre:ClearAllPoints()
			f.Nombre:SetPoint("LEFT", f, "LEFT", 0, 0)
			f.Mando:ClearAllPoints()
			f.Mando:SetPoint("RIGHT", f, "RIGHT", 0, 0)
			f.Mando:SetShown(lider)
			f.Nombre:SetWidth(max(40, ancho - (lider and (K.num(f.Mando:GetWidth(), 100) + K.ESP.s) or 0)))
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
			f:SetSize(ancho, K.ALTO.botonChico)
			f:Show()
			K.Seguro(f.Mando, f.Mando.alfaSeguro) -- (si el seguro lo cubre, se rehace con este lobo)
			y = y + K.ALTO.botonChico + K.ESP.xs
		end
		for i = #grupo + 1, #v.deGrupo do v.deGrupo[i]:Hide() end
		y = y + K.ESP.s
	else
		v.GrupoAvance:Hide()
		v.Listos:Hide()
		v.LiderNota:Hide()
		for _, f in ipairs(v.deGrupo) do f:Hide() end
	end

	-- G2: la manada que la lleva
	v.LobosTitulo:SetShown(#res > 0)
	if #res > 0 then y = poner(v.LobosTitulo, v.LobosTitulo:GetText(), m, y, ancho, 1) end
	local etiquetas = B.Etiquetas(mision)
	local n = min(#res, MAX_FILAS)
	for i = 1, n do
		local r = res[i]
		local f = v.filas[i] or nuevaFila(v.Cuerpo, i)
		v.filas[i] = f
		f.r = r
		local yf = K.ESP.xs
		K.Escribir(f.Lugar, Cc.Lugar(r))
		f.Lugar:ClearAllPoints()
		f.Lugar:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -yf)
		local wl = min(K.AnchoTexto(f.Lugar), floor(ancho * 0.45))
		f.Lugar:SetWidth(wl)
		K.Escribir(f.Nombre, r.nombre or "?")
		f.Nombre:SetTextColor(U.ColorTexto(r.clase))
		f.Nombre:ClearAllPoints()
		f.Nombre:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -yf)
		f.Nombre:SetWidth(max(40, ancho - wl - K.ESP.s))
		yf = yf + K.num(K.AlDia(f.Nombre):GetStringHeight(), 14) + 2
		local cabeza = Cc.Cabeza(r)
		if cabeza ~= "" then
			K.Escribir(f.Cabeza, cabeza)
			f.Cabeza:ClearAllPoints()
			f.Cabeza:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -yf)
			f.Cabeza:SetWidth(ancho)
			f.Cabeza:Show()
			yf = yf + K.num(K.AlDia(f.Cabeza):GetStringHeight(), 12) + 2
		else
			f.Cabeza:Hide()
		end
		local av = Cc.Avance(r, etiquetas)
		if av then
			K.Escribir(f.Avance, av)
			f.Avance:ClearAllPoints()
			f.Avance:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -yf)
			yf = yf + K.Parrafo(f.Avance, ancho, 3) + 2
			f.Avance:Show()
		else
			f.Avance:Hide()
		end
		local mas = Cc.Mas(r.mas)
		if mas then
			K.Escribir(f.Mas, mas)
			f.Mas:ClearAllPoints()
			f.Mas:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -yf)
			f.Mas:SetWidth(ancho)
			f.Mas:Show()
			yf = yf + K.num(K.AlDia(f.Mas):GetStringHeight(), 12) + 2
		else
			f.Mas:Hide()
		end
		yf = yf + K.ESP.xs
		f.Susurrar:ClearAllPoints()
		f.Susurrar:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -yf)
		f.Invitar:ClearAllPoints()
		f.Invitar:SetPoint("LEFT", f.Susurrar, "RIGHT", K.ESP.s, 0)
		local yaEsta = U.EnMiGrupo(r.destino)
		f.Invitar:SetActivo(not yaEsta)
		f.Invitar:SetTexto(yaEsta and L["Ya va contigo"] or L["Invitar"])
		yf = yf + K.ALTO.botonChico + K.ESP.s
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
		f:SetSize(ancho, yf)
		f:Show()
		y = y + yf + K.ESP.xs
	end
	for i = n + 1, #v.filas do v.filas[i]:Hide() end
	v:SetAltoContenido(y + K.ESP.m)

	-- El pie (sus textos y su ancho: Cc.AcomodarPie, arriba)
	v.Buscar:SetActivo(espera == 0 and B.Activo() and not U.EnInstancia())
	v.Dejar:SetActivo(not dejado and B.Buscando(mision))
	v.Anunciar:SetActivo(B.Activo() and not U.EnInstancia())
	-- (la cuenta de «Buscar otra vez» y el «Preguntando…» se rehacen solos mientras la ventana está abierta)
	if espera > 0 or (B.Buscando(mision) and #res == 0) then
		N.Una("manada.cazanContigo", 1, function() Cc.Pintar() end)
	end
end

function Cc.Abrir(q)
	q = tonumber(q)
	if not q then return false end
	if enCombate() then
		-- Nada se abre en una pelea: al terminarla.
		U.Decir(L["Te abro «Cazan contigo» al terminar la pelea."])
		if N.FueraDeCombate then N.FueraDeCombate("manada.cazanContigo", function() Cc.Abrir(q) end) end
		return false
	end
	armar()
	local otra = mision ~= q
	mision = q
	if not v:IsShown() then v:Abrir() end
	local B = Bu()
	-- Abrirla busca (si se puede); la misma misión hace menos de 30 s enseña lo que ya llegó.
	if B and (otra or dejado or not B.Buscando(q)) and B.Espera() == 0 then
		dejado = false
		B.Buscar(q)
	elseif otra then
		dejado = false
	end
	Cc.Pintar()
	return true
end

-- Formaste grupo para `q` (invitaste desde aquí, o fuiste con quien la anunció): al entregarla sale
-- «¿Salir del grupo?». Un grupo que ya traías no cuenta: ese no se te propone dejar.
function Cc.GrupoPara(q) q = tonumber(q) if q then grupoPara[q] = true end end

function Cc.Cerrar() if v then v:Cerrar() end end
function Cc.AlCerrar()
	if N.Quitar then pcall(N.Quitar, "manada.cazanContigo") end
end
function Cc.Ventana() return v end
function Cc.Mision() return mision end
function Cc.Filas() return v and v.filas or {} end
function Cc.DeGrupo() return v and v.deGrupo or {} end

-- (para el banco)
function Cc.Olvidar()
	mision, dejado = nil, false
	for k in pairs(grupoPara) do grupoPara[k] = nil end
	if Cc.comunHace then wipe(Cc.comunHace) wipe(Cc.ofrecido) end -- (1.7.7)
	if v then v:Hide() end
end

-- Lo que llega de la manada o del grupo se pinta (solo con la ventana abierta).
local function repintar() if v and v:IsShown() then N.Una("manada.cazanContigoPintar", 0.1, function() Cc.Pintar() end) end end
if N.Escuchar then
	N.Escuchar("ALFA_MANADA_BUSCADOR", repintar)
	N.Escuchar("PARTY_PROGRESS", repintar)
end
N.Evento("GROUP_ROSTER_UPDATE", repintar)
N.Evento("PARTY_LEADER_CHANGED", repintar)

---------------------------------------------------------------------------
-- G5: al entregar la misión del grupo, «¿Salir del grupo?» (tu clic)
---------------------------------------------------------------------------

function Cc.SalirDelGrupo()
	if C_PartyInfo and C_PartyInfo.LeaveParty then
		return pcall(C_PartyInfo.LeaveParty) and true or false
	end
	if LeaveParty then return pcall(LeaveParty) and true or false end
	return false
end

function Cc.AlEntregar(q)
	q = tonumber(q)
	if not (q and grupoPara[q]) then return false end
	grupoPara[q] = nil
	if not enGrupo() then return false end
	local B = Bu()
	U.Aviso({
		titulo = L["¿Salir del grupo?"],
		texto = format(L["Entregaste «%s», la misión del grupo. Si ya terminaron juntos, sales con un clic."], B and B.Titulo(q) or L["una misión"]),
		icono = "ic-manada", duracion = 20,
		accion = { texto = L["Salir del grupo"], alClic = function() Cc.SalirDelGrupo() end },
	})
	return true
end

---------------------------------------------------------------------------
-- 1.7.7 (15): terminaron juntos, con desconocidos
---------------------------------------------------------------------------
local FIN_ESPERA = 120   -- segundos tras entregar antes de mirar si les queda algo en común
local COMUN_VALE = 600   -- una misión que llevaban juntos hace menos de esto cuenta como «común»
local comunHace = {}     -- q -> GetTime: alguien de tu grupo la llevaba contigo
local ofrecido = {}      -- clave del grupo -> true (una vez por grupo)
Cc.comunHace, Cc.ofrecido = comunHace, ofrecido -- (para el banco)

local function ahora() return GetTime and GetTime() or 0 end
local function enInstancia() return U.EnInstancia() end
local function quienLleva()
	local C = N.Cliente
	local f = C and C.QuienLleva
	if type(f) ~= "function" then
		local R = rawget(_G, "AlfaRuta")
		f = type(R) == "table" and R.QuienLleva or nil
	end
	return type(f) == "function" and f or nil
end
local function misMisiones()
	local C = N.Cliente
	local l = C and C.MisionesDelDiario and C.MisionesDelDiario()
	return type(l) == "table" and l or {}
end

-- El grupo de ahora, como texto (cambia si entra o sale alguien) | nil (banda, solo o un nombre secreto)
function Cc.ClaveGrupo()
	if not enGrupo() then return nil end
	local t = {}
	for i = 1, 4 do
		local u = "party" .. i
		if UnitExists and U.Leer(UnitExists(u)) then
			local n = nombreDe(u)
			if not n then return nil end
			t[#t + 1] = n
		end
	end
	if #t == 0 then return nil end
	table.sort(t)
	return concat(t, ",")
end

-- ¿Hay en tu grupo un amigo o alguien de tu hermandad? (ese es un grupo de siempre: no se propone dejarlo)
local function deSiempre()
	local F = rawget(_G, "C_FriendList")
	for i = 1, 4 do
		local u = "party" .. i
		if UnitExists and U.Leer(UnitExists(u)) then
			local okG, guid = pcall(UnitGUID or function() end, u)
			guid = okG and U.Texto(guid) or nil
			if not guid then return true end -- (sin saber quién es: mejor no)
			if type(F) == "table" and N.SiJuego(F.IsFriend, guid) then return true end
			if N.SiJuego(rawget(_G, "IsGuildMember"), guid) then return true end
		end
	end
	return false
end

-- Cuántas de tus misiones lleva también alguien de tu grupo -> n | nil (el juego no lo sabe de nadie)
function Cc.Comunes()
	local f = quienLleva()
	if not f or not enGrupo() then return nil end
	local n, sabe = 0, false
	local t = ahora()
	local mias = misMisiones()
	if #mias == 0 then return 0 end -- (entregaste la última que llevabas: ya no hay nada en común)
	for _, q in ipairs(mias) do
		for i = 1, 4 do
			local u = "party" .. i
			if UnitExists and U.Leer(UnitExists(u)) then
				local si = f(u, q)
				if si ~= nil then sabe = true end
				if si == true then
					n = n + 1
					comunHace[q] = t
					break
				end
			end
		end
	end
	return sabe and n or nil
end
local function anotarComunes() if enGrupo() and not enInstancia() then pcall(Cc.Comunes) end end

local function gracias()
	local CI = rawget(_G, "C_ChatInfo")
	local enviar = (type(CI) == "table" and type(CI.SendChatMessage) == "function" and CI.SendChatMessage) or rawget(_G, "SendChatMessage")
	-- (revisión 1.7.7: con el chat bloqueado por el juego, sin la línea; pcall no evita el «Alfa se ha bloqueado»)
	local bloqueado = type(CI) == "table" and type(CI.InChatMessagingLockdown) == "function" and N.SiJuego(CI.InChatMessagingLockdown)
	if type(enviar) == "function" and enGrupo() and not bloqueado then pcall(enviar, L["¡Gracias por el grupo!"], "PARTY") end
	-- (la línea primero; medio segundo después, fuera de pelea, sales)
	N.Despues(0.5, function()
		if N.FueraDeCombate then N.FueraDeCombate("manada.salir", Cc.SalirDelGrupo) else Cc.SalirDelGrupo() end
	end)
end
Cc.Gracias = gracias

function Cc.Terminaron(clave)
	if not (clave and enGrupo()) or ofrecido[clave] or Cc.ClaveGrupo() ~= clave or enInstancia() then return false end
	if enCombate() then
		if N.FueraDeCombate then N.FueraDeCombate("manada.terminaron", function() Cc.Terminaron(clave) end) end
		return false
	end
	if deSiempre() then return false end
	local n = Cc.Comunes()
	if n ~= 0 then return false end -- (les queda algo, o el juego no lo sabe)
	ofrecido[clave] = true
	U.Aviso({
		titulo = L["¿Terminaron juntos?"],
		texto = L["Ya no les queda ninguna misión en común. Si ya acabaron, sales del grupo con un clic."],
		icono = "ic-manada", duracion = 20, sirve = 120, detalle = true,
		acciones = {
			{ texto = L["Gracias y salir"], alClic = function() gracias() end },
			{ texto = L["Salir del grupo"], alClic = function() Cc.SalirDelGrupo() end },
		},
	})
	return true
end

N.Evento("QUEST_TURNED_IN", function(_, q)
	if Cc.AlEntregar(q) then
		local c = Cc.ClaveGrupo()
		if c then ofrecido[c] = true end -- (ya se le preguntó: una vez por grupo)
		return
	end
	q = tonumber(q)
	local t = q and comunHace[q]
	comunHace[q or 0] = nil
	if not (t and ahora() - t <= COMUN_VALE) or enInstancia() then return end
	local clave = Cc.ClaveGrupo()
	if not clave or ofrecido[clave] then return end
	N.UnaSiNo("manada.terminaron", FIN_ESPERA, function() Cc.Terminaron(clave) end)
end)
-- Lo que llevan juntos se mira antes de entregar (al entregar, el otro quizá ya la entregó).
local function anotarLuego() N.UnaSiNo("manada.comunes", 2, anotarComunes) end
N.Evento("GROUP_ROSTER_UPDATE", anotarLuego)
N.Evento("QUEST_ACCEPTED", anotarLuego)
N.Evento("QUEST_LOG_UPDATE", anotarLuego)
N.Evento("UNIT_QUEST_LOG_CHANGED", function(_, u) if type(u) == "string" and not U.Secreto(u) and u:match("^party%d$") then anotarLuego() end end)
