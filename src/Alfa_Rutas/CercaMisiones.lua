-- Alfa - Rutas: «Misiones para ti» en Buscar cerca (toxic3000 / La Jauría). GPL-3.0.
-- 1.4.9 (R20)
--
-- Las misiones que puedes tomar ya, de quien las da más cerca de ti.
--
-- 1.8.1 (regla «nada repetido»): ya no arma su propio mapa de quién da misiones ni revisa cada una. Lee la lista
-- de «Para ti» (ParaTi.lua: la única cuenta de lo que puedes hacer ahora, la misma de la pestaña) y se queda con
-- las que puedes tomar ya, sin las grises, a menos de RADIO yardas de donde estás (las más cercanas primero). Abrir
-- «Para ti» y luego «Llévame a…» (o al revés) es una sola cuenta. Lo que ya llevas en tu registro nunca sale.
--
--   CercaMisiones.Lista() -> { { qid, titulo, nivel, ref, lugar = { map, x, y }, segundos, zona, quien } } | nil, motivo
--       motivo: "combate" | "datos" | "armando" | "lugar"
--   CercaMisiones.Ir(e) -> bool           la flecha a quien la da
--   CercaMisiones.Filas() -> las filas de la página de Buscar cerca
--   CercaMisiones.Nota() -> la línea de la portada («3 cerca de ti»)
--   CercaMisiones.Olvidar()               (el banco: lo de esta lista; la cuenta de Para ti tiene su Pt.Olvidar)

local ADDON, M = ...
local L, N = M.L, M.N

local CM = {}
M.CercaMisiones = CM

local type, ipairs, tonumber, pcall, rawget = type, ipairs, tonumber, pcall, rawget
local floor, sort, format = math.floor, table.sort, string.format

CM.RADIO = 2500    -- yardas: más lejos que esto ya no es «cerca»
CM.TOPE = 8        -- filas como mucho
CM.VIGENTE = 30    -- segundos que vale una lista
CM.MOVIDO = 60     -- o hasta que te mueves estas yardas

local function ahora() return GetTime and GetTime() or 0 end
local function secreto(v) return N.Secreto and N.Secreto(v) or false end

local lista, listaEn, listaDe = nil, -1e9, nil

function CM.Olvidar()
	lista, listaEn, listaDe = nil, -1e9, nil
end

local function pedirRepintar()
	if M.Cerca and M.Cerca.Repintar then M.Cerca.Repintar() end
end
-- (la cuenta de Para ti terminó o cambió: lo de aquí se vuelve a leer)
M.Escuchar("PARATI", function()
	listaEn = -1e9
	pedirRepintar()
end)

local function enRegistro(qid)
	local Cl = N.Cliente
	return Cl and Cl.EnMision and Cl.EnMision(qid) and true or false
end

local function titulo(qid)
	local AD = rawget(_G, "AlfaDatos")
	local t = type(AD) == "table" and AD.Nombre and AD.Nombre("mision", qid)
	if type(t) == "string" and not secreto(t) and t ~= "" then return t end
	return M.TituloMision(qid)
end

local function quienDa(p)
	if type(p.name) == "string" and not secreto(p.name) and p.name ~= "" then return p.name end
	local AD = rawget(_G, "AlfaDatos")
	local id = tonumber(p.id)
	if id and p.kind == "npc" and type(AD) == "table" and AD.Nombre then return AD.Nombre("pnj", id) end
	return nil
end

local MOTIVO = { combate = "combate", datos = "datos", lugar = "lugar" }

-- -> lista | nil, motivo
function CM.Lista()
	local Pt, I = M.ParaTi, M.Indice
	local aqui = M.Aqui()
	if not aqui then return nil, "lugar" end
	if lista and ahora() - listaEn < CM.VIGENTE and listaDe then
		local yd = M.Yardas(listaDe, aqui)
		if yd and yd <= CM.MOVIDO then return lista end
	end
	local cands, estado = Pt.Candidatos()
	if estado ~= "listo" then Pt.Pedir() end
	if not cands then return nil, MOTIVO[estado] or "armando" end
	local out = {}
	for _, c in ipairs(cands) do
		local p = c.punto
		if c.que == "ya" and not c.gris and p and not enRegistro(c.qid) and not I.Hecha(c.qid) then
			local yd = M.Yardas(aqui, p)
			if yd and yd <= CM.RADIO then
				local id = tonumber(p.id)
				out[#out + 1] = { qid = c.qid, titulo = titulo(c.qid), nivel = c.nivel,
					ref = id and (p.kind == "object" and -id or id) or nil,
					lugar = { map = p.map, x = p.x, y = p.y }, segundos = floor((M.SegundosRecta(yd) or 0) + 0.5), -- (1.5.5, NAV11: la cuenta de N.Viaje)
					zona = M.Zona(p.map), quien = quienDa(p), yd = yd }
			end
		end
	end
	sort(out, function(a, b) if a.yd ~= b.yd then return a.yd < b.yd end return a.qid < b.qid end)
	for i = #out, CM.TOPE + 1, -1 do out[i] = nil end
	lista, listaEn, listaDe = out, ahora(), aqui
	return out
end

function CM.Ir(e)
	if type(e) ~= "table" or not e.lugar then return false end
	local V = N.Viaje
	if not (V and type(V.Destino) == "function") then return false end
	local nombre = e.quien or e.titulo
	local ok, t = pcall(V.Destino, e.lugar.map, e.lugar.x, e.lugar.y, nombre)
	if not (ok and t) then return false end
	if type(V.Empezar) == "function" then pcall(V.Empezar, t, nombre, L["Misiones para ti"]) end
	M.Empezar()
	M.Aviso(L["Misiones para ti"], format(L["Vamos por «%s»: sigue la flecha."], e.titulo), { icono = "ic-misiones" })
	return true
end

local MOTIVO_TEXTO = {
	combate = "Después del combate",
	datos = "Faltan los datos del mundo",
	armando = "Buscando…",
	lugar = "En una instancia: al salir te digo",
}

function CM.Nota()
	local l = lista
	if l and ahora() - listaEn < CM.VIGENTE then
		if #l == 0 then return L["Ninguna cerca por ahora"] end
		return format(L["%d cerca de ti"], #l)
	end
	return L["Las que puedes tomar ya"]
end

function CM.Filas()
	local l, motivo = CM.Lista()
	local out = {}
	if not l then
		out[#out + 1] = { nombre = L[MOTIVO_TEXTO[motivo] or "Buscando…"], icono = "ic-misiones", corta = true }
		return out
	end
	if #l == 0 then
		out[#out + 1] = { nombre = L["Ninguna cerca por ahora"], icono = "ic-misiones",
			nota = L["Sube de nivel o prueba en otra zona: te digo las que puedes tomar ya."] }
		return out
	end
	for _, e in ipairs(l) do
		local partes = {}
		if e.nivel and e.nivel > 0 then partes[#partes + 1] = format(L["Nivel %d"], e.nivel) end
		if e.quien then partes[#partes + 1] = e.quien end
		if e.zona then partes[#partes + 1] = e.zona end
		partes[#partes + 1] = e.segundos < 60 and L["a menos de un minuto"] or format(L["a unos %s"], M.Minutos(e.segundos))
		out[#out + 1] = { nombre = e.titulo, icono = "ic-misiones", nota = table.concat(partes, "  \194\183  "),
			accion = function() CM.Ir(e) end }
	end
	return out
end
