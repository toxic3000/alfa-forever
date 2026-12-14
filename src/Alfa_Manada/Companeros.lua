-- Alfa - La Jauría: con quién cazaste (1.4.2). toxic3000 / La Jauría. GPL-3.0.
--
-- «¿Cómo se llamaba el sacerdote de anoche?»: Alfa recuerda a la gente de tus
-- grupos (su nombre, clase, nivel, dónde cazaron, cuándo y cuántas veces) y
-- /alfa companeros abre «Con quién cazaste», lo más reciente primero, con
-- «Invitar» y «Susurrar» a un clic (el susurro abre la caja del chat: lo envías
-- tú). Y cuando alguien con quien ya cazaste te invita a un grupo, un aviso te
-- recuerda quién es («Ya cazaron juntos hace 2 días, en Las Minas de la
-- Muerte»). Tus amigos y tu hermandad no: a esos ya los conoces.
-- Solo lee tu grupo (GROUP_ROSTER_UPDATE, UnitName/UnitClass/UnitLevel; lo
-- secreto no se anota). Nada se envía. Por cuenta (AlfaNucleoDB.manada.
-- companeros), hasta MAX personas y DIAS días. Ajuste manada.companeros (de
-- fábrica, sí).
--
--   Cp.Anotar() -> cuántos ; Cp.Lista() -> { { clave, nombre, clase, claseNombre, nivel, zona, t, veces } }
--   Cp.De(nombre) -> registro | nil ; Cp.Hace(t) -> texto ; Cp.Tarjetas() ; Cp.Olvidar()
--   Cp.AlInvitar(nombre, guid) -> el aviso | nil ; Cp.Abrir() ; Cp.Visible()
--
-- 1.4.3 (67): tus notas y tus estrellas. A cada compañero le pones una nota
-- tuya («buen tanque, paciente») y de 0 a 5 estrellas: clic en su tarjeta (o
-- /alfa companeros nota <nombre> <texto>, /alfa companeros estrellas <nombre>
-- <0-5>). Salen en su tarjeta, en el aviso cuando te invita y quien tiene nota
-- o estrellas no se olvida con los días. Son solo tuyas: nada se envía.
--   Cp.Nota(nombre, texto) ; Cp.Estrellas(nombre, n) ; Cp.TextoEstrellas(n)
--
-- 1.4.3 (69): el aniversario. Alfa anota el día que cazaste por primera vez con
-- alguien (N.Datos("manada").primeraCaza, aunque su registro se olvide) y, el
-- mismo día un año después, te lo recuerda una vez («Hoy hace un año que
-- cazaste por primera vez con Ana») con «Susurrar».
--   Cp.Aniversarios(fecha) -> { { nombre, destino, anios } } ; Cp.DecirAniversarios()
--
-- 1.7.7 (14): «Cazaron juntos», al pasar el ratón. En el cuadro de alguien con quien ya cazaste, una línea:
-- «Cazaron juntos hace 3 días (2 veces)», con tus estrellas y tu nota. No sale para tu grupo de ahora, tus
-- amigos ni tu hermandad, ni en pelea, ni dentro de una instancia, ni con un nombre secreto.
--   Cp.AlCuadro(cuadro, unidad) -> texto | nil      Cp.LineaDe(nombre) -> texto | nil

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local U, L, ID = M.U, M.L, M.ID

local Cp = {}
M.Companeros = Cp

local type, pcall, format, ipairs, pairs, sort, floor, max = type, pcall, string.format, ipairs, pairs, table.sort, math.floor, math.max

local MAX = 100
local DIAS = 60
local MAX_NOTA = 60       -- (1.4.3) letras de una nota
local MAX_PRIMERAS = 300  -- (1.4.3) primeras cazas que se recuerdan
local ESTRELLA = "|TInterface\\AddOns\\Alfa\\Media\\Map\\icon-rare:12:12|t"

N.Fabrica(ID, { companeros = true })

local function on() return N.Get(ID, "companeros") ~= false end
local secreto = N.Secreto
local function texto(v) return type(v) == "string" and not secreto(v) and v ~= "" and v or nil end
local function hoy() return time and time() or 0 end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b = pcall(fn, ...)
	if not ok then return nil end
	return U.Leer(a), U.Leer(b)
end

local function datos()
	local d = N.Datos(ID)
	d.companeros = type(d.companeros) == "table" and d.companeros or {}
	return d.companeros
end

---------------------------------------------------------------------------
-- Anotar a tu grupo
---------------------------------------------------------------------------
local enGrupo = {} -- quién estaba en el grupo la vez pasada: «veces» sube al llegar

local function lugar()
	if N.SiJuego(rawget(_G, "IsInInstance")) then
		local nombre = llamar(rawget(_G, "GetInstanceInfo"))
		if texto(nombre) then return nombre end
	end
	return texto((llamar(rawget(_G, "GetRealZoneText")))) or texto((llamar(rawget(_G, "GetZoneText"))))
end

local function unidades()
	local out = {}
	if N.SiJuego(rawget(_G, "IsInRaid")) then
		for i = 1, 40 do out[#out + 1] = "raid" .. i end
	else
		for i = 1, 4 do out[#out + 1] = "party" .. i end
	end
	return out
end

-- (1.4.3) A quien le pusiste nota o estrellas no se le olvida con los días.
local function tuyo(x) return type(x) == "table" and ((x.nota ~= nil and x.nota ~= "") or (tonumber(x.estrellas) or 0) > 0) end

local function podar()
	local d = datos()
	local limite = hoy() - DIAS * 86400
	local lista = {}
	for c, x in pairs(d) do
		if type(x) ~= "table" or ((x.t or 0) < limite and not tuyo(x)) then d[c] = nil else lista[#lista + 1] = c end
	end
	if #lista > MAX then
		sort(lista, function(a, b)
			if tuyo(d[a]) ~= tuyo(d[b]) then return tuyo(d[a]) end
			return (d[a].t or 0) > (d[b].t or 0)
		end)
		for i = MAX + 1, #lista do d[lista[i]] = nil end
	end
end
Cp.Podar = podar

function Cp.Anotar()
	if not on() then enGrupo = {} return 0 end
	if not N.SiJuego(rawget(_G, "IsInGroup")) then enGrupo = {} return 0 end
	local d = datos()
	local donde = lugar()
	local ahora = hoy()
	local vistos, n = {}, 0
	for _, u in ipairs(unidades()) do
		if N.SiJuego(rawget(_G, "UnitExists"), u) and N.SiJuego(rawget(_G, "UnitIsPlayer"), u) and not N.SiJuego(rawget(_G, "UnitIsUnit"), u, "player") then
			local nombre, reino = llamar(rawget(_G, "UnitName"), u)
			nombre, reino = texto(nombre), texto(reino)
			if nombre then
				if reino then nombre = nombre .. "-" .. reino end
				local c = U.Clave(nombre)
				if c then
					local claseNombre, clase = llamar(rawget(_G, "UnitClass"), u)
					local nivel = N.LeerNumero((llamar(rawget(_G, "UnitLevel"), u)))
					local x = type(d[c]) == "table" and d[c] or { veces = 0 }
					if not enGrupo[c] then x.veces = (x.veces or 0) + 1 end
					Cp.AnotarPrimera(c, nombre, ahora)
					x.nombre = U.Mostrar(nombre)
					x.destino = U.Destino(nombre) or nombre
					x.clase = texto(clase) or x.clase
					x.claseNombre = texto(claseNombre) or x.claseNombre
					if nivel and nivel > 0 then x.nivel = nivel end
					x.zona = donde or x.zona
					x.t = ahora
					d[c] = x
					vistos[c] = true
					n = n + 1
				end
			end
		end
	end
	enGrupo = vistos
	podar()
	return n
end

function Cp.Lista()
	local out = {}
	for c, x in pairs(datos()) do
		if type(x) == "table" then
			out[#out + 1] = { clave = c, nombre = x.nombre or c, destino = x.destino or x.nombre or c, clase = x.clase,
				claseNombre = x.claseNombre, nivel = x.nivel, zona = x.zona, t = x.t or 0, veces = x.veces or 1,
				nota = x.nota, estrellas = tonumber(x.estrellas) or 0 }
		end
	end
	sort(out, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.nombre < b.nombre end)
	return out
end

function Cp.De(nombre)
	local c = U.Clave(nombre)
	local x = c and datos()[c]
	return type(x) == "table" and x or nil
end

---------------------------------------------------------------------------
-- 1.4.3 (67): tus notas y tus estrellas
---------------------------------------------------------------------------
function Cp.TextoEstrellas(n)
	n = math.max(0, math.min(5, floor(tonumber(n) or 0)))
	return n > 0 and string.rep(ESTRELLA, n) or ""
end

local function registro(nombre, crear)
	local c = U.Clave(nombre)
	if not c then return nil end
	local d = datos()
	if type(d[c]) ~= "table" then
		if not crear then return nil end
		d[c] = { veces = 0, nombre = U.Mostrar(nombre), destino = U.Destino(nombre) or nombre, t = hoy() }
	end
	return d[c], c
end

function Cp.Nota(nombre, nota)
	if type(nota) == "string" then
		if N.Secreto(nota) then return false end
		nota = U.Cortar((nota:gsub("[|\n\r]", ""):gsub("^%s+", ""):gsub("%s+$", "")), MAX_NOTA)
	end
	local x = registro(nombre, true)
	if not x then return false end
	x.nota = (type(nota) == "string" and nota ~= "") and nota or nil
	if Cp.Visible() then Cp.Llenar() end
	return true
end

function Cp.Estrellas(nombre, n)
	n = tonumber(n)
	if not n then return false end
	local x = registro(nombre, true)
	if not x then return false end
	n = math.max(0, math.min(5, floor(n)))
	x.estrellas = n > 0 and n or nil
	if Cp.Visible() then Cp.Llenar() end
	return true
end

---------------------------------------------------------------------------
-- 1.4.3 (69): el aniversario de la primera caza juntos
---------------------------------------------------------------------------
local function primeras()
	local d = N.Datos(ID)
	d.primeraCaza = type(d.primeraCaza) == "table" and d.primeraCaza or {}
	return d.primeraCaza
end

function Cp.AnotarPrimera(c, nombre, t)
	local p = primeras()
	if p[c] then return false end
	local n = 0
	for k, x in pairs(p) do
		-- Lo de hace más de dos años ya no se festeja: deja su lugar.
		if type(x) ~= "table" or (t - (tonumber(x.t) or 0)) > 2 * 366 * 86400 then p[k] = nil else n = n + 1 end
	end
	if n >= MAX_PRIMERAS then return false end
	p[c] = { nombre = U.Mostrar(nombre), destino = U.Destino(nombre) or nombre, t = t }
	return true
end

-- Quiénes cumplen hoy (o en `fecha`, { year, month, day }) años de su primera caza contigo.
function Cp.Aniversarios(fecha)
	local out = {}
	if not fecha then
		local ok, f = pcall(date, "*t", hoy())
		fecha = ok and f or nil
	end
	if type(fecha) ~= "table" then return out end
	for _, x in pairs(primeras()) do
		local ok, f = pcall(date, "*t", tonumber(x.t) or 0)
		if ok and type(f) == "table" and f.month == fecha.month and f.day == fecha.day and fecha.year > f.year then
			out[#out + 1] = { nombre = x.nombre, destino = x.destino, anios = fecha.year - f.year }
		end
	end
	sort(out, function(a, b) return U.Plegar(a.nombre or "") < U.Plegar(b.nombre or "") end)
	return out
end

function Cp.DecirAniversarios()
	if not on() then return nil end
	local d = N.Datos(ID)
	local ok, f = pcall(date, "%Y-%m-%d", hoy())
	local dia = ok and f or "?"
	if d.aniversarioDicho == dia then return nil end
	local lista = Cp.Aniversarios()
	if #lista == 0 then return nil end
	d.aniversarioDicho = dia
	local x = lista[1]
	local texto
	if #lista == 1 then
		texto = x.anios == 1 and format(L["Hoy hace un año que cazaste por primera vez con %s."], x.nombre)
			or format(L["Hoy hace %d años que cazaste por primera vez con %s."], x.anios, x.nombre)
	else
		local nombres = {}
		for _, y in ipairs(lista) do nombres[#nombres + 1] = y.nombre end
		texto = format(L["Hoy es el aniversario de tu primera caza con %s."], table.concat(nombres, ", "))
	end
	return U.Aviso({ titulo = L["Aniversario de la manada"], texto = texto, lobo = "aullando", duracion = 20, prioridad = 3,
		accion = { texto = format(L["Susurrar a %s"], x.nombre), alClic = function() U.Susurrar(x.destino, "") end } }) or true
end

-- 1.4.3 (UX-B1): quien tiene tu nota o tus estrellas se queda (salvo todo = true);
-- devuelve cuántos se olvidaron.
function Cp.Olvidar(todo)
	local d, n = datos(), 0
	for c, x in pairs(d) do
		if todo or not tuyo(x) then d[c] = nil n = n + 1 end
	end
	enGrupo = {}
	if Cp.Visible() then Cp.Llenar() end
	return n
end

-- 1.4.3 (UX-B1): «Olvidar a todos» pregunta antes y dice qué se queda.
function Cp.PedirOlvidar()
	local quedan = 0
	for _, x in pairs(datos()) do if tuyo(x) then quedan = quedan + 1 end end
	K.Dialogo({ titulo = L["¿Olvidar a tus compañeros de caza?"], peligro = true, aceptar = L["Olvidar"],
		texto = quedan > 0 and N.Plural(quedan, L["Se borran de esta lista. Se queda %d con tu nota o tus estrellas."],
			L["Se borran de esta lista. Se quedan %d con tu nota o tus estrellas."])
			or L["Se borran de esta lista. Alfa vuelve a anotarlos en tu próximo grupo."],
		alAceptar = function() Cp.Olvidar() end })
end

---------------------------------------------------------------------------
-- 1.4.3 (UX-B2): buscar y ordenar (el orden se recuerda)
---------------------------------------------------------------------------
Cp.ORDENES = { "reciente", "veces", "estrellas" }
function Cp.Orden()
	local o = N.Datos(ID).companerosOrden
	for _, v in ipairs(Cp.ORDENES) do if v == o then return o end end
	return "reciente"
end
function Cp.SetOrden(o)
	N.Datos(ID).companerosOrden = o
	if Cp.Visible() then Cp.Llenar() end
end
local buscado = ""
function Cp.Buscar(t)
	buscado = type(t) == "string" and t or ""
	local b = Cp.ui and Cp.ui.buscador
	if b and b:Texto() ~= buscado then b:SetTexto(buscado, true) end
	if Cp.Visible() then Cp.Llenar() end
end
local function plegar(t) return U.Plegar and U.Plegar(t or "") or string.lower(t or "") end
-- Lista ya filtrada y ordenada: texto en nombre, clase, zona o nota.
function Cp.Filtrada(texto, orden)
	local lista = Cp.Lista()
	texto = plegar(strtrim and strtrim(texto or "") or (texto or ""))
	if texto ~= "" then
		local out = {}
		for _, x in ipairs(lista) do
			local hay = plegar(x.nombre):find(texto, 1, true) or plegar(x.claseNombre):find(texto, 1, true)
				or plegar(x.zona):find(texto, 1, true) or plegar(x.nota):find(texto, 1, true)
			if hay then out[#out + 1] = x end
		end
		lista = out
	end
	orden = orden or "reciente"
	if orden == "veces" then
		sort(lista, function(a, b) if a.veces ~= b.veces then return a.veces > b.veces end return a.t > b.t end)
	elseif orden == "estrellas" then
		sort(lista, function(a, b)
			if a.estrellas ~= b.estrellas then return a.estrellas > b.estrellas end
			if (a.nota ~= nil) ~= (b.nota ~= nil) then return a.nota ~= nil end
			return a.t > b.t
		end)
	end
	return lista
end

function Cp.Hace(t)
	local s = max(0, hoy() - (tonumber(t) or 0))
	if s < 3600 then return L["hace un rato"] end
	if s < 86400 then return N.Plural(floor(s / 3600), L["hace %d hora"], L["hace %d horas"]) end
	return N.Plural(floor(s / 86400), L["hace %d día"], L["hace %d días"])
end

---------------------------------------------------------------------------
-- Te invita alguien con quien ya cazaste
---------------------------------------------------------------------------
local function conocido(guid)
	guid = texto(guid)
	if not guid then return false end
	local F = rawget(_G, "C_FriendList")
	if type(F) == "table" and N.SiJuego(F.IsFriend, guid) then return true end
	return N.SiJuego(rawget(_G, "IsGuildMember"), guid)
end

function Cp.AlInvitar(nombre, guid)
	if not on() then return nil end
	nombre = texto(nombre)
	if not nombre or conocido(guid) then return nil end
	local x = Cp.De(nombre)
	if not x then return nil end
	local partes = { Cp.Hace(x.t) }
	if x.zona then partes[1] = format(L["%s, en %s"], partes[1], x.zona) end
	local veces = (x.veces or 1) > 1 and (" " .. format(L["(%d veces)"], x.veces)) or ""
	-- 1.4.3 (67): tu nota y tus estrellas.
	local tuya = ""
	if x.nota then tuya = " " .. format(L["Tu nota: «%s»."], x.nota) end
	local est = Cp.TextoEstrellas(x.estrellas)
	return U.Aviso({
		titulo = format(L["Te invita %s"], x.nombre or U.Mostrar(nombre)) .. (est ~= "" and (" " .. est) or ""),
		texto = format(L["Ya cazaron juntos: %s."], partes[1]) .. veces .. tuya,
		icono = "ic-manada", duracion = 15, prioridad = 2,
	})
end

---------------------------------------------------------------------------
-- 1.7.7 (14): «Cazaron juntos», en el cuadro del jugador
---------------------------------------------------------------------------
function Cp.LineaDe(nombre)
	local x = Cp.De(nombre)
	if not x then return nil end
	local t = format(L["Cazaron juntos %s"], Cp.Hace(x.t))
	if (x.veces or 1) > 1 then t = t .. " " .. format(L["(%d veces)"], x.veces) end
	local est = Cp.TextoEstrellas(x.estrellas)
	if est ~= "" then t = t .. "  " .. est end
	if x.nota then t = t .. "  \194\183  «" .. x.nota .. "»" end
	return t
end

local function siUnidad(fn, u) return N.SiJuego(rawget(_G, fn), u) end

function Cp.AlCuadro(tooltip, unit)
	if not on() or type(unit) ~= "string" or secreto(unit) then return nil end
	if N.SiJuego(rawget(_G, "InCombatLockdown")) or N.SiJuego(rawget(_G, "IsInInstance")) then return nil end
	if not siUnidad("UnitIsPlayer", unit) or N.SiJuego(rawget(_G, "UnitIsUnit"), unit, "player") then return nil end
	-- (tu grupo de ahora: del juego, no de lo anotado, que llega 3 s después)
	if siUnidad("UnitInParty", unit) or siUnidad("UnitInRaid", unit) then return nil end
	local guid = llamar(rawget(_G, "UnitGUID"), unit)
	if conocido(guid) then return nil end
	local nombre, reino = llamar(rawget(_G, "UnitName"), unit)
	nombre, reino = texto(nombre), texto(reino)
	if not nombre then return nil end
	local t = Cp.LineaDe(reino and (nombre .. "-" .. reino) or nombre)
	if not t then return nil end
	N.AgregarTexto(tooltip, t, 0.55, 0.88, 0.31, true) -- (envuelta: con nota llega a ~110 letras y no ensancha el cuadro)
	return t
end

if type(N.LineasUnidad) == "function" then
	N.LineasUnidad(ADDON .. ":companeros", function(tooltip, unit) pcall(Cp.AlCuadro, tooltip, unit) end)
end

---------------------------------------------------------------------------
-- La ventana «Con quién cazaste» (/alfa companeros)
---------------------------------------------------------------------------
local v, ui = nil, {}
Cp.ui = ui -- (para el banco)
Cp.ui = ui

local function colorClase(clase)
	local T = N.Kit
	if clase and T and T.ColorClase then
		local r, g, b = T.ColorClase(clase)
		if r then return format("|cff%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5)) end
	end
	return ""
end

function Cp.Tarjetas(texto, orden)
	local out = {}
	for _, x in ipairs((texto or orden) and Cp.Filtrada(texto, orden) or Cp.Lista()) do
		local partes = {}
		if x.claseNombre and x.nivel then partes[#partes + 1] = format("%s %d", x.claseNombre, x.nivel)
		elseif x.claseNombre then partes[#partes + 1] = x.claseNombre end
		if x.zona then partes[#partes + 1] = x.zona end
		partes[#partes + 1] = Cp.Hace(x.t)
		local destino = x.destino
		local color = colorClase(x.clase)
		local est = Cp.TextoEstrellas(x.estrellas)
		local nombre = x.nombre
		out[#out + 1] = { variante = "compacta", icono = "ic-manada", tono = (x.nota or x.estrellas > 0) and "acento" or "neutro",
			titulo = (color ~= "" and (color .. x.nombre .. "|r") or x.nombre) .. (est ~= "" and ("  " .. est) or ""), uso = L["La Jauría"],
			texto = table.concat(partes, "  \194\183  ") .. (x.nota and ("\n«" .. x.nota .. "»") or ""),
			alClic = function() Cp.Elegir(nombre) end, ayuda = L["Clic: tu nota y tus estrellas para esta persona."],
			valor = x.veces > 1 and format(L["%d veces"], x.veces) or nil,
			accion = { texto = L["Invitar"], alClic = function() U.Invitar(destino) end },
			secundaria = { texto = L["Susurrar"], alClic = function() U.Susurrar(destino) end } }
	end
	return out
end

-- 1.4.3 (67): el cuadro de tu nota y tus estrellas, arriba de la lista.
local elegido -- nombre
function Cp.Elegir(nombre)
	elegido = nombre
	if ui.nota then
		local x = Cp.De(nombre)
		ui.nota.Campo:SetText(x and x.nota or "")
		ui.nota.Estrellas:SetValor(x and (tonumber(x.estrellas) or 0) or 0)
	end
	if Cp.Visible() then Cp.Llenar() end
end
function Cp.Elegido() return elegido end

local function cuadroNota(padre)
	local b = CreateFrame("Frame", nil, padre)
	b.caja = K.Caja(b, { fondo = "panel", borde = "linea", corte = K.CORTE.panel })
	b.Titulo = K.Texto(b, "subtitulo", "texto")
	b.Ayuda = K.Texto(b, "nota", "textoTenue")
	local c = CreateFrame("Frame", nil, b)
	c:SetHeight(K.ALTO.control)
	c.caja = K.Caja(c, { fondo = "hundido", borde = "lineaFuerte", corte = K.CORTE.control })
	local e = CreateFrame("EditBox", nil, c)
	b.Campo, b.Marco = e, c
	e:SetAutoFocus(false)
	e:SetMaxLetters(MAX_NOTA * 2)
	e:SetPoint("LEFT", c, "LEFT", K.ESP.m, 0)
	e:SetPoint("RIGHT", c, "RIGHT", -K.ESP.m, 0)
	e:SetHeight(K.ALTO.control - 4)
	K.Pintar(e, function(x) K.FuenteSegura(x, K.Cara("medium"), K.Tamano("cuerpo"), "") x:SetTextColor(K.Color("texto")) end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	local function guardar()
		if not elegido then return end
		Cp.Nota(elegido, e:GetText() or "")
		Cp.Estrellas(elegido, b.Estrellas:Valor() or 0)
		e:ClearFocus()
		U.Decir(format(L["Guardé tu nota de %s."], U.Mostrar(elegido)))
	end
	e:SetScript("OnEnterPressed", guardar)
	c:EnableMouse(true)
	c:SetScript("OnMouseDown", function() e:SetFocus() end)
	local op = { { valor = 0, texto = L["Sin estrellas"] } }
	for i = 1, 5 do op[#op + 1] = { valor = i, texto = tostring(i) } end
	b.Estrellas = K.Segmentos(b, { opciones = op, valor = 0, estilo = "segmentos" })
	b.Estrellas:SetOpciones(op)
	b.Estrellas:SetValor(0)
	b.Guardar = K.Boton(b, L["Guardar"], guardar, { tipo = "primario" })
	b.Cerrar = K.Boton(b, L["Listo"], function() elegido = nil Cp.Llenar() end, { tipo = "secundario" })
	function b:Acomodar(ancho)
		self:SetWidth(ancho)
		local pad = K.ESP.base
		local w = ancho - 2 * pad
		K.Escribir(self.Titulo, elegido and format(L["Tu nota de %s"], U.Mostrar(elegido)) or "")
		K.Escribir(self.Ayuda, L["Solo la ves tú. Las estrellas también: de 0 a 5."])
		self.Titulo:ClearAllPoints() self.Titulo:SetPoint("TOPLEFT", self, "TOPLEFT", pad, -pad)
		local y = pad + K.Parrafo(self.Titulo, w, 2) + 4
		self.Ayuda:ClearAllPoints() self.Ayuda:SetPoint("TOPLEFT", self, "TOPLEFT", pad, -y)
		y = y + K.Parrafo(self.Ayuda, w, 2) + K.ESP.s
		self.Marco:ClearAllPoints() self.Marco:SetPoint("TOPLEFT", self, "TOPLEFT", pad, -y)
		self.Marco:SetWidth(w)
		y = y + K.ALTO.control + K.ESP.s
		local hs = self.Estrellas:Acomodar(w)
		self.Estrellas:ClearAllPoints() self.Estrellas:SetPoint("TOPLEFT", self, "TOPLEFT", pad, -y)
		y = y + K.num(hs, K.ALTO.control) + K.ESP.s
		self.Guardar:ClearAllPoints() self.Guardar:SetPoint("TOPLEFT", self, "TOPLEFT", pad, -y)
		self.Cerrar:ClearAllPoints() self.Cerrar:SetPoint("LEFT", self.Guardar, "RIGHT", K.ESP.s, 0)
		y = y + K.num(self.Guardar:GetHeight(), K.ALTO.boton) + pad
		self:SetHeight(y)
		return y
	end
	return b
end

-- 1.4.3 (UX-B2): el buscador y el orden, en una fila.
local function barraBuscar(padre)
	local b = CreateFrame("Frame", nil, padre)
	ui.buscador = K.Buscador(b, { ayuda = L["Buscar por nombre, clase o zona"], alCambiar = function(t) Cp.Buscar(t) end })
	b.Orden = K.Segmentos(b, { estilo = "segmentos", valor = Cp.Orden(), opciones = {
		{ valor = "reciente", texto = L["Recientes"] }, { valor = "veces", texto = L["Más veces"] },
		{ valor = "estrellas", texto = L["Estrellas"] } }, alCambiar = function(o) Cp.SetOrden(o) end })
	function b:Acomodar(ancho)
		self:SetWidth(ancho)
		self.Orden:SetValor(Cp.Orden())
		local sh, sw = self.Orden:Acomodar(ancho)
		sh, sw = K.num(sh, K.ALTO.control), K.num(sw, 200)
		local h
		if ancho - sw - K.ESP.s < 180 then
			ui.buscador:ClearAllPoints() ui.buscador:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0) ui.buscador:SetWidth(ancho)
			self.Orden:ClearAllPoints() self.Orden:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(K.ALTO.control + K.ESP.s))
			h = K.ALTO.control + K.ESP.s + sh
		else
			ui.buscador:ClearAllPoints() ui.buscador:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0) ui.buscador:SetWidth(ancho - sw - K.ESP.s)
			self.Orden:ClearAllPoints() self.Orden:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -floor((K.ALTO.control - sh) / 2))
			h = K.ALTO.control
		end
		self:SetHeight(h)
		return h
	end
	return b
end

local function llenar()
	if not (v and v:IsShown()) then return end
	local total = #Cp.Lista()
	local lista = Cp.Tarjetas(buscado, Cp.Orden())
	local hay = #lista > 0
	local buscando = buscado ~= "" and total > 0
	K.Mostrar(ui.nota, elegido ~= nil)
	-- 1.4.3 (UX-B2): buscar y ordenar, solo si hay a quién.
	K.Mostrar(ui.barra, total > 1)
	if buscando and not hay then
		ui.vacio:Set({ lobo = "vacio", titulo = L["Nadie con ese nombre"], texto = L["Busca por nombre, clase, zona o por tu nota."],
			accion = { texto = L["Borrar la búsqueda"], icono = "ic-cerrar", alClic = function() ui.buscador:SetTexto("") end } })
	else
	ui.vacio:Set({ lobo = "dormido", titulo = on() and L["Todavía no cazas con nadie"] or L["Está apagado"],
		texto = on() and L["Cuando estés en un grupo, aquí quedan tus compañeros para volver a invitarlos."]
			or L["Préndelo en Ajustes > La Jauría para que Alfa recuerde a la gente de tus grupos."],
		accion = on() and { texto = L["Ver el tablón de la manada"], alClic = function() N.Abrir(ID) end }
			or { texto = L["Prenderlo"], alClic = function() Cp.Prender() end } })
	end
	-- 1.4.7 (U61): apagado, «Prenderlo» sale también si ya recordabas a alguien
	-- (antes la lista lo tapaba y no se sabía que ya no anotaba a nadie).
	K.Mostrar(ui.vacio, not hay or not on())
	ui.sec:Set(L["Tus compañeros de caza"], { cuenta = hay and N.Plural(#lista, L["%d persona"], L["%d personas"]) or nil,
		enlace = (hay and not buscando) and { texto = L["Olvidar a todos"], alClic = function() Cp.PedirOlvidar() end } or nil })
	K.Mostrar(ui.sec, hay)
	ui.lista:Llenar(lista)
	K.Mostrar(ui.lista, hay)
	local h = ui.pila:Acomodar(v:AnchoCuerpo())
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	v:SetAltoContenido(h + 2 * v.margen)
end
Cp.Llenar = llenar

-- 1.4.7 (U61): «Prenderlo» anota ya a tu grupo de ahora (antes esperaba al
-- siguiente cambio del grupo y la ventana seguía vacía).
function Cp.Prender()
	N.Set(ID, "companeros", true)
	pcall(Cp.Anotar)
	llenar()
	return on()
end

function Cp.Abrir()
	if N.Permitido and not N.Permitido() then return false end
	Cp.Anotar()
	if not v then
		v = K.Ventana({ nombre = "AlfaManadaCompaneros", titulo = L["Con quién cazaste"],
			subtitulo = L["La gente de tus últimos grupos, para volver a cazar juntos"],
			icono = "ic-manada", ancho = 620, alto = 520, desplazar = true })
		v.alAcomodar = llenar
		local p = K.Pila(v.Cuerpo, { espacio = K.ESP.base })
		ui.pila = p
		ui.nota = p:Agregar(cuadroNota(p)) -- 1.4.3 (67)
		ui.barra = p:Agregar(barraBuscar(p)) -- 1.4.3 (UX-B2)
		ui.vacio = p:Agregar(K.Vacio(p, { lobo = "dormido", titulo = "" }))
		ui.sec = p:Agregar(K.Seccion(p, ""))
		ui.lista = p:Agregar(K.Rejilla(p, { min = 420, gap = K.ESP.xs, variante = "compacta" }), { espacio = K.ESP.s })
	end
	v:Abrir()
	llenar()
	return true
end
function Cp.Visible() return v ~= nil and v:IsShown() end
function Cp.Ventana() return v end

---------------------------------------------------------------------------
-- Cuándo
---------------------------------------------------------------------------
N.Evento("GROUP_ROSTER_UPDATE", function()
	if on() then N.Una("manada.companeros", 3, function() pcall(Cp.Anotar) end) end
end)
N.Evento("PARTY_INVITE_REQUEST", function(_, nombre, ...)
	local guid = select(7, ...)
	pcall(Cp.AlInvitar, nombre, guid)
end)

AlfaManada = type(AlfaManada) == "table" and AlfaManada or {}
AlfaManada.Companeros = function() return Cp.Abrir() end

N.Comando("companeros", function(rest)
	-- 1.4.3 (67): /alfa companeros nota <nombre> <texto> | estrellas <nombre> <0-5>
	rest = tostring(rest or "")
	local que, nombre, resto = rest:match("^%s*(%S+)%s+(%S+)%s*(.-)%s*$")
	que = que and U.Plegar(que)
	if que == "nota" and nombre then
		if Cp.Nota(nombre, resto) then U.Decir(format(L["Guardé tu nota de %s."], U.Mostrar(nombre))) end
		return
	elseif que == "estrellas" and nombre and tonumber(resto) then
		if Cp.Estrellas(nombre, resto) then U.Decir(format(L["Guardé tu nota de %s."], U.Mostrar(nombre))) end
		return
	end
	Cp.Abrir()
end, L["con quién cazaste: la gente de tus últimos grupos, para invitarla otra vez"])

-- 1.4.3 (69): el aniversario, al rato de entrar (una vez al día).
N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial)
	if inicial then N.Una("manada.aniversario", 50, function() pcall(Cp.DecirAniversarios) end) end
end)
