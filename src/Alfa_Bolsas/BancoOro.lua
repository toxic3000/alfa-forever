-- Alfa - Bolsas: el oro que ya tienes en el banco (1.9.4). toxic3000 / La Jauría. GPL-3.0.
--
-- Para la montura faltaba oro y en el banco había montones de materiales con precio que nadie contaba. Con la última foto
-- de tu banco (Datos.lua) o, con el banquero, en vivo: qué materiales valen algo, cuánto suman y de cuándo es la foto.
-- No cuenta lo que te hace falta:
--   * lo que aún piden tus misiones (M.FaltaDeMisiones) y lo que cuida tu guía (M.GuardaLaGuia);
--   * lo que pide tu plan activo (AlfaRuta.PlanPide) y los materiales de tus profesiones hasta el siguiente rango
--     (AlfaRuta.MaterialesOficio), menos lo que ya llevas en las bolsas;
--   * lo que lleva candado (Candado.lua) y lo que no es material (equipo, consumibles, llaves).
-- Es una estimación, siempre en un rango (AlfaComercio.ValorDeN): arriba, todo al precio de ahora; abajo, al más bajo entre
-- el de ahora y el de costumbre, y solo tantas unidades como había a la venta: las demás, a lo que paga el comerciante.
-- Solo montones enteros: si te hacen falta 5 de un montón de 20, ese montón se queda.
-- Con el banco abierto, los que valen llevan la marca de «Separar» (Separar.lua) y salen con un clic por lotes (Lotes.lua):
-- en «Depositar» y en el recuadro (Alfa_Rutas/Dia40.lua). Nada sale solo. Sin foto, sin precios o si todavía no se sabe
-- qué te hace falta, no dice nada.
--
--   Bo.Estado(alSaber) -> { bajo, alto (cobre), foto (time) | nil (en vivo), montones, lista = { { id, nombre, cuantos, bajo,
--       alto, donde, casillas } } (lo más valioso primero) } | nil, "cargando" | nil (alSaber: se llama al saberse)
--   Bo.Marca(bolsa, casilla) -> "subasta" | "comerciante" | nil      Bo.Sacar() -> true si empezó
--   Bo.Texto(r) -> «entre 3 y 5 de oro»      Bo.Linea(r) -> la línea entera, con la fecha de la foto
--   AlfaBolsas.OroDelBanco(alSaber) -> Bo.Estado     AlfaBolsas.SacarOro() -> Bo.Sacar()
--   AlfaBolsas.TextoOroDelBanco, AlfaBolsas.LineaOroDelBanco -> Bo.Texto, Bo.Linea

local ADDON, M = ...
local N, L = M.N, M.L
local D, O = M.Datos, M.Objetos

local type, ipairs, pairs, pcall, format, max, sort = type, ipairs, pairs, pcall, string.format, math.max, table.sort

local Bo = {}
M.BancoOro = Bo

Bo.MINIMO = 1000 -- cobre: lo que no llega a 10 de plata no vale el lugar que ocupa en las bolsas

local guardado -- lo último contado: { r, vencido } | nil
local marcas = {} -- [bolsa * 1000 + casilla] = donde
local function olvidar() guardado, marcas = nil, {} end
Bo.Olvidar = olvidar
-- Algo cambió: se vuelve a contar en cuanto se pueda (en pelea se sigue viendo lo último, para que nada parpadee).
local function vencer()
	marcas = {}
	if guardado then guardado.vencido = true end
end

local function rutas(nombre, ...)
	local R = rawget(_G, "AlfaRuta")
	local f = type(R) == "table" and R[nombre]
	if type(f) ~= "function" then return true, nil end
	return pcall(f, ...)
end

-- ¿Ya se puede saber qué piden tus misiones? Si no, se pide en lotes. -> bool
local function listosLosDatos(alSaber)
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.IndicesListos) ~= "function" then return false end
	if AD.IndicesListos() then return true end
	if M.EnCombate() or type(AD.PrepararIndices) ~= "function" then return false end
	return AD.PrepararIndices(alSaber) and true or false
end

local function enBolsas(id)
	local B = rawget(_G, "AlfaBolsas")
	if type(B) ~= "table" or type(B.Cuantos) ~= "function" then return 0 end
	local ok, _, n = pcall(B.Cuantos, id)
	return ok and tonumber(n) or 0
end

local function contar(alSaber)
	local C = rawget(_G, "AlfaComercio")
	local valorDe = type(C) == "table" and C.ValorDeN
	local r = D.Actual()
	local vivo = D.BancoAbierto()
	if not (type(valorDe) == "function" and M.ParaMisiones and (vivo or (r and r.bancoVisto))) then return nil end
	if not listosLosDatos(alSaber) then return nil, "cargando" end
	local ok, oficio = rutas("MaterialesOficio", alSaber)
	if not ok or oficio == false then return nil, "cargando" end
	oficio = type(oficio) == "table" and oficio or {}
	local out = { bajo = 0, alto = 0, montones = 0, lista = {}, foto = not vivo and r.bancoVisto or nil }
	for id, e in pairs(M.ParaMisiones.Banco(vivo)) do
		local inf = O.Info(id)
		if O.EsMaterial(inf) and not M.GuardaLaGuia(id) and not (M.Candado and M.Candado.ProtegeID(id)) then
			local _, plan = rutas("PlanPide", id)
			local pide = max(0, (tonumber(plan) or 0) + (oficio[id] or 0) - enBolsas(id)) + (M.FaltaDeMisiones(id) or 0)
			local sobra = e.cuantos - pide
			sort(e.casillas, function(a, b)
				if a.cuantos ~= b.cuantos then return a.cuantos > b.cuantos end
				if a.bolsa ~= b.bolsa then return a.bolsa < b.bolsa end
				return a.casilla < b.casilla
			end)
			local casillas, n = {}, 0
			for _, c in ipairs(e.casillas) do
				if n + c.cuantos <= sobra then casillas[#casillas + 1], n = c, n + c.cuantos end
			end
			local v = n > 0 and valorDe(id, n)
			if v and v.bajo >= Bo.MINIMO then
				out.lista[#out.lista + 1] = { id = id, nombre = inf.nombre, cuantos = n, bajo = v.bajo, alto = v.alto, donde = v.donde, casillas = casillas }
				out.bajo, out.alto, out.montones = out.bajo + v.bajo, out.alto + v.alto, out.montones + #casillas
			end
		end
	end
	if #out.lista == 0 then return nil end
	sort(out.lista, function(a, b) if a.bajo ~= b.bajo then return a.bajo > b.bajo end return a.id < b.id end)
	if vivo then
		for _, x in ipairs(out.lista) do for _, c in ipairs(x.casillas) do marcas[c.bolsa * 1000 + c.casilla] = x.donde end end
	end
	return out
end

function Bo.Estado(alSaber)
	if guardado and not guardado.vencido then return guardado.r end
	if M.EnCombate() then return guardado and guardado.r or nil end
	marcas = {}
	local ok, r, falta = pcall(contar, function()
		vencer()
		if alSaber then alSaber() end
	end)
	if not ok then return nil end
	if falta then return nil, falta end
	guardado = { r = r }
	return r
end

function Bo.Marca(bolsa, casilla)
	if not (bolsa and casilla and D.BancoAbierto()) then return nil end
	return marcas[bolsa * 1000 + casilla]
end

local function lugares()
	local n = 0
	for bolsa = 0, 4 do
		local libres, familia = M.Llamar(M.CC.GetContainerNumFreeSlots, bolsa)
		if (M.Num(familia) or 0) == 0 then n = n + (M.Num(libres) or 0) end
	end
	return n
end

-- A tus bolsas, lo más valioso primero y hasta donde quepa. Siempre con la cuenta de este momento: lo que acabas de
-- proteger o lo que pide el plan que acabas de seguir no sale. -> true si empezó
function Bo.Sacar()
	if not (D.BancoAbierto() and M.Lotes) or M.Lotes.Activo("bancoOro") then return false end
	if M.EnCombate() then
		N.Imprimir(L["Se puede al salir de combate."])
		return false
	end
	vencer()
	local r, falta = Bo.Estado()
	if falta then N.Imprimir(L["Todavía reviso qué te hace falta. Prueba otra vez en un momento."]) end
	if not r then return false end
	local lista, libres, quedan = {}, lugares(), 0
	for _, x in ipairs(r.lista) do
		for _, c in ipairs(x.casillas) do
			if #lista < libres then lista[#lista + 1] = { c.bolsa, c.casilla, x.id } else quedan = quedan + 1 end
		end
	end
	if #lista == 0 then
		N.Imprimir(L["Tus bolsas están llenas: haz lugar y vuelve a intentarlo."])
		return false
	end
	return M.Lotes.Iniciar({
		nombre = "bancoOro", lista = lista,
		puede = function() return D.BancoAbierto(), "cerrado" end,
		mover = function(bolsa, casilla) M.Llamar(M.CC.UseContainerItem, bolsa, casilla) end,
		alTerminar = function(hechos)
			vencer()
			if (hechos or 0) < 1 then return end
			local d = N.DatosPersonaje(M.ID) -- (para revisarlo en el juego: /alfa confirmar)
			d.bancoOro = { t = time and time() or 0, montones = hechos, de = r.montones, bajo = r.bajo, alto = r.alto }
			local t = format(L["Pasé a tus bolsas %s de lo que vale vender."], N.Plural(hechos, L["%d montón"], L["%d montones"]))
			if quedan > 0 then t = t .. " " .. format(L["No cupieron %d."], quedan) end
			N.Imprimir(t)
		end,
	})
end

-- «unos 3 a 5 de oro», y una sola cifra si las dos se leen igual. -> texto
function Bo.Texto(r)
	local a, b = N.DineroTexto(r.bajo, true), N.DineroTexto(r.alto, true)
	return a == b and format(L["unos %s"], a) or format(L["entre %s y %s"], a, b)
end

-- La línea entera, con la fecha de la foto: «En tu banco: 5 montones que no te hacen falta valen entre 3 y 5 de oro (foto: ayer).»
function Bo.Linea(r)
	local t = format(L["En tu banco: %s %s"], N.Plural(r.montones, L["%d montón que no te hace falta vale"], L["%d montones que no te hacen falta valen"]), Bo.Texto(r))
	return t .. (r.foto and " (" .. format(L["foto: %s"], M.Hace(r.foto)) .. ")." or ".")
end

-- Con el banco abierto, lo que cambia se cuenta otra vez (sin esto, las marcas se borraban al mover la primera cosa).
local function pintar()
	if not D.BancoAbierto() then return end
	Bo.Estado() -- (las marcas salen de la cuenta)
	if M.Separar then M.Separar.PintarBanco() end
end
local function alCambiar()
	local habia = next(marcas) ~= nil
	vencer()
	if not D.BancoAbierto() then return end
	N.Una("bolsas.bancoOro", 1, function()
		if D.BancoAbierto() and (Bo.Estado(pintar) or habia) then pintar() end
	end)
end
for _, ev in ipairs({ "BAG_UPDATE_DELAYED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "QUEST_ACCEPTED", "QUEST_TURNED_IN",
	"QUEST_REMOVED", "SKILL_LINES_CHANGED", "AUCTION_HOUSE_CLOSED", "BANKFRAME_OPENED" }) do N.Evento(ev, alCambiar) end
M.Escuchar("CANDADO", alCambiar)      -- (pusiste o quitaste un candado)
N.Escuchar("ALFA_PLAN", alCambiar)    -- (seguiste, dejaste o cambiaste un plan)
N.Escuchar("SETTING_CHANGED", function(ruta) if ruta == "" or tostring(ruta):find("^" .. M.ID) then alCambiar() end end)

AlfaBolsas = type(rawget(_G, "AlfaBolsas")) == "table" and rawget(_G, "AlfaBolsas") or {}
AlfaBolsas.OroDelBanco = function(alSaber) return Bo.Estado(alSaber) end
AlfaBolsas.TextoOroDelBanco, AlfaBolsas.LineaOroDelBanco = Bo.Texto, Bo.Linea
AlfaBolsas.SacarOro = function() return Bo.Sacar() end

if N.PorProbar then
	N.PorProbar({ id = "bolsas.bancoOro", modulo = "bolsas", orden = 25, solo = true, version = "1.9.4", titulo = L["El oro que tienes en el banco"],
		paso = L["Abre tu banco: lo que vale vender lleva su marca. En «Depositar», elige «Sacar lo que vale vender»."],
		hecho = function()
			local d = N.DatosPersonaje(M.ID).bancoOro
			if type(d) ~= "table" then return nil end
			local valor, de = Bo.Texto({ bajo = d.bajo or 0, alto = d.alto or 0 }), tonumber(d.de) or 0
			if de > (d.montones or 0) then return "si", format(L["%d de %d montones; todo junto valía %s."], d.montones or 0, de, valor) end
			return "si", format(L["%s, %s."], N.Plural(d.montones or 0, L["%d montón"], L["%d montones"]), valor)
		end })
end
