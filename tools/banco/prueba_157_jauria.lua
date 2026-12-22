-- Prueba de la 1.5.7, equipo 7 (jauria): La Jauría y lo propio de Forever.
--
-- Del análisis (docs/notas-1.5.7/analisis-contenido.md); con el código de la
-- 1.5.6 todo esto falla (no existía):
--   P4  La Jauría con una sola pregunta: «¿Compartes con tu hermandad tu clase,
--       nivel, semana y logros?» prende los cuatro (botín, semana, logros y
--       «¿Quién tiene…?») con «Deshacer», nunca la ubicación; el censo lleva un
--       5.º campo con lo que comparte cada lobo (y los Alfa de antes se siguen
--       leyendo); cada sección dice cuántos comparten o se pliega a una línea;
--       nada sale al chat de nadie.
--   C10 La meta de la manada: «Esta semana, entre todos: 110 misiones (115)»,
--       con su barra, armada con la semana pasada +10 %, y Lya la festeja una vez.
--   C7  Las historias de Forever (Alfa_Datos/Historia.lua, que nadie enseñaba):
--       «5 de 11» y la siguiente con «Llévame» en Hoy; Lya festeja al terminar una.
--   C6  Los retos del Legado en tu camino: el reto con lo que te falta más a la
--       mano, con «Guíame»; una línea de Lya al avanzarlo; su punto en /alfa confirmar.
--   C8  La fiesta de hoy: con el calendario en fiesta, sus misiones a tu nivel y
--       quién te las da, con «Guíame»; sin fiesta no sale nada.
PRUEBA_AREA("1.5.7 jauria")

-- En una hermandad, nivel 42.
function IsInGuild() return true end
function GetNumGuildMembers() return 0 end
UnitLevel = function() return 42 end
C_GuildInfo = C_GuildInfo or {}
C_GuildInfo.MemberExistsByName = function() return true end
-- Nada de Alfa debe escribir en el chat de nadie (regla 3 de REGLAS-BLIZZARD.md).
local alChat = {}
SendChatMessage = function(...) alChat[#alChat + 1] = { ... } end
C_ChatInfo.SendChatMessage = function(...) alChat[#alChat + 1] = { ... } end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
local MN = NS_OF("Alfa_Manada")
local RU = NS_OF("Alfa_Rutas")
local Bv = NS_OF("Alfa_Bienvenida")
local CUATRO = { "botinCompartir", "semanaCompartir", "logrosCompartir", "quienTiene" }

local function texto(fs) return fs and fs.GetText and fs:GetText() or "" end
local function textosDe(f)
  local t = {}
  local function ver(x, d)
    if d > 40 or not x:IsShown() then return end
    if x._kind == "FontString" and type(x._text) == "string" then t[#t + 1] = x._text end
    for _, h in ipairs(rawget(x, "_children") or {}) do ver(h, d + 1) end
  end
  if f then ver(f, 0) end
  return table.concat(t, "\n")
end
local function cuatro(v) for _, c in ipairs(CUATRO) do N.Set("manada", c, v) end end
local function prendidos()
  local n = 0
  for _, c in ipairs(CUATRO) do if N.Get("manada", c) then n = n + 1 end end
  return n
end
local function buscar(lista, campo, trozo)
  for _, t in ipairs(lista or {}) do
    if tostring(t[campo] or ""):find(trozo, 1, true) then return t end
  end
  return nil
end

---------------------------------------------------------------------------
-- P4: una sola pregunta
---------------------------------------------------------------------------
PASO("P4: una pregunta prende los cuatro, nunca la ubicación, y «Deshacer» vuelve", function()
  local Mn = rawget(_G, "AlfaManada")
  REVISA(type(Mn.CompartirHermandad) == "function", "falta AlfaManada.CompartirHermandad (la pregunta única)")
  if type(Mn.CompartirHermandad) ~= "function" then return end
  cuatro(false)
  N.Set("manada", "compartir", false)
  N.Datos("manada").hermandadPreguntado = nil
  local avisos = {}
  CON(K, { Aviso = function(o) avisos[#avisos + 1] = o return {} end }, function()
    Mn.CompartirHermandad(true)
    REVISA(prendidos() == 4, "«Sí, con mi hermandad» no prendió los cuatro: " .. prendidos())
    REVISA(N.Get("manada", "compartir") == false, "compartir con la hermandad prendió tu ubicación")
    REVISA(N.Datos("manada").hermandadPreguntado == true, "no quedó anotado que ya contestaste")
    REVISA(Mn.CompartesHermandad() == "todo", "CompartesHermandad no dice «todo»")
    local a = avisos[#avisos]
    REVISA(a and a.accion and a.accion.texto == "Deshacer", "sin «Deshacer» al compartir")
    if a and a.accion then a.accion.alClic() end
    REVISA(prendidos() == 0, "«Deshacer» no volvió a como estaba: " .. prendidos())
  end)
  -- «Solo mi versión de Alfa» los apaga (y lo anota).
  cuatro(true)
  Mn.CompartirHermandad(false, { aviso = false })
  REVISA(prendidos() == 0 and Mn.CompartesHermandad() == "nada", "«Solo mi versión de Alfa» no los apagó")
  -- La pregunta del asistente usa las mismas palabras y guarda igual.
  local h = Bv.PreguntaHermandad and Bv.PreguntaHermandad()
  REVISA(h and #h.opciones == 2 and h.titulo:find("hermandad", 1, true), "el asistente no trae la pregunta de la hermandad")
  if h then
    h.guardar(true, { aviso = false })
    REVISA(h.leer() == true and prendidos() == 4, "la pregunta del asistente no prende los cuatro")
    h.guardar(false, { aviso = false })
  end
end)

PASO("P4: el censo dice lo que compartes y se leen los dos formatos", function()
  local Ce = MN.Censo
  cuatro(false)
  N.Set("manada", "botinCompartir", true)
  N.Set("manada", "semanaCompartir", true)
  N.Set("manada", "compartir", false)
  local m = Ce.Mensaje()
  print("   el censo: " .. m)
  local campos = {}
  for p in (m .. "|"):gmatch("([^|]*)|") do campos[#campos + 1] = p end
  REVISA(campos[1] == "v" and campos[4] == "0", "el censo cambió su forma de antes (o dice tu mapa): " .. m)
  REVISA(campos[5] == "bs", "el censo no lleva lo que compartes con tu hermandad (5.º campo): " .. m)
  -- Sin compartir nada, el mensaje de siempre (4 campos: un Alfa de antes lo lee igual).
  cuatro(false)
  REVISA(Ce.Mensaje():match("^v|[^|]+|0|0$"), "sin compartir nada el censo cambió de forma: " .. Ce.Mensaje())
  -- Lo que llega: uno nuevo, uno nuevo que no comparte nada, uno de antes y uno raro.
  local d = N.Datos("manada")
  d.censo = {}
  Ce.AlMensaje("nuevo", "Nuevo-Reino", { "v", "1.5.7", "30", "0", "sl" }, "GUILD")
  Ce.AlMensaje("nada", "Nada-Reino", { "v", "1.5.7", "25", "0" }, "GUILD")
  Ce.AlMensaje("viejo", "Viejo-Reino", { "v", "1.5.6", "28", "0" }, "GUILD")
  Ce.AlMensaje("raro", "Raro-Reino", { "v", "1.5.7", "20", "0", "<b>s|" }, "GUILD")
  REVISA(d.censo.nuevo and d.censo.nuevo.comparte == "sl", "no se anotó lo que comparte un lobo con Alfa 1.5.7")
  REVISA(d.censo.nada and d.censo.nada.comparte == "", "un lobo con Alfa 1.5.7 que no comparte nada no se cuenta como tal")
  REVISA(d.censo.viejo and d.censo.viejo.version == "1.5.6" and d.censo.viejo.comparte == nil, "un lobo con un Alfa de antes ya no se lee bien")
  REVISA(d.censo.raro and d.censo.raro.comparte == nil, "se anotó un 5.º campo raro")
  local Hm = MN.Hermandad
  if Hm then
    Hm.Olvidar()
    local n, total = Hm.Comparten("s")
    REVISA(n == 1 and total == 2, "cuántos comparten su semana: " .. tostring(n) .. " de " .. tostring(total) .. " (el Alfa de antes no cuenta)")
    local t = Hm.TextoCuantos("s") or ""
    print("   «" .. t .. "»")
    REVISA(t:find("1 de 2", 1, true), "la frase de cuántos comparten: " .. t)
  end
end)

PASO("P4: la página pregunta, cuenta quién comparte o se pliega", function()
  local P = MN.Pagina
  local Hm = MN.Hermandad
  cuatro(false)
  N.Datos("manada").hermandadPreguntado = nil
  local d = N.Datos("manada")
  d.censo = { nadie = { nombre = "Nadie", version = "1.5.7", t = time(), comparte = "" } }
  if Hm then Hm.Olvidar() end
  P.PlegarMas(true)
  N.Abrir("manada")
  RUN_TIMERS(3)
  local ui = P.ui or {}
  REVISA(ui.hermandad and ui.hermandad:IsShown(), "arriba de la página no sale la pregunta de la hermandad")
  -- Nadie comparte su semana y tú tampoco: una línea con su botón.
  local s = ui.semana
  local fila = s and s.filas and s.filas[1]
  REVISA(s and s.alfaN == 1 and fila and fila.B1:IsShown(), "«La semana de la manada» no se pliega a tu fila con «Compartir con mi hermandad» cuando nadie la comparte")
  REVISA(s and not s.Orden:IsShown(), "plegada, la semana sigue con sus botones de ordenar")
  local q = ui.quienTiene
  REVISA(q and not q.Que:IsShown() and q.VacioBoton:IsShown(), "«¿Quién tiene…?» no se pliega cuando nadie contesta")
  print("   la semana plegada: «" .. texto(s and s.Titulo) .. "»")
  -- Clic en «Sí, con mi hermandad»: los cuatro y la tarjeta se va.
  if ui.hermandad and ui.hermandad.Si then
    CON(K, { Aviso = function() return {} end }, function()
      ui.hermandad.Si:Click()
      RUN_TIMERS(2)
    end)
    REVISA(prendidos() == 4, "el botón de la tarjeta no prendió los cuatro")
    REVISA(not ui.hermandad:IsShown(), "la pregunta sigue arriba después de contestarla")
  end
  -- Con un lobo que sí comparte su semana, la sección lo dice.
  d.censo.ana = { nombre = "Ana", version = "1.5.7", t = time(), comparte = "s" }
  if Hm then Hm.Olvidar() end
  MN.Avisar()
  RUN_TIMERS(2)
  local t = texto(s and s.Texto)
  print("   la semana: «" .. t:sub(1, 160) .. "»")
  REVISA(t:find("1 de 2 lobos", 1, true), "la semana no dice cuántos lobos la comparten: " .. t)
  -- La fila de los ajustes con «Cambiar».
  REVISA(ui.filaHermandad and ui.filaHermandad.alfaDatos and tostring(ui.filaHermandad.alfaDatos.texto):find("hermandad", 1, true),
    "los ajustes no traen «Compartir con mi hermandad»")
  P.PlegarMas(false)
  d.censo = {}
  cuatro(false)
end)

PASO("P4: la pregunta también en el asistente, bajo la del mapa", function()
  Bv.AbrirVentana("asistente")
  RUN_TIMERS(1)
  local v = rawget(_G, "AlfaBienvenidaVentana")
  local c = v and v.alfaCorto
  if not (c and c.pasos) then REVISA(false, "no se abrió la bienvenida corta") return end
  c:Ir(#c.pasos)
  RUN_TIMERS(1)
  local t = textosDe(v)
  REVISA(t:find("¿Compartes con tu hermandad", 1, true) ~= nil, "el paso de La Jauría del asistente no pregunta por la hermandad")
  REVISA(t:find("Solo mi versión de Alfa", 1, true) ~= nil and t:find("Sí, con mi hermandad", 1, true) ~= nil, "faltan las dos respuestas")
  v:Cerrar()
  RUN_TIMERS(1)
end)

---------------------------------------------------------------------------
-- C10: la meta de la manada
---------------------------------------------------------------------------
PASO("C10: la meta de la manada sale de la semana pasada y Lya la festeja una vez", function()
  local Lo = MN.Logros
  REVISA(Lo and type(Lo.MetaManada) == "function", "falta la meta de la manada (Lo.MetaManada)")
  if not (Lo and Lo.MetaManada) then return end
  local d = N.Datos("manada")
  local s = Lo.NumeroSemana()
  N.Set("manada", "semanaCompartir", true)
  -- Solo tú: falta otro lobo.
  d.semanaManada, d.semanaCuenta, d.metaManada = {}, nil, nil
  d.semanaPasada = { s = s - 1, misiones = 100, lobos = 2 }
  local r = Lo.MetaManada()
  REVISA(r.estado == "faltan" and r.faltanLobos == 1, "solo tú: la meta no dice que falta otro lobo: " .. tostring(r.estado))
  -- Con Ana: la semana pasada fueron 100, la meta es 110.
  local w = Lo.Semana()
  w.misiones = 10
  d.semanaManada = { ana = { s = s, nombre = "Ana", misiones = 40, raros = 0, mazmorras = 0, niveles = 0 } }
  r = Lo.MetaManada()
  REVISA(r.estado == "activa" and r.meta == 110 and r.llevan == 50, ("la meta: %s %s (%s)"):format(tostring(r.estado), tostring(r.meta), tostring(r.llevan)))
  REVISA((Lo.TextoMeta(r) or ""):find("110 misiones (50)", 1, true), "el texto de la meta: " .. tostring(Lo.TextoMeta(r)))
  -- La página: el texto y la barra.
  local P = MN.Pagina
  P.verCompleta = true -- (1.9.1, 42)
  P.PlegarMas(true)
  N.Abrir("manada")
  RUN_TIMERS(3)
  local b = P.ui and P.ui.semana
  REVISA(b and b.Meta and b.Meta:IsShown() and texto(b.Meta):find("110", 1, true), "«La semana de la manada» no enseña la meta")
  REVISA(b and b.Barra and b.Barra:IsShown(), "la meta va sin su barra")
  -- Se cumple: Lya lo festeja una sola vez.
  local dijo = 0
  CON(AlfaLya, { FestejarMetaManada = function() dijo = dijo + 1 return true end }, function()
    d.semanaManada.ana.misiones = 105
    REVISA(Lo.RevisarMetaManada() == true and dijo == 1, "Lya no festejó la meta cumplida")
    REVISA(Lo.RevisarMetaManada() == false and dijo == 1, "Lya festejó la meta dos veces")
  end)
  P.PlegarMas(false)
  d.semanaManada, d.semanaCuenta, d.metaManada, d.semanaPasada = {}, nil, nil, nil
  w.misiones = 0
  N.Set("manada", "semanaCompartir", false)
end)

---------------------------------------------------------------------------
-- C7: las historias de Forever
---------------------------------------------------------------------------
local LINEAS = {
  { id = 5963, misiones = { 91564 } },
  { id = 6026, misiones = { 92742, 92744, 92745, 92747, 92748, 92749, 92750, 92751, 92752, 92753, 92819 } },
  { id = 6293, misiones = { 96912, 96913, 96914, 96915, 96916, 96917, 96918, 96919, 96920, 96921 } },
}
local LINEA_DE = {}
for _, l in ipairs(LINEAS) do for i, q in ipairs(l.misiones) do LINEA_DE[q] = { l.id, i } end end
local NOMBRES = { [6026] = "La sombra sobre Poniente", [6293] = "Las arenas de Tanaris" }
local HECHAS = {}
for i = 1, 5 do HECHAS[LINEAS[2].misiones[i]] = true end
local function conHistorias(fn)
  local QL = C_QuestLog
  C_QuestLine = { GetQuestLineInfo = function(q)
    local l = LINEA_DE[q]
    local n = l and NOMBRES[l[1]]
    return n and { questLineName = n, questName = "Misión " .. q, questLineID = l[1], questID = q } or nil
  end }
  CON(QL, { IsQuestFlaggedCompleted = function(q) return HECHAS[q] == true end,
    GetTitleForQuestID = function(q) return "Misión " .. q end }, function()
    CON(AlfaDatos, {
      LineasHistoria = function() return LINEAS end,
      LineaDeMision = function(q) local l = LINEA_DE[q] if l then return l[1], l[2] end end,
      ZonasMision = function(q)
        local l = LINEA_DE[q]
        if not l then return {} end
        local mapa = l[1] == 6293 and 1446 or 1436
        return { { objetivo = "inicio", mapa = mapa, c = l[1] == 6293 and 1 or 0, wx = -10636, wy = 1180, puntos = {} } }
      end,
      EnMapa = function(c, wx, wy, mapa) return mapa, 52.5, 47.1 end,
      Listo = function() return true end,
    }, fn)
  end)
  C_QuestLine = nil
end

PASO("C7: las historias de Forever en Hoy, con «Llévame»", function()
  local R = rawget(_G, "AlfaRuta")
  REVISA(type(R.Historias) == "function" and type(R.HistoriaTarjeta) == "function", "falta AlfaRuta.Historias (las historias de Forever)")
  if type(R.Historias) ~= "function" then return end
  conHistorias(function()
    RU.Historias.Olvidar()
    local lista = R.Historias()
    REVISA(#lista == 2, "deben salir las 2 historias que el juego nombra: " .. #lista)
    local e = buscar(lista, "nombre", "Poniente")
    REVISA(e and e.hechas == 5 and e.total == 11 and e.siguiente and e.siguiente.qid == 92749, "«5 de 11» y la siguiente misión de la historia")
    local t = R.HistoriaTarjeta()
    REVISA(t and t.titulo == "La sombra sobre Poniente" and tostring(t.texto):find("5 de 11", 1, true) and t.accion, "la tarjeta de la historia: " .. tostring(t and t.texto))
    local pt = AlfaInicio.ParaTi()
    REVISA(buscar(pt, "sobre", "Historias de Forever"), "«Para ti ahora» no enseña la historia que llevas")
    -- «Llévame» pone la flecha donde empieza la siguiente.
    local viajes = {}
    CON(RU.IrMision, { Viajar = function(p, nombre) viajes[#viajes + 1] = { p = p, nombre = nombre } return {} end }, function()
      if t and t.accion then t.accion.alClic() end
    end)
    REVISA(#viajes == 1 and viajes[1].p.map == 1436 and viajes[1].nombre == "Misión 92749", "«Llévame» no llevó a la siguiente misión de la historia")
  end)
end)

PASO("C7: Lya festeja al terminar una historia, una vez", function()
  local Hs = RU.Historias
  if not Hs then REVISA(false, "falta Historias.lua") return end
  local fiesta = 0
  conHistorias(function()
    CON(AlfaLya, { FestejarHistoria = function(l, nombre) fiesta = fiesta + 1 return true end }, function()
      for i = 1, 9 do HECHAS[LINEAS[3].misiones[i]] = true end
      HECHAS[96921] = true
      FIRE_EVENT("QUEST_TURNED_IN", 96921, 100, 0)
      RUN_TIMERS(1)
      REVISA(fiesta == 1, "Lya no festejó la historia terminada: " .. fiesta)
      FIRE_EVENT("QUEST_TURNED_IN", 96921, 100, 0)
      RUN_TIMERS(1)
      REVISA(fiesta == 1, "Lya festejó dos veces la misma historia")
    end)
  end)
end)

---------------------------------------------------------------------------
-- C6: los retos del Legado en tu camino
---------------------------------------------------------------------------
local CRIT = {
  [500] = { { "Edwin VanCleef", 0, true, 639 }, { "Mutanus el Devorador", 0, false, 3654 }, { "Bazzalan", 0, false, 11519 } },
}
local function conLegado(fn)
  local g = {
    GetCategoryList = function() return { 92 } end,
    GetCategoryNumAchievements = function() return 2 end,
    GetAchievementInfo = function(cat, k)
      if k == 1 then return 500, "Mazmorras de 15 a 25", 1, false end
      return 501, "Nivel 25", 1, true
    end,
    GetAchievementNumCriteria = function(id) return CRIT[id] and #CRIT[id] or 0 end,
    GetAchievementCriteriaInfo = function(id, i)
      local c = CRIT[id] and CRIT[id][i]
      if not c then return nil end
      return c[1], c[2], c[3], c[3] and 1 or 0, 1, nil, 0, c[4], ""
    end,
  }
  local antes = {}
  for k, f in pairs(g) do antes[k] = rawget(_G, k) rawset(_G, k, f) end
  local ok, e = pcall(CON, AlfaDatos, {
    Lugares = function(ref)
      if ref == 3654 then return { { map = 1413, x = 46, y = 36 } } end
      return {}
    end,
    -- Bazzalan está dentro de una mazmorra: la flecha va a su entrada.
    Mundo = function(ref) if ref == 11519 then return { { c = 389, wx = 0, wy = 0 } } end return {} end,
    EntradaMazmorra = function(m) if m == 389 then return { map = 1454, x = 51, y = 49 } end end,
    Nombre = function(t, id) if t == "instancia" and id == 389 then return "Sima Ígnea" end end,
    Listo = function() return true end,
  }, fn)
  for k in pairs(g) do rawset(_G, k, antes[k]) end
  if not ok then error(e, 0) end
end

PASO("C6: el reto del Legado más a la mano, con «Guíame»", function()
  local R = rawget(_G, "AlfaRuta")
  REVISA(type(R.LegadoEnCamino) == "function", "falta AlfaRuta.LegadoEnCamino (los retos del Legado en tu camino)")
  if type(R.LegadoEnCamino) ~= "function" then return end
  conLegado(function()
    RU.Legado.Olvidar()
    local e = R.LegadoEnCamino()
    REVISA(e and e.id == 500 and e.faltan == 2 and e.total == 3, "el reto en tu camino: " .. tostring(e and e.nombre))
    REVISA(e and e.parte and e.parte.nombre == "Mutanus el Devorador" and e.parte.map == 1413, "lo más a la mano del reto: " .. tostring(e and e.parte and e.parte.nombre))
    local t = R.LegadoTarjeta()
    REVISA(t and t.sobre == "Reto del Legado" and tostring(t.texto):find("1 de 3", 1, true) and t.accion, "la tarjeta del reto: " .. tostring(t and t.texto))
    REVISA(buscar(AlfaInicio.ParaTi(), "sobre", "Reto del Legado"), "«Para ti ahora» no enseña el reto del Legado")
    local viajes = {}
    CON(RU.IrMision, { Viajar = function(p, nombre) viajes[#viajes + 1] = { p = p, nombre = nombre } return {} end }, function()
      if t and t.accion then t.accion.alClic() end
    end)
    REVISA(#viajes == 1 and viajes[1].p.map == 1413, "«Guíame» no puso la flecha en lo que falta del reto")
    -- Avanzas el reto: una línea de Lya.
    local dichos = {}
    CON(AlfaLya, { Decir = function(t) dichos[#dichos + 1] = t return true end }, function()
      FIRE_EVENT("CRITERIA_UPDATE")
      RUN_TIMERS(3)
      CRIT[500][2][3] = true
      FIRE_EVENT("CRITERIA_UPDATE")
      RUN_TIMERS(3)
    end)
    REVISA(#dichos == 1 and tostring(dichos[1]):find("2 de 3", 1, true), "al avanzar el reto Lya no lo dijo (o lo dijo de más): " .. #dichos)
    -- Lo que falta está dentro de una mazmorra: «Guíame» va a su entrada.
    RU.Legado.Olvidar()
    local e2 = R.LegadoEnCamino()
    REVISA(e2 and e2.parte and e2.parte.nombre == "Bazzalan" and e2.parte.map == 1454 and e2.parte.zona == "Sima Ígnea",
      "un jefe dentro de una mazmorra no lleva a su entrada: " .. tostring(e2 and e2.parte and e2.parte.zona))
    CRIT[500][2][3] = false
  end)
  local hay = false
  for _, p in ipairs(N.PuntosConfirmar and N.PuntosConfirmar() or {}) do if p.id == "rutas.legadoCamino" then hay = true end end
  REVISA(hay, "los retos del Legado no tienen su punto en /alfa confirmar")
end)

---------------------------------------------------------------------------
-- C8: la fiesta de hoy
---------------------------------------------------------------------------
local function conCalendario(eventos, fn)
  local g = {
    C_Calendar = { GetNumDayEvents = function() return #eventos end, GetDayEvent = function(_, _, i) return eventos[i] end,
      GetMonthInfo = function() return { month = 12, year = 2026 } end },
    C_DateAndTime = { GetCurrentCalendarTime = function() return { month = 12, year = 2026, monthDay = 2 } end },
  }
  local antes = {}
  for k, x in pairs(g) do antes[k] = rawget(_G, k) rawset(_G, k, x) end
  local ok, e = pcall(fn)
  for k in pairs(g) do rawset(_G, k, antes[k]) end
  if not ok then error(e, 0) end
end
local FIESTA = { misiones = { 8311, 8312, 8313 }, pnj = { 15197, 15198 } }
local function conDatosFiesta(fn)
  CON(AlfaDatos, {
    DeFiesta = function(id) if id == 324 then return FIESTA end return { misiones = {}, pnj = {} } end,
    Mision = function(q)
      if q == 8311 then return { id = q, min = 10, inicio = { 15000 } } end
      if q == 8312 then return { id = q, min = 55, inicio = { 15000 } } end -- (más alta que tu nivel)
      if q == 8313 then return { id = q, min = 1, inicio = { 15001 } } end
    end,
    Lado = function(q) if q == 8313 then return N.FaccionLetra() == "A" and "H" or "A" end return nil end, -- (del otro bando: no sale)
    Info = function(npc) if npc == 15197 then return { id = npc, es = { vende = true } } end return { id = npc, es = {} } end,
    Lugares = function(ref) return { { map = 1453, x = 60, y = 70 } } end,
    Nombre = function(tipo, id) return "Comerciante " .. id end,
    Listo = function() return true end,
  }, function()
    CON(RU, { LineaRecta = function() return 120 end, Aqui = function() return { map = 1453, x = 61, y = 70 } end }, fn)
  end)
end

PASO("C8: la fiesta de hoy en Hoy; sin fiesta, nada", function()
  local R = rawget(_G, "AlfaRuta")
  REVISA(type(R.FiestaTarjeta) == "function", "falta AlfaRuta.FiestaTarjeta (la fiesta de hoy)")
  if type(R.FiestaTarjeta) ~= "function" then return end
  conDatosFiesta(function()
    -- Sin fiesta en el calendario (y el 2 de diciembre no es de las de fecha fija).
    conCalendario({}, function()
      RU.Fiesta.Olvidar()
      REVISA(R.FiestaTarjeta() == nil, "sin fiesta salió la tarjeta de la fiesta")
    end)
    conCalendario({ { eventID = 324, title = "Halloween de Azeroth", calendarType = "HOLIDAY" } }, function()
      RU.Fiesta.Olvidar()
      local r = R.FiestaHoy()
      REVISA(r and #r.misiones == 1 and r.misiones[1].qid == 8311, "las misiones de la fiesta a tu nivel (y de tu bando): " .. tostring(r and #r.misiones))
      REVISA(r and #r.comerciantes == 1 and r.comerciantes[1].npc == 15197, "los comerciantes de la fiesta cerca")
      local t = R.FiestaTarjeta()
      REVISA(t and t.titulo == "Halloween de Azeroth" and tostring(t.texto):find("1 misión de la fiesta", 1, true) and t.accion,
        "la tarjeta de la fiesta: " .. tostring(t and t.texto))
      REVISA(buscar(AlfaInicio.ParaTi(), "sobre", "La fiesta de hoy"), "«Para ti ahora» no enseña la fiesta")
      local viajes = {}
      CON(RU.IrMision, { Viajar = function(p, nombre) viajes[#viajes + 1] = { p = p, nombre = nombre } return {} end }, function()
        if t and t.accion then t.accion.alClic() end
      end)
      REVISA(#viajes == 1 and viajes[1].p.map == 1453, "«Guíame» no llevó con quien da la misión de la fiesta")
      -- Lya lo cuenta en su línea de fiesta.
      local Ly = NS_OF("Alfa_Lya")
      local extra = Ly.Ahora and Ly.Ahora.LoDeLaFiesta and Ly.Ahora.LoDeLaFiesta()
      REVISA(extra and extra:find("1 misión de la fiesta", 1, true), "Lya no cuenta lo que hay en la fiesta: " .. tostring(extra))
    end)
  end)
  RU.Fiesta.Olvidar()
end)

---------------------------------------------------------------------------
-- Lo que cuesta (solo se imprime): Hoy repinta cada segundo; cada tarjeta se
-- arma una vez cada 30-60 s y lo demás sale de su caché.
---------------------------------------------------------------------------
PASO("medida: lo que cuestan las tarjetas de Forever en Hoy", function()
  local R = rawget(_G, "AlfaRuta")
  if not (R.HistoriaTarjeta and R.LegadoTarjeta and R.FiestaTarjeta) then return end
  local function medir(nombre, olvidar, fn, n)
    n = n or 50
    local t0 = os.clock()
    for _ = 1, n do olvidar() fn() end
    local frio = (os.clock() - t0) * 1000 / n
    t0 = os.clock()
    for _ = 1, n do fn() end
    local caliente = (os.clock() - t0) * 1000 / n
    print(("   MEDIDA %s: %.3f ms armada, %.4f ms de su caché"):format(nombre, frio, caliente))
  end
  conHistorias(function() medir("historia", RU.Historias.Olvidar, R.HistoriaTarjeta) end)
  conLegado(function() medir("legado", RU.Legado.Olvidar, R.LegadoTarjeta) end)
  conDatosFiesta(function()
    conCalendario({ { eventID = 324, title = "Halloween de Azeroth", calendarType = "HOLIDAY" } }, function()
      medir("fiesta", RU.Fiesta.Olvidar, R.FiestaTarjeta)
    end)
  end)
  RU.Historias.Olvidar() RU.Legado.Olvidar() RU.Fiesta.Olvidar()
  local Hm = MN.Hermandad
  local d = N.Datos("manada")
  d.censo = {}
  for i = 1, 300 do d.censo["lobo" .. i] = { nombre = "Lobo" .. i, version = "1.5.7", t = time(), comparte = (i % 3 == 0) and "bslt" or "" } end
  medir("censo de 300 lobos", Hm.Olvidar, function() Hm.TextoCuantos("s") end, 20)
  d.censo = {}
  Hm.Olvidar()
end)

---------------------------------------------------------------------------
-- Nada al chat
---------------------------------------------------------------------------
PASO("P4: nada sale al chat de otros jugadores", function()
  REVISA(#alChat == 0, "Alfa escribió en el chat " .. #alChat .. " veces")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function()
  local O = N.Ventana
  if O and O.frame and O.frame.Hide then O.frame:Hide() end
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
