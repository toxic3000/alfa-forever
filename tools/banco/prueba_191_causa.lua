-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (27): los tirones que salían sin causa. Los 2 de la 1.9.0 (35 y 25 ms) fueron al tocar un botón de
-- Alfa: los clics no pasaban por nada que los midiera. Ahora el tirón dice «al tocar «X»» con lo que tardó; y si el cuadro
-- largo fue porque el juego recogió la basura, también lo dice.
PRUEBA_AREA("1.9.1 causa")
JUGADOR_TOXIC()
Enum.AddOnProfilerMetric = { SessionAverageTime = 0, LastTime = 3, PeakTime = 4, CountTimeOver5Ms = 6, CountTimeOver10Ms = 7, CountTimeOver50Ms = 8 }
local LAST = Enum.AddOnProfilerMetric.LastTime
local ultimo = { todos = 2 }
C_AddOnProfiler = { IsEnabled = function() return true end,
  GetOverallMetric = function(m) return m == LAST and ultimo.todos or 0 end,
  GetAddOnMetric = function(n, m) if m == LAST then return ultimo[n] or 0 end return 1 end }
local cuenta = collectgarbage
local extra = 0 -- (KB que el banco dice de más: la basura que el juego va a recoger)
collectgarbage = function(que, ...) if que == "count" then return cuenta("count") + extra end return cuenta(que, ...) end
local function ocupado(ms) local t = debugprofilestop() + ms while debugprofilestop() < t do end end
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local K = N.Kit
local function tirones() local l = N.Medidas.Entradas() local e = l[#l] return e and e.tirones or {} end
local function cuadro(ms, fn)
  local antes = {}
  for _, t in ipairs(tirones()) do antes[t] = true end
  fn()
  ultimo.todos, ultimo.Alfa = ms + 2, ms
  CUADRO_JUEGO(0.03)
  ultimo.todos, ultimo.Alfa = 2, 1
  CUADRO_JUEGO(0.03) CUADRO_JUEGO(0.03)
  for _, t in ipairs(tirones()) do if not antes[t] then return t end end
end
CUADROS_JUEGO(1, 30)
local casa = CreateFrame("Frame", "AlfaPrueba191", UIParent)
casa:SetSize(300, 200) casa:SetPoint("CENTER") casa:Show()
local dado
local boton = K.Boton(casa, "Probar esto", function(_, cual) dado = cual ocupado(15) end, { tipo = "primario" })
boton:Show()

PASO("un clic largo dice qué botón y cuánto", function()
  local t = cuadro(35, function() FIRE(boton, "OnClick", "LeftButton") end)
  print("MEDIDA 27: el tirón al tocar un botón: " .. tostring(t and t.q) .. " (" .. tostring(t and t.qm) .. " ms)")
  REVISA(dado == "LeftButton", "el botón ya no recibe con qué se tocó: " .. tostring(dado))
  REVISA(t and t.q, "el tirón de un clic salió sin causa")
  REVISA(t and tostring(t.q):find("al tocar", 1, true) and tostring(t.q):find("Probar esto", 1, true), "no dice qué botón fue: " .. tostring(t and t.q))
  REVISA(t and (t.qm or 0) >= 14, "no dice cuánto tardó: " .. tostring(t and t.qm))
end)
PASO("la basura que recogió el juego, también", function()
  extra = 30 * 1024
  CUADROS_JUEGO(0.2, 30)
  local t = cuadro(45, function() extra = 0 end)
  REVISA(t and tostring(t.q):find("basura", 1, true), "un tirón por la basura salió sin causa: " .. tostring(t and t.q))
end)
PASO("un clic corto no se anota, y un error suyo sale como siempre", function()
  local t = cuadro(40, function() end)
  REVISA(t and not tostring(t.q):find("Probar esto", 1, true), "le echó la culpa a un botón que no tocaste")
end)
PRUEBA_FIN()
