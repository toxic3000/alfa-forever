-- Alfa - Rutas: la cadena completa de una misión (toxic3000 / La Jauría).
-- GPL-3.0.
-- 1.3.0
--
-- La ficha de una misión con toda su cadena: las que van antes (lo que pide,
-- del Codex: pre / preAny) y las que siguen (Cadenas.Siguientes), cuál ya
-- hiciste, cuál llevas y cuáles faltan, y el premio del final (lo que da la
-- última de la cadena). Se abre desde el menú del registro de misiones, el
-- de una meta del rastreador o AlfaRuta.VerCadena(questID). Ajuste
-- rutas.cadenaCompleta. Nada se busca en combate.
--
--   Cadena.De(qid) -> { lista = { { qid, titulo, nivel, estado } }, final, premio = { itemID... }, xp } | nil
--       estado: "hecha" | "llevas" | "esta" (la que miras) | "falta"
--   Cadena.Abrir(qid)

local ADDON, M = ...
local L, K, N = M.L, M.K, M.N
local Ca = {}
M.Cadena = Ca

N.Fabrica(M.ID, { cadenaCompleta = true })

local type, ipairs, tonumber = type, ipairs, tonumber
local format, concat = string.format, table.concat

local MAX = 30 -- misiones de cada lado (una cadena rota o circular no cuelga nada)

local function CX() return M.BD end
local function CP() return N.Cliente end
local function enCombate() return InCombatLockdown and InCombatLockdown() or false end

local function codexListo()
	local C = CX()
	return C and C.Listo and C.Listo() and C.Mision and true or false
end

local function estado(qid, mirada)
	local Cp = CP()
	if Cp and Cp.MisionHecha and Cp.MisionHecha(qid) then return "hecha" end
	if Cp and Cp.EnMision and Cp.EnMision(qid) then return "llevas" end
	if qid == mirada then return "esta" end
	return "falta"
end

-- La que va antes: la primera de pre (todas hacen falta) o de preAny.
local function anterior(q)
	local p = q and ((q.pre and q.pre[1]) or (q.preAny and q.preAny[1]))
	return tonumber(p)
end

function Ca.De(qid)
	qid = tonumber(qid)
	if not qid or enCombate() or not codexListo() then return nil end
	local C = CX()
	local vistas = { [qid] = true }
	local antes = {}
	local q = C.Mision(qid)
	if not q then return nil end
	local p = anterior(q)
	while p and not vistas[p] and #antes < MAX do
		vistas[p] = true
		table.insert(antes, 1, p)
		p = anterior(C.Mision(p))
	end
	local despues = {}
	local f = qid
	while #despues < MAX do
		local ok, sig = pcall(M.Cadenas.Siguientes, f)
		local s = ok and type(sig) == "table" and sig[1] or nil
		if not s or vistas[s] then break end
		vistas[s] = true
		despues[#despues + 1] = s
		f = s
	end
	local ids = {}
	for _, x in ipairs(antes) do ids[#ids + 1] = x end
	ids[#ids + 1] = qid
	for _, x in ipairs(despues) do ids[#ids + 1] = x end
	local lista = {}
	for i, x in ipairs(ids) do
		local r = C.Mision(x)
		lista[i] = { qid = x, titulo = M.TituloMision(x), nivel = r and tonumber(r.level), estado = estado(x, qid) }
	end
	local final = ids[#ids]
	local rf = C.Mision(final)
	local premio = {}
	for _, l in ipairs({ rf and rf.rewards or {}, rf and rf.choices or {} }) do
		for _, it in ipairs(l) do premio[#premio + 1] = it end
	end
	-- 1.3.3: la primera que falta (a ella lleva «Llévame») y la de ahora.
	for i, x in ipairs(lista) do
		if x.estado == "falta" then lista[i].siguiente = true break end
	end
	for i, x in ipairs(lista) do
		if x.estado == "llevas" then lista[i].ahora = true break end
	end
	return { lista = lista, final = final, premio = premio, xp = rf and tonumber(rf.xp), mirada = qid }
end

-- 1.3.3: la flecha a quien da esa misión (el punto del Codex más cerca).
function Ca.Llevar(qid)
	local C = CX()
	local q = C and C.Mision and C.Mision(qid)
	local I = M.Indice
	local p = q and I.FinDe and I.FinDe(q.start, M.Aqui(), I.Jugador())
	local Nav = N.Viaje
	if not (p and Nav and type(Nav.Destino) == "function") then
		M.Aviso(L["La cadena completa"], L["No sé dónde se toma esa misión."], { icono = "ic-aviso", tono = "aviso" })
		return false
	end
	local nombre = (type(p.name) == "string" and p.name ~= "") and p.name or M.TituloMision(qid)
	local ok, t = pcall(Nav.Destino, p.map, p.x, p.y, nombre, p.f, nil, p.z)
	if not (ok and t) then return false end
	if type(Nav.Empezar) == "function" then pcall(Nav.Empezar, t, nombre, L["La cadena completa"]) end
	M.Empezar()
	M.Aviso(L["La cadena completa"], format(L["Vamos con %s: ahí empieza “%s”."], nombre, M.TituloMision(qid)), { icono = "ic-huella" })
	return true
end

-- "Premio final: Espada de X o Escudo de Y"
-- 1.5.6 (B4): nunca el número de un objeto («Objeto 13958»): los que el juego
-- aún no nombra se cuentan («y 2 más») y se piden; al llegar, la ventana se
-- rehace (Ca.Abrir de nuevo, si sigue abierta con esa misión).
local pedidosPremio = {}
local function pedirPremio(it, qid)
	if pedidosPremio[it] or not N.ObjetoListo then return end
	pedidosPremio[it] = true
	pcall(N.ObjetoListo, it, function()
		pedidosPremio[it] = nil
		if Ca.viendo == qid and Ca.Visible and Ca.Visible() then Ca.Abrir(qid) end
	end)
end
function Ca.TextoPremio(d)
	if not d then return "" end
	local nombres, sin = {}, 0
	for i, it in ipairs(d.premio or {}) do
		local n = M.NombreConocido(it)
		if n and #nombres < 4 then nombres[#nombres + 1] = n
		else
			sin = sin + 1
			if not n then pedirPremio(it, d.mirada) end
		end
	end
	if #nombres == 0 then
		if sin > 0 then return "" end -- (en cuanto el juego los nombre, la ventana se rehace)
		if d.xp then return format(L["Premio final: %s de experiencia"], M.Miles(d.xp)) end
		return L["El final de la cadena no da objetos."]
	end
	local t = concat(nombres, ", ")
	if sin > 0 then t = format(L["%s y %d más"], t, sin) end
	return format(L["Premio final: %s"], t)
end

local ventana
function Ca.Visible() return ventana ~= nil and ventana:IsShown() and true or false end

local TONO ={ hecha = "textoTenue", llevas = "acento", esta = "texto", falta = "textoSuave" }
local ICONO = { hecha = "ic-exito", llevas = "ic-huella", esta = "ic-misiones", falta = "ic-ruta" }

local function armar()
	ventana = M.VentanaSimple({
		nombre = "AlfaRutasCadena", titulo = L["La cadena completa"], icono = "ic-ruta", ancho = 440, alto = 480,
		vacio = { lobo = "atento", titulo = L["Sin cadena"], texto = L["Esta misión va sola: no pide otra ni abre otra."] },
		crear = function(fila)
			fila.Icono = K.Icono(fila, "ic-ruta", 14, "acento")
			fila.Icono:SetPoint("LEFT", fila, "LEFT", 10, 0)
			fila.Texto = K.Texto(fila, "cuerpo", "texto")
			fila.Texto:SetPoint("LEFT", fila, "LEFT", 32, 0)
			-- 1.3.3: «Llévame», solo en la primera que falta.
			fila.Boton = K.Boton(fila, L["Llévame"], function(b)
				local d = b:GetParent().alfaDato
				if d then Ca.Llevar(d.qid) end
			end, { tipo = "secundario", tam = "chico", icono = "ic-huella" })
			fila.Boton:SetPoint("RIGHT", fila, "RIGHT", -8, 0)
			fila.Boton:Hide()
		end,
		pintar = function(fila, d, i)
			K.SetIcono(fila.Icono, ICONO[d.estado] or "ic-ruta", d.estado == "llevas" and "acento" or "textoTenue")
			fila.alfaDato = d
			local t = format(L["%d. %s"], i, d.titulo)
			if d.nivel then t = t .. " (" .. d.nivel .. ")" end
			-- 1.3.3: la de ahora, marcada.
			if d.ahora then t = format(L["%s · ahora"], t) end
			K.Escribir(fila.Texto, t)
			K.ColorTexto(fila.Texto, d.ahora and "acento" or (TONO[d.estado] or "texto"))
			fila.Boton:SetShown(d.siguiente == true)
			fila.Texto:ClearAllPoints()
			fila.Texto:SetPoint("LEFT", fila, "LEFT", 32, 0)
			if d.siguiente then
				fila.Texto:SetPoint("RIGHT", fila.Boton, "LEFT", -8, 0)
			else
				fila.Texto:SetPoint("RIGHT", fila, "RIGHT", -10, 0)
			end
		end,
		alClic = function(d)
			local E = rawget(_G, "AlfaEnciclopedia")
			if type(E) == "table" and type(E.Abrir) == "function" then pcall(E.Abrir, "quest", d.qid) end
		end,
	})
end

function Ca.Abrir(qid)
	if N.Ajuste(M.ID .. ".cadenaCompleta") == false then return false end
	if enCombate() then
		M.TrasPelea(L["La cadena completa"], "cadena", function() Ca.Abrir(qid) end)
		return false
	end
	local ok, motivo = M.Indice.CodexListo()
	if not ok then
		M.Aviso(L["La cadena completa"], M.Indice.TextoMotivo(motivo), { icono = "ic-aviso", tono = "aviso" })
		return false
	end
	local d = Ca.De(qid)
	if not d then return false end
	if not ventana then armar() end
	Ca.viendo = d.mirada
	local lista = #d.lista > 1 and d.lista or {}
	local hechas = 0
	for _, x in ipairs(d.lista) do if x.estado == "hecha" then hechas = hechas + 1 end end
	-- 1.4.3 (39): y cuántas te faltan para terminarla.
	local faltan = #d.lista - hechas
	local sub = #lista > 0 and (M.Plural(#lista, L["%d misión"], L["%d misiones"]) .. ", " .. M.Plural(hechas, L["%d hecha"], L["%d hechas"])) or nil
	if sub and faltan > 0 then sub = sub .. " \194\183 " .. M.Plural(faltan, L["falta %d"], L["faltan %d"]) end
	ventana:Llenar(lista, M.TituloMision(qid), sub,
		#lista > 0 and ((Ca.TextoPremio(d) .. Ca.PorQueNo(d)):gsub("^\n", "")) or "")
	return true
end

-- 1.3.9 (32): «¿Por qué no puedo tomar esta misión?» Para la primera que
-- te falta de la cadena, lo que te falta (nivel, misión previa,
-- reputación...), con Disponible.lua. -> salto de línea y el texto | ""
function Ca.PorQueNo(d)
	local D = M.Disp
	if not (d and D and D.Estado and D.Texto) then return "" end
	for _, x in ipairs(d.lista or {}) do
		if x.siguiente then
			local ok, motivo, info = D.Estado(x.qid)
			if ok or not motivo or motivo == "registro" then return "" end
			return "\n" .. format(L["Para tomar «%s»: %s."], x.titulo or M.TituloMision(x.qid), D.Texto(motivo, info))
		end
	end
	return ""
end

---------------------------------------------------------------------------
-- 1.4.3 (39): cuántas faltan para terminar la cadena y qué da al final.
-- «Cadena: te faltan 3 para terminarla · al final: Espada de X». En el menú
-- de una misión del registro (Contrato.lua), en la ventana de la cadena y,
-- al entregar una misión de una cadena de 3 o más, un aviso corto (ajuste
-- rutas.cadenaFalta). Solo con el Codex ya cargado: aquí nunca se carga.
--   Ca.Faltan(d) -> faltan, total, hechas     (d de Ca.De; la que llevas cuenta como que falta)
--   Ca.LineaFaltan(qid) -> texto | nil
---------------------------------------------------------------------------
N.Fabrica(M.ID, { cadenaFalta = true })
local N = M.N

local MIN_AVISO = 3 -- misiones en la cadena para avisar al entregar

function Ca.Faltan(d)
	if not (d and d.lista) then return 0, 0, 0 end
	local faltan, hechas = 0, 0
	for _, x in ipairs(d.lista) do
		if x.estado == "hecha" then hechas = hechas + 1 else faltan = faltan + 1 end
	end
	return faltan, #d.lista, hechas
end

-- Lo que da el final, corto (el primer objeto, o la experiencia).
-- 1.5.6 (B4): nunca «Objeto 13958»: si el juego aún no sabe el nombre del
-- objeto, nil y el id que falta (el nombre se pide para la próxima).
local function premioCorto(d)
	local it = d and d.premio and d.premio[1]
	if it then
		local n = M.NombreConocido(it)
		if not n then return nil, it end
		if #d.premio > 1 then return format(L["%s y %d más"], n, #d.premio - 1) end
		return n
	end
	if d and d.xp then return format(L["%s de experiencia"], M.Miles(d.xp)) end
	return nil
end
Ca.PremioCorto = premioCorto

function Ca.LineaFaltan(qid, d)
	if N.Ajuste(M.ID .. ".cadenaCompleta") == false or enCombate() or not codexListo() then return nil end
	d = d or Ca.De(qid)
	if not (d and #d.lista > 1) then return nil end
	local faltan = Ca.Faltan(d)
	if faltan <= 0 then return nil end
	local base = faltan == 1 and L["Cadena: esta es la última"] or format(L["Cadena: te faltan %d para terminarla"], faltan)
	local p = premioCorto(d)
	if p then return base .. " \194\183 " .. format(L["al final: %s"], p) end
	return base
end

-- 1.8.5: lo mismo para el globo de una misión (Comodidades/MisionesGlobo.lua), que pregunta a cada pasada del ratón:
-- se guarda 30 s por misión y se olvida al tomar, entregar o soltar una. -> texto | nil
local cacheGlobo = {}
Ca.GLOBO_SEG = 30
function Ca.LineaGlobo(qid)
	qid = tonumber(qid)
	if not qid or enCombate() or not codexListo() then return nil end
	local t = GetTime and GetTime() or 0
	local c = cacheGlobo[qid]
	if c and t - c.t < Ca.GLOBO_SEG then return c.l end
	local l = Ca.LineaFaltan(qid)
	cacheGlobo[qid] = { t = t, l = l }
	return l
end
function Ca.OlvidarGlobo() cacheGlobo = {} end
for _, e in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED" }) do N.Evento(e, Ca.OlvidarGlobo) end
AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.LineaCadena = function(qid) return Ca.LineaGlobo(qid) end

-- Al entregar una de la cadena: cuántas siguen y el premio del final.
-- 1.5.6 (N2): solo cuando falta la última. Lo de en medio ya lo dice el
-- rastreador (Ca.LineaFaltan) y en una hora de misiones salían 5 «Sigue la
-- cadena». (B4) El aviso sale una sola vez: si el juego aún no trae el nombre
-- del premio, lo espera hasta 3 s (N.ObjetoListo) y, si no llega, va sin él.
local ESPERA_NOMBRE = 3
Ca.LINEA_SEG = 180 -- cuánto se queda su línea del recuadro (1.8.5)
function Ca.AlEntregar(qid, esperado)
	if N.Ajuste(M.ID .. ".cadenaFalta") == false then return false end
	if enCombate() or not codexListo() then return false end
	local d = Ca.De(qid)
	if not (d and #d.lista >= MIN_AVISO) then return false end
	local faltan, total = Ca.Faltan(d)
	-- La entregada puede seguir como «llevas» un momento: no cuenta.
	for _, x in ipairs(d.lista) do if x.qid == tonumber(qid) and x.estado ~= "hecha" then faltan = faltan - 1 end end
	if faltan ~= 1 then return false end
	-- 1.7.2 (50): si la última pide además otra que no has hecho (Garrick Padfoot: la Hermandad de Ladrones), aún no toca.
	local ultima = d.final and CX() and CX().Mision(d.final)
	for _, x in ipairs(ultima and ultima.pre or {}) do
		if x ~= tonumber(qid) and estado(tonumber(x), nil) ~= "hecha" then return false end
	end
	local p, sinNombre = premioCorto(d)
	if sinNombre and not esperado and N.ObjetoListo then
		local listo = false
		local function otraVez()
			if listo then return end
			listo = true
			Ca.AlEntregar(qid, true)
		end
		pcall(N.ObjetoListo, sinNombre, otraVez)
		if not listo then N.Despues(ESPERA_NOMBRE, otraVez) end
		return true
	end
	local texto = faltan == 1 and format(L["Te falta la última de %d para terminar la cadena."], total)
		or format(L["Te faltan %d de %d para terminar la cadena."], faltan, total)
	if p then texto = texto .. " " .. format(L["Al final: %s."], p) end
	-- 1.8.5: con el recuadro a la vista es una línea suya (Lineas.lua; 3 minutos o hasta que entregues otra): el aviso
	-- de la campanita se iba solo antes de leerlo.
	local Ln = M.Lineas
	if Ln and Ln.ALaVista() then
		Ln.Poner("cadena", { tono = "acento", icono = "ic-ruta", clave = "cadena:" .. tostring(qid), titulo = texto,
			uno = { L["Ver la cadena"], function() Ca.Abrir(qid) end } }, nil, Ca.LINEA_SEG)
		return true
	end
	M.Aviso(L["Sigue la cadena"], texto, { icono = "ic-ruta", prioridad = 4, caduca = 60,
		acciones = { { texto = L["Ver la cadena"], alClic = function() Ca.Abrir(qid) end } } })
	return true
end

N.Evento("QUEST_TURNED_IN", function(_, qid)
	qid = N.LeerNumero(qid)
	if not qid then return end
	if N.Despues then N.Despues(0.5, function() Ca.AlEntregar(qid) end) else Ca.AlEntregar(qid) end
end)
