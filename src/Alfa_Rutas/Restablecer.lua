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
--   Restablecer.LeerAvance() -> ok          1.7.0: lo que ya hiciste, según el juego, sale de aquí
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
	-- 1.7.8 (27): responde a tu clic (Restablecer, «Empezar desde aquí»): pedido, no «siempre»
	M.Aviso(titulo, texto, { icono = "ic-exito", duracion = 10, pedido = true,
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
	elseif x.tipo == "hacer" and tonumber(x.mision) then
		-- (1.7.0: antes no decía nada: con la misión en tu registro y sin terminar, «hacerla» quedaba atrás y la guía
		-- te mandaba a entregarla)
		return hechaLaMision(tonumber(x.mision)) or (m ~= nil and m.estado == "hecha")
	end
	return nil
end

-- 1.7.0: un paso de una guía de oficio -> true (tu habilidad y tu rango ya lo pasaron), false (te falta) o nil (no
-- habla de eso: los materiales). El nivel que pide un rango no cuenta: con nivel 35, el «Llega a nivel 35» del rango
-- Artesano daba por hecho todo lo de antes, y con Minería 122 te mandaba al mitril.
local function pasoDeOficio(paso, v)
	local r
	for gi, x in ipairs(paso.objetivos or {}) do
		local m = v and v.objetivos[gi]
		if x.tipo ~= "subir" and deHabilidad(x) and not (m and m.estado == "na") then
			if not (m and m.estado == "hecha") then return false end
			r = true
		end
	end
	return r
end

-- Dónde vas: el último paso que el juego ya da por hecho, y lo de antes
-- queda atrás. -> índice | nil
--   * Guía de oficio: lo de antes del primero que le falta a tu habilidad o a tu rango
--     (1.7.0; antes, el último con algo cumplido: un rango aprendido pronto se saltaba lo que faltaba subir).
--   * Guía de niveles (1.3.9, revisión 5): el paso de antes del primero que
--     te falta (una misión que no entregaste ni llevas, o un nivel que aún no
--     tienes). Una misión de mucho más adelante que ya llevas en tu registro
--     no te salta media guía.
function Rb.Detectar()
	local g = guia()
	if not g then return nil end
	local ultimo
	if deOficio(g) then
		for s, paso in ipairs(g.pasos) do
			local r = pasoDeOficio(paso, G().Vista(s))
			if r == false then break end
			if r then ultimo = s end
		end
		return ultimo
	end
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
		if falta then
			-- El primero que te falta: lo de antes queda atrás.
			return ultimo and s > 1 and (s - 1) or nil
		elseif hecho then
			ultimo = s
		end
	end
	return ultimo
end

---------------------------------------------------------------------------
-- Leer mi avance (1.7.0, pedido de Toxic: «si entrego una misión ya no me aparezca; y si no la detecta, que
-- pueda hacer una lectura de la ruta hasta lo que tengo»)
---------------------------------------------------------------------------
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

-- Las misiones de la guía -> cuántas son, cuántas ya entregaste, cuántas llevas
local function cuenta(g)
	local n, hechas, llevas = 0, 0, 0
	for _, q in ipairs(misionesDe(g)) do
		n = n + 1
		if hechaLaMision(q) then hechas = hechas + 1 elseif enRegistro(q) then llevas = llevas + 1 end
	end
	return n, hechas, llevas
end

-- Esa cuenta, en palabras: solo lo que hay («ya entregaste 0 y llevas 4» no lo dice nadie)
function Rb.DiceCuenta(n, hechas, llevas)
	if hechas > 0 and llevas > 0 then
		return format(L["De las %d misiones de aquí, ya entregaste %d y llevas %d en tu registro."], n, hechas, llevas)
	elseif hechas > 0 then
		return format(L["De las %d misiones de aquí, ya entregaste %d."], n, hechas)
	elseif llevas > 0 then
		return format(L["De las %d misiones de aquí, llevas %d en tu registro."], n, llevas)
	end
	return format(L["De las %d misiones de aquí, todavía no llevas ninguna."], n)
end

-- Vuelve a preguntarle al juego qué misiones entregaste y cuáles llevas. No olvida nada tuyo (eso es
-- «Restablecer»): solo quita lo que ya hiciste y sigue en lo primero que te falta de verdad.
function Rb.LeerAvance()
	local g = guia()
	if not g then
		M.Aviso(L["Leer mi avance"], L["No sigues ninguna guía ahora."], { icono = "ic-info" })
		return false
	end
	if enCombate() then
		M.TrasPelea(L["Leer mi avance"], "leerAvance", Rb.LeerAvance, "hago")
		return false
	end
	local Gu, P, H = G(), M.GuiaP, M.Hacer
	local antes = vivo()
	local mia = H and H.Ruta and H.Ruta() ~= nil -- (antes de leer: con todo hecho ya no tiene paso)
	P.OlvidarCompletas()
	P.Pedir(true)
	if mia then
		H.Revisar() -- (lo que ya no llevas sale de la ruta; si era lo último, la cierra y lo dice ella)
		if not H.Ruta() then return true end
		H.Ajustar()
	elseif not (M.AlDia and M.AlDia.DeNivel(g.id) and M.AlDia.Sigue(P.DeGuia(g.id))) then
		-- (una guía de nivel ya va contigo: con leer basta; una de oficio o en su orden se adelanta hasta donde vas)
		local hecho = Rb.Detectar()
		local i = vivo()
		if hecho and i and i <= hecho then Gu.SaltarHasta(math.min(Gu.Total(), hecho + 1)) end
	end
	if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
	local n, hechas, llevas = cuenta(g)
	local partes = {}
	if n > 1 then partes[1] = Rb.DiceCuenta(n, hechas, llevas) end
	local i = vivo()
	local v = i and Gu.Vista(i)
	local que = v and M.Rastreador and M.Rastreador.QueHacer and M.Rastreador.QueHacer(v) or ""
	if que ~= "" then partes[#partes + 1] = format(i ~= antes and L["Ahora te toca: %s."] or L["Sigues en: %s."], que) end
	M.Aviso(L["Leí tu avance"], table.concat(partes, " "), { icono = "ic-exito" })
	return true
end

---------------------------------------------------------------------------
-- Restablecer
---------------------------------------------------------------------------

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
	-- 1.5.6 (G2): que la guía vuelva a seguirte (AlDia.lua); 1.7.0: solo si la llevas en su orden (si no, ya va contigo)
	local g = guia()
	if g and M.AlDia and M.AlDia.DeNivel(g.id) and not M.AlDia.PuedeDeshacer() then
		op[#op + 1] = { valor = function() M.AlDia.Aplicar() end, texto = L["Ponerte al día"], icono = "ic-huella" }
	end
	return op
end
