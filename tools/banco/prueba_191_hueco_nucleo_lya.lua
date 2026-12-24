-- Prueba de la 1.9.1 (huecos): lo que Lya contesta cuando le preguntas y lo que platica sola.
--   /alfa lya descanso, semana y dia, «Cuéntame algo» y «Háblame de mi gente» con sus botones, la ronda de plática (sin repetir
--   ni decirle a la Horda lo de la Alianza) y la fiesta de una meta de la manada: ninguna escena corría estas respuestas.
PRUEBA_AREA("1.9.1 hueco Lya")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ly = NS_OF("Alfa_Lya")
local Ce, UI, Ch = Ly.Cerebro, Ly.UI, Ly.Charla
N.Set("lya", "frecuencia", "muchos")
N.Set("lya", "historias", "siempre")
Ce.EmpezoSesion(-1e6) -- (un personaje con horas: sin calma de novato)
local nivel, max, desc, descansando = 34, 40000, 0, false
UnitLevel = function() return nivel end
UnitXPMax = function() return max end
GetXPExhaustion = function() return desc end
IsResting = function() return descansando end
UnitFactionGroup = function() return "Horde", "Horda" end
UnitRace = function() return "Tauren", "Tauren", 6 end
UnitClass = function() return "Guerrero", "WARRIOR", 1 end

local chat = {}
DEFAULT_CHAT_FRAME.AddMessage = function(_, t) chat[#chat + 1] = tostring(t) end
-- Lo que dice su globo (entero, aunque lo parta con «¿Y luego?»).
local function lya(comando)
  UI.Callar() TIEMPO(5) chat = {}
  local antes = Ce.historial[1]
  SlashCmdList.ALFA("lya " .. comando) TIEMPO_CORTO(0.5)
  if Ce.historial[1] == antes or not UI.Hablando() then return "(no lo dijo en su globo; chat: " .. table.concat(chat, " | ") .. ")" end
  return Ce.historial[1].texto
end
local function dice(t, ...) for _, x in ipairs({ ... }) do REVISA(t:find(x, 1, true), "no dice «" .. x .. "»: " .. t) end end

PASO("/alfa lya descanso: sin nada, a medias, lleno y en el nivel máximo", function()
  dice(lya("descanso"), "Ahora no traes descanso")
  desc = 30000 -- 75 % de 40000
  dice(lya("descanso"), "para el 75 % de un nivel")
  local a = UI.Actual() and UI.Actual().acciones
  REVISA(a and a[1] and a[1].texto == "Llévame a la posada", "no ofrece llevarte a la posada")
  if a and a[1] then
    local tipo
    CON(AlfaCerca, { Ir = function(t) tipo = t end }, function() a[1].fn() end)
    REVISA(tipo == "innkeeper", "«Llévame a la posada» lleva a " .. tostring(tipo))
  end
  desc = 60000
  dice(lya("descanso"), "está lleno")
  REVISA(not (UI.Actual() and UI.Actual().acciones and UI.Actual().acciones[1]), "lleno y te manda a la posada")
  nivel = 60
  dice(lya("descanso"), "nivel máximo")
  nivel = 34
end)

PASO("/alfa lya semana: suma hoy y los días de antes, con tu mejor día", function()
  local d = N.DatosPersonaje("lya")
  local hoy = Ly.Dia.Hoy()
  d.dias, d.record = nil, nil
  hoy.misiones, hoy.niveles, hoy.oro, hoy.raros, hoy.muertes, hoy.minutos = 0, 0, 0, 0, 0, 0
  dice(lya("semana"), "todavía no cazamos nada")
  hoy.misiones, hoy.minutos, hoy.muertes = 5, 50, 1
  d.dias = { { fecha = "2026-01-01", misiones = 12, niveles = 1, raros = 2, minutos = 90, muertes = 1 } }
  d.record = { misiones = 12, fecha = "2026-01-01" }
  local t = lya("semana")
  -- (2 h 20 min y lo que cuente el reloj del banco mientras tanto)
  dice(t, "Esta semana llevas 17 misiones, 1 nivel y 2 raros vistos en 2 h 2", "Caíste 2 veces", "Tu mejor día: 12 misiones.")
  dice(lya("dia"), "Hoy llevas 5 misiones en 5", "Caíste 1 vez, pero te levantaste.")
end)

PASO("«Háblame de mi gente» habla de tu raza, y «Más de mi gente» no repite", function()
  local raza = {}
  for _, e in ipairs(Ly.RAZA.Tauren) do raza[N.Textos and Ly.L[type(e) == "table" and e.t or e]] = true end
  UI.Callar() TIEMPO(5)
  AlfaLya.Gente() TIEMPO_CORTO(0.5)
  local uno = Ce.historial[1].texto
  REVISA(UI.Hablando() and raza[uno], "no habló de los tauren: " .. uno)
  local vistos = { [uno] = true }
  for i = 2, math.min(4, #Ly.RAZA.Tauren) do
    local mas
    for _, a in ipairs(Ce.historial[1].acciones or {}) do if a.texto == "Más de mi gente" then mas = a end end
    if not REVISA(mas ~= nil, "falta «Más de mi gente»") then break end
    mas.fn() TIEMPO(1)
    local t = Ce.historial[1].texto
    REVISA(raza[t] and not vistos[t], "la " .. i .. "ª vez repitió o cambió de tema: " .. t)
    vistos[t] = true
  end
  UnitRace = function() return "Murloc", "Murloc", 99 end
  AlfaLya.Gente() TIEMPO(1)
  dice(Ce.historial[1].texto, "De tu gente todavía no sé mucho")
  UnitRace = function() return "Tauren", "Tauren", 6 end
end)

PASO("«Cuéntame algo» y la plática sola: nada repetido ni de la otra facción", function()
  local otra = {}
  for _, g in ipairs(Ly.CONSEJOS) do for _, e in ipairs(g.lista) do
    if type(e) == "table" and (e.fac == "Alliance" or (e.nv and e.nv > nivel)) then otra[Ly.L[e.t]] = true end
  end end
  REVISA(next(otra) ~= nil, "no hay consejos de la Alianza que cuidar")
  local vistos, n, repes = {}, 0, 0
  for _ = 1, 25 do
    REVISA(Ch.Contar() == true, "«Cuéntame algo» se quedó callada")
    local t = Ce.historial[1].texto
    REVISA(not otra[t], "a uno de la Horda de nivel 34 le dijo: " .. t)
    if vistos[t] then repes = repes + 1 end
    vistos[t] = true
    TIEMPO_CORTO(1)
  end
  REVISA(repes == 0, repes .. " de 25 repetidas")
  local m = N.DatosPersonaje("lya").charla
  local antes, seguidas = nil, 0
  for _ = 1, 60 do
    UI.Callar() TIEMPO(1200)
    local h = Ce.historial[1]
    if Ch.Algo() then
      n = n + 1
      if m.ultima == antes then seguidas = seguidas + 1 end
      antes = m.ultima
      REVISA(Ce.historial[1] ~= h and not otra[Ce.historial[1].texto], "sola, a uno de la Horda: " .. Ce.historial[1].texto)
    end
  end
  print("KPI pláticas solas: " .. n .. " de 60")
  REVISA(n >= 10, "sola casi no platica: " .. n)
  REVISA(seguidas == 0, seguidas .. " veces siguió con el mismo tema")
end)

PASO("la meta de la manada: Lya dice cuánto pusiste tú", function()
  UI.Callar() TIEMPO(1200)
  REVISA(AlfaLya.FestejarMetaManada(300, 41, 6) == true, "no la festejó")
  TIEMPO(2)
  local t = {}
  for i = 1, 3 do t[i] = Ce.historial[i] and Ce.historial[i].texto or "" end
  dice(table.concat(t, " | "), "300 misiones entre 6 lobos", "Tú pusiste 41")
end)
PRUEBA_FIN()
