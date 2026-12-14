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
	if not ok then N.Error(err) end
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
-- (1.7.8: «Legible(v) or v» devolvía el secreto cuando la lectura lo callaba)
local function legible(v)
	local C = N.Cliente
	if C and C.Legible then return C.Legible(v) end
	if N.Secreto and N.Secreto(v) then return nil end
	return v
end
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

-- 1.7.7 (23): ¿sabes este hechizo? Por su id (el juego) o por su nombre en tu libro (una misión de
-- clase enseña con un hechizo «de aprender» que se llama igual que lo que aprendes).
local nombresLibro
function Hc.Sabe(id)
	id = tonumber(id)
	if not id then return false end
	local SB = rawget(_G, "C_SpellBook")
	for _, f in ipairs({ type(SB) == "table" and SB.IsSpellKnown or false, rawget(_G, "IsPlayerSpell") or false, rawget(_G, "IsSpellKnown") or false }) do
		if type(f) == "function" then
			local ok, si = pcall(f, id)
			if ok and N.Leer(si) == true then return true end
		end
	end
	local n = nombre(id)
	if not n then return false end
	if not nombresLibro then
		nombresLibro = {}
		cadaHechizo(function(h)
			local x = nombre(h)
			if x then nombresLibro[x] = true end
		end)
	end
	return nombresLibro[n] == true
end
function Hc.OlvidarLibro() nombresLibro = nil end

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
-- 1.7.7 (21): la habilidad nueva, a tu barra (si el juego no la puso).
-- Un golpe que aprendes con un talento (Aplicar) o con tu instructor de clase
-- y que no queda en ninguna casilla: un aviso con «Ponerla en mi barra». Solo
-- casillas vacías, con tu clic y fuera de pelea. Si el juego ya la puso
-- (SPELL_PUSHED_TO_ACTIONBAR) o ya está en tus barras con cualquier rango, nada;
-- un pasivo o un rango nuevo, tampoco (los rangos son de «Actualizar mis barras»).
-- La sonda callada de /alfa confirmar anota si el juego la empujó.
--   Hc.Aprendidos(ids)  ; Hc.SinBarra(ids) -> { id... } ; Hc.PonerEnBarra(ids) -> casillas puestas | nil (espera la pelea)
--   Hc.Destinos() -> { casilla... } (una vacía de tu barra a la vista y, en guerrero, una de cada actitud que uses)
---------------------------------------------------------------------------
Hc.ESPERA_BARRA = 3 -- s tras aprender: el juego empuja a la barra en ese rato
local empujados, porRevisar = {}, {}
local ultimos = {} -- lo que dijo el último aviso (sirve mientras quede alguno sin casilla)
local instructorAbierto = false

-- (sin cómo preguntarlo, cuenta como pasivo: mejor callar que ofrecer un pasivo)
local function pasivo(id)
	local S = rawget(_G, "C_Spell")
	local f = (type(S) == "table" and S.IsSpellPassive) or rawget(_G, "IsPassiveSpell")
	if type(f) ~= "function" then return true end
	local ok, v = pcall(f, id)
	if not ok then return true end
	v = N.Leer(v)
	return v == true or v == 1
end

-- La casilla donde ya está (por su id o por su nombre: otro rango cuenta).
local function enBarras(id)
	local n = nombre(id)
	for c = 1, CASILLAS do
		local h = hechizoEn(c)
		if h and (h == id or (n and nombre(h) == n)) then return c end
	end
	return nil
end
Hc.EnBarras = enBarras

function Hc.SinBarra(ids)
	local out, vistos = {}, {}
	for _, id in ipairs(ids or {}) do
		id = tonumber(id)
		if id and not vistos[id] then
			vistos[id] = true
			if not empujados[id] and not pasivo(id) and nombre(id) and not enBarras(id) then out[#out + 1] = id end
		end
	end
	return out
end

-- Las barras de actitud del guerrero (73-84, 85-96 y 97-108: GetBonusBarOffset 1, 2 y 3).
local function barraDe(desplazo) return desplazo and desplazo > 0 and (72 + (desplazo - 1) * 12) or 0 end
local function vaciaEn(desde)
	for c = desde + 1, desde + 12 do if not hayAccion(c) then return c end end
	return nil
end
local function usada(desde)
	for c = desde + 1, desde + 12 do if hayAccion(c) then return true end end
	return false
end

local BARRAS_EXTRA = { [60] = "MultiBarBottomLeft", [48] = "MultiBarBottomRight", [24] = "MultiBarRight", [36] = "MultiBarLeft" }
function Hc.Destinos()
	-- (en Forever es C_ActionBar.GetBonusBarOffset; el global quizá no existe)
	local CA = rawget(_G, "C_ActionBar")
	local f = (type(CA) == "table" and CA.GetBonusBarOffset) or rawget(_G, "GetBonusBarOffset")
	local desplazo = 0
	if type(f) == "function" then
		local ok, v = pcall(f)
		desplazo = ok and N.LeerNumero(v) or 0
	end
	local base = barraDe(desplazo)
	local out = {}
	local c = vaciaEn(base)
	if not c then
		-- (las barras de más, solo si se ven: 61-72 abajo a la izquierda, 49-60 abajo a la derecha, 25-36 y 37-48 a la derecha)
		for _, otra in ipairs({ 60, 48, 24, 36 }) do
			local marco = rawget(_G, BARRAS_EXTRA[otra])
			local oculta = type(marco) == "table" and type(marco.IsShown) == "function" and not marco:IsShown()
			c = not oculta and vaciaEn(otra) or nil
			if c then break end
		end
	end
	out[#out + 1] = c
	local _, clase = UnitClass("player")
	if N.Leer(clase) == "WARRIOR" then
		for d = 1, 3 do
			local b = barraDe(d)
			if b ~= base and usada(b) then out[#out + 1] = vaciaEn(b) end
		end
	end
	local limpio = {}
	for _, x in pairs(out) do if x then limpio[#limpio + 1] = x end end
	return limpio
end

local function ponerYa(ids)
	if GetCursorInfo and GetCursorInfo() then
		N.Imprimir(L["Primero suelta lo que llevas en el cursor y vuelve a tocar el botón."])
		return 0
	end
	local S = rawget(_G, "C_Spell")
	local levantar = (type(S) == "table" and S.PickupSpell) or rawget(_G, "PickupSpell")
	if not (PlaceAction and type(levantar) == "function") then return 0 end
	-- (si ya los pusiste tú mientras tanto, nada que decir)
	local pendientes = Hc.SinBarra(ids)
	if #pendientes == 0 then return 0 end
	local puestas, nombres = 0, {}
	cambiando = true
	for _, id in ipairs(pendientes) do
		local una = false
		for _, c in ipairs(Hc.Destinos()) do
			if not hayAccion(c) then
				levantar(id)
				PlaceAction(c)
				if ClearCursor then ClearCursor() end
				if hechizoEn(c) == id then
					puestas, una = puestas + 1, true
					if visto then visto[c] = id end
				end
			end
		end
		if una then nombres[#nombres + 1] = nombre(id) end
	end
	cambiando = false
	if #nombres > 0 then
		N.Imprimir(format(L["Puse %s en tu barra."], concat(nombres, ", ")))
	else
		N.Imprimir(L["No hay casillas vacías en tu barra: arrástralo desde tu libro de hechizos."])
	end
	return puestas
end

function Hc.PonerEnBarra(ids)
	if enPelea() then
		N.Imprimir(L["Lo pongo en tu barra al terminar la pelea."])
		N.FueraDeCombate("builds.barraNueva", function() seguro(ponerYa, ids) end)
		return nil
	end
	return ponerYa(ids)
end

-- La sonda: ¿el juego empuja él solo el golpe nuevo a tu barra?
local function sonda(empujo)
	local d = N.DatosPersonaje(M.ID)
	d.barraSonda = type(d.barraSonda) == "table" and d.barraSonda or { si = 0, no = 0 }
	if empujo then d.barraSonda.si = (d.barraSonda.si or 0) + 1 else d.barraSonda.no = (d.barraSonda.no or 0) + 1 end
end

local function revisarNuevos()
	if enPelea() then
		N.FueraDeCombate("builds.barraNueva.revisar", function() seguro(revisarNuevos) end)
		return
	end
	local ids = {}
	for id in pairs(porRevisar) do ids[#ids + 1] = id end
	for k in pairs(porRevisar) do porRevisar[k] = nil end
	sort(ids)
	local activos = {}
	for _, id in ipairs(ids) do
		if not pasivo(id) and nombre(id) then
			activos[#activos + 1] = id
			sonda(empujados[id] ~= nil)
		end
	end
	local lista = Hc.SinBarra(activos)
	if #lista == 0 then return end
	local nombres = {}
	for i, id in ipairs(lista) do nombres[i] = nombre(id) end
	ultimos = lista
	local K = N.Kit
	local a = K.Aviso({ id = "builds.barraNueva", icono = "ic-talentos", tono = "acento", duracion = 20, lya = false, sirve = "builds.barraNueva",
		titulo = #lista == 1 and format(L["%s no está en tus barras"], nombres[1]) or L["Tus golpes nuevos no están en tus barras"],
		texto = #lista == 1 and L["Un golpe nuevo solo sirve si lo puedes apretar: lo pongo en una casilla vacía."]
			or format(L["%s: los pongo en casillas vacías."], concat(nombres, ", ")),
		accion = { texto = #lista == 1 and L["Ponerla en mi barra"] or L["Ponerlas en mi barra"], alClic = function() Hc.PonerEnBarra(lista) end } })
	if a and M.IconoEnAviso then M.IconoEnAviso(a, N.Cliente.IconoHechizo and N.Cliente.IconoHechizo(lista[1])) end
	return lista
end
Hc.RevisarNuevos = revisarNuevos

function Hc.Aprendidos(ids)
	local hay = false
	for _, id in ipairs(ids or {}) do
		id = tonumber(id)
		if id then porRevisar[id], hay = true, true end
	end
	if hay then N.Una("builds.barraNueva", Hc.ESPERA_BARRA, function() seguro(revisarNuevos) end) end
end

-- (en «Lo que me perdí» sirve mientras quede alguno sin casilla)
if N.SirveSi then N.SirveSi("builds.barraNueva", function() return #Hc.SinBarra(ultimos) > 0 end) end

N.Evento("SPELL_PUSHED_TO_ACTIONBAR", function(_, id)
	id = N.LeerNumero(id)
	if id then empujados[id] = GetTime and GetTime() or 0 end
end)
-- Tu instructor de clase (no el de oficios ni el de mascotas): lo que aprendes ahí.
local function deClase()
	local CT = rawget(_G, "C_Trainer")
	if type(CT) == "table" and type(CT.GetTrainerType) == "function" then
		local ok, t = pcall(CT.GetTrainerType)
		t = ok and N.LeerNumero(t) or nil
		if t == 2 or t == 3 then return false end
	end
	local f = rawget(_G, "IsTradeskillTrainer")
	if type(f) == "function" then
		local ok, si = pcall(f)
		if ok and N.Leer(si) then return false end
	end
	return true
end
N.Evento("TRAINER_SHOW", function() instructorAbierto = deClase() end)
N.Evento("TRAINER_CLOSED", function() instructorAbierto = false end)
-- (Forever avisa con LEARNED_SPELL_IN_SKILL_LINE; LEARNED_SPELL_IN_TAB es el nombre viejo: los dos)
local function aprendioConInstructor(_, id)
	id = N.LeerNumero(id)
	if id and instructorAbierto then Hc.Aprendidos({ id }) end
end
N.Evento("LEARNED_SPELL_IN_SKILL_LINE", aprendioConInstructor)
N.Evento("LEARNED_SPELL_IN_TAB", aprendioConInstructor)
N.AlConectar(function()
	if N.PorProbar then
		N.PorProbar({ id = "builds.barraNueva", modulo = M.ID, orden = 70, callado = true,
			titulo = L["¿El juego pone en tu barra el golpe nuevo?"],
			paso = L["Aprende un golpe activo nuevo (un talento o con tu instructor) y mira tus barras."],
			hecho = function()
				local s = N.DatosPersonaje(M.ID).barraSonda
				if type(s) ~= "table" or (s.si or 0) + (s.no or 0) == 0 then return nil end
				return "si", format(L["El juego lo puso %d de %d veces."], s.si or 0, (s.si or 0) + (s.no or 0))
			end })
	end
end)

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
	nombresLibro = nil
	if not visto then return end
	N.UnaSiNo("builds.rangosLibro", CALMA, function() seguro(Hc.RevisarRangos) end)
end
N.Evento("LEARNED_SPELL_IN_SKILL_LINE", cambioLibro)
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
