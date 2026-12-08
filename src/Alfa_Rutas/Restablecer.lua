-- Alfa - Rutas: restablecer una guía y empezar desde un paso (toxic3000 / La
-- Jauría). GPL-3.0. 1.3.9 (pedido de Toxic)
--
-- «Por error omití la de minería y ya no puedo regresar a cierto paso»:
--   * Restablecer esta guía: olvida lo omitido y lo marcado a mano (pasos,
--     metas y las misiones omitidas de esta guía) y vuelve a ubicarte solo:
--     el último paso que el juego ya da por hecho (una meta de habilidad o de
--     «craftear hasta N» que tu oficio ya pasó, un nivel que ya tienes, una
--     misión ya entregada o que llevas en tu registro) y todo lo de antes
--     queda atrás; la guía sigue en el primero que te falta.
--   * Empezar desde este paso: la guía sigue desde el paso que elijas (los
--     de antes quedan omitidos; los de después se abren otra vez).
-- Los dos con confirmación y «Deshacer» (vuelve todo como estaba: lo
-- omitido, lo marcado y el paso). Se piden desde el menú de la guía del
-- rastreador, el clic derecho de un paso (rastreador, detalle y ventana de
-- guía), la pestaña de la ventana de guía, Planes y /alfa guia restablecer.
-- 1.5.0: sobre el motor propio (AlfaGuia, Motor.lua); lo guardado de cada
-- guía está en AlfaCharDB.guia.guias[id].
--
--   Restablecer.Restablecer(sinPreguntar) -> ok
--   Restablecer.Detectar() -> paso | nil      hasta dónde lo de antes queda atrás
--   Restablecer.EmpezarDesde(paso, sinPreguntar) -> ok
--   Restablecer.Deshacer() -> ok             Restablecer.PuedeDeshacer() -> bool

local ADDON, M = ...
local L, N, K = M.L, M.N, M.K
local Rb = {}
M.Restablecer = Rb

local type, ipairs, tonumber = type, ipairs, tonumber
local format = string.format

local function G() return M.Guia end
local function CP() return N.Cliente end

local function guia()
	local g = G()
	return g and g.Actual and g.Actual() or nil
end

local function nombre(g)
	local n = g and (g.titulo or G().Titulo(g.id))
	if type(n) ~= "string" or n == "" then n = L["Tu guía"] end
	return n
end

local function vivo() return (G().PasoVivo()) end

-- Las misiones de la guía (para volver a abrir las que omitiste).
local function misionesDe(g)
	local out, visto = {}, {}
	for _, s in ipairs(g and g.pasos or {}) do
		for _, x in ipairs(s.objetivos or {}) do
			local q = tonumber(x.mision)
			if q and not visto[q] then visto[q] = true out[#out + 1] = q end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Deshacer: una foto de lo que la guía guardaba (AlfaCharDB.guia.guias[id])
---------------------------------------------------------------------------
local foto

local function guardado()
	local P = M.GuiaP
	return P and P.Estado and P.Estado() or nil
end

local function tomarFoto(g, que)
	local e = guardado()
	if not (g and e) then return nil end
	local f = { id = g.id, que = que, guia = e.guias[g.id] and M.Copia(e.guias[g.id]) or nil, misiones = {},
		vivo = vivo(), vista = G().Indice() }
	for _, q in ipairs(misionesDe(g)) do
		if G().MisionOmitida(q) then f.misiones[#f.misiones + 1] = q end
	end
	return f
end

function Rb.PuedeDeshacer()
	local g = guia()
	return foto ~= nil and g ~= nil and g.id == foto.id
end

function Rb.Deshacer()
	local g, e = guia(), guardado()
	if not (foto and g and e and g.id == foto.id) then return false end
	local f = foto
	foto = nil
	e.guias[f.id] = f.guia and M.Copia(f.guia) or nil
	for _, q in ipairs(f.misiones) do G().OmitirMision(q, true) end
	local P = M.GuiaP
	P.Olvidar(f.id)
	P.Pedir(true)
	-- y el paso que mirabas
	if f.vista and f.vista ~= vivo() then G().Ir(f.vista) end
	M.Aviso(L["Volvió como estaba"], nombre(g), { icono = "ic-exito" })
	if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
	return true
end

local function avisoConDeshacer(titulo, texto)
	M.Aviso(titulo, texto, { icono = "ic-exito", duracion = 10, importante = "siempre",
		accion = { texto = L["Deshacer"], alClic = function() Rb.Deshacer() end } })
end

---------------------------------------------------------------------------
-- Dónde vas, según el juego
---------------------------------------------------------------------------
-- Metas que el juego contesta siempre (tu nivel y tu oficio no bajan).
local function deHabilidad(x)
	return x.tipo == "subir" or x.tipo == "oficio" or (x.tipo == "entrenar" and x.oficio ~= nil)
		or (x.tipo == "fabricar" and x.hastaRango ~= nil)
end

local function hechaLaMision(q)
	local Cp = CP()
	return Cp and Cp.MisionHecha and Cp.MisionHecha(q) and true or false
end
local function enRegistro(q)
	local Cp = CP()
	return Cp and Cp.EnMision and Cp.EnMision(q) and true or false
end

-- ¿Es guía de oficio? (metas de habilidad o de «craftear hasta N»).
local function deOficio(g)
	for _, paso in ipairs(g.pasos or {}) do
		for _, x in ipairs(paso.objetivos or {}) do
			if x.tipo ~= "subir" and deHabilidad(x) then return true end
		end
	end
	return false
end

-- Una meta que el juego puede contestar: true (hecha), false (te falta) o
-- nil (no dice nada: un viaje, una nota...). m = la misma meta en la vista.
local function segunElJuego(x, m)
	if deHabilidad(x) then
		return m ~= nil and m.estado == "hecha"
	elseif (x.tipo == "entregar" or x.tipo == "aceptar") and tonumber(x.mision) then
		local q = tonumber(x.mision)
		return hechaLaMision(q) or (x.tipo == "aceptar" and enRegistro(q))
	end
	return nil
end

-- Dónde vas: el último paso que el juego ya da por hecho, y lo de antes
-- queda atrás. -> índice | nil
--   * Guía de oficio: el último con una meta de habilidad, de «craftear
--     hasta N» o de nivel cumplida (tu habilidad no baja).
--   * Guía de niveles (1.3.9, revisión 5): el paso de antes del primero que
--     te falta (una misión que no entregaste ni llevas, o un nivel que aún no
--     tienes). Una misión de mucho más adelante que ya llevas en tu registro
--     no te salta media guía.
function Rb.Detectar()
	local g = guia()
	if not g then return nil end
	local oficio = deOficio(g)
	local ultimo
	for s, paso in ipairs(g.pasos or {}) do
		local hecho, falta = false, false
		local v = G().Vista(s)
		for gi, x in ipairs(paso.objetivos or {}) do
			local m = v and v.objetivos[gi]
			if not (m and m.estado == "na") then
				local r = segunElJuego(x, m)
				if r == true then hecho = true elseif r == false then falta = true end
			end
		end
		if oficio then
			if hecho then ultimo = s end
		elseif falta then
			-- El primero que te falta: lo de antes queda atrás.
			return ultimo and s > 1 and (s - 1) or nil
		elseif hecho then
			ultimo = s
		end
	end
	return ultimo
end

---------------------------------------------------------------------------
-- Restablecer
---------------------------------------------------------------------------
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function hacerRestablecer()
	local g = guia()
	if not g then return false end
	foto = tomarFoto(g, "restablecer")
	-- 1. Olvidar todo lo tuyo de esta guía (también las misiones omitidas).
	for _, q in ipairs(foto and foto.misiones or {}) do G().OmitirMision(q, false) end
	G().Reiniciar(g.id)
	-- 2. Ubicarte: lo de antes del último paso hecho queda atrás.
	local hecho = Rb.Detectar()
	if hecho then G().SaltarHasta(math.min(G().Total(), hecho + 1)) end
	local i = vivo()
	local v = i and G().Vista(i)
	local donde = v and type(v.texto) == "string" and v.texto ~= "" and format(L["Sigues en: %s."], v.texto) or L["Tu guía quedó al día."]
	avisoConDeshacer(format(L["Restableciste %s"], nombre(g)), donde)
	if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
	return true
end

function Rb.Restablecer(sinPreguntar)
	local g = guia()
	if not g then
		M.Aviso(L["Restablecer esta guía"], L["No sigues ninguna guía ahora."], { icono = "ic-info" })
		return false
	end
	if enCombate() then
		M.TrasPelea(L["Restablecer esta guía"], "restablecer", function() Rb.Restablecer(sinPreguntar) end, sinPreguntar and "hago" or "pregunto")
		return false
	end
	if sinPreguntar then return hacerRestablecer() end
	K.Dialogo({
		titulo = format(L["¿Restablecer %s?"], nombre(g)),
		texto = L["Olvido lo que omitiste y marcaste a mano en esta guía, y te ubico solo por lo que ya llevas: tu habilidad del oficio, tu nivel y tus misiones. Puedes deshacerlo."],
		aceptar = L["Restablecer"], alAceptar = hacerRestablecer,
	})
	return true
end

---------------------------------------------------------------------------
-- Empezar desde un paso
---------------------------------------------------------------------------
local function hacerDesde(paso)
	local g = guia()
	if not (g and g.pasos and g.pasos[paso]) then return false end
	foto = tomarFoto(g, "desde")
	-- Los de este paso en adelante que omitiste se abren otra vez.
	for s = paso, #g.pasos do
		if G().Omitido(s) then G().Desomitir(s) end
	end
	-- Los de antes quedan atrás (omitidos, sin borrar lo que ya hiciste).
	local i = vivo()
	if i and i < paso then G().SaltarHasta(paso) end
	if M.AlDia then M.AlDia.Pedir(paso) end -- 1.5.9b: una guía de nivel sigue desde ahí (no va en orden)
	G().Ir(paso)
	local v = G().Vista(paso)
	avisoConDeshacer(L["La guía sigue desde aquí"], v and type(v.texto) == "string" and v.texto ~= "" and v.texto or format(L["Paso %d"], paso))
	if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
	return true
end

function Rb.EmpezarDesde(paso, sinPreguntar)
	paso = tonumber(paso)
	local g = guia()
	if not (paso and g and g.pasos and g.pasos[paso]) then return false end
	if enCombate() then
		M.TrasPelea(L["Empezar desde este paso"], "empezarDesde", function() Rb.EmpezarDesde(paso, sinPreguntar) end, sinPreguntar and "hago" or "pregunto")
		return false
	end
	if sinPreguntar then return hacerDesde(paso) end
	local v = G().Vista(paso)
	K.Dialogo({
		titulo = L["¿Empezar desde este paso?"],
		texto = format(L["La guía sigue desde «%s». Los pasos de antes quedan omitidos (lo que ya hiciste no se pierde) y puedes deshacerlo."],
			v and v.texto or format(L["Paso %d"], paso)),
		aceptar = L["Empezar desde aquí"], alAceptar = function() hacerDesde(paso) end,
	})
	return true
end

-- Para los menús: las dos opciones (la de un paso, si se da).
function Rb.Opciones(paso)
	local op = {}
	if paso and paso ~= vivo() then
		op[#op + 1] = { valor = function() Rb.EmpezarDesde(paso) end, texto = L["Empezar desde este paso"], icono = "ic-huella" }
	end
	op[#op + 1] = { valor = function() Rb.Restablecer() end, texto = L["Restablecer esta guía"], icono = "ic-ruta" }
	-- 1.5.6 (G2): saltar lo que ya no puedes hacer en esta guía (AlDia.lua)
	if M.AlDia then op[#op + 1] = { valor = function() M.AlDia.Aplicar() end, texto = L["Ponerte al día"], icono = "ic-huella" } end
	return op
end
