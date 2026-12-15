-- Prueba de la 1.7.9 (equipo ia): la tarjeta de élite según tu nivel (78) y la manada que descansa cuando
-- nadie más usa Alfa (80).
--
-- 78: la tarjeta «Ojo: X es de élite» salía igual para una misión de nivel 28 que de 40, sin mirar el tuyo.
--     Ahora: 5 o más niveles arriba, no sale; de 2 a 4 arriba, «a tu nivel se puede solo, con cuidado»;
--     si no, la de siempre con los dos niveles. Sin niveles conocidos, la de siempre.
-- 80: con 0 de 22 conectados usando Alfa seguían corriendo ~16 tareas de la manada. Si en 10 min no se oyó a
--     nadie, solo corren las propias (3 o menos); las demás despiertan con el primer mensaje.
PRUEBA_AREA("1.7.9 ia grupo")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Ma = NS_OF("Alfa_Manada")
local Gr = Ru.Grupo

local nivelMision, miNivel = 30, 30
local Cp = N.Cliente
local nm, ul = Cp.NivelMision, UnitLevel
Cp.NivelMision = function(q) if q == 999555 then return nivelMision end return nm and nm(q) end
UnitLevel = function(u) if u == "player" then return miNivel end return ul(u) end
local titulo = Ru.TituloMision
Ru.TituloMision = function(q) if q == 999555 then return "La cueva del ogro" end return titulo(q) end

local function tarjeta()
  Gr.Reiniciar()
  local v = { index = 1, objetivos = { { mision = 999555, estado = "abierta", grupo = { kind = "elite" }, texto = "La cueva del ogro" } } }
  return Gr.Aviso(v, 1)
end

PASO("78: 5 o más niveles arriba, no sale", function()
  nivelMision, miNivel = 30, 36
  local d = tarjeta()
  REVISA(d == nil or not tostring(d.titulo):find("élite", 1, true), "eres 6 niveles arriba y sale la tarjeta de élite: " .. tostring(d and d.texto))
end)

PASO("78: de 2 a 4 arriba, con cuidado", function()
  nivelMision, miNivel = 30, 33
  local d = tarjeta()
  REVISA(d and d.titulo:find("élite", 1, true), "de 3 niveles arriba ya no sale la tarjeta")
  REVISA(d and d.texto:find("se puede solo, con cuidado", 1, true) and d.texto:find("30", 1, true) and d.texto:find("33", 1, true),
    "no dice que a tu nivel se puede solo: " .. tostring(d and d.texto))
end)

PASO("78: abajo, la de siempre con los niveles", function()
  nivelMision, miNivel = 30, 28
  local d = tarjeta()
  REVISA(d and d.texto:find("Es de nivel 30 y tú eres 28", 1, true), "no dice los dos niveles: " .. tostring(d and d.texto))
end)

PASO("78: sin niveles conocidos, la de hoy", function()
  nivelMision = nil
  local d = tarjeta()
  REVISA(d and d.titulo:find("élite", 1, true) and not d.texto:find("nivel", 1, true), "sin niveles cambió la tarjeta: " .. tostring(d and d.texto))
end)

Cp.NivelMision, UnitLevel, Ru.TituloMision = nm, ul, titulo

-- 80 -------------------------------------------------------------------------------------------------
PASO("80: la manada descansa cuando nadie más usa Alfa", function()
  local R = Ma.Red
  REVISA(R and R.Callada, "la Red no dice si la manada calla (R.Callada)")
  if not (R and R.Callada) then return end
  local red, propia = 0, 0
  Ma.Cada("prueba.red", 10, function() red = red + 1 end)
  Ma.Cada("prueba.propia", 10, function() propia = propia + 1 end, { propia = true })
  NOW = NOW + R.SOLO_TRAS + 60 -- 11 minutos sin oír a nadie
  REVISA(R.Callada(), "tras 11 min sin oír a nadie la manada no calla")
  local corren = 0
  for _, t in ipairs(Ma.Tareas()) do
    if not t.dormida and not t.clave:find("^prueba%.") then corren = corren + 1 print("PRUEBA: sigue " .. t.clave) end
  end
  print("PRUEBA: tareas de la manada que siguen sin lobos: " .. corren .. " (duermen " .. Ma.Dormidas() .. ")")
  -- (revisión) Las que no esperan a nadie siguen: tus metas de la semana, tus hazañas y olvidar
  -- al lobo que dejó de hablar. Las de la Red, a dormir (meta: 6 o menos siguen).
  REVISA(corren <= 6, "sin lobos siguen corriendo " .. corren .. " tareas de la manada (meta: 6 o menos)")
  for _, t in ipairs(Ma.Tareas()) do
    if t.clave == "manada.logros" or t.clave == "manada.hazanas" or t.clave == "manada.limpieza" then
      REVISA(not t.dormida, t.clave .. " duerme con la manada callada (es solo tuya, no espera a nadie)")
    end
  end
  -- Tus metas de peces y mazmorras solo se revisan en manada.logros: con la manada callada deben seguir.
  local Lo, metas = Ma.Logros, 0
  local rm = Lo and Lo.RevisarMetas
  if Lo then Lo.RevisarMetas = function(...) metas = metas + 1 return rm(...) end end
  RUN_TIMERS(2)
  REVISA(red == 0, "sin lobos corrió una tarea de la Red: " .. red)
  REVISA(propia > 0, "sin lobos no corrió una tarea propia")
  if Lo then
    REVISA(metas > 0, "con la manada callada no se revisan tus metas de la semana (peces, mazmorras)")
    Lo.RevisarMetas = rm
  end
  -- Llega un lobo: despiertan.
  R.OirLobo(1429)
  REVISA(not R.Callada(), "al oír un lobo la manada sigue callada")
  RUN_TIMERS(2)
  REVISA(red > 0, "al oír un lobo la tarea de la Red no despertó")
  Ma.Quitar("prueba.red") Ma.Quitar("prueba.propia")
end)

-- Revisión: el lobo que dejó de hablar se olvida a los 900 s (Gente.lua, OLVIDA), pero la manada se calla
-- a los 600 s. Si la limpieza durmiera, ese lobo se quedaría en la lista todo el silencio.
PASO("80: con la manada callada, el lobo que dejó de hablar se olvida", function()
  local G, R = Ma.Gente, Ma.Red
  if not REVISA(G and G.Oido and G.Alfa, "no está la lista de la manada (Gente.lua)") then return end
  G.Oido("prueba-lobo", "Lobito-Prueba", "canal", {})
  REVISA(G.Alfa("prueba-lobo"), "no se anotó al lobo")
  NOW = NOW + 950 -- nadie más habla
  REVISA(R.Callada(), "tras 950 s sin oír a nadie la manada no calla")
  RUN_TIMERS(2)
  REVISA(not G.Alfa("prueba-lobo"), "con la manada callada el lobo que no habla hace 950 s sigue en la lista")
  if G.Olvidar then G.Olvidar("prueba-lobo") end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
