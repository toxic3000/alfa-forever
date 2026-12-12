-- Alfa - Inicio: tu ficha de cazador (1.4.2). toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic (inspirado en la idea de un addon de profesiones que
-- reunía todo de un personaje en una vista para presumirla): «aprendamos de
-- él y agreguemos lo que no tengamos, con nuestra propia distinción; nada
-- igual». Todo es de Alfa: su diseño, su noche de fondo y sus datos, que
-- salen del propio juego (nada de bases de datos de otros sitios).
--
-- Una ventana (`/alfa ficha`, el lobo de la portada de Hoy) con dos vistas:
--   «Tu personaje»: tu personaje en 3D sobre la noche de Alfa (arrastra para
--     girarlo), tu nombre en el color de tu clase, nivel, raza, clase,
--     hermandad y zona; tu experiencia con lo descansado; cuatro cifras (oro,
--     durabilidad, espacio en bolsas, tiempo jugado); tus oficios con su barra;
--     y «Lo que sigue» con un botón cada uno. «Tomar foto» la deja lista para
--     una captura de pantalla.
--   «Tus personajes»: cada personaje de la cuenta que ya entró con Alfa: su
--     nivel, su oro, sus oficios, lo descansado y cuándo lo viste; arriba, el
--     oro de todos juntos.
-- Lo de cada personaje se anota al entrar, al subir de nivel o de oficio y al
-- cambiar tu oro: N.Datos("inicio").ficha[Nombre-Reino]. Al salir, solo cuándo,
-- dónde y tu nivel (Fi.AlSalir: ahí el juego ya no sabe tu oro ni tus oficios).
--
-- 1.5.7 (C2): «Tus armas»: tu habilidad con cada arma (Armas.lua), el arma de
-- la mano con la habilidad baja en «Lo que sigue» y la que tu clase aún puede
-- aprender, con quién te la enseña y «Llévame».
--
--   Fi.Abrir([vista])   Fi.Datos() -> lo de este personaje (para el banco)
--   Fi.Personajes() -> { pj, ... } ordenados   Fi.Anotar()   Fi.AlSalir()   Fi.Ventana() -> v | nil

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)

local type, ipairs, pairs, pcall, tonumber, tostring, format, floor, max, min, sort, concat =
	type, ipairs, pairs, pcall, tonumber, tostring, string.format, math.floor, math.max, math.min, table.sort, table.concat

local Fi = {}
M.Ficha = Fi

local DOT = "  \194\183  "
local ESP = K.ESP

-- Los oficios (línea del juego) con su ícono del juego y su orden.
Fi.OFICIOS = {
	[164] = "Interface\\Icons\\Trade_BlackSmithing", [165] = "Interface\\Icons\\Trade_LeatherWorking",
	[171] = "Interface\\Icons\\Trade_Alchemy", [182] = "Interface\\Icons\\Trade_Herbalism",
	[185] = "Interface\\Icons\\INV_Misc_Food_15", [186] = "Interface\\Icons\\Trade_Mining",
	[197] = "Interface\\Icons\\Trade_Tailoring", [202] = "Interface\\Icons\\Trade_Engineering",
	[333] = "Interface\\Icons\\Trade_Engraving", [356] = "Interface\\Icons\\Trade_Fishing",
	[393] = "Interface\\Icons\\INV_Misc_Pelt_Wolf_01", [129] = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
}
local SECUNDARIOS = { [185] = true, [356] = true, [129] = true }

-- (nunca «N.Leer(x) or x»: el «or» devolvería el secreto)
local function leer(v) return N.Leer(v) end
local function numero(v) return N.LeerNumero(v, nil) end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

---------------------------------------------------------------------------
-- Lo de este personaje (todo del juego, en vivo)
---------------------------------------------------------------------------
local function clave()
	local n = leer(UnitName and UnitName("player"))
	local r = N.Reino and N.Reino() or leer(GetRealmName and GetRealmName())
	if type(n) ~= "string" or n == "" then return nil end
	return n .. "-" .. (type(r) == "string" and r or "")
end

function Fi.Oficios()
	local out = {}
	local S = C_SkillInfo
	if type(S) ~= "table" then return out end
	local visto = {}
	local function poner(info, de)
		if type(info) ~= "table" or leer(info.isHeader) == true then return end
		local linea, r, mx = numero(info.skillID) or de, numero(info.rank), numero(info.maxRank)
		if not (linea and Fi.OFICIOS[linea] and r and mx and mx > 0) or visto[linea] then return end
		visto[linea] = true
		local nombre = leer(info.skillName) or leer(info.name)
		out[#out + 1] = { linea = linea, nombre = type(nombre) == "string" and nombre or tostring(linea), r = r, m = mx,
			secundario = SECUNDARIOS[linea] or nil }
	end
	-- 1.7.1 (P3): cada oficio por su línea (la lista de habilidades del juego
	-- puede saltarse lo que tengas plegado en su ventana); si no, la lista.
	if S.GetSkillLineInfoByID then
		for linea in pairs(Fi.OFICIOS) do
			local bien, info = pcall(S.GetSkillLineInfoByID, linea)
			if bien then poner(info, linea) end
		end
	end
	if #out == 0 and S.GetNumSkillLines and S.GetSkillLineInfo then
		local ok, n = pcall(S.GetNumSkillLines)
		for i = 1, ok and numero(n) or 0 do
			local bien, info = pcall(S.GetSkillLineInfo, i)
			if bien then poner(info) end
		end
	end
	sort(out, function(a, b)
		if (a.secundario and 1 or 0) ~= (b.secundario and 1 or 0) then return not a.secundario end
		if a.r ~= b.r then return a.r > b.r end
		return a.linea < b.linea
	end)
	return out
end

-- -> % (0-100) y si algo está rojo, o nil sin equipo con durabilidad.
function Fi.Durabilidad()
	if not GetInventoryItemDurability then return nil end
	local cur, mx, roto = 0, 0, false
	for ranura = 1, 18 do
		local ok, c, m = pcall(GetInventoryItemDurability, ranura)
		c, m = ok and numero(c), ok and numero(m)
		if c and m and m > 0 then
			cur, mx = cur + c, mx + m
			if c / m < 0.2 then roto = true end
		end
	end
	if mx <= 0 then return nil end
	return floor(cur / mx * 100 + 0.5), roto
end

-- 1.4.2: las recargas largas de oficio (de un día o más): transmutar, la
-- tela lunar y el salero. Los nombres los da el juego en tu idioma.
-- -> { { nombre, listo (hora del servidor en que queda lista; 0 = ya) }, ... }
Fi.RECARGAS = { { hechizo = 17187 }, { hechizo = 18560 }, { objeto = 15846 } }
function Fi.Recargas()
	local out = {}
	local ahora, t = time and time() or 0, GetTime and GetTime() or 0
	for _, r in ipairs(Fi.RECARGAS) do
		local nombre, inicio, dura
		if r.hechizo then
			local sabe = IsPlayerSpell and select(2, pcall(IsPlayerSpell, r.hechizo))
			if sabe == true then
				local S = C_Spell
				local okN, n = pcall(function() return S and S.GetSpellName and S.GetSpellName(r.hechizo) end)
				nombre = okN and leer(n) or nil
				local okC, c = pcall(function() return S and S.GetSpellCooldown and S.GetSpellCooldown(r.hechizo) end)
				if okC and type(c) == "table" then inicio, dura = numero(c.startTime), numero(c.duration) end
			end
		elseif r.objeto then
			local okT, cuantos = pcall(function() return C_Item and C_Item.GetItemCount and C_Item.GetItemCount(r.objeto) end)
			if okT and (numero(cuantos) or 0) > 0 then
				local okN, n = pcall(function() return C_Item.GetItemNameByID and C_Item.GetItemNameByID(r.objeto) end)
				nombre = okN and leer(n) or nil
				-- 1.5.1: la llamada directa (un «x and f()» deja solo el primer valor:
				-- la recarga del salero salía siempre «lista»).
				local CC = rawget(_G, "C_Container")
				if type(CC) == "table" and CC.GetItemCooldown then
					local okC, a, b = pcall(CC.GetItemCooldown, r.objeto)
					if okC then inicio, dura = numero(a), numero(b) end
				end
			end
		end
		if type(nombre) == "string" and nombre ~= "" then
			local falta = (inicio and dura and dura > 1.6) and max(0, inicio + dura - t) or 0
			out[#out + 1] = { nombre = nombre, listo = falta > 0 and floor(ahora + falta) or 0 }
		end
	end
	return out
end

-- -> libres, total (sin las bolsas especiales: munición, hierbas...)
function Fi.Bolsas()
	local C = C_Container
	if not (C and C.GetContainerNumSlots and C.GetContainerNumFreeSlots) then return nil end
	local libres, total = 0, 0
	for bolsa = 0, tonumber(NUM_BAG_SLOTS) or 4 do
		local okS, n = pcall(C.GetContainerNumSlots, bolsa)
		local okF, f, fam = pcall(C.GetContainerNumFreeSlots, bolsa)
		n, f, fam = okS and numero(n) or 0, okF and numero(f) or 0, okF and numero(fam) or 0
		if n > 0 and (fam or 0) == 0 then libres, total = libres + f, total + n end
	end
	return libres, total
end

local function experiencia()
	local nivel = numero(UnitLevel and UnitLevel("player")) or 1
	local maxNivel = numero(GetMaxPlayerLevel and GetMaxPlayerLevel()) or 60
	local xp, mx = numero(UnitXP and UnitXP("player")) or 0, numero(UnitXPMax and UnitXPMax("player")) or 0
	local desc = numero(GetXPExhaustion and GetXPExhaustion()) or 0
	return { nivel = nivel, maximo = nivel >= maxNivel, xp = xp, mx = mx, descansada = mx > 0 and min(1.5, desc / mx) or 0 }
end

local function jugado()
	local J = M.Jugado
	local ok, d = pcall(function() return J and J.Datos and J.Datos() end)
	return ok and type(d) == "table" and numero(d.total) or nil
end

-- Todo lo de este personaje, en vivo.
function Fi.Datos()
	local d = {}
	d.nombre = leer(UnitName and UnitName("player"))
	local _, clase = nil, nil
	if UnitClass then d.claseNombre, clase = UnitClass("player") end
	d.claseNombre, d.clase = leer(d.claseNombre), leer(clase)
	if UnitRace then d.raza = leer((UnitRace("player"))) end
	local gremio = GetGuildInfo and leer((GetGuildInfo("player")))
	d.hermandad = type(gremio) == "string" and gremio ~= "" and gremio or nil
	local zona = GetRealZoneText and leer(GetRealZoneText())
	d.zona = type(zona) == "string" and zona ~= "" and zona or nil
	d.faccion = leer(UnitFactionGroup and UnitFactionGroup("player"))
	d.xp = experiencia()
	d.nivel = d.xp.nivel
	d.oro = numero(GetMoney and GetMoney()) or 0
	d.durabilidad, d.roto = Fi.Durabilidad()
	d.libres, d.espacio = Fi.Bolsas()
	d.jugado = jugado()
	d.oficios = Fi.Oficios()
	d.recargas = Fi.Recargas()
	-- 1.5.7 (C2)
	local Ar = M.Armas
	d.armas = Ar and Ar.Tuyas() or {}
	d.armaBaja = Ar and Ar.Baja() or nil
	return d
end

---------------------------------------------------------------------------
-- Lo de todos tus personajes (lo que se anotó al jugar con cada uno)
---------------------------------------------------------------------------
local function guardados()
	local db = N.Datos("inicio")
	db.ficha = type(db.ficha) == "table" and db.ficha or {}
	return db.ficha
end

-- 1.7.1 (P3): al salir (PLAYER_LOGOUT) el juego ya vació tu dinero y tus
-- habilidades: GetMoney da 0 y la lista de oficios, nada. Antes la ficha se
-- guardaba con esos ceros encima de lo leído jugando (en el juego de Toxic:
-- 0 de oro, con 32 de oro en Bolsas, y sin sus 5 oficios). Al salir solo se
-- pone al día lo que el juego sí dice (cuándo, dónde, tu nivel y lo jugado);
-- el oro, los oficios, lo descansado y las recargas quedan como en tu última
-- lectura jugando.
function Fi.AlSalir()
	local k = clave()
	if not k then return end
	local x = guardados()[k]
	if type(x) ~= "table" then return end -- (nunca se leyó jugando: no se inventa)
	x.visto = time and time() or 0
	local zona = GetRealZoneText and leer(GetRealZoneText())
	if type(zona) == "string" and zona ~= "" then x.zona = zona end
	local nivel = numero(UnitLevel and UnitLevel("player"))
	if nivel and nivel > 0 and nivel >= (tonumber(x.nivel) or 0) then x.nivel = nivel end
	x.jugado = jugado() or x.jugado
end

function Fi.Anotar()
	local k = clave()
	if not k then return end
	local d = Fi.Datos()
	local of = {}
	for i, o in ipairs(d.oficios) do of[i] = { linea = o.linea, nombre = o.nombre, r = o.r, m = o.m } end
	local g = guardados()
	local antes = type(g[k]) == "table" and g[k] or {}
	g[k] = { nombre = d.nombre, reino = k:match("%-(.*)$"), clase = d.clase, claseNombre = d.claseNombre, raza = d.raza,
		faccion = d.faccion, nivel = d.nivel, oro = d.oro, oficios = of, descansada = d.xp.descansada,
		jugado = d.jugado or antes.jugado, zona = d.zona, visto = time and time() or 0, recargas = d.recargas }
end

-- 1.4.7 (R27): «Tus personajes» se poda y se repara. Un personaje que no
-- entra en 90 días se va (si vuelve a entrar, aparece otra vez); una entrada
-- rota (sin nombre, con cifras que no son números) se arregla con lo que se
-- pueda o se quita. El tuyo de ahora nunca se borra.
Fi.DIAS_PODA = 90
local function numeroO(v, otro) v = tonumber(v) return v or otro end
function Fi.Podar(ahora)
	ahora = tonumber(ahora) or (time and time()) or 0
	local g, yo = guardados(), clave()
	local tope = Fi.DIAS_PODA * 86400
	local quitados, arreglados = 0, 0
	local claves = {}
	for k in pairs(g) do claves[#claves + 1] = k end
	for _, k in ipairs(claves) do
		local p = g[k]
		if type(k) ~= "string" or type(p) ~= "table" then
			g[k] = nil
			quitados = quitados + 1
		else
			local antes = 0
			if type(p.nombre) ~= "string" or p.nombre == "" then
				local n = k:match("^([^%-]+)%-")
				if n then p.nombre = n antes = antes + 1 end
			end
			if p.nivel ~= nil and tonumber(p.nivel) == nil then p.nivel = nil antes = antes + 1 end
			if p.nivel ~= nil then p.nivel = tonumber(p.nivel) end
			if type(p.oro) ~= "number" then p.oro = numeroO(p.oro, 0) antes = antes + 1 end
			if p.oficios ~= nil and type(p.oficios) ~= "table" then p.oficios = {} antes = antes + 1 end
			if p.recargas ~= nil and type(p.recargas) ~= "table" then p.recargas = nil antes = antes + 1 end
			if p.descansada ~= nil and type(p.descansada) ~= "number" then p.descansada = numeroO(p.descansada, nil) antes = antes + 1 end
			if type(p.visto) ~= "number" or p.visto <= 0 or p.visto > ahora + 86400 then
				-- Sin fecha (o una del futuro): cuenta desde hoy, para no borrarlo de golpe.
				p.visto = ahora
				antes = antes + 1
			end
			if type(p.nombre) ~= "string" or p.nombre == "" then
				g[k] = nil
				quitados = quitados + 1
			elseif k ~= yo and ahora - p.visto > tope then
				g[k] = nil
				quitados = quitados + 1
			elseif antes > 0 then
				arreglados = arreglados + 1
			end
		end
	end
	return quitados, arreglados
end
N.AlConectar(function() if N.Una then N.Una("inicio.ficha.podar", 5, function() pcall(Fi.Podar) end) else pcall(Fi.Podar) end end)

function Fi.Personajes()
	local out = {}
	for k, p in pairs(guardados()) do
		if type(p) == "table" and type(p.nombre) == "string" then p.clave = k out[#out + 1] = p end
	end
	sort(out, function(a, b)
		if (a.nivel or 0) ~= (b.nivel or 0) then return (a.nivel or 0) > (b.nivel or 0) end
		return a.nombre < b.nombre
	end)
	return out
end

local function anotarPronto() if N.Una then N.Una("inicio.ficha.anotar", 2, function() if not enCombate() then Fi.Anotar() end end) end end
for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "PLAYER_MONEY", "TIME_PLAYED_MSG", "ZONE_CHANGED_NEW_AREA" }) do
	N.Evento(ev, anotarPronto)
end
N.Evento("PLAYER_LOGOUT", function() pcall(Fi.AlSalir) end)
-- 1.4.3 (UX-A13): el tiempo jugado llega después de abrir: la ficha se pone al día.
N.Escuchar("INICIO_JUGADO", function() if Fi.Ventana and Fi.Ventana() and Fi.Ventana():IsShown() then pcall(Fi.Pintar) end end)

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------
-- 1.5.0 (UX, Toxic tras jugarla: «más pulida y más útil»):
--   * Cabe entera en su tamaño de fábrica (900 x 660) sin desplazar: las
--     cuatro cifras en una fila (2 x 2 si no caben) y «Lo que sigue» (lo más
--     útil, hasta Fi.MAX_SIGUE, en dos renglones si hace falta: nada se
--     corta) antes que tus oficios. Antes «Lo que sigue» quedaba medio tapado
--     por el pie de la ventana.
--   * El mismo margen a los dos lados (antes sobraban 30 a la derecha).
--   * La escena mide lo que la columna de al lado, con un halo del color de
--     tu clase detrás y un suelo bajo tus pies; el modelo, de cuerpo entero.
--   * Lo que aún no se sabe dice cómo saberlo: tu tiempo jugado (/played) y,
--     sin oficios, dónde se aprenden, con un botón.
--   * «Tus personajes»: cada fila con la franja de su clase y la tuya con
--     «Tú»; la cuenta de arriba ya no dice «tus 1 personajes».
--   * Los nombres en el color de su clase, legibles (K.Legible: el azul del
--     chamán se leía a 3:1 sobre el panel).
local v, ui, vista = nil, {}, "yo"
local ESCENA_W, ESCENA_MIN = 252, 320
local CIFRA_H, OFICIO_H, SIGUE_H, FILA_PJ_H = 56, 30, 34, 54
local CIFRA_MIN = 124 -- el ancho mínimo de una cifra para ir cuatro en fila
local ROLES_CIFRA = { "titulo", "subtitulo", "cuerpo" }
Fi.MAX_SIGUE = 3
Fi.ESCENA_W = ESCENA_W
Fi.TAMANO = { 900, 640 }

local function colorClase(clase)
	local c = clase and C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(clase)
	if c and c.GetRGB then return c:GetRGB() end
	c = clase and RAID_CLASS_COLORS and RAID_CLASS_COLORS[clase]
	if c then return c.r, c.g, c.b end
	return K.Color("texto")
end
-- El color de su clase, llevado hacia el texto hasta leerse a 4.5:1 (para un nombre).
local function nombreClase(clase)
	local r, g, b = colorClase(clase)
	if K.Legible then return K.Legible(r, g, b) end
	return r, g, b
end

-- Una cifra: ícono, título chico y el valor grande que nunca se sale (K.Encajar).
local function nuevaCifra(padre)
	local c = CreateFrame("Frame", nil, padre)
	c.caja = K.Caja(c, { fondo = "hundido", borde = "linea", corte = K.CORTE.control })
	c.Icono = K.Icono(c, "ic-oro", 12, "acento")
	c.Icono:SetPoint("TOPLEFT", c, "TOPLEFT", 10, -10)
	c.Titulo = K.Texto(c, "mayus", "textoTenue")
	c.Titulo:SetPoint("LEFT", c.Icono, "RIGHT", 5, 0)
	c.Valor = K.Texto(c, "titulo", "texto")
	c.Valor:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 10, 8)
	function c:Set(icono, titulo, valor, color)
		K.SetIcono(self.Icono, icono, "acento")
		K.Escribir(self.Titulo, K.Mayus(titulo))
		K.Escribir(self.Valor, valor)
		K.ColorTexto(self.Valor, color or "texto")
	end
	-- desde: el primer rol de ROLES_CIFRA que prueba (las cuatro van del mismo tamaño). -> índice del rol que quedó
	function c:Acomodar(w, h, desde)
		self:SetSize(w, h)
		K.Encajar(self.Titulo, w - 35, { "mayus" })
		local roles = {}
		for i = desde or 1, #ROLES_CIFRA do roles[#roles + 1] = ROLES_CIFRA[i] end
		local rol = K.Encajar(self.Valor, w - 16, roles)
		for i, r in ipairs(ROLES_CIFRA) do if r == rol then return i end end
		return #ROLES_CIFRA
	end
	return c
end

local function nuevoOficio(padre)
	local f = CreateFrame("Frame", nil, padre)
	f.Icono = f:CreateTexture(nil, "ARTWORK")
	f.Icono:SetSize(22, 22)
	f.Icono:SetPoint("LEFT", f, "LEFT", 0, 0)
	f.Icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.Nombre = K.Texto(f, "etiqueta", "texto")
	f.Nombre:SetPoint("TOPLEFT", f, "TOPLEFT", 30, -1)
	f.Cuenta = K.Texto(f, "numero", "textoSuave")
	f.Cuenta:SetJustifyH("RIGHT")
	f.Cuenta:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -1)
	f.Barra = K.Progreso(f, { alto = 4, tono = "acento" })
	f.Barra:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 30, 2)
	function f:Set(o)
		self.Icono:SetTexture(o.icono or Fi.OFICIOS[o.linea])
		K.Escribir(self.Nombre, o.nombre)
		K.Escribir(self.Cuenta, format("%d / %d", o.r, o.m))
		self.Barra:Set(o.r, o.m)
		self.Barra:SetTono(o.r >= o.m and "exito" or "acento")
	end
	function f:Acomodar(w)
		self:SetSize(w, OFICIO_H)
		self.Barra:Acomodar(w - 30)
		K.Encajar(self.Cuenta, 70, { "numero", "pequeno" })
		K.Encajar(self.Nombre, w - 30 - K.AnchoTexto(self.Cuenta) - 8, { "etiqueta", "pequeno" })
	end
	return f
end

local function nuevaFilaSigue(padre)
	local f = CreateFrame("Frame", nil, padre)
	f.caja = K.Caja(f, { fondo = "panel", borde = "linea", corte = K.CORTE.control })
	f.Icono = K.Icono(f, "ic-flecha", 14, "acento")
	f.Icono:SetPoint("LEFT", f, "LEFT", 10, 0)
	f.Texto = K.Texto(f, "cuerpo", "texto")
	f.Boton = K.Boton(f, "", function() if f.alfaClic then K.Llamar(f.alfaClic) end end, { tipo = "secundario", tam = "chico" })
	f.Boton:SetPoint("RIGHT", f, "RIGHT", -8, 0)
	function f:Set(s)
		K.SetIcono(self.Icono, s.icono or "ic-flecha", s.tono or "acento")
		K.Escribir(self.Texto, s.texto)
		self.Boton:SetTexto(s.boton or L["Ir"])
		self.alfaClic, self.alfaLineas = s.alClic, s.lineas
		self.Boton:SetShown(s.alClic ~= nil)
	end
	-- -> su alto: el texto en hasta dos renglones, o los que pida (nada se corta con «…»).
	function f:Acomodar(w)
		local bw = self.Boton:IsShown() and (self.Boton:AnchoNatural() + 16) or 10
		local h = K.Parrafo(self.Texto, w - 32 - bw, self.alfaLineas or 2)
		self.Texto:ClearAllPoints()
		self.Texto:SetPoint("LEFT", self, "LEFT", 32, 0)
		local alto = max(SIGUE_H, h + 14)
		self:SetSize(w, alto)
		return alto
	end
	return f
end

-- Una pista (lo que aún no se sabe y cómo saberlo): ícono, título, texto y un botón.
local function nuevaPista(padre)
	local f = CreateFrame("Frame", nil, padre)
	f.caja = K.Caja(f, { fondo = "hundido", borde = "linea", corte = K.CORTE.control })
	f.Icono = K.Icono(f, "ic-info", 16, "acento")
	f.Icono:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -12)
	f.Titulo = K.Texto(f, "cuerpo", "texto")
	f.Texto = K.Texto(f, "nota", "textoSuave")
	f.Boton = K.Boton(f, "", function() if f.alfaClic then K.Llamar(f.alfaClic) end end, { tipo = "secundario", tam = "chico" })
	function f:Set(icono, titulo, texto, boton, alClic)
		K.SetIcono(self.Icono, icono or "ic-info", "acento")
		K.Escribir(self.Titulo, titulo or "")
		self.Titulo:SetShown((titulo or "") ~= "")
		K.Escribir(self.Texto, texto or "")
		self.Boton:SetTexto(boton or "")
		self.alfaClic = alClic
		self.Boton:SetShown(alClic ~= nil and boton ~= nil)
	end
	-- -> su alto
	function f:Acomodar(w)
		local bw = self.Boton:IsShown() and (self.Boton:AnchoNatural() + 20) or 12
		local tw = w - 38 - bw
		local y = 11
		if self.Titulo:IsShown() then
			self.Titulo:ClearAllPoints()
			self.Titulo:SetPoint("TOPLEFT", self, "TOPLEFT", 38, -y)
			y = y + K.Parrafo(self.Titulo, tw, 2) + 3
		end
		self.Texto:ClearAllPoints()
		self.Texto:SetPoint("TOPLEFT", self, "TOPLEFT", 38, -y)
		y = y + K.Parrafo(self.Texto, tw, 4) + 11
		local alto = max(40, y)
		self:SetSize(w, alto)
		self.Boton:ClearAllPoints()
		self.Boton:SetPoint("RIGHT", self, "RIGHT", -10, 0)
		return alto
	end
	return f
end

-- (1.7.2: Alfa_Builds/Floja.lua ya sabe tu pieza más floja, o le llegó un nombre)
function Fi.AlHallarPieza() if v and v:IsShown() and not enCombate() then pcall(Fi.Pintar) end end

-- «Lo que sigue»: lo más útil ahora, cada uno con su botón.
function Fi.LoQueSigue(d)
	local out = {}
	-- 1.5.0: del motor de guías propio (N.Guia).
	local Gu = N.Guia
	local g = Gu and Gu.Actual()
	if g then
		local i = Gu.Indice()
		local titulo = (i and Gu.Texto(N.VistaPaso(i))) or g.titulo
		out[#out + 1] = { icono = "ic-huella", texto = format(L["Tu guía: %s"], tostring(titulo or "")), boton = L["Seguir"],
			alClic = function() local P = M.Pagina if P and P.SeguirRuta then P.SeguirRuta() end end }
	end
	if d.durabilidad and d.durabilidad < 35 then
		out[#out + 1] = { icono = "ic-aviso", tono = "aviso", texto = format(L["Tu equipo está al %d %%: repáralo pronto"], d.durabilidad),
			boton = L["Llévame"], alClic = function() local R = rawget(_G, "AlfaRuta") if R and R.Cerca then R.Cerca("reparar") end end }
	end
	-- 1.5.7 (C2): el arma de tu mano con la habilidad baja (fallas más golpes).
	if d.armaBaja and M.Armas then
		out[#out + 1] = { icono = "ic-personaje", tono = "aviso", texto = M.Armas.TextoBaja(d.armaBaja) }
	end
	if d.libres and d.espacio and d.espacio > 0 and d.libres <= 4 then
		-- 1.5.0 (UX): «Te queda 1 espacio» (antes, «Te quedan 1 espacios»).
		out[#out + 1] = { icono = "ic-bolsas", tono = "aviso", texto = N.Plural(d.libres, L["Te queda %d espacio en tus bolsas"], L["Te quedan %d espacios en tus bolsas"]),
			boton = L["Ver"], alClic = function() N.Abrir("bolsas") end }
	end
	-- 1.7.2 (34): tu pieza más floja y de dónde sale la siguiente (Alfa_Builds/Floja.lua). La busca en pedazos un momento
	-- después de abrir la ficha y entonces se pinta otra vez; sin nada mejor a tu alcance, no dice nada.
	local Bu = rawget(_G, "AlfaBuilds")
	if #out < Fi.MAX_SIGUE and type(Bu) == "table" and type(Bu.PiezaFloja) == "function" then
		local ok, s = pcall(Bu.PiezaFloja, v and v:IsShown() and Fi.AlHallarPieza or nil)
		if ok and type(s) == "table" then out[#out + 1] = s end
	end
	-- 1.4.3 (74): tu montura, si ya va cerca (Montura.lua).
	local Mt = M.Montura
	local okM, em = pcall(function() return Mt and Mt.Estado() end)
	if okM and type(em) == "table" and em.meta and Mt.Texto then
		out[#out + 1] = { icono = "ic-huella", tono = em.listo and "exito" or nil, texto = Mt.Texto(em) }
	end
	for _, r in ipairs(d.recargas or {}) do
		if r.listo == 0 then out[#out + 1] = { icono = "ic-reloj", texto = format(L["%s ya se puede usar"], r.nombre) } end
	end
	-- 1.5.5 (PL20): con un oficio en su tope, que toca aprender el rango que sigue y cómo
	-- (instructor, libro, misión...: AlfaRuta.TopeOficio). Antes no decía nada justo entonces.
	-- Primero los topados (lo que de verdad te detiene), luego lo que se puede subir.
	local R = rawget(_G, "AlfaRuta")
	local topeDe = type(R) == "table" and type(R.TopeOficio) == "function" and R.TopeOficio or nil
	for _, o in ipairs(d.oficios) do
		if #out >= 4 then break end
		if o.r >= o.m and o.m < 300 and topeDe then
			local ok, txt = pcall(topeDe, o.linea, o.nombre, o.r, o.m)
			if ok and type(txt) == "string" then
				local linea = o.linea
				local guia = type(R.TieneGuiaOficio) == "function" and R.TieneGuiaOficio(linea) and type(R.GuiaOficio) == "function"
				out[#out + 1] = { icono = "ic-oficios", tono = "aviso", texto = txt, boton = guia and L["Guíame"] or L["Ver"],
					alClic = function()
						if guia then R.GuiaOficio(linea) else N.Abrir("comercio") end
					end }
			end
		end
	end
	for _, o in ipairs(d.oficios) do
		if #out >= 4 then break end
		if o.r < o.m then
			out[#out + 1] = { icono = "ic-oficios", texto = format(L["Sube %s: %d / %d"], o.nombre, o.r, o.m), boton = L["Ver"],
				alClic = function() N.Abrir("comercio") end }
		end
	end
	if #out == 0 then out[1] = { icono = "ic-lobo", texto = L["Todo en orden. ¿Salimos de caza?"] } end
	return out
end

-- 1.4.3 (UX-A11): «Tu personaje» o «Tus personajes»: la ficha abre en la que dejaste
-- (también tras /reload). /alfa ficha todos o yo la eligen.
function Fi.RecordarVista(x)
	local ok, d = pcall(N.Datos, "inicio")
	if ok and type(d) == "table" and (x == "yo" or x == "todos") then d.fichaVista = x end
end
function Fi.VistaRecordada()
	local ok, d = pcall(N.Datos, "inicio")
	local x = ok and type(d) == "table" and d.fichaVista
	return (x == "yo" or x == "todos") and x or "yo"
end

-- 1.5.0 (UX): ¿ya abriste tu ficha alguna vez en esta cuenta? (la pista del
-- lobo de la portada de Hoy se calma después: Inicio.lua, P.PistaFicha).
-- Quien ya había elegido una vista de la ficha (1.4.3) ya la conocía.
function Fi.Conocida()
	local ok, d = pcall(N.Datos, "inicio")
	return ok and type(d) == "table" and (d.fichaConocida == true or d.fichaVista ~= nil) or false
end
function Fi.MarcarConocida()
	local ok, d = pcall(N.Datos, "inicio")
	if ok and type(d) == "table" then d.fichaConocida = true end
	local P = M.Pagina
	if type(P) == "table" and type(P.PistaFicha) == "function" then pcall(P.PistaFicha) end
end

local function armar()
	if vista == "yo" then vista = Fi.VistaRecordada() end
	v = K.Ventana({ nombre = "AlfaFicha", titulo = L["Tu ficha"], subtitulo = L["Tu personaje y la manada de tu cuenta"],
		icono = "ic-personaje", ancho = Fi.TAMANO[1], alto = Fi.TAMANO[2], desplazar = true })
	local c = v.Cuerpo
	ui.vistas = K.Segmentos(c, { estilo = "pildoras", valor = vista,
		opciones = { { valor = "yo", texto = L["Tu personaje"], icono = "ic-personaje" }, { valor = "todos", texto = L["Tus personajes"], icono = "ic-personajes" } },
		alCambiar = function(x) vista = x Fi.RecordarVista(x) Fi.Pintar() end })
	-- La escena: la noche de Alfa, un halo del color de tu clase, el suelo y tu personaje en 3D.
	ui.escena = CreateFrame("Frame", nil, c)
	ui.escena.caja = K.Caja(ui.escena, { fondo = "hundido", borde = "linea", corte = K.CORTE.panel })
	ui.cielo = CreateFrame("Frame", nil, ui.escena)
	ui.cielo:SetPoint("TOPLEFT", ui.escena, "TOPLEFT", 1, -1)
	ui.cielo:SetPoint("BOTTOMRIGHT", ui.escena, "BOTTOMRIGHT", -1, 1)
	if ui.cielo.SetClipsChildren then ui.cielo:SetClipsChildren(true) end
	local Es = rawget(_G, "AlfaEscritorio")
	if type(Es) == "table" and type(Es.Cielo) == "function" then pcall(Es.Cielo, ui.cielo) end
	ui.halo = ui.cielo:CreateTexture(nil, "ARTWORK", nil, 1)
	ui.halo:SetTexture(K.Medio and K.Medio("glow") or "Interface\\AddOns\\Alfa\\Media\\UI\\glow")
	ui.halo:SetBlendMode("ADD")
	ui.suelo = ui.cielo:CreateTexture(nil, "ARTWORK", nil, 2)
	ui.suelo:SetTexture(K.Medio and K.Medio("glow") or "Interface\\AddOns\\Alfa\\Media\\UI\\glow")
	ui.suelo:SetVertexColor(0, 0, 0, 0.75)
	local okM, modelo = pcall(CreateFrame, "PlayerModel", nil, ui.escena)
	if okM and modelo then
		ui.modelo = modelo
		modelo:SetPoint("TOPLEFT", ui.escena, "TOPLEFT", 4, -4)
		modelo:SetPoint("BOTTOMRIGHT", ui.escena, "BOTTOMRIGHT", -4, 26)
		ui.giro = 0
		-- Arrastra para girarlo (solo mientras arrastras corre algo por cuadro).
		modelo.alfaObvio = true -- (1.7.2, 39: «Arrastra para girar» está escrito abajo)
		modelo:EnableMouse(true)
		modelo:SetScript("OnMouseDown", function(self) self.alfaX = GetCursorPosition and GetCursorPosition() or 0 end)
		modelo:SetScript("OnMouseUp", function(self) self.alfaX = nil end)
		modelo:SetScript("OnHide", function(self) self.alfaX = nil end)
		modelo:SetScript("OnUpdate", function(self)
			if not self.alfaX then return end
			local x = GetCursorPosition and GetCursorPosition() or self.alfaX
			ui.giro = (ui.giro or 0) + (x - self.alfaX) / 90
			self.alfaX = x
			if self.SetFacing then pcall(self.SetFacing, self, ui.giro) end
		end)
	end
	-- 1.5.0 (UX): sobre el cielo (antes quedaba debajo de él y no se veía).
	ui.girar = K.Texto(ui.cielo, "pequeno", "textoTenue")
	ui.girar:SetDrawLayer("OVERLAY")
	ui.girar:SetPoint("BOTTOM", ui.escena, "BOTTOM", 0, 8)
	K.Escribir(ui.girar, L["Arrastra para girar"])
	-- Lo de la derecha.
	ui.nombre = K.Texto(c, "portada", "texto")
	ui.linea = K.Texto(c, "cuerpo", "textoSuave")
	ui.lugar = K.Texto(c, "nota", "textoTenue")
	ui.xpTitulo = K.Texto(c, "mayus", "textoTenue")
	ui.xpTexto = K.Texto(c, "pequeno", "textoSuave")
	ui.xpTexto:SetJustifyH("RIGHT")
	ui.xp = K.Progreso(c, { alto = 8, tono = "acento" })
	ui.descanso = K.Plano(ui.xp, "acento", "ARTWORK", 1)
	ui.descanso:SetAlpha(0.45)
	ui.cifras = {}
	for i = 1, 4 do ui.cifras[i] = nuevaCifra(c) end
	-- 1.5.0 (UX): sin tiempo jugado, cómo tenerlo (a la vista, no solo al pasar el ratón).
	ui.pistaJugadoIcono = K.Icono(c, "ic-info", 12, "textoTenue")
	ui.pistaJugado = K.Texto(c, "nota", "textoTenue")
	ui.secOficios = K.Texto(c, "mayus", "textoTenue")
	ui.oficios = {}
	ui.sinOficios = nuevaPista(c)
	-- 1.5.7 (C2)
	ui.secArmas = K.Texto(c, "mayus", "textoTenue")
	ui.armas = {}
	ui.faltaArma = nuevaPista(c)
	ui.secSigue = K.Texto(c, "mayus", "textoTenue")
	ui.sigue = {}
	-- «Tus personajes».
	ui.total = K.Texto(c, "subtitulo", "texto")
	ui.pistaTodos = nuevaPista(c)
	ui.filas = {}
	-- El pie.
	ui.foto = K.Boton(v, L["Tomar foto"], function() Fi.Foto() end, { tipo = "secundario", icono = "ic-grabar" })
	v:SetPie({ ui.foto }, { K.Boton(v, L["Cerrar"], function() v:Cerrar() end, { tipo = "fantasma" }) })
	K.ConInfo(ui.foto, L["Tomar foto"], L["Deja solo tu ficha a la vista y toma una captura de pantalla (queda en la carpeta Screenshots de tu WoW)."])
	v.alAcomodar = function() if v:IsShown() then Fi.Pintar() end end
end
function Fi.Ventana() return v end

local function texto(fs, t, x, y, ancho, lineas)
	K.Escribir(fs, t or "")
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
	fs:Show()
	return y + K.Parrafo(fs, ancho, lineas or 1)
end

-- La escena de tu personaje: en (x, y), de w x h; el modelo de cuerpo entero.
local function pintarEscena(x, y, w, h, clase)
	ui.escena:ClearAllPoints()
	ui.escena:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
	ui.escena:SetSize(w, h)
	ui.escena:Show()
	local r, g, b = colorClase(clase)
	ui.halo:ClearAllPoints()
	ui.halo:SetPoint("CENTER", ui.escena, "CENTER", 0, h * 0.06)
	ui.halo:SetSize(w * 1.1, w * 1.1)
	ui.halo:SetVertexColor(r, g, b, 0.22)
	ui.suelo:ClearAllPoints()
	ui.suelo:SetPoint("CENTER", ui.escena, "BOTTOM", 0, 44)
	ui.suelo:SetSize(w * 0.72, 30)
	local m = ui.modelo
	if m then
		pcall(m.SetUnit, m, "player")
		-- De cuerpo entero y al centro, aunque antes lo hayan acercado.
		if m.SetPortraitZoom then pcall(m.SetPortraitZoom, m, 0) end
		if m.SetPosition then pcall(m.SetPosition, m, 0, 0, 0) end
		if m.SetFacing then pcall(m.SetFacing, m, ui.giro or 0) end
	end
end

local function pintarYo(x0, y0, ancho)
	local d = Fi.Datos()
	local conEscena = ancho >= 700
	local escenaW = conEscena and ESCENA_W or 0
	local x = x0 + (conEscena and escenaW + ESP.l or 0)
	local w = ancho - (x - x0)
	local y = y0
	-- Nombre (del color de tu clase), la línea y el lugar.
	ui.nombre:SetTextColor(nombreClase(d.clase))
	y = texto(ui.nombre, d.nombre or "", x, y, w, 1)
	K.Encajar(ui.nombre, w, { "portada", "titulo" })
	local partes = { format(L["Nivel %d"], d.nivel or 1) }
	if d.raza then partes[#partes + 1] = d.raza end
	if d.claseNombre then partes[#partes + 1] = d.claseNombre end
	y = texto(ui.linea, concat(partes, DOT), x, y + 4, w, 1)
	local lugar = {}
	if d.hermandad then lugar[#lugar + 1] = "<" .. d.hermandad .. ">" end
	if d.zona then lugar[#lugar + 1] = d.zona end
	if #lugar > 0 then
		y = texto(ui.lugar, concat(lugar, DOT), x, y + 2, w, 1)
	else
		ui.lugar:Hide()
	end
	y = y + ESP.m
	-- La experiencia.
	local xp = d.xp
	texto(ui.xpTitulo, K.Mayus(L["Experiencia"]), x, y, w * 0.5, 1)
	local tx
	if xp.maximo then
		tx = L["Nivel máximo"]
	else
		local pct = xp.mx > 0 and floor(xp.xp / xp.mx * 100) or 0
		tx = format(L["%d %% de experiencia"], pct)
		if xp.descansada > 0 then tx = tx .. DOT .. format(L["%d %% descansada"], floor(xp.descansada * 100 + 0.5)) end
	end
	K.Escribir(ui.xpTexto, tx)
	ui.xpTexto:ClearAllPoints()
	ui.xpTexto:SetPoint("TOPRIGHT", v.Cuerpo, "TOPLEFT", x + w, -y)
	K.Encajar(ui.xpTexto, w * 0.6, { "pequeno" })
	y = y + 16
	ui.xp:ClearAllPoints()
	ui.xp:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
	ui.xp:Acomodar(w)
	ui.xp:Set(xp.maximo and 1 or xp.xp, xp.maximo and 1 or xp.mx)
	-- Lo descansado, encima de la barra (hasta donde llega).
	local frac = xp.maximo and 0 or (xp.mx > 0 and xp.xp / xp.mx or 0)
	local hasta = min(1, frac + (xp.descansada or 0))
	ui.descanso:ClearAllPoints()
	ui.descanso:SetPoint("TOPLEFT", ui.xp, "TOPLEFT", w * frac, 0)
	ui.descanso:SetPoint("BOTTOMLEFT", ui.xp, "BOTTOMLEFT", w * frac, 0)
	ui.descanso:SetWidth(max(0.01, w * (hasta - frac)))
	ui.descanso:SetShown(hasta > frac)
	y = y + 8 + ESP.base
	-- Las cuatro cifras: en una fila (2 x 2 si no caben). Sin dato, «—» tenue.
	local jugadoTexto = d.jugado and ((M.Jugado and M.Jugado.Corto) and M.Jugado.Corto(d.jugado) or N.Duracion(d.jugado, true)) or nil
	local datos = {
		{ "ic-oro", L["Oro"], N.Dinero(d.oro, false) },
		{ "ic-comodidades", L["Durabilidad"], d.durabilidad and format("%d %%", d.durabilidad) or "—",
			d.roto and "peligro" or (d.durabilidad and d.durabilidad < 35 and "aviso") or (not d.durabilidad and "textoTenue") or nil },
		{ "ic-bolsas", L["Espacio libre"], d.espacio and format("%d / %d", d.libres, d.espacio) or "—",
			(d.libres and d.libres <= 4) and "aviso" or (not d.espacio and "textoTenue") or nil },
		-- 1.4.3 (UX-A13): como en Hoy («3 d 4 h») y, sin dato, cómo tenerlo.
		{ "ic-reloj", L["Tiempo jugado"], jugadoTexto or "—", not jugadoTexto and "textoTenue" or nil,
			not jugadoTexto and L["Escribe /played en el chat y aquí aparece (o prende «Tiempo jugado» en «Cómo voy»)."] or nil },
	}
	local porFila = w >= 4 * CIFRA_MIN + 3 * ESP.s and 4 or 2
	local cw = floor((w - (porFila - 1) * ESP.s) / porFila)
	local peor = 1
	for i, dd in ipairs(datos) do
		local cf = ui.cifras[i]
		cf:Set(dd[1], dd[2], dd[3], dd[4])
		if dd[5] then K.ConInfo(cf, dd[2], dd[5]) elseif cf.alfaInfo then cf.alfaInfo[1], cf.alfaInfo[2] = nil, nil end
		local col, fila = (i - 1) % porFila, floor((i - 1) / porFila)
		cf:ClearAllPoints()
		cf:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x + col * (cw + ESP.s), -(y + fila * (CIFRA_H + ESP.s)))
		peor = max(peor, cf:Acomodar(cw, CIFRA_H))
		cf:Show()
	end
	-- Las cuatro del mismo tamaño: el del valor que pidió la letra más chica.
	if peor > 1 then for i = 1, #datos do ui.cifras[i]:Acomodar(cw, CIFRA_H, peor) end end
	y = y + (porFila == 4 and CIFRA_H or 2 * CIFRA_H + ESP.s)
	-- Sin tiempo jugado: la pista, a la vista.
	if not jugadoTexto then
		y = y + ESP.s
		ui.pistaJugadoIcono:ClearAllPoints()
		ui.pistaJugadoIcono:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -(y + 2))
		ui.pistaJugadoIcono:Show()
		y = texto(ui.pistaJugado, datos[4][5], x + 18, y, w - 18, 2)
	else
		ui.pistaJugadoIcono:Hide()
		ui.pistaJugado:Hide()
	end
	y = y + ESP.base
	-- Lo que sigue (lo más útil primero; hasta Fi.MAX_SIGUE).
	local sigue = Fi.LoQueSigue(d)
	local n = min(#sigue, Fi.MAX_SIGUE)
	y = texto(ui.secSigue, K.Mayus(L["Lo que sigue"]), x, y, w, 1) + ESP.s
	for i = 1, n do
		local f = ui.sigue[i] or nuevaFilaSigue(v.Cuerpo)
		ui.sigue[i] = f
		f:Set(sigue[i])
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
		local h = f:Acomodar(w)
		f:Show()
		y = y + h + (i < n and ESP.xs or 0)
	end
	for i = n + 1, #ui.sigue do ui.sigue[i]:Hide() end
	y = y + ESP.base
	-- Tus oficios (dos columnas); sin ninguno, dónde se aprenden.
	local of = d.oficios
	y = texto(ui.secOficios, K.Mayus(L["Tus oficios"]), x, y, w, 1) + ESP.s
	if #of > 0 then
		ui.sinOficios:Hide()
		local ow = floor((w - ESP.l) / 2)
		for i, o in ipairs(of) do
			local f = ui.oficios[i] or nuevoOficio(v.Cuerpo)
			ui.oficios[i] = f
			f:Set(o)
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x + ((i - 1) % 2) * (ow + ESP.l), -(y + floor((i - 1) / 2) * (OFICIO_H + ESP.xs)))
			f:Acomodar(ow)
			f:Show()
		end
		y = y + math.ceil(#of / 2) * (OFICIO_H + ESP.xs) - ESP.xs
	else
		local p = ui.sinOficios
		p:Set("ic-oficios", L["Aún no tienes oficios"],
			L["Un instructor de tu ciudad te enseña dos oficios principales; cocina, pesca y primeros auxilios son para todos."],
			L["Ver oficios"], function() N.Abrir("comercio") end)
		p:ClearAllPoints()
		p:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
		y = y + p:Acomodar(w)
		p:Show()
	end
	for i = #of + 1, #ui.oficios do ui.oficios[i]:Hide() end
	-- 1.5.7 (C2): tus armas (dos columnas) y la que tu clase aún puede aprender.
	y = Fi.PintarArmas(d, x, y + ESP.base, w)
	-- La escena: tan alta como la columna de al lado.
	if conEscena then
		local alto = max(ESCENA_MIN, y - y0)
		pintarEscena(x0, y0, escenaW, alto, d.clase)
		y = max(y, y0 + alto)
	else
		ui.escena:Hide()
	end
	return y
end

-- 1.5.7 (C2): «Tus armas». -> y
Fi.MAX_ARMAS = 8
local cargandoArmas = false
function Fi.PintarArmas(d, x, y, w)
	local armas = d.armas or {}
	local Ar = M.Armas
	if #armas == 0 or not Ar then
		ui.secArmas:Hide()
		ui.faltaArma:Hide()
		for _, f in ipairs(ui.armas) do f:Hide() end
		return y
	end
	y = texto(ui.secArmas, K.Mayus(L["Tus armas"]), x, y, w, 1) + ESP.s
	local ow = floor((w - ESP.l) / 2)
	local n = min(#armas, Fi.MAX_ARMAS)
	for i = 1, n do
		local f = ui.armas[i] or nuevoOficio(v.Cuerpo)
		ui.armas[i] = f
		f:Set(armas[i])
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x + ((i - 1) % 2) * (ow + ESP.l), -(y + floor((i - 1) / 2) * (OFICIO_H + ESP.xs)))
		f:Acomodar(ow)
		f:Show()
	end
	for i = n + 1, #ui.armas do ui.armas[i]:Hide() end
	y = y + math.ceil(n / 2) * (OFICIO_H + ESP.xs) - ESP.xs
	-- La que tu clase puede aprender y aún no sabes, con su maestro (los datos de Alfa,
	-- solo si ya están: si no, se piden fuera de combate y la ficha se pinta otra vez).
	local AD = rawget(_G, "AlfaDatos")
	local listo = type(AD) == "table" and (not AD.Listo or AD.Listo())
	if not listo and not cargandoArmas and not enCombate() and type(AD) == "table" and type(AD.QuienEnsenaArma) == "function" then
		cargandoArmas = true
		if N.Una then N.Una("inicio.ficha.armas", 0.5, function()
			if not enCombate() and AD.Cargar then pcall(AD.Cargar) end
			if v and v:IsShown() then pcall(Fi.Pintar) end
		end) end
	end
	local faltan = listo and Ar.TeFaltan(false) or {}
	local f1 = faltan[1]
	local m = f1 and Ar.QuienEnsena(f1.linea, false)
	if m then
		local p = ui.faltaArma
		local linea = f1.linea
		local titulo = #faltan > 1 and format(L["Tu clase puede aprender %d armas más"], #faltan) or L["Tu clase puede aprender otra arma"]
		p:Set("ic-personaje", titulo, Ar.TextoMaestro(m, linea), m.map and L["Llévame"] or nil,
			m.map and function() Ar.Llevar(linea) end or nil)
		p:ClearAllPoints()
		p:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -(y + ESP.s))
		y = y + ESP.s + p:Acomodar(w)
		p:Show()
	else
		ui.faltaArma:Hide()
	end
	return y
end

local function nuevaFilaPj(padre)
	local f = CreateFrame("Frame", nil, padre)
	f.caja = K.Caja(f, { fondo = "panel", borde = "linea", corte = K.CORTE.control })
	-- La franja del color de su clase.
	f.Clase = f:CreateTexture(nil, "ARTWORK")
	f.Clase:SetColorTexture(1, 1, 1, 1)
	f.Clase:SetWidth(3)
	f.Clase:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -(K.CORTE.control + 1))
	f.Clase:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
	f.Nombre = K.Texto(f, "subtitulo", "texto")
	f.Nombre:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -9)
	f.Tu = K.Insignia(f, L["Tú"], "acento")
	f.Tu:SetPoint("LEFT", f.Nombre, "RIGHT", 8, 0)
	f.Linea = K.Texto(f, "pequeno", "textoSuave")
	f.Linea:SetPoint("TOPLEFT", f.Nombre, "BOTTOMLEFT", 0, -4)
	f.Oro = K.Texto(f, "etiqueta", "texto")
	f.Oro:SetJustifyH("RIGHT")
	f.Oro:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -10)
	f.Visto = K.Texto(f, "pequeno", "textoTenue")
	f.Visto:SetJustifyH("RIGHT")
	f.Visto:SetPoint("TOPRIGHT", f.Oro, "BOTTOMRIGHT", 0, -4)
	function f:Set(p, esYo)
		K.Escribir(self.Nombre, p.nombre)
		self.Nombre:SetTextColor(nombreClase(p.clase))
		local r, g, b = colorClase(p.clase)
		self.Clase:SetVertexColor(r, g, b, 1)
		self.Tu:SetShown(esYo and true or false)
		self.caja:Estilo({ borde = esYo and "acento" or "linea", alfaBorde = esYo and 0.6 or nil })
		local partes = { format(L["Nivel %d"], p.nivel or 1) }
		if p.claseNombre then partes[#partes + 1] = p.claseNombre end
		local ofs = {}
		for _, o in ipairs(type(p.oficios) == "table" and p.oficios or {}) do
			if not SECUNDARIOS[o.linea] then ofs[#ofs + 1] = format("%s %d", o.nombre or "?", o.r or 0) end
		end
		if #ofs > 0 then partes[#partes + 1] = concat(ofs, ", ") end
		if (p.descansada or 0) > 0.01 then partes[#partes + 1] = format(L["%d %% descansada"], floor(p.descansada * 100 + 0.5)) end
		-- 1.4.2: sus recargas de oficio (lista o cuánto falta).
		local ahoraR = time and time() or 0
		for _, r2 in ipairs(type(p.recargas) == "table" and p.recargas or {}) do
			if type(r2.nombre) == "string" then
				local falta = (tonumber(r2.listo) or 0) - ahoraR
				partes[#partes + 1] = falta > 0 and format(L["%s: en %s"], r2.nombre, N.Duracion(falta, true)) or format(L["%s: ya puedes"], r2.nombre)
			end
		end
		K.Escribir(self.Linea, concat(partes, DOT))
		K.Escribir(self.Oro, N.Dinero(p.oro or 0, false))
		local ahora = time and time() or 0
		local hace = max(60, ahora - (p.visto or ahora))
		local cuando = hace >= 2 * 86400 and format(L["Hace %d días"], floor(hace / 86400)) or format(L["Hace %s"], N.Duracion(hace, true))
		K.Escribir(self.Visto, esYo and L["Ahora"] or cuando)
	end
	function f:Acomodar(w)
		self:SetSize(w, FILA_PJ_H)
		local dw = max(K.AnchoTexto(self.Oro), K.AnchoTexto(self.Visto))
		local tuW = self.Tu:IsShown() and (K.num(self.Tu:GetWidth(), 30) + 8) or 0
		K.Encajar(self.Nombre, w - 28 - dw - 16 - tuW, { "subtitulo", "cuerpo" })
		K.Encajar(self.Linea, w - 28 - dw - 16, { "pequeno" })
	end
	return f
end

local function pintarTodos(x, y, w)
	local lista = Fi.Personajes()
	local yo = clave()
	local total = 0
	for _, p in ipairs(lista) do total = total + (tonumber(p.oro) or 0) end
	-- 1.5.0 (UX): con uno solo, «Tu oro: …» (antes, «entre tus 1 personajes»).
	local arriba = #lista > 1 and format(L["%s entre tus %d personajes"], N.Dinero(total, false), #lista)
		or format(L["Tu oro: %s"], N.Dinero(total, false))
	y = texto(ui.total, arriba, x, y, w, 1) + ESP.m
	for i, p in ipairs(lista) do
		local f = ui.filas[i] or nuevaFilaPj(v.Cuerpo)
		ui.filas[i] = f
		f:Set(p, p.clave == yo)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
		f:Acomodar(w)
		f:Show()
		y = y + FILA_PJ_H + ESP.xs
	end
	for i = #lista + 1, #ui.filas do ui.filas[i]:Hide() end
	-- 1.4.3 (UX-A15): con uno solo, cómo se llena la lista.
	if #lista <= 1 then
		local p = ui.pistaTodos
		p:Set("ic-personajes", nil, L["Entra una vez con cada uno de tus personajes y aparecen aquí, con su oro, su nivel y sus oficios."])
		p:ClearAllPoints()
		p:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -(y + ESP.s))
		y = y + ESP.s + p:Acomodar(w)
		p:Show()
	else
		ui.pistaTodos:Hide()
	end
	return y
end

function Fi.Pintar()
	if not (v and v:IsShown()) then return end
	N.Intentar("inicio.ficha.anotar", Fi.Anotar)
	local m = v.margen or ESP.l
	-- 1.5.0 (UX): el mismo margen a los dos lados (el contenido mide lo útil del
	-- área desplazable; antes sobraban 30 a la derecha).
	local util = v.Desplazable and v.Desplazable.AnchoUtil and v.Desplazable:AnchoUtil() or (K.num(v:GetWidth(), Fi.TAMANO[1]) - 20)
	local ancho = util - 4 - m
	local x, y = m, ESP.m
	ui.vistas:SetValor(vista)
	ui.vistas:ClearAllPoints()
	ui.vistas:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", x, -y)
	y = y + ui.vistas:Acomodar(ancho) + ESP.base
	local yo = vista ~= "todos"
	for _, w in ipairs({ ui.escena, ui.nombre, ui.linea, ui.lugar, ui.xpTitulo, ui.xpTexto, ui.xp, ui.secOficios, ui.secSigue }) do w:SetShown(yo) end
	for _, c in ipairs(ui.cifras) do c:SetShown(yo) end
	for _, f in ipairs(ui.oficios) do f:SetShown(false) end
	for _, f in ipairs(ui.sigue) do f:SetShown(false) end
	for _, f in ipairs(ui.armas or {}) do f:SetShown(false) end
	if ui.secArmas then ui.secArmas:Hide() end
	if ui.faltaArma then ui.faltaArma:Hide() end
	ui.sinOficios:Hide()
	ui.pistaJugado:Hide()
	ui.pistaJugadoIcono:Hide()
	ui.total:SetShown(not yo)
	ui.pistaTodos:Hide()
	for _, f in ipairs(ui.filas) do f:SetShown(false) end
	ui.foto:SetShown(yo)
	if yo then y = pintarYo(x, y, ancho) else y = pintarTodos(x, y, ancho) end
	v:SetAltoContenido(y + ESP.l)
end

function Fi.Abrir(cual)
	if not v then armar() end
	if cual == "todos" or cual == "yo" then vista = cual Fi.RecordarVista(cual) end
	v:Abrir()
	Fi.Pintar()
	-- 1.5.0 (UX): la primera vez, el lobo de la portada de Hoy deja de señalarla.
	if N.Datos("inicio").fichaConocida ~= true then Fi.MarcarConocida() end
	-- 1.4.3 (72): Lya comenta tu ficha («ya casi tienes tu montura»), una vez por tema al día.
	local Ly = rawget(_G, "AlfaLya")
	if vista == "yo" and type(Ly) == "table" and type(Ly.ComentarFicha) == "function" and N.Una then
		N.Una("inicio.ficha.lya", 1.2, function()
			if v and v:IsShown() then
				local ok, e = pcall(Ly.ComentarFicha, Fi.Datos())
				if not ok and geterrorhandler then geterrorhandler()(e) end
			end
		end)
	end
	return v
end

-- «Tomar foto»: el juego sin interfaz un momento, la captura y todo de vuelta.
function Fi.Foto()
	-- 1.4.3 (UX-A12): en combate no se puede, y ahora lo dice (antes no pasaba nada).
	-- 1.4.8 (U26): y la toma al terminar la pelea, si tu ficha sigue abierta.
	if enCombate() then
		N.Imprimir(L["Lo hago en cuanto termine la pelea."])
		N.FueraDeCombate("inicio.foto", function() if v and v:IsShown() then Fi.Foto() end end)
		return false
	end
	N.FueraDeCombate("inicio.foto", function() end)
	if not Screenshot then return false end
	-- Solo la ficha a la vista (Alt+Z del juego no esconde las ventanas de Alfa a medias).
	local otros = {}
	for _, w in ipairs(K.VENTANAS or {}) do
		if w ~= v and w.IsShown and w:IsShown() then otros[#otros + 1] = w w:Hide() end
	end
	if N.Una then
		N.Una("inicio.ficha.foto", 0.2, function()
			pcall(Screenshot)
			N.Una("inicio.ficha.fotoVuelve", 0.6, function() for _, w in ipairs(otros) do w:Show() end end)
		end)
	end
	return true
end

N.Comando("ficha", function(resto)
	resto = type(resto) == "string" and resto:lower() or ""
	if resto:match("^%s*$") then Fi.Abrir() return end
	Fi.Abrir((resto:find("todo") or resto:find("pj") or resto:find("alt")) and "todos" or "yo")
end, L["tu ficha: tu personaje en 3D, tus cifras, tus oficios y todos tus personajes"])

AlfaInicio = type(rawget(_G, "AlfaInicio")) == "table" and rawget(_G, "AlfaInicio") or {}
AlfaInicio.Ficha = function(cual) return Fi.Abrir(cual) end
