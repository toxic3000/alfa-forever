-- Prueba de la 1.7.8 (revisión en contra del área «pelea»): tres huecos de prueba_178_pelea.
--   1. Alt+Z (o una cinemática) esconde UIParent en plena pelea: el marco de Esc se esconde con su
--      padre y eso NO es un Esc (no se cierra ningún aviso).
--   2. Tu grupo empieza a pelear en una mazmorra (tú no: sin PLAYER_REGEN_*): el aviso que estaba
--      se atenúa y Esc lo cierra; cuando el grupo deja de pelear vuelve entero y Esc es del juego.
--   3. En pelea, un botón seguro del aviso tampoco toma el clic (el seguro del Kit no se pone en
--      pelea: su clic solo cerraba el aviso; era un clic atrapado sobre el mundo).
BANCO_MOMENTOS = true
PRUEBA_AREA("1.7.8 pelea, revisión")
PRUEBA_ENTRAR()
RELOJ_FIEL()
local N = AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
if N.PonerAjuste then N.PonerAjuste("nucleo.tope", 0) end

local pelea, grupo, dentro = false, false, false
local ICL, UAC, II = InCombatLockdown, UnitAffectingCombat, IsInInstance
InCombatLockdown = function() return pelea end
UnitAffectingCombat = function(u)
  if u == "player" then return pelea end
  if u == "party1" then return grupo end
  return false
end
IsInInstance = function() if dentro then return true, "party" end return false, "none" end
local function empieza() FIRE_EVENT("PLAYER_REGEN_DISABLED") pelea = true TIEMPO_CORTO(0.3) end
local function acaba() pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO_CORTO(0.3) end

local function esc()
  local algo = false
  for _, n in ipairs(UISpecialFrames) do
    local f = rawget(_G, n)
    if type(f) == "table" and f.IsShown and f:IsShown() then f:Hide() algo = true end
  end
  TIEMPO_CORTO(0.3)
  return algo
end
local function limpio()
  for _, a in ipairs(K.Avisos()) do if a.alfaVivo then a:Cerrar() end end
  if K.OlvidarTopeMinuto then K.OlvidarTopeMinuto() end
  TIEMPO(2)
end

PASO("entrar", function() TIEMPO(10) end)

PASO("1. Alt+Z en pelea no cierra avisos", function()
  limpio()
  local a = K.Aviso({ titulo = "Antes de Alt+Z", texto = "Uno.", lya = false, duracion = 30 })
  REVISA(type(a) == "table", "no salió el aviso")
  if type(a) ~= "table" then return end
  empieza()
  local e = K.EscPelea and K.EscPelea()
  REVISA(e and e:IsShown(), "en pelea el marco de Esc no se mostró")
  -- (el banco no reparte OnHide a los hijos al esconder el padre; el juego sí: se hace a mano)
  UIParent:Hide()
  local alOcultar = e and e:GetScript("OnHide")
  if alOcultar then alOcultar(e) end
  TIEMPO_CORTO(0.3)
  UIParent:Show()
  TIEMPO_CORTO(0.3)
  REVISA(a.alfaVivo, "esconder la interfaz (Alt+Z) en pelea cerró un aviso como si fuera Esc")
  acaba()
  limpio()
end)

PASO("2. tu grupo pelea (tú no): se atenúa, Esc lo cierra, y al terminar vuelve", function()
  limpio()
  dentro = true
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(8)
  local a = K.Aviso({ titulo = "Antes del jalón", texto = "Uno.", lya = false, duracion = 60 })
  local b = K.Aviso({ titulo = "Antes del jalón 2", texto = "Dos.", lya = false, duracion = 60, agrupar = false })
  REVISA(type(a) == "table" and type(b) == "table", "no salieron los avisos")
  if type(a) ~= "table" or type(b) ~= "table" then return end
  grupo = true
  FIRE_EVENT("UNIT_FLAGS", "party1")
  TIEMPO_CORTO(0.3)
  REVISA(a:GetAlpha() < 0.5, "con tu grupo peleando el aviso que estaba no se atenuó (alfa " .. tostring(a:GetAlpha()) .. ")")
  REVISA(not a:IsMouseEnabled(), "con tu grupo peleando el cuerpo del aviso atrapa el clic")
  REVISA(a.BotonCerrar:IsMouseEnabled(), "con tu grupo peleando la X no toma el clic")
  REVISA(esc() and not b.alfaVivo, "con tu grupo peleando Esc no cerró el aviso más nuevo")
  grupo = false
  FIRE_EVENT("UNIT_FLAGS", "party1")
  TIEMPO_CORTO(0.3)
  REVISA(a:GetAlpha() > 0.9, "el grupo dejó de pelear y el aviso sigue atenuado")
  REVISA(a:IsMouseEnabled(), "el grupo dejó de pelear y el aviso no toma el ratón otra vez")
  esc()
  REVISA(a.alfaVivo, "el grupo dejó de pelear y Esc sigue cerrando avisos (ya es del juego)")
  dentro = false
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(8)
  limpio()
end)

PASO("3. en pelea un botón seguro del aviso no atrapa el clic", function()
  limpio()
  local micro = CreateFrame("Button", "PruebaPeleaMicro2", UIParent)
  local a = K.Aviso({ titulo = "Con botón seguro", texto = "Abre algo del juego.", lya = false, duracion = 30,
    accion = { texto = "Talentos", alClic = function() end, seguro = { type = "click", clickbutton = micro } } })
  REVISA(type(a) == "table" and a.Boton and a.Boton:IsShown(), "no salió el aviso con su botón seguro")
  if type(a) ~= "table" or not a.Boton then return end
  empieza()
  REVISA(not a.Boton:IsMouseEnabled(), "en pelea el botón seguro del aviso atrapa el clic")
  acaba()
  REVISA(a.Boton:IsMouseEnabled(), "al terminar la pelea el botón seguro no toma el ratón otra vez")
  limpio()
end)

InCombatLockdown, UnitAffectingCombat, IsInInstance = ICL, UAC, II
BANCO_MOMENTOS = nil
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
