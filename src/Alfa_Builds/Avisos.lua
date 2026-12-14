-- Alfa - Builds: las ventanas y avisos del motor que toma Talentos (toxic3000 / La Jauría). GPL-3.0.
--
-- Reemplazos (docs/KIT.md, "Reemplazos"):
--   SHOW_TALENTS  la sección de talentos del motor: abre la página Talentos de Alfa.
--   SPELL_CARDS   los avisos de hechizos nuevos al subir de nivel y de rangos
--                 viejos en tus barras: un aviso del Kit que dice qué aprender,
--                 cuánto cuesta y con qué entrenador, con «Llévame».
-- Y las misiones de tu clase (1.5.9): al subir de nivel, la que se te abrió, con «Llévame».
-- El motor sigue decidiendo cuándo y cuál; aquí solo se dice con las frases de
-- Alfa. Un aviso de SPELL_CARDS que se va (lo cierras, vence o lo usas) le
-- avisa al motor (pedido.Cerrar) para que pase el siguiente.

local ADDON, M = ...
local N, L = M.N, M.L
local K = N.Kit

local format, max, concat = string.format, math.max, table.concat

local function nombreHechizo(id)
	return M.Arbol.Nombre(id) or ("#" .. tostring(id))
end

-- "Golpe heroico, Rugido de batalla y 2 más"
local function listaDeNombres(nombres, cuantos)
	cuantos = cuantos or 2
	if #nombres == 0 then return "" end
	if #nombres == 1 then return nombres[1] end
	if #nombres <= cuantos then
		return format(L["%s y %s"], concat(nombres, ", ", 1, #nombres - 1), nombres[#nombres])
	end
	return format(L["%s y %d más"], concat(nombres, ", ", 1, cuantos), #nombres - cuantos)
end

---------------------------------------------------------------------------
-- SHOW_TALENTS
---------------------------------------------------------------------------

N.Reemplazar("SHOW_TALENTS", function()
	AlfaBuilds.Abrir()
end, function() return M.Pagina.Visible() end)

---------------------------------------------------------------------------
-- SPELL_CARDS
---------------------------------------------------------------------------

local tarjeta -- { aviso, turno, cerrar }

-- El aviso se fue: el motor deja pasar el siguiente.
local function soltar()
	local t = tarjeta
	tarjeta = nil
	if t and t.cerrar then K.Llamar(t.cerrar) end
end

-- a:Cerrar(turno) es la función del aviso del Kit (su X es a.BotonCerrar):
-- solo lo cierra si sigue mostrando este mensaje.
local function quitarAviso(t)
	local a = t and t.aviso
	if a and a.alfaVivo and type(a.Cerrar) == "function" then a:Cerrar(t.turno) end
end

local function vigilar(a, duracion)
	if not a.alfaBuildsGancho then
		a.alfaBuildsGancho = true
		a:HookScript("OnHide", function(self)
			local t = tarjeta
			if t and t.aviso == self and t.turno == self.alfaTurno then soltar() end
		end)
	end
	-- Si otro aviso tomó su lugar (hay tres a la vez), también se fue.
	local t = tarjeta
	N.Despues((duracion or 20) + 3, function()
		if tarjeta == t and t and t.aviso and (not t.aviso.alfaVivo or t.aviso.alfaTurno ~= t.turno) then soltar() end
	end)
end

-- 1.5.0: el instructor de tu clase más cercano, de los datos de Alfa (antes
-- Engine.TrainingAdvice del motor): de tu bando, en tu continente. Fuera de
-- combate (los datos no se cargan en una pelea). -> { npc, nombre, map, x, y } | nil
local function instructorCerca()
	if InCombatLockdown and InCombatLockdown() then return nil end
	local AD = rawget(_G, "AlfaDatos")
	if not (type(AD) == "table" and AD.Instructores and AD.Cargar and AD.Cargar()) then return nil end
	local clase = N.LeerNumero((select(3, UnitClass("player"))))
	local Cl = N.Cliente
	local lado = Cl.Faccion and Cl.Faccion()
	lado = lado == "Alliance" and "A" or lado == "Horde" and "H" or nil
	local ok, mapa, x, y = pcall(Cl.PosicionEnMapa)
	if not (ok and type(mapa) == "number" and type(x) == "number" and type(y) == "number") then return nil end
	local okM, c, wx, wy = pcall(Cl.MapaAMundo, mapa, x, y)
	if not (okM and c and wx and wy) then return nil end
	local mejor, dist
	for _, npc in ipairs(clase and AD.Instructores(0, clase) or {}) do
		local info = AD.Info(npc)
		if not (info and info.lado and lado and info.lado ~= lado) then
			for _, l in ipairs(AD.Lugares(npc)) do
				if l.c == c and l.map then
					local d = (l.wx - wx) ^ 2 + (l.wy - wy) ^ 2
					if not dist or d < dist then mejor, dist = { npc = npc, map = l.map, x = l.x, y = l.y }, d end
				end
			end
		end
	end
	if mejor then
		mejor.nombre = AD.Nombre("pnj", mejor.npc)
		if not mejor.nombre and AD.PedirNombre then AD.PedirNombre("pnj", mejor.npc) end
	end
	return mejor
end
M.InstructorCerca = instructorCerca

-- Dónde entrenar. -> texto, instructor (con lugar) | nil
local function dondeEntrenar()
	local t = instructorCerca()
	if t then
		local zona = N.Cliente.NombreMapa and N.Cliente.NombreMapa(t.map)
		local quien = t.nombre or L["el instructor de tu clase"]
		return zona and format(L["Entrenador: %s, en %s."], quien, zona) or format(L["Entrenador: %s."], quien), t
	end
	return L["Apréndelos con el entrenador de tu clase, en cualquier capital."], nil
end

local function llevarAlInstructor(t)
	local Nv = N.Viaje
	if not (t and t.map and Nv and Nv.Destino) then return end
	local quien = t.nombre or L["el instructor de tu clase"]
	local v = Nv.Destino(t.map, t.x, t.y, quien)
	if v and Nv.Empezar then Nv.Empezar(v, quien, L["Instructor"]) end
	if v and N.EmpezarRuta then N.EmpezarRuta() end
end

-- 1.7.7 (29): «Llévame» a tu instructor de clase (aprender Placas o Malla, o lo que te toque). -> true | false
function M.LlevarAlInstructor()
	if InCombatLockdown and InCombatLockdown() then
		N.Imprimir(L["Te llevo en cuanto termine la pelea."])
		N.FueraDeCombate("builds.instructor", M.LlevarAlInstructor)
		return false
	end
	local t = instructorCerca()
	if not (t and t.map) then
		N.Imprimir(L["Apréndelos con el entrenador de tu clase, en cualquier capital."])
		return false
	end
	llevarAlInstructor(t)
	return true
end

-- 1.7.7 (24): «Llévame a reiniciar»: la flecha a tu instructor de clase (reiniciar lo haces tú
-- con él y cuesta lo que pida el juego; Alfa nunca lo llama). -> true | false
function M.LlevarAReiniciar()
	if InCombatLockdown and InCombatLockdown() then
		N.Imprimir(L["Te llevo en cuanto termine la pelea."])
		N.FueraDeCombate("builds.reiniciar", M.LlevarAReiniciar)
		return false
	end
	local t = instructorCerca()
	if not (t and t.map) then
		N.Imprimir(L["Reinicia tus talentos con el instructor de tu clase, en cualquier capital."])
		return false
	end
	llevarAlInstructor(t)
	return true
end

local function avisoHechizos(p)
	local m = p.modelo or {}
	local nombres, costo = {}, 0
	for _, s in ipairs(m.spells or {}) do
		-- 1.5.0: sin el motor, el hechizo viene por su nombre (lo que leyó Alfa en tu instructor).
		local n = s.texto or s.nombre or nombreHechizo(s.id)
		if s.rank and not s.texto then n = format(L["%s (rango %d)"], n, s.rank) end
		nombres[#nombres + 1] = n
		costo = costo + (s.cost or 0)
	end
	local cuantos = #nombres
	-- El nivel del aviso (el motor lo trae en su cabecera); si no, el tuyo.
	local nv = tonumber(tostring(m.head or ""):match("(%d+)")) or N.Cliente.Legible(UnitLevel("player")) or 1
	local titulo = cuantos == 1 and format(L["Nivel %d: un hechizo nuevo para aprender"], nv)
		or format(L["Nivel %d: %d hechizos nuevos para aprender"], nv, cuantos)
	local donde, llevar = dondeEntrenar()
	local partes = { listaDeNombres(nombres) .. ".", donde }
	if costo > 0 then
		local dinero = N.Cliente.Legible(GetMoney and GetMoney()) or 0
		partes[#partes + 1] = dinero >= costo and format(L["Cuestan %s: te alcanza."], N.Dinero(costo, true))
			or format(L["Cuestan %s; llevas %s."], N.Dinero(costo, true), N.Dinero(dinero, true))
	end
	local accion
	if llevar and not m.noAct then
		accion = { texto = L["Llévame"], alClic = function() llevarAlInstructor(llevar) end }
	end
	return { titulo = titulo, texto = concat(partes, " "), icono = "ic-nivel", tono = "acento", duracion = m.hideAfter or 20, accion = accion },
		m.spells and m.spells[1] and N.Cliente.IconoHechizo(m.spells[1].id) or nil
end

local function avisoRangos(p)
	local m = p.modelo or {}
	local nombres = {}
	for _, s in ipairs(m.spells or {}) do nombres[#nombres + 1] = nombreHechizo(s.bestId or s.id) end
	local cuantos = #nombres
	local titulo = cuantos == 1 and L["Un hechizo de tus barras tiene un rango viejo"]
		or format(L["%d hechizos de tus barras tienen un rango viejo"], cuantos)
	local texto = listaDeNombres(nombres, 3) .. ". " .. L["Alfa los cambia por el rango nuevo sin moverlos de lugar."]
	return { titulo = titulo, texto = texto, icono = "ic-nivel", tono = "acento", duracion = 20,
		accion = m.act and { texto = L["Actualizar mis barras"], alClic = function() if p.Actuar then p.Actuar() end end } or nil },
		m.spells and m.spells[1] and N.Cliente.IconoHechizo(m.spells[1].bestId or m.spells[1].id) or nil
end

---------------------------------------------------------------------------
-- 1.3.3: la entrada en silencio. La tarjeta de rangos viejos (el motor la
-- revisa al entrar) espera a que termine la entrada de Alfa (N.Entrando, del
-- Núcleo: con rawget, puede no existir) o a que termine tu primera pelea.
---------------------------------------------------------------------------
local espera -- la tarjeta que espera: function() ... end
local peleaste = false -- tras tu primera pelea ya no se espera
local function entrando()
	if peleaste then return false end
	local f = rawget(N, "Entrando")
	if type(f) ~= "function" then return false end
	local ok, si = pcall(f)
	return ok and si == true
end
local function soltarEspera()
	N.Quitar("builds.trasEntrar")
	local fn = espera
	espera = nil
	if fn then K.Llamar(fn) end
end
local function trasEntrar(fn)
	if not entrando() then return fn() end
	espera = fn
	if not N.HayTarea("builds.trasEntrar") then
		N.Cada("builds.trasEntrar", 5, function() if not entrando() then soltarEspera() end end, { fueraDeCombate = true })
	end
end
N.Evento("PLAYER_REGEN_ENABLED", function()
	peleaste = true
	if espera then soltarEspera() end
end)
M.TarjetaEsperando = function() return espera ~= nil end
M.ComoAlEntrar = function() peleaste = false end -- (para el banco: todavía sin pelear)

local mostrarTarjeta
N.Reemplazar("SPELL_CARDS", function(p)
	if p.accion == "ocultar" then
		espera = nil
		local t = tarjeta
		tarjeta = nil
		quitarAviso(t)
		return
	end
	local m = p.modelo or {}
	if m.kind == "oldRanks" then return trasEntrar(function() mostrarTarjeta(p) end) end
	mostrarTarjeta(p)
end)

mostrarTarjeta = function(p)
	-- Uno nuevo reemplaza al de antes (el motor ya lo dio por cerrado).
	if tarjeta then
		local t = tarjeta
		tarjeta = nil
		quitarAviso(t)
	end
	local m = p.modelo or {}
	-- 1.3.7: al subir de nivel, los hechizos nuevos van en el resumen de nivel
	-- (Alfa_Nucleo/Momentos.lua): una sola voz, y el entrenador una vez por nivel.
	if m.kind ~= "oldRanks" then
		local lv = N.Cliente.Legible(UnitLevel("player")) or 0
		if (N.ResumenNivelCubre and N.ResumenNivelCubre("hechizos")) or (N.YaDicho and N.YaDicho("entrenador:" .. lv)) then
			if p.Cerrar then pcall(p.Cerrar) end
			return
		end
		if N.Anotar then N.Anotar("entrenador:" .. lv) end
	end
	local datos, tex
	if m.kind == "oldRanks" then datos, tex = avisoRangos(p) else datos, tex = avisoHechizos(p) end
	-- 1.2.6: Lya lo dice si está a la vista (su botón «Llévame» sigue igual).
	-- 1.3.7 (125): y el motor deja pasar el siguiente; antes se quedaba esperando para siempre.
	if K.PorLya(datos) then
		if p.Cerrar then pcall(p.Cerrar) end
		return
	end
	datos.lya = false -- (se le pone el ícono y se vigila: la ventanita hace falta)
	local a = K.Aviso(datos)
	-- 1.3.3: mientras Alfa entra, K.Aviso lo guarda y no devuelve ventanita.
	if not a then
		if p.Cerrar then pcall(p.Cerrar) end
		return
	end
	M.IconoEnAviso(a, tex)
	tarjeta = { aviso = a, turno = a.alfaTurno, cerrar = p.Cerrar }
	vigilar(a, datos.duracion)
end

---------------------------------------------------------------------------
-- 1.5.9: las misiones de tu clase (antes las ofrecía el motor retirado, CLASS_CARD, y desde la
-- 1.5.0 nadie). Al subir de nivel, UN aviso con la que se te abrió y «Llévame»; una vez por
-- escalón (10, 20, 30...) y por personaje. Ajuste behavior.offerClassQuests.
--   * Solo las de una clase, de nivel 4 a 57 (las de 58 a 60 son de banda y de reputación).
--   * Si ya hiciste o llevas alguna del escalón, o tu guía te lleva a ella, no hace falta decirla.
---------------------------------------------------------------------------
local Mc = {}
M.MisionClase = Mc

local DESDE, HASTA = 4, 57 -- el nivel que pide la misión
local MARGEN = 10          -- niveles: la de un escalón más viejo ya no se avisa
local HOLGURA = 5          -- la misión no puede ser mucho más alta que el nivel que pide: es el medio de una cadena
local ESPERA, PACIENCIA = 90, 1200 -- s tras subir (el festejo y el instructor van antes)

-- Lo que da una misión de clase, en tu idioma: el hechizo que enseña (C_Spell) o
-- los objetos (C_Item; varios a elegir: «A o B»). -> nombre, enseña (bool) | nil
local function nombrePremio(r)
	if type(r) ~= "table" then return nil end
	local Cl = N.Cliente
	local function hechizo(id)
		local S = rawget(_G, "C_Spell")
		local ok, s = false, nil
		if S and S.GetSpellName then ok, s = pcall(S.GetSpellName, id) end
		return ok and type(s) == "string" and s ~= "" and not N.Secreto(s) and s or nil
	end
	if r.spell and (r.show == "spell" or r.kind == "ability") and r.show ~= "item" then
		local s = hechizo(r.spell)
		if s then return s, true end
	end
	if type(r.items) == "table" and #r.items > 0 then
		local nombres = {}
		for _, id in ipairs(r.items) do
			local n = Cl.NombreObjeto and Cl.NombreObjeto(id)
			if not n and Cl.PedirObjeto then Cl.PedirObjeto(id) end
			nombres[#nombres + 1] = n
		end
		if #nombres == #r.items then
			if r.choice and #nombres > 1 then return format(L["%s o %s"], concat(nombres, ", ", 1, #nombres - 1), nombres[#nombres]), false end
			return nombres[1], false
		end
	end
	if r.spell then
		local s = hechizo(r.spell)
		if s then return s, true end
	end
	return nil
end
M.NombrePremio = nombrePremio

local deClase -- { { id, min } } de tu clase (se lee una vez)
local function misionesDeClase(AD)
	if deClase then return deClase end
	local clase = N.LeerNumero((select(3, UnitClass("player"))))
	if not clase then return {} end
	local bitClase, out = 2 ^ (clase - 1), {}
	AD.Recorrer("misiones", function(id, blq, desde, hasta)
		local pide, clases = AD.CamposEn(blq, desde, hasta, 2, 4)
		if clases == bitClase and pide and pide >= DESDE and pide <= HASTA then out[#out + 1] = { id = id, min = pide } end
	end)
	deClase = out
	return out
end

function Mc.Olvidar() deClase = nil end -- (para el banco)

-- La misión de clase que se te abrió. -> { id, min, lugar = { ref, map, x, y } } | nil
function Mc.Buscar(lv)
	local AD = rawget(_G, "AlfaDatos")
	if not (lv and type(AD) == "table" and AD.Recorrer and AD.MasCercano and AD.Cargar and AD.Cargar(true)) then return nil end
	local Cl, Gu = N.Cliente, rawget(_G, "AlfaGuia")
	local escalon, andando, cand = nil, {}, {}
	for _, r in ipairs(misionesDeClase(AD)) do
		if r.min <= lv and r.min > lv - MARGEN then
			local si, por = AD.Elegible(r.id)
			local ya = por == "hecha" or (Cl.EnMision and Cl.EnMision(r.id))
				or (type(Gu) == "table" and Gu.TraeMision and Gu.TraeMision(r.id))
			if ya then
				andando[r.min] = true
				if not escalon or r.min > escalon then escalon = r.min end
			elseif si then
				local m = AD.Mision(r.id)
				local lugar = not m.repetible and #(m.inicio or {}) > 0 and (m.nivel or r.min) - r.min <= HOLGURA
					and AD.MasCercano(m.inicio, { viaje = false })
				if lugar and lugar.map then
					cand[#cand + 1] = { id = r.id, min = r.min, nivel = m.nivel or r.min, lugar = lugar }
					if not escalon or r.min > escalon then escalon = r.min end
				end
			end
		end
	end
	if not escalon or andando[escalon] then return nil end
	local mejor
	for _, x in ipairs(cand) do
		if x.min == escalon and (not mejor or x.nivel < mejor.nivel
			or (x.nivel == mejor.nivel and (x.lugar.segundos or 0) < (mejor.lugar.segundos or 0))) then mejor = x end
	end
	return mejor
end

local function llevarA(x, quien)
	local Nv = N.Viaje
	if not (Nv and Nv.Destino) then return end
	local t = Nv.Destino(x.lugar.map, x.lugar.x, x.lugar.y, quien or L["Misión de clase"])
	if t and Nv.Empezar then Nv.Empezar(t, nil, L["Misión de clase"]) end
	if t and N.EmpezarRuta then N.EmpezarRuta() end -- cierra las ventanas de Alfa y muestra el seguimiento
end

-- Los nombres son del juego y a veces tardan: se piden y se espera un poco.
local function nombres(x)
	local AD = rawget(_G, "AlfaDatos")
	local quien = x.lugar.ref > 0 and AD.Nombre("pnj", x.lugar.ref) or nil
	local titulo = AD.Nombre("mision", x.id)
	if not titulo then AD.PedirNombre("mision", x.id) end
	if not quien and x.lugar.ref > 0 then AD.PedirNombre("pnj", x.lugar.ref) end
	return titulo, quien
end

local function decir(x, vez)
	local titulo, quien = nombres(x)
	if not (titulo and quien) and vez < 3 then
		N.Una("builds.misionClase", 4, function() decir(x, vez + 1) end)
		return
	end
	local dp = N.DatosPersonaje(M.ID)
	dp.misionClase = type(dp.misionClase) == "table" and dp.misionClase or {}
	if dp.misionClase[x.min] then return end
	dp.misionClase[x.min] = x.id
	local zona = N.Cliente.NombreMapa and N.Cliente.NombreMapa(x.lugar.map)
	local texto
	if quien then texto = zona and format(L["Te la da %s, en %s."], quien, zona) or format(L["Te la da %s."], quien)
	elseif zona then texto = format(L["Empieza en %s."], zona) end
	K.Aviso({ id = "builds.misionClase", titulo = titulo and format(L["Misión de clase: %s"], titulo) or L["Tienes una misión de clase"],
		texto = texto, icono = "ic-misiones", tono = "clase", duracion = 20, tope = false,
		accion = { texto = L["Llévame"], alClic = function() llevarA(x, quien) end } })
end

local function revisar(desde)
	local dentro = IsInInstance and N.Leer(IsInInstance()) == true
	local oc = N.Ocupado and N.Ocupado("aviso", 3)
	local van = (GetTime and GetTime() or 0) - desde
	if van < ESPERA or oc or dentro or (InCombatLockdown and InCombatLockdown()) then
		if van < PACIENCIA then N.Una("builds.misionClase", 15, function() revisar(desde) end) end
		return
	end
	local x = Mc.Buscar(N.LeerNumero(UnitLevel("player")))
	if not x then return end
	local dichas = N.DatosPersonaje(M.ID).misionClase
	if type(dichas) == "table" and dichas[x.min] then return end
	decir(x, 1)
end

---------------------------------------------------------------------------
-- 1.7.7 (23): lo que tu clase te debe. La habilidad que enseña una misión de tu
-- clase de tu nivel o menos (sin el margen de 10 del aviso) y que no sabes: una
-- línea en Talentos con «Llévame», hasta que la tengas. Se decide por el hechizo
-- (Hechizos.lua, Hc.Sabe), no por si la misión sonó. Solo premios de hechizo
-- (los de objeto se callan), solo la más baja que falte, nada en pelea ni en el
-- chat. Se arma una vez fuera del pintado (N.Una) y se guarda hasta que cambie
-- tu nivel o tu libro.
--   Mc.Debe() -> { hechizo, nombre, min, id, lugar, llevas } | nil   (nil: no falta nada o aún no se sabe)
---------------------------------------------------------------------------
local debe = { firma = nil, r = nil }

local function firmaDebe()
	local lv = N.LeerNumero(UnitLevel("player"))
	return lv and (lv .. ":" .. tostring(debe.libro or 0)) or nil, lv
end

function Mc.DebeAhora()
	local f, lv = firmaDebe()
	local AD = rawget(_G, "AlfaDatos")
	local Hc = M.Hechizos
	if not (f and Hc and Hc.Sabe and type(AD) == "table" and AD.Recorrer and AD.Mision and AD.Cargar and AD.Cargar(true)) then return nil end
	local por, orden = {}, {}
	for _, r in ipairs(misionesDeClase(AD)) do
		if r.min <= lv then
			local m = AD.Mision(r.id)
			local h = m and tonumber(m.hechizo)
			if h and h > 0 then
				local x = por[h]
				if not x then
					x = { hechizo = h, min = r.min, ids = {} }
					por[h] = x
					orden[#orden + 1] = x
				end
				if r.min < x.min then x.min = r.min end
				x.ids[#x.ids + 1] = r.id
			end
		end
	end
	table.sort(orden, function(a, b) if a.min ~= b.min then return a.min < b.min end return a.hechizo < b.hechizo end)
	local Cl = N.Cliente
	local res
	for _, x in ipairs(orden) do
		local nombre = nombrePremio({ spell = x.hechizo, show = "spell" })
		if nombre and not Hc.Sabe(x.hechizo) then
			-- La que llevas primero; si no, la que puedes tomar más cerca.
			local mejor
			for _, id in ipairs(x.ids) do
				if Cl.EnMision and Cl.EnMision(id) then mejor = { id = id, llevas = true } break end
			end
			if not mejor then
				for _, id in ipairs(x.ids) do
					local si = AD.Elegible(id)
					local m = si and AD.Mision(id)
					local lugar = m and #(m.inicio or {}) > 0 and AD.MasCercano and AD.MasCercano(m.inicio, { viaje = false }) or nil
					if lugar and lugar.map and (not mejor or (lugar.segundos or 0) < (mejor.lugar.segundos or 0)) then
						mejor = { id = id, lugar = lugar }
					end
				end
			end
			if mejor then
				res = { hechizo = x.hechizo, nombre = nombre, min = x.min, id = mejor.id, lugar = mejor.lugar, llevas = mejor.llevas }
				break
			end
		end
	end
	debe.firma, debe.r = f, res
	return res
end

local pidiendo = false
function Mc.Debe(alCambiar)
	if N.Ajuste("behavior.offerClassQuests") == false then return nil end
	local f = firmaDebe()
	if f and debe.firma == f then return debe.r end
	if not pidiendo and not (InCombatLockdown and InCombatLockdown()) then
		pidiendo = true
		N.Una("builds.debe", 0.3, function()
			pidiendo = false
			local antes = debe.r
			Mc.DebeAhora()
			if alCambiar and (debe.r ~= nil or antes ~= nil) then alCambiar() end
		end, { fueraDeCombate = true })
	end
	return debe.r
end

function Mc.LlevarDebe(x)
	if not x then return false end
	if x.llevas then
		local R = rawget(_G, "AlfaRuta")
		if type(R) == "table" and type(R.LlevameMision) == "function" then return pcall(R.LlevameMision, x.id) end
		return false
	end
	if x.lugar then llevarA(x, nil) return true end
	return false
end

for _, ev in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "LEARNED_SPELL_IN_TAB", "PLAYER_LEVEL_UP", "QUEST_ACCEPTED", "QUEST_TURNED_IN" }) do
	N.Evento(ev, function() debe.libro = (debe.libro or 0) + 1 end)
end

N.Evento("PLAYER_LEVEL_UP", function()
	if N.Ajuste("behavior.offerClassQuests") == false then return end
	local desde = GetTime and GetTime() or 0
	N.Una("builds.misionClase", ESPERA, function() revisar(desde) end)
end)
