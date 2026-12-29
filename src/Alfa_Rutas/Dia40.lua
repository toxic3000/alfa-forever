-- Alfa - Rutas: el día del 40 en un solo viaje (1.9.4). toxic3000 / La Jauría. GPL-3.0.
--
-- Para tener montura hay que pasar por el buzón, el banco, la subasta, tu instructor, el de equitación y quien vende la
-- montura de tu raza, y cada quien lo hacía de memoria. Desde el 39 y sin montura, un clic arma «Tu ruta» con lo que de
-- verdad te toca, en el orden que menos tarda (Cerrar.lua, Cr.EnOrden), y va en el recuadro con su flecha como cualquier otra.
--   * El buzón, si hay ventas por cobrar o carta nueva; el banco, si hay algo que valga sacar (AlfaBolsas.OroDelBanco); la
--     subasta, si hay qué vender. El buzón y el banco van antes de la subasta.
--   * Equitación y la montura (en ese orden), solo con el nivel 40 y el oro de las dos ya en la mano. Si falta algo, lo dice y
--     arma lo que sí se puede; en cuanto te alcanza a medio viaje, el recuadro ofrece lo que sigue.
--   * Tu instructor de clase, si te enseña algo y te alcanza sin tocar el oro de la montura.
--   Con menos de dos paradas no hay viaje: no se ofrece. Paladines y brujos aprenden la suya con su instructor: tampoco.
-- Los lugares salen de los datos de Alfa: el maestro y el vendedor de cada raza, por su número. Lo demás, el que quede mejor
-- de dos: cerca de ti o cerca de tu maestro de equitación.
-- El precio de verdad: al hablar con un maestro de equitación se lee lo que te cobra (ya con tu descuento) y se guarda por
-- personaje. Con él, el plan y la portada dejan de decir «unos 100».
-- Con el banco abierto y oro por juntar, el recuadro ofrece sacar lo que vale (Alfa_Bolsas/BancoOro.lua), de un clic.
--
--   D4.Ofrece() -> { completo, niveles, oro (cobre que falta), costo, medido, buzon, banco, subasta, clase = { n, costo } | nil,
--       aprender } | nil          D4.Texto(o) -> la línea del plan
--   D4.Empezar() -> bool          D4.Armar(ceder) -> { pasos, ... } | { porque }     (dentro de una tarea; el banco)
--   AlfaRuta.Dia40 = { Ofrece, Texto, Empezar }     AlfaRuta.CostoMontura() -> cobre | nil (leído, equitación y montura)

local ADDON, M = ...
local L, N = M.L, M.N
local T, Cr, H, Ln = M.Tareas, M.Cerrar, M.Hacer, M.Lineas
local D4 = {}
M.Dia40 = D4

local ipairs, type, tonumber, pcall, rawget, format, concat, max, min = ipairs, type, tonumber, pcall, rawget, string.format, table.concat, math.max, math.min

local RIDING = 762
D4.DESDE = 39
D4.TOPE = 59        -- (al 60 ya es otra montura)
D4.BANCO_DESDE = 30 -- desde aquí, con el banco abierto, se ofrece sacar lo que vale
D4.ANIMAL = 100000  -- cobre: la montura normal, sin contar la equitación (lo que dicen los datos de Alfa para todas)
-- El maestro de equitación de cada raza y quienes venden su montura (los lugares, de AlfaDatos).
local DE_RAZA = {
	Human = { maestro = 4732, venden = { 384, 1460, 2357, 4885 } }, NightElf = { maestro = 4753, venden = { 4730 } },
	Dwarf = { maestro = 4772, venden = { 1261 } }, Gnome = { maestro = 7954, venden = { 7955 } },
	Orc = { maestro = 4752, venden = { 3362 } }, Tauren = { maestro = 3690, venden = { 3685 } },
	Scourge = { maestro = 4773, venden = { 4731 } }, Troll = { maestro = 7953, venden = { 7952 } },
	Skyborne = { maestro = 265756, venden = { 265756 } }, -- (enseña y vende: Alfa_Enciclopedia/Coleccion.lua)
}
D4.DE_RAZA = DE_RAZA
local MAESTRO, VENDE = {}, {}
for _, r in pairs(DE_RAZA) do
	MAESTRO[r.maestro] = true
	for _, v in ipairs(r.venden) do VENDE[v] = true end
end
local DE_CLASE = { PALADIN = true, WARLOCK = true }

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function llamar(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b, c = pcall(f, ...)
	if ok then return a, b, c end
	return nil
end
local function dinero() return M.num(GetMoney and GetMoney(), 0) end
local function yo() return M.Indice.Jugador() end
local function monta() return M.num(llamar(N.Cliente and N.Cliente.RangoOficio, RIDING), 0) > 0 end
local function clase() return N.Leer((select(2, llamar(UnitClass, "player")))) end
local function raza() return DE_RAZA[N.Leer((select(2, llamar(UnitRace, "player")))) or ""] end
local function conQuien() -- el número del PNJ con quien hablas | nil
	local g = N.Leer(llamar(rawget(_G, "UnitGUID"), "npc"))
	return type(g) == "string" and tonumber(g:match("^Creature%-.-%-(%d+)%-%x+$")) or nil
end

---------------------------------------------------------------------------
-- El precio de verdad
---------------------------------------------------------------------------
local function leido()
	local e = M.Personaje().equitacion
	return type(e) == "table" and tonumber(e.c) or nil
end
function D4.CostoMontura()
	local c = leido()
	return c and c + D4.ANIMAL or nil
end

-- Con el maestro de equitación enfrente: lo que cobra por lo primero que aún no sabes.
local function leerMaestro()
	if monta() or not MAESTRO[conQuien() or 0] then return end
	local menor
	for i = 1, M.num(llamar(rawget(_G, "GetNumTrainerServices")), 0) do
		local _, _, tipo = llamar(rawget(_G, "GetTrainerServiceInfo"), i)
		tipo = N.Leer(tipo)
		if tipo == "available" or tipo == "unavailable" then
			local c = M.num(llamar(rawget(_G, "GetTrainerServiceCost"), i), 0)
			if c > 0 and (not menor or c < menor) then menor = c end
		end
	end
	if not menor then return end
	M.Personaje().equitacion = { c = menor, t = time and time() or 0, nv = yo().level }
	M.Avisar("PLAN_AVANCE")
	if N.UnaSiNo and N.RevisarPorProbar then N.UnaSiNo("rutas.dia40.confirmar", 2, N.RevisarPorProbar, { fueraDeCombate = true }) end
end
D4.LeerMaestro = leerMaestro
D4.ConQuien = conQuien -- (1.9.8: Ciudad.lua)

---------------------------------------------------------------------------
-- Lo que te toca
---------------------------------------------------------------------------
local function costo()
	local _, c = M.Planes.Equitacion()
	return c, leido() ~= nil
end
local function delBanco()
	local B = rawget(_G, "AlfaBolsas")
	return type(B) == "table" and llamar(B.OroDelBanco) or nil
end
local function porVender()
	local B = rawget(_G, "AlfaBolsas")
	local n, valor = llamar(type(B) == "table" and B.Venta or nil)
	return M.num(n, 0) > 0 and M.num(valor, 0) > 0
end
local function hayCarta()
	local C = rawget(_G, "AlfaComercio")
	if M.num(llamar(type(C) == "table" and C.PorCobrar or nil), 0) > 0 then return true end
	return N.SiJuego(rawget(_G, "HasNewMail"))
end

function D4.Ofrece()
	local p = yo()
	if p.level < D4.DESDE or p.level > D4.TOPE or monta() or DE_CLASE[clase() or ""] then return nil end
	local o = { niveles = max(0, 40 - p.level) }
	o.costo, o.medido = costo()
	o.oro = max(0, o.costo - dinero())
	o.completo = o.niveles == 0 and o.oro == 0
	o.buzon = hayCarta() or nil
	if o.oro > 0 then
		o.banco = delBanco()
		o.subasta = (o.banco ~= nil or porVender()) or nil
	end
	if o.completo then
		local n, c, conocido = llamar(N.PorAprender, p.level)
		if not conocido then o.clase = {} -- (sin haberlo visto: va al final, con lo que te quede)
		elseif M.num(n, 0) > 0 then
			if dinero() - o.costo >= M.num(c, 0) then o.clase = { n = n, costo = c } else o.sinClase = c end
		end
	end
	local paradas = (o.buzon and 1 or 0) + (o.banco and 1 or 0) + (o.subasta and 1 or 0) + (o.clase and 1 or 0) + (o.completo and 2 or 0)
	return paradas >= 2 and o or nil
end

local function queFalta(o)
	local niveles = o.niveles > 0 and M.Plural(o.niveles, L["%d nivel"], L["%d niveles"]) or nil
	local oro = o.oro > 0 and N.DineroTexto(o.oro, true) or nil
	return niveles and oro and format(L["%s y %s"], niveles, oro) or niveles or oro
end

function D4.Texto(o)
	local l = {}
	if o.buzon then l[#l + 1] = L["el buzón"] end
	if o.banco then l[#l + 1] = L["el banco"] end
	if o.subasta then l[#l + 1] = L["la subasta"] end
	if o.completo then l[#l + 1] = L["equitación"] l[#l + 1] = L["tu montura"] end
	if o.clase then l[#l + 1] = L["tu instructor"] end
	local t = format(L["En un solo viaje: %s."], concat(l, ", "))
	if not o.completo then t = t .. " " .. format(L["Aprender a montar, cuando tengas lo que falta: %s."], queFalta(o)) end
	if o.sinClase then t = t .. " " .. format(L["Tu instructor queda para después: con la montura no te alcanza para sus %s."], N.DineroTexto(o.sinClase, true)) end
	return t
end

---------------------------------------------------------------------------
-- Armarlo
---------------------------------------------------------------------------
-- El lugar de un PNJ que queda más cerca de `cerca` -> { map, x, y, c, z, id, name } | nil
local function lugarDe(ids, cerca)
	local AD = rawget(_G, "AlfaDatos")
	local mejor, dm
	for _, id in ipairs(ids) do
		for _, l in ipairs(llamar(AD and AD.Lugares, id) or {}) do
			if l.map and l.x and l.y then
				local p = { map = l.map, x = l.x, y = l.y, c = l.c, z = l.z or l.alt, id = id, kind = "npc" }
				local d = cerca and M.LineaRecta(cerca, p) or 0
				if not dm or d < dm then mejor, dm = p, d end
			end
		end
	end
	if mejor then mejor.name = llamar(AD.Nombre, "pnj", mejor.id) end
	return mejor
end

-- El orden: quién va antes de quién (los números son de mandados, no de misiones: negativos).
local ID = { buzon = -401, banco = -402, subasta = -403, equitacion = -404, montura = -405, clase = -406 }

local function parte(clave, p, titulo, texto, nota, antes)
	local paso = H._.pasoNota(titulo, texto, p, nota, "d40:" .. clave)
	paso.mid, paso.antes = ID[clave], antes -- (Ajustar.lua los respeta al reordenar)
	local pm = H._.parteMandado(ID[clave], p, paso)
	pm.antes = antes
	return pm
end

local function nombres(b)
	local l = {}
	for i = 1, min(3, #(b.lista or {})) do l[i] = b.lista[i].nombre end
	return concat(l, ", ")
end
local function con(p, conNombre, sinNombre) return p.name and format(conNombre, p.name) or sinNombre end

-- Las paradas, con lo de ciudad cerca de `cerca` -> partes, faltó (nombres de lo que no se halló)
local function partesDe(o, cerca, maestro, vende, ceder)
	local partes, sin, hay = {}, {}, {}
	local function mete(clave, p, ...)
		partes[#partes + 1] = parte(clave, p, ...)
		hay[#hay + 1] = ID[clave]
	end
	local function busca(tipo, que)
		local p = M.CercaBuscar.Find(tipo, nil, cerca, ceder)
		ceder()
		if not p then sin[#sin + 1] = que end
		return p
	end
	local p = o.buzon and busca("mailbox", L["el buzón"])
	if p then mete("buzon", p, L["Tu buzón"], L["Recoge lo que se vendió"], nil) end
	p = o.banco and busca("bank", L["el banco"])
	if p then mete("banco", p, L["Tu banco"], L["Saca lo que vale vender"], nombres(o.banco)) end
	p = o.subasta and busca("auction", L["la subasta"])
	if p then
		local antes = {}
		for i, id in ipairs(hay) do antes[i] = id end
		mete("subasta", p, L["Casa de subastas"], L["Pon a la venta lo que no usas"], L["El oro llega a tu buzón cuando se venda. Lo que vale más con un comerciante, véndeselo a él."], antes)
	end
	if o.completo and maestro then
		local antes = {}
		for i, id in ipairs(hay) do antes[i] = id end
		mete("equitacion", maestro, L["Aprende a montar"], con(maestro, L["Aprende equitación con %s"], L["Aprende equitación aquí"]),
			format(o.medido and L["Junto con la montura: %s."] or L["Junto con la montura, unos %s."], N.DineroTexto(o.costo, true)), antes)
		if vende then
			mete("montura", vende, L["Tu montura"], con(vende, L["Compra tu montura con %s"], L["Compra tu montura aquí"]), nil, { ID.equitacion })
		else sin[#sin + 1] = L["quién vende tu montura"] end
	end
	p = o.clase and busca("class", L["tu instructor"])
	if p then
		local n = o.clase.n
		mete("clase", p, L["Tu instructor"], con(p, L["Aprende lo nuevo con %s"], L["Aprende lo nuevo aquí"]),
			n and M.Plural(n, L["%d cosa nueva"], L["%d cosas nuevas"]) or nil, not n and o.completo and { vende and ID.montura or ID.equitacion } or nil)
	end
	return partes, sin
end

function D4.Armar(ceder)
	local desde = M.Aqui()
	if not desde then return { porque = L["Aquí adentro no puedo: al salir te la armo."] } end
	local listo, motivo = M.Indice.CodexListo()
	if not listo then return { porque = M.Indice.TextoMotivo(motivo) } end
	local o = D4.Ofrece()
	if not o then return { porque = L["Por ahora no hay nada que hacer en un viaje así."] } end
	local e = M.Planes.Equitacion()
	local r = raza()
	local maestro = r and lugarDe({ r.maestro }) or e and { map = e.mapa, x = e.x, y = e.y } or nil
	local vende = r and lugarDe(r.venden, maestro)
	if not vende and r and r.venden[1] == r.maestro then vende = maestro end -- (el mismo: donde esté el maestro)
	ceder()
	local mejor
	for i, cerca in ipairs({ desde, maestro }) do
		if i == 1 or o.completo then -- (sin equitación en el viaje, lo de tu ciudad más cercana)
			local partes, sin = partesDe(o, cerca, maestro, vende, ceder)
			if #partes > 0 then
				local pasos, _, calc = Cr.EnOrden(partes, desde, ceder)
				if #pasos > 0 and (not mejor or #sin < #mejor.sin or #sin == #mejor.sin and calc.segundos < mejor.calc.segundos) then
					mejor = { pasos = pasos, calc = calc, sin = sin }
				end
			end
			ceder()
		end
	end
	if not mejor then return { porque = L["No encontré esos lugares cerca de ti."] } end
	return { pasos = mejor.pasos, misiones = {}, fuera = {}, sin = mejor.sin, aparte = {}, destinos = H._.destinosDe(mejor.pasos), sinMedir = mejor.calc.sinMedir,
		seg = mejor.calc.segundos, nombre = o.completo and L["Tu día del 40"] or L["Junta para tu montura"], dia40 = o.completo and "completo" or "juntar" }
end

---------------------------------------------------------------------------
-- Empezarlo (con tu clic)
---------------------------------------------------------------------------
function D4.Empezar()
	if enCombate() then
		M.TrasPelea(L["Tu día del 40"], "dia40", D4.Empezar, "hago")
		return false
	end
	if T.Corriendo("hacer:dia40") or not D4.Ofrece() then return false end
	Ln.Quitar("dia40")
	T.Lanzar("hacer:dia40", D4.Armar, function(res)
		if not (res and res.pasos) then return H._.alFallar(res and res.porque or L["No pude armar tu ruta. Prueba otra vez."]) end
		H._.instalarLuego(res, function(ok, por)
			if not ok then return H._.alFallar(por) end
			M.Personaje().dia40 = { t = time and time() or 0, p = #res.pasos, s = res.seg, que = res.dia40 }
			if #res.sin > 0 then M.Aviso(res.nombre, format(L["No sé dónde queda: %s."], concat(res.sin, ", ")), { icono = "ic-info", tono = "aviso" }) end
			if N.RevisarPorProbar then N.RevisarPorProbar() end
		end)
	end)
	return true
end

local function enMarcha()
	local r = H._.ruta()
	return r and r.dia40 and H._.laMia() or nil, r and r.dia40
end

-- A medio viaje ya te alcanza (o subiste al 40): se ofrece lo que sigue, sin cambiarte nada solo.
local function revisar()
	local a, que = enMarcha()
	if not a or que ~= "juntar" then return Ln.Quitar("dia40") end
	local o = D4.Ofrece()
	if not (o and o.completo) or Ln.Hay("dia40") then return end
	Ln.Poner("dia40", { tono = "exito", icono = "ic-lobo", titulo = L["Ya te alcanza para tu montura"],
		uno = { L["Ir por ella"], D4.Empezar } }, function()
		local va, cual = enMarcha()
		local x = va and cual == "juntar" and D4.Ofrece()
		return x and x.completo or false
	end)
end
D4.Revisar = revisar
local function luego() if select(2, enMarcha()) then N.Una("rutas.dia40", 1, revisar) end end

-- Cada parada se marca al terminar en ella.
local function hecha(clave)
	local a = enMarcha()
	if a then H._.marcar(a, { ["d40:" .. clave] = true }) end
	luego()
end
N.Evento("MAIL_CLOSED", function() hecha("buzon") end)
N.Evento("AUCTION_HOUSE_CLOSED", function() hecha("subasta") end)

local entrena, compra -- quién te enseña; { antes = tu dinero, npc } con quien vende
local function trasMaestro() if monta() then hecha("equitacion") end end
N.Evento("TRAINER_SHOW", function()
	entrena = conQuien()
	if MAESTRO[entrena or 0] then N.Una("rutas.dia40.maestro", 0.3, leerMaestro) end
end)
N.Evento("TRAINER_UPDATE", function() if MAESTRO[entrena or 0] then N.UnaSiNo("rutas.dia40.maestro", 0.3, leerMaestro) end end)
N.Evento("TRAINER_CLOSED", function()
	local id = entrena
	entrena = nil
	if MAESTRO[id or 0] then return trasMaestro() end
	if not (id and enMarcha()) then return end
	local AD = rawget(_G, "AlfaDatos")
	for _, x in ipairs(llamar(AD and AD.Instructores, 0, M.num(select(3, llamar(UnitClass, "player")), 0)) or {}) do
		if x == id then return hecha("clase") end -- (cualquiera de los de tu clase)
	end
end)
N.Evento("SKILL_LINES_CHANGED", function() if enMarcha() then N.Una("rutas.dia40.sabe", 0.5, trasMaestro) end end)
N.Evento("MERCHANT_SHOW", function()
	local id = conQuien()
	compra = VENDE[id or 0] and { antes = dinero() } or nil
end)
N.Evento("MERCHANT_CLOSED", function()
	local c = compra
	compra = nil
	if c and c.antes - dinero() >= D4.ANIMAL / 2 then
		if monta() and M.MejorarEquipo then M.MejorarEquipo.ConMontura(true) end -- (1.9.9: su oro ya no se aparta)
		hecha("montura")
	else luego() end -- (si no compraste nada, sigue pendiente)
end)
N.Evento("PLAYER_LEVEL_UP", luego)

-- Con el banco abierto: sacar lo que vale, en la línea del recuadro.
local bancoAbierto = false
local function ofrecerBanco()
	if not bancoAbierto or enCombate() then return end
	local p = yo()
	if p.level < D4.BANCO_DESDE or p.level > D4.TOPE or monta() or DE_CLASE[clase() or ""] then return end
	local B = rawget(_G, "AlfaBolsas")
	if type(B) ~= "table" or type(B.SacarOro) ~= "function" then return end
	local c = costo()
	if dinero() >= c then return end
	local b = llamar(B.OroDelBanco, function() N.Una("rutas.dia40.banco", 0.2, ofrecerBanco) end)
	if not b then return end
	Ln.Poner("dia40banco", { tono = "oro", icono = "ic-oro", titulo = format(L["Para tu montura: en el banco tienes %s"], llamar(B.TextoOroDelBanco, b) or ""),
		uno = { L["Sacarlo"], function() Ln.Quitar("dia40banco") B.SacarOro() end } }, function() return bancoAbierto end)
end
N.Evento("BANKFRAME_OPENED", function()
	bancoAbierto = true
	N.Una("rutas.dia40.banco", 0.6, ofrecerBanco)
end)
N.Evento("BANKFRAME_CLOSED", function()
	bancoAbierto = false
	Ln.Quitar("dia40banco")
	hecha("banco")
end)

AlfaRuta.Dia40 = { Ofrece = D4.Ofrece, Texto = D4.Texto, Empezar = D4.Empezar }
AlfaRuta.CostoMontura = D4.CostoMontura
AlfaRuta.CostoEquitacion = leido -- (solo aprender, lo que cobra el maestro: el aviso del 40, Alfa_Comodidades/Montar.lua)

-- Para revisar jugando.
if N.PorProbar then
	N.PorProbar({ id = "rutas.equitacion", modulo = "rutas", orden = 26, solo = true, version = "1.9.4", titulo = L["Lo que cuesta aprender a montar"],
		paso = L["Habla con tu maestro de equitación (no hace falta comprar nada): Alfa lee cuánto te cobra."],
		hecho = function()
			local c = leido()
			return c and "si" or nil, c and format(L["Aprender: %s."], N.DineroTexto(c, true)) or nil
		end })
	N.PorProbar({ id = "rutas.dia40", modulo = "rutas", orden = 27, solo = true, version = "1.9.4", titulo = L["El día del 40 en un solo viaje"],
		paso = L["Desde el nivel 39, en Planes, sigue «Listo para el 40» y toca «Hacerlo en un viaje»: las paradas se marcan solas."],
		hecho = function()
			local d = M.Personaje().dia40
			if type(d) ~= "table" then return nil end
			return "si", format(L["%s, unos %s."], M.Plural(tonumber(d.p) or 0, L["%d parada"], L["%d paradas"]), M.Minutos(tonumber(d.s) or 0))
		end })
end
