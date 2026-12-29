-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9 (5): Planes dice cuánto falta y qué toca hoy, en una línea arriba.
--
-- Guerrero 39 que ahorra para la montura: su plan decía «≈ 6 h a tu ritmo», pero no en cuántos días de los que juega ni qué hacer hoy.
--   H1  el plan de la montura, sin ritmo medido: no sale ninguna línea (no se inventa)
--   H2  con su ritmo: «en unos N días de juego», nunca un día del calendario, y lo de hoy; el oro de hoy es el mismo de la portada
--   H3  con lo de hoy hecho, lo dice
--   H4  un plan sin oro ni nivel no trae la línea
--   H5  solo con oro (ya sin niveles por delante), los días son los del oro y la portada usa los mismos
-- Con el código de antes no existe la línea: falla.
PRUEBA_AREA("1.9.9 qué toca hoy")
JUGADOR({ bando = "Horda", raza = "Orco", clase = "WARRIOR", nivel = 39 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru, In = NS_OF("Alfa_Rutas"), NS_OF("Alfa_Inicio")
local Pl, Ca, Mo = Ru.Planes, In.Camino, In.Montura
local nivel, oro, xp, tope = 39, 680000, 20000, 80000
UnitLevel = function() return nivel end
GetMoney = function() return oro end
UnitXP, UnitXPMax = function() return xp end, function() return tope end
for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
Ca.Dias = function() return {} end
local ganado = 0
In.Sesion.OroDeHoy = function() return ganado, ganado, 0, 0 end

local function limpio(t) return (tostring(t or ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function linea()
  N.Emitir("SHOW_OPTIONS", "inicio") RUN_TIMERS(1)
  N.Emitir("SHOW_OPTIONS", "planes") RUN_TIMERS(3)
  local f = Ru.PlanesUI and Ru.PlanesUI.hoy
  return f and f:IsVisible() and limpio(f.Texto:GetText()) or nil
end

local plan = Pl.SeguirPlantilla("montura")
N.SuHora.Olvidar()

PASO("H1: sin ritmo medido no promete nada", function()
  REVISA(plan, "no hay plan de la montura")
  local t = linea()
  REVISA(Ru.PlanesUI and Ru.PlanesUI.hoy, "Planes no tiene su línea de arriba")
  REVISA(t == nil, "sin ritmo medido dice: " .. tostring(t))
end)

-- 2 h por día; 10 000 XP y 6 de oro por hora
local function medir()
  local d = N.DatosPersonaje("suhora")
  d.v, d.zonas = 1, {}
  d.dias = { [date("%Y%m%d")] = { misiones = { s = 14400, x = 40000, c = 240000 } } }
  Ca.Dias = function() return { { hoy = true, xp = 0, seg = 0 }, { xp = 20000, seg = 7200 }, { xp = 20000, seg = 7200 } } end
end

PASO("H2: cuántos días de juego y qué toca hoy", function()
  medir()
  local t = linea()
  if not REVISA(t, "con su ritmo medido no dice nada") then return end
  print("LINEA H2: " .. t)
  REVISA(t:find("días de juego", 1, true), "no habla de días de juego: " .. t)
  for _, d in ipairs({ "lunes", "martes", "miércoles", "jueves", "viernes", "sábado", "domingo" }) do
    REVISA(not t:find(d, 1, true), "dice un día del calendario: " .. t)
  end
  REVISA(t:find("El nivel 40", 1, true) and t:find("oro", 1, true), "no nombra el nivel y el oro: " .. t)
  REVISA(t:find("Para hoy te falta", 1, true), "no dice qué toca hoy: " .. t)
  -- 60 000 XP a 20 000 por día: 3 días; un cuarto de nivel por día
  REVISA(Ca.DiasHasta(40) == 3 and t:find("unos 3 días", 1, true), "los días del nivel no son 3: " .. t)
  REVISA(t:find("un cuarto de nivel", 1, true), "no dice la parte del nivel de hoy: " .. t)
  -- la misma meta de oro que la portada
  local h = Mo.Hoy()
  local d = Ru.HoyPlan.Datos(Pl.Activo())
  REVISA(h and d.hoyOro == h.meta - h.llevas, "Planes y la portada no piden el mismo oro: " .. tostring(d.hoyOro) .. " y " .. tostring(h and h.meta))
end)

PASO("H3: con lo de hoy hecho", function()
  ganado = 5000000
  Ca.Dias = function() return { { hoy = true, xp = 40000, seg = 7200 }, { xp = 20000, seg = 7200 }, { xp = 20000, seg = 7200 } } end
  local hoy = Ca.Hoy
  Ca.Hoy = function() return 0.5, 7200 end
  local t = linea()
  print("LINEA H3: " .. tostring(t))
  REVISA(t and t:find("Lo de hoy ya está", 1, true), "no dice que lo de hoy ya está: " .. tostring(t))
  Ca.Hoy, ganado = hoy, 0
end)

PASO("H4: un plan sin oro ni nivel", function()
  medir()
  local pl = Pl.Nuevo("Mío", { { tipo = "nota", texto = "Buscar grupo" } })
  Pl.Seguir(pl.id)
  local t = linea()
  REVISA(t == nil, "un plan de notas dice días: " .. tostring(t))
end)

PASO("H5: solo oro", function()
  local pl = Pl.Nuevo("Mi oro", { { tipo = "oro", cobre = 2600000 } }) -- faltan 192 de oro: 32 h a 6 por hora, 16 días de 2 h
  Pl.Seguir(pl.id)
  local t = linea()
  print("LINEA H5: " .. tostring(t))
  REVISA(t and t:find("en unos 16 días de juego", 1, true), "los días del oro: " .. tostring(t))
  REVISA(t and t:find("Para hoy te falta: 12", 1, true), "el oro de hoy: " .. tostring(t))
  nivel = 40
  local h = Mo.Hoy()
  local e = Mo.Estado()
  REVISA(h and h.dias == Ru.HoyPlan.DiasDeOro(e.faltaOro), "la portada usa otros días: " .. tostring(h and h.dias))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
