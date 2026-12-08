-- Alfa - Bienvenida: «Cómo va Alfa», un semáforo por módulo (1.4.3, mejora 14).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- /alfa rendimiento sigue diciendo en el chat cuánto usa Alfa (Perfiles.lua)
-- y además abre esta ventana: cada parte de Alfa en una fila, con su memoria,
-- su procesador (si el juego lo mide: C_AddOnProfiler o scriptProfile) y un
-- semáforo: verde «Bien», amarillo «Pesado», rojo «Muy pesado». Los paquetes
-- de datos (guías, Codex, caminos, idioma) pesan por lo que guardan: salen
-- como «Datos», sin semáforo.
--
-- «Apagar» en un módulo que no es esencial: pregunta, lo apaga solo para este
-- personaje (C_AddOns.DisableAddOn, como la lista de addons del juego) y
-- recarga. Se prende otra vez desde la lista de addons o con «Revisar Alfa».
--
--   Rd.Medir() -> { { nombre, corto, kb, ms, tono, estado, datos, apagable }, ... } (lo más pesado primero)
--   Rd.Semaforo(kb, ms, datos) -> tono, estado     Rd.Abrir()     Rd.Apagar(nombre)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ESP = K.ESP

local type, ipairs, pcall, tonumber, tostring, format, sort, max = type, ipairs, pcall, tonumber, tostring, string.format, table.sort, math.max

local Rd = {}
M.Rendimiento = Rd

-- Los cortes del semáforo: memoria (KB) y procesador (ms por cuadro).
Rd.MEMORIA = { 4096, 10240 }
Rd.CPU = { 0.3, 1.0 }

-- Lo que no se apaga desde aquí: sin esto Alfa no arranca, o es un paquete de datos.
local ESENCIAL = { Alfa = true, Alfa_Nucleo = true, Alfa_Bienvenida = true, Alfa_Idioma = true }
local function esDatos(n)
	return n:find("^Alfa_Guides") or n:find("^Alfa_Codex") or n == "Alfa_QuestDB" or n == "Alfa_ItemDB" or n == "Alfa_Nav"
		or n:find("^Alfa_%l%l%u%u$") ~= nil
		-- 1.5.0: los paquetes propios de datos, guías, viajes e idiomas (tools/build.py --sin-polestar)
		or n:find("^Alfa_Datos") ~= nil or n:find("^Alfa_Guias") ~= nil or n == "Alfa_Viajes" or n:find("^Alfa_Textos_") ~= nil
		or n == "Alfa_Ingles" or n == "Alfa_Recoleccion_Nodos" or n == "Alfa_Mazmorras_Consejos"
end

local NOMBRES = { Alfa = "Motor (guías y flecha)", Alfa_Nucleo = "Núcleo", Alfa_Inicio = "Inicio", Alfa_Rutas = "Ruta",
	Alfa_Builds = "Talentos", Alfa_Bienvenida = "Estilo y sonido", Alfa_Manada = "La Jauría", Alfa_Mundo = "Mundo",
	Alfa_Bolsas = "Bolsas", Alfa_Combate = "Combate", Alfa_Comercio = "Comercio", Alfa_Comodidades = "Ayudas automáticas",
	Alfa_Curacion = "Curación", Alfa_Enciclopedia = "Enciclopedia", Alfa_Mazmorras = "Mazmorras", Alfa_Pesca = "Pesca",
	Alfa_Recoleccion = "Recolección", Alfa_Lya = "Lya", Alfa_Vista = "Vista", Alfa_Idioma = "Idioma" }
function Rd.Nombre(n)
	local t = NOMBRES[n]
	if t then return L[t] end
	return (tostring(n):gsub("^Alfa_", ""))
end

function Rd.Semaforo(kb, ms, datos)
	if datos then return "neutro", L["Datos"] end
	local nivel = 1
	kb, ms = tonumber(kb) or 0, tonumber(ms)
	if kb >= Rd.MEMORIA[2] then nivel = 3 elseif kb >= Rd.MEMORIA[1] then nivel = 2 end
	if ms then
		if ms >= Rd.CPU[2] then nivel = 3 elseif ms >= Rd.CPU[1] and nivel < 2 then nivel = 2 end
	end
	if nivel == 3 then return "peligro", L["Muy pesado"] end
	if nivel == 2 then return "aviso", L["Pesado"] end
	return "exito", L["Bien"]
end

local function CA() return C_AddOns end
local function cargadas()
	local c = CA()
	local out = {}
	local num = c and c.GetNumAddOns
	if not num then return out end
	for i = 1, num() do
		local nombre = c.GetAddOnInfo(i)
		if type(nombre) == "string" and nombre:find("^Alfa") and c.IsAddOnLoaded(nombre) then out[#out + 1] = nombre end
	end
	return out
end

function Rd.Medir()
	local nombres = cargadas()
	if UpdateAddOnMemoryUsage then pcall(UpdateAddOnMemoryUsage) end
	local get = (C_AddOns and C_AddOns.GetAddOnMemoryUsage) or rawget(_G, "GetAddOnMemoryUsage")
	local como, cpu = nil, {}
	if M.Perfiles and M.Perfiles.Procesador then como, cpu = M.Perfiles.Procesador(nombres) end
	local msDe = {}
	for _, x in ipairs(cpu or {}) do msDe[x[1]] = x[2] end
	local out = {}
	for _, n in ipairs(nombres) do
		local kb = 0
		if get then
			local ok, x = pcall(get, n)
			kb = ok and tonumber(x) or 0
		end
		local datos = esDatos(n) and true or false
		local ms = como == "perfilador" and msDe[n] or nil
		local tono, estado = Rd.Semaforo(kb, ms, datos)
		out[#out + 1] = { nombre = n, corto = Rd.Nombre(n), kb = kb, ms = ms, tono = tono, estado = estado, datos = datos,
			apagable = not ESENCIAL[n] and not datos }
	end
	local orden = { peligro = 1, aviso = 2, exito = 3, neutro = 4 }
	sort(out, function(a, b)
		if orden[a.tono] ~= orden[b.tono] then return orden[a.tono] < orden[b.tono] end
		return a.kb > b.kb
	end)
	Rd.como = como
	return out
end

local function personaje()
	local n = UnitName and UnitName("player")
	if type(n) ~= "string" or (issecretvalue and issecretvalue(n)) then return nil end
	return n
end

function Rd.ApagarYa(nombre)
	local c = CA()
	if not (c and c.DisableAddOn) or ESENCIAL[nombre] then return false end
	local ok = pcall(c.DisableAddOn, nombre, personaje())
	if not ok then ok = pcall(c.DisableAddOn, nombre) end
	if ok and ReloadUI then ReloadUI() end
	return ok
end

function Rd.Apagar(nombre)
	if type(nombre) ~= "string" or ESENCIAL[nombre] then return false end
	K.Dialogo({ titulo = format(L["¿Apagar %s?"], Rd.Nombre(nombre)), icono = "ic-alerta",
		texto = L["Se apaga solo para este personaje y el juego se recarga. Lo prendes otra vez desde la lista de addons del juego o con «Revisar Alfa»."],
		aceptar = L["Apagar y recargar"], peligro = true, alAceptar = function() Rd.ApagarYa(nombre) end })
	return true
end

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------
local v, ui = nil, {}
local FILA, PUNTO = 40, 10

local function nuevaFila(padre)
	local f = CreateFrame("Frame", nil, padre)
	f.Fondo = K.Plano(f, "panel", "BACKGROUND", 0)
	f.Fondo:SetAllPoints(f)
	f.Punto = K.Plano(f, "exito", "ARTWORK", 0)
	f.Punto:SetSize(PUNTO, PUNTO)
	f.Punto:SetPoint("LEFT", f, "LEFT", ESP.base, 0)
	f.Nombre = K.Texto(f, "cuerpo", "texto")
	f.Nombre:SetPoint("LEFT", f.Punto, "RIGHT", ESP.m, 0)
	f.Cifras = K.Texto(f, "nota", "textoSuave")
	f.Estado = K.Texto(f, "etiqueta", "textoSuave")
	f.Boton = K.Boton(f, L["Apagar"], function(self) if f.alfaNombre then Rd.Apagar(f.alfaNombre) end end, { tipo = "fantasma", tam = "chico" })
	return f
end

local function pintar()
	if not (v and v:IsShown()) then return end
	local datos = Rd.Medir()
	local ancho = v:AnchoCuerpo()
	local y = 0
	for i, d in ipairs(datos) do
		local f = ui.filas[i] or nuevaFila(ui.lista)
		ui.filas[i] = f
		f.alfaNombre = d.nombre
		K.ColorPlano(f.Punto, d.tono)
		K.Escribir(f.Nombre, d.corto)
		local cifras = format(L["%.1f MB"], d.kb / 1024)
		if d.ms then cifras = cifras .. "  ·  " .. format(L["%.2f ms por cuadro"], d.ms) end
		K.Escribir(f.Cifras, cifras)
		K.Escribir(f.Estado, d.estado)
		f.Estado:SetTextColor(K.Color(d.tono == "neutro" and "textoTenue" or d.tono))
		f.Boton:SetShown(d.apagable)
		-- De derecha a izquierda: el botón, el estado y las cifras; el nombre, lo que quede.
		local x = ESP.base
		if d.apagable then
			f.Boton:ClearAllPoints()
			f.Boton:SetPoint("RIGHT", f, "RIGHT", -x, 0)
			x = x + K.num(f.Boton:GetWidth(), 70) + ESP.m
		end
		f.Estado:ClearAllPoints()
		f.Estado:SetPoint("RIGHT", f, "RIGHT", -x, 0)
		x = x + K.AnchoTexto(f.Estado) + ESP.l
		f.Cifras:ClearAllPoints()
		f.Cifras:SetPoint("RIGHT", f, "RIGHT", -x, 0)
		x = x + K.AnchoTexto(f.Cifras) + ESP.m
		f.Nombre:SetWidth(max(60, ancho - x - ESP.base - PUNTO - ESP.m))
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", ui.lista, "TOPLEFT", 0, -y)
		f:SetSize(ancho, FILA)
		f:Show()
		y = y + FILA + 2
	end
	for i = #datos + 1, #ui.filas do ui.filas[i]:Hide() end
	ui.lista:SetSize(ancho, max(1, y))
	local nota
	if Rd.como == "perfilador" then nota = L["El procesador es el promedio de los últimos segundos que mide el juego."]
	elseif Rd.como == "script" then nota = L["El procesador es lo que usó cada parte desde que entraste."]
	else nota = L["El juego no mide el procesador ahora: solo se ve la memoria."] end
	K.Escribir(ui.nota, L["Verde: bien. Amarillo: pesado. Rojo: muy pesado. Si el juego se siente lento, apaga lo rojo que no uses."] .. " " .. nota)
	ui.nota:ClearAllPoints()
	ui.nota:SetPoint("TOPLEFT", ui.lista, "BOTTOMLEFT", 0, -ESP.base)
	local hn = K.Parrafo(ui.nota, ancho)
	ui.lista:ClearAllPoints()
	ui.lista:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", v.margen, -v.margen)
	v:SetAltoContenido(y + ESP.base + hn + 2 * v.margen)
end
Rd.Pintar = pintar

local function armar()
	v = K.Ventana({ nombre = "AlfaRendimiento", titulo = L["Cómo va Alfa"], icono = "ic-reloj", ancho = 560, alto = 520, desplazar = true })
	v:SetTitulo(L["Cómo va Alfa"], L["La memoria y el procesador de cada parte"], "ic-reloj")
	ui.filas = {}
	ui.lista = CreateFrame("Frame", nil, v.Cuerpo)
	ui.nota = K.Texto(v.Cuerpo, "nota", "textoTenue")
	v.alAcomodar = pintar
	v:SetPie({ K.Boton(v, L["Cerrar"], function() v:Cerrar() end, { tipo = "primario" }),
		K.Boton(v, L["Medir otra vez"], function() pintar() end, { tipo = "secundario", icono = "ic-reloj" }) })
end

function Rd.Abrir()
	if not v then armar() end
	v:Abrir()
	pintar()
	return v
end
function Rd.Ventana() return v, ui end
