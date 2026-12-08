-- Alfa - el buscador de ajustes de la ventana de Alfa (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0 (oleada 3, A): escrito de cero para Alfa. Lo usa UI/Options.lua: cada
-- ajuste se vuelve una lista de palabras con su peso (nombre, palabras
-- escondidas, clave, lugar, descripción) y cada búsqueda una lista de palabras
-- con lo que vale cada parecido:
--   4 la palabra entera, 3 su comienzo, 2 a un error de dedo, 1 dentro de otra.
-- Un error de dedo: una letra cambiada, de más, de menos o dos vecinas al revés
-- (dos errores desde 8 letras); «dentro de otra» pide 4 letras (o una letra que
-- no es ASCII, como el chino). Las palabras de relleno («cómo», «quitar»,
-- «the»...) suman pero no hacen falta. Un sinónimo vale el 85 %.
--
--   AlfaBase.BuscarAjustes = Ba
--   Ba.Plegar(texto) -> minúsculas, sin acentos (é -> e, ß -> ss), cirílico en minúscula
--   Ba.Consulta(texto) -> consulta | nil (sin palabras)
--   Ba.Palabras(fuentes) -> palabras: fuentes = { { texto, campo, unir }, ... }
--   Ba.Puntaje(consulta, palabras) -> número (0: le falta una palabra que importa)
--   Ba.BonoLugar(consulta, texto, ...) -> 40 si todas las que importan están ahí
--   Ba.Cercania(consulta, palabras) -> número, para «¿Quisiste decir…?»
--   Ba.CAMPO = { NOMBRE, CLAVE, TERMINOS, LUGAR, AYUDA }, Ba.SINONIMOS

local B = AlfaBase
local byte, find, gsub, lower, gmatch = string.byte, string.find, string.gsub, string.lower, string.gmatch
local floor, type, ipairs = math.floor, type, ipairs

local Ba = {}
B.BuscarAjustes = Ba

local CAMPO = { NOMBRE = 1, CLAVE = 2, TERMINOS = 3, LUGAR = 4, AYUDA = 5 }
Ba.CAMPO = CAMPO
-- Lo que vale cada parecido (dentro, error de dedo, comienzo, entera) en cada
-- campo. El lugar (página, pestaña, sección) pesa más que las palabras
-- escondidas, y la descripción lo menos.
local VALOR = {
	[CAMPO.NOMBRE] = { 12, 30, 80, 100 },
	[CAMPO.CLAVE] = { 10, 25, 65, 75 },
	[CAMPO.TERMINOS] = { 10, 25, 60, 70 },
	[CAMPO.LUGAR] = { 10, 25, 70, 85 },
	[CAMPO.AYUDA] = { 3, 0, 20, 25 },
}
Ba.VALOR = VALOR
-- Dos palabras seguidas de la búsqueda que son una de las juntas del ajuste.
local JUNTAS = { [1] = 0, [2] = 10, [3] = 20, [4] = 40 }

---------------------------------------------------------------------------
-- Plegar: sin mayúsculas ni acentos
---------------------------------------------------------------------------
local PLIEGUE = {}
do
	-- Latín-1 (bytes 195 128-191): mayúsculas y minúsculas con acento.
	local LATIN = "aaaaaa\0c" .. "eeeeiiii" .. "dnooooo\0" .. "ouuuuyts" -- 128-159 (\0: va aparte)
	local ESPECIALES = { [134] = "ae", [158] = "th", [159] = "ss", [166] = "ae", [190] = "th", [151] = false, [183] = false }
	for b = 128, 191 do
		local k = (b - 128) % 32
		local letra = ESPECIALES[b]
		if letra == nil then letra = LATIN:sub(k + 1, k + 1) end
		if b == 191 then letra = "y" end
		if b == 157 or b == 189 then letra = "y" end
		if letra and letra ~= "\0" then PLIEGUE[string.char(195, b)] = letra end
	end
	PLIEGUE["\197\146"], PLIEGUE["\197\147"] = "oe", "oe"
	-- Cirílico: А-П (208 144-159) -> а-п (208 176-191); Р-Я (208 160-175) -> р-я (209 128-143); Ё -> ё.
	for b = 144, 175 do
		PLIEGUE[string.char(208, b)] = b < 160 and string.char(208, b + 32) or string.char(209, b - 32)
	end
	PLIEGUE["\208\129"] = "\209\145"
end
function Ba.Plegar(s)
	return (gsub(lower(s), "[\195\197\208][\128-\191]", PLIEGUE))
end
local plegar = Ba.Plegar

-- Cómo se escriben en las etiquetas (inglés británico de las ayudas viejas).
local ORTOGRAFIA = { color = "colour", colors = "colours", gray = "grey", meter = "metre", meters = "metres",
	center = "centre", behavior = "behaviour", favorite = "favourite", coords = "coordinates" }
local function normal(w) return ORTOGRAFIA[w] or w end

-- Las palabras de una pregunta que no hacen falta para encontrar.
local RELLENO = {}
for w in gmatch("a an the of to in on at and or for my me i is it how do can turn off enable disable toggle set setting settings option options where want"
	.. " de la el los las un una unos unas mi mis al del en con por para y o que como donde quiero", "%S+") do
	RELLENO[w] = true
end

-- Sinónimos (Alfa 1.4.0): una palabra vale también por sus parecidas.
local SINONIMOS = {}
for _, g in ipairs({
	"teclas tecla atajo atajos keybind keybinds binding hotkey shortcut",
	"letra letras fuente font texto tipografia",
	"color colour colores acento tema",
	"tema estilo skin theme apariencia look",
	"tamano escala scale size grande zoom",
	"sonido sonidos audio aullido sound ruido volumen",
	"flecha arrow navegacion brujula",
	"mapa map minimapa minimap",
	"bolsas bags inventario mochila bolsa",
	"oro gold dinero plata money",
	"mision misiones quest quests",
	"guia guias guide ruta rutas route",
	"esconder ocultar hide quitar invisible",
	"avisos aviso alertas notificaciones alerts notifications campanita",
	"lya loba perrita mascota companera",
	"bando faccion faction horda alianza horde alliance",
	"daltonico daltonismo colorblind",
	"contraste contrast accesibilidad accessibility leer",
	"ventana ventanas window pantalla",
	"pesca pescar fishing pez peces",
	"chat mensajes chats",
	"restablecer reset reiniciar fabrica defaults",
	"idioma lenguaje language traduccion",
	"talentos talents builds",
	"curacion curar heal healing sanar",
	"recoleccion recolectar minar mineria herboristeria gathering",
	-- 1.5.6: la pestaña «Mercaderes» de Comodidades se fue; quien la busca llega a
	-- «Comerciantes y bolsas».
	"comerciantes comerciante mercaderes mercader vendedores vendedor vendors merchants",
}) do
	local grupo = {}
	for w in gmatch(g, "%S+") do grupo[#grupo + 1] = w end
	for _, w in ipairs(grupo) do
		local otras = SINONIMOS[w] or {}
		for _, x in ipairs(grupo) do
			if x ~= w then otras[#otras + 1] = x end
		end
		SINONIMOS[w] = otras
	end
end
Ba.SINONIMOS = SINONIMOS

---------------------------------------------------------------------------
-- Errores de dedo: cuántas ediciones hay entre dos palabras (una letra
-- cambiada, de más o de menos, o dos vecinas al revés), con un tope: pasado
-- el tope, deja de contar y da tope + 1.
---------------------------------------------------------------------------
local fila2, fila1, fila0, letrasB = {}, {}, {}, {}
local function ediciones(letrasA, largoA, b, tope)
	local largoB = #b
	local dif = largoB - largoA
	if dif > tope or -dif > tope then return tope + 1 end
	for j = 1, largoB do letrasB[j] = byte(b, j) end
	-- fila0: dos filas atrás, fila1: la de atrás, fila2: la de ahora
	local antes2, antes1, ahora = fila0, fila1, fila2
	for j = 0, largoB do antes1[j] = j end
	for i = 1, largoA do
		local a = letrasA[i]
		ahora[0] = i
		local menor = i
		for j = 1, largoB do
			local bj = letrasB[j]
			local costo = antes1[j - 1] + ((a == bj) and 0 or 1)
			local borrar, poner = antes1[j] + 1, ahora[j - 1] + 1
			if borrar < costo then costo = borrar end
			if poner < costo then costo = poner end
			if i > 1 and j > 1 and a == letrasB[j - 1] and letrasA[i - 1] == bj then
				local cruzar = antes2[j - 2] + 1
				if cruzar < costo then costo = cruzar end
			end
			ahora[j] = costo
			if costo < menor then menor = costo end
		end
		if menor > tope then return tope + 1 end
		antes2, antes1, ahora = antes1, ahora, antes2
	end
	return antes1[largoB]
end
Ba.Ediciones = ediciones

---------------------------------------------------------------------------
-- Una palabra buscada: lo que ya se sabe de cada palabra con que se midió
-- (se guarda entre teclas: al escribir solo cambia la última).
---------------------------------------------------------------------------
local Palabra = {}
Palabra.__index = Palabra
local guardadas, cuantas = {}, 0
local function palabra(w)
	local p = guardadas[w]
	if p then return p end
	if cuantas >= 64 then guardadas, cuantas = {}, 0 end
	local letras = { byte(w, 1, -1) }
	p = setmetatable({ texto = w, letras = letras, largo = #w, tope = (#w >= 8) and 2 or 1,
		noAscii = find(w, "[\128-\255]") ~= nil, vistas = {} }, Palabra)
	guardadas[w], cuantas = p, cuantas + 1
	return p
end

-- 4 entera, 3 su comienzo, 2 a un error de dedo, 1 dentro de otra, 0 nada.
function Palabra:Parecido(t)
	local v = self.vistas[t]
	if v then return v end
	local q, n = self.texto, self.largo
	if t == q then
		v = 4
	elseif #t > n and t:sub(1, n) == q then
		v = 3
	elseif n >= 4 and ediciones(self.letras, n, t, self.tope) <= self.tope then
		v = 2
	elseif (n >= 4 or self.noAscii) and find(t, q, 1, true) then
		v = 1
	else
		v = 0
	end
	self.vistas[t] = v
	return v
end

---------------------------------------------------------------------------
-- La consulta y las palabras de un ajuste
---------------------------------------------------------------------------
-- -> { n, palabras = { Palabra }, relleno = { bool }, juntas = { Palabra|false }, sinonimos = { {Palabra}|false } }
function Ba.Consulta(texto)
	local c = { palabras = {}, relleno = {}, juntas = {}, sinonimos = {}, n = 0 }
	local importan, anterior = 0, nil
	for w in gmatch(plegar(texto or ""), "[%w\128-\255]+") do
		w = normal(w)
		local i = c.n + 1
		c.n = i
		c.palabras[i] = palabra(w)
		c.relleno[i] = RELLENO[w] or false
		c.juntas[i] = anterior and palabra(anterior .. w) or false
		local otras = SINONIMOS[w]
		if otras then
			local l = {}
			for k = 1, #otras do l[k] = palabra(otras[k]) end
			c.sinonimos[i] = l
		else
			c.sinonimos[i] = false
		end
		if not RELLENO[w] then importan = importan + 1 end
		anterior = w
	end
	if c.n == 0 then return nil end
	-- Si todo es relleno, todo importa.
	if importan == 0 then for i = 1, c.n do c.relleno[i] = false end end
	return c
end

-- fuentes = { { texto, campo, unir }, ... } -> { palabras = {...}, campos = {...} }
-- Con unir, cada palabra también va pegada a la de antes («auto loot» -> «autoloot»).
function Ba.Palabras(fuentes)
	local ws, cs = {}, {}
	for _, f in ipairs(fuentes) do
		local texto, campo, unir = f[1], f[2], f[3]
		if type(texto) == "string" and texto ~= "" then
			local anterior
			for w in gmatch(plegar(texto), "[%w\128-\255]+") do
				w = normal(w)
				ws[#ws + 1], cs[#cs + 1] = w, campo
				if unir and anterior then ws[#ws + 1], cs[#cs + 1] = anterior .. w, campo end
				anterior = w
			end
		end
	end
	return { palabras = ws, campos = cs }
end

function Ba.Puntaje(c, pal)
	local ws, cs = pal.palabras, pal.campos
	local total = 0
	for i = 1, c.n do
		local q, relleno, junta, otras = c.palabras[i], c.relleno[i], c.juntas[i], c.sinonimos[i]
		local mejor, frase = 0, 0
		for j = 1, #ws do
			local w, valores = ws[j], VALOR[cs[j]]
			local k = q:Parecido(w)
			if k == 4 or (k > 0 and not relleno) then
				if valores[k] > mejor then mejor = valores[k] end
			end
			if otras and not relleno then
				for _, s in ipairs(otras) do
					local ks = s:Parecido(w)
					if ks >= 3 then
						local v = floor(valores[ks] * 0.85)
						if v > mejor then mejor = v end
					end
				end
			end
			if junta and cs[j] ~= CAMPO.AYUDA then
				local v = JUNTAS[junta:Parecido(w)] or 0
				if v > frase then frase = v end
			end
		end
		if mejor == 0 and not relleno then return 0 end
		total = total + mejor + frase
	end
	return total
end

-- Que la página o la pestaña se llamen como lo buscado suma al grupo.
function Ba.BonoLugar(c, ...)
	local ws = {}
	for k = 1, select("#", ...) do
		local t = select(k, ...)
		if type(t) == "string" then
			for w in gmatch(plegar(t), "[%w\128-\255]+") do ws[#ws + 1] = normal(w) end
		end
	end
	local alguna = false
	for i = 1, c.n do
		if not c.relleno[i] then
			local esta = false
			for j = 1, #ws do
				if c.palabras[i]:Parecido(ws[j]) >= 3 then esta = true break end
			end
			if not esta then return 0 end
			alguna = true
		end
	end
	return alguna and 40 or 0
end

-- «¿Quisiste decir…?»: como un puntaje, pero una palabra que queda más lejos
-- que un error de dedo vale por lo cerca que queda (la descripción no cuenta).
function Ba.Cercania(c, pal)
	local ws, cs = pal.palabras, pal.campos
	local total = 0
	for i = 1, c.n do
		local q = c.palabras[i]
		if not c.relleno[i] and q.largo >= 3 then
			local tope = math.max(1, floor(q.largo / 2))
			local mejor = 0
			for j = 1, #ws do
				if cs[j] ~= CAMPO.AYUDA then
					local k, v = q:Parecido(ws[j]), 0
					if k >= 2 then
						v = VALOR[cs[j]][k]
					else
						local d = ediciones(q.letras, q.largo, ws[j], tope)
						if d <= tope then v = 10 - floor(10 * d / (tope + 1)) end
					end
					if v > mejor then mejor = v end
				end
			end
			total = total + mejor
		end
	end
	return total
end
