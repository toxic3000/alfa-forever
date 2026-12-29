-- Alfa - Mazmorras: el resumen al terminar una mazmorra (1.3.8). toxic3000 /
-- La Jauría. GPL-3.0.
--
-- Al vencer al último jefe, en vez del aviso de siempre, una tarjeta con lo
-- que fue la vuelta: el tiempo (del cronómetro, Cronometro.lua) y si es tu
-- récord, tu daño o tu curación (del medidor del juego: lo que sumaste desde
-- que entraste) y tu botín (lo poco común o mejor que te tocó, con su ícono).
--
-- Reglas:
--   * La vuelta empieza al entrar (Cronometro.lua): ahí se anota cuánto
--     llevaba el medidor (fuera de combate, legible); al final se resta. Si
--     el medidor se reinició en medio, se toma lo que diga al final.
--   * El botín sale de tus propios mensajes de botín (CHAT_MSG_LOOT con los
--     textos del juego, «Recibes botín: ...»); un texto secreto no se lee.
--   * La tarjeta solo sale fuera de combate (N.AlLibre) y se esconde sola si
--     empieza una pelea o pasan 30 s; sus dos botones son tuyos.
--   * Ajuste mazmorras.resumenFin (sí). Apagado: el aviso de siempre.
--
--   Rs.Mostrar(key, crono, veces, accion) -> true | false   Rs.Ocultar()   Rs.Marco()
--   Rs.Daño() -> dano, cura (lo del medidor ahora, o nil)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, pcall, tonumber, format, match = type, ipairs, pairs, pcall, tonumber, string.format, string.match
local max, min, floor, abs = math.max, math.min, math.floor, math.abs

local Rs = {}
M.ResumenVuelta = Rs

local ID = D.ID
local ANCHO, PAD = 380, 14
local BOTIN_MAX = 6
local SEGUNDOS = 30

local esperando    -- 1.5.6: la mazmorra cuya tarjeta espera su momento (N.AlLibre)
local historiales  -- 1.5.7: tu historial por mazmorra (abajo)
local fin          -- 1.5.6: { key, t } el último final contado (Rs.UltimoFin)
local podios = {}  -- 1.5.6 (N7): key -> el podio de esa vuelta (Podio.lua, Rs.ConPodio)
local function podioDe(key) return type(key) == "string" and podios[key] or nil end

local function activo() return N.Get(ID, "resumenFin") ~= false end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function leer(v) return D.Legible(v) end

local function prog() return N.DatosPersonaje(ID) end
-- 1.5.7 (P1): la vuelta que cuenta (Vuelta.lua), no cualquiera que quedó guardada.
local function vuelta()
	local Vu = M.Vuelta
	if Vu and Vu.Actual then return Vu.Actual() end
	local v = prog().vuelta
	return type(v) == "table" and v or nil
end
-- La vuelta donde se escribe: la de la mazmorra donde estás (se abre si aún no la hay).
local function vueltaAqui()
	local Vu = M.Vuelta
	if Vu and Vu.Abierta then return Vu.Abierta() end
	return vuelta()
end

---------------------------------------------------------------------------
-- El medidor: lo tuyo en la sesión «todo» (legible fuera de combate)
-- 1.5.7 (P6): de TU fila, aunque otra cosa del medidor llegue secreta (antes un «por segundo»
-- secreto de cualquier fila tiraba todo: «Más daño: tú» sin tu número); si el medidor no la da, la
-- del podio (Podio.lua lee fila por fila).
---------------------------------------------------------------------------
local PODIO = { dano = "dano", curacion = "curacion" }
local function tuyo(tipo)
	local C = rawget(_G, "AlfaCombate")
	if type(C) == "table" and type(C.LeerMedidor) == "function" then
		local ok, r = pcall(C.LeerMedidor, "todo", tipo, 40)
		if ok and type(r) == "table" and r.ok then
			local vi = false
			for _, f in ipairs(r.filas or {}) do
				if f.yo then
					vi = true
					local v = leer(f.valor)
					if type(v) == "number" then return v end
				end
			end
			if not vi and not r.secreto and not r.vacia then return 0 end
		end
	end
	local Po = M.Podio
	if Po and Po.LeerTipo and PODIO[tipo] then
		local okP, filas = pcall(Po.LeerTipo, tipo == "dano" and "DamageDone" or "HealingDone")
		for _, x in pairs(okP and type(filas) == "table" and filas or {}) do
			if type(x) == "table" and x.yo and type(x.valor) == "number" then return x.valor end
		end
	end
	return nil
end
Rs.Tuyo = tuyo

function Rs.Dano()
	if enCombate() then return nil end
	return tuyo("dano"), tuyo("curacion")
end

-- Al empezar la vuelta: lo que llevaba el medidor (una vez por vuelta).
local function anotarInicio()
	local v = vueltaAqui()
	if not v or v.vacia or v.dano0 ~= nil or enCombate() then return end
	local dano, cura = Rs.Dano()
	v.dano0, v.cura0 = dano or false, cura or false
	v.botin = type(v.botin) == "table" and v.botin or {}
end
Rs.AnotarInicio = anotarInicio

-- 1.5.7 (P6): con lo que llevabas al empezar. Sin eso (el medidor no se pudo leer al entrar), lo
-- tuyo en la foto del podio de ese momento; sin ninguno, nada (antes salía todo lo de la sesión).
-- -> lo de esta vuelta | nil
local function miNombre()
	local n = UnitName and leer(UnitName("player"))
	return type(n) == "string" and n ~= "" and n or nil
end
local function desdeInicio(ahora, v, tipo)
	if type(ahora) ~= "number" then return nil end
	local antes = v and (tipo == "dano" and v.dano0 or v.cura0) or nil
	if type(antes) ~= "number" then
		local foto = v and type(v.podio0) == "table" and v.podio0[tipo == "dano" and "dano" or "curacion"]
		local yo = miNombre()
		antes = type(foto) == "table" and yo and tonumber(foto[yo]) or nil
	end
	if type(antes) ~= "number" then return nil end
	if ahora >= antes then return ahora - antes end
	return ahora -- (el medidor se reinició en medio)
end
Rs.DesdeInicio = desdeInicio

N.Evento("PLAYER_ENTERING_WORLD", function()
	-- Después del cronómetro (que espera 3 s): la vuelta ya existe.
	local f = function() N.FueraDeCombate("mazmorras.resumenInicio", anotarInicio) end
	if N.Una then N.Una("mazmorras.resumenInicio", 5, f) elseif N.Despues then N.Despues(5, f) end
end)

---------------------------------------------------------------------------
-- Tu botín de la vuelta
---------------------------------------------------------------------------
local patrones
local function esMio(texto)
	if not patrones then
		patrones = {}
		for _, g in ipairs({ "LOOT_ITEM_SELF", "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_PUSHED_SELF_MULTIPLE" }) do
			local p = D.Patron(rawget(_G, g))
			if p then patrones[#patrones + 1] = p end
		end
	end
	for _, p in ipairs(patrones) do
		if texto:find(p) then return true end
	end
	return false
end

-- 1.5.7 (P3): los enlaces de Forever (|cnIQ2:) también: N.Enlace (Alfa_Nucleo/Enlaces.lua).
local function enlace(texto)
	if N.Enlace then return N.Enlace(texto) end
	local link = match(texto, "(|c%x+|Hitem:[^|]+|h[^|]*|h|r)")
	local Hb = M.Historial
	return link, tonumber(match(texto, "|Hitem:(%d+)")), link and Hb and Hb.Calidad and Hb.Calidad(link) or nil
end

-- (1.5.7: en la vuelta donde estás; afuera solo justo al salir: lo que recoges después ya no es de ella)
-- -> la vuelta, la clave de la vuelta recién cerrada si es esa (lo del jefe final llega después)
local AL_SALIR = 90
local function vueltaDelBotin()
	local Vu = M.Vuelta
	local key = D.MazmorraActual and D.MazmorraActual()
	if key and Vu and Vu.Abierta then
		local v = Vu.Abierta(key)
		if v then return v end
		local c, ck = Vu.Cerrada()
		if c and ck == key then return c, ck end
		return nil
	end
	local v = vuelta()
	if v and (D.Ahora() - (tonumber(v.visto) or 0)) <= AL_SALIR then return v end
	return nil
end

-- La tarjeta del final, si es la de esa mazmorra y está a la vista, se pinta otra vez (junto: muchas cosas llegan a la vez).
function Rs.Repintar(key)
	local m = Rs.Marco and Rs.Marco()
	local a = m and m:IsShown() and m.alfaArgs
	if a and a[1] == key and Rs.Pintar then N.UnaSiNo("mazmorras.resumenTarde", 0.3, function()
		local b = m:IsShown() and m.alfaArgs
		if b and b[1] == key then pcall(Rs.Pintar, b[1], b[2], b[3], b[4]) end
	end) end
end

-- Lo que llegó después de cerrar la vuelta (el botín del jefe final): a su historial y a su tarjeta.
local function sumarTarde(key, id, link, q)
	local h = historiales()[key]
	if type(h) == "table" then
		h.objetos = (tonumber(h.objetos) or 0) + 1
		local u = type(h.ultimas) == "table" and h.ultimas[1]
		if type(u) == "table" then u.objetos = (tonumber(u.objetos) or 0) + 1 end
		if q and q >= 2 then
			h.botin = type(h.botin) == "table" and h.botin or {}
			table.insert(h.botin, 1, id)
			while #h.botin > Rs.BOTIN_HIST do table.remove(h.botin) end
		end
	end
	Rs.Repintar(key)
end

function Rs.Anotar(texto)
	if type(texto) ~= "string" or leer(texto) == nil then return false end
	local v, tarde = vueltaDelBotin()
	if not v or not esMio(texto) then return false end
	local link, id, q = enlace(texto)
	if not (link and id) then return false end
	v.objetos = (v.objetos or 0) + 1
	if M.Rendir then M.Rendir.Recogido(tarde or v.key, v.inicio, id, texto) end -- (1.9.6: lo que vale)
	if q and q >= 2 then
		v.botin = type(v.botin) == "table" and v.botin or {}
		if #v.botin < BOTIN_MAX then v.botin[#v.botin + 1] = { id = id, link = link, q = q } end
	end
	if tarde then pcall(sumarTarde, tarde, id, link, q) end
	return true
end

N.Evento("CHAT_MSG_LOOT", function(_, texto)
	if D.Secreto and D.Secreto(texto) then return end
	if issecretvalue and type(texto) ~= "nil" and issecretvalue(texto) then return end
	pcall(Rs.Anotar, texto)
end)

-- 1.5.7 (P1/P4): la vuelta la cierra Vuelta.lua (Vu.Cerrar: completa, a medias o sin final) y
-- guarda tu historial aquí (Rs.Guardar). Lo que llega tarde (el intento del jefe final, Intentos.lua)
-- entra a la vuelta recién cerrada (Vu.Cerrada, 2 min) y a su tarjeta.
Rs.CERRADA = 120
local tardeYa -- la vuelta cerrada a la que ya entró lo que llegó tarde (una vez)

---------------------------------------------------------------------------
-- 1.4.3 (41): lo que pasó en la vuelta: tus caídas, las del grupo ante un
-- jefe (de Intentos.lua) y al intento en que cayó cada jefe.
---------------------------------------------------------------------------
local Iv = M.Intentos
if Iv and Iv.Fin then
	local finJefe = Iv.Fin
	Iv.Fin = function(...)
		local r = finJefe(...)
		if type(r) ~= "table" then return r end
		local Vu = M.Vuelta
		local v = Vu and Vu.Abierta and Vu.Abierta(r.key) or nil
		local tarde = false
		if not v and Vu and Vu.Cerrada then
			local c, ck = Vu.Cerrada()
			if c and ck == r.key and c ~= tardeYa then v, tarde = c, true end
		end
		if v then
			if r.gano then
				v.jefes = type(v.jefes) == "table" and v.jefes or {}
				if #v.jefes < 12 then v.jefes[#v.jefes + 1] = { nombre = r.nombre, intento = r.intento or 1 } end
			else
				v.wipes = (v.wipes or 0) + 1
			end
			-- La tarjeta ya salió con la vuelta cerrada: se pinta otra vez con el jefe final.
			if tarde then
				tardeYa = v
				local m = Rs.Marco and Rs.Marco()
				local a = m and m:IsShown() and m.alfaArgs
				if a and a[1] == r.key and Rs.Pintar then pcall(Rs.Pintar, a[1], a[2], a[3], a[4]) end
			end
		end
		return r
	end
end

N.Evento("PLAYER_DEAD", function()
	local dentro = M.Crono and M.Crono.Instancia and M.Crono.Instancia()
	if not dentro then return end
	local v = vueltaAqui()
	if v and not v.vacia then v.muertes = (v.muertes or 0) + 1 end
end)

-- Quién hizo qué (del medidor del juego, la sesión «todo», fuera de combate):
-- -> { { que, nombre }, ... } (lo secreto no se lee: esa parte no sale).
local QUE = { { "dano", "Más daño" }, { "curacion", "Más curación" }, { "cortes", "Más cortes" } }
function Rs.QuienHizo()
	local out = {}
	if enCombate() then return out end
	local C = rawget(_G, "AlfaCombate")
	if type(C) ~= "table" or type(C.LeerMedidor) ~= "function" then return out end
	for _, q in ipairs(QUE) do
		local ok, r = pcall(C.LeerMedidor, "todo", q[1], 3)
		local f1 = ok and type(r) == "table" and r.ok and type(r.filas) == "table" and r.filas[1] or nil
		local nombre = f1 and leer(f1.nombre)
		local valor = f1 and leer(f1.valor)
		if type(nombre) == "string" and nombre ~= "" and type(valor) == "number" and valor > 0 then
			out[#out + 1] = { que = q[2], nombre = nombre, yo = f1.yo }
		end
	end
	return out
end

-- Las líneas de la vuelta: caídas e intentos; quién hizo qué. -> { texto, ... }
function Rs.Lineas(v)
	local out = {}
	v = type(v) == "table" and v or {}
	local partes = {}
	local m, w = tonumber(v.muertes) or 0, tonumber(v.wipes) or 0
	partes[#partes + 1] = m == 0 and L["Sin caer ni una vez"] or N.Plural(m, L["Caíste %d vez"], L["Caíste %d veces"])
	if w > 0 then partes[#partes + 1] = N.Plural(w, L["el grupo cayó %d vez ante un jefe"], L["el grupo cayó %d veces ante un jefe"]) end
	local duros = {}
	for _, j in ipairs(type(v.jefes) == "table" and v.jefes or {}) do
		if (tonumber(j.intento) or 1) > 1 then duros[#duros + 1] = format(L["%s al intento %d"], j.nombre or "?", j.intento) end
	end
	out[#out + 1] = table.concat(partes, " \194\183 ")
	if #duros > 0 then out[#out + 1] = table.concat(duros, ", ", 1, min(3, #duros)) end
	local q = Rs.QuienHizo()
	if #q > 0 then
		local t = {}
		for _, x in ipairs(q) do t[#t + 1] = format(L["%s: %s"], L[x.que], x.yo and L["tú"] or x.nombre) end
		out[#out + 1] = table.concat(t, " \194\183 ")
	end
	-- 1.9.6: lo que te dejó la vuelta (Rendir.lua)
	for _, l in ipairs(M.Rendir and M.Rendir.Lineas(v) or {}) do out[#out + 1] = l end
	-- 1.5.7 (P4): la primera vuelta a una de Forever: lo que Alfa aprendió va aquí (un aviso menos).
	local ap = tonumber(v.aprendio)
	if ap and ap > 0 then
		out[#out + 1] = format(L["Alfa aprendió %s: la próxima vez te enseña su orden y lo que sueltan."], N.Plural(ap, L["%d jefe"], L["%d jefes"]))
	end
	return out
end

---------------------------------------------------------------------------
-- 1.4.3 (50): tu historial por mazmorra (por personaje): cuántas veces, tu
-- mejor tiempo (Cronometro.lua) y el botín que te tocó en sus vueltas.
--   N.DatosPersonaje("mazmorras").vueltas[key] = { n (1.5.7: vueltas cerradas), objetos, botin = { id, ... },
--     ultimas = { { t, inicio, seg, motivo, vencidos, total, muertes, wipes, objetos, jefes = { { nombre, intento } } } } }
--   Rs.Historial(key) -> { veces, mejor, ultima, objetos, botin, ultimas, n } | nil
-- 1.5.7 (P4): TODA vuelta queda aquí (Vuelta.lua la cierra): completa, a medias o sin final conocido.
---------------------------------------------------------------------------
Rs.ULTIMAS, Rs.BOTIN_HIST = 5, 12
historiales = function()
	local p = prog()
	if type(p.vueltas) ~= "table" then p.vueltas = {} end
	return p.vueltas
end

function Rs.Guardar(key, crono)
	if type(key) ~= "string" or type(crono) ~= "table" then return end
	local hs = historiales()
	local h = type(hs[key]) == "table" and hs[key] or { objetos = 0, botin = {}, ultimas = {} }
	hs[key] = h
	local v = type(crono.vuelta) == "table" and crono.vuelta or {}
	h.n = (tonumber(h.n) or #(type(h.ultimas) == "table" and h.ultimas or {})) + 1
	h.objetos = (tonumber(h.objetos) or 0) + (tonumber(v.objetos) or 0)
	h.botin = type(h.botin) == "table" and h.botin or {}
	for _, e in ipairs(type(v.botin) == "table" and v.botin or {}) do
		if type(e) == "table" and e.id then
			table.insert(h.botin, 1, e.id)
			while #h.botin > Rs.BOTIN_HIST do table.remove(h.botin) end
		end
	end
	h.ultimas = type(h.ultimas) == "table" and h.ultimas or {}
	local u = { t = D.Ahora and D.Ahora() or (time and time()) or 0, inicio = tonumber(v.inicio), seg = crono.seg,
		motivo = crono.motivo or v.motivo or "completa", vencidos = tonumber(v.vencidos), total = tonumber(v.total),
		muertes = v.muertes, wipes = v.wipes, objetos = v.objetos,
		jefes = type(v.jefes) == "table" and v.jefes or nil, qs = v.qs }
	-- 1.9.6: lo que rindió (Rendir.lua)
	for _, k in ipairs(M.Vuelta and M.Vuelta.MEDIDAS or {}) do u[k] = v[k] end
	table.insert(h.ultimas, 1, u)
	while #h.ultimas > Rs.ULTIMAS do table.remove(h.ultimas) end
end

-- 1.9.6: la vuelta que se había guardado a medias sigue (Vuelta.lua, la misma copia): su renglón se quita, y al cerrarse
-- se guarda entera. -> el renglón que tenía | nil
function Rs.Quitar(key, v)
	local h = historiales()[key]
	for i, u in ipairs(type(h) == "table" and type(h.ultimas) == "table" and h.ultimas or {}) do
		if u.inicio == v.inicio then
			table.remove(h.ultimas, i)
			h.n = max(0, (tonumber(h.n) or 1) - 1)
			h.objetos = max(0, (tonumber(h.objetos) or 0) - (tonumber(v.objetos) or 0))
			for _, e in ipairs(type(v.botin) == "table" and v.botin or {}) do
				for j, id in ipairs(h.botin or {}) do if id == e.id then table.remove(h.botin, j) break end end
			end
			return u
		end
	end
	return nil
end

function Rs.Historial(key)
	if type(key) ~= "string" then return nil end
	local h = historiales()[key]
	local cr = M.Crono and M.Crono.Datos(key)
	if type(h) ~= "table" and type(cr) ~= "table" then return nil end
	h = type(h) == "table" and h or {}
	return { veces = cr and cr.veces or #(h.ultimas or {}), mejor = cr and cr.mejor, ultima = cr and cr.ultima,
		objetos = tonumber(h.objetos) or 0, botin = h.botin or {}, ultimas = h.ultimas or {}, n = tonumber(h.n) or #(h.ultimas or {}) }
end

-- 1.5.7 (P4): una vuelta de «Tus vueltas», en corto: «29/11 · 40 min · 1 de 8 jefes · a medias».
-- -> titulo, texto, completa
function Rs.LineaVuelta(u)
	if type(u) ~= "table" then return nil end
	local partes = {}
	if type(u.t) == "number" and u.t > 0 and date then
		local ok, f = pcall(date, "%d/%m", u.t)
		if ok and type(f) == "string" then partes[1] = f end
	end
	if tonumber(u.seg) then partes[#partes + 1] = N.Duracion(u.seg) end
	local titulo = table.concat(partes, " \194\183 ")
	local texto = {}
	local n, total = tonumber(u.vencidos), tonumber(u.total)
	if n and total and total > 0 then texto[#texto + 1] = format(L["%d de %d jefes"], n, total)
	elseif n then texto[#texto + 1] = N.Plural(n, L["%d jefe"], L["%d jefes"]) end
	local completa = (u.motivo or "completa") == "completa"
	texto[#texto + 1] = completa and L["completa"] or (u.motivo == "sinFinal" and L["sin final conocido"]) or L["a medias"]
	local m = tonumber(u.muertes) or 0
	if m > 0 then texto[#texto + 1] = N.Plural(m, L["caíste %d vez"], L["caíste %d veces"]) end
	for _, j in ipairs(type(u.jefes) == "table" and u.jefes or {}) do
		if (tonumber(j.intento) or 1) > 1 then texto[#texto + 1] = format(L["%s al intento %d"], j.nombre or "?", j.intento) break end
	end
	local dio = M.Rendir and M.Rendir.Corto(u) -- (1.9.6)
	if dio then texto[#texto + 1] = dio end
	return titulo, table.concat(texto, " \194\183 "), completa
end

-- Una línea para el chat o una tarjeta: «5 vueltas · récord 32 min · 7 objetos».
function Rs.LineaHistorial(key)
	local h = Rs.Historial(key)
	if not h or (h.veces or 0) == 0 then return nil end
	local t = { N.Plural(h.veces, L["%d vuelta"], L["%d vueltas"]) }
	if h.mejor then t[#t + 1] = format(L["récord %s"], N.Duracion(h.mejor)) end
	if (h.objetos or 0) > 0 then t[#t + 1] = N.Plural(h.objetos, L["%d objeto de botín"], L["%d objetos de botín"]) end
	return table.concat(t, " \194\183 ")
end

---------------------------------------------------------------------------
-- La tarjeta
---------------------------------------------------------------------------
local t

local function icono(id)
	local CI = C_Item
	if CI and CI.GetItemIconByID then
		local ok, x = pcall(CI.GetItemIconByID, id)
		if ok and x then return x end
	end
	return 134400
end

-- 1.7.8 (Toxic, foto: «33 min 32 s106mil»): un número grande dicho en corto y con espacio, con el
-- formato de Alfa (N.Numero: el separador de tu idioma): «9,999», «12.4 mil», «106 mil», «10 M».
-- Lo usa también el podio (Podio.lua), para que los dos digan lo mismo. -> texto
local function numero(v)
	v = tonumber(v)
	if not v then return "?" end
	local a = abs(v)
	if a < 10000 then return N.Numero(floor(v + 0.5)) end
	if a < 999500 then
		-- (de 100 mil para arriba, sin decimal)
		local k = a < 99950 and v / 1000 or floor(v / 1000 + 0.5)
		return format(L["%s mil"], N.Numero(k))
	end
	local m = v / 1e6
	if abs(m) >= 99.95 then m = floor(m + 0.5) end
	return format(L["%s M"], N.Numero(m))
end
Rs.Numero = numero

-- 1.7.8: el tiempo de la vuelta en corto, para su columna: «33:32»; con una hora o más,
-- «1 h 05 min» (sin los segundos). -> texto
function Rs.Tiempo(seg)
	seg = max(0, floor(tonumber(seg) or 0))
	if seg < 3600 then return format("%d:%02d", floor(seg / 60), seg % 60) end
	return N.Duracion(seg - seg % 60)
end

-- Una cifra: su número grande y su nombre abajo, en una columna de ancho fijo (Rs.Columnas).
local function cifra(padre)
	local c = CreateFrame("Frame", nil, padre)
	c.Valor = K.Texto(c, "cifra", "texto")
	c.Valor:SetPoint("TOPLEFT", c, "TOPLEFT", 0, 0)
	c.Valor:SetJustifyH("LEFT")
	c.Nombre = K.Texto(c, "pequeno", "textoTenue")
	c.Nombre:SetPoint("TOPLEFT", c.Valor, "BOTTOMLEFT", 0, -2)
	c.Nombre:SetJustifyH("LEFT")
	function c:Set(valor, nombre, color)
		K.Escribir(self.Valor, valor)
		K.ColorTexto(self.Valor, color or "texto")
		K.Escribir(self.Nombre, nombre)
	end
	return c
end

-- 1.7.8 (Toxic, foto: el tiempo se encimaba con el daño): las cifras en columnas de ancho fijo que
-- reparten el ancho; cada cifra baja de tamaño (K.Encajar) hasta caber en la suya, y todas quedan
-- del mismo tamaño (el de la que más tuvo que bajar). El nombre va debajo, en dos líneas como mucho.
-- -> el alto de la fila
local ROLES_CIFRA = { "cifra", "titulo", "subtitulo", "encabezado", "etiqueta" }
local ENTRE_COL = 10
function Rs.Columnas(cifras, x, y, ancho)
	local n = #cifras
	if n == 0 then return 0 end
	local col = floor((ancho - (n - 1) * ENTRE_COL) / n)
	local desde = 1
	for _, c in ipairs(cifras) do
		local rol = K.Encajar(c.Valor, col, ROLES_CIFRA)
		for i = desde, #ROLES_CIFRA do
			if ROLES_CIFRA[i] == rol then desde = i break end
		end
	end
	local roles = {}
	for i = desde, #ROLES_CIFRA do roles[#roles + 1] = ROLES_CIFRA[i] end
	local alto = 0
	for i, c in ipairs(cifras) do
		K.Encajar(c.Valor, col, roles)
		K.Parrafo(c.Nombre, col, 2)
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", c:GetParent(), "TOPLEFT", x + (i - 1) * (col + ENTRE_COL), -y)
		local h = K.AltoTexto(c.Valor) + 2 + K.AltoTexto(c.Nombre)
		c:SetSize(col, h)
		alto = max(alto, h)
	end
	return alto
end

local function construir()
	t = CreateFrame("Frame", "AlfaMazmorrasResumen", K.Raiz())
	t:SetFrameStrata("HIGH")
	t:SetClampedToScreen(true)
	t:EnableMouse(true)
	t:SetSize(ANCHO, 200)
	t:SetPoint("TOP", UIParent, "TOP", 0, -170)
	t.caja = K.Caja(t, { fondo = "panel", borde = "lineaFuerte", corte = K.CORTE.panel })
	t.Marca = K.Marca and K.Marca(t, K.CORTE.panel, "acento", 44) or nil
	t.Lobo = t:CreateTexture(nil, "ARTWORK")
	t.Lobo:SetSize(52, 52)
	t.Lobo:SetPoint("TOPLEFT", t, "TOPLEFT", PAD, -PAD)
	t.Sobre = K.Texto(t, "mayus", "acento")
	t.Sobre:SetPoint("TOPLEFT", t, "TOPLEFT", PAD + 62, -PAD - 2)
	t.Titulo = K.Texto(t, "subtitulo", "texto")
	t.Record = K.Insignia(t, "", "exito")
	t.Cifras = { cifra(t), cifra(t), cifra(t) }
	t.Botin = CreateFrame("Frame", nil, t)
	t.Botin.iconos = {}
	t.BotinTexto = K.Texto(t, "nota", "textoSuave")
	-- 1.4.3 (41): caídas, intentos y quién hizo qué.
	t.Lineas = { K.Texto(t, "nota", "texto"), K.Texto(t, "nota", "textoSuave"), K.Texto(t, "nota", "textoSuave"),
		K.Texto(t, "nota", "textoSuave"), -- (1.5.7: lo que Alfa aprendió en una de Forever)
		K.Texto(t, "nota", "textoSuave"), K.Texto(t, "nota", "textoSuave"), K.Texto(t, "nota", "textoSuave") } -- (1.9.6: lo que rindió)
	t.Cerrar = K.BotonIcono(t, "ic-cerrar", function() Rs.Ocultar() end, { tam = 24, icono = 12, ayuda = L["Cerrar"] })
	t.Cerrar:SetPoint("TOPRIGHT", t, "TOPRIGHT", -6, -6)
	t.Accion = K.Boton(t, "", function() if t.alClic then t.alClic() end Rs.Ocultar() end, { tipo = "primario", tam = "chico" })
	-- 1.5.6 (N7): el podio de la manada va aquí (Podio.lua ya no saca su propio aviso).
	t.Podio = K.Boton(t, L["Ver el podio"], function()
		local r = t.podioR
		Rs.Ocultar()
		if r and M.Podio and M.Podio.Abrir then M.Podio.Abrir(r) end
	end, { tipo = "secundario", tam = "chico" })
	t.Podio:Hide()
	t:SetScript("OnEnter", function(self) self.sobre = true end)
	t:SetScript("OnLeave", function(self) self.sobre = false end)
	t:Hide()
	return t
end

local turno = 0
function Rs.Ocultar()
	turno = turno + 1
	if t then t:Hide() t.alfaPerdible = nil end
end
function Rs.Marco() return t end
function Rs.Visible() return t and t:IsShown() and true or false end

local function irseEn(seg)
	turno = turno + 1
	local mio = turno
	local function ver()
		if mio ~= turno or not (t and t:IsShown()) then return end
		if t.sobre then K.Despues(3, ver) return end
		Rs.Ocultar()
	end
	K.Despues(seg, ver)
end

-- crono = lo de Cr.Fin ({ seg, record, antes, primera, vuelta }); accion = { texto, alClic }.
local function pintar(key, crono, veces, accion)
	if not t then construir() end
	t.alfaArgs = { key, crono, veces, accion }
	local papel = M.EnVivo and M.EnVivo.Papel and M.EnVivo.Papel() or "dano"
	t.Lobo:SetTexture(K.Lobo("aullando"))
	t.Lobo:SetVertexColor(K.Color("acento"))
	K.Escribir(t.Sobre, (veces or 1) > 1 and format(L["Vuelta %d"], veces) or L["Primera vez"])
	K.Escribir(t.Titulo, format(L["¡Completaste %s!"], D.Nombre(key) or "?"))
	local tx = PAD + 62
	local tw = ANCHO - tx - PAD - 24
	t.Titulo:ClearAllPoints()
	t.Titulo:SetPoint("TOPLEFT", t.Sobre, "BOTTOMLEFT", 0, -3)
	local hTit = K.Parrafo(t.Titulo, tw, 2)
	local y = PAD + 2 + K.AltoTexto(t.Sobre) + 3 + hTit
	-- El récord.
	local esRecord = type(crono) == "table" and crono.record
	if esRecord then
		t.Record:Set(format(L["¡Récord! Antes: %s"], N.Duracion(crono.antes)), "exito", "ic-exito")
		t.Record:ClearAllPoints()
		t.Record:SetPoint("TOPLEFT", t, "TOPLEFT", tx, -(y + 6))
		y = y + 6 + K.num(t.Record:GetHeight(), 20)
	else
		t.Record:Hide()
	end
	y = max(y, PAD + 52) + 12
	-- Las cifras: tiempo, tu daño o tu curación, el botín.
	local v = type(crono) == "table" and crono.vuelta or nil
	local dano, cura = Rs.Dano()
	-- 1.5.7 (P6): lo de esta vuelta, o nada (sin lo de al empezar ya no sale todo lo de la sesión).
	dano = desdeInicio(dano, v, "dano")
	cura = desdeInicio(cura, v, "cura")
	local lista = {}
	if type(crono) == "table" and crono.seg then
		lista[#lista + 1] = { Rs.Tiempo(crono.seg), esRecord and L["Tu tiempo (récord)"] or (crono.antes and format(L["Tu tiempo (récord: %s)"], N.Duracion(crono.antes)) or L["Tu tiempo"]), esRecord and "exito" or "texto" }
	end
	local principal = papel == "cura" and cura and cura > 0 and "cura" or "dano"
	if principal == "cura" then
		lista[#lista + 1] = { numero(cura), L["Tu curación"], "texto" }
	elseif dano and dano > 0 then
		lista[#lista + 1] = { numero(dano), L["Tu daño"], "texto" }
	end
	local botin = v and type(v.botin) == "table" and v.botin or {}
	lista[#lista + 1] = { tostring(v and v.objetos or #botin), ((v and v.objetos or #botin) == 1 and L["objeto de botín"] or L["objetos de botín"]), "texto" }
	local vistas = {}
	for i, c in ipairs(t.Cifras) do
		local d = lista[i]
		if d then
			c:Set(d[1], d[2], d[3])
			c:Show()
			vistas[#vistas + 1] = c
		else
			c:Hide()
		end
	end
	local alto = Rs.Columnas(vistas, PAD, y, ANCHO - 2 * PAD)
	y = y + alto + 10
	-- 1.4.3 (41): caídas e intentos; quién hizo qué.
	local lineas = Rs.Lineas(v)
	for i, fs in ipairs(t.Lineas) do
		local tx = lineas[i]
		if tx then
			K.Escribir(fs, tx)
			fs:ClearAllPoints()
			fs:SetPoint("TOPLEFT", t, "TOPLEFT", PAD, -y)
			y = y + K.Parrafo(fs, ANCHO - 2 * PAD, 2) + 4
			fs:Show()
		else
			fs:Hide()
		end
	end
	y = y + 6
	-- Los íconos del botín (poco común o mejor).
	local ic = t.Botin.iconos
	for i = 1, BOTIN_MAX do
		local e = botin[i]
		local b = ic[i]
		if e and not b then
			b = CreateFrame("Button", nil, t.Botin)
			b:SetSize(26, 26)
			b.Icono = b:CreateTexture(nil, "ARTWORK")
			b.Icono:SetAllPoints(b)
			b.Icono:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			b:SetScript("OnEnter", function(self)
				if self.link and GameTooltip then
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					pcall(GameTooltip.SetHyperlink, GameTooltip, self.link)
					GameTooltip:Show()
				end
				t.sobre = true
			end)
			b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end t.sobre = false end)
			ic[i] = b
		end
		if b then
			if e then
				b.link = e.link
				b.Icono:SetTexture(icono(e.id))
				b:ClearAllPoints()
				b:SetPoint("LEFT", t.Botin, "LEFT", (i - 1) * 30, 0)
				b:Show()
			else
				b:Hide()
			end
		end
	end
	t.Botin:ClearAllPoints()
	t.Botin:SetPoint("TOPLEFT", t, "TOPLEFT", PAD, -y)
	t.Botin:SetSize(ANCHO - 2 * PAD, 26)
	if #botin > 0 then
		t.Botin:Show()
		t.BotinTexto:Hide()
		y = y + 26 + 10
	else
		t.Botin:Hide()
		K.Escribir(t.BotinTexto, L["Esta vez no te tocó nada poco común. ¡La próxima!"])
		t.BotinTexto:ClearAllPoints()
		t.BotinTexto:SetPoint("TOPLEFT", t, "TOPLEFT", PAD, -y)
		y = y + K.Parrafo(t.BotinTexto, ANCHO - 2 * PAD, 2) + 10
	end
	-- El botón.
	t.alClic = accion and accion.alClic or nil
	-- 1.4.3 (UX-B25): lo que dice, por si una pelea o un cambio de zona la quita
	-- antes de que la cierres tú (va a «Lo que me perdí», con «Ver la mazmorra»).
	t.alfaPerdible = { key = key, titulo = format(L["¡Completaste %s!"], D.Nombre(key) or "?"),
		texto = (t.Lineas[1] and t.Lineas[1]:GetText()) or "" }
	-- 1.5.6 (N7): el podio de esta vuelta (si ya está), junto al botón.
	local r = podioDe(key)
	t.podioR = r
	if accion and accion.texto then
		t.Accion:SetTexto(accion.texto)
		t.Accion:ClearAllPoints()
		t.Accion:SetPoint("TOPRIGHT", t, "TOPRIGHT", -PAD, -y)
		t.Accion:Show()
		if r then
			t.Podio:ClearAllPoints()
			t.Podio:SetPoint("RIGHT", t.Accion, "LEFT", -8, 0)
			t.Podio:Show()
		else
			t.Podio:Hide()
		end
		y = y + K.num(t.Accion:GetHeight(), 26) + PAD
	elseif r then
		t.Accion:Hide()
		t.Podio:ClearAllPoints()
		t.Podio:SetPoint("TOPRIGHT", t, "TOPRIGHT", -PAD, -y)
		t.Podio:Show()
		y = y + K.num(t.Podio:GetHeight(), 26) + PAD
	else
		t.Accion:Hide()
		t.Podio:Hide()
		y = y + PAD - 10
	end
	t:SetHeight(y)
	t:Show()
	if K.Animar then pcall(K.Animar, t, "alpha", 0, 1, K.RAPIDO, "out") end
	irseEn(SEGUNDOS)
	return true
end
Rs.Pintar = pintar

function Rs.Mostrar(key, crono, veces, accion)
	if not activo() or type(key) ~= "string" then return false end
	local libre = N.AlLibre or function(_, f) f() end
	esperando = key
	podios[key] = nil -- (el de la vuelta de antes no sirve)
	fin = { key = key, t = (GetTime and GetTime()) or 0 }
	libre("mazmorras.resumen", function()
		if esperando == key then esperando = nil end
		if enCombate() then return end
		pcall(pintar, key, crono, veces, accion)
	end, 2)
	return true
end

-- 1.5.6 (N7): el final se cuenta una vez. El podio de la manada (Podio.lua) entra en
-- esta tarjeta como «Ver el podio» si la tarjeta de esa vuelta está a la vista o por
-- salir. -> true si la tarjeta lo lleva (entonces el podio no saca su aviso)
function Rs.ConPodio(r, key)
	if type(r) ~= "table" then return false end
	key = key or (fin and fin.key)
	if type(key) ~= "string" then return false end
	podios[key] = r
	if esperando == key then return true end
	if t and t:IsShown() and t.alfaArgs and t.alfaArgs[1] == key then
		local a = t.alfaArgs
		pcall(pintar, a[1], a[2], a[3], a[4])
		return true
	end
	return false
end

-- 1.8.8 (3, mazmorras): cuánto TARDAS tú en esta mazmorra, para ofrecerla con su tiempo («Para ti», Mazmorras).
-- Es la mediana de tus vueltas completas de verdad (5 min o más); sin ninguna, tu mejor tiempo («mejor»); sin nada,
-- nil: Alfa no inventa un tiempo. -> segundos, "tuyas" | "mejor" | nil
Rs.MIN_VUELTA = 300
function Rs.Duracion(key)
	if type(key) ~= "string" then return nil end
	local h = Rs.Historial(key)
	if not h then return nil end
	local lista = {}
	for _, u in ipairs(h.ultimas or {}) do
		local seg = type(u) == "table" and tonumber(u.seg)
		if seg and seg >= Rs.MIN_VUELTA and (u.motivo or "completa") == "completa" then lista[#lista + 1] = seg end
	end
	if #lista > 0 then
		table.sort(lista)
		local n = #lista
		return n % 2 == 1 and lista[(n + 1) / 2] or floor((lista[n / 2] + lista[n / 2 + 1]) / 2), "tuyas"
	end
	local mejor = tonumber(h.mejor)
	if mejor and mejor >= Rs.MIN_VUELTA then return mejor, "mejor" end
	return nil
end

-- 1.5.6 (N7): el último final que se contó (Lya lo usa para no contarlo otra vez al salir):
-- -> { key, t (GetTime) } | nil
function Rs.UltimoFin() return fin end

-- Para Lya (su resumen al salir, Lya/FinMazmorra.lua): ¿la tarjeta de la vuelta ya contó el
-- final? -> { key, nombre, hace = segundos } | nil
AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.Duracion = function(key) return Rs.Duracion(key) end
AlfaMazmorras.UltimoFin = function()
	if type(fin) ~= "table" then return nil end
	return { key = fin.key, nombre = D.Nombre(fin.key), hace = ((GetTime and GetTime()) or 0) - (fin.t or 0) }
end

-- 1.4.3 (UX-B25): se fue sin que la cerraras: queda en «Lo que me perdí».
function Rs.Perder()
	local x = t and t:IsShown() and t.alfaPerdible
	if t then t.alfaPerdible = nil end
	Rs.Ocultar()
	if type(x) ~= "table" or type(N.Perdido) ~= "function" then return false end
	N.Perdido({ titulo = x.titulo, texto = x.texto, icono = "ic-mazmorra", origen = "mazmorras", sirve = 86400,
		accion = { texto = L["Ver la mazmorra"], alClic = function() if M.V and M.V.AbrirMazmorra then M.V.AbrirMazmorra(x.key) end end } })
	return true
end

-- Una pelea nueva: la tarjeta se va (nada que atrape clics en combate).
N.Evento("PLAYER_REGEN_DISABLED", function() if t and t:IsShown() then Rs.Perder() end end)
N.Evento("PLAYER_ENTERING_WORLD", function() if t and t:IsShown() then Rs.Perder() end end)
