-- Alfa - Combate: la prioridad propia de Alfa (toxic3000 / La Jauría). GPL-3.0.
--
-- Lee la lista de tu clase y especialización (Prioridades.lua) con datos de
-- tu personaje y devuelve, en orden, lo que conviene presionar: nada más. No
-- aprieta nada.
--   * Cada habilidad se busca por su nombre: vale el rango más alto que
--     conozcas, y solo entra lo que ya aprendiste (la lista crece contigo).
--   * C_Spell.IsSpellUsable decide lo que el juego ya sabe (actitud, forma,
--     recurso, Ejecutar, Abrumar...) y C_Spell.IsSpellInRange el alcance.
--   * La recarga: C_Spell.GetSpellCooldown. Si sus tiempos llegan secretos,
--     isActive e isOnGCD (que nunca lo son) dicen si está en recarga, y lo que
--     falta se estima con tu último lanzamiento y la duración que Alfa vio
--     cuando sí se podía leer (se guarda por personaje).
--   * Los procs: el brillo oficial del hechizo (SPELL_ACTIVATION_OVERLAY_GLOW_
--     SHOW/HIDE y C_SpellActivationOverlay.IsSpellOverlayed) lo pasa al frente;
--     tus efectos se leen con C_UnitAuras.GetAuraDataBySpellName en "player".
--   * Tu ira, energía, maná y puntos de combo, el encantamiento de tu arma, tu
--     mascota, tu vida y la del enemigo (si se puede leer), lo que lanza el
--     enemigo (para cortarlo) y lo que lanzaste a este objetivo.
--   * Cuántos enemigos pelean a la vista (sus placas de nombre): con 2 o 3 o
--     más entran las habilidades de área.
-- Lo secreto o lo que no se puede leer cuenta como "no se sabe": esa
-- condición no se cumple (salvo `sobreVida`, que entonces no estorba).

local ADDON, M = ...
local N, K, L = M.N, M.K, M.L
local P = {}
M.Prioridad = P

local type, ipairs, pairs, max, min, floor, tonumber, format = type, ipairs, pairs, math.max, math.min, math.floor, tonumber, string.format
local GCD = 1.6       -- una recarga más corta que esto es la global
local VARIOS = 3      -- enemigos para las de área
local INCIERTA = 30   -- una recarga secreta de la que no sabemos cuánto falta
local NADA = {}
-- 1.5.6 (R9): la rotación corre cada 0,15 s en pelea y era el 85 % de la
-- basura de Alfa (56 KB/s). Nada de tablas nuevas por vuelta: la situación
-- (`c`), las filas, la lista de salida y los vistos se reusan; las listas
-- fijas y el orden viven fuera de la vuelta.
local FILTROS = { "HELPFUL", "HARMFUL" }
local LEIDOS = { "grupo", "mascota", "vidaMascota", "tipoPoder", "poder", "mana", "combo", "arma", "vida", "vidaObjetivo", "lanza", "tipo", "tanque" }
local ENEMIGOS_CADA = 0.5 -- s que vale la cuenta de enemigos (las placas)

local lista    -- las entradas que conoces: { def, id, nombre, buffs, con, deb, conDeb }
local rama     -- la rama elegida de tu clase
local origen   -- cómo se eligió: "ajuste", "talentos" o "clase"
local lanzado = {}  -- nombre -> { t, veces, serie } en este objetivo
local ultimo = {}   -- nombre -> cuándo lo lanzaste (cualquier objetivo)
local serie = 0     -- cambia con cada objetivo
local brillan = {}  -- nombre -> true mientras el juego lo hace brillar
local respaldo = {} -- recargas vistas, si no hay datos guardados

local function numero(v)
	if M.Secreto(v) or type(v) ~= "number" then return nil end
	return v
end

-- Las duraciones de recarga que Alfa vio (nombre -> segundos), por personaje.
local function recargas()
	local d = N.DatosPersonaje(M.ID)
	if type(d) ~= "table" then return respaldo end
	if type(d.recargas) ~= "table" then d.recargas = {} end
	return d.recargas
end

-- El id del rango más alto que conoces, por el nombre de cualquier rango.
local function resolver(id)
	local nombre = M.NombreHechizo(id)
	if not nombre then return nil end
	local sid
	if C_Spell and C_Spell.GetSpellInfo then
		local info = M.Llamar(C_Spell.GetSpellInfo, nombre)
		if type(info) == "table" and not M.Secreto(info) then sid = numero(info.spellID) end
	end
	if sid and M.Conoce(sid) then return sid, nombre end
	if M.Conoce(id) then return id, nombre end
	return nil
end

local function nombres(ids)
	if type(ids) ~= "table" then ids = { ids } end
	local out = {}
	for _, b in ipairs(ids) do
		local n = M.NombreHechizo(b)
		if n then out[#out + 1] = n end
	end
	return out
end

local function nivel() return numero(M.Llamar(UnitLevel, "player")) end

---------------------------------------------------------------------------
-- La especialización
---------------------------------------------------------------------------
function P.Ramas() return M.PRIORIDADES[M.Clase() or ""] or {} end

-- La de tus talentos según el juicio de equipo de Alfa (N.Equipo.Rama: cuenta
-- tus puntos; 1.5.0, antes el del motor): clave, "talents" | otra fuente.
local function claveMotor()
	local E = N.Equipo
	if type(E) ~= "table" or type(E.Rama) ~= "function" then return nil end
	local ok, k, _, fuente = pcall(E.Rama)
	if not (ok and type(k) == "string") then return nil end
	if fuente == "talentos" or fuente == "build" then fuente = "talents" end
	return k, fuente
end

local function elegir(defs)
	local quiero = M.Opt("rama")
	if type(quiero) == "string" and quiero ~= "auto" then
		for _, r in ipairs(defs) do if r.clave == quiero then return r, "ajuste" end end
	end
	local k, fuente = claveMotor()
	if k and fuente == "talents" then
		for _, r in ipairs(defs) do if r.clave == k then return r, "talentos" end end
	end
	for _, r in ipairs(defs) do
		for _, id in ipairs(r.firma or {}) do
			if M.Conoce(id) then return r, "talentos" end
		end
	end
	if k then
		for _, r in ipairs(defs) do if r.clave == k then return r, "clase" end end
	end
	return defs[1], "clase"
end

function P.Preparar()
	lista, rama, origen = {}, nil, nil
	local defs = P.Ramas()
	if #defs == 0 then return end
	rama, origen = elegir(defs)
	if not rama then return end
	local nv = nivel()
	for _, d in ipairs(rama.lista) do
		local porNivel = not ((d.minNivel and (not nv or nv < d.minNivel)) or (d.maxNivel and nv and nv > d.maxNivel))
		local sid, nombre
		if porNivel then sid, nombre = resolver(d.id) end
		if sid then
			local x = { def = d, id = sid, nombre = nombre }
			if d.sinBuff == true then x.buffs = { nombre }
			elseif type(d.sinBuff) == "table" then x.buffs = nombres(d.sinBuff) end
			if d.conBuff then x.con = nombres(d.conBuff) end
			if d.sinDebuff == true or d.cada then x.deb = { nombre }
			elseif type(d.sinDebuff) == "table" then x.deb = nombres(d.sinDebuff) end
			if type(d.conDebuff) == "table" then
				local otro = M.NombreHechizo(d.conDebuff.id)
				if otro then x.conDeb = { nombre = otro, cada = d.conDebuff.cada or 15, lista = { otro } } end
			end
			if d.tras then x.tras = nombres(d.tras) end
			lista[#lista + 1] = x
		end
	end
end

function P.Lista()
	if not lista then P.Preparar() end
	return lista
end

-- La rama elegida: { clave, nombre } o nil, y cómo se eligió.
function P.Rama()
	if not lista then P.Preparar() end
	return rama, origen
end

function P.Hay() return #P.Lista() > 0 end

function P.Olvidar()
	lista, rama, origen = nil, nil, nil
	if M.Actitud then M.Actitud.Olvidar() end
end
P.Resolver = resolver -- (1.9.7: Actitud.lua y VidaBaja.lua)

---------------------------------------------------------------------------
-- Lo que se lee de tu personaje y del enemigo
---------------------------------------------------------------------------
-- true (lo tienes), false (no), nil (no se puede saber). Mira tus efectos
-- y también lo que te pusieron (Alma debilitada).
local function tieneEfecto(lista_)
	local porNombre = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
	if not porNombre then return nil end
	for _, n in ipairs(lista_) do
		for _, filtro in ipairs(FILTROS) do
			local ok, a = pcall(porNombre, "player", n, filtro)
			if not ok or M.Secreto(a) then return nil end
			if a ~= nil then return true end
		end
	end
	return false
end

-- Tu efecto en el enemigo: "si", "vence" (quedan menos de 2 s) o nil (no
-- está o no se puede saber), y sus cargas si se pueden leer.
local function enObjetivo(lista_, ahora)
	local porNombre = C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName
	if not porNombre then return nil end
	for _, n in ipairs(lista_) do
		local ok, a = pcall(porNombre, "target", n, "HARMFUL|PLAYER")
		if ok and not M.Secreto(a) and type(a) == "table" then
			local fin = numero(a.expirationTime)
			local cargas = numero(a.applications)
			if fin and fin > 0 and fin - ahora < 2 then return "vence", cargas end
			return "si", cargas
		end
	end
	return nil
end

local function poder() return numero(M.Llamar(UnitPower, "player")) end

local TIPOS_PODER = { [0] = "mana", [1] = "ira", [3] = "energia" }
local function tipoPoder()
	local t = numero(M.Llamar(UnitPowerType, "player"))
	return t and TIPOS_PODER[t] or nil
end

local function manaPct()
	local v, t = numero(M.Llamar(UnitPower, "player", 0)), numero(M.Llamar(UnitPowerMax, "player", 0))
	if not (v and t and t > 0) then return nil end
	return v * 100 / t
end

local function combo()
	local tipo = Enum and Enum.PowerType and Enum.PowerType.ComboPoints or 4
	local v = numero(M.Llamar(UnitPower, "player", tipo))
	if v == nil and GetComboPoints then v = numero(M.Llamar(GetComboPoints, "player", "target")) end
	return v
end

-- La mano principal con un encantamiento temporal (imbuir, veneno, piedra de
-- afilar): true, false o nil si no se sabe (secreto o sin API). Primero
-- C_Item.GetWeaponEnchantInfo (ItemDocumentation); la global vieja solo existe
-- con las funciones de compatibilidad (Blizzard_Deprecated).
local function armaEncantada()
	local fn = C_Item and C_Item.GetWeaponEnchantInfo
	if type(fn) == "function" then
		local slot = Enum and Enum.WeaponSlot and Enum.WeaponSlot.MainHand or 0
		local lista = M.Llamar(fn, slot)
		if M.Secreto(lista) then return nil end
		if type(lista) == "table" then
			local items = lista.hasEnchant ~= nil and { lista } or lista
			for _, e in ipairs(items) do
				if type(e) == "table" then
					local tiene = M.Legible(e.hasEnchant)
					if tiene == nil then return nil end
					if tiene == true then return true end
				end
			end
			return false
		end
	end
	if type(GetWeaponEnchantInfo) ~= "function" then return nil end
	local ok, si = pcall(GetWeaponEnchantInfo)
	if not ok or M.Secreto(si) then return nil end
	return si and true or false
end

-- La vida de una unidad en %, o nil si es secreta o no se puede leer.
local function vidaPct(unidad)
	local v, t = numero(M.Llamar(UnitHealth, unidad)), numero(M.Llamar(UnitHealthMax, unidad))
	if v and t and t > 0 then return v * 100 / t end
	return nil
end

P.VidaPct = vidaPct
local unoSolo = {}
function P.Tiene(nombre) unoSolo[1] = nombre return tieneEfecto(unoSolo) end

-- true: tienes mascota; false: no; nil: no se sabe.
local function mascota()
	local hay = M.Legible(M.Llamar(UnitExists, "pet"))
	if hay == nil then return nil end
	if hay ~= true then return false end
	local muerta = M.Legible(M.Llamar(UnitIsDead, "pet"))
	if muerta == true then return false end
	return true
end

local function enGrupo()
	local si = M.Legible(M.Llamar(IsInGroup))
	if si ~= nil then return si and true or false end
	local n = numero(M.Llamar(GetNumGroupMembers))
	if n then return n > 0 end
	return nil
end

-- El enemigo lanza algo que se puede interrumpir: true, o nil si no se sabe.
local function objetivoLanza()
	local nombre, _, _, _, _, _, _, inmune = M.Llamar(UnitCastingInfo, "target")
	if not M.Secreto(nombre) and nombre == nil then
		local n2, _, _, _, _, _, inm2 = M.Llamar(UnitChannelInfo, "target")
		nombre, inmune = n2, inm2
	end
	if M.Secreto(nombre) or M.Secreto(inmune) or nombre == nil then return nil end
	if inmune == true then return false end
	return true
end

local function tipoObjetivo()
	local _, id = M.Llamar(UnitCreatureType, "target")
	return numero(id)
end

-- Varios enemigos peleando a la vista (por sus placas de nombre).
-- 1.5.6 (R9): la cuenta vale ENEMIGOS_CADA s (el juego da una lista nueva de
-- placas en cada pregunta); P.Enemigos(true) la vuelve a contar ya.
-- 1.9.7: y, en la misma vuelta, cuántos te están pegando a TI: los que te tienen de blanco (UnitThreatSituation 2 o 3).
-- nil: el juego dio la amenaza en secreto y no se sabe.
local enemigosN, enemigosEn, encimaN = 0, -math.huge, nil
local function contarEnemigos()
	if not (C_NamePlate and C_NamePlate.GetNamePlates) then return 0 end
	local placas = M.Llamar(C_NamePlate.GetNamePlates)
	if M.Secreto(placas) or type(placas) ~= "table" then return 0 end
	local n, encima, oculto = 0, 0, false
	for _, p in ipairs(placas) do
		local u = type(p) == "table" and (rawget(p, "namePlateUnitToken") or (p.UnitFrame and p.UnitFrame.unit))
		if type(u) == "string" and not M.Secreto(u) then
			local ataca = M.Legible(M.Llamar(UnitCanAttack, "player", u))
			local pelea = M.Legible(M.Llamar(UnitAffectingCombat, u))
			if ataca == true and pelea == true then
				n = n + 1
				local s = M.Llamar(UnitThreatSituation, "player", u)
				if M.Secreto(s) then oculto = true
				elseif type(s) == "number" and s >= 2 then encima = encima + 1 end
				if n >= 9 then break end
			end
		end
	end
	return n, (encima > 0 or not oculto) and encima or nil
end
function P.Enemigos(ya)
	local ahora = GetTime()
	if ya or ahora - enemigosEn >= ENEMIGOS_CADA or ahora < enemigosEn then
		enemigosN, encimaN = contarEnemigos()
		enemigosEn = ahora
	end
	return enemigosN
end
function P.Encima()
	P.Enemigos()
	return encimaN
end

function P.Varios() return P.Enemigos() >= VARIOS end

-- Lo pusiste en este objetivo hace poco (las veces que pide).
local function reciente(x, ahora)
	local d = x.def
	if not d.cada then return false end
	local c = lanzado[x.nombre]
	if not (c and c.serie == serie) then return false end
	return ahora - c.t < d.cada and c.veces >= (d.veces or 1)
end

-- El enemigo ya tiene tu efecto (no hace falta ponerlo otra vez).
local function puesto(x, ahora)
	local d = x.def
	local estado, cargas = enObjetivo(x.deb, ahora)
	if estado == "vence" then return false end
	if estado == "si" then
		if d.veces and cargas and cargas < d.veces then return false end
		return true
	end
	-- No está o no se puede leer: lo que lanzaste a este objetivo manda.
	return reciente(x, ahora)
end

-- El enemigo tiene el efecto que necesita esta habilidad (Inmolar para Conflagrar).
local function conDebuff(x, ahora)
	local cd = x.conDeb
	if enObjetivo(cd.lista, ahora) then return true end
	local c = lanzado[cd.nombre]
	return c ~= nil and c.serie == serie and ahora - c.t < cd.cada
end

-- (1.5.6, R9: `arg` en vez de una función nueva por pregunta)
local function leer(c, k, fn, arg)
	local v = c[k]
	if v == nil then
		v = fn(arg)
		if v == nil then v = NADA end
		c[k] = v
	end
	if v == NADA then return nil end
	return v
end

-- ¿Lanzaste esa habilidad hace menos de `seg`?
local function haceNombre(nombre, seg, ahora)
	local t = nombre and ultimo[nombre]
	return t ~= nil and ahora >= t and ahora - t < seg
end
function P.Hace(id, seg) return haceNombre(M.NombreHechizo(id), seg, GetTime()) end

-- 1.9.7: ¿tu objetivo se aleja? Solo si en esta pelea ya lo tuviste al alcance del arma y dejó de estarlo: uno que apenas
-- viene hacia ti también está lejos. El alcance, con un golpe de cuerpo a cuerpo que sepas.
local CUERPO = { 78, 772 }
local cercaSerie, lejosDesde
function P.NuevaPelea() cercaSerie, lejosDesde = nil, nil end
function P.SeAleja(ahora)
	if not (C_Spell and C_Spell.IsSpellInRange) then return false end
	local cerca
	for i = 1, #CUERPO do
		cerca = M.Legible(M.Llamar(C_Spell.IsSpellInRange, CUERPO[i], "target"))
		if cerca ~= nil then break end
	end
	if cerca == true then cercaSerie, lejosDesde = serie, nil return false end
	if cerca ~= false or cercaSerie ~= serie then lejosDesde = nil return false end
	lejosDesde = lejosDesde or ahora
	return ahora - lejosDesde >= 0.4
end

local function esTanque() return M.Defensas.EsTanque() end

local function cumple(x, c)
	local d = x.def
	if not d.sinObjetivo and not c.hay then return false end
	if d.soloCombate and not c.combate then return false end
	if d.fueraCombate and c.combate then return false end
	if d.aoe and c.enemigos < VARIOS then return false end
	if d.minEnemigos and c.enemigos < d.minEnemigos then return false end
	if d.solo and c.enemigos >= VARIOS then return false end
	if d.huye and not P.SeAleja(c.ahora) then return false end
	if d.encima and (not c.encima or c.encima < d.encima) then return false end
	if d.hace and haceNombre(x.nombre, d.hace, c.ahora) then return false end
	if x.tras then for i = 1, #x.tras do if haceNombre(x.tras[i], d.trasS, c.ahora) then return false end end end
	if d.mundo and M.EnGrupo() then return false end
	if d.noTanque and leer(c, "tanque", esTanque) then return false end
	if d.enGrupo ~= nil and leer(c, "grupo", enGrupo) ~= d.enGrupo then return false end
	if d.sinMascota and leer(c, "mascota", mascota) ~= false then return false end
	if d.conMascota and leer(c, "mascota", mascota) ~= true then return false end
	if d.vidaMascota then
		local v = leer(c, "vidaMascota", vidaPct, "pet")
		if not v or v > d.vidaMascota then return false end
	end
	if d.poder and leer(c, "tipoPoder", tipoPoder) ~= d.poder then return false end
	if d.minPoder or d.maxPoder then
		local p = leer(c, "poder", poder)
		if not p or (d.minPoder and p < d.minPoder) or (d.maxPoder and p > d.maxPoder) then return false end
	end
	if d.minPct or d.maxPct then
		local m = leer(c, "mana", manaPct)
		if not m or (d.minPct and m < d.minPct) or (d.maxPct and m > d.maxPct) then return false end
	end
	if d.minCombo or d.maxCombo then
		local cp = leer(c, "combo", combo)
		if not cp or (d.minCombo and cp < d.minCombo) or (d.maxCombo and cp > d.maxCombo) then return false end
	end
	if d.sinArma and leer(c, "arma", armaEncantada) ~= false then return false end
	if d.vidaPropia or d.minVidaPropia then
		local v = leer(c, "vida", vidaPct, "player")
		if not v or (d.vidaPropia and v > d.vidaPropia) or (d.minVidaPropia and v < d.minVidaPropia) then return false end
	end
	if d.bajoVida or d.sobreVida then
		local v = leer(c, "vidaObjetivo", vidaPct, "target")
		if d.bajoVida and (not v or v > d.bajoVida) then return false end
		if d.sobreVida and v and v < d.sobreVida then return false end
	end
	if d.corta and leer(c, "lanza", objetivoLanza) ~= true then return false end
	if d.tipoObjetivo then
		local t, vale = leer(c, "tipo", tipoObjetivo), false
		for _, x in ipairs(d.tipoObjetivo) do if t == x then vale = true break end end
		if not vale then return false end
	end
	if x.buffs and tieneEfecto(x.buffs) ~= false then return false end
	if x.con and tieneEfecto(x.con) ~= true then return false end
	if x.conDeb and not conDebuff(x, c.ahora) then return false end
	if x.deb and puesto(x, c.ahora) then return false end
	return true
end

---------------------------------------------------------------------------
-- La recarga
---------------------------------------------------------------------------
-- 1.5.6 (R9): lo que el juego dice de cada recarga (C_Spell.GetSpellCooldown da
-- una tabla nueva en cada pregunta) se recuerda hasta que cambia: el juego avisa
-- con SPELL_UPDATE_COOLDOWN y con cada lanzamiento tuyo (P.RecargasCambiaron),
-- y como mucho RECARGA_VALE s. Lo que falta se calcula con la hora de ahora.
local RECARGA_VALE = 1
local genRecargas = 0
local cdLeido = {} -- id -> { gen, at, hay, s, d, activa, global }
function P.RecargasCambiaron() genRecargas = genRecargas + 1 end
function P.GenRecargas() return genRecargas end

local function leerRecarga(fn, id, ahora)
	local c = cdLeido[id]
	if c and c.gen == genRecargas and ahora >= c.at and ahora - c.at < RECARGA_VALE then return c end
	if not c then c = {} cdLeido[id] = c end
	c.gen, c.at = genRecargas, ahora
	local info = M.Llamar(fn, id)
	c.hay = type(info) == "table" and not M.Secreto(info)
	if c.hay then
		c.s, c.d = numero(info.startTime), numero(info.duration)
		-- Tiempos secretos: isActive e isOnGCD nunca lo son.
		c.activa, c.global = M.Legible(info.isActive), M.Legible(info.isOnGCD)
	else
		c.s, c.d, c.activa, c.global = nil, nil, nil, nil
	end
	return c
end

-- -> segundos que faltan (0: lista), y si tiene recarga propia (más que la global)
local function recarga(x, ahora)
	local nombre = x.nombre
	local guardadas = recargas()
	local vista = tonumber(guardadas[nombre])
	local propia = (vista ~= nil and vista > GCD) or x.def.recarga == true
	local fn = C_Spell and C_Spell.GetSpellCooldown
	if fn then
		local info = leerRecarga(fn, x.id, ahora)
		if info.hay then
			local s, d = info.s, info.d
			if s and d then
				if d > GCD then
					if not vista or vista < d - 0.5 or vista > d + 0.5 then guardadas[nombre] = d end
					return max(0, s + d - ahora), true
				end
				return 0, propia
			end
			-- Tiempos secretos: isActive e isOnGCD nunca lo son.
			local activa, global = info.activa, info.global
			if activa == true and global ~= true then
				local t = ultimo[nombre]
				if t and vista then
					local r = t + vista - ahora
					return r > 0 and r or 0.5, true
				end
				return INCIERTA, true
			end
			return 0, propia
		end
	end
	local s, d = N.Cliente.RecargaHechizo(x.id)
	if d > GCD then return max(0, s + d - ahora), true end
	return 0, propia
end

-- Lo que le falta a cualquier habilidad tuya (0: lista; si no se sabe cuánto, INCIERTA).
local sueltas = {}
function P.Falta(id, nombre)
	local x = sueltas[id]
	if not x then x = { id = id, def = NADA } sueltas[id] = x end
	x.nombre = nombre or M.NombreHechizo(id) or "?"
	return (recarga(x, GetTime()))
end

local function brilla(x)
	if brillan[x.nombre] then return true end
	local f = C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed
	if not f then return false end
	return M.Legible(M.Llamar(f, x.id)) == true
end

---------------------------------------------------------------------------
-- El porqué corto ("Golpe mortal: recarga lista")
---------------------------------------------------------------------------
local MOTIVOS = {
	brillo = L["%s: el juego la activó"],
	corta = L["%s: el enemigo está lanzando"],
	reaccion = L["%s: ya se puede usar"],
	remate = L["%s: el enemigo está por caer"],
	vida = L["%s: tu vida está baja"],
	vidaMascota = L["%s: tu mascota tiene poca vida"],
	mascota = L["%s: no tienes mascota"],
	efecto = L["%s: te falta el efecto"],
	proc = L["%s: aprovecha el efecto"],
	debuff = L["%s: ponla en el enemigo"],
	area = L["%s: %d enemigos cerca"],
	combo = L["%s: %d puntos de combo"],
	mana = L["%s: te queda poco maná"],
	falta = L["%s: te falta recurso"],
	sobra = L["%s: te sobra recurso"],
	recarga = L["%s: recarga lista"],
	principal = L["%s: tu habilidad de relleno"],
	espera = L["%s: espera tu recurso"],
	casi = L["%s: casi lista"],
	defensa = L["%s: te pegan %d a la vez"],
	huye = L["%s: el enemigo se aleja"],
}

local function motivo(x, c, propia, brillando)
	local d = x.def
	if brillando then return "brillo" end
	if d.defensa then return "defensa", c.encima end
	if d.huye then return "huye" end
	if d.corta then return "corta" end
	if d.reaccion then return "reaccion" end
	if d.remate or d.bajoVida then return "remate" end
	if d.vidaPropia then return "vida" end
	if d.vidaMascota then return "vidaMascota" end
	if d.sinMascota then return "mascota" end
	if x.buffs then return "efecto" end
	if x.con then return "proc" end
	if x.deb and not d.veces then return "debuff" end
	if d.aoe or d.minEnemigos then return "area", c.enemigos end
	if d.minCombo then return "combo", leer(c, "combo", combo) or d.minCombo end
	if d.maxPct then return "mana" end
	if d.maxPoder then return "falta" end
	if d.minPoder then return "sobra" end
	if propia then return "recarga" end
	return "principal"
end

-- El texto corto de una sugerencia (de Calcular).
function P.Corto(s)
	if type(s) ~= "table" or not s.nombre then return nil end
	if s.motivo == "actitud" then
		if (s.valor or 0) > 0 then return format(L["%s, luego %s: pierdes unos %d de ira"], s.nombre, s.par.nombre or "?", s.valor), "actitud" end
		return format(L["%s, luego %s"], s.nombre, s.par.nombre or "?"), "actitud"
	end
	local clave = s.motivo or "principal"
	if s.grupo == 2 then clave = "espera" elseif s.grupo == 3 then clave = "casi" end
	local t = MOTIVOS[clave] or MOTIVOS.principal
	if clave == "area" or clave == "combo" or clave == "defensa" then return format(t, s.nombre, floor(tonumber(s.valor) or 0)), clave end
	return format(t, s.nombre), clave
end

---------------------------------------------------------------------------
-- Lo que lanzas y lo que brilla
---------------------------------------------------------------------------
function P.Lanzaste(spellID)
	genRecargas = genRecargas + 1 -- (1.5.6, R9: lo que se lanzó cambia las recargas)
	if M.Secreto(spellID) or type(spellID) ~= "number" then return end
	local nombre = M.NombreHechizo(spellID)
	if not nombre then return end
	local ahora = GetTime()
	ultimo[nombre] = ahora
	M.Defensas.Lanzo(nombre)
	local c = lanzado[nombre]
	if c and c.serie == serie and ahora - c.t < 40 then
		c.veces = c.veces + 1
		c.t = ahora
	else
		lanzado[nombre] = { t = ahora, veces = 1, serie = serie }
	end
end

function P.NuevoObjetivo() serie = serie + 1 end

-- El juego hizo brillar (o apagó) una habilidad tuya.
function P.Brillo(spellID, on)
	if M.Secreto(spellID) or type(spellID) ~= "number" then return end
	local nombre = M.NombreHechizo(spellID)
	if nombre then brillan[nombre] = on and true or nil end
end

---------------------------------------------------------------------------
-- Calcular
---------------------------------------------------------------------------
-- -> lista ordenada de { id, nombre, porque, motivo, valor, grupo (0 brilla,
--    1 lista, 2 espera recurso, 3 en recarga), resta, brilla }, si hay
--    varios enemigos y cuántos.
-- 1.5.6 (R9): lo que se reusa en cada vuelta. La lista que devuelve Calcular
-- (y sus filas) es de Prioridad: vale hasta la próxima vuelta (Rotacion.lua la
-- lee en el momento; quien quiera guardarla, que la copie).
local salida, filas, vistos, unicos = {}, {}, {}, {}
local c = {}
local function ordenFilas(a, b)
	if a.grupo ~= b.grupo then return a.grupo < b.grupo end
	if a.grupo == 3 and a.resta ~= b.resta then return a.resta < b.resta end
	return a.orden < b.orden
end

function P.Calcular(n)
	local out = salida
	for i = #out, 1, -1 do out[i] = nil end
	local entradas = P.Lista()
	if #entradas == 0 then return out, false, 0 end
	for i = 1, #LEIDOS do c[LEIDOS[i]] = nil end
	c.ahora, c.hay, c.combate, c.enemigos = GetTime(), M.HayEnemigo(), M.EnCombate(), P.Enemigos()
	c.encima = encimaN
	for k in pairs(vistos) do vistos[k] = nil end
	for k in pairs(unicos) do unicos[k] = nil end
	local usableFn = C_Spell and C_Spell.IsSpellUsable
	for i, x in ipairs(entradas) do
		local d = x.def
		if not vistos[x.id] and not (d.unico and unicos[d.unico]) and cumple(x, c) then
			local usable, sinPoder = M.Llamar(usableFn, x.id)
			usable, sinPoder = M.Legible(usable), M.Legible(sinPoder)
			if usable == true or sinPoder == true then
				local alcance
				if c.hay and not d.sinObjetivo and C_Spell and C_Spell.IsSpellInRange then
					alcance = M.Legible(M.Llamar(C_Spell.IsSpellInRange, x.id, "target"))
				end
				if alcance ~= false then
					local resta, propia = recarga(x, c.ahora)
					local luz = usable == true and resta <= 0 and brilla(x)
					if not d.defensa or (usable == true and resta <= 0) then -- (1.9.7: una defensa, solo si está lista)
					vistos[x.id] = true
					if d.unico then unicos[d.unico] = true end
					local mot, valor = motivo(x, c, propia, luz)
					local k = #out + 1
					local fila = filas[k]
					if not fila then fila = {} filas[k] = fila end
					fila.id, fila.nombre, fila.porque, fila.orden, fila.resta = x.id, x.nombre, d.porque, i, resta
					fila.brilla, fila.motivo, fila.valor = luz, mot, valor
					fila.grupo = resta > 0 and 3 or (usable == true and (luz and 0 or 1) or 2)
					fila.defensa = d.defensa
					out[k] = fila
					end
				end
			end
		end
	end
	table.sort(out, ordenFilas)
	for i = #out, (n or #out) + 1, -1 do out[i] = nil end
	return out, c.enemigos >= VARIOS, c.enemigos
end

-- Tus lanzamientos, solo los del jugador.
local ev = CreateFrame("Frame")
pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
ev:SetScript("OnEvent", function(_, evento, _, _, spellID)
	if evento == "SPELL_UPDATE_COOLDOWN" then genRecargas = genRecargas + 1 return end
	K.Llamar(P.Lanzaste, spellID)
end)
-- 1.5.6 (R9): el aviso de recargas, solo mientras la rotación está a la vista
-- (Rotacion.lua; el juego lo manda con cada hechizo).
local oyendo = false
function P.OirRecargas(si)
	si = si and true or false
	if si == oyendo then return end
	oyendo = si
	genRecargas = genRecargas + 1
	if si then pcall(ev.RegisterEvent, ev, "SPELL_UPDATE_COOLDOWN") else pcall(ev.UnregisterEvent, ev, "SPELL_UPDATE_COOLDOWN") end
end
