-- Alfa - Núcleo: lo nuevo con red (1.4.3, mejoras 8, 23, 25 y 99).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- 99. Cada ajuste dice en qué versión llegó. La lista sale de
--     Llegadas.lua (la arma tools/llegadas.py al cerrar cada versión) y de lo
--     que un módulo anote con N.NuevoEn (ajustes que se arman al correr):
--       N.LlegoEn(ruta) -> "1.4.2" | nil (de antes de la 1.3.1)
--       N.TextoLlegada(ruta) -> «Llegó en la 1.4.2.» | nil
--       N.NuevoEn(version, { ruta, ... })
--     Ajustes lo pone al final de la descripción de cada fila (Options.lua y
--     las filas del Kit, Kit/Bloques.lua).
--
--  8. /alfa seguro: «algo de lo nuevo me estorba en la banda». Apaga de un
--     clic todo lo nuevo de la última versión que estaba prendido (los sí/no
--     que llegaron en ella) y lo recuerda. /alfa seguro otra vez lo devuelve
--     tal como estaba (solo lo que sigue apagado: lo que prendiste a mano
--     después se queda). En combate espera a que termine la pelea.
--       N.Seguro(true | false | nil) -> cuántos cambió, version   (nil: alterna)
--       N.EnModoSeguro() -> bool, { v, antes = { [ruta] = valor }, t }
--       N.LoNuevo(version) -> { ruta, ... }  los sí/no de esa versión
--     Se guarda en AlfaNucleoDB.seguro.
--
-- 25. N.ConDeshacer(o, fn): lo que cambia muchos ajustes de un clic (el modo
--     seguro, «Solo lo básico», un perfil de La Jauría) deja 10 segundos un
--     aviso con «Deshacer» que vuelve cada ajuste que cambió a como estaba.
--     o = { titulo, texto, icono }. -> lo que devolvió fn, y cuántos cambiaron.
--     (Lo que cambias tú con la ventana de Alfa abierta ya tiene su «Deshacer»
--     en el pie de la ventana: motor/Alfa/UI/Options.lua.)
--
-- 23. «Solo lo básico»: para quien se abruma. Alfa sencillo, la flecha, tus
--     misiones y tus bolsas; lo demás se calla (anuncios grandes, la gráfica de
--     daño, las ayudas de combate, los raros, los avisos de la manada, la barra
--     de información...). Nada se borra: se apaga, con «Deshacer».
--       N.BASICO = { [ruta] = valor }   N.SoloLoBasico() -> cuántos cambió
--       N.CambiosBasico() -> { { ruta, antes, despues }, ... } (lo que haría)

local _, N = ...
local A = N.A
local K = setmetatable({}, { __index = function(_, k) local Kit = N.Kit return Kit and Kit[k] end })
local L = N.Kit and N.Kit.L or N.Textos(N.EN)

local type, pairs, ipairs, pcall, tostring, tonumber, format, sort = type, pairs, ipairs, pcall, tostring, tonumber, string.format, table.sort

---------------------------------------------------------------------------
-- 99. En qué versión llegó cada ajuste
---------------------------------------------------------------------------
local extras = {} -- version -> { ruta, ... } (N.NuevoEn)
local porRuta     -- ruta -> version (se arma al primer uso)

local function armar()
	porRuta = {}
	for v, lista in pairs(N.LLEGADAS or {}) do
		for _, r in ipairs(lista) do porRuta[r] = v end
	end
	for v, lista in pairs(extras) do
		for _, r in ipairs(lista) do porRuta[r] = porRuta[r] or v end
	end
end

-- 1.4.8 (U22): buscar «nuevo» en la ventana de Alfa da los ajustes de esta
-- versión: a su `search` (las palabras extra del buscador) se le suma «nuevo»
-- (y su traducción). Se revisa al registrarse cada página y cuando un módulo
-- anota lo suyo con N.NuevoEn.
local marcarNuevos
function N.NuevoEn(version, rutas)
	if type(version) ~= "string" or type(rutas) ~= "table" then return false end
	extras[version] = extras[version] or {}
	for _, r in ipairs(rutas) do
		if type(r) == "string" then extras[version][#extras[version] + 1] = r end
	end
	porRuta = nil
	if marcarNuevos then marcarNuevos() end
	return true
end

function N.LlegoEn(ruta)
	if type(ruta) ~= "string" then return nil end
	if not porRuta then armar() end
	return porRuta[ruta]
end

function N.TextoLlegada(ruta)
	local v = N.LlegoEn(ruta)
	if not v then return nil end
	return format(L["Llegó en la %s."], v)
end

local function partes(v)
	local x, y, z = tostring(v or ""):match("^(%d+)%.(%d+)%.(%d+)")
	return tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0
end
local function antesQue(a, b)
	local a1, a2, a3 = partes(a)
	local b1, b2, b3 = partes(b)
	if a1 ~= b1 then return a1 < b1 end
	if a2 ~= b2 then return a2 < b2 end
	return a3 < b3
end
N.VersionAntes = antesQue

-- La versión de ahora («1.4.3»); en una copia sin número, la más nueva que se conoce.
function N.VersionBase()
	local v = tostring(N.version or ""):match("^(%d+%.%d+%.%d+)")
	if v then return v end
	local mejor
	for x in pairs(N.LLEGADAS or {}) do if not mejor or antesQue(mejor, x) then mejor = x end end
	for x in pairs(extras) do if not mejor or antesQue(mejor, x) then mejor = x end end
	return mejor or "1.4.3"
end

do
	local PALABRA = "nuevo"
	local function marcarPagina(spec)
		if type(spec) ~= "table" or type(spec.controls) ~= "table" then return end
		local actual = N.VersionBase()
		local extra = PALABRA
		local t = L["nuevo"]
		if type(t) == "string" and t ~= PALABRA then extra = extra .. " " .. t end
		for _, c in ipairs(spec.controls) do
			if type(c) == "table" and type(c.key) == "string" and not c.alfaMarcaNuevo and N.LlegoEn(c.key) == actual then
				c.alfaMarcaNuevo = true
				c.search = (type(c.search) == "string" and c.search ~= "" and (c.search .. " ") or "") .. extra
				c.psFind = nil -- (el buscador vuelve a leer sus palabras)
			end
		end
	end
	marcarNuevos = function()
		local B = N.Base
		if not (B and B.Paginas) then return end
		for _, spec in ipairs(B.Paginas()) do marcarPagina(spec) end
	end
	N.MarcarNuevos = marcarNuevos
	if N.Base and N.Base.AlRegistrarPagina then N.Base.AlRegistrarPagina(marcarPagina) end
end

---------------------------------------------------------------------------
-- 1.4.9 (U36): palabras parecidas en el buscador de la ventana de Alfa. Una
-- palabra buscada vale también por las de su lista (solo en ese sentido:
-- «plata» encuentra Comercio, «comercio» no encuentra todo lo de la plata).
-- Se suman a los sinónimos del buscador (N.Ventana.SINONIMOS, Options.lua);
-- todo va en minúsculas y sin acentos, como los dobla el buscador.
--   N.Parecidas({ [palabra] = "otra otra ...", ... }) -> cuántas se sumaron
---------------------------------------------------------------------------
N.PARECIDAS = {
	plata = "comercio subasta precios vender", oro = "comercio subasta precios", dinero = "comercio subasta precios",
	monedas = "comercio subasta", cobre = "comercio subasta", ganar = "comercio subasta vender",
	vender = "comercio subasta bolsas", venta = "comercio subasta", ventas = "comercio subasta",
	comprar = "comercio subasta", compra = "comercio subasta", precio = "comercio subasta", precios = "comercio subasta",
	hierba = "recoleccion", hierbas = "recoleccion", flores = "recoleccion", plantas = "recoleccion",
	mineral = "recoleccion", minerales = "recoleccion", menas = "recoleccion", vetas = "recoleccion",
	desollar = "recoleccion", cuero = "recoleccion oficios",
	pez = "pesca", peces = "pesca", cana = "pesca", anzuelo = "pesca",
	dano = "combate medidor", dps = "combate medidor", medidor = "combate", golpes = "combate", pelea = "combate",
	jefe = "mazmorras", jefes = "mazmorras", banda = "mazmorras", instancia = "mazmorras",
	clan = "manada jauria", hermandad = "manada jauria", lobos = "manada jauria", amigos = "manada jauria",
	loba = "lya", perrita = "lya", salchicha = "lya",
	experiencia = "nivel hoy", xp = "nivel hoy", subir = "nivel",
	vuelo = "ruta flecha viaje", grifo = "ruta flecha viaje", barco = "ruta flecha viaje", zepelin = "ruta flecha viaje",
	viajar = "ruta flecha viaje", piedra = "ruta viaje",
	mochila = "bolsas", inventario = "bolsas", basura = "bolsas vender",
	recetas = "oficios comercio", profesion = "oficios", profesiones = "oficios",
	sanar = "curacion", curar = "curacion",
	ruido = "avisos estilo sonido", molesta = "avisos estilo calma", molestan = "avisos estilo calma",
}
local parecidasPuestas = {}
function N.Parecidas(tabla)
	local O = N.Ventana
	local S = type(O) == "table" and O.SINONIMOS
	if type(S) ~= "table" or type(tabla) ~= "table" then return 0 end
	local n = 0
	for palabra, otras in pairs(tabla) do
		if type(palabra) == "string" and type(otras) == "string" then
			local l = S[palabra] or {}
			local ya = {}
			for _, x in ipairs(l) do ya[x] = true end
			for w in otras:gmatch("%S+") do
				if w ~= palabra and not ya[w] then l[#l + 1] = w ya[w] = true n = n + 1 end
			end
			S[palabra] = l
		end
	end
	return n
end
-- (la ventana es del motor y ya está cargada cuando carga el Núcleo; por si no, al entrar)
if not (N.Parecidas(N.PARECIDAS) > 0) and N.AlConectar then
	N.AlConectar(function() N.Parecidas(N.PARECIDAS) end)
end

-- Los sí/no que llegaron en esa versión (los que existen ahora).
function N.LoNuevo(version)
	version = version or N.VersionBase()
	if not porRuta then armar() end
	local out = {}
	for r, v in pairs(porRuta) do
		if v == version and N.AjusteDeFabrica and type(N.AjusteDeFabrica(r)) == "boolean" then out[#out + 1] = r end
	end
	sort(out)
	return out
end

-- El nombre de un ajuste como lo dice Ajustes (o su ruta, si no tiene fila).
function N.NombreAjuste(ruta)
	local O = N.Ventana
	if O and type(O.EtiquetaDe) == "function" then
		local ok, n = pcall(O.EtiquetaDe, ruta)
		if ok and type(n) == "string" and n ~= "" then return n end
	end
	return ruta
end

---------------------------------------------------------------------------
-- 25. Deshacer lo que cambió de un clic (10 s)
---------------------------------------------------------------------------
local DESHACER_SEG = 10
N.DESHACER_SEG = DESHACER_SEG

-- Los ajustes guardados como { ["ruta.del.ajuste"] = valor } (las hojas).
local function aplanar(t, prefijo, out, prof)
	out = out or {}
	if type(t) ~= "table" or (prof or 0) > 8 then return out end
	for k, v in pairs(t) do
		if type(k) == "string" or type(k) == "number" then
			local r = prefijo and (prefijo .. "." .. tostring(k)) or tostring(k)
			if type(v) == "table" then aplanar(v, r, out, (prof or 0) + 1)
			elseif type(v) == "boolean" or type(v) == "number" or type(v) == "string" then out[r] = v end
		end
	end
	return out
end
N.AplanarAjustes = aplanar

local function guardados()
	local db = N.BaseAjustes and N.BaseAjustes()
	return type(db) == "table" and type(db.settings) == "table" and db.settings or {}
end

local ultimo -- { t, cambios = { { ruta, antes } }, turno }
local turnoDeshacer = 0

-- Vuelve los ajustes del último cambio de un clic. -> cuántos volvieron
function N.Deshacer()
	local u = ultimo
	ultimo = nil
	if not u then return 0 end
	for _, c in ipairs(u.cambios) do pcall(N.PonerAjuste, c[1], c[2]) end
	if N.Emitir then N.Emitir("SETTING_CHANGED", "") end
	if K.Repintar then pcall(K.Repintar) end
	return #u.cambios
end
function N.PuedeDeshacer()
	return ultimo ~= nil and (GetTime() - ultimo.t) <= DESHACER_SEG
end

function N.ConDeshacer(o, fn)
	o = type(o) == "table" and o or {}
	local antes = aplanar(guardados())
	local ok, r1, r2 = pcall(fn)
	if not ok then
		if geterrorhandler then geterrorhandler()(r1) end
		return nil, 0
	end
	local despues = aplanar(guardados())
	local cambios = {}
	for ruta, v in pairs(antes) do if despues[ruta] ~= v then cambios[#cambios + 1] = { ruta, v } end end
	for ruta in pairs(despues) do if antes[ruta] == nil then cambios[#cambios + 1] = { ruta, nil } end end
	if #cambios == 0 then return r1, 0 end
	turnoDeshacer = turnoDeshacer + 1
	local turno = turnoDeshacer
	ultimo = { t = GetTime(), cambios = cambios, turno = turno }
	if K.Aviso and o.aviso ~= false then
		local texto = o.texto or N.Plural(#cambios, L["Cambié %d ajuste."], L["Cambié %d ajustes."])
		K.Aviso({ titulo = o.titulo or L["Listo"], texto = texto .. " " .. format(L["Tienes %d segundos para deshacerlo."], DESHACER_SEG),
			icono = o.icono or "ic-ajustes", duracion = DESHACER_SEG, pedido = true, lya = false, agrupar = false,
			accion = { texto = L["Deshacer"], alClic = function()
				if not (ultimo and ultimo.turno == turno and N.PuedeDeshacer()) then return end
				local n = N.Deshacer()
				N.Imprimir(N.Plural(n, L["Listo: volvió %d ajuste a como estaba."], L["Listo: volvieron %d ajustes a como estaban."]))
			end } })
	end
	-- Pasados los 10 s ya no se deshace (el aviso se fue).
	if N.Una then N.Una("nucleo.deshacer", DESHACER_SEG + 0.5, function() if ultimo and ultimo.turno == turno then ultimo = nil end end) end
	return r1, #cambios, r2
end

---------------------------------------------------------------------------
-- 8. Modo seguro
---------------------------------------------------------------------------
local function datosSeguro() return N.Datos("nucleo") end

function N.EnModoSeguro()
	local s = datosSeguro().seguro
	return type(s) == "table" and type(s.antes) == "table", s
end

local function prender()
	local v = N.VersionBase()
	local antes = {}
	local n = 0
	for _, r in ipairs(N.LoNuevo(v)) do
		if N.Ajuste(r) == true then
			antes[r] = true
			N.PonerAjuste(r, false)
			n = n + 1
		end
	end
	datosSeguro().seguro = { v = v, antes = antes, t = time and time() or 0, n = n }
	return n, v
end

local function devolver()
	local _, s = N.EnModoSeguro()
	datosSeguro().seguro = nil
	if type(s) ~= "table" or type(s.antes) ~= "table" then return 0, nil end
	local n = 0
	for r, valor in pairs(s.antes) do
		-- Solo lo que sigue apagado: lo que prendiste tú después, se queda.
		if N.AjusteDeFabrica and N.AjusteDeFabrica(r) ~= nil and N.Ajuste(r) == false then
			N.PonerAjuste(r, valor)
			n = n + 1
		end
	end
	return n, s.v
end

-- on: true apaga lo nuevo, false lo devuelve, nil alterna. -> n, version
function N.Seguro(on)
	local activo = N.EnModoSeguro()
	if on == nil then on = not activo end
	if on and activo then return 0, (select(2, N.EnModoSeguro())).v end
	if not on and not activo then return 0, nil end
	if on then return prender() end
	return devolver()
end

local function decirSeguro(on, n, v)
	if on then
		if n == 0 then
			N.Imprimir(format(L["Modo seguro: no había nada nuevo de la %s prendido. Todo sigue igual."], v or N.VersionBase()))
			return
		end
		local t = format(n == 1 and L["Apagué %d cosa nueva de la %s."] or L["Apagué %d cosas nuevas de la %s."], n, v)
		N.Imprimir(L["Modo seguro"] .. ": " .. t .. " " .. L["Escribe /alfa seguro otra vez para devolverlas como estaban."])
		if K.Aviso then
			K.Aviso({ titulo = L["Modo seguro"], texto = t .. " " .. L["Lo de siempre sigue igual."], icono = "ic-alerta", pedido = true, lya = false,
				accion = { texto = L["Devolverlas"], alClic = function() N.FueraDeCombate("nucleo.seguro", function() decirSeguro(false, N.Seguro(false)) end) end } })
		end
	else
		N.Imprimir(N.Plural(n or 0, L["Modo seguro apagado: volvió %d cosa nueva a como estaba."], L["Modo seguro apagado: volvieron %d cosas nuevas a como estaban."]))
	end
end
N.DecirSeguro = decirSeguro

local function listar()
	local v = N.VersionBase()
	local lista = N.LoNuevo(v)
	if #lista == 0 then
		N.Imprimir(format(L["La %s no trae ajustes nuevos de sí o no."], v))
		return
	end
	local activo, s = N.EnModoSeguro()
	N.Imprimir(format(L["Lo nuevo de la %s (lo que apaga /alfa seguro):"], v))
	for _, r in ipairs(lista) do
		local apagado = activo and s.antes and s.antes[r]
		local cf = rawget(_G, "DEFAULT_CHAT_FRAME")
		if cf and cf.AddMessage then
			cf:AddMessage(format("  %s %s", N.Ajuste(r) and "|cff8be04e+|r" or "|cff8a998b-|r", N.NombreAjuste(r) .. (apagado and (" (" .. L["apagado por el modo seguro"] .. ")") or "")))
		end
	end
end

if N.Comando then
	N.Comando("seguro", function(resto)
		resto = type(resto) == "string" and resto:lower():match("^%s*(%S*)") or ""
		if resto == "lista" or resto == "list" then return listar() end
		local on
		if resto == "devolver" or resto == "off" or resto == "no" then on = false
		elseif resto == "on" or resto == "si" or resto == "sí" then on = true end
		N.FueraDeCombate("nucleo.seguro", function()
			local activo = N.EnModoSeguro()
			local quiere = on
			if quiere == nil then quiere = not activo end
			local n, v = N.Seguro(quiere)
			decirSeguro(quiere, n, v)
		end)
		if InCombatLockdown and InCombatLockdown() then N.Imprimir(L["En cuanto termine la pelea lo hago."]) end
	end, L["apaga de un clic lo nuevo de la última versión (otra vez: lo devuelve)"])
end

---------------------------------------------------------------------------
-- 23. Solo lo básico
---------------------------------------------------------------------------
-- La flecha, tus misiones y tus bolsas se quedan; esto se calla. Un ajuste
-- que no existe en esta copia (un módulo apagado) se salta.
N.BASICO = {
	["bienvenida.modo"] = "sencillo",
	["bienvenida.anuncios"] = false,
	["anuncios.zona"] = false, ["anuncios.subzona"] = false, ["anuncios.ciudad"] = false, ["anuncios.descubrir"] = false,
	["anuncios.manada"] = false,
	["lya.avisos"] = false, ["lya.festejos"] = false, ["lya.retos"] = false, ["lya.horaReal"] = false,
	["combate.medidorModo"] = "apagado", ["combate.avisos"] = false, ["combate.rotacion"] = false,
	["combate.resumen"] = false, ["combate.cuenta"] = false,
	["rares.enabled"] = false,
	["manada.saludo"] = false, ["manada.lobosCerca"] = false, ["manada.tablonAviso"] = false, ["manada.planoAviso"] = false,
	["comodidades.info"] = false,
	-- (1.4.4) Dos pantallas no se toca: apagar solo su ajuste dejaba el mundo y
	-- la interfaz movidos y la ventana estirada. Se apaga con /alfa pantallas volver.
}

function N.CambiosBasico()
	local out = {}
	for r, v in pairs(N.BASICO) do
		local def = N.AjusteDeFabrica and N.AjusteDeFabrica(r)
		if def ~= nil and type(def) == type(v) and N.Ajuste(r) ~= v then out[#out + 1] = { r, N.Ajuste(r), v } end
	end
	sort(out, function(a, b) return a[1] < b[1] end)
	return out
end

function N.SoloLoBasico()
	-- (1.4.4) En combate espera a que termine (cambia muchos ajustes de golpe).
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("nucleo.basico", N.SoloLoBasico)
		N.Imprimir(L["En cuanto termine la pelea lo hago."])
		return 0
	end
	local _, n = N.ConDeshacer({ titulo = L["Solo lo básico"], icono = "ic-huella",
		texto = L["Listo: la flecha, tus misiones y tus bolsas. Lo demás se calla; lo prendes cuando quieras en Ajustes."] }, function()
		for _, c in ipairs(N.CambiosBasico()) do N.PonerAjuste(c[1], c[3]) end
	end)
	return n or 0
end

if N.Comando then
	N.Comando("basico", function()
		N.FueraDeCombate("nucleo.basico", function()
			local n = N.SoloLoBasico()
			if n == 0 then N.Imprimir(L["Ya tienes solo lo básico: no había nada que callar."]) end
		end)
	end, L["deja solo lo básico: la flecha, tus misiones y tus bolsas (con Deshacer)"])
end

---------------------------------------------------------------------------
-- 1. Lo que el Núcleo pide confirmar en el juego (Confirmar.lua)
---------------------------------------------------------------------------
if N.Confirmar then
	N.Confirmar("nucleo", {
		{ id = "seguro", area = L["Ajustes"], titulo = L["/alfa seguro"],
			texto = L["1. Escribe /alfa seguro.\n2. Escríbelo otra vez.\nFunciona si: la primera vez dice cuántas cosas nuevas apagó y la segunda las devuelve, sin errores ni recargar."] },
		{ id = "basico", area = L["Ajustes"], titulo = L["«Solo lo básico»"],
			texto = L["1. En Ajustes > Estilo y sonido toca «Solo lo básico».\n2. Toca «Deshacer» en el aviso antes de 10 segundos.\nFunciona si: se callan los anuncios y avisos de más, y «Deshacer» los regresa."],
			abrir = function() N.Abrir("bienvenida") end },
		{ id = "voz", area = L["Ajustes"], titulo = L["Leer en voz alta"],
			texto = L["1. En Ajustes > Estilo y sonido prende «Leer en voz alta lo importante».\n2. Espera un aviso importante (bolsas llenas, equipo roto).\nFunciona si: el juego lo lee con su voz, una sola vez."],
			abrir = function() N.Abrir("bienvenida") end },
		{ id = "apagarModulo", area = L["Ajustes"], titulo = L["Apagar un módulo desde /alfa rendimiento"],
			texto = L["1. Escribe /alfa rendimiento.\n2. En «Cómo va Alfa», apaga uno que no uses y acepta recargar.\nFunciona si: al volver, ese módulo ya no está y lo demás sigue bien. Lo prendes otra vez desde la lista de addons del juego."] },
	})
end
