-- Alfa - Base: los mensajes entre las partes de Alfa (1.4.7). toxic3000 / La Jauría. GPL-3.0.
--
--   N.Escuchar(msg, fn) -> h    fn(...) en cada N.Emitir(msg, ...)
--   N.Soltar(h)                 deja de escuchar (h: lo que dio N.Escuchar)
--   N.Emitir(msg, ...)
--   N.Desviar(msg, fn)          fn(...) -> true atiende `msg` antes que los
--                               oyentes (una ventana de Alfa que reemplaza otra)
--   N.PonerPuerta(fn)           fn(msg) -> true detiene un mensaje que abre una
--                               ventana (SHOW_*, TOGGLE_*; nunca SHOW_WELCOME)
--
-- Es el mismo bus que el del motor (el puente le da ns.On/Off/Fire): SETTING_CHANGED,
-- SHOW_OPTIONS, TOGGLE_FRAME, GUIDE_SHOWN, ALFA_* llegan igual a todos. Soltar
-- durante un reparto solo marca; se limpia al terminar el de más afuera.

local B = AlfaBase
local llamar = B.LlamarProtegido
local pcall, type = pcall, type

local oyentes = {} -- msg -> { h, ... }; h = { msg = msg, fn = fn, live = true }
local repartiendo, sucio = 0, false
local silencio = 0

local function limpiar(lista)
	if not lista then return end
	local j = 0
	for i = 1, #lista do
		local h = lista[i]
		if h.live then
			j = j + 1
			lista[j] = h
		end
	end
	for i = #lista, j + 1, -1 do lista[i] = nil end
end

function B.Escuchar(msg, fn)
	local lista = oyentes[msg]
	if not lista then
		lista = {}
		oyentes[msg] = lista
	end
	local h = { msg = msg, fn = fn, live = true }
	lista[#lista + 1] = h
	return h
end

function B.Soltar(h)
	if type(h) ~= "table" or not h.live then return end
	h.live = false
	if repartiendo > 0 then
		sucio = true
	else
		limpiar(oyentes[h.msg])
	end
end

-- Los desvíos: el mismo objeto que el motor llama ns.DesviosDeMensajes.
B.Desvios = {}
function B.Desviar(msg, fn) B.Desvios[msg] = fn end

local puerta
function B.PonerPuerta(fn) puerta = type(fn) == "function" and fn or nil end

local function cerrada(msg)
	if not puerta or type(msg) ~= "string" or msg == "SHOW_WELCOME" then return false end
	if not (msg:find("^SHOW_") or msg:find("^TOGGLE_")) then return false end
	local ok, si = pcall(puerta, msg)
	return ok and si == true
end

function B.Emitir(msg, ...)
	if silencio > 0 or cerrada(msg) then return end
	local antes = B.AlRepartir
	if antes then antes() end
	local desvio = B.Desvios[msg]
	if desvio and desvio(...) then return end
	local lista = oyentes[msg]
	if not lista then return end
	repartiendo = repartiendo + 1
	for i = 1, #lista do
		local h = lista[i]
		if h.live then llamar(h.fn, ...) end
	end
	repartiendo = repartiendo - 1
	if repartiendo == 0 and sucio then
		sucio = false
		for _, l in pairs(oyentes) do limpiar(l) end
	end
end

-- fn() sin que salga ningún mensaje (el puente: el estado oculto que se lee
-- al cargar, que antes se ponía sin avisar a nadie).
function B.EnSilencio(fn, ...)
	silencio = silencio + 1
	local ok, err = pcall(fn, ...)
	silencio = silencio - 1
	if not ok then B.Error(err) end
end

-- Para el banco y las pruebas: cuántos oyentes vivos tiene `msg`.
function B.CuantosEnMensaje(msg)
	local lista, n = oyentes[msg], 0
	if lista then for i = 1, #lista do if lista[i].live then n = n + 1 end end end
	return n
end

B.Publicar("Escuchar", "Soltar", "Emitir", "Desviar", "PonerPuerta")
