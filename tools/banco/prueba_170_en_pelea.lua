-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0: lo que se abre por primera vez en plena pelea.
--
-- Lo que guardó el juego de Toxic: «Alfa_Nucleo: AlfaKitDialogo:SetPropagateKeyboardInput()», una acción bloqueada. Hay
-- cuatro funciones (la del teclado y tres del ratón) que el juego no deja tocar en pelea en NINGÚN marco, ni siquiera
-- en los que Alfa acaba de crear. Salía solo la primera vez que algo se armaba peleando:
--   * la primera pregunta de Alfa (K.Dialogo), que se arma y espera a que termine la pelea;
--   * el plano de la mazmorra (tecla M), al crear los puntos de los jefes y los enemigos.
-- Aquí se arma peleando, nada debe quedar bloqueado, y al terminar la pelea todo funciona igual que si se hubiera
-- armado en paz.
PRUEBA_AREA("1.7.0 en pelea")
local adentro, candado = false, false
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return "Las Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
InCombatLockdown = function() return candado end
UnitAffectingCombat = function(u) return u == "player" and candado end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md = Mz.D, Mz.MapaDentro

local function bloqueos() return #(rawget(_G, "BLOQUEOS_BANCO") or {}) end
local function ultimo() return tostring((rawget(_G, "BLOQUEOS_BANCO") or {})[bloqueos()]) end
local function pelear() FIRE_EVENT("PLAYER_REGEN_DISABLED") candado = true end
local function calma() candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO(1) end

PASO("la primera pregunta de Alfa, en plena pelea", function()
  REVISA(rawget(_G, "AlfaKitDialogo") == nil, "el diálogo ya estaba armado: la escena no prueba la primera vez")
  local b0, dijo = bloqueos(), nil
  pelear()
  K.Dialogo({ pedido = true, titulo = "¿Seguimos?", texto = "Una pregunta en plena pelea.",
    alAceptar = function() dijo = "si" end, alCancelar = function() dijo = "no" end })
  local velo, d = rawget(_G, "AlfaKitVelo"), rawget(_G, "AlfaKitDialogo")
  REVISA(bloqueos() == b0, "el juego bloquearía a Alfa: " .. ultimo())
  REVISA(velo and not velo:IsShown(), "el velo tapó la pantalla en plena pelea")
  REVISA(K.DialogoAbierto(), "la pregunta se perdió")
  calma()
  REVISA(velo:IsShown(), "al terminar la pelea, la pregunta no salió")
  -- El teclado: caminar y lo demás siguen siendo del juego; Enter acepta.
  REVISA(d:GetPropagateKeyboardInput(), "con la pregunta a la vista, el teclado dejó de llegar al juego")
  FIRE(d, "OnKeyDown", "W")
  REVISA(d:GetPropagateKeyboardInput() and dijo == nil, "una tecla del juego contestó la pregunta o se la quedó Alfa")
  FIRE(d, "OnKeyDown", "ENTER")
  REVISA(dijo == "si", "Enter no aceptó la pregunta: " .. tostring(dijo))
  REVISA(not velo:IsShown(), "el velo se quedó puesto")
end)

PASO("una pregunta a la vista cuando empieza la pelea", function()
  local b0, dijo = bloqueos(), nil
  K.Dialogo({ pedido = true, titulo = "¿Otra?", texto = "Estaba a la vista.", alAceptar = function() dijo = "si" end, alCancelar = function() dijo = "no" end })
  local velo, d = AlfaKitVelo, AlfaKitDialogo
  REVISA(velo:IsShown(), "la pregunta no salió")
  pelear()
  REVISA(not velo:IsShown(), "el velo se quedó en plena pelea")
  FIRE(d, "OnKeyDown", "ENTER")
  REVISA(dijo == nil and bloqueos() == b0, "una tecla en pelea contestó la pregunta o tocó el teclado")
  calma()
  REVISA(velo:IsShown() and dijo == nil, "la pregunta no volvió al terminar la pelea")
  K.CerrarDialogo()
  REVISA(dijo == "no", "cerrarla no contó como «no»")
end)

PASO("el plano de la mazmorra, abierto por primera vez peleando", function()
  adentro = true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(2)
  local AD = rawget(_G, "AlfaDatos")
  if AD and AD.Cargar then AD.Cargar() end
  if AD and AD.CargarBotin then AD.CargarBotin() end
  REVISA(Md.Plano() == nil, "el plano ya estaba armado: la escena no prueba la primera vez")
  local b0 = bloqueos()
  pelear()
  Md.Abrir()
  local pl = Md.Plano()
  REVISA(pl and pl.arte and pl.propio, "no abrió el plano de Alfa")
  if not (pl and pl.arte) then calma() return end
  local jefes, enemigos = #(pl.jefes or {}), #(pl.enemigos or {})
  REVISA(jefes >= 5 and enemigos >= 10, ("el plano abrió sin sus puntos: %d jefes y %d enemigos"):format(jefes, enemigos))
  REVISA(bloqueos() == b0, "el juego bloquearía a Alfa " .. (bloqueos() - b0) .. " veces: " .. ultimo())
  for _, m in ipairs(pl.jefes) do REVISA(not m:IsMouseEnabled(), "un jefe del plano toma el ratón en plena pelea") end
  calma()
  local mal = 0
  for _, l in ipairs({ pl.jefes, pl.enemigos }) do
    for _, m in ipairs(l) do
      if rawget(m, "_clicsAlJuego") ~= true or not m:IsMouseEnabled() then mal = mal + 1 end
    end
  end
  REVISA(mal == 0, mal .. " puntos se quedaron sin dejar arrastrar el plano (o sin ratón) después de la pelea")
  REVISA(bloqueos() == b0, "al terminar la pelea: " .. ultimo())
  print(("KPI en pelea: %d jefes y %d enemigos armados peleando, %d bloqueos"):format(jefes, enemigos, bloqueos() - b0))
end)

PASO("los puntos que nacen después, en otra pelea", function()
  -- Otro plano con más puntos: los que faltan se crean peleando.
  local b0 = bloqueos()
  local pl = Md.Plano()
  local antes = #pl.enemigos
  pelear()
  local s = Md.Leer()
  for _, vi in ipairs(s.propio and s.propio.vistas or {}) do Md.Abrir(vi.mapa) end
  REVISA(bloqueos() == b0, "el juego bloquearía a Alfa al cambiar de piso: " .. ultimo())
  calma()
  for _, m in ipairs(pl.enemigos) do
    if rawget(m, "_clicsAlJuego") ~= true then REVISA(false, "un punto nuevo no deja arrastrar el plano") break end
  end
  print(("KPI: %d puntos antes, %d después"):format(antes, #pl.enemigos))
end)

PASO("el ratón sigue siendo del jugador", function()
  if Md.Ventana() then Md.Ventana():Cerrar() end
  adentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)
PRUEBA_FIN()
