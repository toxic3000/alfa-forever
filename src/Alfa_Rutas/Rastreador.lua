-- Alfa - Rutas: el rastreador de pasos (toxic3000 / La Jauría). GPL-3.0.
--
-- La ventana de guía de Alfa, hecha con el Kit, en lugar de la del motor
-- (reemplazos GUIDE_FRAME, GUIDE_END y ROUTE_CHOICE, docs/KIT.md).
--
-- Compacta de fábrica: solo lo que está en curso, para no estorbar al jugar.
--   cabecera   la huella, la guía, «Paso 12 de 80 · 15 %» (en «Tu ruta», «Parada 2 de 5 · ≈ 12 min
--              más»), y buscar cerca (Cerca.lua, si rutas.cercaBoton), el menú y cerrar
--   ahora      dónde es lo de ahora y, a su derecha, los botones del paso (apuntar, su objeto, lo que
--              empieza una misión: Comodidades/Botones.lua), con lo que hace el más útil
--   el paso    su título; la meta de ahora y hasta dos más (una misión, una fila), cada una con lo que
--              pide y su cuenta: «3/8 Arpía del cañón» (clic: la flecha va ahí; clic derecho: marcar,
--              omitir, Enciclopedia, a tu plan de misiones) y "y N más"
--   flecha     la distancia y el rumbo hasta la flecha (se repinta cada segundo
--              mientras se ve)
--   aviso      lo que pide tu respuesta sobre lo de ahora (uno a la vez): una misión que dejó tu
--              registro, una de grupo sin responder, una que aún no puedes tomar, la entrega que
--              aún no está lista, que estás mirando otro paso
--   luego      lo que sigue, en una línea (dos en «Tu ruta»)
--   mi plan    tu meta a largo plazo (Planes.lua: tu montura, un objeto, oro, un oficio): su nombre, lo que
--              toca ahora con su cuenta («Juntar 100 de oro · 18/100») y un botón para hacerlo. Sin guía,
--              el recuadro entero es tu plan
--   sugerencia una sola y en una línea: «Tienes 3 misiones listas · Entregar lo listo». Si la
--              aceptas, es todo el recuadro el que cambia
--   lo demás   al pasar el ratón, abajo de todo: «Mientras estás aquí» y el pie (Ver detalle, Leer mi
--              avance, Omitir, ‹ ›; en «Tu ruta», Saltar, Leer mi avance, Terminar)
-- 1.7.0 (Toxic: «ese recuadro te confunde más que ayudar»): lo que haces ahora va arriba y todo
-- lo demás abajo, en una línea. Nada se pinta entre la cabecera y «Ahora»: antes, ahí salían la
-- sugerencia, el plan y «Parada 1 de 4», y empujaban lo que sí estabas haciendo.
-- Con "Mostrar más en el seguimiento" (rutas.seguimientoCompleto) vuelve la
-- vista amplia: las huellas, la nota del paso, todas sus metas con sus
-- grupos y notas, el objeto de misión y hasta tres de "Mientras estás aquí".
-- El ajuste del motor ui.compact deja siempre la compacta; ui.showNotes
-- apaga la nota del paso en la amplia.
--
-- "Ver detalle" (y el menú) abre otra ventana (AlfaRastreadorDetalle, una
-- K.Ventana que recuerda su lugar y se cierra sola con Esc): el paso entero
-- con su nota, sus metas y sus notas, el objeto, lo que hay cerca y tu plan;
-- y "Todos los pasos" de la guía (clic: mirar ese paso). Una nota de la guía
-- que sigue en inglés en un cliente en español no se muestra (no se mezclan
-- idiomas): Rs.SinTraducir.
-- 1.5.0: los pasos, la flecha y lo hecho los lleva el motor de guías propio
-- (AlfaGuia, Motor*.lua); estas ventanas solo leen y piden. Cuándo se ve el
-- rastreador lo decide él mismo (ui.shown, ui.combat, ui.instance).

local ADDON, M = ...
local L, N = M.L, M.N
local K = M.K
local Rs = {}
M.Rastreador = Rs


-- rutas.seguimientoCompleto: la vista amplia del rastreador (de fábrica, la compacta).
N.Fabrica(M.ID, { seguimientoCompleto = false, xpEntrega = true, rastreadorEsencial = true,
	avanceTiempo = true, recompensaGuia = true,
	-- 1.5.1: el tamaño del rastreador (Ajustes › Misiones › El rastreador)
	rastreadorAncho = 344, rastreadorEscala = 1, rastreadorOpacidad = 1 }) -- 1.4.0: avanceTiempo (25), recompensaGuia (28) -- 1.3.9: rastreadorEsencial (71) -- 1.3.7: xpEntrega, «+1,250 XP» en cada entrega

local type, ipairs, pairs, tonumber, tostring = type, ipairs, pairs, tonumber, tostring
local floor, max, min, format = math.floor, math.max, math.min, string.format

local ANCHO = 344
local PAD = K.ESP.m
local CAB = 40
local PIE = 40
local MAX_CERCA = 3
local MAX_COMPACTO = 3 -- la meta de ahora y hasta dos más
local MAX_CERCA_DETALLE = 6

local F -- la ventana
local ui = {}
local cxR -- las piezas de las metas del rastreador
local est = { mostrar = false, fin = nil, pendiente = false }

-- 1.5.0: el motor de guías propio. (La vista de un paso ya no pasa por
-- N.VistaPaso: ese ahora lee de AlfaGuia y daría una vuelta.)
-- (se lee el global AlfaGuia en cada llamada: así Hoy, que lo lee por N.Guia, y el
-- rastreador dicen lo mismo aunque alguien lo reemplace, como el banco; lo que el
-- reemplazo no traiga sale del motor propio)
local Gu = setmetatable({}, { __index = function(_, k)
	local g = rawget(_G, "AlfaGuia")
	local v = type(g) == "table" and g[k] or nil
	if v == nil then v = M.Guia[k] end
	return v
end })
local function vivo() return (Gu.PasoVivo()) end
-- 1.5.1: el estado de un paso sin armar su vista (el motor propio ya lo evaluó); con
-- un AlfaGuia de otro (el banco) que no lo trae, de su vista.
local function estadoPaso(k)
	local g = rawget(_G, "AlfaGuia")
	if (g == nil or g == M.Guia) and M.Guia.EstadoPaso then return M.Guia.EstadoPaso(k) end
	local v = Gu.Vista(k)
	return v and v.estado or nil
end

-- 1.5.7 (integración): ¿hay otro paso que mirar hacia adelante (d = 1) o hacia atrás (d = -1)?
-- Lo mismo que hace el motor al mirar (Motor.lua, mover: salta los que no aplican, «na»). Con una
-- guía de otro (el banco) que no trae su total, sí (como antes).
local function hayOtroPaso(d)
	local g = rawget(_G, "AlfaGuia")
	if not (g == nil or g == M.Guia) then return true end
	local a, i = Gu.Actual(), Gu.Indice()
	local total = a and tonumber(a.total)
	if not (total and i) then return true end
	local k = i + d
	while k >= 1 and k <= total do
		if estadoPaso(k) ~= "na" then return true end
		k = k + d
	end
	return false
end
-- Un botón del pie prendido o apagado con su porqué (K.Boton lo trae; el de ícono, a mano).
local function activoConPorque(b, on, porque)
	if b.SetActivo then b:SetActivo(on, porque) return end
	if on then b:Enable() else b:Disable() end
	b:SetAlpha(on and 1 or 0.45)
	if K.PorQueApagado then K.PorQueApagado(b, (not on) and porque or nil) end
end

local function datos() return N.Datos(M.ID) end

-- 1.3.7: el nombre de una guía (o de su id), nunca vacío: «Seguir con »
-- salía sin nombre cuando la guía que sigue no traía etiqueta (84).
local function nombreGuia(g)
	local id = type(g) == "string" and g or (type(g) == "table" and g.id) or nil
	local s = id and Gu.Titulo(id) or (type(g) == "table" and (g.titulo or g.title)) or nil
	return type(s) == "string" and s ~= "" and s or nil
end
M.NombreGuia = nombreGuia

-- «Seguir con X», o «Seguir con la que sigue» sin nombre.
local function seguirCon(nombre)
	if type(nombre) == "string" and nombre ~= "" then return format(L["Seguir con %s"], nombre) end
	return L["Seguir con la que sigue"]
end
M.SeguirCon = seguirCon

-- 1.3.7: «quedaron 3 pasos» / «quedó 1 paso» (78).
local function quedaron(n)
	return M.Plural(tonumber(n) or 0, L["Llegaste al final; quedó %d paso sin hacer."], L["Llegaste al final; quedaron %d pasos sin hacer."])
end
M.Quedaron = quedaron

---------------------------------------------------------------------------
-- 1.2.7: Omitir, con «Deshacer» un rato
---------------------------------------------------------------------------
-- Solo lo que omites tú con el botón Omitir (del rastreador o de «Ver
-- detalle»); lo que el motor pasa solo no pregunta.
local DESHACER_SEG = 60

function Rs.OfrecerDeshacer(guia, paso)
	if not (guia and type(paso) == "number") then return end
	local cuando = GetTime()
	local v = Gu.Vista(paso)
	local titulo = type(v) == "table" and Rs.TituloPaso and Rs.TituloPaso(v) or nil
	M.Aviso(L["Omitiste un paso"], (titulo and titulo ~= "") and titulo or nil, {
		icono = "ic-cerrar",
		accion = { texto = L["Deshacer"], alClic = function()
			local g = Gu.Actual()
			if not (g and g.id == guia) or GetTime() - cuando > DESHACER_SEG then
				M.Aviso(L["Ya no se puede deshacer"], L["Puedes volver a ese paso desde «Ver detalle»."], { icono = "ic-info" })
				return
			end
			Gu.Desomitir(paso)
		end },
	})
end

function Rs.Omitir()
	local g = Gu.Actual()
	if not g then return end
	-- (omite el paso que se ve, como siempre: en la vista previa, ese)
	local paso = Gu.Omitir(Gu.Indice())
	if type(paso) == "number" then Rs.OfrecerDeshacer(g.id, paso) end
end

-- 1.3.7: «Omitir esta misión» con su «Deshacer» (82), igual que un paso.
function Rs.OmitirMision(q, titulo)
	if type(q) ~= "number" then return end
	if not Gu.OmitirMision(q, true) then return end
	local cuando = GetTime()
	if type(titulo) ~= "string" or titulo == "" then titulo = M.TituloMision(q) end
	M.Aviso(L["Omitiste una misión"], titulo and M.Citar(titulo) or nil, {
		icono = "ic-cerrar",
		accion = { texto = L["Deshacer"], alClic = function()
			if GetTime() - cuando > DESHACER_SEG then
				M.Aviso(L["Ya no se puede deshacer"], L["Puedes volver a ese paso desde «Ver detalle»."], { icono = "ic-info" })
				return
			end
			Gu.OmitirMision(q, false)
		end },
	})
end

-- 1.5.0 (oleada 3): la última pestaña que cerraste, en su lugar (también la tecla
-- «Reabrir la pestaña cerrada»). -> true si la abrió
function Rs.ReabrirPestana()
	if not Gu.ReabrirCerrada then return false end
	local i, motivo = Gu.ReabrirCerrada()
	if i then return true end
	if motivo == "combate" then
		M.Aviso(L["Reabrir la pestaña"], L["Al terminar el combate puedes reabrirla."], { icono = "ic-info" })
	elseif motivo == "pestanas" then
		M.Aviso(L["Reabrir la pestaña"], L["Ya tienes todas las pestañas abiertas: cierra una antes."], { icono = "ic-info" })
	end
	return false
end

-- 1.5.0 (oleada 3): fijar una misión (AlfaGuia.Fijar): la guía la lleva por el
-- camino aunque su paso ya pasó; soltarla la deja como antes.
function Rs.FijarMision(q, si)
	if type(q) ~= "number" or not Gu.Fijar then return false end
	if not Gu.Fijar(q, si) then return false end
	local titulo = M.TituloMision(q)
	if si then
		M.Aviso(L["Misión fijada"], titulo and format(L["La guía lleva %s por el camino hasta que la entregues o la sueltes."], M.Citar(titulo)) or nil,
			{ icono = "ic-huella", accion = { texto = L["Deshacer"], alClic = function() Gu.Fijar(q, false) end } })
	else
		M.Aviso(L["Misión soltada"], titulo and M.Citar(titulo) or nil, { icono = "ic-huella" })
	end
	return true
end

-- 1.5.0 (oleada 3): la rueda del ratón sobre el rastreador mira los pasos
-- (arriba, el anterior; abajo, el siguiente). No cambia nada: al cumplir tu
-- paso, la vista vuelve sola a él.
function Rs.Rueda(_, delta)
	if not Gu.Actual() then return end
	if (tonumber(delta) or 0) > 0 then Gu.Anterior() else Gu.Siguiente() end
end

-- 1.3.7: el mapa de Alfa encuadrado en el lugar de la flecha (105).
function Rs.VerEnMapa()
	local Mu = rawget(_G, "AlfaMundo")
	if type(Mu) ~= "table" or type(Mu.Abrir) ~= "function" then
		if ToggleWorldMap then pcall(ToggleWorldMap) end
		return false
	end
	local Nav = N.Viaje
	local t = Nav and Nav.DestinoActual and select(2, pcall(Nav.DestinoActual))
	local mapa = type(t) == "table" and tonumber(t.map) or nil
	pcall(Mu.Abrir, mapa)
	return true
end

-- La vista compacta (de fábrica) o la amplia.
-- 1.2.9: con el modo foco de Lya, compacta en mazmorras y en combate (Foco.lua).
local function compacto()
	if M.Foco and M.Foco.Activo() then return true end
	return N.Ajuste(M.ID .. ".seguimientoCompleto") ~= true or N.Ajuste("ui.compact") == true
end
Rs.Compacto = compacto

-- 1.7.7 (mejora 1): «Mostrar más» manda. Antes, con «Modo compacto» (ui.compact) prendido, el menú y las dos filas
-- de Ajustes escribían rutas.seguimientoCompleto y el recuadro seguía igual: dos interruptores para la misma luz y
-- siempre ganaba el que no tocabas. Prender «Mostrar más» (desde donde sea) apaga el compacto; sin migración: a quien
-- no lo toque no le cambia nada.
function Rs.MostrarMas(si)
	if si and N.Ajuste("ui.compact") == true then N.PonerAjuste("ui.compact", false) end
	N.PonerAjuste(M.ID .. ".seguimientoCompleto", si and true or false)
end

-- 1.7.7 (mejora 16): qué controles del recuadro usas, solo en tu PC (N.Uso, la página «recuadro»). El recuadro es
-- anterior a N.Uso y nada se contaba: decidir qué quitar o mover era adivinar.
-- (Rs.Uso y no un local: la parte de arriba del archivo ya tiene los 200 que deja Lua)
do
local USO = "recuadro"
Rs.USO_CLAVES = { "cerrar", "abrir", "menu", "plegar", "detalle", "omitir", "leerAvance", "renglon", "mostrarMas",
	"ahoraNo", "cadenaSola", "boton.objeto", "boton.blanco", "boton.piedra", "boton.raro",
	-- 1.7.9 (30, 31, 37): lo que se ofrece al entregar y si se toma; elegir misión desde un menú
	"cadenaOfrecida", "cadenaTomada", "cadenaSinDatos", "cercanaOfrecida", "cercanaTomada", "misionMenu" }
local usoSembrado = false
function Rs.Uso(clave)
	local U = N.Uso
	if not (U and U.Anotar) then return end
	if not usoSembrado and U.Sembrar then
		usoSembrado = true
		U.Sembrar(USO, Rs.USO_CLAVES)
	end
	U.Anotar(USO, clave)
end
if N.Uso and N.Uso.Nombrar then
	N.Uso.Nombrar(USO, function(clave)
		local nombres = { cerrar = L["Ocultar la guía"], abrir = L["Mostrarla"], menu = L["Guías y planes"], plegar = L["Plegar la guía"],
			detalle = L["Ver detalle"], omitir = L["Omitir"], leerAvance = L["Leer mi avance"], renglon = L["Llévame"],
			mostrarMas = L["Mostrar más en el seguimiento"], ahoraNo = L["Ahora no"], cadenaSola = L["La historia siguió sola"],
			["boton.objeto"] = L["El objeto del paso"], ["boton.blanco"] = L["Apuntar a lo que pide el paso"],
			["boton.piedra"] = L["Usa tu piedra de hogar"], ["boton.raro"] = L["Apuntar al raro"] }
		return nombres[clave]
	end)
end
end

---------------------------------------------------------------------------
-- Notas de la guía sin traducir
---------------------------------------------------------------------------
-- Las guías traen sus notas en inglés y el paquete de idioma las traduce;
-- la que no tiene traducción llega en inglés. En un cliente en español (o con
-- Alfa en español) esa nota no se muestra: mejor nada que mezclar idiomas.
-- Se reconoce por sus palabras: al menos dos palabras comunes del inglés y
-- más que del español (los nombres del juego ya vienen traducidos).

local INGLES, ESPANOL = {}, {}
for w in ("the by on of and to at from with takes take it its is are inside near top floor north south east west "
	.. "behind upstairs downstairs you your here there next into past up down along around across over under for "
	.. "this that keep then after before first follow road path gate docks tower bridge cave entrance left right "
	.. "kill loot talk accept turn hand in out back across between which who where when while if can will"):gmatch("%a+") do
	INGLES[w] = true
end
for w in ("el la los las de del en y con por para que al una un unos unas junto se su sus tu hacia piso arriba abajo "
	.. "cerca lado entre sobre bajo desde hasta norte sur este oeste dentro fuera puerta camino torre puente cueva"):gmatch("%a+") do
	ESPANOL[w] = true
end
-- "de", "en", "a"... no cuentan para el inglés aunque se escriban igual.
INGLES["in"] = nil

-- 1.3.7: también en los otros idiomas (83): antes solo se escondían en
-- español y en alemán, francés, portugués, ruso, coreano y chino salían
-- mezcladas. Las palabras comunes de cada idioma de letras latinas; en ruso,
-- coreano y chino, las palabras con letras de su idioma.
local PROPIAS = {
	deDE = "der die das den dem des und mit von zu zum zur im am auf nach bei durch ein eine einen ist sind hier dort oben unten links rechts nord norden sud westen osten hinter vor neben turm brucke hohle",
	frFR = "le la les des du de et avec dans sur vers au aux un une est sont ici pres haut bas nord sud est ouest derriere devant entre tour pont grotte porte chemin",
	ptBR = "o a os as do da dos das de em no na nos nas com para por um uma e sao aqui perto cima baixo norte sul leste oeste atras entre torre ponte caverna porta caminho",
}
local LATINAS = { esMX = ESPANOL, esES = ESPANOL }
for loc, palabras in pairs(PROPIAS) do
	local t = {}
	for w in palabras:gmatch("%a+") do t[w] = true end
	LATINAS[loc] = t
end
local SIN_LATINAS = { ruRU = true, koKR = true, zhCN = true, zhTW = true }

local idioma
local function idiomaDeAlfa()
	if idioma == nil then
		local f = rawget(_G, "AlfaIdioma")
		local ok, loc = false, nil
		if type(f) == "function" then ok, loc = pcall(f) end
		if not (ok and type(loc) == "string") then loc = GetLocale and GetLocale() or "" end
		idioma = loc
	end
	return idioma
end
local function enEspanol()
	local loc = idiomaDeAlfa()
	return loc == "esMX" or loc == "esES"
end
Rs.EnEspanol = enEspanol
function Rs.OlvidarIdioma() idioma = nil end -- (para el banco)

-- -> true si el texto parece una nota en inglés que no se tradujo.
function Rs.SinTraducir(s)
	if type(s) ~= "string" or s == "" then return false end
	local loc = idiomaDeAlfa()
	local propias = LATINAS[loc]
	local sinLatinas = SIN_LATINAS[loc]
	if not (propias or sinLatinas) then return false end
	local limpio = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h(.-)|h", "%1")
	local en, es, primera, posesivo = 0, 0, nil, false
	if sinLatinas then
		-- Las palabras con letras de su idioma (bytes de más de 127) son suyas.
		for w in limpio:gmatch("[\128-\255]+") do es = es + 1 end
	end
	for w in limpio:lower():gmatch("[%a']+") do
		if primera == nil then primera = w end
		if INGLES[w] then en = en + 1 elseif propias and propias[w] then es = es + 1 end
		-- "X's hunt targets": el posesivo del inglés (el español no lo usa).
		if w:find("%a's$") then posesivo = true end
	end
	if sinLatinas and es > 0 then return en >= 2 and en > es end
	if es > 0 then return en >= 2 and en > es end
	-- Sin ninguna palabra del español: dos del inglés, su posesivo o que
	-- empiece con una del inglés ("Into Vallefresno", "The road north").
	return en >= 2 or posesivo or (primera ~= nil and INGLES[primera] == true)
end

-- Una meta de nota que quedó en inglés: no se muestra.
local function notaEnIngles(g)
	return g ~= nil and g.t == "note" and Rs.SinTraducir(g.text)
end

-- La nota de una meta, sin la que quedó en inglés (para GoalSubline del motor).
local sinNota = setmetatable({}, { __mode = "k" })
local function metaSinNota(g)
	if not (g.note and Rs.SinTraducir(g.note)) then return g end
	local p = sinNota[g]
	if not p then
		p = setmetatable({ note = false }, { __index = g })
		sinNota[g] = p
	end
	return p
end

-- La línea de abajo de una meta: su nota y la zona, si es otra que la tuya.
local function sublinea(g, mapa)
	local partes = {}
	local nota = metaSinNota(g).note
	if type(nota) == "string" and nota ~= "" then partes[#partes + 1] = nota end
	if g.mapa and mapa and g.mapa ~= mapa then
		local Cp = N.Cliente
		local zona = Cp and Cp.NombreMapa and Cp.NombreMapa(g.mapa)
		if type(zona) == "string" and zona ~= "" then partes[#partes + 1] = format(L["En %s"], zona) end
	end
	if #partes == 0 then return nil end
	return table.concat(partes, "\n")
end

-- La línea de una meta, con su cuenta al final («Lobos  3/8»: SepararConteo la pone a la derecha).
-- (a: la cuenta que va con ella, si no es la suya; false = ninguna)
local function lineaMeta(g, a)
	local t = g.texto or g.text or ""
	if a == nil then a = g.avance end
	if type(a) == "table" and tonumber(a.max) and a.max > 1 and g.estado ~= "hecha" then
		t = t .. "  " .. K.Tenir("texto", format("%d/%d", tonumber(a.cur) or 0, a.max))
	end
	return t
end
Rs.LineaMeta = lineaMeta

-- Lo hecho de una meta que cuenta (0-1), o nil.
local function barraMeta(g, a)
	a = a or g.avance
	if type(a) ~= "table" or not (tonumber(a.max) and a.max > 1) then return nil end
	return min(1, max(0, (tonumber(a.cur) or 0) / a.max))
end

-- La nota de un paso, si dice algo y está en tu idioma.
local function notaPaso(v)
	local nota = v and (v.why or v.note)
	if type(nota) ~= "string" or nota == "" or Rs.SinTraducir(nota) then return nil end
	return nota
end

-- El título de un paso en tu idioma. Uno del motor que quedó en inglés
-- ("Into Vallefresno", "X's hunt targets") o sin título: lo que pide su meta
-- de ahora (o la primera), como la escribe el motor en tu idioma; sin nada
-- en tu idioma, vacío (no se mezclan idiomas).
local function tituloPaso(v)
	local titulo = v and (v.texto or v.title)
	if type(titulo) == "string" and titulo ~= "" and not Rs.SinTraducir(titulo) then return titulo end
	local meta
	for _, g in ipairs(v and v.objetivos or {}) do
		if g.estado ~= "na" and g.tipo ~= "nota" then
			if g.indice == v.actual then meta = g break end
			meta = meta or g
		end
	end
	local s = meta and meta.texto
	if type(s) == "string" and s ~= "" and not Rs.SinTraducir(s) then return s end
	return ""
end
Rs.TituloPaso = tituloPaso -- 1.2.7 (el aviso de Omitir)
-- 1.3.9 (42): Hoy y el Escritorio lo leen por AlfaRuta.TituloPaso (Contrato.lua).

-- 1.5.9b: ¿la guía sigue al jugador? (AlDia.lua: una de nivel)
local function teSigue(g)
	local Ad = M.AlDia
	return Ad ~= nil and type(g) == "table" and Ad.DeNivel(g.id) and Ad.Sigue(M.GuiaP.DeGuia(g.id))
end

-- 1.7.1: ¿lo que sigues es una misión que elegiste (Seguida.lua)?
function Rs.EsMision(g) return type(g) == "table" and M.Guias.Especial(g.id) == "mision" end

-- 1.5.9b: ¿sobra el número del paso? En una guía que te sigue (no va en orden), en «Tu ruta» (ya dice «Parada 2 de 4») y
-- en una misión sola.
local function sinNumero(g)
	return teSigue(g) or Rs.EsMision(g) or (type(g) == "table" and M.Guias.Especial(g.id) == "hacer")
end

-- «Ahora · Costasur» (la zona de su meta, con el nombre que le da el juego).
local function zonaPaso(v)
	local Cp = N.Cliente
	local o = v and v.objetivos and v.objetivos[v.flecha or v.actual or 0]
	local z = (o and o.mapa) or (v and v.seccion)
	z = z and Cp and Cp.NombreMapa and Cp.NombreMapa(z)
	if type(z) ~= "string" or z == "" then return L["Ahora"] end
	return L["Ahora"] .. "  \194\183  " .. z
end

-- El número de un paso como lo cuenta la guía (los pasos ocultos no cuentan).
local function numeroPaso(i) return i end

---------------------------------------------------------------------------
-- Entregas de misiones que aún no terminas
---------------------------------------------------------------------------
-- La meta de entregar no mira si la misión está lista: el motor la deja abierta
-- y la flecha va al PNJ. Una misión en tu registro con objetivos (los que lista
-- el juego), ni lista ni fallida, no se entrega todavía.

-- Una meta de entregar (de la vista del motor) cuya misión aún no terminas.
local function sinTerminar(g)
	if not (g and g.t == "turnin" and g.quest and (g.status == "active" or g.status == "pending")) then return false end
	local Cp = N.Cliente
	if not (Cp and Cp.EnMision and Cp.ListaParaEntregar and Cp.ObjetivosMision) then return false end
	local q = g.quest
	if not Cp.EnMision(q) or Cp.ListaParaEntregar(q) then return false end
	if Cp.MisionFallida and Cp.MisionFallida(q) then return false end
	-- Sin objetivos en el registro (llevar una carta, hablar con alguien) no hay qué terminar.
	return Cp.ObjetivosMision(q) ~= nil
end
Rs.SinTerminar = sinTerminar

-- Lo que le falta a la misión q, en palabras del juego: "Asta de hierro (0/1)".
local function faltaDe(q)
	local Cp = N.Cliente
	local objs = Cp and Cp.ObjetivosMision and Cp.ObjetivosMision(q)
	local partes, resto = {}, 0
	for _, o in ipairs(objs or {}) do
		if not o.finished then
			local nombre = Cp.EtiquetaObjetivo and Cp.EtiquetaObjetivo(o.text) or ""
			if nombre ~= "" then
				if #partes < 2 then
					partes[#partes + 1] = format("%s (%d/%d)", nombre, tonumber(o.numFulfilled) or 0, tonumber(o.numRequired) or 1)
				else
					resto = resto + 1
				end
			end
		end
	end
	if #partes == 0 then return nil end
	local s = table.concat(partes, ", ")
	if resto > 0 then s = s .. " " .. format(L["y %d más"], resto) end
	return s
end

-- La entrega sin terminar que el paso v te pide ahora (su meta de ahora). -> meta, lo que falta
local function entregaSinTerminar(v)
	if not (v and v.goals and v.current) then return nil end
	for _, g in ipairs(v.goals) do
		if g.index == v.current and sinTerminar(g) then return g, faltaDe(g.quest) end
	end
	return nil
end

local OBRA = { kill = true, collect = true, interact = true, use = true, talk = true, complete = true }

-- El primer paso de la guía (que no sea `menos`) con trabajo abierto de la misión q. -> índice | nil
local function pasoDeLaObra(q, menos)
	local g = Gu.Actual()
	if not g then return nil end
	for k, paso in ipairs(g.pasos) do
		if k ~= menos then
			for gi, meta in ipairs(paso.objetivos) do
				if meta.mision == q and meta.tipo == "hacer" then
					local v = Gu.Vista(k)
					local m = v and v.objetivos[gi]
					if m and m.estado ~= "na" and not m.hecho then return k end
				end
			end
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Lugar en la pantalla
---------------------------------------------------------------------------

-- La esquina de abajo a la izquierda del juego, en unidades del recuadro. Con «Dos pantallas»
-- (Bienvenida/Escritorio.lua) no es el cero, y GetLeft y GetTop cuentan desde el cero: guardado así, al
-- volver a entrar el recuadro salía corrido (1.7.0).
local function esquina()
	local e = F:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return (UIParent:GetLeft() or 0) / e, (UIParent:GetBottom() or 0) / e
end
local function guardarLugar()
	local l, t = F:GetLeft(), F:GetTop()
	if not (l and t) then return end
	local ox, oy = esquina()
	datos().rastreador = { floor(l - ox + 0.5), floor(t - oy + 0.5) }
end

local function ponerEnSuLugar()
	F:ClearAllPoints()
	local p = datos().rastreador
	if type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" then
		F:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
	else
		F:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -72, -220)
	end
end

---------------------------------------------------------------------------
-- Acciones
---------------------------------------------------------------------------

function Rs.Ocultar()
	N.PonerAjuste("ui.shown", false)
end

-- 1.4.3 (UX-B11): la «×» del rastreador dice que la guía no se perdió y cómo
-- volver a verla, con «Mostrarla» a un clic (solo desde tu clic, nunca solo).
function Rs.OcultarConAviso()
	Rs.Ocultar()
	if not (K and K.Aviso) then return end
	-- 1.8.5: solo la primera vez (te dice cómo volver). Después sabes que lo cerraste tú: el aviso se iba solo, 1 de 2.
	local d = datos()
	if d.ocultoDicho then return end
	d.ocultoDicho = true
	K.Aviso({ titulo = L["Guardé tu guía"], texto = L["Sigue donde la dejaste. Vuelve con /alfa guia o desde Inicio."],
		icono = "ic-guia", duracion = 7, lya = false, clave = "rutas.ocultar", sirve = false,
		accion = { texto = L["Mostrarla"], alClic = function() Rs.Mostrar() end } })
end

-- 1.3.7c: plegada, el rastreador deja la cabecera (con su barra de avance),
-- el paso de ahora y la línea de la flecha; un clic en la cabecera la abre.
-- Se recuerda entre sesiones.
function Rs.Plegada() return datos().plegada == true end
function Rs.Plegar(si)
	datos().plegada = si and true or nil
	if F and F:IsShown() then Rs.Pintar() end
end

local function menuGuia(dueno)
	local tabs, activa = Gu.Pestanas()
	local op = {}
	local e = Gu.Actual()
	if e then
		-- 1.7.0: lo que ya hiciste sale de aquí (Restablecer.lua).
		if M.Restablecer then op[#op + 1] = { valor = function() Rs.Uso("leerAvance") M.Restablecer.LeerAvance() end, texto = L["Leer mi avance"], icono = "ic-exito" } end
		op[#op + 1] = { valor = function() Rs.AbrirDetalle() end, texto = L["Ver detalle"], icono = "ic-lista" }
		do
			local mas = compacto()
			op[#op + 1] = { valor = function() Rs.Uso("mostrarMas") Rs.MostrarMas(mas) end,
				texto = mas and L["Mostrar más en el seguimiento"] or L["Mostrar menos en el seguimiento"], icono = "ic-ventana" }
		end
		-- 1.3.8: la tarjeta de «¡Terminaste!» cerrada: vuelve a pedirla.
		if Rs.FinOculta and Rs.FinOculta() then
			op[#op + 1] = { valor = function() Rs.PedirFin() end, texto = L["¿Qué sigue?"], icono = "ic-ruta" }
		end
		-- 1.3.9: restablecerla (te ubica sola por tu oficio, tu nivel y tus misiones).
		if M.Restablecer then
			op[#op + 1] = { valor = function() M.Restablecer.Restablecer() end, texto = L["Restablecer esta guía"], icono = "ic-ruta" }
			if M.Restablecer.PuedeDeshacer() then
				op[#op + 1] = { valor = function() M.Restablecer.Deshacer() end, texto = L["Deshacer el restablecer"], icono = "ic-cerrar" }
			end
		end
		-- 1.5.9b: una guía de nivel te sigue sola; quien la quiera en el orden de su lista, aquí, y aquí vuelve a
		-- seguirte (1.7.0: solo la que cambia algo; las dos a la vez, junto a «Leer mi avance», sonaban a lo mismo).
		if M.AlDia and M.AlDia.PuedeDeshacer() then
			op[#op + 1] = { valor = function() M.AlDia.Deshacer() end, texto = L["Seguirla en su orden"], icono = "ic-lista" }
		elseif M.AlDia and M.AlDia.DeNivel(e.id) then
			op[#op + 1] = { valor = function() M.AlDia.Aplicar() end, texto = L["Ponerte al día"], icono = "ic-huella" }
		end
		op[#op + 1] = { separador = true }
	end
	-- 1.7.7 (mejora 3): el objeto que empieza una misión, para después (sin abrir su misión), y de vuelta.
	do
		local C = rawget(_G, "AlfaComodidades")
		if type(C) == "table" and C.EmpiezaActual then
			local id = C.EmpiezaActual()
			local nombre = id and N.Cliente and N.Cliente.NombreObjeto and N.Cliente.NombreObjeto(id)
			if id then
				op[#op + 1] = { valor = function() Rs.Uso("ahoraNo") C.EmpiezaAhoraNo() end,
					texto = format(L["Ahora no: %s"], type(nombre) == "string" and nombre ~= "" and nombre or L["el objeto que empieza una misión"]), icono = "ic-cerrar" }
			end
			local n = C.EmpiezaApartados and C.EmpiezaApartados() or 0
			if n > 0 then
				op[#op + 1] = { valor = function() C.EmpiezaVolver() end, texto = format(L["Ver lo que dejaste para después (%d)"], n), icono = "ic-lista" }
			end
			if id or n > 0 then op[#op + 1] = { separador = true } end
		end
	end
	for i, t in ipairs(tabs or {}) do
		op[#op + 1] = { valor = function() if i ~= activa then Gu.ElegirPestana(i) end end,
			texto = (t.titulo or "?") .. (Gu.Terminada(t.id) and ("  \194\183  " .. L["terminada"]) or ""), icono = i == activa and "ic-huella" or "ic-guia" }
	end
	op[#op + 1] = { valor = function() if M.Biblioteca then M.Biblioteca.Abrir({ pestanaNueva = true }) end end, texto = L["Abrir otra guía…"], icono = "ic-mas" }
	-- 1.5.0 (oleada 3): la última pestaña que cerraste vuelve a su lugar (también su tecla).
	local cerradas = Gu.Cerradas and Gu.Cerradas() or {}
	if cerradas[1] then
		op[#op + 1] = { valor = function() Rs.ReabrirPestana() end,
			texto = format(L["Reabrir «%s»"], nombreGuia(cerradas[1]) or L["la pestaña cerrada"]), icono = "ic-guia" }
	end
	op[#op + 1] = { valor = function() if M.Asistente then M.Asistente.Abrir() end end, texto = L["¿Qué quieres hacer?"], icono = "ic-lobo" }
	op[#op + 1] = { valor = function() M.Cerrar.Ahora() end, texto = L["Terminar mis misiones"], icono = "ic-misiones" }
	-- 1.4.2: la flecha a lo más cerca de tu registro (IrMision.lua).
	if M.IrMision then
		op[#op + 1] = { valor = function() M.IrMision.MasCerca() end, texto = L["La misión más cerca"], icono = "ic-flecha" }
	end
	-- 1.7.9 (31): elegir cuál, sin abrir la ventana (Flecha.lua: las 5 más cerca y «Ver todas»)
	do
		local tm = M.Flecha and M.Flecha.OpcionMisiones and M.Flecha.OpcionMisiones(dueno)
		if tm then op[#op + 1] = tm end
	end
	-- 1.4.0 (32): tus guías terminadas, con fecha y tiempo (Historial.lua).
	if M.Historial and #M.Historial.Lista() > 0 then
		op[#op + 1] = { valor = function() M.Historial.Abrir() end, texto = L["Guías terminadas"], icono = "ic-exito" }
	end
	-- 1.3.0: el circuito de la zona y «Llévame a…» (Circuito.lua, Viaje.lua).
	if M.Circuito and N.Ajuste(M.ID .. ".circuito") ~= false then
		op[#op + 1] = { valor = function() M.Circuito.Ahora() end, texto = L["Misiones cerca"], icono = "ic-ruta" }
	end
	if M.Viaje and N.Ajuste(M.ID .. ".llevame") ~= false then
		op[#op + 1] = { valor = function() M.Viaje.Abrir() end, texto = L["Llévame a…"], icono = "ic-huella" }
	end
	-- Buscar cerca: en el menú solo si su lupa no está en la cabecera.
	if M.Cerca and N.Ajuste(M.ID .. ".cercaBoton") == false then
		op[#op + 1] = { valor = function() M.Cerca.Menu(dueno) end, texto = L["Llévame a un lugar cerca…"], icono = "ic-cerca" }
	end
	if activa and e then
		-- (1.7.1: la de tu plan para llegar a una misión se va con él, y se puede deshacer)
		local pl = M.Previas.DeLaGuia(e.id)
		if pl then
			op[#op + 1] = { valor = function() M.VistaPlanes.Abrir(pl.id) end, texto = L["Ver mi plan"], icono = "ic-lista" }
			op[#op + 1] = { valor = function() M.EnCurso.Quitar({ tipo = "plan", id = pl.id, nombre = pl.nombre }, { pausa = true }) end, texto = L["Dejar de seguirlo"], icono = "ic-cerrar" }
		else
			op[#op + 1] = { valor = function()
				if M.Personaje().vuelta == e.id then M.Personaje().vuelta = nil end
				Gu.CerrarPestana(activa)
			end, texto = L["Cerrar esta pestaña"], icono = "ic-cerrar" }
		end
	end
	op[#op + 1] = { valor = function() if N.Uso then N.Uso.Puerta("recuadro") end N.Abrir(M.ID) end, texto = L["Mis misiones"], icono = "ic-ruta" } -- (1.7.9, 39: la puerta)
	-- 1.5.1: buscar algo de la guía y avisar de un problema, sin salir del rastreador.
	local En = rawget(_G, "AlfaEnciclopedia")
	if type(En) == "table" and type(En.Abrir) == "function" then
		op[#op + 1] = { valor = function() En.Abrir() end, texto = L["Buscar en la Enciclopedia"], icono = "ic-enciclopedia" }
	end
	local Re = rawget(_G, "AlfaReporte")
	if type(Re) == "table" and type(Re.Abrir) == "function" then
		op[#op + 1] = { valor = function() Re.Abrir("error") end, texto = L["Reportar un problema"], icono = "ic-aviso" }
	end
	K.Menu(dueno, op, nil, function(fn) if type(fn) == "function" then fn() end end, 240)
end

-- 1.3.8: una meta de élite, de grupo o de mazmorra (la vista del motor o la
-- etiqueta de la misión en el juego: 1 grupo, 62 banda, 81 mazmorra).
local TAGS_GRUPO = { [1] = true, [62] = true, [81] = true }
function Rs.DeGrupo(g)
	if type(g) ~= "table" then return false end
	local p = (type(g.grupo) == "table" and g.grupo) or (type(g.party) == "table" and g.party)
	if p and (p.kind == "elite" or p.kind == "group") then return true end
	local f = C_QuestLog and C_QuestLog.GetQuestTagInfo
	if type(f) ~= "function" or not tonumber(g.quest) then return false end
	local ok, info = pcall(f, tonumber(g.quest))
	if not (ok and type(info) == "table") then return false end
	if N.Leer(info.isElite) == true then return true end
	local id = tonumber(N.Leer(info.tagID))
	return id ~= nil and TAGS_GRUPO[id] == true
end

-- 1.3.9 (73): el clic derecho de cualquier paso o meta, siempre en el
-- mismo orden: «Llévame», «Omitir», «Ver en el mapa», «Abandonar misión»;
-- debajo, lo demás (marcar, compartir, la cadena...).
local function menuMeta(fila)
	local g, s = fila.alfaMeta, fila.alfaPaso
	if not (g and s) then return end
	local op = {}
	local q = g.quest
	local abierta = g.status ~= "done"
	-- 1. Llévame
	if abierta then
		op[#op + 1] = { valor = function() Rs.Apuntar(s, g) end, texto = L["Llévame"], icono = "ic-flecha" }
	end
	-- 2. Omitir (la misión, la meta opcional o el paso)
	if q then
		-- 1.3.7: con «Deshacer», igual que omitir un paso (82).
		op[#op + 1] = { valor = function() Rs.OmitirMision(q, g.title or g.text) end, texto = L["Omitir esta misión"], icono = "ic-cerrar" }
	elseif g.optional and abierta then
		op[#op + 1] = { valor = function() Gu.OmitirMeta(s, g.index) end, texto = L["Omitir esta meta"], icono = "ic-cerrar" }
	elseif abierta and g.t ~= "note" then
		-- Sin misión, «Omitir» deja el paso (con su «Deshacer»).
		op[#op + 1] = { valor = function() Rs.Omitir() end, texto = L["Omitir este paso"], icono = "ic-cerrar" }
	end
	-- 3. Ver en el mapa
	if Rs.VerEnMapa then
		op[#op + 1] = { valor = function() Rs.VerEnMapa() end, texto = L["Ver el camino en el mapa"], icono = "ic-mapa" }
	end
	-- 4. Abandonar misión (con confirmación; EnCurso.lua)
	if q and M.Indice.EnRegistro(q) and M.EnCurso and M.EnCurso.AbandonarMision then
		op[#op + 1] = { valor = function() M.EnCurso.AbandonarMision(q) end, texto = L["Abandonar misión"], icono = "ic-cerrar" }
	end
	local extra = {}
	if g.tickable then
		extra[#extra + 1] = { valor = function() Rs.MarcarFila(s, g) end, texto = g.ticked and L["Desmarcar"] or L["Marcar como hecha"], icono = "ic-exito" }
	end
	if q and g.optional and abierta then
		extra[#extra + 1] = { valor = function() for _, o in ipairs(g.juntas or { g }) do Gu.OmitirMeta(s, o.index) end end, texto = L["Omitir esta meta"], icono = "ic-cerrar" }
	end
	-- 1.7.0: «esa ya la entregué»: se vuelve a leer del juego.
	if q and abierta and M.Restablecer then
		extra[#extra + 1] = { valor = function() M.Restablecer.LeerAvance() end, texto = L["Ya la hice: leer mi avance"], icono = "ic-exito" }
	end
	-- 1.3.9: que la guía siga desde este paso (con Deshacer).
	if M.Restablecer and s ~= vivo() then
		extra[#extra + 1] = { valor = function() M.Restablecer.EmpezarDesde(s) end, texto = L["Empezar desde este paso"], icono = "ic-huella" }
	end
	if q then
		-- 1.3.7: en grupo, compartirla con un clic tuyo (107).
		local Gr = M.Grupo
		if Gr and Gr.Compartir and IsInGroup and IsInGroup() then
			extra[#extra + 1] = { valor = function()
				if not Gr.Compartir(q) then M.Aviso(L["No la pude compartir"], L["Solo se comparten las misiones de tu registro que se pueden compartir."], { icono = "ic-info" }) end
			end, texto = L["Compartir con mi grupo"], icono = "ic-manada" }
		end
		-- 1.7.0 (G1): siempre: «Buscar quién la hace» (La Jauría, «Cazan contigo»).
		local Ma = rawget(_G, "AlfaManada")
		if type(Ma) == "table" and type(Ma.CazanContigo) == "function" and abierta and g.t ~= "turnin" then
			extra[#extra + 1] = { valor = function() Ma.CazanContigo(q) end, texto = L["Buscar quién la hace"], icono = "ic-manada" }
		end
		-- 1.3.8: de élite, de grupo o de mazmorra: «Busco grupo» a tu manada (La Jauría).
		if type(Ma) == "table" and type(Ma.BuscoGrupo) == "function" and Rs.DeGrupo(g) then
			local titulo = g.title or M.TituloMision(q)
			-- 1.7.7 (mejora 9): con la misión, el texto queda en tu caja del chat con su enlace (aunque no tengas hermandad)
			extra[#extra + 1] = { valor = function() Ma.BuscoGrupo(titulo, "q", { qid = q }) end, texto = L["Busco grupo para esta misión"], icono = "ic-manada" }
		end
		-- 1.5.0 (oleada 3): fijarla: la guía la lleva contigo y no la deja aunque
		-- su paso quede atrás (AlfaGuia.Fijar); se suelta igual.
		if Gu.Fijar and Gu.Fijada then
			local fija = Gu.Fijada(q)
			extra[#extra + 1] = { valor = function() Rs.FijarMision(q, not fija) end,
				texto = fija and L["Soltar esta misión"] or L["Fijar: llevarla por el camino"], icono = "ic-huella" }
		end
		if M.Cerrar.EnPlan(q) then
			extra[#extra + 1] = { valor = function() M.Cerrar.Quitar(q, true) end, texto = L["Quitar de Terminar mis misiones"], icono = "ic-misiones" }
		else
			extra[#extra + 1] = { valor = function() M.Cerrar.Agregar(q) end, texto = L["Agregar a Terminar mis misiones"], icono = "ic-misiones" }
		end
		-- 1.4.9 (R21): de dónde sale lo que pide juntar (DeDonde.lua).
		-- 1.7.0 (E12): también en una meta de «hacer la misión» que pide juntar (la línea del %).
		local item = abierta and M.DeDonde and (M.DeDonde.ObjetoDeMeta and M.DeDonde.ObjetoDeMeta(g) or (g.t == "collect" and tonumber(g.item))) or nil
		if item then
			extra[#extra + 1] = { valor = function() M.DeDonde.Menu(fila, item) end, texto = L["¿De dónde sale?"], icono = "ic-bolsas" }
		end
		if AlfaEnciclopedia and AlfaEnciclopedia.Abrir then
			extra[#extra + 1] = { valor = function() AlfaEnciclopedia.Abrir("quest", q) end, texto = L["Ver en la Enciclopedia"], icono = "ic-enciclopedia" }
		end

		-- 1.3.0: la cadena completa (Cadena.lua).
		if M.Cadena and N.Ajuste(M.ID .. ".cadenaCompleta") ~= false then
			extra[#extra + 1] = { valor = function() M.Cadena.Abrir(q) end, texto = L["Ver la cadena completa"], icono = "ic-ruta" }
		end
	end
	if #op > 0 and #extra > 0 then op[#op + 1] = { separador = true } end
	for _, o in ipairs(extra) do op[#op + 1] = o end
	if #op == 0 then return end
	K.Menu(fila, op, nil, function(fn) if type(fn) == "function" then fn() end end, 240)
end
Rs.MenuMeta = menuMeta -- (para el banco)

---------------------------------------------------------------------------
-- Piezas que comparten el rastreador y la ventana de detalle: cada una vive
-- en su contexto (cx = { padre, metas, grupos, cerca }) y se reutiliza.
---------------------------------------------------------------------------

local function nuevoCx(padre) return { padre = padre, metas = {}, grupos = {}, cerca = {} } end

-- La flecha a una meta (clic en la meta, «Llévame»). Sin lugar conocido (una
-- misión que no se ha tomado y no se sabe quién la da), se dice.
function Rs.Apuntar(s, g)
	if not (s and g) then return false end
	local ok = Gu.ApuntarMeta(s, g.index)
	if not ok and g.quest and g.t == "turnin" and not (N.Cliente and N.Cliente.EnMision and N.Cliente.EnMision(g.quest)) then
		M.Aviso(format(L["Primero toma %s"], M.Citar(g.title or M.TituloMision(g.quest))), nil, { icono = "ic-flecha" })
	elseif not ok then
		M.Aviso(L["Aún no sé dónde queda"], L["Alfa lo aprende al verlo en el juego. Mientras, guíate por el texto del paso."], { icono = "ic-info" })
	end
	return ok
end

-- 1.4.0 (80): cada meta con el ícono de lo que pide (en su ficha redonda):
-- matar, conseguir, tomar, entregar, ir, hablar, usar... Hecha, la palomita.
local ICONO_META = {
	kill = "ic-raros", collect = "ic-bolsas", loot = "ic-bolsas", buy = "ic-oro", accept = "ic-misiones",
	turnin = "ic-misiones", ["goto"] = "ic-cerca", travel = "ic-cerca", fly = "ic-ruta", fpath = "ic-ruta",
	talk = "ic-personaje", interact = "ic-mando", use = "ic-oficios", learn = "ic-talentos", train = "ic-talentos",
	hearth = "ic-hoy", level = "ic-nivel", fish = "ic-pesca", gather = "ic-recoleccion", complete = "ic-misiones",
	rep = "ic-comunidad", wait = "ic-reloj", note = "ic-info", dungeon = "ic-mazmorra",
}
Rs.ICONO_META = ICONO_META
function Rs.IconoMeta(g) return ICONO_META[type(g) == "table" and g.t or ""] or "ic-huella" end

-- 1.4.0 (80): el conteo de una meta («0/7») va aparte, alineado a la
-- derecha. Solo si la línea trae uno (una meta de varios objetivos lleva los
-- suyos en su texto). -> línea sin el conteo, conteo, lleno | línea
local function separarConteo(linea)
	if type(linea) ~= "string" then return linea end
	local s, e, color, cuenta = linea:find("  |c(%x%x%x%x%x%x%x%x)(%d+/%d+)|r")
	if not s or linea:find("%d+/%d+", e + 1) or linea:sub(1, s - 1):find("%d+/%d+") then return linea end
	local a, b = cuenta:match("^(%d+)/(%d+)$")
	local lleno = tonumber(a) and tonumber(b) and tonumber(a) >= tonumber(b)
	return linea:sub(1, s - 1) .. linea:sub(e + 1), cuenta, lleno
end
Rs.SepararConteo = separarConteo -- (para el banco)

local IZQ_META = 26 -- 1.4.0 (80): el texto de una meta, tras su ficha

-- 1.7.0 (G1): cuántos lobos de la manada llevan la misión de una meta (AlfaManada.LobosEnMision, de 1M).
-- Una entrega no lo lleva (ya la hiciste).
function Rs.LobosEnMision(g)
	local q = type(g) == "table" and tonumber(g.quest) or nil
	if not q or g.t == "turnin" then return 0 end
	local Ma = rawget(_G, "AlfaManada")
	if type(Ma) ~= "table" or type(Ma.LobosEnMision) ~= "function" then return 0 end
	local ok, n = pcall(Ma.LobosEnMision, q)
	return ok and tonumber(n) or 0
end

local function filaMeta(cx, i)
	local f = cx.metas[i]
	if f then return f end
	f = CreateFrame("Button", nil, cx.padre)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	-- 1.5.1: la casilla se clica: marca (o desmarca) la meta de un clic, además del
	-- clic derecho › Marcar. Una meta que no se marca (nota, no es para ti) la deja pasar.
	f.Marca = CreateFrame("Button", nil, f)
	f.Marca:SetSize(18, 18)
	f.Marca:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	f.Marca:SetScript("OnClick", function(self, boton)
		local fila = self:GetParent()
		local g, s = fila.alfaMeta, fila.alfaPaso
		if boton == "RightButton" then return menuMeta(fila) end
		if g and s and g.tickable then
			Rs.MarcarFila(s, g)
		elseif g and s then
			Rs.Apuntar(s, g)
		end
	end)
	K.ConInfo(f.Marca, function(self)
		local g = self:GetParent().alfaMeta
		if not (g and g.tickable) then return nil end
		return g.ticked and L["Desmarcar"] or L["Marcar como hecha"], L["Clic en la casilla: la marcas o la desmarcas. Alfa también la marca sola al cumplirla."]
	end)
	f.Marca.caja = K.Caja(f.Marca, { fondo = "acento", alfaFondo = 0.12, borde = "acento", alfaBorde = 0.3, corte = K.CORTE.casilla })
	f.Marca.Ok = K.Icono(f.Marca, "ic-exito", 12, "acento")
	f.Marca.Ok:SetPoint("CENTER")
	f.Barra = K.Plano(f, "acento", "ARTWORK", 2)
	f.Barra:SetWidth(2)
	f.Texto = K.Texto(f, "cuerpo", "texto")
	f.Texto:SetWordWrap(true)
	f.Cuenta = K.Texto(f, "numero", "texto")
	f.Cuenta:SetJustifyH("RIGHT")
	f.Cuenta:SetWordWrap(false)
	f.Pide = K.Texto(f, "nota", "textoSuave") -- (lo que pide, con su cuenta: Rs.LoQuePide)
	f.Pide:SetWordWrap(true)
	f.Sub = K.Texto(f, "pequeno", "textoTenue")
	f.Sub:SetWordWrap(true)
	-- 1.7.0 (G1): cuántos lobos de la manada llevan esta misión (de 1M); el clic abre «Cazan contigo».
	-- (Reemplaza el aviso «X también hace Y», que salía solo.)
	f.Manada = CreateFrame("Button", nil, f)
	f.Manada:SetSize(32, 16)
	f.Manada:RegisterForClicks("LeftButtonUp")
	f.Manada.caja = K.Caja(f.Manada, { fondo = "acento", alfaFondo = 0.10, borde = "acento", alfaBorde = 0.3, corte = K.CORTE.casilla })
	f.Manada.Icono = K.Icono(f.Manada, "ic-manada", 12, "acento")
	f.Manada.Icono:SetPoint("LEFT", f.Manada, "LEFT", 3, 0)
	f.Manada.Num = K.Texto(f.Manada, "pequeno", "acento")
	f.Manada.Num:SetWordWrap(false)
	f.Manada.Num:SetPoint("LEFT", f.Manada.Icono, "RIGHT", 2, 0)
	f.Manada:SetScript("OnClick", function(self)
		local g = self:GetParent().alfaMeta
		local Ma = rawget(_G, "AlfaManada")
		if g and g.quest and type(Ma) == "table" and type(Ma.CazanContigo) == "function" then Ma.CazanContigo(g.quest) end
	end)
	K.ConInfo(f.Manada, function(self)
		local n = tonumber(self.alfaLobos) or 0
		return L["Cazan contigo"], N.Plural(n, L["%d lobo de la manada lleva esta misión. Clic: quién es, cómo va y dónde está."],
			L["%d lobos de la manada llevan esta misión. Clic: quiénes son, cómo van y dónde están."])
	end)
	f.Manada:Hide()
	f.Progreso = K.Progreso(f, { alto = 3 })
	f.velo = K.Velo(f, K.CORTE.control, 0.04)
	f.velo:Hide()
	-- 1.5.1: un destello corto cuando sube su cuenta (nada con «Menos movimiento»).
	f.Destello = K.Plano(f, "acento", "BACKGROUND", -1)
	f.Destello:SetAllPoints(f)
	f.Destello:SetAlpha(0)
	f.Destello.ag = f.Destello:CreateAnimationGroup()
	local a = f.Destello.ag:CreateAnimation("Alpha")
	a:SetFromAlpha(0.28)
	a:SetToAlpha(0)
	a:SetDuration(0.7)
	f.Destello.ag:SetScript("OnFinished", function() f.Destello:SetAlpha(0) end)
	local function info(self)
		local g = self.alfaMeta
		if self.alfaInfoEncima and g and g.detail and g.detail ~= "" and not Rs.SinTraducir(g.detail) then
			K.MostrarInfo(self, g.texto or "", g.detail)
		end
	end
	f:SetScript("OnEnter", function(self)
		self.velo:Show()
		self.alfaInfoEncima = true
		-- 1.4.0 (80): en el rastreador, al lado y solo si el ratón se queda.
		local demora = K.DemoraInfo and K.DemoraInfo(self)
		if demora then N.Una("rutas.infoMeta", demora, function() info(self) end) else info(self) end
	end)
	f:SetScript("OnLeave", function(self) self.velo:Hide() self.alfaInfoEncima = nil K.OcultarInfo(self) end)
	f:SetScript("OnClick", function(self, boton)
		if boton == "RightButton" then return menuMeta(self) end
		local g, s = self.alfaMeta, self.alfaPaso
		if g and s then Rs.Uso("renglon") Rs.Apuntar(s, g) end
	end)
	cx.metas[i] = f
	return f
end

local function filaCerca(cx, i)
	local f = cx.cerca[i]
	if f then return f end
	f = CreateFrame("Button", nil, cx.padre)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	f.Icono = K.Icono(f, "ic-flecha", 12, "acento")
	f.Icono:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -2)
	f.Texto = K.Texto(f, "nota", "textoSuave")
	f.Texto:SetWordWrap(true)
	f.Texto:SetPoint("TOPLEFT", f, "TOPLEFT", 18, 0)
	f:SetScript("OnClick", function(self, boton)
		local c = self.alfaCerca
		if not c then return end
		if boton == "RightButton" then
			Rs.cercaFuera[(c.mision or 0) .. ":" .. (c.paso or 0)] = true
			if Rs.Luego then Rs.Luego() end
		elseif c.mapa and N.Viaje and N.Viaje.Destino then
			N.Viaje.Destino(c.mapa, c.x, c.y, c.texto)
		end
	end)
	K.ConInfo(f, L["Mientras estás aquí"], L["Clic: la flecha te lleva. Clic derecho: ya no mostrarla."])
	cx.cerca[i] = f
	return f
end

local function textoGrupo(cx, i)
	local t = cx.grupos[i]
	if t then return t end
	t = K.Texto(cx.padre, "mayus", "textoTenue")
	cx.grupos[i] = t
	return t
end

local function ocultarDesde(pool, i)
	for k = i, #pool do pool[k]:Hide() end
end

-- Una fila de meta. lineas: el tope de líneas del texto; conSub: con su
-- línea de abajo (lugar, notas); conBarra: con su barra de avance.
-- 1.5.1: ¿subió la cuenta de esta meta desde la última pintada? -> destello corto.
local function destellar(f, v, g)
	local a = g.avance
	local cur = type(a) == "table" and tonumber(a.cur) or nil
	local guia = Gu.Actual()
	local clave = tostring(guia and guia.id) .. ":" .. tostring(v.index) .. ":" .. tostring(g.index)
	local antes = f.alfaCuentaClave == clave and f.alfaCuenta or nil
	f.alfaCuentaClave, f.alfaCuenta = clave, cur
	-- 1.7.0: la fila ya es de otra meta, o su destello se quedó a medias (el recuadro se escondió): apagado.
	if antes == nil or not f.Destello.ag:IsPlaying() then
		f.Destello.ag:Stop()
		f.Destello:SetAlpha(0)
	end
	if not (cur and antes and cur > antes) or g.status == "done" then return end
	if K.MenosMovimiento and K.MenosMovimiento() then return end
	f.alfaDestellos = (f.alfaDestellos or 0) + 1
	f.Destello.ag:Stop()
	f.Destello:SetAlpha(0.28)
	f.Destello.ag:Play()
end

-- 1.7.0 (R7): lo que pide una misión aquí, como lo lleva el juego: «3/8 Arpía del cañón», una línea por cosa; con
-- una sola, la cuenta va a la derecha, como siempre. (El recuadro compacto decía «Completa “X”  3/8»: ¿tres de qué?)
--   op.compacta = sin lo que ya juntaste   op.tope = cuántas cosas   op.tenue = la estás mirando, no es la de ahora
--   op.linea, op.bajo = de dónde sale la cosa número `bajo`
-- -> texto | nil, la cuenta de la única que pide | false (cada una trae la suya) | nil (nada que decir)
function Rs.LoQuePide(g, op)
	local Cp = N.Cliente
	if g.t ~= "complete" or g.fallida or type(g.lineas) ~= "table" or not (Cp and Cp.EtiquetaObjetivo) then return nil end
	local cuales = type(g.partes) == "table" and g.partes or (tonumber(g.parte) and { tonumber(g.parte) }) or nil
	local van, sinNombre = {}, 0
	for k, o in ipairs(g.lineas) do
		local si = cuales == nil
		for _, c in ipairs(cuales or {}) do if c == k then si = true end end
		if si and not (op.compacta and o.hecho) then
			local nombre = Cp.EtiquetaObjetivo(o.texto)
			if nombre == "" and cuales and #cuales == 1 then nombre = g.nombre or "" end -- (el juego aún no lo dice)
			if nombre ~= "" then van[#van + 1] = { k = k, o = o, nombre = nombre } else sinNombre = sinNombre + 1 end
		end
	end
	if #van == 0 then return nil end
	local sola = #van == 1 and sinNombre == 0 and van[1].o or nil
	local out, mas = {}, 0
	for i, x in ipairs(van) do
		local o = x.o
		if i > op.tope then
			mas = mas + 1
		else
			local tenue = op.tenue or o.hecho
			local t = K.Tenir(tenue and "textoTenue" or "textoSuave", x.nombre)
			if not sola and o.max > 1 and not x.nombre:find("%d+%s*/%s*%d+") then
				t = K.Tenir(tenue and "textoTenue" or "texto", format("%d/%d", o.cur, o.max)) .. "  " .. t
			end
			-- (una misión que se llama como lo que pide: no se dice dos veces)
			if not (sola and x.nombre == M.TituloMision(g.quest)) then out[#out + 1] = t end
			if op.linea and op.bajo == x.k then out[#out + 1] = K.Tenir("textoTenue", op.linea) end
		end
	end
	if mas > 0 then out[#out + 1] = K.Tenir("textoTenue", format(L["y %d más"], mas)) end
	return #out > 0 and table.concat(out, "\n") or nil, sola and { cur = sola.cur, max = sola.max } or false
end

-- 1.7.0 (R7): una misión, una fila. Las guías y las rutas traen una meta por cada cosa que pide, y salía «Completa
-- “Arpías del cañón”» dos veces, con dos cuentas y sin decir de qué. La fila es la de la flecha (`primera`) o la
-- primera que falta, con las partes de todas (`juntas`).
local CERRADA = { done = true, skipped = true }
local function unirMetas(j, primera)
	local base, partes, cur, mx
	for _, g in ipairs(j) do if g.index == primera then base = g end end
	for _, g in ipairs(j) do if not base and not CERRADA[g.status] then base = g end end
	base, partes, cur, mx = base or j[1], {}, 0, 0
	for _, g in ipairs(j) do
		local p = type(g.partes) == "table" and g.partes or (tonumber(g.parte) and { tonumber(g.parte) }) or nil
		if not p then partes = nil end
		for _, k in ipairs(partes and p or {}) do partes[#partes + 1] = k end
		if type(g.avance) == "table" then cur, mx = cur + (tonumber(g.avance.cur) or 0), mx + (tonumber(g.avance.max) or 0) end
	end
	return setmetatable({ juntas = j, partes = partes or false, parte = false, avance = mx > 0 and { cur = cur, max = mx } or false }, { __index = base })
end
function Rs.UnaPorMision(l, primera)
	local por, hay = {}, false
	for _, g in ipairs(l) do
		local q = g.t == "complete" and g.quest
		if q and por[q] then por[q][#por[q] + 1], hay = g, true elseif q then por[q] = { g } end
	end
	if not hay then return l end
	local out = {}
	for _, g in ipairs(l) do
		local j = g.t == "complete" and g.quest and por[g.quest]
		if not j or #j == 1 then out[#out + 1] = g elseif j[1] == g then out[#out + 1] = unirMetas(j, primera) end
	end
	return out
end
-- La casilla de una fila marca (o desmarca) todas sus partes.
function Rs.MarcarFila(s, g)
	if not g.juntas then return Gu.MarcarMeta(s, g.index) end
	local si = not g.ticked
	for _, o in ipairs(g.juntas) do Gu.MarcarMeta(s, o.index, si) end
end

-- 1.7.0: «Entrega “X” a Fulano · +720 XP»: juntos si caben en un renglón; si no, la experiencia en el de abajo, sin un
-- punto colgando al final del de arriba. -> los renglones que añade
function Rs.ConExperiencia(fs, linea, xp, ancho)
	K.Escribir(fs, linea .. "  \194\183  " .. xp)
	if K.AnchoTexto(fs) <= ancho then return 0 end
	K.Escribir(fs, linea .. "\n" .. xp)
	return 2 -- (dos: «+2,850 XP · ¡Con esta subes de nivel!» puede doblarse)
end
-- 1.7.0: ¿«Completa “X”» de la misión q es otra fila de este paso? Ella ya dice lo que falta, con sus cuentas.
function Rs.SeCompletaAqui(v, q)
	for _, o in ipairs(v.goals or {}) do
		if o.t == "complete" and o.quest == q and not o.folded and o.status ~= "na" and o.status ~= "done" and o.status ~= "skipped" then return true end
	end
	return false
end

local function pintarFila(cx, n, v, g, x, y, ancho, mapa, lineas, conSub, conBarra)
	local f = filaMeta(cx, n)
	f.alfaMeta, f.alfaPaso = g, v.index
	destellar(f, v, g)
	local hecha = g.status == "done" or g.status == "skipped"
	-- cx.previa: el paso que miras no es el de ahora; sus metas van atenuadas
	-- y ninguna lleva la raya de "ahora".
	-- (1.5.5: la de ahora es a la que va la flecha, si va a una meta de este paso)
	local actual = (cx.flechaMeta or v.current) == g.index and not cx.previa
	local fuera = type(g.noDisponible) == "string" and g.noDisponible ~= ""
	-- 1.4.0 (80): la ficha con el ícono de la meta (hecha: la palomita en verde).
	local tonoMarca = hecha and "exito" or ((actual and not fuera) and "acento" or "textoTenue")
	f.Marca.caja:Estilo({ fondo = tonoMarca, alfaFondo = hecha and 0.18 or (actual and 0.16 or 0.08),
		borde = tonoMarca, alfaBorde = (hecha or actual) and 0.45 or 0.25 })
	K.SetIcono(f.Marca.Ok, hecha and "ic-exito" or Rs.IconoMeta(g), tonoMarca)
	f.Marca.Ok:Show()
	f.Barra:SetShown(actual)
	-- 1.7.0 (E12): de quién sale lo que pide juntar, con su % («Lo suelta X · aprox. 82 %»; DeDonde.lua);
	-- en la vista compacta, solo en la meta de ahora.
	local suelta, deCual
	if not hecha and not fuera and (conSub or actual) and M.DeDonde and M.DeDonde.LineaMeta then
		suelta, deCual = M.DeDonde.LineaMeta(g)
	end
	local pide, cuentaSola
	if not hecha and not fuera then
		pide, cuentaSola = Rs.LoQuePide(g, { compacta = not conSub, tenue = cx.previa, tope = conSub and 8 or (n == 1 and 4 or 2),
			linea = suelta, bajo = deCual })
		if pide then suelta = nil end
	end
	local linea = lineaMeta(g, cuentaSola)
	-- 1.3.7: lo que da una entrega («+1,250 XP») y si con ella subes (97).
	local xpTexto
	if g.t == "turnin" and g.quest and not hecha and N.Ajuste(M.ID .. ".xpEntrega") ~= false then
		local xp = M.XPMision(g.quest)
		if xp then
			xpTexto = format(L["+%s XP"], M.Miles(xp))
			-- 1.4.1: la experiencia, como el nivel, puede llegar secreta en mazmorras.
			local x, mx = UnitXP and N.LeerNumero(UnitXP("player"), 0) or 0, UnitXPMax and N.LeerNumero(UnitXPMax("player"), 0) or 0
			if mx > 0 and xp >= mx - x then xpTexto = xpTexto .. "  \194\183  " .. L["¡Con esta subes de nivel!"] end
		end
	end
	local tw = ancho - IZQ_META
	-- 1.4.0 (80): el conteo («0/7») a la derecha, en su columna.
	local sinCuenta, cuenta, lleno = separarConteo(linea)
	if cuenta and not hecha then
		linea = sinCuenta
		K.Escribir(f.Cuenta, cuenta)
		K.ColorTexto(f.Cuenta, lleno and "exito" or ((fuera or cx.previa) and "textoTenue" or "texto"))
		f.Cuenta:ClearAllPoints()
		f.Cuenta:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -2)
		f.Cuenta:Show()
		tw = tw - K.AnchoTexto(f.Cuenta) - K.ESP.s
	else
		if cuenta then linea = sinCuenta end
		f.Cuenta:Hide()
	end
	-- 1.7.0 (G1): el botón de la manada, a la izquierda del conteo.
	local lobos = (not hecha and not fuera and not cx.previa) and Rs.LobosEnMision(g) or 0
	f.Manada.alfaLobos = lobos
	if lobos > 0 then
		K.Escribir(f.Manada.Num, tostring(lobos))
		local w = 3 + 12 + 2 + K.AnchoTexto(f.Manada.Num) + 5
		f.Manada:SetSize(w, 16)
		f.Manada:ClearAllPoints()
		f.Manada:SetPoint("TOPRIGHT", f, "TOPRIGHT", f.Cuenta:IsShown() and -(K.AnchoTexto(f.Cuenta) + K.ESP.xs) or 0, -1)
		f.Manada:Show()
		tw = tw - w - K.ESP.xs
	else
		f.Manada:Hide()
	end
	K.Escribir(f.Texto, linea)
	if xpTexto and not conSub then lineas = lineas + Rs.ConExperiencia(f.Texto, linea, xpTexto, tw) end
	K.ColorTexto(f.Texto, (hecha or fuera or cx.previa or sinTerminar(g)) and "textoTenue" or "texto")
	f.Texto:ClearAllPoints()
	f.Texto:SetPoint("TOPLEFT", f, "TOPLEFT", IZQ_META, -2)
	local h = 2 + K.Parrafo(f.Texto, tw, lineas)
	tw = ancho - IZQ_META
	if pide then
		K.Escribir(f.Pide, pide)
		f.Pide:ClearAllPoints()
		f.Pide:SetPoint("TOPLEFT", f, "TOPLEFT", IZQ_META, -(h + 1))
		local _, saltos = pide:gsub("\n", "")
		h = h + 1 + K.Parrafo(f.Pide, tw, saltos + 3)
	end
	f.Pide:SetShown(pide ~= nil)
	local sub
	if conSub and (not hecha or fuera) then
		sub = sublinea(g, mapa)
		if g.unavailableText then sub = g.unavailableText end
		-- Lo que la ruta agregó antes de esta meta, o por qué no se puede.
		if type(g.antes) == "string" and g.antes ~= "" then
			sub = format(L["Antes: %s"], g.antes) .. (sub and ("\n" .. sub) or "")
		end
		if fuera then sub = format(L["No disponible: %s"], g.noDisponible) end
		-- 1.5.1: fallida: cuál es (la línea de arriba dice qué hacer)
		if g.fallida and type(g.textoMision) == "string" then sub = g.textoMision end
		-- Una entrega de una misión que aún no terminas: qué le falta (1.7.0: una sola vez; si su «Completa» está aquí o
		-- la pregunta de abajo es sobre ella, ya lo dicen).
		if not fuera and sinTerminar(g) and (cx.pregunta == g.quest or Rs.SeCompletaAqui(v, g.quest)) then
			sub = nil
		elseif not fuera and sinTerminar(g) then
			local falta = faltaDe(g.quest)
			sub = falta and format(L["Aún no está terminada: te falta %s."], falta) or L["Aún no está terminada: termínala antes de entregarla."]
		end
		-- 1.2.7: una misión gris que vale la pena: por qué (Cadenas.lua).
		if not fuera and g.quest and (g.t == "accept" or g.t == "turnin") and M.GrisValiosa then
			local vale = M.GrisValiosa(g.quest)
			if vale then sub = sub and (sub .. "\n" .. vale) or vale end
		end
		-- 1.5.0 (R24): lo que abre entregarla («Esta misión abre “X”»).
		if not fuera and g.quest and g.t == "turnin" and M.Cadenas and M.Cadenas.Abre then
			local abre = M.Cadenas.Abre(g.quest)
			if abre then sub = sub and (sub .. "\n" .. abre) or abre end
		end
		if xpTexto then sub = sub and (sub .. "\n" .. xpTexto) or xpTexto end
	end
	-- 1.4.0 (28): qué recompensa elegir para tu clase (Recompensa.lua); en la
	-- vista compacta también, solo en la meta de ahora.
	if not hecha and not fuera and g.quest and (g.t == "turnin" or g.t == "accept") and M.Recompensa
		and (conSub or actual) then
		local elige = M.Recompensa.Texto(g)
		if elige then sub = sub and (sub .. "\n" .. elige) or elige end
	end
	if suelta then sub = sub and (sub .. "\n" .. suelta) or suelta end -- (una meta de juntar, sin misión)
	-- 1.7.0 (G4): tu grupo bajo cada objetivo («Ana 3/10 · Leo 10/10», «A Leo le faltan 2»; RutaGrupo.lua).
	if not hecha and not fuera and g.quest and g.t ~= "turnin" and M.RutaGrupo and M.RutaGrupo.TextoMeta then
		local grupo = M.RutaGrupo.TextoMeta(g)
		if grupo then sub = sub and (sub .. "\n" .. grupo) or grupo end
	end
	if sub and sub ~= "" then
		K.Escribir(f.Sub, sub)
		f.Sub:ClearAllPoints()
		f.Sub:SetPoint("TOPLEFT", f, "TOPLEFT", IZQ_META, -(h + 2))
		-- 1.3.7: con «Antes», el lugar y «Vale la pena» juntos ya no se corta
		-- (79): una línea por parte y holgura por si alguna se dobla (1.7.0: tres, «te falta…» es larga).
		local _, partes = sub:gsub("\n", "")
		h = h + 2 + K.Parrafo(f.Sub, tw, partes + 4)
		f.Sub:Show()
	else
		f.Sub:Hide()
	end
	local frac = conBarra and not fuera and barraMeta(g, cuentaSola)
	if frac and not hecha then
		f.Progreso:ClearAllPoints()
		f.Progreso:SetPoint("TOPLEFT", f, "TOPLEFT", IZQ_META, -(h + 4))
		f.Progreso:Acomodar(tw)
		f.Progreso:Set(frac)
		f.Progreso:Show()
		h = h + 8
	else
		f.Progreso:Hide()
	end
	h = h + 4
	f.Marca:ClearAllPoints()
	f.Marca:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -2)
	f.Barra:ClearAllPoints()
	f.Barra:SetPoint("TOPLEFT", f, "TOPLEFT", x >= 6 and (1 - x) or -4, -1) -- (en el rastreador, en su borde)
	f.Barra:SetHeight(max(10, h - 4))
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", x, -y)
	f:SetSize(ancho, h)
	f:Show()
	return y + h + 2
end

-- 1.7.0: de una nota larga, las frases enteras que caben en `tope` renglones (la primera, siempre); salía cortada a
-- media palabra. Lo demás está en «Ver detalle». -> alto
local function finDeFrase(texto, desde) -- -> dónde acaba la frase que empieza en `desde` | nil
	local i = desde
	while i <= #texto do
		local b = texto:byte(i)
		if b == 10 then -- (un renglón nuevo)
			if i > desde then return i - 1, i + 1 end
		elseif b == 46 or b == 33 or b == 63 then -- . ! ?  (y luego una mayúscula: «aprox. 82 %» no es el final)
			local j = texto:match("^[ \n]+()", i + 1)
			local c = j and texto:byte(j)
			if not c and i == #texto then return i, i + 1 end
			-- (ni «Sr. Smite» ni «1. Haz esto» acaban ahí)
			local palabra = texto:sub(desde, i - 1):match("(%S+)$") or ""
			local abrevia = #palabra <= 3 and palabra:find("^%u") or i - desde < 3
			if c and (c >= 65 and c <= 90 or c >= 194) and not abrevia then return i, j end
		elseif b == 227 or b == 239 then -- 。！？
			local s = texto:sub(i, i + 2)
			if s == "\227\128\130" or s == "\239\188\129" or s == "\239\188\159" then return i + 2, i + 3 end
		end
		i = i + 1
	end
	return #texto, #texto + 1
end
function Rs.Frases(fs, texto, ancho, tope)
	local m = fs.alfaFrases
	if m and m[1] == texto and m[2] == ancho then
		K.Escribir(fs, m[3])
		return K.Parrafo(fs, ancho, 0)
	end
	K.Escribir(fs, texto)
	local h = K.Parrafo(fs, ancho, 0)
	local queda = texto
	if fs:GetNumLines() > tope then
		local hasta, sigue = nil, 1
		while sigue <= #texto do
			local fin, otra = finDeFrase(texto, sigue)
			if hasta then
				K.Escribir(fs, texto:sub(1, fin))
				K.Parrafo(fs, ancho, 0)
				if fs:GetNumLines() > tope then break end
			end
			hasta, sigue = fin, otra
		end
		queda = texto:sub(1, hasta or #texto)
		K.Escribir(fs, queda)
		h = K.Parrafo(fs, ancho, 0)
	end
	fs.alfaFrases = { texto, ancho, queda }
	return h
end

-- 1.7.0: las filas de la vista amplia (y del detalle). Lo mismo dicho varias veces («Ve a Filón de plata», una por
-- cada lugar) va una vez: la de la flecha o la primera. En el recuadro, lo que ya hiciste se va: una misión entregada
-- no sigue ahí con su palomita (en el detalle, y al mirar otro paso, sí).
--   soloAbiertas = es el recuadro y su paso es el de ahora
--   mapa = es el detalle: ahí, lo mismo en otra zona es otra fila (cada una dice la suya)
function Rs.FilasDe(v, primera, soloAbiertas, mapa)
	local l, abiertas = {}, false
	for _, g in ipairs(v and v.goals or {}) do
		if g.status ~= "na" and not g.folded and not g.header and not notaEnIngles(g) then
			l[#l + 1] = g
			if not CERRADA[g.status] then abiertas = true end
		end
	end
	local out, dicho = {}, {}
	for _, g in ipairs(Rs.UnaPorMision(l, primera)) do -- (una misión a medias enseña todas sus partes)
		if not (soloAbiertas and abiertas and CERRADA[g.status]) then
			local linea = not g.quest and (CERRADA[g.status] and "\1" or "") .. lineaMeta(g) .. "\1" .. (mapa and sublinea(g, mapa) or "") or nil
			local k = linea and dicho[linea]
			if not k then
				out[#out + 1] = g
				if linea then dicho[linea] = #out end
			elseif g.index == primera then
				out[k] = g
			end
		end
	end
	return out
end

-- Todas las metas del paso, con sus grupos (la persona o el lugar) y notas.
local function pintarMetas(cx, v, x, y, ancho, mapa)
	local n, ng = 0, 0
	local grupos = nil -- (1.5.0: el motor propio no parte el paso en grupos: cada meta dice su persona o lugar)
	local orden = {}
	if grupos then
		-- El nombre de un grupo solo cuando dice algo nuevo: no el título del
		-- paso ni el mismo de arriba.
		local anterior = v.title
		for _, grp in ipairs(grupos) do
			local cabeza = true
			for _, k in ipairs(grp.goals or {}) do
				local g = v.goals[k]
				if g and g.status ~= "na" and not g.folded and not g.header and not notaEnIngles(g) then
					local nombre = cabeza and grp.name or nil
					if nombre == anterior then nombre = nil end
					if cabeza and nombre then anterior = nombre end
					orden[#orden + 1] = { g = g, grupo = nombre, nuevoGrupo = cabeza and #orden > 0 }
					cabeza = false
				end
			end
		end
	else
		for _, g in ipairs(Rs.FilasDe(v, cx.flechaMeta or (v and v.current), cx.soloAbiertas, cx ~= cxR and mapa or nil)) do orden[#orden + 1] = { g = g } end
	end
	for _, o in ipairs(orden) do
		if o.nuevoGrupo then y = y + K.ESP.xs end
		if o.grupo and o.grupo ~= "" then
			ng = ng + 1
			local t = textoGrupo(cx, ng)
			K.Escribir(t, K.Mayus(o.grupo))
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", x, -y)
			t:SetWidth(ancho)
			t:Show()
			y = y + 16
		end
		n = n + 1
		y = pintarFila(cx, n, v, o.g, x, y, ancho, mapa, 3, true, true)
	end
	ocultarDesde(cx.metas, n + 1)
	for k = ng + 1, #cx.grupos do cx.grupos[k]:Hide() end
	return y
end

-- Las metas que siguen abiertas, la de ahora primero (1.5.5: la de la flecha, si va a una de este paso).
local function metasAbiertas(v, primera)
	primera = primera or (v and v.current)
	local out = {}
	for _, g in ipairs(v and v.goals or {}) do
		if g.status ~= "na" and g.status ~= "done" and g.status ~= "skipped" and not g.folded and not g.header
			and not (type(g.noDisponible) == "string" and g.noDisponible ~= "") and not notaEnIngles(g) then
			out[#out + 1] = g
		end
	end
	for k, g in ipairs(out) do
		if g.index == primera then
			if k > 1 then table.remove(out, k) table.insert(out, 1, g) end
			break
		end
	end
	-- 1.5.9b: con algo que hacer ya, lo que aún no se puede (entregar una que no has terminado) no sale; y lo mismo
	-- dicho dos veces («Ve a Filón de estaño» por cada lugar), una sola
	local l, dicho = {}, {}
	for k, g in ipairs(out) do
		local linea = not g.quest and lineaMeta(g) or nil
		local espera = k > 1 and out[1].status == "active" and g.status == "pending" and g.t ~= "accept"
		if not espera and not (linea and dicho[linea]) then l[#l + 1] = g end
		if linea then dicho[linea] = true end
	end
	return Rs.UnaPorMision(l, primera)
end

-- Compacta: la meta de ahora y hasta dos más, una línea cada una, sin grupos
-- ni notas; las que no se pueden hacer (noDisponible) no salen.
-- -> y, cuántas quedaron fuera, lo que la ruta agregó antes de la de ahora
local function pintarMetasCompacto(cx, v, x, y, ancho)
	local abiertas = metasAbiertas(v, cx.flechaMeta)
	local antes = abiertas[1] and type(abiertas[1].antes) == "string" and abiertas[1].antes ~= "" and abiertas[1].antes or nil
	local n = 0
	for k = 1, min(MAX_COMPACTO, #abiertas) do
		n = n + 1
		-- Hasta tres renglones: un título de misión largo no se corta.
		y = pintarFila(cx, n, v, abiertas[k], x, y, ancho, nil, 3, false, k == 1)
	end
	ocultarDesde(cx.metas, n + 1)
	for k = 1, #cx.grupos do cx.grupos[k]:Hide() end
	return y, max(0, #abiertas - n), antes
end

-- 1.5.0: el título del paso repite una de sus metas («Acepta una misión aquí» dos
-- veces, en las guías generadas que no traen título propio): entonces el título
-- no se pinta y la meta, con su ícono y su clic, dice lo que toca.
-- (1.5.9b: también con varias metas, y si la meta lo trae dentro: «Vende y repara» y «Vende y repara aquí».)
local function tituloRepetido(v, titulo)
	if type(titulo) ~= "string" or titulo == "" then return false end
	for _, g in ipairs(v and v.goals or {}) do
		if g.status ~= "na" and not g.folded and not g.header and not notaEnIngles(g) then
			local linea = lineaMeta(g)
			if (separarConteo(linea) or linea):find(titulo, 1, true) then return true end
		end
	end
	return false
end
Rs.TituloRepetido = tituloRepetido

-- soloCerca (1.3.9, 30): en la vista compacta, solo cuando estás cerca de su
-- objetivo; con tu clic se usa (el seguro del Kit hace clic en el botón del
-- motor, fuera de combate).
local function pintarObjeto(cx, x, y, ancho, soloCerca)
	local o = cx.objeto
	-- (el objeto que ya eligió el botón seguro del objeto de misión, ObjetoMision.lua)
	local item
	local bo = M.Objeto and M.Objeto.Boton and M.Objeto.Boton()
	-- (1.7.7: «lleva algo» no es «se ve»: con el recuadro cerrado el botón está guardado y el detalle lo enseña igual)
	if bo and bo.alfaLleva and tonumber(bo.itemID) then item = tonumber(bo.itemID) end
	local Ob0 = M.Objeto
	if item and soloCerca and not (Ob0 and Ob0.Cerca and Ob0.Cerca()) then item = nil end
	if not item then
		if o then o:Hide() end
		return y
	end
	if not o then
		o = CreateFrame("Button", nil, cx.padre)
		cx.objeto = o
		o:RegisterForClicks("LeftButtonUp")
		K.Seguro(o, function()
			local b = M.Objeto and M.Objeto.Boton()
			if b and b.alfaLleva and b.itemID then return { type = "click", clickbutton = b } end
			return nil
		end)
		-- (1.7.7, R5: el clic de esta tarjeta llega al mismo botón; la sonda de su tecla no lo cuenta)
		if bo then
			bo.alfaTarjetas = type(bo.alfaTarjetas) == "table" and bo.alfaTarjetas or {}
			bo.alfaTarjetas[#bo.alfaTarjetas + 1] = o
		end
		o.velo = K.Velo(o, K.CORTE.control, 0.05)
		o.velo:Hide()
		o:SetScript("OnEnter", function(self) self.velo:Show() end)
		o:SetScript("OnLeave", function(self) self.velo:Hide() end)
		o.caja = K.Caja(o, { fondo = "panel", borde = "linea", corte = K.CORTE.control })
		o.Icono = K.IconoObjeto(o, 26)
		o.Icono:SetPoint("LEFT", o, "LEFT", 8, 0)
		o.Nombre = K.Texto(o, "etiqueta", "objeto")
		o.Nombre:SetPoint("TOPLEFT", o, "TOPLEFT", 8 + 26 + 10, -7) -- 1.3.7: desde arriba de la caja (81)
		o.Nombre:SetPoint("RIGHT", o, "RIGHT", -8, 0)
		o.Ayuda = K.Texto(o, "pequeno", "textoTenue")
		o.Ayuda:SetPoint("TOPLEFT", o.Nombre, "BOTTOMLEFT", 0, -2)
		o.Ayuda:SetPoint("RIGHT", o, "RIGHT", -8, 0)
		o:SetHeight(42)
	end
	o.Icono:SetObjeto(item)
	-- 1.3.0: con su avance y la tecla que tiene (ObjetoMision.lua).
	local Ob = M.Objeto
	K.Escribir(o.Nombre, Ob and Ob.Texto(item) or M.NombreObjeto(item))
	local tecla = Ob and Ob.Tecla()
	local pelea = InCombatLockdown and InCombatLockdown()
	if not pelea and Ob and Ob.Cerca and Ob.Cerca() then
		-- 1.3.9 (30): cerca de su objetivo, un clic aquí lo usa.
		K.Escribir(o.Ayuda, tecla and format(L["Estás cerca: clic aquí para usarlo (o %s)."], tecla) or L["Estás cerca: clic aquí para usarlo."])
	else
		K.Escribir(o.Ayuda, tecla and format(L["Objeto de misión: úsalo con su botón o con %s."], tecla)
			or L["Objeto de misión: úsalo con su botón o con tu tecla de paso."])
	end
	o:ClearAllPoints()
	o:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", x, -y)
	o:SetWidth(ancho)
	-- 1.3.7: la caja crece con su texto: en alemán y francés se salía (81).
	local tw = ancho - 8 - 26 - 10 - 8
	local hn = K.Parrafo(o.Nombre, tw, 2)
	local ha = K.Parrafo(o.Ayuda, tw, 3)
	local alto = max(42, 7 + hn + 2 + ha + 7)
	o:SetHeight(alto)
	o:Show()
	return y + alto + K.ESP.s
end

-- "Mientras estás aquí": hasta `tope` cosas. conTitulo: con su encabezado;
-- sin él, una sola línea con el nombre delante.
local function pintarCerca(cx, x, y, ancho, tope, conTitulo)
	local lista = {}
	-- 1.5.9: su interruptor (behavior.whileHere) no hacía nada
	for _, c in ipairs(N.Ajuste("behavior.whileHere") ~= false and Gu.Cerca() or {}) do
		if not Rs.cercaFuera[(c.mision or 0) .. ":" .. (c.paso or 0)] then lista[#lista + 1] = c end
	end
	local n = 0
	if not cx.cercaTit then
		cx.cercaTit = K.Texto(cx.padre, "mayus", "acento")
		K.Escribir(cx.cercaTit, K.Mayus(L["Mientras estás aquí"]))
	end
	if #lista > 0 and tope > 0 then
		if conTitulo then
			cx.cercaTit:ClearAllPoints()
			cx.cercaTit:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", x, -y)
			cx.cercaTit:Show()
			y = y + 16
		else
			cx.cercaTit:Hide()
		end
		for i = 1, min(tope, #lista) do
			local v = lista[i]
			n = n + 1
			local f = filaCerca(cx, n)
			f.alfaCerca = v
			local texto = v.texto or ""
			if not conTitulo then texto = format(L["Mientras estás aquí: %s"], texto) end
			K.Escribir(f.Texto, texto)
			-- 1.3.7: en el compacto, dos líneas: con un nombre largo ya no se corta (80).
			local h = K.Parrafo(f.Texto, ancho - 18, 2)
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", x, -y)
			f:SetSize(ancho, h)
			f:Show()
			y = y + h + 4
		end
		y = y + 4
	else
		cx.cercaTit:Hide()
	end
	ocultarDesde(cx.cerca, n + 1)
	return y
end

local function ocultarPaso(cx)
	ocultarDesde(cx.metas, 1)
	for _, t in ipairs(cx.grupos) do t:Hide() end
	ocultarDesde(cx.cerca, 1)
	if cx.cercaTit then cx.cercaTit:Hide() end
	if cx.objeto then cx.objeto:Hide() end
end

---------------------------------------------------------------------------
-- La flecha: distancia y rumbo, en una línea
---------------------------------------------------------------------------

Rs.cercaFuera = {} -- lo de «Mientras estás aquí» que ya no quieres ver (en la sesión)

local RUMBOS = { L["al norte"], L["al noroeste"], L["al oeste"], L["al suroeste"],
	L["al sur"], L["al sureste"], L["al este"], L["al noreste"] }

local function rumbo(dn, dw)
	local grados = math.atan2(dw, dn) * 180 / math.pi -- 0 norte, 90 oeste
	return RUMBOS[floor(((grados + 22.5) % 360) / 45) + 1]
end

---------------------------------------------------------------------------
-- 1.5.5 (NAV4): lo que dice la flecha. Antes el rastreador y Hoy medían la recta a tu
-- velocidad (584 yd · 1 min 23 s) mientras la flecha decía lo que queda por el camino
-- (2494 yd · ≈ 6 min) y la ficha del mapa otra cosa. Ahora los tres leen la última
-- muestra de la flecha (N.Viaje.Muestra: lo que queda del camino) y el tiempo como ella
-- (Seguimiento.Remaining con esa distancia), igual que la ficha (Alfa_Mundo/Trayecto.lua).
-- Si N.Viaje no da V.UltimaMuestra, se envuelve V.Muestra una vez para anotar lo que
-- devolvió (pasa todo igual) y se le da V.UltimaMuestra: la ficha del mapa la lee también.
-- Sin una muestra reciente (la flecha escondida no muestrea), la recta de antes.
---------------------------------------------------------------------------
Rs.MUESTRA_VIGENTE = 2 -- s
local muestra = { en = -100 }
local function anotarMuestra(est, dist, a, dn, dw, medido, ...)
	muestra.en = GetTime and GetTime() or 0
	muestra.est, muestra.dist, muestra.medido = est, dist, medido
	local V = N.Viaje
	local ok, t = pcall(V.DestinoActual)
	muestra.destino = ok and t or nil
	return est, dist, a, dn, dw, medido, ...
end
local function instalarMuestra()
	local V = N.Viaje
	if type(V) ~= "table" or type(V.UltimaMuestra) == "function" then return end
	local orig = V.Muestra
	if type(orig) ~= "function" or type(V.DestinoActual) ~= "function" then return end
	V.Muestra = function(...) return anotarMuestra(orig(...)) end
	V.UltimaMuestra = function()
		if (GetTime and GetTime() or 0) - (muestra.en or -100) > Rs.MUESTRA_VIGENTE then return nil end
		local ok, t = pcall(V.DestinoActual)
		if not ok or t ~= muestra.destino then return nil end -- (otro destino: esa muestra ya no vale)
		return muestra.est, muestra.dist, muestra.medido
	end
end
Rs.InstalarMuestra = instalarMuestra
instalarMuestra()

-- -> yardas que quedan por el camino, segundos | false (la flecha no dice tiempo), norte, oeste
--    | nil (la flecha no está caminando)
-- 1.5.5 (equipo H1): el tiempo es el que pintó la flecha (4.º valor de V.UltimaMuestra: su
-- número, o false si ella no dice tiempo), también caminando (la flecha cuenta cuánto te
-- acercas) y con la tarjeta del muelle; norte, oeste (5.º y 6.º): para el rumbo (1.5.8: hacia
-- donde apunta la flecha, no al destino: antes decía «4395 yd al sur» con la flecha al oeste).
-- Sin lo que pintó, la cuenta de N.Viaje (V.SegundosFlecha: lo que diría la flecha).
function Rs.ComoLaFlecha()
	local V = N.Viaje
	if type(V) ~= "table" then return nil end
	instalarMuestra()
	if type(V.UltimaMuestra) ~= "function" then return nil end
	local ok, est, dist, medido, deFlecha, dn, dw = pcall(V.UltimaMuestra)
	if not ok or est ~= "travel" or type(dist) ~= "number" or dist < 0 then return nil end
	local segs
	if deFlecha == false then
		segs = false
	elseif type(deFlecha) == "number" then
		segs = deFlecha >= 0 and deFlecha < 36000 and deFlecha or nil
	elseif type(V.SegundosFlecha) == "function" then
		local ok2, s = pcall(V.SegundosFlecha, dist, medido)
		if ok2 and type(s) == "number" and s >= 0 and s < 36000 then segs = s end
	else
		local S = type(V.Seguimiento) == "function" and V.Seguimiento() or nil
		if type(S) == "table" and S.Active and S.Active() and S.Remaining then
			local ok2, s = pcall(S.Remaining, dist, medido)
			if ok2 and type(s) == "number" and s >= 0 and s < 36000 then segs = s end
		else
			local vel = type(V.Velocidad) == "function" and V.Velocidad() or nil
			if type(vel) == "number" and vel > 0 then segs = dist * (medido and 1 or (V.RODEO or 1.25)) / vel end
		end
	end
	-- (números que saca N.Viaje de lo que ya leyó: nada secreto; sin M.num, que pregunta al juego)
	if type(dn) ~= "number" or type(dw) ~= "number" or (dn == 0 and dw == 0) then dn, dw = nil, nil end
	return dist, segs, dn, dw
end

-- 1.5.9b: cómo llegas, si lo que falta del viaje no es solo caminar: lo que toca tomar (grifo, barco, portal…), con las
-- palabras de la tarjeta de viaje (N.Viaje.TramoAhora), o la piedra de hogar; y en cuánto llegas al final.
-- -> texto, segundos | nil
function Rs.ComoLlego()
	local V, Vj = N.Viaje, M.Viaje
	if type(V) ~= "table" or type(V.Tramos) ~= "function" then return nil end
	local ok, legs, ci = pcall(V.Tramos)
	if not ok or type(legs) ~= "table" then return nil end
	local cual, suma = nil, 0
	for i = ci or 1, #legs do
		local leg = legs[i]
		if not cual and leg.kind ~= "walk" then cual = leg end
		suma = suma + (tonumber(leg.seconds) or 0)
	end
	if not cual then return nil end
	local t
	if type(V.TramoAhora) == "function" then
		ok, t = pcall(V.TramoAhora)
		if not ok then t = nil end
	end
	local texto = type(t) == "table" and (t.toma or t.haz) or nil
	if type(texto) ~= "string" or texto == "" then texto = cual.kind ~= "lift" and Vj and Vj.TextoTramo and Vj.TextoTramo(cual) or nil end
	if not texto then return nil end
	local _, seg = Rs.ComoLaFlecha()
	if seg == nil and suma > 0 then seg = suma end
	return texto, seg or nil
end

-- -> el texto de la línea de la flecha, o nil sin flecha.
-- 1.3.7: la distancia y el rumbo hasta la flecha, en un solo lugar (104):
-- el rastreador y Hoy (AlfaRuta.Distancia) dicen lo mismo. «Ya llegaste»
-- cuando la flecha lo dice (su modo de llegada, 103); sin flecha a la vista,
-- por el radio del destino. -> texto, tono, a qué (label) | nil sin flecha
function Rs.Distancia()
	local Nav = N.Viaje
	if type(Nav) ~= "table" or type(Nav.DestinoActual) ~= "function" then return nil end
	local ok, t = pcall(Nav.DestinoActual)
	if not ok or type(t) ~= "table" then return nil end
	local label = type(t.label) == "string" and t.label ~= "" and t.label or nil
	local Cp = N.Cliente
	if type(Cp) == "table" then
		if type(Cp.EnInstancia) == "function" and Cp.EnInstancia() then return L["En una instancia: la flecha vuelve al salir"], "neutro", nil end
		if type(Cp.EnVuelo) == "function" and Cp.EnVuelo() then return L["En vuelo: la flecha sigue al bajar"], "neutro", label end
	end
	-- 1.5.9b: si el viaje no es solo caminar, cómo llegas («Vuela a Refugio de la Zaga»)
	local como, falta = Rs.ComoLlego()
	if como then return como, "neutro", label, falta end
	local dn, dw
	if type(Nav.Desfase) == "function" then
		local ok2, a, b = pcall(Nav.Desfase)
		if ok2 then dn, dw = tonumber(a), tonumber(b) end
	end
	if not (dn and dw) then
		local zona = type(Nav.ZonaDestino) == "function" and Nav.ZonaDestino() or nil
		return type(zona) == "string" and zona ~= "" and format(L["Lejos de aquí: %s"], zona) or L["Lejos de aquí"], "neutro", label
	end
	local d = math.sqrt(dn * dn + dw * dw)
	local area = tonumber(t.area)
	if area and area > 0 then d = d > area and d - area or 0 end
	-- El modo de la flecha (llegaste / buscando): la flecha de Alfa (N.Viaje.Flecha, 1.5.0).
	local flecha = type(N.Viaje.Flecha) == "function" and N.Viaje.Flecha() or nil

	local modo = type(flecha) == "table" and type(flecha.GetMode) == "function" and select(2, pcall(flecha.GetMode)) or nil
	if type(modo) ~= "string" then modo = nil end
	local llego
	if modo then llego = (modo == "arrived" or modo == "search") else llego = d <= (tonumber(t.r) or 8) end
	if llego then return L["Ya llegaste"], "exito", label end
	-- 1.5.5 (NAV4): lo que queda por el camino, en cuánto y hacia dónde, como la flecha y la
	-- ficha del mapa (equipo H1: su tiempo y su rumbo, también caminando)
	local porCamino, seg, hn, hw = Rs.ComoLaFlecha()
	if porCamino then
		d = porCamino
		if hn and hw then dn, dw = hn, hw end
	end
	local txt
	if type(N.Viaje.Distancia) == "function" then
		-- (la flecha escribe las yardas redondeadas: igual aquí)
		local ok3, r = pcall(N.Viaje.Distancia, porCamino and floor(d + 0.5) or d)
		if ok3 and type(r) == "string" then txt = r end
	end
	if seg == false then
		seg = nil -- (la flecha no dice tiempo: el rastreador tampoco)
	elseif not seg then
		-- 1.3.9 (74): y en cuánto llegas, a tu paso. 1.5.5 (NAV11): la cuenta de todo Alfa
		-- (la recta × 1,25 a tu paso, como la flecha parada), antes la recta / tu paso. Tu paso
		-- medido en los últimos 5 s vale: el latido pinta cada segundo.
		seg = M.SegundosRecta(d, 5)
	end
	return (txt or format(L["%d yardas"], floor(d + 0.5))) .. " " .. rumbo(dn, dw), "neutro", label, seg -- 1.3.2: traducido
end

-- 1.3.9 (74): un tiempo de camino igual en todo Alfa: «45 s», «1 min 20 s»
-- en los últimos dos minutos y «unos 12 min» antes (N.Duracion redondo),
-- como la flecha.
function Rs.Tiempo(seg)
	seg = tonumber(seg)
	if not seg or seg <= 0 then return nil end
	return N.Duracion(seg, seg >= 120)
end

-- 1.5.5 (PL11/NAV5): ¿a qué meta del paso que se ve va la flecha? -> su número | nil (la
-- flecha va a otro lado: otro paso, «Llévame» de otro módulo, un clic en el mapa).
local function metaDeLaFlecha(v)
	if type(v) ~= "table" then return nil end
	local V = N.Viaje
	if type(V) ~= "table" or type(V.DestinoActual) ~= "function" then return nil end
	local ok, t = pcall(V.DestinoActual)
	if not ok or type(t) ~= "table" then return nil end
	local mia = type(Gu.EsMiDestino) == "function" and Gu.EsMiDestino(t)
	if mia and t.stepIndex == v.index and tonumber(t.goalIndex) then return tonumber(t.goalIndex) end
	return nil
end
Rs.MetaDeLaFlecha = metaDeLaFlecha

-- La línea de la flecha: la distancia y el rumbo y, si el camino pasa de un
-- minuto, en cuánto llegas («120 yd al norte · 1 min 20 s»).
-- 1.5.5: y a dónde va, si no es a una meta del paso que se ve (ajeno: su etiqueta).
local function textoFlecha(v)
	local t, tono, label, seg = Rs.Distancia()
	local ajeno
	if t and type(label) == "string" and label ~= "" then
		if v and not metaDeLaFlecha(v) or not v and cxR and cxR.solo and not Rs.FlechaAlPlan() then ajeno = label end
	end
	if t and tono == "neutro" and seg and seg >= 60 then
		-- (1.5.5: «distancia · tiempo» en un solo texto solo si no caben en su columna, al
		-- escribirlo: armarlo cada segundo era basura de más con el tiempo a la vista)
		return t, t, Rs.Tiempo(seg), ajeno
	end
	return t, t, nil, ajeno
end

-- 1.4.0 (80): la línea de la flecha, discreta: la distancia a la izquierda y
-- el tiempo a la derecha (en su columna, como los conteos). Si no caben
-- juntos, una sola línea con «·».
local function escribirFlecha(fl, completo, dist, tiempo)
	fl.alfaCompleto, fl.alfaDist, fl.alfaTiempo = completo, dist, tiempo -- 1.4.5: lo que dice (latido)
	if tiempo then
		K.Escribir(fl.Texto, dist)
		K.Escribir(fl.Tiempo, tiempo)
		fl.Tiempo:Show()
		local libre = K.num(fl:GetWidth(), ANCHO) - IZQ_META - K.AnchoTexto(fl.Tiempo) - K.ESP.s
		if K.AnchoTexto(fl.Texto) <= libre then
			fl.Texto:SetPoint("RIGHT", fl.Tiempo, "LEFT", -K.ESP.s, 0)
			return
		end
	end
	fl.Tiempo:Hide()
	fl.Texto:SetPoint("RIGHT", fl, "RIGHT", 0, 0)
	K.Escribir(fl.Texto, tiempo and (dist .. "  \194\183  " .. tiempo) or completo)
end

-- 1.5.5 (PL11/NAV5): la línea de la flecha bajo las metas (y, si la flecha no va a una
-- meta del paso que se ve, a dónde va: «La flecha va a: Llévame…», para que nunca parezca
-- la distancia de la meta de arriba). -> la y de abajo
local function ponerFlecha(v, x, y, ancho)
	local fl = ui.flecha
	ui.flechaAjeno = nil
	if not ui.conFlecha then return y end
	local t, dist, tiempo, ajeno = textoFlecha(v)
	if not t then return y end
	fl:ClearAllPoints()
	fl:SetPoint("TOPLEFT", F, "TOPLEFT", x, -(y + 8))
	fl:SetWidth(ancho)
	escribirFlecha(fl, t, dist, tiempo)
	fl:Show()
	y = y + 26
	if ajeno and fl.Destino then
		ui.flechaAjeno = ajeno
		K.Escribir(fl.Destino, format(L["La flecha va a: %s"], ajeno))
		fl.Destino:ClearAllPoints()
		fl.Destino:SetPoint("TOPLEFT", fl, "BOTTOMLEFT", IZQ_META, -2)
		y = y + K.Parrafo(fl.Destino, ancho - IZQ_META, 2) + 2
		fl.Destino:Show()
	elseif fl.Destino then
		fl.Destino:Hide()
	end
	return y
end

-- Cada segundo, mientras el rastreador compacto se ve: solo el texto; si la
-- línea aparece o se va, se acomoda todo.
-- 1.5.0 (carga contra la 1.4.6): lo que dijo el latido de antes, en números (sin armar textos):
-- el mismo destino, su etiqueta, el modo de la flecha y la yarda en que estabas.
local ult = { t = nil, label = nil, modo = nil, dn = nil, dw = nil, camino = nil }
local function sinCambio()
	local V = N.Viaje
	if not (V and V.DestinoActual and V.Desfase) then return false end
	local t0 = V.DestinoActual()
	local dn, dw = V.Desfase()
	local fl = V.Flecha and V.Flecha()
	local modo = fl and fl.GetMode and fl.GetMode() or nil
	-- (1.5.5: y lo que queda por el camino: se rehace aunque no te muevas)
	local camino = Rs.ComoLaFlecha()
	camino = camino and floor(camino) or nil
	local igual = t0 ~= nil and t0 == ult.t and t0.label == ult.label and modo == ult.modo and dn ~= nil and ult.dn ~= nil
		and floor(dn) == floor(ult.dn) and floor(dw) == floor(ult.dw) and camino == ult.camino
	ult.t, ult.label, ult.modo, ult.dn, ult.dw, ult.camino = t0, t0 and t0.label, modo, dn, dw, camino
	return igual
end

local function latido()
	if not (F and F:IsShown() and ui.flecha) then return end
	if ui.acciones and Rs.Acoplar then Rs.Acoplar() end -- (otra escala, otra resolución: los botones, en su sitio)
	-- (parado frente al mismo destino: nada que medir ni escribir, ni un texto nuevo)
	if ui.flecha:IsShown() and sinCambio() then return end
	local t, dist, tiempo, ajeno
	if ui.conFlecha and (compacto() or Rs.Plegada()) then t, dist, tiempo, ajeno = textoFlecha(cxR and cxR.vista) end
	if (t ~= nil) ~= ui.flecha:IsShown() then Rs.Luego() return end
	-- 1.5.5: la flecha se fue a otro lado (o volvió a una meta del paso): se acomoda todo
	if t and (ajeno or false) ~= (ui.flechaAjeno or false) then Rs.Luego() return end
	if t and not ajeno and cxR and cxR.vista and metaDeLaFlecha(cxR.vista) ~= cxR.flechaMeta then Rs.Luego() return end
	-- 1.4.5 (16): parado (o con la misma cuenta), la línea ya dice eso: no se
	-- vuelve a escribir ni a medir.
	local fl = ui.flecha
	if t and fl.alfaCompleto == t and fl.alfaDist == dist and fl.alfaTiempo == tiempo then return end
	if t then escribirFlecha(fl, t, dist, tiempo) end
end

---------------------------------------------------------------------------
-- Construir el rastreador
---------------------------------------------------------------------------

-- El botón de buscar cerca se ve con rutas.cercaBoton; el título llega hasta
-- el primer botón a la vista.
function Rs.BotonCerca()
	local c = ui.cab
	if not c then return end
	local ver = M.Cerca ~= nil and N.Ajuste(M.ID .. ".cercaBoton") ~= false
	c.Cerca:SetShown(ver)
	-- Hasta el primer botón (cerrar, el menú y buscar cerca: 22 px cada uno),
	-- sin encimarse: el nombre en hasta dos renglones (la cabecera crece,
	-- cabecera()), y entero al pasar el ratón por la cabecera.
	local botones = 8 + 22 + 2 + 22 + (ver and (2 + 22) or 0)
	c.alfaAnchoTitulo = ANCHO - botones - 6 - (PAD + 24)
	c.Titulo:SetJustifyH("LEFT")
	c.Sub:SetJustifyH("LEFT")
	c.Sub:SetWordWrap(false)
	c.Sub:SetWidth(c.alfaAnchoTitulo)
	if F and F:IsShown() and Rs.Luego then Rs.Luego() end
end

local construirFin -- 1.3.8: la tarjeta del cierre (más abajo, junto a su pintado)

---------------------------------------------------------------------------
-- 1.5.1: ancho, escala y opacidad (Ajustes › Misiones › El rastreador)
---------------------------------------------------------------------------
-- El ancho va de 300 a 440 (de fábrica 344); la escala, la suya por la de todas
-- las ventanas de Alfa (nucleo.escalaVentanas); la opacidad, la de su fondo. Al
-- cambiar la escala, su esquina de arriba a la izquierda se queda donde estaba.
local ANCHO_MIN, ANCHO_MAX = 300, 440
-- 1.5.5: siempre el token del Kit (K.OPACIDAD.hud); 0.85 es el mismo valor, por si faltara.
local function fondoBase() return (type(K.OPACIDAD) == "table" and tonumber(K.OPACIDAD.hud)) or 0.85 end
function Rs.AplicarTamano()
	local a = tonumber(N.Ajuste(M.ID .. ".rastreadorAncho")) or 344
	ANCHO = max(ANCHO_MIN, min(ANCHO_MAX, floor(a + 0.5)))
	if not F then return end
	F:SetWidth(ANCHO)
	local e = tonumber(N.Ajuste(M.ID .. ".rastreadorEscala")) or 1
	e = max(0.7, min(1.5, e)) * (K.EscalaVentanas and K.EscalaVentanas() or 1)
	local antes = K.num and K.num(F:GetScale(), 1) or (F:GetScale() or 1)
	if math.abs(antes - e) > 0.001 then
		local l, t = F:GetLeft(), F:GetTop()
		F:SetScale(e)
		if l and t and type(datos().rastreador) == "table" then
			local ox, oy = esquina()
			F:ClearAllPoints()
			F:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l * antes / e - ox, t * antes / e - oy)
			guardarLugar()
		end
	end
	-- (la opacidad de las piezas que acompañan al jugar, K.OPACIDAD.hud, por la tuya)
	local o = tonumber(N.Ajuste(M.ID .. ".rastreadorOpacidad")) or 1
	F.caja:Estilo({ alfaFondo = max(0.15, min(1, fondoBase() * o)) })
	Rs.BotonCerca()
end

---------------------------------------------------------------------------
-- 1.5.1: «Atenuar» en combate (ui.combat = "fade"): tenue y sin tomar el ratón
---------------------------------------------------------------------------
-- Antes solo «Ocultar» hacía algo. Atenuado, nada del rastreador toma el clic ni la
-- rueda (pasan al mundo: la cámara, los enemigos); al terminar la pelea vuelve lo
-- que tenía cada pieza. Nada protegido: son marcos de Alfa.
local ATENUADO = 0.35
-- (1.7.0: se anota aquí, antes que nadie: PLAYER_REGEN_DISABLED llega un poco antes del candado
-- del juego y en ese momento InCombatLockdown() todavía dice que no; «Ocultar en combate» no ocultaba)
local pelea = false
N.Evento("PLAYER_REGEN_DISABLED", function() pelea = true end)
N.Evento("PLAYER_REGEN_ENABLED", function() pelea = false end)
local function enPelea() return pelea or (InCombatLockdown and InCombatLockdown()) or false end
local apagados, ruedas = {}, {}
function Rs.Atenuado()
	return enPelea() and N.Ajuste("ui.combat") == "fade"
end
local function bajarRaton(fr)
	if fr.IsProtected and fr:IsProtected() then return end
	if fr:IsMouseEnabled() then apagados[fr] = true fr:EnableMouse(false) end
	if fr.IsMouseWheelEnabled and fr:IsMouseWheelEnabled() then ruedas[fr] = true fr:EnableMouseWheel(false) end
	for _, c in ipairs({ fr:GetChildren() }) do bajarRaton(c) end
end
function Rs.Atenuar()
	if not F then return end
	local C = rawget(_G, "AlfaComodidades")
	if type(C) == "table" and C.BotonesTenue then C.BotonesTenue(Rs.Atenuado()) end -- (1.7.7: los botones del paso, con él)
	if Rs.Atenuado() then
		F:SetAlpha(ATENUADO)
		bajarRaton(F)
	else
		F:SetAlpha(1)
		for fr in pairs(apagados) do fr:EnableMouse(true) apagados[fr] = nil end
		for fr in pairs(ruedas) do fr:EnableMouseWheel(true) ruedas[fr] = nil end
	end
end

-- 1.7.0: «Tu ruta» en marcha (Hacer.lua) -> { i, total, paso, ... } | nil
local function enRuta()
	local H = M.Hacer
	return H and H.Ruta and H.Ruta() or nil
end
function Rs.EnRuta() return enRuta() ~= nil end -- (1.8.5: Lineas.lua; un campo, no un local: el archivo está al tope)

---------------------------------------------------------------------------
-- 1.7.0: la fila «Ahora», con los botones del paso dentro
---------------------------------------------------------------------------
-- Toxic: «integrarlo en el mismo recuadro, para que no esté flotando todo por todos lados». Los
-- botones (apuntar, el objeto del paso, lo que empieza una misión, la piedra, el raro) los arma
-- Comodidades/Botones.lua; esta fila les da su lugar y dice en palabras qué hace el más útil (o
-- el que tiene el ratón encima). En la pelea el juego no deja mover un botón seguro: la fila se
-- queda a su altura y el recuadro clavado donde está hasta que termina.
local FILA_AHORA, FILA_BOTONES = 16, 32
local BOTON, ENTRE = 28, 4 -- (los de Comodidades/Botones.lua: TAM_DENTRO, SEP_DENTRO)

local function comodidades()
	local C = rawget(_G, "AlfaComodidades")
	return type(C) == "table" and type(C.Acoplar) == "function" and C or nil
end

-- ¿Hay botones del paso dentro del recuadro? -> las acciones (Bt.Acciones) | nil
function Rs.Botones() return ui.acciones end

local function acoplar()
	local C = comodidades()
	if not (C and F and F:IsVisible() and ui.yAhora) then return nil end
	return C.Acoplar(F, PAD, ui.yAhora)
end
-- En la pelea, con botones: la fila no se mueve, así que nada de arriba puede crecer ni aparecer.
local function filaFija() return ui.acciones ~= nil and ui.yAhora ~= nil and enPelea() end
-- 1.7.7 (R): el recuadro solo informa; Comodidades/Botones.lua decide. Sin el recuadro a la vista se guardan con él
-- (su tecla sigue). Escondido SOLO por la pelea (ui.combat = «hide» y nada más lo escondería), razón «pelea»: se
-- quedan donde están, ahí es donde los usas. Antes, cualquier escondida en la pelea contaba como «pelea».
local function desacoplar()
	local C = comodidades()
	if not C then return end
	local soloPelea = enPelea() and N.Ajuste("ui.combat") == "hide" and not N.Oculto() and Rs.DebeVerseSinPelea()
	C.Acoplar(nil, nil, nil, soloPelea and "pelea" or nil)
end

local function textoAccion(ac)
	for _, a in ipairs(ac) do if a.boton == ui.sobreBoton then return a.texto end end
	return (ac.primera or ac[1]).texto
end

-- sobre: lo que dice la fila («Ahora · Costasur»), o nil sin paso; conMenu: con el «···»;
-- soloBotones: sin botones, sin fila (plegada). -> la y de abajo
local function pintarAhora(sobre, x, y, ancho, conMenu, soloBotones)
	if not filaFija() then ui.yAhora = y end
	local ac = acoplar()
	ui.acciones = ac
	if ac then y = max(y, ui.yAhora) end
	local n = ac and #ac or 0
	if n == 0 and (soloBotones or not sobre) then
		ui.sobrePaso:Hide()
		ui.accion:Hide()
		ui.pasoMenu:Hide()
		return y
	end
	local wb = n * (BOTON + ENTRE)
	K.Escribir(ui.sobrePaso, K.Mayus(sobre or L["A la mano"]))
	ui.sobrePaso:ClearAllPoints()
	ui.sobrePaso:SetPoint("TOPLEFT", F, "TOPLEFT", x, -(y + 2))
	-- 1.4.8 (U49): «⋯» en la misma línea, a la derecha (sin encimarse al texto).
	ui.sobrePaso:SetWidth(ancho - wb - (conMenu and 22 or 0))
	ui.sobrePaso:Show()
	ui.pasoMenu:ClearAllPoints()
	ui.pasoMenu:SetPoint("TOPRIGHT", F, "TOPLEFT", x + ancho - wb, -y)
	ui.pasoMenu:SetShown(conMenu and true or false)
	if n == 0 then
		ui.accion:Hide()
		return y + FILA_AHORA
	end
	-- (el alto, el del texto más largo: al pasar el ratón de un botón a otro, nada brinca)
	local h = 0
	for _, a in ipairs(ac) do
		K.Escribir(ui.accion, a.texto)
		h = max(h, K.Parrafo(ui.accion, ancho - wb - 4, 2))
	end
	K.Escribir(ui.accion, textoAccion(ac))
	ui.accion:ClearAllPoints()
	ui.accion:SetPoint("TOPLEFT", F, "TOPLEFT", x, -(y + FILA_AHORA))
	ui.accion:Show()
	return y + max(FILA_BOTONES, FILA_AHORA + h + 4)
end

-- El ratón sobre uno de los botones: la fila dice qué hace ese.
N.Escuchar("ALFA_BOTON_SOBRE", function(b)
	ui.sobreBoton = b
	if F and F:IsShown() and ui.acciones then K.Escribir(ui.accion, textoAccion(ui.acciones)) end
end)
N.Escuchar("ALFA_BOTONES", function() if F and F:IsShown() and Rs.Luego then Rs.Luego() end end)

Rs.Acoplar = acoplar
Rs.AcoplarMedido = N.Medir(acoplar, "OnUpdate Rutas: mover el recuadro") -- (1.7.9, 25; un campo: el archivo ya tiene 200 locales)

-- Mover el recuadro: los botones van con él. En la pelea no se pueden mover, así que él tampoco.
local function moverRecuadro(c)
	if N.ArrastreBloqueado and N.ArrastreBloqueado() then return end
	if ui.acciones and enPelea() then return end
	F:StartMoving()
	if ui.acciones then c:SetScript("OnUpdate", Rs.AcoplarMedido) end
end
local function soltarRecuadro(c)
	c:SetScript("OnUpdate", nil)
	F:StopMovingOrSizing()
	guardarLugar()
	acoplar()
end
-- Y clavado: pegado al borde de abajo de la pantalla, al crecer se subía solo y se apartaba de ellos.
local clavado = false
N.Evento("PLAYER_REGEN_DISABLED", function()
	if not (F and F:IsShown() and ui.acciones) or clavado then return end
	if ui.cab:GetScript("OnUpdate") then soltarRecuadro(ui.cab) end
	local l, t = F:GetLeft(), F:GetTop()
	if not (l and t) then return end
	clavado = true
	local ox, oy = esquina()
	F:ClearAllPoints()
	F:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l - ox, t - oy)
	F:SetClampedToScreen(false)
end)
N.Evento("PLAYER_REGEN_ENABLED", function()
	if not clavado then return end
	clavado = false
	F:SetClampedToScreen(true)
	ponerEnSuLugar()
	if Rs.Luego then Rs.Luego() end -- (y los botones, a su fila)
end)

---------------------------------------------------------------------------
-- 1.5.1: «Lo que sigue»: los 1-2 pasos que vienen, tenues, con clic
---------------------------------------------------------------------------
-- (ui.upcoming: cuántos, de 0 a 2; ui.upcomingOpen en falso los quita). 1.7.0: los mismos con el
-- ratón encima y sin él, para que nada se mueva: uno, o dos en la vista amplia y en «Tu ruta».
local function filaSiguiente(i)
	local b = ui.siguientes[i]
	if b then return b end
	b = CreateFrame("Button", nil, F)
	b:SetHeight(16)
	b.Icono = K.Icono(b, "ic-huella", 10, "textoTenue")
	b.Icono:SetPoint("LEFT", b, "LEFT", 4, 0)
	b.Texto = K.Texto(b, "pequeno", "textoTenue")
	b.Texto:SetPoint("LEFT", b, "LEFT", IZQ_META, 0)
	b.Texto:SetPoint("RIGHT", b, "RIGHT", 0, 0)
	b.Texto:SetJustifyH("LEFT")
	b.Texto:SetWordWrap(false)
	b:SetScript("OnClick", function(self) if self.alfaPaso then Gu.Ir(self.alfaPaso) end end)
	b:SetScript("OnEnter", function(self) K.ColorTexto(self.Texto, "texto") end)
	b:SetScript("OnLeave", function(self) K.ColorTexto(self.Texto, "textoTenue") end)
	K.ConInfo(b, L["Lo que sigue"], L["Clic: mira ese paso. Tu paso de ahora no cambia."])
	ui.siguientes[i] = b
	return b
end

-- 1.7.0: qué vas a hacer en ese paso, no solo cómo se llama (en «Tu ruta», un paso se llama como quien te atiende o
-- como su misión: «Luego: Grimand Elmore» no decía a qué vas) -> { la más completa, ..., la más corta }
local SIN_QUIEN = { aceptar = L["Acepta %s"], entregar = L["Entrega %s"] }
-- antes: las misiones que ya habrás hecho al llegar: de esas solo queda entregarla (1.7.0: decía «Luego: Completa “X”
-- y 1 más» de la misma que estás haciendo).
local function loQueViene(v, antes)
	local meta, n, visto = nil, 0, {}
	for _, g in ipairs(v and v.objetivos or {}) do
		if antes and g.tipo == "entregar" and g.mision and antes[g.mision] then visto["hacer" .. g.mision] = true end
	end
	for _, g in ipairs(v and v.objetivos or {}) do
		-- (las partes de una misión son una sola cosa; y lo mismo dicho por cada lugar, «Ve a Filón de plata», también)
		local clave = g.tipo .. (g.mision or ":" .. (type(g.texto) == "string" and g.texto or tostring(g.indice)))
		if g.estado ~= "na" and g.estado ~= "hecha" and g.estado ~= "omitida" and g.tipo ~= "nota" and not visto[clave] then
			visto[clave] = true
			n = n + 1
			meta = meta or g
		end
	end
	local titulo = tituloPaso(v)
	local s = meta and meta.texto
	if type(s) ~= "string" or s == "" or Rs.SinTraducir(s) then return { titulo } end
	local corta = SIN_QUIEN[meta.tipo] and meta.mision and format(SIN_QUIEN[meta.tipo], M.Citar(M.TituloMision(meta.mision))) or s
	-- (si nada cabe entero, el título; cuando es solo el nombre de un personaje, «Habla con X»)
	local quien = meta.nombre == titulo and format(L["Habla con %s"], titulo) or titulo
	if n == 1 then return { s, corta, quien, titulo } end
	return { format(L["%s y %d más"], s, n - 1), format(L["%s y %d más"], corta, n - 1), corta, quien, titulo }
end

function Rs.QueHacer(v) return loQueViene(v)[1] end -- (Restablecer.lua lo dice al leer tu avance)

-- 1.5.9b: en una guía que te sigue, lo que viene de verdad (AlDia.Proximos).
local function pintarSiguientes(v, x, y, ancho, tope)
	local n = 0
	if v and N.Ajuste("ui.upcomingOpen") ~= false then
		local quiere = max(0, min(tope or 2, tonumber(N.Ajuste("ui.upcoming")) or 2))
		local total = Gu.Total() or 0
		local sig = quiere > 0 and v.index == vivo() and teSigue(Gu.Actual()) and M.AlDia.Proximos(quiere) or nil
		local k, s = v.index, 0
		local dicho = loQueViene(v)[1]
		local antes = {}
		local function haras(p) for _, g in ipairs(p and p.objetivos or {}) do if g.tipo == "hacer" and g.mision then antes[g.mision] = true end end end
		haras(v)
		while n < quiere do
			s = s + 1
			k = sig and sig[s] or (not sig and k + 1) or nil
			if not k or k > total then break end
			local e = estadoPaso(k)
			if e == "pendiente" or e == "vivo" then
				local vk = Gu.Vista(k)
				local textos = vk and loQueViene(vk, antes) or {}
				haras(vk)
				if textos[1] and textos[1] ~= "" and textos[1] ~= dicho then
					dicho = textos[1]
					n = n + 1
					local b = filaSiguiente(n)
					b.alfaPaso = k
					for _, t in ipairs(textos) do -- (la que quepa entera)
						K.Escribir(b.Texto, format(L["Luego: %s"], t))
						if K.AnchoTexto(b.Texto) <= ancho - IZQ_META then break end
					end
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
					b:SetWidth(ancho)
					b:Show()
					y = y + 16
				end
			end
		end
		if n > 0 then y = y + K.ESP.xs end
	end
	for i = n + 1, #(ui.siguientes or {}) do ui.siguientes[i]:Hide() end
	return y
end

local function construir()
	F = CreateFrame("Frame", "AlfaRastreador", K.Raiz())
	F:SetSize(ANCHO, 200)
	F:SetFrameStrata("MEDIUM")
	F:SetClampedToScreen(true)
	F:SetMovable(true)
	F:EnableMouse(true)
	F.caja = K.Caja(F, { fondo = "fondo", borde = "linea", corte = K.CORTE.panel })
	F.caja:Estilo({ alfaFondo = fondoBase() }) -- (1.5.1: el token del Kit; Rs.AplicarTamano le suma tu ajuste)
	-- 1.4.0 (70): sin la rayita corta de arriba: la cabecera es una banda completa (Banda.lua).
	cxR = nuevoCx(F)
	-- 1.4.0 (80): los globos de ayuda del rastreador (la cabecera, sus botones,
	-- las metas) salen a su lado, nunca encima de la cabecera ni de lo que hay
	-- arriba, y solo si el ratón se queda un momento (Kit/Basicos.lua).
	F.alfaInfoLado = F
	F.alfaInfoDemora = 0.6

	-- Cabecera (se arrastra)
	local c = CreateFrame("Frame", nil, F)
	ui.cab = c
	c:SetPoint("TOPLEFT", F, "TOPLEFT", 0, 0)
	c:SetPoint("TOPRIGHT", F, "TOPRIGHT", 0, 0)
	c:SetHeight(CAB)
	-- 1.4.0 (70): el título y sus datos adentro (sin Banda.lua, la rayita de antes)
	if M.Banda then
		c.Banda = M.Banda(c, K.CORTE.panel)
		c.Banda:Acomodar(CAB)
	else
		F.Marca = K.Marca(F, K.CORTE.panel, "acento", 28)
	end
	c:EnableMouse(true)
	c:RegisterForDrag("LeftButton")
	c:SetScript("OnDragStart", function() c.alfaArrastre = true moverRecuadro(c) end)
	c:SetScript("OnDragStop", function() soltarRecuadro(c) end)
	-- 1.3.7c: un clic (sin arrastrar) en la cabecera pliega o despliega la guía.
	c:SetScript("OnMouseDown", function() c.alfaArrastre = false end)
	c:SetScript("OnMouseUp", function(_, boton)
		if boton == "LeftButton" and not c.alfaArrastre then Rs.Uso("plegar") Rs.Plegar(not Rs.Plegada()) end
		c.alfaArrastre = false
	end)
	c.Icono = K.Icono(c, "ic-huella", 16, "acento")
	c.Icono:SetPoint("LEFT", c, "LEFT", PAD, 0)
	c.Cerrar = K.BotonIcono(c, "ic-cerrar", function() Rs.Uso("cerrar") Rs.OcultarConAviso() end, { tam = 22, icono = 10, ayuda = L["Ocultar la guía"] })
	c.Cerrar:SetPoint("RIGHT", c, "RIGHT", -8, 0)
	c.Menu = K.BotonIcono(c, "ic-mas", function(self) Rs.Uso("menu") menuGuia(self) end, { tam = 22, icono = 12, ayuda = L["Guías y planes"] })
	c.Menu:SetPoint("RIGHT", c.Cerrar, "LEFT", -2, 0)
	-- Buscar cerca (Cerca.lua): el vuelo, la posada, reparar... con la flecha.
	-- Con el pin de ubicación (no una lupa: se confundía con buscar texto).
	c.Cerca = K.BotonIcono(c, "ic-cerca", function(self) if M.Cerca then M.Cerca.Menu(self) end end,
		{ tam = 22, icono = 14, ayuda = L["Llévame a…"], ayudaTexto = L["El maestro de vuelo, la posada, reparar, el banco y más: el más cercano, con la flecha y la ruta."] })
	c.Cerca:SetPoint("RIGHT", c.Menu, "LEFT", -2, 0)
	c.Titulo = K.Texto(c, "encabezado", "texto")
	c.Titulo:SetPoint("TOPLEFT", c, "TOPLEFT", PAD + 24, -7)
	c.Sub = K.Texto(c, "pequeno", "textoTenue")
	c.Sub:SetPoint("TOPLEFT", c.Titulo, "BOTTOMLEFT", 0, -2)
	Rs.BotonCerca()
	-- El nombre completo de la guía (en la cabecera puede ir cortado) y,
	-- 1.3.7c, el clic para plegarla.
	K.ConInfo(c, function(self)
		return self.alfaNombre or L["Tu guía"], Rs.Plegada() and L["Clic: despliega la guía. Arrastra para moverla."]
			or L["Clic: pliega la guía y deja solo el paso de ahora. Arrastra para moverla."]
	end)
	-- (1.4.0: la línea de abajo es la de la banda, de lado a lado)
	c.Linea = c.Banda and c.Banda.Abajo or K.Linea(c, "linea")
	if not c.Banda then
		c.Linea:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", PAD, 0)
		c.Linea:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -PAD, 0)
	end
	-- 1.3.7c: el avance de la guía en la línea de la cabecera (lo lleno es lo
	-- hecho); 1.4.0 (70): en el borde de abajo de la banda, de lado a lado.
	c.Avance = K.Progreso(c, { alto = 3, tono = "acento" })
	c.Avance:SetPoint("BOTTOMLEFT", c.Banda or c, "BOTTOMLEFT", c.Banda and 0 or PAD, 0)
	c.Avance:SetPoint("BOTTOMRIGHT", c.Banda or c, "BOTTOMRIGHT", c.Banda and 0 or -PAD, 0)
	c.Avance:Hide()
	-- 1.4.0 (80): con la temática por bando, su tira (madera o piedra) bajo la
	-- cabecera, como en las ventanas de Alfa y en los avisos.
	if K.TiraBando then
		c.Tira = K.TiraBando(c, 3, "ARTWORK")
		c.Tira:SetPoint("TOPLEFT", c, "BOTTOMLEFT", 1, 0)
		c.Tira:SetPoint("TOPRIGHT", c, "BOTTOMRIGHT", -1, 0)
	end

	ui.huellas = K.Huellas(F, { tam = 11, max = 16, gap = 4 })

	-- El aviso sobre lo de ahora o, abajo, la sugerencia (la misma pieza: nunca hay dos a la vez)
	local b = CreateFrame("Frame", nil, F)
	ui.aviso = b
	b.caja = K.Caja(b, { fondo = "panel", borde = "linea", corte = K.CORTE.control })
	b.Linea = K.Linea(b, "linea")
	b.Linea:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
	b.Linea:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, 0)
	b.Barra = K.Progreso(b, { alto = 4, tono = "exito" })
	b.Barra:Hide()
	b.Franja = K.Plano(b, "acento", "ARTWORK", 1)
	b.Franja:SetWidth(2)
	-- 1.4.0 (70): de arriba abajo (antes, corta: 6 px adentro de cada lado),
	-- desde el corte de la esquina.
	b.Franja:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -(K.CORTE.control + 1))
	b.Franja:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 1, 1)
	b.Icono = K.Icono(b, "ic-aviso", 16, "aviso")
	b.Icono:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -10)
	b.Titulo = K.Texto(b, "etiqueta", "texto")
	b.Titulo:SetWordWrap(true)
	b.Texto = K.Texto(b, "pequeno", "textoSuave")
	b.Texto:SetWordWrap(true)
	b.Uno = K.Boton(b, "", nil, { tipo = "acento", tam = "chico" })
	b.Dos = K.Boton(b, "", nil, { tipo = "fantasma", tam = "chico" })
	-- 1.3.8: la X de las sugerencias (d.cerrar); su clic derecho, d.menu.
	-- En combate no toma el ratón (pintarAviso y PLAYER_REGEN_*).
	b.Cerrar = K.BotonIcono(b, "ic-cerrar", function(self, boton)
		local d = b.alfaDatos
		if not d then return end
		if boton == "RightButton" then
			if d.menu then K.Menu(self, d.menu, nil, function(fn) if type(fn) == "function" then fn() end end, 240) end
			return
		end
		local cerrar = b.alfaCerrar or d.cerrar
		if type(cerrar) == "function" then cerrar() end
		-- 1.4.0: `luego` es local más abajo; aquí era un global nil y la X tronaba.
		if Rs.Luego then Rs.Luego() end
	end, { tam = 18, ayuda = function()
		-- (1.7.0: la X de una sugerencia que traía «Ahora no» hace eso: vuelve si hay algo nuevo)
		local d = b.alfaDatos
		if d and b.alfaCerrar and b.alfaCerrar ~= d.cerrar then return L["Ahora no"], L["Te lo vuelvo a decir si hay algo nuevo."] end
		return L["Cerrar"], L["No te lo vuelvo a sugerir en esta sesión."]
	end })
	b.Cerrar:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b.Cerrar:SetPoint("TOPRIGHT", b, "TOPRIGHT", -5, -5)
	b.Cerrar:Hide()
	-- El clic derecho en la tarjeta: el mismo menú (solo si trae uno y fuera de combate).
	b:SetScript("OnMouseUp", function(self, boton)
		local d = self.alfaDatos
		if boton == "RightButton" and d and d.menu and not (InCombatLockdown and InCombatLockdown()) then
			K.Menu(self.Cerrar, d.menu, nil, function(fn) if type(fn) == "function" then fn() end end, 240)
		end
	end)
	b:EnableMouse(false)
	-- 1.7.0: lo largo de una sugerencia, al pasar el ratón.
	K.ConInfo(b, function(self)
		local d = self.alfaDatos
		if not (d and self.alfaFina and type(d.texto) == "string" and d.texto ~= "") then return nil end
		return d.titulo, d.texto
	end)

	-- Mi plan (Rs.PlanDeAhora; pintarPlan)
	local pl = CreateFrame("Button", nil, F)
	ui.plan = pl
	pl:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	pl.Linea = K.Linea(pl, "linea")
	pl.Linea:SetPoint("TOPLEFT", pl, "TOPLEFT", 0, 0)
	pl.Linea:SetPoint("TOPRIGHT", pl, "TOPRIGHT", 0, 0)
	pl.Icono = K.Icono(pl, "ic-lista", 16, "acento")
	pl.Nombre = K.Texto(pl, "pequeno", "textoSuave")
	pl.Titulo = K.Texto(pl, "cuerpo", "texto")
	pl.Cuenta = K.Texto(pl, "numero", "texto")
	pl.Cuenta:SetJustifyH("RIGHT")
	pl.Cuenta:SetWordWrap(false)
	pl.Texto = K.Texto(pl, "pequeno", "textoTenue")
	pl.Progreso = K.Progreso(pl, { alto = 3 })
	-- Lo que puedes hacer con él, al lado de su nombre: con su texto si cabe; si no, su ícono (y lo dice el globo).
	local pb = CreateFrame("Button", nil, pl)
	pl.Boton = pb
	pb:SetHeight(18)
	pb.Icono = K.Icono(pb, "ic-flecha", 10, "acento")
	pb.Icono:SetPoint("LEFT", pb, "LEFT", 4, 0)
	pb.Texto = K.Texto(pb, "pequeno", "acento")
	pb.Texto:SetWordWrap(false)
	pb.Texto:SetPoint("RIGHT", pb, "RIGHT", 0, 0)
	pb:SetScript("OnClick", function() local a = Rs.AccionPlan() if a then a[2]() end end)
	pb:SetScript("OnEnter", function(self) K.ColorTexto(self.Texto, "texto") end)
	pb:SetScript("OnLeave", function(self) K.ColorTexto(self.Texto, "acento") end)
	K.ConInfo(pb, function() local a = Rs.AccionPlan() return a and a[1] end)
	K.ZonaClic(pb)
	-- «Luego», cuando es lo único que sigues
	local ps = CreateFrame("Frame", nil, F)
	ui.planLuego = ps
	ps.Icono = K.Icono(ps, "ic-huella", 10, "textoTenue")
	ps.Icono:SetPoint("TOPLEFT", ps, "TOPLEFT", 4, -2)
	ps.Texto = K.Texto(ps, "pequeno", "textoTenue")
	ps.Texto:SetPoint("TOPLEFT", ps, "TOPLEFT", IZQ_META, 0)
	ps:Hide()
	pl.Uno = K.Boton(pl, "", nil, { tipo = "acento", tam = "chico", icono = "ic-flecha" })
	pl.Dos = K.Boton(pl, "", nil, { tipo = "fantasma", tam = "chico" })
	pl.velo = K.Velo(pl, K.CORTE.control, 0.04)
	pl.velo:Hide()
	pl:SetScript("OnEnter", function(self) self.velo:Show() end)
	pl:SetScript("OnLeave", function(self) self.velo:Hide() end)
	pl:SetScript("OnClick", function(self, boton) if boton == "RightButton" then Rs.MenuPlan(self) else Rs.VerPlan() end end)
	K.ConInfo(pl, function()
		local d = cxR.plan
		if not d then return nil end
		local l = { d.texto ~= "" and d.texto or nil }
		if d.total > 0 then l[#l + 1] = format(L["%d de %d metas"], d.hechas, d.total) end
		l[#l + 1] = L["Clic: abre tu plan para verlo o cambiarlo."]
		l[#l + 1] = L["Clic derecho: más opciones."]
		return d.nombre, table.concat(l, "\n")
	end)
	pl:Hide()

	-- El paso (1.4.0, 80: con su sobretítulo «PASO 4 · AHORA»)
	ui.sobrePaso = K.Texto(F, "mayus", "acento")
	ui.sobrePaso:SetJustifyH("LEFT")
	ui.sobrePaso:SetWordWrap(false)
	ui.sobrePaso:Hide()
	ui.accion = K.Texto(F, "pequeno", "textoSuave") -- 1.7.0: lo que hace el botón del paso
	ui.accion:SetJustifyH("LEFT")
	ui.accion:Hide()
	ui.paso = K.Texto(F, "subtitulo", "texto")
	ui.paso:SetWordWrap(true)
	-- 1.3.9 (73): clic derecho en el título del paso: el mismo menú que en sus metas.
	local pc = CreateFrame("Button", nil, F)
	ui.pasoClic = pc
	pc:SetAllPoints(ui.paso)
	pc:RegisterForClicks("RightButtonUp")
	local function menuDelPaso(dueno)
		local v = cxR.vista
		if not (v and ui.paso:IsShown()) then return end
		local g = metasAbiertas(v)[1] or (v.goals or {})[1]
		if not g then return end
		dueno.alfaMeta, dueno.alfaPaso = g, v.index
		menuMeta(dueno)
	end
	pc:SetScript("OnClick", function(self) menuDelPaso(self) end)
	-- 1.4.8 (U49): «⋯» a la derecha de «PASO 4 · AHORA»: el mismo menú del clic
	-- derecho, a la vista para quien no sabe que existe (en la vista de lo
	-- esencial, al pasar el ratón).
	local pm = K.BotonIcono(F, "ic-lista", function(self)
		if InCombatLockdown and InCombatLockdown() then
			M.TrasPelea(L["Más opciones de este paso"], "menuPaso", function() if self:IsShown() then menuDelPaso(self) end end)
			return
		end
		menuDelPaso(self)
	end, { tam = 18, ayuda = L["Más opciones de este paso"], ayudaTexto = L["Lo mismo que el clic derecho en el paso: llévame, omitir, verlo en el mapa, abandonar…"] })
	ui.pasoMenu = pm
	pm.Icono:SetAlpha(0)
	pm.Puntos = K.Texto(pm, "etiqueta", "textoSuave")
	pm.Puntos:SetPoint("CENTER", pm, "CENTER", 0, 0)
	K.Escribir(pm.Puntos, "\194\183\194\183\194\183")
	pm:HookScript("OnEnter", function(self) K.ColorTexto(self.Puntos, "texto") end)
	pm:HookScript("OnLeave", function(self) K.ColorTexto(self.Puntos, "textoSuave") end)
	pm:Hide()
	-- 1.3.9 (71): con el ratón encima se ve todo; al irse, solo lo esencial.
	F:HookScript("OnEnter", function() Rs.Encima(true) end)
	F:HookScript("OnLeave", function() Rs.Encima(false) end)
	ui.nota = K.Texto(F, "nota", "textoSuave")
	ui.nota:SetWordWrap(true)

	-- "y N más": lleva al detalle
	local mas = CreateFrame("Button", nil, F)
	ui.mas = mas
	mas.Texto = K.Texto(mas, "pequeno", "textoTenue")
	mas.Texto:SetPoint("LEFT", mas, "LEFT", 20, 0)
	mas:SetHeight(16)
	mas:SetScript("OnClick", function() Rs.AbrirDetalle() end)
	mas:SetScript("OnEnter", function(self) K.ColorTexto(self.Texto, "acento") end)
	mas:SetScript("OnLeave", function(self) K.ColorTexto(self.Texto, "textoTenue") end)

	-- La flecha
	local fl = CreateFrame("Frame", nil, F)
	ui.flecha = fl
	fl:SetHeight(16)
	fl.Icono = K.Icono(fl, "ic-flecha", 11, "acento")
	fl.Icono:SetPoint("LEFT", fl, "LEFT", 3, 0)
	fl.Texto = K.Texto(fl, "pequeno", "textoTenue")
	fl.Texto:SetPoint("LEFT", fl, "LEFT", IZQ_META, 0)
	fl.Texto:SetPoint("RIGHT", fl, "RIGHT", 0, 0)
	fl.Texto:SetJustifyH("LEFT")
	fl.Texto:SetWordWrap(false)
	-- 1.4.0 (80): el tiempo, a la derecha (en la columna de los conteos).
	fl.Tiempo = K.Texto(fl, "pequeno", "textoTenue")
	fl.Tiempo:SetPoint("RIGHT", fl, "RIGHT", 0, 0)
	fl.Tiempo:SetJustifyH("RIGHT")
	fl.Tiempo:SetWordWrap(false)
	fl.Tiempo:Hide()
	-- 1.5.5: a dónde va la flecha cuando no es a una meta del paso que se ve (ponerFlecha)
	fl.Destino = K.Texto(fl, "pequeno", "textoTenue")
	fl.Destino:SetJustifyH("LEFT")
	fl.Destino:SetWordWrap(true)
	fl.Destino:Hide()
	-- Una línea fina arriba la separa de las metas.
	fl.Linea = K.Linea(fl, "linea")
	fl.Linea:SetPoint("TOPLEFT", fl, "TOPLEFT", 0, 4)
	fl.Linea:SetPoint("TOPRIGHT", fl, "TOPRIGHT", 0, 4)

	-- Lo que la ruta agregó antes de la meta de ahora (una línea)
	local an = CreateFrame("Frame", nil, F)
	ui.antes = an
	an:SetHeight(16)
	an.Icono = K.Icono(an, "ic-info", 12, "aviso")
	an.Icono:SetPoint("LEFT", an, "LEFT", 2, 0)
	an.Texto = K.Texto(an, "pequeno", "textoSuave")
	an.Texto:SetPoint("LEFT", an, "LEFT", 20, 0)
	an.Texto:SetPoint("RIGHT", an, "RIGHT", 0, 0)

	-- Vacío (sin guía)
	ui.vacio = K.Vacio(F, { lobo = "dormido", titulo = L["No sigues ninguna guía"],
		texto = L["Elige qué quieres hacer y Alfa te lleva paso a paso."],
		accion = { texto = L["¿Qué quieres hacer?"], icono = "ic-lobo", alClic = function() if M.Asistente then M.Asistente.Abrir() end end } })

	-- 1.3.8: la tarjeta de «¡Terminaste esta guía!» (Rs.PintarFin).
	construirFin()

	-- El pie
	ui.detalle = K.Boton(F, L["Ver detalle"], function() Rs.Uso("detalle") Rs.AlternarDetalle() end,
		{ tipo = "fantasma", tam = "chico", ayuda = L["Todas las metas, notas y pasos de esta guía en otra ventana."] })
	-- 1.7.0: lo que ya hiciste, según el juego, sale de la ruta (Restablecer.lua).
	ui.leer = K.Boton(F, L["Leer mi avance"], function() Rs.Uso("leerAvance") if M.Restablecer then M.Restablecer.LeerAvance() end end,
		{ tipo = "fantasma", tam = "chico", ayuda = L["Le pregunto al juego qué misiones ya entregaste y cuáles llevas, y quito de aquí lo que ya hiciste."] })
	-- «Tu ruta»: antes iban en una tarjeta arriba del paso.
	ui.saltar = K.Boton(F, L["Saltar"], function() M.Hacer.Saltar() end,
		{ tipo = "fantasma", tam = "chico", ayuda = L["Salta esta parada: tu ruta sigue con la siguiente."] })
	ui.terminar = K.Boton(F, L["Terminar"], function() M.Hacer.Terminar() end,
		{ tipo = "fantasma", tam = "chico", ayuda = L["Cierra esta ruta: la flecha vuelve a tu guía."] })
	-- 1.7.1: una misión que elegiste (Seguida.lua).
	ui.dejar = K.Boton(F, L["Dejar de seguirla"], function() M.Seguida.Dejar() end,
		{ tipo = "fantasma", tam = "chico", ayuda = L["La misión sigue en tu registro. El recuadro y la flecha vuelven a lo que seguías antes."] })
	ui.omitir = K.Boton(F, L["Omitir"], function() Rs.Uso("omitir") Rs.Omitir() end, { tipo = "fantasma", tam = "chico", ayuda = L["Omite este paso: la guía sigue con el siguiente. Puedes volver a él desde «Ver detalle»."] })
	-- Engine.Next solo deja mirar el paso que sigue (la guía avanza sola).
	ui.siguiente = K.BotonIcono(F, "chevron-right", function() Gu.Siguiente() end,
		{ tam = K.ALTO.botonChico, ayuda = L["Ver el siguiente"], ayudaTexto = L["Solo para mirar: tu paso de ahora no cambia. Alfa avanza sola cuando lo cumples."] })
	-- 1.5.0 (oleada 3): mirar el paso de antes, aquí mismo (también con la rueda).
	ui.anterior = K.BotonIcono(F, "chevron-left", function() Gu.Anterior() end,
		{ tam = K.ALTO.botonChico, ayuda = L["Ver el anterior"], ayudaTexto = L["Solo para mirar. También con la rueda del ratón sobre la guía."] })
	ui.pieLinea = K.Linea(F, "linea")
	F:EnableMouseWheel(true)
	F:SetScript("OnMouseWheel", Rs.Rueda)

	F:SetScript("OnShow", function()
		est.pintadoAlMostrar = true
		Rs.Pintar()
		if not ui.reloj then ui.reloj = N.Ticker("rutas.rastreador", 1, latido) end
		N.Emitir("ALFA_RECUADRO", true) -- (1.7.7, mejora 4: el seguimiento del juego en mazmorras)
	end)
	F:SetScript("OnHide", function()
		if ui.reloj then ui.reloj:Cancel() ui.reloj = nil end
		desacoplar()
		N.Emitir("ALFA_RECUADRO", false)
	end)
	F:Hide()
	ui.siguientes = {}
	Rs.AplicarTamano()
	ponerEnSuLugar()
end

---------------------------------------------------------------------------
-- Lo que pide atención, uno a la vez
---------------------------------------------------------------------------
-- 1.7.0: d.ahora = true es una pregunta sobre lo que haces ahora (va bajo la flecha, con su texto
-- y sus botones); lo demás son sugerencias: una línea, abajo de todo.

-- Una misión del paso de ahora que el motor manda a tomar pero que todavía
-- no se puede tomar (la regla de la ruta). -> qid, texto | nil
-- Misiones bloqueadas: la que nunca será para ti y ya se omitió sola, o "armando" (pediste
-- «Llévame a lo que falta» y se arma su guía).
local resueltas = {}

local function aceptarBloqueado(v)
	if not (v and v.goals and M.Disp) then return nil end
	-- 1.5.0: una que espera a otra meta del mismo paso (entregar la de antes) no
	-- está bloqueada: solo si en el paso ya no queda nada que hacer.
	local activa = false
	for _, g in ipairs(v.goals) do
		if (g.status == "active" or g.status == "pending") and g.t ~= "accept" then activa = true break end
	end
	local bq, texto, imposible
	for _, g in ipairs(v.goals) do
		if g.t == "accept" and g.quest and (g.status == "active" or (g.status == "pending" and not activa)) then
			local ok, motivo, info = M.Disp.Estado(g.quest)
			-- "desconocida": las bases no cargaron o no está; ni se omite ni se bloquea.
			if not ok and motivo ~= "desconocida" then
				if not bq then bq, texto, imposible = g.quest, M.Disp.Texto(motivo, info), M.Disp.Imposible(motivo) end
			elseif g.status == "active" then
				activa = true -- 1.5.9b: otra de aquí sí la puedes tomar (la que no, cuando se abra)
			end
		end
	end
	if bq and activa and not imposible then return nil end
	return bq, texto, imposible
end
Rs._aceptarBloqueado = aceptarBloqueado

-- 1.2.6: el fin de guía al día. Si después terminaste lo que quedaba, ya es
-- «terminaste»; si el motor ya no tiene fin (abandonaste la última misión),
-- se quita. Antes se quedaba diciendo «quedaron 3 pasos» con la barra llena.
local function finAlDia()
	local fin = est.fin
	local m = fin and fin.modelo
	if not m then return end
	-- 1.5.9: y si ya vas en otra guía (antes «Final de Elwynn» tapaba el paso de la nueva).
	local g = Gu.Actual()
	if not g or (m.id and g.id ~= m.id) then est.fin = nil return end
	if not m.complete and M.GuiaTerminada and M.GuiaTerminada() then m.complete = true end
end
Rs.FinAlDia = finAlDia

-- 1.5.1: la pregunta de las misiones de grupo (behavior.groupQuests = "ask", de
-- fábrica): solo, en el paso de ahora, una de élite o de grupo: «La haré» o
-- «Saltarla» (la saca de la ruta, con Deshacer). La respuesta se recuerda por
-- misión (rutas: grupoRespuesta[q]) y no vuelve a preguntar. En grupo, en la
-- pelea o en modo foco no pregunta.
local function enGrupo()
	if not IsInGroup then return false end
	local ok, si = pcall(IsInGroup)
	return ok and N.Leer(si) == true
end
function Rs.RespuestaGrupo(q) local r = datos().grupoRespuesta return type(r) == "table" and r[tonumber(q) or 0] or nil end
function Rs.ResponderGrupo(q, r)
	q = tonumber(q)
	if not q then return end
	local d = datos()
	d.grupoRespuesta = type(d.grupoRespuesta) == "table" and d.grupoRespuesta or {}
	d.grupoRespuesta[q] = r
end
local function preguntaGrupo(v, live)
	if not (v and live and v.index == live) or N.Ajuste("behavior.groupQuests") ~= "ask" then return nil end
	if enGrupo() or (M.Grupo and M.Grupo.EnPelea and M.Grupo.EnPelea()) or (M.Foco and M.Foco.Activo()) then return nil end
	if Rs.EsMision(Gu.Actual()) then return nil end -- (1.7.1: la elegiste tú: no se pregunta si la haces)
	for _, g in ipairs(v.goals or {}) do
		local q = tonumber(g.quest)
		if q and (g.t == "complete" or g.t == "accept") and (g.status == "active" or g.status == "pending")
			and not Rs.RespuestaGrupo(q) and not (Gu.MisionOmitida and Gu.MisionOmitida(q)) and Rs.DeGrupo(g) then
			local titulo = M.TituloMision(q)
			-- (1.7.7, mejora 19: la única pregunta; «es de élite» va aquí, y la tarjeta de élite ya no sale después)
			local pg = (type(g.grupo) == "table" and g.grupo) or (type(g.party) == "table" and g.party)
			local elite = pg and pg.kind == "elite"
			if not pg then -- (sin dato de la guía, lo dice el juego: la misma fuente que Rs.DeGrupo)
				local f = C_QuestLog and C_QuestLog.GetQuestTagInfo
				local ok, info = false, nil
				if type(f) == "function" then ok, info = pcall(f, q) end
				elite = ok and type(info) == "table" and N.Leer(info.isElite) == true
			end
			return { ahora = true, tono = "mazmorra", icono = "ic-manada", clave = "grupo:" .. q,
				titulo = format(L["%s pide grupo"], M.Citar(titulo)),
				texto = elite and L["Es de élite. ¿La haces con tu manada o la saltas?"] or L["¿La haces con tu manada o la saltas?"],
				uno = { L["La haré"], function() Rs.ResponderGrupo(q, "hacer") if Rs.Luego then Rs.Luego() end end },
				dos = { L["Saltarla"], function() Rs.ResponderGrupo(q, "saltar") Rs.OmitirMision(q, titulo) if Rs.Luego then Rs.Luego() end end } }
		end
	end
	return nil
end

local function aviso(v, live)
	finAlDia()
	local fin = est.fin
	if fin and fin.modelo then
		local m = fin.modelo
		local texto = m.complete and L["Terminaste esta guía."] or quedaron(m.undone)
		if m.carried and #m.carried > 0 then
			texto = texto .. " " .. M.Plural(#m.carried, L["Guarda %d misión: la entregas en una guía que sigue."], L["Guarda %d misiones: las entregas en una guía que sigue."])
		end
		-- 1.2.9: sin una que siga en el motor, Alfa propone la siguiente para tu nivel (Siguiente.lua).
		-- 1.3.7: también con pasos sin hacer (la siguiente o «Elegir mi camino», 90).
		local sig = not m.choose and not m.next and M.Siguiente and M.Siguiente.Proponer() or nil
		local uno = (m.choose and L["Elegir mi camino"]) or (m.next and seguirCon(m.nextLabel or nombreGuia(m.next)))
			or (sig and seguirCon(sig.nombre)) or L["Elegir otra guía"]
		-- 1.3.8: el nombre de la que sigue va en el texto: si el botón no cabe, dice «Seguir con la siguiente».
		local cual = (m.next and (m.nextLabel or nombreGuia(m.next))) or (sig and sig.nombre)
		if type(cual) == "string" and cual ~= "" then texto = texto .. " " .. format(L["Lo que sigue para tu nivel: %s."], cual) end
		return { ahora = true, tono = m.complete and "exito" or "acento", icono = m.complete and "ic-exito" or "ic-huella",
			titulo = format(m.complete and L["¡Bien hecho! %s"] or L["Final de %s"], m.label or ""), texto = texto,
			uno = { uno, function()
				est.fin = nil
				if sig then M.Siguiente.Seguir(sig) elseif fin.Empezar then fin.Empezar() end
			end, (m.next or sig) and L["Seguir con la siguiente"] or nil }, -- 1.3.8: el texto corto si no cabe
			dos = { L["Ahora no"], function() est.fin = nil if fin.Despues then fin.Despues() end Rs.Pintar() end } }
	end
	local q, titulo = Gu.Perdida()
	if q then
		return { ahora = true, tono = "aviso", icono = "ic-aviso", titulo = format(L["%s ya no está en tu registro"], M.Citar(titulo or M.TituloMision(q))),
			texto = L["¿La vuelves a tomar o la sacas de la ruta?"],
			uno = { L["La tomo otra vez"], function() Gu.ResponderPerdida(q, "volver") end },
			dos = { L["Sacarla"], function() Gu.ResponderPerdida(q, "sacar") end } }
	end
	if v and live and v.index == live then
		local bq, texto, imposible = aceptarBloqueado(v)
		if bq and imposible then
			-- Nunca será para ti (tu raza, tu clase, ya hiciste la otra): se omite sola.
			if not resueltas[bq] then
				resueltas[bq] = "omitida"
				K.Despues(0, function() Gu.OmitirMision(bq, true) end)
			end
			return nil
		elseif bq and resueltas[bq] ~= "armando" then
			-- 1.5.9: lo que le falta se arma solo si tú lo pides. Antes Alfa te cambiaba la guía sin
			-- preguntar (por un nivel de menos, la flecha se iba a otra zona a medio camino).
			local nombre = M.TituloMision(bq)
			local d = Rs.Sugerencia({ ahora = true, tono = "aviso", icono = "ic-aviso", clave = "falta:" .. bq,
				titulo = format(L["Aún no puedes tomar %s"], M.Citar(nombre)), texto = texto,
				uno = { L["Llévame a lo que falta"], function()
					resueltas[bq] = "armando"
					M.Recoger.Desbloquear(bq, function() resueltas[bq] = nil if Rs.Luego then Rs.Luego() end end)
					if Rs.Luego then Rs.Luego() end
				end },
				dos = { L["Saltarla"], function() Rs.OmitirMision(bq, nombre) if Rs.Luego then Rs.Luego() end end } })
			if d then return d end
		end
	end
	-- La guía te manda a entregar una misión que aún no terminas (un paso que
	-- miras antes de tiempo, el de sus objetivos omitido, un plan viejo): se
	-- dice qué falta y se lleva a eso, nunca solo al PNJ.
	local sin, falta = entregaSinTerminar(v)
	if sin then
		local obra = pasoDeLaObra(sin.quest, v.index)
		local d = { ahora = true, mision = sin.quest, tono = "aviso", icono = "ic-aviso", titulo = format(L["%s aún no está terminada"], M.Citar(sin.title or M.TituloMision(sin.quest))),
			texto = falta and format(L["Antes de entregarla te falta: %s."], falta) or L["Termínala antes de entregarla."] }
		local volver = live and format(L["Volver al paso %d"], numeroPaso(live))
		if obra then
			d.uno = { obra == live and volver or L["Llévame a lo que falta"], function() Gu.Ir(obra) end }
		end
		if live and v.index ~= live and obra ~= live then
			d[d.uno and "dos" or "uno"] = { volver, function() Gu.Ir(live) end }
		end
		return d
	end
	-- Vista previa: mirar otro paso lleva la flecha a ese paso (el motor la
	-- pone en el paso que se ve), no al de ahora; se dice cuál es el de ahora.
	if v and live and v.index ~= live then
		local ahora = Gu.Vista(live)
		local nombre = ahora and tituloPaso(ahora) or ""
		local cual = nombre ~= "" and format(L["Tu paso de ahora es el %d: %s."], numeroPaso(live), nombre)
			or format(L["Tu paso de ahora es el %d."], numeroPaso(live))
		return { ahora = true, tono = "neutro", icono = "ic-info", titulo = format(L["Vista previa: paso %d"], numeroPaso(v.index)),
			texto = cual .. " " .. L["La flecha te lleva a este paso, no al de ahora."],
			uno = { format(L["Volver al paso %d"], numeroPaso(live)), function() Gu.Ir(live) end } }
	end
	-- 1.2.9: lo que sigue es de élite o alguien de tu grupo no tiene una
	-- misión tuya (Grupo.lua); en modo foco, eso espera.
	-- 1.3.8: las sugerencias de aquí abajo traen su X (Rs.Sugerencia): cerrada,
	-- no vuelve en la sesión y sale la siguiente.
	do
		local d = preguntaGrupo(v, live)
		if d then return d end
	end
	-- 1.7.7 (mejora 2): entregaste la misión que elegiste y abre otra: una línea dice cuál sigue. Si la tomas, la
	-- flecha la sigue sola (Seguida.lua); Alfa nunca la toma por ti.
	do
		local Se = M.Seguida
		local c = Se and Se.Cadena and Se.Cadena()
		if c and not Se.Actual() and c.siguientes[1] then
			local d = Rs.Sugerencia({ tono = "acento", icono = "ic-huella", clave = "cadena:" .. c.de,
				titulo = format(L["La historia sigue: %s"], M.Citar(M.TituloMision(c.siguientes[1]))),
				texto = L["Tómala y la flecha la sigue sola."] })
			if d then return d end
		end
		-- 1.7.9 (30): sin historia, la más cercana de tu registro, con «Seguirla» (tu clic; nada se toma solo).
		local cc = Se and Se.Cercana and Se.Cercana()
		if cc and not Se.Actual() then
			local d = Rs.Sugerencia({ tono = "acento", icono = "ic-flecha", clave = "cercana:" .. cc.de .. ":" .. cc.qid,
				titulo = Se.TextoCercana(cc), uno = { L["Seguirla"], function() Se.SeguirCercana() end } })
			if d then return d end
		end
	end
	-- 1.7.0: mientras haces «Tu ruta», solo lo que de verdad te ahorra tiempo en ella (Ajustar.lua:
	-- «Tomaste X: +3 min · Sumar»); lo demás espera a que acabes.
	local Vt = M.Vuelta
	if enRuta() then
		local o = M.Hacer.Oferta and M.Hacer.Oferta()
		return o and Rs.Sugerencia({ tono = "exito", icono = o.icono, clave = o.clave, titulo = o.texto,
			uno = { o.si, o.alSi }, cerrar = o.alNo }) or Rs.AvisoJuntar()
	end
	if not (M.Foco and M.Foco.Activo()) then
		local d = Rs.Sugerencia(M.Grupo and M.Grupo.Aviso(v, live))
		if d then return d end
	end
	-- 1.8.5: lo que antes iba a la campanita y ahora es una línea de aquí (Lineas.lua). Lo urgente (dos caídas en el
	-- mismo paso) va primero; la misión lista, el registro lleno y las misiones nuevas, después de lo que pide tu guía.
	do
		local Ln = M.Lineas
		local d = Ln and Ln.Siguiente(true)
		if d then return d end
	end
	-- 1.8.2 (38): tu camino pasa por donde caíste 2 veces o más esta semana (también siguiendo una misión).
	do
		local d = Rs.Sugerencia(Rs.AvisoCaidas())
		if d then return d end
	end
	-- 1.8.2 (9): «Ponle una tecla a este botón» (una vez; con una tecla libre).
	do
		local d = Rs.Sugerencia(Rs.AvisoTecla())
		if d then return d end
	end
	-- 1.8.3 (18): lo que juntas a 1 minuto o menos de tu camino (también siguiendo una misión: ahí se pierde más oro)
	do
		local d = Rs.AvisoJuntar()
		if d then return d end
	end
	-- 1.7.1: elegiste una misión: lo demás que hay por hacer espera a que la entregues.
	if Rs.EsMision(Gu.Actual()) then
		local Ln = M.Lineas
		return Ln and Ln.Siguiente() or nil -- (1.8.5: salvo lo tuyo de misiones: lista, registro lleno)
	end
	-- 1.4.0: la guía va atrás de tu nivel (MiNivel.lua, 26) y, en una guía de
	-- oficio, lo que te falta para el tramo (Comprar.lua, 31).
	do
		-- (1.5.9b: una guía que te sigue ya va con tu nivel: nada que avisar)
		local d = Rs.Sugerencia(M.MiNivel and not teSigue(Gu.Actual()) and M.MiNivel.Aviso(v, live) or nil)
		if d then return d end
		d = Rs.Sugerencia(M.Comprar and M.Comprar.Aviso(v, live) or nil)
		if d then return d end
	end
	-- 1.2.8: con 2 o más misiones listas, ofrecer la vuelta a entregar.
	local d = Rs.Sugerencia(Vt and Vt.Aviso() or nil)
	if d then return d end
	-- 1.4.0 (plan 31): en el paso de materiales de una guía de oficio, «Comprar lo que falta».
	d = Rs.Sugerencia(M.OficiosComprar and M.OficiosComprar.Aviso(v, live) or nil)
	if d then return d end
	-- 1.3.8: tu camino pasa por una zona peligrosa (Peligro.lua) y un vuelo
	-- que te ahorra camino (Grifo.lua).
	d = Rs.Sugerencia(M.Peligro and M.Peligro.AvisoCamino and M.Peligro.AvisoCamino() or nil)
	if d then d.ahora = true return d end
	-- (1.5.9b: si el viaje ya dice «Vuela a…», no se propone lo mismo)
	d = Rs.Sugerencia(M.Grifo and not Rs.ComoLlego() and M.Grifo.Aviso() or nil)
	if d then return d end
	-- 1.2.9: un paso de nivel, claro: lo que falta y dónde rinde más (Nivel.lua).
	d = Rs.Sugerencia(M.Nivel and M.Nivel.Aviso(v, live) or nil)
	if d then d.ahora = true return d end
	-- 1.3.7: dentro de una mazmorra, su siguiente jefe y lo que te falta ahí (111).
	d = Rs.Sugerencia(Rs.AvisoMazmorra())
	if d then return d end
	-- 1.8.5: misión lista, registro lleno, misiones nuevas, lo que sigue de la cadena (Lineas.lua)
	do
		local Ln = M.Lineas
		d = Ln and Ln.Siguiente()
		if d then return d end
	end
	-- 1.8.2 (6): sin paso cerca (o la guía se acabó), lo mejor de «Para ti», en la misma línea de siempre.
	return Rs.Sugerencia(Rs.AvisoParaTi(v, live)) or nil
end

-- 1.8.3 (18): «+1 min: Hierro · Sumar» (Alfa_Recoleccion/EnElCamino.lua: solo con un oficio de recolección y a 1 min o
-- menos de tu camino; un clic la suma, la X la calla un rato).
function Rs.AvisoJuntar()
	local Rc = rawget(_G, "AlfaRecoleccion")
	if type(Rc) ~= "table" or type(Rc.EnElCamino) ~= "function" then return nil end
	local ok, o = pcall(Rc.EnElCamino)
	if not ok or type(o) ~= "table" then return nil end
	return Rs.Sugerencia({ tono = "exito", icono = o.icono, clave = o.clave, titulo = o.texto, uno = { o.si, o.alSi }, cerrar = o.alNo })
end

-- 1.8.2 (9): una línea con una tecla libre para el botón del paso que más explica la fila (Comodidades/Botones.lua
-- decide cuál y la pone; aquí solo se pinta). «Usar esa» la pone, «Otra» abre «Tus atajos» esperando la tecla y la X
-- («No») no vuelve a preguntar. Una sola vez en la vida de la cuenta.
function Rs.AvisoTecla()
	local C = comodidades()
	if not (C and C.OfertaTecla) then return nil end
	local o = C.OfertaTecla()
	if not o then return nil end
	return { tono = "acento", icono = "ic-ajustes", clave = "tecla:" .. o.accion,
		titulo = format(L["Ponle una tecla a este botón: %s (libre)"], o.texto),
		uno = { L["Usar esa"], function()
			C.PonerTecla(o)
			if Rs.Luego then Rs.Luego() end
		end },
		dos = { L["Otra"], function()
			C.RespondioTecla("otra")
			local Bv = rawget(_G, "AlfaBienvenida")
			if type(Bv) == "table" and type(Bv.Teclas) == "function" then Bv.Teclas({ tecla = o.accion }) end
			if Rs.Luego then Rs.Luego() end
		end },
		cerrar = function() C.RespondioTecla("no") end }
end

-- 1.8.2 (6): «Para ti» donde ya miras. Cuando la guía no tiene un paso cerca (no hay paso vivo, ya terminó o
-- el viaje al paso pasa de Rs.PASO_LEJOS s), la sugerencia es la mejor opción de «Para ti» (ParaTi.lua: la misma
-- lista, ninguna cuenta nueva), con el «Ir» de la pestaña. Nunca estorba a quien sigue su guía de cerca ni en pelea.
Rs.PASO_LEJOS = 600 -- segundos de viaje: más que esto, el paso «no está cerca»
Rs.PARATI_ESPERA = 120 -- segundos que espera, tras entrar, para armar «Para ti» por primera vez
Rs._paraTiPedida = -1e9 -- (no un local: el archivo está al tope de los 200 del juego)
function Rs.SinPasoCerca(v, live)
	if not (v and live) then return true end
	if M.GuiaTerminada and M.GuiaTerminada() then return true end
	local _, seg = Rs.ComoLaFlecha()
	return type(seg) == "number" and seg >= Rs.PASO_LEJOS
end
function Rs.AvisoParaTi(v, live)
	local Pt = M.ParaTi
	if not (Pt and Pt.Mejores) or (InCombatLockdown and InCombatLockdown()) then return nil end
	if not Rs.SinPasoCerca(v, live) then return nil end
	local t = GetTime and GetTime() or 0
	-- (la lista de «Para ti» carga el botín, los objetos y los consejos de mazmorra: no al entrar. Tarda en pedirse
	-- Rs.PARATI_ESPERA s desde la primera vez que el recuadro la necesitó; si ya se armó antes, se lee y ya)
	Rs._paraTiDesde = Rs._paraTiDesde or t
	local armada = Pt.Estado and Pt.Estado() == "listo"
	if t - Rs._paraTiPedida > 20 and (armada or t - Rs._paraTiDesde >= Rs.PARATI_ESPERA) then Rs._paraTiPedida = t Pt.Pedir() end -- (lo arma por partes; avisa con PARATI)
	if not armada and t - Rs._paraTiDesde < Rs.PARATI_ESPERA then return nil end
	local l = Pt.Mejores(1)
	local f = l and l[1]
	if not f then return nil end
	return { tono = "acento", icono = "ic-descubrir", clave = "parati:" .. tostring(f.clave),
		titulo = format(L["Para ti: %s"], Pt.Resumen(f)),
		uno = { L["Ir"], function() Pt.IrDe(f, "recuadro") end } }
end

-- 1.3.8: una sugerencia del rastreador con su X. La que trae su propio
-- d.cerrar (RutaGrupo, Grifo, Peligro) decide sola; a las demás, la X las
-- calla en la sesión por su clave (d.clave, o el texto de su primer botón,
-- o su título). -> d | false (cerrada: pasa a la siguiente) | nil
local calladas = {}
function Rs.Sugerencia(d)
	if type(d) ~= "table" then return nil end
	if d.cerrar ~= nil then return d end
	local clave = d.clave or (type(d.uno) == "table" and d.uno[1]) or d.titulo
	if clave and calladas[clave] then return false end
	d.cerrar = function() if clave then calladas[clave] = true end end
	return d
end
function Rs.OlvidarCerradas() calladas = {} end -- (para el banco)

-- 1.8.2 (38): «Aquí caíste 3 veces», una línea (Alfa_Mundo/Rastro.lua decide si el camino pasa por ahí; la X la calla
-- en la sesión para ese lugar).
function Rs.AvisoCaidas()
	local Mu = rawget(_G, "AlfaMundo")
	if type(Mu) ~= "table" or type(Mu.CaidasEnCamino) ~= "function" then return nil end
	local ok, l, aqui = pcall(Mu.CaidasEnCamino)
	if not ok or type(l) ~= "table" or not tonumber(l.n) then return nil end
	return { tono = "aviso", icono = "ic-aviso", clave = format("caidas:%s:%d:%d", tostring(l.c), floor(l.x / 40), floor(l.y / 40)),
		titulo = format(aqui and L["Aquí caíste %d veces"] or L["En tu camino caíste %d veces"], l.n) }
end

-- 1.3.7: AlfaMazmorras.Dentro() (área Mundo), protegido y guardado unos
-- segundos (el rastreador se repinta seguido); nada en combate.
local dentroCache, dentroEn = nil, -1e9
function Rs.AvisoMazmorra()
	local Mz = rawget(_G, "AlfaMazmorras")
	if type(Mz) ~= "table" or type(Mz.Dentro) ~= "function" then return nil end
	local t = GetTime and GetTime() or 0
	if t - dentroEn >= 5 and not (InCombatLockdown and InCombatLockdown()) then
		local ok, r = pcall(Mz.Dentro)
		dentroCache, dentroEn = ok and type(r) == "table" and r or nil, t
	end
	local m = dentroCache
	if not m then return nil end
	local partes = {}
	if m.jefe and m.jefe.nombre then
		-- 1.5.7 (vuelta; integración): jefe.n es su número en la mazmorra (no «vencidos + 1»:
		-- con uno saltado, «4 de 7» era el jefe 5).
		partes[#partes + 1] = format(L["Siguiente jefe: %s (%d de %d)"], m.jefe.nombre, tonumber(m.jefe.n) or ((m.jefe.vencidos or 0) + 1), m.jefe.total or 0)
	elseif m.aprendiendo then
		-- (una de Forever que Alfa aún aprende: lo que lleva, nunca «ya cayeron todos»)
		partes[#partes + 1] = format(L["Alfa aprende sus jefes: llevas %d"], tonumber(m.vencidos) or 0)
	end
	if (m.faltan or 0) > 0 then partes[#partes + 1] = M.Plural(m.faltan, L["Te falta %d misión aquí"], L["Te faltan %d misiones aquí"]) end
	if #partes == 0 then return nil end
	return { ahora = true, tono = "mazmorra", icono = "ic-mazmorra", titulo = m.nombre or L["Tu mazmorra"], texto = table.concat(partes, "\n"),
		uno = type(m.abrir) == "function" and { L["Ver la mazmorra"], function() pcall(m.abrir) end } or nil }
end

-- El aviso que el rastreador mostraría ahora (para el banco y Hoy, 1.2.9).
function Rs.AvisoDeAhora()
	local g = Gu.Actual()
	local i = g and Gu.Indice()
	local live = g and vivo()
	return aviso(i and Gu.Vista(i), live)
end

-- 1.7.0: los botones del aviso, en fila desde (x, y): el que no cabe baja a otra fila, y uno solo más
-- ancho («Seguir con <nombre largo>») va en dos renglones (1.3.8). -> la y de abajo
local function botonesAviso(b, uno, dos, x, y, bw)
	local bx, alto = x, 0
	for _, k in ipairs({ "Uno", "Dos" }) do
		local bt, dd = b[k], (k == "Uno" and uno) or (k == "Dos" and dos) or nil
		if dd then
			bt.alClic = dd[2]
			local h1, w1 = K.BotonQueQuepa(bt, dd[1], dd[3], bw)
			if bx > x and bx + w1 > x + bw then
				y = y + alto + K.ESP.xs
				bx, alto = x, 0
			end
			bt:ClearAllPoints()
			bt:SetPoint("TOPLEFT", b, "TOPLEFT", bx, -y)
			bx = bx + w1 + K.ESP.s
			alto = max(alto, h1)
			bt:Show()
		else
			bt:Hide()
		end
	end
	return y + alto
end

-- 1.7.0: tu plan (tu montura, un objeto, oro, un oficio, una mazmorra…). Antes era otra tarjeta con marco y dos
-- botones debajo de lo que haces, y no decía cuánto llevas. Ahora es una fila como las demás: su nombre, lo que toca
-- con su cuenta y su barra, y un botón chico para hacerlo (marcarla o dejar el plan, con clic derecho). Cumplido, se
-- va. Si es lo único que sigues (cxR.solo), el recuadro entero es él, como una guía: su nombre en la cabecera,
-- «Ahora», la flecha, «Luego» y sus botones con su texto.

-- (otro clic lo cierra, como en Planes; queda: desde el menú, que solo abre)
function Rs.VerPlan(queda)
	local d = cxR and cxR.plan
	if d and M.VistaPlanes then M.VistaPlanes[queda == true and "Abrir" or "Alternar"](d.plan.id) end
end

-- El plan que sigues, si tiene algo que decir aquí (Planes.Tarjeta) | nil
function Rs.PlanDeAhora()
	local d = M.Planes and M.Planes.Tarjeta()
	if not d or (d.fin and d.total > 0) then return nil end
	local g = d.plan.mision and Gu.Actual()
	if g and M.Previas.DeLaGuia(g.id) then return nil end -- (1.7.1: es lo que ya haces; su nombre y su cuenta, arriba)
	if d.fin then d.ir = { L["Ver mi plan"], Rs.VerPlan } end -- (sin metas: agrégale una)
	return d
end

-- Lo que puedes hacer con la meta de ahora: { texto, fn } | nil (una nota solo se marca)
function Rs.AccionPlan()
	local d = cxR and cxR.plan
	if not d then return nil end
	return d.ir or (d.hecha and { L["Ya la hice"], d.hecha }) or nil
end

function Rs.MenuPlan(dueno)
	local d = cxR and cxR.plan
	if not d then return end
	local op = {}
	if d.ir and not d.fin then op[#op + 1] = { valor = d.ir[2], texto = d.ir[1], icono = "ic-flecha" } end
	if d.hecha then op[#op + 1] = { valor = d.hecha, texto = L["Ya la hice"], icono = "ic-exito" } end
	op[#op + 1] = { valor = function() Rs.VerPlan(true) end, texto = L["Ver mi plan"], icono = "ic-lista" }
	op[#op + 1] = { valor = function() M.EnCurso.Quitar({ tipo = "plan", id = d.plan.id, nombre = d.nombre }, { pausa = true }) end,
		texto = L["Dejar de seguirlo"], icono = "ic-cerrar" }
	K.Menu(dueno, op, nil, function(fn) if type(fn) == "function" then fn() end end, 220)
end

-- Lo que llevas: «18/100» (el oro, en monedas de oro) | nil si esa meta no se cuenta
function Rs.CuentaPlan(d)
	local m, a, tope = d.meta, tonumber(d.actual), tonumber(d.tope)
	if not (m and a and tope and tope > 1) or m.tipo == "rep" then return nil end
	if m.tipo == "oro" then
		if tope % 10000 ~= 0 then return nil end
		a, tope = a / 10000, tope / 10000
	end
	return M.Miles(floor(a)) .. "/" .. M.Miles(tope)
end

function Rs.SobrePlan() -- «Ahora · Tanaris»
	local m = cxR.plan.meta
	local mapa = m and M.Planes.Destino(m)
	local z = mapa and M.Zona(mapa)
	return L["Ahora"] .. (z and ("  \194\183  " .. z) or "")
end

-- ¿La flecha va a lo de ahora de tu plan? (por el lugar: con el mismo nombre no basta, y «Reparar» es «Reparar tu equipo»)
function Rs.FlechaAlPlan()
	local m = cxR.plan and cxR.plan.meta
	local V = N.Viaje
	local t = m and V and V.DestinoActual and V.DestinoActual()
	if not t then return false end
	local mapa, px, py = M.Planes.Destino(m)
	return mapa ~= nil and t.map == mapa and math.abs((tonumber(t.x) or 0) - px) < 0.3 and math.abs((tonumber(t.y) or 0) - py) < 0.3
end

-- La meta que sigue en tu plan: la primera sin cumplir después de la de ahora | nil
function Rs.LuegoDelPlan(d)
	local metas = d.plan.metas
	for i = (d.indice or #metas) + 1, #metas do
		local m = metas[i]
		if not M.Planes.EstaHecha(d.plan, m) and (m.tipo == "nota" or not M.Planes.Estado(m)) then return m end
	end
	return nil
end

-- -> la y de abajo, el alto de la fila (0: no sigues un plan)
local function pintarPlan(x, y, ancho, comp)
	local b, d, solo = ui.plan, cxR.plan, cxR.solo
	ui.planLuego:Hide()
	if not d then b:Hide() return y, 0 end
	b.Uno:Hide()
	b.Dos:Hide()
	local h = solo and 2 or 8
	if not solo then y = y + K.ESP.xs end
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
	b.Linea:SetShown(not solo)
	K.SetIcono(b.Icono, d.icono or "ic-lista", "acento")
	b.Icono:ClearAllPoints()
	b.Icono:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -h)
	-- Su nombre (solo, lo dice la cabecera) y, a su derecha, lo que puedes hacer.
	local accion = not solo and Rs.AccionPlan() or nil
	b.Boton:SetShown(accion ~= nil)
	b.Nombre:SetShown(not solo)
	if not solo then
		K.Escribir(b.Nombre, d.nombre or "")
		b.Nombre:SetWidth(0)
		local libre = ancho - IZQ_META
		if accion then
			local pb = b.Boton
			K.SetIcono(pb.Icono, d.ir and "ic-flecha" or "ic-exito", "acento")
			K.Escribir(pb.Texto, accion[1])
			local w = 4 + 10 + 4 + K.AnchoTexto(pb.Texto)
			if K.AnchoTexto(b.Nombre) + K.ESP.base + w > libre then
				w = 18
				K.Escribir(pb.Texto, "")
			end
			pb:SetWidth(w)
			pb:ClearAllPoints()
			pb:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, -5)
			libre = libre - w - K.ESP.s
		end
		b.Nombre:ClearAllPoints()
		b.Nombre:SetPoint("TOPLEFT", b, "TOPLEFT", IZQ_META, -h)
		h = h + K.Parrafo(b.Nombre, libre, 2) + 2
	end
	-- Lo que toca, con su cuenta en la columna de los conteos.
	local tw, cuenta = ancho - IZQ_META, Rs.CuentaPlan(d)
	b.Cuenta:SetShown(cuenta ~= nil)
	if cuenta then
		K.Escribir(b.Cuenta, cuenta)
		b.Cuenta:ClearAllPoints()
		b.Cuenta:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, -h)
		tw = tw - K.AnchoTexto(b.Cuenta) - K.ESP.s
	end
	K.Escribir(b.Titulo, d.titulo or "")
	b.Titulo:ClearAllPoints()
	b.Titulo:SetPoint("TOPLEFT", b, "TOPLEFT", IZQ_META, -h)
	h = h + K.Parrafo(b.Titulo, tw, 3)
	-- Dónde o cuánto falta (lo que la cuenta no dice). Si la flecha ya va ahí, la distancia la dice ella.
	tw = ancho - IZQ_META
	local sub
	if cuenta then sub = d.extra else sub = d.texto end
	if solo then ui.conFlecha = comp or Rs.Plegada() end
	if ui.conFlecha and d.meta and d.meta.tipo == "lugar" and Rs.FlechaAlPlan() and textoFlecha(cxR.vista) then sub = nil end
	local conSub = type(sub) == "string" and sub ~= ""
	b.Texto:SetShown(conSub)
	-- (1.7.9, 15: lo que dice es la distancia a una meta de lugar: PLAN_DISTANCIA lo cambia sin rehacer el recuadro)
	b.alfaDistancia = conSub and not cuenta and d.meta and d.meta.tipo == "lugar" and d.meta.uid or nil
	if conSub then
		K.Escribir(b.Texto, sub)
		b.Texto:ClearAllPoints()
		b.Texto:SetPoint("TOPLEFT", b, "TOPLEFT", IZQ_META, -(h + 1))
		h = h + 1 + K.Parrafo(b.Texto, tw, 4)
	end
	b.Progreso:SetShown(d.frac ~= nil)
	if d.frac then
		b.Progreso:ClearAllPoints()
		b.Progreso:SetPoint("TOPLEFT", b, "TOPLEFT", IZQ_META, -(h + 4))
		b.Progreso:Acomodar(tw)
		b.Progreso:Set(d.frac)
		h = h + 4 + 3
	end
	-- Lo único que sigues: sus botones, con su texto, junto a lo que hacen (plegado, no).
	if solo and not Rs.Plegada() and (d.ir or d.hecha) then
		local ya = d.hecha and { L["Ya la hice"], d.hecha } or nil
		b.Uno:SetIcono(d.ir and "ic-flecha" or "ic-exito")
		h = botonesAviso(b, d.ir or ya, d.ir and ya or nil, IZQ_META, h + K.ESP.s, tw)
	end
	b:SetSize(ancho, h + 4)
	b:Show()
	if not solo then return y + h + K.ESP.s + 2, h end
	-- Y, como en una guía, la flecha y lo que sigue.
	y = ponerFlecha(nil, x, y + h + 2, ancho)
	local sig = not Rs.Plegada() and Rs.LuegoDelPlan(d) or nil
	if sig then
		local s = ui.planLuego
		K.Escribir(s.Texto, format(L["Luego: %s"], M.Planes.Titulo(sig)))
		local hs = K.Parrafo(s.Texto, tw, 3)
		s:SetSize(ancho, hs)
		s:ClearAllPoints()
		s:SetPoint("TOPLEFT", F, "TOPLEFT", x, -(y + K.ESP.xs))
		s:Show()
		y = y + K.ESP.xs + hs
	end
	return y + K.ESP.s + 2, h
end

-- 1.7.0: lo que traía «Ahora no» ahora lo hace la X. -> la segunda respuesta de verdad | nil, la X
local function sinAhoraNo(d)
	if type(d.dos) == "table" and d.dos[1] == L["Ahora no"] then return nil, d.dos[2] end
	return d.dos, d.cerrar
end

-- Una sugerencia: su ícono, su título y su botón en una línea (si no caben, el botón abajo) y la X.
-- Lo demás que sabe, al pasar el ratón. -> alto
local function pintarSugerencia(b, d, ancho, relleno)
	local dos, cerrar = sinAhoraNo(d)
	b.alfaCerrar = cerrar
	local conX = type(cerrar) == "function"
	b.Cerrar:SetShown(conX)
	b.Texto:Hide()
	b.Barra:Hide()
	b.Franja:Hide()
	b.caja:Estilo({ alfaFondo = 0, alfaBorde = 0 })
	b.Linea:Show()
	K.SetIcono(b.Icono, d.icono or "ic-info", relleno)
	local x, derecha = IZQ_META, conX and 24 or 0
	K.Escribir(b.Titulo, d.titulo or "")
	b.Titulo:SetWidth(0)
	local uno, wt = d.uno, K.AnchoTexto(b.Titulo)
	local libre = ancho - x - derecha
	b.Titulo:ClearAllPoints()
	b.Icono:ClearAllPoints()
	b.Cerrar:ClearAllPoints()
	local alto
	if uno and not dos then
		-- ¿En una línea? Con su texto entero o, si no, con el corto.
		local bt = b.Uno
		for _, texto in ipairs({ uno[1], uno[3] or uno[1] }) do
			local h1, w1 = K.BotonQueQuepa(bt, texto, nil, ancho)
			if wt + K.ESP.s + w1 <= libre then
				bt.alClic = uno[2]
				alto = h1 + 2 * 7
				bt:ClearAllPoints()
				bt:SetPoint("RIGHT", b, "RIGHT", -derecha, 0)
				bt:Show()
				b.Dos:Hide()
				b.Titulo:SetPoint("LEFT", b, "LEFT", x, 0)
				b.Icono:SetPoint("LEFT", b, "LEFT", 2, 0)
				b.Cerrar:SetPoint("RIGHT", b, "RIGHT", 0, 0)
				break
			end
		end
	end
	if not alto then
		local y = 9 + K.Parrafo(b.Titulo, libre, 3)
		b.Titulo:SetPoint("TOPLEFT", b, "TOPLEFT", x, -9)
		b.Icono:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -8)
		b.Cerrar:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, -6)
		if uno or dos then y = botonesAviso(b, uno, dos, x, y + 6, ancho - x) else b.Uno:Hide() b.Dos:Hide() end
		alto = y + 7
	end
	return alto
end

-- La pregunta sobre lo de ahora, entera: su título, su porqué y sus respuestas. -> alto
local function pintarPregunta(b, d, ancho, relleno)
	b.alfaCerrar = nil
	b.caja:Estilo({ borde = relleno, alfaBorde = 0, alfaFondo = 1 })
	b.Linea:Hide()
	b.Franja:Show()
	K.ColorPlano(b.Franja, relleno)
	K.SetIcono(b.Icono, d.icono or "ic-aviso", relleno)
	b.Icono:ClearAllPoints()
	b.Icono:SetPoint("TOPLEFT", b, "TOPLEFT", 10, -10)
	b.Cerrar:ClearAllPoints()
	b.Cerrar:SetPoint("TOPRIGHT", b, "TOPRIGHT", -5, -5)
	local x = 34
	-- 1.3.8: con la X, el título y el texto dejan su lugar (nunca se enciman).
	local conX = type(d.cerrar) == "function"
	local tw = ancho - x - 10 - (conX and 20 or 0)
	b.Cerrar:SetShown(conX)
	K.Escribir(b.Titulo, d.titulo or "")
	b.Titulo:ClearAllPoints()
	b.Titulo:SetPoint("TOPLEFT", b, "TOPLEFT", x, -9)
	local y = 9 + K.Parrafo(b.Titulo, tw, 3)
	if d.texto and d.texto ~= "" then
		K.Escribir(b.Texto, d.texto)
		b.Texto:ClearAllPoints()
		b.Texto:SetPoint("TOPLEFT", b, "TOPLEFT", x, -(y + 2))
		y = y + 2 + K.Parrafo(b.Texto, tw, 6)
		b.Texto:Show()
	else
		b.Texto:Hide()
	end
	-- 1.2.9: una barrita (la experiencia de un paso de nivel).
	if d.barra then
		b.Barra:ClearAllPoints()
		b.Barra:SetPoint("TOPLEFT", b, "TOPLEFT", x, -(y + 6))
		b.Barra:Acomodar(tw)
		b.Barra:SetTono(d.tono or "exito")
		b.Barra:Set(d.barra)
		b.Barra:Show()
		y = y + 6 + K.num(b.Barra:GetHeight(), 4)
	else
		b.Barra:Hide()
	end
	if d.uno or d.dos then y = botonesAviso(b, d.uno, d.dos, x, y + 8, ancho - x - 10) else b.Uno:Hide() b.Dos:Hide() end
	return y + 10
end

-- -> la y de abajo
local function pintarAviso(d, x, y, ancho)
	local b = ui.aviso
	b.alfaDatos, b.alfaCerrar = d, nil
	if not d then b:Hide() return y end
	b.alfaFina = not d.ahora
	local relleno = K.Tono(d.tono or "aviso")
	b:SetWidth(ancho)
	local h = (d.ahora and pintarPregunta or pintarSugerencia)(b, d, ancho, relleno)
	b:SetHeight(h)
	-- En la pelea no toma el ratón.
	local libre = not enPelea()
	b.Cerrar:EnableMouse(b.Cerrar:IsShown() and libre)
	b:EnableMouse(libre and (d.menu ~= nil or (b.alfaFina and type(d.texto) == "string" and d.texto ~= "")))
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
	b:Show()
	return y + h + K.ESP.s
end

---------------------------------------------------------------------------
-- Pintar el rastreador
---------------------------------------------------------------------------

-- 1.4.0 (25): «12 de 80 pasos · 15 % · ≈ 40 min» (largo) y sin el tiempo
-- (medio). El tiempo sale de tu ritmo (Hora.Estimado: nil hasta que hay 5
-- medidas). Ajuste rutas.avanceTiempo. -> largo, medio, sin los pasos («75 % · ≈ 1 h más») | nil
local function tiempoMas(medio, m)
	if not m then return medio, medio end
	if m >= 180 then m = floor(m / 60 + 0.5) * 60 elseif m >= 60 then m = floor(m / 5 + 0.5) * 5 end
	return medio .. "  \194\183  " .. format(L["≈ %s más"], N.Duracion(m * 60, true)), medio
end
-- 1.7.0: «Tu ruta» se cuenta en paradas: «Parada 2 de 5 · ≈ 12 min más». En la última (o la única), el tiempo solo
-- si ahí hay algo que hacer: en una entrega sería el mismo que ya dice la línea de la flecha.
local HACER_AHI = 120 -- segundos
local function avanceRuta(va)
	local sola, ultima = va.total <= 1, va.i >= va.total
	local medio = (sola and L["Una sola parada"]) or (ultima and L["Última parada"]) or format(L["Parada %d de %d"], va.i, va.total)
	if N.Ajuste(M.ID .. ".avanceTiempo") == false then return medio, medio end
	local g = Gu.Actual()
	local paso = g and g.pasos and g.pasos[va.paso]
	if ultima and M.num(paso and paso.extra and paso.extra.hace, 0) < HACER_AHI then return medio, medio end
	return tiempoMas(medio, M.Hora and M.Hora.Estimado and M.Hora.Estimado() or nil)
end
function Rs.AvanceTexto(done, total, minutos) -- (minutos: los del tramo, si lo que se cuenta es un tramo; 1.9.3)
	local va = enRuta()
	if va then return avanceRuta(va) end
	done, total = M.num(done, 0), M.num(total, 0)
	if total <= 0 or N.Ajuste(M.ID .. ".avanceTiempo") == false then return nil end
	local pct = floor(min(1, max(0, done / total)) * 100 + 0.0001)
	local H = M.Hora
	-- 1.5.5 (PL4): en una guía de oficio el % es el de tu habilidad (225 de 300 = 75 %),
	-- no el de los pasos: un paso de materiales pesa lo mismo que subir 50 puntos.
	local po = H and H.Porcentaje and H.Porcentaje()
	if type(po) == "number" then pct = po end
	if done < total and pct >= 100 then pct = 99 end
	-- 1.5.9b: donde el número del paso sobra, solo el %.
	local solo = format("%d %%", pct)
	local medio = sinNumero(Gu.Actual()) and solo or format(L["%d de %d pasos  ·  %d %%"], done, total, pct)
	local falta = nil
	if done < total then
		if minutos then falta = minutos > 0 and minutos or nil -- (1.9.3: el del tramo; 0, no se sabe: no el de toda la guía)
		else falta = H and H.Estimado and H.Estimado() or nil end
	end
	local largo = tiempoMas(medio, falta)
	return largo, medio, falta and medio ~= solo and (tiempoMas(solo, falta)) or nil
end

-- El nombre de la guía y "Paso 12 de 80 · 15 %". -> nombre, línea, hechos, total
local function resumenGuia(g, v)
	local nombre = g and nombreGuia(g) or L["Alfa"]
	-- 1.7.1: una misión que elegiste: su nombre ya es el renglón de abajo; aquí, qué sigues y a dónde vuelves.
	if Rs.EsMision(g) then
		local antes = M.Seguida.Antes(g.id)
		local vuelve = antes and nombreGuia(antes)
		local linea = vuelve and format(L["Después, %s"], vuelve) or ""
		local done, total = Gu.Avance()
		return L["Tu misión"], linea, done, total, linea, { linea }
	end
	-- 1.7.1: la guía de tu plan para llegar a una misión: el plan y su cuenta (cada misión, una).
	local pl = g and M.Previas.DeLaGuia(g.id)
	if pl then
		local done, total = M.Planes.Avance(pl)
		local linea = format(L["%d de %d metas"], done, total)
		return pl.nombre, linea, done, total, linea, { linea }
	end
	-- Un solo número: los pasos hechos (el número del paso que miras lo dice
	-- la vista previa; "Paso 2" junto a "54 %" se contradecía).
	local done, total = Gu.Avance()
	-- 1.9.3: una guía de nivel se ve por su tramo corto («Arathi · 32-34»), con sus pasos y su tiempo, no los de 10 niveles.
	local tramo = g and M.Tramos.Ahora(g)
	if tramo then nombre, done, total = tramo.nombre, tramo.hechos, tramo.total end
	local linea = (total and total > 0) and format(L["%d de %d pasos hechos"], done or 0, total) or ""
	-- 1.4.0 (25): el % y lo que te falta por tu ritmo (Hora.lua): «12 de 80
	-- pasos · 15 % · ≈ 40 min». Lo que no quepa se quita (primero el tiempo).
	local base = linea
	local largo, medio, sinPasos = Rs.AvanceTexto(done, total, tramo and tramo.minutos)
	if largo then linea, base = largo, medio end
	-- Tu guarida (1.2.5, La Jauría): «· Guarida Colmillo» al final.
	local Ma = rawget(_G, "AlfaManada")
	local guarida = type(Ma) == "table" and type(Ma.Guarida) == "function" and Ma.Guarida()
	local corta = linea
	if type(guarida) == "string" and guarida ~= "" then
		linea = linea ~= "" and (linea .. "  \194\183  " .. guarida) or guarida
	end
	-- Las que se prueban si no cabe: sin la guarida, sin los pasos (1.7.0: sobran antes que el tiempo), sin el tiempo, solo los pasos.
	local cortas = { corta }
	if sinPasos then cortas[#cortas + 1] = sinPasos end
	if medio and medio ~= corta then cortas[#cortas + 1] = medio end
	if base ~= corta and base ~= medio then cortas[#cortas + 1] = base end
	return nombre, linea, done, total, corta, cortas
end

Rs.MARGEN_CABECERA = 3 -- (1.8.5) píxeles que sobran en la línea de la cabecera
local function cabecera(g, v, hecha)
	local c = ui.cab
	local nombre, linea, done, total, corta, cortas = resumenGuia(g, v)
	if cxR.solo then -- (1.7.0: lo único que sigues es tu plan)
		local d = cxR.plan
		corta = d.total > 0 and format(L["%d de %d metas"], d.hechas, d.total) or ""
		nombre, linea, done, total, cortas = d.nombre, corta, d.hechas, d.total, nil
	end
	-- 1.3.8: terminada, la cabecera lo dice (también con su tarjeta cerrada).
	if hecha then
		-- 1.4.0: terminada, sin el % ni el tiempo que falta (solo los pasos).
		local solo = cortas and cortas[#cortas] or corta
		corta = solo ~= "" and (L["Terminada"] .. "  \194\183  " .. solo) or L["Terminada"]
		linea = corta
		cortas = nil
	end
	c.alfaNombre = (g or cxR.solo) and nombre or nil
	linea = linea or ""
	K.Escribir(c.Titulo, nombre or "")
	K.Escribir(c.Sub, linea)
	-- Con la guarida, solo si cabe entera (nada de textos cortados); y si aún no
	-- cabe, sin los pasos, sin el tiempo y luego sin el %.
	-- 1.8.5: 3 de margen: el texto medía 223 de 224 y el dibujo real lo cortaba (la cabecera plegada de Cocina).
	local tope = (c.alfaAnchoTitulo or (ANCHO - 120)) - Rs.MARGEN_CABECERA
	for _, otra in ipairs(cortas or { corta }) do
		if K.AnchoTexto(c.Sub) <= tope then break end
		if otra ~= linea then
			linea = otra
			K.Escribir(c.Sub, linea)
		end
	end
	-- 1.3.8: terminada y sin lugar para los pasos: solo «Terminada».
	if hecha and linea ~= L["Terminada"] and K.AnchoTexto(c.Sub) > tope then
		linea = L["Terminada"]
		K.Escribir(c.Sub, linea)
	end
	-- El nombre en hasta dos renglones; la cabecera crece con él.
	local ht = K.Parrafo(c.Titulo, c.alfaAnchoTitulo or (ANCHO - 120), 2)
	local hs = linea ~= "" and K.AltoTexto(c.Sub) or 0
	local function alto() return max(CAB, 7 + ht + (hs > 0 and (2 + hs) or 0) + 7) end
	ui.altoCab = alto()
	-- (1.7.0: en la pelea y con botones, no empuja su fila: el nombre en un renglón)
	if filaFija() and ui.altoCab + K.ESP.s > ui.yAhora then
		ht = K.Parrafo(c.Titulo, c.alfaAnchoTitulo or (ANCHO - 120), 1)
		ui.altoCab = min(alto(), max(CAB, ui.yAhora - K.ESP.s))
	end
	c:SetHeight(ui.altoCab)
	if c.Banda then c.Banda:Acomodar(ui.altoCab) end
	if c.Tira then c.Tira:Pintar() end
	-- 1.3.7c: la barra del avance en lugar de la línea, con una guía de pasos.
	local conBarra = c.Avance ~= nil and total ~= nil and total > 0
	if conBarra then c.Avance:Set(done or 0, total) end
	if c.Avance then c.Avance:SetShown(conBarra) end
	c.Linea:SetShown(not conBarra)
	ui.huellas:Set(done or 0, total or 0)
	return total and total > 0
end

-- Lo que dice el cuadro vacío (1.2.3). Sin guía: elige qué hacer. Con una
-- guía abierta pero sin paso (todo lo que queda está omitido o aún no te
-- toca), antes decía «No sigues ninguna guía» y confundía: ahora dice qué
-- pasa y, si es «Cerrar mis misiones», lo vuelve a armar con un clic.
local VACIO_SIN_GUIA = { lobo = "dormido", titulo = L["No sigues ninguna guía"],
	texto = L["Elige qué quieres hacer y Alfa te lleva paso a paso."],
	accion = { texto = L["¿Qué quieres hacer?"], icono = "ic-lobo", alClic = function() if M.Asistente then M.Asistente.Abrir() end end } }
local VACIO_PLAN = { lobo = "atento", titulo = L["Tu plan se quedó sin paso"],
	texto = L["Lo que tenía ya está hecho, omitido o fuera de tu registro. Ármalo otra vez con las misiones que tienes ahora."],
	accion = { texto = L["Rearmar el plan"], icono = "ic-ruta", alClic = function() if M.Cerrar then M.Cerrar.Ahora() end end } }
local VACIO_GUIA = { lobo = "atento", titulo = L["Esta guía no tiene un paso para ti ahora"],
	texto = L["Puede que hayas omitido lo que queda o que aún no te toque. Elige otra guía o vuelve a esta más adelante."],
	accion = { texto = L["Elegir otra guía"], icono = "ic-guia", alClic = function() N.Emitir("SHOW_PICKER") end } }

-- 1.2.6: la guía con todos sus pasos hechos y sin paso vivo está terminada,
-- aunque el motor no haya avisado el fin (las guías especiales, como
-- «Desbloquear», no lo avisan): decía «no tiene un paso para ti» con «2 de 2».
local VACIO_HECHA = { lobo = "aullando", titulo = L["¡Terminaste esta guía!"],
	texto = L["Ya no queda nada por hacer aquí. Elige qué sigue y la manada va contigo."],
	accion = { texto = L["Elegir qué sigue"], icono = "ic-ruta", alClic = function() N.Emitir("SHOW_PICKER") end } }
local VACIO_DESBLOQUEADA = { lobo = "aullando", titulo = L["¡Ya la desbloqueaste!"],
	texto = L["Hiciste lo que pedía antes. Búscala con su «!» y tómala, o elige qué sigue."],
	accion = { texto = L["Elegir qué sigue"], icono = "ic-ruta", alClic = function() N.Emitir("SHOW_PICKER") end } }

-- Terminada de verdad: sin paso vivo y cada paso suyo hecho (no omitido: sin
-- paso vivo, el motor cuenta los omitidos como hechos en su avance).
local function terminada()
	if vivo() then return false end
	local g = Gu.Actual()
	if not g or (tonumber(g.total) or 0) == 0 then return false end
	local alguno = false
	-- (1.5.9b: en una que te sigue, lo que quedó atrás o espera no te detiene: ya no hay nada de tu nivel)
	local sigue = teSigue(g)
	for i = 1, tonumber(g.total) or 0 do
		local v = Gu.Vista(i)
		if type(v) == "table" and v.estado ~= "na" and v.estado ~= "opcional" then
			if v.estado == "hecho" then alguno = true elseif v.estado == "omitido" or not sigue then return false end
		end
	end
	return alguno
end
M.GuiaTerminada = terminada

-- 1.3.7: cómo quedó tu guía cuando ya no tiene un paso para ti, lo mismo en
-- Hoy, la página Ruta y el rastreador (73, 74, 89-91). nil con un paso vivo
-- o sin guía; si no:
--   { id, nombre, terminada, omitidos = n, recuperar = { step, title } | nil,
--     elegir = true (un camino para elegir) | nil, sig = { id, nombre, motor } | nil }
-- `sig` es la que sigue en la ruta del motor (motor = true) o, sin ella, la
-- que propone Alfa para tu nivel (Siguiente.lua).
function Rs.Cierre()
	if vivo() then return nil end
	local g = Gu.Actual()
	if not g or (tonumber(g.total) or 0) == 0 then return nil end
	local c = { id = g.id, nombre = nombreGuia(g), terminada = terminada(), omitidos = 0 }
	local primera
	local sigue = teSigue(g)
	for i = 1, tonumber(g.total) or 0 do
		local v = Gu.Vista(i)
		if type(v) == "table" and v.estado ~= "na" and v.estado ~= "opcional" and v.estado ~= "hecho" and not (sigue and v.estado ~= "omitido") then
			c.omitidos = c.omitidos + 1
			if v.estado == "omitido" and not primera then primera = { step = i, title = v.texto } end
		end
	end
	c.recuperar = primera
	local esp = M.Guias and M.Guias.Especial(g.id)
	if not esp then
		local sig = Gu.Siguientes(g.id)
		if #sig >= 2 then
			c.elegir = true
		elseif sig[1] then
			c.sig = { id = sig[1], nombre = nombreGuia(sig[1]), motor = true }
		end
	end
	-- 1.3.9 (revisión): «Cerrar/Entregar mis misiones» terminada con misiones
	-- todavía en tu registro: lo que sigue es cerrarlas, no «¡Terminaste tu
	-- guía! Elige qué sigue» (Toxic lo veía con 13 en su registro).
	if esp == "liberar" then
		-- (revisión 6: solo las que entrarían a un plan; con solo las «Para
		-- después», lo que sigue es la guía de tu nivel)
		local n = M.Cerrar and M.Cerrar.QuedanParaPlan and M.Cerrar.QuedanParaPlan() or 0
		if n > 0 then
			c.cerrar, c.quedan = true, n
			c.sig = { id = "cerrar", nombre = L["Terminar mis misiones"], cerrar = true }
			return c
		end
	end
	if not c.sig and not c.elegir and esp ~= "desbloquear" and M.Siguiente then c.sig = M.Siguiente.Proponer(g.id) end
	return c
end

-- Las acciones del cierre: seguir con la que sigue, elegir el camino o
-- recuperar lo omitido (el paso vuelve a abrirse y la guía sigue).
function Rs.SeguirCierre(c)
	if not c then return false end
	if c.elegir then
		if M.Camino and M.Camino.Mostrar then return M.Camino.Mostrar(c.id) ~= false end
		N.Emitir("SHOW_PICKER")
		return true
	end
	if c.cerrar and M.CerrarTodo then return M.CerrarTodo.Abrir({ origen = "fin" }) end
	local s = c.sig
	if not s then N.Emitir("SHOW_PICKER") return true end
	if s.motor and Gu.Abrir(s.id) then M.Empezar() return true end
	return M.Siguiente and M.Siguiente.Seguir(s)
end

function Rs.Recuperar(c)
	local r = c and c.recuperar
	if not (r and r.step) then return false end
	local ok = Gu.Desomitir(r.step)
	if ok then
		M.Empezar()
		if M.Aviso then M.Aviso(L["Recuperaste lo omitido"], r.title and M.Citar(r.title) or nil, { icono = "ic-huella" }) end
	end
	return ok and true or false
end

-- El texto del botón grande del cierre.
function Rs.TextoCierre(c)
	if c and c.elegir then return L["Elegir mi camino"] end
	if c and c.cerrar then return M.Plural(c.quedan or 0, L["Cerrar mi misión"], L["Cerrar mis %d misiones"]) end
	if c and c.sig then return seguirCon(c.sig.nombre) end
	return L["Elegir otra guía"]
end

local vacioSig -- el cuadro de «terminaste» con la siguiente guía (1.2.9)
local vacioFalta -- 1.3.7: el cuadro de «no tiene un paso» con su porqué
local function cuadroVacio(g)
	if not g then return VACIO_SIN_GUIA end
	local esp = M.Guias and M.Guias.Especial(g.id)
	if terminada() then
		if esp == "desbloquear" then return VACIO_DESBLOQUEADA end
		-- 1.2.9: con la siguiente para tu nivel a un clic (Siguiente.lua).
		-- 1.3.7: primero la que sigue en tu ruta, o el camino para elegir.
		local c = Rs.Cierre()
		if c and (c.sig or c.elegir) then
			local clave = c.elegir and "elegir" or (c.cerrar and ("cerrar" .. (c.quedan or 0))) or c.sig.id
			if not (vacioSig and vacioSig.alfaId == clave) then
				local txt = c.elegir and L["Tu ruta se abre en dos: elige por dónde sigues."] or format(L["Lo que sigue para tu nivel: %s."], c.sig.nombre or "?")
				-- 1.3.9 (revisión): el plan de misiones cumplido, con las que te quedan.
				if c.cerrar then
					txt = M.Plural(c.quedan or 0, L["Te queda %d misión en tu registro: Alfa arma la ruta para cerrarla."],
						L["Te quedan %d misiones en tu registro: Alfa arma la ruta para cerrarlas."])
				end
				vacioSig = { lobo = "aullando", titulo = c.cerrar and L["¡Plan cumplido!"] or VACIO_HECHA.titulo, alfaId = clave,
					texto = txt,
					accion = { texto = Rs.TextoCierre(c), icono = "ic-ruta", alClic = function() Rs.SeguirCierre(c) end,
						corto = c.sig and not c.cerrar and L["Seguir con la siguiente"] or nil } } -- 1.3.8: el nombre ya va arriba
			end
			return vacioSig
		end
		return VACIO_HECHA
	end
	if esp == "liberar" then return VACIO_PLAN end
	-- 1.3.7: por qué no hay paso, y «Recuperar lo omitido» si lo hay (91).
	local c = Rs.Cierre()
	if c and c.recuperar then
		local clave = tostring(c.recuperar.step)
		if not (vacioFalta and vacioFalta.alfaId == clave) then
			vacioFalta = { lobo = "atento", titulo = VACIO_GUIA.titulo, alfaId = clave,
				texto = c.recuperar.title and format(L["Omitiste «%s» y lo que sigue depende de eso. Recupéralo y la guía sigue."], c.recuperar.title)
					or L["Omitiste pasos y lo que queda depende de ellos. Recupéralos y la guía sigue."],
				accion = { texto = L["Recuperar lo omitido"], icono = "ic-huella", alClic = function() Rs.Recuperar(c) end } }
		end
		return vacioFalta
	end
	return VACIO_GUIA
end

-- 1.2.6: «Desbloquear» terminada: de vuelta a la guía de la que venías (una
-- vez), con Lya diciéndolo. Sin guía de antes, el cuadro ofrece qué sigue.
local volviendo = false
local function volverDeDesbloquear()
	if volviendo then return end
	volviendo = true
	local cual = M.Personaje().desbloqueando
	N.Despues(1.5, function()
		volviendo = false
		-- 1.9.1 (Toxic: «hice una misión y la tuve que quitar de Planes a mano»): la guía terminada se cierra siempre. Antes
		-- solo volvía a la de antes: sin una de antes se quedaba en «Ahora sigues», y con ella, en espera al 100 %.
		local p, g = M.Personaje(), Gu.Actual()
		local id = g and g.id
		if not (M.Guias and M.Guias.Especial(id) == "desbloquear" and p.desbloqueando == cual and M.GuiaTerminada()) then return end
		local suyo = M.Previas.DeLaGuia(id)
		local function cerrar()
			for i, t in ipairs((Gu.Pestanas())) do if t.id == id then return Gu.CerrarPestana(i, true) end end
		end
		-- (la de antes ya no está abierta: primero se cierra esta, para que no quite a otra de su lugar)
		if p.vuelta and not M.Guias.Abierta(p.vuelta) then cerrar() end
		local volvio = M.Guias.Volver()
		cerrar()
		p.desbloqueando = nil
		if M.EnCurso and M.EnCurso.Refrescar then M.EnCurso.Refrescar() end
		if not M.Aviso or suyo then return end
		if volvio then
			M.Aviso(L["¡Ya la desbloqueaste!"], L["Volvemos a tu guía: la misión que esperabas ya está lista para ti."], { lobo = "aullando" })
		elseif cual then
			M.Aviso(M.Citar(M.TituloMision(cual)), L["Ya la hiciste."], { lobo = "aullando" })
		end
	end)
end

-- Pone en el cuadro vacío lo que toca (solo si cambió).
local function ponerVacio(cuadro, g)
	local o = cuadroVacio(g)
	if o == VACIO_DESBLOQUEADA then volverDeDesbloquear() end
	if cuadro.alfaVacio ~= o then
		cuadro.alfaVacio = o
		cuadro:Set(o)
	end
end

---------------------------------------------------------------------------
-- 1.3.8: la tarjeta de «¡Terminaste esta guía!»
---------------------------------------------------------------------------
-- Antes era el cuadro vacío (K.Vacio) con el nombre de la que sigue dentro
-- del botón: con un nombre largo el botón atravesaba el rastreador, el texto
-- quedaba fuera del fondo y no se podía cerrar. Ahora es una tarjeta propia,
-- toda dentro del rastreador: el lobo aullando, el festejo, la que sigue en
-- una mini tarjeta (su nombre, su zona y sus niveles) con «Seguir» dentro, y
-- su X. Cerrada, el rastreador queda en su cabecera («Terminada · ...») hasta
-- que cambies de guía o pidas «¿Qué sigue?» en su menú. Clic derecho en la X
-- o en la tarjeta: «No enseñar al terminar una guía» (rutas.tarjetaFin).
-- En combate ni la X ni la tarjeta toman el ratón.
N.Fabrica(M.ID, { tarjetaFin = true })

local FIN_LOBO = 44
local FIN_PAD = 12

-- est.finCerrada: la guía cuya tarjeta cerraste; est.finPedida: la que
-- pediste ver con «¿Qué sigue?» (aunque el ajuste la apague).
local function idGuia(g) return type(g) == "table" and g.id or nil end

local function finPermitida(g)
	local id = idGuia(g)
	if not id then return false end
	if est.finPedida == id then return true end
	if est.finCerrada == id then return false end
	return N.Ajuste(M.ID .. ".tarjetaFin") ~= false
end

local function guiaDe(id)
	local f = type(id) == "string" and Gu.Ficha(id)
	if not f then return nil end
	return { id = id, title = f.titulo or nombreGuia(id), zona = f.zona, desde = f.desde, hasta = f.hasta }
end

-- «Los Humedales · Niveles 30–33», como en la Biblioteca.
local function metaGuia(h)
	if type(h) ~= "table" then return nil end
	local Cp = N.Cliente
	local zona = h.zona and Cp and Cp.NombreMapa and Cp.NombreMapa(h.zona)
	local niveles = (h.desde and h.hasta) and format(L["Niveles %d–%d"], h.desde, h.hasta) or nil
	if type(zona) == "string" and zona ~= "" and niveles then return zona .. "  \194\183  " .. niveles end
	return (type(zona) == "string" and zona ~= "" and zona) or niveles
end

-- Lo que dice la tarjeta (la guía ya está terminada). -> d
local function datosFin(g)
	local d = { lobo = "aullando", sobre = L["Guía terminada"], titulo = L["¡Terminaste esta guía!"] }
	local esp = M.Guias and M.Guias.Especial(g.id)
	if esp == "desbloquear" then
		volverDeDesbloquear()
		d.titulo, d.texto = VACIO_DESBLOQUEADA.titulo, VACIO_DESBLOQUEADA.texto
		d.uno = { L["Elegir qué sigue"], function() N.Emitir("SHOW_PICKER") end }
		return d
	end
	local c = Rs.Cierre()
	if c and c.cerrar then
		d.titulo = L["¡Plan cumplido!"]
		d.texto = M.Plural(c.quedan or 0, L["Te queda %d misión en tu registro: Alfa arma la ruta para cerrarla."],
			L["Te quedan %d misiones en tu registro: Alfa arma la ruta para cerrarlas."])
		d.uno = { Rs.TextoCierre(c), function() est.finPedida = nil Rs.SeguirCierre(c) end }
	elseif c and c.elegir then
		d.texto = L["Tu ruta se abre en dos: elige por dónde sigues."]
		d.uno = { L["Elegir mi camino"], function() Rs.SeguirCierre(c) end }
	elseif c and c.sig then
		d.texto = L["Buena cacería. Esto es lo que sigue para tu nivel:"]
		local h = guiaDe(c.sig.id)
		local meta = metaGuia(h)
		-- Con su zona y niveles aparte, el nombre va sin «(30–33)».
		d.sig = { nombre = (meta and h.title) or c.sig.nombre or nombreGuia(h) or "?", meta = meta,
			uno = { L["Seguir con esta guía"], function() est.finPedida = nil Rs.SeguirCierre(c) end },
			dos = { L["Elegir otra guía"], function() N.Emitir("SHOW_PICKER") end } }
	else
		d.texto = VACIO_HECHA.texto
		d.uno = { L["Elegir qué sigue"], function() N.Emitir("SHOW_PICKER") end }
	end
	return d
end

function Rs.CerrarFin()
	est.finCerrada = idGuia(Gu.Actual()) or true
	est.finPedida = nil
	if F and F:IsShown() then Rs.Pintar() end
end

-- «¿Qué sigue?» del menú: la tarjeta vuelve (aunque el ajuste la apague).
function Rs.PedirFin()
	est.finCerrada = nil
	est.finPedida = idGuia(Gu.Actual())
	if F and F:IsShown() then Rs.Pintar() end
end

-- La guía está terminada y su tarjeta no se ve (cerrada o apagada).
function Rs.FinOculta()
	local g = Gu.Actual()
	if not g or est.fin or finPermitida(g) then return false end
	return terminada()
end

function Rs.FinVisible() return ui.fin ~= nil and ui.fin:IsShown() end

local function menuFin(dueno)
	K.Menu(dueno, {
		{ valor = function() Rs.CerrarFin() end, texto = L["Cerrar"], icono = "ic-cerrar" },
		{ valor = function() N.PonerAjuste(M.ID .. ".tarjetaFin", false) Rs.CerrarFin() end, texto = L["No enseñar al terminar una guía"] },
	}, nil, function(fn) if type(fn) == "function" then fn() end end, 240)
end
Rs.MenuFin = menuFin

construirFin = function()
	local t = CreateFrame("Frame", nil, F)
	ui.fin = t
	t.caja = K.Caja(t, { fondo = "panel", borde = "acento", corte = K.CORTE.tarjeta })
	t.caja:Estilo({ alfaBorde = 0.5 })
	t.Banda = M.Banda and M.Banda(t, K.CORTE.tarjeta, { alfa = 0.12 }) -- 1.4.0 (70): banda completa con el lobo y el título
	t.Lobo = t:CreateTexture(nil, "ARTWORK")
	t.Lobo:SetSize(FIN_LOBO, FIN_LOBO)
	t.Lobo:SetPoint("TOPLEFT", t, "TOPLEFT", FIN_PAD, -FIN_PAD)
	t.Sobre = K.Texto(t, "mayus", "acento")
	t.Titulo = K.Texto(t, "subtitulo", "texto")
	t.Texto = K.Texto(t, "nota", "textoSuave")
	t.Accion = K.Boton(t, "", nil, { tipo = "acento", tam = "chico", icono = "ic-ruta" }) -- (no «Uno»: así se reconoce el aviso)
	t.Cerrar = K.BotonIcono(t, "ic-cerrar", function(self, boton)
		if boton == "RightButton" then menuFin(self) return end
		Rs.CerrarFin()
	end, { tam = 18, ayuda = L["Cerrar"], ayudaTexto = L["Vuelve al cambiar de guía o con «¿Qué sigue?» en el menú. Clic derecho: más opciones."] })
	t.Cerrar:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	t.Cerrar:SetPoint("TOPRIGHT", t, "TOPRIGHT", -5, -5)
	t:SetScript("OnMouseUp", function(self, boton)
		if boton == "RightButton" and not (InCombatLockdown and InCombatLockdown()) then menuFin(self.Cerrar) end
	end)
	-- La que sigue: una mini tarjeta con su nombre, su zona y niveles, y «Seguir».
	local s = CreateFrame("Frame", nil, t)
	t.Sig = s
	s.caja = K.Caja(s, { fondo = "elevado", borde = "linea", corte = K.CORTE.control })
	s.Icono = K.Icono(s, "ic-guia", 16, "acento")
	s.Icono:SetPoint("TOPLEFT", s, "TOPLEFT", 10, -10)
	s.Nombre = K.Texto(s, "etiqueta", "texto")
	s.Meta = K.Texto(s, "pequeno", "textoTenue")
	s.Uno = K.Boton(s, "", nil, { tipo = "primario", tam = "chico", icono = "ic-ruta" })
	s.Dos = K.Boton(s, "", nil, { tipo = "fantasma", tam = "chico" })
	t:Hide()
end

-- Los botones en fila dentro de `w` desde (x, y) de su padre: el que no cabe
-- baja a otra fila; uno solo más ancho que `w` va en dos renglones
-- (K.BotonQueQuepa). Nunca salen de la tarjeta. -> la y de abajo
local function filaBotones(padre, botones, x, y, w)
	local bx, alto = x, 0
	for _, par in ipairs(botones) do
		local b, d = par[1], par[2]
		if d then
			b.alClic = d[2]
			local bh, bw = K.BotonQueQuepa(b, d[1], d[3], w)
			if bx > x and bx + bw > x + w then
				y = y + alto + K.ESP.xs
				bx, alto = x, 0
			end
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", padre, "TOPLEFT", bx, -y)
			b:Show()
			bx = bx + bw + K.ESP.s
			alto = max(alto, bh)
		else
			b:Hide()
		end
	end
	return y + alto
end

local function pintarFin(d, ancho)
	local t = ui.fin
	t.alfaDatos = d
	local libre = not (InCombatLockdown and InCombatLockdown())
	t.Cerrar:EnableMouse(libre)
	t:EnableMouse(libre)
	t.Lobo:SetTexture(K.Lobo(d.lobo or "aullando"))
	t.Lobo:SetVertexColor(K.Color("acento"))
	-- La columna del texto, a la derecha del lobo y antes de la X.
	local x = FIN_PAD + FIN_LOBO + K.ESP.m
	local tw = ancho - x - FIN_PAD - 14
	-- 1.4.0 (70): el lobo, lo de arriba y el título juntos en la banda, el
	-- texto centrado con el lobo.
	K.Escribir(t.Sobre, K.Mayus(d.sobre or ""))
	local hs = K.Parrafo(t.Sobre, tw)
	K.Escribir(t.Titulo, d.titulo or "")
	local ht = K.Parrafo(t.Titulo, tw)
	local arriba = FIN_PAD + max(0, floor((FIN_LOBO - (hs + 3 + ht)) / 2))
	t.Sobre:ClearAllPoints()
	t.Sobre:SetPoint("TOPLEFT", t, "TOPLEFT", x, -arriba)
	t.Titulo:ClearAllPoints()
	t.Titulo:SetPoint("TOPLEFT", t, "TOPLEFT", x, -(arriba + hs + 3))
	local y = max(arriba + hs + 3 + ht, FIN_PAD + FIN_LOBO) + FIN_PAD
	if t.Banda then t.Banda:Acomodar(y) end
	if d.texto and d.texto ~= "" then
		K.Escribir(t.Texto, d.texto)
		t.Texto:ClearAllPoints()
		t.Texto:SetPoint("TOPLEFT", t, "TOPLEFT", x, -(y + 4))
		y = y + 4 + K.Parrafo(t.Texto, ancho - x - FIN_PAD)
		t.Texto:Show()
	else
		t.Texto:Hide()
	end
	-- Sin la que sigue, el botón va en la columna del texto.
	if d.uno and not d.sig then
		y = filaBotones(t, { { t.Accion, d.uno } }, x, y + K.ESP.s, ancho - x - FIN_PAD)
	else
		t.Accion:Hide()
	end
	y = max(y, FIN_PAD + FIN_LOBO)
	local s = t.Sig
	if d.sig then
		local sw = ancho - 2 * FIN_PAD
		local sx = 10 + 16 + K.ESP.s
		local stw = sw - sx - 10
		K.Escribir(s.Nombre, d.sig.nombre or "")
		s.Nombre:ClearAllPoints()
		s.Nombre:SetPoint("TOPLEFT", s, "TOPLEFT", sx, -10)
		local sy = 10 + K.Parrafo(s.Nombre, stw)
		if d.sig.meta then
			K.Escribir(s.Meta, d.sig.meta)
			s.Meta:ClearAllPoints()
			s.Meta:SetPoint("TOPLEFT", s, "TOPLEFT", sx, -(sy + 2))
			sy = sy + 2 + K.Parrafo(s.Meta, stw)
			s.Meta:Show()
		else
			s.Meta:Hide()
		end
		sy = filaBotones(s, { { s.Uno, d.sig.uno }, { s.Dos, d.sig.dos } }, sx, sy + K.ESP.s, stw) + 10
		y = y + K.ESP.m
		s:SetSize(sw, sy)
		s:ClearAllPoints()
		s:SetPoint("TOPLEFT", t, "TOPLEFT", FIN_PAD, -y)
		s:Show()
		y = y + sy
	else
		s:Hide()
	end
	local h = y + FIN_PAD
	t:SetSize(ancho, h)
	t:Show()
	return h
end

-- 1.3.9 (71): ¿el ratón está sobre el rastreador? Al irse, se espera un
-- momento (pasar del rastreador a uno de sus botones también es «irse»).
local encima = false
function Rs.EstaEncima() return encima end
function Rs.Encima(si)
	if si then
		N.Quitar("rutas.rastreadorEncima")
		if not encima then encima = true Rs.AlPasarRaton() end
		return
	end
	N.Una("rutas.rastreadorEncima", 0.4, function()
		if F and F:IsShown() and F.IsMouseOver and F:IsMouseOver() then return Rs.Encima(false) end
		if encima then encima = false Rs.AlPasarRaton() end
	end)
end
-- 1.7.9 (32): el ratón entró o salió: solo lo de abajo (el pie, «Mientras estás aquí», «Antes», el «⋯»), no el
-- recuadro entero. Si no se sabe qué hay abajo o ya viene una pintada completa, esa lo hace.
function Rs.AlPasarRaton()
	if N.Ajuste(M.ID .. ".rastreadorEsencial") == false then return end
	local c = cxR and cxR.cola
	if c == false then return end -- (plegada, o sin la vista compacta: el ratón no cambia nada)
	if c == nil or est.pendiente or not (F and F:IsShown()) then return Rs.Luego() end
	Rs.colas = (Rs.colas or 0) + 1 -- (para el banco)
	Rs.PintarCola(c, not encima)
end

-- 1.7.0: el pie. En una guía: Ver detalle, Leer mi avance, Omitir y ‹ ›; en «Tu ruta»: Saltar, Leer mi avance y
-- Terminar. De izquierda a derecha; el que no cabe baja.
local function botonesPie() return { ui.detalle, ui.leer, ui.omitir, ui.saltar, ui.terminar, ui.dejar, ui.anterior, ui.siguiente, ui.pieLinea } end
local function ocultarPie() for _, b in ipairs(botonesPie()) do b:Hide() end end

-- lista: los de la izquierda; fin: los que van pegados a la derecha de la primera fila. -> la y de abajo
local function pintarPie(lista, fin, x, y, ancho)
	ocultarPie()
	ui.pieLinea:ClearAllPoints()
	ui.pieLinea:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
	ui.pieLinea:SetPoint("TOPRIGHT", F, "TOPLEFT", x + ancho, -y)
	ui.pieLinea:Show()
	local margen = floor((PIE - K.ALTO.botonChico) / 2)
	y = y + margen
	local derecha = x + ancho + 4
	for k = #fin, 1, -1 do
		local b = fin[k]
		b:ClearAllPoints()
		b:SetPoint("TOPRIGHT", F, "TOPLEFT", derecha, -y)
		b:Show()
		derecha = derecha - K.num(b:GetWidth(), K.ALTO.botonChico) - K.ESP.xs
	end
	local bx, tope = x - 4, derecha
	for _, b in ipairs(lista) do
		local w = K.num(b:GetWidth(), 0)
		if bx > x - 4 and bx + w > tope then
			y = y + K.ALTO.botonChico + K.ESP.xs
			bx, tope = x - 4, x + ancho + 4
		end
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", F, "TOPLEFT", bx, -y)
		b:Show()
		bx = bx + w + K.ESP.xs
	end
	return y + K.ALTO.botonChico + margen
end

-- Lo que dice la fila de ahora: «PASO 4 · AHORA» (o «solo mirando») sobre el paso, que va grande (1.4.0, 80).
-- 1.5.9b: una guía que te sigue no va en orden: en vez del número del paso, dónde es.
local function sobreElPaso(g, v, previa)
	local num = numeroPaso(v.index)
	return (previa and format(L["Paso %d · solo mirando"], num)) or (sinNumero(g) and zonaPaso(v)) or format(L["Paso %d · ahora"], num)
end

-- De arriba abajo: la cabecera; la fila «Ahora» con sus botones; el paso, sus metas y la flecha; la pregunta sobre
-- lo de ahora, si hay una; «Luego»; tu plan; una sugerencia. Con el ratón encima se suma lo demás, siempre abajo de
-- todo: lo que ibas a tocar no se mueve al acercarte (1.7.0).
local function pintarTodo()
	if not (F and F:IsShown()) then return end
	Rs.pintadas = (Rs.pintadas or 0) + 1 -- (1.7.9, 32: para el banco)
	local comp = compacto()
	local g = Gu.Actual()
	local i = g and Gu.Indice()
	local live = g and vivo()
	local v = i and Gu.Vista(i)
	local x, ancho = PAD, ANCHO - 2 * PAD
	-- Vista previa: miras otro paso que el de ahora.
	local previa = v ~= nil and live ~= nil and v.index ~= live
	cxR.previa = previa
	cxR.vista = v
	cxR.flechaMeta = metaDeLaFlecha(v) -- 1.5.5: la meta a la que va la flecha (va primero, con su raya)
	-- 1.3.9 (71): en la vista compacta, solo lo esencial (el paso, sus metas y
	-- la flecha); el pie, «Antes» y «Mientras estás aquí», al pasar el ratón
	-- (rutas.rastreadorEsencial).
	local esencial = comp and N.Ajuste(M.ID .. ".rastreadorEsencial") ~= false and not Rs.EstaEncima()
	if ui.pasoClic then
		ui.pasoClic:EnableMouse(not enPelea())
		ui.pasoClic:SetShown(v ~= nil)
	end
	-- 1.3.8: otra guía: la tarjeta del cierre que cerraste vuelve a valer.
	local gid = idGuia(g)
	if est.finCerrada and est.finCerrada ~= gid then est.finCerrada = nil end
	if est.finPedida and est.finPedida ~= gid then est.finPedida = nil end
	local hecha = g ~= nil and v == nil and terminada()
	-- 1.7.0: tu plan. Sin otra cosa que seguir, el recuadro entero es él.
	cxR.plan = Rs.PlanDeAhora()
	cxR.solo = cxR.plan ~= nil and not (g and v) and not est.fin
	local conAvance = cabecera(g, v, hecha and not cxR.solo)
	local y = (ui.altoCab or CAB) + K.ESP.s
	-- 1.3.7c: plegada, solo el paso de ahora y la flecha (1.7.0: y sus botones).
	if Rs.Plegada() and g and v then
		for _, f in ipairs({ ui.huellas, ui.plan, ui.planLuego, ui.aviso, ui.vacio, ui.fin, ui.nota, ui.mas, ui.antes, ui.flecha }) do f:Hide() end
		ocultarPie()
		ocultarPaso(cxR)
		pintarSiguientes(nil)
		y = pintarAhora(sobreElPaso(g, v, previa), x, y, ancho, false, true)
		-- La meta de ahora, como en la compacta (con su clic); sin metas, el título.
		local abiertas = metasAbiertas(v, cxR.flechaMeta)
		if abiertas[1] then
			ui.paso:Hide()
			y = pintarFila(cxR, 1, v, abiertas[1], x, y + 2, ancho, nil, 3, false, true)
		else
			K.Escribir(ui.paso, tituloPaso(v))
			ui.paso:ClearAllPoints()
			ui.paso:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
			ui.paso:Show()
			y = y + K.Parrafo(ui.paso, ancho, 3) + 4
		end
		ui.conFlecha = live ~= nil
		y = ponerFlecha(v, x, y, ancho)
		F:SetHeight(y + K.ESP.s)
		acoplar()
		cxR.cola = false -- (plegada: el ratón no cambia nada)
		return
	end
	if conAvance and not comp and not (filaFija() and y + 20 > ui.yAhora) then
		ui.huellas:ClearAllPoints()
		ui.huellas:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
		ui.huellas:Show()
		y = y + 20
	else
		ui.huellas:Hide()
	end
	local vacio = not (g and v)
	local d = aviso(v, live)
	cxR.soloAbiertas, cxR.pregunta = not previa, d and d.ahora and d.mision or nil
	ui.paso:SetShown(not vacio)
	ui.nota:Hide()
	ui.mas:Hide()
	ui.flecha:Hide()
	ui.conFlecha = false
	ui.antes:Hide()
	-- 1.7.0: los botones del paso, a la derecha de «Ahora» (también sin paso: «A la mano»).
	y = pintarAhora(not vacio and sobreElPaso(g, v, previa) or cxR.solo and Rs.SobrePlan() or nil, x, y, ancho, not vacio and not esencial)
	local antes -- lo que la ruta agregó antes de la meta de ahora
	if not vacio then
		local titulo = tituloPaso(v)
		if tituloRepetido(v, titulo) then
			ui.paso:Hide()
		else
			K.Escribir(ui.paso, titulo)
			ui.paso:ClearAllPoints()
			ui.paso:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
			y = y + K.Parrafo(ui.paso, ancho, 3) + 4
		end
		if comp then
			y = y + 2
			local resto
			y, resto, antes = pintarMetasCompacto(cxR, v, x, y, ancho)
			-- (1.7.0: «y N más» siempre: salía solo con el ratón encima y empujaba la flecha)
			if resto > 0 then
				K.Escribir(ui.mas.Texto, format(L["y %d más"], resto))
				ui.mas:ClearAllPoints()
				ui.mas:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
				ui.mas:SetWidth(ancho)
				ui.mas:Show()
				y = y + 16 + 2
			end
			-- El latido mira lo mismo: si no, repinta todo cada segundo. La
			-- flecha va al paso que se ve (el motor), sea el de ahora u otro.
			ui.conFlecha = live ~= nil
			y = ponerFlecha(v, x, y, ancho)
		else
			local nota = N.Ajuste("ui.showNotes") ~= false and notaPaso(v) or nil
			if nota then
				-- (1.7.0: «Lo que lleva X, con lo que ya tienes descontado:» y su lista; aquí la lista son las filas)
				nota = nota:match("^([^\n]-:)%s*\n\226\128\162") or nota:match("^([^\n]-\239\188\154)%s*\n\226\128\162") or nota
				ui.nota:ClearAllPoints()
				ui.nota:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
				y = y + Rs.Frases(ui.nota, nota, ancho, 4) + K.ESP.s
				ui.nota:Show()
			end
			y = y + 2
			local here = M.Aqui()
			y = pintarMetas(cxR, v, x, y, ancho, here and here.map)
			y = y + K.ESP.xs
		end
		-- El objeto de misión (1.3.9: en la compacta, cuando estás cerca de su objetivo). 1.7.0: solo si su
		-- botón anda suelto en la pantalla; dentro del recuadro, la fila «Ahora» ya lo tiene y dice qué hace.
		if ui.acciones then
			if cxR.objeto then cxR.objeto:Hide() end
		elseif comp then
			local yo = pintarObjeto(cxR, x, y + 2, ancho, true)
			if yo ~= y + 2 then y = yo end
		else
			y = pintarObjeto(cxR, x, y, ancho)
		end
		if not comp then y = pintarCerca(cxR, x, y, ancho, MAX_CERCA, true) end
	else
		ocultarPaso(cxR)
	end
	-- La pregunta sobre lo que haces ahora (el fin de la guía, una misión perdida, una que aún no puedes tomar).
	if d and d.ahora then y = pintarAviso(d, x, y + K.ESP.xs, ancho) end
	-- «Luego»: en «Tu ruta», las dos paradas que siguen.
	if not vacio then
		y = pintarSiguientes(not previa and v or nil, x, y + K.ESP.xs, ancho, (not comp or enRuta()) and 2 or 1)
	else
		pintarSiguientes(nil)
	end
	-- Mi plan
	local hp
	y, hp = pintarPlan(x, y, ancho, comp)
	-- 1.3.8: terminada, la tarjeta propia (o nada, si la cerraste) en vez del cuadro vacío.
	local fin = vacio and not est.fin and hp == 0 and hecha
	local dFin = fin and finPermitida(g) and datosFin(g) or nil
	local conVacio = vacio and not est.fin and hp == 0 and not fin
	if conVacio then ponerVacio(ui.vacio, g) end
	ui.vacio:SetShown(conVacio)
	if not dFin then ui.fin:Hide() end
	if conVacio then
		local vh = ui.vacio:Acomodar(ancho)
		ui.vacio:ClearAllPoints()
		ui.vacio:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
		y = y + vh + K.ESP.base
	end
	if dFin then
		y = y + K.ESP.xs
		local fh = pintarFin(dFin, ancho)
		ui.fin:ClearAllPoints()
		ui.fin:SetPoint("TOPLEFT", F, "TOPLEFT", x, -y)
		y = y + fh + K.ESP.s
	end
	-- Una sugerencia, en una línea y abajo de todo: si la aceptas, es el recuadro entero el que cambia.
	if not (d and d.ahora) then y = pintarAviso(d, x, y + (d and K.ESP.xs or 0), ancho) end
	-- Cerrada la tarjeta y sin nada más: solo la cabecera.
	if fin and not dFin and not d and not ui.acciones then
		ocultarPie()
		F:SetHeight(ui.altoCab or CAB)
		cxR.cola = false
		return
	end
	-- 1.7.9 (32): lo de abajo es lo único que cambia al pasar el ratón: se pinta aparte (Rs.PintarCola), y el ratón
	-- solo repinta eso (antes, el recuadro entero al entrar y otra vez al salir).
	cxR.cola = (comp and N.Ajuste(M.ID .. ".rastreadorEsencial") ~= false) and { x = x, y = y, ancho = ancho, vacio = vacio,
		comp = comp, antes = antes, previa = previa, g = g } or false
	Rs.PintarCola(cxR.cola or { x = x, y = y, ancho = ancho, vacio = vacio, comp = comp, antes = antes, previa = previa, g = g }, esencial)
end

-- Lo demás, al pasar el ratón: lo que hay cerca (o lo que la ruta agregó antes) y el pie. c: lo que pintarTodo dejó
-- anotado; esencial: sin el ratón encima (en la vista compacta).
function Rs.PintarCola(c, esencial)
	local x, y, ancho, vacio, comp, antes, previa, g = c.x, c.y, c.ancho, c.vacio, c.comp, c.antes, c.previa, c.g
	ui.antes:Hide()
	-- (el «⋯» de la fila «Ahora» también es de pasar el ratón; su texto le deja lugar)
	if ui.sobrePaso:IsShown() then
		local con = not vacio and not esencial
		local wb = (ui.acciones and #ui.acciones or 0) * (BOTON + ENTRE)
		ui.sobrePaso:SetWidth(ancho - wb - (con and 22 or 0))
		ui.pasoMenu:SetShown(con)
	end
	if not vacio and comp then
		if esencial then
			pintarCerca(cxR, x, y, ancho, 0, false)
		elseif antes then
			K.Escribir(ui.antes.Texto, format(L["Antes: %s"], antes))
			ui.antes:ClearAllPoints()
			ui.antes:SetPoint("TOPLEFT", F, "TOPLEFT", x, -(y + 2))
			ui.antes:SetWidth(ancho)
			ui.antes:Show()
			y = y + 20
			pintarCerca(cxR, x, y, ancho, 0, false)
		else
			y = pintarCerca(cxR, x, y + 2, ancho, 1, false)
		end
	end
	if not vacio and not esencial then
		if enRuta() and not previa then
			y = pintarPie({ ui.saltar, ui.leer }, { ui.terminar }, x, y, ancho)
		elseif Rs.EsMision(g) and not previa then
			y = pintarPie({ ui.detalle }, { ui.dejar }, x, y, ancho)
		else
			-- Omitir salta el paso que se ve (Engine.Skip): en la vista previa no se
			-- ofrece aquí (el detalle dice cuál omite).
			local lista = { ui.detalle, ui.leer }
			if not previa then lista[#lista + 1] = ui.omitir end
			y = pintarPie(lista, { ui.anterior, ui.siguiente }, x, y, ancho)
			-- 1.5.7 (integración): «Ver el siguiente» y «‹» apagados, con su porqué, si no hay otro paso a
			-- donde mirar (antes clicables y mudos en el último paso de la guía: lo vio prueba_botones).
			activoConPorque(ui.siguiente, hayOtroPaso(1), L["Es el último paso de esta guía."])
			activoConPorque(ui.anterior, hayOtroPaso(-1), L["Es el primer paso de esta guía."])
		end
	else
		ocultarPie()
	end
	F:SetHeight(y)
	acoplar() -- (al crecer, el juego pudo subirlo para que quepa en la pantalla)
end

---------------------------------------------------------------------------
-- 1.7.7 (mejora 16): lo que tarda el recuadro, en tu PC. Del aviso de avance del juego (UI_INFO_MESSAGE: solo la
-- hora, nunca su texto) a la pintada que lo enseña; aparte, lo que tarda el juego en su QUEST_LOG_UPDATE; y lo que
-- cuesta cada pintada. Las últimas Rs.MEDIDAS_TOPE de cada una, en N.Datos("rutas").medidasRecuadro, y la cuenta en
-- /alfa rendimiento (la mediana y el 95 %).
---------------------------------------------------------------------------
Rs.MEDIDAS_TOPE = 40
do
local relojMs = rawget(_G, "debugprofilestop")
local avisoEn, juegoVisto -- (ms del reloj del juego)
local function anotarMedida(clave, v)
	local d = datos()
	local m = type(d.medidasRecuadro) == "table" and d.medidasRecuadro or {}
	d.medidasRecuadro = m
	local l = type(m[clave]) == "table" and m[clave] or {}
	m[clave] = l
	l[#l + 1] = floor(v * 100 + 0.5) / 100
	while #l > Rs.MEDIDAS_TOPE do table.remove(l, 1) end
end
-- -> la mediana y el 95 % de una medida (ms) | nil
function Rs.Medida(clave)
	local m = datos().medidasRecuadro
	local l = type(m) == "table" and type(m[clave]) == "table" and m[clave] or nil
	if not (l and #l > 0) then return nil end
	local c = {}
	for i, v in ipairs(l) do c[i] = v end
	table.sort(c)
	return c[max(1, floor(#c * 0.5 + 0.5))], c[max(1, floor(#c * 0.95 + 0.5))], #c
end
N.Evento("UI_INFO_MESSAGE", function()
	if type(relojMs) ~= "function" then return end
	avisoEn, juegoVisto = relojMs(), nil
end)
N.Evento("QUEST_LOG_UPDATE", function()
	if not (avisoEn and not juegoVisto and type(relojMs) == "function") then return end
	juegoVisto = true
	anotarMedida("juego", relojMs() - avisoEn)
end)

function Rs.Pintar()
	local t0 = type(relojMs) == "function" and F and F:IsShown() and relojMs() or nil
	pintarTodo()
	if t0 then
		local t1 = relojMs()
		anotarMedida("pintar", t1 - t0)
		-- (lo que el aviso tardó en llegar a la vista; más de 10 s ya no es de ese aviso)
		if avisoEn then
			if t1 - avisoEn <= 10000 then anotarMedida("avance", t1 - avisoEn) end
			avisoEn = nil
		end
	end
	-- 1.5.1: atenuado en combate, lo que se pintó nuevo tampoco toma el ratón
	if F and Rs.Atenuado() then Rs.Atenuar() end
end
if N.Medidas and N.Medidas.AgregarLineas then
	N.Medidas.AgregarLineas(function()
		local a50, a95, an = Rs.Medida("avance")
		local p50, p95, pn = Rs.Medida("pintar")
		if not (a50 or p50) then return nil end
		local j50, j95 = Rs.Medida("juego")
		local partes = {}
		if a50 then partes[#partes + 1] = format(L["del aviso del juego a la vista, %.2f s (95 %%: %.2f s; %d veces)"], a50 / 1000, a95 / 1000, an) end
		if j50 then partes[#partes + 1] = format(L["el juego, %.2f s (95 %%: %.2f s)"], j50 / 1000, j95 / 1000) end
		if p50 then partes[#partes + 1] = format(L["cada pintada, %.1f ms (95 %%: %.1f ms; %d)"], p50, p95, pn) end
		return { format(L["Lo que tarda el recuadro: %s."], table.concat(partes, "; ")) }
	end)
end
end

---------------------------------------------------------------------------
-- La ventana de detalle: el paso entero y todos los pasos
---------------------------------------------------------------------------

local D -- la ventana
local dui = {}
local dvista = "paso"

local function construirDetalle()
	D = K.Ventana({ nombre = "AlfaRastreadorDetalle", titulo = L["Detalle de la guía"], icono = "ic-guia", ancho = 460, alto = 600 })
	local cuerpo = D.Cuerpo
	dui.seg = K.Segmentos(cuerpo, { estilo = "segmentos", valor = dvista,
		opciones = { { valor = "paso", texto = L["Este paso"] }, { valor = "pasos", texto = L["Todos los pasos"] } },
		alCambiar = function(valor) if valor ~= dvista then dvista = valor Rs.PintarDetalle() end end })
	dui.scroll = K.Desplazable(cuerpo)
	local C = dui.scroll.Contenido
	dui.cx = nuevoCx(C)
	-- Tu plan
	dui.planSobre = K.Texto(C, "mayus", "acento")
	dui.planTitulo = K.Texto(C, "etiqueta", "texto")
	dui.planTitulo:SetWordWrap(true)
	dui.planVer = K.Boton(C, L["Ver el plan"], function()
		local d = M.Planes and M.Planes.Tarjeta()
		if d and M.VistaPlanes then M.VistaPlanes.Abrir(d.plan.id) end
	end, { tipo = "secundario", tam = "chico", icono = "ic-lista" })
	dui.planLinea = K.Linea(C, "linea")
	-- El paso
	dui.titulo = K.Texto(C, "subtitulo", "texto")
	dui.titulo:SetWordWrap(true)
	dui.nota = K.Texto(C, "nota", "textoSuave")
	dui.nota:SetWordWrap(true)
	dui.vacio = K.Vacio(C, { lobo = "dormido", titulo = L["No sigues ninguna guía"],
		texto = L["Elige qué quieres hacer y Alfa te lleva paso a paso."],
		accion = { texto = L["¿Qué quieres hacer?"], icono = "ic-lobo", alClic = function() if M.Asistente then M.Asistente.Abrir() end end } })
	-- Todos los pasos
	dui.lista = K.Lista(cuerpo, {
		alto = K.ALTO.filaCompacta,
		crear = function(fila)
			fila.Num = K.Texto(fila, "numero", "textoTenue")
			fila.Num:SetPoint("LEFT", fila, "LEFT", 8, 0)
			fila.Num:SetWidth(28)
			fila.Num:SetJustifyH("RIGHT")
			fila.Hecho = K.Icono(fila, "ic-exito", 12, "acento")
			fila.Hecho:SetPoint("LEFT", fila, "LEFT", 42, 0)
			fila.Texto = K.Texto(fila, "etiqueta", "texto")
			fila.Texto:SetPoint("LEFT", fila, "LEFT", 60, 0)
			fila.Texto:SetPoint("RIGHT", fila, "RIGHT", -8, 0)
		end,
		pintar = function(fila, i)
			local v = Gu.Vista(i)
			fila.Num:SetText(tostring(i))
			K.Escribir(fila.Texto, v and tituloPaso(v) or "")
			local actual = i == vivo()
			local e = estadoPaso(i)
			local hecho = e == "hecho" or e == "omitido"
			fila.Hecho:SetShown(hecho and true or false)
			K.ColorTexto(fila.Texto, actual and "acento" or (hecho and "textoTenue" or "texto"))
		end,
		alClic = function(i, _, boton)
			-- 1.3.9: clic derecho: «Empezar desde este paso» y «Restablecer esta guía».
			if boton == "RightButton" then
				if M.Restablecer then
					local fila = dui.lista
					K.Menu(fila, M.Restablecer.Opciones(i), nil, function(fn) if type(fn) == "function" then fn() end end, 260)
				end
				return
			end
			Gu.Ir(i)
			dvista = "paso"
			dui.seg:SetValor("paso")
			Rs.PintarDetalle()
		end,
		elegir = false,
	})
	-- El pie: Anterior a la izquierda; Omitir y Siguiente a la derecha.
	dui.atras = K.Boton(D, L["Anterior"], function() Gu.Anterior() end, { tipo = "fantasma", tam = "chico" })
	dui.omitir = K.Boton(D, L["Omitir"], function() Rs.Omitir() end, { tipo = "fantasma", tam = "chico", ayuda = L["Omite este paso: la guía sigue con el siguiente. Puedes volver a él con Anterior."] })
	dui.siguiente = K.Boton(D, L["Ver el siguiente"], function() Gu.Siguiente() end,
		{ tipo = "secundario", tam = "chico", ayuda = L["Solo para mirar: tu paso de ahora no cambia. Alfa avanza sola cuando lo cumples."] })
	D:SetPie({ dui.omitir, dui.siguiente }, { dui.atras })
	D:SetScript("OnShow", function() Rs.PintarDetalle() end)
	D.alAcomodar = function() Rs.PintarDetalle() end
end

function Rs.PintarDetalle()
	if not (D and D:IsShown()) then return end
	local g = Gu.Actual()
	local i = g and Gu.Indice()
	local live = g and vivo()
	local v = i and Gu.Vista(i)
	local vacio = not (g and v)
	local nombre, linea = resumenGuia(g, v)
	D:SetTitulo(g and nombre or L["Detalle de la guía"], linea, "ic-guia")
	local m = D.margen
	local ancho = D:AnchoCuerpo()
	local y = K.ESP.m
	dui.seg:SetShown(not vacio)
	if not vacio then
		local hs = dui.seg:Acomodar(ancho)
		dui.seg:ClearAllPoints()
		dui.seg:SetPoint("TOPLEFT", D.Cuerpo, "TOPLEFT", m, -y)
		y = y + hs + K.ESP.m
	end
	local alto = max(80, D:AltoCuerpo() - y - K.ESP.s)
	for _, b in ipairs({ dui.atras, dui.omitir, dui.siguiente }) do b:SetActivo(not vacio) end
	if not vacio then dui.atras:SetActivo(i > 1) end
	-- Omitir salta el paso que se ve: en la vista previa dice cuál.
	local previa = v ~= nil and live ~= nil and v.index ~= live
	dui.cx.previa = previa
	dui.cx.flechaMeta = metaDeLaFlecha(v) -- 1.5.5: la de la flecha lleva la raya de «ahora»
	local omitir = previa and format(L["Omitir el paso %d"], numeroPaso(v.index)) or L["Omitir"]
	if dui.omitir.alfaRotulo ~= omitir then
		dui.omitir.alfaRotulo = omitir
		dui.omitir:SetTexto(omitir)
	end
	-- Todos los pasos
	if dvista == "pasos" and not vacio then
		dui.scroll:Hide()
		-- 1.5.1: con los estados que el motor ya evaluó (antes, la vista de TODOS los
		-- pasos en cada pintada solo para quitar los que no son para ti); las vistas,
		-- solo de las filas que se ven (su pintar).
		local datosLista = {}
		for k = 1, Gu.Total() do
			local e = estadoPaso(k)
			if e and e ~= "na" then datosLista[#datosLista + 1] = k end
		end
		dui.lista:ClearAllPoints()
		dui.lista:SetPoint("TOPLEFT", D.Cuerpo, "TOPLEFT", m - 4, -y)
		dui.lista:Acomodar(ancho + 8, alto)
		dui.lista:SetDatos(datosLista)
		for pos, k in ipairs(datosLista) do if k == live then dui.lista:IrA(pos) end end
		dui.lista:Show()
		return
	end
	dui.lista:Hide()
	dui.scroll:Show()
	dui.scroll:ClearAllPoints()
	dui.scroll:SetPoint("TOPLEFT", D.Cuerpo, "TOPLEFT", m, -y)
	dui.scroll:Acomodar(ancho + 12, alto)
	local cx = dui.cx
	local w = ancho
	local cy = 0
	-- Tu plan
	local d = M.Planes and M.Planes.Tarjeta()
	local conPlan = d ~= nil
	for _, p in ipairs({ dui.planSobre, dui.planTitulo, dui.planVer, dui.planLinea }) do p:SetShown(conPlan) end
	if conPlan then
		K.Escribir(dui.planSobre, K.Mayus(d.total > 0 and format(L["Mi plan · %s · %d de %d"], d.nombre, d.hechas, d.total) or format(L["Mi plan · %s"], d.nombre)))
		dui.planSobre:ClearAllPoints()
		dui.planSobre:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", 0, -cy)
		dui.planSobre:SetWidth(w)
		cy = cy + 16
		K.Escribir(dui.planTitulo, d.titulo or "")
		dui.planTitulo:ClearAllPoints()
		dui.planTitulo:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", 0, -cy)
		cy = cy + K.Parrafo(dui.planTitulo, w) + K.ESP.s
		dui.planVer:ClearAllPoints()
		dui.planVer:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", 0, -cy)
		cy = cy + K.ALTO.botonChico + K.ESP.m
		dui.planLinea:ClearAllPoints()
		dui.planLinea:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", 0, -cy)
		dui.planLinea:SetPoint("TOPRIGHT", cx.padre, "TOPLEFT", w, -cy)
		cy = cy + K.ESP.m
	end
	-- El paso
	if vacio and not conPlan then ponerVacio(dui.vacio, g) end
	dui.vacio:SetShown(vacio and not conPlan)
	dui.titulo:SetShown(not vacio)
	dui.nota:Hide()
	if vacio then
		ocultarPaso(cx)
		if not conPlan then
			local vh = dui.vacio:Acomodar(w)
			dui.vacio:ClearAllPoints()
			dui.vacio:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", 0, -cy)
			cy = cy + vh
		end
	else
		K.Escribir(dui.titulo, tituloPaso(v))
		dui.titulo:ClearAllPoints()
		dui.titulo:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", 0, -cy)
		cy = cy + K.Parrafo(dui.titulo, w) + 4
		local nota = notaPaso(v)
		if nota then
			K.Escribir(dui.nota, nota)
			dui.nota:ClearAllPoints()
			dui.nota:SetPoint("TOPLEFT", cx.padre, "TOPLEFT", 0, -cy)
			cy = cy + K.Parrafo(dui.nota, w) + K.ESP.s
			dui.nota:Show()
		end
		cy = cy + 2
		local here = M.Aqui()
		cy = pintarMetas(cx, v, 6, cy, w - 6, here and here.map)
		cy = cy + K.ESP.s
		cy = pintarObjeto(cx, 0, cy, w)
		cy = pintarCerca(cx, 0, cy + K.ESP.xs, w, MAX_CERCA_DETALLE, true)
	end
	dui.scroll:SetAltoContenido(cy + K.ESP.base)
end

-- vista: "paso" (por omisión, la que tenías) o "pasos".
function Rs.AbrirDetalle(vista)
	if not D then construirDetalle() end
	if vista == "paso" or vista == "pasos" then
		dvista = vista
		dui.seg:SetValor(vista)
	end
	D:Abrir()
	Rs.PintarDetalle()
end

function Rs.AlternarDetalle()
	if D and D:IsShown() then D:Cerrar() else Rs.AbrirDetalle() end
end

function Rs.DetalleVisible() return D ~= nil and D:IsShown() end
-- 1.3.8 (para el banco): la tarjeta del cierre, el aviso y los cuadros vacíos.
function Rs.Piezas() return { fin = ui.fin, aviso = ui.aviso, vacio = ui.vacio, vacioDetalle = dui.vacio, cab = ui.cab, pasoMenu = ui.pasoMenu,
	siguientes = ui.siguientes, flecha = ui.flecha, ahora = ui.sobrePaso, accion = ui.accion, paso = ui.paso, plan = ui.plan, planLuego = ui.planLuego, mas = ui.mas,
	antes = ui.antes, detalle = ui.detalle, leer = ui.leer, omitir = ui.omitir, saltar = ui.saltar, terminar = ui.terminar, dejar = ui.dejar,
	anterior = ui.anterior, siguiente = ui.siguiente, pieLinea = ui.pieLinea, huellas = ui.huellas } end
function Rs.FilasMeta() return cxR and cxR.metas or {} end -- 1.5.1 (para el banco)

-- Muchas cosas cambian seguido (cada bicho muerto, cada paso): se pinta una
-- vez por tanda, lo que esté a la vista.
-- 1.4.5 (15): al entrar (y tras cada pantalla de carga, N.Cargando: la carga
-- y sus 3 s de calma) el juego manda el diario, las bolsas, el paso y el tema
-- muchas veces seguidas; el rastreador ya se pintó al mostrarse, así que lo
-- que cambie mientras se junta en UNA pintada al terminar la carga.
local function cargando() return type(N.Cargando) == "function" and N.Cargando() == true end
local pintarTanda
pintarTanda = function()
	if cargando() then N.Despues(0.4, pintarTanda) return end
	est.pendiente = false
	Rs.Pintar()
	Rs.PintarDetalle()
end
local function luego()
	if est.pendiente or not ((F and F:IsShown()) or (D and D:IsShown())) then return end
	est.pendiente = true
	N.Despues(0.05, pintarTanda)
end
Rs.Luego = luego
-- 1.8.2 (6): la cuenta de «Para ti» terminó o cambió: la línea del recuadro se rehace.
M.Escuchar("PARATI", function() luego() end)
-- 1.7.0 (G1, G4): el número de lobos de cada misión (Juntos.lua) y el avance de tu grupo (Grupo.lua).
if N.Escuchar then
	N.Escuchar("ALFA_MANADA_MISIONES", function() luego() end)
	N.Escuchar("PARTY_PROGRESS", function() luego() end)
end

---------------------------------------------------------------------------
-- Los reemplazos
---------------------------------------------------------------------------

-- 1.5.0: cuándo se ve el rastreador lo decide él (antes lo decía la ventana
-- del motor por GUIDE_FRAME): con ui.shown, salvo en combate con ui.combat
-- «hide» y dentro de una instancia con ui.instance «hide» (de fábrica) hasta
-- que lo abras ahí (Rs.Mostrar).
local adentroAbierto = false
-- 1.7.7 (R): lo mismo sin la pelea (si solo la pelea lo esconde, los botones del paso se quedan donde estaban).
function Rs.DebeVerseSinPelea()
	if N.Ajuste("ui.shown") == false then return false end
	local Cp = N.Cliente
	local dentro = Cp and Cp.EnInstancia and Cp.EnInstancia()
	if dentro and not adentroAbierto and (N.Ajuste("ui.instance") or "hide") == "hide" then return false end
	return true
end
function Rs.DebeVerse()
	if not Rs.DebeVerseSinPelea() then return false end
	if enPelea() and N.Ajuste("ui.combat") == "hide" then return false end
	return true
end

-- 1.9.1 (20): al entrar se arma por partes (24 ms en una PC lenta: el cuadro más largo tras la pantalla de carga). A
-- medias nadie lo ve: F solo existe mientras corre un pedazo. Quien lo necesite ya (una pelea, abrirlo) lo termina.
do
local armado, medio = nil, nil
function Rs.ConstruirYa()
	if armado then armado:Terminar() end
	if not F then construir() end
end
function Rs.ConstruirPorPartes(luegoDe)
	if F or armado or not N.EnPedazos then Rs.ConstruirYa() return luegoDe() end
	armado = N.EnPedazos(construir, { tope = 5,
		alSeguir = function() if medio then F, medio = medio, nil end end,
		alPausar = function() medio, F = F, nil end,
		alAcabar = function() armado = nil luegoDe() end })
	if F then armado = nil end -- (cupo en un cuadro)
end
end
local function pedidoVentana(p)
	if not F then Rs.ConstruirYa() end
	est.mostrar = Rs.DebeVerse()
	if est.mostrar then
		-- 1.4.5 (15): al mostrarse, se pinta una vez (su OnShow); ya a la
		-- vista, el motor lo vuelve a pedir a cada rato (al entrar, tres
		-- veces en el mismo cuadro): se junta con lo demás (luego).
		if not F:IsShown() then
			ponerEnSuLugar()
			est.pintadoAlMostrar = false
			F:Show()
			-- (sin su OnShow, por ejemplo con la interfaz oculta: se pinta igual)
			if not est.pintadoAlMostrar then Rs.Pintar() end
		else
			luego()
		end
	else
		F:Hide()
		desacoplar() -- (1.7.7: ya escondido, igual avisa: entrar con él cerrado, una mazmorra)
	end
end

-- GUIDE_END: el fin de una guía va en el aviso del rastreador (y en un
-- aviso flotante si el rastreador está oculto).
local function pedidoFin(p)
	if p.accion == "ocultar" then
		est.fin = nil
		luego()
		return
	end
	est.fin = p
	if F and F:IsShown() then
		Rs.Pintar()
	else
		-- 1.2.6: lo mismo que el rastreador (antes decía «Terminaste» aunque
		-- quedaran pasos, y la página Hoy te mandaba a seguir).
		finAlDia()
		local m = p.modelo or {}
		if m.complete then
			local sig = not m.next and not m.choose and M.Siguiente and M.Siguiente.Proponer() or nil
			local uno = (m.next and seguirCon(m.nextLabel or nombreGuia(m.next))) or (sig and seguirCon(sig.nombre)) or L["¿Qué sigue?"]
			K.Aviso({ lobo = "aullando", titulo = format(L["¡Bien hecho! %s"], m.label or ""), texto = L["Terminaste esta guía."],
				duracion = 12, accion = { texto = uno, alClic = function()
					est.fin = nil
					if sig then M.Siguiente.Seguir(sig) elseif p.Empezar then p.Empezar() else M.Empezar() end
				end } })
		else
			K.Aviso({ lobo = "atento", titulo = format(L["Final de %s"], m.label or ""),
				texto = quedaron(m.undone),
				duracion = 12, accion = { texto = L["Ver lo que quedó"], alClic = function() est.fin = nil AlfaNucleo.EmpezarRuta() end } })
		end
	end
end

-- (mientras la ventana del motor siga cargada, su pedido solo hace que el
-- rastreador revise; lo que diga no cuenta)
N.Reemplazar("GUIDE_FRAME", pedidoVentana, function() return F ~= nil and F:IsShown() end)
N.Reemplazar("GUIDE_END", function() end, function() return est.fin ~= nil end)
Rs.PedidoFin = pedidoFin -- (el fin de una guía: alTerminar, más abajo; y el banco)
local function revisarVentana() pedidoVentana({}) end
Rs.RevisarVentana = revisarVentana
-- 1.7.1 (L4): la primera vez que entras, el rastreador leía tu guía (su paquete), se armaba y se pintaba en el mismo
-- cuadro en que arranca todo Alfa: era la mitad de ese cuadro. Ahora cada cosa va en el suyo, en los tres que siguen,
-- todavía bajo la pantalla de carga. En pelea (un /reload a media pelea), de una vez, como siempre.
local porArmar = false
local function armarPronto()
	if porArmar then return end
	porArmar = true
	N.Despues(0, function()
		if Gu.PasoVivo then Gu.PasoVivo() end -- (los botones de Comodidades la preguntan en este mismo cuadro: se lee una vez)
		N.Despues(0, function()
			Rs.ConstruirPorPartes(function()
				N.Despues(0, function()
					porArmar = false
					if not F or F:IsShown() ~= Rs.DebeVerse() then revisarVentana() end -- (si alguien ya lo enseñó, ya está pintado)
				end, true)
			end)
		end, true)
	end, true) -- (1.9.1: en la cola de la entrada, primero que lo demás)
end
for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
	N.Evento(ev, function(e)
		if e == "PLAYER_ENTERING_WORLD" then
			adentroAbierto = false
			if not F and not enPelea() then return armarPronto() end
		end
		revisarVentana()
	end)
end
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "ui.shown" or ruta == "ui.combat" or ruta == "ui.instance" or ruta == "" then revisarVentana() end
end)
if N.AlConectar then N.AlConectar(function() N.Despues(0.5, revisarVentana) end) end

-- 1.5.9: «Al terminar una guía de nivel: seguir solo» (behavior.guideEnd = "continue") no hacía
-- nada. Si solo hay una que sigue, se abre en lugar de la que terminaste. Con varias, o si la guía
-- ya estaba terminada al abrirla, se pregunta como siempre.
-- 1.5.9b: de fábrica, sigue solo (con un aviso que ofrece elegir otra): antes cada 10 niveles había que contestar.
N.Fabrica("behavior", { guideEnd = "continue" })
local conPaso = {} -- las guías que en esta sesión tuvieron un paso por hacer (o la que ya traías al entrar)
N.Escuchar("ALFA_GUIA", function(id) if id and M.GuiaP.porEntrada then conPaso[id] = true end end)
N.Escuchar("ALFA_GUIA_PASO", function(vivo)
	local g = vivo and Gu.Actual()
	if g then conPaso[g.id] = true end
end)
local function seguirSolo(id, modelo)
	if N.Ajuste("behavior.guideEnd") ~= "continue" or not (modelo.next and (conPaso[id] or M.GuiaP.porEntrada)) then return false end
	N.Una("rutas.seguirSolo", 1, function()
		N.FueraDeCombate("rutas.seguirSolo", function()
			local g = Gu.Actual()
			if not (g and g.id == id) or Gu.PasoVivo() then return end -- (ya cambiaste de guía, o el paso volvió)
			local function cerrar()
				for i, t in ipairs(Gu.Pestanas()) do
					if t.id == id then Gu.CerrarPestana(i) break end
				end
			end
			-- 1.5.9b: sin lugar para otra, la terminada se cierra antes (si no, se iba una que sigues)
			local llenas = #Gu.Pestanas() >= (Gu.MAX_PESTANAS or 12) and not M.GuiaP.EnPestana(modelo.next)
			if llenas and M.GuiaP.Cargar(modelo.next) then cerrar() end
			if not Gu.Abrir(modelo.next) then pedidoFin(modelo.pedido) return end
			cerrar()
			K.Aviso({ lobo = "aullando", titulo = format(modelo.complete and L["¡Bien hecho! %s"] or L["Final de %s"], modelo.label or ""),
				texto = format(L["Lo que sigue para tu nivel: %s."], modelo.nextLabel or ""), duracion = 10, prioridad = 2,
				accion = { texto = L["Elegir otra guía"], alClic = function() N.Emitir("SHOW_PICKER") end } })
		end)
	end)
	return true
end

-- La que sigue, ya para tu nivel (1.5.9b: si subiste por otro lado, la que ya pasaste se brinca).
local function laQueToca(id)
	local nivel = N.LeerNumero(UnitLevel and UnitLevel("player"), 0)
	for _ = 1, 10 do
		local f, sig = Gu.Ficha(id), Gu.Siguientes(id)
		if not (f and (tonumber(f.hasta) or 99) <= nivel and #sig == 1) then break end
		id = sig[1]
	end
	return id
end

-- El fin de una guía (ALFA_GUIA_FIN): el aviso del rastreador con lo que sigue.
local function alTerminar(id)
	local g = Gu.Actual()
	if not (g and g.id == id) then return end
	-- las especiales (cerrar mis misiones, recoger, desbloquear) no traen tarjeta
	-- de fin: su cuadro dice qué pasó («Tu plan se quedó sin paso», «¡Plan cumplido!»)
	if M.Guias and M.Guias.Especial and M.Guias.Especial(id) then return end
	local sig = Gu.Siguientes(id)
	local undone = 0
	for i = 1, tonumber(g.total) or 0 do
		local v = Gu.Vista(i)
		if v and v.estado == "omitido" then undone = undone + 1 end
	end
	local toca = #sig == 1 and laQueToca(sig[1]) or nil
	local modelo = { id = id, complete = undone == 0, undone = undone, label = nombreGuia(g), choose = #sig >= 2 or nil,
		next = toca, nextLabel = toca and nombreGuia(toca) or nil }
	local pedido = { modelo = modelo,
		Empezar = function()
			if modelo.choose and M.Camino and M.Camino.Mostrar then M.Camino.Mostrar(id)
			elseif modelo.next and Gu.Abrir(modelo.next) then M.Empezar()
			else N.Emitir("SHOW_PICKER") end
		end,
		Despues = function() end }
	modelo.pedido = pedido
	if not seguirSolo(id, modelo) then pedidoFin(pedido) end
end
N.Escuchar("ALFA_GUIA_FIN", alTerminar)

-- Para la página Hoy (1.2.6): el fin pendiente de la guía, al día.
function Rs.Fin()
	finAlDia()
	return est.fin and est.fin.modelo or nil
end

-- 1.2.6: «Desbloquear» terminada te regresa a tu guía aunque el rastreador
-- esté oculto o muestre otra cosa (antes solo desde su cuadro vacío).
local function revisarDesbloqueo()
	local g = Gu.Actual()
	local id = type(g) == "table" and g.id
	if M.Guias and M.Guias.Especial(id) == "desbloquear" then
		if M.GuiaTerminada and M.GuiaTerminada() then volverDeDesbloquear() end
		return
	end
	-- 1.9.1: la que está en espera y ya entregaste (de otra partida, o seguías otra guía): se va sin mover la tuya
	local p = M.Personaje()
	local q = tonumber(p.desbloqueando)
	if not (q and N.Cliente and N.Cliente.MisionHecha and N.Cliente.MisionHecha(q)) then return end
	for i, t in ipairs((Gu.Pestanas())) do
		if M.Guias.Especial(t.id) == "desbloquear" then
			Gu.CerrarPestana(i, true)
			p.desbloqueando, p.vuelta = nil, nil
			if M.EnCurso and M.EnCurso.Refrescar then M.EnCurso.Refrescar() end
			return
		end
	end
end
for _, msg in ipairs({ "ALFA_GUIA_FIN", "ALFA_GUIA_PASO", "ALFA_GUIA_AVANCE" }) do N.Escuchar(msg, revisarDesbloqueo) end
N.Evento("QUEST_TURNED_IN", function() N.Despues(1, revisarDesbloqueo) end)
-- 1.9.1: y al entrar, lo que ya quedó terminado de otra partida (la guía y su plan).
N.AlConectar(function()
	N.Despues(6, function()
		N.FueraDeCombate("rutas.terminado", function()
			revisarDesbloqueo()
			local Pl = M.Planes
			local pl = Pl and Pl.Activo()
			if pl and pl.mision and Pl.Terminado(pl) then M.Previas.AlTerminar(pl) end
		end)
	end)
end)

for _, msg in ipairs({ "ALFA_GUIA", "ALFA_GUIA_PASO", "ALFA_GUIA_AVANCE", "ALFA_GUIA_VISTA", "ALFA_GUIA_PESTANAS",
	"ALFA_GUIA_FIN", "ALFA_GUIA_OMITIDO", "WAYPOINT_CHANGED", "QUEST_TIMER" }) do
	N.Escuchar(msg, luego)
end
-- 1.4.9 (O29): el registro de misiones, una vez por ráfaga y solo si cambió (N.AlDiario).
M.AlDiario("rastreador", luego)

N.Evento("BAG_UPDATE_DELAYED", luego)
-- Al salir de combate: lo que se dejó para después (agregar lo que falta).
N.Evento("PLAYER_REGEN_ENABLED", luego)
-- 1.5.1: «Atenuar» en combate (Rs.Atenuar).
N.Evento("PLAYER_REGEN_DISABLED", function() Rs.Atenuar() end)
N.Evento("PLAYER_REGEN_ENABLED", function() Rs.Atenuar() end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == "ui.combat" or ruta == "" then Rs.Atenuar() end
	if ruta == M.ID .. ".rastreadorAncho" or ruta == M.ID .. ".rastreadorEscala" or ruta == M.ID .. ".rastreadorOpacidad"
		or ruta == "nucleo.escalaVentanas" or ruta == M.ID or ruta == "" then
		Rs.AplicarTamano()
		luego()
	end
	if ruta == "ui.upcoming" or ruta == "ui.upcomingOpen" then luego() end
end)
-- 1.3.8: en combate, la X y la tarjeta no toman el ratón.
N.Evento("PLAYER_REGEN_DISABLED", function()
	local b = ui.aviso
	if b then b.Cerrar:EnableMouse(false) b:EnableMouse(false) end
	local t = ui.fin
	if t then t.Cerrar:EnableMouse(false) t:EnableMouse(false) end
end)
-- Otro tema (el del bando llega un segundo después de entrar): con lo demás.
K.AlRepintar(luego)
local VISTA = { [M.ID .. ".seguimientoCompleto"] = true, ["ui.compact"] = true, ["ui.showNotes"] = true }
N.Escuchar("SETTING_CHANGED", function(ruta)
	if ruta == M.ID .. ".cercaBoton" then Rs.BotonCerca() end
	if VISTA[ruta] or ruta == "" then luego() end
end)
M.Escuchar("PLANES", luego)
M.Escuchar("PLAN_AVANCE", luego)
-- 1.7.9 (15): caminando a una meta de lugar solo cambian las yardas: ese texto, y nada más (antes, el recuadro entero
-- cada 1,5 s). Un texto de una línea que cambia de número no cambia el alto de la fila.
M.Escuchar("PLAN_DISTANCIA", function(m, texto)
	local b = ui.plan
	if not (b and b:IsShown() and b.Texto:IsShown() and type(m) == "table" and b.alfaDistancia == m.uid) then return end
	if type(texto) ~= "string" or texto == "" then return end
	if cxR and cxR.plan then cxR.plan.texto = texto end
	Rs.distancias = (Rs.distancias or 0) + 1 -- (para el banco)
	K.Escribir(b.Texto, texto)
end)
M.Escuchar("VUELTA", luego)

function Rs.Visible() return F ~= nil and F:IsShown() end
-- 1.5.0 (oleada 3): para la tecla de la guía y el menú de Alfa (UI/Interfaz.lua).
AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.AbrirRastreador = function() Rs.Mostrar() end
-- 1.7.7 (mejora 4): ¿el recuadro se ve? (Comodidades/Juego.lua: en una mazmorra, sin él, vuelve la lista del juego)
-- (revisión 1.7.7: escondido SOLO por la pelea, con «En combate: Ocultar», cuenta como a la vista: vuelve al terminar,
-- y la lista del juego no debe salir en cada pelea de una mazmorra y esconderse al acabar)
AlfaRuta.RecuadroVisible = function()
	if F == nil then return false end
	if F:IsVisible() then return true end
	return enPelea() and N.Ajuste("ui.combat") == "hide" and not N.Oculto() and Rs.DebeVerseSinPelea() and true or false
end
function Rs.Mostrar()
	-- (dentro de una instancia, abrirlo a mano lo deja abierto ahí)
	adentroAbierto = true
	if N.Ajuste("ui.shown") == false then Rs.Uso("abrir") end -- (1.7.7: un «ui.shown» que no cambia no suma)
	N.PonerAjuste("ui.shown", true)
	revisarVentana()
end

-- 1.5.1: el tamaño del rastreador, en Ajustes › Misiones (y su «Lo que sigue»).
do
	local function pct(v) return format("%d %%", floor((tonumber(v) or 1) * 100 + 0.5)) end
	local ok, err = N.Pagina({ page = "questing", key = "questing", tab = "Quests",
		section = L["El rastreador"], controls = {
			{ kind = "slider", key = M.ID .. ".rastreadorAncho", label = L["Ancho"], min = ANCHO_MIN, max = ANCHO_MAX, step = 10,
				format = function(v) return format("%d", floor((tonumber(v) or 344) + 0.5)) end,
				help = L["Qué tan ancho es el rastreador de la guía. Más ancho, menos renglones por meta."],
				search = "tracker width, wide, narrow, ancho, rastreador" },
			{ kind = "slider", key = M.ID .. ".rastreadorEscala", label = L["Tamaño"], min = 0.7, max = 1.5, step = 0.05, format = pct,
				help = L["Agranda o achica el rastreador entero, con su letra. Se suma al tamaño de las ventanas de Alfa."],
				search = "tracker scale, size, bigger, smaller, escala, rastreador" },
			{ kind = "slider", key = M.ID .. ".rastreadorOpacidad", label = L["Fondo"], min = 0.3, max = 1.15, step = 0.05, format = pct,
				help = L["Qué tan oscuro es el fondo del rastreador. Más bajo, se ve más el juego detrás."],
				search = "tracker opacity, background, transparent, alpha, opacidad, fondo" },
			{ kind = "toggle", key = "ui.upcomingOpen", label = L["«Lo que sigue» bajo el rastreador"],
				help = L["Una o dos líneas con lo que sigue después de lo de ahora. Clic: mira ese paso."],
				search = "upcoming steps, next steps, preview, lo que sigue" },
		} })
	if not ok then N.Error(err) end
end

-- 1.4.5 (opt, mejoras 15 y 16): «la cuenta sube en unos 3 s» se miraba a ojo en /alfa confirmar. 1.7.7 (mejora 16):
-- se quitó; ahora se mide sola (abajo, «Lo que tarda el recuadro»).
