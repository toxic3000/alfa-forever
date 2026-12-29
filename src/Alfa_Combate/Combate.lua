-- Alfa - Combate (toxic3000 / La Jauría). GPL-3.0.
--
-- Ayudas de combate que solo muestran: nada aquí aprieta, elige objetivo ni
-- decide por el jugador (docs/ARQUITECTURA.md, reglas de Forever).
--   * Rotación (Rotacion.lua): la siguiente habilidad de la ayuda oficial de
--     Blizzard (C_AssistedCombat) y las que siguen, en un ícono compacto y
--     movible; opcionalmente, el botón de tu barra resaltado.
--   * Avisos de reacción (Reacciones.lua): Abrumar, Revancha, Ejecutar...,
--     con datos de tu personaje (C_Spell.IsSpellUsable y el brillo oficial).
--   * Barra de golpe (Golpe.lua): PLAYER_SWING, sin registro de combate.
--   * Medidor de daño (Medidor.lua, Ventana.lua): el top de tu grupo o banda
--     con C_DamageMeter, el medidor oficial del juego; los valores secretos
--     se muestran sin aritmética (barras y textos que los aceptan).
--   * Marca de misión (MarcaMision.lua): un ícono y un brillo suave en la
--     placa de nombre de quien te falta para una misión.
--   * La página "combate" (Pagina.lua), en Personaje.
-- Explicaciones con tope (más abajo): cada texto explicativo (el porqué de
-- la rotación, los avisos de reacción) sale a lo sumo 4 veces por personaje,
-- uno a la vez y nunca el mismo dos veces en 30 s; se callan para siempre con
-- su × o con clic derecho, y "Volver a mostrar" los enciende de nuevo.
-- Este archivo: ajustes, utilidades, los marcos movibles, eventos y comandos.
--
-- Contrato (global): AlfaCombate.AlternarMedidor(), AlfaCombate.Mover(),
-- AlfaCombate.Abrir().

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
M.N, M.K, M.L = N, K, L

local ID = "combate"
M.ID = ID
M.ICONO = "ic-nivel"

local type, pairs, ipairs, pcall, floor, max, tonumber, format = type, pairs, ipairs, pcall, math.floor, math.max, tonumber, string.format

M.AJUSTES = {
	-- 1.3.9: la página con todos sus ajustes a la vista (apagado: lo de todos
	-- los días y lo demás plegado bajo «Más ajustes»).
	paginaCompleta = false,
	-- Rotación
	rotacion = true,      -- el ícono con la siguiente habilidad
	-- La prioridad de Alfa antes que la ayuda de Blizzard (1.2.2: de fábrica;
	-- en combate Forever da la de Blizzard "secreta" y sin las que siguen ni
	-- el porqué). Apagado: la de Blizzard cuando el juego da una sugerencia
	-- legible; secreta o vacía (en combate), la de Alfa (Rotacion.lua).
	prioridadAlfa = true,
	despues = 2,          -- cuántas habilidades después (0 a 3)
	fuera = true,         -- también fuera de combate, con un enemigo elegido
	alfaFuera = 0.45,     -- opacidad fuera de combate
	tam = 52,             -- tamaño del ícono principal (1.3.0: hasta 96, de fábrica más grande)
	tamDespues = 0.7,     -- 1.3.0: el tamaño de las que siguen, en proporción al principal
	tecla = true,         -- la tecla sobre el ícono
	teclaGrande = true,   -- 1.3.0: la tecla grande, abajo y al centro del ícono
	nombre = false,       -- el nombre de la habilidad debajo
	porque = true,        -- la línea corta del porqué (con tope: unas pocas veces)
	barrido = true,       -- el barrido oscuro de la recarga sobre los íconos
	rama = "auto",        -- tu especialización para la prioridad de Alfa ("auto" o su clave)
	resaltar = true,      -- resaltar el botón de tu barra (el borde de Alfa)
	-- Avisos
	avisos = true,        -- avisos de reacción de tu clase
	avisosOtros = false,  -- también cuando el juego hace brillar otra habilidad tuya
	avisosSonido = true,
	avisosPorque = true,
	-- Golpe y panel
	golpe = true,
	golpeNumero = false,  -- los segundos junto a la barra de golpe
	panel = false,
	-- Misiones
	marcaMision = true,   -- marcar en su placa de nombre a quien te falta para una misión
	marcaMisionBrillo = true, -- y un brillo suave alrededor de su barra
	-- 1.3.0: ayudas de pelea
	corte = true,         -- aviso cuando tu objetivo lanza algo que puedes cortar (Corte.lua)
	corteFoco = true,     -- también tu foco
	corteSonido = true,
	corteSonidoSolo = false, -- 1.3.2: también yendo solo (de fábrica, solo en grupo o instancia)
	corteSonidoOculto = true, -- 1.3.3: en instancias, un sonido suave cuando el juego oculta el hechizo
	amenaza = true,       -- la barra de amenaza en grupo o con mascota (Amenaza.lua)
	amenazaPapel = "auto", -- auto | tanque | dano
	amenazaAviso = 80,    -- desde qué % avisa (si no eres tanque)
	amenazaSonido = true,
	-- 1.3.8 (pedido de Toxic): la tarjeta ya no sale sola tras cada pelea. Solo
	-- cambia a quien nunca tocó el ajuste (lo guardado a mano se respeta); la
	-- última pelea se sigue guardando para verla a pedido.
	resumen = false,      -- la tarjeta de tu pelea al terminar (Resumen.lua)
	resumenMin = 10,      -- segundos mínimos de pelea para mostrarla (en grupo o instancia)
	resumenMinSolo = 30,  -- 1.3.2: yendo solo, en el mundo
	recargas = true,      -- tus recargas largas en una barra discreta (Recargas.lua)
	recargasMin = 30,     -- desde cuántos segundos cuenta como larga (30, 60, 120)
	-- Medidor
	-- 1.3.7: cuándo sale la gráfica: "auto" (en grupo, banda o mazmorra; solo, al pelear),
	-- "siempre" o "apagado". Quien tenía la ventana abierta (medidor = true)
	-- pasa a "siempre" (o a "auto" si la tenía solo en grupo): M.ConvertirMedidor.
	medidorModo = "auto",
	medidor = false,      -- (hasta la 1.3.6) la ventana abierta; ya solo se lee para convertir
	medidorGrupo = false, -- (hasta la 1.3.6) solo en grupo; ídem
	filasBanda = 8,       -- 1.3.7: cuántas filas en banda (en grupo, siempre 5)
	filas = 10,           -- cuántos en el top de la página
	anunciar = 5,         -- cuántos se anuncian en el chat
	opacidad = 1,         -- opacidad de la ventana del medidor
	sesion = "actual",    -- actual | anterior | todo
	tipo = "dps",         -- dps | dano | curacion | cps
	-- 1.3.7: ayudas de jefe y de grupo
	salDeAhi = true,      -- «¡Sal de ahí!» si estás parado en algo que daña (SalDeAhi.lua), en instancias
	salDeAhiSonido = true,
	cuenta = true,        -- la cuenta para jalar, en grande (Cuenta.lua)
	jefes = true,         -- «Próximo X en ~15 s», aprendido pelea a pelea (Jefes.lua)
	efectos = false,      -- tus efectos a la vista: DoT, escudos, curas (Efectos.lua)
	efectosAviso = true,  -- y un aviso suave cuando uno se cae en combate
}

-- 1.3.7: el modo del medidor que vale ("auto" si lo guardado no es uno).
M.MODOS_MEDIDOR = { auto = true, siempre = true, apagado = true }
function M.ModoMedidor()
	local m = N.Get(ID, "medidorModo")
	return M.MODOS_MEDIDOR[m] and m or "auto"
end

-- Los textos de la fila del asistente (Alfa_Bienvenida/Pasos.lua los pide con AlfaCombate.Texto).
M.TEXTOS_ASISTENTE = { L["La gráfica de daño de tu grupo"], L["Sale sola en grupo, en banda y en mazmorras; si juegas solo, al pelear. Es pequeña y va abajo a la derecha."] }

function M.OpcionesModo()
	return { { valor = "auto", texto = L["Automático"] }, { valor = "siempre", texto = L["Siempre"] }, { valor = "apagado", texto = L["Apagado"] } }
end

-- 1.3.7: a quien tenía la ventana del medidor abierta se le respeta (se lee
-- lo guardado, sin número de migración): con «solo en grupo», "auto"; si no,
-- "siempre". Quien nunca la abrió (o la cerró: era lo de fábrica) queda en
-- "auto". Corre al entrar y solo cambia algo una vez (luego medidorModo ya
-- está guardado).
function M.ConvertirMedidor(db)
	db = db or (N.BaseAjustes and N.BaseAjustes())
	local s = type(db) == "table" and type(db.settings) == "table" and db.settings[ID]
	if type(s) ~= "table" or s.medidorModo ~= nil then return end
	if s.medidor == true then s.medidorModo = s.medidorGrupo == true and "auto" or "siempre" end
end

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------
function M.Opt(clave) return N.Get(ID, clave) end
function M.SetOpt(clave, v) N.Set(ID, clave, v) end

-- Un valor secreto (combate, mazmorras, encuentros) no se compara ni se
-- opera: solo se pasa a lo que lo acepta (StatusBar:SetValue, FontString:SetText).
-- Se pregunta antes de cualquier comparación (ni siquiera con nil).
function M.Secreto(v)
	if type(issecretvalue) ~= "function" then return false end
	return issecretvalue(v) and true or false
end

-- El valor tal cual, o nil si es secreto.
function M.Legible(v)
	if M.Secreto(v) then return nil end
	return v
end

-- Una llamada al cliente que no rompe nada si falla: -> todos sus resultados o nil.
local function devolver(ok, ...)
	if ok then return ... end
	return nil
end

function M.Llamar(fn, ...)
	if type(fn) ~= "function" then return nil end
	return devolver(pcall(fn, ...))
end

function M.EnCombate()
	if InCombatLockdown and InCombatLockdown() then return true end
	return M.Legible(UnitAffectingCombat and M.Llamar(UnitAffectingCombat, "player")) == true
end

-- 1.3.2: ¿en grupo o dentro de una instancia? (solo, en el mundo, las ayudas
-- de pelea suenan y salen menos).
function M.EnGrupo()
	if M.Legible(IsInGroup and M.Llamar(IsInGroup)) == true then return true end
	local dentro = M.Legible(M.Llamar(rawget(_G, "IsInInstance")))
	return dentro == true
end

-- 1.3.3: ¿dentro de una instancia (mazmorra, banda)?
function M.EnInstancia()
	return M.Legible(M.Llamar(rawget(_G, "IsInInstance"))) == true
end

-- Hay un enemigo elegido y vivo.
function M.HayEnemigo()
	if M.Legible(M.Llamar(UnitExists, "target")) ~= true then return false end
	local puede = M.Legible(M.Llamar(UnitCanAttack, "player", "target"))
	local muerto = M.Legible(M.Llamar(UnitIsDeadOrGhost or UnitIsDead, "target"))
	return puede == true and muerto ~= true
end

-- El nombre de un hechizo (del cliente, en su idioma) o nil.
function M.NombreHechizo(id)
	if type(id) ~= "number" then return nil end
	local n = C_Spell and C_Spell.GetSpellName and M.Llamar(C_Spell.GetSpellName, id)
	if not M.Secreto(n) and type(n) == "string" and n ~= "" then return n end
	n = M.Llamar(GetSpellInfo, id)
	if not M.Secreto(n) and type(n) == "string" and n ~= "" then return n end
	return nil
end

function M.IconoHechizo(id)
	return N.Cliente.IconoHechizo and N.Cliente.IconoHechizo(id) or nil
end

function M.Conoce(id)
	if type(id) ~= "number" then return false end
	return (N.Cliente.HechizoDelJugador and N.Cliente.HechizoDelJugador(id)) or (N.Cliente.ConoceHechizo and N.Cliente.ConoceHechizo(id)) or false
end

-- La clase del jugador ("WARRIOR"...).
function M.Clase()
	local _, c = M.Llamar(UnitClass, "player")
	c = M.Legible(c)
	return type(c) == "string" and c or nil
end

-- Una lista de nombres: "A, B y C".
function M.Juntar(lista)
	local n = #lista
	if n == 0 then return "" end
	if n == 1 then return lista[1] end
	return table.concat(lista, ", ", 1, n - 1) .. " " .. L["y"] .. " " .. lista[n]
end

-- 1.3.0: el barrido de recarga (un marco Cooldown del cliente, sin números)
-- sobre `region`; lo comparten la rotación, el corte y las recargas.
function M.CrearBarrido(padre, region)
	local ok, cd = pcall(CreateFrame, "Cooldown", nil, padre, "CooldownFrameTemplate")
	if not ok or type(cd) ~= "table" then ok, cd = pcall(CreateFrame, "Cooldown", nil, padre) end
	if not ok or type(cd) ~= "table" then return nil end
	cd:SetAllPoints(region or padre)
	pcall(cd.SetDrawEdge, cd, false)
	pcall(cd.SetDrawBling, cd, false)
	pcall(cd.SetHideCountdownNumbers, cd, true)
	pcall(cd.SetSwipeColor, cd, 0, 0, 0, 0.55)
	if cd.EnableMouse then cd:EnableMouse(false) end
	return cd
end

-- Una línea con lo que dice el aviso y, si se puede, a Lya enseñándolo
-- en «¿En qué te ayudo?» (se lee con rawget: Lya puede no estar).
function M.Ensenar(o)
	local Lya = rawget(_G, "AlfaLya")
	if type(Lya) == "table" and type(Lya.Ensenar) == "function" then
		o.modulo = o.modulo or ID
		pcall(Lya.Ensenar, o)
	end
end

function M.Sonar(kit, respaldo)
	if not (SOUNDKIT and N.Sonido) then return end
	pcall(N.Sonido, SOUNDKIT[kit] or respaldo, "SFX")
end

---------------------------------------------------------------------------
-- Explicaciones con tope: lo que se escribe en pantalla al pelear no se
-- repite. Cada texto (por su clave) sale a lo sumo LIMITE veces por personaje
-- y luego se calla; el jugador puede callarlo antes (su × o clic derecho).
-- Uno solo a la vez y nunca el mismo antes de PAUSA segundos.
-- Se guarda en AlfaNucleoCharDB.combate.textos = { vistas = {}, callados = {} }.
---------------------------------------------------------------------------
M.LIMITE_TEXTO = 4
M.PAUSA_TEXTO = 30

local ultimaVez = {}  -- clave -> cuándo salió (esta sesión)
local enPantalla      -- { clave, hasta }

local function textos()
	local d = N.DatosPersonaje(ID)
	if type(d.textos) ~= "table" then d.textos = {} end
	local t = d.textos
	if type(t.vistas) ~= "table" then t.vistas = {} end
	if type(t.callados) ~= "table" then t.callados = {} end
	return t
end

-- ¿Puede salir ahora este texto?
function M.TextoPuede(clave)
	if type(clave) ~= "string" then return false end
	local t = textos()
	if t.callados[clave] then return false end
	if (tonumber(t.vistas[clave]) or 0) >= M.LIMITE_TEXTO then return false end
	local ahora = GetTime()
	if ultimaVez[clave] and ahora - ultimaVez[clave] < M.PAUSA_TEXTO then return false end
	if enPantalla and enPantalla.hasta > ahora and enPantalla.clave ~= clave then return false end
	return true
end

-- Salió (cuenta una vez) y ocupa la pantalla `dur` segundos.
function M.TextoMostrado(clave, dur)
	local t = textos()
	t.vistas[clave] = (tonumber(t.vistas[clave]) or 0) + 1
	local ahora = GetTime()
	ultimaVez[clave] = ahora
	enPantalla = { clave = clave, hasta = ahora + (dur or 2.5) }
end

-- Se fue antes de tiempo: deja libre la pantalla.
function M.TextoFin(clave)
	if enPantalla and enPantalla.clave == clave then enPantalla = nil end
end

-- "No volver a mostrar".
function M.Callar(clave)
	if type(clave) ~= "string" then return end
	textos().callados[clave] = true
	M.TextoFin(clave)
	M.Avisar()
end

-- Cuántas explicaciones ya no salen (calladas o que llegaron al tope).
function M.TextosCallados()
	local t, n = textos(), 0
	local vistos = {}
	for k in pairs(t.callados) do vistos[k] = true n = n + 1 end
	for k, v in pairs(t.vistas) do
		if not vistos[k] and (tonumber(v) or 0) >= M.LIMITE_TEXTO then n = n + 1 end
	end
	return n
end

-- 1.4.9 (U68): «No volver a mostrar» como un enlace aparte de la × (la ×
-- solo cierra). Un botón de texto chico, sin caja: cabe en una línea de 18.
--   M.Enlace(padre, texto, alClic, ayuda) -> boton (boton.Texto, boton:Ancho())
function M.Enlace(padre, texto, alClic, ayuda)
	local b = CreateFrame("Button", nil, padre)
	b:RegisterForClicks("LeftButtonUp")
	b.Texto = K.Texto(b, "pequeno", "textoSuave")
	b.Texto:SetPoint("CENTER", b, "CENTER", 0, 0)
	K.Escribir(b.Texto, texto)
	function b:Ancho() return K.Ajustar(self.Texto) + 4 end
	b:SetSize(b:Ancho(), K.Tamano("pequeno") + 6)
	b:SetScript("OnClick", function(self, boton) K.Llamar(alClic, self, boton) end)
	b:SetScript("OnEnter", function(self) K.ColorTexto(self.Texto, "acento") end)
	b:SetScript("OnLeave", function(self) K.ColorTexto(self.Texto, "textoSuave") end)
	if ayuda then K.ConInfo(b, texto, ayuda) end
	return b
end

-- "Volver a mostrar las explicaciones".
function M.ReiniciarTextos()
	local d = N.DatosPersonaje(ID)
	d.textos = { vistas = {}, callados = {} }
	for k in pairs(ultimaVez) do ultimaVez[k] = nil end
	enPantalla = nil
	M.Avisar()
end

---------------------------------------------------------------------------
-- Marcos en pantalla: cuelgan de la capa de Alfa (se esconden con "Ocultar
-- Alfa"), no reciben el ratón (no estorban en combate) y se arrastran solo
-- con "Mover" y fuera de combate. Su lugar va en AlfaNucleoDB.combate.pos.
---------------------------------------------------------------------------
local marcos = {}
local desbloqueado = false

local function posiciones()
	local d = N.Datos(ID)
	d.pos = type(d.pos) == "table" and d.pos or {}
	return d.pos
end

-- 1.4.0 (42): cada personaje recuerda dónde dejó sus marcos (el medidor de
-- tu sacerdote abajo, el de tu guerrero arriba). Se guarda en el personaje
-- (AlfaNucleoCharDB.combate.pos) y también en la cuenta, que es el lugar con
-- el que empieza un personaje que nunca los movió.
local function propias()
	local d = N.DatosPersonaje(ID)
	d.pos = type(d.pos) == "table" and d.pos or {}
	return d.pos
end
local function lugarDe(clave)
	local p = propias()[clave]
	if p ~= nil then return p end
	return posiciones()[clave]
end
M.LugarDe = lugarDe

-- 1.3.6: si el jugador ya movió ese marco (su lugar guardado), o nil.
function M.Posicion(clave) return lugarDe(clave) end

local function colocar(f)
	local p = lugarDe(f.alfaClave)
	f:ClearAllPoints()
	if type(p) == "table" and type(p[1]) == "string" and type(p[3]) == "number"
		and (p[2] == nil or type(p[2]) == "string") and (p[4] == nil or type(p[4]) == "number") then
		f:SetPoint(p[1], UIParent, p[2] or p[1], p[3], p[4] or 0)
	else
		local d = f.alfaPunto
		f:SetPoint(d[1], UIParent, d[2], d[3], d[4])
	end
end

local function guardar(f)
	local a, _, b, x, y = f:GetPoint(1)
	if type(a) ~= "string" then return end
	local lugar = { a, b, floor(K.num(x, 0) + 0.5), floor(K.num(y, 0) + 0.5) }
	propias()[f.alfaClave] = lugar
	posiciones()[f.alfaClave] = { lugar[1], lugar[2], lugar[3], lugar[4] }
end

-- clave: la del lugar guardado; nombre: lo que dice al moverlo.
function M.Marco(clave, nombre, ancho, alto, punto)
	local f = CreateFrame("Frame", "AlfaCombate" .. clave, K.Raiz())
	f.alfaClave, f.alfaPunto = clave, punto
	f:SetSize(ancho, alto)
	f:SetFrameStrata("MEDIUM")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(false)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self) if desbloqueado and not InCombatLockdown() then self:StartMoving() end end)
	f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() guardar(self) end)
	-- Mientras se mueve: un velo de acento con su nombre encima.
	local g = CreateFrame("Frame", nil, f)
	g:SetAllPoints(f)
	g:SetFrameLevel(f:GetFrameLevel() + 30)
	g.caja = K.Caja(g, { fondo = "acento", alfaFondo = 0.16, borde = "acento", corte = K.CORTE.chico })
	g.Placa = CreateFrame("Frame", nil, g)
	g.Placa.caja = K.Caja(g.Placa, { fondo = "fondo", borde = "acento", alfaBorde = 0.6, corte = K.CORTE.chico })
	g.Placa:SetPoint("BOTTOM", g, "TOP", 0, 4)
	g.Texto = K.Texto(g.Placa, "pequeno", "texto")
	g.Texto:SetPoint("CENTER", g.Placa, "CENTER", 0, 0)
	K.Escribir(g.Texto, nombre)
	g.Placa:SetSize(K.Ajustar(g.Texto) + 16, 20)
	f.Guia = g
	-- Un marco que nace mientras se mueven los demás también se mueve.
	f:EnableMouse(desbloqueado)
	g:SetShown(desbloqueado)
	colocar(f)
	marcos[clave] = f
	return f
end

function M.Desbloqueado() return desbloqueado end

function M.Desbloquear(on)
	if on and InCombatLockdown() then
		-- 1.4.9 (U26): queda en espera y se abre al terminar la pelea.
		N.FueraDeCombate("combate.desbloquear", function() M.Desbloquear(true) end)
		N.Imprimir(L["Lo hago en cuanto termine la pelea."])
		return
	end
	desbloqueado = on and true or false
	for _, f in pairs(marcos) do
		f:EnableMouse(desbloqueado)
		f.Guia:SetShown(desbloqueado)
	end
	M.Refrescar()
end

-- 1.4.9 (U67): con «Deshacer» durante unos segundos (el lugar de antes de
-- cada marco, de la cuenta y del personaje). -> true si algo cambió
local DESHACER_SEG = 10
local function copiaPos(t)
	local out = {}
	for k, v in pairs(type(t) == "table" and t or {}) do
		out[k] = type(v) == "table" and { v[1], v[2], v[3], v[4] } or v
	end
	return out
end

function M.ReiniciarPosiciones(sinAviso)
	local d, dp = N.Datos(ID), N.DatosPersonaje(ID)
	local antes, antesP = copiaPos(d.pos), copiaPos(dp.pos)
	d.pos = {}
	dp.pos = {}
	for _, f in pairs(marcos) do colocar(f) end
	local habia = next(antes) ~= nil or next(antesP) ~= nil
	if sinAviso then return habia end
	if not habia then
		N.Imprimir(L["Tus marcos de combate volvieron a su lugar de siempre."])
		return false
	end
	M.deshacerPos = { antes = antes, antesP = antesP, hasta = GetTime() + DESHACER_SEG }
	local turno = M.deshacerPos
	local function deshacer()
		if M.deshacerPos ~= turno or GetTime() > turno.hasta then return end
		M.deshacerPos = nil
		N.Datos(ID).pos, N.DatosPersonaje(ID).pos = copiaPos(turno.antes), copiaPos(turno.antesP)
		for _, f in pairs(marcos) do colocar(f) end
		N.Imprimir(L["Tus marcos de combate volvieron a donde los tenías."])
	end
	M.DeshacerPosiciones = deshacer -- (para el banco)
	if K.Aviso then
		K.Aviso({ titulo = L["Volver a su lugar"], texto = L["Tus marcos de combate volvieron a su lugar de siempre."],
			icono = "ic-ajustes", duracion = DESHACER_SEG, pedido = true, lya = false, agrupar = false,
			accion = { texto = L["Deshacer"], alClic = deshacer } })
	else
		N.Imprimir(L["Tus marcos de combate volvieron a su lugar de siempre."])
	end
	return true
end

---------------------------------------------------------------------------
-- Refrescar: cada parte decide si se ve. La página se rehace si está abierta.
---------------------------------------------------------------------------
local PARTES = { "Rotacion", "Reacciones", "Golpe", "Panel", "Ventana", "MarcaMision", "Corte", "Amenaza", "Resumen", "Recargas",
	"SalDeAhi", "Cuenta", "Jefes", "Efectos", "BarrasPropias" } -- 1.3.7; BarrasPropias, 1.9.7

function M.Refrescar()
	for _, p in ipairs(PARTES) do
		local x = M[p]
		if x and x.Ver then K.Llamar(x.Ver) end
	end
	M.Avisar()
end

-- La página (Pagina.lua pone M.alCambiar).
function M.Avisar()
	if M.alCambiar then K.Llamar(M.alCambiar) end
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local function cada(fn) return function(...) K.Llamar(fn, ...) end end

-- 1.3.7: M.enPelea se sabe desde el primer momento (InCombatLockdown todavía
-- puede decir que no mientras corre PLAYER_REGEN_DISABLED): lo que recibe el
-- ratón (el medidor) lo suelta ya.
M.enPelea = false
N.Evento("PLAYER_REGEN_DISABLED", cada(function()
	M.enPelea = true
	if M.Ventana then M.Ventana.Pelea(true) end
	if desbloqueado then M.Desbloquear(false) end
	if M.Reacciones then M.Reacciones.EntrarCombate() end
	if M.Resumen then M.Resumen.Empieza() end
	M.Refrescar()
end))
N.Evento("PLAYER_REGEN_ENABLED", cada(function()
	M.enPelea = false
	if M.Ventana then M.Ventana.Pelea(false) end
	if M.Rotacion then M.Rotacion.PrepararBarras() end
	if M.Panel then M.Panel.Pedir() end
	if M.Resumen then M.Resumen.Termina() end
	if M.Rotacion and M.Rotacion.Presentar then M.Rotacion.Presentar() end
	M.Refrescar()
end))
N.Evento("PLAYER_TARGET_CHANGED", cada(function()
	if M.Prioridad then M.Prioridad.NuevoObjetivo() end
	if M.Rotacion then M.Rotacion.Ver() end
	if M.Corte then M.Corte.Revisar(true) end
	if M.Amenaza then M.Amenaza.Ver() end
end))
N.Evento("PLAYER_FOCUS_CHANGED", cada(function() if M.Corte then M.Corte.Revisar(true) end end))
-- 1.4.7 (O34): la barra es tu amenaza sobre tu objetivo: solo cuentan los
-- avisos de "player" y "target" (antes cada placa y cada compañero pedía repintar).
local AMENAZA_DE = { player = true, target = true }
for _, ev in ipairs({ "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE" }) do
	N.Evento(ev, function(_, unidad)
		if type(unidad) ~= "string" or N.Secreto(unidad) or not AMENAZA_DE[unidad] then return end
		if M.Amenaza then K.Llamar(M.Amenaza.Pedir) end
	end)
end
-- 1.4.8 (O35): SPELL_UPDATE_COOLDOWN lo escucha Recargas.lua solo mientras corre alguna.
-- 1.3.7: después de la animación de nivel del juego, escalonado (N.TrasNivel, Momentos.lua).
N.Evento("PLAYER_LEVEL_UP", (N.TrasNivel or function(_, f) return f end)("combate", cada(function()
	if M.Prioridad then M.Prioridad.Olvidar() end
	M.Avisar()
end)))
N.Evento("SPELLS_CHANGED", cada(function()
	if M.Prioridad then M.Prioridad.Olvidar() end
	if M.Rotacion then M.Rotacion.Olvidar() end
	if M.Reacciones then M.Reacciones.Preparar() end
	M.Avisar()
end))
for _, ev in ipairs({ "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_BINDINGS" }) do
	N.Evento(ev, cada(function() if M.Rotacion then M.Rotacion.OlvidarBarras() end end))
end
N.Evento("SPELL_UPDATE_USABLE", cada(function() if M.Reacciones then M.Reacciones.Revisar() end end))
N.Evento("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", cada(function(_, id)
	if M.Prioridad then M.Prioridad.Brillo(id, true) end
	if M.Reacciones then M.Reacciones.Brillo(id) end
end))
N.Evento("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", cada(function(_, id) if M.Prioridad then M.Prioridad.Brillo(id, false) end end))
N.Evento("PLAYER_SWING", cada(function(_, dur, tipo) if M.Golpe then M.Golpe.Golpe(dur, tipo) end end))
for _, ev in ipairs({ "GROUP_ROSTER_UPDATE", "GROUP_JOINED", "GROUP_LEFT" }) do
	N.Evento(ev, cada(function() if M.Ventana then M.Ventana.CambioDeGrupo() end M.Avisar() end))
end
-- 1.3.7: entrar o salir de una mazmorra también cambia si sale el medidor.
for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
	N.Evento(ev, cada(function() if M.Ventana then M.Ventana.CambioDeGrupo() end end))
end
N.Evento("DAMAGE_METER_COMBAT_SESSION_UPDATED", cada(function(_, tipo, id) if M.Medidor then M.Medidor.Actualizada(tipo, id) end end))
N.Evento("DAMAGE_METER_CURRENT_SESSION_UPDATED", cada(function() if M.Medidor then M.Medidor.Nueva() end end))
N.Evento("DAMAGE_METER_RESET", cada(function() if M.Medidor then M.Medidor.Borrada() end end))

N.Escuchar("SETTING_CHANGED", function(path)
	if path == "" or (type(path) == "string" and path:find("^" .. ID .. "%.")) then
		if path == ID .. ".rama" and M.Prioridad then M.Prioridad.Olvidar() end
		K.Llamar(M.Refrescar)
	end
end)

---------------------------------------------------------------------------
-- Una sola vez: los ajustes de combate que vivían en Builds pasan aquí
-- (solo los que el jugador había cambiado) y también el lugar de sus marcos.
---------------------------------------------------------------------------
local DE_BUILDS = {
	{ "sugerencia", "rotacion" }, { "sugerenciaFuera", "fuera" }, { "sugerenciaNombre", "nombre" },
	{ "resaltado", "resaltar" }, { "tamSugerencia", "tam" }, { "alertas", "avisos" },
	{ "alertasSonido", "avisosSonido" }, { "alertasPorque", "avisosPorque" }, { "golpe", "golpe" }, { "panel", "panel" },
}
local LUGARES_BUILDS = { Sugerencia = "Rotacion", Alerta = "Aviso", Golpe = "Golpe", Panel = "Panel" }

-- 1.3.2 (migración 4): el sonido del corte y el resumen cambian de fábrica
-- yendo solo. Quien ya los había tocado conserva lo suyo: con el sonido
-- prendido a mano, también suena solo; con su mínimo de pelea, el mismo solo.
function M.Migracion132(db)
	local s = type(db) == "table" and type(db.settings) == "table" and db.settings[ID]
	if type(s) ~= "table" then return end
	if s.corteSonido == true and s.corteSonidoSolo == nil then s.corteSonidoSolo = true end
	if type(s.resumenMin) == "number" and s.resumenMinSolo == nil then s.resumenMinSolo = s.resumenMin end
end
if N.Migracion then N.Migracion(4, M.Migracion132) end

local function migrar()
	local d = N.Datos(ID)
	if d.migradoBuilds then return end
	d.migradoBuilds = true
	for _, par in ipairs(DE_BUILDS) do
		local v = N.Ajuste("builds." .. par[1])
		if type(v) == "number" and par[2] == "tam" then
			N.Set(ID, "tam", math.max(32, math.min(64, floor(v))))
		elseif type(v) == "boolean" then
			N.Set(ID, par[2], v)
		end
	end
	-- Sus lugares (AlfaNucleoDB.builds.pos), sin tocar sus datos.
	local db = type(AlfaNucleoDB) == "table" and AlfaNucleoDB.builds
	local viejos = type(db) == "table" and db.pos
	if type(viejos) == "table" then
		local pos = posiciones()
		for viejo, nuevo in pairs(LUGARES_BUILDS) do
			local p = viejos[viejo]
			if type(p) == "table" and type(p[1]) == "string" and type(p[3]) == "number" and pos[nuevo] == nil then
				pos[nuevo] = { p[1], p[2], p[3], p[4] }
			end
		end
	end
end

N.AlConectar(function()
	K.Llamar(migrar)
	K.Llamar(M.ConvertirMedidor)
	-- 1.3.3: «Así se lee tu ayuda de rotación» ya no sale al entrar: la primera
	-- vez que abres Combate o al terminar tu primera pelea (Rotacion.lua).
	if M.Reacciones then M.Reacciones.Preparar() end
	if M.Rotacion then M.Rotacion.PrepararBarras() end
	M.Refrescar()
end)

---------------------------------------------------------------------------
-- Comandos: /alfa combate [mover | aviso | medidor], /alfa dps
---------------------------------------------------------------------------
local function comando(resto)
	local sub = type(resto) == "string" and resto:match("^%s*(%S+)") or nil
	sub = sub and sub:lower()
	if sub == "mover" then
		M.Desbloquear(not desbloqueado)
	elseif sub == "aviso" then
		if M.Reacciones then M.Reacciones.Probar() end
	elseif sub == "corte" then
		if M.Corte then M.Corte.Probar() end
	elseif sub == "pelea" or sub == "resumen" then
		if M.Resumen then M.Resumen.VerDeNuevo() end
	elseif sub == "caida" or sub == "caída" or sub == "muerte" then
		-- 1.4.2: lo que te tumbó la última vez (Caida.lua).
		if M.Caida then M.Caida.Ver(true) end
	elseif sub == "medidor" or sub == "dps" then
		if M.Ventana then M.Ventana.Alternar() end
	elseif sub then
		-- 1.4.2: una palabra que no es de aquí ya no abre la página callada: dice cuáles hay.
		N.Imprimir(format(L["«%s» no es algo de Combate. Prueba: %s."], sub, M.SUBCOMANDOS))
		N.Abrir(ID)
	else
		N.Abrir(ID)
	end
end
M.SUBCOMANDOS = "mover, aviso, corte, pelea, caida, medidor"
M.Comando = comando
N.Comando("combate", comando, L["abre Combate (también: mover, aviso, corte, pelea, caida, medidor)"])
N.Comando("dps", function() if M.Ventana then M.Ventana.Alternar() end end, L["abre o cierra el medidor de daño"])

-- Para otros módulos (Hoy, el menú): lo mínimo, sin tocar nada por dentro.
AlfaCombate = {
	AlternarMedidor = function() if M.Ventana then M.Ventana.Alternar() end end,
	Mover = function() M.Desbloquear(not desbloqueado) end,
	Abrir = function() N.Abrir(ID) end,
	VentanaMedidor = function() return M.Ventana and M.Ventana.Marco() end,
	-- 1.3.7: para el menú de Alfa y el asistente.
	MedidorAbierto = function() return M.Ventana and M.Ventana.Abierta() or false end,
	ModoMedidor = function() return M.ModoMedidor() end,
	SetModoMedidor = function(m) if M.MODOS_MEDIDOR[m] then M.SetOpt("medidorModo", m) end end,
	Texto = function(k) return L[k] end,
	-- 1.3.0
	UltimaPelea = function() return M.Resumen and M.Resumen.Ultima() end,
	-- 1.4.2: lo que te tumbó la última vez (Caida.lua).
	UltimaCaida = function() return M.Caida and M.Caida.Ultima() end,
	Recargas = function() return M.Recargas and M.Recargas.Activas() end,
	-- 1.3.8: el medidor para el Escritorio de Alfa (sin abrir la ventana): las
	-- filas tal cual (lo secreto se pasa a SetText/SetValue, nunca se suma).
	LeerMedidor = function(sesion, tipo, filas) return M.Medidor and M.Medidor.Leer(sesion or "actual", tipo or "dps", filas or 8) end,
	NumeroMedidor = function(v) return M.Medidor and M.Medidor.Numero(v) end,
	-- 1.4.3 (1): lo de combate, curación y mazmorras que solo se prueba en el
	-- juego de verdad, para «Confirma en el juego» (/alfa confirmar).
	Confirmar = function() return M.Confirmar() end,
	ColorClase = function(clase) return M.Medidor and M.Medidor.Color(clase) end,
}

---------------------------------------------------------------------------
-- 1.4.3 (1): «Confirma en el juego» de Combate, Curación y Mazmorras: lo que
-- el banco no puede probar (el medidor de verdad, los botones seguros, los
-- valores secretos de una mazmorra). Cada cosa: { id, area, titulo, texto,
-- comoProbar } (texto y comoProbar son lo mismo: los pasos y «Funciona si:»),
-- ya traducidos. AlfaCombate.Confirmar() la da a Alfa_Rutas/Confirmar.lua.
---------------------------------------------------------------------------
M.CONFIRMAR = {
	{ id = "combate.medidor", titulo = "El medidor con sus tipos nuevos",
		texto = "1. En un grupo, pelea y abre el medidor (/alfa dps).\n2. Gira la rueda del ratón sobre él.\nFunciona si: pasa por Daño recibido, Daño evitable, Cortes y Limpiezas con números de tu grupo." },
	{ id = "combate.caida", titulo = "«¿Qué me tumbó?»",
		texto = "1. Cae en una pelea (un jefe, un élite o caer de muy alto).\nFunciona si: al poco sale «Lo que te tumbó» con el golpe final, lo que más te pegó y cuánto se podía evitar, sin cortarse." },
	{ id = "curacion.revivir", titulo = "«Faltan por revivir»",
		texto = "1. Con una clase que revive, termina una pelea en grupo con alguien caído junto a su cuerpo.\n2. Toca «Revivir a …».\nFunciona si: lanzas tu hechizo sobre él; quien ya soltó su espíritu no tiene botón." },
	{ id = "mazmorras.intentos", titulo = "Los intentos contra un jefe",
		texto = "1. Caigan ante un jefe de mazmorra y vuelvan a intentarlo.\nFunciona si: sale «Cayeron ante …» con lo que más importa, y al vencerlo «¡Vencieron a … al intento 2!»." },
	{ id = "combate.cuidar", titulo = "«¡Va por tu curandero!»",
		texto = "1. Tanquea en grupo y deja que un enemigo vaya por quien cura.\nFunciona si: en el centro sale «¡Va por …!» y se va solo; dentro de mazmorras puede no salir si el juego oculta el dato." },
	{ id = "mazmorras.marcas", titulo = "Calavera y cruz",
		texto = "1. Tanqueando o dirigiendo un grupo, apunta a un jefe de mazmorra fuera de combate.\n2. Toca «Calavera» y luego, con otro enemigo, «Cruz».\nFunciona si: el juego les pone la marca a cada uno, sin el error de acción bloqueada." },
	{ id = "curacion.mana", titulo = "Poco maná del curandero",
		texto = "1. En grupo, termina una pelea con el curandero bajo el 30 % de maná.\nFunciona si: sale «… tiene poco maná» una sola vez." },
	{ id = "curacion.apoyo", titulo = "Tu hechizo de apoyo antes de pelear",
		texto = "1. Con Entereza, Marca de lo Salvaje o Intelecto Arcano, únete a un grupo donde a alguien le falte.\n2. Toca el botón del aviso.\nFunciona si: se lo das con un clic, sin errores." },
	{ id = "mazmorras.resumen", titulo = "El resumen al terminar la mazmorra",
		texto = "1. Termina una mazmorra completa.\nFunciona si: la tarjeta dice tu tiempo, tus caídas, al intento en que cayó cada jefe difícil, quién hizo más daño y curación, y tu botín." },
	{ id = "combate.jefe", titulo = "Tu pelea contra tu mejor ante un jefe",
		texto = "1. Prende el resumen de cada pelea en Combate.\n2. Vence dos veces al mismo jefe.\nFunciona si: la segunda vez la tarjeta dice «Contra tu mejor ante este jefe»." },
}
local AREA = { combate = "Combate", curacion = "Curación", mazmorras = "Mazmorras" }

function M.Confirmar()
	local out = {}
	for _, c in ipairs(M.CONFIRMAR) do
		local area = AREA[c.id:match("^(%a+)")] or "Combate"
		local t = L[c.texto]
		out[#out + 1] = { id = c.id, area = L[area], titulo = L[c.titulo], texto = t, comoProbar = t }
	end
	return out
end
