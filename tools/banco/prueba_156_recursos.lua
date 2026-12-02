-- banco: BANCO_FIEL=1
-- Prueba 1.5.6 (C3, equipo «calidad»): los objetos de interfaz de cada addon de
-- Alfa contra los topes por addon que el juego ya trae escritos.
--
-- Logs/General.log del juego (01/12/2026): «LimitedLuaResources: Enabled = false»
-- y los topes por addon: Frame 10000, FontString 5000, Texture 40000 (y Font 300,
-- AnimGroup 2000, Animation 5000, Timer 500, que el banco no cuenta). Hoy están
-- apagados; si Blizzard los prende, un addon que pase el suyo ya no puede crear
-- marcos. Esta prueba falla cuando un addon de Alfa llega al 80 % de un tope,
-- con tiempo para reusar filas (pools) antes de que importe.
-- Cuenta lo de Alfa tras entrar y tras abrir cada página y las ventanas grandes
-- tres veces (la tercera no debe crecer: sería una fuga). Base: la escena del
-- análisis analisis156_errores_recursos.lua (Alfa_Nucleo al 67 % de textos).
PRUEBA_AREA("1.5.6 recursos por addon")
PRUEBA_ENTRAR()
local A = Alfa

local TOPES = { Frame = 10000, FontString = 5000, Texture = 40000 }
local AVISO_PCT, FALLA_PCT = 70, 80

local function carpeta(o)
  for _ = 1, 60 do
    if type(o) ~= "table" then return "?" end
    local s = rawget(o, "_origen")
    if type(s) == "string" then
      return s:match("^(Alfa[%w_]*)[/\\]") or "?"
    end
    o = rawget(o, "_parent")
  end
  return "?"
end

local function contar()
  local por = {}
  for _, o in ipairs(ALL_FRAMES()) do
    local c = carpeta(o)
    if c:find("^Alfa") then
      local k = rawget(o, "_kind") or "?"
      local tipo = (k == "FontString" and "FontString") or ((k == "Texture" or k == "Line") and "Texture") or "Frame"
      por[c] = por[c] or { Frame = 0, FontString = 0, Texture = 0 }
      por[c][tipo] = por[c][tipo] + 1
    end
  end
  return por
end

local PAGINAS = { "inicio", "planes", "rutas", "enciclopedia", "builds", "bolsas", "manada", "mazmorras", "mundo",
  "pesca", "lya", "vista", "comodidades", "comercio", "recoleccion", "combate", "curacion", "bienvenida", "questing" }
local function abrirTodo()
  for _, id in ipairs(PAGINAS) do
    if A and A.Fire then pcall(A.Fire, "SHOW_OPTIONS", id) end
    RUN_TIMERS(2)
  end
  for _, c in ipairs({ "enciclopedia", "ficha", "comandos", "mapa", "errores" }) do
    pcall(SlashCmdList.ALFA, c)
    RUN_TIMERS(2)
  end
  pcall(function() NS_OF("Alfa_Mundo").Ventana.Abrir() end)
  pcall(function() NS_OF("Alfa_Rutas").Rastreador.Mostrar() end)
  pcall(function() if AlfaBolsas and AlfaBolsas.Abrir then AlfaBolsas.Abrir() end end)
  TIEMPO(2)
end

-- (el mapa de Alfa arma sus capas la 2.ª vez que se abre y luego queda fijo: lo que no
-- debe crecer es la 3.ª vuelta contra la 2.ª; analisis156_errores_mapa_fuga.lua)
local primera, segunda
PASO("abrir cada página y las ventanas grandes (dos veces)", function()
  abrirTodo()
  abrirTodo()
  primera = contar()
end)
PASO("abrir todo otra vez (no debe crecer)", function()
  abrirTodo()
  segunda = contar()
end)

PASO("ningún addon de Alfa llega al 80 % de un tope del juego", function()
  if not segunda then return end
  local peor, peorPct = nil, -1
  local lista = {}
  for c in pairs(segunda) do lista[#lista + 1] = c end
  table.sort(lista)
  for _, c in ipairs(lista) do
    for tipo, tope in pairs(TOPES) do
      local n = segunda[c][tipo]
      local pct = math.floor(100 * n / tope)
      if pct > peorPct then peor, peorPct = c .. " " .. tipo, pct end
      REVISA(pct < FALLA_PCT, ("%s: %d %s, el %d %% del tope del juego (%d): reusa filas antes de que pase"):format(c, n, tipo, pct, tope))
      if pct >= AVISO_PCT and pct < FALLA_PCT then
        print(("AVISO RECURSOS: %s %s al %d %% del tope (%d de %d)"):format(c, tipo, pct, n, tope))
      end
      -- La tercera vuelta reusa lo de antes: si crece mucho, se avisa (no falla: algunas
      -- ventanas, como la Enciclopedia, se llenan solas mientras pasa el tiempo).
      local antes = primera and primera[c] and primera[c][tipo] or 0
      if n > antes * 2 + 200 then
        print(("AVISO RECURSOS: %s %s creció de %d a %d al abrir todo otra vez (¿una fuga?)"):format(c, tipo, antes, n))
      end
    end
  end
  print(("AVISO RECURSOS: lo más alto, %s al %d %% (falla al %d %%)"):format(tostring(peor), peorPct, FALLA_PCT))
  for _, c in ipairs(lista) do
    local t = segunda[c]
    print(("  %-22s marcos %5d (%2d %%)  textos %5d (%2d %%)  texturas %6d (%2d %%)"):format(c,
      t.Frame, math.floor(100 * t.Frame / TOPES.Frame), t.FontString, math.floor(100 * t.FontString / TOPES.FontString),
      t.Texture, math.floor(100 * t.Texture / TOPES.Texture)))
  end
end)

PRUEBA_FIN()
