-- Alfa - los atajos de teclado del addon Alfa (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0 (oleada 3, A): escrito de cero. Bindings.xml llama a Alfa.Bindings.<X>
-- por los nombres de siempre (ALFA_TOGGLE, ALFA_NEXT...): el juego guarda cada
-- tecla por ese nombre, así que nadie pierde la suya. Aquí están lo que hace
-- cada una (con el motor de guías propio, AlfaGuia, y N.Viaje) y su nombre en
-- Opciones > Atajos (BINDING_NAME_*).
--   Toggle        mostrar u ocultar el rastreador (trae de vuelta un Alfa oculto)
--   Hide          ocultar o mostrar todo Alfa
--   Next / Prev   mirar el paso siguiente / anterior (no omite nada)
--   Focus         recorrer el rastreador con el teclado (Tab, Espacio)
--   Menu          la biblioteca de guías
--   Options       la ventana de Alfa
--   Report        contar un problema
--   NextWaypoint / PrevWaypoint   la flecha al lugar siguiente / anterior del
--                 paso: otro punto del área, y si no, la meta siguiente
--   ReopenTab     la última pestaña de guía que cerraste, en su lugar
-- Ninguna hace nada protegido: sirven también en combate (lo que no se puede,
-- lo dice quien lo atiende).

local B = AlfaBase
local T = B.T
local type, rawget, pcall, ipairs = type, rawget, pcall, ipairs

local function guia()
	local G = rawget(_G, "AlfaGuia")
	return type(G) == "table" and G or nil
end

local function llamar(t, nombre, ...)
	local f = t and t[nombre]
	if type(f) ~= "function" then return nil end
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
	if B.Error then B.Error(a) end
	return nil
end

-- Una tecla que abre algo trae antes de vuelta un Alfa oculto. -> true si lo trajo
local function destapar()
	if not B.Oculto() then return false end
	B.Ocultar(false)
	return true
end

-- La meta del paso que se mira, a d de la que apunta la flecha ahora.
local function otraMeta(d)
	local G = guia()
	local i = llamar(G, "Indice")
	local v = i and llamar(G, "Vista", i)
	local metas = type(v) == "table" and v.metas or nil
	if type(metas) ~= "table" or #metas == 0 then return false end
	local n = #metas
	local desde = tonumber(v.actual) or (d > 0 and 0 or n + 1)
	for paso = 1, n do
		local j = (desde - 1 + d * paso) % n + 1
		local m = metas[j]
		if type(m) == "table" and m.tipo ~= "nota" and (m.estado == "abierta" or m.estado == "vivo" or m.estado == nil) then
			local ok = llamar(G, "ApuntarMeta", i, j)
			if ok then return true end
		end
	end
	return false
end

local function otroLugar(d)
	local V = B.Viaje
	if type(V) == "table" then
		if llamar(V, "OtroPunto", d) then return true end
		local o = V.OtroLugar
		if d > 0 and type(o) == "table" and llamar(o, "disponible") and llamar(o, "ir") then return true end
	end
	return otraMeta(d)
end

local Te = {
	Toggle = function() B.Emitir("TOGGLE_FRAME") end,
	Hide = function() B.AlternarOculto() end,
	Next = function() llamar(guia(), "Siguiente") end,
	Prev = function() llamar(guia(), "Anterior") end,
	Focus = function()
		destapar()
		local Gi = B.Guia
		if Gi and not Gi.Visible() then Gi.Mostrar() end
		local f = rawget(_G, "AlfaRastreador")
		local Nu = rawget(_G, "AlfaNucleo")
		local K = type(Nu) == "table" and rawget(Nu, "Kit") or nil
		if f and type(K) == "table" and type(K.Enfocar) == "function" then B.Intentar("teclas.enfocar", K.Enfocar, f) end
	end,
	Menu = function() B.Emitir(destapar() and "SHOW_PICKER" or "TOGGLE_PICKER") end,
	Options = function()
		local V = B.Ventana -- 1.7.9 (39): por dónde abres Alfa (N.Uso)
		if V and V.Puerta then V.Puerta("tecla") end
		B.Emitir(destapar() and "SHOW_OPTIONS" or "TOGGLE_OPTIONS")
	end,
	Report = function() destapar() B.Emitir("SHOW_REPORT") end,
	NextWaypoint = function() otroLugar(1) end,
	PrevWaypoint = function() otroLugar(-1) end,
	ReopenTab = function()
		local G = guia()
		local i, motivo = llamar(G, "ReabrirCerrada")
		if i then return end
		local Nu = rawget(_G, "AlfaNucleo")
		local K = type(Nu) == "table" and rawget(Nu, "Kit") or nil
		local texto = motivo == "combate" and T("Al terminar el combate puedes reabrirla.")
			or (motivo == "pestanas" and T("Ya tienes todas las pestañas abiertas: cierra una antes."))
			or T("No hay ninguna pestaña cerrada para reabrir.")
		if type(K) == "table" and type(K.Aviso) == "function" then K.Aviso({ titulo = T("Reabrir la pestaña cerrada"), texto = texto, icono = "ic-guia" })
		elseif B.Escribir then B.Escribir(texto) end
	end,
}
B.Teclas = Te

-- Bindings.xml busca el global Alfa (el del motor, mientras exista; si no, uno propio).
local GLOBAL = "Alfa"
local raiz = rawget(_G, GLOBAL)
if type(raiz) ~= "table" then
	raiz = {}
	_G[GLOBAL] = raiz
end
raiz.Bindings = Te

-- Los nombres de Opciones > Atajos. Se ponen al cargar y otra vez al entrar
-- (ya con las traducciones del núcleo cargadas).
local NOMBRES = {
	{ "ALFA_TOGGLE", "Mostrar u ocultar la ventana de guía" },
	{ "ALFA_HIDE", "Ocultar o mostrar Alfa" },
	{ "ALFA_NEXT", "Paso siguiente" },
	{ "ALFA_PREV", "Paso anterior" },
	{ "ALFA_FOCUS", "Recorrer la guía con el teclado" },
	{ "ALFA_MENU", "Abrir la biblioteca de guías" },
	{ "ALFA_OPTIONS", "Abrir la ventana de Alfa" },
	{ "ALFA_REPORT", "Reportar un problema" },
	{ "ALFA_NEXT_WAYPOINT", "Siguiente lugar del paso" },
	{ "ALFA_PREV_WAYPOINT", "Lugar anterior del paso" },
	{ "ALFA_REOPEN_TAB", "Reabrir la pestaña cerrada" },
	{ "CLICK AlfaQuestItemButton:LeftButton", "Usar el objeto de misión" },
	{ "CLICK AlfaTargetButton:LeftButton", "Seleccionar al enemigo de la misión" },
	{ "CLICK AlfaRareButton:LeftButton", "Seleccionar al raro" },
	{ "CLICK AlfaHearthButton:LeftButton", "Usar la piedra de hogar" },
	{ "CLICK AlfaHealButton:LeftButton", "Curarte con lo mejor que llevas" },
	{ "CLICK AlfaStepButton:LeftButton", "Usar el botón del paso" },
	{ "CLICK AlfaTravelButton:LeftButton", "Usar el botón de viaje" },
	{ "CLICK AlfaBagButton:LeftButton", "Borrar la basura más barata" },
}
B.NOMBRES_TECLAS = NOMBRES

local function nombrar()
	_G.BINDING_TAG_ALFA = "Alfa"
	_G.BINDING_CATEGORY_ALFA = "Alfa"
	for _, x in ipairs(NOMBRES) do _G["BINDING_NAME_" .. x[1]] = T(x[2]) end
end
nombrar()
if B.AlConectar then B.AlConectar(nombrar) end
