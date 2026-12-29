-- Alfa - Bolsas: la página "Bolsas" en la ventana de Alfa. GPL-3.0.
--
-- Hecha con el Kit (docs/KIT.md), plantilla Tablero:
--   1. cómo están tus bolsas y qué hacer ahora (abrirlas; si se llenan, qué
--      vender con su acción de un clic; si otro addon las tiene, por qué);
--   2. tu banco: verlo, y cuánto cuesta más espacio (comprar con un
--      banquero o que la flecha te lleve a uno); qué vender y conservar;
--   3. tus personajes, con sus bolsas, su banco y olvidarlos;
--   4. los ajustes, en grupos de filas.

local ADDON, M = ...
local N, L = M.N, M.L
local D, V, R, S, Bc = M.Datos, M.Ventana, M.Reemplazo, M.Sugerencias, M.Banco
local K = N.Kit
local ESP = K.ESP

local type, pairs, ipairs, tonumber, format, floor, max = type, pairs, ipairs, tonumber, string.format, math.floor, math.max

local P = {}
M.Pagina = P

local DOT = "  \194\183  "

---------------------------------------------------------------------------
-- 1. Cómo están tus bolsas
---------------------------------------------------------------------------

local function progreso(est)
	if not (est.total and est.total > 0) then return nil end
	local usadas = est.total - est.libres
	return { actual = usadas, total = est.total, texto = format(L["%d de %d casillas ocupadas"], usadas, est.total) }
end

local function estado()
	local est = S.Estado()
	local d = { icono = "ic-bolsas", progreso = progreso(est) }
	local abrir = { texto = L["Abrir mis bolsas"], icono = "ic-bolsas", alClic = function() V.MostrarBolsas(true) end }
	if R.Conflicto() then
		d.titulo, d.tono = L["Otro addon de bolsas está activo"], "aviso"
		d.texto = L["Para no chocar con él, Alfa no reemplaza tus bolsas mientras esté activo. Igual puedes abrir la ventana de Alfa desde aquí."]
		d.estado = { texto = L["En pausa"], tono = "aviso" }
		d.accion = abrir
		return d
	end
	if R.Mando() then
		d.titulo, d.tono = L["Con mando, se quedan las bolsas del juego"], "neutro"
		d.texto = L["Con la interfaz para mando, Alfa deja las bolsas del juego. Igual puedes abrir la ventana de Alfa desde aquí."]
		d.estado = { texto = L["En pausa"], tono = "neutro" }
		d.accion = abrir
		return d
	end
	if not M.Get("reemplazar") then
		d.titulo, d.tono = L["Usas las bolsas del juego"], "neutro"
		d.texto = L["Con las de Alfa ves todo en una ventana: tres vistas, búsqueda, la barra de tus bolsas y qué vender cuando se llenan."]
		d.estado = { texto = L["Apagadas"], tono = "neutro" }
		d.accion = { texto = L["Usar las bolsas de Alfa"], icono = "ic-seguir", alClic = function() M.Set("reemplazar", true) end }
		d.secundaria = { texto = L["Probar la ventana"], alClic = function() V.MostrarBolsas(true) end }
		return d
	end
	if est.lleno then
		d.titulo, d.tono = L["Tus bolsas se están llenando"], "aviso"
		local texto = S.TextoAviso(est)
		if #est.conservar > 0 then
			texto = texto .. " " .. format(L["Conserva %s: vale más de otra forma."], S.Nombres(est.conservar, 2))
		end
		d.texto = texto
		d.estado = { texto = est.libres == 1 and L["Queda 1"] or format(L["Quedan %d"], est.libres), tono = "aviso" }
		local chatarra = S.ComercianteAbierto() and #S.ChatarraAhora() or 0
		if chatarra > 0 then
			d.accion = { texto = format(L["Vender la chatarra (%d)"], chatarra), icono = "ic-oro", alClic = S.VenderChatarra }
		elseif est.sinMarcar > 0 then
			d.accion = { texto = format(L["Marcar como chatarra (%d)"], est.sinMarcar), icono = "ic-exito", alClic = S.MarcarChatarra }
			d.secundaria = { texto = L["Llévame al comerciante"], alClic = S.LlevarComerciante }
		elseif #est.vender > 0 then
			d.accion = { texto = L["Llévame al comerciante"], icono = "ic-flecha", alClic = S.LlevarComerciante }
			d.secundaria = { texto = L["Abrir mis bolsas"], alClic = abrir.alClic }
		else
			d.accion = { texto = L["Llévame al banco"], icono = "ic-flecha", alClic = S.LlevarBanco }
			d.secundaria = { texto = L["Abrir mis bolsas"], alClic = abrir.alClic }
		end
		return d
	end
	d.tono = "exito"
	d.titulo = est.total > 0 and N.Plural(est.libres, L["Tienes %d casilla libre"], L["Tienes %d casillas libres"]) or L["Tus bolsas"]
	d.texto = L["Se abren con la B. Elige la vista (todo junto, por categorías o por bolsa), busca por nombre o nivel y arrastra tus bolsas en su barra para cambiarlas."]
	d.estado = { texto = L["Listas"], tono = "exito" }
	d.accion = abrir
	d.secundaria = { texto = L["Ver mi banco"], alClic = function() V.MostrarBanco(nil) end }
	return d
end

---------------------------------------------------------------------------
-- 2. El banco y qué vender
---------------------------------------------------------------------------

local function tarjetaBanco()
	local r = D.Actual()
	local d = { icono = "ic-bolsas", titulo = L["Tu banco"] }
	if D.BancoAbierto() then
		d.texto = L["Estás con un banquero: desde su ventana depositas lo que quieras con un clic."]
		d.insignias = { { L["En vivo"], "exito" } }
		d.accion = { texto = L["Ver mi banco"], alClic = function() V.MostrarBanco(nil) end }
	elseif r and r.bancoVisto then
		local objetos, ocupadas = D.Resumen(r.banco)
		d.texto = format(L["%d objetos en %d casillas. Lo ves desde cualquier lugar con la última foto."], objetos, ocupadas)
		d.insignias = { { format(L["Foto: %s"], M.Hace(r.bancoVisto)), "neutro", "ic-reloj" } }
		d.accion = { texto = L["Ver mi banco"], alClic = function() V.MostrarBanco(nil) end }
	else
		d.texto = L["Visita a un banquero una vez y Alfa guardará una foto para verlo desde cualquier lugar."]
		d.accion = { texto = L["Llévame al banco"], icono = "ic-flecha", alClic = S.LlevarBanco }
	end
	return d
end

local function tarjetaEspacio()
	local c = Bc.Estado()
	local d = { icono = "ic-oro", titulo = L["Más espacio en el banco"] }
	if not c then
		d.texto = L["Visita a un banquero y Alfa te dirá cuánto cuesta la siguiente casilla de bolsa del banco."]
		-- Si la tarjeta del banco (al lado) ya lleva al banco, aquí no se repite el botón.
		local r = D.Actual()
		if D.BancoAbierto() or (r and r.bancoVisto) then
			d.accion = { texto = L["Llévame al banco"], icono = "ic-flecha", alClic = S.LlevarBanco }
		end
		return d
	end
	if c.completo then
		d.titulo = L["Tu banco está completo"]
		d.texto = format(L["Ya tienes las %d casillas de bolsa del banco. Para más espacio, pon bolsas más grandes en ellas."], c.maximo)
		d.insignias = { { format(L["%d de %d"], c.compradas, c.maximo), "exito" } }
		return d
	end
	local costo = c.costo and N.Dinero(c.costo, true) or "?"
	d.texto = format(L["Tienes %d de %d casillas de bolsa. La siguiente cuesta %s; después pon una bolsa en ella."], c.compradas, c.maximo, costo)
	d.insignias = { { format(L["%d de %d"], c.compradas, c.maximo), "neutro" } }
	if c.vivo then
		if c.alcanza == false then d.insignias[#d.insignias + 1] = { L["No te alcanza"], "aviso" } end
		d.accion = { texto = L["Comprar"], icono = "ic-oro", alClic = Bc.Comprar }
	else
		if c.fecha then d.insignias[#d.insignias + 1] = { format(L["Precio de %s"], M.Hace(c.fecha)), "neutro", "ic-reloj" } end
		d.accion = { texto = L["Llévame al banco"], icono = "ic-flecha", alClic = S.LlevarBanco }
	end
	return d
end

local function tarjetaVender()
	local est = S.Estado()
	local d = { icono = "ic-comercio", titulo = L["Qué vender y qué conservar"] }
	if #est.vender == 0 and #est.conservar == 0 then
		d.texto = L["Nada que vender por ahora: lo que llevas sirve o vale más guardado."]
	else
		local partes = {}
		if #est.vender > 0 then
			partes[#partes + 1] = format(#est.vender == 1 and L["Puedes vender %d cosa por unos %s."] or L["Puedes vender %d cosas por unos %s."], #est.vender, N.Dinero(est.valorVenta, true))
		end
		if #est.conservar > 0 then
			partes[#partes + 1] = N.Plural(#est.conservar, L["%d vale más en la subasta o transformada."], L["%d valen más en la subasta o transformadas."])
		end
		d.texto = table.concat(partes, " ")
	end
	if S.Comercio() then
		d.accion = { texto = L["Ver en Comercio"], alClic = function() N.Abrir("comercio") end }
	end
	return d
end

-- 1.2.8: el oro de esta sesión (Sesion.lua).
local function tarjetaSesion()
	local s = M.Sesion.Datos()
	local d = { icono = "ic-oro", titulo = L["Esta sesión"] }
	if s.ganado <= 0 then
		d.texto = L["Aún no ganas oro en esta sesión. Alfa cuenta lo que ganas desde que entraste al juego."]
	elseif s.porHora > 0 then
		d.texto = format(L["Ganaste %s en %s: unos %s por hora."], N.Dinero(s.ganado, true), N.Duracion(s.segundos), N.Dinero(s.porHora, true))
	else
		d.texto = format(L["Ganaste %s. En un minuto te digo cuánto ganas por hora."], N.Dinero(s.ganado, true))
	end
	if s.gastado > 0 then
		local neto = s.oro >= 0 and ("+" .. N.Dinero(s.oro, true)) or N.Dinero(s.oro, true)
		d.texto = d.texto .. " " .. format(L["Con lo que gastaste: %s."], neto)
	end
	return d
end

-- 1.5.7 (C3): tu siguiente bolsa (Siguiente.lua). Con los datos de Alfa ya a
-- mano, la que te conviene; si aún no están, un botón los pide (nada pesado
-- solo por abrir la página).
local function tarjetaSiguiente()
	local Sg = M.Siguiente
	local AD = rawget(_G, "AlfaDatos")
	if not (Sg and type(AD) == "table" and type(AD.Bolsas) == "function") then return nil end
	local d = { icono = "ic-bolsas", titulo = L["Tu siguiente bolsa"] }
	local ok, r = pcall(Sg.Calcular, false)
	if ok and type(r) == "table" then
		d.texto = Sg.Texto(r)
		d.accion, d.secundaria = Sg.Botones(r.mejor)
		return d
	end
	local t = Sg.Tuyas()
	if t.chica == nil or (AD.Listo and AD.Listo()) then return nil end -- (sin datos o nada que la mejore)
	d.texto = format(L["Tus bolsas: %s. ¿Cuál te da más lugar por menos?"], table.concat(t.tam, ", "))
	d.accion = { texto = L["Buscar mi siguiente bolsa"], icono = "ic-buscar", alClic = function()
		if M.EnCombate() then N.Imprimir(L["Lo hago en cuanto termine la pelea."]) return end
		Sg.Olvidar()
		local okC, rr = pcall(Sg.Calcular, true)
		if not (okC and type(rr) == "table") then N.Imprimir(L["Con tus bolsas de ahora no hay una que te dé más lugar."]) end
		P.Rehacer()
	end }
	return d
end

local function opciones()
	local l = { tarjetaBanco(), tarjetaEspacio(), tarjetaVender(), tarjetaSesion() }
	local sg = tarjetaSiguiente()
	if sg then table.insert(l, 3, sg) end -- (la de la sesión sigue al final: P.Rehacer("sesion") la cambia sola)
	return l
end

---------------------------------------------------------------------------
-- 1.2.9: qué guardar (Guardar.lua)
---------------------------------------------------------------------------

local MAX_GUARDAR = 12

local function iconoDe(id)
	local CI = C_Item
	if CI and CI.GetItemIconByID then
		local t = M.Llamar(CI.GetItemIconByID, id)
		if t then return t end
	end
	return nil
end

local function nombreDe(x)
	if x.link then return x.link end
	local CI = C_Item
	local n = CI and CI.GetItemNameByID and M.Texto(M.Llamar(CI.GetItemNameByID, x.id))
	return n or ("#" .. tostring(x.id))
end

local function bloqueGuardar(padre)
	local b = K.Pila(padre, { espacio = ESP.m })
	b.Seccion = b:Agregar(K.Seccion(b, L["Qué guardar"]))
	local nota = CreateFrame("Frame", nil, b)
	nota.Texto = K.Texto(nota, "nota", "textoSuave")
	nota.Texto:SetPoint("TOPLEFT")
	function nota:Acomodar(ancho) local h = K.Parrafo(self.Texto, ancho, 3) self:SetSize(ancho, h) return h end
	b.Nota = b:Agregar(nota)
	b.Rejilla = b:Agregar(K.Rejilla(b, { min = 300, gap = ESP.s, variante = "compacta" }), { espacio = ESP.s })
	function b:Llenar()
		local Gu = M.Guardar
		local lista = M.Get("queGuardar") ~= false and Gu.Sugerencias() or {}
		local abierto = D.BancoAbierto()
		local enlace
		if #lista > 0 then
			if abierto then
				enlace = { texto = format(L["Al banco (%d)"], #lista), alClic = function() Gu.AlBanco() P.Rehacer() end }
			else
				enlace = { texto = L["Llévame al banco"], alClic = S.LlevarBanco }
			end
		end
		self.Seccion:Set(L["Qué guardar"], { cuenta = #lista > 0 and #lista or nil, enlace = enlace })
		K.Escribir(self.Nota.Texto, abierto and L["Estás con un banquero: «Al banco» los deposita con un clic, o toca uno para guardar solo ese."]
			or L["Esto te sirve más en el banco o con otro de tus personajes (mándaselo por correo). Con un banquero, se guarda con un clic."])
		local tarjetas = {}
		for i = 1, math.min(#lista, MAX_GUARDAR) do
			local x = lista[i]
			local icono = iconoDe(x.id)
			tarjetas[i] = {
				icono = icono or "ic-bolsas", tenir = icono and false or nil,
				titulo = nombreDe(x), texto = x.motivo,
				valor = x.cantidad > 1 and format(L["×%d"], x.cantidad) or nil,
				alClic = abierto and function() Gu.AlBanco({ x }) P.Rehacer() end or nil,
				ayuda = abierto and L["Clic: guardar este en el banco."] or nil,
			}
		end
		self.Rejilla:Llenar(tarjetas)
		K.Mostrar(self, #lista > 0)
	end
	return b
end

---------------------------------------------------------------------------
-- 1.3.0: tus conjuntos de equipo (Conjuntos.lua)
---------------------------------------------------------------------------

local function bloqueConjuntos(padre)
	local b = K.Pila(padre, { espacio = ESP.m })
	b.Seccion = b:Agregar(K.Seccion(b, L["Tus conjuntos de equipo"]))
	local nota = CreateFrame("Frame", nil, b)
	nota.Texto = K.Texto(nota, "nota", "textoSuave")
	nota.Texto:SetPoint("TOPLEFT")
	function nota:Acomodar(ancho) local h = K.Parrafo(self.Texto, ancho, 3) self:SetSize(ancho, h) return h end
	b.Nota = b:Agregar(nota)
	b.Rejilla = b:Agregar(K.Rejilla(b, { min = 260, gap = ESP.s, variante = "compacta" }), { espacio = ESP.s })
	function b:Llenar()
		local Cj = M.Conjuntos
		local on = M.Get("conjuntos") ~= false
		local lista = on and Cj.Lista() or {}
		self.Seccion:Set(L["Tus conjuntos de equipo"], { cuenta = #lista > 0 and #lista or nil,
			enlace = on and { texto = L["Guardar lo que llevas"], alClic = function(boton) Cj.MenuGuardar(boton or self.Seccion) end } or nil })
		K.Escribir(self.Nota.Texto, #lista > 0 and L["Un clic te pone el conjunto (fuera de combate; en combate, al terminar). Lo que esté en el banco no se puede poner."]
			or L["Guarda lo que llevas puesto con un nombre (curar, daño, pesca…) y vuelve a ponértelo con un clic. También desde el botón de tus bolsas."])
		local bolsas = Cj.LeerBolsas() -- 1.3.2: una sola lectura para todos
		local actual = Cj.Puesto(bolsas)
		local tarjetas = {}
		for i, c in ipairs(lista) do
			local _, enBolsas, faltan, total = Cj.Estado(c, bolsas)
			local texto
			if c.n == actual then
				texto = format(L["Lo llevas puesto: %d piezas."], total)
			elseif faltan > 0 then
				texto = format(faltan == 1 and L["%d piezas; falta %d que no está en tus bolsas."] or L["%d piezas; faltan %d que no están en tus bolsas."], total, faltan)
			else
				texto = format(L["%d piezas; %d por cambiar."], total, enBolsas)
			end
			tarjetas[i] = {
				icono = "ic-personaje", titulo = c.n, texto = texto,
				estado = c.n == actual and { texto = L["Puesto"], tono = "exito" } or nil,
				alClic = function() Cj.Poner(c.n) P.Rehacer() end,
				ayuda = L["Clic: ponértelo."],
				secundaria = { texto = L["Olvidar"], alClic = function() Cj.Olvidar(c.n) P.Rehacer() end },
			}
		end
		self.Rejilla:Llenar(tarjetas)
		K.Mostrar(self.Rejilla, #tarjetas > 0)
		K.Mostrar(self, on)
	end
	return b
end

---------------------------------------------------------------------------
-- 1.3.0: buscar en todos tus personajes (Todos.lua)
---------------------------------------------------------------------------

local MAX_TODOS = 12

local function bloqueTodos(padre)
	local b = K.Pila(padre, { espacio = ESP.m })
	b.filtros = {}
	b.Seccion = b:Agregar(K.Seccion(b, L["Buscar en todos tus personajes"]))
	local fila = CreateFrame("Frame", nil, b)
	fila:SetHeight(K.ALTO.control)
	fila.Busca = K.Buscador(fila, { ayuda = L["Nombre, tipo, calidad o nivel"], alCambiar = function(texto)
		b.texto = texto
		P.Rehacer("todos")
	end })
	local function menu(boton, ops, campo)
		local actual = b.filtros[campo]
		if actual == nil then actual = "" end
		K.Menu(boton, ops, actual, function(v)
			if v == "" then v = nil end
			b.filtros[campo] = v
			P.Rehacer("todos")
		end, 200)
	end
	fila.Tipo = K.Boton(fila, L["Tipo"], function(self)
		local ops = { { valor = "", texto = L["Todos los tipos"] } }
		for _, c in ipairs(M.Todos.Tipos()) do ops[#ops + 1] = { valor = c.clave, texto = c.nombre } end
		menu(self, ops, "tipo")
	end, { tipo = "fantasma", tam = "chico", icono = "chevron-down" })
	fila.Calidad = K.Boton(fila, L["Calidad"], function(self)
		local ops = { { valor = "", texto = L["Todas las calidades"] } }
		for q = 0, 5 do
			local nombre = _G["ITEM_QUALITY" .. q .. "_DESC"]
			ops[#ops + 1] = { valor = q, texto = type(nombre) == "string" and nombre or tostring(q) }
		end
		menu(self, ops, "calidad")
	end, { tipo = "fantasma", tam = "chico", icono = "chevron-down" })
	fila.Quien = K.Boton(fila, L["Personaje"], function(self)
		local ops = { { valor = "", texto = L["Todos tus personajes"] } }
		for _, p in ipairs(D.Lista()) do ops[#ops + 1] = { valor = p.clave, texto = tostring(p.r.nombre or p.clave) } end
		menu(self, ops, "clave")
	end, { tipo = "fantasma", tam = "chico", icono = "chevron-down" })
	-- 1.4.3 (53): dónde buscar (los bancos de todos, por ejemplo).
	fila.Donde = K.Boton(fila, L["Dónde"], function(self)
		menu(self, { { valor = "", texto = L["En todas partes"] }, { valor = "banco", texto = L["En los bancos"] },
			{ valor = "bolsas", texto = L["En las bolsas"] }, { valor = "equipo", texto = L["Lo que llevan puesto"] } }, "donde")
	end, { tipo = "fantasma", tam = "chico", icono = "chevron-down" })
	function fila:Acomodar(ancho)
		local x = 0
		for _, w in ipairs({ self.Quien, self.Donde, self.Calidad, self.Tipo }) do
			w:ClearAllPoints()
			w:SetPoint("RIGHT", self, "RIGHT", -x, 0)
			x = x + K.num(w:GetWidth(), 80) + ESP.s
		end
		self.Busca:ClearAllPoints()
		self.Busca:SetPoint("LEFT", self, "LEFT", 0, 0)
		self.Busca:SetPoint("RIGHT", self, "RIGHT", -x, 0)
		self:SetSize(ancho, K.ALTO.control)
		return K.ALTO.control
	end
	b.Fila = b:Agregar(fila)
	local nota = CreateFrame("Frame", nil, b)
	nota.Texto = K.Texto(nota, "nota", "textoSuave")
	nota.Texto:SetPoint("TOPLEFT")
	function nota:Acomodar(ancho) local h = K.Parrafo(self.Texto, ancho, 3) self:SetSize(ancho, h) return h end
	b.Nota = b:Agregar(nota)
	b.Rejilla = b:Agregar(K.Rejilla(b, { min = 300, gap = ESP.s, variante = "compacta" }), { espacio = ESP.s })
	function b:Llenar()
		local on = M.Get("buscarTodos") ~= false
		local Bt = M.Todos
		-- 1.7.9 (58): lo que buscaste en la ventana de Alfa («En tus bolsas y banco», Todos.lua Bt.VerEnPagina). Se
		-- lee aunque el ajuste esté apagado: entonces esta búsqueda sale solo con lo tuyo (como en el buscador) hasta
		-- que borres lo escrito o prendas el ajuste; nunca se queda guardada para después.
		if Bt.pendiente then
			self.texto = Bt.pendiente
			self.Fila.Busca:SetTexto(Bt.pendiente, true)
			Bt.pendiente = nil
			if not on then
				self.soloTuyo = true
				self.filtros.clave = D.Clave()
			end
		end
		if self.soloTuyo and (on or not (self.texto and self.texto ~= "")) then
			if not on then self.filtros.clave = nil end
			self.soloTuyo = nil
		end
		on = on or self.soloTuyo == true
		K.Mostrar(self, on)
		if not on then return end
		local f = self.filtros
		-- Los botones dicen el filtro elegido.
		local tipoNombre = f.tipo and M.Objetos.NOMBRE[f.tipo]
		self.Fila.Tipo:SetTexto(tipoNombre or L["Tipo"])
		local qn = f.calidad ~= nil and _G["ITEM_QUALITY" .. f.calidad .. "_DESC"]
		self.Fila.Calidad:SetTexto(type(qn) == "string" and qn or L["Calidad"])
		local pr = f.clave and D.Personaje(f.clave)
		self.Fila.Quien:SetTexto(pr and tostring(pr.nombre or f.clave) or L["Personaje"])
		local DONDE = { banco = L["En los bancos"], bolsas = L["En las bolsas"], equipo = L["Lo que llevan puesto"] }
		self.Fila.Donde:SetTexto(DONDE[f.donde] or L["Dónde"])
		local res, cuantos = Bt.Buscar(self.texto, { tipo = f.tipo, calidad = f.calidad, clave = f.clave, donde = f.donde })
		self.Seccion:Set(self.soloTuyo and L["En tus bolsas y banco"] or L["Buscar en todos tus personajes"], { cuenta = cuantos > 0 and cuantos or nil })
		local texto
		local hayBusqueda = (self.texto and self.texto ~= "") or f.tipo or f.calidad ~= nil or f.clave or f.donde
		if not hayBusqueda then
			texto = L["Busca un objeto en las bolsas, bancos y equipo de todos tus personajes. Los demás, con lo último que guardó Alfa."]
		elseif cuantos == 0 then
			texto = L["Ninguno de tus personajes lleva algo así."]
		elseif cuantos > MAX_TODOS then
			texto = format(L["%d objetos: estos son los primeros %d. Afina la búsqueda para ver los demás."], cuantos, MAX_TODOS)
		end
		K.Escribir(self.Nota.Texto, texto or "")
		K.Mostrar(self.Nota, texto ~= nil)
		local tarjetas = {}
		for i = 1, math.min(#res, MAX_TODOS) do
			local x = res[i]
			local icono = C_Item and C_Item.GetItemIconByID and M.Llamar(C_Item.GetItemIconByID, x.id)
			tarjetas[i] = {
				icono = icono or "ic-bolsas", tenir = icono and false or nil,
				titulo = x.link or Bt.Nombre(x), texto = Bt.Texto(x),
				valor = x.total > 1 and format(L["×%d"], x.total) or nil,
			}
		end
		self.Rejilla:Llenar(tarjetas)
		K.Mostrar(self.Rejilla, #tarjetas > 0)
	end
	return b
end

---------------------------------------------------------------------------
-- 3. Tus personajes
---------------------------------------------------------------------------

local function textoPersonaje(p, actual)
	local r = p.r
	local partes = {}
	if tonumber(r.nivel) then partes[#partes + 1] = (L["Nivel %d"]):format(r.nivel) end
	if type(r.reino) == "string" then partes[#partes + 1] = r.reino end
	local dinero = (p.clave == actual and M.Num(GetMoney and GetMoney())) or tonumber(r.dinero) or 0
	partes[#partes + 1] = N.Dinero(dinero, true)
	if p.clave ~= actual then partes[#partes + 1] = (L["visto %s"]):format(M.Hace(r.visto)) end
	local objetos, ocupadas, total = D.Resumen(r.bolsas)
	local linea2 = (L["Bolsas: %d objetos en %d de %d casillas"]):format(objetos, ocupadas, total)
	if r.bancoVisto then
		local bo, bocc = D.Resumen(r.banco)
		linea2 = linea2 .. DOT .. (L["Banco: %d objetos en %d casillas (foto: %s)"]):format(bo, bocc, M.Hace(r.bancoVisto))
	else
		linea2 = linea2 .. DOT .. L["Banco: sin foto todavía"]
	end
	return table.concat(partes, DOT) .. "\n" .. linea2
end

-- 1.5.6 (C1, pedido del equipo 7): ¿la ventana ya está abierta en ese personaje? Entonces
-- «Bolsas» y «Banco» la cierran (alternan): antes el clic no hacía nada que se viera.
local function mostrando(f, clave)
	if not (f and f:IsShown()) then return false end
	if clave ~= nil and D.EsActual and D.EsActual(clave) then clave = nil end
	return f.clave == clave
end

local function controlPersonaje(fila)
	local c = CreateFrame("Frame", nil, fila)
	c.Bolsas = K.Boton(c, L["Bolsas"], function()
		local f = V.Ventana("bolsas")
		if mostrando(f, fila.clave) and V.MostrarBolsas then V.MostrarBolsas(false) return end
		V.Ver(f, fila.clave)
	end, { tipo = "secundario", tam = "chico" })
	c.Banco = K.Boton(c, L["Banco"], function()
		local f = V.Ventana("banco")
		if mostrando(f, fila.clave) and V.CerrarBanco then V.CerrarBanco() return end
		V.MostrarBanco(fila.clave)
	end, { tipo = "secundario", tam = "chico" })
	c.Olvidar = K.Boton(c, L["Olvidar"], function()
		local k = fila.clave
		local r = D.Personaje(k)
		if not r then return end
		K.Dialogo({
			titulo = L["¿Olvidar a este personaje?"],
			-- 1.3.1: también sus recetas y su Encantamiento en Comercio (D.Olvidar).
			texto = (L["Alfa borrará lo que guardó de %s: sus bolsas, su banco, su equipo y sus recetas de Comercio. Si vuelves a jugar con él, se guarda de nuevo."]):format(tostring(r.nombre or k)),
			aceptar = L["Olvidar"], peligro = true,
			alAceptar = function()
				D.Olvidar(k)
				P.Rehacer()
			end,
		})
	end, { tipo = "peligro", tam = "chico" })
	function c:SetActivo(on) self:SetAlpha(on == false and 0.45 or 1) end
	function c:Poner(propio)
		self.Olvidar:SetShown(not propio)
		local x = 0
		for _, b in ipairs({ self.Olvidar, self.Banco, self.Bolsas }) do
			if b:IsShown() then
				b:ClearAllPoints()
				b:SetPoint("RIGHT", self, "RIGHT", -x, 0)
				x = x + b:AnchoNatural() + ESP.s
			end
		end
		self:SetSize(max(1, x - ESP.s), K.ALTO.botonChico)
	end
	c:Poner(false)
	return c
end

local function bloquePersonajes(padre)
	local b = CreateFrame("Frame", nil, padre)
	b.Seccion = K.Seccion(b, L["Tus personajes"])
	b.Panel = CreateFrame("Frame", nil, b)
	b.Panel.caja = K.Caja(b.Panel, { fondo = "panel", borde = "linea", corte = K.CORTE.panel })
	b.filas, b.lineas = {}, {}
	b.Cuenta = K.FilaAjuste(b.Panel, {
		titulo = L["Dinero de toda la cuenta"], texto = L["La suma de lo que guardó Alfa de cada personaje (el tuyo, al día)."],
		control = function(fila)
			local c = CreateFrame("Frame", nil, fila)
			c.Texto = K.Texto(c, "numero", "texto")
			c.Texto:SetPoint("RIGHT", c, "RIGHT", 0, 0)
			c:SetSize(120, K.ALTO.botonChico)
			function c:SetActivo() end
			fila.Valor = c
			return c
		end,
	})
	b.Vacio = K.Vacio(b, { lobo = "dormido", titulo = L["Aún no hay personajes guardados"], texto = L["Juega con cada personaje una vez y Alfa recordará sus bolsas y su banco."] })
	function b:Llenar()
		local lista = D.Lista()
		self.lista = lista
		self.Seccion:Set(L["Tus personajes"], { cuenta = #lista > 0 and #lista or nil })
		K.Escribir(self.Cuenta.Valor.Texto, N.Dinero(D.DineroCuenta(), true))
		self.Cuenta.Valor:SetWidth(K.AnchoTexto(self.Cuenta.Valor.Texto) + 2)
		local actual = D.Clave()
		for i, p in ipairs(lista) do
			local f = self.filas[i]
			if not f then
				f = K.FilaAjuste(self.Panel, { titulo = "", texto = "", control = controlPersonaje })
				self.filas[i] = f
			end
			f.clave = p.clave
			local cr, cg, cb = M.ColorClase(p.r.clase)
			local nombre = M.Pintado(p.r.nombre or p.clave, cr, cg, cb)
			if p.clave == actual then nombre = nombre .. "  " .. K.Tenir("textoTenue", L["(tú)"]) end
			-- 1.3.8: los de la otra facción van al final y marcados.
			if p.otraFaccion then nombre = nombre .. "  " .. K.Tenir("textoTenue", "(" .. (p.r.faccion == "Alliance" and L["Alianza"] or L["Horda"]) .. ")") end
			f.alfaDatos.titulo, f.alfaDatos.texto = nombre, textoPersonaje(p, actual)
			f.Control:Poner(p.clave == actual)
			f:Refrescar()
			f:Show()
		end
		for i = #lista + 1, #self.filas do self.filas[i]:Hide() end
		self.Cuenta:SetShown(#lista > 1)
		K.Mostrar(self.Vacio, #lista == 0)
	end
	function b:Acomodar(ancho)
		self.Seccion:ClearAllPoints()
		self.Seccion:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
		self.Seccion:SetWidth(ancho)
		local y = self.Seccion:Acomodar(ancho) + ESP.s
		local filas = {}
		if self.Cuenta:IsShown() then filas[#filas + 1] = self.Cuenta end
		for i = 1, #(self.lista or {}) do filas[#filas + 1] = self.filas[i] end
		if #filas == 0 then
			self.Panel:Hide()
			local vh = self.Vacio:Acomodar(ancho)
			self.Vacio:ClearAllPoints()
			self.Vacio:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(y + ESP.base))
			y = y + ESP.base + vh
			self:SetSize(ancho, y)
			return y
		end
		self.Panel:Show()
		local py = 0
		for i, f in ipairs(filas) do
			if i > 1 then
				local ln = self.lineas[i - 1] or K.Linea(self.Panel, "linea")
				self.lineas[i - 1] = ln
				ln:ClearAllPoints()
				ln:SetPoint("TOPLEFT", self.Panel, "TOPLEFT", ESP.base, -py)
				ln:SetPoint("TOPRIGHT", self.Panel, "TOPRIGHT", -ESP.base, -py)
				ln:Show()
			end
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", self.Panel, "TOPLEFT", 0, -py)
			py = py + f:Acomodar(ancho)
		end
		for i = #filas, #self.lineas do self.lineas[i]:Hide() end
		self.Panel:ClearAllPoints()
		self.Panel:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -y)
		self.Panel:SetSize(ancho, max(1, py))
		y = y + py
		self:SetSize(ancho, y)
		return y
	end
	return b
end

---------------------------------------------------------------------------
-- 4. Los ajustes
---------------------------------------------------------------------------

local function ruta(clave) return M.ID .. "." .. clave end

local function interruptor(clave)
	return function(fila) return K.Interruptor(fila, { clave = ruta(clave) }) end
end

local function deslizador(clave, a, b, formato)
	return function(fila)
		local d = K.Deslizador(fila, { min = a, max = b, paso = 1, clave = ruta(clave), formato = formato })
		d.alfaAnchoFila = 220
		return d
	end
end

local function siempre(clave) return function() return M.Get(clave) and true or false end end

local function grupos(padre)
	local ventana = K.GrupoAjustes(padre, { titulo = L["La ventana"] })
	ventana:Fila({ titulo = L["Vista"], texto = L["Todo junto muestra cada casilla en su lugar; por categorías agrupa equipo, consumibles, misiones y materiales; por bolsa pone cada bolsa en su bloque."],
		control = function(fila)
			local seg = K.Segmentos(fila, { estilo = "segmentos", valor = M.Vista(), opciones = {
				{ valor = "una", texto = L["Todo junto"] },
				{ valor = "categorias", texto = L["Categorías"] },
				{ valor = "bolsa", texto = L["Por bolsa"] },
				{ valor = "uso", texto = L["Por uso"] },
			}, alCambiar = function(v) M.Set("vista", v) end })
			function seg:Leer() self:SetValor(M.Vista()) end
			function seg:SetActivo(on) self:SetAlpha(on == false and 0.45 or 1) end
			return seg
		end })
	ventana:Fila({ titulo = L["Tamaño de las casillas"], texto = L["Qué tan grande se ve cada casilla."],
		control = deslizador("tamIcono", 28, 48, function(v) return floor(v + 0.5) .. " px" end) })
	ventana:Fila({ titulo = L["Columnas"], texto = L["Cuántas casillas caben en cada fila."],
		control = deslizador("columnas", 6, 20, function(v) return tostring(floor(v + 0.5)) end) })
	ventana:Fila({ titulo = L["Barra de tus bolsas"], control = interruptor("barra"),
		texto = L["Arriba de la ventana, cada bolsa equipada con su espacio: pasa el ratón para resaltar lo que lleva y arrastra otra bolsa para cambiarla."] })
	ventana:Fila({ titulo = L["Mostrar el llavero"], control = interruptor("llavero"), texto = L["Tus llaves junto a tus bolsas."] })

	local juego = K.GrupoAjustes(padre, { titulo = L["En lugar de las del juego"] })
	juego:Fila({ titulo = L["Usar las bolsas de Alfa"], control = interruptor("reemplazar"),
		texto = L["La B, Mayús+B, la tecla de cada bolsa y los comerciantes abren la ventana de Alfa. Apágalo para volver a las del juego."] })
	juego:Fila({ titulo = L["Usar el banco de Alfa"], control = interruptor("banco"), hija = true, activa = siempre("reemplazar"),
		texto = L["Al hablar con un banquero se abre el banco de Alfa, con depositar rápido. La primera visita de cada personaje muestra el del juego: así recibe su primera pestaña."] })

	local ordenar = K.GrupoAjustes(padre, { titulo = L["Ordenar"] })
	ordenar:Fila({ titulo = L["Botón Ordenar"], control = interruptor("ordenar"), texto = L["Junta los montones y acomoda tus objetos con un clic."] })
	ordenar:Fila({ titulo = L["Ordenar de derecha a izquierda"], control = interruptor("ordenarInverso"), hija = true, activa = siempre("ordenar"),
		texto = L["Los objetos se juntan al final de tus bolsas en lugar de al principio."] })
	-- 1.3.9: tu orden y el candado (Ordenar.lua).
	ordenar:Fila({ titulo = L["Cómo ordenar"], hija = true, activa = siempre("ordenar"),
		texto = L["Como el juego, o el orden de Alfa: por tipo (equipo, consumibles, materiales… y la chatarra al final), por calidad o por nombre."],
		control = function(fila)
			return K.Desplegable(fila, { ancho = 170, opciones = {
				{ valor = "juego", texto = L["Como el juego"] },
				{ valor = "tipo", texto = L["Por tipo"] },
				{ valor = "calidad", texto = L["Por calidad"] },
				{ valor = "nombre", texto = L["Por nombre"] },
			}, get = function() return M.Get("ordenarModo") or "juego" end, set = function(v) M.Set("ordenarModo", v) end })
		end })
	ordenar:Fila({ titulo = L["No mover lo que tiene candado"], control = interruptor("ordenarCandado"), hija = true, activa = siempre("ordenar"),
		texto = L["Al ordenar, lo que tiene candado se queda en su casilla y lo demás se acomoda alrededor."] })

	-- 1.5.7 (P1): un solo aviso, un solo umbral y el botón de Comodidades como
	-- su mano (de 5 ajustes a 3; el botón es qol.bagSpace, el mismo de Comodidades).
	local lleno = K.GrupoAjustes(padre, { titulo = L["Cuando se llenan"] })
	lleno:Fila({ titulo = L["Avisarme cuando se llenen"], control = interruptor("avisoLleno"),
		texto = L["Al quedar pocas casillas, un aviso con lo primero que puedes soltar y una franja en tus bolsas con qué vender, qué conservar y a qué comerciante ir."] })
	-- El valor va solo ("4"): el título ya dice qué cuenta y cabe en su caja.
	lleno:Fila({ titulo = L["Avisar cuando queden"], control = deslizador("avisoLibres", 1, 10, function(v)
		return tostring(floor(v + 0.5))
	end), hija = true, activa = siempre("avisoLleno"), texto = L["Cuántas casillas libres quedan cuando Alfa te avisa (y sale el botón para hacer lugar)."] })
	if M.Comodidades() or N.AjusteDeFabrica("qol.bagSpace") ~= nil then
		lleno:Fila({ titulo = L["Con el botón para hacer lugar"], control = function(fila) return K.Interruptor(fila, { clave = "qol.bagSpace" }) end,
			hija = true, activa = siempre("avisoLleno"),
			texto = L["Junto al aviso, un botón con lo mismo que nombra el aviso para tirarlo con dos clics. Puedes ponerle tecla."] })
	end

	-- 1.2.9
	local equipo = K.GrupoAjustes(padre, { titulo = L["Equipo y banco"] })
	-- 1.5.7 (P3): un solo interruptor para «Ponte esto», el de Comodidades (qol.wearOffer).
	if N.AjusteDeFabrica("qol.wearOffer") ~= nil then
		equipo:Fila({ titulo = L["«Ponte esto» con el equipo mejor"], control = function(fila) return K.Interruptor(fila, { clave = "qol.wearOffer" }) end,
			texto = L["Cuando te llega equipo mejor que lo que llevas puesto, un aviso con un botón para ponértelo (solo con tu clic y fuera de combate)."] })
	end
	equipo:Fila({ titulo = L["Sugerir qué guardar"], control = interruptor("queGuardar"),
		texto = L["En esta página, lo que te sirve más en el banco o con otro personaje: materiales de sus recetas, lo que piden sus misiones y equipo que tu clase no usa."] })
	-- 1.3.0
	equipo:Fila({ titulo = L["Conjuntos de equipo"], control = interruptor("conjuntos"),
		texto = L["Guarda lo que llevas puesto con un nombre (curar, daño, pesca…) y póntelo con un clic, fuera de combate."] })
	-- 1.3.7
	equipo:Fila({ titulo = L["Botones de tus conjuntos"], control = interruptor("barraConjuntos"), hija = true, activa = siempre("conjuntos"),
		texto = L["Junto a la ventana de tu personaje, un botón por conjunto. En combate te cambia las armas al momento y lo demás al terminar. Clic derecho: ponértelo al salir de cada combate."] })
	equipo:Fila({ titulo = L["Nivel y durabilidad en tu personaje"], control = interruptor("nivelPersonaje"),
		texto = L["En la ventana de tu personaje y al inspeccionar a alguien: el nivel de objeto de cada pieza y, si se está gastando, cuánto le queda."] })
	equipo:Fila({ titulo = L["Comparar con lo que llevas"], control = interruptor("comparar"),
		texto = L["En el cuadro de cada pieza de equipo: lo que ganas y lo que pierdes contra lo que llevas puesto, con números."] })
	equipo:Fila({ titulo = L["Buscar en todos tus personajes"], control = interruptor("buscarTodos"),
		texto = L["En esta página, un buscador por las bolsas, bancos y equipo de todos tus personajes, con filtros de tipo, calidad y personaje."] })
	equipo:Fila({ titulo = L["Botón «Acomodar»"], control = interruptor("acomodar"),
		texto = L["En tus bolsas: con un comerciante vende tu chatarra; con un banquero guarda tus materiales. Con tu clic."] })

	-- 1.3.8: el candado de objetos (Candado.lua).
	local candado = K.GrupoAjustes(padre, { titulo = L["Candado de objetos"] })
	-- 1.3.9 (los ajustes de «Separar» y «Lo que me sobra» van con los del candado: lo respetan)
	candado:Fila({ titulo = L["Candado de objetos"], control = interruptor("candado"),
		texto = L["Alt+clic derecho sobre un objeto de tus bolsas le pone o le quita el candado. Con candado no se borra, no se vende y nada de Alfa lo toca."] })
	candado:Fila({ titulo = L["Candado automático"], control = interruptor("candadoAuto"), hija = true, activa = siempre("candado"),
		texto = L["Sin que hagas nada: lo épico y legendario, lo de misiones, tu piedra de hogar, lo de tus conjuntos de equipo, tus herramientas de oficio (caña, pico, martillo, cuchillo) y lo que te lleva de viaje."] })
	candado:Fila({ titulo = L["Candados para toda la cuenta"], control = interruptor("candadoCuenta"), hija = true, activa = siempre("candado"),
		texto = L["Los candados que pongas valen también para tus otros personajes. Apagado, cada personaje tiene los suyos."] })
	candado:Fila({ titulo = L["«Separar»: lo épico con candado a la subasta"], control = interruptor("separarEpicos"),
		texto = L["Con «Separar», lo épico que tiene candado también sale con el martillo si vale más en la subasta. El candado sigue: no se vende ni se borra."] })
	candado:Fila({ titulo = L["Botón «Lo que me sobra»"], control = interruptor("sobra"),
		texto = L["En tus bolsas: lo que te sobra para venderlo de un clic con un comerciante o mandárselo a otro de tus personajes desde el buzón. Nunca toca lo que tiene candado."] })

	local marcas = K.GrupoAjustes(padre, { titulo = L["Marcas sobre cada objeto"] })
	marcas:Fila({ titulo = L["Nivel de objeto"], control = interruptor("marcaNivel"), texto = L["El número abajo a la izquierda de cada pieza de equipo."] })
	marcas:Fila({ titulo = L["Borde de calidad"], control = interruptor("marcaCalidad"), texto = L["Un borde del color de la calidad: verde, azul, morado…"] })
	marcas:Fila({ titulo = L["Chatarra"], control = interruptor("marcaChatarra"), texto = L["Una moneda sobre lo gris y lo que marcaste como chatarra."] })
	marcas:Fila({ titulo = L["Objetos nuevos"], control = interruptor("marcaNuevos"), texto = L["Brillan los objetos que acabas de conseguir, hasta que cierras las bolsas."] })
	marcas:Fila({ titulo = L["Flecha de mejora"], control = interruptor("marcaMejora"), texto = L["Una flecha verde en el equipo que es mejor que lo que llevas puesto, según tu clase y nivel."] })
	marcas:Fila({ titulo = L["Atajos a lo nuevo y a tus mejoras"], control = interruptor("atajos"), texto = L["En la búsqueda de tus bolsas, «3 nuevos» y «1 mejora»: un clic resalta solo eso."] })
	-- Un solo selector para los dos ajustes (brilloMision manda sobre marcaMision,
	-- Botones.lua); lee lo que ya tienes y solo cambia lo que eliges.
	marcas:Fila({ titulo = L["Objetos de misión"],
		texto = L["Brillo: un borde dorado que late y una insignia «!» (llena si el objeto empieza una misión). Marco fijo: el marco dorado del juego. Nada: sin marca."],
		control = function(fila)
			local function actual()
				if M.Get("brilloMision") then return "brillo" end
				return M.Get("marcaMision") and "marco" or "nada"
			end
			local seg = K.Segmentos(fila, { estilo = "segmentos", valor = actual(), opciones = {
				{ valor = "brillo", texto = L["Brillo"] },
				{ valor = "marco", texto = L["Marco fijo"] },
				{ valor = "nada", texto = L["Nada"] },
			}, alCambiar = function(v)
				if v == "brillo" then
					M.Set("brilloMision", true)
				else
					M.Set("brilloMision", false)
					M.Set("marcaMision", v == "marco")
				end
			end })
			function seg:Leer() self:SetValor(actual()) end
			function seg:SetActivo(on) self:SetAlpha(on == false and 0.45 or 1) end
			return seg
		end })
	marcas:Fila({ titulo = L["Cuántos tienes, en el cuadro de cada objeto"], control = interruptor("cuadroConteo"),
		texto = L["Al pasar el ratón por un objeto: «Tienes 12 (Lobato: 7 en bolsas, Alt: 5 en banco)», con todos tus personajes."] })
	return { ventana, juego, ordenar, lleno, equipo, candado, marcas }
end

---------------------------------------------------------------------------
-- La página
---------------------------------------------------------------------------

function M.ConstruirPagina(view)
	local ui = {}
	local t = K.Tablero(view, { margen = N.MargenPagina(), accion = "estado", tituloOpciones = L["Tu banco y lo que llevas"], min = 240 })
	ui.conjuntos = t:AgregarBloque(bloqueConjuntos(t.Extra))
	ui.todos = t:AgregarBloque(bloqueTodos(t.Extra))
	ui.guardar = t:AgregarBloque(bloqueGuardar(t.Extra))
	ui.personajes = t:AgregarBloque(bloquePersonajes(t.Extra))
	ui.ajustes = grupos(t.Extra)
	for i, g in ipairs(ui.ajustes) do t:AgregarBloque(g, { espacio = i == 1 and ESP.xl or ESP.l }) end
	local cartas -- las tarjetas de arriba (1.3.2: con el oro, solo cambia la de la sesión)
	K.EnPagina(view, t, function()
		-- 1.3.2: P.parcial dice qué bloques cambiaron (P.Rehacer("sesion"), ...);
		-- sin él (al abrir la página, un ajuste, un clic) se llena todo.
		local s = P.parcial
		P.parcial = nil
		local todo = s == nil
		if todo or s.estado then t:SetAccion(estado()) end
		N.Respiro() -- (1.7.9, 19: armada de antemano, esto y lo de abajo eran un solo bloque de 15 ms en el banco)
		if todo or s.opciones or not cartas then
			cartas = opciones()
			N.Respiro()
		elseif s.sesion then
			cartas[#cartas] = tarjetaSesion()
		end
		if todo or s.opciones or s.sesion then t:SetOpciones(cartas, L["Tu banco y lo que llevas"]) end
		-- Una sola lectura de tus bolsas para todos los conjuntos de este cuadro.
		if todo or s.conjuntos then ui.conjuntos:Llenar() end
		if todo or s.todos then ui.todos:Llenar() end
		if todo or s.guardar then ui.guardar:Llenar() end
		if todo or s.personajes then ui.personajes:Llenar() end
		if todo then for _, g in ipairs(ui.ajustes) do g:Refrescar() end end
	end)
	P.view = view
end

-- 1.3.2: qué bloques toca cada cambio (sin nombre: toda la página).
P.BLOQUES = {
	sesion = { sesion = true },
	datos = { estado = true, opciones = true, conjuntos = true, todos = true, guardar = true, personajes = true },
	sugerencias = { estado = true, opciones = true, guardar = true },
	compra = { estado = true, opciones = true },
	conjuntos = { conjuntos = true },
	todos = { todos = true },
	banco = { estado = true, opciones = true, guardar = true, personajes = true },
}

-- La página otra vez, si está a la vista (datos nuevos, un ajuste...).
-- que: un nombre de P.BLOQUES (solo esos bloques) o nil (todo).
local pendiente = false
local sucios         -- { bloque = true } | false (todo) | nil (nada pedido)
function P.Rehacer(que)
	local b = type(que) == "string" and P.BLOQUES[que]
	if not b then
		sucios = false
	elseif sucios ~= false then
		sucios = sucios or {}
		for k in pairs(b) do sucios[k] = true end
	end
	if pendiente then return end
	pendiente = true
	M.Luego(0.3, function()
		pendiente = false
		local s = sucios
		sucios = nil
		if not P.view then return end
		P.parcial = s or nil
		N.RehacerPagina(P.view)
		P.parcial = nil
	end)
end

local function por(que) return function() P.Rehacer(que) end end
M.Escuchar("DATOS", por("datos"))
M.Escuchar("COMPRA", por("compra"))
M.Escuchar("SUGERENCIAS", por("sugerencias"))
M.Escuchar("SESION", por("sesion"))
M.Escuchar("CONJUNTOS", por("conjuntos"))
M.Escuchar("LOTE", function(nombre) if nombre == "depositar" and not M.Lotes.Activo("depositar") then P.Rehacer("banco") end end)
N.Evento("BANKFRAME_OPENED", por("banco"))
N.Evento("BANKFRAME_CLOSED", por("banco"))
N.Escuchar("SETTING_CHANGED", function(r)
	if type(r) == "string" and (r == "" or r == M.ID or r:sub(1, #M.ID + 1) == M.ID .. ".") then P.Rehacer() end
end)
