-- Alfa - Bienvenida: tus atajos de Alfa (1.3.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Una ventana con todos los atajos de Alfa (los del motor y los de cada
-- módulo, de sus Bindings.xml) para cambiarlos ahí mismo: clic y pulsa la
-- tecla (K.Atajo, que guarda con SetBinding y SaveBindings fuera de combate).
--   M.Teclas.Lista() -> { { accion, nombre }, ... }
--   M.Teclas.Abrir()
-- La lista sale del juego: cada atajo de Alfa tiene su BINDING_NAME_ALFA_* (o
-- BINDING_NAME_CLICK Alfa*); también se leen los de la categoría «Alfa»
-- (GetBinding). Un módulo nuevo con su Bindings.xml sale solo.
-- 1.4.8 (U12): por módulo (Tc.ModuloDe), con un buscador (por nombre o por
-- tecla) y el filtro «Sin tecla». Las filas se arman una vez; buscar y filtrar
-- solo las esconden (Tc.Filtrar).
--   Tc.Grupos() -> { { id, titulo, atajos = { { accion, nombre }, ... } }, ... }
--   Tc.Filtrar(texto, soloSin) -> cuántas filas quedan a la vista
-- 1.7.9 (mejora 29): los botones del paso (el objeto de misión, la tecla del paso, el enemigo, la piedra y el
-- raro) van arriba, en su propio grupo «Botones del paso»: con el recuadro cerrado su tecla es la única manera
-- de usarlos. Tc.Abrir({ tecla = accion }) abre y espera la tecla de esa fila (el aviso «Ponerle una tecla»).

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ESP = K.ESP

local type, ipairs, pairs, pcall, rawget = type, ipairs, pairs, pcall, rawget

local Tc = {}
M.Teclas = Tc

-- Los de uso diario primero; luego los demás, por su acción.
local ORDEN = {
	"ALFA_OPTIONS", "ALFA_TOGGLE", "ALFA_HIDE", "ALFA_PANTALLA_LIMPIA", "ALFA_AYUDA", "ALFA_MUNDO_MAPA",
	"ALFA_LYA_GUIA", "ALFA_LYA_BOTON", "ALFA_RUTAS_CERCA", "ALFA_NEXT", "ALFA_PREV",
	-- 1.3.9 (36): cerrar tus misiones y la siguiente parada, a la vista.
	"ALFA_CERRAR_MISIONES", "ALFA_NEXT_WAYPOINT",
}

local function esDeAlfa(accion)
	return type(accion) == "string" and (accion:find("^ALFA_") or accion:find("^CLICK Alfa")) and true or false
end

function Tc.Lista()
	local vistos, lista = {}, {}
	local function poner(accion)
		if vistos[accion] then return end
		local nombre = rawget(_G, "BINDING_NAME_" .. accion)
		if type(nombre) ~= "string" or nombre == "" then return end
		vistos[accion] = true
		lista[#lista + 1] = { accion = accion, nombre = nombre }
	end
	for _, a in ipairs(ORDEN) do poner(a) end
	local extra, ya = {}, {}
	local function anotar(a) if not ya[a] then ya[a] = true extra[#extra + 1] = a end end
	if type(GetNumBindings) == "function" and type(GetBinding) == "function" then
		local ok, n = pcall(GetNumBindings)
		for i = 1, (ok and type(n) == "number") and n or 0 do
			local bien, accion, categoria = pcall(GetBinding, i)
			if bien and type(accion) == "string" and (categoria == "Alfa" or esDeAlfa(accion)) then anotar(accion) end
		end
	end
	for k in pairs(_G) do
		if type(k) == "string" and k:sub(1, 13) == "BINDING_NAME_" and esDeAlfa(k:sub(14)) then anotar(k:sub(14)) end
	end
	table.sort(extra)
	for _, a in ipairs(extra) do poner(a) end
	return lista
end

-- 1.4.8 (U12): de qué módulo es cada atajo (por el nombre de su acción).
Tc.GRUPOS = {
	{ id = "paso", titulo = "Botones del paso" },
	{ id = "general", titulo = "Para toda Alfa" },
	{ id = "rutas" }, { id = "lya" }, { id = "mundo" }, { id = "mazmorras" }, { id = "pesca" },
}
-- 1.7.9 (29): los botones del paso, en este orden (son de Comodidades: sin ella, en «Para toda Alfa»).
Tc.PASO = { "CLICK AlfaQuestItemButton:LeftButton", "CLICK AlfaStepButton:LeftButton", "CLICK AlfaTargetButton:LeftButton",
	"CLICK AlfaHearthButton:LeftButton", "CLICK AlfaRareButton:LeftButton", "CLICK AlfaHealButton:LeftButton" }
local enPaso = {}
for i, a in ipairs(Tc.PASO) do enPaso[a] = i end
local PREFIJOS = {
	{ "^ALFA_RUTAS_", "rutas" }, { "^ALFA_NEXT", "rutas" }, { "^ALFA_PREV", "rutas" }, { "^ALFA_CERRAR_MISIONES$", "rutas" },
	{ "^ALFA_LYA_", "lya" }, { "^ALFA_MUNDO_", "mundo" }, { "^ALFA_MAZMORRA", "mazmorras" },
	{ "^ALFA_PESCA", "pesca" }, { "^CLICK AlfaPesca", "pesca" },
}
function Tc.ModuloDe(accion)
	if type(accion) ~= "string" then return "general" end
	if enPaso[accion] then return (N.ModuloPorId and N.ModuloPorId("comodidades")) and "paso" or "general" end
	for _, p in ipairs(PREFIJOS) do
		if accion:find(p[1]) then return (N.ModuloPorId and N.ModuloPorId(p[2])) and p[2] or "general" end
	end
	return "general"
end

local function tituloGrupo(g)
	if g.titulo then return L[g.titulo] end
	local m = N.ModuloPorId and N.ModuloPorId(g.id)
	return m and type(m.nombre) == "string" and m.nombre or g.id
end

function Tc.Grupos()
	local por, out = {}, {}
	for _, g in ipairs(Tc.GRUPOS) do
		por[g.id] = { id = g.id, titulo = tituloGrupo(g), atajos = {} }
		out[#out + 1] = por[g.id]
	end
	for _, t in ipairs(Tc.Lista()) do
		local g = por[Tc.ModuloDe(t.accion)] or por.general
		g.atajos[#g.atajos + 1] = t
	end
	if #por.paso.atajos > 1 then
		table.sort(por.paso.atajos, function(a, b) return (enPaso[a.accion] or 99) < (enPaso[b.accion] or 99) end)
	end
	local llenos = {}
	for _, g in ipairs(out) do if #g.atajos > 0 then llenos[#llenos + 1] = g end end
	return llenos
end

-- Para buscar: minúsculas y sin acentos («Mazmorra» = «mazmorra», «menú» = «menu»).
local ACENTOS = { ["\195\161"] = "a", ["\195\169"] = "e", ["\195\173"] = "i", ["\195\179"] = "o", ["\195\186"] = "u",
	["\195\188"] = "u", ["\195\177"] = "n", ["\195\129"] = "a", ["\195\137"] = "e", ["\195\141"] = "i", ["\195\147"] = "o",
	["\195\154"] = "u", ["\195\145"] = "n" }
local function plano(s)
	if type(s) ~= "string" then return "" end
	return (s:lower():gsub("\195[\128-\191]", function(c) return ACENTOS[c] or c end))
end
Tc.Plano = plano

local v, ui = nil, {}

local function acomodar()
	if not (v and v:IsShown()) then return end
	local ancho = v:AnchoCuerpo()
	ui.pila:ClearAllPoints()
	ui.pila:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -ESP.base)
	local h = ui.pila:Acomodar(ancho)
	v:SetAltoContenido(h + 2 * ESP.base)
end

-- Esconde las filas que no van con la búsqueda o el filtro; los grupos vacíos
-- también. -> cuántas quedan.
function Tc.Filtrar(texto, soloSin)
	if texto ~= nil then ui.busca = texto end
	if soloSin ~= nil then ui.soloSin = soloSin and true or false end
	local q = plano(ui.busca or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local total = 0
	for _, g in ipairs(ui.grupos or {}) do
		local n = 0
		for _, f in ipairs(g.filas) do
			local tecla = Tc.Tecla(f.alfaAccion)
			local ver = true
			if ui.soloSin and tecla then ver = false end
			if ver and q ~= "" then
				local en = plano(f.alfaNombre) .. " " .. plano(tecla or "") .. " " .. plano(g.titulo)
				ver = en:find(q, 1, true) ~= nil
			end
			K.Mostrar(f, ver)
			if ver then n = n + 1 end
		end
		K.Mostrar(g.grupo, n > 0)
		total = total + n
	end
	if ui.vacio then
		K.Mostrar(ui.vacio, total == 0)
		if total == 0 then
			ui.vacio:Set({ lobo = "vacio", titulo = ui.soloSin and q == "" and L["Todos tus atajos tienen tecla"] or L["Ningún atajo con ese nombre"],
				texto = ui.soloSin and q == "" and L["Nada por ponerle: ya está todo a la mano."] or L["Busca por lo que hace o por su tecla, como «mapa» o «Ctrl»."] })
		end
	end
	if ui.segmentos then
		ui.segmentos:SetValor(ui.soloSin and "sin" or "todos")
	end
	if v and v:IsShown() then acomodar() end
	return total
end

-- La barra: el buscador ocupa lo que dejan los segmentos.
local function barra(p)
	local b = CreateFrame("Frame", nil, p)
	ui.buscador = K.Buscador(b, { ayuda = L["Buscar un atajo"], alCambiar = function(t) Tc.Filtrar(t) end, retraso = 0.15 })
	ui.segmentos = K.Segmentos(b, { opciones = { { valor = "todos", texto = L["Todos"] }, { valor = "sin", texto = L["Sin tecla"] } },
		valor = ui.soloSin and "sin" or "todos", alCambiar = function(x) Tc.Filtrar(nil, x == "sin") end })
	function b:Acomodar(ancho)
		local sh, sw = ui.segmentos:Acomodar(ancho)
		sh, sw = K.num(sh, K.ALTO.pildora), K.num(sw, 160)
		local alto = K.ALTO.control
		ui.segmentos:ClearAllPoints()
		if ancho - sw < 260 then
			ui.segmentos:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(K.ALTO.control + ESP.s))
			ui.buscador:SetWidth(ancho)
			alto = K.ALTO.control + ESP.s + sh
		else
			ui.segmentos:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -math.floor((K.ALTO.control - sh) / 2))
			ui.buscador:SetWidth(math.max(160, ancho - sw - ESP.base))
		end
		ui.buscador:ClearAllPoints()
		ui.buscador:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
		self:SetHeight(alto)
		return alto
	end
	return b
end

-- La firma de la lista (si cambió, se arma de nuevo: un módulo que se cargó).
local function firma()
	local t = {}
	for _, x in ipairs(Tc.Lista()) do t[#t + 1] = x.accion end
	return table.concat(t, ",")
end

local function llenar()
	local p = ui.pila
	local f = firma()
	if ui.firma == f then
		for _, g in ipairs(ui.grupos or {}) do g.grupo:Refrescar() end
		Tc.Filtrar()
		return
	end
	ui.firma = f
	p:Vaciar()
	local nota = CreateFrame("Frame", nil, p)
	nota.Texto = K.Texto(nota, "texto", "textoSuave")
	nota.Texto:SetPoint("TOPLEFT", nota, "TOPLEFT", 0, 0)
	K.Escribir(nota.Texto, L["Haz clic en un atajo y pulsa la tecla que quieras; Esc cancela y el clic derecho lo quita. Se guardan fuera de combate."])
	function nota:Acomodar(ancho)
		local h = K.Parrafo(self.Texto, ancho)
		self:SetHeight(h)
		return h
	end
	p:Agregar(nota)
	-- 1.4.8 (U12): buscar y «Sin tecla»; un grupo por módulo.
	ui.barra = ui.barra or barra(p)
	p:Agregar(ui.barra, { espacio = ESP.l })
	ui.barra:Show()
	ui.filas, ui.grupos, ui.atajo = {}, {}, {}
	for _, gr in ipairs(Tc.Grupos()) do
		local g = K.GrupoAjustes(p, { titulo = gr.titulo })
		local x = { id = gr.id, titulo = gr.titulo, grupo = g, filas = {} }
		for _, t in ipairs(gr.atajos) do
			local fila
			fila = g:Fila({ titulo = t.nombre,
				control = function(f) local a = K.Atajo(f, { accion = t.accion, titulo = t.nombre, ancho = 150 }) ui.atajo[t.accion] = a return a end })
			fila.alfaAccion, fila.alfaNombre = t.accion, t.nombre
			x.filas[#x.filas + 1] = fila
			ui.filas[#ui.filas + 1] = fila
		end
		p:Agregar(g, { espacio = ESP.l })
		g:Refrescar()
		ui.grupos[#ui.grupos + 1] = x
	end
	ui.grupo = ui.grupos[1] and ui.grupos[1].grupo or nil
	ui.vacio = K.Vacio(p, { lobo = "vacio", titulo = "" })
	p:Agregar(ui.vacio, { espacio = ESP.l })
	K.Mostrar(ui.vacio, false)
	-- 1.4.7 (U13): lo que se hace con el ratón y no se ve en ningún botón.
	local gr = K.GrupoAjustes(p, { titulo = L["Con el ratón"] })
	ui.gestos = {}
	for _, x in ipairs(Tc.Gestos()) do
		ui.gestos[#ui.gestos + 1] = gr:Fila({ titulo = L[x.titulo], texto = L[x.texto] })
	end
	p:Agregar(gr, { espacio = ESP.l })
	gr:Refrescar()
	ui.grupoRaton = gr
	Tc.Filtrar()
end

-- 1.4.7 (U13): los gestos escondidos; `modulo` = solo si ese módulo está cargado.
Tc.GESTOS = {
	{ titulo = "Mayús + arrastrar", texto = "Mueve cualquier ventana, aviso o marco de Alfa adonde lo quieras. Para acomodar todo de una vez: /alfa acomodar." },
	{ titulo = "Clic derecho en el lobo del minimapa", texto = "El menú de Alfa, con todas sus secciones a la mano." },
	{ titulo = "Clic derecho en la flecha", texto = "Lo que se le pide a la flecha: otro lugar, la misión más cerca, el camino en el mapa…", modulo = "rutas" },
	{ titulo = "Alt + clic derecho en un objeto", texto = "En tus bolsas le pone o le quita el candado: con candado no se vende ni se borra.", modulo = "bolsas" },
	{ titulo = "Alt + clic en un objeto", texto = "Abre la guía para conseguirlo o su ficha en la Enciclopedia.", modulo = "enciclopedia" },
	{ titulo = "Mayús + clic en un punto de recolección", texto = "En el mapa, arma una ruta por todos los de ese recurso en la zona.", modulo = "recoleccion" },
	{ titulo = "Arrastrar tu personaje en tu ficha", texto = "Lo gira para verlo por todos lados.", modulo = "inicio" },
	{ titulo = "Alt + ←", texto = "En una ventana de Alfa, vuelve a la página de antes." },
}

function Tc.Gestos()
	local out = {}
	for _, x in ipairs(Tc.GESTOS) do
		if not x.modulo or not N.ModuloPorId or N.ModuloPorId(x.modulo) then out[#out + 1] = x end
	end
	return out
end
function Tc.FilasRaton() return ui.gestos or {} end

local function armar()
	v = K.Ventana({ nombre = "AlfaTeclas", titulo = L["Tus atajos de Alfa"],
		subtitulo = L["Todas las teclas de Alfa en un lugar"], icono = "ic-ajustes", ancho = 600, alto = 540, desplazar = true })
	v.alAcomodar = acomodar
	ui.pila = K.Pila(v.Cuerpo, { espacio = ESP.m })
	v:SetPie({ K.Boton(v, L["Cerrar"], function() v:Cerrar() end, { tipo = "fantasma" }) })
end

-- op.tecla (1.7.9, 29): la acción cuya tecla se pide al abrir («CLICK AlfaQuestItemButton:LeftButton»): su fila
-- queda a la vista (sin búsqueda ni «Sin tecla») y espera la tecla, como si le hubieras hecho clic.
function Tc.Abrir(op)
	-- Las teclas solo cambian fuera de combate.
	if InCombatLockdown and InCombatLockdown() then
		N.Imprimir(L["Tus atajos se abren al terminar el combate."])
		N.FueraDeCombate("alfa.teclas", function() Tc.Abrir(op) end)
		return
	end
	if not v then armar() end
	v:Abrir()
	llenar()
	local pedir = type(op) == "table" and op.tecla or nil
	if pedir and ui.atajo and ui.atajo[pedir] then
		if ui.buscador and ui.buscador.SetTexto then ui.buscador:SetTexto("") end
		Tc.Filtrar("", false)
	end
	if v.Desplazable then v.Desplazable:IrArriba() end
	acomodar()
	K.Despues(0.05, acomodar)
	local a = pedir and ui.atajo and ui.atajo[pedir]
	if a and a.Capturar then a:Capturar() end
end
function Tc.Atajo(accion) return ui.atajo and ui.atajo[accion] or nil end
function Tc.Visible() return v ~= nil and v:IsShown() end
function Tc.Filas() return ui.filas or {} end
function Tc.Buscador() return ui.buscador end
function Tc.FiltroSinTecla() return ui.segmentos end
function Tc.GruposVistos() return ui.grupos or {} end

N.Comando("teclas", function() Tc.Abrir() end, L["tus atajos de Alfa, para cambiarlos"])

-- 1.3.6: para el botón de Lya («¿Puedo llamarte con una tecla?», Alfa_Lya/Guia.lua).
AlfaBienvenida = type(AlfaBienvenida) == "table" and AlfaBienvenida or {}
function AlfaBienvenida.Teclas(op) return Tc.Abrir(op) end

-- 1.3.9 (36): «Cerrar mis misiones» con una tecla: el mismo plan que el botón
-- de Hoy y de Ruta (AlfaRuta.CerrarTodo; sin él, AlfaRuta.Liberar). En combate
-- espera a que termine la pelea.
BINDING_NAME_ALFA_CERRAR_MISIONES = L["Terminar mis misiones (todas, en el mejor orden)"]
function AlfaBienvenida.CerrarMisiones()
	local function ir()
		local R = rawget(_G, "AlfaRuta")
		if type(R) ~= "table" then return end
		if type(R.CerrarTodo) == "function" then R.CerrarTodo("tecla")
		elseif type(R.Liberar) == "function" then R.Liberar() end
	end
	if InCombatLockdown and InCombatLockdown() and N.FueraDeCombate then N.FueraDeCombate("teclas.cerrarMisiones", ir) return end
	ir()
end
-- El atajo de una acción como texto («Ctrl-M»), o nil si no tiene.
function Tc.Tecla(accion) return K.TeclaJuego and K.TeclaJuego(accion) or nil end

---------------------------------------------------------------------------
-- 1.8.9 (1): una tecla para abrir Alfa, ofrecida una sola vez. En 7 días de juego Alfa se abrió 21 veces y las 21
-- fue desde el minimapa: nadie había puesto una tecla a «Abrir la ventana de Alfa» (ALFA_OPTIONS). Cuando la has
-- abierto ABRIR_VECES veces y no tiene tecla, sale un aviso con una tecla LIBRE (la misma búsqueda que la «tecla del
-- paso», AlfaComodidades.TeclaLibre: Mayús, Alt o Ctrl con una letra que nadie usa): «Usar esa» la pone, «Otra»
-- abre «Tus atajos» esperando la tecla. Una vez por cuenta (se anota al salir el aviso); nunca en la pelea.
--   Tc.OfertaAbrir() -> { tecla, texto } | nil      Tc.OfrecerAbrir() -> bool (salió el aviso)
---------------------------------------------------------------------------
local ACCION_ABRIR = "ALFA_OPTIONS"
Tc.ABRIR_VECES = 5
local function aperturas()
	local u = N.Datos and N.Datos("nucleo") and N.Datos("nucleo").uso
	return type(u) == "table" and tonumber(u.aperturas) or 0
end
function Tc.TeclaDeAbrir() return Tc.Tecla(ACCION_ABRIR) end
function Tc.OfertaAbrir()
	if InCombatLockdown and InCombatLockdown() then return nil end
	if N.Datos("bienvenida").teclaAbrirOfrecida then return nil end
	if aperturas() < Tc.ABRIR_VECES then return nil end
	if Tc.TeclaDeAbrir() then return nil end
	local C = rawget(_G, "AlfaComodidades")
	local k = type(C) == "table" and type(C.TeclaLibre) == "function" and C.TeclaLibre() or nil
	if not k then return nil end
	return { tecla = k, texto = K.Teclas and K.Teclas.Nombre and K.Teclas.Nombre(k) or k }
end
function Tc.OfrecerAbrir()
	local o = Tc.OfertaAbrir()
	if not o then return false end
	if N.Entrando and N.Entrando() then return false end
	N.Datos("bienvenida").teclaAbrirOfrecida = true
	K.Aviso({ id = "bienvenida.teclaAbrir", icono = "ic-ajustes", prioridad = 3, sirve = 600,
		titulo = L["Abre Alfa con una tecla"],
		texto = string.format(L["La abres siempre desde el minimapa. También puedes abrirla con %s, una tecla libre."], o.texto),
		acciones = {
			{ texto = L["Usar esa"], alClic = function()
				N.FueraDeCombate("bienvenida.teclaAbrir", function()
					if K.Teclas and K.Teclas.Poner then K.Teclas.Poner(ACCION_ABRIR, o.tecla) end
				end)
			end },
			{ texto = L["Otra"], alClic = function() Tc.Abrir({ tecla = ACCION_ABRIR }) end },
		} })
	return true
end
if N.Escuchar then
	N.Escuchar("SHOW_OPTIONS", function()
		-- (con la ventana ya abierta: la cuenta de aperturas se suma en el mismo mensaje)
		N.Despues(2, function() Tc.OfrecerAbrir() end)
	end)
end
