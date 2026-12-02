-- Alfa - Rutas: «Ponerte al día» con una guía de nivel (toxic3000 / La Jauría).
-- GPL-3.0. 1.5.6 (G2)
--
-- Quien abre la guía de su nivel a medio camino (subió por su cuenta, o la cerró y
-- volvió: el caso de Toxic, 50 de 408 pasos) encontraba el 17-22 % de los pasos
-- imposibles: «Entrega…» de misiones que no lleva (las tomó otra guía), «Acepta…» de
-- cadenas cuyas previas hizo de otra forma. Tenía que omitirlos uno por uno.
--
-- «Ponerte al día» recorre la guía como la jugarías desde hoy (lo que ya entregaste y
-- lo que llevas en tu registro, del juego) y deja FUERA DE TU CAMINO cada meta que no se
-- puede cumplir dentro de esta guía:
--   * aceptar una misión con previas que no hiciste y que esta guía no toma antes;
--   * aceptar una misión que ya es gris para tu nivel (no te da experiencia);
--   * hacer o entregar una misión que no llevas y que esta guía no toma antes.
-- Lo hecho no se toca. Si después tomas esa misión (o ya la entregaste), su meta vuelve
-- sola (MotorPasos.lua: `g.fuera`, por meta). Con aviso y «Deshacer».
-- Se pide desde el menú de la guía del rastreador y, al abrir una guía de nivel con
-- varios pasos así, Alfa lo pregunta una vez.
--
--   AlDia.Calcular(id?) -> { { i, j, q, clave, motivo }, ... }, pasos   (lo de la guía activa)
--   AlDia.Aplicar(sinPreguntar) -> n pasos | false
--   AlDia.Deshacer() -> bool         AlDia.PuedeDeshacer() -> bool
--   AlDia.Revisar(id)   (al abrir una guía: pregunta si hace falta)

local ADDON, M = ...
local L, N = M.L, M.N
local Ad = {}
M.AlDia = Ad

local type, ipairs, next = type, ipairs, next

Ad.PREGUNTAR = 3 -- metas fuera de tu camino que hacen preguntar al abrir la guía

local function G() return M.Guia end
local function P() return M.GuiaP end
local function Cp() return N.Cliente end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function nombre(a)
	local n = a and (a.titulo or G().Titulo(a.id))
	if type(n) ~= "string" or n == "" then n = L["Tu guía"] end
	return n
end

local function deNivel(id)
	local f = G().Ficha(id)
	return f ~= nil and (f.categoria or "nivel") == "nivel" and not (P().OficioDe and P().OficioDe(id))
end

local function miNivel()
	return N.LeerNumero and N.LeerNumero(UnitLevel and UnitLevel("player")) or 1
end

---------------------------------------------------------------------------
-- Qué ya no se puede
---------------------------------------------------------------------------
-- ¿Le falta alguna previa (según lo que ya hiciste y lo que la guía hará antes)?
local function faltanPrevias(m, hecha, llevas)
	for _, a in ipairs(m.antes or {}) do
		if a > 0 and not hecha(a) then return true end
		if a < 0 and not (llevas(-a) or hecha(-a)) then return true end
	end
	for _, grupo in ipairs(m.antesUna or {}) do
		local una = false
		for _, a in ipairs(grupo) do if hecha(a) then una = true break end end
		if not una then return true end
	end
	return false
end

function Ad.Calcular(id)
	local Gu, Pm, C = G(), P(), Cp()
	local a = Gu.Actual()
	if id and a and a.id ~= id then return nil end
	local d = Pm.AD and Pm.AD()
	if not (a and d and C and C.MisionHecha and C.EnMision) then return nil end
	Pm.Evaluar()
	local g = Pm.DeGuia(a.id)
	local gris = d.NivelGris and d.NivelGris(miNivel()) or nil
	local tomadas, entregadas = {}, {}
	local function hecha(q) return entregadas[q] or C.MisionHecha(q) and true or false end
	local function llevas(q) return tomadas[q] or C.EnMision(q) and true or false end
	local out, pasos, visto = {}, 0, {}
	for i, paso in ipairs(a.pasos) do
		local ep = Gu.EstadoPaso(i)
		if ep ~= "na" and ep ~= "omitido" then
			for j, o in ipairs(paso.objetivos) do
				local q, t = o.mision, o.tipo
				if q and (t == "aceptar" or t == "hacer" or t == "entregar") then
					local e = Pm.EstadoObjetivo(o, g, paso, j)
					if e == "hecha" then
						if t == "entregar" then entregadas[q] = true tomadas[q] = nil
						elseif t == "aceptar" and not hecha(q) then tomadas[q] = true end
					elseif e ~= "na" and e ~= "omitida" and not o.opcional then
						local motivo
						if t == "aceptar" then
							if not (hecha(q) or llevas(q)) then
								local m = d.Mision(q)
								if m and faltanPrevias(m, hecha, llevas) then motivo = "previas"
								elseif m and gris and m.nivel and m.nivel <= gris then motivo = "gris"
								else tomadas[q] = true end
							end
						elseif t == "hacer" then
							if not (hecha(q) or llevas(q)) then motivo = "sinTomar" end
						elseif not hecha(q) then
							if llevas(q) then entregadas[q] = true tomadas[q] = nil else motivo = "sinTomar" end
						end
						if motivo then
							out[#out + 1] = { i = i, j = j, q = q, clave = paso.clave .. "#" .. j, motivo = motivo }
							if not visto[i] then visto[i] = true pasos = pasos + 1 end
						end
					end
				end
			end
		end
	end
	return out, pasos
end

---------------------------------------------------------------------------
-- Aplicar y deshacer
---------------------------------------------------------------------------
local function avisar(n, a)
	M.Aviso(L["Te puse al día"], M.Plural(n, L["Salté %d paso que hiciste por otro camino o que ya no puedes hacer en esta guía."],
		L["Salté %d pasos que hiciste por otro camino o que ya no puedes hacer en esta guía."]),
		{ icono = "ic-exito", duracion = 10, importante = "siempre",
			accion = { texto = L["Deshacer"], alClic = function() Ad.Deshacer() end } })
end

local function hacer()
	local Gu, Pm = G(), P()
	local a = Gu.Actual()
	if not a then return false end
	local lista, pasos = Ad.Calcular(a.id)
	if not lista then return false end
	if #lista == 0 then
		M.Aviso(L["Ponerte al día"], L["Tu guía ya está al día: todo lo que sigue lo puedes hacer."], { icono = "ic-exito" })
		return 0
	end
	local g = Pm.DeGuia(a.id, true)
	if type(g.fuera) ~= "table" then g.fuera = {} end
	local claves = {}
	for _, x in ipairs(lista) do
		if not g.fuera[x.clave] then
			g.fuera[x.clave] = true
			claves[#claves + 1] = x.clave
		end
	end
	g.alDia = { claves = claves, n = pasos }
	g.alDiaPreguntado = true
	Pm.Olvidar(a.id)
	Pm.Pedir(true)
	avisar(pasos, a)
	if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
	return pasos
end

function Ad.Aplicar(sinPreguntar)
	local a = G().Actual()
	if not a then
		M.Aviso(L["Ponerte al día"], L["No sigues ninguna guía ahora."], { icono = "ic-info" })
		return false
	end
	if enCombate() then
		M.TrasPelea(L["Ponerte al día"], "alDia", function() Ad.Aplicar(true) end, "hago")
		return false
	end
	return hacer()
end

function Ad.PuedeDeshacer()
	local a = G().Actual()
	local g = a and P().DeGuia(a.id)
	return g ~= nil and type(g.alDia) == "table" and type(g.alDia.claves) == "table" and #g.alDia.claves > 0
end

function Ad.Deshacer()
	local a = G().Actual()
	local Pm = P()
	local g = a and Pm.DeGuia(a.id)
	if not (g and type(g.alDia) == "table" and type(g.fuera) == "table") then return false end
	for _, k in ipairs(g.alDia.claves or {}) do g.fuera[k] = nil end
	if not next(g.fuera) then g.fuera = nil end
	g.alDia = nil
	Pm.Olvidar(a.id)
	Pm.Pedir(true)
	M.Aviso(L["Volvió como estaba"], nombre(a), { icono = "ic-exito" })
	if M.Rastreador and M.Rastreador.Luego then M.Rastreador.Luego() end
	return true
end

---------------------------------------------------------------------------
-- Al abrir una guía de nivel: si hay varios pasos así, se pregunta (una vez por guía)
---------------------------------------------------------------------------
-- porEntrada: la guía volvió (o Alfa te la eligió) al entrar, sin que la pidieras. Entonces
-- la pregunta no rompe el silencio de la entrada (1.3.3): queda en «Mientras entrabas»
-- de Hoy, con su botón (1.5.6, integración: prueba_133_hoy).
function Ad.Revisar(id, porEntrada)
	local Gu, Pm = G(), P()
	local a = Gu.Actual()
	if not (a and (not id or a.id == id) and deNivel(a.id)) then return false end
	if enCombate() then return false end
	local g = Pm.DeGuia(a.id)
	if g and g.alDiaPreguntado then return false end
	local lista, pasos = Ad.Calcular(a.id)
	if not lista or #lista < Ad.PREGUNTAR then return false end
	g = Pm.DeGuia(a.id, true)
	g.alDiaPreguntado = true
	local titulo = L["¿Te pongo al día?"]
	local texto = M.Plural(pasos,
		L["%d paso de esta guía ya no lo puedes hacer (misiones que hiciste por otro camino o que ya no te dan experiencia). Lo salto por ti y puedes deshacerlo."],
		L["%d pasos de esta guía ya no los puedes hacer (misiones que hiciste por otro camino o que ya no te dan experiencia). Los salto por ti y puedes deshacerlo."])
	local accion = { texto = L["Ponerme al día"], alClic = function() Ad.Aplicar() end }
	if porEntrada and type(N.GuardarAlEntrar) == "function" then
		N.GuardarAlEntrar({ id = "rutas.alDia", titulo = titulo, texto = texto, icono = "ic-ruta",
			accion = accion, origen = "rutas" })
		return true
	end
	M.Aviso(titulo, texto, { icono = "ic-ruta", duracion = 20, importante = "siempre", accion = accion })
	return true
end

N.Escuchar("ALFA_GUIA", function(id)
	if not id then return end
	local Pm = P()
	local porEntrada = Pm and Pm.porEntrada and true or false
	local fn = function() Ad.Revisar(id, porEntrada) end
	if N.AlLibre then N.AlLibre("rutas.alDia", fn) else N.Despues(2, fn) end
end)
