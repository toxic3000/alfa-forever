-- Alfa - Base: los eventos del juego, todos por un solo marco oculto (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.Evento(ev, fn) -> true | false   fn(ev, ...) en cada `ev`. La misma fn dos
--                                      veces cuenta una. false: este cliente no
--                                      conoce ese evento (Forever no es Era ni Retail).
--   N.QuitarEvento(ev, fn) -> true si la tenía
--
-- Cada oyente corre protegido (N.LlamarProtegido): un error no deja sin su
-- turno a los que siguen. Quitar uno mientras se reparte solo lo marca; la
-- lista se limpia al terminar el reparto más de afuera, así nadie se salta.
-- B.AlRepartir (opcional, lo pone el puente) corre antes de cada reparto.
-- 1.5.9 (memoria): B.AlLento (opcional, lo pone Alfa_Nucleo/Medidas.lua): B.AlLento(ev, i, ms) tras un
-- oyente que tardó B.LENTO ms o más (i = su lugar en la lista de ese evento): así un tirón
-- del juego real dice qué lo causó.

local B = AlfaBase
local llamar = B.LlamarProtegido
local pcall, type = pcall, type

local marco = CreateFrame("Frame")
B.marcoEventos = marco

local reloj = type(debugprofilestop) == "function" and debugprofilestop or function() return 0 end
local gcount = type(collectgarbage) == "function" and collectgarbage or function() return 0 end
local LENTO = 6 -- ms
B.LENTO = LENTO

local oyentes = {} -- ev -> { { fn = fn, vivo = true }, ... }
local repartiendo, sucio = 0, false

local function limpiar(lista)
	local j = 0
	for i = 1, #lista do
		local o = lista[i]
		if o.vivo then
			j = j + 1
			lista[j] = o
		end
	end
	for i = #lista, j + 1, -1 do lista[i] = nil end
end

-- Deja la lista de `ev` sin los quitados; sin nadie, el marco deja de oírlo.
local function asentar(ev)
	local lista = oyentes[ev]
	if not lista then return end
	limpiar(lista)
	if #lista == 0 then
		oyentes[ev] = nil
		marco:UnregisterEvent(ev)
	end
end

function B.Evento(ev, fn)
	if type(ev) ~= "string" or fn == nil then return false end
	local lista = oyentes[ev]
	if not lista then
		if not pcall(marco.RegisterEvent, marco, ev) then return false end
		lista = {}
		oyentes[ev] = lista
	end
	for i = 1, #lista do
		if lista[i].fn == fn and lista[i].vivo then return true end
	end
	lista[#lista + 1] = { fn = fn, vivo = true }
	return true
end

function B.QuitarEvento(ev, fn)
	local lista = oyentes[ev]
	if not lista then return false end
	local tenia = false
	for i = 1, #lista do
		if lista[i].fn == fn then
			if lista[i].vivo then tenia = true end
			lista[i].vivo = false
		end
	end
	if not tenia then return false end
	if repartiendo > 0 then
		sucio = true
	else
		asentar(ev)
	end
	return true
end

-- Para el banco y las pruebas: cuántos oyentes vivos tiene `ev`.
function B.CuantosEnEvento(ev)
	local lista, n = oyentes[ev], 0
	if lista then for i = 1, #lista do if lista[i].vivo then n = n + 1 end end end
	return n
end

-- 1.9.1 (23): B.AlFinal(fn): al salir del juego, después de todos los oyentes de PLAYER_LOGOUT. Es para cerrar lo guardado
-- en su forma corta: los precios se cerraban en medio de la salida y el oyente que seguía los volvía a abrir enteros.
local finales = {}
function B.AlFinal(fn)
	if type(fn) ~= "function" then return false end
	finales[#finales + 1] = fn
	return B.Evento("PLAYER_LOGOUT", finales[1])
end

marco:SetScript("OnEvent", function(_, ev, ...)
	local lista = oyentes[ev]
	if not lista then return end
	local antes = B.AlRepartir
	-- (1.6.2: también protegidos: un error aquí cortaba el reparto de este evento entero, o dejaba
	-- `repartiendo` sin bajar y la lista sin limpiar para siempre)
	if antes then llamar(antes) end
	-- (1.9.1, 20: al entrar, lo que gastan los eventos cuenta en el cuadro: Tiempos.lua reparte lo demás)
	if (ev == "PLAYER_LOGIN" or ev == "PLAYER_ENTERING_WORLD") and B.AbrirEntrada then B.AbrirEntrada() end
	local e0 = B.EnEntrada and B.EnEntrada() and B.RelojMs() or nil
	repartiendo = repartiendo + 1
	-- (los que se agregan durante el reparto esperan al siguiente)
	local n = #lista
	local lento = B.AlLento
	local t0 = lento and reloj() or nil
	local desde, mayor = t0, 0
	-- (1.7.9, 18: la memoria que aparta cada oyente; solo con alguien sumando)
	local apartar = B.AlApartar
	local m0 = apartar and gcount("count") or nil
	for i = 1, n do
		local o = lista[i]
		if o and o.vivo and not (ev == "PLAYER_LOGOUT" and o.fn == finales[1]) then
			llamar(o.fn, ev, ...)
			if t0 then
				local t1 = reloj()
				if t1 - t0 >= LENTO then llamar(lento, ev, i, t1 - t0) end
				if t1 - t0 > mayor then mayor = t1 - t0 end
				t0 = t1
			end
			if m0 then
				local m1 = gcount("count")
				if m1 > m0 then apartar("evento", ev, i, m1 - m0) end
				m0 = m1
			end
		end
	end
	-- (1.7.1, L2: muchos oyentes cortos también hacen un tirón: el evento entero)
	if desde and t0 - desde >= 2 * LENTO and mayor < (t0 - desde) / 2 then llamar(lento, ev, "entre todos", t0 - desde) end
	if ev == "PLAYER_LOGOUT" then for i = 1, #finales do llamar(finales[i], ev, ...) end end
	repartiendo = repartiendo - 1
	if e0 and repartiendo == 0 then B.SumarCuadro(B.RelojMs() - e0, true) end
	if repartiendo == 0 and sucio then
		sucio = false
		local cuales = {}
		for e in pairs(oyentes) do cuales[#cuales + 1] = e end
		for i = 1, #cuales do asentar(cuales[i]) end
	end
end)

---------------------------------------------------------------------------
-- 1.7.9 (25): los OnEvent y OnUpdate propios, medidos como los eventos
---------------------------------------------------------------------------
-- 4 de 13 tirones de la 1.7.8 salieron sin causa: Alfa tenía 47 marcos con su propio RegisterEvent y 73 OnUpdate que
-- no pasaban por este marco ni por el reloj. N.Medir envuelve uno: si tarda B.LENTO ms o más lo dice en B.AlLento
-- (el tirón sale con «OnUpdate Nucleo/Kit/Ventanas.lua:123») y la memoria que aparta va a B.AlApartar (18).
--   N.Medir(fn, que?) -> fn    que = cómo se llama en las medidas (de fábrica, «Script archivo:línea» de quien lo
--                               envuelve). Sin nadie midiendo, solo una pregunta de más; no crea basura. Un error en fn
--                               sale como siempre (no se protege: no cambia nada de lo que hacía).
--   N.Script(marco, script, fn, que?)   marco:SetScript(script, N.Medir(fn, «script archivo:línea»))
-- tools/trampas.py --scripts falla con un SetScript("OnUpdate"/"OnEvent") propio nuevo sin medir.
local function dondeLlama(nivel, script)
	local f = rawget(_G, "debugstack")
	local s = type(f) == "function" and f(nivel, 1, 0) or nil
	local mod, archivo, linea
	if type(s) == "string" then mod, archivo, linea = s:match("(Alfa[%w_]*)[/\\]([^%]:\"\n]+%.lua)[%]\"]*:(%d+)") end
	if not mod then return tostring(script or "Script") end
	return tostring(script or "Script") .. " " .. (mod:gsub("^Alfa_", "")) .. "/" .. (archivo:gsub("\\", "/")) .. ":" .. linea
end
local function medido(fn, que)
	return function(...)
		local lento, apartar = B.AlLento, B.AlApartar
		if not (lento or apartar) then return fn(...) end
		local t0 = reloj()
		local m0 = apartar and gcount("count") or nil
		fn(...)
		local d = reloj() - t0
		if lento and d >= LENTO then llamar(lento, que, nil, d) end
		if m0 then
			local m1 = gcount("count")
			if m1 > m0 then apartar("script", que, nil, m1 - m0) end
		end
	end
end
function B.Medir(fn, que)
	if type(fn) ~= "function" then return fn end
	return medido(fn, que or dondeLlama(3))
end
function B.Script(marco, script, fn, que)
	if type(fn) ~= "function" then return marco:SetScript(script, fn) end
	return marco:SetScript(script, medido(fn, que or dondeLlama(3, script)))
end

-- 1.9.1 (27): los clics no pasaban por ningún embudo: 2 tirones de la 1.9.0 (35 y 25 ms) salieron sin causa, los dos justo
-- al tocar un botón. N.Clic(boton, fn) es boton:SetScript("OnClick", fn) medido: si tarda, el tirón dice «al tocar X» (su
-- texto: B.NombreClic lo pone Alfa_Nucleo/Medidas.lua). El nombre se busca solo si tardó: crear un botón no cuesta más.
--   N.Clic(boton, fn | nil)
function B.Clic(boton, fn)
	if type(fn) ~= "function" then return boton:SetScript("OnClick", fn) end
	return boton:SetScript("OnClick", function(self, ...)
		local lento = B.AlLento
		if not lento then return fn(self, ...) end
		local t0 = reloj()
		fn(self, ...)
		local d = reloj() - t0
		if d >= LENTO then llamar(lento, "al tocar", B.NombreClic and B.NombreClic(self) or "un botón", d) end
	end)
end

B.Publicar("Evento", "QuitarEvento", "Medir", "Script", "Clic", "AlFinal")
