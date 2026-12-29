-- Alfa - Rutas: una sola parada en la ciudad (1.9.8; antes, 1.4.0, «entrenar y vender» al cerrar misiones). toxic3000 / La Jauría. GPL-3.0.
--
-- Había dos rutas de ciudad que hacían lo mismo a medias: la casilla «Mandados» (comerciante e instructor) y la de «Al
-- final, a la ciudad» (lo mismo, con su propia cuenta). Ahora es una: lo que de verdad tienes pendiente, en este orden:
--   buzón (lo que se vendió; si solo hay carta, «puede haber»), banco (lo que vale vender), subasta (lo que deja más
--   ahí), comerciante (traes qué venderle o toca reparar), tu instructor de clase y los de oficio (llegaste al tope).
-- Lo que no hace falta no sale: ni un instructor sin el nivel o sin el dinero. El lugar de cada cosa lo da «Buscar
-- cerca», que no manda a la otra facción ni a quien solo está en una fiesta del año.
-- Lo que cobra un instructor de oficio no está en los datos: si saliste de con él sin aprender, no vuelve a salir hasta
-- que traigas bastante más dinero (Cd.MAS).
--
-- Sale donde ya estaba: la casilla «Mandados» de Inicio (Hacer.lua), «Al final, a la ciudad» (CerrarTodo.lua) y, al
-- entrar a una ciudad de tu lado con dos cosas o más, una línea del recuadro, una vez por visita (clase «ciudad»,
-- Lineas.lua). La ruta es «Tu ruta» de siempre, con tu clic; cada parada se marca al cerrar su ventana.
--
--   Cd.Motivos(ceder) -> { { clave, nombre, ... }, ... }   lo pendiente, en su orden (mira las bolsas: en una tarea)
--   Cd.Partes(motivos, desde, ceder, tope, mapa) -> partes, nombres    con su lugar, para Cr.EnOrden; tope: segundos que
--       se aleja, como mucho, de donde estás (lo que queda más lejos no entra); mapa: solo lo que hay en esa ciudad.
--       Si ya estás en una ciudad de tu lado y ahí hay algo de lo pendiente, se hace ahí: lo que solo está en otra (el
--       instructor de tu clase, un rango alto) espera, y no se lleva a la otra lo que podías hacer en esta.
--   Cd.Armar(ceder) -> res (como H.Armar)        Cd.Empezar() -> true | false        Cd.Texto(motivos) -> «Buzón, banco»
--   Cd.EnCiudad() -> mapa | nil                  Cd.Prendido() (el interruptor de «Al final, a la ciudad»)

local ADDON, M = ...
local L, N = M.L, M.N
local I, T, Cr, H, Ln = M.Indice, M.Tareas, M.Cerrar, M.Hacer, M.Lineas
local Cd = {}
M.Ciudad = Cd

N.Fabrica(M.ID, { cerrarCiudad = false })

local type, ipairs, pcall, rawget, format, concat, floor, max = type, ipairs, pcall, rawget, string.format, table.concat, math.floor, math.max

Cd.VALE = 1000   -- cobre: menos que esto no es motivo para ir a vender (10 de plata, como en el banco)
Cd.JUNTO = 300   -- segundos: más lejos que esto de lo demás, ya es otra ciudad
Cd.MAS = 1.25    -- el dinero que ya no te alcanzó (o no quisiste gastar), por esto, para volver a mandarte con él
Cd.OTRA = 20     -- segundos para volver a mirar, si al llegar no se podía ver la línea (ibas en una ruta, recuadro plegado)
Cd.ESPERA = 5    -- segundos tras llegar a la ciudad: lo que tarda en poderse medir el camino
Cd.DURA = 600    -- segundos que se queda la línea

local ID = { buzon = -601, banco = -602, subasta = -603, vender = -604, clase = -605, oficio = -606 }

local function llamar(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b, c = pcall(f, ...)
	if ok then return a, b, c end
end
local function enCombate() return InCombatLockdown and InCombatLockdown() or false end
local function dinero() return N.LeerNumero(GetMoney and GetMoney()) or 0 end
local function de(modulo, cual) local m = rawget(_G, modulo) return type(m) == "table" and m[cual] or nil end
local function pj() return M.Personaje() end

function Cd.Prendido() return N.Ajuste(M.ID .. ".cerrarCiudad") == true end

---------------------------------------------------------------------------
-- Lo que tienes pendiente
---------------------------------------------------------------------------

-- Los oficios en su tope que ya puedes subir con un instructor.
local function oficios()
	local out, sin = {}, pj().oficioSinPagar or {}
	for _, o in ipairs(M.OficiosGuia.Mios()) do
		local t = M.Asistente.TopeSinDatos(o.linea, o.rank, o.max)
		if t and t.como == "instructor" and dinero() >= M.num(sin[o.linea .. ":" .. o.max], 0) * Cd.MAS then
			out[#out + 1] = { clave = "oficio:" .. o.linea, nombre = M.OficiosGuia.Nombre(o.linea), linea = o.linea, rango = t.rango, rangoNombre = t.nombre }
		end
	end
	return out
end

function Cd.Motivos(ceder)
	local out = {}
	local function mete(m) out[#out + 1] = m end
	local cobrar = M.num(llamar(de("AlfaComercio", "PorCobrar")), 0) > 0
	if cobrar or N.SiJuego(rawget(_G, "HasNewMail")) then mete({ clave = "buzon", nombre = L["buzón"], sabe = cobrar }) end
	local banco = llamar(de("AlfaBolsas", "OroDelBanco"))
	if banco then mete({ clave = "banco", nombre = L["banco"], lista = banco.lista }) end
	local para = de("AlfaComercio", "ParaSubasta")
	local n, valor = 0, 0
	if para then n, valor = para(ceder) end -- (puede pausar: sin pcall)
	if banco or n > 0 and valor >= Cd.VALE then mete({ clave = "subasta", nombre = L["subasta"], valor = valor }) end
	local cosas, vale = llamar(de("AlfaBolsas", "Venta"))
	local libres, aviso = llamar(de("AlfaInicio", "Bolsas"))
	local peor, primer = llamar(de("AlfaInicio", "Desgaste"))
	local vender = M.num(cosas, 0) > 0 and (M.num(vale, 0) >= Cd.VALE or libres and libres <= aviso) or false
	local reparar = peor and peor <= primer or false
	if vender or reparar then
		mete({ clave = "vender", nombre = vender and reparar and L["vender y reparar"] or vender and L["vender"] or L["reparar"], vender = vender, reparar = reparar })
	end
	local nivel = N.LeerNumero(UnitLevel and UnitLevel("player"), nil)
	local nuevas, costo, conocido = llamar(N.PorAprender, nivel)
	if nivel and conocido and M.num(nuevas, 0) > 0 and dinero() >= M.num(costo, 0) then
		mete({ clave = "clase", nombre = L["tu instructor"], n = nuevas })
	end
	for _, o in ipairs(oficios()) do mete(o) end
	return out
end

function Cd.Texto(l)
	local nombres = {}
	for i, m in ipairs(l) do nombres[i] = m.clave == "buzon" and not m.sabe and L["buzón (puede haber)"] or m.nombre end
	return concat(nombres, ", ")
end

---------------------------------------------------------------------------
-- Dónde queda cada cosa
---------------------------------------------------------------------------
local TIPO = { buzon = "mailbox", banco = "bank", subasta = "auction", vender = "repair", clase = "class" }
-- Lo que solo hay en una ciudad manda: lo demás se busca junto a eso.
local ANCLA = { "subasta", "banco", "clase", "oficio", "buzon", "vender" }

local function familia(m) return m.linea and "oficio" or m.clave end

local function buscar(m, cerca, ceder, mapa)
	local p, seg = M.CercaBuscar.Find(m.linea and "trainer" or TIPO[m.clave], m.linea, cerca, ceder, m.rango, mapa)
	ceder()
	return p, seg
end

local function con(p, conNombre, sinNombre) return p.name and format(conNombre, p.name) or sinNombre end

local function pasoDe(m, p)
	local titulo, texto, nota
	if m.clave == "buzon" then
		titulo, texto = L["Tu buzón"], m.sabe and L["Recoge lo que se vendió"] or L["Puede haber algo tuyo"]
	elseif m.clave == "banco" then
		local l = {}
		for i, x in ipairs(m.lista or {}) do if i <= 3 then l[i] = x.nombre end end
		titulo, texto, nota = L["Tu banco"], L["Saca lo que vale vender"], concat(l, ", ")
	elseif m.clave == "subasta" then
		titulo, texto = L["Casa de subastas"], L["Pon a la venta lo que no usas"]
	elseif m.clave == "vender" then
		titulo, texto = L["Vende y repara"], con(p, L["Vende y repara con %s"], L["Vende y repara aquí"])
	elseif m.clave == "clase" then
		titulo, texto = L["Tu instructor"], con(p, L["Aprende lo nuevo con %s"], L["Aprende lo nuevo aquí"])
		nota = M.Plural(m.n, L["%d cosa nueva"], L["%d cosas nuevas"])
	else
		titulo, texto = m.nombre, format(L["Aprende el rango %s"], m.rangoNombre)
		nota = p.name
	end
	return H._.pasoNota(titulo, texto, p, nota ~= "" and nota or nil, m.clave == "vender" and "vender" or "cd:" .. m.clave)
end

local function partesEn(motivos, desde, ceder, tope, mapa)
	local partes, van, sitio = {}, {}, {}
	-- 1. De donde se parte: lo primero de ANCLA que queda a la mano.
	local ancla
	for _, cual in ipairs(ANCLA) do
		for _, m in ipairs(motivos) do
			if not ancla and familia(m) == cual then
				local p, seg = buscar(m, desde, ceder, mapa)
				if p and (not tope or cual == "vender" or (seg or I.LEJOS) <= tope) then ancla, sitio[m] = p, p end
			end
		end
	end
	if not ancla then return partes, van end
	-- 2. Lo demás, junto a eso. (Lo de vender, si aquí no hay, donde te quede más cerca a ti.)
	local antes = {}
	for i, m in ipairs(motivos) do
		local p, seg = sitio[m], 0
		if not p then p, seg = buscar(m, ancla, ceder, mapa) end
		if p and (seg or I.LEJOS) > Cd.JUNTO then p = m.clave == "vender" and buscar(m, desde, ceder, mapa) or nil end
		if p then
			local paso = pasoDe(m, p)
			local id = m.linea and ID.oficio - i or ID[m.clave]
			paso.mid, paso.antes = id, M.Copia(antes) -- (Ajustar.lua los respeta al reordenar)
			paso.objetivos[1].pnj = p.kind == "npc" and p.id or nil
			local pm = H._.parteMandado(id, p, paso)
			pm.antes = paso.antes
			partes[#partes + 1], van[#van + 1], antes[#antes + 1] = pm, m, id
		end
	end
	return partes, van
end

function Cd.Partes(motivos, desde, ceder, tope, mapa)
	local aqui = mapa or Cd.EnCiudad()
	if aqui then
		local partes, van = partesEn(motivos, desde, ceder, tope, aqui)
		if mapa or #partes > 0 then return partes, van end
	end
	return partesEn(motivos, desde, ceder, tope)
end

function Cd.Armar(ceder)
	local desde = M.Aqui()
	if not desde then return { porque = L["Aquí adentro no puedo: al salir te la armo."] } end
	local listo, motivo = I.CodexListo()
	if not listo then return { porque = I.TextoMotivo(motivo) } end
	local partes, van = Cd.Partes(Cd.Motivos(ceder), desde, ceder)
	if #partes == 0 then return { porque = L["No tienes nada pendiente en la ciudad."] } end
	local pasos, _, calc = Cr.EnOrden(partes, desde, ceder)
	return { pasos = pasos, misiones = {}, fuera = {}, aparte = {}, destinos = H._.destinosDe(pasos), sinMedir = calc.sinMedir,
		seg = calc.segundos, claves = { mandados = true }, texto = Cd.Texto(van) }
end

-- alNada: que no diga nada si no hay a qué ir (al cerrar tus misiones nadie lo pidió en ese momento).
function Cd.Empezar(alNada)
	if enCombate() then
		M.TrasPelea(L["Tu ruta"], "ciudad", function() Cd.Empezar(alNada) end, "hago")
		return false
	end
	if T.Corriendo("hacer:ciudad") then return false end
	Ln.Quitar("ciudad")
	T.Lanzar("hacer:ciudad", Cd.Armar, function(res)
		if not (res and res.pasos) then
			if not alNada then H._.alFallar(res and res.porque or L["No pude armar tu ruta. Prueba otra vez."]) end
			return
		end
		H._.instalarLuego(res, function(ok, por) if not ok then H._.alFallar(por) end end)
	end)
	return true
end

-- Al acabar «Terminar mis misiones», con su interruptor prendido. Si ya vas en otra ruta, esa sigue.
function Cd.AlCerrar() return not H._.laMia() and Cd.Empezar(true) end

---------------------------------------------------------------------------
-- Cada parada se marca al terminar en ella
---------------------------------------------------------------------------
local function hecha(clave)
	H.Vencer() -- (lo que se miró para la casilla ya no vale)
	local a = H._.laMia()
	if a then H._.marcar(a, { ["cd:" .. clave] = true }) end
end
N.Evento("MAIL_CLOSED", function() hecha("buzon") end)
N.Evento("BANKFRAME_CLOSED", function() hecha("banco") end)
N.Evento("AUCTION_HOUSE_CLOSED", function() hecha("subasta") end)
N.Evento("MERCHANT_CLOSED", function() H.Vencer() end)

-- El de clase: el de la parada u otro de tu clase (el de montar y el de armas también abren esa ventana). Sin saber con
-- quién hablaste, o si ya no te falta nada, cuenta.
local function esElTuyo(id)
	local a, suyo = H._.laMia(), nil
	for _, s in ipairs(a and a.pasos or {}) do
		if s.objetivos[1].mandado == "cd:clase" then suyo = s.objetivos[1].pnj or 0 end
	end
	if not id or not suyo or suyo == id then return true end
	local n, _, conocido = llamar(N.PorAprender, N.LeerNumero(UnitLevel and UnitLevel("player"), nil))
	if conocido and M.num(n, 0) == 0 then return true end
	for _, x in ipairs(M.CercaBuscar.DeTuClase()) do if x == id then return true end end
	return false
end

-- El oficio que ya salió de su tope: su parada queda hecha, lo hayas aprendido con quien sea.
local function yaSubieron()
	local a = H._.laMia()
	for i, s in ipairs(a and a.pasos or {}) do
		local que = s.objetivos[1].mandado
		local linea = type(que) == "string" and tonumber(que:match("^cd:oficio:(%d+)$"))
		if linea and not M.Guia.MetaMarcada(i, 1) then
			local r, mx = M.OficiosGuia.Habilidad(linea) -- (sin poder leerlo, no se sabe)
			if r and not M.Asistente.TopeSinDatos(linea, r, mx) then hecha("oficio:" .. linea) end
		end
	end
end
N.Evento("SKILL_LINES_CHANGED", function() if H._.laMia() then N.Una("rutas.ciudad.oficio", 1, yaSubieron) end end)

local conQuien, deOficio
N.Evento("TRAINER_SHOW", function()
	conQuien, deOficio = M.Dia40.ConQuien(), N.SiJuego(rawget(_G, "IsTradeskillTrainer")) and true or false
end)
N.Evento("TRAINER_CLOSED", function()
	local id, oficio = conQuien, deOficio
	conQuien, deOficio = nil, nil
	if oficio == nil then return end
	if not oficio then
		if esElTuyo(id) then hecha("clase") end
		return
	end
	yaSubieron()
	if not id then return end
	for _, m in ipairs(oficios()) do -- (sigue en su tope: ¿con quien se lo enseñaba?)
		local o = llamar(de("AlfaDatos", "Oficio"), m.linea)
		for _, x in ipairs(o and o.rangos and o.rangos[m.rango] or {}) do
			if x == id then
				local p = pj()
				p.oficioSinPagar = p.oficioSinPagar or {}
				local _, mx = M.OficiosGuia.Habilidad(m.linea)
				p.oficioSinPagar[m.linea .. ":" .. mx] = dinero()
			end
		end
	end
	local a = H._.laMia()
	for _, s in ipairs(a and a.pasos or {}) do
		local o = s.objetivos[1]
		if o.pnj == id and type(o.mandado) == "string" and o.mandado:find("^cd:oficio") then hecha(o.mandado:sub(4)) end
	end
end)

---------------------------------------------------------------------------
-- Al entrar a una ciudad: una línea del recuadro, una vez por visita
---------------------------------------------------------------------------
function Cd.EnCiudad()
	local p = M.Aqui()
	if not p or llamar(N.Cliente.EnVuelo) then return nil end
	local bando = N.Leer(llamar(rawget(_G, "UnitFactionGroup"), "player"))
	for _, c in ipairs(M.Ciudades.CAPITALES) do if c.map == p.map and c.f == bando then return p.map end end
	return nil
end

-- La visita se da por vista cuando la línea salió, o cuando se miró y no había dos cosas. Si todavía no se podía (ibas en
-- una ruta que quizá termina aquí, el recuadro plegado, los datos sin cargar), se vuelve a mirar en un rato.
local revisar
local function otroRato() N.Una("rutas.ciudad", Cd.OTRA, revisar) end

local function ofrecer(mapa)
	if H._.laMia() or not Ln.ALaVista("ciudad") then return otroRato() end
	if not Ln.Puede("ciudad", "ciudad:" .. mapa) then pj().ciudadVista = mapa return end -- (la cerraste hace poco)
	T.Lanzar("ciudad:mirar", function(ceder)
		local desde = M.Aqui()
		if not (desde and I.CodexListo()) then return nil end
		local motivos = Cd.Motivos(ceder)
		if #motivos < 2 then return {} end
		return select(2, Cd.Partes(motivos, desde, ceder, nil, mapa))
	end, function(van, err)
		if err then N.Error(err) end
		if Cd.EnCiudad() ~= mapa then return end
		if not err and (not van or #van > 1 and (H._.laMia() or not Ln.ALaVista("ciudad"))) then return otroRato() end
		pj().ciudadVista = mapa
		if err or #van < 2 then return end
		Ln.Poner("ciudad", { tono = "neutro", icono = "ic-comercio", clave = "ciudad:" .. mapa,
			titulo = format(L["Pendiente en esta ciudad: %s"], Cd.Texto(van)),
			uno = { L["Hacerlo en un viaje"], function() Cd.Empezar() end } },
			function() return Cd.EnCiudad() == mapa and not H._.laMia() end, Cd.DURA)
	end)
end

function revisar()
	if not M.Aqui() then return end -- (una pantalla de carga, una mazmorra: todavía no se sabe)
	local mapa, p = Cd.EnCiudad(), pj()
	if not mapa then
		if not llamar(N.Cliente.EnVuelo) then p.ciudadVista = nil end
		return
	end
	if p.ciudadVista == mapa then return end
	if enCombate() then return N.FueraDeCombate("rutas.ciudad", revisar) end
	ofrecer(mapa)
end
local function pronto() N.Una("rutas.ciudad", Cd.ESPERA, revisar) end
for _, ev in ipairs({ "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "PLAYER_CONTROL_GAINED" }) do N.Evento(ev, pronto) end

N.AlConectar(function() pj().ciudad = nil end) -- (la cuenta de la ruta de antes de la 1.9.8)
