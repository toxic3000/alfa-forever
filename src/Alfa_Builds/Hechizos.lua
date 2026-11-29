-- Alfa - Builds: hechizos nuevos al subir y rangos viejos en tus barras (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Dos avisos de siempre (qol.levelUpSpells y qol.oldRanks, prendidos de
-- fábrica), ahora con código de Alfa; los dibuja Avisos.lua (SPELL_CARDS).
--
-- Hechizos nuevos: al subir de nivel (2 s después; fuera de instancias; en una
-- pelea, al acabarla), lo que tu instructor de clase tiene para ti justo en ese
-- nivel, de lo que Alfa leyó al visitarlo (N.HechizosDeNivel, Alfa_Inicio/Nivel.lua).
-- Sin haberlo visitado nunca, nada (el festejo del nivel ya invita a ir).
--
-- Rangos viejos: en este cliente una barra guarda el rango exacto que pusiste,
-- así que una casilla con un hechizo cuyo rango más alto ya está en tu libro
-- (mismo nombre, «Rango N» mayor) se anota. Se leen las 180 casillas de acción;
-- macros, objetos y hechizos sin rango nunca se tocan. Se respetan:
--   * los que quieres en su rango (clic derecho en el aviso): AlfaCharDB.qol.keptRanks[id]
--   * una casilla que llenaste a mano con un rango bajo sabiendo uno alto:
--     AlfaCharDB.qol.keptSlots[casilla] = id (mover un hechizo de casilla no cuenta).
-- Tras entrenar (LEARNED_SPELL_IN_TAB / SPELLS_CHANGED, un segundo después de
-- la ráfaga) y al entrar, si hay alguno sin decir. «Actualizar mis barras» pone
-- el rango alto en cada casilla (PickupSpell, PlaceAction, ClearCursor), solo
-- fuera de combate y con el cursor vacío.
-- Mientras el motor siga cargado y haga estos avisos, Alfa calla (AlfaComodidades.Manda).
--
--   Hc.Viejos() -> { { id, bestId, name, have, best, slots } }, casillas
--   Hc.Actualizar() -> casillas cambiadas | nil (espera al fin de la pelea)
--   Hc.Guardar(id, si)   dejar ese hechizo en su rango

local ADDON, M = ...
local N, L = M.N, M.L

local type, pairs, ipairs, tonumber, rawget, pcall = type, pairs, ipairs, tonumber, rawget, pcall
local sort, concat, format = table.sort, table.concat, string.format

local Hc = {}
M.Hechizos = Hc

local function seguro(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and geterrorhandler then geterrorhandler()(err) end
	return ok
end

local CASILLAS = 180
local CALMA = 1      -- segundos tras el último cambio del libro
local AL_ENTRAR = 6  -- segundos tras entrar
local MOVIDO = 30    -- segundos: un hechizo que salió de una casilla y cayó en otra se movió

local function comodidades() return rawget(_G, "AlfaComodidades") end
local function manda(clave)
	local C = comodidades()
	if not (type(C) == "table" and C.Manda and C.On) then return false end
	return C.Manda(clave) and C.On(clave)
end
local function legible(v) return N.Cliente and N.Cliente.Legible and N.Cliente.Legible(v) or v end
local function enPelea() return InCombatLockdown and InCombatLockdown() and true or false end

local function estado(clave)
	local s = rawget(_G, "AlfaCharDB")
	if type(s) ~= "table" then
		s = {}
		AlfaCharDB = s
	end
	if type(s.qol) ~= "table" then s.qol = {} end
	if type(s.qol[clave]) ~= "table" then s.qol[clave] = {} end
	return s.qol[clave]
end

---------------------------------------------------------------------------
-- Tu libro y tus barras
---------------------------------------------------------------------------
local function nombre(id)
	local S = rawget(_G, "C_Spell")
	local n
	if type(S) == "table" and S.GetSpellName then n = S.GetSpellName(id)
	elseif GetSpellInfo then n = GetSpellInfo(id) end
	n = legible(n)
	return type(n) == "string" and n ~= "" and n or nil
end

-- «Rango 3» (en cualquier idioma: su número) -> 3
function Hc.Rango(id)
	local S = rawget(_G, "C_Spell")
	local f = (type(S) == "table" and S.GetSpellSubtext) or rawget(_G, "GetSpellSubtext")
	local t = type(f) == "function" and legible(f(id)) or nil
	if type(t) ~= "string" then return nil end
	return tonumber(t:match("(%d+)"))
end

local function cadaHechizo(fn)
	local SB = rawget(_G, "C_SpellBook")
	if type(SB) == "table" and SB.GetNumSpellBookSkillLines and SB.GetSpellBookSkillLineInfo and SB.GetSpellBookItemInfo then
		local E = rawget(_G, "Enum") or {}
		local banco = E.SpellBookSpellBank and E.SpellBookSpellBank.Player or 0
		local tipo = E.SpellBookItemType and E.SpellBookItemType.Spell or 1
		for i = 1, legible(SB.GetNumSpellBookSkillLines()) or 0 do
			local linea = SB.GetSpellBookSkillLineInfo(i)
			if type(linea) == "table" then
				local desde = linea.itemIndexOffset or 0
				for k = desde + 1, desde + (linea.numSpellBookItems or 0) do
					local info = SB.GetSpellBookItemInfo(k, banco)
					if type(info) == "table" and info.spellID and info.itemType == tipo then fn(info.spellID) end
				end
			end
		end
	elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemInfo then
		for i = 1, GetNumSpellTabs() or 0 do
			local _, _, desde, cuantos = GetSpellTabInfo(i)
			for k = (desde or 0) + 1, (desde or 0) + (cuantos or 0) do
				local clase, id = GetSpellBookItemInfo(k, "spell")
				if clase == "SPELL" and id then fn(id) end
			end
		end
	end
end

-- nombre -> { rango, id } del rango más alto de tu libro
function Hc.Libro()
	local mejor = {}
	cadaHechizo(function(id)
		local n, r = nombre(id), Hc.Rango(id)
		if n and r then
			local b = mejor[n]
			if not b or r > b.rango then mejor[n] = { rango = r, id = id } end
		end
	end)
	return mejor
end

local function hayAccion(c)
	local AB = rawget(_G, "C_ActionBar")
	local f = (type(AB) == "table" and AB.HasAction) or rawget(_G, "HasAction")
	return type(f) == "function" and f(c) and true or false
end

local function hechizoEn(c)
	if not (GetActionInfo and hayAccion(c)) then return nil end
	local tipo, id = GetActionInfo(c)
	if tipo == "spell" and type(id) == "number" then return id end
	return nil
end
Hc.HechizoEn = hechizoEn

function Hc.Guardado(id) return estado("keptRanks")[id] == true end
function Hc.Guardar(id, si) estado("keptRanks")[id] = (si ~= false) or nil end
function Hc.OlvidarGuardados()
	local s = rawget(_G, "AlfaCharDB")
	if type(s) == "table" and type(s.qol) == "table" then s.qol.keptRanks, s.qol.keptSlots = nil, nil end
end

local function masAlto(id, libro)
	local r, n = Hc.Rango(id), nombre(id)
	local b = n and libro[n]
	if r and b and b.rango > r and b.id ~= id then return b, r, n end
	return nil
end

function Hc.Viejos()
	local libro = Hc.Libro()
	local fijas, porId, lista, n = estado("keptSlots"), {}, {}, 0
	for c = 1, CASILLAS do
		local id = hechizoEn(c)
		if id and fijas[c] ~= id and not Hc.Guardado(id) then
			local b, tiene, nom = masAlto(id, libro)
			if b then
				local e = porId[id]
				if not e then
					e = { id = id, bestId = b.id, name = nom, have = tiene, best = b.rango, slots = {} }
					porId[id] = e
					lista[#lista + 1] = e
				end
				e.slots[#e.slots + 1] = c
				n = n + 1
			end
		end
	end
	sort(lista, function(a, b) return a.slots[1] < b.slots[1] end)
	return lista, n
end

-- Lo que había en cada casilla la última vez: un cambio a otro hechizo es
-- tuyo, salvo que ese hechizo acabe de salir de otra casilla (lo moviste).
local visto
local cambiando = false
local levantado = {}

local function foto()
	visto = {}
	for c = 1, CASILLAS do visto[c] = hechizoEn(c) or false end
end
Hc.Foto = foto

function Hc.AlCambiarCasilla(c)
	c = N.LeerNumero(c)
	if not (visto and c and c >= 1 and c <= CASILLAS) then return end
	local id = hechizoEn(c)
	local antes = visto[c]
	visto[c] = id or false
	if cambiando then return end
	if antes and antes ~= id then levantado[antes] = GetTime and GetTime() or 0 end
	if not id or id == antes then return end
	local cuando = levantado[id]
	levantado[id] = nil
	if cuando and (not GetTime or GetTime() - cuando <= MOVIDO) then return end
	for otra, h in pairs(visto) do
		if otra ~= c and h == id then return end
	end
	if masAlto(id, Hc.Libro()) then estado("keptSlots")[c] = id end
end

---------------------------------------------------------------------------
-- Los avisos (los dibuja Avisos.lua)
---------------------------------------------------------------------------
local function tarjeta(p)
	local fn = N.Reemplazo and N.Reemplazo("SPELL_CARDS")
	if type(fn) ~= "function" then return false end
	local ok = pcall(fn, p)
	return ok
end

local dichos -- la última lista de rangos dicha en la sesión
local function firma(lista)
	local partes = {}
	for _, e in ipairs(lista) do partes[#partes + 1] = e.id .. ">" .. e.bestId .. "@" .. concat(e.slots, ".") end
	return concat(partes, ",")
end

local mostrandoRangos = false
function Hc.RevisarRangos(forzar)
	if not manda("oldRanks") or enPelea() then return false end
	local lista, n = Hc.Viejos()
	if #lista == 0 then
		dichos = nil
		if mostrandoRangos then
			mostrandoRangos = false
			tarjeta({ accion = "ocultar" })
		end
		return false
	end
	local f = firma(lista)
	if f == dichos and not forzar then return false end
	dichos = f
	mostrandoRangos = true
	tarjeta({
		modelo = { kind = "oldRanks", spells = lista, slots = n, act = true },
		Actuar = function() Hc.Actualizar() end,
		Cerrar = function() mostrandoRangos = false end,
	})
	return true
end

local function actualizarYa()
	if GetCursorInfo and GetCursorInfo() then
		N.Imprimir(L["Primero suelta lo que llevas en el cursor y vuelve a tocar «Actualizar mis barras»."])
		return 0
	end
	if not PlaceAction then return 0 end
	local S = rawget(_G, "C_Spell")
	local levantar = (type(S) == "table" and S.PickupSpell) or rawget(_G, "PickupSpell")
	local hechas = 0
	cambiando = true
	for _, e in ipairs((Hc.Viejos())) do
		for _, c in ipairs(e.slots) do
			if hechizoEn(c) == e.id and type(levantar) == "function" then
				levantar(e.bestId)
				PlaceAction(c)
				if ClearCursor then ClearCursor() end -- el rango viejo vuelve al cursor
				if hechizoEn(c) == e.bestId then hechas = hechas + 1 end
				if visto then visto[c] = hechizoEn(c) or false end
			end
		end
	end
	cambiando = false
	if hechas > 0 then
		N.Imprimir(hechas == 1 and L["Puse el rango más alto en 1 botón de tus barras."]
			or format(L["Puse el rango más alto en %d botones de tus barras."], hechas))
	end
	dichos = nil
	Hc.RevisarRangos()
	return hechas
end

function Hc.Actualizar()
	if enPelea() then
		N.Imprimir(L["Actualizo tus barras al terminar la pelea."])
		N.FueraDeCombate("builds.rangos", function() seguro(actualizarYa) end)
		return nil
	end
	return actualizarYa()
end

local esperaNivel
function Hc.RevisarNivel(nivel)
	nivel = N.LeerNumero(nivel)
	if not (nivel and manda("levelUpSpells")) then return false end
	local Cl = N.Cliente
	if Cl and Cl.EnInstancia and Cl.EnInstancia() then return false end
	if enPelea() then
		esperaNivel = nivel
		return false
	end
	esperaNivel = nil
	local lista = N.HechizosDeNivel and N.HechizosDeNivel(nivel)
	if type(lista) ~= "table" or #lista == 0 then return false end
	local total, hechizos = 0, {}
	for i, s in ipairs(lista) do
		total = total + (s.costo or 0)
		hechizos[i] = { nombre = s.nombre, texto = s.texto, cost = s.costo }
	end
	return tarjeta({ modelo = { kind = "levelUp", head = format("%d", nivel), spells = hechizos, cost = total } })
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
N.Evento("PLAYER_LEVEL_UP", function(_, nivel)
	local n = tonumber(legible(nivel))
	if n then N.Una("builds.hechizosNivel", 2, function() seguro(Hc.RevisarNivel, n) end) end
end)
N.Evento("PLAYER_REGEN_ENABLED", function()
	local n = esperaNivel
	if n then N.Una("builds.hechizosNivel", 1, function() if esperaNivel == n then seguro(Hc.RevisarNivel, n) end end) end
end)

local function cambioLibro()
	if not visto then return end
	N.UnaSiNo("builds.rangosLibro", CALMA, function() seguro(Hc.RevisarRangos) end)
end
N.Evento("LEARNED_SPELL_IN_TAB", cambioLibro)
N.Evento("SPELLS_CHANGED", cambioLibro)
N.Evento("ACTIONBAR_SLOT_CHANGED", function(_, c) seguro(Hc.AlCambiarCasilla, c) end)

N.AlConectar(function()
	N.Una("builds.rangosEntrar", AL_ENTRAR, function()
		foto()
		seguro(Hc.RevisarRangos)
	end)
end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "qol.oldRanks" and not manda("oldRanks") and mostrandoRangos then
		mostrandoRangos = false
		tarjeta({ accion = "ocultar" })
	end
end)
