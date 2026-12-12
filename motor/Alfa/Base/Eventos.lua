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

marco:SetScript("OnEvent", function(_, ev, ...)
	local lista = oyentes[ev]
	if not lista then return end
	local antes = B.AlRepartir
	-- (1.6.2: también protegidos: un error aquí cortaba el reparto de este evento entero, o dejaba
	-- `repartiendo` sin bajar y la lista sin limpiar para siempre)
	if antes then llamar(antes) end
	repartiendo = repartiendo + 1
	-- (los que se agregan durante el reparto esperan al siguiente)
	local n = #lista
	local lento = B.AlLento
	local t0 = lento and reloj() or nil
	local desde, mayor = t0, 0
	for i = 1, n do
		local o = lista[i]
		if o and o.vivo then
			llamar(o.fn, ev, ...)
			if t0 then
				local t1 = reloj()
				if t1 - t0 >= LENTO then llamar(lento, ev, i, t1 - t0) end
				if t1 - t0 > mayor then mayor = t1 - t0 end
				t0 = t1
			end
		end
	end
	-- (1.7.1, L2: muchos oyentes cortos también hacen un tirón: el evento entero)
	if desde and t0 - desde >= 2 * LENTO and mayor < (t0 - desde) / 2 then llamar(lento, ev, "entre todos", t0 - desde) end
	repartiendo = repartiendo - 1
	if repartiendo == 0 and sucio then
		sucio = false
		local cuales = {}
		for e in pairs(oyentes) do cuales[#cuales + 1] = e end
		for i = 1, #cuales do asentar(cuales[i]) end
	end
end)

B.Publicar("Evento", "QuitarEvento")
