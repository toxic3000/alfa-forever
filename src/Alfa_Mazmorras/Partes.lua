-- Alfa - Mazmorras: las que son varias (1.9.6). toxic3000 / La Jauría. GPL-3.0.
--
-- El Monasterio Escarlata son cuatro mazmorras con el mismo mapa de instancia (189) y La Masacre son tres (429): cada
-- parte tiene su puerta, sus jefes y su final. Alfa las llevaba como una sola: «29 a 48», siete jefes que nunca caían en
-- la misma vuelta y la flecha a la puerta de la parte equivocada. Aquí se dice cuáles son y en cuál estás.
--
--   Clave de cada parte: la de siempre más su parte («scarlet-monastery-library»). La de siempre (la «madre») sigue
--   valiendo: es la mazmorra entera, para lo guardado antes y para cuando aún no se sabe en qué parte estás.
--
-- De dónde sale cada cosa (docs/LEGAL.md, VMaNGOS y CMaNGOS; solo ids, coordenadas y relaciones):
--   puertas: areatrigger_teleport hacia ese mapa (45, 610, 612 y 614; 3183 a 3187 y 3189).
--   jefes y ala: el plano de Alfa (AlfaDatos.PlanoMazmorra ya las separa por dónde está cada quien).
--   min, max: dos abajo del enemigo de élite más bajo de esa parte, tres arriba de su último jefe, sin salirse del
--     intervalo de la mazmorra entera. Es una cuenta de Alfa, no un dato del juego.
--   llave: las puertas cerradas con ella (cerraduras 299 y 1562) están en esa parte.
--   misiones: donde está lo que piden (jefe, objeto, cofre) o quien las da adentro. Las que no están aquí salen en todas.
--
-- Maraudon también tiene dos puertas, pero se juntan adentro y sus jefes son una sola lista: es una. Las demás, también.
--
--   Pt.Partes(madre) -> { parte, ... } | nil      Pt.De(key) -> parte | nil      Pt.Madre(key) -> madre | nil
--   Pt.DeJefe(madre, npc) -> parte | nil          Pt.DeMision(madre, qid) -> { [key] = true } | nil (en todas)
--   Pt.Recorta(m, parte) -> lo de AlfaDatos.Mazmorra, solo de esa parte
--   Pt.Actual(madre) -> key de la parte donde estás | nil (no se sabe)
--   Pt.Confirmar(key, por)   Pt.PorPuerta(mapa, punto) -> key | nil   Pt.Mirar() -> key | nil (por tu lugar adentro)
--   Pt.Migrar(d)   lo guardado de la madre, a sus partes (una vez por personaje, sin borrar lo de la madre)
--
-- N.DatosPersonaje("mazmorras").parteDentro = { key, por = "puerta" | "lugar" | "jefe" }

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

local type, pairs, ipairs, tonumber, tostring = type, pairs, ipairs, tonumber, tostring

local Pt = {}
M.Partes = Pt
local ID = "mazmorras"

Pt.CERCA = 60    -- yardas: más lejos que esto de toda puerta, no entraste por ella (te invocaron, reviviste)
Pt.EMPATE = 5    -- si dos puertas quedan casi a lo mismo, no se adivina

local LISTA = {
	["scarlet-monastery"] = {
		{ key = "scarlet-monastery-graveyard", ala = 1, nombre = L["Cementerio"], min = 29, max = 37,
			jefes = { 3983, 4543, 6488, 6489, 6490 }, puertas = { { 2924, -798 } } },
		{ key = "scarlet-monastery-library", ala = 2, nombre = L["Biblioteca"], min = 32, max = 40,
			jefes = { 3974, 6487 }, puertas = { { 2860, -825 } } },
		{ key = "scarlet-monastery-armory", ala = 3, nombre = L["Armería"], min = 34, max = 43, llave = true,
			jefes = { 3975 }, puertas = { { 2878, -839 } } },
		{ key = "scarlet-monastery-cathedral", ala = 4, nombre = L["Catedral"], min = 34, max = 45, llave = true,
			jefes = { 4542, 3977, 3976 }, puertas = { { 2925, -821 } } },
	},
	["dire-maul"] = {
		{ key = "dire-maul-east", ala = 1, nombre = L["Ala este"], min = 55, max = 60,
			jefes = { 11490, 13280, 14327, 11492 }, puertas = { { -3730, 934 }, { -3982, 771 }, { -4028, 124 } } },
		{ key = "dire-maul-west", ala = 2, nombre = L["Ala oeste"], min = 55, max = 60, llave = true,
			jefes = { 11488, 11487, 11496, 11489, 11486 }, puertas = { { -3838, 1250 }, { -3742, 1249 } } },
		{ key = "dire-maul-north", ala = 3, nombre = L["Ala norte"], min = 56, max = 60, llave = true,
			jefes = { 14326, 14322, 14321, 14323, 14325, 14324, 11501 }, puertas = { { -3521, 1069 } } },
	},
}

-- [misión] = los números de sus partes, en el orden de arriba.
local MISIONES = {
	["scarlet-monastery"] = {
		[1048] = { 2, 3, 4 }, [1053] = { 2, 3, 4 }, [1049] = { 2 }, [1050] = { 2 }, [1160] = { 2 }, [1051] = { 1 },
	},
	["dire-maul"] = {
		[7441] = { 1 }, [7488] = { 1 }, [7489] = { 1 }, [7581] = { 1 }, [8967] = { 1 }, [8990] = { 1 },
		[1318] = { 2 }, [7461] = { 2 }, [7462] = { 2 }, [7463] = { 1, 2 }, [7877] = { 2 }, [8948] = { 2 }, [8949] = { 2, 3 }, [8950] = { 2 },
		[7498] = { 2 }, [7499] = { 2 }, [7500] = { 2 }, [7501] = { 2 }, [7502] = { 2 }, [7503] = { 2 }, [7504] = { 2 },
		[7505] = { 2 }, [7506] = { 2 }, [7507] = { 2 }, [7508] = { 2 },
		[1193] = { 1, 3 }, [5518] = { 3 }, [5519] = { 3 }, [5525] = { 3 }, [5528] = { 3 }, [7429] = { 3 }, [7703] = { 2, 3 },
	},
}

local DE = {} -- key de la parte -> la parte
for madre, partes in pairs(LISTA) do
	for i, p in ipairs(partes) do
		p.n, p.madre, p.esJefe = i, madre, {}
		for _, npc in ipairs(p.jefes) do p.esJefe[npc] = true end
		DE[p.key] = p
	end
end

function Pt.Partes(madre) return LISTA[madre] end
function Pt.De(key) return DE[key] end
function Pt.Madre(key) return DE[key] and DE[key].madre or nil end

function Pt.DeJefe(madre, npc)
	npc = tonumber(npc)
	for _, p in ipairs(npc and LISTA[madre] or {}) do
		if p.esJefe[npc] then return p end
	end
	return nil
end

function Pt.DeMision(madre, qid)
	local l = MISIONES[madre] and MISIONES[madre][qid]
	if not l then return nil end
	local out = {}
	for _, i in ipairs(l) do out[LISTA[madre][i].key] = true end
	return out
end

-- La mazmorra de los datos (AlfaDatos.Mazmorra), con lo de esa parte nada más. Se arma una vez por tabla de los datos.
local recortadas = setmetatable({}, { __mode = "k" })
function Pt.Recorta(m, p)
	if type(m) ~= "table" or type(p) ~= "table" then return m end
	local de = recortadas[m]
	if not de then de = {} recortadas[m] = de end
	if de[p.key] then return de[p.key] end
	local r = { id = m.id, tipo = m.tipo, min = p.min, max = p.max, jugadores = m.jugadores, areas = m.areas, parte = p.key,
		entradas = {}, jefes = {}, misiones = {} }
	for _, e in ipairs(m.entradas or {}) do
		for _, q in ipairs(p.puertas) do
			if e.wx and math.abs(e.wx - q[1]) < 3 and math.abs(e.wy - q[2]) < 3 then r.entradas[#r.entradas + 1] = e break end
		end
	end
	for _, j in ipairs(m.jefes or {}) do if p.esJefe[tonumber(j.npc) or 0] then r.jefes[#r.jefes + 1] = j end end
	for _, q in ipairs(m.misiones or {}) do
		local en = Pt.DeMision(p.madre, q)
		if not en or en[p.key] then r.misiones[#r.misiones + 1] = q end
	end
	de[p.key] = r
	return r
end

---------------------------------------------------------------------------
-- ¿En cuál estás? El juego no lo dice: las partes comparten mapa, nombre de zona y (en Forever) no hay mapa de la
-- interfaz adentro. Se sabe por la puerta que cruzaste; si el juego da tu lugar adentro, por ahí; y el jefe que
-- enfrentas lo confirma o lo corrige. Mientras no se sepa, es la mazmorra entera: no se adivina.
---------------------------------------------------------------------------
local function guardado() return N.DatosPersonaje(ID) end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

function Pt.Actual(madre)
	local s = guardado().parteDentro
	local p = type(s) == "table" and DE[s.key]
	return p and p.madre == madre and p.key or nil
end

function Pt.Confirmar(key, por)
	local p = DE[key]
	if not p then return false end
	local d = guardado()
	local antes = Pt.Actual(p.madre)
	if antes == key then
		if por == "jefe" then d.parteDentro.por = por end
		return false
	end
	d.parteDentro = { key = key, por = por }
	-- (la vuelta que ya corría con la mazmorra entera, o con la parte equivocada, es de esta)
	local Vu = M.Vuelta
	if Vu and Vu.Renombrar then N.Intentar("mazmorras.parte", Vu.Renombrar, antes or p.madre, key) end
	if M.D and M.D.Avisar then M.D.Avisar("vuelta") end
	return true
end

-- La parte cuya puerta te quedaba más cerca justo antes de la pantalla de carga. punto = { map, x, y }
function Pt.PorPuerta(madre, punto)
	local C = N.Cliente
	if not (LISTA[madre] and type(punto) == "table" and C and type(C.MapaAMundo) == "function") then return nil end
	local ok, c, wx, wy = N.Intentar("mazmorras.puerta", C.MapaAMundo, punto.map, punto.x, punto.y, punto.f)
	if not ok or type(c) ~= "number" or type(wx) ~= "number" or type(wy) ~= "number" then return nil end
	if c ~= (madre == "dire-maul" and 1 or 0) then return nil end
	local mejor, cuanto, otra
	for _, p in ipairs(LISTA[madre]) do
		local suya
		for _, q in ipairs(p.puertas) do
			local s = ((q[1] - wx) ^ 2 + (q[2] - wy) ^ 2) ^ 0.5
			if not suya or s < suya then suya = s end
		end
		if not cuanto or suya < cuanto then mejor, cuanto, otra = p, suya, cuanto
		elseif not otra or suya < otra then otra = suya end
	end
	if not mejor or cuanto > Pt.CERCA or (otra and otra - cuanto < Pt.EMPATE) then return nil end
	return mejor.key
end

local function madreAqui()
	local D, C = M.D, N.Cliente
	if not (D and C and D.Llamar(C.EnInstancia)) then return nil end
	local mapa = D.Legible(D.Llamar(C.MapaInstancia))
	local madre = type(mapa) == "number" and D.CLAVES[mapa] or nil
	return LISTA[madre or ""] and madre or nil, mapa
end

-- Si el juego da tu lugar adentro (Contraste.lua mide si lo hace): la única ala del plano que lo contiene.
function Pt.Mirar()
	local madre, mapa = madreAqui()
	local Md, AD = M.MapaDentro, rawget(_G, "AlfaDatos")
	if not (madre and Md and Md.MiLugarMundo and AD and AD.Listo and AD.Listo() and AD.PlanoMazmorra and AD.PuntoEnPlano) then return nil end
	local wx, wy = Md.MiLugarMundo(mapa)
	if not wx then return nil end
	local plano = AD.PlanoMazmorra(mapa)
	local en
	for i, a in ipairs(plano and plano.alas or {}) do
		local x, y = AD.PuntoEnPlano(a.caja, wx, wy)
		if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
			if en then return nil end
			en = i
		end
	end
	for _, p in ipairs(en and LISTA[madre] or {}) do
		if p.ala == en then Pt.Confirmar(p.key, "lugar") return p.key end
	end
	return nil
end

-- (Datos.lua, al entrar al mundo) punto: dónde estabas antes de la pantalla de carga | nil. seguiaDentro: /reload o conexión.
function Pt.AlEntrar(punto, seguiaDentro)
	local madre = madreAqui()
	local d = guardado()
	if not madre then d.parteDentro = nil return end
	if seguiaDentro and Pt.Actual(madre) then return end
	local key = punto and Pt.PorPuerta(madre, punto) or nil
	d.parteDentro = nil
	if key then Pt.Confirmar(key, "puerta") end
	if not key and N.Una then N.Una("mazmorras.parteLugar", 1, Pt.Mirar, { fueraDeCombate = true }) end
end

N.Evento("ENCOUNTER_START", function(_, enc)
	local madre = madreAqui()
	enc = madre and N.LeerNumero(enc)
	local AD = rawget(_G, "AlfaDatos")
	if not (enc and AD and AD.Listo and AD.Listo() and AD.EncuentroJuego) then return end
	local ok, r = N.Intentar("mazmorras.parteJefe", AD.EncuentroJuego, enc)
	local p = ok and type(r) == "table" and Pt.DeJefe(madre, r.npc)
	if p then Pt.Confirmar(p.key, "jefe") end
end)
for _, ev in ipairs({ "ZONE_CHANGED_INDOORS", "PLAYER_REGEN_ENABLED" }) do
	N.Evento(ev, function() if not enCombate() and madreAqui() then Pt.Mirar() end end)
end

---------------------------------------------------------------------------
-- Lo guardado de antes: cada jefe, cada botín y cada mazmorra hecha pasan a su parte. Lo de la madre no se borra; sus
-- tiempos y sus vueltas eran de las partes juntas y no se pueden repartir: se quedan con ella y la página los enseña.
---------------------------------------------------------------------------
function Pt.Migrar(d)
	if d.partes196 then return end
	d.partes196 = true
	for madre, partes in pairs(LISTA) do
		local hecha = type(d.hechas[madre]) == "table" and d.hechas[madre] or nil
		local suyos = type(d.jefes[madre]) == "table" and d.jefes[madre] or {}
		for i, p in ipairs(partes) do
			local final
			for _, npc in ipairs(p.jefes) do
				local r = suyos[tostring(npc)]
				if type(r) == "table" then
					d.jefes[p.key] = type(d.jefes[p.key]) == "table" and d.jefes[p.key] or {}
					local de = d.jefes[p.key]
					de[tostring(npc)] = de[tostring(npc)] or { t = r.t, por = r.por }
				end
			end
			for _, npc in ipairs(Pt.Finales[p.key]) do final = final or suyos[tostring(npc)] end
			if type(d.hechas[p.key]) ~= "table" then
				if hecha and i == #partes then
					-- (la mazmorra entera se daba por hecha con el jefe final de su última parte: son sus veces)
					d.hechas[p.key] = { veces = hecha.veces, t = hecha.t, desde = hecha.desde, por = hecha.por }
				elseif hecha and hecha.por == "antes" then
					d.hechas[p.key] = { veces = 0, desde = hecha.desde, por = "antes" }
				elseif type(final) == "table" then
					d.hechas[p.key] = { veces = 0, desde = final.t, por = final.por }
				end
			end
			if type(d.anunciadas) == "table" and d.anunciadas[madre] then d.anunciadas[p.key] = true end
		end
		for _, b in pairs(d.botin) do
			local p = type(b) == "table" and b.k == madre and Pt.DeJefe(madre, b.j)
			if p then b.k = p.key end
		end
	end
end
-- El último jefe de encuentro de cada parte (el mismo que da AlfaDatos; aquí para no cargar los datos al entrar).
Pt.Finales = {
	["scarlet-monastery-graveyard"] = { 4543 }, ["scarlet-monastery-library"] = { 6487 },
	["scarlet-monastery-armory"] = { 3975 }, ["scarlet-monastery-cathedral"] = { 3977 },
	["dire-maul-east"] = { 11492 }, ["dire-maul-west"] = { 11486 }, ["dire-maul-north"] = { 11501 },
}

-- Lo que cuenta en «Tu progreso»: lo de la madre que ya está en sus partes no se cuenta dos veces.
function Pt.YaRepartido(key, jid)
	if not LISTA[key] then return false end
	return jid == nil or Pt.DeJefe(key, jid) ~= nil
end
