-- banco: BANCO_FIEL=1
-- Análisis 1.5.6 (área «errores»): cuántos objetos de interfaz crea Alfa,
-- contra los topes por addon que el juego ya trae escritos (apagados hoy).
--
-- Logs/General.log del juego (01/12/2026) dice al arrancar:
--   «LimitedLuaResources: Enabled = false» y los topes por addon:
--   Frame 10000, FontString 5000, Texture 40000, Font 300, AnimGroup 2000,
--   Animation 5000, Timer 500.
-- Si un día Blizzard los prende, un addon que pase su tope deja de poder crear
-- marcos (error al crear). Aquí se cuenta lo que Alfa crea al entrar y tras
-- abrir cada página y las ventanas grandes, por carpeta de quien llama a
-- CreateFrame (las texturas y textos, por el marco que las tiene).
-- Solo mide: no cambia nada de Alfa.
PRUEBA_AREA("analisis 1.5.6 errores: recursos por addon")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo

local TOPES = { Frame = 10000, FontString = 5000, Texture = 40000 }
local function carpeta(o)
  for _ = 1, 60 do
    if type(o) ~= "table" then return "?" end
    local s = rawget(o, "_origen")
    if type(s) == "string" then
      local c = s:match("^(Alfa[%w_]*)[/\\]")
      if c then return c end
      if s:find("^%[?C%]?") or s:find("mock") or s:find("api") then return "juego/banco" end
      return "otro:" .. s:sub(1, 30)
    end
    o = rawget(o, "_parent")
  end
  return "?"
end
local function contar(momento)
  local porTipo, porCarpeta, total = {}, {}, 0
  for _, o in ipairs(ALL_FRAMES()) do
    local k = rawget(o, "_kind") or "?"
    local tipo = (k == "FontString" and "FontString") or ((k == "Texture" or k == "Line") and "Texture") or "Frame"
    local c = carpeta(o)
    if c:find("^Alfa") then
      total = total + 1
      porTipo[tipo] = (porTipo[tipo] or 0) + 1
      porCarpeta[c] = porCarpeta[c] or {}
      porCarpeta[c][tipo] = (porCarpeta[c][tipo] or 0) + 1
    end
  end
  print(("== %s: Alfa entera: %d marcos, %d textos, %d texturas"):format(momento, porTipo.Frame or 0, porTipo.FontString or 0, porTipo.Texture or 0))
  local lista = {}
  for c, t in pairs(porCarpeta) do lista[#lista + 1] = { c, t } end
  table.sort(lista, function(a, b) return (a[2].Frame or 0) + (a[2].FontString or 0) > (b[2].Frame or 0) + (b[2].FontString or 0) end)
  for i, x in ipairs(lista) do
    if i > 12 then break end
    local t = x[2]
    print(("   %-24s marcos %5d (%3d %%)  textos %5d (%3d %%)  texturas %6d (%3d %%)"):format(x[1],
      t.Frame or 0, math.floor(100 * (t.Frame or 0) / TOPES.Frame), t.FontString or 0, math.floor(100 * (t.FontString or 0) / TOPES.FontString),
      t.Texture or 0, math.floor(100 * (t.Texture or 0) / TOPES.Texture)))
  end
end

contar("al entrar")
PASO("abrir cada página y las ventanas grandes", function()
  local PAGINAS = { "inicio", "rutas", "enciclopedia", "builds", "bolsas", "manada", "mazmorras", "mundo",
    "pesca", "lya", "vista", "comodidades", "comercio", "recoleccion", "combate", "curacion", "bienvenida", "questing" }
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
end)
contar("tras abrir todo")
for vuelta = 2, 3 do
  PASO("abrir todo otra vez (" .. vuelta .. ")", function()
    local PAGINAS = { "inicio", "rutas", "enciclopedia", "builds", "bolsas", "manada", "mazmorras", "mundo",
      "pesca", "lya", "vista", "comodidades", "comercio", "recoleccion", "combate", "curacion", "bienvenida", "questing" }
    for _, id in ipairs(PAGINAS) do
      if A and A.Fire then pcall(A.Fire, "SHOW_OPTIONS", id) end
      RUN_TIMERS(2)
    end
    for _, c in ipairs({ "enciclopedia", "ficha", "comandos", "mapa", "errores" }) do pcall(SlashCmdList.ALFA, c) RUN_TIMERS(2) end
    TIEMPO(2)
  end)
  contar("vuelta " .. vuelta)
end
PRUEBA_FIN()
