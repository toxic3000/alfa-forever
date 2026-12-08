-- Prueba de la 1.4.5: optimización (mejoras 15 y 16 de docs/PLAN-1.4.4.md).
--
-- 15. Entrar más rápido: al entrar, el rastreador se pintaba seis veces en el
--     primer segundo (al mostrarse, otra vez en el acto, a cada aviso de la
--     ventana del motor, al cambiar el tema del bando...). Aquí se entra «a
--     tiempo real» (los temporizadores esperan su hora, como en el juego) y se
--     cuenta cuántas veces se pinta y lo que cuesta.
-- 16. Menos basura por minuto: la flecha (cada cuadro) y el rastreador (cada
--     segundo) mientras caminas hacia un punto. La basura de los marcos
--     simulados del banco (SetPoint, GetStringWidth... que en el juego son de
--     C y no dejan basura de Lua) se mide aparte y no cuenta.
--
-- Todo es código propio de Alfa (Rastreador, la flecha propia, el reloj y los
-- momentos): nada nuevo en el motor (tools/parches.py). Números de antes y
-- después: docs/notas-1.4.5/opt.md.
PRUEBA_AREA("1.4.5 optimización")

local TOPE_PINTADAS = 3      -- veces que se pinta el rastreador en 10 s de entrada (1.4.4: 10; hoy 2)
-- 1.5.9 (banco): antes un solo tope de 60 KB para el minuto, que juntaba caminar (~24 KB) con rehacer el plan del viaje
-- (Seguir.lua, cada 30 s y 50 yd: 28-38 KB cada vez). En ese minuto cae UN plan (al siguiente, dos: ~85 KB), y lo que
-- cuesta cambia 4 KB con solo agregar cinco funciones vacías al banco (dónde caen las cosas en la memoria): 58 u 62 KB.
-- Ahora cada cosa con su tope, y cuántos planes: caminar no se esconde tras el plan ni el plan tras caminar.
local TOPE_FLECHA_KB = 30    -- basura de Alfa por minuto en la flecha caminando, sin rehacer el plan (1.4.4: 382 KB; hoy ~24)
local TOPE_PLAN_KB, TOPE_PLANES = 45, 2 -- cada vez que se rehace el plan (hoy 28-38), y cuántas por minuto
local TOPE_EVITAR_KB = 2     -- basura de Alfa por minuto al mirar si hay una ventana debajo (1.4.4: 150 KB; hoy 0)
local TOPE_LATIDO_KB = 8     -- basura de Alfa por minuto en la línea de la flecha del rastreador caminando (hoy ~6 KB: textos nuevos)
local TOPE_MOMENTOS_KB = 4   -- basura por minuto de la cola de momentos esperando (1.4.4: 49 KB; hoy 0)

local reloj = PERFIL_RELOJ or os.clock

-- La basura de los marcos simulados (el banco) se cuenta aparte.
local bancoKB, hondo = 0, 0
do
  local mt = getmetatable(UIParent)
  local nombre, Frame = debug.getupvalue(mt and mt.__index, 1)
  if nombre == "Frame" and type(Frame) == "table" then
    local function cerrar(m0, ...) hondo = 0 bancoKB = bancoKB + (collectgarbage("count") - m0) return ... end
    for k, f in pairs(Frame) do
      if type(f) == "function" then
        Frame[k] = function(...)
          if hondo > 0 then return f(...) end
          hondo = 1
          return cerrar(collectgarbage("count"), f(...))
        end
      end
    end
  else
    print("NOTA: no encontré los marcos del banco; la basura del banco cuenta como de Alfa")
  end
end
-- -> basura de Alfa (KB), del banco (KB), ms
local function medir(fn)
  collectgarbage("collect"); collectgarbage("stop")
  bancoKB, hondo = 0, 0
  local m0, t0 = collectgarbage("count"), reloj()
  fn()
  local total, ms = collectgarbage("count") - m0, (reloj() - t0) * 1000
  collectgarbage("restart")
  return total - bancoKB, bancoKB, ms
end

-- El rastreador, espiado desde antes de entrar.
local Mr = NS_OF("Alfa_Rutas")
local Rs = Mr and Mr.Rastreador
local pintadas, pintarMs = 0, 0
if Rs and Rs.Pintar then
  local pintar = Rs.Pintar
  Rs.Pintar = function(...)
    pintadas = pintadas + 1
    local t0 = reloj()
    pintar(...)
    pintarMs = pintarMs + (reloj() - t0) * 1000
  end
end

-- Entrar a tiempo real: cada temporizador del juego espera su hora y el reloj
-- de Alfa corre al paso (no todo de golpe como RUN_TIMERS).
local A, N = Alfa, AlfaNucleo
local cola, timerBanco = {}, C_Timer
local function agenda(s, fn, cada, veces)
  local t = { fn = fn, at = NOW + math.max(0, tonumber(s) or 0), cada = cada, veces = veces }
  t.Cancel = function(self) self.cancelled = true end
  t.IsCancelled = function(self) return self.cancelled == true end
  cola[#cola + 1] = t
  return t
end
local timerReal = {
  After = function(s, fn) agenda(s, fn) end,
  NewTimer = function(s, fn) return agenda(s, fn) end,
  NewTicker = function(s, fn, n) return agenda(s, fn, math.max(0.01, tonumber(s) or 0), n) end,
}
local function aTiempoReal(seg, paso)
  local R = N.Reloj
  BANCO_RELOJ_REAL = true
  local fin = NOW + seg
  while NOW < fin do
    NOW = NOW + paso
    local tocan = {}
    for i = #cola, 1, -1 do
      local t = cola[i]
      if t.cancelled then table.remove(cola, i)
      elseif t.at <= NOW then tocan[#tocan + 1] = t table.remove(cola, i) end
    end
    table.sort(tocan, function(a, b) return a.at < b.at end)
    for _, t in ipairs(tocan) do
      local ok, e = pcall(t.fn, t)
      if not ok then NOTE("temporizador", e) end
      if t.cada and not t.cancelled then
        t.veces = t.veces and t.veces - 1
        if not t.veces or t.veces > 0 then t.at = NOW + t.cada cola[#cola + 1] = t end
      end
    end
    if R and R.marco then FIRE(R.marco, "OnUpdate", paso) end
  end
  BANCO_RELOJ_REAL = nil
end

local entrarMs
PASO("15: al entrar, el rastreador se pinta pocas veces", function()
  Alfa.Hidden = function() return false end
  C_Timer = timerReal
  BANCO_MOMENTOS = true -- la carga y su calma, como en el juego (N.Cargando)
  local t0 = reloj()
  FIRE_EVENT("PLAYER_LOGIN")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  -- Lo que el juego manda al entrar, en tandas (el diario y las bolsas llegan varias veces).
  for i = 1, 4 do
    aTiempoReal(0.25, 0.05)
    FIRE_EVENT("QUEST_LOG_UPDATE")
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    if i == 2 then FIRE_EVENT("PLAYER_LEVEL_CHANGED") end
  end
  aTiempoReal(9, 0.05)
  entrarMs = (reloj() - t0) * 1000
  C_Timer = timerBanco
  BANCO_MOMENTOS = nil
  -- Lo de PRUEBA_ENTRAR después de entrar (sin intro, sin bienvenida, Lya a la vista).
  local intro = rawget(_G, "AlfaIntro")
  if intro and intro:IsShown() then intro:Hide() end
  local B = rawget(_G, "AlfaBienvenida")
  if type(B) == "table" and B.Pendiente then B.Pendiente = function() return false end end
  local bv = rawget(_G, "AlfaBienvenidaVentana")
  if bv and bv.Hide then bv:Hide() end
  local Ly = NS_OF("Alfa_Lya")
  if Ly and Ly.UI and Ly.UI.Aplicar then Ly.UI.Aplicar() end
  RUN_TIMERS(5)
  print(("ENTRAR (10 s a tiempo real): %.1f ms; el rastreador se pintó %d veces (%.1f ms; tope %d)"):format(entrarMs, pintadas, pintarMs, TOPE_PINTADAS))
  REVISA(Rs and Rs.Visible and Rs.Visible(), "el rastreador no quedó a la vista al entrar")
  REVISA(pintadas >= 1, "el rastreador nunca se pintó al entrar")
  REVISA(pintadas <= TOPE_PINTADAS, ("al entrar el rastreador se pintó %d veces (tope %d)"):format(pintadas, TOPE_PINTADAS))
end)

PASO("15: lo que cambia justo al entrar sí se ve (el pintado se junta, no se pierde)", function()
  -- Un paso que cambia: el rastreador lo pinta en la siguiente tanda.
  local antes = pintadas
  A.Fire("ALFA_GUIA_AVANCE") -- (puente 1.5.0: el aviso del motor propio; antes STEP_UPDATED)
  RUN_TIMERS(2)
  REVISA(pintadas > antes, "un cambio del paso después de entrar ya no repinta el rastreador")
  antes = pintadas
  -- Un cambio de tema (bando) también.
  local K = N.Kit
  if K and K.Repintar then
    K.Repintar()
    RUN_TIMERS(2)
    REVISA(pintadas > antes, "un cambio de tema ya no repinta el rastreador")
  end
end)

-- Caminar hacia un punto: la flecha en «viaje», la posición cambia en cada cuadro.
local Nav = A.Nav
local Cp = A.Compat
local yo = { 1, 0, 0 }
local mapaReal, posReal = Cp.MapToWorld, Cp.GetPlayerWorldPosition
local function caminar(on)
  if on then
    Cp.MapToWorld = function(_, x, y) return 1, x * 40, y * 40 end
    Cp.GetPlayerWorldPosition = function() return yo[1], yo[2], yo[3] end
    yo[2], yo[3] = 50 * 40 - 900, 40 * 40 - 300
    Nav.SetTarget(1411, 50, 40, "Punto de la prueba")
  else
    Cp.MapToWorld, Cp.GetPlayerWorldPosition = mapaReal, posReal
    if Nav.ClearTarget then Nav.ClearTarget() end
  end
end
local function cuadro(dt)
  NOW = NOW + dt
  yo[2] = yo[2] + 0.12 yo[3] = yo[3] + 0.04 -- unas 7 yardas por segundo
end

PASO("16: la flecha caminando un minuto deja poca basura", function()
  local flecha = rawget(_G, "AlfaNavArrow")
  REVISA(flecha ~= nil, "no hay flecha")
  if not flecha then return end
  caminar(true)
  -- (su OnUpdate directo: el FIRE del banco hace su propia basura)
  local alCuadro = rawget(flecha, "_scripts").OnUpdate
  for _ = 1, 10 do cuadro(1 / 60) alCuadro(flecha, 1 / 60) end
  -- (1.5.0, Senderos: como en el juego, la flecha ya tiene su primer camino al echar a andar:
  -- el paquete del continente y la primera búsqueda corren con el reloj del juego. Lo que se
  -- mide abajo es caminar un minuto, no leer el mapa a pie por primera vez.)
  local Vj = AlfaNucleo and AlfaNucleo.Viaje
  local VP = Vj and Vj._p
  if VP and Vj.Camino and Vj.MundoDestino then
    VP.sincrono = true -- (la búsqueda de una vez, sin los relojes del banco)
    local c, wx, wy = Vj.MundoDestino()
    local pc, px, py = VP.Mundo(nil)
    if c and pc == c then Vj.Camino(pc, px, py, wx, wy) end
    for _ = 1, 5 do cuadro(1 / 60) alCuadro(flecha, 1 / 60) end
    VP.sincrono = nil
  end
  local modo = Nav.arrow and Nav.arrow.GetMode and Nav.arrow.GetMode()
  REVISA(modo == "travel", "la flecha no está guiando (modo " .. tostring(modo) .. ")")
  local V = AlfaNucleo and AlfaNucleo.Viaje
  local m0 = V and V.SenderosMedidas and V.SenderosMedidas()
  local b0, f0 = m0 and m0.buscadas or 0, m0 and (m0.fallos or 0) or 0
  local planes, planKB, planPeor = 0, 0, 0
  local kb, banco, ms = medir(function()
    local Sv = VP and VP.S
    for _ = 1, 3600 do
      local plan, antes, antesBanco = Sv and Sv.planEn, collectgarbage("count"), bancoKB
      cuadro(1 / 60) alCuadro(flecha, 1 / 60)
      if Sv and Sv.planEn ~= plan then
        local d = (collectgarbage("count") - antes) - (bancoKB - antesBanco)
        planes, planKB, planPeor = planes + 1, planKB + d, math.max(planPeor, d)
      end
    end
  end)
  kb = kb - planKB
  if m0 then print(("SENDEROS en el minuto: %d búsquedas, %d sin camino, fuente %s, paquete %s"):format(
    m0.buscadas - b0, (m0.fallos or 0) - f0, tostring(V.FuenteCamino()), tostring(V.SenderosListos(1)))) end
  print(("FLECHA 1 min caminando (3600 cuadros): Alfa %.0f KB (tope %d), banco %.0f KB, %.1f ms"):format(kb, TOPE_FLECHA_KB, banco, ms))
  print(("PLAN rehecho %d veces en el minuto: la peor %.0f KB (tope %d)"):format(planes, planPeor, TOPE_PLAN_KB))
  REVISA(planes <= TOPE_PLANES, ("en un minuto caminando el plan se rehizo %d veces (tope %d)"):format(planes, TOPE_PLANES))
  REVISA(planPeor <= TOPE_PLAN_KB, ("rehacer el plan dejó %.0f KB de basura (tope %d)"):format(planPeor, TOPE_PLAN_KB))
  REVISA(kb <= TOPE_FLECHA_KB, ("la flecha dejó %.0f KB de basura en un minuto (tope %d)"):format(kb, TOPE_FLECHA_KB))
  -- Lo de mirar si hay una ventana debajo (cuatro veces por segundo).
  local Ar = Nav.arrow
  if Ar and Ar.EvitarVentanas then
    kb, banco = medir(function() for _ = 1, 240 do Ar.EvitarVentanas() end end)
    print(("VENTANA DEBAJO 1 min (240 vistazos): Alfa %.1f KB (tope %d), banco %.0f KB"):format(kb, TOPE_EVITAR_KB, banco))
    REVISA(kb <= TOPE_EVITAR_KB, ("mirar las ventanas debajo de la flecha dejó %.1f KB en un minuto (tope %d)"):format(kb, TOPE_EVITAR_KB))
  end
  -- La distancia sigue cambiando en pantalla.
  REVISA(Ar.GetMode() == "travel", "la flecha dejó de guiar mientras caminabas")
end)

PASO("16: la flecha sigue subiendo sobre una ventana de Alfa", function()
  local Ar = Nav.arrow
  local flecha = rawget(_G, "AlfaNavArrow")
  if not (Ar and Ar.Encima and flecha) then return end
  local v = CreateFrame("Frame", "AlfaPruebaOptVentana", UIParent)
  v:SetFrameStrata("HIGH")
  v:SetAllPoints(UIParent)
  v:Show()
  local Nu = N.Kit
  local lista = Nu and Nu.VENTANAS
  if type(lista) == "table" then lista[#lista + 1] = v end
  Ar.EvitarVentanas()
  local nombre, capa = Ar.Encima()
  REVISA(nombre ~= nil and capa == "DIALOG", ("con una ventana de Alfa debajo, la flecha no subió (encima %s, capa %s)"):format(tostring(nombre), tostring(capa)))
  v:Hide()
  Ar.EvitarVentanas()
  nombre, capa = Ar.Encima()
  REVISA(nombre == nil and capa == "MEDIUM", ("sin la ventana, la flecha no volvió a su capa (encima %s, capa %s)"):format(tostring(nombre), tostring(capa)))
  if type(lista) == "table" then for i = #lista, 1, -1 do if lista[i] == v then table.remove(lista, i) end end end
end)

PASO("16: la línea de la flecha del rastreador, un minuto caminando", function()
  local R = N.Reloj
  local lat = R and R.lista["rutas.rastreador"]
  REVISA(lat ~= nil, "el rastreador no repinta la línea de la flecha cada segundo")
  if not lat then return end
  local Ar = Nav.arrow
  local flecha = rawget(_G, "AlfaNavArrow")
  local kb, banco, ms = medir(function()
    for _ = 1, 60 do
      for _ = 1, 20 do cuadro(0.05) end
      lat.fn(1)
    end
  end)
  print(("RASTREADOR 1 min caminando (60 latidos): Alfa %.1f KB (tope %d), banco %.0f KB, %.1f ms"):format(kb, TOPE_LATIDO_KB, banco, ms))
  REVISA(kb <= TOPE_LATIDO_KB, ("la línea de la flecha del rastreador dejó %.1f KB en un minuto (tope %d)"):format(kb, TOPE_LATIDO_KB))
  -- Parado, la línea ya dice lo de ahora: no se vuelve a escribir ni a medir
  -- (el banco mide los textos con su GetStringWidth: sin medir, sin basura).
  local kbP, bancoP = medir(function() for _ = 1, 60 do NOW = NOW + 1 lat.fn(1) end end)
  print(("RASTREADOR 1 min parado: Alfa %.1f KB, banco %.1f KB (caminando: %.0f KB)"):format(kbP, bancoP, banco))
  REVISA(banco <= 1 or bancoP <= banco / 10, ("parado, el rastreador seguía reescribiendo la línea de la flecha cada segundo (banco %.1f KB)"):format(bancoP))
  -- Y dice lo de ahora: la distancia cambia al caminar.
  local t1 = Rs.Distancia()
  for _ = 1, 200 do cuadro(0.05) end
  yo[2] = yo[2] + 60
  local t2 = Rs.Distancia()
  REVISA(t1 ~= nil and t2 ~= nil and t1 ~= t2, ("la distancia del rastreador no cambió al caminar (%s / %s)"):format(tostring(t1), tostring(t2)))
  caminar(false)
end)

PASO("16: la cola de momentos esperando no hace basura", function()
  if not (N.AlLibre and N.BombearMomentos) then return end
  -- En combate, un aviso espera su turno: la cola se asoma 4 veces por segundo.
  BANCO_MOMENTOS = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  local combate = InCombatLockdown
  InCombatLockdown = function() return true end
  local corrio = false
  N.AlLibre("prueba.opt", function() corrio = true end, 2)
  N.BombearMomentos()
  local kb = medir(function() for _ = 1, 240 do NOW = NOW + 0.25 N.BombearMomentos() end end)
  print(("MOMENTOS 1 min esperando (240 vueltas): %.1f KB (tope %d)"):format(kb, TOPE_MOMENTOS_KB))
  REVISA(kb <= TOPE_MOMENTOS_KB, ("la cola de momentos dejó %.1f KB en un minuto esperando (tope %d)"):format(kb, TOPE_MOMENTOS_KB))
  REVISA(not corrio, "lo que esperaba el fin del combate salió en combate")
  InCombatLockdown = combate
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  for _ = 1, 8 do NOW = NOW + 0.5 N.BombearMomentos() end
  REVISA(corrio, "al terminar el combate, lo que esperaba no salió")
  BANCO_MOMENTOS = nil
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
