-- Alfa - Builds: las ventanas y avisos del motor que toma Talentos (toxic3000 / La Jauría). GPL-3.0.
--
-- Reemplazos (docs/KIT.md, "Reemplazos"):
--   SHOW_TALENTS  la sección de talentos del motor: abre la página Talentos de Alfa.
--   SPELL_CARDS   los avisos de hechizos nuevos al subir de nivel y de rangos
--                 viejos en tus barras: un aviso del Kit que dice qué aprender,
--                 cuánto cuesta y con qué entrenador, con «Llévame».
--   CLASS_CARD    la tarjeta de misión de clase de la ventana de guía: un aviso
--                 del Kit (una vez por misión y por etapa) con lo que te enseña,
--                 quién te la da y «Llévame».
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
-- CLASS_CARD
---------------------------------------------------------------------------

local vistas = {} -- guía:misión -> etapa ya avisada ("aceptar" | "tomada")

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

local function llevarA(goal, quien)
	local Nv = N.Viaje
	if not (goal and goal.map and goal.x and goal.y and Nv and Nv.Destino) then return end
	local t = Nv.Destino(goal.map, goal.x, goal.y, quien or L["Misión de clase"], goal.f, nil, goal.z)
	if t and Nv.Empezar then Nv.Empezar(t, nil, L["Misión de clase"]) end
	if t and N.EmpezarRuta then N.EmpezarRuta() end -- cierra las ventanas de Alfa y muestra el seguimiento
end

N.Reemplazar("CLASS_CARD", function(p)
	local m = p.modelo
	if not m then return end
	local clave = tostring(p.guia and p.guia.id) .. ":" .. tostring(m.mision)
	local etapa = m.tomada and "tomada" or "aceptar"
	if vistas[clave] == etapa then return end
	vistas[clave] = etapa
	-- Lo que enseña o da la cadena (1.5.0: con los nombres del juego, sin UI.ClassCard).
	local premio, aprende = nombrePremio(m.recompensa)
	if not premio and type(m.nombreRecompensa) == "string" and m.nombreRecompensa ~= "" then premio = m.nombreRecompensa end
	local partes = {}
	if premio then partes[#partes + 1] = aprende and format(L["Te enseña %s."], premio) or format(L["Te da %s."], premio) end
	-- Quién te la da (la meta de aceptar del paso).
	local step = p.guia and p.guia.steps and p.guia.steps[p.indice]
	local goal = step and m.aceptar and step.goals[m.aceptar] or nil
	local quien
	if goal then
		local AD = rawget(_G, "AlfaDatos")
		quien = (AD and AD.Nombre and goal.npc and AD.Nombre("pnj", goal.npc)) or goal.npcName or goal.objName
	end
	local accion
	if m.tomada then
		partes[#partes + 1] = m.entregaA and format(L["Ya la tienes: entrégala a %s."], m.entregaA) or L["Ya la tienes: tu guía te lleva a entregarla."]
	else
		local zona = goal and goal.map and N.Cliente.NombreMapa(goal.map)
		if quien then
			partes[#partes + 1] = zona and format(L["Te la da %s, en %s."], quien, zona) or format(L["Te la da %s."], quien)
		else
			partes[#partes + 1] = L["Tu guía te lleva a tomarla."]
		end
		if goal and goal.map and goal.x then
			accion = { texto = L["Llévame"], alClic = function() llevarA(goal, quien) end }
		end
	end
	local o = {
		titulo = format(L["Misión de clase: %s"], m.titulo or ""), texto = concat(partes, " "),
		icono = "ic-misiones", tono = "clase", duracion = 12, accion = accion, lya = false,
	}
	if K.PorLya(o) then return end
	local a = K.Aviso(o)
	M.IconoEnAviso(a, m.icono)
end)
