-- Alfa - Bolsas: lo que piden tus misiones y está en tu banco (toxic3000 /
-- La Jauría). GPL-3.0. 1.4.0 (diario, 98)
--
-- El juego solo cuenta para una misión lo que llevas en las bolsas: si las
-- 6 pieles que pide ya las guardaste en el banco, la misión dice 0/6 y sales a
-- cazar de más. Alfa lo cruza con lo que tu banco tiene (en vivo con el
-- banquero, o la última foto de Datos.lua):
--   * al aceptar una misión, si tu banco ya tiene lo que pide: «Esto ya lo
--     tienes en el banco», con «Llévame al banco»;
--   * con el banco abierto: «Saca lo de tus misiones», con «Sacarlo», que lo
--     pasa a tus bolsas por lotes (Lotes.lua, el clic derecho del juego), solo
--     lo que falta (montón por montón).
-- 1.5.0 (R48): las misiones que piden cada objeto salen de los datos de Alfa
-- (AlfaDatos.PideObjeto) y cuánto falta, de tu registro del juego (C_QuestLog:
-- M.FaltaDeMisiones, Bolsas.lua). Nada en combate, nunca sin tu clic.
-- Ajuste bolsas.paraMisiones (sí).
--
--   Pm.Lista(enVivo) -> { { id, enBanco, falta, titulo, casillas = { { bolsa, casilla, cuantos } } } }
--   Pm.Sacar(lista) -> true si empezó

local ADDON, M = ...
local N, L = M.N, M.L
local D = M.Datos
local K = N.Kit

local type, ipairs, pairs, pcall, format, min, max, sort = type, ipairs, pairs, pcall, string.format, math.min, math.max, table.sort

local Pm = {}
M.ParaMisiones = Pm

local function encendido() return M.Get("paraMisiones") ~= false end

local function Q()
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.PideObjeto) ~= "function" then return nil end
	return AD
end

-- Lo que una misión de tu registro aún pide de ese objeto: -> falta, título
local function falta(_, id)
	local f, titulo = M.FaltaDeMisiones(id, true)
	return f or 0, titulo
end

-- Lo que hay en tu banco: id -> { cuantos, casillas }
local function banco(enVivo)
	local out = {}
	local function anotar(id, bolsa, casilla, c)
		local e = out[id]
		if not e then e = { cuantos = 0, casillas = {} } out[id] = e end
		e.cuantos = e.cuantos + c
		e.casillas[#e.casillas + 1] = { bolsa = bolsa, casilla = casilla, cuantos = c }
	end
	if enVivo then
		for _, bolsa in ipairs(D.BANCO) do
			local n = M.Num(M.Llamar(M.CC.GetContainerNumSlots, bolsa)) or 0
			for s = 1, n do
				local i = M.Llamar(M.CC.GetContainerItemInfo, bolsa, s)
				local id = type(i) == "table" and M.Num(i.itemID)
				if id then anotar(id, bolsa, s, M.Num(i.stackCount) or 1) end
			end
		end
	else
		local r = D.Actual()
		for bolsa, t in pairs(r and r.banco or {}) do
			if type(t) == "table" then
				for s, x in pairs(t) do
					if type(s) == "number" and type(x) == "table" and x.i then anotar(x.i, bolsa, s, x.c or 1) end
				end
			end
		end
	end
	return out
end
Pm.Banco = banco -- (1.9.4: BancoOro.lua)

function Pm.Lista(enVivo)
	local q = Q()
	local out = {}
	if not q then return out end
	for id, e in pairs(banco(enVivo)) do
		local f, titulo = falta(q, id)
		if f > 0 then
			sort(e.casillas, function(a, b) return a.cuantos > b.cuantos end)
			out[#out + 1] = { id = id, enBanco = e.cuantos, falta = f, titulo = titulo, casillas = e.casillas }
		end
	end
	sort(out, function(a, b) return a.id < b.id end)
	return out
end

local function nombre(id)
	local CI = rawget(_G, "C_Item")
	local n = CI and CI.GetItemNameByID and M.Texto(M.Llamar(CI.GetItemNameByID, id))
	return n or L["un objeto"]
end

local function linea(e)
	local t = format(L["%s ×%d"], nombre(e.id), min(e.enBanco, e.falta))
	if e.titulo then t = t .. " " .. format(L["para «%s»"], e.titulo) end
	return t
end

local function texto(lista)
	local t = linea(lista[1])
	if #lista > 1 then t = t .. " " .. format(L["y %s más"], N.Plural(#lista - 1, L["%d cosa"], L["%d cosas"])) end
	return t
end

-- Pasa a tus bolsas lo que falta de cada uno (montón por montón).
function Pm.Sacar(lista)
	if not D.BancoAbierto() then return false end
	lista = lista or Pm.Lista(true)
	local mover = {}
	for _, e in ipairs(lista) do
		local falta_ = e.falta
		for _, c in ipairs(e.casillas) do
			if falta_ <= 0 then break end
			mover[#mover + 1] = { c.bolsa, c.casilla, e.id }
			falta_ = falta_ - c.cuantos
		end
	end
	local Lotes = M.Lotes
	if not (Lotes and Lotes.Iniciar) then return false end
	return Lotes.Iniciar({
		nombre = "paraMisiones", lista = mover,
		puede = function() return D.BancoAbierto(), "cerrado" end,
		mover = function(bolsa, casilla) M.Llamar(M.CC.UseContainerItem, bolsa, casilla) end,
		alTerminar = function(hechos)
			if hechos and hechos > 0 then N.Imprimir(format(L["Pasé a tus bolsas lo de tus misiones (%s)."], N.Plural(hechos, L["%d montón"], L["%d montones"]))) end
		end,
	})
end

local avisados = {} -- id -> true (al aceptar una misión, una vez por objeto)

local function alAceptar()
	if not encendido() or M.EnCombate() or D.BancoAbierto() or not (K and K.Aviso) then return end
	local lista, nuevos = Pm.Lista(false), {}
	-- (1.9.1: lo que Rutas ya dijo al ver la misión, «Eso ya lo tienes guardado», no se dice dos veces)
	local R = rawget(_G, "AlfaRuta")
	local dijo = type(R) == "table" and type(R.DijoDelBanco) == "function" and R.DijoDelBanco or function() return false end
	for _, e in ipairs(lista) do
		if not avisados[e.id] then
			avisados[e.id] = true
			if not dijo(e.id) then nuevos[#nuevos + 1] = e end
		end
	end
	if #nuevos == 0 then return end
	local S = M.Sugerencias
	K.Aviso({
		id = "bolsas.paraMisiones", titulo = L["Esto ya lo tienes en el banco"],
		texto = texto(nuevos) .. ". " .. L["El juego solo cuenta lo que llevas en las bolsas."],
		icono = "ic-misiones", tono = "acento", duracion = 12, prioridad = "util",
		acciones = S and S.LlevarBanco and { { texto = L["Llévame al banco"], alClic = function() S.LlevarBanco() end } } or nil,
	})
end

local function alAbrirBanco()
	if not encendido() or M.EnCombate() or not D.BancoAbierto() or not (K and K.Aviso) then return end
	local lista = Pm.Lista(true)
	if #lista == 0 then return end
	K.Aviso({
		id = "bolsas.paraMisiones", titulo = L["Saca lo de tus misiones"],
		texto = texto(lista) .. ".", icono = "ic-misiones", tono = "acento", duracion = 15, prioridad = "util", pedido = true,
		acciones = { { texto = L["Sacarlo"], alClic = function() Pm.Sacar(lista) end } },
	})
end

-- (1.9.1: para «Saca del banco» de Rutas, EnBanco.lua: quién lo dice, y sacarlo de un clic)
AlfaBolsas = type(rawget(_G, "AlfaBolsas")) == "table" and rawget(_G, "AlfaBolsas") or {}
AlfaBolsas.AvisaMisiones = function() return encendido() end
AlfaBolsas.SacarDeMisiones = function() return Pm.Sacar() end

N.Evento("QUEST_ACCEPTED", function()
	N.Una("bolsas.paraMisiones", 1.5, function() N.FueraDeCombate("bolsas.paraMisiones", alAceptar) end)
end)
N.Evento("BANKFRAME_OPENED", function()
	N.Una("bolsas.paraMisiones.banco", 0.8, alAbrirBanco)
end)

---------------------------------------------------------------------------
-- 1.4.9 (R47): nunca vender lo que pide una misión que puedes tomar. Con los
-- datos de Alfa (AlfaDatos.PideObjeto: qué misiones piden juntar ese objeto;
-- AlfaDatos.Elegible: si ya la puedes tomar por nivel, raza, clase y
-- previas) y tu registro: si la llevas o la puedes tomar y no la has hecho,
-- el objeto queda protegido como lo que tiene candado (AlfaComodidades.Proteger:
-- la venta de chatarra y las marcas propias de Alfa lo saltan). Se recuerda por
-- objeto hasta que cambie tu registro de misiones (N.AlDiario), tu nivel o
-- entregues una. Nunca en combate (los datos no se cargan en una pelea): si
-- los datos no están, no se adivina. Ajuste bolsas.paraMisiones (sí).
--   Pm.PideMision(id) -> qid | nil   (la primera misión que lo pide y puedes tomar)
---------------------------------------------------------------------------
local pide = {} -- id -> qid | false
local function olvidarPide() pide = {} end
Pm.OlvidarPide = olvidarPide
if N.AlDiario then N.AlDiario("bolsas.pideMision", olvidarPide) end
for _, ev in ipairs({ "PLAYER_LEVEL_UP", "QUEST_TURNED_IN" }) do pcall(N.Evento, ev, olvidarPide) end

local function datosAlfa()
	if M.EnCombate() then return nil end
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.Cargar) ~= "function" or type(AD.PideObjeto) ~= "function" then return nil end
	local ok, si = pcall(AD.Cargar)
	return ok and si and AD or nil
end

function Pm.PideMision(id)
	id = tonumber(id)
	if not id or not encendido() then return nil end
	local v = pide[id]
	if v ~= nil then return v or nil end
	local AD = datosAlfa()
	if not AD then return nil end
	local C = N.Cliente
	local ok, lista = pcall(AD.PideObjeto, id)
	local hallada = false
	for _, q in ipairs(ok and type(lista) == "table" and lista or {}) do
		if C and C.EnMision and C.EnMision(q) then hallada = q break end
		local bien, puede = pcall(AD.Elegible, q)
		if bien and puede then hallada = q break end
	end
	pide[id] = hallada
	return hallada or nil
end

local function protegerEnComodidades()
	local C = rawget(_G, "AlfaComodidades")
	if type(C) ~= "table" or type(C.Proteger) ~= "function" then return false end
	C.Proteger("mision", function(id)
		-- 1.5.6 (ECO-A1): al vender nunca se arma el índice de los datos de un
		-- jalón (~200 ms con el primer comerciante de la sesión): si aún no está,
		-- se pide en lotes para después (AlfaDatos.PrepararIndices) y por ahora
		-- no protege. La venta ya cuida lo de misión (el juego lo marca) y lo que
		-- pide tu bitácora (Alfa_Comodidades/Mercader.lua).
		local v = pide[tonumber(id) or 0]
		if v == nil then
			local AD = rawget(_G, "AlfaDatos")
			if type(AD) == "table" and type(AD.IndicesListos) == "function" and not AD.IndicesListos() then
				if not M.EnCombate() and type(AD.PrepararIndices) == "function" and type(AD.Listo) == "function" and AD.Listo() then
					pcall(AD.PrepararIndices)
				end
				return nil
			end
		end
		local ok, q = pcall(Pm.PideMision, id)
		return ok and q and "mision" or nil
	end)
	return true
end
Pm.ProtegerEnComodidades = protegerEnComodidades
if not protegerEnComodidades() then
	N.Evento("ADDON_LOADED", function(_, nombre)
		if nombre == "Alfa_Comodidades" then protegerEnComodidades() end
	end)
	N.Evento("PLAYER_LOGIN", protegerEnComodidades)
end
