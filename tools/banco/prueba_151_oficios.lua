-- Prueba de la 1.5.1 (equipo C): recursos, profesiones y la Enciclopedia.
--
-- De la auditoría de la 1.5.0 (cada caso falla con el código de antes):
--   1  «Subir Minería»: lo verde (el cobre a 70 de Minería) no sumaba nada en las
--      zonas con estaño, aunque el aviso dice «Lo verde cuenta la mitad», y el
--      motivo decía «Filón de estaño sale a veces en lugar de Filón de cobre» (falso).
--   2  «Llévame»: lo contado antes de que cargaran los datos de Alfa se quedaba
--      guardado: las zonas que completan esos datos no salían hasta /reload.
--   3  «Guíame» de la Enciclopedia: un enemigo cercano con 0,3 % le ganaba a uno
--      con 40 % (solo contaba el camino); ahora camino + lo que tarda en caer, y el
--      menú dice la probabilidad.
--   4  Guías de oficio: si armarla fallaba, «Preparando tu guía…» se quedaba para
--      siempre; y no se rehacía al subir la habilidad (las notas se congelaban).
--   5  «Siguiente de mi guía» en la ventana de oficios del juego: marca la receta
--      del paso vivo (nunca fabrica), bajo las pestañas de la ventana.
--   7  Minimapa: lo recolectado hace poco seguía tenue mientras estabas quieto.
--   a-e Enciclopedia: «Guía abierta» sin abrirla, la guía de zona de la otra
--      facción, misiones que empieza un objeto, el reloj de nombres sin fin y la
--      cola frenada por una tarea que espera.
PRUEBA_AREA("1.5.1 oficios")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local AD = AlfaDatos
local Rc = NS_OF("Alfa_Recoleccion")
local R, Ll, Su = Rc.R, Rc.Llevar, Rc.Subir
local Ru = NS_OF("Alfa_Rutas")
local Of = Ru.OficiosGuia
local Co = NS_OF("Alfa_Comercio")
local E = NS_OF("Alfa_Enciclopedia")

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e, 0) end
end

---------------------------------------------------------------------------
-- 1. Subir Minería: lo verde cuenta la mitad y no es «en lugar de»
---------------------------------------------------------------------------
PASO("1: lo verde de Subir cuenta la mitad y no se dice «en lugar de»", function()
  local estano, cobre = Ll.Puntos("tin_vein"), Ll.Puntos("copper_vein")
  local esp = Rc.ESPERADO_ALFA and Rc.ESPERADO_ALFA.tin_vein or {}
  local ZONA
  for mapa, n in pairs(estano) do
    if (cobre[mapa] or 0) > 0 and (esp[mapa] or 0) > 0 and Ll.FactorFaccion(mapa, "A") > 0.1 then
      if not ZONA or mapa < ZONA then ZONA = mapa end
    end
  end
  REVISA(ZONA ~= nil, "no hay zona con estaño y cobre para probar")
  if not ZONA then return end
  local function efectivo(op)
    for _, z in ipairs(Ll.Zonas(op)) do if z.mapa == ZONA then return z.efectivo or 0, z end end
    return 0
  end
  local base = { nivel = 20, faccion = "A", actual = 1, pos = false }
  local solo = efectivo({ claves = { "tin_vein" }, anfitriones = {}, nivel = 20, faccion = "A", actual = 1, pos = false })
  local conVerde = efectivo({ claves = { "tin_vein" }, anfitriones = {}, verdes = { "copper_vein" }, nivel = 20, faccion = "A", actual = 1, pos = false })
  REVISA(conVerde > solo, ("el cobre verde no suma en una zona con estaño (%s): %.2f con y %.2f sin"):format(ZONA, conVerde, solo))
  local _ = base
  -- Lo que arma «Subir Minería» con 70 de Minería (estaño naranja, cobre verde).
  local z, op
  con(R, { Habilidad = function(t) return t == "mineria" and 70 or nil end }, function()
    z, op = Su.Mejor("mineria")
  end)
  REVISA(type(op) == "table", "Subir Minería no encontró zona: " .. tostring(op))
  if type(op) ~= "table" then return end
  local tieneCobre = false
  for _, c in ipairs(op.verdes or {}) do if c == "copper_vein" then tieneCobre = true end end
  REVISA(tieneCobre, "el cobre (verde a 70) no va como lo verde de Subir")
  REVISA(#(op.anfitriones or {}) == 0, "lo verde sigue yendo como «anfitrión» de un raro: " .. table.concat(op.anfitriones or {}, ", "))
  local motivo = Ll.Motivo(z, op) or ""
  REVISA(not motivo:find("en lugar de", 1, true), "el motivo dice que sale «en lugar de» sin ser un raro: " .. motivo)
  -- La plata sí sale en lugar del estaño o el cobre: eso se sigue diciendo.
  local pd = Ll.Pedido("silver_vein")
  local zonas = Ll.Zonas({ claves = pd.claves, anfitriones = pd.anfitriones, nivel = 30, faccion = "A", actual = 1, pos = false })
  local conAnf
  for _, x in ipairs(zonas) do if (x.anfitrion or 0) > 0 then conAnf = x break end end
  if conAnf then
    local m = Ll.Motivo(conAnf, pd) or ""
    REVISA(m:find("en lugar de", 1, true), "la plata ya no dice que sale en lugar del estaño o el cobre: " .. m)
  end
end)

---------------------------------------------------------------------------
-- 2. Lo contado sin los datos de Alfa se vuelve a contar cuando cargan
---------------------------------------------------------------------------
PASO("2: las zonas de los datos de Alfa llegan sin /reload", function()
  local hierro = Rc.GRUPOS[Rc.porClave.iron_deposit]
  local oid = hierro.ids[1]
  local ZONA
  for _, mapa in ipairs({ 1438, 1429, 1426, 1433, 1439 }) do
    local hay = false
    for _, i in ipairs(hierro.ids) do if Rc.ZONAS_ALFA[i] and Rc.ZONAS_ALFA[i][mapa] then hay = true end end
    if not hay and Ll.ZONAS[mapa] then ZONA = mapa break end
  end
  REVISA(ZONA ~= nil, "no hay zona sin hierro para probar")
  if not ZONA then return end
  local pts = {}
  for k = 1, 6 do pts[k] = { map = ZONA, x = 30 + k * 5, y = 40 + k * 3, r = 0 } end
  Ll.OlvidarCompletas()
  -- Primero, con los datos sin cargar (nadie abrió aún el mapa ni la Enciclopedia).
  con(AD, { Listo = function() return false end }, function()
    local t = Ll.Puntos("iron_deposit")
    REVISA((t[ZONA] or 0) == 0, "sin los datos ya había puntos en la zona de prueba")
  end)
  -- Luego los datos cargan (otro módulo): sin /reload, la zona entra.
  local n
  con(AD, { Listo = function() return true end, Lugares = function(ref) return ref == -oid and pts or {} end }, function()
    n = Ll.Puntos("iron_deposit")[ZONA] or 0
  end)
  REVISA(n == 6, "la zona de los datos de Alfa no llegó al cargar los datos (sigue lo contado antes): " .. tostring(n))
  Ll.OlvidarCompletas()
end)

---------------------------------------------------------------------------
-- 3. «Guíame»: camino + lo que tarda en caer
---------------------------------------------------------------------------
PASO("3: un 40 % un poco más lejos le gana a un 0,3 % cercano", function()
  local Lk, B = E and E.Lk, E and E.Base
  if not (Lk and B) then REVISA(false, "sin la Enciclopedia") return end
  local ID = 990001
  local item = { id = ID, sources = {
    { type = "drop", npc = 991, chance = 0.3 },
    { type = "drop", npc = 992, chance = 40 },
  } }
  local npcs = {
    [991] = { id = 991, spawns = { { map = 1429, x = 50, y = 50, t = 30 } } },
    [992] = { id = 992, spawns = { { map = 1429, x = 60, y = 60, t = 120 } } },
  }
  local lista, ops
  con(B, { Item = function(id) return id == ID and item or nil end, Npc = function(id) return npcs[id] end }, function()
    con(Lk, { Nearest = function(spawns) return spawns and spawns[1], spawns and spawns[1] and spawns[1].t end }, function()
      con(E, { Aqui = function() return { map = 1429, x = 40, y = 40 } end }, function()
        Lk.ResetSources()
        lista = Lk.Sources("item", ID)
        if E.F and E.F.OpcionesGuiar then ops = E.F.OpcionesGuiar(lista) end
      end)
    end)
  end)
  Lk.ResetSources()
  local mejor = Lk.BestSource(lista)
  REVISA(mejor and mejor.src and mejor.src.npc == 992,
    "«Guíame» manda al 0,3 % cercano en vez del 40 %: " .. tostring(mejor and mejor.src and mejor.src.npc))
  REVISA(ops and #ops == 2, "el menú de «Guíame» no ofrece las dos fuentes: " .. tostring(ops and #ops))
  REVISA(ops and ops[1] and ops[1].texto:find("40", 1, true), "la opción no dice su probabilidad: " .. tostring(ops and ops[1] and ops[1].texto))
  -- El menú solo sale si hay que elegir de verdad: aquí el 40 % gana con holgura (directo).
  local F = E.F
  REVISA(F.ValeMenu and not F.ValeMenu(ops), "sale el menú aunque una fuente gana con holgura")
  local function op(tipo, pct, score) return { fila = { type = tipo, chance = pct, score = score } } end
  REVISA(F.ValeMenu and F.ValeMenu({ op("drop", 30, 400), op("drop", 25, 500) }), "dos botines parecidos no ofrecen elegir")
  REVISA(F.ValeMenu and not F.ValeMenu({ op("vendor", nil, 60), op("vendor", nil, 90) }), "dos comerciantes abren el menú en vez de ir directo")
end)

---------------------------------------------------------------------------
-- 4. Guías de oficio: reintentar si falla y rehacerse al subir
---------------------------------------------------------------------------
local HAB = {}
C_SkillInfo = C_SkillInfo or {}
local skillReal = C_SkillInfo.GetSkillLineInfoByID
C_SkillInfo.GetSkillLineInfoByID = function(id)
  local h = HAB[id]
  if not h then return skillReal and skillReal(id) or nil end
  return { rank = h[1], maxRank = h[2], isHeader = false }
end

PASO("4a: si armar la guía falla, no se queda en «Preparando…»", function()
  local G = AlfaGuia
  local id = Of.Id(171) -- Alquimia
  HAB[171] = { 20, 75 }
  local veces, armarReal = 0, Of.Armar
  Of.Armar = function() veces = veces + 1 return nil, "error" end
  N.Emitir("ALFA_GUIA", id)
  TIEMPO(1)
  Of.Armar = function(...) veces = veces + 1 return armarReal(...) end
  N.Emitir("ALFA_GUIA", id)
  TIEMPO(8)
  Of.Armar = armarReal
  REVISA(veces >= 2, "tras fallar una vez no se volvió a intentar armar la guía: " .. veces .. " vez")
  local f = G and G.Ficha and G.Ficha(id)
  local paso1 = G and G.Titulo and G.Titulo(id)
  REVISA(f ~= nil, "la guía de Alquimia no quedó registrada " .. tostring(paso1))
end)

PASO("4b: la guía activa se rehace al subir 10 puntos (fuera de combate)", function()
  local G = AlfaGuia
  local id = Of.Id(164) -- Herrería
  HAB[164] = { 10, 75 }
  REVISA(Of.Abrir(164), "no se abrió la guía de Herrería")
  local a = G.Actual()
  REVISA(a and a.id == id, "la guía de Herrería no quedó activa")
  local veces, armarReal = 0, Of.Armar
  Of.Armar = function(...) veces = veces + 1 return armarReal(...) end
  HAB[164] = { 14, 75 }
  FIRE_EVENT("SKILL_LINES_CHANGED")
  TIEMPO(2)
  local conCuatro = veces
  HAB[164] = { 22, 75 }
  FIRE_EVENT("SKILL_LINES_CHANGED")
  TIEMPO(2) ESPERA_FONDO() -- (1.7.2: se rehace en el fondo)
  Of.Armar = armarReal
  REVISA(conCuatro == 0, "se rehízo con solo 4 puntos más (sin cruzar un «hasta N»)")
  REVISA(veces >= 1, "la guía no se rehízo al subir 12 puntos: sus notas siguen con tu habilidad de antes")
  local b = G.Actual()
  REVISA(b and b.id == id, "al rehacerla se perdió la guía activa")
end)

---------------------------------------------------------------------------
-- 5. «Siguiente de mi guía» en la ventana de oficios del juego
---------------------------------------------------------------------------
PASO("5: «Siguiente de mi guía» marca la receta del paso vivo, sin fabricar", function()
  local Sg = Co.SiguienteGuia
  if not Sg then REVISA(false, "no existe «Siguiente de mi guía» (Alfa_Comercio/SiguienteGuia.lua)") return end
  -- La receta viva sale del paso de la guía activa.
  local G = AlfaGuia
  local falso = { id = Of.Id(164), pasos = { { titulo = "Haz Brazales de cobre hasta 25",
    objetivos = { { tipo = "fabricar", hechizo = 2663, objeto = 2853, oficio = 164 } } } }, total = 1 }
  local rv
  con(G, { Actual = function() return falso end, PasoVivo = function() return 1 end }, function()
    rv = Of.RecetaViva(164)
  end)
  REVISA(rv and rv.spell == 2663, "la receta del paso vivo no sale de la guía: " .. tostring(rv and rv.spell))
  -- La ventana del juego abierta con Herrería.
  local f = rawget(_G, "ProfessionsFrame") or CreateFrame("Frame", "ProfessionsFrame", UIParent)
  f:SetSize(600, 500)
  f:ClearAllPoints()
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
  f:Show()
  C_TradeSkillUI = C_TradeSkillUI or {}
  local abiertas, fabricadas = {}, 0
  local real = { base = C_TradeSkillUI.GetBaseProfessionInfo, open = C_TradeSkillUI.OpenRecipe, craft = C_TradeSkillUI.CraftRecipe }
  C_TradeSkillUI.GetBaseProfessionInfo = function() return { professionID = 164, professionName = "Herrería", skillLevel = 10 } end
  -- (el juego responde con OPEN_RECIPE_RESPONSE, al momento, solo si la marcó)
  local responde = true
  C_TradeSkillUI.OpenRecipe = function(id)
    abiertas[#abiertas + 1] = id
    if responde then FIRE_EVENT("OPEN_RECIPE_RESPONSE", id, 164, 164) end
  end
  local PU = rawget(_G, "ProfessionsUtil")
  local puUsado = false
  ProfessionsUtil = { OpenProfessionFrameToRecipe = function() puUsado = true return true end }
  C_TradeSkillUI.CraftRecipe = function() fabricadas = fabricadas + 1 end
  local AR = AlfaRuta
  local rvReal = AR.RecetaOficioViva
  AR.RecetaOficioViva = function(linea) return linea == 164 and { linea = 164, spell = 2663, item = 2853, titulo = "Haz Brazales de cobre hasta 25" } or nil end
  local ok, e = pcall(function()
    FIRE_EVENT("TRADE_SKILL_SHOW")
    TIEMPO(1)
    local p = Sg.Placa()
    REVISA(p and p:IsShown(), "no sale la placa con la receta de tu guía al abrir la ventana de oficios")
    if p and p.GetTop and f.GetBottom then
      REVISA((p:GetTop() or 0) <= (f:GetBottom() or 0) + 0.5, "la placa no va bajo la ventana del juego")
    end
    local si = Sg.Marcar()
    REVISA(si and abiertas[1] == 2663, "no se marcó la receta del paso vivo en la lista del juego: " .. tostring(abiertas[1]))
    REVISA(fabricadas == 0, "Alfa fabricó algo por su cuenta")
    -- Si el juego no la marcó (sin respuesta), no se da por hecha ni se toca su ventana.
    responde = false
    local okN, motivoN = Sg.Marcar()
    responde = true
    REVISA(not okN and motivoN == "lista", "dio por marcada una receta que el juego no marcó: " .. tostring(okN) .. " " .. tostring(motivoN))
    REVISA(not puUsado, "Alfa cambió la pestaña de la ventana del juego (ProfessionsUtil) desde su código")
    -- En combate no se toca nada.
    local antes = #abiertas
    local ic = InCombatLockdown
    InCombatLockdown = function() return true end
    local okC, motivo = Sg.Marcar()
    InCombatLockdown = ic
    REVISA(not okC and motivo == "combate" and #abiertas == antes, "en combate se marcó la receta")
    FIRE_EVENT("TRADE_SKILL_CLOSE")
    REVISA(not p or not p:IsShown(), "la placa se queda al cerrar la ventana de oficios")
  end)
  AR.RecetaOficioViva = rvReal
  ProfessionsUtil = PU
  C_TradeSkillUI.GetBaseProfessionInfo, C_TradeSkillUI.OpenRecipe, C_TradeSkillUI.CraftRecipe = real.base, real.open, real.craft
  f:Hide()
  REVISA(ok, tostring(e))
end)

---------------------------------------------------------------------------
-- 7. Minimapa: lo tenue de «hace poco» se revisa aunque estés quieto
---------------------------------------------------------------------------
PASO("7: el minimapa se revisa con el tiempo aunque no te muevas", function()
  local Mini = Rc.Mini
  if not (Mini and Mini.Dibujar and N.Pines) then REVISA(false, "falta el minimapa de Recolección") return end
  R.CargarBase(true)
  local Cl = N.Cliente
  local function mundo(mapa, x, y) if type(mapa) == "number" then return mapa, (y or 0) * 40, (x or 0) * 40 end end
  local reloj = 1000000
  local timeReal = time
  local hubo
  R.OlvidarLimites() R.OlvidarIndices()
  local ok, e = pcall(con, Cl, { MapaAMundo = mundo, PosicionJugador = function() return 1429, 2400, 1600 end }, function()
    time = function() return reloj end
    Mini.Dibujar(true)
    REVISA(Mini.Dibujar(false) == false, "el minimapa se redibuja sin que nada cambie")
    reloj = reloj + 45
    hubo = Mini.Dibujar(false)
  end)
  time = timeReal
  R.OlvidarLimites() R.OlvidarIndices()
  REVISA(ok, tostring(e))
  REVISA(hubo == true, "quieto, el minimapa nunca vuelve a mirar lo recolectado hace poco (sigue tenue)")
end)

---------------------------------------------------------------------------
-- a-e. Enciclopedia
---------------------------------------------------------------------------
PASO("a: «Guía abierta» solo si de veras se abrió", function()
  local F = E.F
  local G = AlfaGuia
  local ok, msg
  con(G, { Abrir = function() return nil, "pestanas" end, AbrirPestana = function() return nil, "pestanas" end }, function()
    ok, msg = F.AbrirGuia("alfa-guia/prueba")
  end)
  REVISA(not ok, "dijo «Guía abierta» sin lugar para otra pestaña: " .. tostring(msg))
  local activada
  con(G, { Abrir = function(id) activada = id return 3 end }, function()
    ok = F.AbrirGuia("alfa-guia/prueba")
  end)
  REVISA(ok and activada == "alfa-guia/prueba", "la guía no se abrió activa")
end)

PASO("b: la guía de una zona es de tu facción", function()
  local F = E.F
  local G = AlfaGuia
  local pedido
  local lista = {
    { id = "alfa-guia/h", zona = 1413, desde = 10, hasta = 20, faccion = "Horde" },
    { id = "alfa-guia/a", zona = 1413, desde = 10, hasta = 20, faccion = "Alliance" },
  }
  local id
  con(G, { Lista = function(filtro)
    pedido = filtro
    if type(filtro) == "table" and filtro.paraMi then return { lista[2] } end
    return lista
  end }, function()
    con(E, { MiNivel = function() return 15 end }, function() id = F.GuiaDeZona(1413) end)
  end)
  REVISA(type(pedido) == "table" and pedido.paraMi, "pide todas las guías, también las de la otra facción")
  REVISA(id == "alfa-guia/a", "abre una guía que no es para ti: " .. tostring(id))
  -- Y lee desde/hasta (los niveles que traen las fichas).
  local cerca
  con(G, { Lista = function() return {
    { id = "alfa-guia/lejos", zona = 1413, desde = 40, hasta = 50 },
    { id = "alfa-guia/cerca", zona = 1413, desde = 12, hasta = 18 },
  } end }, function()
    con(E, { MiNivel = function() return 15 end }, function() cerca = F.GuiaDeZona(1413) end)
  end)
  REVISA(cerca == "alfa-guia/cerca", "no elige la guía de tu nivel (no lee desde/hasta): " .. tostring(cerca))
end)

PASO("c: una misión que empieza un objeto del mundo tiene lugar", function()
  local Lk, B = E.Lk, E.Base
  local q = { id = 990002, start = { npc = {}, object = { 9901 } } }
  local lista
  con(B, { Quest = function(id) return id == 990002 and q or nil end,
    Object = function(id) return id == 9901 and { id = 9901, spawns = { { map = 1429, x = 30, y = 30 } } } or nil end }, function()
    Lk.ResetSources()
    lista = Lk.Sources("quest", 990002)
  end)
  Lk.ResetSources()
  REVISA(lista and #lista == 1 and lista[1].map == 1429, "la misión que empieza un objeto no dice dónde: " .. tostring(lista and #lista))
end)

PASO("d: con la Enciclopedia cerrada, el reloj de nombres no sigue sin trabajo", function()
  local Nm = E.Nombres
  local function up(fn, nombre)
    for k = 1, 60 do
      local n, v = debug.getupvalue(fn, k)
      if not n then return nil end
      if n == nombre then return v end
    end
  end
  local programar = Nm and Nm.Empezar and up(Nm.Empezar, "programar")
  local tick = programar and up(programar, "tick")
  REVISA(programar and tick, "no encontré el reloj de nombres")
  if not (programar and tick) then return end
  local V = E.V
  local vis = V and V.Visible
  if V then V.Visible = function() return false end end
  local veces = 0
  local after = C_Timer.After
  C_Timer.After = function(seg, fn) if fn == tick then veces = veces + 1 end return after(seg, fn) end
  -- (un nombre que llegó con la ventana cerrada arma el reloj una vez)
  local ok, e = pcall(function()
    programar(1)
    RUN_TIMERS(8)
  end)
  C_Timer.After = after
  if V then V.Visible = vis end
  REVISA(ok, tostring(e))
  REVISA(veces <= 1, "con la ventana cerrada y sin trabajo, el reloj de nombres se rearmó " .. veces .. " veces")
end)

PASO("e: una tarea que espera no frena las demás", function()
  local corrio = false
  local espera = 0
  E.Tarea("prueba151.espera", function() espera = espera + 1 if espera > 50 then return true end return "espera" end, nil, true)
  E.Tarea("prueba151.otra", function() corrio = true return true end)
  RUN_TIMERS(3)
  REVISA(corrio, "la tarea de atrás no corrió: la que espera frenó toda la cola (" .. espera .. " vueltas)")
  RUN_TIMERS(60)
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

C_SkillInfo.GetSkillLineInfoByID = skillReal
PRUEBA_FIN()
