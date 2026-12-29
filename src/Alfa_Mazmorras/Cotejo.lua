-- Alfa - Mazmorras: «Prepárame» con su lista de cotejo (1.3.9).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Antes de entrar, lo que conviene tener listo, y se va marcando solo:
--   1. las misiones de la mazmorra que ya puedes tomar (Plan.lua);
--   2. tu equipo reparado, tu comida y tu agua, tu munición y tu espacio
--      (lo que revisa «Listo para la mazmorra» de Alfa_Inicio, AlfaInicio.Faltas);
--   3. tu grupo;
--   4. llegar a la entrada.
-- Cada cosa que falta trae su botón (recoger, llévame al vendedor, pedir
-- grupo en tu chat, la flecha a la entrada); todo lo hace tu clic.
-- Después de «Prepárame», al quedar todo marcado, un aviso «¡Todo listo!»
-- (una vez). Se revisa fuera de combate y con calma (N.Una).
--   Ct.Lista(key) -> { { clave, texto, hecho, accion = { texto, alClic } }, ... }
--   Ct.Progreso(key) -> hechos, total ; Ct.Empezar(key) ; Ct.Activa()

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pcall, format = type, ipairs, pcall, string.format

local Ct = {}
M.Cotejo = Ct

local activa      -- la mazmorra de tu último «Prepárame»
local avisada = {} -- key -> true: ya dijo «¡Todo listo!»

local function G(n) local v = rawget(_G, n) return type(v) == "table" and v or nil end
local function llamar(t, fn, ...)
	if not (t and type(t[fn]) == "function") then return nil end
	local ok, a, b = pcall(t[fn], ...)
	if ok then return a, b end
	return nil
end

local function enGrupo() return IsInGroup and IsInGroup() == true or false end

function Ct.Lista(key)
	if type(key) ~= "string" then return {} end
	local out = {}
	local P = M.P
	local nombre = D.Nombre(key)
	-- 1. Las misiones.
	local e = P and P.Estado(key)
	if e then
		local n = #e.recoger
		if n > 0 then
			out[#out + 1] = { clave = "misiones", hecho = false,
				texto = N.Plural(n, L["Recoge %d misión de aquí"], L["Recoge %d misiones de aquí"]),
				accion = { texto = L["Recogerlas"], alClic = function() Ct.Empezar(key) P.Preparar(key) end } }
		else
			out[#out + 1] = { clave = "misiones", hecho = true,
				texto = (e.llevas or 0) > 0 and N.Plural(e.llevas, L["Llevas %d misión de aquí"], L["Llevas %d misiones de aquí"])
					or L["No hay misiones que puedas tomar ahora"] }
		end
	end
	-- 2. Tu equipo, comida, munición y espacio.
	local faltas = llamar(G("AlfaInicio"), "Faltas")
	if type(faltas) == "table" then
		if #faltas == 0 then
			out[#out + 1] = { clave = "listo", hecho = true, texto = L["Equipo, comida y bolsas en orden"] }
		else
			for _, f in ipairs(faltas) do
				local ir = f.ir
				-- 1.8.2 (15): con qué curarte ya va abajo, con lo que conviene para esta mazmorra (Consumibles.lua)
				if f.clave ~= "curar" or not (M.Consumibles and M.Consumibles.Recomendados) then
					out[#out + 1] = { clave = "falta:" .. tostring(f.clave), hecho = false, texto = f.texto,
						accion = ir and ir ~= "curar" and { texto = L["Llévame"], alClic = function() llamar(G("AlfaCerca"), "Ir", ir) if N.EmpezarRuta then N.EmpezarRuta() end end } or nil }
				end
			end
		end
	end
	-- 1.4.3 (47, 49): lo que conviene llevar aquí con tu clase (Consumibles.lua).
	local Co = M.Consumibles
	if Co and Co.Recomendados then
		local ok, recs = pcall(Co.Recomendados, key)
		if ok and type(recs) == "table" and #recs > 0 then
			local faltan, seVende = {}, false
			for _, r in ipairs(recs) do
				if not r.ok and Co.SE_VENDE[r.clave] then seVende = true end
				if not r.ok then faltan[#faltan + 1] = r.tienes > 0 and format(L["%s (llevas %d de %d)"], r.texto, r.tienes, r.quiere) or format(L["%s (%d)"], r.texto, r.quiere) end
			end
			out[#out + 1] = #faltan == 0 and { clave = "consumibles", hecho = true, texto = L["Llevas lo que conviene para aquí"] }
				-- 1.9.6 (9): con lo que ya llevas de cada cosa y el camino a quien vende lo que falta
				or { clave = "consumibles", hecho = false, texto = format(L["Conviene llevar: %s"], table.concat(faltan, ", ")),
					accion = { texto = seVende and L["Llévame"] or L["Cómo conseguirlo"], alClic = function() Co.Comprar(key) end } }
		end
	end
	-- 1.9.6 (8): de qué vas (Papel.lua), solo si tu clase tiene de dónde escoger.
	out[#out + 1] = M.Papel and M.Papel.Fila() or nil
	-- 3. Tu grupo.
	local dentro = D.MazmorraActual() == key
	local falta = enGrupo() and N.PedirGrupo and N.PedirGrupo.Falta and N.PedirGrupo.Falta() or nil
	if falta then
		-- 1.8.8 (grupo, M7): con 2 a 4 en el grupo, el papel que no tiene nadie: «Pedir un tanque» deja el mensaje en TU chat
		local Pg = N.PedirGrupo
		local en = D.Entrada(key)
		out[#out + 1] = { clave = "grupo", hecho = false,
			texto = falta == "sanador" and L["A tu grupo le falta un sanador"] or L["A tu grupo le falta un tanque"],
			accion = { texto = falta == "sanador" and L["Pedir un sanador"] or L["Pedir un tanque"],
				alClic = function() Pg.Escribir({ mazmorra = nombre, zona = en and Pg.Zona(en.map), falta = falta }) end } }
	elseif enGrupo() then
		out[#out + 1] = { clave = "grupo", hecho = true, texto = L["Vas con tu grupo"] }
	else
		-- 1.8.2 (10): «Pedir grupo» para todos (antes solo con hermandad y La Jauría, y nadie de la de Toxic usa
		-- Alfa): «Busco grupo para [mazmorra] en [zona]» queda en tu caja del chat (N.PedirGrupo) y tú das Intro. Con
		-- hermandad y La Jauría, además va al tablón, como antes.
		local Pg = N.PedirGrupo
		local en = D.Entrada(key)
		out[#out + 1] = { clave = "grupo", hecho = false, texto = L["Todavía vas solo"],
			accion = Pg and Pg.Escribir and { texto = L["Pedir grupo"],
				alClic = function()
					if not Pg.Escribir({ mazmorra = nombre, zona = en and Pg.Zona(en.map) }) then return end
					local Mn = G("AlfaManada")
					if Mn and type(Mn.AlTablon) == "function" then pcall(Mn.AlTablon, format(L["Busco grupo para %s"], nombre), "m") end
				end } or nil }
	end
	-- 4. La entrada.
	out[#out + 1] = { clave = "entrada", hecho = dentro, texto = dentro and L["Ya estás dentro"] or L["Llega a la entrada"],
		accion = not dentro and P and { texto = L["Llévame"], alClic = function() Ct.Empezar(key) P.Entrada(key) end } or nil }
	return out
end

function Ct.Progreso(key)
	local hechos, total = 0, 0
	for _, x in ipairs(Ct.Lista(key)) do
		if not (x.siempre and x.hecho) then -- (1.9.6: de qué vas es una elección; solo cuenta si te falta algo)
			total = total + 1
			if x.hecho then hechos = hechos + 1 end
		end
	end
	return hechos, total
end

function Ct.Empezar(key)
	activa = key
	avisada[key] = nil
	if Ct.Vigilar then Ct.Vigilar() end
end
function Ct.Activa() return activa end

-- Todo marcado tras «Prepárame»: el aviso, una vez.
function Ct.Revisar()
	local key = activa
	if not key or avisada[key] then return false end
	local hechos, total = Ct.Progreso(key)
	if total == 0 or hechos < total then return false end
	avisada[key] = true
	local libre = N.AlLibre or function(_, f) f() end
	libre("mazmorras.cotejo", function()
		if K and K.Aviso then
			K.Aviso({ id = "mazmorras.cotejo", lobo = "aullando", tono = "exito", duracion = 6, prioridad = 3,
				titulo = format(L["¡Todo listo para %s!"], D.Nombre(key)), texto = L["Tu lista de cotejo quedó completa. ¡A cazar!"] })
		end
	end, 3)
	return true
end

-- «Prepárame» empieza la lista.
do
	local P = M.P
	if P and P.Preparar then
		local antes = P.Preparar
		P.Preparar = function(key, ...)
			if type(key) == "string" then Ct.Empezar(key) end
			return antes(key, ...)
		end
	end
end

local function cambio()
	N.Una("mazmorras.cotejo", 1.5, function()
		if M.V and M.V.Visible and M.V.Visible() then M.V.RefrescarPronto(0.1) end
		Ct.Revisar()
	end, { fueraDeCombate = true })
end
for _, ev in ipairs({ "BAG_UPDATE_DELAYED", "QUEST_ACCEPTED", "QUEST_REMOVED", "GROUP_ROSTER_UPDATE",
	"UPDATE_INVENTORY_DURABILITY", "MERCHANT_CLOSED", "ZONE_CHANGED_NEW_AREA" }) do
	pcall(N.Evento, ev, cambio)
end

---------------------------------------------------------------------------
-- 1.4.9 (R40): la revisión antes de entrar. Al llegar a la entrada de la
-- mazmorra de tu último «Prepárame» o «Llévame a la entrada» (a menos de
-- Ct.CERCA yardas, fuera de combate), una vez por visita, un aviso con lo que
-- falta: las misiones que todavía puedes tomar, tu equipo (durabilidad), tus
-- casillas, comida y munición (AlfaInicio.Faltas) y lo de antes de un jefe
-- (Consumibles.lua: comida de bufo, piedra de salud). Sin nada que decir,
-- nada. Se mira cada Ct.CADA s y solo mientras vas hacia una entrada (un
-- reloj de N.Cada que se quita al entrar o al soltar la mazmorra).
-- Ajuste mazmorras.revisarEntrada (sí).
--   Ct.Revision(key) -> { texto, ... }   Ct.RevisarLlegada() -> true si avisó   Ct.Vigilar()
---------------------------------------------------------------------------
Ct.CERCA = 90   -- yardas
Ct.CADA = 3     -- segundos
local revisadas = {} -- key -> true (en esta visita: se olvida al entrar)

local function revisarActivo() return N.Get(D.ID, "revisarEntrada") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

function Ct.Revision(key)
	local out = {}
	if type(key) ~= "string" then return out end
	local acc
	for _, x in ipairs(Ct.Lista(key)) do
		if not x.hecho and x.clave ~= "entrada" and x.clave ~= "grupo" then
			out[#out + 1] = x.texto
			if x.clave ~= "papel" then acc = acc or x.accion end
		end
	end
	local Co = M.Consumibles
	if Co and Co.Faltas then
		local ok, faltas = pcall(Co.Faltas, false)
		for _, f in ipairs(ok and type(faltas) == "table" and faltas or {}) do out[#out + 1] = f end
	end
	return out, acc
end

local avisarAntes
function Ct.RevisarLlegada()
	local key = activa
	if not key or revisadas[key] or not revisarActivo() or enCombate() then return false end
	if D.MazmorraActual() then return false end
	local aqui, en = D.Aqui(), D.Entrada(key)
	local s = aqui and en and D.Lejania(aqui, en)
	if not (s and s * 7 <= Ct.CERCA) then return false end
	revisadas[key] = true
	return avisarAntes(key)
end

-- El aviso «Antes de entrar a X» con lo que falta (si falta algo). -> true si avisó
avisarAntes = function(key)
	local faltan, acc = Ct.Revision(key)
	if #faltan == 0 then return false end
	local lineas = {}
	for i, t in ipairs(faltan) do
		-- 1.5.0: hasta 5 (con las misiones de la mazmorra de los datos propios,
		-- lo de antes de un jefe quedaba fuera)
		if i > 5 then lineas[#lineas + 1] = N.Plural(#faltan - 5, L["y %d cosa más"], L["y %d cosas más"]) break end
		lineas[#lineas + 1] = "\194\183 " .. t
	end
	local libre = N.AlLibre or function(_, f) f() end
	libre("mazmorras.revisarEntrada", function()
		if enCombate() then return end
		K.Aviso({ id = "mazmorras.revisarEntrada", icono = "ic-mazmorra", tono = "aviso", modulo = "mazmorras", duracion = 14, prioridad = 3,
			titulo = format(L["Antes de entrar a %s"], D.Nombre(key) or key), texto = table.concat(lineas, "\n"),
			accion = acc and { texto = acc.texto, alClic = acc.alClic } or nil })
	end, 3)
	return true
end

Ct.TOPE = 2700 -- segundos: si en 45 min no llegaste, ya no se vigila
function Ct.Vigilar()
	if activa and revisarActivo() and not revisadas[activa] and not D.MazmorraActual() then
		local desde = GetTime and GetTime() or 0
		N.Cada("mazmorras.revisarEntrada", Ct.CADA, function()
			local ya = GetTime and GetTime() or 0
			if not activa or revisadas[activa] or D.MazmorraActual() or ya - desde > Ct.TOPE then N.Quitar("mazmorras.revisarEntrada") return end
			Ct.RevisarLlegada()
		end)
	else
		N.Quitar("mazmorras.revisarEntrada")
	end
end
function Ct.OlvidarRevision() revisadas = {} end

---------------------------------------------------------------------------
-- 1.5.6 (N7): «Antes de entrar» llega ANTES de entrar, aunque no la pidieras con
-- «Prepárame». Antes salía adentro (Inicio/Listo.lua, al cruzar el portal), cuando
-- ya no hay dónde comprar comida ni reparar. Ahora, al acercarte a la entrada de una
-- mazmorra de tu nivel (a Ct.CERCA yardas, fuera de combate), una vez por mazmorra y
-- sesión, y solo si falta algo: el mismo aviso de la llegada de «Prepárame». Se mira
-- cada Ct.CADA_CERCA s, y solo en una zona que tiene la entrada de una mazmorra para
-- ti (las entradas guardadas en la cuenta: no se carga nada).
--   Ct.RevisarCerca() -> true si avisó   Ct.VigilarCerca()   Ct.OlvidarCerca()
---------------------------------------------------------------------------
Ct.CADA_CERCA = 4
local cercaVistas = {} -- key -> true (esta sesión)
function Ct.OlvidarCerca() cercaVistas = {} end

-- Las mazmorras de tu nivel con la entrada en el mapa donde estás -> { { key, punto } }, aquí
local function entradasAqui()
	local aqui = D.Aqui()
	if not aqui then return nil end
	local nivel = D.Nivel()
	local out = {}
	for key, e in pairs(D.Entradas() or {}) do
		if type(e) == "table" and e.m == aqui.map and tonumber(e.x) and tonumber(e.y) and not cercaVistas[key] then
			local lo, hi = tonumber(e.min), tonumber(e.max)
			if lo and nivel >= lo - 2 and nivel <= (hi or (lo + 10)) and not (D.CapitalEnemiga and D.CapitalEnemiga(key, D.Lado())) then
				out[#out + 1] = { key = key, punto = { map = e.m, x = e.x, y = e.y, f = e.f } }
			end
		end
	end
	return out, aqui
end

function Ct.RevisarCerca()
	if not revisarActivo() or enCombate() or D.MazmorraActual() then return false end
	local lista, aqui = entradasAqui()
	if not lista then return false end
	if #lista == 0 then N.Quitar("mazmorras.cerca") return false end
	-- (1.9.6: la más cercana, y una vez por mazmorra: las cuatro puertas del Monasterio están juntas y daban cuatro avisos)
	local x, cuanto
	for _, y in ipairs(lista) do
		local s = D.Lejania(aqui, y.punto)
		if s and (not cuanto or s < cuanto) then x, cuanto = y, s end
	end
	if x then
		if cuanto * 7 <= Ct.CERCA then
			cercaVistas[x.key] = true
			local ya = revisadas[x.key]
			for _, p in ipairs(M.Partes.Partes(M.Partes.Madre(x.key)) or {}) do cercaVistas[p.key], ya = true, ya or revisadas[p.key] end
			if ya then return false end -- (la de «Prepárame» ya lo dijo)
			revisadas[x.key] = true
			return avisarAntes(x.key)
		end
	end
	return false
end

function Ct.VigilarCerca()
	if not revisarActivo() or D.MazmorraActual() then N.Quitar("mazmorras.cerca") return end
	local lista = entradasAqui()
	if lista and #lista > 0 then
		if not N.HayTarea("mazmorras.cerca") then N.Cada("mazmorras.cerca", Ct.CADA_CERCA, function() pcall(Ct.RevisarCerca) end) end
	else
		N.Quitar("mazmorras.cerca")
	end
end

N.Evento("ZONE_CHANGED_NEW_AREA", function() N.UnaSiNo("mazmorras.cercaZona", 2, function() pcall(Ct.VigilarCerca) end, { fueraDeCombate = true }) end)
N.Evento("PLAYER_LEVEL_UP", function() N.UnaSiNo("mazmorras.cercaZona", 2, function() pcall(Ct.VigilarCerca) end, { fueraDeCombate = true }) end)

-- Al entrar (o salir) de una instancia: la visita siguiente se revisa otra vez.
N.Evento("PLAYER_ENTERING_WORLD", function()
	if D.MazmorraActual() then
		revisadas = {}
		N.Quitar("mazmorras.revisarEntrada")
		N.Quitar("mazmorras.cerca")
	else
		N.UnaSiNo("mazmorras.cercaZona", 5, function() pcall(Ct.VigilarCerca) end, { fueraDeCombate = true })
	end
end)

-- 1.4.3 (49): «Listo para entrar»: la lista de cotejo en un aviso (equipo,
-- bolsas, comida, componentes de tu clase, lo que conviene llevar aquí y tu
-- grupo), con lo que falta primero. /alfa mazmorras listo [nombre].
-- -> true si había algo que decir
function Ct.Avisar(key)
	if type(key) ~= "string" then return false end
	local lista = Ct.Lista(key)
	local faltan = {}
	for _, x in ipairs(lista) do
		if not x.hecho and x.clave ~= "entrada" and x.clave ~= "misiones" then faltan[#faltan + 1] = x end
	end
	local nombre = D.Nombre(key) or "?"
	if #faltan == 0 then
		K.Aviso({ id = "mazmorras.listo", lobo = "aullando", tono = "exito", duracion = 8, prioridad = 3, pedido = true,
			titulo = format(L["Listo para entrar a %s"], nombre),
			texto = L["Equipo, bolsas, comida, componentes y lo que conviene llevar: todo en orden."] })
		return true
	end
	local lineas = {}
	for i, x in ipairs(faltan) do
		if i > 4 then lineas[#lineas + 1] = N.Plural(#faltan - 4, L["y %d cosa más"], L["y %d cosas más"]) break end
		lineas[#lineas + 1] = "\194\183 " .. x.texto
	end
	local ac
	for _, x in ipairs(faltan) do if x.accion then ac = x.accion break end end
	K.Aviso({ id = "mazmorras.listo", icono = "ic-mazmorra", tono = "aviso", duracion = 14, prioridad = 3, pedido = true,
		titulo = format(L["Antes de entrar a %s"], nombre), texto = table.concat(lineas, "\n"),
		accion = ac and { texto = ac.texto, alClic = ac.alClic } or nil })
	return true
end
