-- Alfa - Rutas: «Saltar a mi nivel» (toxic3000 / La Jauría). GPL-3.0.
-- 1.4.0 (26)
--
-- Si tu guía va atrás de tu nivel (subiste con mazmorras, en grupo o en otra
-- zona y la guía sigue en lo de antes), el rastreador te lo dice y te ofrece
-- ir a la parte que te toca: «Ya eres nivel 24 y esta parte es para llegar
-- al 22. ¿Saltas al paso 58?». Atrás quiere decir que más adelante hay una
-- meta de «Sube al nivel N» con N menor que tu nivel: la parte que sirve para
-- llegar ahí ya no te hace falta. Se salta hasta el paso que sigue a la
-- última meta de nivel que ya tienes (Restablecer.EmpezarDesde: los pasos de
-- antes quedan omitidos, lo que ya hiciste no se pierde, y con «Deshacer»).
-- Si la guía entera ya te queda chica, propone la siguiente (Siguiente.lua).
--
-- Nunca en combate ni en una guía de oficio (sus metas son de habilidad);
-- con su X se calla para esa guía en la sesión. Ajuste rutas.saltarNivel.
--
--   MiNivel.Destino() -> { paso, titulo, meta, nivel, salto, chica = bool } | nil
--   MiNivel.Aviso(v, live) -> el aviso del rastreador | nil
--   MiNivel.Saltar(d) -> ok

local ADDON, M = ...
local L, N = M.L, M.N
local Mn = {}
M.MiNivel = Mn

N.Fabrica(M.ID, { saltarNivel = true })

local type, ipairs, tonumber, pcall, format = type, ipairs, tonumber, pcall, string.format

local MIN_SALTO = 4 -- pasos: saltar menos que esto no vale la pena decirlo

local function G() return M.Guia end
local function encendido() return N.Ajuste(M.ID .. ".saltarNivel") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function miNivel()
	local I = M.Indice
	local p = I and I.Jugador and I.Jugador() or {}
	return M.num(N.Leer(p.level), 1)
end

-- ¿Es para este personaje? (la meta en la vista del motor)
local function aplica(s, gi)
	local v = G().Vista(s)
	local m = v and v.objetivos[gi]
	return not (m and m.estado == "na")
end

local function deOficio(g)
	for _, paso in ipairs(g.pasos or {}) do
		for _, x in ipairs(paso.objetivos or {}) do
			if x.tipo == "oficio" or (x.tipo == "entrenar" and x.oficio) or (x.tipo == "fabricar" and x.hastaRango) then return true end
		end
	end
	return false
end

local function titulo(s)
	local v = G().Vista(s)
	local t = type(v) == "table" and v.texto
	return (type(t) == "string" and t ~= "") and t or format(L["Paso %d"], s)
end

local guardado -- { clave, d }

function Mn.Destino()
	if not encendido() then return nil end
	local g = G().Actual()
	local live = G().PasoVivo()
	if type(g) ~= "table" or type(g.pasos) ~= "table" or not live then return nil end
	local nivel = miNivel()
	local clave = tostring(g.id) .. ":" .. live .. ":" .. nivel
	if guardado and guardado.clave == clave then return guardado.d end
	local d
	if not deOficio(g) then
		local ultimo, meta, atras
		for s = live, #g.pasos do
			for gi, x in ipairs(g.pasos[s].objetivos or {}) do
				local n = x.tipo == "subir" and tonumber(x.nivel)
				if n and aplica(s, gi) then
					if n <= nivel then
						ultimo, meta = s, n
						if n < nivel then atras = true end
					end
				end
			end
		end
		if ultimo and atras then
			local destino = ultimo + 1
			if destino > #g.pasos then
				d = { chica = true, meta = meta, nivel = nivel }
			elseif destino - live >= MIN_SALTO then
				d = { paso = destino, titulo = titulo(destino), meta = meta, nivel = nivel, salto = destino - live }
			end
		end
	end
	guardado = { clave = clave, d = d }
	return d
end

function Mn.Olvidar() guardado = nil end

function Mn.Saltar(d)
	d = d or Mn.Destino()
	if not (d and d.paso and M.Restablecer) then return false end
	Mn.Olvidar()
	return M.Restablecer.EmpezarDesde(d.paso, true)
end

function Mn.Aviso(v, live)
	if not (v and live and v.index == live) or enCombate() then return nil end
	local d = Mn.Destino()
	if not d then return nil end
	local g = G().Actual()
	local id = type(g) == "table" and tostring(g.id) or "?"
	if d.chica then
		local sig = M.Siguiente and M.Siguiente.Proponer and M.Siguiente.Proponer() or nil
		if not sig then return nil end
		return { tono = "info", icono = "ic-nivel", clave = "rutas.miNivel:" .. id,
			titulo = L["Esta guía ya te queda chica"],
			texto = format(L["Ya eres nivel %d: lo que falta de esta guía es para llegar al %d. Lo que sigue para tu nivel: %s."], d.nivel, d.meta, sig.nombre),
			uno = { L["Seguir con la siguiente"], function() M.Siguiente.Seguir(sig) end } }
	end
	return { tono = "info", icono = "ic-nivel", clave = "rutas.miNivel:" .. id,
		titulo = L["Tu guía va atrás de tu nivel"],
		texto = format(L["Ya eres nivel %d y esta parte de la guía es para llegar al %d. La que te toca empieza en el paso %d: %s."],
			d.nivel, d.meta, d.paso, d.titulo),
		uno = { L["Saltar a mi nivel"], function() Mn.Saltar(d) end } }
end

for _, msg in ipairs({ "ALFA_GUIA", "ALFA_GUIA_PASO", "ALFA_GUIA_OMITIDO" }) do N.Escuchar(msg, Mn.Olvidar) end
N.Evento("PLAYER_LEVEL_UP", Mn.Olvidar)
