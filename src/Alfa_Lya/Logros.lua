-- Alfa - Lya: tus logros de Alfa (1.4.3, 77). toxic3000 / La Jauría. GPL-3.0.
--
--   Logros propios de Alfa, no los del juego: lo que vas juntando con Lya a
--   tu lado (misiones, días de caza, niveles, mazmorras, guías terminadas,
--   raros, oro, salchichas, retos, historias, peces y páginas de tu historia).
--   Todo sale de lo que Alfa ya cuenta (Temporada.lua, Momentos.lua,
--   Retos.lua, Historias.lua, TuHistoria.lua y la pesca): nada nuevo que
--   guardar salvo cuál ganaste y cuándo.
--   La primera vez, lo que ya tenías queda ganado sin festejos (como tu
--   historia). Uno nuevo: Lya brinca y te lo dice (es de lo importante: sale
--   también con «Solo lo importante», nunca en combate). Se ven en su página
--   («Tus logros de Alfa», los que vienen y los últimos) y en su ventana
--   (/alfa logros o /alfa lya logros), con su barra.
--   Por personaje: N.DatosPersonaje("lya").logros = { hechos = { [id] = fecha }, listo }.
--   Se revisa cada 2 minutos fuera de combate (N.Cada("lya.logros")).
--
--   Lo.Lista() -> { { id, titulo, texto, icono, actual, meta, hecho, fecha, valor }, ... }
--   Lo.Revisar() -> cuántos ganaste ahora    Lo.Siguientes(n)   Lo.Ultimos(n)
--   Lo.Cuantos() -> ganados, total           Lo.Abrir()   Lo.Pintar()

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ID = M.ID

local type, tonumber, tostring, ipairs, pairs, pcall, format, floor, max, min, sort =
	type, tonumber, tostring, ipairs, pairs, pcall, string.format, math.floor, math.max, math.min, table.sort
local ESP = K.ESP

local Lo = {}
M.Logros = Lo

N.Fabrica(ID, { logros = true })

local ORO = 10000 -- cobre por moneda de oro
local v -- la ventana

local function temporada(campo)
	local Te = M.Temporada
	if not (Te and Te.Libro) then return 0 end
	local ok, t = pcall(Te.Libro)
	return ok and type(t) == "table" and tonumber(t[campo]) or 0
end
local function salchichas() return M.Momentos and M.Momentos.Salchichas and M.Momentos.Salchichas() or 0 end
local function retos() return M.Retos and M.Retos.Premios and M.Retos.Premios() or 0 end
local function historias()
	local Hi = M.Historias
	if not (Hi and Hi.Cuantas) then return 0 end
	local ok, n = pcall(Hi.Cuantas)
	return ok and tonumber(n) or 0
end
local function paginas()
	local Di = M.Diario
	return Di and Di.Lista and #Di.Lista() or 0
end
local function peces()
	local d = N.DatosPersonaje("pesca")
	local v = type(d) == "table" and type(d.vida) == "table" and d.vida or nil
	return v and tonumber(v.capturas) or 0
end

-- { id, icono, cuenta, meta, titulo, texto, oro (la meta va en oro) }
Lo.LISTA = {
	{ "misiones100", "ic-misiones", function() return temporada("misiones") end, 100, "Cien misiones", "Entregaste 100 misiones con Alfa a tu lado." },
	{ "misiones500", "ic-misiones", function() return temporada("misiones") end, 500, "Quinientas misiones", "500 misiones entregadas: ya te conocen en todos los pueblos." },
	{ "misiones1000", "ic-misiones", function() return temporada("misiones") end, 1000, "Mil misiones", "Mil misiones con Alfa. La manada no lo puede creer." },
	{ "dias7", "ic-hoy", function() return temporada("dias") end, 7, "Una semana de caza", "Siete días de caza con Lya." },
	{ "dias30", "ic-hoy", function() return temporada("dias") end, 30, "Un mes de caza", "Treinta días de caza juntos." },
	{ "dias100", "ic-hoy", function() return temporada("dias") end, 100, "Cien días de caza", "Cien días saliendo a cazar. Eso ya es una vida de lobo." },
	{ "niveles10", "ic-nivel", function() return temporada("niveles") end, 10, "Diez niveles juntos", "Subiste diez niveles con Alfa." },
	{ "niveles30", "ic-nivel", function() return temporada("niveles") end, 30, "Treinta niveles juntos", "Treinta niveles con Lya a tu lado." },
	{ "mazmorra1", "ic-mazmorra", function() return temporada("mazmorras") end, 1, "Tu primera mazmorra", "Terminaste tu primera mazmorra con Alfa." },
	{ "mazmorras10", "ic-mazmorra", function() return temporada("mazmorras") end, 10, "Diez mazmorras", "Diez mazmorras terminadas: ya sabes dónde pegar." },
	{ "mazmorras50", "ic-mazmorra", function() return temporada("mazmorras") end, 50, "Cincuenta mazmorras", "Cincuenta mazmorras. Los jefes ya te tienen miedo." },
	{ "guia1", "ic-guia", function() return temporada("guias") end, 1, "Una guía completa", "Terminaste una guía de principio a fin." },
	{ "guias5", "ic-guia", function() return temporada("guias") end, 5, "Cinco guías completas", "Cinco guías de principio a fin." },
	{ "raros10", "ic-raros", function() return temporada("raros") end, 10, "Ojo de cazador", "Viste diez raros." },
	{ "oro100", "ic-oro", function() return temporada("oro") end, 100, "Cien de oro", "Ganaste 100 de oro con Alfa.", oro = true },
	{ "oro1000", "ic-oro", function() return temporada("oro") end, 1000, "Mil de oro", "Mil de oro ganados. ¿Me compras salchichas?", oro = true },
	{ "salchichas10", "ic-huella", salchichas, 10, "Amiga de Lya", "Le diste diez salchichas a Lya." },
	{ "salchichas50", "ic-huella", salchichas, 50, "La consentida de Lya", "Cincuenta salchichas. Lya te quiere para siempre." },
	{ "retos5", "ic-exito", retos, 5, "Cinco retos", "Cumpliste cinco retos de la semana." },
	{ "retos25", "ic-exito", retos, 25, "Veinticinco retos", "Veinticinco retos cumplidos." },
	{ "historias25", "ic-lista", historias, 25, "Cuentacuentos", "Lya te guardó 25 historias de tus misiones." },
	{ "historias100", "ic-lista", historias, 100, "La gran biblioteca", "Cien historias guardadas." },
	{ "peces100", "ic-pesca", peces, 100, "Cien peces", "Pescaste cien peces." },
	{ "paginas10", "ic-lobo", paginas, 10, "Diez páginas de tu historia", "Tu historia ya tiene diez páginas." },
}

local function libro()
	local d = N.DatosPersonaje(ID)
	d.logros = type(d.logros) == "table" and d.logros or {}
	d.logros.hechos = type(d.logros.hechos) == "table" and d.logros.hechos or {}
	return d.logros
end

local function fecha() return date and date("%Y-%m-%d") or "?" end

local function leer(x)
	local ok, n = pcall(x[3])
	n = ok and tonumber(n) or 0
	if x.oro then n = floor(n / ORO) end
	return max(0, n)
end

local function miles(n)
	if N.Numero then
		local ok, s = pcall(N.Numero, n)
		if ok and type(s) == "string" then return s end
	end
	return tostring(n)
end

function Lo.Lista()
	local h = libro().hechos
	local out = {}
	for i, x in ipairs(Lo.LISTA) do
		local actual = leer(x)
		local hecho = h[x[1]] ~= nil
		local valor = x.oro and format(L["%s de %s de oro"], miles(min(actual, x[4])), miles(x[4])) or format(L["%d de %d"], min(actual, x[4]), x[4])
		out[i] = { id = x[1], icono = x[2], actual = min(actual, x[4]), meta = x[4], hecho = hecho, fecha = type(h[x[1]]) == "string" and h[x[1]] or nil,
			titulo = L[x[5]], texto = L[x[6]], valor = valor, listo = actual >= x[4] }
	end
	return out
end

function Lo.Cuantos()
	local n = 0
	for _ in pairs(libro().hechos) do n = n + 1 end
	return n, #Lo.LISTA
end

-- Los que vienen: los más avanzados que aún no ganas.
function Lo.Siguientes(n)
	local l = {}
	for _, e in ipairs(Lo.Lista()) do if not e.hecho then l[#l + 1] = e end end
	sort(l, function(a, b)
		local ra, rb = a.actual / max(1, a.meta), b.actual / max(1, b.meta)
		if ra ~= rb then return ra > rb end
		return a.meta < b.meta
	end)
	local out = {}
	for i = 1, min(n or 3, #l) do out[i] = l[i] end
	return out
end

-- Los últimos que ganaste (el más nuevo primero).
function Lo.Ultimos(n)
	local l = {}
	for _, e in ipairs(Lo.Lista()) do if e.hecho then l[#l + 1] = e end end
	sort(l, function(a, b) return (a.fecha or "") > (b.fecha or "") end)
	local out = {}
	for i = 1, min(n or 3, #l) do out[i] = l[i] end
	return out
end

local FESTEJO = {
	"¡Logro de Alfa: %s! %s",
	"¡Mira nada más! Logro de Alfa: %s. %s",
	"¡Auuu! Ganaste un logro de Alfa: %s. %s",
}

local function festejar(e)
	local Ce = M.Cerebro
	if not (Ce and Ce.Decir) then return false end
	local t = format(L[FESTEJO[(#e.id % #FESTEJO) + 1]], e.titulo, e.texto)
	local ok = Ce.Decir({ texto = t, importante = true, salto = true, cara = "feliz", segundos = 10, lineas = 4, ancho = 340,
		acciones = { { texto = L["Ver mis logros"], fn = function() Lo.Abrir() end } } })
	if ok and M.Animo then M.Animo.Alegrar("logro") end
	return ok
end

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

-- 1.5.7 (H8): cada 2 minutos se revisa sin armar la lista para la ventana (Lo.Lista: una
-- tabla y un texto por logro, ~17-86 KB de basura cada vez): solo los que faltan, con su
-- número; la tarjeta del festejo se arma solo para el que se ganó.
function Lo.Revisar()
	if N.Get(ID, "logros") == false or enCombate() then return 0 end
	local lb = libro()
	local h = lb.hechos
	local nuevos = 0
	for _, x in ipairs(Lo.LISTA) do
		if h[x[1]] == nil and leer(x) >= x[4] then
			lb.hechos[x[1]] = fecha()
			if lb.listo then
				nuevos = nuevos + 1
				-- Uno a la vez; si llegan varios juntos, el primero (los demás quedan en la página).
				if nuevos == 1 then festejar({ id = x[1], titulo = L[x[5]], texto = L[x[6]] }) end
			end
		end
	end
	lb.listo = true
	if nuevos > 0 and M.Avisar then M.Avisar() end
	if nuevos > 0 and v and v:IsShown() then Lo.Pintar() end
	return nuevos
end

function Lo.Olvidar() N.DatosPersonaje(ID).logros = nil end -- (para el banco)

---------------------------------------------------------------------------
-- La ventana
---------------------------------------------------------------------------
local ANCHO, ALTO = 720, 600

-- "2026-11-28" -> "28/11/2026"
local function fechaBonita(f)
	local y, m, d = tostring(f or ""):match("^(%d+)%-(%d+)%-(%d+)$")
	if not y then return tostring(f or "") end
	return d .. "/" .. m .. "/" .. y
end

function Lo.Tarjeta(e)
	return { icono = e.icono, tono = e.hecho and "exito" or "acento", titulo = e.titulo, texto = e.texto,
		sobre = e.hecho and (e.fecha and format(L["Ganado el %s"], fechaBonita(e.fecha)) or L["Ganado"]) or nil,
		progreso = not e.hecho and { actual = e.actual, total = e.meta, texto = e.valor } or nil }
end

local function armar()
	if v then return v end
	v = K.Ventana({ nombre = "AlfaLyaLogros", titulo = L["Tus logros de Alfa"], icono = "ic-exito", ancho = ANCHO, alto = ALTO, desplazar = true })
	v:SetTitulo(L["Tus logros de Alfa"], L["Lo que vas juntando con Lya a tu lado"], "ic-exito")
	v.secciones = {}
	for _, s in ipairs({ { "vienen", L["Los que vienen"] }, { "ganados", L["Los que ya ganaste"] } }) do
		local x = { Seccion = K.Seccion(v.Cuerpo, s[2]), Rejilla = K.Rejilla(v.Cuerpo, { min = 200, gap = ESP.s, variante = "normal" }) }
		v.secciones[s[1]] = x
	end
	v.Cerrar2 = K.Boton(v, L["Cerrar"], function() v:Cerrar() end, { tipo = "fantasma" })
	-- 1.4.3 (UX-A17): de tus logros a tu temporada con un clic.
	local Vt = M.VentanaTemporada
	v.Temporada = Vt and K.Boton(v, L["Ver mi temporada"], function() if M.VentanaTemporada and M.VentanaTemporada.Abrir then M.VentanaTemporada.Abrir() end end, { tipo = "fantasma", icono = "ic-hoy" }) or nil
	v:SetPie({ v.Cerrar2 }, v.Temporada and { v.Temporada } or nil)
	v.alAcomodar = function() Lo.Pintar() end
	return v
end

function Lo.Pintar()
	if not (v and v:IsShown()) then return end
	local m = v.margen or 24
	local ancho = v:AnchoCuerpo()
	local y = ESP.m
	local vienen, ganados = {}, {}
	for _, e in ipairs(Lo.Siguientes(#Lo.LISTA)) do vienen[#vienen + 1] = Lo.Tarjeta(e) end
	for _, e in ipairs(Lo.Ultimos(#Lo.LISTA)) do ganados[#ganados + 1] = Lo.Tarjeta(e) end
	if #ganados == 0 then
		ganados[1] = { icono = "ic-huella", tono = "neutro", titulo = L["Todavía ninguno"], texto = L["Sigue cazando: el primero llega pronto."] }
	end
	local n, total = Lo.Cuantos()
	for _, k in ipairs({ "vienen", "ganados" }) do
		local s = v.secciones[k]
		local datos = k == "vienen" and vienen or ganados
		K.Mostrar(s.Seccion, #datos > 0)
		K.Mostrar(s.Rejilla, #datos > 0)
		if #datos > 0 then
			if s.Seccion.Set then s.Seccion:Set(k == "vienen" and L["Los que vienen"] or L["Los que ya ganaste"], { cuenta = k == "ganados" and format(L["%d de %d"], n, total) or nil }) end
			s.Seccion:ClearAllPoints()
			s.Seccion:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
			s.Seccion:SetWidth(ancho)
			y = y + (s.Seccion.Acomodar and s.Seccion:Acomodar(ancho) or 24) + ESP.s
			s.Rejilla:Llenar(datos)
			s.Rejilla:ClearAllPoints()
			s.Rejilla:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -y)
			s.Rejilla:SetWidth(ancho)
			local hr = s.Rejilla:Acomodar(ancho)
			s.Rejilla:SetHeight(max(1, hr))
			y = y + hr + ESP.l
		end
	end
	v:SetAltoContenido(y)
end

function Lo.Abrir()
	Lo.Revisar()
	armar()
	if not v:IsShown() then v:Abrir() end
	if v.Desplazable and v.Desplazable.IrArriba then v.Desplazable:IrArriba() end
	Lo.Pintar()
	return true
end
function Lo.Ventana() return v end

-- Cada 2 minutos, fuera de combate (también con Lya oculta: se ganan igual).
local arrancado = false
N.Evento("PLAYER_ENTERING_WORLD", function()
	if arrancado then return end
	arrancado = true
	N.Cada("lya.logros", 120, function() Lo.Revisar() end)
end)

local Ce = M.Cerebro
if Ce and Ce.Comandos then Ce.Comandos.logros = function() Lo.Abrir() end end
N.Comando("logros", function() if N.Permitido() then Lo.Abrir() end end, L["tus logros de Alfa (los de Lya, no los del juego)"])
