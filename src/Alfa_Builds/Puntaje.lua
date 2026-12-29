-- Alfa - Builds: N.Equipo, el juicio de equipo propio de Alfa (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.4.8: reemplaza al módulo de equipo del motor (Gear). Todo sale del juego
-- (C_Item.GetItemInfo, C_Item.GetItemStats, lo que llevas puesto, tus
-- talentos) y de los pesos escritos por Alfa (PesosAlfa.lua). Nada de bases de
-- objetos de terceros: un objeto que el juego todavía no conoce se pide y, al
-- llegar, se avisa con el mensaje "ALFA_EQUIPO".
--
-- N.Equipo (= AlfaNucleo.Equipo). Lo define Alfa_Builds: si está apagado,
-- N.Equipo es nil y quien lo usa no da consejo de equipo (nunca un error).
--
--   E.Activo() -> bool                          (ajuste gear.enabled)
--   E.Jugador() -> { clase, idClase, nivel, raza, idRaza, faccion } (solo leer)
--   E.Info(enlaceOId) -> info | nil
--       info = { id, enlace, inv, clase, subclase, nivelMin, calidad, nivelObjeto,
--                stats = { str = 3, ... }, unico }   (solo leer)
--       nil: no se equipa o el juego aún no lo conoce (se pide).
--   E.DeRegistro(rec, id) -> info | nil         un registro con inv/class/subclass/req/stats/allow
--   E.Usable(infoOEnlace) -> usable, razon, nivelMin
--       razon: "class" | "armor" | "weapon" | "skill" | "dualwield" | "learn" | nil
--       1.7.7 (29): "learn" = placas o malla con el nivel, pero sin el hechizo (E.ArmaduraPorAprender)
--       (acepta también registros con inv, class, subclass, req, allow)
--   E.PuedeLlevar(clase, claseObjeto, subclase) -> bool   (alguna vez, sin nivel)
--   E.Puntuar(enlaceOInfo, pesos?, comoSegunda?) -> número | nil
--   E.Comparar(enlace) -> r | nil
--       r = { puntos, viejo, nuevo, delta, pct (nil con la ranura vacía), ranura,
--             usable, razon, nivelMin, puesto (ya lo llevas), vacia }   (solo leer)
--   E.QueMejora(x, op) -> r | nil               1.9.9: LA cuenta de «¿qué me mejora?», la única. Todo lo que dice que algo le
--       conviene la usa: bolsas, ficha, «Equipo», «Para ti», recompensas, mazmorras, subasta y el plan «Mejorar mi equipo».
--       x = enlace (con su sufijo) | id | info. op = { catalogo = true (si el juego aún no lo trae, con los datos de Alfa) |
--       "solo" (con los datos de Alfa, sin pedirle nada al servidor), ranura = 16 (solo en esa), pesos = otros pesos }.
--       r = lo de E.Comparar y además: id, inv, mejora (se la puede poner ya y gana al menos gear.minUpgrade), gana (es
--       mejor, aunque todavía le falte nivel), luego (gana, y le falta nivel), aprox (juzgada con los datos de Alfa).
--       r.incompleto: de lo que lleva en esa ranura el juego aún no da los datos: no se afirma nada.
--   E.DeCatalogo(id) -> info | nil              la pieza como la traen los datos de Alfa (AlfaDatos.Objeto)
--   E.EsMejora(enlace) -> bool, delta, pct     (te lo puedes poner ya y gana al menos gear.minUpgrade %)
--   E.LlenaHueco(enlace) -> bool                (ranura vacía y no resta)
--   E.Flecha(enlace) -> bool                    (la flecha de las bolsas: gear.bagArrows)
--   E.Pesos(clase?, rama?, nivel?) -> pesos     (sin nada: los que se usan ahora)
--   E.Rama() -> clave, etiqueta, fuente         ("ajuste" | "build" | "talentos" | "fabrica")
--   E.PonerPesos(dueno, pesos, etiqueta, rama) ; E.QuitarPesos(dueno) ; E.PesosDe(dueno) -> pesos | nil
--   E.TextoGanancia(pct) -> texto, grande ; E.NombreRanura(ranura) -> texto
--   E.Ranuras(inv) -> { ranura, ... } | nil ; E.Invalidar(que)
--   1.7.7 (32): E.Velocidad(x) -> s | nil ; E.PorVelocidad(infoNuevo, infoViejo, pesos) -> suma al nuevo, suma al viejo
--   1.7.7: E.ArmaduraPorAprender() -> hechizo, subclase | nil (29) ; E.YaPuedes(nivelAntes) -> lista, hechizo, n (30)
--          E.ParaTi(enlace) -> «Para ti: +12 % · Cabeza» | nil (36) ; E.Anotar(que, id) (40)
--   1.7.9 (79): E.Decidir(id, que) ; E.PorQueNo(enlace) -> que | nil ; E.AnotarApagada()
--   1.8.2 (39): E.Motivo(enlace) -> código | nil   por qué no te conviene, corto y sin idioma (lo guarda la decisión):
--                 "2m" (tendrías que quitar tu arma de dos manos), "str:-3" (la estadística que más pierdes, con lo que
--                 pierdes), "nv:41" (desde el nivel 41) o el motivo de E.Usable ("class", "skill", ...)
--               E.PorQue(enlace) -> texto | nil ; E.TextoMotivo(código) -> texto | nil  (en tu idioma: «-3 Fuerza»)
--
-- Nada pesado en combate: las bolsas solo se recorren fuera de combate.

local ADDON, M = ...
local N, L = M.N, M.L
local PA = M.PesosAlfa
local E = {}
N.Equipo = E
M.Puntaje = E

local type, pairs, ipairs, pcall, tonumber, tostring, next = type, pairs, ipairs, pcall, tonumber, tostring, next
local floor, abs, format = math.floor, math.abs, string.format

local function Cl() return N.Cliente or {} end
local function leer(v) return N.Leer(v) end
local function num(v) return N.LeerNumero(v) end

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c, d, e, f, g, h, i, j, k, l, m = pcall(fn, ...)
	if ok then return a, b, c, d, e, f, g, h, i, j, k, l, m end
	return nil
end

local function ajuste(ruta, fabrica)
	local v = N.Ajuste and N.Ajuste(ruta)
	if v == nil then return fabrica end
	return v
end

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

---------------------------------------------------------------------------
-- Constantes del juego
---------------------------------------------------------------------------

-- Enum.InventoryType por su nombre de ranura (itemEquipLoc).
local INV = {
	INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_BODY = 4, INVTYPE_CHEST = 5,
	INVTYPE_WAIST = 6, INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10,
	INVTYPE_FINGER = 11, INVTYPE_TRINKET = 12, INVTYPE_WEAPON = 13, INVTYPE_SHIELD = 14,
	INVTYPE_RANGED = 15, INVTYPE_CLOAK = 16, INVTYPE_2HWEAPON = 17, INVTYPE_TABARD = 19,
	INVTYPE_ROBE = 20, INVTYPE_WEAPONMAINHAND = 21, INVTYPE_WEAPONOFFHAND = 22, INVTYPE_HOLDABLE = 23,
	INVTYPE_THROWN = 25, INVTYPE_RANGEDRIGHT = 26, INVTYPE_RELIC = 28,
}
E.INV = INV

-- Tipo de inventario -> ranuras donde va. Camisa, tabardo, bolsas y munición
-- no se puntúan.
local RANURAS = {
	[1] = { 1 }, [2] = { 2 }, [3] = { 3 }, [5] = { 5 }, [20] = { 5 }, [6] = { 6 }, [7] = { 7 }, [8] = { 8 },
	[9] = { 9 }, [10] = { 10 }, [11] = { 11, 12 }, [12] = { 13, 14 }, [16] = { 15 },
	[13] = { 16, 17 }, [17] = { 16 }, [21] = { 16 }, [14] = { 17 }, [22] = { 17 }, [23] = { 17 },
	[15] = { 18 }, [25] = { 18 }, [26] = { 18 }, [28] = { 18 },
}
local PRINCIPAL, SEGUNDA, DISTANCIA = 16, 17, 18
local DOS_MANOS = 17
local A_DISTANCIA = { [15] = true, [25] = true, [26] = true }
local CUERPO = { [13] = true, [17] = true, [21] = true, [22] = true }
local DE_SEGUNDA = { [14] = true, [22] = true, [23] = true }
local UNA_MANO = { [13] = true, [21] = true }
-- Piezas que cualquiera lleva (el tipo de armadura no cuenta).
local CUALQUIERA = { [2] = true, [11] = true, [12] = true, [16] = true, [23] = true }
local SEGUNDA_MITAD = 0.5 -- un arma en la otra mano pega la mitad
local DOBLE_ARMA = 674

local NOMBRE_RANURA = {
	[1] = "HEADSLOT", [2] = "NECKSLOT", [3] = "SHOULDERSLOT", [4] = "SHIRTSLOT", [5] = "CHESTSLOT",
	[6] = "WAISTSLOT", [7] = "LEGSSLOT", [8] = "FEETSLOT", [9] = "WRISTSLOT", [10] = "HANDSSLOT",
	[11] = "FINGER0SLOT", [12] = "FINGER1SLOT", [13] = "TRINKET0SLOT", [14] = "TRINKET1SLOT",
	[15] = "BACKSLOT", [16] = "MAINHANDSLOT", [17] = "SECONDARYHANDSLOT", [18] = "RANGEDSLOT",
}

-- C_Item.GetItemStats da cada estadística por el nombre de su texto en el
-- juego (sus GlobalStrings: ITEM_MOD_*_SHORT, RESISTANCE0_NAME para la
-- armadura). Por cada clave de Alfa, los nombres del juego que cuentan como
-- ella (varios: el juego tiene, por ejemplo, el crítico general y el cuerpo a
-- cuerpo); de ahí sale STATS[nombre del juego] = clave de Alfa.
local STATS = {}
local NOMBRE_STAT = { armor = "RESISTANCE0_NAME" } -- 1.8.2 (39): clave de Alfa -> el nombre del juego (para «-3 Fuerza»)
for clave, nombres in pairs({
	str = "STRENGTH", agi = "AGILITY", sta = "STAMINA", int = "INTELLECT", spi = "SPIRIT",
	health = "HEALTH", mana = "MANA", dps = "DAMAGE_PER_SECOND",
	ap = "ATTACK_POWER", rap = "RANGED_ATTACK_POWER",
	sp = "SPELL_POWER SPELL_DAMAGE_DONE", heal = "SPELL_HEALING_DONE",
	mp5 = "MANA_REGENERATION POWER_REGEN0", hp5 = "HEALTH_REGEN HEALTH_REGENERATION",
	crit = "CRIT_RATING CRIT_MELEE_RATING", hit = "HIT_RATING HIT_MELEE_RATING",
	spellCrit = "CRIT_SPELL_RATING", spellHit = "HIT_SPELL_RATING",
	defense = "DEFENSE_SKILL_RATING", dodge = "DODGE_RATING", parry = "PARRY_RATING",
	block = "BLOCK_RATING", blockValue = "BLOCK_VALUE",
}) do
	for nombre in nombres:gmatch("%S+") do
		STATS["ITEM_MOD_" .. nombre .. "_SHORT"] = clave
		NOMBRE_STAT[clave] = NOMBRE_STAT[clave] or ("ITEM_MOD_" .. nombre .. "_SHORT")
	end
end
STATS.RESISTANCE0_NAME = "armor"
E.STATS = STATS

-- Lo que cada clase puede llevar (reglas del juego clásico). Armadura:
-- 1 tela, 2 cuero, 3 malla, 4 placas; hasta40: lo que se aprende en el 40.
-- Armas: subclases de Enum.ItemWeaponSubclass. dosArmas: nivel en que se
-- aprende a pelear con dos armas (si no, se mira el hechizo 674).
local TODAS_GUERRERO = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true,
	[7] = true, [8] = true, [10] = true, [13] = true, [15] = true, [16] = true, [18] = true }
local PUEDE = {
	WARRIOR = { armadura = 3, en40 = 4, escudo = true, armas = TODAS_GUERRERO, dosArmas = 20 },
	PALADIN = { armadura = 3, en40 = 4, escudo = true, reliquia = 7,
		armas = { [0] = true, [1] = true, [4] = true, [5] = true, [6] = true, [7] = true, [8] = true } },
	HUNTER = { armadura = 2, en40 = 3, dosArmas = 20,
		armas = { [0] = true, [1] = true, [2] = true, [3] = true, [6] = true, [7] = true, [8] = true, [10] = true,
			[13] = true, [15] = true, [16] = true, [18] = true } },
	ROGUE = { armadura = 2, dosArmas = 1,
		armas = { [2] = true, [3] = true, [4] = true, [7] = true, [13] = true, [15] = true, [16] = true, [18] = true } },
	PRIEST = { armadura = 1, armas = { [4] = true, [10] = true, [15] = true, [19] = true } },
	SHAMAN = { armadura = 2, en40 = 3, escudo = true, reliquia = 9,
		armas = { [0] = true, [1] = true, [4] = true, [5] = true, [10] = true, [13] = true, [15] = true } },
	MAGE = { armadura = 1, armas = { [7] = true, [10] = true, [15] = true, [19] = true } },
	WARLOCK = { armadura = 1, armas = { [7] = true, [10] = true, [15] = true, [19] = true } },
	DRUID = { armadura = 2, reliquia = 8, armas = { [4] = true, [5] = true, [10] = true, [13] = true, [15] = true } },
}
E.PUEDE = PUEDE

-- 1.7.7 (29): la armadura de un escalón más se aprende con tu instructor al 40 (no llega sola): subclase -> hechizo
-- (Malla 8737, Placas 750). Sin el hechizo, la pieza no es usable («learn»).
local HECHIZO_ARMADURA = { [3] = 8737, [4] = 750 }
E.HECHIZO_ARMADURA = HECHIZO_ARMADURA

-- Subclase de arma -> línea de habilidad del juego (para «te falta aprenderla»).
local HABILIDAD = {
	[0] = 44, [1] = 172, [2] = 45, [3] = 46, [4] = 54, [5] = 160, [6] = 229, [7] = 43,
	[8] = 55, [10] = 136, [13] = 473, [15] = 173, [16] = 176, [18] = 226, [19] = 228,
}

---------------------------------------------------------------------------
-- El personaje
---------------------------------------------------------------------------

local jugador = { nivel = 1 }
local jugadorListo = false

local function leerJugador()
	local _, clase, idClase = UnitClass("player")
	jugador.clase = leer(clase) or jugador.clase
	jugador.idClase = num(idClase) or jugador.idClase
	local _, raza, idRaza = UnitRace("player")
	jugador.raza = leer(raza) or jugador.raza
	jugador.idRaza = num(idRaza) or jugador.idRaza
	jugador.nivel = num(UnitLevel("player")) or jugador.nivel or 1
	local f = Cl().Faccion and Cl().Faccion()
	jugador.faccion = f or jugador.faccion
	jugadorListo = jugador.clase ~= nil
end

function E.Jugador()
	if not jugadorListo then leerJugador() end
	return jugador
end

function E.Activo() return ajuste("gear.enabled", true) ~= false end

-- 1.5.0 (oleada 3, B): los de fábrica de «gear» eran del motor (Gear/Gear.lua);
-- sin él los pone Alfa con los mismos valores. Las líneas del globo, las
-- flechas de las bolsas y la recompensa los leen (Alfa_Comodidades/Mejoras.lua,
-- Recompensas.lua) y la rama de cada clase empieza en «auto».
if N.AjusteDeFabrica and N.AjusteDeFabrica("gear.enabled") == nil then
	local spec = {}
	for _, c in ipairs({ "DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }) do
		spec[c] = "auto"
	end
	N.Fabrica("gear", { enabled = true, tooltip = true, rewards = true, pickTooltip = true, bagArrows = true,
		useBags = true, hideForPawn = false, minUpgrade = 1, spec = spec })
end

---------------------------------------------------------------------------
-- Objetos
---------------------------------------------------------------------------

local function idDe(x)
	if type(x) == "number" then return x end
	if type(x) ~= "string" then return nil end
	return tonumber(x:match("item:(%d+)")) or tonumber(x)
end
E.IdDe = idDe

local TOPE = 400
local infos, nInfos = {}, 0
local resultados, nResultados = {}, 0
local faltan = {} -- id -> true: pedido al juego, todavía sin datos

local aviso -- se define abajo

local function guardar(t, clave, v, cuenta)
	if cuenta >= TOPE then
		for k in pairs(t) do t[k] = nil end
		cuenta = 0
	end
	t[clave] = v
	return cuenta + 1
end

local function statsDelJuego(enlace)
	local CI = rawget(_G, "C_Item")
	local fn = (CI and CI.GetItemStats) or rawget(_G, "GetItemStats")
	local t = type(enlace) == "string" and llamar(fn, enlace) or nil
	if type(t) ~= "table" then return {} end
	local out = {}
	for k, v in pairs(t) do
		local clave = STATS[k]
		v = num(v)
		if clave and v then out[clave] = (out[clave] or 0) + v end
	end
	return out
end

-- 1.9.8: un objeto que el juego dice tener y del que no da nada (o que el servidor no contesta) se pedía otra vez en cada
-- pintada, y cada respuesta vacía mandaba pintar todo de nuevo: con el banco abierto, tus bolsas y el banco enteros cinco
-- veces por segundo, sin fin. Una respuesta vacía no cambia nada: no avisa, y se vuelve a pedir hasta pasado este rato.
local OTRA_VEZ = 30 -- s
local vacios = {} -- id -> cuándo contestó sin datos
local function ahora() return GetTime and GetTime() or 0 end
local function llegaron(id)
	local CI = rawget(_G, "C_Item")
	return type(leer((llamar(CI and CI.GetItemInfo or rawget(_G, "GetItemInfo"), id)))) == "string"
end

local function pedir(id)
	if faltan[id] or (vacios[id] and ahora() - vacios[id] < OTRA_VEZ) then return end
	faltan[id] = true
	local C = Cl()
	if C.PedirObjeto then
		C.PedirObjeto(id, function(pid)
			pid = pid or id
			faltan[pid] = nil
			if not llegaron(pid) then vacios[pid] = ahora() return end
			vacios[pid] = nil
			E.Invalidar("objetos")
		end)
	end
end

local function armarInfo(x)
	local id = idDe(x)
	if not id then return nil end
	local enlace = type(x) == "string" and x:find("item:", 1, true) and x or ("item:" .. id)
	local CI = rawget(_G, "C_Item")
	local nombre, link, calidad, nivelObjeto, nivelMin, _, _, _, loc, _, _, clase, subclase =
		llamar(CI and CI.GetItemInfo or rawget(_G, "GetItemInfo"), enlace)
	nombre, loc = leer(nombre), leer(loc)
	if type(nombre) ~= "string" then
		-- Sin datos: lo instantáneo dice si se equipa; lo demás llega después.
		local _, _, _, locI, _, claseI, subI = llamar(CI and CI.GetItemInfoInstant, id)
		locI = leer(locI)
		if type(locI) == "string" and INV[locI] and RANURAS[INV[locI]] then pedir(id) end
		return nil, true
	end
	local inv = type(loc) == "string" and INV[loc]
	if not (inv and RANURAS[inv]) then return false end
	if type(link) == "string" and type(x) ~= "string" then enlace = link end
	return {
		id = id, enlace = enlace, inv = inv, clase = num(clase), subclase = num(subclase),
		nivelMin = num(nivelMin) or 0, calidad = num(calidad), nivelObjeto = num(nivelObjeto),
		stats = statsDelJuego(enlace), unico = false, nombre = nombre,
	}
end

function E.Info(x)
	if type(x) == "table" then return x end
	if x == nil then return nil end
	local hit = infos[x]
	if hit ~= nil then return hit or nil end
	local info, espera = armarInfo(x)
	if espera then return nil end
	nInfos = guardar(infos, x, info or false, nInfos)
	return info or nil
end

-- Un registro de una base (inv, class, subclass, req, quality, stats, allow,
-- unique): lo que pide Builds para buscar equipo meta.
function E.DeRegistro(rec, id)
	if type(rec) ~= "table" or not (rec.inv and RANURAS[rec.inv]) then return nil end
	local stats = {}
	for k, v in pairs(rec.stats or {}) do if type(v) == "number" then stats[k] = v end end
	return {
		id = id or rec.id, enlace = id and ("item:" .. id) or nil, inv = rec.inv,
		clase = rec.clase or rec.class, subclase = rec.subclase or rec.subclass,
		nivelMin = rec.nivelMin or rec.req or 0, calidad = rec.calidad or rec.quality,
		stats = stats, unico = rec.unique and true or false, allow = rec.allow,
		vel = (tonumber(rec.velocidad) or 0) > 0 and rec.velocidad / 1000 or nil,
	}
end

-- 1.9.9: la pieza según los datos de Alfa, sin pedírsela al juego (sin sus objetos cargados: nil).
function E.DeCatalogo(id)
	id = idDe(id)
	local AD = rawget(_G, "AlfaDatos")
	if not (id and type(AD) == "table" and AD.Objeto and AD.ObjetosListos and llamar(AD.ObjetosListos)) then return nil end
	local o = llamar(AD.Objeto, id)
	if type(o) ~= "table" then return nil end
	return E.DeRegistro({ inv = o.inv, clase = o.clase, subclase = o.subclase, req = o.req, calidad = o.calidad, stats = o.stats,
		unique = o.unico, allow = o.clases, velocidad = o.velocidad }, id)
end

function E.Ranuras(inv) return inv and RANURAS[inv] or nil end

---------------------------------------------------------------------------
-- Qué puedes llevar
---------------------------------------------------------------------------

local function tieneBit(mascara, b) return floor(mascara / b) % 2 == 1 end

function E.PuedeLlevar(clase, claseObjeto, subclase)
	local p = clase and PUEDE[clase]
	if not p then return true end
	if claseObjeto == 4 then
		if not subclase or subclase == 0 then return true end
		if subclase >= 1 and subclase <= 4 then return subclase <= (p.en40 or p.armadura) end
		if subclase == 6 then return p.escudo == true end
		if subclase >= 7 and subclase <= 9 then return p.reliquia == subclase end
		return true
	elseif claseObjeto == 2 then
		if subclase == 14 or subclase == 20 then return false end
		return subclase ~= nil and p.armas[subclase] == true
	end
	return true
end

local habilidades -- linea -> true; false si el juego no las sabe listar
local function conoceHabilidad(linea)
	if habilidades == nil then
		habilidades = false
		local C = Cl()
		if C.RangoOficio then
			local t, alguna = {}, false
			for _, l in pairs(HABILIDAD) do
				if C.RangoOficio(l) then t[l], alguna = true, true end
			end
			if alguna then habilidades = t end
		end
	end
	return not habilidades or habilidades[linea] == true
end

local function dosArmas()
	local yo = E.Jugador()
	local p = PUEDE[yo.clase or ""]
	if p and p.dosArmas and (yo.nivel or 1) >= p.dosArmas then return true end
	local C = Cl()
	return C.ConoceHechizo and C.ConoceHechizo(DOBLE_ARMA) and true or false
end

local sondaArmadura -- (abajo)
local sabidas = {} -- hechizo de armadura -> bool (se vuelve a preguntar al aprender algo)
-- Placas y Malla son pasivas: el libro de Forever puede decir que no a esas (como a las armas); IsPlayerSpell sí las
-- sabe (N.Cliente.HechizoDelJugador). Si el juego no lo puede decir, no se bloquea nada (como antes).
local function conoce(h)
	local v = llamar(Cl().HechizoDelJugador, h)
	if v == nil then return true end
	return v and true or false
end
local function sabeArmadura(sub)
	local h = HECHIZO_ARMADURA[sub]
	if not h then return true end
	local v = sabidas[h]
	if v == nil then v = conoce(h) sabidas[h] = v end
	return v
end

-- 1.7.7 (29): la sonda callada de /alfa confirmar: la primera vez que Alfa frena una pieza por no saber Placas o Malla,
-- anota qué dice el juego de ella (C_PlayerInfo.CanUseItem): si dice que no, el juego ya la frenaba; si dice que sí, era
-- el error que esto arregla. Solo una vez por personaje (N.DatosPersonaje("builds").sondaArmadura).
sondaArmadura = function(id)
	local d = N.DatosPersonaje and N.DatosPersonaje(M.ID)
	if type(d) ~= "table" or d.sondaArmadura ~= nil or not id then return end
	local CP = rawget(_G, "C_PlayerInfo")
	if not (CP and type(CP.CanUseItem) == "function") then return end
	local v = leer(llamar(CP.CanUseItem, id))
	if type(v) ~= "boolean" then return end
	d.sondaArmadura = v and "si" or "no"
end

-- 1.7.7 (29): el hechizo de armadura que ya puedes aprender y aún no sabes (Placas al 40 para el guerrero) -> hechizo,
-- subclase | nil
function E.ArmaduraPorAprender()
	local yo = E.Jugador()
	local p = PUEDE[yo.clase or ""]
	if not (p and p.en40 and p.en40 > p.armadura) or (yo.nivel or 1) < 40 then return nil end
	if sabeArmadura(p.en40) then return nil end
	return HECHIZO_ARMADURA[p.en40], p.en40
end

function E.Usable(t)
	if type(t) ~= "table" then t = E.Info(t) end
	if type(t) ~= "table" then return false, nil, 0 end
	local inv = t.inv
	local cls = t.clase or t.class
	local sub = t.subclase or t.subclass
	local desde = t.nivelMin or t.req or 0
	local yo = E.Jugador()
	local p = PUEDE[yo.clase or ""]
	if not p then return true, nil, desde end
	local allow = tonumber(t.allow)
	if allow and allow > 0 and yo.idClase and not tieneBit(allow, 2 ^ (yo.idClase - 1)) then
		return false, "class", desde
	end
	if cls == 4 and sub and not CUALQUIERA[inv] then
		if sub >= 1 and sub <= 4 then
			if sub > p.armadura then
				if not (p.en40 and sub <= p.en40) then return false, "armor", desde end
				if desde < 40 then desde = 40 end
				-- (el nivel solo te deja aprenderla: hasta que la sepas, no se ofrece)
				if (yo.nivel or 1) >= desde and not sabeArmadura(sub) then
					sondaArmadura(t.id)
					return false, "learn", desde
				end
			end
		elseif sub == 6 or (sub >= 7 and sub <= 9) then
			if not E.PuedeLlevar(yo.clase, 4, sub) then return false, "armor", desde end
		end
	elseif cls == 2 and sub then
		if sub == 14 then return false, nil, desde end -- herramientas de oficio, no armas
		if sub == 20 or not p.armas[sub] then return false, "weapon", desde end
		if HABILIDAD[sub] and not conoceHabilidad(HABILIDAD[sub]) then return false, "skill", desde end
		if inv == 22 and not dosArmas() then return false, "dualwield", desde end
	end
	-- Lo que el juego sabe de la pieza (por ejemplo, solo para una clase).
	local CP = rawget(_G, "C_PlayerInfo")
	if t.id and allow == nil and CP and type(CP.CanUseItem) == "function" and (yo.nivel or 1) >= desde then
		if leer(llamar(CP.CanUseItem, t.id)) == false then return false, "class", desde end
	end
	return true, nil, desde
end

---------------------------------------------------------------------------
-- La rama y los pesos
---------------------------------------------------------------------------

local puestos = {} -- dueno -> { pesos, etiqueta, rama, orden }
local ordenPuestos = 0
local ramaCache

local function puestoActual()
	local mejor
	for _, p in pairs(puestos) do
		if not mejor or p.orden > mejor.orden then mejor = p end
	end
	return mejor
end

local function etiquetaDe(clase, rama)
	local dc = M.DatosClase and M.DatosClase(clase)
	local lista = PA.Ramas(clase) or {}
	for i, r in ipairs(lista) do
		if r == rama then
			for _, sp in pairs(dc and dc.especialidades or {}) do
				if sp.indice == i and sp.nombre then return sp.nombre end
			end
		end
	end
	return rama
end

-- Puntos por rama: el árbol vivo (Arbol.lua) o la lectura clásica.
local function puntosPorRama()
	local out = {}
	local T = M.Arbol
	local vivo = T and T.Actual and T.Actual()
	if vivo and not vivo.foto and type(vivo.specs) == "table" then
		for i, s in ipairs(vivo.specs) do out[i] = s.gastado or 0 end
		return out
	end
	local nTabs = num(llamar(rawget(_G, "GetNumTalentTabs")))
	local info = rawget(_G, "GetTalentTabInfo")
	for i = 1, nTabs or 0 do
		local _, _, gastado = llamar(info, i)
		out[i] = num(gastado) or 0
	end
	return out
end

function E.Rama()
	if ramaCache then return ramaCache[1], ramaCache[2], ramaCache[3] end
	local yo = E.Jugador()
	local clase = yo.clase
	local lista = PA.Ramas(clase)
	if not lista then return nil, nil, nil end
	local clave, fuente
	local elegido = ajuste("gear.spec." .. clase, "auto")
	if type(elegido) == "string" and PA.BASE[clase][elegido] then
		clave, fuente = elegido, "ajuste"
	end
	if not clave then
		local p = puestoActual()
		if p and p.rama and PA.BASE[clase][p.rama] then clave, fuente = p.rama, "build" end
	end
	if not clave then
		local mejor, cuanto = nil, 0
		for i, n in ipairs(puntosPorRama()) do
			if n > cuanto and lista[i] then mejor, cuanto = lista[i], n end
		end
		if mejor then clave, fuente = mejor, "talentos" end
	end
	if not clave then clave, fuente = lista.fabrica, "fabrica" end
	ramaCache = { clave, etiquetaDe(clase, clave), fuente }
	return clave, ramaCache[2], fuente
end

function E.Pesos(clase, rama, nivel)
	if clase then return PA.De(clase, rama, nivel) end
	local p = puestoActual()
	local yo = E.Jugador()
	local elegido = ajuste("gear.spec." .. (yo.clase or ""), "auto")
	local porAjuste = type(elegido) == "string" and PA.BASE[yo.clase or ""] and PA.BASE[yo.clase][elegido]
	if p and not porAjuste then return p.pesos end
	return PA.De(yo.clase, (E.Rama()), yo.nivel)
end

function E.PonerPesos(dueno, pesos, etiqueta, rama)
	if type(dueno) ~= "string" or type(pesos) ~= "table" then return end
	ordenPuestos = ordenPuestos + 1
	puestos[dueno] = { pesos = pesos, etiqueta = etiqueta, rama = rama, orden = ordenPuestos }
	E.Invalidar("pesos")
end

function E.QuitarPesos(dueno)
	if dueno and puestos[dueno] then
		puestos[dueno] = nil
		E.Invalidar("pesos")
	end
end

function E.PesosDe(dueno)
	local p = dueno and puestos[dueno]
	return p and p.pesos or nil, p and p.etiqueta or nil
end

---------------------------------------------------------------------------
-- Puntuar
---------------------------------------------------------------------------

local function puntuar(info, w, comoSegunda)
	local s = 0
	for k, v in pairs(info.stats) do
		if k == "dps" then
			if A_DISTANCIA[info.inv] then
				s = s + (w.rdps or 0) * v
			elseif CUERPO[info.inv] then
				s = s + (w.dps or 0) * v * (comoSegunda and SEGUNDA_MITAD or 1)
			end
		else
			s = s + (w[k] or 0) * v
		end
	end
	return s
end

-- 1.7.7 (32): la velocidad del arma cuenta para los golpes del arma. Un golpe instantáneo (Golpe mortal, Abrumar,
-- Torbellino, Golpe de tormenta) pega con el daño de un golpe del arma más tu poder de ataque / 14 por su velocidad: con el
-- mismo DPS, el arma lenta pega más en cada uno. Los pesos traen `golpes` (cuántos de esos golpes por segundo da la rama,
-- PesosAlfa.lua); entre dos armas de la mano principal se le suma a la más lenta
--     golpes × (su velocidad − la de la otra) × (su DPS + poder de ataque / 14) × peso del DPS
-- Nunca en la otra mano. Si a una de las dos le falta la velocidad (los datos de Alfa aún no están o es de Forever), se
-- compara como antes. Que Forever no normalice la velocidad es lo del clásico: se mide con su sonda.
local MANO_PRINCIPAL = { [13] = true, [17] = true, [21] = true }
local function velDe(info)
	if info.vel ~= nil then return info.vel or nil end
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.ObjetosListos and AD.Objeto and info.id) or not llamar(AD.ObjetosListos) then return nil end
	local o = llamar(AD.Objeto, info.id)
	local v = type(o) == "table" and tonumber(o.velocidad) or nil
	info.vel = (v and v > 0) and v / 1000 or false
	return info.vel or nil
end
E.Velocidad = function(x) local info = E.Info(x) return info and velDe(info) or nil end

local function poderAtaque()
	local b, p, n = llamar(rawget(_G, "UnitAttackPower"), "player")
	return (num(b) or 0) + (num(p) or 0) + (num(n) or 0)
end

-- -> lo que se le suma al nuevo, lo que se le suma al viejo (en puntos)
local function porVelocidad(nuevo, viejo, w)
	local g = w and tonumber(w.golpes)
	if not (g and g > 0 and nuevo and viejo and MANO_PRINCIPAL[nuevo.inv] and MANO_PRINCIPAL[viejo.inv]) then return 0, 0 end
	local dn, dv = nuevo.stats and nuevo.stats.dps, viejo.stats and viejo.stats.dps
	if not (dn and dv) then return 0, 0 end
	local vn, vv = velDe(nuevo), velDe(viejo)
	if not (vn and vv) or vn == vv then return 0, 0 end
	local ap = poderAtaque() / 14
	local wd = w.dps or 0
	if vn > vv then return g * (vn - vv) * (dn + ap) * wd, 0 end
	return 0, g * (vv - vn) * (dv + ap) * wd
end
E.PorVelocidad = porVelocidad

function E.Puntuar(x, pesos, comoSegunda)
	local info = E.Info(x)
	if not info then return nil end
	local w = pesos or E.Pesos()
	if not w then return nil end
	if not E.Usable(info) then return nil end
	if comoSegunda == nil then comoSegunda = DE_SEGUNDA[info.inv] or false end
	return puntuar(info, w, comoSegunda)
end

---------------------------------------------------------------------------
-- Lo que llevas puesto y lo que espera en las bolsas
---------------------------------------------------------------------------

local puesto = {} -- ranura -> { enlace, info, puntos } | false
local puestoSucio = true

local function leerPuesto(w)
	if not puestoSucio then return end
	puestoSucio = false
	for r = 1, 18 do
		local l = leer(llamar(rawget(_G, "GetInventoryItemLink"), "player", r))
		if type(l) == "string" then
			local info = E.Info(l)
			puesto[r] = { enlace = l, id = idDe(l), info = info,
				puntos = info and puntuar(info, w, r == SEGUNDA) or 0 }
		else
			puesto[r] = false
		end
	end
end

local bolsa = { principal = {}, segunda = {} } -- { p1, l1, p2, l2 } por tipo
local bolsaSucia = true

local function anotarMejor(t, l, p)
	if not t.p1 or p > t.p1 then
		t.p2, t.l2 = t.p1, t.l1
		t.p1, t.l1 = p, l
	elseif not t.p2 or p > t.p2 then
		t.p2, t.l2 = p, l
	end
end

local function leerBolsas(w)
	if not bolsaSucia or enCombate() then return end
	bolsaSucia = false
	bolsa.principal, bolsa.segunda = {}, {}
	if not ajuste("gear.useBags", true) then return end
	local C = rawget(_G, "C_Container")
	if not (C and C.GetContainerNumSlots and C.GetContainerItemLink) then return end
	local doble = dosArmas()
	for b = 0, 4 do
		for s = 1, N.BolsaCasillas(b) do -- 1.8.4 (extra 1): la lectura de todos
			local l = leer(N.BolsaEnlace(b, s))
			local info = type(l) == "string" and E.Info(l)
			if info and (UNA_MANO[info.inv] or DE_SEGUNDA[info.inv]) and E.Usable(info) then
				local yo = E.Jugador()
				if (yo.nivel or 1) >= (info.nivelMin or 0) then
					if UNA_MANO[info.inv] then anotarMejor(bolsa.principal, l, puntuar(info, w, false)) end
					if DE_SEGUNDA[info.inv] or (doble and info.inv == 13) then
						anotarMejor(bolsa.segunda, l, puntuar(info, w, true))
					end
				end
			end
		end
	end
end

local function mejorEnBolsa(t, menos)
	if t.p1 and t.l1 ~= menos then return t.p1 end
	if t.p2 and t.l2 ~= menos then return t.p2 end
	return 0
end

local function puntosEn(r) local e = puesto[r] return e and e.puntos or 0 end

-- Una opción: poner la pieza en la ranura r contra lo que se quita.
-- 1.8.2 (39): quita2m = para ponerla tendrías que quitar tu arma de dos manos (el motivo de un escudo o una daga «peor»).
local function opcion(res, r, viejo, nuevo, vacia, quita2m)
	local delta = nuevo - viejo
	if res.delta == nil or delta > res.delta then
		res.ranura, res.viejo, res.nuevo, res.delta, res.vacia = r, viejo, nuevo, delta, vacia
		res.pct = (not vacia and viejo > 0) and (delta / viejo * 100) or nil
		res.quita2m = quita2m or nil
	end
end

local UNA = {} -- [ranura] = { ranura } (sin tablas de paso)
local function comparar(l, w, solo)
	local info = E.Info(l)
	if not info then return nil end
	w = w or E.Pesos()
	if not w then return nil end
	leerPuesto(w)
	local ranuras = RANURAS[info.inv]
	if solo then
		local va
		for _, r in ipairs(ranuras) do if r == solo then va = true end end
		if va and #ranuras > 1 then
			UNA[solo] = UNA[solo] or { solo }
			ranuras = UNA[solo]
		end
	end
	local usable, razon, desde = E.Usable(info)
	local res = { usable = usable, razon = razon, nivelMin = desde }
	local id = info.id
	for _, r in ipairs(ranuras) do
		local e = puesto[r]
		if e and e.id == id then res.puesto = true end
	end
	local yo = E.Jugador()
	local comoSegunda = DE_SEGUNDA[info.inv] or false
	res.puntos = puntuar(info, w, comoSegunda)
	if info.inv == DOS_MANOS then
		local antes = puntosEn(PRINCIPAL) + puntosEn(SEGUNDA)
		local mas, menos = porVelocidad(info, puesto[PRINCIPAL] and puesto[PRINCIPAL].info, w)
		opcion(res, PRINCIPAL, antes + menos, res.puntos + mas, not (puesto[PRINCIPAL] or puesto[SEGUNDA]))
	elseif #ranuras == 2 and (info.inv == 11 or info.inv == 12) then
		-- Anillos y abalorios: contra el más flojo, o contra su misma copia.
		local a, b = ranuras[1], ranuras[2]
		local ea, eb = puesto[a], puesto[b]
		if ea and ea.id == id then
			opcion(res, a, ea.puntos, res.puntos, false)
		elseif eb and eb.id == id then
			opcion(res, b, eb.puntos, res.puntos, false)
		else
			local r = (not ea and a) or (not eb and b) or (puntosEn(a) <= puntosEn(b) and a or b)
			opcion(res, r, puntosEn(r), res.puntos, not puesto[r])
		end
	else
		local mano2 = puesto[PRINCIPAL] and puesto[PRINCIPAL].info and puesto[PRINCIPAL].info.inv == DOS_MANOS
		leerBolsas(w)
		for _, r in ipairs(ranuras) do
			if r == SEGUNDA and info.inv == 13 and not dosArmas() then
				-- Sin dos armas, un arma de una mano solo va en la principal.
			elseif r == PRINCIPAL and mano2 then
				-- Quitar el de dos manos: la otra mano se llena con lo mejor de las bolsas.
				local otra = mejorEnBolsa(bolsa.segunda, l)
				local mas, menos = porVelocidad(info, puesto[PRINCIPAL].info, w)
				opcion(res, r, puntosEn(PRINCIPAL) + menos, puntuar(info, w, false) + otra + mas, false, true)
			elseif r == SEGUNDA and mano2 then
				local otra = mejorEnBolsa(bolsa.principal, l)
				opcion(res, r, puntosEn(PRINCIPAL), puntuar(info, w, true) + otra, false, true)
			else
				local nuevo = (r == SEGUNDA) and puntuar(info, w, true) or (r == PRINCIPAL and puntuar(info, w, false) or res.puntos)
				local mas, menos = 0, 0
				if r == PRINCIPAL then mas, menos = porVelocidad(info, puesto[PRINCIPAL] and puesto[PRINCIPAL].info, w) end
				opcion(res, r, puntosEn(r) + menos, nuevo + mas, not puesto[r])
			end
		end
	end
	if not res.ranura then res.ranura = ranuras[1] end
	res.ahora = usable and (yo.nivel or 1) >= (desde or 0)
	-- 1.9.9: de lo que quitaría, el juego aún no da los datos (se le contaba 0 y cualquier cosa parecía mejora).
	local function sinDatos(r) return puesto[r] and not puesto[r].info end
	if sinDatos(res.ranura) or (info.inv == DOS_MANOS or res.quita2m) and (sinDatos(PRINCIPAL) or sinDatos(SEGUNDA)) then res.incompleto = true end
	return res
end

-- 1.9.9: con otros pesos (un plan de talentos que no es el activo), lo puesto y las bolsas se leen aparte: los de siempre
-- no se tocan. Se queda solo lo del último juego de pesos.
local otro -- { w, puesto, bolsa, puestoSucio, bolsaSucia }
local cambios = 0 -- (sube con cada E.Invalidar y cada cambio de bolsas)
local function conPesos(l, w, solo)
	if not otro or otro.w ~= w or otro.cambios ~= cambios then
		otro = { w = w, cambios = cambios, puesto = {}, bolsa = { principal = {}, segunda = {} }, puestoSucio = true, bolsaSucia = true }
	end
	local t, a, b, c, d = otro, puesto, bolsa, puestoSucio, bolsaSucia
	puesto, bolsa, puestoSucio, bolsaSucia = t.puesto, t.bolsa, t.puestoSucio, t.bolsaSucia
	local antes = cambios
	local ok, r = pcall(comparar, l, w, solo)
	t.puesto, t.bolsa, t.puestoSucio, t.bolsaSucia = puesto, bolsa, puestoSucio, bolsaSucia
	puesto, bolsa, puestoSucio, bolsaSucia = a, b, c, d
	if cambios ~= antes then puestoSucio, bolsaSucia = true, true end
	if not ok then N.Error(r) return nil end
	return r
end

function E.Comparar(l)
	if type(l) ~= "string" and type(l) ~= "number" then return nil end
	local hit = resultados[l]
	if hit ~= nil then return hit or nil end
	local r = comparar(l)
	if r == nil and faltan[idDe(l) or 0] then return nil end
	nResultados = guardar(resultados, l, r or false, nResultados)
	return r
end

-- ¿Vale la pena? (el mínimo de gear.minUpgrade; con la ranura vacía o sin nada que comparar, sí) -> bool
local function alcanzaMinimo(r)
	if r.vacia or not r.pct then return true end
	return r.pct >= (tonumber(ajuste("gear.minUpgrade", 1)) or 0)
end

function E.EsMejora(l)
	local r = E.Comparar(l)
	if not (r and r.ahora and not r.puesto and not r.incompleto and r.delta and r.delta > 0) then return false end
	return alcanzaMinimo(r), r.delta, r.pct
end

-- 1.9.9: la única cuenta de «¿qué me mejora?» (arriba, en la cabecera). Antes la hacían por su lado «Para ti» (ParaTi.lua),
-- la página «Equipo» (dos veces, Equipo.lua) y tu pieza más floja (Floja.lua): tres respuestas distintas a lo mismo (un arma
-- de dos manos contra una sola mano, una de una mano sin la que ya trae en las bolsas, el arma lenta sin su ventaja).
function E.QueMejora(x, op)
	local cat, w, solo = op and op.catalogo, op and op.pesos, op and op.ranura
	local info, aprox
	if type(x) == "table" then info, aprox = x, x.aprox
	elseif cat ~= "solo" then info = E.Info(x) end
	if not info and cat then info, aprox = E.DeCatalogo(x), true end
	if not info or not RANURAS[info.inv or 0] then return nil end
	if w and w == E.Pesos() then w = nil end
	local c
	if w then c = conPesos(info, w, solo)
	elseif solo or type(x) == "table" or aprox then c = comparar(info, nil, solo)
	else c = E.Comparar(x) end
	if not c then return nil end
	local r = {}
	for k, v in pairs(c) do r[k] = v end
	r.id, r.inv, r.aprox = info.id, info.inv, aprox or nil
	r.gana = (r.usable and not r.puesto and not r.incompleto and (r.delta or 0) > 0) and true or false
	r.mejora = r.gana and r.ahora and alcanzaMinimo(r) or false
	r.luego = r.gana and not r.ahora or false
	return r
end

function E.LlenaHueco(l)
	local r = E.Comparar(l)
	return (r and r.ahora and not r.puesto and r.vacia and (r.puntos or 0) >= 0) and true or false
end

function E.Flecha(l)
	if type(l) ~= "string" or not E.Activo() or ajuste("gear.bagArrows", true) == false then return false end
	if N.Oculto and N.Oculto() then return false end
	return (E.EsMejora(l) or E.LlenaHueco(l)) and true or false
end

-- 1.7.7 (30): al subir de nivel no cambió tu bolsa, cambiaste tú. Lo que llevas en las bolsas y pide un nivel de los que
-- acabas de subir (más de `antes`, hasta el tuyo): la mejor mejora de cada ranura (gana al menos gear.minUpgrade o llena
-- un hueco). Lo que espera a que aprendas Placas o Malla no se ofrece: se cuenta aparte con su hechizo.
-- -> { { enlace, ranura, pct, vacia } } (de más a menos), hechizo | nil, cuantas esperan el hechizo ; nil en combate
function E.YaPuedes(antes)
	if enCombate() or not E.Activo() then return nil end
	local C = rawget(_G, "C_Container")
	if not (C and C.GetContainerNumSlots and C.GetContainerItemLink) then return {}, nil, 0 end
	local yo = E.Jugador()
	local nivel = yo.nivel or 1
	antes = tonumber(antes) or (nivel - 1)
	local porRanura, vistos, nAprender, hechizo = {}, {}, 0, nil
	for b = 0, 4 do
		for s = 1, N.BolsaCasillas(b) do -- 1.8.4 (extra 1): la lectura de todos
			local l = leer(N.BolsaEnlace(b, s))
			local info = type(l) == "string" and not vistos[l] and E.Info(l)
			if info then
				vistos[l] = true
				local usable, razon, desde = E.Usable(info)
				desde = desde or 0
				if desde > antes and desde <= nivel then
					if usable then
						local si, delta, pct = E.EsMejora(l)
						local r = E.Comparar(l)
						if not si and E.LlenaHueco(l) then si, delta = true, r and r.puntos or 0 end
						if si and r and r.ranura then
							local ya = porRanura[r.ranura]
							if not ya or (delta or 0) > ya.delta then
								porRanura[r.ranura] = { enlace = l, ranura = r.ranura, pct = pct, vacia = r.vacia or nil, delta = delta or 0 }
							end
						end
					elseif razon == "learn" then
						nAprender = nAprender + 1
						hechizo = hechizo or HECHIZO_ARMADURA[info.subclase or 0]
					end
				end
			end
		end
	end
	local lista = {}
	for _, x in pairs(porRanura) do lista[#lista + 1] = x end
	table.sort(lista, function(a, b) if a.delta ~= b.delta then return a.delta > b.delta end return a.ranura < b.ranura end)
	return lista, hechizo, nAprender
end

-- 1.7.7 (36): «Para ti: +12 % · Cabeza» para una tirada de botín (o cualquier objeto): solo si es mejora que te puedes
-- poner ya y con el ajuste de las líneas de mejora (gear.tooltip). Si no es mejora, nada. Alfa nunca tira por ti.
-- -> texto | nil
function E.ParaTi(enlace)
	if type(enlace) ~= "string" or not E.Activo() or ajuste("gear.tooltip", true) == false then return nil end
	local si, _, pct = E.EsMejora(enlace)
	local r = E.Comparar(enlace)
	if not r then return nil end
	local gana
	if si and pct then
		gana = E.TextoGanancia(pct)
	elseif (si and r.vacia) or E.LlenaHueco(enlace) then
		gana = L["ranura vacía"]
	end
	if not gana then return nil end
	local ranura = r.ranura and E.NombreRanura(r.ranura)
	return format(L["Para ti: %s"], ranura and (gana .. " · " .. ranura) or gana)
end

-- 1.7.7 (40): medir el equipo en tu PC, sin nombres ni red: cuántas mejoras te ofreció Alfa y qué hiciste con ellas.
--   E.Anotar(que, id)   que = "ofrecida" | "puesta" | "estano" | "ignorada" | "tirada"
-- Suma en N.Uso (página «equipo.avisos», que no es una página: sus claves son estas) y deja un registro corto por
-- personaje (N.DatosPersonaje("builds").medirEquipo: los últimos E.MEDIR_TOPE, { t, q, id }). Lo lee tools/leer_juego.py.
E.MEDIR = { ofrecida = true, puesta = true, estano = true, ignorada = true, tirada = true }
E.MEDIR_TOPE = 30
function E.Anotar(que, id)
	if not E.MEDIR[que] then return end
	local Us = N.Uso
	if Us and Us.Anotar then pcall(Us.Anotar, "equipo.avisos", que) end
	local d = N.DatosPersonaje and N.DatosPersonaje(M.ID)
	if type(d) ~= "table" then return end
	if type(d.medirEquipo) ~= "table" then d.medirEquipo = {} end
	local r = d.medirEquipo
	r[#r + 1] = { t = time and time() or 0, q = que, id = tonumber(id) or nil }
	while #r > E.MEDIR_TOPE do table.remove(r, 1) end
end

-- 1.7.9 (79): cada pieza nueva que se puede poner lleva su decisión: se ofreció o por qué no. Antes solo se anotaba
-- la oferta que salía: con 0 ofertas no se sabía si no hubo mejoras o si algo las calló. Es solo medir: nada se frena.
--   E.Decidir(id, que)   que = "ofrecida" | "cola" (detrás de otra oferta) | "pelea" | "calma" (el aviso esperó o se calló)
--                        | "peor" | "poco" (menos de gear.minUpgrade) | "igual" (ya la llevas) | "nivel" | "nopuedes"
--                        | "sindatos" (el juego aún no la conocía) | "aparte" («Esta no», la guía, basura) | "dosmanos"
--                        | "apagado"
--   Una pieza, una decisión por sesión: la de después corrige a la de antes («cola» o «pelea» -> «ofrecida»), salvo
--   «ofrecida», que ya es la final. N.DatosPersonaje("builds").decisionEquipo = { l = { {t, id, q} } (los últimos
--   E.DECISION_TOPE), n = { [que] = cuántas }, apagada = desde cuándo (qol.wearOffer o gear.enabled apagado) }.
--   E.PorQueNo(enlace) -> que | nil (nil = es mejora que te puedes poner ya). Lo lee tools/leer_juego.py.
E.DECISION = { ofrecida = true, cola = true, pelea = true, calma = true, peor = true, poco = true, igual = true, nivel = true,
	nopuedes = true, sindatos = true, aparte = true, dosmanos = true, apagado = true }
E.DECISION_TOPE = 30
E.decididas = {} -- id -> su renglón de esta sesión
local CON_MOTIVO = { peor = true, poco = true, nivel = true, nopuedes = true } -- 1.8.2 (39)
local motivos = {} -- 1.8.2 (39): id -> el motivo de la última E.PorQueNo (lo guarda E.Decidir)

local function registroDecision()
	local d = N.DatosPersonaje and N.DatosPersonaje(M.ID)
	if type(d) ~= "table" then return nil end
	local r = d.decisionEquipo
	if type(r) ~= "table" then r = {} d.decisionEquipo = r end
	if type(r.l) ~= "table" then r.l = {} end
	if type(r.n) ~= "table" then r.n = {} end
	return r
end

function E.Decidir(id, que)
	id = tonumber(id)
	if not (id and E.DECISION[que]) then return end
	local x = E.decididas[id]
	if x and (x.q == que or x.q == "ofrecida") then return end
	local r = registroDecision()
	if not r then return end
	local t = time and time() or 0
	if x then
		r.n[x.q] = math.max(0, (tonumber(r.n[x.q]) or 1) - 1)
		x.q, x.t = que, t
	else
		x = { t = t, id = id, q = que }
		E.decididas[id] = x
		r.l[#r.l + 1] = x
		while #r.l > E.DECISION_TOPE do table.remove(r.l, 1) end
	end
	-- 1.8.2 (39): y por qué (el motivo de E.PorQueNo: «str:-3», «2m», «skill», «nv:41»)
	x.p = CON_MOTIVO[que] and motivos[id] or nil
	r.n[que] = (tonumber(r.n[que]) or 0) + 1
end

function E.PorQueNo(l)
	if not E.Activo() then return "apagado" end
	local r = E.Comparar(l)
	if not r then return "sindatos" end
	local id = idDe(l)
	if id then motivos[id] = nil end
	local que
	if not r.usable then que = "nopuedes"
	elseif r.puesto then return "igual"
	elseif not r.ahora then que = "nivel"
	elseif not r.delta then return "sindatos"
	elseif r.delta <= 0 then que = "peor"
	elseif E.EsMejora(l) then return nil
	else que = "poco" end
	if id then motivos[id] = E.Motivo(l) end
	return que
end

-- 1.8.2 (39): Toxic recibió 6 piezas y ninguna se le ofreció; el registro solo decía «peor». Ahora la decisión y la
-- línea del globo dicen por qué, con una sola cuenta (esta): lo que hay que quitar para ponértela, la estadística que
-- más pierdes contra lo que llevas, el nivel o el motivo de E.Usable.
local function cifra(v)
	if v == floor(v) then return format("%+d", v) end
	return format("%+.1f", v)
end

-- La estadística que más pesa en contra (en puntos de tus pesos) entre la pieza nueva y lo que quitas -> clave, cuánto
local function loQueMasPierdes(info, r, w)
	local quitas = {}
	if info.inv == DOS_MANOS then
		quitas[1] = puesto[PRINCIPAL] and puesto[PRINCIPAL].info
		quitas[2] = puesto[SEGUNDA] and puesto[SEGUNDA].info
	else
		quitas[1] = r.ranura and puesto[r.ranura] and puesto[r.ranura].info
	end
	local antes = {}
	for _, q in pairs(quitas) do
		for k, v in pairs(q and q.stats or {}) do antes[k] = (antes[k] or 0) + v end
	end
	local peso = function(k)
		if k == "dps" then
			if A_DISTANCIA[info.inv] then return w.rdps or 0 end
			return CUERPO[info.inv] and (w.dps or 0) * ((r.ranura == SEGUNDA) and SEGUNDA_MITAD or 1) or 0
		end
		return w[k] or 0
	end
	local peor, cuanto, enPuntos
	local function mirar(k)
		local d = (info.stats[k] or 0) - (antes[k] or 0)
		local p = peso(k) * d
		if d < 0 and p < 0 and (not enPuntos or p < enPuntos) then peor, cuanto, enPuntos = k, d, p end
	end
	for k in pairs(info.stats) do mirar(k) end
	for k in pairs(antes) do if info.stats[k] == nil then mirar(k) end end
	return peor, cuanto
end

function E.Motivo(l)
	local r = E.Comparar(l)
	if not r or r.puesto then return nil end
	if not r.usable then return r.razon end
	if not r.ahora then return r.nivelMin and ("nv:" .. r.nivelMin) or nil end
	if not r.delta or E.EsMejora(l) then return nil end
	if r.quita2m then return "2m" end
	local info, w = E.Info(l), E.Pesos()
	if not (info and w) then return nil end
	local k, d = loQueMasPierdes(info, r, w)
	if not k then return nil end
	d = floor(d * 10 + 0.5) / 10
	return k .. ":" .. (d == floor(d) and format("%d", d) or format("%.1f", d))
end

local RAZON -- (los textos se leen al usarlos)
function E.TextoMotivo(c)
	if type(c) ~= "string" then return nil end
	RAZON = RAZON or {
		class = L["no es para tu clase"], armor = L["armadura que no puedes llevar"],
		weapon = L["arma que no puedes usar"], dualwield = L["necesitas llevar dos armas"],
		skill = L["te falta entrenar esa arma"],
		-- 1.7.7 (29): placas o malla con el nivel, pero aún sin aprenderlas con tu instructor
		learn = L["aprende Placas o Malla con tu instructor"],
		["2m"] = L["quitas tu arma de dos manos"],
	}
	if RAZON[c] then return RAZON[c] end
	local nv = tonumber(c:match("^nv:(%d+)$"))
	if nv then return format(L["desde el nivel %d"], nv) end
	local k, d = c:match("^(%a+):(%-?[%d%.]+)$")
	local nombre = k and NOMBRE_STAT[k] and rawget(_G, NOMBRE_STAT[k])
	if type(nombre) ~= "string" or nombre == "" or not tonumber(d) then return nil end
	return cifra(tonumber(d)) .. " " .. nombre
end

function E.PorQue(l) return E.TextoMotivo(E.Motivo(l)) end

-- Si la oferta está apagada, las piezas nuevas ni se miran: se anota desde cuándo (y se borra al prenderla).
function E.AnotarApagada()
	local r = registroDecision()
	if not r then return end
	local off = N.Ajuste and N.Ajuste("qol.wearOffer") == false or not E.Activo()
	r.apagada = off and (tonumber(r.apagada) or (time and time()) or 0) or nil
end

---------------------------------------------------------------------------
-- Textos
---------------------------------------------------------------------------

function E.TextoGanancia(pct)
	pct = tonumber(pct)
	if not pct then return nil end
	if pct >= 100 then return L["mucho mejor"], true end
	local n = floor(abs(pct) + 0.5)
	if n == 0 then return (pct >= 0 and "+<1 %" or "-<1 %"), false end
	return (pct >= 0 and "+" or "-") .. n .. " %", false
end

function E.NombreRanura(r)
	local g = r and NOMBRE_RANURA[r]
	local t = g and rawget(_G, g)
	return type(t) == "string" and t or nil
end

---------------------------------------------------------------------------
-- Cuándo se rehace
---------------------------------------------------------------------------

local function vaciar(t) for k in pairs(t) do t[k] = nil end end

function E.Invalidar(que)
	vaciar(resultados) nResultados = 0
	cambios = cambios + 1
	if que == nil or que == "objetos" then vaciar(infos) nInfos = 0 end
	if que == nil or que == "pesos" or que == "talentos" or que == "nivel" then ramaCache = nil end
	if que == nil then jugadorListo = false end
	if que == "nivel" or que == nil then habilidades = nil vaciar(sabidas) end
	puestoSucio, bolsaSucia = true, true
	aviso()
end

aviso = function()
	if N.UnaSiNo then
		N.UnaSiNo("equipo.aviso", 0.2, function() N.Emitir("ALFA_EQUIPO") end)
	else
		N.Emitir("ALFA_EQUIPO")
	end
end

if N.Evento then
	N.Evento("PLAYER_ENTERING_WORLD", function() E.Invalidar() end)
	-- El nivel nuevo llega en el evento (UnitLevel puede dar todavía el viejo).
	N.Evento("PLAYER_LEVEL_UP", function(_, nivel)
		E.Jugador()
		jugador.nivel = num(nivel) or num(UnitLevel("player")) or jugador.nivel
		E.Invalidar("nivel")
	end)
	N.Evento("PLAYER_EQUIPMENT_CHANGED", function() E.Invalidar("puesto") end)
	-- 1.9.8: lo que contestó vacío y ahora sí llegó (E.Info lo había dejado para después).
	N.Evento("GET_ITEM_INFO_RECEIVED", function(_, id)
		id = num(id)
		if not (id and vacios[id] and llegaron(id)) then return end
		vacios[id] = nil
		E.Invalidar("objetos")
	end)
	N.Evento("BAG_UPDATE_DELAYED", function()
		bolsaSucia = true
		cambios = cambios + 1
		vaciar(resultados) nResultados = 0
	end)
	N.Evento("SKILL_LINES_CHANGED", function() habilidades = nil E.Invalidar("puesto") end)
	-- 1.7.7 (29): aprendiste Placas o Malla con tu instructor.
	local function aprendio()
		if next(sabidas) == nil then return end
		for h, v in pairs(sabidas) do
			if conoce(h) ~= v then
				vaciar(sabidas)
				return E.Invalidar("puesto")
			end
		end
	end
	-- (Forever avisa con LEARNED_SPELL_IN_SKILL_LINE; LEARNED_SPELL_IN_TAB es el nombre viejo: los dos)
	N.Evento("LEARNED_SPELL_IN_SKILL_LINE", aprendio)
	N.Evento("LEARNED_SPELL_IN_TAB", aprendio)
	N.Evento("SPELLS_CHANGED", aprendio)
	for _, ev in ipairs({ "CHARACTER_POINTS_CHANGED", "TRAIT_CONFIG_UPDATED", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE" }) do
		N.Evento(ev, function() E.Invalidar("talentos") end)
	end
end
if N.Escuchar then
	N.Escuchar("SETTING_CHANGED", function(ruta)
		if ruta == "" or (type(ruta) == "string" and ruta:sub(1, 5) == "gear.") then E.Invalidar("pesos") end
		if ruta == "" or ruta == "qol" or ruta == "qol.wearOffer" or ruta == "gear" or ruta == "gear.enabled" then E.AnotarApagada() end -- 1.7.9 (79)
	end)
end
if N.AlConectar then N.AlConectar(function() E.AnotarApagada() end) end -- 1.7.9 (79)

-- 1.7.7 (29): ¿frenar las placas sin aprender era necesario? (callada: solo sale cuando la sonda ya lo vio)
if N.AlConectar then
	N.AlConectar(function()
		if not N.PorProbar then return end
		N.PorProbar({ id = "builds.armadura", modulo = M.ID, orden = 71, callado = true,
			titulo = L["¿Alfa sabe si ya aprendiste Placas o Malla?"],
			paso = L["Al llegar al 40, antes de entrenar, mira una pieza de placas o malla de tus bolsas: no debe llevar flecha verde."],
			hecho = function()
				local d = N.DatosPersonaje(M.ID)
				local v = type(d) == "table" and d.sondaArmadura
				if v == "si" then return "si", L["Sin aprenderla, el juego decía que sí te la podías poner: Alfa ya no la ofrece."] end
				if v == "no" then return "si", L["Sin aprenderla, el juego ya decía que no te la podías poner."] end
				return nil
			end })
	end)
end
