-- Alfa - Comodidades: lo que la guía te pide más adelante, guardado (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo que un paso de la guía de Alfa (AlfaGuia) desde el vivo en adelante pide
-- en tus bolsas (lo que hay que usar, juntar, comprar o fabricar, y lo que
-- empieza una misión que vas a aceptar) se cuida:
--   * nunca se vende como basura ni se tira (el protector «guia» de
--     AlfaComodidades.Proteger, el que ya respetan Mercader, Bolsas y Candado);
--   * su globo dice qué paso lo pide («Para la guía: lo pide el paso 12»), en
--     color de alerta mientras tienes abierto un comerciante;
--   * al abrir un comerciante con alguno que se pueda vender en tus bolsas,
--     una línea en tu chat lo nombra antes de que se vaya por error.
-- La lista se rehace cuando cambia el paso o la guía (ALFA_GUIA_PASO,
-- ALFA_GUIA, ALFA_GUIA_AVANCE), nunca al pasar el ratón.
-- Mientras el motor siga cargado, lo suyo manda (su guía y su protector).
--
--   PD.Paso(id) -> número del paso que lo pide | nil
--   PD.Linea(id) -> texto, r, g, b | nil
--   PD.PorVender() -> { { item, link }, ... }

local ADDON, M = ...
local N, L = M.N, M.L
local Ca = M.Calidad

local type, ipairs, pairs, rawget, pcall, tonumber = type, ipairs, pairs, rawget, pcall, tonumber
local format, concat = string.format, table.concat

local PD = {}
M.ParaDespues = PD

local CON_OBJETO = { usar = true, juntar = true, comprar = true, fabricar = true }

local guardados -- id -> paso
local enComerciante = false

local function hayMotor()
	local B = rawget(_G, "AlfaBase")
	local f = type(B) == "table" and rawget(B, "MotorTiene")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f, "QoL")
	return ok and si == true
end
PD.HayMotor = hayMotor

local function guia() local G = rawget(_G, "AlfaGuia") return type(G) == "table" and G or nil end

local function armar()
	local t = {}
	local G = guia()
	local a = G and G.Actual and G.Actual()
	if not (type(a) == "table" and type(a.pasos) == "table") then return t, true end
	local desde = (G.Indice and G.Indice()) or 1
	local AD = rawget(_G, "AlfaDatos")
	-- 1.7.9 (51): AD.Mision carga los datos de Alfa si no estaban; aquí no (esto lo pide hasta un globo o buscar en tus
	-- bolsas): sin ellos falta lo que empieza una misión, y la lista no se guarda hasta que estén.
	local conDatos = type(AD) == "table" and AD.Mision and AD.Listo and AD.Listo() and true or false
	for i = tonumber(desde) or 1, #a.pasos do
		local paso = a.pasos[i]
		local omitido = G.Omitido and G.Omitido(i)
		if type(paso) == "table" and type(paso.objetivos) == "table" and not omitido then
			-- 1.5.0 (barrido de paridad: abrir las bolsas dejaba megas de basura): solo el
			-- paso vivo mira qué metas ya están hechas (G.MetaHecha arma la vista del paso
			-- entera en cada meta, y esto recorría así toda la guía tras cada
			-- QUEST_LOG_UPDATE). Lo de los pasos de más adelante cuenta como pendiente: se
			-- cuida de más, nunca de menos.
			local vivo = i == (tonumber(desde) or 1)
			for j, o in ipairs(paso.objetivos) do
				local hecha = vivo and G.MetaHecha and G.MetaHecha(i, j)
				if not hecha then
					local id = tonumber(o.objeto)
					if id and CON_OBJETO[o.tipo] and not t[id] then t[id] = i end
					-- lo que empieza una misión que el paso acepta
					if o.tipo == "aceptar" and o.mision and conDatos then
						local m = AD.Mision(o.mision)
						for _, x in ipairs(m and m.conObjeto or {}) do
							if not t[x] then t[x] = i end
						end
					end
				end
			end
		end
	end
	return t, conDatos
end

local function lista()
	if not guardados then
		local ok, t, completa = pcall(armar)
		if ok and not completa then return t end -- (sin los datos: sirve ahora, no se guarda)
		guardados = ok and t or {}
	end
	return guardados
end
function PD.Olvidar() guardados = nil end

function PD.Paso(id)
	if type(id) ~= "number" then return nil end
	return lista()[id]
end

function PD.Linea(id)
	local s = PD.Paso(id)
	if not s then return nil end
	local K = N.Kit
	if enComerciante then
		local r, g, b = 1, 0.6, 0.25
		if K and K.Color then r, g, b = K.Color("aviso") end
		return format(L["No lo vendas: lo pide el paso %d de la guía"], s), r, g, b
	end
	local r, g, b = 1, 0.82, 0
	if K and K.Acento then r, g, b = K.Acento() end
	return format(L["Para la guía: lo pide el paso %d"], s), r, g, b
end

function PD.PorVender()
	local out, visto = {}, {}
	local C = rawget(_G, "C_Container")
	if not (type(C) == "table" and C.GetContainerNumSlots and C.GetContainerItemInfo) then return out end
	for bolsa = 0, (tonumber(rawget(_G, "NUM_BAG_SLOTS")) or 4) + 1 do
		local okN, n = pcall(C.GetContainerNumSlots, bolsa)
		for ranura = 1, okN and N.LeerNumero(n) or 0 do
			local ok, info = pcall(C.GetContainerItemInfo, bolsa, ranura)
			local id = ok and type(info) == "table" and N.LeerNumero(info.itemID) or nil
			if id and not visto[id] and not N.Leer(info.hasNoValue) and PD.Paso(id) then
				visto[id] = true
				out[#out + 1] = { item = id, link = N.Leer(info.hyperlink) }
			end
		end
	end
	return out
end

local function cambio() guardados = nil end
for _, m in ipairs({ "ALFA_GUIA_PASO", "ALFA_GUIA", "ALFA_GUIA_AVANCE" }) do N.Escuchar(m, cambio) end
N.Evento("QUEST_LOG_UPDATE", cambio)

N.Evento("MERCHANT_SHOW", function()
	enComerciante = true
	if hayMotor() then return end
	local l = PD.PorVender()
	if #l == 0 then return end
	local nombres = {}
	for i, x in ipairs(l) do nombres[i] = x.link or tostring(x.item) end
	N.Imprimir(format(L["Guarda para la guía: %s. Un paso de más adelante lo pide."], concat(nombres, ", ")))
end)
N.Evento("MERCHANT_CLOSED", function() enComerciante = false end)

N.AlConectar(function()
	if hayMotor() then return end
	Ca.Proteger("guia", function(id) return PD.Paso(id) ~= nil end)
	N.LineasObjeto("Alfa_Comodidades_ParaDespues", function(globo, _, id)
		local t, r, g, b = PD.Linea(tonumber(id))
		if t and N.AgregarLinea then N.AgregarLinea(globo, t, nil, r, g, b) end
	end)
end)
