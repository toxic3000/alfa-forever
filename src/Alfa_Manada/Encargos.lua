-- Alfa - La Jauría: el tablón de encargos, «¿quién me hace esto?» (1.4.3).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Necesitas una capa, unas botas o un frasco y no sabes quién de tu hermandad
-- los fabrica. Escribes qué buscas (o pegas su enlace) y pulsas «Preguntar»: a
-- los lobos de tu hermandad con Alfa les llega tu encargo. El Alfa de quien
-- tiene la receta (de las que guardó Comercio al abrir su ventana de oficio, de
-- ese personaje o de otro suyo del mismo reino) te contesta por susurro oculto
-- y en La Jauría ves «Beto sabe hacerlo» con «Susurrar». A quien sabe hacerlo
-- le sale una tarjeta con tu encargo («Te lo hago»: abre el cuadro del chat con
-- tu nombre; lo que le escriba lo envía él). Nada sale al chat solo.
-- Solo responde lo que coincide con lo que se pregunta (hasta TOPE recetas),
-- nunca la lista entera.
--
-- Mensajes (Red.lua, prefijo AlfaManada; 1e es nuevo en la 1.4.3):
--   1e|?|<consulta>|<texto o i:<id>>       por la hermandad: ¿quién me hace esto?
--   1e|s|<consulta>|<id>|<receta>|<quién>   por susurro: yo sé (quién: mi personaje que la tiene)
-- Ajuste manada.encargos (de fábrica, sí): preguntar, ver los encargos y contestar.
--
--   En.Preguntar(texto) -> ok, por qué ; En.Respuestas() -> { { nombre, destino, receta, id, quien } }
--   En.Pedidos() -> { encargo de otro lobo } ; En.Mios(texto) -> { { id, receta, quien } }
--   En.Consulta() -> { texto, at } | nil

local ADDON, M = ...
local N = AlfaNucleo
local A = N.A
local U, L, ID = M.U, M.L, M.ID

local En = {}
M.Encargos = En

local type, pairs, ipairs, tonumber, tostring, format, sort, pcall = type, pairs, ipairs, tonumber, tostring, string.format, table.sort, pcall

local V = "1"
local TIPO = "e"
local TOPE = 3            -- recetas por respuesta
local MIN_LETRAS = 3
local CADA_PREGUNTA = 15  -- segundos entre dos encargos tuyos
local CADA_RESPUESTA = 5  -- a la misma persona, una respuesta cada tanto
local VIGENCIA = 1800     -- un encargo se ve media hora
local TOPE_PEDIDOS = 30

A.RegisterDefaults(ID, { encargos = true })
local function activo() return N.Get(ID, "encargos") ~= false end
En.Activo = activo

En.version = 0
local function cambio()
	En.version = En.version + 1
	if M.Avisar then M.Avisar() end
end

En.MOTIVOS = {
	apagado = "Los encargos están apagados (Ajustes de La Jauría).",
	corto = "Escribe al menos 3 letras de lo que buscas.",
	hermandad = "Necesitas una hermandad: los encargos van a los lobos de la tuya.",
	espera = "Espera unos segundos antes de preguntar otra vez.",
	red = "Ahora no se puede hablar con la manada. Prueba en un rato.",
}

local function limpiar(s, largo)
	if type(s) ~= "string" or U.Secreto(s) then return nil end
	s = U.Cortar((s:gsub("[|\n\r]", ""):gsub("^%s+", ""):gsub("%s+$", "")), largo or 40)
	return s ~= "" and s or nil
end

local function numero(s, max)
	if type(s) ~= "string" or not s:match("^%d+$") or #s > 9 then return nil end
	local n = tonumber(s)
	return n and n >= 1 and n <= max and n or nil
end

-- Lo que se pregunta: un enlace de objeto da su id ("i:1234") y su nombre.
local function leerPregunta(texto)
	if type(texto) ~= "string" or U.Secreto(texto) then return nil end
	local id = texto:match("|Hitem:(%d+)")
	local nombre = texto:match("|h%[(.-)%]|h")
	if id then return limpiar(nombre or ("#" .. id), 40), tonumber(id) end
	return limpiar(texto, 40), nil
end
En.LeerPregunta = leerPregunta

---------------------------------------------------------------------------
-- Tus recetas (de Comercio, sin tocarlas)
---------------------------------------------------------------------------

local function nombreObjeto(id)
	local C = C_Item
	if not (id and C and C.GetItemNameByID) then return nil end
	local ok, n = pcall(C.GetItemNameByID, id)
	n = ok and U.Leer(n) or nil
	return type(n) == "string" and n ~= "" and n or nil
end

-- Tus personajes con recetas, el que juegas primero: { { quien, r } }
local function fichas()
	local d = N.Datos("comercio")
	local recetas = type(d) == "table" and type(d.recetas) == "table" and d.recetas or {}
	local yo = UnitName and U.Leer(UnitName("player")) or nil
	local mia
	for _, f in pairs(recetas) do
		if type(f) == "table" and f.nombre == yo and type(f.r) == "table" then mia = f break end
	end
	local out = {}
	if mia then out[1] = { quien = mia.nombre, r = mia.r } end
	for _, f in pairs(recetas) do
		if type(f) == "table" and f ~= mia and type(f.r) == "table" and type(f.nombre) == "string"
			and (not mia or f.rk == mia.rk) then
			out[#out + 1] = { quien = f.nombre, r = f.r }
		end
	end
	return out
end

-- Las recetas tuyas que coinciden: por id del objeto o por nombre (sin acentos).
function En.Mios(texto, id)
	local q = U.Plegar(texto or "")
	if not id and #q < MIN_LETRAS then return {} end
	local out, vistos = {}, {}
	for _, f in ipairs(fichas()) do
		for _, rec in pairs(f.r) do
			local o = type(rec) == "table" and tonumber(rec.o) or nil
			if o and not vistos[o] then
				local nombre = (type(rec.n) == "string" and rec.n) or nombreObjeto(o)
				local si = (id and o == id)
				if not si and not id and nombre then si = U.Plegar(nombre):find(q, 1, true) ~= nil end
				if not si and not id then
					local obj = nombreObjeto(o)
					si = obj ~= nil and U.Plegar(obj):find(q, 1, true) ~= nil
				end
				if si then
					vistos[o] = true
					out[#out + 1] = { id = o, receta = limpiar(nombre or nombreObjeto(o) or ("#" .. o), 50), quien = f.quien }
				end
			end
		end
	end
	sort(out, function(a, b) return (a.receta or "") < (b.receta or "") end)
	for i = #out, TOPE + 1, -1 do out[i] = nil end
	return out
end

---------------------------------------------------------------------------
-- Preguntar
---------------------------------------------------------------------------

local consulta -- { cid, texto, id, at, respuestas = { llave -> r } }
local ultima = -math.huge
local cuenta = 0

function En.Preguntar(texto)
	if not activo() then return false, "apagado" end
	local q, id = leerPregunta(texto)
	if not q or (not id and #U.Plegar(q) < MIN_LETRAS) then return false, "corto" end
	if not U.EnHermandad() then return false, "hermandad" end
	local ahora = U.Ahora()
	if ahora - ultima < CADA_PREGUNTA then return false, "espera" end
	cuenta = (cuenta % 999) + 1
	local cid = tostring(cuenta)
	local cuerpo = id and ("i:" .. id .. ":" .. q) or q
	if not M.Red.EnviarHermandad("e?", format("%s%s|?|%s|%s", V, TIPO, cid, cuerpo)) then return false, "red" end
	ultima = ahora
	consulta = { cid = cid, texto = q, id = id, at = ahora, respuestas = {} }
	cambio()
	return true
end

function En.PreguntarYDecir(texto)
	local ok, por = En.Preguntar(texto)
	if ok then U.Decir(format(L["Le pregunté a tu hermandad quién te hace «%s». Te digo quién sabe."], consulta.texto))
	elseif En.MOTIVOS[por] then U.Decir(L[En.MOTIVOS[por]]) end
	return ok
end

function En.Consulta() return consulta end
function En.Olvidar() consulta = nil ultima = -math.huge cambio() end

function En.Respuestas()
	local out = {}
	if not consulta then return out end
	for _, r in pairs(consulta.respuestas) do out[#out + 1] = r end
	sort(out, function(a, b) if a.nombre ~= b.nombre then return a.nombre < b.nombre end return a.receta < b.receta end)
	return out
end

---------------------------------------------------------------------------
-- Los encargos de la manada (lo que piden los demás)
---------------------------------------------------------------------------

local pedidos = {} -- clave -> { clave, nombre, destino, texto, id, at, sabes = { receta } }

function En.Pedidos()
	local out, ahora = {}, U.Ahora()
	for clave, x in pairs(pedidos) do
		if ahora - x.at > VIGENCIA then pedidos[clave] = nil else out[#out + 1] = x end
	end
	sort(out, function(a, b) if a.at ~= b.at then return a.at > b.at end return a.nombre < b.nombre end)
	return out
end

function En.TeLoHago(x)
	if not (x and x.destino) then return false end
	local receta = x.sabes and x.sabes[1] and x.sabes[1].receta or x.texto
	return U.Susurrar(x.destino, format(L["¡Hola! Yo te hago %s."], receta or "?"))
end

local respondidoA = {}
local oidos = {}     -- (1.4.4) clave -> cuándo oí su último encargo
local avisadoA = {}  -- (1.4.4) clave -> cuándo le saqué su tarjeta
local enEspera = {}  -- (1.4.4) lo que llegó en combate: clave -> { remitente, cid, texto, id }
local CADA_OIDO = 5
local CADA_AVISO = 120
local recibir
M.Red.Oyentes[TIPO] = function(clave, remitente, _, f, canal)
	if not activo() then return end
	if f[1] == "s" then
		if canal ~= "WHISPER" then return end
		local c = consulta
		if not c or f[2] ~= c.cid or U.Ahora() - c.at > VIGENCIA then return end
		local id, receta, quien = numero(f[3], 10000000), limpiar(f[4], 50), limpiar(f[5], 40)
		if not (id and receta) then return end
		local llave = clave .. ":" .. id
		local n = 0
		for _ in pairs(c.respuestas) do n = n + 1 end
		if not c.respuestas[llave] and n >= 40 then return end
		local nuevo = c.respuestas[llave] == nil
		local nombre = U.Mostrar(remitente)
		c.respuestas[llave] = { nombre = nombre, destino = remitente, receta = receta, id = id,
			quien = (quien and U.Plegar(quien) ~= U.Plegar(nombre)) and quien or nil }
		cambio()
		if nuevo and n == 0 and M.U and M.U.Aviso then
			M.U.Aviso({ titulo = format(L["%s sabe hacerlo"], nombre), texto = receta, icono = "ic-oficios", duracion = 15,
				accion = { texto = L["Susurrar"], alClic = function() U.Susurrar(remitente, "") end } })
		end
		return
	end
	if f[1] ~= "?" or canal ~= "GUILD" then return end
	-- (1.4.4) Freno por remitente: uno cada CADA_OIDO s (En.Mios recorre tus recetas).
	local ahora = U.Ahora()
	if oidos[clave] and ahora - oidos[clave] < CADA_OIDO then return end
	U.Podar(oidos, CADA_OIDO, ahora)
	oidos[clave] = ahora
	local cid = f[2]
	if type(cid) ~= "string" or not cid:match("^%d+$") or #cid > 4 then return end
	local cuerpo = f[3]
	if type(cuerpo) ~= "string" or U.Secreto(cuerpo) then return end
	local id, texto = cuerpo:match("^i:(%d+):(.*)$")
	id = numero(id, 10000000)
	texto = limpiar(texto or cuerpo, 40)
	if not texto then return end
	-- (1.4.4) Nada pesado en combate: se contesta al terminar la pelea.
	if InCombatLockdown and InCombatLockdown() then
		enEspera[clave] = { remitente, cid, texto, id }
		N.FueraDeCombate("manada.encargos", function()
			local lista = enEspera
			enEspera = {}
			for k, x in pairs(lista) do recibir(k, x[1], x[2], x[3], x[4]) end
		end)
		return
	end
	recibir(clave, remitente, cid, texto, id)
end

recibir = function(clave, remitente, cid, texto, id)
	if not activo() then return end
	local ahora = U.Ahora()
	local mios = En.Mios(texto, id)
	-- El encargo se ve en tu página (lo sepas hacer o no).
	local antes = pedidos[clave]
	if not antes then
		-- (1.4.4) Se olvida lo vencido por su hora (antes se borraba todo) y,
		-- si sigue lleno, el más viejo.
		U.Podar(pedidos, VIGENCIA, ahora, "at")
		local n, viejo = 0, nil
		for k, x in pairs(pedidos) do
			n = n + 1
			if not viejo or x.at < pedidos[viejo].at then viejo = k end
		end
		if n >= TOPE_PEDIDOS and viejo then pedidos[viejo] = nil end
	end
	pedidos[clave] = { clave = clave, nombre = U.Mostrar(remitente), destino = remitente, texto = texto, id = id, at = ahora, sabes = mios }
	-- (1.4.4) El mismo encargo otra vez no repinta la página.
	if not (antes and antes.texto == texto and antes.id == id and #(antes.sabes or {}) == #mios) then cambio() end
	if #mios == 0 then return end
	if respondidoA[clave] and ahora - respondidoA[clave] < CADA_RESPUESTA then return end
	U.Podar(respondidoA, CADA_RESPUESTA, ahora)
	respondidoA[clave] = ahora
	local destino = U.Destino(remitente)
	for i, x in ipairs(mios) do
		M.Red.EnviarLibre("e:" .. clave .. ":" .. i, format("%s%s|s|%s|%d|%s|%s", V, TIPO, cid, x.id, x.receta or "?", x.quien or ""), destino)
	end
	-- (1.4.4) Su tarjeta, una vez cada CADA_AVISO s por remitente (aunque cambie el texto).
	if not (antes and antes.texto == texto) and not (avisadoA[clave] and ahora - avisadoA[clave] < CADA_AVISO) and M.U and M.U.Aviso then
		U.Podar(avisadoA, CADA_AVISO, ahora)
		avisadoA[clave] = ahora
		local x = pedidos[clave]
		M.U.Aviso({ titulo = format(L["%s busca quién le haga «%s»"], x.nombre, texto),
			texto = format(L["Tú sabes hacerlo: %s."], mios[1].receta or texto), icono = "ic-oficios", duracion = 20, prioridad = 3,
			accion = { texto = L["Te lo hago"], alClic = function() En.TeLoHago(x) end } })
	end
end
M.Red.Libres[TIPO] = true

-- Para otros módulos (Comercio, la Enciclopedia): «¿Quién me hace esto?» con
-- el enlace o el id de un objeto.
AlfaManada = type(rawget(_G, "AlfaManada")) == "table" and rawget(_G, "AlfaManada") or {}
function AlfaManada.QuienMeLoHace(objeto)
	if type(objeto) == "number" then
		local n = nombreObjeto(objeto)
		objeto = "|Hitem:" .. objeto .. "|h[" .. (n or ("#" .. objeto)) .. "]|h"
	end
	return En.PreguntarYDecir(objeto)
end

---------------------------------------------------------------------------
-- 1.4.5 (23): Mayús+clic en un objeto (bolsas, banco, enlace del chat) lo pega
-- en el campo de encargos, como en el chat. El juego manda ese Mayús+clic a
-- ChatEdit_InsertLink (o ChatFrameUtil.InsertLink): si ningún cuadro del chat
-- estaba abierto y el campo de encargos tiene el foco, el enlace va ahí.
-- Nada cambia mientras el campo no tenga el foco.
--   En.Campo(editBox)  marca un campo como de encargos (La Jauría lo halla solo)
--   En.Pegar(link)     -> true si lo pegó (la llama el gancho)
---------------------------------------------------------------------------
local campos = setmetatable({}, { __mode = "k" })
function En.Campo(e) if type(e) == "table" then campos[e] = true end end

-- El campo de la página de La Jauría (Pagina.lua: bloque con .Que.Campo y .Preguntar).
local function esCampo(e)
	if type(e) ~= "table" then return false end
	if campos[e] then return true end
	local c = e.GetParent and e:GetParent()
	local b = c and c.GetParent and c:GetParent()
	if type(c) == "table" and type(b) == "table" and rawget(c, "Campo") == e and rawget(b, "Que") == c and rawget(b, "Preguntar") then
		campos[e] = true
		return true
	end
	return false
end

function En.Pegar(link)
	if type(link) ~= "string" or U.Secreto(link) or not link:find("|Hitem:", 1, true) then return false end
	if not activo() or (InCombatLockdown and InCombatLockdown()) then return false end
	local e = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
	if not (esCampo(e) and e.HasFocus and e:HasFocus()) then return false end
	-- Un enlace reemplaza lo escrito: se busca un objeto a la vez.
	e:SetText(link)
	if e.SetCursorPosition then e:SetCursorPosition(#link) end
	return true
end

do
	local function gancho(link, ...)
		-- (el juego ya lo puso en el chat: nada más que hacer)
		local f = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
		if f and not esCampo(f) then return end
		En.Pegar(link)
	end
	if hooksecurefunc then
		if type(rawget(_G, "ChatEdit_InsertLink")) == "function" then hooksecurefunc("ChatEdit_InsertLink", gancho) end
		local CU = rawget(_G, "ChatFrameUtil")
		if type(CU) == "table" and type(CU.InsertLink) == "function" then hooksecurefunc(CU, "InsertLink", gancho) end
	end
end

if N.Confirmar then
	N.Confirmar("manada", {
		{ id = "encargosPegar", area = L["Encargos de oficio"], titulo = L["Mayús+clic para pegar un objeto en Encargos"],
			texto = L["1. Abre La Jauría y haz clic en el campo de «Encargos de oficio».\n2. Abre tus bolsas y haz Mayús+clic en un objeto.\nFunciona si: su enlace queda en el campo (no en el chat) y «Preguntar» busca ese objeto. Con el chat abierto, el enlace va al chat como siempre."],
			abrir = function() N.Abrir("manada") end },
	})
end

A.RegisterCommand("encargo", function(rest)
	rest = tostring(rest or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if rest == "" then
		if M.Pagina then M.Pagina.Abrir() end
		return
	end
	En.PreguntarYDecir(rest)
end, L["pregunta a tu hermandad quién te fabrica algo (/alfa encargo capa de lino)"])
