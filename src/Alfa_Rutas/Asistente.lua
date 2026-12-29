-- Alfa - Rutas: el asistente "¿Qué quieres hacer?" (toxic3000 / La Jauría). GPL-3.0.
--
-- Dos clics y estás en marcha:
--   1. eliges tu camino: Subir de nivel, Profesiones, Hacer oro, Mazmorras o
--      Mi propio plan (Planes.lua: uno nuevo, una plantilla o uno tuyo);
--   2. eliges cómo: la opción recomendada en grande (la guía para tu nivel y
--      tu zona, tu plan de misiones si tienes muchas listas, la ruta de
--      Alfa...) y las demás en tarjetas. Un clic la pone en marcha.
-- AlfaRuta.Asistente(camino) abre directo en el paso 2 de ese camino.

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K
local As = {}
M.Asistente = As

local ipairs, type, format, min = ipairs, type, string.format, math.min

local v, asis
local est = { camino = nil }

local function AG() return M.Guia end

local CAMINOS = {
	{ clave = "nivel", icono = "ic-nivel", tono = "exito", titulo = L["Subir de nivel"], texto = L["Una guía para tu nivel y tu zona, o tu propia ruta de misiones."] },
	{ clave = "profesiones", icono = "ic-oficios", tono = "aviso", titulo = L["Profesiones"], texto = L["Sube tu profesión o junta sus materiales donde más hay."] },
	{ clave = "oro", icono = "ic-oro", tono = "oro", titulo = L["Hacer oro"], texto = L["Misiones que dejan dinero y materiales que se venden bien."] },
	{ clave = "mazmorras", icono = "ic-mazmorra", tono = "mazmorra", titulo = L["Mazmorras"], texto = L["La mazmorra para tu nivel, sus misiones y cómo llegar."] },
	{ clave = "planes", icono = "ic-lista", tono = "acento", titulo = L["Mi propio plan"], texto = L["Tus metas en tu orden: un objeto, oro, una profesión, un lugar…"] },
}

local function cerrar() if v then v:Cerrar() end end

-- Hace la opción y cierra el asistente.
local function hacer(fn)
	return function()
		cerrar()
		K.Llamar(fn)
	end
end

local function rutaDePlantilla(clave)
	return function()
		local r = M.DesdePlantilla(clave, { seguira = true })
		if r and M.Seguir then M.Seguir(r) end
	end
end

-- Las guías de una categoría para tu personaje, las sugeridas primero.
local function guiasDe(cat, cuantas)
	local Gu = AG()
	if not (Gu and Gu.Lista) then return {} end
	local out = {}
	for _, f in ipairs(Gu.Lista({ paraMi = true })) do
		local g = M.Guias.Info(f.id)
		if g and g.category == cat then out[#out + 1] = g end
	end
	return out
end

---------------------------------------------------------------------------
-- 1.5.5 (PL20, equipo H1): tu oficio en su tope. Antes decía siempre «toca ir con el
-- instructor», pero Cocina, Primeros auxilios y Pesca suben Experto con un libro y Artesano
-- con una misión, y algún instructor está dentro de una mazmorra. Ahora dice cómo: de lo
-- que arma la guía de ese oficio (OficiosGuia.Ctx: sus `trenes`, con los datos de Alfa ya
-- cargados; nunca los carga ni corre en combate) o, sin los datos, la regla clásica.
--   As.TopeOficio(linea[, rango, tope]) -> { linea, rango, nombre, tope, nivel, como, donde? } | nil
--       (rango, tope: tu habilidad y tu tope si ya los tienes; si no, del juego)
--       como: "instructor" | "libro" | "mision" | "mazmorra" | "nivel" (te falta nivel)
--   As.TextoTope(t, oficio?) -> «Llegaste a tu tope (150): el rango Experto se aprende con un
--       libro.»; con `oficio` (su nombre): «Cocina en su tope (150): …» (la ficha)
-- AlfaRuta.TopeOficio(linea, oficio) -> texto, t | nil (Contrato.lua)
---------------------------------------------------------------------------
local PESCA = 356
-- (sin los datos: los rangos que no enseña un instructor en el juego clásico)
local COMO_CLASICO = {
	[185] = { [3] = "libro", [4] = "mision" }, -- Cocina
	[129] = { [3] = "libro", [4] = "mision" }, -- Primeros auxilios
	[PESCA] = { [3] = "libro", [4] = "mision" }, -- Pesca
}
As.COMO_CLASICO = COMO_CLASICO
local topes = {} -- clave -> t (en la sesión: Of.Ctx recorre las recetas y quizá las misiones)

local function datosListos()
	if InCombatLockdown and InCombatLockdown() then return false end
	local AD = rawget(_G, "AlfaDatos")
	return type(AD) == "table" and AD.Listo and AD.Listo() and AD.ObjetosListos and AD.ObjetosListos() and true or false
end

local function miNivel()
	local n = UnitLevel and N.LeerNumero and N.LeerNumero(UnitLevel("player"), nil) or nil
	return n or 60
end

-- 1.9.8: lo mismo sin mirar los datos (la regla clásica): barato, para pintar mientras una tarea averigua (Destrabar.lua).
--   As.TopeSinDatos(linea, rango, tope) -> t | nil        As.TopeOficio(…, ctx): con la guía del oficio ya armada
local function topeDe(linea, r, mx)
	linea = tonumber(linea)
	local Of, D = M.OficiosGuia, M.OficiosDatos
	if not (linea and Of and Of.Habilidad and D and D.RANGOS) then return nil end
	r, mx = tonumber(r), tonumber(mx)
	if not (r and mx) then r, mx = Of.Habilidad(linea) end
	if not (r and mx) or r < mx or mx >= 300 then return nil end
	local sig
	for i, rg in ipairs(D.RANGOS) do
		if rg.tope > mx then sig = i break end
	end
	local rg = sig and D.RANGOS[sig]
	if not rg then return nil end
	local nivel = miNivel()
	local t = { linea = linea, rango = sig, nombre = L[rg.nombre], tope = mx, nivel = rg.nivel }
	t.como = nivel < rg.nivel and "nivel" or COMO_CLASICO[linea] and COMO_CLASICO[linea][sig] or "instructor"
	return t, nivel
end
As.TopeSinDatos = topeDe

function As.TopeOficio(linea, r, mx, listo)
	local t, nivel = topeDe(linea, r, mx)
	if not t then return nil end
	linea, mx = t.linea, t.tope
	local Of, D, sig = M.OficiosGuia, M.OficiosDatos, t.rango
	local conDatos = D.OFICIOS and D.OFICIOS[linea] ~= nil and datosListos()
	local clave = format("%d:%d:%d:%s", linea, mx, nivel, conDatos and "d" or "c")
	if topes[clave] then return topes[clave] end
	if t.como ~= "nivel" then
		if conDatos and Of.Ctx then
			local ok, ctx = true, listo
			if not ctx then ok, ctx = pcall(Of.Ctx, linea) end
			local tren = ok and type(ctx) == "table" and type(ctx.trenes) == "table" and ctx.trenes[sig] or nil
			if type(tren) == "table" then
				if tren.libro then t.como = "libro"
				elseif tren.mision then t.como = "mision"
				elseif tren.dentro then
					t.como = "mazmorra"
					t.donde = M.Zona(tren.dentro.map)
				else t.como = "instructor" end
			end
		end
		-- (Pesca: las bases ponen a un instructor de Artesano que solo viene de una de
		-- ellas; la guía de Pesca va por la misión, para las dos facciones: decir lo mismo)
		if linea == PESCA and COMO_CLASICO[PESCA][sig] then t.como = COMO_CLASICO[PESCA][sig] end
	end
	topes[clave] = t
	return t
end

function As.TextoTope(t, oficio)
	if type(t) ~= "table" then return nil end
	local como
	if t.como == "nivel" then como = format(L["el rango %s pide nivel %d."], t.nombre, t.nivel)
	elseif t.como == "libro" then como = format(L["el rango %s se aprende con un libro."], t.nombre)
	elseif t.como == "mision" then como = format(L["el rango %s se aprende con una misión."], t.nombre)
	elseif t.como == "mazmorra" and t.donde then como = format(L["quien enseña el rango %s está dentro de una mazmorra, en %s."], t.nombre, t.donde)
	else como = format(L["aprende el rango %s con un instructor."], t.nombre) end
	if type(oficio) == "string" and oficio ~= "" then return format(L["%s en su tope (%d): %s"], oficio, t.tope, como) end
	return format(L["Llegaste a tu tope (%d): %s"], t.tope, como)
end

local function tarjetaGuia(g, sobre)
	local lugar = g.zoneName
	local lv = M.Guias.Niveles(g.minLevel, g.maxLevel)
	local ins = {}
	if lv then ins[#ins + 1] = { format(L["Nivel %s"], lv), "neutro" } end
	return { icono = "ic-guia", titulo = g.title or g.id, texto = lugar or g.pitch, sobre = sobre, insignias = ins,
		alClic = hacer(function() M.Biblioteca.Seguir(g.id) end) }
end

-- Las opciones de cada camino: la primera es la recomendada.
local function opciones(camino)
	local out = {}
	local listas = M.Cerrar.ListasAhora()
	if camino == "nivel" then
		local Gu = AG()
		local s = Gu and Gu.Sugerencias and Gu.Sugerencias(1)
		local g = s and s[1] and M.Guias.Info(s[1].id)
		if listas >= M.Vuelta.MIN then
			out[#out + 1] = { icono = "ic-misiones", tono = "exito", titulo = format(L["Entrega tus %d misiones listas"], listas),
				texto = L["Primero cobra lo que ya hiciste: una ruta por el camino más corto, junta por PNJ."],
				accion = { texto = L["Armar la ruta"], icono = "ic-seguir" }, alClic = hacer(function() M.EntregarListas() end) }
		end
		if g then
			local t = tarjetaGuia(g)
			t.texto = g.pitch or L["La guía que mejor te queda por tu nivel y donde estás."]
			t.accion = { texto = L["Seguir esta guía"], icono = "ic-seguir" }
			out[#out + 1] = t
		end
		out[#out + 1] = { icono = "ic-ruta", tono = "acento", titulo = L["Mi ruta: subir rápido"], texto = L["Alfa elige las misiones que más XP dan cerca de ti, en tres tandas."],
			alClic = hacer(rutaDePlantilla("rapido")) }
		out[#out + 1] = { icono = "ic-misiones", tono = "acento", titulo = L["Misiones cerca"], texto = L["Toma las mejores misiones de por aquí y después ciérralas juntas."],
			alClic = hacer(function() M.Recoger.Ahora() end) }
		out[#out + 1] = { icono = "ic-guia", tono = "neutro", titulo = L["Ver todas las guías"], texto = L["Elige tú la zona."],
			alClic = hacer(function() M.Biblioteca.Abrir() end) }
	elseif camino == "profesiones" then
		-- 1.3.9 (oficios): primero tus oficios, cada uno con su guía de Alfa por
		-- tramos (OficiosGuia: armada para ti al abrirla); sin oficio, los que
		-- puedes aprender. Después, juntar materiales y la Biblioteca.
		local Og = M.OficiosGuia
		local mios = Og and Og.Mios() or {}
		for _, x in ipairs(mios) do
			if #out >= 4 then break end
			local linea = x.linea
			local ins = { { format(L["%d de %d"], x.rank, x.max), x.rank >= x.max and x.max < 300 and "aviso" or "neutro" } }
			-- (1.5.5, PL20: con tu tope lleno, cómo se aprende el rango que sigue)
			local tope = x.rank < 300 and x.rank >= x.max and As.TextoTope(As.TopeOficio(linea)) or nil
			local texto = x.rank >= 300 and L["Al máximo: ya no hay más que subir."]
				or tope
				or (x.rank >= x.max and format(L["Llegaste a tu tope (%d): toca ir con el instructor."], x.max))
				or L["Qué hacer en tu tramo, cuántas, tus materiales y a dónde ir."]
			out[#out + 1] = { icono = "ic-oficios", tono = "aviso", titulo = format(L["Guía de %s"], Og.Nombre(linea)), texto = texto, insignias = ins,
				accion = { texto = L["Seguir mi guía"], icono = "ic-seguir" }, alClic = hacer(function() Og.Abrir(linea) end) }
		end
		if Og and #mios == 0 then
			for _, linea in ipairs(M.OficiosDatos.ORDEN) do
				if #out >= 6 then break end
				out[#out + 1] = { icono = "ic-oficios", tono = "neutro", titulo = format(L["Aprender %s"], Og.Nombre(linea)),
					texto = M.OficiosDatos.OFICIOS[linea].tipo == "juntar" and L["Recolección: juntas en el mundo y vendes o usas."] or L["Fabricación: haces cosas con materiales."],
					alClic = hacer(function() Og.Abrir(linea) end) }
			end
		end
		out[#out + 1] = { icono = "ic-oficios", tono = "aviso", titulo = L["Juntar los materiales de mi profesión"],
			texto = L["Una ruta por los mejores lugares para tu habilidad, con unas misiones de XP en medio."],
			accion = { texto = L["Armar la ruta"], icono = "ic-seguir" }, alClic = hacer(rutaDePlantilla("prof")) }
		out[#out + 1] = { icono = "ic-guia", tono = "neutro", titulo = L["Todas las guías de profesiones"], alClic = hacer(function() M.Biblioteca.Abrir({ categoria = "Professions" }) end) }
	elseif camino == "oro" then
		-- 1.4.3 (Conseguir.lua): «quiero 40 barras», «quiero 100 de oro»: un plan a tu medida.
		if M.VistaConseguir then
			out[#out + 1] = { icono = "ic-lista", tono = "oro", titulo = L["¿Qué quieres conseguir?"],
				texto = L["Escribe qué y cuánto («40 barras de cobre», «100 de oro»): Alfa arma los pasos, te dice dónde según tu zona y compara comprar contra juntar."],
				accion = { texto = L["Armar mi plan"], icono = "ic-seguir" }, alClic = hacer(function() M.VistaConseguir.Abrir() end) }
		end
		out[#out + 1] = { icono = "ic-oro", tono = "oro", titulo = L["Mi ruta: hacer oro"], texto = L["Misiones que dejan dinero y materiales de tu profesión para vender."],
			accion = { texto = L["Armar la ruta"], icono = "ic-seguir" }, alClic = hacer(rutaDePlantilla("oro")) }
		if listas > 0 then
			out[#out + 1] = { icono = "ic-misiones", tono = "exito", titulo = listas == 1 and L["Cobra tu misión lista"] or format(L["Cobra tus %d misiones listas"], listas), texto = L["Su oro y sus recompensas ya son tuyos: solo falta entregarlas."],
				alClic = hacer(function() M.EntregarListas() end) }
		end
		out[#out + 1] = { icono = "ic-oficios", tono = "aviso", titulo = L["Juntar materiales para vender"], texto = L["Lo que tu profesión de recolección junta mejor."],
			alClic = hacer(rutaDePlantilla("prof")) }
		if N.ModuloPorId("comercio") then
			out[#out + 1] = { icono = "ic-comercio", tono = "neutro", titulo = L["Comercio"], texto = L["Precios y qué conviene vender."], alClic = hacer(function() N.Abrir("comercio") end) }
		end
	elseif camino == "mazmorras" then
		-- La de Mazmorras (área D): la recomendada para tu nivel y "Prepárame"
		-- (recoge sus misiones y te lleva a la entrada).
		local AM = AlfaMazmorras
		local reco = AM and AM.Recomendada and AM.Recomendada()
		if reco and reco.key then
			local ins = {}
			local lv = M.Guias.Niveles(reco.min, reco.max)
			if lv then ins[#ins + 1] = { format(L["Nivel %s"], lv), "mazmorra" } end
			if (reco.recoger or 0) > 0 then ins[#ins + 1] = { M.Plural(reco.recoger, L["%d misión para recoger"], L["%d misiones para recoger"]), "acento" } end
			local frase = AM.Frase and AM.Frase(reco.key)
			out[#out + 1] = { icono = "ic-mazmorra", tono = "mazmorra", titulo = reco.nombre or L["La mazmorra para mi nivel"],
				texto = frase or reco.zona or L["Sus jefes, su botín, sus misiones y cómo llegar."], insignias = ins,
				accion = { texto = L["Prepárame"], icono = "ic-seguir" }, alClic = hacer(function() AM.Preparar(reco.key) end) }
			out[#out + 1] = { icono = "ic-mazmorra", tono = "neutro", titulo = format(L["Ver %s"], reco.nombre or ""), texto = L["Sus jefes, su botín, sus misiones y cómo llegar."],
				alClic = hacer(function() AM.Abrir(reco.key) end) }
			out[#out + 1] = { icono = "ic-mazmorra", tono = "neutro", titulo = L["Todas las mazmorras"], texto = L["La lista por nivel y tu progreso."],
				alClic = hacer(function() AM.Abrir() end) }
		else
			out[#out + 1] = { icono = "ic-mazmorra", tono = "mazmorra", titulo = L["La mazmorra para mi nivel"], texto = L["Sus jefes, su botín, sus misiones y cómo llegar."],
				accion = { texto = L["Abrir Mazmorras"], icono = "ic-seguir" }, alClic = hacer(function()
					if AM and AM.Abrir then AM.Abrir() elseif N.Emitir then N.Emitir("SHOW_DUNGEON") end
				end) }
		end
		out[#out + 1] = { icono = "ic-misiones", tono = "acento", titulo = L["Terminar mis misiones antes"], texto = L["Entra con el registro limpio: entrega lo que ya tienes."],
			alClic = hacer(function() M.Cerrar.Ahora("listas") end) }
	elseif camino == "planes" then
		-- Mis planes (Planes.lua): seguir el tuyo, armar uno o empezar una plantilla.
		local Pl, VP = M.Planes, M.VistaPlanes
		local activo = Pl.Activo()
		if activo then
			local m = Pl.Actual(activo, true)
			out[#out + 1] = { icono = "ic-lista", tono = "acento", titulo = activo.nombre,
				texto = (#activo.metas == 0 and L["Sin metas todavía: ábrelo y agrégale una."]) or (m and format(L["Sigue: %s"], Pl.Titulo(m)))
					or L["Terminado: cumpliste todas sus metas."],
				accion = { texto = L["Ver mi plan"], icono = "ic-seguir" }, alClic = hacer(function() VP.Abrir(activo.id) end) }
		end
		if M.VistaConseguir then
			out[#out + 1] = { icono = "ic-lista", tono = "acento", titulo = L["Conseguir un objeto"],
				texto = L["Dices qué y cuánto; Alfa arma los pasos con dónde juntar, fundir o comprar."],
				alClic = hacer(function() M.VistaConseguir.Abrir() end) }
		end
		out[#out + 1] = { icono = "ic-mas", tono = "acento", titulo = L["Armar un plan nuevo"],
			texto = L["Primero un objeto, luego oro, luego una profesión y al final el banco: tú eliges el orden."],
			accion = { texto = L["Nuevo plan"], icono = "ic-mas" }, alClic = hacer(function() VP.Nuevo() end) }
		for _, p in ipairs(Pl.Ofrecidas()) do -- (1.8.2: sin las que dijiste que no)
			local clave = p.clave
			out[#out + 1] = { icono = p.icono, tono = "neutro", titulo = p.nombre, texto = p.texto,
				alClic = hacer(function()
					local pl = Pl.DesdePlantilla(clave)
					if pl then Pl.Seguir(pl.id) end
				end) }
		end
		for _, pl in ipairs(Pl.Lista()) do
			if not (activo and activo.id == pl.id) and #out < 8 then
				local id = pl.id
				out[#out + 1] = { icono = "ic-lista", tono = "neutro", titulo = pl.nombre, texto = #pl.metas == 1 and L["1 meta"] or format(L["%d metas"], #pl.metas),
					alClic = hacer(function() VP.Abrir(id) end) }
			end
		end
	end
	return out
end
As.Opciones = opciones -- (1.5.5: para el banco)

local function construir()
	v = K.Ventana({ nombre = "AlfaAsistente", titulo = L["¿Qué quieres hacer?"], subtitulo = L["Dos clics y Alfa te lleva"], icono = "ic-lobo", ancho = 780, alto = 600 })
	asis = K.Asistente(v.Cuerpo, { margen = v.margen, textoTerminar = L["Empezar"], pasos = {
		{
			titulo = L["¿Qué quieres hacer hoy?"],
			texto = L["Elige tu camino. Si no sabes, empieza por subir de nivel: Alfa te dice qué conviene."],
			construir = function(pila, a)
				local r = pila:Agregar(K.Rejilla(pila, { min = 300, gap = K.ESP.base }))
				local datos = {}
				for i, c in ipairs(CAMINOS) do
					datos[i] = { icono = c.icono, tono = c.tono, titulo = c.titulo, texto = c.texto,
						alClic = function() est.camino = c.clave a:Siguiente() end }
				end
				r:Llenar(datos)
			end,
			listo = function() return est.camino ~= nil end,
		},
		{
			titulo = L["¿Cómo quieres hacerlo?"],
			texto = L["Arriba, lo que Alfa recomienda. Un clic y empiezas."],
			construir = function(pila)
				pila.reco = pila:Agregar(K.Tarjeta(pila, { variante = "accion" }))
				pila.rej = pila:Agregar(K.Rejilla(pila, { min = 210, gap = K.ESP.base }))
			end,
			alMostrar = function(pila)
				local ops = opciones(est.camino)
				local primera = table.remove(ops, 1)
				if primera then
					primera.sobre = L["Recomendado"]
					local fn = primera.alClic
					primera.accion = primera.accion or { texto = L["Empezar"], icono = "ic-seguir" }
					primera.accion.alClic = fn
					pila.reco:Set(primera)
					pila.primera = fn
				end
				K.Mostrar(pila.reco, primera ~= nil)
				for _, o in ipairs(ops) do o.accion = nil end
				pila.rej:Llenar(ops)
				K.Mostrar(pila.rej, #ops > 0)
			end,
		},
	}, alTerminar = function(a)
		local p = a.pilas and a.pilas[2]
		if p and p.primera then p.primera() end
	end })
	v.alAcomodar = function() if asis then asis:Acomodar(v:AnchoCuerpo(), v:AltoCuerpo()) end end
	v.alAcomodar()
end

-- camino: "nivel" | "profesiones" | "oro" | "mazmorras" | "planes" | nil (empieza en el paso 1)
function As.Abrir(camino)
	if not v then construir() end
	local valido = false
	for _, c in ipairs(CAMINOS) do if c.clave == camino then valido = true end end
	est.camino = valido and camino or nil
	v:Abrir()
	asis:Ir(valido and 2 or 1)
	asis:Acomodar(v:AnchoCuerpo(), v:AltoCuerpo())
end

function As.Visible() return v ~= nil and v:IsShown() end
