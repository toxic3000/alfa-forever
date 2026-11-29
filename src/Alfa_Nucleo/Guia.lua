-- Alfa - Núcleo: la guía que sigues, leída del motor de guías propio (1.5.0).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Una sola puerta para los módulos que solo LEEN tu guía (Hoy, Lya, La Jauría,
-- Bienvenida, el Núcleo): así ninguno toca el motor de guías por dentro. Lee
-- AlfaGuia (src/Alfa_Rutas/Motor*.lua, el motor propio de la 1.5.0); sin él
-- (Rutas apagado, o antes de cargar) todo da nil / 0 / false y nadie truena.
--
--   N.Guia.Actual() -> { id, titulo } | nil          la guía que sigues
--   N.Guia.Indice() -> i | nil                       el paso en el que vas
--   N.Guia.PasoVivo() -> i, paso | nil               el paso vivo (el que la flecha sigue)
--   N.Guia.Vista(i) -> paso | nil                    un paso:
--       { texto, tipo, metas = { { tipo, texto, estado, plegada } }, actual }
--       (estado: "abierta" | "hecha" | "omitida"; actual: la meta de ahora, índice de metas)
--   N.Guia.Avance() -> hechos, total                 (0, 0 sin guía)
--   N.Guia.QuiereMision(qid, verbo) -> bool          si tu guía toma esa misión de aquí en adelante ("aceptar" | "entregar" | nil)
--   N.Guia.Hay() -> bool                             hay motor de guías y una guía abierta
--   N.Guia.Lista() -> { { id, titulo, min, max, zona } }   las guías para subir que te sirven
--
-- Nunca escribe nada: abrir, omitir o cambiar de guía es de Rutas (AlfaRuta).

local _, N = ...

local type, pcall, rawget, tonumber, tostring, ipairs = type, pcall, rawget, tonumber, tostring, ipairs
local unpack = unpack or table.unpack

local G = {}
N.Guia = G

local function motor()
	local AG = rawget(_G, "AlfaGuia")
	return type(AG) == "table" and AG or nil
end
G.Motor = motor

-- Llama AlfaGuia[nombre](...) sin tronar: -> sus valores, o nada.
local function llamar(nombre, ...)
	local AG = motor()
	local fn = AG and AG[nombre]
	if type(fn) ~= "function" then return nil end
	local r = { pcall(fn, ...) }
	if not r[1] then return nil end
	return unpack(r, 2, #r)
end

local function texto(v)
	if type(v) ~= "string" or (N.Secreto and N.Secreto(v)) or v == "" then return nil end
	return v
end

function G.Actual()
	local g = llamar("Actual")
	if type(g) ~= "table" then return nil end
	local id = g.id
	if type(id) ~= "string" and type(id) ~= "number" then return nil end
	return { id = tostring(id), titulo = texto(g.titulo) or tostring(id) }
end

function G.Hay() return G.Actual() ~= nil end

function G.Indice()
	return tonumber((llamar("Indice")))
end

function G.PasoVivo()
	local i, paso = llamar("PasoVivo")
	i = tonumber(i)
	if not i then return nil end
	return i, type(paso) == "table" and paso or nil
end

function G.Vista(i)
	if type(i) ~= "number" then return nil end
	local v = llamar("Vista", i)
	return type(v) == "table" and v or nil
end

function G.Avance()
	local hechos, total = llamar("Avance")
	hechos, total = tonumber(hechos) or 0, tonumber(total) or 0
	if total < 0 then total = 0 end
	if hechos > total then hechos = total end
	return hechos, total
end

-- verbo: "aceptar" | "entregar" | nil (cualquiera)
function G.QuiereMision(qid, verbo)
	qid = tonumber(qid)
	if not qid then return false end
	return llamar("QuiereMision", qid, verbo) == true
end

-- El texto de una meta o de un paso (lo que dice, sin nada vacío).
function G.Texto(x)
	return type(x) == "table" and texto(x.texto) or nil
end

-- Las guías para subir de nivel que te sirven (de tu facción, raza y clase).
--   N.Guia.Lista() -> { { id, titulo, min, max, zona }, ... }
-- (de AlfaGuia.Lista({ categoria = "nivel", paraMi = true }): sus fichas traen
-- desde/hasta; zona es un uiMapID: su nombre lo da el juego)
function G.Lista()
	local l = llamar("Lista", { categoria = "nivel", paraMi = true })
	if type(l) ~= "table" then return {} end
	local out = {}
	for _, g in ipairs(l) do
		local mn = type(g) == "table" and tonumber(g.desde)
		if mn and g.id ~= nil and (g.categoria == nil or g.categoria == "nivel") then
			local mx = tonumber(g.hasta) or mn
			local zona = tonumber(g.zona)
			local nombreZona = zona and N.Cliente and N.Cliente.NombreMapa and N.Cliente.NombreMapa(zona) or nil
			out[#out + 1] = { id = tostring(g.id), titulo = texto(g.titulo) or tostring(g.id), min = mn, max = mx > mn and mx or mn,
				zona = texto(nombreZona) }
		end
	end
	return out
end
