-- Prueba de la 1.4.6: el festejo de nivel (Alfa_Inicio/Nivel.lua).
--
-- Idea de Toxic (de lo que hace otro addon, hecho a la manera de Alfa, sin
-- nada suyo): «que cada nivel se sienta como una fiesta: lo que ganaste y lo
-- que ya puedes aprender en tu instructor». Lo que se revisa aquí:
--   * al subir sale UN anuncio «¡Nivel 24!» con lo que ganaste (vida, maná y
--     cada cifra que subió, ni una que no) y lo nuevo en tu instructor;
--   * el instructor se aprende del juego al visitarlo (por clase, en la
--     cuenta) y se usa en el siguiente nivel; un clic abre la ventana con los nombres;
--   * una sola voz: el resumen de Núcleo no sale aparte y Lya no repite «¡Nivel 24!»;
--   * en combate espera, al entrar al juego no sale (queda en «Mientras entrabas»);
--   * si el juego no dice cuánto subió, se mide; con el ajuste apagado, todo como antes;
--   * el ratón sigue siendo del jugador.
PRUEBA_AREA("1.4.6 nivel")
BANCO_MOMENTOS = true -- los momentos de verdad: la espera del nivel, la pelea, el resumen de Núcleo
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Mi = NS_OF("Alfa_Inicio")
local Ly = NS_OF("Alfa_Lya")
local Nv = Mi and Mi.Nivel

-- Un mago (con maná), nivel 23 subiendo.
local nivel = 23
UnitLevel = function() return nivel end
UnitClass = function() return "Mago", "MAGE", 8 end
UnitPowerType = function() return 0 end
local cifras = { vida = 900, mana = 1100, stats = { 30, 35, 40, 80, 70 } }
UnitHealthMax = function() return cifras.vida end
UnitPowerMax = function() return cifras.mana end
UnitStat = function(_, i) local v = cifras.stats[i] or 0 return v, v, 0, 0 end
local combate = false
InCombatLockdown = function() return combate end

-- Lo que sale a la vista.
local salidas = {}
local function anota(tipo, t) salidas[#salidas + 1] = { tipo = tipo, t = NOW, txt = tostring(t or "") } end
A.On("ALFA_AVISO", function(o) anota("aviso", (o and o.titulo or "") .. " | " .. tostring(o and o.texto or "")) end)
local anuncios = {}
do
  local an = K.Anuncio
  K.Anuncio = function(o)
    local r = an(o)
    if r and type(o) == "table" then
      anuncios[#anuncios + 1] = o
      anota("anuncio", (o.titulo or "") .. " | " .. tostring(o.texto or ""))
    end
    return r
  end
end
if Ly and Ly.UI and Ly.UI.Hablar then
  local h = Ly.UI.Hablar
  Ly.UI.Hablar = function(c) anota("lya", c and c.texto) return h(c) end
end
local aullidos = 0
if Ly and Ly.UI and Ly.UI.Aullar then
  local au = Ly.UI.Aullar
  Ly.UI.Aullar = function(...) aullidos = aullidos + 1 return au(...) end
end
if Ly and Ly.Cerebro then Ly.Cerebro.Activa = function() return true end end
if Ly and Ly.UI then Ly.UI.Visible = function() return true end end

-- Un punto de talento libre (Talentos) y el conteo viejo del motor.
AlfaBuilds = AlfaBuilds or {}
AlfaBuilds.SiguienteTalento = function() return { ahora = true, libres = 1, nombre = "Presencia mental", porque = "prueba" } end
A.QoL = A.QoL or {}
A.QoL.Spells = A.QoL.Spells or {}
A.QoL.Spells.NewAt = function() return {} end

local function cuantos(patron, tipo)
  local n = 0
  for _, s in ipairs(salidas) do if (not tipo or s.tipo == tipo) and s.txt:find(patron, 1, true) then n = n + 1 end end
  return n
end
local function hay(patron, tipo)
  for _, s in ipairs(salidas) do if (not tipo or s.tipo == tipo) and s.txt:find(patron, 1, true) then return s end end
end
local function esperar(seg) for _ = 1, seg do TIEMPO(1) end end
local function subir(...)
  nivel = (...)
  FIRE_EVENT("PLAYER_LEVEL_UP", ...)
end

---------------------------------------------------------------------------
PASO("el módulo existe", function()
  REVISA(type(Nv) == "table" and type(Nv.AlSubir) == "function", "no hay festejo de nivel (Alfa_Inicio/Nivel.lua)")
  REVISA(A.Get("inicio.festejoNivel") == true, "el festejo no viene prendido de fábrica")
end)

---------------------------------------------------------------------------
-- El instructor de magos: lo que muestra (disponible y lo que aún no).
local SERVICIOS = {
  { "Magia de fuego", nil, "header", 0 },
  { "Bola de Fuego", "Rango 4", "available", 22 },
  { "Proyectil Arcano", "Rango 2", "unavailable", 24 },
  { "Armadura de hielo", "Rango 1", "unavailable", 24 },
  { "Nova de Escarcha", "Rango 3", "unavailable", 26 },
  { "Explosión Arcana", "Rango 3", "unavailable", 30 },
}
local function abrirInstructor()
  GetNumTrainerServices = function() return #SERVICIOS end
  GetTrainerServiceInfo = function(i) local s = SERVICIOS[i] return s[1], s[2], s[3] end
  GetTrainerServiceLevelReq = function(i) return SERVICIOS[i][4] end
  IsTradeskillTrainer = function() return false end
  FIRE_EVENT("TRAINER_SHOW")
  RUN_TIMERS(2)
  FIRE_EVENT("TRAINER_CLOSED")
end

PASO("visitar al instructor: Alfa aprende su lista (por clase, en la cuenta)", function()
  if not Nv then return end
  REVISA(Nv.Instructor(24) == nil, "sin visitar al instructor, Alfa ya decía conocerlo")
  abrirInstructor()
  local c = (N.Datos("inicio").instructor or {}).MAGE
  REVISA(type(c) == "table" and type(c.hechizos) == "table", "la visita al instructor no se guardó para los magos")
  local l = Nv.Instructor(24) or {}
  REVISA(#l == 2, "en el nivel 24 debían salir 2 cosas nuevas y salieron " .. #l)
  REVISA(l[1] and l[1].texto == "Armadura de hielo (Rango 1)" and l[2] and l[2].texto == "Proyectil Arcano (Rango 2)",
    "los nombres no son los del instructor: " .. tostring(l[1] and l[1].texto) .. ", " .. tostring(l[2] and l[2].texto))
  REVISA(hay("Ya conozco a tu instructor") or hay("te diré qué hay nuevo para ti"), "al aprender al instructor no dijo «Ya conozco a tu instructor»")
  -- Un instructor de oficios no cuenta.
  local antes = SERVICIOS
  SERVICIOS = { { "Minería", "Aprendiz", "available", 5 }, { "Fundir cobre", nil, "available", 1 } }
  IsTradeskillTrainer = function() return true end
  GetNumTrainerServices = function() return #SERVICIOS end
  FIRE_EVENT("TRAINER_SHOW") RUN_TIMERS(2)
  SERVICIOS = antes
  local n = 0
  for _ in pairs(c.hechizos or {}) do n = n + 1 end
  REVISA(n == 5, "un instructor de oficios se guardó como el de tu clase (" .. n .. " hechizos)")
end)

---------------------------------------------------------------------------
PASO("subir al 24: un anuncio con lo que ganaste y lo nuevo en tu instructor", function()
  if not Nv then return end
  salidas, anuncios, aullidos = {}, {}, 0
  -- nivel, vida, poder, talentos, pvp, fuerza, agilidad, aguante, intelecto, espíritu
  subir(24, 48, 35, 1, 0, 0, 1, 2, 3, 2)
  esperar(25)
  REVISA(cuantos("¡Nivel 24!", "anuncio") == 1, "el anuncio «¡Nivel 24!» salió " .. cuantos("¡Nivel 24!", "anuncio") .. " veces")
  local a = hay("¡Nivel 24!", "anuncio")
  local t = a and a.txt or ""
  print("ANUNCIO: " .. t)
  for _, x in ipairs({ "+48 de vida", "+35 de maná", "+1 de agilidad", "+2 de aguante", "+3 de intelecto", "+2 de espíritu" }) do
    REVISA(t:find(x, 1, true), "el anuncio no dice «" .. x .. "»: " .. t)
  end
  REVISA(not t:find("fuerza", 1, true), "el anuncio dice fuerza, que no subió: " .. t)
  REVISA(t:find("2 cosas nuevas en tu instructor", 1, true), "el anuncio no dice lo nuevo en tu instructor: " .. t)
  REVISA(t:find("1 punto de talento", 1, true), "el anuncio no dice tu punto de talento libre (el resumen de Núcleo): " .. t)
  local o = anuncios[#anuncios]
  REVISA(o and o.estilo == "nivel" and type(o.alClic) == "function", "el anuncio no es del estilo de nivel o no se puede clicar")
  -- Una sola voz.
  REVISA(cuantos("¡Nivel 24!") == 1, "«¡Nivel 24!» salió " .. cuantos("¡Nivel 24!") .. " veces entre anuncio, avisos y Lya")
  REVISA(not hay("Nivel 24", "lya"), "Lya repitió el nivel con palabras además del anuncio")
  REVISA(aullidos >= 1, "Lya no aulló por tu nivel")
  REVISA(not hay("Tienes un punto de talento"), "el talento salió en un aviso aparte")
  REVISA(N.YaDicho("entrenador:24") and N.YaDicho("talento:24"), "no se anotó la voz del entrenador y del talento")
end)

PASO("un clic en el anuncio abre lo que ganaste, con los nombres del instructor", function()
  if not Nv then return end
  local o = anuncios[#anuncios]
  if o and o.alClic then o.alClic() end
  local v = Nv.Ventana()
  REVISA(v and v:IsShown(), "el clic no abrió la ventana de lo que ganaste")
  if not (v and v:IsShown()) then return end
  -- Todos los textos que se ven en la ventana.
  local todo = {}
  local function juntar(f)
    for _, r in ipairs({ f:GetRegions() }) do
      if r.GetText and r:IsVisible() then todo[#todo + 1] = r:GetText() or "" end
    end
    for _, c in ipairs({ f:GetChildren() }) do juntar(c) end
  end
  juntar(v)
  local junto = table.concat(todo, "\n")
  REVISA(junto:find("Proyectil Arcano (Rango 2)", 1, true), "la ventana no nombra «Proyectil Arcano (Rango 2)»")
  REVISA(junto:find("punto de talento", 1, true), "la ventana no trae tu punto de talento para gastar")
  v:Cerrar()
end)

---------------------------------------------------------------------------
PASO("en combate espera; al terminar la pelea sale", function()
  if not Nv then return end
  esperar(10)
  salidas = {}
  combate = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  subir(25, 50, 36, 0, 0, 0, 0, 2, 3, 2)
  esperar(15)
  REVISA(not hay("¡Nivel 25!"), "el festejo salió en plena pelea")
  combate = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  esperar(20)
  local a = hay("¡Nivel 25!", "anuncio")
  REVISA(a, "al terminar la pelea no salió el festejo del 25")
  REVISA(a and not a.txt:find("cosas nuevas en tu instructor", 1, true), "en el 25 el instructor no tiene nada y el anuncio dijo que sí")
end)

PASO("al entrar al juego no sale: queda en «Mientras entrabas»", function()
  if not Nv then return end
  esperar(10)
  salidas = {}
  local entrando = N.Entrando
  N.Entrando = function() return true end
  subir(26, 52, 37, 1, 0, 0, 0, 2, 3, 2)
  esperar(20)
  N.Entrando = entrando
  REVISA(not hay("¡Nivel 26!", "anuncio"), "el festejo salió mientras entrabas al juego")
  local guardado
  for _, e in ipairs(N.AlEntrar and N.AlEntrar() or {}) do if tostring(e.titulo):find("¡Nivel 26!", 1, true) then guardado = e end end
  REVISA(guardado and tostring(guardado.texto):find("+52 de vida", 1, true), "lo que ganaste no quedó en «Mientras entrabas»")
  REVISA(cuantos("¡Nivel 26!") <= 1, "el nivel 26 salió más de una vez mientras entrabas")
end)

PASO("si el juego no dice cuánto subió, Alfa lo mide", function()
  if not Nv then return end
  esperar(10)
  salidas = {}
  cifras.vida, cifras.mana = 1000, 1200
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED")
  esperar(3)
  subir(27)
  cifras.vida, cifras.mana = 1060, 1240
  cifras.stats[3] = cifras.stats[3] + 2
  esperar(25)
  local a = hay("¡Nivel 27!", "anuncio")
  REVISA(a and a.txt:find("+60 de vida", 1, true) and a.txt:find("+40 de maná", 1, true) and a.txt:find("+2 de aguante", 1, true),
    "sin las cifras del juego, el anuncio no midió lo que subió: " .. tostring(a and a.txt))
end)

PASO("con el festejo apagado, el resumen de siempre", function()
  if not Nv then return end
  esperar(10)
  salidas = {}
  A.Set("inicio.festejoNivel", false)
  subir(28, 50, 30, 1, 0, 0, 0, 2, 3, 2)
  esperar(25)
  A.Set("inicio.festejoNivel", true)
  REVISA(not hay("¡Nivel 28!", "anuncio"), "apagado, el festejo salió igual")
  REVISA(hay("¡Nivel 28!", "aviso"), "apagado, el resumen de nivel de siempre ya no salió")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(12) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
