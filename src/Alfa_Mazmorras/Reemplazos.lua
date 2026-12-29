-- Alfa - Mazmorras: toma el lugar del diario de mazmorras del motor y de su
-- tarjeta de "mazmorra abierta" (toxic3000 / La Jauría). GPL-3.0.
--
-- docs/KIT.md, "Reemplazos":
--   SHOW_DUNGEON   (Dungeons.Open, /alfa dungeons, el botón del centro, el
--                  acceso de Tu guía...) abre esta página en esa mazmorra.
--   DUNGEON_TOAST  la tarjeta que el motor muestra cuando sus misiones se
--                  abren para ti: aquí es un aviso del Kit con «Prepárame». El
--                  motor sigue decidiendo cuándo y cuál (una a la vez); al
--                  cerrarse el aviso se le avisa (pedido.Cerrar) para que pase
--                  el siguiente.
--
-- Contrato para otras áreas (docs/PLAN-1.0.md):
--   AlfaMazmorras.Abrir(key | nil[, pestana])   la página (en una mazmorra)
--   AlfaMazmorras.Recomendada() -> { key, nombre, zona, min, max, modo, recoger, esperan, hecha } | nil
--   AlfaMazmorras.Preparar(key) -> true         recoge lo que puedes tomar y te lleva a la entrada
--   AlfaMazmorras.Entrada(key) -> true | false  (1.7.9) solo la flecha a la entrada
--   AlfaMazmorras.Frase(key) -> texto           qué hará Prepárame, en palabras
--   AlfaMazmorras.Clave(mapa) -> key | nil      (1.5.0) la mazmorra de un mapa de instancia
--   AlfaMazmorras.Lista() -> { { key, nombre, zona, min, max, tipo, jefes }, ... }   (1.5.0) desde los datos propios
--   AlfaMazmorras.Entregar(key) -> true | false  (1.5.0) entrega lo que terminaste (plan de Alfa; si no, dice por qué)
-- 1.5.0: DUNGEON_TOAST ya no depende del motor: Alfa la pide sola al subir de
-- nivel (M.RevisarAbiertas, una vez por mazmorra y personaje).
--   1.3.7:
--   AlfaMazmorras.Tarjeta() -> t | nil   la tarjeta de Hoy con tu mazmorra:
--       { key, nombre, modo, titulo, texto ("Minas de la Muerte · 3 misiones para recoger"),
--         recoger, listas, accion = { texto, alClic } }   (nil dentro de una mazmorra: ver Dentro)
--   AlfaMazmorras.Dentro() -> t | nil    dentro de una mazmorra, para Hoy y el rastreador:
--       { key, nombre, jefe = { nombre, n, vencidos, total, aprendiendo } | nil,
--         misiones = { { texto, lista }, ... }, faltan (las que no están listas), seg, record,
--         vencidos, total (nil: no se sabe), aprendiendo, todos (de verdad cayeron todos) }
--       1.5.7: la cuenta es la de ESTA vuelta (Vuelta.lua); jefe.n es el número del jefe en la
--       mazmorra (no «vencidos + 1»); sin jefe y con aprendiendo, Alfa aún aprende sus jefes.
--   AlfaMazmorras.Crono() -> { hora, limite, libreEn, dentro }   el límite de instancias por hora
--   AlfaMazmorras.Historial(n) -> { { t, k, id, link, quien, tirada, tipo }, ... }   el botín de tu grupo

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D, P, V = M.D, M.P, M.V

local type, format, next = type, string.format, next

---------------------------------------------------------------------------
-- El diario
---------------------------------------------------------------------------
N.Reemplazar("SHOW_DUNGEON", function(pedido)
	local key = pedido and pedido.mazmorra
	if type(key) == "string" then V.AbrirMazmorra(key) else V.Ir("inicio") end
end, function() return V.Visible() end)

---------------------------------------------------------------------------
-- La tarjeta de mazmorra abierta
---------------------------------------------------------------------------
local actual -- { pedido, aviso, turno, cerrado }

-- Le dice a quien lo pidió que el aviso se fue (una sola vez).
local function cerrar(a)
	if not a or a.cerrado then return end
	a.cerrado = true
	if actual == a then actual = nil end
	local p = a.pedido
	if p and p.Cerrar then D.Llamar(p.Cerrar) end
end

local function alOcultar(self)
	local a = self.alfaMazmorra
	if a and self.alfaTurno == a.turno then
		self.alfaMazmorra = nil
		cerrar(a)
	end
end

local function tarjeta(p)
	if p.accion == "ocultar" then
		-- El motor lo cerró (otro aviso, un cambio de ajuste): se quita el nuestro.
		local a = actual
		if a and not a.cerrado then
			a.cerrado = true
			actual = nil
			if a.aviso and a.aviso.alfaTurno == a.turno and type(a.aviso.Cerrar) == "function" then a.aviso:Cerrar(a.turno) end
		end
		return
	end
	local m = p.modelo or {}
	local key = m.dungeon
	if type(key) ~= "string" then error("DUNGEON_TOAST sin mazmorra") end
	-- (una vez por mazmorra y personaje, la pida quien la pida)
	local dp = N.DatosPersonaje(D.ID)
	if type(dp.anunciadas) ~= "table" then dp.anunciadas = {} end
	dp.anunciadas[key] = true
	local d = D.Info(key) or { name = D.Nombre(key) }
	local e = P.Estado(key)
	local rango = d.minLevel and (d.maxLevel and d.maxLevel ~= d.minLevel and (d.minLevel .. "\226\128\147" .. d.maxLevel) or tostring(d.minLevel))
	local partes = {}
	partes[1] = rango and d.zoneName and format(L["Niveles %s, en %s."], rango, d.zoneName) or nil
	partes[#partes + 1] = P.Frase(e)
	local a = { pedido = p }
	local o = {
		lobo = "atento", tono = "mazmorra", duracion = 14, lya = false,
		titulo = format(L["%s ya es para ti"], d.name or key),
		texto = table.concat(partes, " "),
		accion = { texto = #e.recoger > 0 and L["Prepárame"] or L["Ver la mazmorra"], alClic = function()
			if #e.recoger > 0 then P.Preparar(key) else V.AbrirMazmorra(key) end
		end },
	}
	-- 1.2.6: si Lya lo dice, el motor no se queda esperando el aviso.
	if K.PorLya(o) then
		if actual and actual ~= a then cerrar(actual) end
		cerrar(a)
		return
	end
	a.aviso = K.Aviso(o)
	local f = a.aviso
	if f then
		a.turno = f.alfaTurno
		f.alfaMazmorra = a
		if not f.alfaMazmorraGancho then
			f.alfaMazmorraGancho = true
			f:HookScript("OnHide", alOcultar)
		end
	end
	if actual and actual ~= a then cerrar(actual) end
	actual = a
	-- Por si el aviso cede su lugar a otro sin ocultarse: quien lo pidió no se queda esperando.
	if N.Despues then N.Despues(40, function() cerrar(a) end) end
end
N.Reemplazar("DUNGEON_TOAST", tarjeta)

---------------------------------------------------------------------------
-- 1.5.0: la tarjeta la decide Alfa (antes el motor): al subir de nivel, la
-- mazmorra cuyas misiones se te acaban de abrir (las que ya puedes recoger),
-- una sola vez por personaje y mazmorra, la que mejor te queda. Con el ajuste
-- de siempre (dungeons.headsUp; sin él, sí) y fuera de combate.
---------------------------------------------------------------------------
local function anunciadas()
	local d = N.DatosPersonaje(D.ID)
	if type(d.anunciadas) ~= "table" then d.anunciadas = {} end
	return d.anunciadas
end

function M.RevisarAbiertas()
	if N.Ajuste and N.Ajuste("dungeons.headsUp") == false then return nil end
	if not D.Datos() then return nil end
	local nivel, lado = D.Nivel(), D.Lado()
	local ya = anunciadas()
	local mejor, distancia
	for _, d in ipairs(D.Lista()) do
		local lo, hi = d.minLevel or 99, d.maxLevel or d.minLevel or 60
		if not ya[d.key] and nivel >= lo - 1 and nivel <= hi and not D.CapitalEnemiga(d.key, lado) then
			local e = P.Estado(d.key)
			if #e.recoger > 0 then
				local b = D.MejorNivel(d.key) or lo
				local dist = math.abs(b - nivel)
				if not mejor or dist < distancia then mejor, distancia = d, dist end
			end
		end
	end
	if not mejor then return nil end
	ya[mejor.key] = true
	tarjeta({ modelo = { dungeon = mejor.key } })
	return mejor.key
end

N.Evento("PLAYER_LEVEL_UP", (N.TrasNivel or function(_, fn) return fn end)("mazmorras.abiertas", function()
	N.FueraDeCombate("mazmorras.abiertas", function() M.RevisarAbiertas() end)
end))

---------------------------------------------------------------------------
-- El contrato
---------------------------------------------------------------------------
-- (1.5.7: se suma a lo que ya publicó otro archivo, como Vuelta.lua, en vez de taparlo)
local publico = {
	Abrir = function(key, pestana)
		if type(key) == "string" then V.AbrirMazmorra(key, pestana) else V.Ir("inicio") end
	end,
	Recomendada = function()
		local d, modo, mejoras = V.Recomendada()
		if not d then return nil end
		local e = modo ~= "pronto" and P.Estado(d.key) or nil
		return {
			key = d.key, nombre = d.name, zona = d.zoneName, min = d.minLevel, max = d.maxLevel, modo = modo,
			recoger = e and #e.recoger or 0, esperan = e and #e.esperan or 0, hecha = D.Hecha(d.key) ~= nil,
			mejoras = mejoras, -- 1.7.7 (35): las que ya se contaron para tu equipo | nil
		}
	end,
	Preparar = function(key) return P.Preparar(D.Elegir(key)) end,
	-- 1.7.9 (55): solo la flecha a la entrada («Ir» de un grupo de mazmorra en Mis misiones). -> true | false
	Entrada = function(key) return P.Entrada(D.Elegir(key)) end,
	-- 1.5.0: entregar lo que terminaste de esa mazmorra (un plan de Alfa a quien recibe cada una). -> true | false
	Entregar = function(key) return P.Entregar(key) end,
	Frase = function(key) return P.Frase(P.Estado(key)) end,
	-- 1.5.0: la clave de la mazmorra de un mapa de instancia (la Enciclopedia la usa).
	Clave = function(mapa) return D.Clave(mapa) end,
	-- 1.9.6: la clave de la parte donde está ese jefe, o de la única que pide esa misión (el Monasterio Escarlata y La
	-- Masacre); si no es una de ellas, la de siempre. EntradaDe: la puerta de una clave -> { map, x, y, f } | nil
	ClaveDeJefe = function(mapa, npc)
		local key = D.Clave(mapa)
		local p = M.Partes.DeJefe(key, npc)
		return p and p.key or key
	end,
	ClaveDeMision = function(mapa, qid)
		local key = D.Clave(mapa)
		local en = M.Partes.DeMision(key, qid)
		local una = en and next(en)
		return una and next(en, una) == nil and una or key
	end,
	EntradaDe = function(key) return D.Entrada(key) end,
	-- 1.5.0 (O57): el paquete de consejos (Alfa_Mazmorras_Consejos) entrega los suyos al cargar.
	RecibirConsejos = function(t) return D.RecibirConsejos(t) end,
	-- 1.5.0 (para el paquete 6): la lista de mazmorras desde los datos propios (sin el motor).
	--   -> { { key, nombre, zona, min, max, tipo ("dungeon" | "raid"), jefes (cuántos) }, ... } (por nivel)
	-- Sin los datos cargados (en combate), lo guardado en la cuenta.
	Lista = function()
		local out = {}
		for _, d in ipairs(D.Lista()) do
			-- (1.5.0, oleada 3: Rutas lee también la entrada: { map, x, y, f } | nil)
			out[#out + 1] = { key = d.key, nombre = d.name, zona = d.zoneName, min = d.minLevel, max = d.maxLevel,
				tipo = d.kind, jefes = d.bosses, entrada = D.Entrada(d.key) }
		end
		return out
	end,
	-- 1.5.7 (P1): la vuelta (Vuelta.lua): la abierta o la recién cerrada, para Lya y Hoy.
	--   -> { key, nombre, mapa, seg, vencidos, total, aprendiendo, muertes, mejor = { link, q }, objetos, abierta, motivo } | nil
	Vuelta = function() return M.Vuelta and M.Vuelta.Publica() or nil end,
}
AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
for k, f in pairs(publico) do AlfaMazmorras[k] = f end

-- 1.3.7: la tarjeta de Hoy («X · 3 misiones para recoger · Prepárame»).
function AlfaMazmorras.Tarjeta()
	local d, modo, mejoras = V.Recomendada()
	if not d or modo == "dentro" then return nil end
	local e = P.Estado(d.key)
	local nombre = d.name or d.key
	local t = { key = d.key, nombre = nombre, modo = modo, recoger = #e.recoger, listas = e.listas, mejoras = mejoras }
	local partes = { nombre }
	if e.listas > 0 then
		partes[2] = N.Plural(e.listas, L["%d lista para entregar"], L["%d listas para entregar"])
		t.accion = { texto = L["Entregar misiones"], alClic = function() P.Entregar(d.key) end }
	elseif #e.recoger > 0 then
		partes[2] = N.Plural(#e.recoger, L["%d misión para recoger"], L["%d misiones para recoger"])
		t.accion = { texto = modo == "pronto" and L["Recoger sus misiones ya"] or L["Prepárame"], alClic = function() P.Preparar(d.key) end }
	elseif modo == "pronto" then
		partes[2] = format(L["desde nivel %d"], d.minLevel or 0)
		t.accion = { texto = L["Ver la mazmorra"], alClic = function() V.AbrirMazmorra(d.key) end }
	else
		t.accion = { texto = L["Llévame a la entrada"], alClic = function() P.Preparar(d.key) end }
	end
	-- 1.7.7 (35): «Monasterio · 4 mejoras para ti» (si ya se contó; nunca se cuenta al pintar Hoy).
	if modo == "nivel" and (mejoras or 0) > 0 then partes[#partes + 1] = N.Plural(mejoras, L["%d mejora para ti"], L["%d mejoras para ti"]) end
	t.titulo = modo == "pronto" and L["Tu siguiente mazmorra"] or L["Tu mazmorra"]
	t.texto = table.concat(partes, " \194\183 ")
	t.abrir = function() V.AbrirMazmorra(d.key) end
	return t
end

-- 1.3.7: dentro de una mazmorra, el siguiente jefe y tus misiones de ahí.
function AlfaMazmorras.Dentro()
	-- Fuera de una instancia no hace falta cargar el Codex (~7 MB).
	if IsInInstance then
		local ok, dentro = pcall(IsInInstance)
		if ok and not N.Secreto(dentro) and not dentro then return nil end
	end
	if not D.Listo() then return nil end
	local key = D.MazmorraActual()
	if not key then return nil end
	-- 1.5.7 (P1, P5): los de ESTA vuelta (Vuelta.lua). total nil: aún no se sabe cuántos tiene
	-- (una de Forever que Alfa aprende); entonces aprendiendo y nunca «ya cayeron todos».
	local Vu = M.Vuelta
	local v, total, aprendiendo
	if Vu then v, total, aprendiendo = Vu.Cuenta(key) else v, total = D.Cuenta(key) end
	local t = { key = key, nombre = D.Nombre(key), vencidos = v, total = total, aprendiendo = aprendiendo or nil }
	local j, i = V.SiguienteJefe(key)
	if j then
		-- (jefe.n: su número en la mazmorra; total: los que se conocen si aún no se sabe)
		t.jefe = { nombre = D.Descubierto(key, j) and j.nombre or format(L["el jefe %d"], i), n = i, vencidos = v,
			total = total or #D.Jefes(key), final = j.final, aprendiendo = aprendiendo or nil }
	end
	t.todos = not j and not aprendiendo and (total or 0) > 0 or nil
	local Ev = M.EnVivo
	local ms = Ev and Ev.LeerMisiones and Ev.LeerMisiones(key) or {}
	t.misiones, t.faltan = {}, 0
	for _, m in ipairs(ms or {}) do
		t.misiones[#t.misiones + 1] = { texto = m.texto, lista = m.lista }
		if not m.lista then t.faltan = t.faltan + 1 end
	end
	local Cr = M.Crono
	local c = Cr and Cr.Estado().dentro
	if c and c.key == key then t.seg = c.seg end
	t.record = Cr and Cr.Record(key) or nil
	t.abrir = function() V.AbrirMazmorra(key, "jefes") end
	return t
end

function AlfaMazmorras.Crono() return M.Crono and M.Crono.Estado() or nil end
function AlfaMazmorras.Historial(n) return M.Historial and M.Historial.Lista(n) or {} end
