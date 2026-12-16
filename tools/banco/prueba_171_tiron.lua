-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.1 (L2): los tirones sin causa.
--
-- El juego midió, una vez por sesión, un cuadro de 281-308 ms a nombre de «Alfa» y sin causa. Dos cosas: (1) que la
-- próxima vez /alfa rendimiento diga qué pasó en ese cuadro (el temporizador y quién lo pidió, el comando, la flecha,
-- el evento entero, el clic, la memoria, la pantalla de carga), y (2) los jalones de un clic que sí se hallaron en el
-- banco: «Reparar» leía la ficha de las ~7 900 criaturas, y la guía de Pesca armaba las ~4 400 misiones. Se revisa lo
-- que leen, no los ms (esta prueba corre junto a otras siete).
PRUEBA_AREA("1.7.1 tiron")
JUGADOR_TOXIC()
Enum.AddOnProfilerMetric = { SessionAverageTime = 0, LastTime = 3, PeakTime = 4, CountTimeOver5Ms = 6, CountTimeOver10Ms = 7, CountTimeOver50Ms = 8 }
local E9 = Enum.AddOnProfilerMetric
local ultimo = { todos = 2 }
C_AddOnProfiler = { IsEnabled = function() return true end,
  GetOverallMetric = function(m) return m == E9.LastTime and ultimo.todos or 0 end,
  GetAddOnMetric = function(n, m) if m == E9.LastTime then return ultimo[n] or 0 end return 1 end }
local lento = 0 -- (ms que el reloj fino se adelanta: un trabajo largo sin gastar el tiempo de verdad)
local real = debugprofilestop
debugprofilestop = function() return real() + lento end
-- (los eventos y los temporizadores leyeron su reloj al cargar: aquí sí se gasta el tiempo)
local function ocupado(ms) local t = real() + ms while real() < t do end end
ENTRAR_FIEL()
local N, B, format = AlfaNucleo, AlfaBase, string.format
local Me = N.Medidas
local function quieto(seg, fps) fps = fps or 10 for _ = 1, seg * fps do CUADRO_JUEGO(1 / fps) end end
local function e() local l = Me.Entradas() return l[#l] end
-- Un cuadro en el que corre fn y el juego mide `ms` de Alfa -> el tirón que quedó anotado
local function cuadro(ms, fn, campo, dt)
  local antes = {}
  for _, t in ipairs(e()[campo or "tirones"] or {}) do antes[t] = true end
  fn()
  ultimo.todos, ultimo.Alfa = ms + 2, ms
  CUADRO_JUEGO(dt or 0.1)
  ultimo.todos, ultimo.Alfa = 2, 1
  CUADRO_JUEGO(0.1)
  CUADRO_JUEGO(0.1)
  for _, t in ipairs(e()[campo or "tirones"] or {}) do if not antes[t] then return t end end
end

PASO("los primeros 30 s también se vigilan, aparte", function()
  local t = cuadro(90, function() if B.AlLento then B.AlLento("PLAYER_ENTERING_WORLD", 4, 80) end end, "tironesE")
  REVISA(t and t.ms == 90 and tostring(t.q):find("PLAYER_ENTERING_WORLD", 1, true), "el tirón de la entrada no quedó con su causa")
  for i = 1, 5 do cuadro(30 + i, function() end, "tironesE") end
  REVISA(type(e().tironesE) == "table" and #e().tironesE <= 3 and e().tironesE[1].ms == 90, "los de la entrada no se quedan en los 3 más largos")
  REVISA(not (type(e().tirones) == "table" and e().tirones[1]), "un tirón de la entrada quedó entre los de la sesión")
  -- contar la memoria (a los 30 s) le cuesta 30 ms al juego: no puede ser «el primer tirón» de cada sesión
  local pedir = UpdateAddOnMemoryUsage
  UpdateAddOnMemoryUsage = function() lento = lento + 30 ultimo.todos, ultimo.Alfa = 33, 31 end
  for _ = 1, 340 do
    CUADRO_JUEGO(0.1)
    if e().entrada or e().arranque then break end -- (1.7.9, 17: la memoria se cuenta bajo la pantalla de carga; los 30 s, aquí)
  end
  CUADRO_JUEGO(0.1)
  ultimo.todos, ultimo.Alfa = 2, 1
  UpdateAddOnMemoryUsage = pedir
  quieto(2)
  REVISA(e().mem, "a los 30 s no contó la memoria")
  REVISA(not (type(e().tirones) == "table" and e().tirones[1]), "la cuenta de la memoria quedó como el primer tirón de la sesión")
end)

PASO("un temporizador largo sale con quién lo pidió; un comando, con su nombre; la flecha, también", function()
  local pila = debugstack
  debugstack = function() return "[Interface/AddOns/Alfa_Rutas/Planes.lua]:1234: in function <Interface/AddOns/Alfa_Rutas/Planes.lua:1200>" end
  N.Despues(0.05, function() ocupado(15) end)
  debugstack = pila
  local t = cuadro(300, function() end)
  REVISA(t and t.ms == 300 and t.de == "Alfa", "el tirón del temporizador no quedó anotado")
  REVISA(t and tostring(t.q):find("Rutas/Planes.lua:1234", 1, true), "el temporizador no dice quién lo pidió: " .. tostring(t and t.q))
  REVISA(t and t.cu == 100, "no dice lo que duró el cuadro: " .. tostring(t and t.cu))
  N.Comando("pruebatiron", function() lento = lento + 200 end, "", true)
  t = cuadro(200, function() N.CorrerComando("pruebatiron algo") end)
  REVISA(t and t.q == "/alfa pruebatiron", "el comando no dice cuál: " .. tostring(t and t.q))
  REVISA(type(B.Medido) == "function", "falta AlfaBase.Medido")
  if B.Medido then
    local f = B.Medido(function() ocupado(15) end, "flecha")
    t = cuadro(150, f)
    REVISA(t and t.q == "flecha", "la flecha no sale por su nombre: " .. tostring(t and t.q))
  end
  -- (la flecha de verdad corre medida: se lee en el build que se prueba)
  local a = io.open((os.getenv("ALFA_DIST") or "dist") .. "/Alfa/Nav/Arrow.lua", "rb")
  local s = a and a:read("*a") or "" if a then a:close() end
  REVISA(s:find('marco:SetScript%("OnUpdate", AlfaBase%.Medido%('), "el OnUpdate de la flecha no se mide")
end)

PASO("muchos oyentes cortos de un evento también son una causa, y las demás salen juntas", function()
  for _ = 1, 12 do N.Evento("ALFA_PRUEBA_TIRON", function() ocupado(3) end) end
  local t = cuadro(60, function() FIRE_EVENT("ALFA_PRUEBA_TIRON") end)
  REVISA(t and tostring(t.q):find("ALFA_PRUEBA_TIRON", 1, true), "el evento entero no quedó como causa: " .. tostring(t and t.q))
  t = cuadro(90, function() Me.Causa("una", 20) Me.Causa("otra", 50) Me.Causa("tercera", 8) end)
  REVISA(t and t.q == "otra" and tostring(t.con):find("una 20", 1, true) and tostring(t.con):find("tercera 8", 1, true),
    "no guarda las demás causas del cuadro: " .. tostring(t and t.q) .. " / " .. tostring(t and t.con))
end)

PASO("el tirón dice el botón que tocaste, la memoria y la pantalla de carga", function()
  local pag = CreateFrame("Frame", "AlfaPruebaTironPagina", UIParent)
  pag.alfaPagina = "planes"
  local b = N.Kit.Boton(pag, "Armar mi plan", function() end)
  local mem = collectgarbage
  local t
  CON(_G, { GetMouseFoci = function() return { b } end }, function()
    FIRE_EVENT("GLOBAL_MOUSE_DOWN", "LeftButton")
    local cuanta = mem("count")
    CON(_G, { collectgarbage = function(q) if q == "count" then return cuanta end return mem(q) end }, function()
      CUADRO_JUEGO(0.1)
      t = cuadro(120, function() cuanta = cuanta - 50 * 1024 end)
    end)
  end)
  REVISA(t and t.clic == "Armar mi plan" and t.pag == "planes", format("no dice el botón: %s (%s)", tostring(t and t.clic), tostring(t and t.pag)))
  REVISA(t and t.mb == -50, "no dice que se limpió la memoria: " .. tostring(t and t.mb))
  quieto(3)
  t = cuadro(110, function() end)
  REVISA(t and t.clic == nil, "un tirón 3 s después sigue con aquel clic")
  -- bajo una pantalla de carga: al final de la lista, no saca a los que sí se notan
  CON(N, { Cargando = function() return true end }, function() t = cuadro(500, function() end) end)
  REVISA(t == nil or t.carga == true, "no dice que fue bajo una pantalla de carga")
  REVISA(e().tirones[1].ms == 300, "un tirón bajo la pantalla de carga quedó primero")
  Me.Salir()
  local texto = table.concat(Me.Texto(1), "\n")
  print("MEDIDA texto: " .. texto:gsub("\n", " | "))
  REVISA(texto:find("Rutas/Planes.lua:1234", 1, true), "/alfa rendimiento no dice la causa")
end)

PASO("vigilar no deja basura en cada cuadro", function()
  local marco
  for _, f in ipairs(ALL_FRAMES()) do
    local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
    if fn and debug.getinfo(fn, "S").short_src:find("Medidas.lua", 1, true) then marco = fn end
  end
  REVISA(marco, "no hallé el OnUpdate de Medidas") if not marco then return end
  marco(nil, 0.016) marco(nil, 0.016)
  collectgarbage() collectgarbage("stop")
  local a = collectgarbage("count")
  for _ = 1, 1000 do marco(nil, 0.016) end
  local kb = collectgarbage("count") - a
  collectgarbage("restart")
  REVISA(kb < 1, format("1000 cuadros dejaron %.1f KB", kb))
end)

PASO("«¿fue ligera?» de /alfa confirmar: se marca sola con una sesión de 20 minutos, y si no, dice qué", function()
  local function punto() for _, p in ipairs(N.PuntosPorProbar and N.PuntosPorProbar() or {}) do if p.id == "ligera.fondo" then return p end end end
  local p = punto()
  REVISA(p and p.solo and p.paso ~= "", "/alfa confirmar no trae «ligera.fondo» entre lo que se marca jugando")
  if not (p and Me.Ligera) then return end
  local l, v = Me.Entradas(), tostring(N.version or "dev")
  local function sesion(o)
    local x = { v = v, sesion = 1500, fin = { pk = 60, de = "Alfa" }, tarea = 7.6 }
    for k, val in pairs(o or {}) do x[k] = val end
    table.insert(l, #l, x) -- (la de ahora sigue al final)
    local e, d = Me.Ligera()
    table.remove(l, #l - 1)
    return e, d or ""
  end
  REVISA(Me.Ligera() == nil, "sin una sesión larga ya dice algo")
  REVISA(sesion({ sesion = 900 }) == nil and sesion({ v = "1.7.0" }) == nil, "valió una sesión corta o de otra versión")
  REVISA(sesion({ fin = false }) == nil, "valió una sesión que el juego no midió")
  local e, d = sesion()
  REVISA(e == "si" and d:find("25 min", 1, true), format("una sesión ligera no se marca: %s (%s)", tostring(e), d))
  e, d = sesion({ tareaP = 21.8, tareaDe = "Alfa_Rutas/Tareas.lua «hacer:armar»" })
  REVISA(e == "no" and d:find("21.8", 1, true) and d:find("hacer:armar", 1, true), format("un fondo de 21.8 ms: %s (%s)", tostring(e), d))
  e, d = sesion({ tirones = { { ms = 281, de = "Alfa", s = 128 } } })
  REVISA(e == "no" and d:find("281", 1, true), format("un cuadro de 281 ms sin causa: %s (%s)", tostring(e), d))
  e, d = sesion({ tirones = { { ms = 281, de = "Alfa", q = "ZONE_CHANGED #2", qm = 8, s = 128 } } })
  REVISA(e == "no", "una causa de 8 ms dio por explicado un cuadro de 281")
  e, d = sesion({ tirones = { { ms = 281, de = "Alfa", q = "/alfa rendimiento", qm = 260, s = 128 } } })
  REVISA(e == "si" and d:find("/alfa rendimiento", 1, true), format("un cuadro con su causa: %s (%s)", tostring(e), d))
  REVISA(sesion({ tirones = { { ms = 400, de = "Alfa", carga = true, s = 60 } } }) == "si", "uno que tapó la pantalla de carga cuenta en contra")
  -- la de ahora: con 20 minutos jugados ya se sabe, sin salir (los cuadros de esta prueba: 300 ms con su causa, 90 sin ella)
  CUADRO_JUEGO(1300)
  N.Tarea.Reiniciar()
  REVISA(Me.Ligera() == nil, "sin nada de fondo en la sesión ya dice algo")
  N.Tarea.Cerrar(N.Tarea.Abrir() - 3)
  e, d = Me.Ligera()
  print("MEDIDA ligera, ahora: " .. tostring(e) .. " " .. tostring(d))
  REVISA(e ~= nil, "con más de 20 minutos jugados no dice nada")
  N.Tarea.Cerrar(N.Tarea.Abrir() - 30, "Alfa_Rutas/Tareas.lua «prueba»")
  N.RevisarPorProbar()
  p = punto()
  REVISA(p.estado == "no" and tostring(p.detalle):find("«prueba»", 1, true), format("no se marcó sola: %s (%s)", tostring(p.estado), tostring(p.detalle)))
  N.Tarea.Reiniciar()
end)

-- Los jalones de un clic que se hallaron en el banco ------------------------------------------------------------
local AD, Ru = AlfaDatos, NS_OF("Alfa_Rutas")
AD.Cargar()
local leidas = {}
for _, k in ipairs({ "Info", "Mision" }) do
  local f = AD[k]
  AD[k] = function(...) leidas[k] = (leidas[k] or 0) + 1 return f(...) end
end

PASO("«Reparar», la primera vez, no lee la ficha de todas las criaturas, y encuentra lo mismo", function()
  local Cb = Ru.CercaBuscar
  Cb.Olvidar()
  leidas.Info = 0
  local p = Cb.Find("repair")
  local n = leidas.Info
  print("MEDIDA fichas leídas al tocar «Reparar»: " .. n)
  REVISA(type(p) == "table" and p.map and p.x, "no halló dónde reparar")
  REVISA(n < 2500, format("leyó %d fichas de criaturas de un jalón", n))
  -- quién repara, como siempre: la ficha de cada quien
  local a, b = {}, {}
  AD.Cada("pnj_info", function(id) local i = AD.Info(id) if i and i.es and i.es.repara then a[#a + 1] = id end end)
  for _, id in ipairs(AD.Papel and AD.Papel("repara") or {}) do b[#b + 1] = id end
  REVISA(#a > 100 and table.concat(a, ",") == table.concat(b, ","), format("quién repara salió distinto: %d y %d", #a, #b))
end)

PASO("la guía de un oficio y una misión excluyente no arman las 4 400 misiones", function()
  local Of = Ru.OficiosGuia
  leidas.Mision = 0
  local q = Of.MisionRango(AD, 356, 225, { fac = "A" })
  print("MEDIDA misiones leídas por la guía de Pesca: " .. leidas.Mision)
  REVISA(q and q.id, "la guía de Pesca se quedó sin la misión de Artesano")
  REVISA(leidas.Mision < 600, format("leyó %d misiones", leidas.Mision))
  for _, par in ipairs({ { 13, function(m) return type(m.oficio) == "table" and #m.oficio > 0 end }, { 10, function(m) return m.exclusiva ~= nil end } }) do
    local a = {}
    AD.Cada("misiones", function(id) if par[2](AD.Mision(id)) then a[#a + 1] = id end end)
    local b = {}
    AD.Cada("misiones", function(id) b[#b + 1] = id end, par[1])
    REVISA(#a > 50 and table.concat(a, ",") == table.concat(b, ","), format("campo %d: %d a mano, %d de la pasada", par[1], #a, #b))
  end
  local Mi = NS_OF("Alfa_Comodidades")
  local f = Mi.CierraOtras or (Mi.Misiones and Mi.Misiones.CierraOtras)
  REVISA(f, "falta CierraOtras") if not f then return end
  leidas.Mision = 0
  f(235)
  print("MEDIDA misiones leídas por una excluyente: " .. leidas.Mision)
  REVISA(leidas.Mision < 1200, format("una misión excluyente leyó %d misiones", leidas.Mision))
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)

PRUEBA_FIN()
