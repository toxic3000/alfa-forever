-- Prueba de la 1.5.9 (equipo bugs): subes de nivel y Alfa te recuerda a tu instructor, UNA vez.
--
-- Lo mandaba el motor retirado (TRAIN_DUE): desde la 1.5.0 nadie lo emitía, y el recordatorio solo
-- salía en ciudad y si ya habías visitado a tu instructor con Alfa puesto. El ajuste «Recordar al
-- instructor» (behavior.trainReminder) no hacía nada.
PRUEBA_AREA("1.5.9 bugs: el instructor al subir")
BANCO_MOMENTOS = true -- los momentos de verdad: la espera del nivel, la pelea, el resumen de Núcleo
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Ly = NS_OF("Alfa_Lya")

local nivel = 35
UnitLevel = function() return nivel end
UnitClass = function() return "Guerrero", "WARRIOR", 1 end
local combate = false
InCombatLockdown = function() return combate end

-- Lo que el jugador ve u oye sobre su instructor: el anuncio de nivel, Lya y las ventanitas.
local dichos = {}
local ultimo
local PALABRAS = { "instructor", "entrenador", "habilidades nuevas", "por aprender" }
local function anota(canal, txt, o)
  txt = tostring(txt or "")
  if txt:find("montar", 1, true) then return end -- (el instructor de equitación, al 40, es otra cosa)
  for _, p in ipairs(PALABRAS) do
    if txt:find(p, 1, true) then
      dichos[#dichos + 1] = canal .. ": " .. txt
      ultimo = o
      return
    end
  end
end
Alfa.On("ALFA_AVISO", function(o) anota("aviso", (o and o.titulo or "") .. " " .. tostring(o and o.texto or ""), o) end)
do
  local an = K.Anuncio
  K.Anuncio = function(o)
    local r = an(o)
    if r and type(o) == "table" then anota("anuncio", (o.titulo or "") .. " " .. tostring(o.texto or ""), o) end
    return r
  end
  local h = Ly.UI.Hablar
  Ly.UI.Hablar = function(c) anota("Lya", c and c.texto, c) return h(c) end
  Ly.Cerebro.Activa = function() return true end
  Ly.UI.Visible = function() return true end
end

local function pasar(seg) for _ = 1, seg do TIEMPO(1) end end
local function subir(lv, seg)
  dichos, ultimo = {}, nil
  nivel = lv
  FIRE_EVENT("PLAYER_LEVEL_UP", lv)
  pasar(seg or 90)
  return #dichos
end
local function lista() return #dichos == 0 and "nada" or table.concat(dichos, " / ") end

PASO("al subir a un nivel par, un recordatorio con «Llévame» (sin haber visitado a tu instructor)", function()
  N.Datos("inicio").pistaInstructor = 2 -- (el festejo ya invitó sus dos veces)
  REVISA(subir(36) == 1, "debía salir UN mensaje del instructor y salió: " .. lista())
  local o = type(ultimo) == "table" and ultimo or {}
  local b = o.accion or (o.acciones or {})[1] or {}
  REVISA(tostring(b.texto):find("Llévame", 1, true) ~= nil, "el recordatorio no trae «Llévame»")
end)

PASO("a un nivel non, nada; con «Cada nivel», sí; con «Apagado», nunca", function()
  REVISA(subir(37) == 0, "en el 37 no tocaba y salió: " .. lista())
  N.PonerAjuste("behavior.trainReminder", "1")
  REVISA(subir(38) == 1, "con «Cada nivel», en el 38 debía salir uno y salió: " .. lista())
  REVISA(subir(39) == 1, "con «Cada nivel», en el 39 debía salir uno y salió: " .. lista())
  N.PonerAjuste("behavior.trainReminder", "off")
  REVISA(subir(40) == 0, "apagado, salió: " .. lista())
  N.PonerAjuste("behavior.trainReminder", "2")
end)

PASO("en una pelea espera a que acabe", function()
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(subir(42) == 0, "salió en plena pelea: " .. lista())
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  pasar(60)
  REVISA(#dichos == 1, "al acabar la pelea debía salir uno y salió: " .. lista())
end)

PASO("si el festejo de nivel ya te habla del instructor, nadie lo repite", function()
  N.Datos("inicio").pistaInstructor = 0 -- cuenta nueva: el festejo invita a visitarlo
  REVISA(subir(44) == 1 and dichos[1]:find("^anuncio"), "debía decirlo solo el festejo y salió: " .. lista())
  -- Ya lo visitaste: el festejo cuenta lo nuevo.
  local SERVICIOS = { { "Golpe heroico", "Rango 6", "unavailable", 46 }, { "Grito", "Rango 4", "unavailable", 48 } }
  GetNumTrainerServices = function() return #SERVICIOS end
  GetTrainerServiceInfo = function(i) local s = SERVICIOS[i] return s[1], s[2], s[3] end
  GetTrainerServiceLevelReq = function(i) return SERVICIOS[i][4] end
  IsTradeskillTrainer = function() return false end
  FIRE_EVENT("TRAINER_SHOW") RUN_TIMERS(2) FIRE_EVENT("TRAINER_CLOSED")
  REVISA(subir(46) == 1 and dichos[1]:find("^anuncio"), "debía decirlo solo el festejo y salió: " .. lista())
end)

PRUEBA_FIN()
