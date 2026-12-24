-- Alfa - Rutas: piezas comunes (ramas, datos guardados, plantillas, exportar
-- e importar). toxic3000 / La Jauría. GPL-3.0.
--
-- Datos de la cuenta (N.Datos("rutas")): las rutas que arma el jugador.
--   { v = 1, seq = n, orden = { id, ... }, rutas = { [id] = ruta } }
--   ruta  = { id, nombre, creada, cambiada, plantilla?, tramos = { tramo, ... } }
--   tramo = { uid, rama = "xp"|"oro"|"prof"|"clase"|"objeto", cantidad,
--             item?, fijas = { questId, ... }?, quitar = { questId, ... }? }
-- Datos del personaje (N.DatosPersonaje("rutas")): lo que depende de quién
-- juega (facción, clase, nivel, lugar).
--   { activa = rutaId?, editando = rutaId?, planes = { [rutaId] = plan },
--     guias = { [rutaId] = guía compilada }, liberar = guía?, marcas = { [questId] = "abandonar" | "fuera" | "quitada" },
--     progreso = { [rutaId] = { inicio, nivel } },
--     extra = { questId, ... } (misiones agregadas a mano al plan de misiones),
--     incluir = { [questId] = true } (las del registro que el filtro deja fuera pero tú pusiste),
--     filtro = "todas" | "listas" | "zona" }

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)

M.ADDON, M.N, M.L = ADDON, N, L
M.K = N.Kit
M.ID = "rutas"
M.PACK = "mis-rutas" -- el paquete de guías donde viven las rutas ("Mis rutas")

local type, pairs, ipairs, tonumber, tostring = type, pairs, ipairs, tonumber, tostring
local floor, format, concat = math.floor, string.format, table.concat

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------

-- Un número de verdad (ni nil, ni un valor raro del cliente), o d.
function M.num(v, d)
	if issecretvalue and issecretvalue(v) then return d end -- 1.4.0: un secreto no es un número que se pueda usar
	if type(v) == "number" and v == v then return v end
	return d
end

-- Copia profunda de datos simples (sin metatablas ni funciones).
function M.Copia(t, vistos)
	if type(t) ~= "table" then return t end
	vistos = vistos or {}
	if vistos[t] then return vistos[t] end
	local out = {}
	vistos[t] = out
	for k, v in pairs(t) do
		local tv = type(v)
		if tv == "table" then out[k] = M.Copia(v, vistos)
		elseif tv ~= "function" and tv ~= "userdata" and tv ~= "thread" then out[k] = v end
	end
	return out
end

-- 18400 -> "18,400".
function M.Miles(n)
	n = floor(M.num(n, 0) + 0.5)
	local s = tostring(math.abs(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then out = out:sub(2) end
	return (n < 0 and "-" or "") .. out
end

-- Segundos de camino -> "≈ 4 min" / "≈ 1 h 10 min".
function M.Minutos(seg)
	seg = M.num(seg, 0)
	local m = floor(seg / 60 + 0.5)
	if m < 1 then return L["menos de 1 min"] end
	-- 1.3.7: el mismo formato que todo Alfa (N.Duracion).
	return N.Duracion(m * 60, true)
end

-- 1.3.7: la experiencia que te da una misión al entregarla (97, 98): la del
-- juego (GetQuestLogRewardXP, ya con tu nivel) y, sin ella, la de los datos
-- de Alfa si ya están cargados (nunca se cargan aquí), con el castigo por
-- nivel de M.XP. -> xp | nil
function M.XPMision(qid)
	qid = tonumber(qid)
	if not qid then return nil end
	local f = rawget(_G, "GetQuestLogRewardXP")
	if type(f) == "function" then
		local ok, xp = pcall(f, qid)
		if ok and type(xp) == "number" and not (issecretvalue and issecretvalue(xp)) and xp > 0 then return xp end
	end
	local BD = M.BD
	local q = BD and BD.Listo() and BD.Mision(qid)
	local xp = type(q) == "table" and tonumber(q.xp) or nil
	if xp and xp > 0 then
		local nivel = UnitLevel and N.LeerNumero(UnitLevel("player"), 1) -- 1.4.0: secreto
		local parte = tonumber(q.level) and M.XP.Parte(nivel, q.level) or 1
		return floor(xp * parte + 0.5)
	end
	return nil
end

-- 1.3.7: tus misiones listas y la experiencia que dan juntas, y si con
-- entregarlas subes de nivel (98). -> { n, xp, conocidas, subes, faltan }
local xpListas, xpListasEn = nil, -1e9
N.Evento("QUEST_LOG_UPDATE", function() xpListasEn = -1e9 end)
N.Evento("PLAYER_XP_UPDATE", function() xpListasEn = -1e9 end)
function M.XPListas()
	-- (Hoy pregunta cada segundo: vale unos segundos, o hasta que cambie el registro)
	local t = GetTime and GetTime() or 0
	if xpListas and t - xpListasEn < 5 then return xpListas end
	local Cp = N.Cliente
	local r = { n = 0, xp = 0, conocidas = 0, subes = false }
	xpListas, xpListasEn = r, t
	if not (Cp and Cp.MisionesDelDiario and Cp.ListaParaEntregar) then return r end
	for _, q in ipairs(Cp.MisionesDelDiario() or {}) do
		if Cp.ListaParaEntregar(q) then
			r.n = r.n + 1
			local xp = M.XPMision(q)
			if xp then r.xp, r.conocidas = r.xp + xp, r.conocidas + 1 end
		end
	end
	-- 1.4.1: la experiencia puede llegar secreta en mazmorras (como el nivel).
	local x, mx = UnitXP and N.LeerNumero(UnitXP("player"), 0) or 0, UnitXPMax and N.LeerNumero(UnitXPMax("player"), 0) or 0
	r.faltan = mx > 0 and math.max(0, mx - x) or nil
	r.subes = r.faltan ~= nil and r.xp > 0 and r.xp >= r.faltan
	return r
end

-- 1.3.7: un número con su palabra en singular o plural (N.Plural del Núcleo;
-- sin él, el plural).
function M.Plural(n, uno, varios)
	if N.Plural then return N.Plural(n, uno, varios) end
	return format(n == 1 and uno or varios, n)
end

-- Texto en minúsculas, sin acentos ni signos, para buscar (1.5.0: propio; también
-- las mayúsculas acentuadas y el cirílico): "Paño de lino" -> "pano de lino".
local SIN_ACENTO = {}
for base, letras in pairs({ a = "àáâãäåÀÁÂÃÄÅ", c = "çÇ", e = "èéêëÈÉÊË", i = "ìíîïÌÍÎÏ", n = "ñÑ",
	o = "òóôõöøÒÓÔÕÖØ", u = "ùúûüÙÚÛÜ", y = "ýÿÝ" }) do
	for ch in letras:gmatch("[\192-\223][\128-\191]") do SIN_ACENTO[ch] = base end
end
SIN_ACENTO["\195\159"] = "ss"
local function cirilicaMinuscula(a, b)
	local cp = (a:byte() - 192) * 64 + (b:byte() - 128)
	if cp >= 0x410 and cp <= 0x42F then cp = cp + 32 elseif cp == 0x401 then cp = 0x451 end
	return string.char(192 + floor(cp / 64), 128 + cp % 64)
end
function M.Plegar(s)
	if type(s) ~= "string" then return "" end
	s = s:gsub("\195[\128-\191]", SIN_ACENTO):gsub("(\208)([\128-\191])", cirilicaMinuscula)
	s = s:lower():gsub("[%p%c]", " "):gsub("%s+", " ")
	return (s:gsub("^ ", ""):gsub(" $", ""))
end

-- 1.4.7: los datos propios de Alfa (AlfaDatos, Alfa_Nucleo/DatosPropios.lua),
-- listos para leer (los carga la primera vez, nunca en combate) | nil.
-- Lo que no traen (lo propio de WoW Forever) sigue saliendo del motor.
function M.Datos()
	local D = rawget(_G, "AlfaDatos")
	if type(D) ~= "table" or type(D.Mision) ~= "function" then return nil end
	if (D.Listo and D.Listo()) or (D.Cargar and D.Cargar()) then return D end
	return nil
end

-- La misión en los datos de Alfa | nil.
function M.MisionPropia(qid)
	qid = tonumber(qid)
	local D = qid and M.Datos()
	if not D then return nil end
	local ok, m = pcall(D.Mision, qid)
	return ok and type(m) == "table" and m or nil, D
end

---------------------------------------------------------------------------
-- Ramas: cada tramo de la ruta es una
---------------------------------------------------------------------------

M.RAMAS = { "xp", "oro", "prof", "clase", "objeto" }
M.RAMA = {
	xp = { nombre = L["XP"], icono = "ic-nivel", tono = "exito",
		uno = L["%d misión de XP"], varios = L["%d misiones de XP"], desc = L["Las misiones que más experiencia dan cerca de ti."] },
	oro = { nombre = L["Oro"], icono = "ic-oro", tono = "oro",
		uno = L["%d misión de oro"], varios = L["%d misiones de oro"], desc = L["Misiones que dejan dinero u objetos que se venden bien."] },
	prof = { nombre = L["Profesión"], icono = "ic-oficios", tono = "aviso",
		uno = L["%d de %s"], varios = L["%d de %s"], desc = L["Junta materiales de tu profesión donde más hay."] },
	clase = { nombre = L["Clase"], icono = "ic-talentos", tono = "clase",
		uno = L["%d misión de clase"], varios = L["%d misiones de clase"], desc = L["Misiones solo para tu clase que dan un objeto o una habilidad única."] },
	objeto = { nombre = L["Objeto"], icono = "ic-bolsas", tono = "raro",
		uno = L["Conseguir %s"], varios = L["Conseguir %d de %s"], desc = L["Un objeto que quieres: Alfa arma el camino para conseguirlo, con lo que haga falta antes."] },
}

-- El nombre de un objeto para mostrar (el del juego, en tu idioma).
-- 1.4.8 (C30): el nombre si ya se sabe, o nil (nunca «Objeto 1234»): lo que se
-- guarda lleva el id y el nombre sale al pintar.
function M.NombreConocido(id)
	id = tonumber(id)
	if not id then return nil end
	-- (AlfaDatos.Nombre: el del juego en tu idioma, sin cargar nada; si aún no
	-- lo sabe, se lo pide para la próxima vez)
	local D = rawget(_G, "AlfaDatos")
	local n = type(D) == "table" and type(D.Nombre) == "function" and D.Nombre("objeto", id) or nil
	if type(n) == "string" and n ~= "" then return n end
	if type(D) == "table" and type(D.PedirNombre) == "function" then pcall(D.PedirNombre, "objeto", id) end
	return nil
end

-- «Objeto 1234»: lo que se dice mientras el juego no trae el nombre.
function M.NombreProvisional(id) return format(L["Objeto %d"], tonumber(id) or 0) end

function M.NombreObjeto(id)
	id = tonumber(id)
	if not id then return "?" end
	return M.NombreConocido(id) or M.NombreProvisional(id)
end

-- El título de una misión en tu idioma: el del juego o, mientras llega, «Una misión»
-- (1.5.0: nunca su número a la vista; N.TituloMision lo pide una vez y avisa
-- ALFA_TITULO_MISION al llegar, para que quien lo pintó se rehaga).
function M.TituloMision(qid)
	local Cp = N.Cliente
	local t = Cp and Cp.TituloMision and Cp.TituloMision(qid)
	if type(t) == "string" and t ~= "" then return t end
	local n = M.BD and M.BD.Nombre("quest", qid)
	if n then return n end
	if N.TituloMision then return (N.TituloMision(qid, L["Una misión"])) end
	return L["Una misión"]
end

-- El nombre de un mapa (zona) en tu idioma.
function M.Zona(map)
	local Cp = N.Cliente
	local n = map and Cp and Cp.NombreMapa and Cp.NombreMapa(map)
	if type(n) == "string" and n ~= "" then return n end
	return nil
end

-- 1.4.9: dónde estás, como punto de viaje { map, x, y } (0-100) | nil (en una
-- instancia o cargando). Era A.PlayerPoint del motor; ahora lo dice el cliente.
function M.Aqui()
	local Cl = N.Cliente
	if not (Cl and Cl.PosicionEnMapa) then return nil end
	local ok, mapa, x, y = pcall(Cl.PosicionEnMapa)
	if not (ok and mapa and type(x) == "number" and type(y) == "number") then return nil end
	return { map = mapa, x = x, y = y }
end

-- 1.4.9: lo que se tarda en línea recta, en segundos. Otro continente = M.LEJOS.
-- Barata: para comparar cientos de puntos sin el buscador de rutas (N.Viaje.Estimar
-- es el de verdad).
-- 1.5.5 (NAV11): con la cuenta única de N.Viaje (V.Segundos): la recta × 1,25 (lo que de
-- veras se camina) a tu paso, lo mismo que V.SegundosEntre(a, b) y que dicen la flecha, la
-- ficha del mapa y el rastreador. Antes, la recta / 7 sin rodeo (un «≈ 4 min» de una lista
-- era un «≈ 5 min» de la flecha). Tu paso se lee una vez por cuadro: una lista se ordena
-- igual que antes (todo por el mismo número), solo cambian los minutos.
--   M.LineaRecta(a, b) -> segundos | nil (no se sabe dónde queda alguno de los dos)
--   M.Yardas(a, b) -> yardas en recta | nil, otroContinente (con coordenadas del mundo)
--   M.YardasMapa(a, b) -> yardas | nil   y, sin coordenadas del mundo, en el mismo mapa por
--       su tamaño (C_Map.GetMapWorldSize; si el juego no lo dice, 1 % ≈ 35 yd, lo de antes)
--   M.SegundosRecta(yardas[, vigente]) -> segundos   esas yardas en recta, a tu paso (× 1,25);
--       vigente: tu paso medido hace menos de esos segundos vale (sin él, el de este cuadro)
--   M.SegundosCamino(yardas) -> segundos   (1.7.0) yardas de camino ya medidas, sin el × 1,25
--   M.Paso() -> yardas por segundo   (1.7.0) tu paso: para preguntar un viaje entre dos lugares
M.LEJOS = 3600
local A_PIE, RODEO = 7, 1.25 -- (sin N.Viaje: lo de siempre)
local POR_CIENTO = 35        -- yardas por 1 % de un mapa del que el juego no dice su tamaño
local EN_RECTA = { recta = true }

local function mundo(p)
	if p.c and p.wx and p.wy then return p.c, p.wx, p.wy end
	if not (p.map and p.x and p.y) then return nil end
	local Cl = N.Cliente
	if not (Cl and Cl.MapaAMundo) then return nil end
	local ok, c, wx, wy = pcall(Cl.MapaAMundo, p.map, p.x, p.y, p.f)
	if ok and c and type(wx) == "number" and type(wy) == "number" then return c, wx, wy end
	return nil
end

function M.Yardas(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return nil end
	local c1, x1, y1 = mundo(a)
	if not c1 then return nil end
	local c2, x2, y2 = mundo(b)
	if not c2 then return nil end
	if c1 ~= c2 then return nil, true end
	local dx, dy = x2 - x1, y2 - y1
	return math.sqrt(dx * dx + dy * dy)
end

local tamanos = {} -- mapa -> { ancho, alto } en yardas (o false: el juego no lo dice)
local function tamanoMapa(mapa)
	local t = tamanos[mapa]
	if t == nil then
		t = false
		local C = rawget(_G, "C_Map")
		if C and type(C.GetMapWorldSize) == "function" then
			local ok, w, h = pcall(C.GetMapWorldSize, mapa)
			w, h = ok and M.num(w) or nil, ok and M.num(h) or nil
			if w and h and w > 0 and h > 0 then t = { w, h } end
		end
		tamanos[mapa] = t
	end
	if t then return t[1], t[2] end
	return POR_CIENTO * 100, POR_CIENTO * 100
end

function M.YardasMapa(a, b)
	local yd, otro = M.Yardas(a, b)
	if yd or otro then return yd end
	if type(a) ~= "table" or type(b) ~= "table" then return nil end
	if not (a.map and a.map == b.map and a.x and a.y and b.x and b.y) then return nil end
	local w, h = tamanoMapa(a.map)
	local dx, dy = (b.x - a.x) / 100 * w, (b.y - a.y) / 100 * h
	return math.sqrt(dx * dx + dy * dy)
end

-- Segundos por yarda en recta a tu paso (V.Segundos), una vez por cuadro; con `vigente`, lo
-- medido hace menos de esos segundos sirve (el rastreador, cada segundo: tu paso no cambia tanto).
local porYarda, porYardaEn
local function segundosPorYarda(vigente)
	local ahora = GetTime and GetTime() or 0
	if porYarda and (porYardaEn == ahora or (vigente and ahora >= porYardaEn and ahora - porYardaEn < vigente)) then
		return porYarda
	end
	local V = N.Viaje
	local s
	if type(V) == "table" and type(V.Segundos) == "function" then
		local ok, r = pcall(V.Segundos, 1, EN_RECTA)
		if ok and type(r) == "number" then s = r end
	end
	porYarda, porYardaEn = (s and s > 0) and s or RODEO / A_PIE, ahora
	return porYarda
end

function M.SegundosRecta(yd, vigente)
	yd = tonumber(yd) -- (yardas que Alfa ya midió: nada secreto)
	if not yd or yd ~= yd then return nil end
	return yd * segundosPorYarda(tonumber(vigente))
end

function M.SegundosCamino(yd)
	yd = tonumber(yd)
	if not yd or yd ~= yd then return nil end
	return yd * segundosPorYarda() / RODEO
end
function M.Paso() return RODEO / segundosPorYarda() end

-- 1.7.0: cuántas misiones más caben en tu diario.
function M.Cupo()
	local Cp = N.Cliente
	local tope = Cp and Cp.TopeDiario and Cp.TopeDiario() or 20
	return math.max(0, tope - #(Cp and Cp.MisionesDelDiario and Cp.MisionesDelDiario() or {}))
end

function M.LineaRecta(a, b)
	local yd, otro = M.Yardas(a, b)
	if otro then return M.LEJOS end
	if not yd then return nil end
	local s = yd * segundosPorYarda()
	-- (una recta del mismo continente nunca parece de otro: ni nadando a 4,7 yd/s)
	if s >= M.LEJOS then s = M.LEJOS - 1 end
	return s
end

-- 1.4.9 (U75): el botón «Revisar Alfa» (el diagnóstico) para un aviso que antes
-- mandaba a escribir /alfa diagnostico. -> la acción | nil (sin la Bienvenida)
function M.AccionRevisar()
	local B = rawget(_G, "AlfaBienvenida")
	if type(B) ~= "table" or type(B.Diagnostico) ~= "function" then return nil end
	return { texto = L["Revisar Alfa"], icono = "ic-ajustes", alClic = function() B.Diagnostico() end }
end

-- 1.4.9 (O29): un solo oído del registro de misiones para todo Rutas:
-- N.AlDiario (Alfa_Nucleo/Diario.lua) llama fn(gen, firma) una vez por ráfaga
-- de QUEST_LOG_UPDATE y solo si el registro de verdad cambió. Sin él (un
-- núcleo viejo), el evento de siempre.
function M.AlDiario(clave, fn)
	if type(N.AlDiario) == "function" then
		N.AlDiario(M.ID .. "." .. clave, fn)
	else
		N.Evento("QUEST_LOG_UPDATE", function() fn() end)
	end
end

-- "«Nombre»" como lo cita el motor.
function M.Citar(s)
	if N.Comillas then
		local ok, r = pcall(N.Comillas, s)
		if ok and type(r) == "string" then return r end
	end
	return tostring(s)
end

-- El jugador empezó algo que se sigue (una guía, una ruta, un plan, un
-- viaje de Buscar cerca, un Llévame): el rastreador a la vista y las
-- ventanas de Alfa cerradas (N.EmpezarRuta del núcleo). No para lo que pasa
-- solo (el paso siguiente, la flecha que avanza sola).
-- 1.7.9 (27): op.mision = elegiste una misión (su renglón, «La misión más cerca», la que sigue de una historia). Si
-- cerraste el recuadro (ui.shown = false: 8 de cada 9 veces que lo tocabas era para cerrarlo), se queda cerrado y
-- solo cambia la flecha; la primera vez, una línea dice que sigues con la flecha y cómo volver a verlo.
function M.Empezar(op)
	local cerrado = type(op) == "table" and op.mision and N.Ajuste("ui.shown") == false or false
	if N.EmpezarRuta then
		-- (1.7.0: si se pensó en el fondo, la ventana que abriste mientras tanto no se cierra)
		N.EmpezarRuta(M.Tareas and M.Tareas.Pedida() or nil, cerrado)
	elseif not cerrado then
		N.PonerAjuste("ui.shown", true)
	end
	if cerrado then M.SigoConLaFlecha() end
end

-- La primera vez (por cuenta) que una misión elegida deja el recuadro cerrado.
function M.SigoConLaFlecha()
	local d = M.Cuenta()
	if d.flechaSolaDicha then return false end
	d.flechaSolaDicha = true
	M.Aviso(L["Sigo con la flecha"], L["Tu recuadro sigue cerrado, como lo dejaste. Para verlo, usa su tecla o el menú de Alfa."], {
		icono = "ic-flecha", lya = false, sirve = false, pedido = true,
		accion = { texto = L["Abrir el recuadro"], alClic = function() if AlfaRuta and AlfaRuta.AbrirRastreador then AlfaRuta.AbrirRastreador() end end } })
	return true
end

-- Un aviso flotante de la ruta (el del Kit), o una línea en el chat si el
-- Kit no está (no debería pasar).
function M.Aviso(titulo, texto, extra)
	local K = M.K
	if K and K.Aviso then
		local o = { titulo = titulo, texto = texto, icono = "ic-ruta", tono = "acento" }
		for k, v in pairs(extra or {}) do o[k] = v end
		return K.Aviso(o)
	end
	N.Escribir(texto and (titulo .. " " .. texto) or titulo)
end

-- 1.9.1 (36): «Vamos a X: sigue la flecha», «Plan en marcha: Y»: lo pediste con un clic y el recuadro ya lo enseña. Solo
-- se dice si el recuadro no se ve.
function M.Confirma(titulo, texto, extra)
	if M.Lineas and M.Lineas.ALaVista() then return nil end
	return M.Aviso(titulo, texto, extra)
end

-- 1.4.8 (U26): lo que pediste en plena pelea y es seguro hacerlo después
-- (abrir una ventana, armar una ruta, poner la flecha) queda en espera y se
-- hace solo al terminar; antes decía «Se puede al salir de combate.» y nada.
-- como: "abro" (de fábrica), "hago", "llevo" o "pregunto". Una sola espera por clave (el
-- último clic manda).
function M.TrasPelea(titulo, clave, fn, como)
	N.FueraDeCombate("rutas:" .. tostring(clave), fn)
	local texto
	if como == "hago" then texto = L["Lo hago en cuanto termine la pelea."]
	elseif como == "llevo" then texto = L["Te llevo en cuanto termine la pelea."]
	elseif como == "pregunto" then texto = L["Te lo pregunto en cuanto termine la pelea."]
	else texto = L["Lo abro en cuanto termine la pelea."] end
	M.Aviso(titulo, texto, { icono = "ic-reloj", tono = "info", pedido = true })
end

-- "3 misiones de XP", "20 de Mena de cobre", "Conseguir Espada de Arcanita".
function M.TituloTramo(t)
	local r = M.RAMA[t.rama] or M.RAMA.xp
	local n = M.num(t.cantidad, 1)
	if t.rama == "prof" then
		return format(r.varios, n, t.item and M.NombreObjeto(t.item) or L["material"])
	elseif t.rama == "objeto" then
		local nombre = t.item and M.NombreObjeto(t.item) or L["un objeto"]
		if n > 1 then return format(r.varios, n, nombre) end
		return format(r.uno, nombre)
	end
	return format(n == 1 and r.uno or r.varios, n)
end

---------------------------------------------------------------------------
-- Avisos internos (para que la vista se redibuje)
---------------------------------------------------------------------------

local oyentes = {}
function M.Escuchar(evento, fn)
	local lista = oyentes[evento]
	if not lista then
		lista = {}
		oyentes[evento] = lista
	end
	lista[#lista + 1] = fn
end

function M.Avisar(evento, ...)
	for _, fn in ipairs(oyentes[evento] or {}) do
		local ok, err = pcall(fn, ...)
		if not ok then N.Error(err) end
	end
end

---------------------------------------------------------------------------
-- Datos guardados
---------------------------------------------------------------------------

function M.Cuenta()
	local d = N.Datos(M.ID)
	if type(d.rutas) ~= "table" then d.rutas = {} end
	if type(d.orden) ~= "table" then d.orden = {} end
	d.seq = M.num(d.seq, 0)
	d.v = 1
	return d
end

function M.Personaje()
	local d = N.DatosPersonaje(M.ID)
	for _, k in ipairs({ "planes", "guias", "progreso", "marcas", "extra", "incluir" }) do
		if type(d[k]) ~= "table" then d[k] = {} end
	end
	return d
end

local function nuevoId(prefijo)
	local d = M.Cuenta()
	d.seq = d.seq + 1
	return prefijo .. tostring(time and time() or 0) .. "_" .. d.seq
end

-- Un tramo limpio a partir de lo que llegue (plantilla, importación, editor).
function M.NuevoTramo(t)
	t = type(t) == "table" and t or {}
	local rama = M.RAMA[t.rama] and t.rama or "xp"
	local cant = floor(M.num(tonumber(t.cantidad), rama == "prof" and 20 or (rama == "objeto" and 1 or 3)))
	if cant < 1 then cant = 1 elseif cant > 99 then cant = 99 end
	local tramo = { uid = nuevoId("t"), rama = rama, cantidad = cant }
	if t.item then tramo.item = tonumber(t.item) end
	if type(t.fijas) == "table" and #t.fijas > 0 then
		tramo.fijas = {}
		for _, q in ipairs(t.fijas) do if tonumber(q) then tramo.fijas[#tramo.fijas + 1] = tonumber(q) end end
	end
	if type(t.quitar) == "table" and #t.quitar > 0 then
		tramo.quitar = {}
		for _, q in ipairs(t.quitar) do if tonumber(q) then tramo.quitar[#tramo.quitar + 1] = tonumber(q) end end
	end
	return tramo
end

function M.Rutas()
	local d = M.Cuenta()
	local out, vistos = {}, {}
	for _, id in ipairs(d.orden) do
		if type(d.rutas[id]) == "table" and not vistos[id] then
			out[#out + 1] = d.rutas[id]
			vistos[id] = true
		end
	end
	-- Una ruta que quedó fuera del orden (datos editados a mano) también cuenta.
	for id, r in pairs(d.rutas) do
		if not vistos[id] and type(r) == "table" then
			out[#out + 1] = r
			d.orden[#d.orden + 1] = id
		end
	end
	return out
end

function M.Ruta(id)
	if not id then return nil end
	local r = M.Cuenta().rutas[id]
	if type(r) ~= "table" then return nil end
	if type(r.tramos) ~= "table" then r.tramos = {} end
	return r
end

function M.NuevaRuta(nombre, tramos, plantilla)
	local d = M.Cuenta()
	local r = { id = nuevoId("r"), nombre = (type(nombre) == "string" and nombre ~= "") and nombre or L["Mi ruta"],
		creada = time and time() or 0, tramos = {}, plantilla = plantilla }
	r.cambiada = r.creada
	for _, t in ipairs(tramos or {}) do r.tramos[#r.tramos + 1] = M.NuevoTramo(t) end
	d.rutas[r.id] = r
	d.orden[#d.orden + 1] = r.id
	M.Personaje().editando = r.id
	M.Avisar("RUTAS")
	return r
end

-- Marca la ruta como cambiada: su plan del personaje se rehace.
function M.Cambio(r)
	if not r then return end
	r.cambiada = time and time() or 0
	M.Avisar("RUTA", r.id)
end

function M.BorrarRuta(id)
	local d = M.Cuenta()
	if not d.rutas[id] then return false end
	d.rutas[id] = nil
	for i = #d.orden, 1, -1 do
		if d.orden[i] == id then table.remove(d.orden, i) end
	end
	local p = M.Personaje()
	p.planes[id], p.progreso[id] = nil, nil
	if p.activa == id then p.activa = nil end
	if p.editando == id then p.editando = nil end
	if M.Guias and M.Guias.Retirar then M.Guias.Retirar(id) end
	p.guias[id] = nil
	M.Avisar("RUTAS")
	return true
end

-- La ruta que se edita en la página: la elegida, la activa, o la primera.
function M.RutaEditada()
	local p = M.Personaje()
	local r = M.Ruta(p.editando) or M.Ruta(p.activa)
	if r then return r end
	-- La primera, igual que M.Ruta: sus tramos siempre en una tabla.
	r = M.Rutas()[1]
	if r and type(r.tramos) ~= "table" then r.tramos = {} end
	return r
end

-- La ruta en seguimiento de este personaje (la que siguió con "Seguir").
function M.RutaActiva()
	return M.Ruta(M.Personaje().activa)
end

-- Una firma de lo que define el plan: si cambia, el plan se rehace.
function M.Firma(r)
	if not r then return "" end
	local partes = {}
	for i, t in ipairs(r.tramos) do
		partes[i] = concat({ t.uid or "", t.rama or "", tostring(t.cantidad or ""), tostring(t.item or ""),
			concat(t.fijas or {}, "."), concat(t.quitar or {}, ".") }, ",")
	end
	return concat(partes, ";")
end

---------------------------------------------------------------------------
-- Exportar e importar como texto: !ALFARUTA1!<nombre>!<tramos>!<control>
-- tramo = rama,cantidad,item,fijas(a.b.c),quitar(a.b); el nombre va escapado.
-- Es solo texto: al importar se lee campo por campo, nunca se ejecuta.
---------------------------------------------------------------------------

local CABEZA = "!ALFARUTA1!"

local function esc(s)
	return (tostring(s or ""):gsub("[^%w _%-]", function(c) return format("%%%02X", c:byte()) end))
end

local function unesc(s)
	return (tostring(s or ""):gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end))
end

local function control(s)
	local n = 0
	for i = 1, #s do n = (n * 31 + s:byte(i)) % 65521 end
	return format("%04x", n)
end

function M.Exportar(r)
	if not r then return "" end
	local tramos = {}
	for i, t in ipairs(r.tramos) do
		tramos[i] = concat({ t.rama, tostring(t.cantidad or 1), t.item and tostring(t.item) or "",
			concat(t.fijas or {}, "."), concat(t.quitar or {}, ".") }, ",")
	end
	local cuerpo = esc(r.nombre) .. "!" .. concat(tramos, ";")
	return CABEZA .. cuerpo .. "!" .. control(cuerpo)
end

local function lista(s)
	local out = {}
	for n in tostring(s or ""):gmatch("%d+") do
		if #out < 60 then out[#out + 1] = tonumber(n) end
	end
	return out
end

-- texto -> nombre, tramos | nil, motivo
function M.LeerImportacion(texto)
	if type(texto) ~= "string" then return nil, L["No pegaste nada."] end
	texto = texto:gsub("^%s+", ""):gsub("%s+$", "")
	if texto:sub(1, #CABEZA) ~= CABEZA then return nil, L["Ese texto no es una ruta de Alfa."] end
	if #texto > 6000 then return nil, L["El texto es demasiado largo."] end
	local resto = texto:sub(#CABEZA + 1)
	local cuerpo, sello = resto:match("^(.*)!(%x%x%x%x)$")
	if not cuerpo then return nil, L["Falta el final del texto: cópialo completo."] end
	if control(cuerpo) ~= sello then return nil, L["El texto llegó cortado o cambiado: cópialo otra vez."] end
	local nombre, crudo = cuerpo:match("^([^!]*)!(.*)$")
	if not nombre then return nil, L["Ese texto no es una ruta de Alfa."] end
	local tramos = {}
	for parte in (crudo .. ";"):gmatch("([^;]*);") do
		if parte ~= "" and #tramos < 40 then
			local rama, cant, item, fijas, quitar = parte:match("^(%a+),(%d*),(%d*),([%d%.]*),?([%d%.]*)$")
			if rama and M.RAMA[rama] then
				tramos[#tramos + 1] = { rama = rama, cantidad = tonumber(cant), item = tonumber(item),
					fijas = lista(fijas), quitar = lista(quitar) }
			end
		end
	end
	if #tramos == 0 then return nil, L["La ruta no trae tramos."] end
	nombre = N.Cortar(unesc(nombre), 60)
	return nombre ~= "" and nombre or L["Ruta importada"], tramos
end

function M.Importar(texto)
	local nombre, tramos = M.LeerImportacion(texto)
	if not nombre then return nil, tramos end
	return M.NuevaRuta(nombre, tramos, "importada")
end

---------------------------------------------------------------------------
-- Plantillas: rutas listas para empezar (cada una se puede cambiar después)
---------------------------------------------------------------------------

-- La profesión de recolección del personaje decide el material (Indice.lua).
local function material()
	local I = M.Indice
	return I and I.MaterialSugerido and I.MaterialSugerido() or nil
end

M.PLANTILLAS = {
	{ clave = "rapido", nombre = L["Subir rápido"], icono = "ic-nivel",
		desc = L["Solo misiones de XP, las mejores cerca de ti, en tres tandas."],
		tramos = function() return { { rama = "xp", cantidad = 5 }, { rama = "xp", cantidad = 5 }, { rama = "xp", cantidad = 5 } } end },
	{ clave = "equilibrada", nombre = L["Equilibrada"], icono = "ic-ruta",
		desc = L["3 de XP, 3 de oro, 3 de XP, 20 de tu profesión y 3 de clase para un objeto único."],
		tramos = function()
			return { { rama = "xp", cantidad = 3 }, { rama = "oro", cantidad = 3 }, { rama = "xp", cantidad = 3 },
				{ rama = "prof", cantidad = 20, item = material() }, { rama = "clase", cantidad = 3 } }
		end },
	{ clave = "oro", nombre = L["Hacer oro"], icono = "ic-oro",
		desc = L["Misiones que dejan dinero y materiales para vender."],
		tramos = function()
			return { { rama = "oro", cantidad = 5 }, { rama = "prof", cantidad = 20, item = material() }, { rama = "oro", cantidad = 5 } }
		end },
	{ clave = "prof", nombre = L["Profesión"], icono = "ic-oficios",
		desc = L["Junta materiales de tu profesión, con unas misiones de XP en medio."],
		tramos = function()
			local m = material()
			return { { rama = "prof", cantidad = 20, item = m }, { rama = "xp", cantidad = 3 }, { rama = "prof", cantidad = 20, item = m } }
		end },
	{ clave = "alfa", nombre = L["Recomendada por Alfa"], icono = "ic-lobo",
		desc = L["Alfa elige todo: misiones ordenadas por XP por distancia y tus misiones de clase."],
		tramos = function()
			local t = { { rama = "xp", cantidad = 6 }, { rama = "xp", cantidad = 6 } }
			local I = M.Indice
			if I and I.HayClase and I.HayClase() then t[#t + 1] = { rama = "clase", cantidad = 3 } end
			t[#t + 1] = { rama = "xp", cantidad = 6 }
			return t
		end },
}

function M.Plantilla(clave)
	for _, p in ipairs(M.PLANTILLAS) do
		if p.clave == clave then return p end
	end
	return nil
end

-- 1.7.9 (38): una ruta por plantilla. Toxic tenía dos «Hacer oro» y dos «Subir rápido» y las limpiaba a mano: crear
-- desde una plantilla que ya tienes ya no suma otra. La que tenías (la que sigues, o la más nueva) se pone al día con
-- la plantilla: su id, su guía y lo que llevabas se quedan. Las demás repetidas se van. Todo con «Deshacer»
-- (M.DeshacerPlantilla), en el aviso.
-- Revisión (seguimiento de la 38): solo se renueva o se va una ruta que sigue como salió de la plantilla (sin tramos
-- tuyos, sin otro nombre, sin ser una copia) y que ningún otro personaje sigue (las rutas son de toda la cuenta y lo
-- que sigues es de cada personaje: M.OtroSigue). Los tramos iguales a los de la plantilla se quedan con su uid: lo
-- hecho no se pierde y, si nada cambió, la guía ni se toca. Si renuevas la que sigues, tu guía se rehace callada.
--   M.DesdePlantilla(clave[, op]) -> ruta, renovada   op.seguira = quien llama la va a seguir (no la rehace aquí)

-- Quién sigue qué, por personaje (en la cuenta): se anota al entrar, al seguir algo y al salir.
--   M.AnotarSiguen()   M.OtroSigue(campo "ruta"|"plan", id, creada) -> ¿otro personaje la sigue, o pudo seguirla
--   antes de que esto se anotara (creada antes de M.Cuenta().siguenDesde)?
local function miClave()
	local n = N.Leer(UnitName and UnitName("player"))
	if type(n) ~= "string" or n == "" then return nil end
	local r = N.Reino and N.Reino() or N.Leer(GetRealmName and GetRealmName())
	return n .. "-" .. (type(r) == "string" and r or "")
end
local function siguen()
	local c = M.Cuenta()
	if type(c.siguen) ~= "table" then c.siguen = {} end
	if not tonumber(c.siguenDesde) then c.siguenDesde = time and time() or 0 end
	return c.siguen, c.siguenDesde
end
function M.AnotarSiguen()
	local k = miClave()
	local s = siguen()
	if not k then return end
	local pj = M.Personaje()
	s[k] = { ruta = pj.activa, plan = pj.planActivo, t = time and time() or 0 }
end
function M.OtroSigue(campo, id, creada)
	local s, desde = siguen()
	if (tonumber(creada) or 0) < desde then return true end
	local yo = miClave()
	for k, v in pairs(s) do
		if k ~= yo and type(v) == "table" and v[campo] == id then return true end
	end
	return false
end
N.AlConectar(function() M.AnotarSiguen() end)
N.Evento("PLAYER_LOGOUT", function() M.AnotarSiguen() end)

-- Un tramo sin su uid (lo que lo hace igual a otro).
local function firmaTramo(t)
	return concat({ t.rama or "", tostring(t.cantidad or ""), tostring(t.item or ""), concat(t.fijas or {}, "."), concat(t.quitar or {}, ".") }, ",")
end
local function firmaTramos(lista)
	local partes = {}
	for i, t in ipairs(lista or {}) do partes[i] = firmaTramo(t) end
	return concat(partes, ";")
end
M.FirmaTramos = firmaTramos

local deshacerPlantilla -- { r, antes = copia de r, borradas = { { r, at } } }
function M.DesdePlantilla(clave, op)
	local p = M.Plantilla(clave)
	if not p then return nil end
	op = type(op) == "table" and op or {}
	local ok, tramos = pcall(p.tramos)
	if not ok or type(tramos) ~= "table" then tramos = { { rama = "xp", cantidad = 3 } } end
	local nuevos = {}
	for _, t in ipairs(tramos) do nuevos[#nuevos + 1] = M.NuevoTramo(t) end
	local firmaNueva = firmaTramos(nuevos)
	local pj = M.Personaje()
	M.AnotarSiguen()
	-- (como salió de la plantilla: con su firma de entonces o, si es de antes, igual a la de ahora)
	local function sinEditar(r)
		if r.copia or r.nombre ~= p.nombre then return false end
		local f = firmaTramos(r.tramos)
		if r.firmaPlantilla then return f == r.firmaPlantilla end
		return f == firmaNueva
	end
	local viejas = {}
	for _, r in ipairs(M.Rutas()) do
		if r.plantilla == p.clave and sinEditar(r) and (r.id == pj.activa or not M.OtroSigue("ruta", r.id, r.creada)) then
			viejas[#viejas + 1] = r
		end
	end
	if #viejas == 0 then
		local r = M.NuevaRuta(p.nombre, tramos, p.clave)
		r.firmaPlantilla = firmaTramos(r.tramos)
		return r, false
	end
	table.sort(viejas, function(a, b)
		if (a.id == pj.activa) ~= (b.id == pj.activa) then return a.id == pj.activa end
		return (tonumber(a.creada) or 0) > (tonumber(b.creada) or 0)
	end)
	local r = viejas[1]
	local d = { r = r, antes = M.Copia(r), borradas = {} }
	local firmaAntes = M.Firma(r)
	-- (los tramos iguales se quedan con su uid: su avance y su guía siguen valiendo)
	local usados, lista = {}, {}
	for _, t in ipairs(nuevos) do
		local f, igual = firmaTramo(t), nil
		for i, v in ipairs(r.tramos) do
			if not usados[i] and firmaTramo(v) == f then igual = i break end
		end
		if igual then usados[igual] = true lista[#lista + 1] = r.tramos[igual] else lista[#lista + 1] = t end
	end
	r.tramos = lista
	r.nombre = p.nombre
	r.firmaPlantilla = firmaTramos(r.tramos)
	pj.editando = r.id
	local orden = M.Cuenta().orden
	for k = 2, #viejas do
		local x = viejas[k]
		if x.id ~= pj.activa then
			local at
			for i, id in ipairs(orden) do if id == x.id then at = i end end
			d.borradas[#d.borradas + 1] = { r = M.Copia(x), at = at, plan = M.Copia(pj.planes[x.id]),
				progreso = M.Copia(pj.progreso[x.id]), guia = M.Copia(pj.guias[x.id]) }
			M.BorrarRuta(x.id)
		end
	end
	deshacerPlantilla = d
	M.Cambio(r)
	M.Avisar("RUTAS")
	-- (la que sigues, con otros tramos: la guía en marcha se rehace con ellos, sin otro aviso)
	if M.Firma(r) ~= firmaAntes and pj.activa == r.id and not op.seguira and M.Seguir then M.Seguir(r, "callado") end
	M.Aviso(L["Tu ruta se renovó"], format(L["La nueva tomó el lugar de «%s»; lo que ya hiciste se queda."], r.nombre), {
		icono = p.icono or "ic-ruta", lya = false, sirve = false, pedido = true,
		accion = { texto = L["Deshacer"], alClic = function() M.DeshacerPlantilla() end } })
	return r, true
end

-- Vuelve la ruta como estaba y las repetidas que se fueron. -> true
function M.DeshacerPlantilla()
	local d = deshacerPlantilla
	if not d then return false end
	deshacerPlantilla = nil
	local c = M.Cuenta()
	local r = d.r
	if c.rutas[r.id] == r then
		for k in pairs(r) do r[k] = nil end
		for k, v in pairs(d.antes) do r[k] = v end
		M.Cambio(r)
	end
	for _, x in ipairs(d.borradas) do
		if not c.rutas[x.r.id] then
			c.rutas[x.r.id] = x.r
			table.insert(c.orden, math.min(x.at or (#c.orden + 1), #c.orden + 1), x.r.id)
			local pj = M.Personaje()
			pj.planes[x.r.id], pj.progreso[x.r.id], pj.guias[x.r.id] = x.plan, x.progreso, x.guia
		end
	end
	M.Avisar("RUTAS")
	local pj = M.Personaje()
	if pj.activa == r.id and pj.guias[r.id] and M.Seguir then M.Seguir(r, true) end
	return true
end
function M.PuedeDeshacerPlantilla() return deshacerPlantilla ~= nil end
