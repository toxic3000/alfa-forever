-- Alfa - Mazmorras: lo que suelta cada jefe y el jefe en 3D, desde su pin del mapa (1.4.6). toxic3000 / La Jauría. GPL-3.0.
--
-- Pedido de Toxic: en el mapa de la mazmorra, un clic en la calavera de un
-- jefe enseña lo que suelta (ícono, nombre y su probabilidad) y al jefe en 3D,
-- para girarlo arrastrando. Idea vista en otro addon de mapas; aquí es propia
-- de Alfa: nada de su código, arte ni textos.
--
-- De dónde sale cada cosa:
--   * El botín: los datos propios de Alfa (AlfaDatos.Botin, Alfa_Datos/Botin.lua,
--     armado por tools/datos.py desde VMaNGOS y CMaNGOS): solo números. Los
--     nombres y los íconos los da el juego (C_Item), y si aún no los tiene se
--     piden y la lista se rehace al llegar (ITEM_DATA_LOAD_RESULT /
--     GET_ITEM_INFO_RECEIVED).
--   * Qué PNJ es cada jefe, de lo más seguro a lo menos (1.4.7, C40: los datos primero):
--       1. los datos de Alfa (AlfaDatos.JefeDeEncuentro: el encuentro -> su PNJ);
--       2. lo que Alfa aprendió al pelear (ENCOUNTER_START / ENCOUNTER_END: el
--          número del encuentro y el PNJ de "boss1".."boss5", sin leer nada
--          secreto) -> AlfaNucleoDB (mazmorras.jefesNpc, para la cuenta);
--       3. el PNJ de la lista de jefes de Alfa (D.Jefes, j.npc);
--       4. el nombre, solo al final: el de un jefe que tuviste en el blanco
--          dentro de la mazmorra (1.4.9, C46: mazmorras.jefesNombres[idioma],
--          porque el mismo jefe se llama distinto en cada idioma del juego).
--     Sin nada de eso, la ventanita lo dice: «Lo aprendo cuando lo enfrentes».
--   * El modelo: PlayerModel con el modelo del diario del juego
--     (EJ_GetCreatureInfo(1, diario): su 4.º valor) o SetCreature(PNJ); si
--     nada sirve, su retrato o la calavera.
-- Nunca en combate: no abre, y si empieza una pelea se cierra (los datos no se
-- cargan en combate). Una sola ventanita, dentro del plano que la pidió.
--
-- 1.7.0 (M3, C8): la ficha completa. Todo el botín (Alfa_Datos_Botin: AlfaDatos.SueltaConLoVisto,
-- con lo que viste tú) en una lista que se desplaza (antes 8 filas y «y N más»), con cuántos deja,
-- lo que vale en tu reino (AlfaComercio.Valor), «ya lo tienes», «te sirve» (N.Equipo, D.Mejora) y
-- el oro por muerte; filtros Todo / Para mí / De misión. 1.7.0 (M4): también un grupo de enemigos
-- del plano (pin = { enemigos = { { id, n } }, total }): lo que sueltan todos juntos.
--   Pj.Alternar(plano, pin) ; Pj.Abrir(plano, pin) ; Pj.Cerrar() ; Pj.Visible()
--   Pj.Npc(pin) -> npcID, fuente | nil ; Pj.Botin(pin) -> lista | nil, por qué
--   Pj.Aprender(encuentro, nombre) -> npcID | nil

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D = M.D

local type, ipairs, pairs, pcall, tonumber, tostring, format = type, ipairs, pairs, pcall, tonumber, tostring, string.format
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local ESP = K.ESP

local Pj = {}
M.PinJefe = Pj

local ANCHO, MODELO_ALTO, ICONO = 290, 120, 22
local W_PCT = 52         -- la columna del %
local TOPE_APRENDIDOS = 400

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function secreto(v) return v ~= nil and N.Secreto and N.Secreto(v) or false end
local function bajo(s) return type(s) == "string" and s:lower() or nil end

---------------------------------------------------------------------------
-- Qué PNJ es cada jefe
---------------------------------------------------------------------------
local function guardado(campo)
	local d = N.Datos(D.ID or "mazmorras")
	if type(d[campo]) ~= "table" then d[campo] = {} end
	return d[campo]
end

local function cuantos(t)
	local n = 0
	for _ in pairs(t) do n = n + 1 end
	return n
end

-- 1.4.9 (C46): los nombres aprendidos, por idioma del juego: un nombre en
-- inglés no sirve en un cliente en español (y la cuenta puede usar los dos).
-- Lo de antes (mazmorras.jefesNombre, sin idioma) pasa una vez al idioma de
-- ahora: es el que se usaba al aprenderlo casi siempre.
local function idioma()
	local ok, l = pcall(GetLocale)
	return ok and type(l) == "string" and l ~= "" and l or "enUS"
end
local function nombres()
	local d = N.Datos(D.ID or "mazmorras")
	if type(d.jefesNombres) ~= "table" then d.jefesNombres = {} end
	local loc = idioma()
	local t = d.jefesNombres[loc]
	if type(t) ~= "table" then t = {} d.jefesNombres[loc] = t end
	local viejo = d.jefesNombre
	if type(viejo) == "table" then
		for k, v in pairs(viejo) do
			if type(k) == "string" and tonumber(v) and t[k] == nil then t[k] = tonumber(v) end
		end
		d.jefesNombre = nil
	end
	return t
end
Pj.Nombres = nombres

-- El PNJ de un GUID de criatura ("Creature-0-...-npcID-...") | nil. Nada secreto.
local function npcDeGuid(g)
	if type(g) ~= "string" or secreto(g) then return nil end
	local tipo, _, _, _, _, id = strsplit("-", g)
	if tipo ~= "Creature" and tipo ~= "Vehicle" then return nil end
	return N.LeerNumero(id)
end
Pj.NpcDeGuid = npcDeGuid

local function nombreDe(u)
	if not UnitName then return nil end
	local ok, n = pcall(UnitName, u)
	if not ok or type(n) ~= "string" or secreto(n) or n == "" then return nil end
	return n
end

local function guidDe(u)
	if not UnitGUID then return nil end
	local ok, g = pcall(UnitGUID, u)
	if not ok then return nil end
	return g
end

local datos -- (más abajo)

-- 1.4.7 (C40): si los datos de Alfa conocen el PNJ del encuentro, solo se
-- aprende cuando ese PNJ está de veras en boss1..5 (y se elige a él, no al
-- primero: en varias peleas boss1 es un ayudante). Si no está, no se aprende
-- nada: un ayudante nunca queda como el jefe. Los datos no se leen en una
-- pelea: lo visto se apunta y se decide al terminar el combate.
local function decidir(encuentro, npcs, elegido, nombre)
	local AD = datos()
	local deDatos = AD and AD.JefeDeEncuentro and tonumber(AD.JefeDeEncuentro(encuentro)) or nil
	if deDatos then
		local esta = false
		for _, npc in ipairs(npcs) do if npc == deDatos then esta = true break end end
		if not esta then return nil end
		elegido = deDatos
	end
	local npc = elegido or npcs[1]
	if not npc then return nil end
	local t = guardado("jefesNpc")
	if t[encuentro] == nil and cuantos(t) >= TOPE_APRENDIDOS then return nil end
	t[encuentro] = npc
	if nombre then
		local n = nombres()
		if n[bajo(nombre)] ~= nil or cuantos(n) < TOPE_APRENDIDOS then n[bajo(nombre)] = npc end
	end
	return npc
end

local pendientes = {} -- encuentro -> { npcs, elegido, nombre, alTerminar } (lo visto en una pelea)
local function decidirPendientes()
	local lista = {}
	for enc in pairs(pendientes) do lista[#lista + 1] = enc end
	for _, enc in ipairs(lista) do
		local p = pendientes[enc]
		pendientes[enc] = nil
		local ok, npc = pcall(decidir, enc, p.npcs, p.elegido, p.nombre)
		if ok and npc and type(p.alTerminar) == "function" then pcall(p.alTerminar, npc) end
	end
end
function Pj.Pendientes() return pendientes end -- (pruebas)

-- Al empezar o terminar un encuentro: el PNJ de "boss1".."boss5" (el que se
-- llama como el encuentro, si se puede leer; si no, el primero).
-- -> npcID | nil (nil también si se decide al terminar la pelea: entonces
-- alTerminar(npcID) si se aprendió).
function Pj.Aprender(encuentro, nombre, alTerminar)
	encuentro = N.LeerNumero(encuentro)
	if not encuentro then return nil end
	if secreto(nombre) or type(nombre) ~= "string" then nombre = nil end
	local npcs, elegido = {}, nil
	for i = 1, 5 do
		local u = "boss" .. i
		local npc = npcDeGuid(guidDe(u))
		if npc then
			npcs[#npcs + 1] = npc
			if not elegido and nombre and nombreDe(u) == nombre then elegido = npc end
		end
	end
	if #npcs == 0 then return nil end
	if enCombate() then
		local p = pendientes[encuentro]
		-- ENCOUNTER_START y ENCOUNTER_END: se juntan los PNJ vistos en los dos.
		if p then
			for _, npc in ipairs(npcs) do
				local ya = false
				for _, v in ipairs(p.npcs) do if v == npc then ya = true break end end
				if not ya then p.npcs[#p.npcs + 1] = npc end
			end
			p.elegido, p.nombre, p.alTerminar = p.elegido or elegido, p.nombre or nombre, alTerminar or p.alTerminar
		else
			pendientes[encuentro] = { npcs = npcs, elegido = elegido, nombre = nombre, alTerminar = alTerminar }
		end
		N.FueraDeCombate("mazmorras.jefeAprender", decidirPendientes)
		return nil
	end
	return decidir(encuentro, npcs, elegido, nombre)
end

-- El último recurso: un jefe de esta mazmorra en tu blanco (fuera de combate).
-- 1.4.9 (C47): quién es sale de su GUID (el número de su PNJ), nunca de su
-- nombre: dentro de las mazmorras el nombre puede llegar secreto. Si el PNJ es
-- el de un jefe de la lista, su encuentro queda aprendido (cuando los datos no
-- lo tienen); el nombre solo se compara y se anota si el juego lo deja leer.
function Pj.AprenderBlanco()
	if enCombate() then return nil end
	if not IsInInstance then return nil end
	local ok, dentro = pcall(IsInInstance)
	if not ok or not N.Si(dentro) then return nil end
	local npc = npcDeGuid(guidDe("target"))
	if not npc then return nil end
	local key = D.MazmorraActual and D.MazmorraActual()
	local jefes = key and D.Jefes(key) or {}
	local nombre = nombreDe("target") -- nil si es secreto
	local jefe
	for _, j in ipairs(jefes) do
		if tonumber(j.npc) == npc then jefe = j break end
	end
	if not jefe and nombre then
		for _, j in ipairs(jefes) do
			if bajo(j.nombre) == bajo(nombre) then jefe = j break end
		end
	end
	if not jefe then return nil end
	local enc = N.LeerNumero(jefe.encuentro)
	if enc then
		local AD = datos()
		local deDatos = AD and AD.JefeDeEncuentro and tonumber(AD.JefeDeEncuentro(enc)) or nil
		local t = guardado("jefesNpc")
		if not deDatos and t[enc] == nil and cuantos(t) < TOPE_APRENDIDOS then t[enc] = npc end
	end
	if nombre then
		local n = nombres()
		if n[bajo(nombre)] ~= nil or cuantos(n) < TOPE_APRENDIDOS then n[bajo(nombre)] = npc end
	end
	return npc
end

local function encuentroDe(pin)
	if type(pin) ~= "table" then return nil end
	return N.LeerNumero(pin.dungeon) or (type(pin.jefe) == "table" and N.LeerNumero(pin.jefe.encuentro)) or nil
end

datos = function()
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) ~= "table" or type(AD.Cargar) ~= "function" then return nil end
	if not AD.Cargar() then return nil end
	return AD
end

-- -> npcID, fuente ("datos" | "aprendido" | "lista" | "nombre") | nil
-- 1.4.7 (C40): los datos de Alfa primero; lo aprendido solo cubre lo que los
-- datos no tienen (antes un ayudante aprendido de boss1 tapaba al jefe).
function Pj.Npc(pin)
	if type(pin) ~= "table" then return nil end
	local enc = encuentroDe(pin)
	if enc then
		local AD = datos()
		local npc = AD and AD.JefeDeEncuentro and AD.JefeDeEncuentro(enc)
		local t = guardado("jefesNpc")
		if npc then
			-- 1.4.8 (R38): lo aprendido que no coincide con los datos se olvida.
			if t[enc] ~= nil and tonumber(t[enc]) ~= tonumber(npc) then t[enc] = nil end
			return npc, "datos"
		end
		local v = tonumber(t[enc])
		if v and v > 0 then return v, "aprendido" end
		if t[enc] ~= nil then t[enc] = nil end
	end
	local j = pin.jefe
	if type(j) == "table" and tonumber(j.npc) then return tonumber(j.npc), "lista" end
	local n = nombres()
	for _, nombre in ipairs({ type(j) == "table" and j.nombre or nil, not pin.oculto and pin.nombre or nil }) do
		local npc = tonumber(n[bajo(nombre) or ""])
		if npc then return npc, "nombre" end
	end
	return nil
end

-- 1.4.8 (R38): repasa lo aprendido contra los datos de Alfa (los datos mandan).
-- Se olvida: lo que no es un número de PNJ, un encuentro cuyo PNJ dicen los
-- datos y no es el aprendido, y los nombres que apuntaban a ese PNJ equivocado.
-- Nunca en combate (los datos no se cargan en una pelea). -> olvidados | nil
function Pj.Validar()
	if enCombate() then return nil end
	local t = guardado("jefesNpc")
	local AD = datos()
	local malos, n = {}, 0
	local claves = {}
	for enc in pairs(t) do claves[#claves + 1] = enc end
	for _, enc in ipairs(claves) do
		local v = tonumber(t[enc])
		local bueno = AD and AD.JefeDeEncuentro and tonumber(AD.JefeDeEncuentro(tonumber(enc) or enc))
		if not tonumber(enc) or not v or v <= 0 or v ~= floor(v) or (bueno and bueno ~= v) then
			if v then malos[v] = true end
			t[enc] = nil
			n = n + 1
		end
	end
	-- (los de cada idioma: 1.4.9, C46)
	nombres()
	for _, lista in pairs(N.Datos(D.ID or "mazmorras").jefesNombres or {}) do
		if type(lista) == "table" then
			local cn = {}
			for k in pairs(lista) do cn[#cn + 1] = k end
			for _, k in ipairs(cn) do
				local v = tonumber(lista[k])
				if type(k) ~= "string" or not v or v <= 0 or malos[v] then
					lista[k] = nil
					n = n + 1
				end
			end
		end
	end
	return n
end

-- -> lista { { id, pct, mision } } | nil, por qué ("noSe" | "sinBotin" | "sinDatos"), npc, de dónde ("visto" | nil)
-- 1.5.6 (F4): un jefe sin botín en los datos (las mazmorras de Forever): lo que le viste
-- soltar tú en tus vueltas (con su %) y lo que vio tu manada (D.BotinVisto).
-- 1.7.0 (M3): 5.º valor, el registro completo (AlfaDatos.SueltaConLoVisto: oro, vistos) | nil.
local function completo(AD, npc)
	if not (AD and AD.SueltaConLoVisto and AD.BotinListo and AD.BotinListo()) then return nil end
	local ok, r = pcall(AD.SueltaConLoVisto, npc)
	return ok and type(r) == "table" and r or nil
end
function Pj.Botin(pin)
	if type(pin) == "table" and type(pin.enemigos) == "table" then return Pj.BotinGrupo(pin) end
	local npc = Pj.Npc(pin)
	if not npc then return nil, "noSe" end
	local AD = datos()
	local r = completo(AD, npc)
	if r and #r.objetos > 0 then return r.objetos, nil, npc, r.fuente == "aprendido" and "visto" or nil, r end
	local b = AD and AD.Botin and AD.Botin(npc)
	if (not b or #b == 0) and D.BotinVisto then
		local v = D.BotinVisto(npc)
		if v then return v, nil, npc, "visto", r end
	end
	if not AD then return nil, "sinDatos", npc end
	if not b or #b == 0 then return nil, "sinBotin", npc, nil, r end
	return b, nil, npc, nil, r
end

-- 1.7.0 (M4): lo que suelta un grupo de enemigos: cada objeto con el % del que más lo suelta
-- (y quién es), el oro de todos. -> lista | nil, por qué, npc (el primero), nil, { oro }
function Pj.BotinGrupo(g)
	local AD = datos()
	if not AD then return nil, "sinDatos" end
	if not (AD.BotinListo and AD.BotinListo()) then return nil, "sinDatos" end
	local por, lista, oro, primero = {}, {}, nil, nil
	for _, e in ipairs(g.enemigos or {}) do
		local id = tonumber(e.id)
		primero = primero or id
		local r = id and completo(AD, id)
		for _, o in ipairs(r and r.objetos or {}) do
			local x = por[o.id]
			local pct = AD.PctBotin and AD.PctBotin(o) or o.pct or 0
			if not x then
				x = { id = o.id, pct = pct, mision = o.mision, min = o.min, max = o.max, visto = o.visto, de = id }
				por[o.id] = x
				lista[#lista + 1] = x
			elseif pct > (x.pct or 0) then
				x.pct, x.min, x.max, x.de, x.visto = pct, o.min, o.max, id, o.visto
			end
		end
		if r and r.oro then
			oro = oro or { min = r.oro.min, max = r.oro.max }
			oro.min, oro.max = min(oro.min, r.oro.min), max(oro.max, r.oro.max)
		end
	end
	table.sort(lista, function(a, b) if a.pct ~= b.pct then return a.pct > b.pct end return a.id < b.id end)
	if #lista == 0 then return nil, "sinBotin", primero, nil, { oro = oro } end
	return lista, nil, primero, nil, { oro = oro }
end

---------------------------------------------------------------------------
-- Lo que da el juego de cada objeto (los nombres nunca vienen de los datos)
---------------------------------------------------------------------------
local esperando = {} -- itemID -> true mientras el juego lo trae
local fallidos = {}  -- itemID -> true si el juego dijo que no lo tiene

local function infoObjeto(id)
	local C = rawget(_G, "C_Item")
	local nombre, calidad
	if C and C.GetItemNameByID then
		local ok, v = pcall(C.GetItemNameByID, id)
		if ok and type(v) == "string" and v ~= "" then nombre = v end
	end
	if not nombre and GetItemInfo then
		local ok, v, _, q = pcall(GetItemInfo, id)
		if ok and type(v) == "string" and v ~= "" then nombre, calidad = v, q end
	end
	if C and C.GetItemQualityByID then
		local ok, v = pcall(C.GetItemQualityByID, id)
		if ok and type(v) == "number" then calidad = v end
	end
	if not nombre and not fallidos[id] and not esperando[id] then
		esperando[id] = { t = GetTime and GetTime() or 0, veces = 1 }
		if C and C.RequestLoadItemDataByID then pcall(C.RequestLoadItemDataByID, id) end
	end
	return nombre, calidad
end

-- 1.4.8 (C42): «Cargando…» no se queda para siempre. Lo que el juego no trae
-- en ESPERA segundos se pide otra vez (una sola); si tampoco llega, la fila
-- dice que el juego no lo conoce.
Pj.ESPERA = 5
local function revisarEspera()
	local t = GetTime and GetTime() or 0
	local C = rawget(_G, "C_Item")
	local quedan, cambio = false, false
	local ids = {}
	for id in pairs(esperando) do ids[#ids + 1] = id end
	for _, id in ipairs(ids) do
		local e = esperando[id]
		if type(e) == "table" and t - (e.t or 0) >= Pj.ESPERA then
			if (e.veces or 1) < 2 then
				e.veces, e.t = 2, t
				if C and C.RequestLoadItemDataByID then pcall(C.RequestLoadItemDataByID, id) end
				quedan = true
			else
				esperando[id] = nil
				fallidos[id] = true
				cambio = true
			end
		elseif e then
			quedan = true
		end
	end
	return quedan, cambio
end
Pj.RevisarEspera = revisarEspera
function Pj.Esperando() return esperando, fallidos end -- (pruebas)

local function porcentaje(o)
	if o.mision then return L["de misión"] end
	if o.manada and not o.pct then return L["la manada"] end -- 1.5.6 (F4): lo vio tu manada (sin %)
	local AD = rawget(_G, "AlfaDatos")
	local p = tonumber(AD and AD.PctBotin and AD.PctBotin(o) or o.pct) or 0
	if p >= 10 or p == floor(p) then return format("%d %%", floor(p + 0.5)) end
	return format("%.1f %%", p)
end

---------------------------------------------------------------------------
-- La ventanita
---------------------------------------------------------------------------
local panel

local function girar(m, cuanto)
	m.alfaGiro = (m.alfaGiro or 0) + cuanto
	if m.SetFacing then pcall(m.SetFacing, m, m.alfaGiro) end
end

local function nuevaFila(p)
	local f = CreateFrame("Frame", nil, p)
	f.Icono = K.IconoObjeto(f, ICONO)
	f.Icono:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
	f.Nombre = K.Texto(f, "pequeno", "texto")
	f.Nombre:SetJustifyH("LEFT")
	f.Pct = K.Texto(f, "pequeno", "textoSuave")
	f.Pct:SetJustifyH("RIGHT")
	f.Pct:SetWordWrap(false)
	-- 1.7.0 (M3): cuántos deja, lo que vale, si ya lo tienes o te sirve y lo que viste tú.
	f.Sub = K.Texto(f, "pequeno", "textoTenue")
	f.Sub:SetJustifyH("LEFT")
	return f
end

local function armar()
	panel = CreateFrame("Frame", "AlfaMazmorraJefe", UIParent)
	panel:SetSize(ANCHO, 200)
	panel.caja = K.Caja(panel, { fondo = "fondo", borde = "linea", corte = K.CORTE.panel })
	-- La escena: la noche de Alfa y el jefe en 3D (arrastra para girarlo).
	panel.Escena = CreateFrame("Frame", nil, panel)
	panel.Escena:SetPoint("TOPLEFT", panel, "TOPLEFT", ESP.s, -ESP.s)
	panel.Escena:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -ESP.s, -ESP.s)
	panel.Escena:SetHeight(MODELO_ALTO)
	panel.Escena.caja = K.Caja(panel.Escena, { fondo = "hundido", borde = "linea", corte = K.CORTE.panel })
	if panel.Escena.SetClipsChildren then panel.Escena:SetClipsChildren(true) end
	local Es = rawget(_G, "AlfaEscritorio")
	if type(Es) == "table" and type(Es.Cielo) == "function" then
		panel.Cielo = CreateFrame("Frame", nil, panel.Escena)
		panel.Cielo:SetPoint("TOPLEFT", panel.Escena, "TOPLEFT", 1, -1)
		panel.Cielo:SetPoint("BOTTOMRIGHT", panel.Escena, "BOTTOMRIGHT", -1, 1)
		pcall(Es.Cielo, panel.Cielo)
	end
	local okM, modelo = pcall(CreateFrame, "PlayerModel", nil, panel.Escena)
	if okM and modelo then
		panel.Modelo = modelo
		modelo:SetPoint("TOPLEFT", panel.Escena, "TOPLEFT", 2, -2)
		modelo:SetPoint("BOTTOMRIGHT", panel.Escena, "BOTTOMRIGHT", -2, 2)
		-- Como la ficha: arrastrar lo gira; el cuadro a cuadro solo mientras arrastras.
		modelo:SetScript("OnMouseDown", function(self, boton)
			if boton ~= "LeftButton" or enCombate() then return end
			self.alfaX = GetCursorPosition and GetCursorPosition() or 0
			self:SetScript("OnUpdate", function(me)
				if not me.alfaX then me:SetScript("OnUpdate", nil) return end
				local x = GetCursorPosition and GetCursorPosition() or me.alfaX
				girar(me, (x - me.alfaX) / 90)
				me.alfaX = x
			end)
		end)
		modelo:SetScript("OnMouseUp", function(self) self.alfaX = nil self:SetScript("OnUpdate", nil) end)
		modelo:SetScript("OnHide", function(self) self.alfaX = nil self:SetScript("OnUpdate", nil) end)
		modelo:EnableMouse(true)
	end
	panel.Retrato = panel.Escena:CreateTexture(nil, "ARTWORK")
	panel.Retrato:SetSize(72, 72)
	panel.Retrato:SetPoint("CENTER", panel.Escena, "CENTER", 0, 4)
	panel.IconoJefe = K.Icono(panel.Escena, "ic-raros", 48, "peligro", "OVERLAY")
	panel.IconoJefe:SetPoint("CENTER", panel.Escena, "CENTER", 0, 4)
	panel.Girar = K.Texto(panel.Escena, "pequeno", "textoTenue", "OVERLAY")
	panel.Girar:SetPoint("BOTTOM", panel.Escena, "BOTTOM", 0, 4)
	panel.Girar:SetWordWrap(false)
	K.Escribir(panel.Girar, L["Arrastra para girar"])
	panel.X = K.BotonIcono(panel, "ic-cerrar", function() Pj.Cerrar() end, { tam = 18, icono = 9, ayuda = L["Cerrar"] })
	panel.X:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -ESP.s - 2, -ESP.s - 2)
	panel.X:SetFrameLevel(panel.Escena:GetFrameLevel() + 10)
	-- El nombre, lo que suelta y de dónde lo sabe Alfa.
	panel.Nombre = K.Texto(panel, "subtitulo", "texto")
	panel.Nombre:SetJustifyH("LEFT")
	-- 1.7.0 (M3): el oro por muerte (o quiénes van en el grupo) bajo el nombre.
	panel.Sub = K.Texto(panel, "pequeno", "textoSuave")
	panel.Sub:SetJustifyH("LEFT")
	panel.Seccion = K.Texto(panel, "mayus", "textoTenue")
	panel.Seccion:SetWordWrap(false)
	K.Escribir(panel.Seccion, L["LO QUE SUELTA"])
	-- 1.7.0 (M3): los filtros y la lista entera, que se desplaza con la rueda.
	panel.filtro = "todo"
	panel.Filtro = K.Segmentos(panel, { estilo = "pildoras", opciones = {
		{ valor = "todo", texto = L["Todo [botín]"] }, { valor = "mi", texto = L["Para mí"] }, { valor = "mision", texto = L["De misión"] } },
		alCambiar = function(v) panel.filtro = v if panel.Lista then panel.Lista:IrArriba() end Pj.Pintar() end })
	panel.Filtro:SetValor("todo")
	panel.Lista = K.Desplazable(panel)
	panel.Nota = K.Texto(panel, "pequeno", "textoTenue")
	panel.Nota:SetJustifyH("LEFT")
	panel.filas = {}
	-- 1.4.9 (U56): sin botín conocido, buscarlo en la Enciclopedia.
	panel.Buscar = K.Boton(panel, L["Buscar en la Enciclopedia"], function() Pj.BuscarEnEnciclopedia() end,
		{ tipo = "fantasma", tam = "chico", icono = "ic-enciclopedia" })
	panel.Buscar:Hide()
	-- Que el clic en la ventanita no arrastre el plano de abajo.
	panel:EnableMouse(true)
	panel:Hide()
end

local function pintarModelo(npc, display, oculto, sinModelo)
	local m = panel.Modelo
	local vista
	if m and not oculto and not sinModelo then
		if m.ClearModel then pcall(m.ClearModel, m) end
		if display and m.SetDisplayInfo and pcall(m.SetDisplayInfo, m, display) then vista = "modelo"
		elseif npc and m.SetCreature and pcall(m.SetCreature, m, npc) then vista = "modelo" end
	end
	if m then m:SetShown(vista == "modelo") end
	if vista == "modelo" then
		m.alfaGiro = 0
		girar(m, 0)
	end
	panel.Girar:SetShown(vista == "modelo")
	if not vista and display and not oculto and SetPortraitTextureFromCreatureDisplayID and pcall(SetPortraitTextureFromCreatureDisplayID, panel.Retrato, display) then vista = "retrato" end
	panel.Retrato:SetShown(vista == "retrato")
	panel.IconoJefe:SetShown(vista == nil)
	panel.vista = vista or "icono"
	-- Si el juego no armó el modelo (sin archivo), el retrato o la calavera.
	if vista == "modelo" and m.GetModelFileID then
		N.Una("mazmorras.jefeModelo", 0.6, function()
			if not (panel and panel:IsShown() and m:IsShown()) then return end
			local ok, f = pcall(m.GetModelFileID, m)
			if ok and (not N.LeerNumero(f) or N.LeerNumero(f) == 0) then pintarModelo(npc, display, false, true) end
		end)
	end
end

local function displayDe(pin)
	local f = rawget(_G, "EJ_GetCreatureInfo")
	local diario = N.LeerNumero(pin.diario)
	if type(f) ~= "function" or not diario then return nil end
	local ok, _, _, _, display = pcall(f, 1, diario)
	if not ok then return nil end
	return N.LeerNumero(display)
end

local POR_QUE = {
	noSe = L["Lo aprendo cuando lo enfrentes: al pelear con él, Alfa sabe quién es y te enseña lo que suelta."],
	sinBotin = L["Alfa no tiene el botín de este jefe todavía: búscalo en la Enciclopedia."],
	sinDatos = L["Lo que suelta se carga al salir de combate."],
}

-- 1.7.0 (M3): lo que se sabe de cada objeto para ti (una vez por ventanita abierta).
local function paraTi(id)
	panel.info = panel.info or {}
	local x = panel.info[id]
	if x then return x end
	x = {}
	local ok, si, pct, nivel = pcall(D.Mejora, id)
	if ok then x.mejora, x.pctMejora, x.nivel = si and true or nil, tonumber(pct), tonumber(nivel) end
	local ok2, tengo = pcall(D.Tengo, id)
	x.tengo = ok2 and tengo and true or nil
	local C = rawget(_G, "AlfaComercio")
	if type(C) == "table" and type(C.Valor) == "function" then
		local ok3, v = pcall(C.Valor, id)
		if ok3 and type(v) == "table" and tonumber(v.neto) and v.neto > 0 then x.valor = v.neto end
	end
	panel.info[id] = x
	return x
end
Pj.ParaTi = function(id) if not panel then return nil end return paraTi(id) end

local function pasa(o, filtro)
	if filtro == "mision" then return o.mision and true or false end
	if filtro == "mi" then
		local x = paraTi(o.id)
		return (x.mejora or x.nivel) and true or false
	end
	return true
end

-- «×2-4 · vale 1 o 20 p · ya lo tienes · te sirve (+5 %) · tú: 3 de 8»
local function lineaSub(o)
	local x = paraTi(o.id)
	local partes = {}
	local a, b = tonumber(o.min) or 1, tonumber(o.max) or 1
	if b > 1 then partes[#partes + 1] = a == b and format("×%d", a) or format("×%d-%d", a, b) end
	if x.valor then partes[#partes + 1] = format(L["vale %s"], N.Dinero(x.valor, true)) end
	if x.tengo then partes[#partes + 1] = K.Tenir("exito", L["ya lo tienes"]) end
	if x.mejora then partes[#partes + 1] = K.Tenir("acento", x.pctMejora and x.pctMejora > 0 and format(L["te sirve (+%d %%)"], floor(x.pctMejora + 0.5)) or L["te sirve"])
	elseif x.nivel then partes[#partes + 1] = format(L["te sirve al nivel %d"], x.nivel) end
	local v = o.visto
	if type(v) == "table" and (v.k or 0) > 0 then
		-- 1.7.2 (24): con lo que sumaron otros lobos ya no es solo «tú» (visto.lobos: de cuántas personas más)
		partes[#partes + 1] = format((tonumber(v.lobos) or 0) > 0 and L["tu hermandad: %d de %d"] or L["tú: %d de %d"], v.n or 0, v.k)
	end
	if o.de and panel.pin and panel.pin.enemigos then
		local Md = M.MapaDentro
		local n = Md and Md.NombrePnj and Md.NombrePnj(o.de)
		if n then partes[#partes + 1] = n end
	end
	return table.concat(partes, " · ")
end

-- 1.7.0 (M3): lo de dentro, siempre sobre la ventanita (al subirla de nivel sobre el plano, ningún
-- hijo se queda debajo de su fondo: la lista, los filtros, la X).
local function encima(f)
	local base = K.num(f:GetFrameLevel(), 1)
	for _, h in ipairs({ f:GetChildren() }) do
		if h.GetFrameLevel and K.num(h:GetFrameLevel(), 0) <= base then h:SetFrameLevel(base + 1) end
		if h.GetChildren then encima(h) end
	end
end

-- 1.8.8 (8, mazmorras): «Consejo: ...» del jefe de este pin | nil (sin consejos en los datos o en pelea)
function Pj.Consejo(pin)
	if type(pin) ~= "table" or type(pin.jefe) ~= "table" or enCombate() then return nil end
	local f = AlfaMazmorras and AlfaMazmorras.ConsejoJefe
	if type(f) ~= "function" then return nil end
	local ok, texto = pcall(f, nil, pin.jefe)
	if not ok or secreto(texto) or type(texto) ~= "string" or texto == "" then return nil end
	return format(L["Consejo: %s"], texto)
end

local function pintar()
	if not (panel and panel:IsShown()) then return end
	local pin = panel.pin or {}
	local grupo = type(pin.enemigos) == "table"
	local x0, ancho = ESP.base, ANCHO - 2 * ESP.base
	local plano = panel:GetParent()
	local tope = max(200, K.num(plano and plano:GetHeight(), 400) - 2 * ESP.s)
	-- En un plano chico (el del Escritorio) el modelo se encoge.
	local alto = floor(min(MODELO_ALTO, max(56, tope * 0.22)))
	panel.Escena:SetHeight(alto)
	-- El modelo.
	local lista, porque, npc, fuente, r = Pj.Botin(pin)
	panel.npc, panel.porque, panel.fuente = npc, porque, fuente
	pintarModelo(npc, not grupo and displayDe(pin) or nil, pin.oculto)
	-- El nombre (y en un grupo, quiénes van).
	local nombre
	if grupo then
		nombre = N.Plural(pin.total or 1, L["Un grupo de %d enemigo"], L["Un grupo de %d enemigos"])
	else
		nombre = pin.nombre or "?"
		if pin.final then nombre = format(L["%s (jefe final)"], nombre) end
	end
	K.Escribir(panel.Nombre, nombre)
	local y = ESP.s + alto + ESP.s
	panel.Nombre:ClearAllPoints()
	panel.Nombre:SetPoint("TOPLEFT", panel, "TOPLEFT", x0, -y)
	y = y + K.Parrafo(panel.Nombre, ancho, 2) + ESP.xs
	-- 1.7.0 (M3): el oro por muerte; en un grupo, quiénes van.
	local sub = {}
	if grupo then
		local Md = M.MapaDentro
		-- (los tres tipos que más hay que el juego ya nombra; el globo del punto los dice todos)
		local dichos = 0
		for _, e in ipairs(pin.enemigos) do
			local nom = dichos < 3 and Md and Md.NombrePnj and Md.NombrePnj(e.id)
			if nom then
				dichos = dichos + 1
				sub[#sub + 1] = format("%d × %s", e.n or 1, nom)
			end
		end
		if dichos > 0 and dichos < #pin.enemigos then sub[#sub + 1] = format(L["y %d más"], #pin.enemigos - dichos) end
	end
	local oro = r and r.oro
	if oro and (oro.max or 0) > 0 then
		local d = (oro.min or 0) == oro.max and N.Dinero(oro.max, true) or (N.Dinero(oro.min or 0, true) .. " - " .. N.Dinero(oro.max, true))
		sub[#sub + 1] = format(L["Deja %s por muerte (aprox.)"], d)
	end
	local textoSub = table.concat(sub, grupo and ", " or " · ")
	if grupo and oro and (oro.max or 0) > 0 and #sub > 1 then
		textoSub = table.concat(sub, ", ", 1, #sub - 1) .. "\n" .. sub[#sub]
	end
	-- 1.8.8 (8, mazmorras): el consejo de este jefe (AlfaMazmorras.ConsejoJefe, el de tu papel) donde lo miras: en su
	-- ficha del plano. Antes solo salía en la brújula y con Lya. -> Pj.Consejo(pin)
	local consejo = not grupo and Pj.Consejo(pin) or nil
	if consejo then textoSub = (textoSub ~= "" and (textoSub .. "\n") or "") .. consejo end
	K.Escribir(panel.Sub, textoSub)
	panel.Sub:SetShown(textoSub ~= "")
	if textoSub ~= "" then
		panel.Sub:ClearAllPoints()
		panel.Sub:SetPoint("TOPLEFT", panel, "TOPLEFT", x0, -y)
		y = y + K.Parrafo(panel.Sub, ancho, consejo and 6 or 3) + ESP.s
	end
	-- Los filtros (solo con botín).
	panel.Seccion:Hide()
	panel.Filtro:SetShown(lista ~= nil)
	if lista then
		panel.Filtro:ClearAllPoints()
		panel.Filtro:SetPoint("TOPLEFT", panel, "TOPLEFT", x0 - 2, -y)
		if panel.Filtro.Acomodar then panel.Filtro:Acomodar(ancho) end
		y = y + max(K.num(panel.Filtro:GetHeight(), 22), 18) + ESP.s
	end
	-- Lo que suelta: TODO, en la lista que se desplaza.
	local cont = panel.Lista.Contenido
	local wLista = ancho
	local wFila = wLista - 12
	local wNombre = wFila - ICONO - ESP.s - W_PCT - ESP.xs
	local n, h = 0, 0
	panel.cargando = 0
	local filtro = panel.filtro or "todo"
	local total = 0
	for _, o in ipairs(lista or {}) do
		if pasa(o, filtro) then
			total = total + 1
			n = n + 1
			local f = panel.filas[n] or nuevaFila(cont)
			panel.filas[n] = f
			f.Icono:SetObjeto(o.id)
			local nom, q = infoObjeto(o.id)
			f.dato = o
			if nom then
				K.Escribir(f.Nombre, nom)
				local cr, cg, cb
				if K.ColorDeCalidad then cr, cg, cb = K.ColorDeCalidad(q) end
				if cr then f.Nombre:SetTextColor(cr, cg, cb) else K.ColorTexto(f.Nombre, "texto") end
			else
				panel.cargando = panel.cargando + 1
				K.Escribir(f.Nombre, fallidos[o.id] and L["Un objeto que el juego no conoce"] or L["Cargando…"])
				K.ColorTexto(f.Nombre, "textoTenue")
			end
			f.nombre = nom
			K.Escribir(f.Pct, porcentaje(o))
			K.ColorTexto(f.Pct, o.mision and "aviso" or "textoSuave")
			f.Nombre:ClearAllPoints()
			f.Nombre:SetPoint("TOPLEFT", f, "TOPLEFT", ICONO + ESP.s, -1)
			local hN = K.Parrafo(f.Nombre, wNombre, 2)
			local s = lineaSub(o)
			K.Escribir(f.Sub, s)
			f.Sub:SetShown(s ~= "")
			local hS = 0
			if s ~= "" then
				f.Sub:ClearAllPoints()
				f.Sub:SetPoint("TOPLEFT", f.Nombre, "BOTTOMLEFT", 0, -1)
				hS = K.Parrafo(f.Sub, wFila - ICONO - ESP.s, 2) + 1
			end
			local hf = max(ICONO, hN + hS + 2)
			f.Pct:ClearAllPoints()
			f.Pct:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -1)
			f.Pct:SetWidth(W_PCT)
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", cont, "TOPLEFT", 0, -h)
			f:SetSize(wFila, hf)
			f:Show()
			h = h + hf + ESP.xs
		end
	end
	for i = n + 1, #panel.filas do panel.filas[i]:Hide() end
	panel.vistos = n
	panel.total = lista and #lista or 0
	-- (N.Una y no N.UnaSiNo: dentro de la propia espera, UnaSiNo no armaría otra.)
	if panel.cargando > 0 and N.Una then N.Una("mazmorras.jefeEspera", Pj.ESPERA, Pj.AlEsperar) end
	-- Lo que falta decir.
	local nota
	if not lista then
		nota = POR_QUE[porque] or POR_QUE.noSe
	elseif total == 0 then
		nota = filtro == "mi" and L["Nada de esto le sirve a tu personaje ahora."] or L["Nada de misión en lo que suelta."]
	elseif fuente == "visto" then
		nota = L["Lo que Alfa le vio soltar en tus vueltas y las de tu manada."]
	else
		nota = L["Aproximado: los datos de Alfa y lo que viste tú."]
	end
	K.Escribir(panel.Nota, nota)
	K.ColorTexto(panel.Nota, porque == "noSe" and "aviso" or "textoTenue")
	-- 1.4.9 (U56): el botín que Alfa no sabe, con su salida.
	local buscar = not lista and not grupo and type(rawget(_G, "AlfaEnciclopedia")) == "table" and (npc ~= nil or type(pin.nombre) == "string")
	panel.Buscar:SetShown(buscar and true or false)
	-- La lista: lo que cabe entre lo de arriba y la nota (el resto, con la rueda).
	panel.Nota:ClearAllPoints()
	local hN = K.Parrafo(panel.Nota, ancho, 4)
	local abajo = hN + ESP.base + (buscar and (K.num(panel.Buscar:GetHeight(), 22) + ESP.s) or 0)
	local hLista = 0
	if n > 0 then
		hLista = max(ICONO + 4, min(h, tope - y - abajo))
		panel.Lista:ClearAllPoints()
		panel.Lista:SetPoint("TOPLEFT", panel, "TOPLEFT", x0, -y)
		panel.Lista:Acomodar(wLista, hLista)
		panel.Lista.Contenido:SetWidth(wFila)
		panel.Lista:SetAltoContenido(h)
		panel.Lista:Show()
		y = y + hLista + ESP.s
	else
		panel.Lista:Hide()
	end
	panel.Nota:SetPoint("TOPLEFT", panel, "TOPLEFT", x0, -y)
	y = y + hN + ESP.base
	if buscar then
		panel.Buscar:ClearAllPoints()
		panel.Buscar:SetPoint("TOPLEFT", panel, "TOPLEFT", x0 - ESP.xs, -(y - ESP.s))
		y = y + K.num(panel.Buscar:GetHeight(), 22) + ESP.s
	end
	panel:SetHeight(floor(y + 0.5))
	encima(panel)
	if panel.X then panel.X:SetFrameLevel(K.num(panel.Escena:GetFrameLevel(), 1) + 10) end
end
Pj.Pintar = pintar

-- 1.4.9 (U56): la ficha del jefe en la Enciclopedia (o su nombre buscado).
function Pj.BuscarEnEnciclopedia()
	local E = rawget(_G, "AlfaEnciclopedia")
	if type(E) ~= "table" or not panel then return false end
	local pin = panel.pin or {}
	local npc = panel.npc
	local ok
	if npc and type(E.Abrir) == "function" then ok = pcall(E.Abrir, "pnj", npc)
	elseif type(pin.nombre) == "string" and not pin.oculto and type(E.Buscar) == "function" then ok = pcall(E.Buscar, pin.nombre) end
	return ok and true or false
end

-- Pasó el tiempo de espera: reintento o «no lo conoce», y se repinta.
function Pj.AlEsperar()
	local quedan, cambio = revisarEspera()
	if not (panel and panel:IsShown()) or enCombate() then return end
	if cambio then pintar()
	elseif quedan and N.Una then N.Una("mazmorras.jefeEspera", Pj.ESPERA, Pj.AlEsperar) end
end

if N.Uso and N.Uso.Declarar then N.Uso.Declarar("mazmorras", { "ficha del jefe" }) end -- 1.8.3 (16)
function Pj.Abrir(plano, pin)
	if enCombate() or type(pin) ~= "table" or not plano then return false end
	if N.Uso and N.Uso.Fuera then N.Intentar("uso.mazmorras", N.Uso.Fuera, "mazmorras", "ficha del jefe") end
	if not Pj.validado then Pj.validado = true pcall(Pj.Validar) end
	if not panel then armar() end
	if panel:GetParent() ~= plano then
		panel:SetParent(plano)
		if not plano.alfaPinJefe then
			plano.alfaPinJefe = true
			plano:HookScript("OnHide", function() if panel and panel:GetParent() == plano then Pj.Cerrar() end end)
		end
	end
	panel:ClearAllPoints()
	panel:SetPoint("TOPRIGHT", plano, "TOPRIGHT", -ESP.s, -ESP.s)
	panel:SetFrameLevel((plano:GetFrameLevel() or 1) + 40)
	-- 1.7.0 (M3): todo el botín viene del paquete a pedido (aquí nunca hay combate).
	local AD = rawget(_G, "AlfaDatos")
	if AD and AD.CargarBotin and not (AD.BotinListo and AD.BotinListo()) then pcall(AD.CargarBotin) end
	if panel.pin ~= pin then
		panel.filtro = "todo"
		panel.Filtro:SetValor("todo")
		panel.Lista:IrArriba()
	end
	panel.info = nil
	panel.pin = pin
	panel:Show()
	pintar()
	return true
end

function Pj.Alternar(plano, pin)
	if panel and panel:IsShown() and panel.pin == pin and panel:GetParent() == plano then Pj.Cerrar() return false end
	return Pj.Abrir(plano, pin)
end

function Pj.Cerrar()
	if panel then panel:Hide() panel.pin = nil end
	N.Quitar("mazmorras.jefeModelo")
end

function Pj.Visible() return panel ~= nil and panel:IsVisible() and true or false end
function Pj.Panel() return panel end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
-- Llega un objeto que la lista esperaba: se rehace (una vez, juntos).
local function llego(_, id, exito)
	id = N.LeerNumero(id)
	if not (id and esperando[id]) then return end
	esperando[id] = nil
	if exito == false then fallidos[id] = true end
	if panel and panel:IsShown() then N.Una("mazmorras.jefeBotin", 0.1, pintar) end
end
-- Aprender quién es cada jefe al pelear con él.
local function alEncuentro(_, encuentro, nombre)
	local function repintar()
		if panel and panel:IsShown() and panel.porque == "noSe" then N.FueraDeCombate("mazmorras.jefeBotin", pintar) end
	end
	if Pj.Aprender(encuentro, nombre, repintar) then repintar() end
end

-- Un oído propio (sin el motor de Polestar: docs/PLAN-SIN-POLESTAR.md).
local QUE = {
	ITEM_DATA_LOAD_RESULT = llego,
	GET_ITEM_INFO_RECEIVED = llego,
	ENCOUNTER_START = alEncuentro,
	ENCOUNTER_END = alEncuentro,
	PLAYER_TARGET_CHANGED = function() pcall(Pj.AprenderBlanco) end,
	-- En combate se cierra (y no se vuelve a abrir sola).
	PLAYER_REGEN_DISABLED = function() Pj.Cerrar() end,
}
local oido = CreateFrame("Frame")
for ev in pairs(QUE) do pcall(oido.RegisterEvent, oido, ev) end
oido:SetScript("OnEvent", function(_, ev, ...) local fn = QUE[ev] if fn then fn(ev, ...) end end)
Pj.Oido = oido

AlfaMazmorras = type(AlfaMazmorras) == "table" and AlfaMazmorras or {}
AlfaMazmorras.BotinJefe = function(pin) return Pj.Botin(pin) end
