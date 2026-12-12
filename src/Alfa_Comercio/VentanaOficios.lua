-- Alfa - Comercio: la ventana de oficios de 1 a 300 (toxic3000 / La Jauría). GPL-3.0. 1.2.9.
--
-- Como la guía de Pesca (Alfa_Pesca/Guia.lua), una por oficio, de arriba abajo:
--   * los oficios en píldoras (los tuyos con su habilidad);
--   * tu siguiente paso: qué hacer ahora con lo que te falta, o el rango que
--     ya puedes aprender con «Llévame con el instructor»;
--   * de 1 a 300: cada tramo con su receta, sus reactivos y cuántas veces;
--     el tuyo marcado, los hechos con su palomita. Clic en uno de crear: a tu
--     lista de compras;
--   * lo que te falta de aquí a 300 (bolsas y banco), con «Agregar todo a mi
--     lista» y de dónde sale cada cosa (Codex);
--   * un consejo del oficio.
-- Lo detallado va aquí; la página de Comercio solo muestra los oficios.
--   M.VentanaOficios.Abrir(línea) ; .Visible() ; .Linea()
-- 1.5.6 (L4): UNA sola guía de oficio: la de Rutas (Alfa_Rutas/Oficios*.lua,
-- la receta más barata por punto, con flecha). Los oficios de la página de
-- Comercio abren esa guía (M.AbrirOficio); esta ventana queda para lo que solo
-- tiene Comercio (lo que ya puedes fabricar y ganar, lo más barato para subir,
-- las recetas cerca de ti). Con la guía de Rutas a la mano, aquí ya no salen
-- los tramos de 1 a 300 ni «lo que te falta» de antes (OficiosDatos.lua,
-- escritos a mano en la 1.2.9, que no decían lo mismo que la guía): «Tu
-- siguiente paso» es el de la guía y su botón la abre. Sin Rutas, como antes.

local _, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ESP = K.ESP

local type, ipairs, floor, max, min, format, tostring = type, ipairs, math.floor, math.max, math.min, string.format, tostring
local DOT = "  \194\183  "

local VO = {}
M.VentanaOficios = VO

local v, ui = nil, {}
local actual -- la línea que se ve

local function G() return M.OFICIOS_GUIA end
local function Of() return M.Oficios end

local function iconoDe(id)
	if type(id) ~= "number" then return nil end
	local CI = C_Item
	if CI and CI.GetItemIconByID then
		local ok, t = pcall(CI.GetItemIconByID, id)
		if ok and t then return t end
	end
	return nil
end
VO.Icono = iconoDe

local function nombreMapa(id)
	local C = C_Map
	if C and C.GetMapInfo then
		local ok, info = pcall(C.GetMapInfo, id)
		if ok and type(info) == "table" and type(info.name) == "string" then return info.name end
	end
	return nil
end

local function zonas(mapas)
	local out = {}
	for _, m in ipairs(mapas or {}) do
		local n = nombreMapa(m)
		if n then out[#out + 1] = n end
	end
	return table.concat(out, ", ")
end

-- "2 Flor de paz, 1 Vial vacío"
local function textoReactivos(r)
	local partes = {}
	for i = 1, #(r or {}), 2 do
		local id, q = r[i], r[i + 1]
		if type(id) == "number" then partes[#partes + 1] = format(L["%d %s"], q or 1, M.NombreObjeto(id)) end
	end
	return table.concat(partes, ", ")
end

local function nombresDe(ids)
	local partes = {}
	for _, id in ipairs(ids or {}) do partes[#partes + 1] = M.NombreObjeto(id) end
	return table.concat(partes, ", ")
end

---------------------------------------------------------------------------
-- Las secciones
---------------------------------------------------------------------------

local function opciones()
	local ops = {}
	for _, o in ipairs(Of().Lista()) do
		ops[#ops + 1] = { valor = o.linea, texto = L[o.guia.nombre], cuenta = o.rank }
	end
	return ops
end

local function siguientePaso(linea)
	local g = G()[linea]
	local rank, mx = Of().Habilidad(linea)
	local d = { icono = "ic-oficios", tono = "acento", sobre = L["Tu siguiente paso"] }
	local rango = Of().Rango(linea, rank, mx or 0)
	if not rank then
		d.titulo, d.texto = rango.titulo, rango.texto
		d.accion = { texto = L["Llévame con el instructor"], icono = "ic-flecha", alClic = function() Of().Instructor(linea) end }
		return d
	end
	d.progreso = { actual = rank, total = max(1, mx), texto = format(L["%d de %d"], rank, mx) }
	if rango.tope then
		d.titulo, d.texto, d.tono = rango.titulo, rango.texto, "exito"
		return d
	end
	if rango.puede then
		d.titulo = rango.titulo
		d.texto = rango.texto
		d.accion = { texto = L["Llévame con el instructor"], icono = "ic-flecha", alClic = function() Of().Instructor(linea) end }
		return d
	end
	local p = Of().PasoActual(linea, rank)
	if not p then
		d.titulo, d.texto = rango.titulo, rango.texto
		return d
	end
	if rank >= mx and mx < 300 then
		d.titulo, d.tono = format(L["Llegaste al tope: %d de %d"], rank, mx), "aviso"
		d.texto = rango.texto
		return d
	end
	if g.tipo == "juntar" then
		d.titulo = p.t and L[p.t] or format(L["De %d a %d"], p[1], p[2])
		d.texto = format(L["Busca %s en: %s."], nombresDe(p.da), zonas(p.mapas))
		d.texto = d.texto .. " " .. rango.texto
		-- 1.5.2: Desuello, a la zona con más criaturas que te dan puntos (Alfa_Recoleccion/Desuello.lua).
		local AR = rawget(_G, "AlfaRecoleccion")
		if linea == 393 and type(AR) == "table" and type(AR.SubirDesuello) == "function" then
			d.accion = { texto = L["Llévame a desollar"], icono = "ic-flecha", alClic = function() AR.SubirDesuello() end }
		end
		return d
	end
	local r, veces = p.r or {}, 0
	for _, x in ipairs(Of().Pasos(linea, rank)) do
		if x.paso == p then r, veces = x.reactivos, x.veces or 0 end
	end
	if p.o then
		d.titulo = veces == 1 and format(L["Haz %s: una vez"], M.NombreObjeto(p.o)) or format(L["Haz %s: unas %d veces"], M.NombreObjeto(p.o), veces)
		d.texto = format(L["Cada vez: %s."], textoReactivos(r))
		if p.t then d.texto = d.texto .. " " .. L[p.t] end
	else
		d.titulo = format(L["De %d a %d"], p[1], p[2])
		d.texto = L[p.t] .. " " .. format(L["Unos materiales: %s."], textoReactivos(r))
	end
	d.texto = d.texto .. " " .. rango.texto
	d.lineas = 5
	d.accion = { texto = L["Agregar lo que me falta"], icono = "ic-mas", alClic = function()
		if M.Lista.AgregarOficio(linea) then
			K.Aviso({ titulo = L["Lista de compras"], icono = "ic-exito", tono = "exito",
				texto = format(L["Agregué lo que te falta para subir %s. Lo ves en Comercio."], Of().Nombre(linea)) })
		end
	end }
	d.secundaria = { texto = L["Ver mi lista"], alClic = function() N.Abrir(M.ID) end }
	-- 1.3.8: con un tope menor a 300, la lista de compras va solo hasta tu tope.
	if mx and mx < 300 and rank < mx then
		d.accion.texto = format(L["Agregar lo que falta hasta %d"], mx)
		local meta = mx
		d.accion.alClic = function()
			if M.Lista.AgregarOficio(linea, meta) then
				K.Aviso({ titulo = L["Lista de compras"], icono = "ic-exito", tono = "exito",
					texto = format(L["Agregué lo que te falta para subir %s a %d. Lo ves en Comercio."], Of().Nombre(linea), meta) })
			end
		end
	end
	return d
end

-- 1.3.9: la receta más barata para subir ahora (Of.MasBarata).
local COLOR = { [0] = { L["Naranja: siempre sube"], "peligro" }, [1] = { L["Amarilla: casi siempre sube"], "aviso" },
	[2] = { L["Verde: a veces sube"], "exito" }, guia = { L["La de la guía para tu tramo"], "acento" }, verde = { L["Verde: a veces sube"], "exito" } }

local function barata(linea)
	local rank = Of().Habilidad(linea)
	if not rank or rank >= 300 then return nil end
	local lista = Of().MasBarata(linea, rank)
	local x = lista[1]
	if not x then return nil end
	local d = { variante = "normal", icono = iconoDe(x.o) or "ic-oro", tenir = false, sobre = L["Lo más barato para subir"],
		titulo = M.NombreObjeto(x.o), lineas = 5, tono = "oro" }
	local partes = {}
	if x.veces > 0 then
		partes[#partes + 1] = x.veces == 1 and L["Con lo que tienes la haces una vez sin gastar nada."]
			or format(L["Con lo que tienes la haces %d veces sin gastar nada."], x.veces)
	elseif x.porPunto then
		partes[#partes + 1] = format(L["Cada punto te sale en unos %s (lo que te falta, a precio de subasta o de vendedor)."], M.Dinero(x.porPunto))
	else
		partes[#partes + 1] = L["Faltan precios de sus materiales: escanea la subasta para comparar."]
	end
	local otras = {}
	for i = 2, math.min(3, #lista) do
		local y = lista[i]
		otras[#otras + 1] = y.porPunto and format(L["%s (%s por punto)"], M.NombreObjeto(y.o), M.Dinero(y.porPunto)) or M.NombreObjeto(y.o)
	end
	if #otras > 0 then partes[#partes + 1] = format(L["También: %s."], table.concat(otras, ", ")) end
	d.texto = table.concat(partes, " ")
	local c = COLOR[x.color]
	d.insignias = {}
	if c then d.insignias[#d.insignias + 1] = { c[1], c[2] } end
	d.insignias[#d.insignias + 1] = x.sabe and { L["Ya la sabes"], "exito", "ic-exito" } or { L["Sin aprender"], "neutro" }
	if x.veces == 0 then
		d.accion = { texto = L["A mi lista de compras"], icono = "ic-mas", alClic = function()
			if M.Lista.Agregar(x.o, 5) then
				K.Aviso({ titulo = L["Lista de compras"], icono = "ic-exito", tono = "exito",
					texto = format(L["Agregué %s ×%d a tu lista."], M.NombreObjeto(x.o), 5) })
			end
		end }
	end
	return d
end
VO.Barata = barata

-- 1.3.9: lo que ya puedes fabricar y cuánto ganas (Of.YaPuedes).
local function tarjetasYaPuedes(linea)
	local out = {}
	for i, x in ipairs(Of().YaPuedes(linea)) do
		if i > 6 then break end
		local rec = x.e.rec
		out[#out + 1] = { variante = "compacta", icono = iconoDe(rec.o) or "ic-oficios", tenir = false, tono = "exito",
			titulo = M.NombreObjeto(rec.o),
			texto = x.veces == 1 and format(L["La haces una vez: +%s"], M.Dinero(x.total)) or format(L["La haces %d veces: +%s en total"], x.veces, M.Dinero(x.total)),
			valor = format(L["+%s c/u"], M.Dinero(x.gana)),
			ayuda = L["Lo que deja cada una: lo que vale menos lo que cuestan sus materiales. Alfa nunca fabrica por ti."] }
	end
	return out
end
VO.YaPuedes = tarjetasYaPuedes

local function tarjetasPasos(linea)
	local g = G()[linea]
	local rank = Of().Habilidad(linea) or 0
	local out = {}
	for _, x in ipairs(Of().Pasos(linea, rank)) do
		local p = x.paso
		local d = { sobre = format(L["%d a %d"], p[1], p[2]), elegida = x.estado == "actual", lineas = 4 }
		if x.estado == "hecho" then d.insignias = { { L["Hecho"], "exito", "ic-exito" } } end
		if g.tipo == "juntar" then
			d.icono, d.tenir = iconoDe(p.da and p.da[1]) or "ic-recoleccion", false
			d.titulo = nombresDe(p.da)
			d.texto = (p.t and (L[p.t] .. " ") or "") .. format(L["Zonas: %s."], zonas(p.mapas))
		elseif p.o then
			d.icono, d.tenir = iconoDe(p.o) or "ic-oficios", false
			d.titulo = M.NombreObjeto(p.o)
			local veces = x.estado == "hecho" and (p.n or 1) or (x.veces or p.n or 1)
			d.texto = veces == 1 and format(L["%s · una vez"], textoReactivos(x.reactivos)) or format(L["%s · unas %d veces"], textoReactivos(x.reactivos), veces)
			if x.estado ~= "hecho" then
				d.alClic = function()
					if M.Lista.Agregar(p.o, veces) then
						K.Aviso({ titulo = L["Lista de compras"], icono = "ic-exito", tono = "exito",
							texto = format(L["Agregué %s ×%d a tu lista."], M.NombreObjeto(p.o), veces) })
					end
				end
				d.ayuda = L["Clic: agregarlo a tu lista de compras."]
			end
		else
			d.icono = "ic-oficios"
			d.titulo = L[p.t]
			d.texto = format(L["Unos materiales: %s."], textoReactivos(p.r))
		end
		out[#out + 1] = d
	end
	return out
end

local function tarjetasFaltan(linea)
	local rank = Of().Habilidad(linea) or 0
	local Li = M.Lista
	Li.Datos(true)
	local out = {}
	for _, x in ipairs(Of().Faltan(linea, rank)) do
		local donde = Li.Donde(x.id)
		-- 1.3.8: lo de tus otros personajes también cuenta (ListaCuenta.lua).
		local otros = M.TienesOtros and M.TienesOtros(x.id) or 0
		x.faltan = math.max(0, x.faltan - otros)
		out[#out + 1] = {
			variante = "compacta", icono = iconoDe(x.id) or "ic-bolsas", tenir = false,
			titulo = M.NombreObjeto(x.id),
			-- 1.3.8: de dónde sale, en la ayuda (en una línea no cabía).
			texto = M.TextoTienes and M.TextoTienes(x) or format(L["Tienes %d de %d"], x.tienes, x.necesita),
			valor = x.faltan > 0 and format(L["Faltan %d"], x.faltan) or L["Listo"],
			tono = x.faltan > 0 and "acento" or "exito",
			alClic = x.faltan > 0 and function() Li.Guiar(x.id) end or nil,
			ayuda = (donde or x.faltan > 0) and ((donde and (donde .. ". ") or "") .. (x.faltan > 0 and L["Clic: Guíame a conseguirlo."] or "")) or nil,
		}
	end
	return out
end

-- 1.3.8: las recetas de vendedor que te faltan, cerca de ti (RecetasZona.lua).
-- 1.5.7 (oficios, C4): tu especialización (Herrería 200, Peletería 225, Ingeniería 200).
-- Cerca del rango o ya en él: una tarjeta por especialización con lo que abre y «Guíame»
-- (a quien da su misión); con una ya elegida, solo esa. -> título, tarjetas
local function tarjetasEspecialidad(linea)
	local AR = rawget(_G, "AlfaRuta")
	if not (type(AR) == "table" and type(AR.Especialidad) == "function") then return nil, {} end
	local ok, info = pcall(AR.Especialidad, linea)
	if not (ok and type(info) == "table") then return nil, {} end
	local texto = function(op) return type(AR.TextoEspecialidad) == "function" and AR.TextoEspecialidad(op) or "" end
	if info.elegida then
		local op = info.elegida
		return L["Tu especialización"], { { icono = "ic-oficios", tono = "exito", sobre = L["Tu especialización"],
			titulo = op.nombre, texto = texto(op), lineas = 3 } }
	end
	if not (info.puede or info.cerca) then return nil, {} end
	local nombres = type(AR.NombresEspecialidad) == "function" and AR.NombresEspecialidad(info) or ""
	local titulo = info.puede and format(L["Es hora de elegir: %s"], nombres)
		or format(L["A los %d puntos eliges: %s"], info.rango, nombres)
	local out = {}
	for _, op in ipairs(info.opciones) do
		local clave = op.clave
		local t = texto(op)
		if op.enRegistro then t = t .. " " .. L["Ya tomaste su misión."] end
		out[#out + 1] = { icono = "ic-oficios", tono = info.puede and "acento" or "neutro", titulo = op.nombre, texto = t, lineas = 3,
			accion = op.mision and { texto = L["Guíame"], icono = "ic-flecha", alClic = function()
				if not AR.IrEspecialidad(linea, clave) then
					N.Imprimir(L["No pude poner la flecha a su misión ahora. Prueba en un momento."])
				end
			end } or nil }
	end
	out[#out + 1] = { icono = "ic-info", tono = "aviso", titulo = L["Una decisión para siempre"], lineas = 4,
		texto = format(L["Se elige con una misión desde %d de habilidad y nivel %d. El juego no te deja cambiarla sin olvidar el oficio (y sus recetas): mira bien qué piezas te sirven."], info.rango, info.nivel) }
	return titulo, out
end
VO.Especialidad = tarjetasEspecialidad

local function tarjetasRecetas(linea)
	local Rz = M.RecetasZona
	if not Rz then return {}, nil end
	local rank = Of().Habilidad(linea)
	if not rank then return {}, "sinOficio" end
	local lista, motivo = Rz.Buscar(linea, rank)
	local out = {}
	for _, x in ipairs(lista) do
		local partes = { format(L["Vende: %s"], x.vendedor) }
		if x.zona then partes[#partes + 1] = x.aqui and format(L["aquí, en %s"], x.zona) or x.zona end
		local d = {
			variante = "normal", icono = iconoDe(x.id) or "ic-oficios", tenir = false, lineas = 3,
			titulo = x.nombre, texto = table.concat(partes, DOT),
			insignias = { x.puede and { L["Ya puedes"], "exito", "ic-exito" } or { format(L["Con habilidad %d"], x.req), "neutro" } },
			alClic = function() M.RecetasZona.Ir(x) end,
			ayuda = x.limitada and L["Clic: la flecha a su vendedor. Vende pocas a la vez: puede no tenerla."] or L["Clic: la flecha a su vendedor."],
		}
		out[#out + 1] = d
	end
	return out, motivo
end

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------

local function llenar()
	if not (v and actual) then return end
	local g = G()[actual]
	ui.oficios:SetOpciones(opciones())
	ui.oficios:SetValor(actual)
	local dPaso = siguientePaso(actual)
	-- 1.3.9 (oficios): la guía de Alfa paso a paso, con la flecha (Alfa_Rutas/Oficios.lua).
	-- 1.5.6 (L4): es la única guía: su siguiente paso manda aquí.
	local conGuia = M.GuiaRutas(actual)
	if conGuia then
		local AR = rawget(_G, "AlfaRuta")
		local linea = actual
		local guia = { texto = L["Guíame paso a paso"], icono = "ic-seguir", alClic = function() AR.GuiaOficio(linea) end }
		-- (1.7.2: no se arma al pintar; si cambió algo tuyo, llega en un momento y la ventana se rehace)
		local titulo = type(AR.SiguientePasoOficio) == "function" and AR.SiguientePasoOficio(linea, function()
			if actual == linea and VO.Rehacer then VO.Rehacer() end
		end) or nil
		if titulo then
			dPaso.titulo = titulo
			dPaso.texto = L["Es el paso de tu guía de 1 a 300: la receta más barata por punto, dónde comprar y dónde aprender."]
			dPaso.lineas = 4
		end
		dPaso.accion, dPaso.secundaria = guia, nil
	end
	ui.paso:Set(dPaso)
	-- 1.5.7 (oficios, C4): tu especialización, justo bajo tu siguiente paso.
	local tEsp, esp = tarjetasEspecialidad(actual)
	ui.secEsp:Set(tEsp or "")
	ui.esp:Llenar(esp)
	K.Mostrar(ui.secEsp, tEsp ~= nil)
	K.Mostrar(ui.esp, tEsp ~= nil)
	-- 1.3.9: lo que ya puedes fabricar (primero) y lo más barato para subir.
	local ya = tarjetasYaPuedes(actual)
	ui.secYa:Set(L["Ya puedes fabricar y ganar"], { cuenta = #ya > 0 and #ya or nil })
	ui.ya:Llenar(ya)
	K.Mostrar(ui.secYa, #ya > 0)
	K.Mostrar(ui.ya, #ya > 0)
	local b = barata(actual)
	if b then ui.barata:Set(b) end
	K.Mostrar(ui.barata, b ~= nil)
	ui.secPasos:Set(format(L["%s de 1 a 300"], L[g.nombre]))
	ui.pasos:Llenar(conGuia and {} or tarjetasPasos(actual))
	K.Mostrar(ui.secPasos, not conGuia)
	K.Mostrar(ui.pasos, not conGuia)
	local crear = g.tipo == "crear" and not conGuia
	local faltan = crear and tarjetasFaltan(actual) or {}
	ui.secFaltan:Set(L["Lo que te falta para llegar a 300"], {
		cuenta = #faltan > 0 and #faltan or nil,
		enlace = #faltan > 0 and { texto = L["Agregar todo a mi lista"], alClic = function()
			if M.Lista.AgregarOficio(actual) then
				K.Aviso({ titulo = L["Lista de compras"], icono = "ic-exito", tono = "exito",
					texto = format(L["Agregué lo que te falta para subir %s. Lo ves en Comercio."], Of().Nombre(actual)) })
			end
		end } or nil })
	ui.faltan:Llenar(faltan)
	K.Mostrar(ui.secFaltan, #faltan > 0)
	K.Mostrar(ui.faltan, #faltan > 0)
	-- 1.3.8: recetas cerca de ti y tu instructor.
	local recetas, motivo = tarjetasRecetas(actual)
	local linea = actual
	ui.secRecetas:Set(L["Recetas que te faltan cerca de ti"], {
		cuenta = #recetas > 0 and #recetas or nil,
		enlace = motivo ~= "sinOficio" and { texto = L["Tu instructor más cercano"], alClic = function() Of().Instructor(linea) end } or nil })
	if #recetas == 0 then
		local texto
		if motivo == "cargando" then texto = L["Buscando las recetas de vendedor de tu zona…"]
		elseif motivo == "combate" then texto = L["Las busco al terminar el combate."]
		elseif motivo == "codex" then texto = L["Faltan los datos del mundo de Alfa para buscarlas."]
		else texto = L["No hay recetas de vendedor que te falten en tu zona ni cerca. Tu instructor te enseña las demás."] end
		recetas = { { variante = "normal", icono = "ic-info", titulo = L["Recetas de vendedor"], texto = texto, lineas = 4 } }
		if motivo == "cargando" and M.RecetasZona then
			M.RecetasZona.Preparar(function() if VO.Visible() and actual == linea and VO.Rehacer then VO.Rehacer() end end)
		end
	end
	ui.recetas:Llenar(recetas)
	K.Mostrar(ui.secRecetas, motivo ~= "sinOficio")
	K.Mostrar(ui.recetas, motivo ~= "sinOficio")
	ui.nota:Set({ icono = "ic-info", tono = "neutro", titulo = L["Un consejo"], lineas = 6,
		texto = L[g.nota] .. " " .. L["Los números son orientativos: cada receta da puntos según su color (naranja siempre, amarillo casi siempre, verde a veces)."] })
end

local function acomodar()
	if not (v and v:IsShown() and ui.pila) then return end
	local ancho = v:AnchoCuerpo() - 2 * v.margen
	local h = ui.pila:Acomodar(ancho)
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	v:SetAltoContenido(h + 2 * v.margen)
end

local function armar()
	v = K.Ventana({ nombre = "AlfaComercioOficios", titulo = L["Oficios"], icono = "ic-oficios", ancho = 820, alto = 640, desplazar = true })
	v:SetTitulo(L["Oficios"], L["De 1 a 300: qué hacer, con qué y dónde aprender"], "ic-oficios")
	v.alAcomodar = acomodar
	local p = K.Pila(v.Cuerpo, { espacio = ESP.base })
	ui.pila = p
	ui.oficios = p:Agregar(K.Segmentos(p, { estilo = "pildoras", opciones = {}, alCambiar = function(linea)
		actual = linea
		N.DatosPersonaje(M.ID).oficioVisto = linea -- 1.4.3 (UX-B20)
		llenar()
		acomodar()
	end }))
	ui.paso = p:Agregar(K.Tarjeta(p, { variante = "accion" }), { espacio = ESP.l })
	ui.secEsp = p:Agregar(K.Seccion(p, ""), { espacio = ESP.l }) -- 1.5.7 (oficios, C4)
	ui.esp = p:Agregar(K.Rejilla(p, { min = 240, gap = ESP.s }), { espacio = ESP.m })
	ui.barata = p:Agregar(K.Tarjeta(p, { variante = "normal" }), { espacio = ESP.m })
	ui.secYa = p:Agregar(K.Seccion(p, ""), { espacio = ESP.l })
	ui.ya = p:Agregar(K.Rejilla(p, { min = 300, gap = ESP.s, variante = "compacta" }), { espacio = ESP.m })
	ui.secPasos = p:Agregar(K.Seccion(p, ""), { espacio = ESP.l })
	ui.pasos = p:Agregar(K.Rejilla(p, { min = 300, gap = ESP.m }), { espacio = ESP.m })
	ui.secFaltan = p:Agregar(K.Seccion(p, ""), { espacio = ESP.l })
	ui.faltan = p:Agregar(K.Rejilla(p, { min = 300, gap = ESP.s, variante = "compacta" }), { espacio = ESP.m })
	ui.secRecetas = p:Agregar(K.Seccion(p, ""), { espacio = ESP.l })
	ui.recetas = p:Agregar(K.Rejilla(p, { min = 300, gap = ESP.m }), { espacio = ESP.m })
	ui.nota = p:Agregar(K.Tarjeta(p, { variante = "normal" }), { espacio = ESP.l })
end

function VO.Abrir(linea)
	if N.Permitido and not N.Permitido() then return false end
	local Gd = G()
	if not (linea and Gd[linea]) then
		-- El primero que conoces, o Alquimia.
		linea = actual
		-- 1.4.3 (UX-B20): el oficio que viste la última vez (también tras /reload).
		if not linea then
			local visto = N.DatosPersonaje(M.ID).oficioVisto
			if type(visto) == "string" and Gd[visto] then linea = visto end
		end
		if not linea then
			for _, o in ipairs(Of().Lista()) do if o.conocido then linea = o.linea break end end
		end
		linea = linea or Gd.ORDEN[1]
	end
	actual = linea
	N.DatosPersonaje(M.ID).oficioVisto = linea
	if not v then armar() end
	v:Abrir()
	llenar()
	K.Despues(0.05, acomodar)
	return true
end

function VO.Visible() return v ~= nil and v:IsShown() end
function VO.UI() return ui end -- (para las pruebas)
-- 1.3.8: rehacerla ya (las recetas de la zona llegan después).
function VO.Rehacer() if VO.Visible() then llenar() acomodar() end end
function VO.Linea() return actual end
function VO.Ventana() return v end

-- Lo que cambia mientras la ventana está abierta.
local pendiente = false
local function rehacer()
	if not VO.Visible() or pendiente then return end
	pendiente = true
	K.Despues(0.4, function()
		pendiente = false
		if VO.Visible() then llenar() acomodar() end
	end)
end
N.Evento("SKILL_LINES_CHANGED", rehacer)
N.Evento("BAG_UPDATE_DELAYED", rehacer)
N.Escuchar("ALFA_COMERCIO_LISTA", rehacer)
-- 1.3.8: las recetas cerca de ti cambian con la zona.
N.Evento("ZONE_CHANGED_NEW_AREA", rehacer)
