-- banco: BANCO_FIEL=1
-- Prueba de la 1.6.1 (rama «Calma y aguante»): que una sesión del juego real diga QUÉ causó cada tirón.
--
-- Lo medido en el juego (AlfaNucleoDB.medidas, 10 sesiones del 05/12 al 09/12, 1.5.8-1.6.0): el trabajo de fondo
-- llegó a 41-113 ms en un cuadro (su tope es 8), picos de 121-578 ms y el Núcleo de 9-14 MB a 15-35 MB al salir,
-- y ninguna medida decía de dónde. Entra lo que la 1.5.9 dejó aparcado (docs/notas-1.5.9/memoria.md), sin bajar el
-- tope de 8 ms. Falla con la 1.6.0 (python -I tools/falla_antes.py prueba_161_medidas.lua).
PRUEBA_AREA("1.6.1 medidas")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local format = string.format
local function quieto(seg, fps) fps = fps or 5 for _ = 1, seg * fps do CUADRO_JUEGO(1 / fps) end end
local function ocupado(ms) local t = debugprofilestop() + ms while debugprofilestop() < t do end end

PASO("el trabajo de fondo: un paquete cargado no cuenta como pedazo que se pasó, y el pedazo largo dice quién fue", function()
  local T = N.Tarea
  REVISA(T.TOPE == 8, "el tope del trabajo de fondo cambió: " .. tostring(T.TOPE) .. " ms por cuadro (se queda en 8)")
  if not T.Carga then REVISA(false, "falta N.Tarea.Carga (1.6.1)") return end
  T.Reiniciar()
  CUADRO_JUEGO(0.05)
  local a = T.Abrir()
  local t0 = debugprofilestop()
  ocupado(30)
  T.Carga("Alfa_Prueba", t0)
  T.Cerrar(a)
  REVISA(T.Queda() == 0, "tras cargar un paquete, el cuadro no quedó gastado")
  CUADRO_JUEGO(0.05)
  local m = T.Medidas()
  REVISA(m.max < 15, format("cargar un paquete de 30 ms contó como un pedazo de %.0f ms", m.max))
  REVISA(m.cargas and m.cargas[1] and m.cargas[1][1] == "Alfa_Prueba" and m.cargas[1][2] >= 29, "no anotó lo que tardó el paquete")
  -- un pedazo de 20 ms corrido por un archivo de Alfa: se anota cuál
  local real = debugstack
  debugstack = function() return "[string \"@Interface/AddOns/Alfa_Nucleo/Reloj.lua\"]:460\n[string \"@Interface/AddOns/Alfa_Rutas/Tareas.lua\"]:70" end
  local b = T.Abrir()
  ocupado(20)
  T.Cerrar(b)
  debugstack = real
  m = T.Medidas()
  REVISA(m.peor >= 19, "no anotó el pedazo de 20 ms")
  REVISA(m.quien == "Alfa_Rutas/Tareas.lua:70", "el pedazo largo no dice quién lo corrió: " .. tostring(m.quien))
  T.Reiniciar()
end)

PASO("las franjas de Senderos se miden como paquete, no como trabajo de fondo", function()
  -- (lee los archivos del build que se prueba, ALFA_DIST: así falla_antes.py prueba los de HEAD)
  local dist = os.getenv("ALFA_DIST") or "dist"
  local fuente = ""
  for _, ruta in ipairs({ "/Alfa/Viaje/Senderos.lua", "/Alfa/Viaje/Puertas.lua" }) do
    local f = io.open(dist .. ruta, "rb")
    fuente = fuente .. (f and f:read("*a") or "") if f then f:close() end
  end
  REVISA(fuente ~= "", "no encontré Senderos.lua ni Puertas.lua")
  REVISA(select(2, fuente:gsub("Tr%.Carga%(", "")) >= 2, "Senderos y Puertas no avisan la carga de su paquete con N.Tarea.Carga")
  REVISA(not fuente:find("local tt = Tr and Tr.Abrir%(%)\n\tlocal t0 = P.Reloj%(%)\n\tpcall%(f"), "una carga de paquete sigue contando como pedazo de fondo")
end)

PASO("/alfa rendimiento: la memoria a lo largo de la sesión y los tirones con su causa", function()
  local Me = N.Medidas
  if not (Me and Me.Muestra and Me.Causa and Me.Vigilar) then REVISA(false, "faltan las medidas de los tirones (1.6.1)") return end
  local peso = { Alfa = 8000, Alfa_Nucleo = 12000, Alfa_Rutas = 5000, Alfa_Mundo = 2500, Alfa_Datos = 2700 }
  local ultimo = { todos = 2 }
  Enum.AddOnProfilerMetric = { SessionAverageTime = 0, LastTime = 3, PeakTime = 4, CountTimeOver5Ms = 6, CountTimeOver10Ms = 7, CountTimeOver50Ms = 8 }
  local E9 = Enum.AddOnProfilerMetric
  CON(_G, { GetAddOnMemoryUsage = function(n) return peso[n] or 100 end, UpdateAddOnMemoryUsage = function() end,
    C_AddOnProfiler = { IsEnabled = function() return true end,
      GetOverallMetric = function(m) return m == E9.LastTime and ultimo.todos or 0 end,
      GetAddOnMetric = function(n, m) if m == E9.LastTime then return ultimo[n] or 0 end return 1 end } }, function()
    Me.Entrar()
    -- (1.7.9, 17: por addon se cuenta bajo la pantalla de carga de la entrada, ya no a los 30 s)
    FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
    -- (1.9.4: la medida de la entrada, a los 30 s, cede hasta M.SOLO_CUADROS cuadros si el fondo va lleno, 3 s a este paso;
    -- con 32 s la escena fallaba a ratos con la máquina ocupada, también con el código de la 1.9.3)
    quieto(35, 10)
    local l = Me.Entradas()
    local e = l[#l]
    REVISA(e.mem and e.memA and e.memA.Nucleo == 12000, "al entrar no guardó la memoria")
    -- un tirón: un evento de 70 ms en un cuadro de 80
    if AlfaBase.AlLento then AlfaBase.AlLento("QUEST_LOG_UPDATE", 3, 70) else REVISA(false, "los eventos no avisan de un oyente lento") end
    ultimo.todos, ultimo.Alfa = 80, 78
    CUADRO_JUEGO(0.1)
    ultimo.todos, ultimo.Alfa = 2, 1
    quieto(2, 10)
    local t = type(e.tirones) == "table" and e.tirones[1]
    REVISA(t and t.ms == 78 and t.de == "Alfa" and tostring(t.q):find("QUEST_LOG_UPDATE", 1, true), "el tirón no quedó anotado con su causa: " ..
      tostring(t and t.ms) .. " " .. tostring(t and t.q))
    REVISA(not (type(e.tirones) == "table" and e.tirones[2]), "un solo tirón quedó anotado dos veces")
    -- en una pantalla de carga (1.7.9, 17: jugando, solo el total barato cada 5 min: Me.SerieL)
    peso.Alfa_Nucleo = 24000
    quieto(640, 2)
    peso.Alfa_Nucleo = 30000
    quieto(310, 2)
    FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
    -- 1.8.4: la recogida de basura de la primera pantalla de carga va por partes (un trocito por cuadro): la muestra sale al acabar
    for _ = 1, 3000 do CUADRO_JUEGO(1 / 60) if #Me.Serie(e) >= 2 then break end end
    local s = Me.Serie(e)
    REVISA(#s >= 2 and s[1][3].Nucleo == 12000 and s[#s][3].Nucleo == 30000, "la serie de memoria no siguió la sesión: " .. #s .. " puntos")
    REVISA(#Me.SerieL(e) >= 3, "la memoria barata no siguió la sesión: " .. #Me.SerieL(e) .. " puntos")
    REVISA(#s <= 6, "anotó la memoria demasiadas veces: " .. #s)
    Me.Salir()
    local texto = table.concat(Me.Texto(1), "\n")
    print("MEDIDA texto: " .. texto:gsub("\n", " | "))
    REVISA(texto:find("Nucleo", 1, true) and texto:find("11.7", 1, true) and texto:find("29.3", 1, true), "/alfa rendimiento no dice qué creció")
    REVISA(texto:find("78 ms", 1, true), "/alfa rendimiento no dice el tirón")
    -- (en combate no se cuenta: contarla le cuesta al juego)
    local antes = #Me.Serie(e)
    CON(_G, { InCombatLockdown = function() return true end }, function() Me.MuestraSiToca(true) end)
    REVISA(#Me.Serie(e) == antes, "contó la memoria en plena pelea")
    -- lo guardado no crece: la serie solo se queda en las últimas sesiones
    for _ = 1, 6 do Me.Entrar() Me.Muestra() Me.Muestra() end
    l = Me.Entradas()
    local con = 0
    for _, x in ipairs(l) do if x.serie then con = con + 1 end end
    REVISA(#l <= 10 and con <= 4, format("%d entradas guardan su serie (tope 4)", con))
  end)
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)

PRUEBA_FIN()
