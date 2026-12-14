-- Alfa - Enciclopedia: qué objetos son de prueba y qué se sabe de los que «fuentes» no dice (1.7.2, puntos 28 y 29).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Los datos de Alfa traen 17 718 objetos; 4 500 no tienen quién los suelte, venda, dé ni fabrique. Son tres cosas:
--   * de prueba: el juego los trae dentro y nadie los da (ObjetosPrueba.lua, solo números). No salen en las listas,
--     la búsqueda ni las cuentas; abiertos por enlace o por número, su ficha funciona y lo dice;
--   * con otra forma de conseguirse que «fuentes» no guarda: al aceptar una misión, por correo, al usar otro objeto,
--     la magia de una clase, desencantar, desollar, robar… (OtrasFormas.lua);
--   * los que Alfa de verdad no sabe de dónde salen: se dice, y que se apuntan solos al saquearlos o al verlos con un
--     comerciante (es lo que hace Alfa_Nucleo/Aprende.lua: Ap.AlBotin y Ap.AlComerciante; nada más se promete).
-- Lo que viste en el juego gana siempre: un objeto que alguien soltó o vendió es real y se sabe de dónde sale.
--
--   M.DePrueba(id) -> bool
--   M.OtrasFormas(id) -> { { forma = "m", quien = { ids } }, ... } | nil
--   M.SabidoAparte(id) -> bool       sin «fuentes», ¿se sabe de otra forma o lo viste en el juego?
--   M.FilasOtras(id) -> filas, etiquetas   las de la ficha ({ texto, tono, icono })
--   M.EtiquetaOtra(id) -> texto, icono     la corta, para la fila de la lista
--   M.FilaNoSabe(id) -> fila               la de «Cómo se consigue» cuando no se sabe
--   M.SoltarSabido()                       suelta lo armado (Cat.Soltar)

local ADDON, M = ...
local N, L = M.N, M.L

local type, tonumber, ipairs, pairs, rawget = type, tonumber, ipairs, pairs, rawget
local gmatch, concat = string.gmatch, table.concat

---------------------------------------------------------------------------
-- Lo que se vio en el juego (Aprende.lua)
---------------------------------------------------------------------------
local function loVio(id)
	local Ap = N.Aprende
	if type(Ap) ~= "table" then return false end
	local inv = Ap.BotinPorObjeto and Ap.BotinPorObjeto()
	for _, x in pairs(type(inv) == "table" and inv[id] or {}) do
		-- (solo: lo dijo una sola persona y las bases no lo traen: todavía no se enseña)
		if type(x) == "table" and not x.solo then return true end
	end
	local v = Ap.VendedoresDe and Ap.VendedoresDe(id)
	return type(v) == "table" and v[1] ~= nil
end
local function visto(id)
	local ok, si = N.Intentar("enciclopedia.visto", loVio, id)
	return ok and si or false
end

---------------------------------------------------------------------------
-- Los de prueba
---------------------------------------------------------------------------
local prueba   -- id -> true
-- id -> true (lo viste en el juego: es real) | false (de prueba). Una vez por sesión y por objeto:
-- las filas no se mueven.
-- 1.7.8 (23): antes se preguntaba por TODOS los de prueba la primera vez que alguien preguntaba
-- por uno (en medio del catálogo de objetos: 9 ms de un solo paso en el banco; en el juego, el paso
-- de fondo de 39,4 ms de Alfa_Enciclopedia). Ahora se pregunta por cada uno cuando llega su fila,
-- y el catálogo ya corta solo entre filas (M.Sigue).
local reales = {}
local function armarPrueba()
	prueba = {}
	local id = 0
	-- (en tramos: lo que se suma al anterior y, tras el «+», cuántos más seguidos)
	for salto, mas in gmatch(M.OBJETOS_PRUEBA or "", "(%d+)%+?(%d*)") do
		id = id + tonumber(salto)
		prueba[id] = true
		for _ = 1, tonumber(mas) or 0 do
			id = id + 1
			prueba[id] = true
		end
	end
end
function M.DePrueba(id)
	if not prueba then armarPrueba() end
	if prueba[id] ~= true then return false end
	local r = reales[id]
	if r == nil then
		r = visto(id) and true or false
		reales[id] = r
	end
	return not r
end

---------------------------------------------------------------------------
-- Las otras formas
---------------------------------------------------------------------------
local ORDEN = { "m", "c", "v", "h", "u", "d", "p", "s", "r", "g", "f", "i" }
local otras -- id -> "m735;u4702,4703;"
local function armarOtras()
	otras = {}
	for _, forma in ipairs(ORDEN) do
		for id, quien in gmatch((M.OTRAS_FORMAS or {})[forma] or "", "(%d+):?([%d,]*)") do
			id = tonumber(id)
			otras[id] = (otras[id] or "") .. forma .. quien .. ";"
		end
	end
end
function M.OtrasFormas(id)
	if not otras then armarOtras() end
	local s = otras[id]
	if not s then return nil end
	local out = {}
	for forma, quien in gmatch(s, "(%a)([%d,]*);") do
		local l = {}
		for q in gmatch(quien, "%d+") do l[#l + 1] = tonumber(q) end
		out[#out + 1] = { forma = forma, quien = l }
	end
	return out
end

function M.SabidoAparte(id)
	if not otras then armarOtras() end
	-- (las recompensas del Legado: Coleccion.lua dice cómo se ganan)
	return otras[id] ~= nil or (M.Col and M.Col.LEGADO[id]) or visto(id)
end

function M.SoltarSabido() prueba, otras = nil, nil end

---------------------------------------------------------------------------
-- Cómo se dicen
--   cat: la categoría de «Cómo se consigue» a la que entra (Origen.lua); "otra": las que no tenían una
---------------------------------------------------------------------------
local CLASE = { [8] = "MAGE", [9] = "WARLOCK" }
local FORMA = {
	m = { cat = "mision", kind = "quest", texto = L["Te lo dan al aceptar una misión"], ic = "ic-misiones", tono = "oro" },
	c = { cat = "mision", kind = "quest", texto = L["Llega por correo después de una misión"], solo = L["Llega por correo"], ic = "ic-misiones", tono = "oro" },
	v = { cat = "vendedor", kind = "npc", texto = L["Lo vende un PNJ que pide algo antes, como un rango"], ic = "ic-comercio", tono = "acento" },
	h = { cat = "otra", texto = L["Lo hace una clase con su magia"], corto = L["Con magia"], ic = "ic-talentos", tono = "acento" },
	u = { cat = "otra", kind = "item", texto = L["Sale al usar otro objeto"], corto = L["Al usar otro objeto"], ic = "ic-bolsas", tono = "acento" },
	d = { cat = "otra", texto = L["Sale al desencantar equipo"], corto = L["Al desencantar"], detalle = L["Lo hace un encantador."], ic = "ic-oficios", tono = "acento" },
	p = { cat = "otra", kind = "npc", texto = L["Sale al desollar"], corto = L["Al desollar"], ic = "ic-recoleccion", tono = "exito" },
	s = { cat = "suelta", kind = "npc", texto = L["Lo sueltan muy pocas veces"], ic = "ic-personajes", tono = "raro" },
	r = { cat = "otra", kind = "npc", texto = L["Se roba del bolsillo"], corto = L["Robándolo"], detalle = L["Lo hace un pícaro."], ic = "ic-personajes", tono = "neutro" },
	g = { cat = "mundo", kind = "object", texto = L["En cofres u objetos del mundo, muy pocas veces"], ic = "ic-mundo", tono = "neutro" },
	f = { cat = "pesca", texto = L["Se pesca muy pocas veces"], ic = "ic-pesca", tono = "acento" },
	i = { cat = "otra", texto = L["Lo trae un personaje nuevo"], corto = L["Lo traes al empezar"], ic = "ic-personajes", tono = "neutro" },
}
M.FORMA = FORMA

-- Cómo se llama cada quien de una forma (los nombres los da el juego).
local function nombreDe(forma, id)
	if forma == "h" then return CLASE[id] and M.NombreClase(CLASE[id]) or nil end
	if forma == "f" then
		local D = rawget(_G, "AlfaDatos")
		return type(D) == "table" and D.Nombre and D.Nombre("area", id) or nil
	end
	local kind = FORMA[forma].kind
	return kind and M.Nombre(kind, id) or nil
end

local JUNTOS = 4 -- de cuántos se dice el nombre en una sola fila
function M.FilasOtras(id)
	local lista = M.OtrasFormas(id)
	if not lista then return nil end
	local filas, etiquetas = {}, {}
	for _, o in ipairs(lista) do
		local F = FORMA[o.forma]
		local icono = { ic = F.ic, tono = F.tono }
		if F.corto then etiquetas[#etiquetas + 1] = { F.corto, F.tono, F.ic } end
		if (F.kind == "quest" or F.kind == "item") and o.quien[1] then
			-- Cada misión u objeto en su fila: se abre con un clic.
			for k, q in ipairs(o.quien) do
				if k > JUNTOS then break end
				local ic = icono
				if F.kind == "item" then
					local rec = M.Base.Item(q)
					ic = { objeto = q, calidad = rec and rec.quality }
				end
				filas[#filas + 1] = { icono = ic, titulo = F.texto, texto = M.Nombre(F.kind, q), ir = { kind = F.kind, id = q } }
			end
		else
			local nombres, dicho = {}, {}
			for _, q in ipairs(o.quien) do
				local s = nombreDe(o.forma, q)
				if s and not dicho[s] and #nombres < JUNTOS then dicho[s] = true nombres[#nombres + 1] = s end
			end
			filas[#filas + 1] = { icono = icono, titulo = not o.quien[1] and F.solo or F.texto,
				texto = #nombres > 0 and concat(nombres, ", ") or F.detalle,
				ir = F.kind and o.quien[1] and { kind = F.kind, id = o.quien[1] } or nil }
		end
	end
	return filas, etiquetas
end

-- La primera forma que no entra en una categoría de siempre: para la fila de la lista.
function M.EtiquetaOtra(id)
	for _, o in ipairs(M.OtrasFormas(id) or {}) do
		local F = FORMA[o.forma]
		if F.corto then return F.corto, F.ic, F.tono end
	end
	return nil
end

function M.FilaNoSabe(id)
	if M.DePrueba(id) then
		return { icono = { ic = "ic-info", tono = "neutro" }, titulo = L["El juego lo trae dentro, pero nadie lo da."],
			texto = L["Es un objeto de prueba: por eso no sale en la lista."] }
	end
	return { icono = { ic = "ic-info", tono = "neutro" }, titulo = L["Alfa todavía no sabe de dónde sale."],
		texto = L["Si lo saqueas o lo ves con un comerciante, lo apunta solo."] }
end
