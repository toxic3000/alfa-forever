-- Alfa - Builds: pesos de estadísticas de cada build (toxic3000 / La Jauría). GPL-3.0.
--
-- Cada build trae su escala: los pesos de Alfa para su rama y tu nivel
-- (N.Equipo.Pesos, PesosAlfa.lua) ajustados por su estilo y su objetivo
-- (M.AJUSTE_PESOS) y por los suyos propios (build.pesos.mult). Al activarla
-- se le da a N.Equipo (E.PonerPesos("build", ...)): así las flechas de mejora
-- de las bolsas, «Ponte esto» y lo demás de Alfa la usan. Se recuerda por
-- personaje y se vuelve a poner al entrar y al subir de nivel (1.4.8: antes
-- se guardaba como una escala del motor).
--
--   P.Pesos(build) -> weights | nil
--   P.Activar(build) -> ok, texto
--   P.Desactivar() ; P.Activa() -> build id | nil
--   P.Orden(build) -> { { clave, peso, relativo } } para dibujar barras
--   1.7.7 (31): P.Fuente() ; P.Manda(build) ; P.UsarMiPlan()   (abajo)

local ADDON, M = ...
local N, L = M.N, M.L
local P = {}
M.Pesos = P

local DUENO = "build"

local function equipo() return N.Equipo end

local function datos() return N.DatosPersonaje(M.ID) end

function P.Pesos(b)
	local E = equipo()
	if not (b and E) then return nil end
	local nivel = E.Jugador().nivel or UnitLevel("player") or 1
	local base = (b.pesos and b.pesos.base) or b.spec
	local w = E.Pesos(b.clase, base, nivel)
	if not w then return nil end
	local out = {}
	for k, v in pairs(w) do out[k] = v end
	local function aplicar(mult)
		if type(mult) ~= "table" then return end
		for k, m in pairs(mult) do if out[k] then out[k] = out[k] * m end end
	end
	aplicar(M.AJUSTE_PESOS[b.estilo])
	aplicar(M.AJUSTE_PESOS[b.objetivo])
	aplicar(b.pesos and b.pesos.mult)
	if b.pesos and type(b.pesos.fijo) == "table" then
		for k, v in pairs(b.pesos.fijo) do out[k] = v end
	end
	-- Redondeo a 3 decimales: así lo que se ve coincide con lo usado.
	for k, v in pairs(out) do out[k] = math.floor(v * 1000 + 0.5) / 1000 end
	return out
end

local function poner(b)
	local E = equipo()
	local w = E and P.Pesos(b)
	if not w then return false end
	E.PonerPesos(DUENO, w, b.titulo or b.id, (b.pesos and b.pesos.base) or b.spec)
	return true
end

function P.Activar(b)
	if not equipo() then return false, L["El sistema de equipo de Alfa no está disponible."] end
	if not poner(b) then return false, L["Esta clase no tiene pesos de estadísticas en Alfa."] end
	local d = datos()
	-- Lo de antes de la 1.4.8 (la escala del motor) ya no se usa.
	if d.escala and d.escalaClase and N.Ajuste("gear.spec." .. d.escalaClase) == "custom:" .. d.escala then
		N.PonerAjuste("gear.spec." .. d.escalaClase, "auto")
	end
	-- 1.7.7 (31): activar tu plan manda sobre una rama elegida antes en Ajustes (gear.spec.<CLASE>), que ganaba sin verse.
	-- Sin migración: quien nunca activa un plan conserva su ajuste.
	local ruta = b.clase and ("gear.spec." .. b.clase)
	local antes = ruta and N.Ajuste(ruta)
	if type(antes) == "string" and antes ~= "auto" then N.PonerAjuste(ruta, "auto") end
	d.escala = nil
	d.escalaClase, d.escalaBuild = b.clase, b.id
	return true, string.format(L["Pesos de %s activos: las flechas de mejora ya los usan."], b.titulo or b.id)
end

function P.Desactivar()
	local d = datos()
	local E = equipo()
	if E then E.QuitarPesos(DUENO) end
	if d.escala and d.escalaClase and N.Ajuste("gear.spec." .. d.escalaClase) == "custom:" .. d.escala then
		N.PonerAjuste("gear.spec." .. d.escalaClase, "auto")
	end
	d.escala, d.escalaBuild = nil, nil
end

-- El build cuyos pesos usa N.Equipo ahora.
function P.Activa()
	local d = datos()
	local E = equipo()
	if not (d.escalaBuild and E and E.PesosDe(DUENO)) then return nil end
	if d.escalaClase and d.escalaClase ~= M.ClaseJugador() then return nil end
	return d.escalaBuild
end

-- 1.7.7 (31): con qué rama compara Alfa tu equipo y de dónde sale: una sola respuesta (la de N.Equipo.Rama).
--   P.Fuente() -> fuente ("build" | "ajuste" | "talentos" | "fabrica"), etiqueta de la rama, clave, texto para el jugador
--   P.Manda(b) -> bool   el plan b es el que de verdad usan las flechas (activo y sin un ajuste que gane)
--   P.UsarMiPlan() -> ok  deja la rama de Ajustes en automático para que mande el plan activo
local TEXTO_FUENTE = {
	build = L["Comparo tu equipo con la rama de tu plan: %s."],
	ajuste = L["Comparo tu equipo con %s, la rama que elegiste en Ajustes."],
	talentos = L["Comparo tu equipo con %s, la rama donde tienes más talentos."],
	fabrica = L["Comparo tu equipo con %s, la rama de fábrica de tu clase."],
}
function P.Fuente()
	local E = equipo()
	if not (E and E.Rama) then return nil end
	local clave, etiqueta, fuente = E.Rama()
	if not fuente then return nil end
	local t = TEXTO_FUENTE[fuente]
	return fuente, etiqueta, clave, t and string.format(t, tostring(etiqueta or clave)) or nil
end

function P.Manda(b)
	if not (b and P.Activa() == b.id) then return false end
	return (P.Fuente()) == "build"
end

function P.UsarMiPlan()
	local E = equipo()
	local yo = E and E.Jugador and E.Jugador()
	if not (yo and yo.clase and P.Activa()) then return false end
	N.PonerAjuste("gear.spec." .. yo.clase, "auto")
	return true
end

-- Al entrar y al subir de nivel (los pesos cambian por tramos de nivel): el
-- build recordado vuelve a darle sus pesos a N.Equipo.
function P.Renovar()
	local d = datos()
	local b = d.escalaBuild and M.Build(d.escalaBuild)
	if b and b.clase == M.ClaseJugador() then poner(b) end
end

-- Pesos para mostrar: el de cada estadística de la prioridad del build,
-- relativo al mayor "por pieza típica" (un punto de crítico no vale lo mismo
-- que un punto de fuerza, así que se escala por lo que suele traer un objeto).
local TIPICO = {
	str = 10, agi = 10, sta = 10, int = 10, spi = 10, armor = 200, ap = 20, rap = 20, sp = 12, heal = 22,
	crit = 1, hit = 1, spellCrit = 1, spellHit = 1, mp5 = 4, hp5 = 4, defense = 8, dodge = 1, parry = 1,
	block = 1, blockValue = 15, dps = 3, rdps = 3,
}
function P.Orden(b)
	local w = P.Pesos(b) or {}
	local lista, top = {}, 0
	for _, k in ipairs(b.stats or {}) do
		local v = (w[k] or 0) * (TIPICO[k] or 1)
		lista[#lista + 1] = { clave = k, peso = w[k], valor = v }
		if v > top then top = v end
	end
	for i, e in ipairs(lista) do
		-- El orden manda (lo eligió una persona): la barra baja con la posición.
		local porPos = 1 - (i - 1) * 0.14
		e.relativo = top > 0 and math.max(0.12, math.min(porPos, (e.valor / top) * 0.5 + porPos * 0.5)) or porPos
	end
	return lista
end
