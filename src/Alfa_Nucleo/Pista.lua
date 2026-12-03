-- Alfa - Núcleo: las pistas de los gestos (1.5.7, P6). toxic3000 / La Jauría. GPL-3.0.
--
-- Hay gestos útiles que solo se descubrían leyendo Ajustes: Alt+clic en el
-- comerciante compra una pila, Mayús al hablar con él no vende lo gris, y
-- Alt+clic derecho pone el candado a un objeto. Una pista es una línea tenue
-- en lo que ya se ve (el globo de un objeto, la línea de «Vendí…»), las
-- primeras pocas veces, sin ventanas ni avisos nuevos. Al usar el gesto, su
-- pista ya no sale (ya lo sabes).
--
--   N.Pista(clave, max, ocasion) -> bool   ¿va la pista? Cuenta una vez por
--                     ocasión (una visita al comerciante, una apertura de bolsas:
--                     sin ocasión, cada llamada cuenta) hasta `max` ocasiones.
--   N.PistaAprendida(clave)               ya usaste el gesto: su pista no sale más
--   N.PistaVeces(clave) -> veces          (para las pruebas y /alfa ayuda)
--   N.OlvidarPistas()                     vuelven a salir todas
-- Lo contado vive en AlfaNucleoDB.pistas (toda la cuenta: un gesto aprendido
-- con un personaje se sabe con todos).

local _, N = ...

local type, tonumber, rawget = type, tonumber, rawget

local APRENDIDA = 1000
local ocasiones = {} -- clave -> la última ocasión contada (en memoria)

local function tabla()
	local db = rawget(_G, "AlfaNucleoDB")
	if type(db) ~= "table" then
		db = {}
		AlfaNucleoDB = db
	end
	local p = db.pistas
	if type(p) ~= "table" then
		p = {}
		db.pistas = p
	end
	return p
end

function N.PistaVeces(clave)
	local p = tabla()
	return tonumber(p[clave]) or 0
end

function N.Pista(clave, max, ocasion)
	if type(clave) ~= "string" then return false end
	max = tonumber(max) or 1
	if N.Oculto and N.Oculto() then return false end
	local p = tabla()
	local n = tonumber(p[clave]) or 0
	if ocasion ~= nil and ocasiones[clave] == ocasion then return n <= max end
	if n >= max then return false end
	p[clave] = n + 1
	ocasiones[clave] = ocasion
	return true
end

function N.PistaAprendida(clave)
	if type(clave) ~= "string" then return end
	tabla()[clave] = APRENDIDA
end

function N.OlvidarPistas()
	local db = rawget(_G, "AlfaNucleoDB")
	if type(db) == "table" then db.pistas = nil end
	for k in pairs(ocasiones) do ocasiones[k] = nil end
end
