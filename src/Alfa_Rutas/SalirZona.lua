-- Alfa - Rutas: «Antes de irte: tienes misiones por entregar aquí» (1.4.3, 38).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Vas a volar, a tomar el barco o tu piedra de hogar y dejas atrás misiones
-- ya listas que se entregan en esta zona: después toca volver. Justo antes de
-- irte, un aviso: «Antes de irte: 2 misiones listas se entregan aquí, en
-- Durotar», con «Entregarlas primero» (la vuelta a entregar, Vuelta.lua) y
-- «Me voy igual».
-- Cuándo es «antes de irte»:
--   * hablas con un maestro de vuelo (TAXIMAP_OPENED);
--   * empiezas a usar tu piedra de hogar (UNIT_SPELLCAST_START del jugador
--     con el hechizo 8690: su lanzamiento dura 10 s, da tiempo de cancelar);
--   * pides un viaje tuyo (no el de la guía) y el camino sale de la zona en
--     vuelo, barco, zepelín, tranvía, portal o con la piedra (ALFA_VIAJE_RUTA).
-- Cuáles: las listas para entregar bajo el encabezado de esta zona en tu
-- registro (así las agrupa el juego), sin cargar nada. Las que tu guía entrega
-- (AlfaRuta.EsDeMiRuta) no cuentan: la guía ya te lleva. Una vez por zona
-- cada 10 min; nada en combate ni en instancias. Ajuste rutas.avisoSalir.
--
--   Sz.Listas() -> { qid... }       Sz.Revisar(por) -> true si avisó
--   Sz.SaleDeLaZona(legs, ci) -> bool        Sz.Olvidar()   (banco)

local ADDON, M = ...
local L, N = M.L, M.N
local Sz = {}
M.SalirZona = Sz

N.Fabrica(M.ID, { avisoSalir = true })

local type, ipairs, pcall, rawget = type, ipairs, pcall, rawget
local format, concat = string.format, table.concat

local PIEDRA = 8690          -- Piedra de hogar (hechizo)
local OTRA_VEZ = 600         -- segundos: la misma zona no se repite antes
local SALEN = { fly = true, taxi = true, boat = true, zeppelin = true, tram = true, portal = true, hearth = true, teleport = true }

local dicha = {} -- zona -> GetTime() del aviso

local function encendido() return N.Ajuste(M.ID .. ".avisoSalir") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function secreto(v) return issecretvalue and issecretvalue(v) or false end
local function ahora() return GetTime and GetTime() or 0 end

local function dentro()
	if type(IsInInstance) ~= "function" then return false end
	local ok, si = pcall(IsInInstance)
	return ok and si == true
end

local function zona()
	local fn = rawget(_G, "GetRealZoneText") or rawget(_G, "GetZoneText")
	if type(fn) ~= "function" then return nil end
	local ok, z = pcall(fn)
	if ok and type(z) == "string" and z ~= "" and not secreto(z) then return z end
	return nil
end

local function deMiRuta(qid)
	local R = rawget(_G, "AlfaRuta")
	if type(R) == "table" and type(R.EsDeMiRuta) == "function" then
		local ok, si = pcall(R.EsDeMiRuta, qid, "turnin")
		return ok and si and true or false
	end
	return false
end

-- Las listas para entregar de esta zona (el encabezado del registro).
function Sz.Listas()
	local QL = rawget(_G, "C_QuestLog")
	local Cp = N.Cliente
	local z = zona()
	if not (z and QL and QL.GetNumQuestLogEntries and QL.GetInfo and Cp and Cp.ListaParaEntregar) then return {} end
	local ok, n = pcall(QL.GetNumQuestLogEntries)
	n = ok and N.LeerNumero(n, 0) or 0
	local out, enZona = {}, false
	for i = 1, n do
		local okI, info = pcall(QL.GetInfo, i)
		if okI and type(info) == "table" then
			if N.Si(info.isHeader) then
				local t = info.title
				enZona = type(t) == "string" and not secreto(t) and t == z
			elseif enZona and not N.Si(info.isHidden) then
				local q = N.LeerNumero(Cp.Legible and Cp.Legible(info.questID) or info.questID)
				if q and q > 0 and Cp.ListaParaEntregar(q) and not deMiRuta(q) then out[#out + 1] = q end
			end
		end
	end
	return out
end

-- ¿El camino de la flecha sale de aquí (en algo que no es caminar)?
function Sz.SaleDeLaZona(legs, ci)
	if type(legs) ~= "table" then return false end
	for i = ci or 1, #legs do
		local leg = legs[i]
		if type(leg) == "table" and SALEN[leg.kind] then return true end
	end
	return false
end

function Sz.Revisar(por)
	if not encendido() or enCombate() or dentro() then return false end
	local z = zona()
	if not z then return false end
	local t = dicha[z]
	if t and ahora() - t < OTRA_VEZ then return false end
	local lista = Sz.Listas()
	if #lista == 0 then return false end
	dicha[z] = ahora()
	local nombres = {}
	for i, qid in ipairs(lista) do
		if i > 3 then break end
		nombres[#nombres + 1] = M.Citar(M.TituloMision(qid))
	end
	local titulo = format(L["Antes de irte: %s aquí"], M.Plural(#lista, L["%d misión lista para entregar"], L["%d misiones listas para entregar"]))
	local texto = format(L["Se entregan en %s: %s"], z, concat(nombres, ", ") .. (#lista > 3 and "…" or ""))
	if por == "piedra" then texto = texto .. "\n" .. L["Si te mueves, la piedra se cancela y no pierdes su recarga."] end
	local acciones = {}
	if M.IrMision and M.IrMision.MasCerca then
		acciones[1] = { texto = L["Entregarlas primero"], alClic = function()
			if #lista >= 2 and M.EntregarListas then M.EntregarListas() else M.IrMision.MasCerca(lista) end
		end }
	end
	acciones[#acciones + 1] = { texto = L["Me voy igual"], alClic = function() end }
	M.Aviso(titulo, texto, { icono = "ic-misiones", tono = "aviso", prioridad = 2, caduca = 30, acciones = acciones })
	return true
end

function Sz.Olvidar() dicha = {} end

N.Evento("TAXIMAP_OPENED", function() Sz.Revisar("vuelo") end)

-- Solo los lanzamientos del jugador (RegisterUnitEvent), no los de todo el mundo.
local function alLanzar(_, _, unidad, _, spell)
	if unidad ~= "player" then return end
	spell = N.LeerNumero(spell)
	if spell == PIEDRA then Sz.Revisar("piedra") end
end
Sz.AlLanzar = alLanzar
do
	local ev = CreateFrame("Frame")
	if not pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_START", "player") then pcall(ev.RegisterEvent, ev, "UNIT_SPELLCAST_START") end
	ev:SetScript("OnEvent", alLanzar)
end

-- Pediste un viaje y el camino sale de la zona. 1.5.9: oye la ruta de Alfa (antes un
-- mensaje que ya nadie mandaba). El camino de la guía no cuenta: cambia a cada paso, y
-- antes de irte de verdad ya avisan el maestro de vuelo y la piedra.
local ultimo
N.Escuchar("ALFA_VIAJE_RUTA", function(legs, ci)
	local Nav = N.Viaje
	local t = Nav and Nav.DestinoActual and Nav.DestinoActual()
	if t == nil or t == ultimo then return end -- el mismo destino: ya se miró
	local G = rawget(_G, "AlfaGuia")
	if not (Nav.DestinoPropio and Nav.DestinoPropio()) or (type(G) == "table" and G.EsMiDestino and G.EsMiDestino(t)) then return end
	if type(legs) ~= "table" then return end
	ultimo = t
	if not Sz.SaleDeLaZona(legs, ci) then return end
	if N.Una then N.Una("rutas.salirZona", 1, function() Sz.Revisar("camino") end) else Sz.Revisar("camino") end
end)
