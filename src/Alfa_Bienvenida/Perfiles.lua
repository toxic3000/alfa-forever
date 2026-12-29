-- Alfa - Bienvenida: tus perfiles y la copia de tus ajustes (1.2.7).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Los ajustes de Alfa son de la cuenta (AlfaDB.settings): todos tus
-- personajes los comparten. Un perfil guarda cómo los tienes ahora con un
-- nombre («Mi sacerdote curador», «Mi guerrero») para volver a ellos con un
-- clic. La copia es el mismo perfil como texto: lo copias, lo guardas o se lo
-- pasas a la manada, y lo pegas para traerlo de vuelta.
--
-- El texto: una primera línea «Alfa:perfil:1» y una línea por ajuste,
-- «ruta=tipo:valor» (b = sí/no, n = número, s = texto con \n y \\ escapados).
-- Al leerlo no se ejecuta nada: solo se aceptan esas líneas.
--
-- 1.3.1: cada perfil (guardado o en texto) lleva de dónde viene: «_alfa.esquema»
-- (la última migración de los ajustes, N.Esquema) y «_alfa.version». No son
-- ajustes: al ponerlo, sus ajustes se mudan con las migraciones que les faltan
-- (N.MigrarDesde). Uno de antes, sin número, conserva tu modo (sencillo o
-- completo) si no trae el suyo.
-- 1.3.1: al leer el texto, una línea que no sirve (una ruta con un pedazo
-- vacío, un número que no es finito o un valor de otro tipo que el del ajuste,
-- A.GetDefault) se salta y se cuenta como ignorada; lo demás entra.
-- 1.4.8 (R64): el texto de «Exportar» cierra con «_alfa.fin=s:n=… s=…» (cuántas
-- líneas y una suma de ellas) y avisa arriba que la trae («_alfa.conFin»). Si al
-- pegarlo falta el final, sobra o cambió una línea, Pf.Leer da «cortado» y no se
-- toca nada. Un texto de antes (sin «_alfa.conFin») se lee como siempre, y una
-- versión vieja de Alfa lee el nuevo sin tropezar (las dos líneas son «_alfa.»,
-- que nunca son ajustes).
--
--   Pf.Guardar(nombre) -> ok      Pf.Aplicar(nombre) -> ok      Pf.Borrar(nombre)
--   Pf.Lista() -> { nombre, ... } Pf.Exportar() -> texto        Pf.Importar(texto) -> ok, n, ignoradas | false, por qué
--   Pf.Leer(texto) -> ok, n, plano, ignoradas | false, "vacio" | "formato" | "cortado"
--   /alfa rendimiento: cuánta memoria usa cada parte de Alfa ahora.

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local Pf = {}
M.Perfiles = Pf

local type, pairs, ipairs, tostring, tonumber, format = type, pairs, ipairs, tostring, tonumber, string.format
local sort, concat = table.sort, table.concat

local CABECERA = "Alfa:perfil:1"
local MAX_LINEAS = 6000

local function guardados()
	local d = N.Datos(M.ID)
	d.perfiles = type(d.perfiles) == "table" and d.perfiles or {}
	return d.perfiles
end

-- Los ajustes como { ["ruta.del.ajuste"] = valor } (solo sí/no, números y textos).
local function aplanar(t, prefijo, out, profundidad)
	out = out or {}
	if (profundidad or 0) > 8 then return out end
	for k, v in pairs(t) do
		local ks = tostring(k)
		if ks:match("^[%w_]+$") then
			local ruta = prefijo and (prefijo .. "." .. ks) or ks
			local tv = type(v)
			if tv == "table" then aplanar(v, ruta, out, (profundidad or 0) + 1)
			elseif tv == "boolean" or tv == "number" or tv == "string" then out[ruta] = v end
		end
	end
	return out
end

-- Y de vuelta: las claves que son números vuelven a ser números (posiciones).
local function armar(plano)
	local t = {}
	for ruta, v in pairs(plano) do
		local nodo, partes = t, {}
		for p in ruta:gmatch("[^%.]+") do partes[#partes + 1] = tonumber(p) or p end
		for i = 1, #partes - 1 do
			local k = partes[i]
			if type(nodo[k]) ~= "table" then nodo[k] = {} end
			nodo = nodo[k]
		end
		nodo[partes[#partes]] = v
	end
	return t
end

local function ajustes()
	local db = N.BaseAjustes and N.BaseAjustes()
	return type(db) == "table" and type(db.settings) == "table" and db.settings or {}
end

-- 1.3.1: lo que dice de dónde viene un perfil (no son ajustes).
local META = "_alfa."
local ESQUEMA, VERSION = META .. "esquema", META .. "version"
local function esMeta(ruta) return type(ruta) == "string" and ruta:sub(1, #META) == META end

-- Tus ajustes de ahora como perfil, con su número de migración y su versión.
local function foto()
	local plano = aplanar(ajustes())
	for ruta in pairs(plano) do if esMeta(ruta) then plano[ruta] = nil end end
	plano[ESQUEMA] = N.Esquema and N.Esquema() or nil
	plano[VERSION] = tostring(N.version or "dev")
	return plano
end
Pf.Foto = foto

function Pf.Lista()
	local out = {}
	for nombre in pairs(guardados()) do out[#out + 1] = nombre end
	sort(out)
	return out
end

function Pf.Guardar(nombre)
	if type(nombre) ~= "string" or nombre == "" then return false end
	guardados()[nombre] = foto()
	return true
end

local function poner(plano)
	local db = N.BaseAjustes and N.BaseAjustes()
	if type(db) ~= "table" then return false end
	-- 1.3.1: de dónde viene (sin pasarlo a los ajustes).
	local esquema = tonumber(plano[ESQUEMA])
	local limpio = {}
	for ruta, v in pairs(plano) do if not esMeta(ruta) then limpio[ruta] = v end end
	-- Un perfil de antes de la 1.3.1 (sin número) que no trae tu modo: el de ahora.
	if not esquema and limpio["bienvenida.modo"] == nil then
		local b = type(db.settings) == "table" and db.settings.bienvenida
		local modo = type(b) == "table" and b.modo or nil
		if modo ~= nil then limpio["bienvenida.modo"] = modo end
	end
	db.settings = armar(limpio)
	if esquema and type(N.MigrarDesde) == "function" then pcall(N.MigrarDesde, esquema) end
	-- Todos los módulos escuchan el cambio general ("" = todo).
	N.Emitir("SETTING_CHANGED", "")
	if K.Repintar then pcall(K.Repintar) end
	return true
end

-- 1.4.3 (UX-A18): antes de usar un perfil, lo de ahora queda guardado como
-- «Antes de usar un perfil» (igual que al importar): un clic y vuelves.
Pf.ANTES = "Antes de usar un perfil"
function Pf.Aplicar(nombre)
	local p = guardados()[nombre]
	if type(p) ~= "table" then return false end
	local antes = L[Pf.ANTES]
	if nombre ~= antes then guardados()[antes] = foto() end
	return poner(p)
end

function Pf.Borrar(nombre) guardados()[nombre] = nil end

local function escapar(s) return (s:gsub("\\", "\\\\"):gsub("\n", "\\n")) end

-- 1.4.8 (R64): la línea final. Una suma de cada letra de las líneas (sin la
-- cabecera ni la final, sin espacios a los lados, unidas con \n): menor que
-- 2^31 para que «%x» no se desborde en ningún cliente.
local CON_FIN, FIN = META .. "conFin", META .. "fin"
local MOD = 2147483647
local byte = string.byte
local function sumar(h, s)
	for i = 1, #s do h = (h * 31 + byte(s, i)) % MOD end
	return (h * 31 + 10) % MOD
end
local function lineaFin(n, h) return format("%s=s:n=%d s=%08x", FIN, n, h) end
Pf.LineaFin = lineaFin

local function desescapar(s) return (s:gsub("\\(.)", function(c) return c == "n" and "\n" or c end)) end

function Pf.Exportar()
	local plano = foto()
	local rutas = {}
	for r in pairs(plano) do rutas[#rutas + 1] = r end
	sort(rutas)
	local lineas = { CABECERA, CON_FIN .. "=b:1" }
	for _, r in ipairs(rutas) do
		local v = plano[r]
		local tv = type(v)
		if tv == "boolean" then lineas[#lineas + 1] = r .. "=b:" .. (v and "1" or "0")
		elseif tv == "number" then lineas[#lineas + 1] = r .. "=n:" .. tostring(v)
		else lineas[#lineas + 1] = r .. "=s:" .. escapar(v) end
	end
	-- La suma, con cada línea como la lee Pf.Leer (sin espacios a los lados).
	local h = 0
	for i = 2, #lineas do h = sumar(h, lineas[i]:match("^%s*(.-)%s*$")) end
	lineas[#lineas + 1] = lineaFin(#lineas - 1, h)
	return concat(lineas, "\n")
end

-- 1.3.1: lo que se revisa de cada línea.
local function rutaBuena(ruta) return not (ruta:find("^%.") or ruta:find("%.$") or ruta:find("..", 1, true)) end
local function finito(x) return x == x and x ~= math.huge and x ~= -math.huge end
local function tipoBueno(ruta, v)
	if esMeta(ruta) or not N.AjusteDeFabrica then return true end
	local def = N.AjusteDeFabrica(ruta)
	return def == nil or type(def) == type(v)
end

-- -> ok, cuántos ajustes, plano, cuántas líneas se ignoraron | false, "vacio" | "formato" | "cortado"
function Pf.Leer(texto)
	if type(texto) ~= "string" or texto == "" then return false, "vacio" end
	texto = texto:gsub("\r", "")
	local plano, n, ignoradas, lineas, primera = {}, 0, 0, 0, true
	local h, fin, trasFin = 0, nil, false
	for linea in (texto .. "\n"):gmatch("([^\n]*)\n") do
		linea = linea:match("^%s*(.-)%s*$")
		if primera and linea ~= "" then
			if linea ~= CABECERA then return false, "formato" end
			primera = false
		elseif linea ~= "" and fin then
			trasFin = true -- algo después de la línea final: se pegó de más o cambió
		elseif linea ~= "" and linea:sub(1, #FIN + 1) == FIN .. "=" then
			fin = linea
		elseif linea ~= "" then
			lineas = lineas + 1
			if lineas > MAX_LINEAS then return false, "formato" end
			h = sumar(h, linea)
			-- Una línea rota en un texto que trae su línea final: se cortó al pasarlo.
			local malo = plano[CON_FIN] == true and "cortado" or "formato"
			local ruta, tipo, valor = linea:match("^([%w_%.]+)=([bns]):(.*)$")
			if not ruta then return false, malo end
			local v
			if tipo == "b" then v = valor == "1"
			elseif tipo == "n" then
				v = tonumber(valor)
				if v == nil then return false, malo end
			else v = desescapar(valor) end
			if not rutaBuena(ruta) or (tipo == "n" and not finito(v)) or not tipoBueno(ruta, v) then
				ignoradas = ignoradas + 1
			else
				if plano[ruta] == nil and not esMeta(ruta) then n = n + 1 end
				plano[ruta] = v
			end
		end
	end
	if primera then return false, "vacio" end
	-- 1.4.8 (R64): un texto que dice traer su línea final tiene que traerla, al
	-- final y con la misma cuenta y la misma suma.
	if plano[CON_FIN] == true or fin then
		if not fin or trasFin or fin ~= lineaFin(lineas, h) then return false, "cortado" end
	end
	plano[CON_FIN] = nil
	return true, n, plano, ignoradas
end

---------------------------------------------------------------------------
-- 1.4.3 (29): los perfiles de La Jauría, con un código corto que se comparte
-- por Discord («JAURIA-BANDA»). Son datos de Alfa (ruta = valor), nunca algo
-- que se ejecute: cada código cambia solo esos ajustes (lo demás se queda) y
-- deja 10 s «Deshacer» (N.ConDeshacer). Un ajuste que no existe en tu copia
-- (un módulo apagado) o de otro tipo se salta.
--   Pf.CODIGOS[codigo] = { nombre, texto, ajustes = { [ruta] = valor } }
--   Pf.Codigo(texto) -> codigo | nil      Pf.UsarCodigo(codigo) -> ok, cuántos cambió
---------------------------------------------------------------------------
Pf.CODIGOS = {
	BASICO = { nombre = "Solo lo básico", texto = "La flecha, tus misiones y tus bolsas; lo demás se calla.",
		ajustes = function() return N.BASICO or {} end },
	BANDA = { nombre = "Para la banda", texto = "Sin anuncios ni charla de más; la gráfica de daño, los jefes y «¡Sal de ahí!» a la vista.",
		ajustes = { ["bienvenida.anuncios"] = false, ["anuncios.zona"] = false, ["anuncios.subzona"] = false, ["anuncios.descubrir"] = false,
			["lya.avisos"] = false, ["lya.festejos"] = false, ["manada.saludo"] = false, ["manada.lobosCerca"] = false,
			["combate.medidorModo"] = "auto", ["combate.jefes"] = true, ["combate.salDeAhi"] = true } },
	CAZA = { nombre = "De caza", texto = "Para subir de nivel: Alfa acepta y entrega tus misiones, vende lo gris, repara y te dice lo que hay de paso.",
		ajustes = { ["behavior.autoAccept"] = true, ["behavior.autoTurnin"] = true, ["behavior.whileHere"] = true,
			["qol.sellJunk"] = true, ["qol.autoRepair"] = true, ["nav.arrow"] = true } },
	SILENCIO = { nombre = "En silencio", texto = "Sin sonidos de Alfa ni anuncios grandes; los avisos siguen, callados.",
		ajustes = { ["bienvenida.anuncios"] = false, ["anuncios.sonido"] = false, ["lya.sonido"] = false, ["inicio.sonido"] = false,
			["bienvenida.aullido"] = false } },
}
Pf.PREFIJO = "JAURIA-"

---------------------------------------------------------------------------
-- 1.4.9 (U6): «¿Cuánto ruido?» Tranquilo, Normal o Todo, de un clic. Cambia
-- solo los ajustes de avisos, anuncios, sonidos y charla de la lista. Siempre
-- con «Deshacer» (N.ConDeshacer). 1.5.9: Tranquilo es como viene Alfa
-- (Alfa_Nucleo/Momentos.lua, nucleo.tope); Normal habla como la 1.5.8. Lo que tú
-- callaste de más (los anuncios, los sonidos, Lya «Cuando la llame») no se prende
-- al elegir Tranquilo o Normal; solo Todo prende todo.
--   Pf.RUIDO[nivel] = { [ruta] = valor | FABRICA }   Pf.Ruido(nivel) -> ok, cuántos
--   Pf.RuidoActual() -> "tranquilo" | "normal" | "todo" | nil (a tu manera)
--   /alfa ruido tranquilo | normal | todo
---------------------------------------------------------------------------
local FABRICA = {} -- marca: el valor de fábrica de esa ruta
Pf.FABRICA = FABRICA
Pf.RUIDO_ORDEN = { "tranquilo", "normal", "todo" }
Pf.RUIDO = {
	tranquilo = { ["nucleo.tope"] = FABRICA, ["anuncios.subzona"] = FABRICA, ["anuncios.zonaSoloNueva"] = FABRICA,
		["manada.rezagados"] = FABRICA, ["bienvenida.alEntrar"] = FABRICA, ["lya.frecuencia"] = FABRICA, ["nucleo.callarRepetidos"] = FABRICA },
	normal = { ["nucleo.tope"] = 0, ["anuncios.subzona"] = true, ["anuncios.zonaSoloNueva"] = false,
		["bienvenida.alEntrar"] = FABRICA, ["lya.frecuencia"] = FABRICA, ["nucleo.callarRepetidos"] = FABRICA },
	todo = { ["nucleo.tope"] = 0, ["anuncios.subzona"] = true, ["anuncios.zonaSoloNueva"] = false, ["manada.rezagados"] = true,
		["bienvenida.anuncios"] = true, ["anuncios.sonido"] = true, ["bienvenida.alEntrar"] = "avisos",
		["nucleo.sonidos"] = "todos", ["lya.frecuencia"] = "muchos", ["lya.festejos"] = true,
		["manada.saludo"] = true, ["manada.lobosCerca"] = true, ["nucleo.callarRepetidos"] = true },
}
-- Lo que ya es más callado que lo que pide el nivel también vale (y no se toca).
Pf.RUIDO_VALE = { ["lya.frecuencia"] = { tranquilo = "llamada", normal = "llamada" } }
Pf.RUIDO_NOMBRE = { tranquilo = "Tranquilo", normal = "Normal", todo = "Todo" }

function Pf.OpcionesRuido()
	local out = {}
	for _, k in ipairs(Pf.RUIDO_ORDEN) do out[#out + 1] = { valor = k, texto = L[Pf.RUIDO_NOMBRE[k]] } end
	return out
end

-- El valor que pide un nivel para una ruta (nil si la ruta no existe en tu copia: un módulo apagado).
local function valorRuido(ruta, v)
	local def = N.AjusteDeFabrica and N.AjusteDeFabrica(ruta)
	if def == nil then return nil end
	if v == FABRICA then return def end
	if type(v) ~= type(def) then return nil end
	return v
end

local function vale(ruta, nivel, v)
	local t = Pf.RUIDO_VALE[ruta]
	return t ~= nil and t[nivel] ~= nil and t[nivel] == v
end

function Pf.RuidoActual()
	for _, k in ipairs(Pf.RUIDO_ORDEN) do
		local igual, alguno = true, false
		for ruta, v in pairs(Pf.RUIDO[k]) do
			local quiere = valorRuido(ruta, v)
			if quiere ~= nil then
				alguno = true
				local tiene = N.Ajuste(ruta)
				if tiene ~= quiere and not vale(ruta, k, tiene) then igual = false break end
			end
		end
		if igual and alguno then return k end
	end
	return nil
end

function Pf.Ruido(nivel)
	local t = Pf.RUIDO[nivel or ""]
	if not t then return false, 0 end
	local _, n = N.ConDeshacer({ titulo = format(L["Ruido: %s"], L[Pf.RUIDO_NOMBRE[nivel]]), icono = "ic-ajustes" }, function()
		for ruta, v in pairs(t) do
			local quiere = valorRuido(ruta, v)
			local tiene = N.Ajuste(ruta)
			if quiere ~= nil and tiene ~= quiere and not vale(ruta, nivel, tiene) then N.PonerAjuste(ruta, quiere) end
		end
	end)
	if N.RuidoElegido then N.RuidoElegido() end -- ya lo eligió: «Déjalo como estaba» sobra
	return true, n or 0
end

if N.Comando then
	N.Comando("ruido", function(resto)
		local k = type(resto) == "string" and resto:lower():match("^%s*(%S+)") or ""
		if k == "tranquila" then k = "tranquilo" end
		if Pf.RUIDO[k] then
			N.FueraDeCombate("bienvenida.ruido", function()
				local _, n = Pf.Ruido(k)
				if n == 0 then N.Imprimir(format(L["Ya tenías «%s»: nada que cambiar."], L[Pf.RUIDO_NOMBRE[k]])) end
			end)
			return
		end
		N.Imprimir(L["Escribe /alfa ruido tranquilo, normal o todo."])
	end, L["cuánto ruido hace Alfa: tranquilo, normal o todo (con «Deshacer»)"])
end

-- «jauria-banda», «JAURÍA BANDA», «banda» -> «BANDA» (si existe).
function Pf.Codigo(texto)
	if type(texto) ~= "string" then return nil end
	local t = texto:match("^%s*(.-)%s*$") or ""
	if #t > 40 or t:find("[".."\r\n]") then return nil end
	-- (la Í y la Á, con o sin mayúscula: string.upper no las cambia)
	t = t:upper():gsub("\195\141", "I"):gsub("\195\173", "I"):gsub("\195\129", "A"):gsub("\195\161", "A")
	t = t:gsub("^JAURIA[%s%-_:]*", ""):gsub("[%s%-_]", "")
	if Pf.CODIGOS[t] then return t end
	return nil
end

function Pf.UsarCodigo(codigo)
	local c = Pf.CODIGOS[codigo or ""]
	if not c then return false, 0 end
	local ajustes = type(c.ajustes) == "function" and c.ajustes() or c.ajustes
	local _, n = N.ConDeshacer({ titulo = format(L["Perfil de La Jauría: %s"], L[c.nombre]), icono = "ic-manada", texto = L[c.texto] }, function()
		for ruta, v in pairs(ajustes) do
			local def = N.AjusteDeFabrica and N.AjusteDeFabrica(ruta)
			if def ~= nil and type(def) == type(v) then N.PonerAjuste(ruta, v) end
		end
	end)
	return true, n or 0
end

function Pf.ListaCodigos()
	local out = {}
	for codigo in pairs(Pf.CODIGOS) do out[#out + 1] = codigo end
	sort(out)
	return out
end

if N.Comando then
	N.Comando("perfil", function(resto)
		local c = Pf.Codigo(resto)
		if c then
			N.FueraDeCombate("bienvenida.perfil", function()
				local _, n = Pf.UsarCodigo(c)
				if n == 0 then N.Imprimir(format(L["Ya tenías el perfil «%s»: nada que cambiar."], L[Pf.CODIGOS[c].nombre])) end
			end)
			return
		end
		N.Imprimir(L["Perfiles de La Jauría (escribe /alfa perfil y el código):"])
		for _, codigo in ipairs(Pf.ListaCodigos()) do
			local x = Pf.CODIGOS[codigo]
			N.LineaChat(format("  |cff8be04e%s%s|r  %s: %s", Pf.PREFIJO, codigo, L[x.nombre], L[x.texto]))
		end
	end, L["usa un perfil de La Jauría con su código corto (JAURIA-BANDA, JAURIA-CAZA...)"])
end

function Pf.Importar(texto)
	-- 1.4.3 (29): un código corto de La Jauría.
	local codigo = Pf.Codigo(texto)
	if codigo then
		local ok, n = Pf.UsarCodigo(codigo)
		return ok, n, 0, "codigo"
	end
	local ok, n, plano, ignoradas = Pf.Leer(texto)
	if not ok then return false, n end
	-- 1.3.1: si no quedó nada bueno, no se borra lo de ahora.
	if n == 0 and ignoradas > 0 then return false, "formato" end
	-- Antes de cambiar nada, lo de ahora queda guardado por si acaso.
	guardados()[L["Antes de importar"]] = foto()
	poner(plano)
	return true, n, ignoradas
end

---------------------------------------------------------------------------
-- La ventana para pegar un perfil
---------------------------------------------------------------------------
local v, caja

local function armarVentana()
	v = K.Ventana({ nombre = "AlfaPerfilImportar", titulo = L["Importar ajustes"], icono = "ic-ajustes", ancho = 560, alto = 420 })
	v:SetTitulo(L["Importar ajustes"], L["Pega el texto de «Exportar» o un código de La Jauría"], "ic-ajustes")
	local marco = CreateFrame("Frame", nil, v.Cuerpo)
	marco:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	marco:SetPoint("BOTTOMRIGHT", v.Cuerpo, "BOTTOMRIGHT", -v.margen, v.margen + K.ALTO.boton + K.ESP.m)
	marco.caja = K.Caja(marco, { fondo = "hundido", borde = "lineaFuerte", corte = K.CORTE.control })
	local sf = CreateFrame("ScrollFrame", nil, marco, "UIPanelScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", marco, "TOPLEFT", 8, -8)
	sf:SetPoint("BOTTOMRIGHT", marco, "BOTTOMRIGHT", -28, 8)
	caja = CreateFrame("EditBox", nil, sf)
	caja:SetMultiLine(true)
	caja:SetAutoFocus(false)
	caja:SetWidth(460)
	caja:SetMaxLetters(0)
	K.FuenteSegura(caja, K.Cara("medium"), K.Tamano("nota"), "")
	caja:SetTextColor(K.Color("texto"))
	caja:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	sf:SetScrollChild(caja)
	local b = K.Boton(v.Cuerpo, L["Importar"], function()
		local ok, n, ignoradas, como = Pf.Importar(caja:GetText() or "")
		if ok and como == "codigo" then
			v:Cerrar() -- (su aviso con «Deshacer» ya salió: N.ConDeshacer)
			if n == 0 then K.Aviso({ titulo = L["Ajustes importados"], texto = L["Ya los tenías así: nada que cambiar."], icono = "ic-exito" }) end
		elseif ok then
			v:Cerrar()
			-- 1.3.1: cuántas líneas no servían y se dejaron fuera.
			local t = (tonumber(ignoradas) or 0) > 0 and format(L["Se pusieron %d ajustes. Las líneas que no eran válidas (%d) se dejaron fuera."], n, ignoradas)
				or format(L["Se pusieron %d ajustes. Algunas cosas se ven completas al recargar."], n)
			K.Aviso({ titulo = L["Ajustes importados"], texto = t,
				icono = "ic-exito", accion = { texto = L["Recargar ahora"], alClic = function() if ReloadUI then ReloadUI() end end } })
		else
			K.Aviso({ titulo = L["No pude importar"], texto = n == "vacio" and L["No pegaste nada."]
				or n == "cortado" and L["Al texto le falta un pedazo o le cambió algo. No toqué nada: copia otra vez todo lo que da «Exportar»."]
				or L["Ese texto no es un perfil de Alfa. Copia el que da «Exportar» completo."], icono = "ic-aviso", tono = "aviso", lya = false })
		end
	end, { tipo = "primario", icono = "ic-exito" })
	b:SetPoint("BOTTOMRIGHT", v.Cuerpo, "BOTTOMRIGHT", -v.margen, v.margen)
end

function Pf.AbrirImportar()
	if not v then armarVentana() end
	caja:SetText("")
	v:Abrir()
	caja:SetFocus()
end

function Pf.MostrarExportar()
	local texto = Pf.Exportar()
	if K.Copiar then
		pcall(K.Copiar, L["Exportar ajustes"], texto, { hint = L["Cópialo con Ctrl+C y guárdalo, o pásaselo a la manada. Para traerlo de vuelta: «Importar»."] })
	else
		N.Imprimir(L["Exportar ajustes"])
	end
end

-- El nombre que se propone para un perfil nuevo: tu personaje y su clase.
function Pf.NombreSugerido()
	local n = UnitName and UnitName("player")
	local _, clase
	if UnitClass then _, clase = UnitClass("player") end
	n = type(n) == "string" and not (issecretvalue and issecretvalue(n)) and n or "Alfa"
	local nombreClase = clase and (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[clase]) or nil
	return nombreClase and format("%s (%s)", n, nombreClase) or n
end

---------------------------------------------------------------------------
-- /alfa rendimiento: la memoria y el procesador de cada parte de Alfa
---------------------------------------------------------------------------
-- Las partes de Alfa cargadas, por nombre.
local function partesCargadas()
	local CA = C_AddOns
	local out = {}
	local cuantos = CA and CA.GetNumAddOns and CA.GetNumAddOns() or 0
	for i = 1, cuantos do
		local nombre = CA.GetAddOnInfo(i)
		if type(nombre) == "string" and nombre:find("^Alfa") and CA.IsAddOnLoaded(nombre) then out[#out + 1] = nombre end
	end
	return out
end

-- El procesador (1.2.9): el perfilador del juego (C_AddOnProfiler, siempre
-- encendido en los clientes nuevos) o, si no, el de scriptProfile.
-- -> "perfilador" | "script" | nil, { { nombre, ms } }, total
local function procesador(nombres)
	local P = C_AddOnProfiler
	local metrica = Enum and Enum.AddOnProfilerMetric and Enum.AddOnProfilerMetric.RecentAverageTime
	if P and P.GetAddOnMetric and metrica ~= nil then
		local ok, on = pcall(function() return not P.IsEnabled or P.IsEnabled() end)
		if ok and on then
			local lista, total = {}, 0
			for _, n in ipairs(nombres) do
				local ok2, ms = pcall(P.GetAddOnMetric, n, metrica)
				ms = ok2 and tonumber(ms) or 0
				total = total + ms
				lista[#lista + 1] = { n, ms }
			end
			sort(lista, function(a, b) return a[2] > b[2] end)
			return "perfilador", lista, total
		end
	end
	local perfil = GetCVar and GetCVar("scriptProfile")
	if (perfil == "1" or perfil == 1) and GetAddOnCPUUsage then
		if UpdateAddOnCPUUsage then pcall(UpdateAddOnCPUUsage) end
		local lista, total = {}, 0
		for _, n in ipairs(nombres) do
			local ok, ms = pcall(GetAddOnCPUUsage, n)
			ms = ok and tonumber(ms) or 0
			total = total + ms
			lista[#lista + 1] = { n, ms }
		end
		sort(lista, function(a, b) return a[2] > b[2] end)
		return "script", lista, total
	end
	return nil, {}, 0
end
Pf.Procesador = procesador

-- 1.3.5: lo que Alfa deja de basura (memoria nueva) por segundo, por parte,
-- medido durante MIDE_SEG segundos justo después de soltar la memoria. Si algo
-- se pasa (BASURA_MUCHA en total o CPU_MUCHO ms por cuadro en una parte), Lya
-- te lo dice y te sugiere el modo ligero.
local MIDE_SEG, BASURA_MUCHA, CPU_MUCHO = 10, 40, 1.5
local function memorias(nombres)
	local out = {}
	if UpdateAddOnMemoryUsage then pcall(UpdateAddOnMemoryUsage) end
	for _, n in ipairs(nombres) do
		local ok, kb = pcall(GetAddOnMemoryUsage, n)
		out[n] = ok and tonumber(kb) or 0
	end
	return out
end

function Pf.Pasado(basura, cpu)
	local peor
	for _, x in ipairs(cpu or {}) do
		if x[2] > CPU_MUCHO then peor = format(L["%s usa %.1f ms por cuadro"], x[1], x[2]) break end
	end
	if not peor and basura and basura.total > BASURA_MUCHA and basura.lista[1] then
		peor = format(L["%s junta %.0f KB de memoria por segundo"], basura.lista[1][1], basura.lista[1][2])
	end
	return peor
end

function Pf.MedirBasura(nombres, cpu, alTerminar)
	if not (GetAddOnMemoryUsage and N.Una) then return false end
	local antes = memorias(nombres)
	N.Una("bienvenida.basura", MIDE_SEG, function()
		local despues = memorias(nombres)
		local lista, total = {}, 0
		for n, kb in pairs(despues) do
			local d = math.max(0, (kb - (antes[n] or kb)) / MIDE_SEG)
			total = total + d
			lista[#lista + 1] = { n, d }
		end
		sort(lista, function(a, b) return a[2] > b[2] end)
		local basura = { total = total, lista = lista }
		N.Imprimir(format(L["En %d segundos, Alfa fue juntando %.1f KB de memoria por segundo. Lo que más junta:"], MIDE_SEG, total))
		for i = 1, math.min(3, #lista) do
			N.LineaChat(format("  %s: %.1f KB/s", lista[i][1], lista[i][2]))
		end
		local peor = Pf.Pasado(basura, cpu)
		if peor and K.Aviso then
			K.Aviso({ titulo = L["Alfa está trabajando de más"], icono = "ic-aviso",
				texto = format(L["%s. Si notas el juego lento, prueba el «Modo ligero» en Ajustes > Estilo y sonido."], peor) })
		end
		if alTerminar then alTerminar(basura, peor) end
	end)
	return true
end

Pf.PARTES_MAX, Pf.PARTE_MIN_KB = 12, 307.2 -- (1.8.4: hasta 12 partes; de la 7.ª en adelante, las de 0,3 MB o más)
local function rendimiento()
	-- 1.3.5: cuánto tardó Alfa al entrar (la base lo mide: AlfaBase.medidas).
	local rc = N.Base and N.Base.medidas
	if type(rc) == "table" and rc.start and rc.last then
		N.Imprimir(format(L["Al entrar, Alfa tardó %.0f ms en cargar sus archivos y %.0f ms en arrancar."], rc.last - rc.start, rc.login or 0))
	end
	if UpdateAddOnMemoryUsage then pcall(UpdateAddOnMemoryUsage) end
	local nombres = partesCargadas()
	local total, lista = 0, {}
	for _, nombre in ipairs(nombres) do
		if GetAddOnMemoryUsage then
			local ok, kb = pcall(GetAddOnMemoryUsage, nombre)
			kb = ok and tonumber(kb) or 0
			total = total + kb
			lista[#lista + 1] = { nombre, kb }
		end
	end
	sort(lista, function(a, b) return a[2] > b[2] end)
	N.Imprimir(format(L["Alfa usa %.1f MB de memoria ahora. Lo que más usa:"], total / 1024))
	-- 1.8.4 (4): cada parte de Alfa que pesa algo (no solo las 6 primeras), con cuánto creció desde que entraste.
	local _, entrada
	if N.Medidas and N.Medidas.PorAddon then _, entrada = N.Medidas.PorAddon() end
	for i = 1, math.min(Pf.PARTES_MAX, #lista) do
		local nombre, kb = lista[i][1], lista[i][2]
		if i > 6 and kb < Pf.PARTE_MIN_KB then break end
		local antes = type(entrada) == "table" and entrada[nombre]
		if antes and math.abs(kb - antes) >= 204.8 then
			N.LineaChat(format(L["  %s: %.1f MB (%+.1f MB desde que entraste)"], nombre, kb / 1024, (kb - antes) / 1024))
		else
			N.LineaChat(format("  %s: %.1f MB", nombre, kb / 1024))
		end
	end
	-- 1.2.9: el procesador.
	local como, cpu, cpuTotal = procesador(nombres)
	local info = { memoria = total, como = como, cpu = cpu, cpuTotal = cpuTotal }
	if como == "perfilador" then
		N.Imprimir(format(L["Procesador: Alfa usa %.2f ms por cuadro ahora. Lo que más usa:"], cpuTotal))
	elseif como == "script" then
		N.Imprimir(format(L["Procesador: Alfa usó %.0f ms desde que entraste o recargaste. Lo que más usa:"], cpuTotal))
	else
		-- 1.4.8 (U31): con palabras del jugador; Alfa prende y apaga la medida.
		N.Imprimir(L["Para ver cuánto procesador usa cada parte, el juego tiene que medirlo, y eso lo hace un poco más lento. Escribe /alfa rendimiento medir y, al terminar, /alfa rendimiento normal."])
	end
	if como then
		for i = 1, math.min(4, #cpu) do
			N.LineaChat(format(como == "perfilador" and "  %s: %.2f ms" or "  %s: %.0f ms", cpu[i][1], cpu[i][2]))
		end
	end
	-- 1.2.9: las tareas del reloj de Alfa (Alfa_Nucleo/Reloj.lua).
	local tareas = N.Tareas and N.Tareas() or {}
	info.tareas = #tareas
	if #tareas > 0 then
		local t = tareas[1]
		N.Imprimir(format(L["El reloj de Alfa mueve %d tareas. La que más tarda: %s (%.1f ms en %d veces)."], #tareas, t.clave, t.ms, t.veces))
	end
	if collectgarbage then
		local antes = total
		pcall(collectgarbage, "collect")
		if UpdateAddOnMemoryUsage then pcall(UpdateAddOnMemoryUsage) end
		-- 1.8.4 (5): cuánta era basura sin recoger (el juego la cuenta como de Alfa hasta que la recoge; al salir de una
		-- sesión de Toxic eran 21,3 MB). Antes solo decía «listo».
		local despues = 0
		for _, kb in pairs(memorias(nombres)) do despues = despues + kb end
		local basura = antes - despues
		if basura >= 102.4 then
			N.Imprimir(format(L["Listo: Alfa soltó %.1f MB de memoria que ya no ocupaba. Ahora usa %.1f MB."], basura / 1024, despues / 1024))
		else
			N.Imprimir(L["Listo: Alfa soltó la memoria que ya no ocupaba."])
		end
		info.basura, info.memoriaDespues = basura, despues
		-- 1.3.5: y ahora mide la basura de los próximos segundos.
		if Pf.MedirBasura(nombres, como == "perfilador" and cpu or nil) then
			N.Imprimir(format(L["Midiendo cuánta memoria va juntando Alfa durante %d segundos…"], MIDE_SEG))
		end
		return antes, info
	end
	return total, info
end
Pf.Rendimiento = rendimiento
-- 1.4.3 (14): y la ventana con el semáforo por módulo (Rendimiento.lua).
-- 1.4.8 (U31): «medir» prende la medida del procesador del juego (scriptProfile)
-- y recarga; «normal» la apaga y recarga. Solo cuando tú lo escribes.
local function ponerMedida(valor)
	local C = rawget(_G, "C_CVar")
	local poner = (C and C.SetCVar) or rawget(_G, "SetCVar")
	local leer = (C and C.GetCVar) or rawget(_G, "GetCVar")
	if type(poner) ~= "function" or type(leer) ~= "function" then return false end
	pcall(poner, "scriptProfile", valor)
	local ok, v = pcall(leer, "scriptProfile")
	return ok and tostring(v) == valor
end
Pf.PonerMedida = ponerMedida

N.Comando("rendimiento", function(resto)
	resto = type(resto) == "string" and resto:lower():match("^%s*(%S*)") or ""
	if resto == "medir" or resto == "normal" then
		local valor = resto == "medir" and "1" or "0"
		local leer = (rawget(_G, "C_CVar") and C_CVar.GetCVar) or rawget(_G, "GetCVar")
		local ok, antes = pcall(leer or function() return nil end, "scriptProfile")
		if ok and tostring(antes) == valor then
			N.Imprimir(valor == "1" and L["La medida del procesador ya está prendida."] or L["La medida del procesador ya está apagada."])
			if valor == "1" then rendimiento() end
			return
		end
		if not ponerMedida(valor) then
			N.Imprimir(L["El juego no dejó cambiar la medida del procesador."])
			return
		end
		if ReloadUI then ReloadUI() end
		return
	end
	rendimiento()
	if M.Rendimiento and M.Rendimiento.Abrir then M.Rendimiento.Abrir() end
end, L["cuánta memoria y procesador usa cada parte de Alfa"])

---------------------------------------------------------------------------
-- 1.5.0 (R65): un perfil para cada personaje, ofrecido con un clic. Los
-- ajustes son de la cuenta: si juegas con otro personaje y cambias algo, al
-- volver con este Alfa ya no es como lo dejaste. Si este personaje tiene su
-- perfil (el que guardaste con su nombre, o el que elegiste «para este
-- personaje») y tus ajustes de ahora son otros, al entrar Alfa ofrece ponerlo
-- de un clic (una vez por sesión); con «Siempre con este personaje» lo pone
-- solo cada vez que entras, con «Deshacer». Sin perfil suyo y con perfiles de
-- otros, ofrece guardar los de ahora como el suyo. Nunca en combate.
--   Pf.DelPersonaje() -> nombre | nil       Pf.Vincular(nombre | nil)
--   Pf.Difiere(nombre) -> bool              Pf.Automatico() -> bool   Pf.PonerAutomatico(si)
-- 2.0.0: el personaje nuevo entra con los ajustes del que jugó antes. El mismo aviso trae «El recomendado para tu clase»
-- cuando de verdad cambia algo (M.Recomendado, lo mismo que el asistente la primera vez): guarda antes el perfil del otro con
-- su nombre (o, si ya tenía y cambió algo después, aparte: «X, lo último»), y se deshace con un clic. Sin perfiles guardados, solo sale para uno de nivel bajo.
--   Pf.OfrecerAlEntrar() -> "puesto" | "ofrecido" | "guardar" | nil, por qué
---------------------------------------------------------------------------
local function delPersonaje() return N.DatosPersonaje(M.ID) end

function Pf.DelPersonaje()
	local g = guardados()
	local v = delPersonaje().perfil
	if type(v) == "string" and type(g[v]) == "table" then return v end
	local n = Pf.NombreSugerido()
	if type(g[n]) == "table" then return n end
	return nil
end

function Pf.Vincular(nombre)
	delPersonaje().perfil = type(nombre) == "string" and nombre ~= "" and nombre or nil
end
function Pf.Automatico() return delPersonaje().perfilAuto == true end
function Pf.PonerAutomatico(si) delPersonaje().perfilAuto = si and true or nil end

-- ¿Tus ajustes de ahora son otros que los del perfil? (sin lo que no es ajuste)
function Pf.Difiere(nombre)
	local p = guardados()[nombre]
	if type(p) ~= "table" then return false end
	local ahora = foto()
	for ruta, v in pairs(p) do if not esMeta(ruta) and ahora[ruta] ~= v then return true end end
	for ruta, v in pairs(ahora) do if not esMeta(ruta) and p[ruta] == nil and v ~= nil then return true end end
	return false
end

local function ponerSuyo(nombre, solo)
	if not Pf.Aplicar(nombre) then return false end
	if K.Aviso then
		K.Aviso({ titulo = format(L["Usas el perfil «%s»"], nombre), icono = "ic-exito", lya = false,
			texto = solo and L["Lo puse al entrar, como pediste para este personaje. Algunas cosas se ven completas al recargar."]
				or L["Algunas cosas se ven completas al recargar."],
			acciones = { { texto = L["Deshacer"], alClic = function() Pf.Aplicar(L[Pf.ANTES]) end },
				{ texto = L["Recargar ahora"], alClic = function() if ReloadUI then ReloadUI() end end } } })
	end
	return true
end

local NUEVO = 15 -- nivel: hasta aquí un personaje sin perfil es «nuevo»
local anterior   -- con quién jugaste antes de entrar con este (nil: no se sabe)
function Pf.Anterior(nombre) if nombre ~= nil then anterior = nombre or nil end return anterior end

-- «El recomendado para tu clase»: primero el perfil del otro, luego lo de tu clase con «Deshacer» y, si se quedó, el tuyo.
local function ponerRecomendado(mio)
	local quedo = anterior and anterior ~= mio and anterior or L[Pf.ANTES]
	if quedo == anterior and type(guardados()[anterior]) == "table" then
		-- (su perfil lo guardó él: no se pisa. Lo que cambió después va aparte, y no en «Antes de usar un perfil», que se
		-- escribe encima en cuanto él vuelve y pone el suyo)
		if Pf.Difiere(anterior) then quedo = format(L["%s, lo último"], anterior) Pf.Guardar(quedo) end
	else
		Pf.Guardar(quedo)
	end
	local _, n = N.ConDeshacer({ titulo = L["Alfa quedó para tu clase"], icono = "ic-exito",
		texto = format(L["Lo de antes quedó guardado como «%s»."], quedo) },
		function() M.Recomendado() end)
	-- (ya pasado el rato de deshacer: si lo deshiciste, no hay perfil que guardar)
	N.Despues(12, function()
		if M.Recomendado(true) > 0 then return end
		Pf.Guardar(mio)
		Pf.Vincular(mio)
	end)
	return n
end

local ofrecido = false
function Pf.OfrecerAlEntrar()
	if ofrecido then return nil, "ya" end
	if InCombatLockdown and InCombatLockdown() then return nil, "combate" end
	local d = delPersonaje()
	if d.perfilNoPreguntar then return nil, "noPreguntar" end
	local nombre = Pf.DelPersonaje()
	if nombre then
		if not Pf.Difiere(nombre) then return nil, "igual" end
		ofrecido = true
		if Pf.Automatico() then return ponerSuyo(nombre, true) and "puesto" or nil, "aplicar" end
		if not K.Aviso then return nil, "sinAviso" end
		K.Aviso({ id = "bienvenida.perfilPersonaje", titulo = L["Tu perfil de este personaje"], icono = "ic-ajustes", prioridad = 3,
			texto = format(L["Tus ajustes cambiaron desde que jugaste con este personaje. ¿Pongo su perfil «%s»?"], nombre),
			acciones = {
				{ texto = L["Ponerlo"], alClic = function() ponerSuyo(nombre) end },
				{ texto = L["Siempre con este personaje"], alClic = function()
					Pf.Vincular(nombre)
					Pf.PonerAutomatico(true)
					ponerSuyo(nombre, true)
				end },
			} })
		return "ofrecido"
	end
	-- Sin perfil suyo, pero con perfiles de otros: guardar los de ahora como el suyo.
	local otros = 0
	for n in pairs(guardados()) do if n ~= L[Pf.ANTES] and n ~= L["Antes de restaurar"] then otros = otros + 1 end end
	local n = Pf.NombreSugerido()
	local rec = M.Recomendado and M.Recomendado(true) > 0
	local nivel = N.LeerNumero(UnitLevel and UnitLevel("player"), 99)
	if otros == 0 and not (rec and anterior and anterior ~= n and nivel <= NUEVO) then return nil, "sinPerfiles" end
	if d.perfilOfrecido then return nil, "yaOfrecido" end
	ofrecido = true
	d.perfilOfrecido = true
	if not K.Aviso then return nil, "sinAviso" end
	K.Aviso({ id = "bienvenida.perfilGuardar", titulo = L["Un perfil para este personaje"], icono = "ic-ajustes", prioridad = 3,
		texto = otros == 0 and L["Alfa está como lo dejaste con tu otro personaje. ¿Lo dejo así o pongo el recomendado para tu clase?"]
			or format(L["Tus otros personajes tienen su perfil. ¿Guardo cómo tienes Alfa ahora como «%s»? Al volver con este personaje te lo ofrezco."], n),
		acciones = { { texto = L["Guardar su perfil"], alClic = function()
			Pf.Guardar(n)
			Pf.Vincular(n)
			K.Aviso({ titulo = L["Perfil guardado"], texto = format(L["Tu configuración quedó guardada como «%s»."], n), icono = "ic-exito", lya = false })
		end }, rec and { texto = L["El recomendado para tu clase"], alClic = function()
			if N.FueraDeCombate then N.FueraDeCombate("bienvenida.recomendado", function() ponerRecomendado(n) end) else ponerRecomendado(n) end
		end } or nil } })
	return "guardar"
end
-- (para el banco) como recién entrando.
function Pf.OlvidarOfrecido() ofrecido = false end

-- Al entrar: cuando ya hay calma (sin pelea ni pantalla de carga).
function Pf.AlEntrar()
	-- (2.0.0: de quién son los ajustes que hay. Pasan a ser de este personaje cuando la oferta ya se resolvió: si recargas o
	-- te desconectas antes, al volver todavía se sabe con quién jugaste)
	local de = N.Datos(M.ID)
	anterior = type(de.perfilDe) == "string" and de.perfilDe or nil
	if not anterior then de.perfilDe = Pf.NombreSugerido() end
	local function ofrecer()
		local ok, _, porque = pcall(Pf.OfrecerAlEntrar)
		if ok and porque ~= "combate" and porque ~= "sinAviso" then de.perfilDe = Pf.NombreSugerido() end
	end
	N.Despues(12, function()
		if N.AlLibre then N.AlLibre("bienvenida.perfilPersonaje", ofrecer, 3) else ofrecer() end
	end)
end
N.AlConectar(Pf.AlEntrar)
