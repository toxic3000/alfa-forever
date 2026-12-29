-- Alfa - Combate: la rotación también defiende (1.9.7, punto 4). toxic3000 / La Jauría. GPL-3.0.
--
-- Con dos o tres encima, lo que te saca vivo va antes que el daño: sale en el mismo ícono de la rotación, con la marca
-- «Defensa» y el borde azul. Aquí están las defensas de cada clase; se suman a sus listas (Prioridades.lua) justo después
-- de lo que corta un hechizo. Todo lo demás (rango que sabes, recarga, recurso, actitud) lo decide Prioridad.lua, como
-- con cualquier habilidad: una defensa que no se puede usar ya no sale, ni en gris.
-- Condiciones nuevas (las lee Prioridad.lua):
--   defensa = true     es de aguantar, no de pegar
--   encima = n         n o más enemigos te están pegando a ti (P.Encima: su amenaza dice que eres su blanco). Si el juego da
--                      la amenaza en secreto, no se sabe y no sale.
--   mundo = true       solo a solas y fuera de mazmorras: lo que asusta trae a otros
--   noTanque = true    no si vas de tanque en grupo: ahí lo normal es que te peguen varios
--   hace = s           no si la lanzaste hace menos de s segundos, a quien sea (los gritos alcanzan a todos)
--   tras = { ids }, trasS = s     no si acabas de usar una de esas (no se gastan dos juntas)
--   huye = true        tu objetivo estuvo a tu alcance y se alejó (P.SeAleja)
-- Las habilidades son las que Alfa ya explica o pone en barra (Lya/Clase.lua, Comodidades/Formas.lua, Builds). Su actitud,
-- costo y recarga salen de las tablas del juego instalado (1.60.1.71346): Represalias pide actitud de batalla y no cuesta;
-- Muro de escudo, defensiva y escudo; Grito intimidador, 25 de ira en cualquiera.
--
--   Df.EsTanque() -> ¿vas de tanque en grupo?  Df.Escudo() -> true | false | nil
--   Df.EMERGENCIA[clase] = { { id, noTanque, mundo, sinBuff }, ... }   lo que queda con la vida baja y sin poción (VidaBaja.lua)
--   Df.Salio(que, nombre)  Df.Lanzo(nombre)  Df.Datos()      cuántas veces salió y la usaste (/alfa confirmar)

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local Df = {}
M.Defensas = Df

local type, pairs, ipairs, rawget, insert = type, pairs, ipairs, rawget, table.insert

local function e(id, porque, o)
	o.id, o.porque, o.defensa, o.soloCombate, o.sinObjetivo = id, porque, true, true, true
	return o
end

local REPRESALIAS, INTIMIDADOR = 20230, 5246
local CONTENCION, ALMA = { 25771 }, { 17, 6788 } -- lo que impide otra protección al paladín y otro escudo al sacerdote
local ASUSTA = L["Te pegan varios: asústalos y respira. Solo a solas: pueden correr y traer a otros."]

Df.LISTA = {
	WARRIOR = {
		e(REPRESALIAS, L["Te pegan tres o más: devuelves cada golpe que recibes de frente."], { encima = 3, noTanque = true, tras = { INTIMIDADOR }, trasS = 8 }),
		e(871, L["Te pegan tres o más: recibes mucho menos daño un rato."], { encima = 3, noTanque = true, tras = { REPRESALIAS, INTIMIDADOR }, trasS = 15 }),
		e(INTIMIDADOR, ASUSTA, { encima = 3, mundo = true, tras = { REPRESALIAS, 871 }, trasS = 15 }),
		e(1160, L["Te pegan varios: con el grito, todos pegan menos."], { encima = 2, hace = 25 }),
		e(6343, L["Te pegan varios: los golpea a todos y atacan más lento."], { encima = 2, sinDebuff = true, cada = 26, hace = 10 }),
	},
	ROGUE = { e(5277, L["Te pegan varios: esquivas casi todo unos segundos."], { encima = 2 }) },
	MAGE = { e(122, L["Te pegan varios: congélalos en su lugar y aléjate."], { encima = 2 }) },
	WARLOCK = { e(5484, ASUSTA, { encima = 2, mundo = true }) },
	PRIEST = { e(8122, ASUSTA, { encima = 2, mundo = true }) },
	HUNTER = { e(19263, L["Te pegan varios: esquivas y paras mucho más unos segundos."], { encima = 2 }) },
	PALADIN = { e(498, L["Te pegan tres o más: unos segundos sin recibir daño, sin poder atacar. Cúrate."], { encima = 3, noTanque = true, sinBuff = CONTENCION }) },
	SHAMAN = { e(5730, L["Te pegan varios: el tótem se lleva los golpes un rato."], { encima = 2, noTanque = true }) },
	DRUID = { e(22812, L["Te pegan varios: tu piel de corteza aguanta más golpes."], { encima = 2 }) },
}

-- Alcanzar a quien se aleja (en actitud rabiosa; desde otra, Actitud.lua).
local ALCANZA = { id = 20252, porque = L["El enemigo se aleja: alcánzalo y atúrdelo."], huye = true, soloCombate = true, recarga = true,
	tras = { INTIMIDADOR }, trasS = 10 }

Df.EMERGENCIA = {
	WARRIOR = { { id = 12975 }, { id = 871 }, { id = REPRESALIAS, noTanque = true }, { id = INTIMIDADOR, mundo = true } },
	ROGUE = { { id = 5277 }, { id = 1856, noTanque = true } },
	MAGE = { { id = 122 } },
	WARLOCK = { { id = 5484, mundo = true } },
	PRIEST = { { id = 17, sinBuff = ALMA }, { id = 8122, mundo = true } },
	HUNTER = { { id = 19263 }, { id = 5384 } },
	PALADIN = { { id = 633 }, { id = 642, noTanque = true, sinBuff = CONTENCION }, { id = 498, noTanque = true, sinBuff = CONTENCION } },
	SHAMAN = { { id = 5730 } },
	DRUID = { { id = 22812 }, { id = 22842 } },
}

-- Después de lo que corta un hechizo, si va al principio de la lista; si no, lo primero.
local function lugar(lista)
	local ultimo = 0
	for i = 1, 8 do if lista[i] and lista[i].corta then ultimo = i end end
	return ultimo + 1
end
for clase, ramas in pairs(M.PRIORIDADES) do
	for _, r in ipairs(ramas) do
		local i = lugar(r.lista)
		if clase == "WARRIOR" then insert(r.lista, i, ALCANZA) end
		for k = #(Df.LISTA[clase] or {}), 1, -1 do insert(r.lista, i, Df.LISTA[clase][k]) end
	end
end

---------------------------------------------------------------------------
-- Tu papel y tu escudo
---------------------------------------------------------------------------
-- A solas nadie va de tanque: con tres encima también te conviene salir vivo. En grupo, lo que elegiste («Voy de tanque»,
-- Alfa_Mazmorras/Papel.lua); sin ese módulo, tu actitud (Amenaza.lua).
function Df.EsTanque()
	if not M.EnGrupo() then return false end
	local Mz = rawget(_G, "AlfaMazmorras")
	local p = type(Mz) == "table" and M.Llamar(Mz.Papel) or nil
	if p == nil and M.Amenaza then p = M.Amenaza.Papel() end
	return p == "tanque"
end

function Df.Escudo()
	local id = M.Llamar(rawget(_G, "GetInventoryItemID"), "player", 17)
	if M.Secreto(id) then return nil end
	if id == nil then return false end
	local CI = rawget(_G, "C_Item")
	local _, _, _, donde = M.Llamar(type(CI) == "table" and CI.GetItemInfoInstant or nil, id)
	donde = M.Legible(donde)
	if type(donde) ~= "string" then return nil end
	return donde == "INVTYPE_SHIELD"
end

---------------------------------------------------------------------------
-- ¿Sirvió? Cuántas veces salió cada ayuda y cuántas la usaste (solo en tu PC)
---------------------------------------------------------------------------
Df.PLAZO = 8 -- s para contar que le hiciste caso
local espera = {} -- nombre -> { que, hasta }

function Df.Datos()
	local d = N.DatosPersonaje(M.ID)
	if type(d.a197) ~= "table" then d.a197 = {} end
	local a = d.a197
	if type(a.sale) ~= "table" then a.sale = {} end
	if type(a.usa) ~= "table" then a.usa = {} end
	return a
end

function Df.Salio(que, nombre)
	local a = Df.Datos()
	a.sale[que] = (N.LeerNumero(a.sale[que]) or 0) + 1
	if nombre then espera[nombre] = { que = que, hasta = GetTime() + Df.PLAZO } end
end

function Df.Lanzo(nombre)
	local x = espera[nombre]
	if not x then return end
	espera[nombre] = nil
	if GetTime() > x.hasta then return end
	local a = Df.Datos()
	a.usa[x.que] = (N.LeerNumero(a.usa[x.que]) or 0) + 1
end

if N.PorProbar then
	local function punto(que, id, orden, titulo, paso, aplica)
		N.PorProbar({ id = "combate." .. id, modulo = M.ID, orden = orden, solo = true, version = "1.9.7", titulo = titulo, paso = paso, aplica = aplica,
			hecho = function()
				local a = Df.Datos()
				local s, u = N.LeerNumero(a.sale[que]) or 0, N.LeerNumero(a.usa[que]) or 0
				if que == "vida" and s > 0 then return "si", L["El juego dejó leer tu vida y salió con qué curarte."] end
				if u > 0 then return "si", (L["Salió %d veces y la usaste %d."]):format(s, u) end
			end })
	end
	punto("defensa", "defensa197", 64, L["La defensa en el ícono de la rotación"], L["Con dos o tres enemigos encima, usa lo que sale con la marca «Defensa»."])
	punto("actitud", "actitud197", 65, L["El cambio de actitud en el ícono"], L["Cuando salgan una actitud y una habilidad juntas, úsalas en ese orden."],
		function() return M.Clase() == "WARRIOR", L["Solo para guerreros."] end)
	punto("vida", "vida197", 66, L["Con qué curarte, junto a la rotación"], L["Nada que hacer: sale solo cuando tu vida está baja en una pelea."])
end
