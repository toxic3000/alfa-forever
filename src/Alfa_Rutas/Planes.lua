-- Alfa - Rutas: Mis planes, listas de metas que arma el jugador
-- (toxic3000 / La Jauría). GPL-3.0.
--
-- Un plan es una lista ordenada de metas: "primero un objeto, luego 10 de
-- oro, luego cocina y luego el banco". Se guarda en la cuenta (sirve a
-- todos tus personajes); lo que lleva cada personaje se mide en vivo con el
-- juego y las metas pasadas quedan marcadas por personaje. El rastreador
-- muestra la meta de ahora (una a la vez) y, si tiene lugar, la flecha va
-- ahí sola al llegarle el turno.
--
-- Metas (tipo y sus datos):
--   objeto  item, kind, cantidad      hecha cuando lo tienes (tus bolsas y, 1.5.9, tu banco)
--           (1.4.3: paso = "juntar" | "fundir" | "fabricar" | "comprar" | "traer" | "conseguir",
--           veces, oficio, receta, como: un paso de «Un plan para conseguir…», Conseguir.lua)
--           (1.5.5, PL18: equivale = { [item] = n }, base = { [item] = n }: lo ya fundido o
--           hecho con él cuenta como n de este, menos lo que ya tenías al armar el plan)
--           (1.9.9: jefe = { key, jid, npc, nombre, donde, pct }: la pieza que persigues, el jefe de mazmorra que la suelta; los
--           intentos los cuenta Alfa_Mazmorras/Perseguir.lua. También se cumple al ponerte algo mejor)
--           (1.9.9: fuente = { tipo, … }: la pieza que te mejora y de dónde sale, MejorarEquipo.lua. También se cumple al
--           ponerte algo igual o mejor; si ya entregaste la misión que la daba, lo dice y ofrece quitarla)
--   oro     cobre                     hecha con GetMoney
--   prof    linea, nivel              hecha con el nivel de esa línea (nivel 1: aprenderla)
--   lugar   modo = "servicio" (servicio, linea) | "punto" (mapa, x, y, f, nombre)
--           | "marcador" (marcador + su mapa, x, y, nombre)      hecha al llegar
--   mision  quest, verbo = "accept" | "complete" | "turnin" | "hacer" (1.7.1: de principio a fin; Previas.lua), titulo
--   nivel   nivel                     hecha con tu nivel
--   rep     faccion, rango, nombre, desde   (1.5.7) hecha con tu reputación en esa facción (5 Amistoso ... 8 Exaltado)
--   nota    texto                     la marcas tú
--
-- Datos de la cuenta (N.Datos("rutas").misPlanes):
--   { seq, orden = { id, ... }, lista = { [id] = { id, nombre, metas = { meta, ... }, creado, plantilla?, mision? } } }
--   (mision, 1.7.1: el plan es para llegar a esa misión; su nombre sale de ella. Previas.lua)
-- Datos del personaje (N.DatosPersonaje("rutas")): planActivo = id,
--   planHechas = { [id] = { [uid] = true } }.
--
-- AlfaPlanes (global): Lista(), Activo(), Seguir(id), Dejar(), Nuevo(nombre),
--   Abrir(id) (el editor), Tarjeta() (la meta de ahora, para Hoy),
--   AgregarObjeto(itemID[, cantidad]) (a tu plan activo o a uno nuevo),
--   AgregarMeta(id, meta) (una meta como las de arriba).

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K

local Pl = {}
M.Planes = Pl

local type, ipairs, pairs, tostring, tonumber, pcall = type, ipairs, pairs, tostring, tonumber, pcall
local floor, max, min, format, sqrt = math.floor, math.max, math.min, string.format, math.sqrt

-- rutas.planFlecha: la flecha va sola a la meta con lugar cuando le toca.
N.Fabrica(M.ID, { planFlecha = true })

local LLEGAR = 25 -- yardas: "llegaste"
local RIDING = 762

-- 1.7.0: la flecha que puso una meta se va con ella: al marcarla, dejar el plan o seguir otro, seguía llevándote a lo que
-- ya no ibas a hacer. (Al llegar a un lugar no se toca: la flecha se va sola, con su aviso de llegada.)
local flechaMeta -- { uid, tipo, t = el destino que puso } (lo anota Pl.Ir)
-- 1.7.9 (28): ¿ese destino de la flecha lo puso una meta de tu plan? (su cuenta va bajo la flecha)
function Pl.EsSuFlecha(t) return t ~= nil and flechaMeta ~= nil and flechaMeta.t == t end
local function soltarFlecha(uid)
	local f = flechaMeta
	if not f or (uid and f.uid ~= uid) then return end
	flechaMeta = nil
	local V = N.Viaje
	if type(V) == "table" and V.SoltarEste then V.SoltarEste(f.t) end
end

local ticker  -- revisa la meta de lugar mientras le toca
local ultima  -- uid de la meta de ahora en la última revisión (false: plan terminado)
local olvidarLugar -- adelante: el lugar ya buscado de una meta de servicio
local firmaAvance, textoAvance -- (1.7.9, 15: lo último avisado: la firma sin números y el texto con ellos)

local function llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a, b, c = pcall(fn, ...)
	if ok then return a, b, c end
	return nil
end

local function Cp() return N.Cliente end

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------

local function cuenta()
	local d = N.Datos(M.ID)
	local p = d.misPlanes
	if type(p) ~= "table" then
		p = {}
		d.misPlanes = p
	end
	if type(p.lista) ~= "table" then p.lista = {} end
	if type(p.orden) ~= "table" then p.orden = {} end
	p.seq = M.num(p.seq, 0)
	return p
end

local function personaje()
	local d = N.DatosPersonaje(M.ID)
	if type(d.planHechas) ~= "table" then d.planHechas = {} end
	return d
end

local function nuevoId(prefijo)
	local p = cuenta()
	p.seq = p.seq + 1
	return prefijo .. tostring(time and time() or 0) .. "_" .. p.seq
end

---------------------------------------------------------------------------
-- 1.4.8 (C30): el nombre de un plan de «Conseguir N × objeto» sale del id
-- (pl.objeto = { item, cantidad }) al pintar, en tu idioma y en cuanto el
-- juego trae el objeto. Antes se guardaba el texto: con el objeto sin cargar,
-- el plan se llamaba «Conseguir 40 × Objeto 1234» para siempre.
---------------------------------------------------------------------------

local pedidos = {} -- item -> true: ya se le pidió al juego

-- Pide el objeto al juego (una vez) y, al llegar, repinta los planes.
local function pedirNombre(item)
	item = tonumber(item)
	if not item or pedidos[item] then return end
	pedidos[item] = true
	local listo = N.ObjetoListo
	if type(listo) ~= "function" then return end
	pcall(listo, item, function(_, bien)
		if bien == false then pedidos[item] = nil return end
		M.Avisar("PLANES")
		N.Emitir("ALFA_PLAN")
	end)
end
Pl.PedirNombre = pedirNombre

-- Un plan de antes de la 1.4.8 con «Objeto 1234» en el nombre: el id sale
-- de sus metas y el nombre se arregla solo.
local function reconocer(pl)
	if pl.objeto ~= nil or pl.plantilla ~= "conseguir" or type(pl.nombre) ~= "string" then return end
	pl.objeto = false
	for _, m in ipairs(type(pl.metas) == "table" and pl.metas or {}) do
		if type(m) == "table" and m.tipo == "objeto" and tonumber(m.item) then
			local a, b = pl.nombre:find(M.NombreProvisional(m.item), 1, true)
			if a then
				local resto = pl.nombre:sub(1, a - 1) .. pl.nombre:sub(b + 1)
				pl.objeto = { item = tonumber(m.item), cantidad = tonumber(resto:match("(%d+)")) or 1 }
				return
			end
		end
	end
end

-- -> el nombre del plan para pintarlo (y pl.nombre al día, para quien lo lea).
function Pl.NombrePlan(pl)
	if type(pl) ~= "table" then return "" end
	reconocer(pl)
	local o = pl.objeto
	if type(o) == "table" and tonumber(o.item) then
		local n = M.NombreConocido(o.item)
		if n then
			local nombre = format(L["Conseguir %d × %s"], max(1, floor(M.num(tonumber(o.cantidad), 1))), n)
			if pl.nombre ~= nombre then pl.nombre = nombre end
		else
			pedirNombre(o.item)
		end
	end
	-- 1.7.1: el de un plan para llegar a una misión, con el título que da el juego.
	if tonumber(pl.mision) then
		local C = N.Cliente
		local t = C and C.TituloMision and C.TituloMision(pl.mision)
		if type(t) == "string" and t ~= "" then
			local nombre = format(L["Llegar a %s"], M.Citar(t))
			if pl.nombre ~= nombre then pl.nombre = nombre end
		elseif pl.nombre == L["Mi plan"] then
			pl.nombre = format(L["Llegar a %s"], M.Citar(M.TituloMision(pl.mision)))
		end
	end
	return type(pl.nombre) == "string" and pl.nombre or L["Mi plan"]
end

local TIPOS = { objeto = true, oro = true, prof = true, lugar = true, mision = true, nivel = true, nota = true, rep = true }
-- 1.5.7 (oficios, C5): «rep», una reputación hasta un rango (antes de la nota libre).
Pl.TIPOS = { "objeto", "oro", "prof", "lugar", "mision", "nivel", "rep", "nota" }
-- 1.4.3: los pasos de «Un plan para conseguir…» (metas objeto con paso).
local PASOS = { traer = true, juntar = true, fundir = true, fabricar = true, comprar = true, conseguir = true }
Pl.PASOS = PASOS

-- Una meta limpia a partir de lo que llegue (editor, plantilla). -> meta | nil
function Pl.NuevaMeta(m)
	if type(m) ~= "table" or not TIPOS[m.tipo] then return nil end
	local t = { uid = m.uid or nuevoId("m"), tipo = m.tipo }
	if m.tipo == "objeto" then
		t.item = tonumber(m.item)
		if not t.item then return nil end
		t.kind = type(m.kind) == "string" and m.kind or "item"
		t.cantidad = max(1, min(9999, floor(M.num(tonumber(m.cantidad), 1))))
		t.nombre = type(m.nombre) == "string" and m.nombre or nil
		-- 1.4.8 (C30): «Objeto 1234» no es un nombre: con el id basta.
		if t.nombre == M.NombreProvisional(t.item) then t.nombre = nil end
		-- 1.9.9 (6): la pieza que persigues y el jefe que la suelta
		local j = m.jefe
		if type(j) == "table" and type(j.key) == "string" and j.jid ~= nil then
			local function texto(x) return type(x) == "string" and x ~= "" and x:sub(1, 80) or nil end
			local pct = tonumber(j.pct)
			t.jefe = { key = j.key:sub(1, 60), jid = tostring(j.jid):sub(1, 40), npc = tonumber(j.npc), nombre = texto(j.nombre), donde = texto(j.donde),
				pct = pct and pct > 0 and pct <= 100 and pct or nil }
		end
		if type(m.fuente) == "table" and M.MejorarEquipo then t.fuente = M.MejorarEquipo.Fuente(m.fuente) end -- (1.9.9: de dónde sale esa pieza)
		-- 1.4.3 (Conseguir.lua): el paso de un plan para conseguir algo.
		if PASOS[m.paso] then
			t.paso = m.paso
			t.veces = tonumber(m.veces) and max(1, floor(tonumber(m.veces))) or nil
			t.oficio = tonumber(m.oficio)
			t.receta = tonumber(m.receta)
			t.como = type(m.como) == "string" and m.como:sub(1, 20) or nil
			-- 1.5.5 (PL18): lo ya fundido o hecho con él cuenta (Conseguir.lua, Cs.Metas)
			if type(m.equivale) == "table" then
				for y, f in pairs(m.equivale) do
					y, f = tonumber(y), tonumber(f)
					if y and f and f > 0 and f < 1000 and y ~= t.item then
						t.equivale = t.equivale or {}
						t.equivale[y] = f
						local b = type(m.base) == "table" and tonumber(m.base[y]) or nil
						if b and b > 0 then
							t.base = t.base or {}
							t.base[y] = floor(b)
						end
					end
				end
			end
		end
	elseif m.tipo == "oro" then
		t.cobre = floor(M.num(tonumber(m.cobre), 0))
		if t.cobre <= 0 then return nil end
	elseif m.tipo == "prof" then
		t.linea = tonumber(m.linea)
		t.nivel = max(1, min(450, floor(M.num(tonumber(m.nivel), 1))))
		if not t.linea then return nil end
	elseif m.tipo == "lugar" then
		t.modo = m.modo
		t.nombre = type(m.nombre) == "string" and m.nombre or nil
		if m.modo == "servicio" then
			if type(m.servicio) ~= "string" then return nil end
			t.servicio, t.linea = m.servicio, tonumber(m.linea)
		elseif m.modo == "punto" or m.modo == "marcador" then
			t.mapa, t.x, t.y = tonumber(m.mapa), tonumber(m.x), tonumber(m.y)
			if not (t.mapa and t.x and t.y) then return nil end
			t.f = m.f == "e" and "e" or nil
			t.marcador = m.marcador
			t.mazmorra = m.mazmorra
		else
			return nil
		end
	elseif m.tipo == "mision" then
		t.quest = tonumber(m.quest)
		if not t.quest then return nil end
		t.verbo = (m.verbo == "accept" or m.verbo == "complete" or m.verbo == "hacer") and m.verbo or "turnin"
		t.titulo = type(m.titulo) == "string" and m.titulo or nil
	elseif m.tipo == "nivel" then
		t.nivel = max(2, min(80, floor(M.num(tonumber(m.nivel), 2))))
	elseif m.tipo == "rep" then
		t.faccion = tonumber(m.faccion)
		if not t.faccion then return nil end
		t.rango = max(5, min(8, floor(M.num(tonumber(m.rango), 5))))
		t.nombre = type(m.nombre) == "string" and N.Cortar(m.nombre, 60) or nil
		t.desde = tonumber(m.desde)
	elseif m.tipo == "nota" then
		t.texto = type(m.texto) == "string" and N.Cortar(m.texto, 200) or "" -- (1.9.1: por letras, como cuenta el campo)
		if t.texto == "" then return nil end
	end
	return t
end

function Pl.Lista()
	local p = cuenta()
	local out, vistos = {}, {}
	for _, id in ipairs(p.orden) do
		local pl = p.lista[id]
		if type(pl) == "table" and not vistos[id] then
			vistos[id] = true
			Pl.NombrePlan(pl)
			out[#out + 1] = pl
		end
	end
	-- Los que quedaron fuera del orden (no debería pasar) van al final.
	for id, pl in pairs(p.lista) do
		if not vistos[id] and type(pl) == "table" then
			p.orden[#p.orden + 1] = id
			out[#out + 1] = pl
		end
	end
	return out
end

function Pl.De(id)
	local pl = id and cuenta().lista[id]
	if type(pl) ~= "table" then return nil end
	if type(pl.metas) ~= "table" then pl.metas = {} end
	Pl.NombrePlan(pl)
	return pl
end

-- PLANES (interno) y ALFA_PLAN (del motor, para Hoy): algo cambió en los planes.
local function cambio(pl)
	if pl then pl.cambiado = time and time() or 0 end
	M.Avisar("PLANES")
	N.Emitir("ALFA_PLAN")
end

-- Tras editar un plan: revisar sin anunciar "Meta cumplida" ni mover la flecha.
local function revisarCallado()
	ultima = nil
	Pl.Revisar()
end

-- objeto (1.4.8): { item, cantidad } en un plan de «Conseguir N × objeto»: su
-- nombre sale del id al pintar (Pl.NombrePlan).
function Pl.Nuevo(nombre, metas, plantilla, objeto)
	local p = cuenta()
	local pl = { id = nuevoId("p"), nombre = (type(nombre) == "string" and nombre ~= "") and nombre or L["Mi plan"], metas = {},
		creado = time and time() or 0, plantilla = plantilla }
	if type(objeto) == "table" and tonumber(objeto.item) then
		pl.objeto = { item = tonumber(objeto.item), cantidad = max(1, floor(M.num(tonumber(objeto.cantidad), 1))) }
		Pl.NombrePlan(pl)
	end
	for _, m in ipairs(metas or {}) do
		local t = Pl.NuevaMeta(m)
		if t then pl.metas[#pl.metas + 1] = t end
	end
	p.lista[pl.id] = pl
	table.insert(p.orden, 1, pl.id)
	cambio(pl)
	return pl
end

function Pl.Duplicar(id)
	local pl = Pl.De(id)
	if not pl then return nil end
	local metas = {}
	for i, m in ipairs(pl.metas) do
		local c = M.Copia(m)
		c.uid = nil
		metas[i] = c
	end
	return Pl.Nuevo(format(L["%s (copia)"], Pl.NombrePlan(pl)), metas, pl.plantilla)
end

function Pl.Borrar(id)
	local p = cuenta()
	if not p.lista[id] then return end
	p.lista[id] = nil
	for i = #p.orden, 1, -1 do if p.orden[i] == id then table.remove(p.orden, i) end end
	local c = personaje()
	c.planHechas[id] = nil
	if c.planActivo == id then c.planActivo = nil soltarFlecha() end
	cambio(nil)
end

function Pl.Renombrar(id, nombre)
	local pl = Pl.De(id)
	if not pl or type(nombre) ~= "string" then return end
	nombre = nombre:gsub("^%s+", ""):gsub("%s+$", "")
	nombre = N.Cortar(nombre, 60) -- (1.9.1: por letras; por bytes partía una ñ o una rusa)
	if nombre == "" or nombre == pl.nombre then return end
	pl.nombre = nombre
	pl.objeto = false -- 1.4.8: el nombre que le pones manda sobre el del objeto
	cambio(pl)
end

local function indice(pl, uid)
	for i, m in ipairs(pl.metas) do if m.uid == uid then return i end end
	return nil
end

function Pl.AgregarMeta(id, meta, pos)
	local pl = Pl.De(id)
	local t = pl and Pl.NuevaMeta(meta)
	if not t then return nil end
	pos = tonumber(pos)
	if pos and pos >= 1 and pos <= #pl.metas + 1 then table.insert(pl.metas, pos, t) else pl.metas[#pl.metas + 1] = t end
	cambio(pl)
	revisarCallado()
	return t
end

function Pl.CambiarMeta(id, uid, meta)
	local pl = Pl.De(id)
	local i = pl and indice(pl, uid)
	if not i then return nil end
	meta.uid = uid
	local t = Pl.NuevaMeta(meta)
	if not t then return nil end
	pl.metas[i] = t
	local hechas = personaje().planHechas[id]
	if hechas then hechas[uid] = nil end
	-- El lugar que se buscó era del servicio de antes (otro tipo, otra profesión).
	if olvidarLugar then olvidarLugar(uid) end
	soltarFlecha(uid)
	cambio(pl)
	revisarCallado()
	return t
end

-- 1.4.9 (U48): quitar una meta se puede deshacer (la última quitada vuelve a
-- su lugar, con su avance). avisar: el aviso con «Deshacer» (lo pide la vista).
local quitada -- { id, meta, pos, hecha }
function Pl.QuitarMeta(id, uid, avisar)
	local pl = Pl.De(id)
	local i = pl and indice(pl, uid)
	if not i then return end
	local m = pl.metas[i]
	local hechas = personaje().planHechas[id]
	quitada = { id = id, meta = m, pos = i, hecha = hechas and hechas[uid] or nil }
	table.remove(pl.metas, i)
	soltarFlecha(uid)
	cambio(pl)
	revisarCallado()
	if avisar then
		M.Aviso(L["Quitaste una meta"], format(L["«%s» ya no está en tu plan."], Pl.Titulo(m)),
			{ icono = "ic-lista", pedido = true, lya = false, historial = false, duracion = 10,
				acciones = { { texto = L["Deshacer"], alClic = function() Pl.DeshacerQuitar() end } } })
	end
	return true
end

function Pl.DeshacerQuitar()
	local q = quitada
	quitada = nil
	local pl = q and Pl.De(q.id)
	if not pl then return false end
	if indice(pl, q.meta.uid) then return false end -- (ya volvió)
	local pos = math.min(math.max(1, q.pos), #pl.metas + 1)
	table.insert(pl.metas, pos, q.meta)
	if q.hecha then
		local c = personaje()
		c.planHechas[q.id] = c.planHechas[q.id] or {}
		c.planHechas[q.id][q.meta.uid] = q.hecha
	end
	cambio(pl)
	revisarCallado()
	return true
end


function Pl.MoverMeta(id, uid, delta)
	local pl = Pl.De(id)
	local i = pl and indice(pl, uid)
	if not i then return end
	local j = i + delta
	if j < 1 or j > #pl.metas then return end
	pl.metas[i], pl.metas[j] = pl.metas[j], pl.metas[i]
	cambio(pl)
	revisarCallado()
end

---------------------------------------------------------------------------
-- Cómo va cada meta (en vivo)
---------------------------------------------------------------------------

local function nombreOficio(linea)
	if linea == RIDING then
		local C = Cp()
		local n = C and llamar(C.NombreOficio, RIDING)
		return type(n) == "string" and n ~= "" and n or L["Equitación"]
	end
	local n = M.Oficios and llamar(M.Oficios.Nombre, linea)
	if type(n) == "string" and n ~= "" and n ~= "?" then return n end
	-- (1.5.9: el nombre de Alfa antes que el puro número)
	local Of = M.OficiosGuia
	return Of and Of.Tiene(linea) and Of.Nombre(linea) or tostring(linea)
end
Pl.NombreOficio = nombreOficio

local function rango(linea)
	local C = Cp()
	local r = C and llamar(C.RangoOficio, linea)
	return type(r) == "number" and r or 0
end

local function dinero() return M.num(GetMoney and GetMoney(), 0) end

local function nivel()
	local n = UnitLevel and UnitLevel("player")
	return M.num(n, 1)
end

-- -> en tus bolsas, en tu banco
local function cuantos(item)
	local C = Cp()
	local n = M.num(C and llamar(C.CuantosObjetos, item, false), 0)
	return n, max(0, M.num(C and llamar(C.CuantosObjetos, item, true), n) - n)
end

function Pl.NombreObjeto(m)
	local n = M.NombreConocido(m.item)
	if n then return n end
	-- 1.4.8 (C30): aún sin nombre: el que trajo la meta (si es de verdad), y se
	-- le pide al juego, que repinta al llegar.
	pedirNombre(m.item)
	local ph = M.NombreProvisional(m.item)
	if type(m.nombre) == "string" and m.nombre ~= "" and m.nombre ~= ph then return m.nombre end
	return ph
end

local function tituloMision(m)
	local C = Cp()
	local t = C and llamar(C.TituloMision, m.quest)
	if type(t) == "string" and t ~= "" then return t end
	t = M.TituloMision(m.quest)
	if t and t ~= format(L["Misión %d"], m.quest) and t ~= L["Una misión"] then return t end
	return m.titulo or t
end

-- Lo que pide la meta, en una línea.
function Pl.Titulo(m)
	local t = m.tipo
	if t == "objeto" then
		local n = Pl.NombreObjeto(m)
		if m.paso and M.Conseguir then return M.Conseguir.TituloPaso(m.paso, m.cantidad, n) end
		return m.cantidad > 1 and format(L["Conseguir %d × %s"], m.cantidad, n) or format(L["Conseguir %s"], n)
	elseif t == "oro" then
		return format(L["Juntar %s"], N.Dinero(m.cobre, true))
	elseif t == "prof" then
		if m.nivel <= 1 then return format(L["Aprender %s"], nombreOficio(m.linea)) end
		return format(L["Subir %s a %d"], nombreOficio(m.linea), m.nivel)
	elseif t == "lugar" then
		if m.modo == "servicio" then
			local Ce = M.Cerca
			local n = m.nombre or (Ce and Ce.Nombre(m.servicio, m.linea)) or m.servicio
			-- (1.7.0: estos ya dicen qué hacer; «Ir a: Reparar tu equipo» no se entendía)
			if n == L["Reparar tu equipo"] or n == L["Comprar comida y bebida"] or n == L["Reparar"] then return n end
			return format(L["Ir a: %s"], n)
		end
		return format(L["Ir a: %s"], m.nombre or M.Zona(m.mapa) or L["un lugar"])
	elseif t == "mision" then
		local q = M.Citar(tituloMision(m))
		if m.verbo == "accept" then return format(L["Tomar %s"], q) end
		if m.verbo == "complete" then return format(L["Completar %s"], q) end
		if m.verbo == "hacer" then return format(L["Hacer %s"], q) end
		return format(L["Entregar %s"], q)
	elseif t == "nivel" then
		return format(L["Llegar a nivel %d"], m.nivel)
	elseif t == "rep" then
		return format(L["%s hasta %s"], Pl.NombreFaccion(m.faccion, m.nombre), Pl.NombreRango(m.rango))
	end
	return m.texto or ""
end

Pl.ICONO = { objeto = "ic-bolsas", oro = "ic-oro", prof = "ic-oficios", lugar = "ic-flecha", mision = "ic-misiones", nivel = "ic-nivel", nota = "ic-info",
	rep = "ic-manada" }
Pl.NOMBRE = { objeto = L["Conseguir un objeto"], oro = L["Juntar oro"], prof = L["Subir una profesión"], lugar = L["Ir a un lugar"],
	mision = L["Una misión"], nivel = L["Llegar a un nivel"], nota = L["Nota libre"], rep = L["Una reputación"] }

local rt = { lugar = {}, lejos = {} } -- lo que no se guarda: el lugar de cada meta de servicio; lo lejos que empezó

-- O26 (1.5.0): a cuántas yardas cuenta «llegaste», según el lugar y lo lejos
-- que estaba al empezar: un PNJ (servicio) se pide de cerca; la entrada de una
-- mazmorra, en su explanada; un punto que empezó muy lejos (otro continente o
-- del otro lado de la zona) tiene un poco más de margen.
function Pl.RadioLlegar(m, d)
	local base = LLEGAR
	if m.modo == "servicio" then base = 15 elseif m.mazmorra then base = 40 end
	if m.uid and d then
		local d0 = rt.lejos[m.uid]
		if not d0 or d > d0 then rt.lejos[m.uid] = d d0 = d end
		if d0 >= 1500 then base = base + 10 end
	end
	return base
end

-- Dónde queda una meta con lugar: mapa, x, y, f, nombre (o nil).
local function destino(m)
	if m.tipo ~= "lugar" then return nil end
	if m.modo == "servicio" then
		local p = rt.lugar[m.uid]
		if p then return p.map, p.x, p.y, p.f, p.name end
		return nil
	end
	return m.mapa, m.x, m.y, m.f, m.nombre
end
Pl.Destino = destino

local function distancia(mapa, x, y, f)
	local C = Cp()
	if not C then return nil end
	local c, wx, wy = llamar(C.MapaAMundo, mapa, x, y, f)
	local pc, px, py = llamar(C.PosicionJugador)
	if not (c and pc and c == pc and type(wx) == "number" and type(px) == "number") then return nil end
	return sqrt((wx - px) ^ 2 + (wy - py) ^ 2)
end

-- 1.5.5 (PL18): cuántos llevas de una meta de objeto: los de tus bolsas y lo que ya fundiste
-- o hiciste con ellos (m.equivale, menos lo que ya tenías: m.base). -> total, de lo hecho, del banco
-- 1.5.9: lo del banco también es tuyo y ya no se vuelve a pedir (menos en «sacar del banco», claro).
function Pl.Cuantos(m)
	local n, banco = cuantos(m.item)
	if m.paso == "traer" then banco = 0 end
	local hecho = 0
	if type(m.equivale) == "table" then
		for y, f in pairs(m.equivale) do
			local b, g = cuantos(y)
			local extra = b + g - (type(m.base) == "table" and tonumber(m.base[y]) or 0)
			if extra > 0 then hecho = hecho + extra * f end
		end
	end
	hecho = floor(hecho + 1e-6)
	return n + banco + hecho, hecho, banco
end

-- Lo que falta de una meta de objeto (con lo ya fundido o hecho). -> n
function Pl.Falta(m)
	if type(m) ~= "table" or m.tipo ~= "objeto" then return nil end
	local n = Pl.Cuantos(m)
	return max(0, (m.cantidad or 1) - n)
end

-- 1.9.4 (4): cuántos de ese objeto pide tu plan activo en las metas que te faltan. -> n
function Pl.Pide(item)
	local pl, n = Pl.Activo(), 0
	for _, m in ipairs(pl and pl.metas or {}) do
		if m.tipo == "objeto" and m.item == item then
			local _, hecho = Pl.Cuantos(m)
			n = n + max(0, (tonumber(m.cantidad) or 1) - (tonumber(hecho) or 0))
		end
	end
	return n
end
AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.PlanPide = function(item) return Pl.Pide(item) end

-- 1.5.9: con tu ritmo de verdad (lo que llevas ganado desde que entraste; antes de un cuarto de hora no
-- se promete nada). -> segundos | nil
function Pl.TiempoOro(cobre)
	-- 1.8.3 (46): primero TU ritmo de los últimos días (N.SuHora: lo que ganas por hora jugada, no solo desde que
	-- entraste); sin medir todavía, el de esta sesión de antes.
	local Sh = N.SuHora
	local t = type(Sh) == "table" and Sh.RitmoTotal and Sh.RitmoTotal() or nil
	if t and t.medido and t.oroHora >= 100 then return cobre / t.oroHora * 3600, "suhora" end
	local Co = rawget(_G, "AlfaComercio")
	local d = type(Co) == "table" and llamar(Co.OroPorHora)
	if type(d) ~= "table" or (tonumber(d.segundos) or 0) < 900 or (tonumber(d.porHora) or 0) < 100 then return nil end
	return cobre / d.porHora * 3600
end
function Pl.TiempoNivel()
	local X = N.Experiencia
	local xp, tope = UnitXP and N.LeerNumero(UnitXP("player")), UnitXPMax and N.LeerNumero(UnitXPMax("player"))
	if not xp or not tope or tope <= xp then return nil end
	-- 1.8.3 (46): primero TU ritmo de los últimos días (N.SuHora); sin medir, el de los últimos 15 min de antes.
	local Sh = N.SuHora
	local t = type(Sh) == "table" and Sh.RitmoTotal and Sh.RitmoTotal() or nil
	if t and t.medido and t.xpHora > 0 then return (tope - xp) / t.xpHora * 3600, "suhora" end
	local r = type(X) == "table" and llamar(X.Ritmo)
	if type(r) ~= "number" or r <= 0 then return nil end
	return (tope - xp) / r * 3600
end

-- 1.9.9 (6): la pieza que persigues: quién la suelta, su probabilidad aproximada (de los datos) y tus intentos. -> como Pl.Estado
function Pl.EstadoJefe(m)
	local j = m.jefe
	if Pl.Cuantos(m) >= m.cantidad then return true, m.cantidad, m.cantidad, L["Ya la tienes"] end
	local Mz = rawget(_G, "AlfaMazmorras")
	local e = type(Mz) == "table" and llamar(Mz.Persigue, m.item) or nil
	if e and e.mejor then return true, m.cantidad, m.cantidad, L["Ya traes algo mejor"] end
	local p = {}
	-- (el nombre del jefe puede llegar después de que la elegiste)
	local AD = rawget(_G, "AlfaDatos")
	local quien = j.nombre or (j.npc and type(AD) == "table" and llamar(AD.Nombre, "pnj", j.npc)) or nil
	if quien and j.donde then p[1] = format(L["La suelta %s, en %s"], quien, j.donde)
	elseif quien then p[1] = format(L["La suelta %s"], quien)
	elseif j.donde then p[1] = format(L["Sale en %s"], j.donde) end
	if j.pct then p[#p + 1] = j.pct < 1 and L["menos de 1 de cada 100 veces"] or format(L["unas %d de cada 100 veces"], floor(j.pct + 0.5)) end
	local n = e and tonumber(e.n) or 0
	p[#p + 1] = n > 0 and M.Plural(n, L["llevas %d intento"], L["llevas %d intentos"]) or L["todavía sin intentos"]
	local txt = table.concat(p, " · ")
	return false, 0, m.cantidad, txt, txt
end

-- -> hecha, actual, total, texto del avance, lo que el conteo no dice (dónde, cuánto falta: el recuadro lo pone
--    junto a «18/100») | nil
function Pl.Estado(m)
	local t = m.tipo
	if t == "objeto" and m.jefe then return Pl.EstadoJefe(m) end -- (1.9.9, 6)
	if t == "objeto" then
		local n, hecho, banco = Pl.Cuantos(m)
		if m.fuente and n < m.cantidad and M.MejorarEquipo and M.MejorarEquipo.Superada(m) then return true, m.cantidad, m.cantidad, L["Ya traes algo mejor"] end
		local txt = format(L["%d de %d en tus bolsas"], min(n, m.cantidad), m.cantidad)
		if hecho > 0 then txt = format(L["%d de %d, contando lo que ya hiciste con ellos"], min(n, m.cantidad), m.cantidad)
		elseif banco > 0 then txt = format(L["%d de %d, contando los %d de tu banco"], min(n, m.cantidad), m.cantidad, min(banco, m.cantidad)) end
		-- 1.4.3: dice dónde, desde la zona en que estás. 1.5.9: todas las metas de objeto, con lo que tardas en llegar.
		local d
		if n < m.cantidad and M.Conseguir then
			if m.fuente and M.MejorarEquipo then d = M.MejorarEquipo.Texto(m) else d = M.Conseguir.DondeMeta(m) end
			if d then txt = txt .. " · " .. d end
		end
		return n >= m.cantidad, min(n, m.cantidad), m.cantidad, txt, d or nil
	elseif t == "oro" then
		local d = dinero()
		local txt = format(L["Tienes %s de %s"], N.Dinero(min(d, m.cobre), true), N.Dinero(m.cobre, true))
		local seg = d < m.cobre and Pl.TiempoOro(m.cobre - d)
		local falta = seg and format(L["≈ %s a tu ritmo"], N.Duracion(seg, true)) or nil
		if falta then txt = txt .. " · " .. falta end
		return d >= m.cobre, min(d, m.cobre), m.cobre, txt, falta
	elseif t == "prof" then
		local r = rango(m.linea)
		if m.nivel <= 1 then return r > 0, r > 0 and 1 or 0, 1, r > 0 and L["Ya la sabes"] or L["Aún no la aprendes"] end
		local txt = r > 0 and format(L["Vas en %d de %d"], r, m.nivel) or L["Aún no la aprendes"]
		-- 1.5.9: tu rango ya no sube más sin aprender el siguiente.
		local Of = M.OficiosGuia
		local _, tope
		if Of then _, tope = Of.Habilidad(m.linea) end
		local falta = r <= 0 and txt or nil
		if r > 0 and r < m.nivel and tope and r >= tope then
			falta = L["primero aprende el siguiente rango"]
			txt = txt .. " · " .. falta
		end
		return r >= m.nivel, min(r, m.nivel), m.nivel, txt, falta
	elseif t == "nivel" then
		local n = nivel()
		local txt = format(L["Eres nivel %d"], n)
		local seg = n < m.nivel and Pl.TiempoNivel()
		local falta = seg and format(L["≈ %s para el %d"], N.Duracion(seg, true), n + 1) or nil
		if falta then txt = txt .. " · " .. falta end
		return n >= m.nivel, min(n, m.nivel), m.nivel, txt, falta
	elseif t == "rep" then
		return Pl.EstadoRep(m)
	elseif t == "mision" then
		local C = Cp()
		local hecha = C and llamar(C.MisionHecha, m.quest) and true or false
		local en = C and llamar(C.EnMision, m.quest) and true or false
		local lista = en and C and llamar(C.ListaParaEntregar, m.quest) and true or false
		if m.verbo == "accept" then return hecha or en, (hecha or en) and 1 or 0, 1, en and L["En tu registro"] or (hecha and L["Ya la hiciste"] or L["Aún no la tomas"]) end
		if m.verbo == "complete" then return hecha or lista, (hecha or lista) and 1 or 0, 1, lista and L["Lista para entregar"] or (en and L["En tu registro"] or (hecha and L["Ya la hiciste"] or L["Aún no la tomas"])) end
		return hecha, hecha and 1 or 0, 1, lista and L["Lista para entregar"] or (en and L["En tu registro"] or (hecha and L["Entregada"] or L["Aún no la tomas"]))
	elseif t == "lugar" then
		local mapa, x, y, f = destino(m)
		local d = mapa and distancia(mapa, x, y, f)
		-- O26 (1.5.0): pasar volando por encima no cuenta como llegar.
		local C = Cp()
		if d and C and C.EnVuelo and llamar(C.EnVuelo) then
			return false, 0, 1, L["En vuelo: cuenta al aterrizar"]
		end
		if d and d <= Pl.RadioLlegar(m, d) then return true, 1, 1, L["Ya llegaste"] end
		-- 1.5.9: lejos, la zona y lo que tardas («Tanaris, a 21 min»); de cerca, las yardas.
		local lejos = (not d or d > 800) and M.Conseguir and M.Conseguir.DondeMeta(m)
		if lejos then return false, 0, 1, lejos end
		if d then
			local txt = type(N.Viaje.Distancia) == "function" and llamar(N.Viaje.Distancia, d) or format("%d yd", floor(d + 0.5))
			return false, 0, 1, format(L["A %s"], txt)
		end
		local z = mapa and M.Zona(mapa)
		return false, 0, 1, z and format(L["En %s"], z) or L["Clic en Llévame: la flecha te lleva"]
	end
	return false, 0, 1, L["Márcala cuando la hagas"]
end

---------------------------------------------------------------------------
-- El plan activo y su meta de ahora
---------------------------------------------------------------------------

function Pl.Activo()
	local id = personaje().planActivo
	local pl = Pl.De(id)
	if id and not pl then personaje().planActivo = nil end
	return pl
end

local function hechas(pl)
	local c = personaje()
	local h = c.planHechas[pl.id]
	if type(h) ~= "table" then
		h = {}
		c.planHechas[pl.id] = h
	end
	return h
end

function Pl.EstaHecha(pl, m) return hechas(pl)[m.uid] == true end

-- 1.9.9: una meta de oro que ya juntaste y luego gastaste (queda apuntado: volver a tener esa cifra no la junta otra vez).
function Pl.OroGastado(pl, m)
	local h, k = hechas(pl), "gasto:" .. tostring(m.uid)
	if not h[m.uid] then h[k] = nil return false end
	if dinero() < m.cobre then h[k] = true end
	return h[k] == true
end

-- La primera meta sin hacer -> meta, índice. Al pasar por las ya cumplidas,
-- las marca (si después vendes el objeto, la meta sigue hecha).
function Pl.Actual(pl, sinMarcar)
	if not pl then return nil end
	local h = hechas(pl)
	for i, m in ipairs(pl.metas) do
		if not h[m.uid] then
			local ok = m.tipo ~= "nota" and Pl.Estado(m)
			if ok and not sinMarcar then
				h[m.uid] = true
			elseif not ok then
				return m, i
			end
		end
	end
	return nil
end

function Pl.Avance(pl)
	local h = hechas(pl)
	local n = 0
	for _, m in ipairs(pl.metas) do if h[m.uid] then n = n + 1 end end
	return n, #pl.metas
end

-- 1.9.1: ¿es de los que arma Alfa y ya cumpliste todo? (los tuyos nunca: esos los quitas tú)
function Pl.Terminado(pl)
	if type(pl) ~= "table" or type(pl.metas) ~= "table" or #pl.metas == 0 then return false end
	-- (una plantilla cuenta mientras siga como salió: con tu nombre, tus metas o copiada ya es tuya)
	local deAlfa = pl.mision or pl.deAlfa or (pl.firmaPlantilla and not pl.copia and pl.nombre == pl.nombrePlantilla
		and Pl.FirmaMetas(pl.metas) == pl.firmaPlantilla)
	if not deAlfa then return false end
	if pl.mision and N.Cliente and N.Cliente.MisionHecha and N.Cliente.MisionHecha(pl.mision) then return true end
	local n, total = Pl.Avance(pl)
	return n == total
end

function Pl.MarcarHecha(pl, m, si)
	hechas(pl)[m.uid] = si and true or nil
	if si then soltarFlecha(m.uid) end
	cambio(pl)
	if si then Pl.Revisar() else revisarCallado() end
end

function Pl.Reiniciar(pl)
	personaje().planHechas[pl.id] = {}
	cambio(pl)
	revisarCallado()
end

---------------------------------------------------------------------------
-- Acciones de cada meta: Llévame (la flecha o una guía) y su ayuda
---------------------------------------------------------------------------

local function asistente(camino) if M.Asistente then M.Asistente.Abrir(camino) end end

local function flechaA(mapa, x, y, nombre, f, auto)
	local Nav = N.Viaje
	if type(Nav) ~= "table" or type(Nav.Destino) ~= "function" then
		-- 1.4.9 (U75): con su botón, sin el comando.
		M.Aviso(L["Mi plan"], L["La flecha no está lista ahora. Prueba en un momento; si sigue, «Revisar Alfa» lo revisa."],
			{ icono = "ic-aviso", tono = "aviso", accion = M.AccionRevisar() })

		return false
	end
	local t = llamar(Nav.Destino, mapa, x, y, nombre, f)
	if not t then
		M.Aviso(L["Mi plan"], L["No pude poner la flecha ahí."], { icono = "ic-aviso", tono = "aviso" })
		return false
	end
	if type(Nav.Empezar) == "function" then llamar(Nav.Empezar, t, nombre, L["Mi plan"]) end

	if not auto then M.Empezar() end
	return true
end

-- El lugar de una meta de servicio (lo busca la primera vez).
local function resolverServicio(m)
	local Ce = M.Cerca
	if not Ce then return nil end
	local p = Ce.Lugar(m.servicio, m.linea)
	if p then rt.lugar[m.uid] = p end
	return p
end

-- Pl.Revisar: la meta de servicio de ahora sin lugar todavía (tras /reload o
-- recién agregada) lo busca fuera de combate.
-- 1.7.9 (15): por partes (Ce.LugarPorPartes, una tarea de Rutas que cede) y una vez por zona: antes lo buscaba de
-- un jalón cada 30 s mientras caminabas (92 ms en «tarea rutas.planes»; 47 ms al tocar «Mi primera montura»).
-- Si no sale, se vuelve a buscar al cambiar de zona (ZONE_CHANGED_NEW_AREA ya revisa el plan), no con el reloj.
local buscado = {} -- uid -> la zona donde se buscó
olvidarLugar = function(uid) rt.lugar[uid], buscado[uid] = nil, nil end
local function zonaAhora()
	local C = Cp()
	return C and llamar(C.PosicionEnMapa) or "?"
end
function Pl.BuscarServicio(m)
	local Ce = M.Cerca
	if not (Ce and m and m.modo == "servicio") then return nil end
	if not Ce.LugarPorPartes then return resolverServicio(m) end
	local uid = m.uid
	local p = Ce.LugarPorPartes(m.servicio, m.linea, function(lugar)
		if not lugar then return end
		rt.lugar[uid] = lugar
		-- (llegó en otro cuadro: el plan se revisa, y si es la de ahora, la flecha va)
		local pl = Pl.Activo()
		local ahora = pl and Pl.Actual(pl, true)
		if ahora and ahora.uid == uid then
			firmaAvance = nil
			if N.Ajuste(M.ID .. ".planFlecha") ~= false and not (InCombatLockdown and InCombatLockdown()) then Pl.Ir(ahora, true) end
			Pl.Revisar()
		end
	end)
	if p then rt.lugar[uid] = p end
	return p
end
local function servicioPendiente(m)
	if not (m and m.tipo == "lugar" and m.modo == "servicio") or rt.lugar[m.uid] then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	local z = zonaAhora()
	if buscado[m.uid] == z then return false end
	buscado[m.uid] = z
	return Pl.BuscarServicio(m) ~= nil
end

-- Llévame: lo que acerca a la meta. -> true si hizo algo. auto: la flecha
-- que va sola al llegarle el turno (no cierra ventanas ni muestra nada).
local function irA(m, auto, boton)
	local t = m.tipo
	if t == "lugar" then
		if m.modo == "servicio" then
			local Ce = M.Cerca
			if not Ce then return false end
			local ok = Ce.Ir(m.servicio, m.linea, auto)
			if ok then resolverServicio(m) end
			return ok
		end
		if m.modo == "marcador" and m.marcador and AlfaMundo and AlfaMundo.SeguirMarcador then
			-- false: el marcador ya no está (o no se pudo): al punto guardado.
			local ok, puesto = pcall(AlfaMundo.SeguirMarcador, m.marcador)
			if ok and puesto then
				if not auto then M.Empezar() end
				return true
			end
		end
		return flechaA(m.mapa, m.x, m.y, m.nombre or Pl.Titulo(m), m.f, auto)
	elseif t == "objeto" and m.jefe then
		-- 1.9.9 (6): a la entrada de su mazmorra (dentro, su botín)
		if InCombatLockdown and InCombatLockdown() then
			M.TrasPelea(L["Mi plan"], "perseguirIr", function() Pl.Ir(m, auto, boton) end, "llevo")
			return false
		end
		local Mz = rawget(_G, "AlfaMazmorras")
		local ok, dentro = nil, nil
		if type(Mz) == "table" then ok, dentro = llamar(Mz.IrPorPieza, m.jefe.key) end
		if ok and not dentro and not auto then M.Empezar() end
		return ok and true or false
	elseif t == "objeto" and m.fuente and M.MejorarEquipo then
		return M.MejorarEquipo.Ir(m, boton) -- (1.9.9: a donde sale la pieza)
	elseif t == "objeto" then
		-- 1.4.3: un paso de «Un plan para conseguir…» va a lo suyo (la zona, la forja...).
		-- 1.5.9: y un objeto suelto, al primer paso de lo que hace falta (Conseguir.lua).
		return M.Conseguir.Ir(m, boton)
	elseif t == "prof" then
		-- 1.5.9: si ya la sabes, su guía te dice qué hacer y dónde (antes, siempre al entrenador más cercano,
		-- aunque estuviera en la capital); si no, a quien te la enseña.
		if m.linea == RIDING then
			local e = Pl.Equitacion()
			if e then return flechaA(e.mapa, e.x, e.y, L["Tu entrenador de equitación"], nil, auto) end
			asistente("profesiones")
			return true
		end
		local Of = M.OficiosGuia
		if Of and Of.Tiene(m.linea) and Of.Habilidad(m.linea) then
			-- (1.7.2: en el fondo: se abre sola en un momento)
			return Of.Pedir(m.linea, function() if not auto then M.Empezar() end end)
		end
		return M.Cerca and M.Cerca.Ir("trainer", m.linea) or false
	elseif t == "mision" then
		-- 1.7.1: una de un plan para llegar a otra: su guía es la del plan entero.
		local act = Pl.Activo()
		if act and act.mision and m.verbo == "hacer" then
			for _, x in ipairs(act.metas) do if x.uid == m.uid then M.Recoger.Desbloquear(act.mision) return true end end
		end
		local C = Cp()
		local en = C and llamar(C.EnMision, m.quest)
		if en then
			M.Cerrar.Agregar(m.quest)
			M.Cerrar.Ahora()
		else
			M.Recoger.Desbloquear(m.quest)
		end
		return true
	elseif t == "oro" then
		-- 1.5.9: las formas de hacer ese oro, desde donde estás (antes, el asistente de rutas).
		if M.VistaConseguir then return M.VistaConseguir.AbrirOro(m.cobre) end
		asistente("oro")
		return true
	elseif t == "nivel" then
		asistente("nivel")
		return true
	elseif t == "rep" then
		return Pl.IrRep(m, auto)
	end
	return false
end

function Pl.Ir(m, auto, boton)
	local V = N.Viaje
	local antes = type(V) == "table" and V.DestinoActual and V.DestinoActual()
	local ok = irA(m, auto, boton)
	local t = type(V) == "table" and V.DestinoPropio and V.DestinoPropio() and V.DestinoActual()
	if m.uid and t and t ~= antes then flechaMeta = { uid = m.uid, tipo = m.tipo, t = t } end
	return ok
end

-- El texto del botón de Llévame (o nil si la meta no tiene).
function Pl.TextoIr(m)
	local t = m.tipo
	if t == "objeto" and m.fuente and M.MejorarEquipo and M.MejorarEquipo.SinMision(m) then return L["Quitarla"] end
	if t == "lugar" or t == "objeto" and (m.jefe or m.fuente) then return L["Llévame"] end
	if t == "objeto" then
		if m.paso and M.Conseguir then return M.Conseguir.TextoIr(m.paso, m.como, m.oficio) end
		return L["Guíame"]
	end
	if t == "prof" then
		local Of = M.OficiosGuia
		return m.linea ~= RIDING and Of and Of.Tiene(m.linea) and Of.Habilidad(m.linea) and L["Cómo subirla"] or L["A su entrenador"]
	end
	if t == "mision" then return L["Llévame"] end
	if t == "oro" then return L["Cómo hacer oro"] end
	if t == "nivel" then return L["Cómo subir"] end
	if t == "rep" then return L["Cómo subirla"] end
	return nil
end

---------------------------------------------------------------------------
-- Revisar: avanza el plan cuando cumples la meta de ahora
---------------------------------------------------------------------------

local function relojLugar(m)
	local quiere = m ~= nil and m.tipo == "lugar"
	if quiere and not ticker then
		ticker = N.Ticker("rutas.planes", 1.5, function() Pl.Revisar(true) end)
	elseif not quiere and ticker then
		ticker:Cancel()
		ticker = nil
	end
end

local function alLlegarTurno(m)
	if not m or m.tipo ~= "lugar" then return end
	if m.modo == "servicio" and not rt.lugar[m.uid] and not (InCombatLockdown and InCombatLockdown()) then
		-- (1.7.9, 15: por partes; la flecha va cuando llega el lugar, en Pl.BuscarServicio)
		buscado[m.uid] = zonaAhora()
		if not Pl.BuscarServicio(m) then return end
	end
	if N.Ajuste(M.ID .. ".planFlecha") ~= false then Pl.Ir(m, true) end
end

-- desdeReloj: la revisión de cada 1.5 s; solo avisa PLAN_AVANCE si algo cambió.
-- 1.7.9 (15): las yardas no son un cambio. Caminando a una meta de lugar, «A 230 yd» cambiaba la firma cada 1,5 s y
-- el recuadro, «En curso» y las páginas de planes se rehacían enteros (~40 veces por minuto). Ahora la firma va sin
-- números (Pl.FirmaTexto) y, si solo cambiaron ellos, PLAN_DISTANCIA (el recuadro cambia ese texto y nada más).
function Pl.FirmaTexto(t) return type(t) == "string" and (t:gsub("[%d%.,]+", "#")) or "" end
function Pl.Revisar(desdeReloj)
	local pl = Pl.Activo()
	if not pl then
		relojLugar(nil)
		ultima = nil
		return
	end
	local antes = ultima
	local m = Pl.Actual(pl)
	if servicioPendiente(m) then m = Pl.Actual(pl) end
	ultima = m and m.uid or false
	relojLugar(m)
	if antes ~= nil and antes ~= ultima then
		-- Cambió la meta de ahora.
		if flechaMeta and flechaMeta.uid == antes and flechaMeta.tipo ~= "lugar" then soltarFlecha(antes) end
		if not m then
			-- (1.9.9, 10: ya montas: ese mismo aviso ofrece el escalón que sigue; empieza solo con tu clic)
			local sigue = M.Escalon and M.Escalon.Sigue(pl)
			M.Aviso(format(L["¡Terminaste %s!"], pl.nombre), sigue and format(L["Lo que sigue, si quieres: %s. %s"], sigue.nombre, sigue.texto) or L["Cumpliste todas sus metas. Elige otro plan o arma uno nuevo."],
				{ lobo = "aullando", accion = sigue and { texto = L["Empezarlo"], alClic = function() Pl.SeguirPlantilla(sigue.clave) end }
					or { texto = L["Mis planes"], alClic = function() N.Abrir("planes") end } })
			if pl.mision then M.Previas.AlTerminar(pl) end
		elseif antes then
			local titulo, texto, op
			if pl.mision then titulo, texto, op = M.Previas.AlPlan(pl, m) end -- (1.7.1: solo queda la que querías)
			if titulo then
				M.Aviso(titulo, texto, op)
			else
				local n, total = Pl.Avance(pl)
				M.Aviso(format(L["Meta cumplida (%d de %d)"], n, total), format(L["Sigue: %s"], Pl.Titulo(m)), { icono = Pl.ICONO[m.tipo] or "ic-exito" })
			end
		end
		alLlegarTurno(m)
		N.Emitir("ALFA_PLAN")
	end
	local texto = m and select(4, Pl.Estado(m)) or ""
	local firma = tostring(pl.id) .. "|" .. tostring(ultima) .. "|" .. tostring((Pl.Avance(pl))) .. "|" .. Pl.FirmaTexto(texto)
	if desdeReloj and firma == firmaAvance then
		if texto ~= textoAvance then
			textoAvance = texto
			M.Avisar("PLAN_DISTANCIA", m, texto)
		end
		return
	end
	firmaAvance, textoAvance = firma, texto
	M.Avisar("PLAN_AVANCE")
end

local pendiente = false
local function revisarPronto()
	if pendiente or not Pl.Activo() then return end
	pendiente = true
	N.Despues(0.3, function()
		pendiente = false
		Pl.Revisar()
	end)
end

for _, ev in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_MONEY", "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "PLAYER_LEVEL_UP",
	"QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_LOG_UPDATE", "ZONE_CHANGED_NEW_AREA" }) do
	-- 1.3.7: al subir de nivel, tras la animación del juego (N.TrasNivel).
	N.Evento(ev, ev == "PLAYER_LEVEL_UP" and AlfaNucleo.TrasNivel and AlfaNucleo.TrasNivel("rutas.planes", revisarPronto) or revisarPronto)
end
N.AlConectar(function() N.Despues(2, function() if Pl.Activo() then ultima = nil Pl.Revisar() end end) end)

-- (callado, 1.7.1: sin su aviso; quien lo llama da el suyo)
function Pl.Seguir(id, callado)
	local pl = Pl.De(id)
	if not pl then return false end
	soltarFlecha()
	if pl.mision and M.Rechazos then M.Rechazos.Volver("mision", pl.mision) end -- (1.9.1: la quieres otra vez)
	personaje().planActivo = pl.id
	if M.AnotarSiguen then M.AnotarSiguen() end -- (1.7.9: lo que sigue cada personaje, en la cuenta)
	ultima = nil
	cambio(pl)
	Pl.Revisar()
	local m = Pl.Actual(pl, true)
	M.Empezar()
	if m then
		if not callado then M.Confirma(format(L["Plan en marcha: %s"], pl.nombre), format(L["Primero: %s"], Pl.Titulo(m)), { lobo = "aullando" }) end
		alLlegarTurno(m)
	end
	return true
end

function Pl.Dejar()
	soltarFlecha()
	personaje().planActivo = nil
	ultima = nil
	relojLugar(nil)
	cambio(nil)
	M.Avisar("PLAN_AVANCE")
end

---------------------------------------------------------------------------
-- Lo que muestran el rastreador y Hoy: la meta de ahora
---------------------------------------------------------------------------

-- ¿El plan es el de aprender a montar? (1.9.4)
function Pl.DeMontura(pl)
	for _, m in ipairs(pl and pl.metas or {}) do if m.tipo == "prof" and m.linea == RIDING then return true end end
	return false
end

-- -> { plan, meta, indice, hechas, total, titulo, texto, extra, actual, tope, frac, icono, ir = { texto, fn }, hecha = fn, fin } | nil
function Pl.Tarjeta()
	local pl = Pl.Activo()
	if not pl then return nil end
	local n, total = Pl.Avance(pl)
	local m, i = Pl.Actual(pl, true)
	local d = { plan = pl, hechas = n, total = total, nombre = pl.nombre }
	if not m then
		d.fin = true
		d.titulo = total > 0 and L["¡Plan terminado!"] or L["Tu plan no tiene metas"]
		d.texto = total > 0 and L["Cumpliste todas sus metas."] or L["Agrégale una en Planes."]
		d.icono = "ic-exito"
		return d
	end
	if M.Conseguir then M.Conseguir.PensarMeta(m) end -- (1.5.9: dónde toca, en un momento libre)
	local _, actual, tope, txt, extra = Pl.Estado(m)
	d.meta, d.indice, d.actual, d.tope, d.extra = m, i, actual, tope, extra
	d.titulo, d.texto, d.icono = Pl.Titulo(m), txt, Pl.ICONO[m.tipo] or "ic-huella"
	if (m.tipo == "objeto" or m.tipo == "oro" or m.tipo == "prof" or m.tipo == "nivel" or m.tipo == "rep") and tope and tope > 1 then d.frac = actual / tope end
	-- Una misión: lo que Llévame agrega antes, o por qué no se puede (Disp.Resumen).
	if m.tipo == "mision" and m.quest and M.Disp then d.antes, d.noDisponible = M.Disp.Resumen(m.quest) end
	local ir = Pl.TextoIr(m)
	if ir then d.ir = { ir, function() Pl.Ir(m) end } end
	-- 1.9.4 (5): del 39 en adelante, el de la montura se hace en un solo viaje
	local o = M.Dia40 and Pl.DeMontura(pl) and M.Dia40.Ofrece()
	if o then
		d.texto = (d.texto and d.texto ~= "" and d.texto .. "\n" or "") .. M.Dia40.Texto(o)
		d.ir = { L["Hacerlo en un viaje"], function() M.Dia40.Empezar() end }
	end
	d.hecha = function() Pl.MarcarHecha(pl, m, true) end
	return d
end

---------------------------------------------------------------------------
-- Plantillas: planes listos, armados con los datos del juego
---------------------------------------------------------------------------

-- El entrenador de equitación de cada raza y la facción que da el descuento
-- (los lugares de siempre; la facción da el descuento de AlfaComodidades.CostoMontar).
local EQUITACION = {
	Orc = { mapa = 1454, x = 69.4, y = 13.1, faccion = 76 },
	Troll = { mapa = 1411, x = 55.3, y = 75.5, faccion = 530 },
	Tauren = { mapa = 1412, x = 46.8, y = 62.0, faccion = 81 },
	Scourge = { mapa = 1420, x = 60.1, y = 52.6, faccion = 68 },
	Human = { mapa = 1429, x = 84.3, y = 64.9, faccion = 72 },
	NightElf = { mapa = 1438, x = 25.3, y = 50.2, faccion = 69 },
	Dwarf = { mapa = 1426, x = 63.7, y = 50.1, faccion = 47 },
	Gnome = { mapa = 1426, x = 49.2, y = 48.1, faccion = 54 },
}
local EQUITACION_SKYBORNE = { Alliance = { mapa = 2521, x = 53.5, y = 80.5, faccion = 2779 }, Horde = { mapa = 2521, x = 53.5, y = 80.5, faccion = 2778 } }

local function equitacion()
	local C = Cp()
	local info = C and llamar(C.Jugador) or {}
	local e = info.race == "Skyborne" and EQUITACION_SKYBORNE[info.faction or ""] or EQUITACION[info.race or ""]
	-- 1.5.0: lo que cobra aprender a montar, de Comodidades (AlfaComodidades.CostoMontar,
	-- con el descuento de tu reputación); sin Comodidades, los 100 de oro de siempre.
	local costo = 1000000
	local Ac = rawget(_G, "AlfaComodidades")
	if type(Ac) == "table" and type(Ac.CostoMontar) == "function" then costo = M.num(llamar(Ac.CostoMontar, 1, e and e.faccion), costo) end
	-- 1.9.4 (5): lo que de verdad te cobra tu maestro de equitación, si Alfa ya lo leyó en él, y la montura
	costo = M.Dia40 and M.Dia40.CostoMontura() or costo
	return e, costo
end

Pl.Equitacion = equitacion

-- 1.8.3 (19): «Listo para el 40»: el oro de la montura y de tu instructor, cuánto tardas a TU ritmo y qué lo acelera.
-- No guarda nada propio: lee lo que ya existe (la montura: `equitacion`; lo del instructor: N.PorAprender, de lo que Alfa leyó en él;
-- tu ritmo y lo que mejor te funciona: N.SuHora; lo que vendes ya: AlfaBolsas.Venta).
--   Pl.Listo40() -> { montura, instructor (cobre), total, falta, ritmo (cobre por hora de tu día, todo junto) | nil,
--       banco (1.9.4: AlfaBolsas.OroDelBanco: { bajo, alto, foto, montones... }) | nil,
--       mejor = { actividad, oroHora } | nil, estimado (1.9.8: { actividad, oroHora, seg }: lo que más te deja contando lo
--       que recoges, N.SuHora.MejorOro; nil sin dos actividades medidas) | nil, venta (cobre que sacas YA vendiendo lo que no usas),
--       ventasHora (1.9.4: lo cobrado en la subasta, por hora jugada; ya va en `ritmo`; ritmoSolo, sin ello) | nil,
--       horasAhora (a tu ritmo) | nil, horasPlan (vendiendo lo que no usas y haciendo lo que más te deja) | nil } | nil (no aplica)
local function deActividad(a)
	if a == "juntar" then return L["juntar minerales o hierbas"] elseif a == "pescar" then return L["pescar"] end
	if a == "mazmorra" then return L["ir a mazmorras"] elseif a == "caza" then return L["cazar"] elseif a == "oficio" then return L["trabajar tus oficios"] end
	return L["hacer misiones"]
end
function Pl.Listo40()
	if rango(RIDING) > 0 then return nil end
	local _, costoMontura = equitacion()
	local clase = UnitClass and select(2, UnitClass("player"))
	if clase == "PALADIN" or clase == "WARLOCK" then costoMontura = 0 end
	local r = { montura = costoMontura }
	local costoInstr, conocido
	if N.PorAprender then _, costoInstr, conocido = N.PorAprender(40) end
	r.instructor = conocido and costoInstr or 0
	r.instructorConocido = conocido and true or false
	r.total = r.montura + r.instructor
	r.falta = max(0, r.total - dinero())
	local Sh = N.SuHora
	if type(Sh) == "table" and Sh.Ritmo then
		local seg, cobre = 0, 0
		for _, a in ipairs(Sh.ACTIVIDADES or {}) do
			local x = Sh.Ritmo(a)
			if x then seg, cobre = seg + x.seg, cobre + x.cobre end
		end
		if seg >= (Sh.MIN_MEDIDA or 600) and cobre > 0 then r.ritmo = cobre / seg * 3600 end
		local act, x = Sh.Mejor("oro", true)
		if act and x and x.oroHora > 0 then r.mejor = { actividad = act, oroHora = x.oroHora } end
		-- 1.9.8 (5): lo que más te deja de verdad, con lo que recoges
		local que, o = nil, nil
		if Sh.MejorOro then que, o = Sh.MejorOro() end
		if que then r.estimado = { actividad = que, oroHora = o.porHora, seg = o.seg } end
		-- 1.9.4 (3): y lo que cobraste de tus ventas en esos mismos días, por hora jugada (Su hora no lo cuenta: no es de
		-- ninguna actividad). «mejor» sigue siendo lo de la actividad sola.
		local Co = rawget(_G, "AlfaComercio")
		local s = type(Co) == "table" and llamar(Co.Semana, Sh.DIAS or 14)
		local vendido = type(s) == "table" and tonumber(s.vendido) or 0
		if vendido > 0 and seg >= (Sh.MIN_MEDIDA or 600) then r.ventasHora = vendido / seg * 3600 end
	end
	r.ritmoSolo = r.ritmo
	if r.ventasHora then r.ritmo = (r.ritmo or 0) + r.ventasHora end
	-- lo que sacas ya, vendiendo lo que nadie usa
	r.venta = 0
	local B = rawget(_G, "AlfaBolsas")
	if type(B) == "table" and type(B.Venta) == "function" then
		local n, valor = llamar(B.Venta)
		if type(n) == "number" and n > 0 and type(valor) == "number" and valor > 0 then r.venta = valor end
	end
	-- 1.9.4 (4): y lo que tienes guardado en el banco y no te hace falta (se cuenta la parte baja del rango)
	if r.falta > 0 and type(B) == "table" and type(B.OroDelBanco) == "function" then
		local b = llamar(B.OroDelBanco)
		if type(b) == "table" and (tonumber(b.bajo) or 0) > 0 then r.banco = b end
	end
	if r.falta > 0 and r.ritmo and r.ritmo > 0 then
		r.horasAhora = r.falta / r.ritmo
		local ritmoPlan = r.ritmo
		-- (el estimado ya trae lo que luego vendes: no se le suman tus ventas)
		if r.estimado then ritmoPlan = max(ritmoPlan, r.estimado.oroHora)
		elseif r.mejor and r.mejor.oroHora + (r.ventasHora or 0) > ritmoPlan then ritmoPlan = r.mejor.oroHora + (r.ventasHora or 0) end
		r.horasPlan = max(0, r.falta - r.venta - (r.banco and r.banco.bajo or 0)) / ritmoPlan
	end
	return r
end

-- Las dos frases del plan: lo que falta y cuánto tardas, y qué lo acelera. -> texto
function Pl.TextoListo40(r, faltanN)
	local p = {}
	local niveles = faltanN and faltanN > 0 and M.Plural(faltanN, L["%d nivel"], L["%d niveles"]) or nil
	local oro = r.falta > 0 and N.DineroTexto(r.falta, true) or nil
	if niveles and oro then p[1] = format(faltanN == 1 and L["Te falta %s y %s (la montura y tu instructor)."] or L["Te faltan %s y %s (la montura y tu instructor)."], niveles, oro)
	elseif niveles then p[1] = format(faltanN == 1 and L["El oro ya lo tienes: te falta %s."] or L["El oro ya lo tienes: te faltan %s."], niveles)
	elseif oro then p[1] = format(L["Ya tienes el nivel: te faltan %s (la montura y tu instructor)."], oro)
	else p[1] = L["¡Ya puedes! Alfa te lleva a aprender a montar."] end
	if r.horasAhora and r.falta > 0 then
		local s = format(L["El oro, en ≈ %s a tu ritmo."], N.Duracion(r.horasAhora * 3600, true))
		if r.horasPlan and r.horasPlan < r.horasAhora * 0.9 then
			s = s .. " " .. format(L["Con eso, en ≈ %s."], N.Duracion(r.horasPlan * 3600, true))
		end
		p[#p + 1] = s
	end
	local a = {}
	if r.venta > 0 then a[#a + 1] = format(L["vender lo que no usas (%s)"], N.DineroTexto(r.venta, true)) end
	local solo = r.ritmoSolo or r.ritmo
	local est = r.falta > 0 and r.estimado
	if not r.estimado and r.mejor and solo and r.mejor.oroHora > solo * 1.2 then
		a[#a + 1] = format(L["%s (%s por hora)"], deActividad(r.mejor.actividad), N.DineroTexto(r.mejor.oroHora, true))
	end
	if #a > 0 then p[#p + 1] = format(L["Lo que más lo acelera: %s."], table.concat(a, " y ")) end
	if est and est.oroHora >= 100 then
		p[#p + 1] = format(L["Lo que más te deja: %s, unos %s por hora con lo que recoges (estimado)."], deActividad(est.actividad), N.DineroTexto(floor(est.oroHora / 100 + 0.5) * 100, true))
	end
	if r.banco then p[#p + 1] = llamar(rawget(_G, "AlfaBolsas").LineaOroDelBanco, r.banco) end
	local o = M.Dia40 and M.Dia40.Ofrece()
	if o then p[#p + 1] = M.Dia40.Texto(o) end
	return table.concat(p, " ")
end

local CANA = 6256 -- Caña de pescar
local PESCA, COCINA = 356, 185
-- La misión que enseña el rango de Artesano (de 225 en adelante; de los datos de Alfa, OficiosGuia.MisionRango).
local ARTESANO = { [COCINA] = 6610, [PESCA] = 6607, [129] = { Alliance = 6624, Horde = 6622 } }

-- Lo que lleva subir un oficio hasta `hasta`, desde donde vas. -> metas
function Pl.MetasOficio(linea, hasta)
	local Of = M.OficiosGuia
	local r, tope
	if Of then r, tope = Of.Habilidad(linea) end
	local out = {}
	if not r then
		out[1] = { tipo = "prof", linea = linea, nivel = 1 }
		if linea == PESCA then out[2] = { tipo = "objeto", item = CANA, cantidad = 1, nombre = L["Caña de pescar"] } end
	end
	-- (de 225 en adelante el rango lo da una misión, desde el nivel 35)
	local q = hasta > 225 and r and tope <= 225 and ARTESANO[linea] or nil
	if type(q) == "table" then q = q[N.Leer(UnitFactionGroup and UnitFactionGroup("player")) or ""] end
	if q and r >= 200 and nivel() >= 35 then out[#out + 1] = { tipo = "mision", quest = q, verbo = "turnin" } end
	if hasta > 1 then out[#out + 1] = { tipo = "prof", linea = linea, nivel = hasta } end
	return out
end

-- 1.5.9: de donde vas a donde te deja subir tu rango (o, si ya llegaste, hasta el siguiente). -> tienes, hasta | nil
local function siguiente(linea)
	local Of = M.OficiosGuia
	if not Of then return nil end
	local r, tope = Of.Habilidad(linea)
	if not r then return 0, 75 end
	if r < tope then return r, tope end
	if tope >= 300 then return nil end
	return r, tope + 75
end

Pl.Siguiente = siguiente

local function tramo(linea, r, hasta) return format(L["%s de %d a %d"], nombreOficio(linea), r, hasta) end

local PLANTILLAS = {
	{ clave = "mazmorra", icono = "ic-mazmorra", nombre = L["Preparar la mazmorra"],
		texto = L["Reparar, comida y bebida, tu grupo y su entrada."],
		metas = function()
			local AM = AlfaMazmorras
			local reco = AM and AM.Recomendada and select(2, N.LlamarCediendo(AM.Recomendada))
			local e = reco and reco.key and M.BD.EntradaMazmorra(reco.key)
			if not (e and e.map and e.x and e.y) then return nil end
			local nombre = reco.nombre or "?"
			local out = {}
			if reco.min and reco.min > nivel() then out[#out + 1] = { tipo = "nivel", nivel = reco.min } end
			out[#out + 1] = { tipo = "lugar", modo = "servicio", servicio = "repair", nombre = L["Reparar tu equipo"] }
			out[#out + 1] = { tipo = "lugar", modo = "servicio", servicio = "food", nombre = L["Comprar comida y bebida"] }
			out[#out + 1] = { tipo = "nota", texto = L["Arma tu grupo de 5 (buscador de grupos o tu manada)."] }
			out[#out + 1] = { tipo = "lugar", modo = "punto", mapa = e.map, x = e.x, y = e.y, f = e.f, nombre = format(L["La entrada de %s"], nombre), mazmorra = reco.key }
			-- Cuál, de qué nivel, a cuánto te queda y si llevas misiones para ahí.
			local p = { reco.min and reco.max and format(L["%s, nivel %d a %d"], nombre, reco.min, reco.max) or nombre }
			local Mn = M.Maneras
			local seg = Mn and Mn.Viaje(e)
			if seg then p[1] = format(L["%s, %s"], p[1], Mn.Tiempo(seg)) end
			p[1] = p[1] .. "."
			local n = M.num(reco.esperan, 0)
			if n > 0 then p[2] = M.Plural(n, L["Llevas %d misión para ahí."], L["Llevas %d misiones para ahí."]) end
			return out, p[2] and (p[1] .. " " .. p[2]) or (p[1] .. " " .. L["Reparar, comida y bebida, tu grupo y su entrada."])
		end },
	{ clave = "montura", icono = "ic-lobo", nombre = L["Listo para el 40"],
		texto = L["Nivel 40, el oro de la montura y de tu instructor, y aprender a montar."],
		metas = function()
			if rango(RIDING) > 0 then return nil end
			local e, costo = equitacion()
			-- (paladines y brujos: la suya es de clase y no cuesta oro)
			local clase = UnitClass and select(2, UnitClass("player"))
			if clase == "PALADIN" or clase == "WARLOCK" then costo = 0 e = nil end
			local out = {}
			-- 1.8.3 (19): el oro es el de la montura y el de lo que tu instructor te enseña hasta el 40
			local r = Pl.Listo40()
			if r then costo = r.total end
			local faltanN, faltaOro = max(0, 40 - nivel()), max(0, costo - dinero())
			if faltaOro > 0 then out[#out + 1] = { tipo = "oro", cobre = costo } end
			if faltanN > 0 then out[#out + 1] = { tipo = "nivel", nivel = 40 } end
			if costo == 0 then out[#out + 1] = { tipo = "lugar", modo = "servicio", servicio = "class", nombre = L["Tu entrenador de clase"] } end
			if e then out[#out + 1] = { tipo = "lugar", modo = "punto", mapa = e.mapa, x = e.x, y = e.y, nombre = L["Tu entrenador de equitación"] } end
			out[#out + 1] = { tipo = "prof", linea = RIDING, nivel = 1 }
			-- Lo que te falta, y en cuánto a tu ritmo (1.8.3, 19: con tu ritmo de «Su hora» y lo que lo acelera).
			if r then
				if N.Uso and N.Uso.Fuera then N.Intentar("uso.listo40", N.Uso.Fuera, "inicio", "camino al 40") end
				return out, Pl.TextoListo40(r, faltanN)
			end
			local niveles = faltanN > 0 and M.Plural(faltanN, L["%d nivel"], L["%d niveles"])
			local oro = faltaOro > 0 and N.DineroTexto(faltaOro, true)
			local t = (niveles and oro and format(faltanN == 1 and L["Te falta %s y %s."] or L["Te faltan %s y %s."], niveles, oro))
				or (niveles and format(faltanN == 1 and L["El oro ya lo tienes: te falta %s."] or L["El oro ya lo tienes: te faltan %s."], niveles))
				or (oro and format(L["Ya tienes el nivel: te faltan %s."], oro)) or L["¡Ya puedes! Alfa te lleva a aprender a montar."]
			local seg = faltaOro > 0 and Pl.TiempoOro(faltaOro)
			if seg then t = t .. " " .. format(L["El oro, en ≈ %s a tu ritmo."], N.Duracion(seg, true)) end
			return out, t
		end },
	{ clave = "oficios", icono = "ic-oficios", nombre = L["Subir mis profesiones"],
		texto = L["Cada una hasta donde te deja tu rango, con su guía."],
		metas = function()
			local Of = M.OficiosGuia
			if not Of then return nil end
			local out, txt = {}, {}
			for _, o in ipairs(Of.Mios()) do
				local linea = o.linea
				if linea ~= PESCA and linea ~= COCINA then
					local r, hasta = siguiente(linea)
					if r then
						for _, m in ipairs(Pl.MetasOficio(linea, hasta)) do out[#out + 1] = m end
						txt[#txt + 1] = tramo(linea, r, hasta)
					end
				end
			end
			if #out == 0 then return nil end
			return out, format(L["%s, cada una con su guía."], table.concat(txt, ", "))
		end },
	{ clave = "equipo", icono = "ic-personaje", nombre = L["Mejorar mi equipo"],
		texto = L["Tus piezas más flojas y tu mejor arma a tu alcance, y de dónde sale cada una."],
		metas = function() if M.MejorarEquipo then return M.MejorarEquipo.Metas() end end },
	{ clave = "cocinaPesca", icono = "ic-pesca", nombre = L["Subir cocina y pesca juntas"],
		texto = L["Cocinas lo que pescas: suben las dos a la vez."],
		metas = function()
			local out, txt = {}, {}
			for _, linea in ipairs({ PESCA, COCINA }) do
				local r, hasta = siguiente(linea)
				if r then
					for _, m in ipairs(Pl.MetasOficio(linea, hasta)) do out[#out + 1] = m end
					txt[#txt + 1] = tramo(linea, r, hasta)
				end
			end
			if #out == 0 then return nil end
			return out, format(L["%s. Cocinas lo que pescas."], table.concat(txt, ", "))
		end },
	-- 1.9.9 (10): del 40 al 60 (Escalon.lua). Con uno sin terminar no se ofrece otro solo porque cambió un precio.
	{ clave = "escalon", icono = "ic-nivel", nombre = L["Tu siguiente escalón"], unaSola = true,
		metas = function() if M.Escalon then return M.Escalon.Metas() end end },
	{ clave = "epica", icono = "ic-lobo", nombre = L["Tu montura épica"], unaSola = true,
		texto = L["Nivel 60, el oro y aprender a montar más rápido."],
		metas = function() if M.Escalon then return M.Escalon.Epica() end end },
}

-- Las plantillas que sirven a este personaje: { clave, nombre, texto, icono, metas = { ... } }.
function Pl.Plantillas()
	local out = {}
	for _, p in ipairs(PLANTILLAS) do
		N.Respiro() -- (1.9.1: la de mazmorras carga un paquete: cada una puede ir en otro cuadro)
		-- (1.5.9: cada una dice lo tuyo: cuánto te falta, dónde y en cuánto)
		-- (1.9.1: mientras la página se arma, la de mazmorras puede soltar el cuadro a medias; un pcall no la deja)
		local ok, metas, texto = N.LlamarCediendo(p.metas)
		if not ok then N.Intentar("rutas.plantilla." .. p.clave, error, metas, 0) end
		if ok and type(metas) == "table" and #metas > 0 then
			out[#out + 1] = { clave = p.clave, nombre = p.nombre, texto = texto or p.texto, icono = p.icono, metas = metas, unaSola = p.unaSola }
		end
	end
	return out
end

-- ¿Ya la tienes como plan, igual y sin terminar? (entonces no se ofrece otra vez)
function Pl.YaLaTienes(p)
	-- 1.9.9 (10): la de una sola vez, por su nivel y por si ya se saben los precios (el oro)
	local function clave(lista)
		local nivelMeta, oro = 0, false
		for _, m in ipairs(lista) do
			if m.tipo == "nivel" then nivelMeta = m.nivel elseif m.tipo == "oro" then oro = true end
		end
		return nivelMeta, oro
	end
	for _, pl in ipairs(Pl.Lista()) do
		if p.unaSola and pl.plantilla == p.clave and Pl.Actual(pl, true) then
			local n1, o1 = clave(p.metas)
			local n2, o2 = clave(pl.metas)
			if n1 == n2 and (o2 or not o1) then return true end
		elseif pl.plantilla == p.clave and #pl.metas == #p.metas and Pl.Actual(pl, true) then
			local igual = true
			for i, x in ipairs(p.metas) do
				local m = Pl.NuevaMeta(x)
				if not m or Pl.Titulo(m) ~= Pl.Titulo(pl.metas[i]) then igual = false break end
			end
			if igual then return true end
		end
	end
	return false
end

-- 1.8.2 (8): ¿Alfa te ofrece esta plantilla? No si es de una clase a la que dijiste que no (Rechazos.lua). Las ideas
-- de Planes, la biblioteca y el asistente preguntan aquí; Pl.Plantillas sigue dando todas (para armar una a mano).
function Pl.Ofrece(p)
	local Rz = M.Rechazos
	if type(p) ~= "table" or not (Rz and Rz.Ofrece) then return true end
	return Rz.Ofrece({ familia = Rz.DePlantilla(p.clave), clave = p.clave })
end
function Pl.Ofrecidas()
	local out = {}
	for _, p in ipairs(Pl.Plantillas()) do if Pl.Ofrece(p) then out[#out + 1] = p end end
	return out
end

-- Una plantilla como plan nuevo (para seguirla o editarla). -> plan, renovado
-- 1.7.9 (38): un plan por plantilla. Si ya tienes uno de esa plantilla sin terminar, se pone al día con ella: el mismo
-- plan (si lo seguías, lo sigues) con las metas de ahora, que se revisan de nuevo (lo que ya tienes, como el oro o el
-- nivel, sale cumplido solo). Los otros repetidos sin terminar se van. Con «Deshacer» en el aviso
-- (Pl.DeshacerPlantilla).
-- Revisión (seguimiento de la 38): solo se renueva o se va un plan que sigue como salió de la plantilla (sin metas
-- tuyas, sin otro nombre, sin ser una copia) y que ningún otro personaje sigue (M.OtroSigue: los planes son de toda
-- la cuenta). Las metas iguales a las de la plantilla se quedan con su uid: lo hecho se queda, también para tus otros
-- personajes. op.copia («Copiar y editar») = siempre uno nuevo, aparte, que nunca se renueva solo.
local deshacerPlantilla -- { pl, antes = copia, hechas = copia, borrados = { { pl, at, hechas } } }
local function sinTerminar(pl) return Pl.Actual(pl, true) ~= nil end
-- Una meta sin su uid ni su nombre (lo que la hace igual a otra), con las claves en orden.
local function firmaValor(v)
	if type(v) ~= "table" then return tostring(v) end
	local ks = {}
	for k in pairs(v) do if k ~= "uid" and k ~= "nombre" then ks[#ks + 1] = tostring(k) end end
	table.sort(ks)
	local out = {}
	for i, k in ipairs(ks) do
		local x = v[k]
		if x == nil then x = v[tonumber(k)] end
		out[i] = k .. "=" .. firmaValor(x)
	end
	return "{" .. table.concat(out, ",") .. "}"
end
local function firmaMetas(lista)
	local out = {}
	for i, m in ipairs(lista or {}) do out[i] = firmaValor(m) end
	return table.concat(out, ";")
end
Pl.FirmaMeta, Pl.FirmaMetas = firmaValor, firmaMetas
function Pl.DesdePlantilla(clave, op)
	local p
	for _, x in ipairs(Pl.Plantillas()) do if x.clave == clave then p = x end end
	if not p then return nil end
	op = type(op) == "table" and op or {}
	if op.copia then
		local pl = Pl.Nuevo(p.nombre, p.metas, p.clave)
		pl.copia = true
		return pl, false
	end
	local metas = {}
	for _, x in ipairs(p.metas) do
		local m = Pl.NuevaMeta(x)
		if m then metas[#metas + 1] = m end
	end
	local firmaNueva = firmaMetas(metas)
	if M.AnotarSiguen then M.AnotarSiguen() end
	local activo = personaje().planActivo
	local function sinEditar(pl)
		if pl.copia or pl.nombre ~= p.nombre then return false end
		local f = firmaMetas(pl.metas)
		if pl.firmaPlantilla then return f == pl.firmaPlantilla end
		return f == firmaNueva
	end
	local function libre(pl) return pl.id == activo or not (M.OtroSigue and M.OtroSigue("plan", pl.id, pl.creado)) end
	local viejos = {}
	for _, pl in ipairs(Pl.Lista()) do
		if pl.plantilla == p.clave and sinTerminar(pl) and sinEditar(pl) and libre(pl) then viejos[#viejos + 1] = pl end
	end
	if #viejos == 0 then
		local pl = Pl.Nuevo(p.nombre, p.metas, p.clave)
		pl.firmaPlantilla, pl.nombrePlantilla = firmaMetas(pl.metas), pl.nombre
		return pl, false
	end
	table.sort(viejos, function(a, b)
		if (a.id == activo) ~= (b.id == activo) then return a.id == activo end
		return (tonumber(a.creado) or 0) > (tonumber(b.creado) or 0)
	end)
	local pl = viejos[1]
	local d = { pl = pl, antes = M.Copia(pl), hechas = M.Copia(hechas(pl)), borrados = {} }
	-- (las metas iguales se quedan con su uid: lo hecho sigue hecho)
	local usados, lista = {}, {}
	for _, m in ipairs(metas) do
		local f, igual = firmaValor(m), nil
		for i, v in ipairs(pl.metas) do
			if not usados[i] and firmaValor(v) == f then igual = i break end
		end
		if igual then usados[igual] = true lista[#lista + 1] = pl.metas[igual] else lista[#lista + 1] = m end
	end
	pl.metas, pl.nombre = lista, p.nombre
	pl.firmaPlantilla, pl.nombrePlantilla = firmaMetas(pl.metas), pl.nombre
	local orden = cuenta().orden
	for k = 2, #viejos do
		local x = viejos[k]
		if x.id ~= activo then
			local at
			for i, id in ipairs(orden) do if id == x.id then at = i end end
			d.borrados[#d.borrados + 1] = { pl = M.Copia(x), at = at, hechas = M.Copia(personaje().planHechas[x.id]) }
			Pl.Borrar(x.id)
		end
	end
	deshacerPlantilla = d
	cambio(pl)
	revisarCallado()
	M.Aviso(L["Tu plan se renovó"], format(L["El nuevo tomó el lugar de «%s», que tenías sin terminar."], pl.nombre), {
		icono = p.icono or "ic-lista", lya = false, sirve = false, pedido = true,
		accion = { texto = L["Deshacer"], alClic = function() Pl.DeshacerPlantilla() end } })
	return pl, true
end
-- Vuelve el plan como estaba y los repetidos que se fueron. -> true
function Pl.DeshacerPlantilla()
	local d = deshacerPlantilla
	if not d then return false end
	deshacerPlantilla = nil
	local c = cuenta()
	local pl = d.pl
	if c.lista[pl.id] == pl then
		for k in pairs(pl) do pl[k] = nil end
		for k, v in pairs(d.antes) do pl[k] = v end
		personaje().planHechas[pl.id] = d.hechas or {}
	end
	for _, x in ipairs(d.borrados) do
		if not c.lista[x.pl.id] then
			c.lista[x.pl.id] = x.pl
			table.insert(c.orden, math.min(x.at or (#c.orden + 1), #c.orden + 1), x.pl.id)
			personaje().planHechas[x.pl.id] = x.hechas
		end
	end
	cambio(pl)
	revisarCallado()
	return true
end
function Pl.PuedeDeshacerPlantilla() return deshacerPlantilla ~= nil end

-- 1.7.9 (77): una plantilla sola, sin armar las demás. -> { clave, nombre, texto, icono, metas } | nil
-- (nil = no te sirve ahora: la montura, si ya sabes montar)
function Pl.Plantilla(clave)
	for _, p in ipairs(PLANTILLAS) do
		if p.clave == clave then
			local ok, metas, texto = N.Intentar("rutas.plantilla." .. p.clave, p.metas)
			if ok and type(metas) == "table" and #metas > 0 then
				return { clave = p.clave, nombre = p.nombre, texto = texto or p.texto, icono = p.icono, metas = metas }
			end
			return nil
		end
	end
	return nil
end
-- ¿Ya sigues un plan de esa plantilla, sin terminar?
function Pl.SiguesPlantilla(clave)
	local pl = Pl.Activo()
	return pl ~= nil and pl.plantilla == clave and sinTerminar(pl)
end
-- La sigue de un clic (Lya en el nivel 40: «Seguir el plan de la montura»). Si ya tienes ese plan igual y sin
-- terminar, sigue ese; si no, DesdePlantilla (uno nuevo, o el tuyo renovado con su aviso y su «Deshacer»).
-- -> plan | nil
function Pl.SeguirPlantilla(clave)
	local p = Pl.Plantilla(clave)
	if not p then return nil end
	local pl = nil
	for _, x in ipairs(Pl.Lista()) do
		if x.plantilla == clave and sinTerminar(x) then
			if not pl and #x.metas == #p.metas then
				local igual = true
				for i, mx in ipairs(p.metas) do
					local m = Pl.NuevaMeta(mx)
					if not m or Pl.Titulo(m) ~= Pl.Titulo(x.metas[i]) then igual = false break end
				end
				if igual then pl = x end
			end
		end
	end
	local renovado = false
	if not pl then
		pl, renovado = Pl.DesdePlantilla(clave) -- (renovado: ya dio su aviso, «Tu plan se renovó»)
	end
	if not pl then return nil end
	Pl.Seguir(pl.id, renovado)
	return pl
end

-- Un objeto (de la Enciclopedia u otro módulo) a tu plan activo, o a uno nuevo.
function Pl.AgregarObjeto(item, cantidad)
	item = tonumber(item)
	if not item then return false end
	local pl = Pl.Activo() or Pl.Nuevo(L["Mi plan"])
	local m = Pl.AgregarMeta(pl.id, { tipo = "objeto", item = item, cantidad = cantidad or 1 })
	if m then
		M.Aviso(L["Agregado a tu plan"], format(L["%s, en %s."], Pl.Titulo(m), pl.nombre), { icono = "ic-bolsas",
			accion = { texto = L["Ver mi plan"], alClic = function() if M.VistaPlanes then M.VistaPlanes.Abrir(pl.id) end end } })
	end
	return m ~= nil
end

-- 1.9.9 (6): perseguir una pieza de un jefe. Va en su propio plan, sin tocar el que sigues (o el que ya la tenía).
--   o = { item, nombre, jefe = { key, jid, npc, nombre, donde, pct } } -> plan, ¿es nuevo?
local function conPieza(pl, item)
	for _, m in ipairs(pl.metas) do if m.tipo == "objeto" and m.jefe and (item == nil or m.item == item) then return m end end
	return nil
end
local function conFuente(pl)
	for _, m in ipairs(pl.metas) do if m.tipo == "objeto" and m.fuente then return true end end
	return false
end
function Pl.Perseguido(item)
	for _, pl in ipairs(Pl.Lista()) do
		local m = conPieza(pl, item)
		if m and not Pl.EstaHecha(pl, m) then return pl, m end
	end
	return nil
end
function Pl.Perseguir(o)
	if type(o) ~= "table" then return nil end
	local m = Pl.NuevaMeta({ tipo = "objeto", item = o.item, nombre = o.nombre, cantidad = 1, jefe = o.jefe })
	if not (m and m.jefe) then return nil end
	local pl = Pl.Perseguido(m.item)
	if pl then return pl, false end
	pl = Pl.Nuevo(o.nombre and format(L["Conseguir %s"], o.nombre) or nil, { m }, nil, { item = m.item, cantidad = 1 })
	pl.deAlfa = true -- (cumplida, no se queda en espera)
	return pl, true
end
-- Las cumplidas quedan marcadas aunque su plan esté en espera (la que sigues la revisa Pl.Revisar, con su aviso).
function Pl.RevisarPiezas()
	local activo, cambios = Pl.Activo(), false
	for _, pl in ipairs(Pl.Lista()) do
		if (conPieza(pl) or conFuente(pl)) and not (activo and activo.id == pl.id) then
			local antes = Pl.Avance(pl)
			Pl.Actual(pl)
			if Pl.Avance(pl) ~= antes then cambios = true end
		end
	end
	if activo then Pl.Revisar() end
	if cambios then M.Avisar("PLANES") end
end

---------------------------------------------------------------------------
-- 1.5.7 (oficios, C5): metas de reputación. «Bastión Fauces de Madera hasta
-- Amistoso»: la meta se cumple con tu reputación (del juego) y el plan arma sus
-- pasos con los datos de Alfa (equipo de datos): las misiones que dan esa
-- reputación y que puedes tomar (las de más primero, las repetibles al final) y,
-- si con ellas no alcanza, ≈ N enemigos que la dan al morir, en el grupo más
-- cercano (la flecha va ahí). Sin datos, la meta sola, con «Cómo subirla».
--   Pl.UMBRAL[r]                      lo que vale empezar el rango r (4 Neutral = 0)
--   Pl.Reputacion(faccion) -> { nombre, rango, valor } | nil   (del juego)
--   Pl.NombreFaccion(id, nombre) ; Pl.NombreRango(r)
--   Pl.EstadoRep(m) -> hecha, actual, total, texto
--   Pl.PasosRep(faccion, rango) -> metas, info { falta, porMisiones, caza = { npc, valor, n, nombre, mapa, x, y } }
--   Pl.ArmarRep(faccion, rango[, sinPasos]) -> plan    (un plan nuevo: los pasos y la meta)
--   Pl.Facciones() -> { { id, nombre, rango }, ... }   las que ya conoces
---------------------------------------------------------------------------
Pl.UMBRAL = { [1] = -42000, [2] = -6000, [3] = -3000, [4] = 0, [5] = 3000, [6] = 9000, [7] = 21000, [8] = 42000 }
Pl.MISIONES_REP = 6 -- cuántas misiones (sin contar las repetibles) arma el plan, como mucho

function Pl.NombreRango(i)
	i = tonumber(i) or 4
	local s = rawget(_G, "FACTION_STANDING_LABEL" .. tostring(i))
	if type(s) == "string" and not N.Secreto(s) and s ~= "" then return s end
	local NOMBRES = { L["Odiado"], L["Hostil"], L["Adverso"], L["Neutral"], L["Amistoso"], L["Honorable"], L["Reverenciado"], L["Exaltado"] }
	return NOMBRES[i] or tostring(i)
end

function Pl.Reputacion(faccion)
	faccion = tonumber(faccion)
	if not faccion then return nil end
	local CR = rawget(_G, "C_Reputation")
	if type(CR) == "table" and type(CR.GetFactionDataByID) == "function" then
		local ok, d = pcall(CR.GetFactionDataByID, faccion)
		if ok and type(d) == "table" and d.name then
			local r, v = N.LeerNumero(d.reaction), N.LeerNumero(d.currentStanding)
			local nombre = N.Leer(d.name)
			if r and v then return { nombre = type(nombre) == "string" and nombre or nil, rango = r, valor = v } end
		end
	end
	local f = rawget(_G, "GetFactionInfoByID")
	if type(f) == "function" then
		local ok, nombre, _, rango, _, _, valor = pcall(f, faccion)
		rango, valor = ok and N.LeerNumero(rango), ok and N.LeerNumero(valor)
		if rango and valor then
			nombre = N.Leer(nombre)
			return { nombre = type(nombre) == "string" and nombre ~= "" and nombre or nil, rango = rango, valor = valor }
		end
	end
	return nil
end

function Pl.NombreFaccion(id, nombre)
	local r = Pl.Reputacion(id)
	if r and r.nombre then return r.nombre end
	local AD = rawget(_G, "AlfaDatos")
	local n = type(AD) == "table" and type(AD.Nombre) == "function" and select(2, pcall(AD.Nombre, "faccion", id)) or nil
	if type(n) == "string" and n ~= "" then return n end
	return nombre or format(L["Facción %d"], tonumber(id) or 0)
end

function Pl.EstadoRep(m)
	local r = Pl.Reputacion(m.faccion)
	if not r then return false, 0, 1, L["Aún no conoces esa facción: ve a su tierra y cuenta desde ahí."] end
	if r.rango >= m.rango then return true, 1, 1, format(L["Ya eres %s"], Pl.NombreRango(r.rango)) end
	local meta = Pl.UMBRAL[m.rango] or 3000
	local desde = tonumber(m.desde) or Pl.UMBRAL[r.rango] or 0
	if desde > r.valor then desde = Pl.UMBRAL[r.rango] or r.valor end
	local falta = max(0, meta - r.valor)
	return false, max(0, r.valor - desde), max(1, meta - desde),
		format(L["Eres %s: te faltan %s para %s"], Pl.NombreRango(r.rango), N.Numero(falta), Pl.NombreRango(m.rango))
end

local function datosRep()
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or (InCombatLockdown and InCombatLockdown()) then return nil end
	if not ((AD.Listo and AD.Listo()) or (AD.Cargar and AD.Cargar())) then return nil end
	return AD
end

-- Quién la da al morir, para tu rango y tu bando, el más cercano. -> caza | nil
local function cazaRep(AD, faccion, rangoAhora, falta)
	if type(AD.RepPorMuerte) ~= "function" then return nil end
	local ok, lista = pcall(AD.RepPorMuerte, faccion)
	if not (ok and type(lista) == "table") then return nil end
	local fac = Cp() and llamar(Cp().Faccion)
	local mio = fac == "Alliance" and "A" or (fac == "Horde" and "H") or nil
	local npcs, altos, por = {}, {}, {}
	for _, x in ipairs(lista) do
		-- (tope: el rango 0 Odiado ... 7 Exaltado hasta el que da; tu rango es 1 ... 8: da mientras rango - 1 < tope)
		local tope = tonumber(type(x) == "table" and x.tope) or 7
		if type(x) == "table" and tonumber(x.npc) and (tonumber(x.valor) or 0) > 0 and rangoAhora - 1 < tope
			and not (x.bando and mio and x.bando ~= mio) then
			-- 1.5.9: primero los de tu nivel (antes mandaba a un nivel 22 con enemigos de 40 y tantos)
			local l = AD.Alto and llamar(AD.Alto, x.npc) and altos or npcs
			if #l < 12 then l[#l + 1] = x.npc end
			por[x.npc] = x
		end
	end
	local muyAltos = #npcs == 0
	if muyAltos then npcs = altos end
	if #npcs == 0 then return nil end
	local c
	if type(AD.MasCercano) == "function" then c = select(2, pcall(AD.MasCercano, npcs, { viaje = false })) end
	local npc = type(c) == "table" and c.ref or npcs[1]
	local x = por[npc]
	local caza = { npc = npc, valor = x.valor, n = math.ceil(falta / x.valor), alto = muyAltos or nil }
	if type(c) == "table" and c.map then
		caza.mapa, caza.x, caza.y = c.map, c.x, c.y
	elseif type(AD.Lugares) == "function" then
		local okL, l = pcall(AD.Lugares, npc)
		local s = okL and type(l) == "table" and l[1]
		if s then caza.mapa, caza.x, caza.y = s.map, s.x, s.y end
	end
	local nombre = type(AD.Nombre) == "function" and select(2, pcall(AD.Nombre, "pnj", npc)) or nil
	caza.nombre = type(nombre) == "string" and nombre ~= "" and nombre or nil
	if caza.nombre == nil and type(AD.PedirNombre) == "function" then pcall(AD.PedirNombre, "pnj", npc) end
	return caza
end

-- 1.5.7 (integración): lo que da cada misión a cada facción, armado UNA vez por sesión (antes cada
-- plan leía todas las misiones: 115 ms de una vez en el clic de «Armar un plan»). En listas planas
-- de 4 en 4 (misión, valor, nivel, repetible 1/0): ~4 veces menos memoria que una tabla por misión.
--   Pl.IndiceRepListo() -> bool
--   Pl.ConIndiceRep(fn(listo))   fn ya si está; si no, lo arma en una tarea de Rutas (Tareas.lua: unos
--                                ms por cuadro, nada en combate; los datos se cargan en su propio cuadro)
--                                y llama fn en el cuadro que sigue al terminar
local indiceRep
local esperandoRep = {}
local function armarIndiceRep(AD, ceder)
	local t, vistas = {}, {}
	AD.Cada("misiones", function(q)
		if vistas[q] then return end
		vistas[q] = true
		local m = AD.Mision(q)
		local rep = m and m.rep
		if rep then
			local nv, repe = tonumber(m.nivel) or 0, m.repetible and 1 or 0
			for _, x in ipairs(rep) do
				local f, valor = x.faccion, tonumber(x.valor) or 0
				if f and valor > 0 then
					local l = t[f]
					if not l then l = {} t[f] = l end
					-- (una vez por misión aunque la nombre en varias filas: la de más)
					local u = #l - 3
					if u >= 1 and l[u] == q then
						if valor > l[u + 1] then l[u + 1] = valor end
					else
						l[u + 4], l[u + 5], l[u + 6], l[u + 7] = q, valor, nv, repe
					end
				end
			end
		end
		if ceder then ceder() end
	end)
	return t
end
function Pl.IndiceRepListo() return indiceRep ~= nil end
function Pl.ConIndiceRep(fn)
	if indiceRep then fn(true) return true end
	esperandoRep[#esperandoRep + 1] = fn
	local T = M.Tareas
	if T.Corriendo("planes:rep") then return false end
	T.Lanzar("planes:rep", function(ceder)
		local AD = rawget(_G, "AlfaDatos")
		if type(AD) ~= "table" or type(AD.Cada) ~= "function" or type(AD.Mision) ~= "function" then return nil end
		if not (AD.Listo and AD.Listo()) then
			if not (AD.Cargar and AD.Cargar()) then return nil end
			coroutine.yield() -- (cargar los datos es un cuadro; leerlos, otros)
		end
		return armarIndiceRep(AD, ceder)
	end, function(idx)
		if type(idx) == "table" then indiceRep = idx end
		local lista = esperandoRep
		esperandoRep = {}
		-- (lo que esperaba, en el cuadro que sigue: no encima del último pedazo de la tarea)
		N.Despues(0, function()
			for _, f in ipairs(lista) do
				local ok, err = pcall(f, indiceRep ~= nil)
				if not ok then N.Error(err) end
			end
		end)
	end)
	return false
end
function Pl.OlvidarIndiceRep() indiceRep = nil end -- (para el banco)

function Pl.PasosRep(faccion, rango)
	faccion, rango = tonumber(faccion), tonumber(rango) or 5
	local r = Pl.Reputacion(faccion)
	local actual, rangoAhora = r and r.valor or 0, r and r.rango or 4
	local falta = max(0, (Pl.UMBRAL[rango] or 3000) - actual)
	local metas, info = {}, { falta = falta, porMisiones = 0, misiones = 0 }
	if falta <= 0 then return metas, info end
	local AD = datosRep()
	if not AD then info.sinDatos = true return metas, info end
	-- Las misiones que la dan y puedes tomar (la cadena la arma «Llévame»).
	local unaVez, repetibles = {}, {}
	local C = Cp()
	if type(AD.Cada) == "function" and type(AD.Mision) == "function" then
		-- (sin el índice, se arma aquí de una vez: quien llama con un clic usa Pl.ConIndiceRep antes)
		if not indiceRep then
			local ok, idx = pcall(armarIndiceRep, AD)
			if ok and type(idx) == "table" then indiceRep = idx end
		end
		local nv, lista = nivel(), indiceRep and indiceRep[faccion] or {}
		for i = 1, #lista, 4 do
			local q, valor, nivelQ, repe = lista[i], lista[i + 1], lista[i + 2], lista[i + 3] == 1
			-- (de tu nivel: nada de misiones de 15 niveles más arriba)
			if nivelQ <= nv + 5 then
				local ok, por = true, nil
				if type(AD.Elegible) == "function" then ok, por = AD.Elegible(q) end
				local enRegistro = C and llamar(C.EnMision, q)
				if repe and (ok or por == "hecha") then
					repetibles[#repetibles + 1] = { q = q, valor = valor, nivel = nivelQ }
				elseif ok or enRegistro then
					unaVez[#unaVez + 1] = { q = q, valor = valor, nivel = nivelQ }
				end
			end
		end
	end
	local orden = function(a, b)
		if a.valor ~= b.valor then return a.valor > b.valor end
		if a.nivel ~= b.nivel then return a.nivel < b.nivel end
		return a.q < b.q
	end
	table.sort(unaVez, orden)
	table.sort(repetibles, orden)
	local suma = 0
	for i = 1, min(#unaVez, Pl.MISIONES_REP) do
		if suma >= falta then break end
		metas[#metas + 1] = { tipo = "mision", quest = unaVez[i].q, verbo = "turnin" }
		suma = suma + unaVez[i].valor
		info.misiones = info.misiones + 1
	end
	if suma < falta and repetibles[1] then
		local x = repetibles[1]
		metas[#metas + 1] = { tipo = "mision", quest = x.q, verbo = "turnin" }
		info.repetible = { quest = x.q, valor = x.valor, n = math.ceil((falta - suma) / x.valor) }
		suma = suma + x.valor
	end
	info.porMisiones = suma
	-- Lo que falta, cazando.
	if suma < falta then
		local caza = cazaRep(AD, faccion, rangoAhora, falta - suma)
		if caza then
			info.caza = caza
			if caza.mapa and caza.x and caza.y then
				metas[#metas + 1] = { tipo = "lugar", modo = "punto", mapa = caza.mapa, x = caza.x, y = caza.y,
					nombre = caza.nombre and format(L["Caza ≈ %d %s"], caza.n, caza.nombre) or format(L["Caza ≈ %d enemigos que la dan"], caza.n) }
			end
		end
	end
	return metas, info
end

function Pl.ArmarRep(faccion, rango, sinPasos)
	faccion, rango = tonumber(faccion), tonumber(rango) or 5
	if not faccion then return nil end
	local r = Pl.Reputacion(faccion)
	local nombre = Pl.NombreFaccion(faccion)
	local metas = {}
	local info
	if not sinPasos then metas, info = Pl.PasosRep(faccion, rango) end
	metas[#metas + 1] = { tipo = "rep", faccion = faccion, rango = rango, nombre = nombre, desde = r and r.valor or nil }
	local pl = Pl.Nuevo(format(L["Reputación: %s"], nombre), metas)
	return pl, info
end

-- Las facciones que ya conoces (la lista de reputación del juego), por nombre.
function Pl.Facciones()
	local out = {}
	local CR = rawget(_G, "C_Reputation")
	local function agregar(id, nombre, rango)
		id, rango = N.LeerNumero(id), N.LeerNumero(rango)
		nombre = N.Leer(nombre)
		if id and id > 0 and type(nombre) == "string" and nombre ~= "" then out[#out + 1] = { id = id, nombre = nombre, rango = rango or 4 } end
	end
	if type(CR) == "table" and type(CR.GetNumFactions) == "function" and type(CR.GetFactionDataByIndex) == "function" then
		local ok, n = pcall(CR.GetNumFactions)
		n = ok and N.LeerNumero(n) or 0
		for i = 1, min(n, 200) do
			local okD, d = pcall(CR.GetFactionDataByIndex, i)
			if okD and type(d) == "table" and not (N.Leer(d.isHeader) == true and N.Leer(d.isHeaderWithRep) ~= true) then
				agregar(d.factionID, d.name, d.reaction)
			end
		end
	elseif type(rawget(_G, "GetNumFactions")) == "function" and type(rawget(_G, "GetFactionInfo")) == "function" then
		local ok, n = pcall(GetNumFactions)
		n = ok and N.LeerNumero(n) or 0
		for i = 1, min(n, 200) do
			local okD, nombre, _, rango, _, _, _, _, _, cabecera, _, conRep, _, _, id = pcall(GetFactionInfo, i)
			if okD and not (N.Leer(cabecera) == true and N.Leer(conRep) ~= true) then agregar(id, nombre, rango) end
		end
	end
	table.sort(out, function(a, b) return a.nombre < b.nombre end)
	return out
end

-- La flecha de una meta de reputación: a cazar (si hay quién la da cerca) o a su primera misión.
function Pl.IrRep(m, auto)
	local r = Pl.Reputacion(m.faccion)
	local falta = max(0, (Pl.UMBRAL[m.rango] or 3000) - (r and r.valor or 0))
	local AD = datosRep()
	if AD and falta > 0 then
		local caza = cazaRep(AD, m.faccion, r and r.rango or 4, falta)
		local function aCazar() return flechaA(caza.mapa, caza.x, caza.y, caza.nombre or Pl.Titulo(m), nil, auto) end
		if caza and caza.mapa and not caza.alto then return aCazar() end
		local metas = Pl.PasosRep(m.faccion, m.rango)
		for _, x in ipairs(metas) do
			if x.tipo == "mision" and M.Recoger and M.Recoger.Desbloquear then
				M.Recoger.Desbloquear(x.quest)
				return true
			end
		end
		if caza and caza.mapa then return aCazar() end
	end
	if not auto then
		M.Aviso(Pl.Titulo(m), L["Todavía no sé dónde se sube esa reputación. Las misiones de su gente y lo que cazas en su tierra suelen darla."], { icono = "ic-manada" })
	end
	return false
end

---------------------------------------------------------------------------
-- AlfaPlanes (global)
---------------------------------------------------------------------------

local G = AlfaPlanes or {}
AlfaPlanes = G
G.Lista = function() return Pl.Lista() end
G.Activo = function() return Pl.Activo() end
G.Seguir = function(id) return Pl.Seguir(id) end
G.Dejar = function() return Pl.Dejar() end
G.Nuevo = function(nombre)
	if M.VistaPlanes then return M.VistaPlanes.Nuevo(nombre) end
	return Pl.Nuevo(nombre)
end
G.Abrir = function(id) if M.VistaPlanes then M.VistaPlanes.Abrir(id) end end
G.Tarjeta = function() return Pl.Tarjeta() end
G.AgregarObjeto = function(item, cantidad) return Pl.AgregarObjeto(item, cantidad) end
-- 1.9.9 (6): la pieza de mazmorra que persigues (Alfa_Mazmorras/Perseguir.lua)
G.Perseguir = function(o) return Pl.Perseguir(o) end
G.Perseguido = function(item) return Pl.Perseguido(item) end
G.RevisarPiezas = function() return Pl.RevisarPiezas() end
G.AgregarMeta = function(id, meta) return Pl.AgregarMeta(id, meta) end
-- 1.7.9 (77): una plantilla («montura», «mazmorra», «oficios», «cocinaPesca»): si te sirve, si ya la sigues, seguirla.
G.Plantilla = function(clave) return Pl.Plantilla(clave) end
G.SiguesPlantilla = function(clave) return Pl.SiguesPlantilla(clave) end
G.SeguirPlantilla = function(clave) return Pl.SeguirPlantilla(clave) end
-- 1.5.7 (oficios, C5): una reputación hasta un rango, con sus pasos (Hoy y la barra de reputación).
G.ArmarRep = function(faccion, rango, abrir, esperado)
	-- 1.5.7 (integración): sin el índice de reputación, se arma en su tarea y el plan sale al
	-- terminar (sin tirón en el clic); -> nil, "preparando" mientras tanto. (esperado: ya se esperó
	-- una vez; si la tarea no pudo, el plan sale con lo que haya, como antes)
	if not esperado and not Pl.IndiceRepListo() then
		Pl.ConIndiceRep(function() G.ArmarRep(faccion, rango, abrir, true) end)
		return nil, "preparando"
	end
	local pl, info = Pl.ArmarRep(faccion, rango)
	if pl and abrir ~= false and M.VistaPlanes then M.VistaPlanes.Abrir(pl.id) end
	return pl, info
end
G.Reputacion = function(faccion) return Pl.Reputacion(faccion) end
-- 1.3.8: compartir un plan con un lobo (La Jauría, Compartir.lua): el que
-- llega se guarda como un plan nuevo con sus metas ya limpias (Pl.NuevaMeta).
G.De = function(id) return Pl.De(id) end
G.Recibir = function(nombre, metas)
	local pl = Pl.Nuevo(nombre, metas)
	if pl and #pl.metas == 0 then Pl.Borrar(pl.id) return nil end
	return pl
end
