-- Prueba de la 1.5.1: corrida de bugs de varios módulos y mejoras visuales del Kit (equipo E).
--
-- De una auditoría del código (cada paso falla con el código de antes:
-- python -I tools/falla_antes.py prueba_151_bugs_visual.lua):
--   1  Recompensas: una pieza que puedes usar pero no es mejora dejaba la lista
--      «a medias» (N.Equipo.EsMejora da false sin cuánto): ni se tomaba la mejor
--      (qol.rewardAutoPick) ni salía el aro. Aquí con el EsMejora de verdad.
--   2  Tu ficha: la recarga del salero salía siempre «lista» (un «x and f()» que
--      dejaba solo el primer valor de C_Container.GetItemCooldown).
--   3  Lya en «Cuando la llame» seguía diciendo los avisos de Alfa.
--   4  Mazmorras: si quien da la misión no tenía lugar y no se sabía dónde
--      estás, otro PNJ con lugar no lo reemplazaba («Prepárame» sin la misión).
--   5  Equipo: con el nivel secreto (mazmorras) contaba nivel 1 (un guerrero
--      de 40 «no podía» llevar dos armas).
-- Y lo visual: colores de Curación del Kit (daltonismo y estilo), la barra del
-- Clásico con daltonismo, la opacidad de lo que va sobre el mundo (K.OPACIDAD),
-- Lya quieta con «Menos movimiento» y el título largo de una página.
PRUEBA_AREA("1.5.1 bugs y visual (equipo E)")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local MC = NS_OF("Alfa_Comodidades")
local MI = NS_OF("Alfa_Inicio")
local MLy = NS_OF("Alfa_Lya")
local Mz = NS_OF("Alfa_Mazmorras")
local MB = NS_OF("Alfa_Builds")
local MCu = NS_OF("Alfa_Curacion")

local function cerca(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.01 end
local function mismoColor(r, g, b, token)
  local tr, tg, tb = K.Color(token)
  return cerca(r, tr) and cerca(g, tg) and cerca(b, tb)
end

---------------------------------------------------------------------------
-- 1. La mejor recompensa con una pieza usable que no es mejora
---------------------------------------------------------------------------
PASO("1. recompensas: una pieza usable que no es mejora no deja la lista a medias", function()
  local Rc = MC.Recompensas
  local E = N.Equipo
  REVISA(Rc and Rc.Leer and E and E.EsMejora, "falta Recompensas.lua o N.Equipo") if not (Rc and E) then return end
  -- El juicio, como lo da Puntaje.lua: 100 se puede usar pero pierde (delta < 0),
  -- 101 es mejora. EsMejora es el de verdad (lee E.Comparar).
  local JUICIO = {
    ["item:100"] = { usable = true, ahora = true, delta = -3, pct = -9, ranura = 5, puntos = 30, viejo = 33 },
    ["item:101"] = { usable = true, ahora = true, delta = 6, pct = 18, ranura = 5, puntos = 39, viejo = 33 },
    ["item:102"] = { usable = true, ahora = true, delta = -1, pct = -3, ranura = 7, puntos = 20, viejo = 21 },
  }
  local opciones = { 100, 101 }
  local tomada
  local juego = {
    GetNumQuestChoices = function() return #opciones end,
    GetQuestItemInfo = function(_, i) return "Pieza", 134400, 1, 2, true, opciones[i] end,
    GetQuestItemLink = function(_, i) return opciones[i] and ("item:" .. opciones[i]) or nil end,
    GetQuestID = function() return 777 end,
    GetQuestMoneyToGet = function() return 0 end,
    GetQuestReward = function(i) tomada = i end,
  }
  local precioReal = C_Item.GetItemInfo
  C_Item.GetItemInfo = function(x)
    local id = tonumber(tostring(x):match("(%d+)"))
    return "Pieza", "item:" .. tostring(id), 2, 20, 1, "Armadura", "Tela", 1, "INVTYPE_CHEST", 134400, id == 100 and 900 or 50
  end
  CON(_G, juego, function()
    CON(E, { Comparar = function(l) return JUICIO[l] end, Activo = function() return true end }, function()
      local lista, completa = Rc.Leer(false)
      REVISA(#lista == 2, "no leyó las dos recompensas")
      REVISA(completa, "una pieza usable que no es mejora dejó la lista «a medias»")
      REVISA(lista[1] and lista[1].delta == -3, "no anotó cuánto pierde la que no es mejora: " .. tostring(lista[1] and lista[1].delta))
      -- Sin ninguna mejora: va por la que más vale.
      opciones = { 100, 102 }
      lista, completa = Rc.Leer(false)
      REVISA(completa, "sin mejoras (las dos usables) la lista quedó «a medias»")
      local orden, por = Rc.Ordenar(lista)
      REVISA(orden[1] == 1 and por == "value", "sin mejoras no va primero la que más vale")
      -- De punta a punta: al entregar con «Tomar la mejor recompensa» se toma la mejora.
      opciones = { 100, 101 }
      N.PonerAjuste("qol.rewardAutoPick", true)
      Rc.AlCompletar()
      RUN_TIMERS(5)
      N.PonerAjuste("qol.rewardAutoPick", nil)
      REVISA(tomada == 2, "con «Tomar la mejor recompensa» no tomó la mejora (tomó " .. tostring(tomada) .. ")")
    end)
  end)
  C_Item.GetItemInfo = precioReal
end)

---------------------------------------------------------------------------
-- 2. La recarga del salero en tu ficha
---------------------------------------------------------------------------
PASO("2. tu ficha: la recarga de un objeto (el salero) no sale «lista» si no lo está", function()
  local Fi = MI.Ficha
  REVISA(Fi and Fi.Recargas, "falta Ficha.lua") if not (Fi and Fi.Recargas) then return end
  local ahora = GetTime()
  CON(_G, { IsPlayerSpell = function() return false end }, function()
    CON(C_Item, { GetItemCount = function(id) return id == 15846 and 1 or 0 end,
      GetItemNameByID = function(id) return id == 15846 and "Salero" or nil end }, function()
      CON(C_Container, { GetItemCooldown = function(id) if id == 15846 then return ahora - 600, 3600, 1 end return 0, 0, 1 end }, function()
        local out = Fi.Recargas()
        local sal
        for _, r in ipairs(out) do if r.nombre == "Salero" then sal = r end end
        REVISA(sal, "el salero no salió en las recargas")
        REVISA(sal and sal.listo and sal.listo > 0, "el salero sale «listo» con 50 minutos de recarga")
      end)
    end)
  end)
end)

---------------------------------------------------------------------------
-- 3. Lya en «Cuando la llame»
---------------------------------------------------------------------------
PASO("3. Lya en «Cuando la llame» no dice los avisos de Alfa", function()
  local Ce = MLy.Cerebro
  REVISA(Ce and K.AvisoPorLya, "falta el cerebro de Lya") if not (Ce and K.AvisoPorLya) then return end
  local antes = N.Get("lya", "frecuencia")
  N.Set("lya", "frecuencia", "muchos")
  TIEMPO(1)
  -- (que Lya sí los diga con otro nivel: si no, la prueba no probaría nada)
  local dijo = K.AvisoPorLya({ titulo = "Prueba 151", texto = "uno con Lya a la vista", importante = true })
  REVISA(dijo == true, "con Lya en «Acompáñame» no dijo el aviso (la prueba no puede probar nada)")
  N.Set("lya", "frecuencia", "llamada")
  REVISA(Ce.SoloSiLaLlamas(), "no quedó en «Cuando la llame»")
  REVISA(K.AvisoPorLya({ titulo = "Prueba 151", texto = "uno de Alfa, sin pedir" }) == false, "en «Cuando la llame» Lya dijo un aviso de Alfa")
  REVISA(K.AvisoPorLya({ titulo = "Prueba 151", texto = "uno de un clic en Alfa", pedido = true }) == false,
    "en «Cuando la llame» Lya dijo el aviso de un clic en Alfa (eso no es llamarla)")
  N.Set("lya", "frecuencia", antes)
end)

---------------------------------------------------------------------------
-- 4. Quien da una misión de mazmorra: uno con lugar le gana a uno sin lugar
---------------------------------------------------------------------------
PASO("4. mazmorras: la misión entra con el PNJ que sí tiene lugar", function()
  local D = Mz.D
  REVISA(D and D.Misiones and D.MapaDe, "falta Mazmorras/Datos.lua") if not D then return end
  local KEY = "deadmines"
  local mapa = D.MapaDe(KEY)
  REVISA(mapa, "no hay mapa para las Minas de la Muerte") if not mapa then return end
  local AD = {
    Cargar = function() return true end, Listo = function() return true end,
    Mazmorra = function(m) if m == mapa then return { misiones = { 9151 } } end end,
    Mision = function(q) if q == 9151 then return { inicio = { 111, 222 }, fin = { 222 }, nivel = 20, min = 15 } end end,
    Mundo = function() return {} end,
    Lugares = function(ref) if ref == 222 then return { { c = 0, map = 1436, x = 0.4, y = 0.6 } } end return {} end,
    Nombre = function(tipo, id) return tipo .. ":" .. tostring(id) end,
  }
  CON(_G, { AlfaDatos = AD }, function()
    CON(D, { Aqui = function() return nil end }, function()
      D.OlvidarCaches()
      local q = D.Mision(KEY, 9151)
      REVISA(q and q.start and q.start.map == 1436, "quien da la misión quedó sin lugar (el primero, sin lugar, no se reemplazó): "
        .. tostring(q and q.start and q.start.id))
      REVISA(q and q.finish and q.finish.map == 1436, "quien recibe la misión quedó sin lugar")
    end)
  end)
  D.OlvidarCaches()
end)

---------------------------------------------------------------------------
-- 5. El nivel secreto en mazmorras
---------------------------------------------------------------------------
PASO("5. equipo: con el nivel secreto no cuenta nivel 1", function()
  local E = MB.Equipo
  REVISA(E and E.PuedeDosArmas, "falta Builds/Equipo.lua") if not E then return end
  local nivel = 40
  CON(_G, { CanDualWield = CON_NADA, UnitClass = function() return "Guerrero", "WARRIOR", 1 end,
    UnitLevel = function() return nivel end }, function()
    REVISA(E.PuedeDosArmas() == true, "un guerrero de 40 no puede llevar dos armas (fuera de la mazmorra)")
    nivel = SECRETO(40)
    REVISA(E.PuedeDosArmas() == true, "con el nivel secreto (en la mazmorra) el guerrero de 40 «no puede» llevar dos armas")
  end)
end)

---------------------------------------------------------------------------
-- 6 y 9. Los colores y la opacidad de Curación, del Kit
---------------------------------------------------------------------------
PASO("6. curación: el maná con peligro, aviso e info del Kit (y el daltonismo)", function()
  local M = MCu
  REVISA(M and M.Mana and M.Mana.Refrescar, "falta Curacion/Mana.lua") if not (M and M.Mana) then return end
  if not M.ancla and M.Iniciar then M.Iniciar() RUN_TIMERS(2) end
  local poder = { party1 = 20, party2 = 50, party3 = 90 }
  local juego = {
    IsInGroup = function() return true end, IsInRaid = function() return false end,
    GetNumGroupMembers = function() return 4 end,
    UnitExists = function(u) return u == "player" or poder[u] ~= nil end,
    UnitGroupRolesAssigned = function(u) return poder[u] and "HEALER" or "DAMAGER" end,
    UnitName = function(u) return u == "player" and "Lobato" or ("Cura" .. tostring(u):sub(-1)) end,
    UnitIsUnit = function(a, b) return a == b end,
    UnitPower = function(u) return poder[u] or 100 end,
    UnitPowerMax = function() return 100 end,
    InCombatLockdown = function() return false end,
  }
  N.PonerAjuste("nucleo.daltonico", true)
  K.EnsuciarPaleta() K.Repintar()
  CON(_G, juego, function()
    local antesActivo, antesMana = N.Get("curacion", "activo"), N.Get("curacion", "mana")
    N.Set("curacion", "activo", true) N.Set("curacion", "mana", true)
    M.Mana.Sucia()
    M.Mana.Refrescar()
    local marco = rawget(_G, "AlfaCuracionMana")
    REVISA(marco and marco.filas, "no se armó el cuadro de maná")
    if marco and marco.filas then
      local esperado = { "peligro", "aviso", "info" }
      for i = 1, 3 do
        local fs = marco.filas[i] and marco.filas[i].valor
        local r, g, b
        if fs then r, g, b = fs:GetTextColor() end
        REVISA(r and mismoColor(r, g, b, esperado[i]), ("la fila %d de maná no usa el «%s» del Kit (%s, %s, %s)"):format(i, esperado[i], tostring(r), tostring(g), tostring(b)))
      end
      local r, g, b, a = marco.fondo:GetVertexColor()
      REVISA(mismoColor(r, g, b, "fondo") and cerca(a, K.OPACIDAD and K.OPACIDAD.hud), "el fondo del cuadro de maná no es el del Kit con K.OPACIDAD.hud")
    end
    N.Set("curacion", "activo", antesActivo) N.Set("curacion", "mana", antesMana)
  end)
  N.PonerAjuste("nucleo.daltonico", nil)
  K.EnsuciarPaleta() K.Repintar()
end)

PASO("6. el Clásico con daltonismo: la barra de avance no es el verde fijo", function()
  local Pi = K.Piel
  REVISA(Pi and Pi.JuegoEstado, "falta Kit/Piel.lua") if not (Pi and Pi.JuegoEstado) then return end
  local antes = N.Ajuste("ui.skin")
  K.SetEstilo("clasico")
  N.PonerAjuste("nucleo.daltonico", true)
  K.EnsuciarPaleta()
  local b = CreateFrame("StatusBar", nil, UIParent)
  b:SetSize(120, 12)
  b.Bg = b:CreateTexture(nil, "BACKGROUND")
  -- (el banco da una textura nueva en cada GetStatusBarTexture: aquí una sola, como el juego)
  local lleno = b:CreateTexture(nil, "ARTWORK")
  rawset(b, "GetStatusBarTexture", function() return lleno end)
  local dibujo = Pi.JuegoEstado(b)
  local r, g, bl = b:GetStatusBarTexture():GetVertexColor()
  REVISA(dibujo ~= false, "el Clásico no dibujó su barra")
  REVISA(not (cerca(r, 0) and cerca(g, 0.8) and cerca(bl, 0)), "con daltonismo la barra del Clásico sigue en el verde fijo")
  local er, eg, eb = K.Color("exito")
  REVISA(mismoColor(r, g, bl, "exito"), ("con daltonismo la barra del Clásico no usa el «bien» del Kit (%s, %s, %s; el Kit: %s, %s, %s)"):format(
    tostring(r), tostring(g), tostring(bl), tostring(er), tostring(eg), tostring(eb)))
  N.PonerAjuste("nucleo.daltonico", nil)
  N.PonerAjuste("ui.skin", antes)
  K.EnsuciarPaleta() K.Repintar()
end)

PASO("9. K.OPACIDAD: un solo número para lo que va sobre el mundo", function()
  REVISA(type(K.OPACIDAD) == "table" and type(K.OPACIDAD.hud) == "number" and type(K.OPACIDAD.tarjeta) == "number",
    "falta K.OPACIDAD = { hud, tarjeta } en Kit/Tokens.lua")
end)

---------------------------------------------------------------------------
-- 7. Lya con «Menos movimiento»
---------------------------------------------------------------------------
PASO("7. Lya con «Menos movimiento»: la pose sí, el brinco no", function()
  local UI = MLy.UI
  local f = UI and UI.Frame and UI.Frame()
  REVISA(f and f.Salto, "no está la loba") if not (f and f.Salto) then return end
  if not f:IsShown() then f:Show() end
  -- (el banco no reproduce animaciones: se anota quién las arranca)
  local brinca = 0
  local jugar = rawget(f.Salto, "Play")
  rawset(f.Salto, "Play", function() brinca = brinca + 1 end)
  UI.Saltar()
  REVISA(brinca == 1, "sin «Menos movimiento» Lya no brinca (la prueba no puede probar nada)")
  N.PonerAjuste("ui.reduceMotion", true)
  brinca = 0
  UI.Saltar()
  REVISA(brinca == 0, "con «Menos movimiento» Lya brinca")
  N.PonerAjuste("ui.reduceMotion", nil)
  rawset(f.Salto, "Play", jugar)
end)

---------------------------------------------------------------------------
-- 10. El título largo de una página (alemán, francés)
---------------------------------------------------------------------------
PASO("10. un título largo no se sale de la cabecera ni tapa el «?»", function()
  local Ar = K.Armazon
  REVISA(Ar and Ar.Ventana, "falta Kit/Armazon.lua") if not (Ar and Ar.Ventana) then return end
  local f = Ar.Ventana("AlfaPrueba151Titulo", { top = true, lateral = true, title = "", scalePath = "ui.menuScale" })
  f:Show()
  Ar.IconoPagina(f, "route")
  local function revisar(titulo, debeCaber)
    Ar.Titulo(f, titulo, "Lo que sigue en tu camino.")
    TIEMPO_CORTO(0.1)
    local t, cabeza = f.Title, f.PageHead
    local izq, der = t:GetLeft(), cabeza:GetRight()
    local ancho = t:GetStringWidth()
    REVISA(izq and der and ancho, "no se pudo medir el título") if not (izq and der and ancho) then return end
    local hueco = Ar.LUGAR_AYUDA or 34
    REVISA(izq + ancho <= der - hueco + 1, ("el título «%s» se sale o tapa el «?» (%d de %d)"):format(titulo, math.floor(izq + ancho), math.floor(der - hueco)))
    if debeCaber ~= nil then REVISA((f.psTituloCabe and true or false) == debeCaber, "«" .. titulo .. "» " .. (debeCaber and "debía caber" or "debía cortarse")) end
  end
  revisar("Rutas", true)
  REVISA(f.psTituloRol == "pagina", "un título corto bajó de tamaño")
  revisar(string.rep("Charakterbogen und Ausrüstungsvergleich ", 2))
  revisar(string.rep("Herausforderungen ", 12), false)
  f:Hide()
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
