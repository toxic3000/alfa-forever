-- Alfa - Enciclopedia: tus búsquedas (1.7.1). toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic: «búsquedas personalizadas». Combinas filtros (zona, calidad, nivel, qué tan seguido cae...)
-- y lo guardas con un clic; después, dos clics para repetirla. Se guardan por cuenta y sin escribir un nombre:
-- se llama como lo que busca («Los Baldíos · Poco común o mejor · Espadas»). Además hay unas ya hechas.
--
-- Una búsqueda es { tipo, texto, filtros = { clave = valor }, nombre }. «Donde estoy» se guarda así, no como la
-- zona de ese día: sirve en cualquier parte.
--
--   Bq.LISTAS (las ya hechas)   Bq.Tuyas() -> { b, ... }   Bq.Guardar(b) -> bool, motivo   Bq.Quitar(b) -> bool
--   Bq.Igual(tipo, texto, filtros) -> b tuya | nil          Bq.Vacia(texto, filtros) -> bool

local _, M = ...
local N, L = M.N, M.L
local Bq = {}
M.Busquedas = Bq

local type, tostring, pairs, ipairs = type, tostring, pairs, ipairs
local sort, concat = table.sort, table.concat

Bq.TOPE = 20

Bq.LISTAS = {
	-- 1.7.9: la banda donde estás o la última que miraste (la pone V.UsarBusqueda al abrirla)
	{ tipo = "objeto", filtros = { zona = "banda" }, porJefe = true, nombre = L["Botín por jefe"], icono = "ic-mazmorra",
		texto = "", ayuda = L["Elige la banda o mazmorra y el jefe: todo lo que suelta."] },
	{ tipo = "objeto", filtros = { zona = "aqui", orden = "probable" }, nombre = L["Lo que cae donde estoy"], icono = "ic-raros",
		texto = "", ayuda = L["Todo lo que sueltan los enemigos de tu zona o mazmorra, con su % y a quién cazar."] },
	{ tipo = "objeto", filtros = { zona = "aqui", orden = "deja" }, nombre = L["Lo que más deja donde estoy"], icono = "ic-oro",
		texto = "", ayuda = L["Lo mismo, pero primero lo que más dinero deja: lo que vale por qué tan seguido cae."] },
	{ tipo = "objeto", filtros = { origen = "suelta", usable = true, nivel = "mio", calidad = "2+", orden = "probable" },
		nombre = L["Mejoras para mi nivel"], icono = "ic-nivel", texto = "",
		ayuda = L["Equipo verde o mejor que puedes usar y que sueltan los enemigos, cerca de tu nivel."] },
	{ tipo = "pnj", filtros = { zona = "aqui" }, nombre = L["Enemigos de donde estoy"], icono = "ic-personajes",
		texto = "", ayuda = L["Las criaturas de tu zona o mazmorra, por nivel: abre una para ver todo lo que suelta."] },
	-- 1.7.9 (53): dos clics para ver lo que te queda en tu zona
	{ tipo = "mision", filtros = { zona = "aqui", paraMi = true }, nombre = L["Misiones que me quedan aquí"], icono = "ic-misiones",
		texto = "", ayuda = L["Las misiones de tu zona que todavía puedes tomar, por nivel."] },
}

local function copia(f)
	local t = {}
	for k, v in pairs(type(f) == "table" and f or {}) do if v then t[k] = v end end
	return t
end
Bq.Copia = copia

-- Lo que busca, como texto: dos búsquedas iguales dan lo mismo aunque se armaran en otro orden.
local function firma(tipo, texto, f)
	local t = {}
	for k, v in pairs(copia(f)) do t[#t + 1] = tostring(k) .. "=" .. tostring(v) end
	sort(t)
	return tostring(tipo) .. "|" .. tostring(texto or "") .. "|" .. concat(t, "|")
end

function Bq.Vacia(texto, f) return (texto or "") == "" and next(copia(f)) == nil end

function Bq.Tuyas()
	local d = N.Datos(M.ID)
	if type(d.busquedas) ~= "table" then d.busquedas = {} end
	-- (una guardada por una versión con otros tipos, o rota: fuera)
	for k = #d.busquedas, 1, -1 do
		local b = d.busquedas[k]
		if type(b) ~= "table" or not M.TIPO[b.tipo] or type(b.nombre) ~= "string" then table.remove(d.busquedas, k) end
	end
	return d.busquedas
end

function Bq.Igual(tipo, texto, f)
	local x = firma(tipo, texto, f)
	for _, b in ipairs(Bq.Tuyas()) do if firma(b.tipo, b.texto, b.filtros) == x then return b end end
	return nil
end
function Bq.EsLista(tipo, texto, f)
	local x = firma(tipo, texto, f)
	for _, b in ipairs(Bq.LISTAS) do if firma(b.tipo, b.texto, b.filtros) == x then return b end end
	return nil
end

-- -> true | false, "vacia" | "repetida" | "llena"
function Bq.Guardar(b)
	if Bq.Vacia(b.texto, b.filtros) then return false, "vacia" end
	if Bq.Igual(b.tipo, b.texto, b.filtros) then return false, "repetida" end
	local t = Bq.Tuyas()
	if #t >= Bq.TOPE then return false, "llena" end
	table.insert(t, 1, { tipo = b.tipo, texto = b.texto or "", filtros = copia(b.filtros), nombre = b.nombre })
	if M.alRecientes then M.K.Llamar(M.alRecientes) end
	return true
end

function Bq.Quitar(b)
	local x = firma(b.tipo, b.texto, b.filtros)
	local t = Bq.Tuyas()
	for k, y in ipairs(t) do
		if firma(y.tipo, y.texto, y.filtros) == x then
			table.remove(t, k)
			if M.alRecientes then M.K.Llamar(M.alRecientes) end
			return true
		end
	end
	return false
end
