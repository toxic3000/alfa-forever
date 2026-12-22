-- banco: BANCO_COMPLETAS=1
-- Prueba de la 1.4.3: Lya y Hoy (agente lya).
--
-- Lo que se revisa (docs/PLAN-1.4.3.md):
--   71 Lya no repite el mismo dato en la misma semana (lo pedido, sí).
--   76 su ánimo: contenta al subir, preocupada al caer seguido, cansada de noche.
--   79 tu descanso: «traes descanso», «se te acabó» con la posada más cercana.
--   77 tus logros de Alfa: lo que ya tenías sin festejo, uno nuevo festejado, su ventana.
--   22 lo esencial en un minuto (nivel 1): la oferta y sus cuatro pasos.
--   27 los ajustes para tu nivel (20): «Prepáralo» y «Como estaba».
--   21 lo nuevo para ti: según tu clase (sanador o no) y tus etiquetas.
--   72 Lya comenta tu ficha («ya casi tienes tu montura»), una vez por tema al día.
--   74 tu montura en Hoy: niveles y oro que faltan; la de clase de paladín.
--   73 tu plan de 30 minutos en «Para ti ahora», empezado de un clic.
--   60 tu oro por hora en Hoy (de Comercio si lo da; si no, de Bolsas).
--   75 un consejo por jefe en la mazmorra, nunca en combate.
--   78 tu historia para Discord, sin tu nombre ni colores del juego.
--   80 «Cuánto habla Lya» con tres niveles claros.
PRUEBA_AREA("1.4.3 lya")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Ly = NS_OF("Alfa_Lya")
local In = NS_OF("Alfa_Inicio")
local Ce = Ly.Cerebro
-- puente 1.5.0 (U7): de fábrica Lya ahora dice solo «Lo importante»; estas
-- pruebas son de su plática de siempre, en «Acompáñame» (lya.frecuencia = muchos).
N.Set("lya", "frecuencia", "muchos")
local datos = function() return N.DatosPersonaje("lya") end

-- Lo que dice Lya, sin pasar por su globo (para mirar el texto y sus botones).
local dichos = {}
local function conLya(fn)
  local activa, visible, decir = Ce.Activa, Ly.UI.Visible, Ce.Decir
  Ce.Activa = function() return true end
  Ly.UI.Visible = function() return true end
  Ce.Decir = function(c) dichos[#dichos + 1] = c return true end
  local ok, e = pcall(fn)
  Ce.Activa, Ly.UI.Visible, Ce.Decir = activa, visible, decir
  if not ok then error(e) end
end
local function dijo(patron, desde)
  for i = (desde or 0) + 1, #dichos do
    local t = dichos[i].texto
    if type(t) == "string" and t:find(patron, 1, true) then return dichos[i] end
  end
  return nil
end
local function boton(c, texto)
  for _, a in ipairs(c and c.acciones or {}) do if a.texto == texto then return a.fn end end
  return nil
end

PASO("los módulos nuevos están cargados", function()
  for _, k in ipairs({ "Memoria", "Animo", "Descanso", "Logros", "Esencial", "Sugerencias", "LoNuevo", "Jefes", "TuFicha", "Compartir" }) do
    REVISA(type(Ly[k]) == "table", "falta Alfa_Lya/" .. k .. ".lua")
  end
  REVISA(type(In.Montura) == "table" and type(In.ParaTi) == "table", "faltan Inicio/Montura.lua o ParaTi.lua")
  for _, f in ipairs({ "LoNuevoParaTi", "Esencial", "EsencialPendiente", "AjustesNivel", "AplicarAjustesNivel", "ComentarFicha", "Animo", "Logros", "Descanso", "HistoriaParaDiscord" }) do
    REVISA(type(AlfaLya[f]) == "function", "AlfaLya." .. f .. " no existe")
  end
  for _, k in ipairs({ "animo", "descanso", "logros", "jefes" }) do REVISA(A.Get("lya." .. k) == true, "lya." .. k .. " no viene prendido") end
  REVISA(A.Get("inicio.montura") == true, "inicio.montura no viene prendido")
end)

---------------------------------------------------------------------------
PASO("71: un dato no se repite en la misma semana (lo pedido, sí)", function()
  Ly.Memoria.Olvidar()
  local t = "Dato de prueba: los lobos de Elwynn cazan de noche."
  local real = Ly.UI.Hablar
  local hablo = 0
  Ly.UI.Hablar = function() hablo = hablo + 1 end
  local function decir(c) TIEMPO(400) return Ce.Decir(c) end
  local ok1 = decir({ texto = t, clase = "charla" })
  local ok2, por2 = decir({ texto = t, clase = "charla" })
  local ok3 = decir({ texto = t, clase = "charla", pedido = true })
  -- Ocho días después, ya puede.
  datos().semana[t] = (GetServerTime() - 8 * 24 * 3600)
  local ok4 = decir({ texto = t, clase = "charla" })
  -- Un consejo (sin clase) no cuenta: tiene sus 3 veces de siempre.
  local otro = "Consejo de prueba que no es plática."
  decir({ texto = otro })
  local ok5 = decir({ texto = otro })
  Ly.UI.Hablar = real
  REVISA(ok1 == true, "la primera vez no lo dijo")
  REVISA(ok2 == false and por2 == "semana", "lo repitió en la misma semana (" .. tostring(por2) .. ")")
  REVISA(ok3 == true, "pedido con clic no lo dijo")
  REVISA(ok4 == true, "pasada la semana no lo dijo")
  REVISA(ok5 == true, "la memoria de la semana calló un consejo de los de siempre")
  REVISA(AlfaLya.YaLoDijo(t) == true, "AlfaLya.YaLoDijo no lo recuerda")
end)

---------------------------------------------------------------------------
PASO("76: su ánimo según tu día", function()
  local An = Ly.Animo
  An.Olvidar()
  local realDate = date
  date = function(f, t) if f == "%H" then return "15" end return realDate(f, t) end
  REVISA(An.Estado().clave == "tranquila", "sin nada, no está tranquila: " .. An.Estado().clave)
  FIRE_EVENT("PLAYER_LEVEL_UP", 24)
  REVISA(An.Estado().clave == "contenta", "al subir de nivel no se puso contenta")
  REVISA((An.Linea() or ""):find("contenta", 1, true), "su cuadro no dice que está contenta")
  local poses, alegres = 0, 0
  for _ = 1, 40 do
    local p = An.Pose()
    if p then poses = poses + 1 if p == "cola" or p == "correr" or p == "saltar" then alegres = alegres + 1 end end
  end
  REVISA(poses > 0 and alegres == poses, "contenta no se mueve como contenta")
  FIRE_EVENT("PLAYER_DEAD") FIRE_EVENT("PLAYER_DEAD")
  REVISA(An.Estado().clave == "preocupada", "dos caídas seguidas y no se preocupó")
  An.Olvidar()
  date = function(f, t) if f == "%H" then return "23" end return realDate(f, t) end
  REVISA(An.Estado().clave == "cansada", "a las 23 h no está cansada")
  A.Set("lya.animo", false)
  REVISA(An.Estado().clave == "tranquila" and An.Pose() == nil, "con su ánimo apagado sigue cambiando")
  A.Set("lya.animo", nil)
  date = realDate
  An.Olvidar()
end)

---------------------------------------------------------------------------
PASO("79: tu descanso y la posada más cercana", function()
  local De = Ly.Descanso
  local gx = GetXPExhaustion
  GetXPExhaustion = function() return 8000 end
  De.Reiniciar(GetServerTime() - 3600)
  local n = #dichos
  conLya(function() De.Revisar() end)
  REVISA(dijo("80 %", n), "con 80 % de descanso no dijo «traes descanso»")
  GetXPExhaustion = function() return nil end
  n = #dichos
  conLya(function() De.Revisar() end)
  local c = dijo("posada", n)
  REVISA(c, "al acabarse el descanso no sugirió la posada")
  if rawget(_G, "AlfaCerca") then REVISA(boton(c, Ly.L["Llévame a la posada"]), "sin «Llévame a la posada»") end
  n = #dichos
  conLya(function() De.Revisar() end)
  REVISA(#dichos == n, "lo repitió en la misma sesión")
  -- Nivel máximo: nada.
  local ul = UnitLevel
  UnitLevel = function() return 60 end
  REVISA(De.Leer() == nil, "en el nivel 60 cuenta el descanso")
  UnitLevel = ul
  GetXPExhaustion = gx
end)

---------------------------------------------------------------------------
PASO("77: tus logros de Alfa", function()
  local Lo = Ly.Logros
  Lo.Olvidar()
  local t = Ly.Temporada.Libro()
  t.misiones = 150
  local n = #dichos
  conLya(function() Lo.Revisar() end)
  REVISA(#dichos == n, "festejó lo que ya tenías al empezar")
  local ganados = Lo.Cuantos()
  REVISA(ganados >= 1, "lo que ya tenías no quedó ganado")
  t.misiones = 600
  conLya(function() Lo.Revisar() end)
  local c = dijo(Ly.L["Quinientas misiones"], n)
  REVISA(c and c.importante, "el logro nuevo no lo festejó (o no es de lo importante)")
  REVISA(Lo.Cuantos() == ganados + 1, "el logro nuevo no se guardó")
  local sig = Lo.Siguientes(3)
  REVISA(#sig == 3 and sig[1].meta, "los que vienen no salen")
  Lo.Abrir()
  TIEMPO(0.5)
  local v = Lo.Ventana()
  REVISA(v and v:IsShown(), "/alfa logros no abrió su ventana")
  if v then v:Cerrar() end
end)

---------------------------------------------------------------------------
PASO("22: lo esencial en un minuto, con un personaje de nivel 1", function()
  local Es = Ly.Esencial
  local ul = UnitLevel
  UnitLevel = function() return 1 end
  datos().esencial = nil
  datos().presentada = true
  Es.Reiniciar()
  REVISA(AlfaLya.EsencialPendiente() == true, "a nivel 1 no le toca lo esencial")
  local n = #dichos
  conLya(function() Es.Ofrecer() end)
  local c = dijo(Ly.L["Enséñame"] and "esencial", n)
  REVISA(c and boton(c, Ly.L["Enséñame"]), "no ofreció «Enséñame»")
  local pasos = 0
  conLya(function()
    local fn = boton(c, Ly.L["Enséñame"])
    if fn then fn() end
    for _ = 1, 6 do
      local ul2 = dichos[#dichos]
      pasos = pasos + 1
      local sig = boton(ul2, Ly.L["Siguiente"]) or boton(ul2, Ly.L["Abrir Hoy"])
      if not sig then break end
      sig()
    end
  end)
  REVISA(pasos == 4, "lo esencial no tiene sus cuatro pasos (" .. pasos .. ")")
  REVISA(dijo(Ly.L["tecla M"] and "(tecla M)", n) or dijo("M", n), "no enseñó el mapa")
  REVISA(datos().esencial == "visto" and not AlfaLya.EsencialPendiente(), "lo esencial no quedó visto")
  local cerrar = N.CerrarVentana
  if cerrar then pcall(cerrar) end
  UnitLevel = ul
end)

---------------------------------------------------------------------------
PASO("27: al llegar a 20, los ajustes para las mazmorras", function()
  local Su = Ly.Sugerencias
  datos().sugeridos = nil
  Su.Reiniciar()
  A.Set("combate.salDeAhi", false)
  A.Set("inicio.listoAuto", false)
  local n = #dichos
  conLya(function()
    Su.AlSubir(20)
    RUN_TIMERS(30)
  end)
  local c = dijo("20", n)
  REVISA(c and boton(c, Ly.L["Prepáralo"]), "a nivel 20 Lya no ofreció preparar Alfa")
  REVISA(AlfaLya.AjustesNivel() ~= nil, "lo pendiente no sale para Hoy")
  conLya(function() local fn = boton(c, Ly.L["Prepáralo"]) if fn then fn() end end)
  REVISA(A.Get("combate.salDeAhi") == true and A.Get("inicio.listoAuto") == true, "«Prepáralo» no prendió lo de las mazmorras")
  REVISA(AlfaLya.AjustesNivel() == nil, "ya contestado y sigue pendiente")
  local listo = dichos[#dichos]
  conLya(function() local fn = boton(listo, Ly.L["Como estaba"]) if fn then fn() end end)
  REVISA(A.Get("combate.salDeAhi") == false and A.Get("inicio.listoAuto") == false, "«Como estaba» no lo dejó igual que antes")
  A.Set("combate.salDeAhi", nil)
  A.Set("inicio.listoAuto", nil)
  -- Un nivel sin nada que cambiar no pregunta.
  datos().sugeridos = nil
  n = #dichos
  conLya(function() Su.AlSubir(23) RUN_TIMERS(30) end)
  local ofrecio = false
  for i = n + 1, #dichos do if boton(dichos[i], Ly.L["Prepáralo"]) then ofrecio = true end end
  REVISA(not ofrecio, "a nivel 23 ofreció ajustes")
end)

---------------------------------------------------------------------------
PASO("21: lo nuevo para ti, según tu clase", function()
  local uc = UnitClass
  UnitClass = function() return "Sacerdote", "PRIEST", 5 end
  -- (1.4.5: sin lista, solo la versión de ahora; aquí, los puntos de la 1.4.3)
  local cura = AlfaLya.LoNuevoParaTi(AlfaLya.LoNuevoTodos("1.4.3"), 20)
  UnitClass = function() return "Guerrero", "WARRIOR", 1 end
  local guerrero = AlfaLya.LoNuevoParaTi(AlfaLya.LoNuevoTodos("1.4.3"), 20)
  local function tiene(l, patron) for _, p in ipairs(l) do if p.texto:find(patron, 1, true) then return true end end return false end
  REVISA(tiene(cura, "Sanando"), "al sacerdote no le sale lo de sanar")
  REVISA(not tiene(guerrero, "Sanando"), "al guerrero le sale lo de sanar")
  local fuera = AlfaLya.LoNuevoParaTi({ { texto = "Para brujos", clases = { "WARLOCK" } }, { texto = "Para todos" }, { texto = "Para guerreros", clases = { "WARRIOR" } } }, 5)
  REVISA(#fuera == 2 and fuera[1].texto == "Para guerreros", "las etiquetas de clase no ordenan ni filtran")
  REVISA(#AlfaLya.LoNuevoParaTi(nil, 2) <= 2, "no respeta cuántos le pides")
  UnitClass = uc
end)

---------------------------------------------------------------------------
PASO("74 y 72: tu montura y lo que Lya dice de tu ficha", function()
  local Mo = In.Montura
  local ul, gm = UnitLevel, GetMoney
  UnitLevel = function() return 39 end
  GetMoney = function() return 500000 end -- 50 de oro
  local e = Mo.Estado()
  REVISA(e and e.meta and e.faltanNiveles == 1 and e.faltaOro == 500000, "la montura no cuenta 1 nivel y 50 de oro")
  local t = Mo.Tarjeta()
  REVISA(t and t.progreso and t.progreso.total == 100 and t.progreso.actual == 50, "su barra no va en 50 de 100 de oro")
  datos().fichaDicho = nil
  local n = #dichos
  conLya(function() AlfaLya.ComentarFicha({ nivel = 39, oficios = {}, xp = {} }) end)
  REVISA(dijo("montura", n), "Lya no comentó la montura en tu ficha")
  n = #dichos
  conLya(function() AlfaLya.ComentarFicha({ nivel = 39, oficios = {}, xp = {} }) end)
  REVISA(not dijo("montura", n), "repitió lo de la montura el mismo día")
  -- Paladín: la suya es de clase, sin oro.
  local uc = UnitClass
  UnitClass = function() return "Paladín", "PALADIN", 2 end
  e = Mo.Estado()
  REVISA(e.meta.clase and e.faltaOro == 0, "al paladín le cobra la montura")
  UnitClass = uc
  -- Con montura no sale.
  local real = Mo.Equitacion
  Mo.Equitacion = function() return 75 end
  REVISA(Mo.Tarjeta() == nil, "con montura sigue saliendo la tarjeta")
  Mo.Equitacion = real
  -- Nivel 20: todavía no.
  UnitLevel = function() return 20 end
  REVISA(Mo.Tarjeta() == nil, "a nivel 20 ya sale la montura")
  UnitLevel, GetMoney = ul, gm
end)

---------------------------------------------------------------------------
PASO("73 y 60: «Para ti ahora» con tu plan de 30 minutos, y tu oro por hora", function()
  local Pt = In.ParaTi
  Pt.Olvidar()
  local TM = In.Tiempo
  if TM.Dejar then TM.Dejar() end
  local lista = Pt.Tarjetas()
  local plan
  for _, x in ipairs(lista) do if x.clave == "plan30" then plan = x end end
  REVISA(plan and plan.accion, "no sale «Tu plan de 30 minutos»")
  if plan then
    plan.accion.alClic()
    REVISA(TM.Actual() ~= nil, "«Empezar» no empezó el plan")
    local otra = false
    for _, x in ipairs(Pt.Tarjetas()) do if x.clave == "plan30" then otra = true end end
    REVISA(not otra, "con el plan en marcha sigue ofreciendo otro")
    TM.Dejar()
  end
  -- Oro por hora: el de Comercio manda; sin él, el de Bolsas.
  local Co = rawget(_G, "AlfaComercio")
  local tenia = Co and Co.OroPorHora
  AlfaComercio = Co or {}
  AlfaComercio.OroPorHora = function() return { porHora = 250000, caza = 150000, pesca = 100000, segundos = 3600 } end
  local c = In.Pagina.OroPorHora()
  REVISA(c and c.valor and c.texto:find("cazando", 1, true) and c.texto:find("pescando", 1, true), "la tarjeta de oro por hora no dice cazando y pescando")
  AlfaComercio.OroPorHora = function() return 0 end
  REVISA(In.Pagina.OroPorHora() == nil, "sin nada ganado sale el oro por hora")
  AlfaComercio.OroPorHora = nil
  local Bo = rawget(_G, "AlfaBolsas")
  if Bo then
    local s = Bo.Sesion
    Bo.Sesion = function() return { porHora = 120000, segundos = 1800 } end
    local b = In.Pagina.OroPorHora()
    REVISA(b and b.valor, "sin Comercio no usa el oro por hora de Bolsas")
    Bo.Sesion = s
  end
  AlfaComercio.OroPorHora = tenia
  if not Co then AlfaComercio = nil end
end)

---------------------------------------------------------------------------
PASO("Hoy: «Para ti ahora» se ve y nada se corta", function()
  local ul = UnitLevel
  UnitLevel = function() return 38 end
  In.ParaTi.Olvidar()
  N.Abrir("dia") -- (1.5.9: lo de Hoy vive en «Cómo voy»)
  TIEMPO(1)
  local P = In.Pagina
  REVISA(P.paraTi and P.paraTi:IsShown(), "«Para ti ahora» no se ve en Hoy")
  local n = P.paraTi and #P.paraTi.Rejilla.elementos or 0
  REVISA(n >= 2, "«Para ti ahora» tiene " .. n .. " tarjetas (esperaba el plan y la montura)")
  N.CerrarVentana()
  UnitLevel = ul
end)

---------------------------------------------------------------------------
PASO("75: un consejo para el siguiente jefe, nunca en combate", function()
  local Je = Ly.Jefes
  local ii, mz = IsInInstance, rawget(_G, "AlfaMazmorras")
  IsInInstance = function() return true, "party" end
  local Mz = mz or {}
  AlfaMazmorras = Mz
  local dentro, consejo = Mz.Dentro, Mz.ConsejoJefe
  Mz.Dentro = function() return { key = "prueba", nombre = "Minas", jefe = { nombre = "Rebobinador", n = 2, total = 5 }, total = 5 } end
  Je.Olvidar()
  local icl = InCombatLockdown
  InCombatLockdown = function() return true end
  local n = #dichos
  conLya(function() Je.Revisar() end)
  REVISA(#dichos == n, "habló de un jefe en combate")
  InCombatLockdown = icl
  conLya(function() Je.Revisar() end)
  local c = dijo("Rebobinador", n)
  REVISA(c and c.texto:find("(2 de 5)", 1, true) and c.enMazmorra, "no dijo cuál jefe sigue con su número")
  n = #dichos
  conLya(function() Je.Revisar() end)
  REVISA(#dichos == n, "repitió el consejo del mismo jefe")
  -- Con los consejos de Mazmorras, el suyo.
  Mz.ConsejoJefe = function(key, num, papel) return "Corten su lanzamiento de " .. papel .. "." end
  Mz.Dentro = function() return { key = "prueba", jefe = { nombre = "Otro", n = 3, total = 5 }, total = 5 } end
  conLya(function() Je.Revisar() end)
  REVISA(dijo("Corten su lanzamiento", n), "no usó el consejo de Mazmorras")
  Mz.Dentro, Mz.ConsejoJefe = dentro, consejo
  if not mz then AlfaMazmorras = nil end
  IsInInstance = ii
end)

---------------------------------------------------------------------------
PASO("78: tu historia para Discord", function()
  local Di = Ly.Diario
  local h = datos().historia
  if type(h) ~= "table" or not h.empezado then Di.Empezar() end
  Di.Anotar({ clave = "prueba143", t = "Lobato cazó a |cffff0000Hogger|r", l = "Con su manada de Lobato-Reino." , festejo = false })
  local t = AlfaLya.HistoriaParaDiscord()
  REVISA(t:find("**", 1, true), "no lleva el título para Discord")
  REVISA(not t:find("Lobato", 1, true), "lleva el nombre de tu personaje")
  REVISA(not t:find("|c", 1, true) and not t:find("|r", 1, true), "lleva colores del juego")
  REVISA(t:find("Hogger", 1, true), "no lleva tu historia")
  AlfaLya.CopiarHistoria()
  TIEMPO(0.3)
  local v = Ly.Compartir.Ventana()
  REVISA(v and v:IsShown(), "no abrió el cuadro para copiar")
  if v then v:Cerrar() end
end)

---------------------------------------------------------------------------
PASO("80: «Cuánto habla Lya» con tres niveles y su página", function()
  A.Set("lya.frecuencia", "pocos")
  N.Abrir("lya")
  TIEMPO(1)
  REVISA(Ly.paginaUI and Ly.paginaUI.logros, "la página de Lya no tiene «Tus logros de Alfa»")
  A.Set("lya.frecuencia", nil)
  N.CerrarVentana()
end)

---------------------------------------------------------------------------
-- Del agente de Comercio: el globo de Lya quedaba encima de «Enviar» del
-- buzón (1024x768, escala 1,2). Aunque no atrape el clic, se aparta.
PASO("el globo de Lya se aparta del buzón abierto", function()
  TIEMPO(400)
  Ce.Decir({ texto = "Una prueba del globo junto al buzón.", pedido = true, segundos = 20 })
  TIEMPO_CORTO(0.3)
  local g = Ly.UI.Globo and Ly.UI.Globo()
  REVISA(g and g:IsShown(), "Lya no habló")
  if not (g and g:IsShown()) then return end
  local l, b, w, h = g:GetRect()
  local mf = rawget(_G, "MailFrame") or CreateFrame("Frame", "MailFrame", UIParent)
  mf:ClearAllPoints()
  mf:SetSize(w + 20, h + 20)
  mf:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l - 10, b - 10)
  mf:Show()
  REVISA(Ly.UI.TapaJuego == nil or Ly.UI.TapaJuego() == "MailFrame", "la prueba no puso el buzón encima del globo")
  FIRE_EVENT("MAIL_SHOW")
  if Ly.UI.Acomodar then Ly.UI.Acomodar() end -- (lo que hace MAIL_SHOW al ratito; el banco no corre ese reloj sin cerrar el globo)
  REVISA(Ly.UI.TapaJuego and Ly.UI.TapaJuego() == nil, "el globo sigue encima del buzón")
  mf:Hide()
  Ly.UI.Callar(true)
end)

---------------------------------------------------------------------------
-- Bug encontrado al hacer la 1.4.3: «local _, x = UnitClass and UnitClass()»
-- se queda solo con el primer valor (el nombre), así que la clase salía nil.
-- En Comida.lua, sin UnitPowerMax, nadie «necesitaba agua» (ni el mago).
PASO("bug: sin UnitPowerMax, el mago sí necesita agua", function()
  local Co = In.Comida
  local upm, uc = UnitPowerMax, UnitClass
  UnitPowerMax = nil
  UnitClass = function() return "Mago", "MAGE", 8 end
  local mago = Co.NecesitaAgua()
  UnitClass = function() return "Guerrero", "WARRIOR", 1 end
  local guerrero = Co.NecesitaAgua()
  UnitPowerMax, UnitClass = upm, uc
  REVISA(mago == true, "el mago no necesita agua (la clase se leyó mal)")
  REVISA(guerrero == false, "el guerrero necesita agua")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
