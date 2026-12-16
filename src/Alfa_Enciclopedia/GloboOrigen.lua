-- Alfa - Enciclopedia: de dónde sale un objeto y qué montura lleva alguien, en su globo (1.5.0, oleada 3). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo que hacía la búsqueda del motor en los globos, con los datos de Alfa:
--   * lookup.tooltip (de fábrica, sí): el globo de un objeto suma las una o dos
--     mejores fuentes para este personaje, de clases distintas (lo suelta, se
--     vende, misión, se fabrica…), con su zona o su probabilidad a la derecha:
--     «De Kobold excavador     Bosque de Elwynn · 12 %». Y «Alt+clic: de dónde
--     sale» si Alt+clic abre su ficha (lookup.altClick, Pagina.lua).
--   * lookup.mounts (de fábrica, sí): el globo de otro jugador montado dice su
--     montura («Montura: Lobo gris veloz») y «/alfa montura: cómo se consigue».
--     /alfa montura (y /alfa mount) abre en la Enciclopedia la montura de tu
--     blanco o de quien tienes bajo el ratón.
-- Las fuentes salen de M.Lk.Sources (Datos.lua), ya ordenadas para ti. Solo con
-- los datos y el catálogo ya cargados (un globo nunca los carga) y nunca en
-- combate. Las auras de otro jugador pueden llegar secretas (combate, mazmorra,
-- JcJ): entonces no se dice nada. lookup.enabled apaga todo.
-- Mientras el motor siga con su búsqueda (AlfaBase.MotorTiene("Lookup")), calla.
--
--   Go.LineasObjeto(id) -> { { izquierda, derecha }, ... }
--   Go.Montura(unidad) -> { hechizo, nombre, id } | nil
--   Go.VerMontura(unidad) -> bool

local ADDON, M = ...
local N, L = M.N, M.L

local type, ipairs, pcall, rawget, tonumber, format = type, ipairs, pcall, rawget, tonumber, string.format

local Go = {}
M.GloboOrigen = Go

do
	local faltan
	for k, v in pairs({ enabled = true, tooltip = true, altClick = true, mounts = true }) do
		if N.AjusteDeFabrica("lookup." .. k) == nil then
			faltan = faltan or {}
			faltan[k] = v
		end
	end
	if faltan then N.Fabrica("lookup", faltan) end
end

local function hayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and rawget(B, "MotorTiene")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f, "Lookup")
	return ok and si == true
end

local function prendido(clave)
	return not hayMotor() and N.Ajuste("lookup.enabled") ~= false and N.Ajuste(clave) ~= false
end

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function secreto(v) return v ~= nil and N.Secreto and N.Secreto(v) end

local function colores()
	local K = N.Kit
	if K and K.Color then
		local a, b, c = K.Color("textDim")
		local d, e, f = K.Color("textMuted")
		return a, b, c, d, e, f
	end
	return 0.69, 0.72, 0.8, 0.5, 0.54, 0.63
end

---------------------------------------------------------------------------
-- De dónde sale
---------------------------------------------------------------------------
local QUE = {
	drop = L["Lo suelta %s"], jefe = L["Lo suelta %s"], vendor = L["Lo vende %s"], quest = L["Misión: %s"], object = L["De %s"],
	container = L["De %s"], fishing = L["De %s"], gift = L["De %s"], rep = L["De %s"], pvp = L["De %s"],
}

local function izquierda(r)
	if r.type == "craft" then return format(L["Se fabrica (%s)"], r.label or "") end
	if r.type == "world" then return L["Cualquier criatura de su nivel"] end
	local f = QUE[r.type]
	if not f or not r.label then return nil end
	return format(f, r.label)
end

local function derecha(r)
	local zona = r.zone
	-- 1.7.9: dentro de una instancia, su nombre (antes decía la zona de la entrada)
	if r.instance then
		local i = M.Base.Instance(r.instance)
		zona = i and i.name or zona
	end
	local pct = r.chance and M.Porcentaje and M.Porcentaje(r.chance) or nil
	if zona and pct and r.type ~= "quest" then return zona .. " · " .. pct end
	return zona or pct
end

-- 1.5.6 (A1): «De dónde sale» desde que entras. Antes, el catálogo de objetos (Alfa_Datos_Objetos)
-- solo lo cargaba la Enciclopedia: hasta abrirla, ningún globo decía nada aunque viniera prendido.
-- Ahora el primer globo de un objeto lo pide en segundo plano: un segundo después, fuera de
-- combate y en cuadros aparte (los datos de Alfa y luego el catálogo), nunca en el globo mismo.
-- Desde ahí, cada globo lo dice. Go.PedirDatos() es lo mismo, para quien lo quiera antes.
local pidiendo = false
local function AD() local d = rawget(_G, "AlfaDatos") return type(d) == "table" and d or nil end
function Go.PedirDatos()
	if pidiendo or not prendido("lookup.tooltip") then return false end
	local D = AD()
	if not (D and D.Cargar and D.CargarObjetos and D.ObjetosListos) then return false end
	if D.ObjetosListos() and D.Listo and D.Listo() then return false end
	-- (si ya no cargó por otra razón que una pelea, no se insiste en cada globo)
	local m = D.MotivoObjetos and D.MotivoObjetos()
	if m and m ~= "COMBATE" then return false end
	pidiendo = true
	-- 1.7.8 (25): cada paquete en el carril «pesado» del orquestador (N.AlLibre): nunca durante una
	-- pantalla de carga, una cinemática ni al subir de nivel, uno a la vez y con su respiro, protegido y
	-- medido. Antes iban en temporizadores sueltos: el juego midió 38 ms en el de este archivo (13/12).
	local function pesado(clave, fn)
		if N.AlLibre then N.AlLibre(clave, fn, 4, { tipo = "pesado" }) else fn() end
	end
	local function catalogo()
		N.FueraDeCombate("enciclopedia.globoObjetos", function()
			pesado("enciclopedia.globoObjetos", function()
				if not (InCombatLockdown and InCombatLockdown()) then pcall(D.CargarObjetos) end
				pidiendo = false
			end)
		end)
	end
	N.Despues(1, function()
		N.FueraDeCombate("enciclopedia.globoDatos", function()
			pesado("enciclopedia.globoDatos", function()
				if InCombatLockdown and InCombatLockdown() then pidiendo = false return end
				if not (D.Listo and D.Listo()) then pcall(D.Cargar) end
				-- (el catálogo, en otro cuadro: cada paquete pesa ~2,5 MB)
				N.Despues(0.5, catalogo)
			end)
		end)
	end)
	return true
end
function Go.Pidiendo() return pidiendo end

-- Lo que no hace falta leer en cada globo (la piedra de hogar, el agua del mago): solo con Mayús.
local CON_CALMA = { i = true, h = true }
function Go.LineasObjeto(id)
	local out = {}
	if not (M.DatosListos and M.DatosListos() and M.ObjetosListos and M.ObjetosListos()) then
		Go.PedirDatos()
		return out
	end
	local ok, lista = pcall(M.Lk.Sources, "item", id)
	if not ok or type(lista) ~= "table" then return out end
	local vistos = {}
	for _, r in ipairs(lista) do
		if r.available ~= false and not vistos[r.type] then
			local izq = izquierda(r)
			if izq then
				vistos[r.type] = true
				out[#out + 1] = { izq, derecha(r) }
				if #out >= 2 then break end
			end
		end
	end
	-- 1.7.2 (29): lo que «fuentes» no dice (Sabido.lua): desollar, desencantar, al aceptar una misión…
	if #out == 0 then
		for _, o in ipairs(M.OtrasFormas(id) or {}) do
			if not CON_CALMA[o.forma] then
				local q = M.FORMA[o.forma].kind == "quest" and o.quien[1]
				out[1] = { q and format(L["Misión: %s"], M.Nombre("quest", q)) or M.FORMA[o.forma].texto }
				break
			end
		end
	end
	return out
end

-- 1.7.2 (29): sin línea que poner, lo que se sabe con calma (o que no se sabe): solo con Mayús. -> texto | nil
function Go.DetalleObjeto(id)
	if not (M.DatosListos and M.DatosListos() and M.ObjetosListos and M.ObjetosListos()) then return nil end
	local rec = M.Base.Item(id)
	if not rec or rec.status ~= "nosource" then return nil end
	for _, o in ipairs(M.OtrasFormas(id) or {}) do return M.FORMA[o.forma].texto end
	return not M.SabidoAparte(id) and M.FilaNoSabe(id).titulo or nil
end

-- 1.7.9: lo que suelta un jefe va aparte y antes que el precio y el equipo, para que no quede escondido con Mayús:
-- «Lo suelta Ragnaros      Núcleo de Magma · 3 %». Lo que viste caer en tus bandas sale aun sin datos cargados.
-- -> izquierda, derecha | nil
function Go.LineaJefe(id)
	if M.DatosListos and M.DatosListos() and M.ObjetosListos and M.ObjetosListos() then
		local ok, lista = N.Intentar("enciclopedia.globoJefe", M.Lk.Sources, "item", id)
		for _, r in ipairs(ok and lista or {}) do
			if r.available ~= false and (izquierda(r) or r.instance) then
				-- (solo si su mejor fuente está en una mazmorra o banda: un jefe, su cofre o lo que viste)
				if not r.instance then return nil end
				local npc = r.type == "drop" and M.Base.Npc(r.src.npc)
				if npc and not npc.boss then return nil end
				local izq = izquierda(r)
				if izq then return izq, derecha(r) end
				break
			end
		end
	else
		Go.PedirDatos()
	end
	local Maz = rawget(_G, "AlfaMazmorras")
	local v = type(Maz) == "table" and Maz.QuienLoSolto and Maz.QuienLoSolto(id)
	if not v then return nil end
	local banda = M.Nombre("instance", v.mapa)
	local jefe = v.enc > 0 and Maz.NombreJefeVisto(v.mapa, v.enc)
	if jefe then return format(L["Lo suelta %s"], jefe), banda end
	return format(L["De %s"], banda)
end

local dicho = setmetatable({}, { __mode = "k" }) -- globo -> el objeto del que ya habló la línea del jefe
local function alJefe(globo, _, id)
	dicho[globo] = nil
	id = tonumber(id)
	if not id or enCombate() or not prendido("lookup.tooltip") then return end
	local izq, der = Go.LineaJefe(id)
	if not izq then return end
	dicho[globo] = id
	local lr, lg, lb, rr, rg, rb = colores()
	N.AgregarLinea(globo, izq, der, lr, lg, lb, rr, rg, rb)
	if N.Ajuste("lookup.altClick") ~= false then N.AgregarPista(globo, L["Alt+clic: de dónde sale"], rr, rg, rb) end
end

local function alObjeto(globo, _, id)
	id = tonumber(id)
	if not id or enCombate() or not prendido("lookup.tooltip") or dicho[globo] == id then return end
	local lineas = Go.LineasObjeto(id)
	local lr, lg, lb, rr, rg, rb = colores()
	if #lineas == 0 then
		local s = Go.DetalleObjeto(id)
		if s then N.AgregarDetalle(globo, s, rr, rg, rb) end
		return
	end
	for _, l in ipairs(lineas) do N.AgregarLinea(globo, l[1], l[2], lr, lg, lb, rr, rg, rb) end
	-- (una pista: va al final, y sin Mayús casi siempre queda escondida; 1.7.1, U2)
	if N.Ajuste("lookup.altClick") ~= false then N.AgregarPista(globo, L["Alt+clic: de dónde sale"], rr, rg, rb) end
end

---------------------------------------------------------------------------
-- La montura de otro jugador
---------------------------------------------------------------------------
local function esJugador(unidad)
	if not (UnitExists and UnitIsPlayer) then return false end
	local ok, hay = pcall(UnitExists, unidad)
	if not ok or secreto(hay) or not hay then return false end
	local ok2, si = pcall(UnitIsPlayer, unidad)
	return ok2 and not secreto(si) and si and true or false
end

local function monturaDeHechizo(hechizo)
	local J = rawget(_G, "C_MountJournal")
	if not (J and J.GetMountFromSpell and J.GetMountInfoByID) then return nil end
	local ok, id = pcall(J.GetMountFromSpell, hechizo)
	if not ok or type(id) ~= "number" or secreto(id) then return nil end
	local ok2, nombre = pcall(J.GetMountInfoByID, id)
	if not ok2 or type(nombre) ~= "string" or secreto(nombre) then return nil end
	return { hechizo = hechizo, nombre = nombre, id = id }
end

local TOPE_AURAS = 40
function Go.Montura(unidad)
	if not esJugador(unidad) then return nil end
	local Au = rawget(_G, "C_UnitAuras")
	if not (Au and Au.GetAuraDataByIndex) then return nil end
	for i = 1, TOPE_AURAS do
		local ok, a = pcall(Au.GetAuraDataByIndex, unidad, i, "HELPFUL")
		if not ok or type(a) ~= "table" or secreto(a) then return nil end
		local h = a.spellId
		if secreto(h) then return nil end
		local m = type(h) == "number" and monturaDeHechizo(h)
		if m then return m end
	end
	return nil
end

local function alUnidad(globo, unidad)
	if enCombate() or not prendido("lookup.mounts") then return end
	local m = Go.Montura(unidad)
	if not m then return end
	local lr, lg, lb, rr, rg, rb = colores()
	N.AgregarLinea(globo, format(L["Montura: %s"], m.nombre), nil, lr, lg, lb)
	N.AgregarLinea(globo, L["/alfa montura: cómo se consigue"], nil, rr, rg, rb)
end

function Go.VerMontura(unidad)
	if N.Ajuste("lookup.enabled") == false then
		N.Imprimir(L["La Enciclopedia en los globos está apagada (Ajustes > Enciclopedia)."])
		return false
	end
	unidad = unidad or (esJugador("target") and "target") or "mouseover"
	local m = Go.Montura(unidad)
	if not m then
		N.Imprimir(L["Tu blanco (o quien tienes bajo el ratón) no va en una montura que conozca."])
		return false
	end
	local E = rawget(_G, "AlfaEnciclopedia")
	if type(E) == "table" and E.Buscar then E.Buscar(m.nombre) end
	return true
end

if N.LineasObjeto then N.LineasObjeto("enciclopedia.jefe", function(...) N.Intentar("enciclopedia.jefe", alJefe, ...) end) end
if N.LineasObjeto then N.LineasObjeto("enciclopedia.origen", function(...) pcall(alObjeto, ...) end) end
if N.LineasUnidad then N.LineasUnidad("enciclopedia.montura", function(...) pcall(alUnidad, ...) end) end

-- Los comandos: el de siempre (/alfa mount) solo si el motor ya no lo trae.
N.Comando("montura", function() Go.VerMontura() end, L["busca en la Enciclopedia la montura de tu blanco"])
N.AlConectar(function()
	if not hayMotor() then N.Comando("mount", function() Go.VerMontura() end, L["busca en la Enciclopedia la montura de tu blanco"]) end
end)
