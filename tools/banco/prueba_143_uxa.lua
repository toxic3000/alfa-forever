-- banco: BANCO_COMPLETAS=1
-- Prueba de la 1.4.3: 25 mejoras de experiencia (agente uxa).
--
-- Áreas: Núcleo (Kit), Bienvenida, Hoy, Lya, Comodidades, Vista y la ventana
-- del motor (motor/Alfa/UI). Cada mejora con su PASO (UX-A1..A25, ver
-- docs/notas-1.4.3/uxa.md). Lo que antes molestaba, dicho como lo vería el jugador.
PRUEBA_AREA("1.4.3 uxa")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local O = A.UI.Options
local Ly = NS_OF("Alfa_Lya")
local In = NS_OF("Alfa_Inicio")
local Bv = NS_OF("Alfa_Bienvenida")
local Cm = NS_OF("Alfa_Comodidades")
local Vi = NS_OF("Alfa_Vista")

-- Lo que Alfa escribe en tu chat y los avisos que saca.
local impreso, avisos = {}, {}
local imprimirReal, avisoReal = N.Imprimir, K.Aviso
N.Imprimir = function(...)
  local t = {}
  for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end
  impreso[#impreso + 1] = table.concat(t, " ")
  return imprimirReal(...)
end
K.Aviso = function(o, ...)
  avisos[#avisos + 1] = o
  return avisoReal(o, ...)
end
local function imprimio(patron, desde)
  for i = (desde or 0) + 1, #impreso do if impreso[i]:find(patron, 1, true) then return impreso[i] end end
  return nil
end
local function aviso(patron, desde)
  for i = (desde or 0) + 1, #avisos do
    local o = avisos[i]
    local t = (o.titulo or "") .. " " .. (o.texto or "")
    if t:find(patron, 1, true) then return o end
  end
  return nil
end
-- ¿Hay un texto así a la vista en algún marco?
local function aLaVista(t)
  for _, f in ipairs(ALL_FRAMES()) do
    if f.IsVisible and f:IsVisible() and f.GetRegions then
      for _, r in ipairs({ f:GetRegions() }) do
        if r.GetText and r:GetText() == t and r:IsVisible() then return true end
      end
    end
  end
  return false
end
local function enter(buscador)
  local e = buscador and buscador.Campo
  local fn = e and e:GetScript("OnEnterPressed")
  if fn then fn(e) end
end

---------------------------------------------------------------------------
PASO("UX-A1: cada página recuerda su pestaña", function()
  A.UI.ShowOptions("comodidades")
  local win = rawget(_G, "AlfaOptions")
  local b2 = win and win.tabButtons and win.tabButtons[2]
  REVISA(b2 and b2.psKey, "Comodidades no tiene una segunda pestaña para probar")
  if not (b2 and b2.psKey) then return end
  O.Select("comodidades", b2.psKey)
  O.Select("inicio")
  O.Select("comodidades")
  local p, t = O.PestanaActual()
  REVISA(p == "comodidades" and t == b2.psKey, "al volver a Comodidades abre en «" .. tostring(t) .. "», no en la pestaña donde te quedaste («" .. tostring(b2.psKey) .. "»)")
  -- Una pestaña pedida a propósito sigue mandando.
  local b1 = win.tabButtons[1]
  O.Select("comodidades", b1.psKey)
  local _, t2 = O.PestanaActual()
  REVISA(t2 == b1.psKey, "pedir la primera pestaña no la abre")
  O.Select("comodidades", b2.psKey)
end)

PASO("UX-A2: tras /reload, Alfa abre donde lo dejaste", function()
  local cs = NS_OF("Alfa").CharState()
  REVISA(type(cs.ui) == "table" and cs.ui.optionsPage == "comodidades", "la página vista no quedó guardada en el personaje")
  REVISA(cs.ui.optionsTabs and cs.ui.optionsTabs.comodidades ~= nil, "la pestaña no quedó guardada en el personaje")
  -- Como un /reload: se olvida lo de la sesión y se vuelve a abrir sin página.
  local win = rawget(_G, "AlfaOptions")
  win:Hide()
  O.ultimaVista, O.ultimaPestana = nil, nil
  A.UI.ShowOptions()
  local p, t = O.PestanaActual()
  REVISA(p == "comodidades", "tras /reload abre en «" .. tostring(p) .. "», no en la página que dejaste")
  REVISA(t == cs.ui.optionsTabs.comodidades, "tras /reload la pestaña no es la que dejaste")
  win:Hide()
end)

PASO("UX-A3: Enter en «Pregúntale a Lya» y en «Comandos» usa el primer resultado", function()
  AlfaLya.Buscar("bolsas")
  local Gi = Ly.Guia
  Gi.Dicha = nil
  enter(Gi.Buscador())
  REVISA(Gi.Dicha ~= nil, "Enter en el buscador de Lya no contestó la primera pregunta")
  local w = rawget(_G, "AlfaLyaGuia")
  if w then w:Hide() end
  local Co = N.Comandos
  Co.Abrir()
  Co.Buscador():SetTexto("ficha")
  TIEMPO_CORTO(0.5)
  local escrito
  local real = Co.Escribir
  Co.Escribir = function(n) escrito = n end
  enter(Co.Buscador())
  Co.Escribir = real
  REVISA(escrito == "ficha", "Enter en Comandos no dejó escrito el primero (salió: " .. tostring(escrito) .. ")")
  local wc = rawget(_G, "AlfaComandos")
  if wc then wc:Hide() end
end)

PASO("UX-A4: un desplegable con lo elegido cortado lo dice completo", function()
  local d = K.Desplegable(UIParent, { ancho = 90 })
  local largo = "Una opción con un nombre muy, muy largo para esta caja"
  d:SetOpciones({ { valor = 1, texto = largo }, { valor = 2, texto = "Sí" } })
  d:SetValor(1)
  local i = rawget(d, "alfaInfo")
  REVISA(i and i[1] == largo, "el texto cortado del desplegable no se puede leer completo")
  d:SetValor(2)
  REVISA(not (i and i[1]), "un texto que sí cabe sigue con su globo")
  d:Hide()
end)

PASO("UX-A5: una tarjeta con el título cortado lo dice completo", function()
  local c = K.Tarjeta(UIParent, { variante = "compacta" })
  local largo = "Un título larguísimo que de ninguna manera cabe en una tarjeta tan angosta"
  c:Set({ icono = "ic-info", titulo = largo, texto = "Algo" })
  c:Acomodar(220)
  local i = rawget(c, "alfaInfo")
  REVISA(i and i[1] == largo, "el título cortado de la tarjeta no se puede leer completo")
  c:Set({ icono = "ic-info", titulo = "Corto", texto = "Algo" })
  c:Acomodar(400)
  REVISA(not (i and i[1]), "un título que cabe sigue con su globo")
  -- La ayuda que pone quien la arma manda.
  c:Set({ icono = "ic-info", titulo = largo, ayuda = "mía" })
  c:Acomodar(220)
  REVISA(i and i[2] == "mía", "la ayuda propia de la tarjeta se perdió")
  c:Hide()
end)

if CON_MOTOR() then
PASO("UX-A6: la lista de pasos dice que tiene clic derecho", function()
  local SL = A.UI.StepList
  local W = NS_OF("Alfa").Widgets
  if type(AlfaRuta) ~= "table" or type(AlfaRuta.EmpezarDesde) ~= "function" then
    AlfaRuta = type(AlfaRuta) == "table" and AlfaRuta or {}
    AlfaRuta.EmpezarDesde = AlfaRuta.EmpezarDesde or function() end
  end
  SL.Toggle(true)
  TIEMPO(1)
  local r
  for _, x in pairs(SL.rows or {}) do if x.GetScript and x:GetScript("OnEnter") then r = x break end end
  REVISA(r ~= nil, "no hay filas en la lista de pasos para probar")
  if not r then return end
  local lineas
  local real = W.Tooltip
  W.Tooltip = function(_, _, _, l) lineas = l end
  r:GetScript("OnEnter")(r)
  W.Tooltip = real
  local hay = false
  for _, l in ipairs(lineas or {}) do
    local t = type(l) == "table" and l[1] or l
    if type(t) == "string" and t:find("Clic derecho", 1, true) then hay = true end
  end
  REVISA(hay, "el globo de un paso no dice que el clic derecho empieza desde ahí")
  SL.Toggle(false)
end)
else
  RETIRADO("UX-A6: la lista de pasos de la ventana de guía del motor (UI/StepList.lua, retirada)", "prueba_150_ventana_c.lua (los pasos en la página Ruta)")
end

PASO("UX-A7: /alfa lya con una palabra que no existe no esconde a Lya", function()
  local antes = A.Get("lya.mostrar")
  local n = #impreso
  A.RunCommand("lya histroias")
  REVISA(A.Get("lya.mostrar") == antes, "«/alfa lya histroias» cambió si Lya se ve (antes la mandaba a descansar)")
  REVISA(imprimio("No conozco", n) and imprimio("historias", n), "no dice qué palabras entiende")
  -- «mostrar» con Lya a la vista no la esconde.
  N.Set("lya", "mostrar", true)
  A.RunCommand("lya mostrar")
  REVISA(N.Get("lya", "mostrar") ~= false, "«/alfa lya mostrar» la escondió")
  -- Sin palabra, como siempre: alterna.
  A.RunCommand("lya")
  REVISA(N.Get("lya", "mostrar") == false, "«/alfa lya» ya no la manda a descansar")
  A.RunCommand("lya")
  REVISA(N.Get("lya", "mostrar") ~= false, "«/alfa lya» otra vez no la trae")
end)

PASO("UX-A8: /alfa ayuda <algo> abre la ayuda ya buscando", function()
  A.RunCommand("ayuda reparar")
  local b = Ly.Guia.Buscador()
  REVISA(b and b:Texto() == "reparar", "«/alfa ayuda reparar» no buscó «reparar» (está: " .. tostring(b and b:Texto()) .. ")")
  A.RunCommand("lya ayuda bolsas")
  REVISA(b and b:Texto() == "bolsas", "«/alfa lya ayuda bolsas» no buscó «bolsas»")
  local w = rawget(_G, "AlfaLyaGuia")
  if w then w:Hide() end
end)

PASO("UX-A9: Historias sin coincidencias ofrece quitar los filtros", function()
  local Hv = Ly.VentanaHistorias
  REVISA(Hv ~= nil, "la ventana de Historias no tiene «Quitar filtros»")
  if not Hv then return end
  Hv.Abrir()
  local w = rawget(_G, "AlfaLyaHistorias")
  -- Busca algo que no está en ninguna historia.
  local buscador
  for _, f in ipairs(ALL_FRAMES()) do
    if f.Campo and f.SetTexto and f.alCambiar and f:IsVisible() and w and f:GetParent() and f:GetParent():GetParent() == w then buscador = f end
  end
  if buscador then buscador:SetTexto("zzzqqq") TIEMPO(1) end
  REVISA(buscador ~= nil, "no encontré el buscador de Historias")
  REVISA(aLaVista("Ninguna historia coincide"), "sin coincidencias sigue diciendo «Aún no hay historias»")
  Hv.QuitarFiltros()
  REVISA(not aLaVista("Ninguna historia coincide"), "«Quitar filtros» no volvió a la lista de siempre")
  if w then w:Hide() end
end)

PASO("UX-A10: desde el «?» de una página, «Ver todas» trae las demás preguntas", function()
  local Gi = Ly.Guia
  Gi.Abrir(nil, "bolsas")
  local hay = aLaVista("Ver todas")
  REVISA(hay, "la ayuda abierta desde una página no ofrece «Ver todas»")
  local w = rawget(_G, "AlfaLyaGuia")
  if w then w:Hide() end
  Gi.Abrir()
  REVISA(not aLaVista("Ver todas"), "sin página, «Ver todas» no debería salir")
  if w then w:Hide() end
end)

PASO("UX-A11: la ficha abre en la vista que dejaste", function()
  local Fi = In.Ficha
  Fi.Abrir("todos")
  local v = Fi.Ventana()
  v:Hide()
  A.RunCommand("ficha")
  REVISA(N.Datos("inicio").fichaVista == "todos", "la ficha no recordó «Tus personajes»")
  -- /alfa ficha sin nada ya no la regresa a «Tu personaje».
  REVISA(Fi.VistaRecordada() == "todos", "la vista recordada no es «todos»")
  v:Hide()
  Fi.Abrir("yo")
  REVISA(N.Datos("inicio").fichaVista == "yo", "pedir «yo» no se recuerda")
  v:Hide()
end)

PASO("UX-A12: «Tomar foto» en combate dice por qué no", function()
  local Fi = In.Ficha
  Fi.Abrir("yo")
  local real = InCombatLockdown
  InCombatLockdown = function() return true end
  local n = #impreso
  local ok = Fi.Foto()
  InCombatLockdown = real
  REVISA(ok == false, "en combate tomó la foto")
  -- (1.4.8, U26: y la toma al terminar la pelea.)
  REVISA(imprimio("termine la pelea", n), "en combate «Tomar foto» no dice nada")
  Fi.Ventana():Hide()
end)

PASO("UX-A13: el tiempo jugado se pone al día y explica el «—»", function()
  local Fi = In.Ficha
  local J = In.Jugado
  local real = J.Datos
  J.Datos = function() return nil end
  Fi.Abrir("yo")
  REVISA(aLaVista("—"), "sin tiempo jugado no sale «—»")
  local con = false
  for _, f in ipairs(ALL_FRAMES()) do
    local i = rawget(f, "alfaInfo")
    if f:IsVisible() and i and type(i[2]) == "string" and i[2]:find("/played", 1, true) then con = true end
  end
  REVISA(con, "el «—» del tiempo jugado no dice cómo llenarlo")
  -- Llega la respuesta: la ficha se repinta sola.
  J.Datos = function() return { total = 3 * 86400 + 4 * 3600 } end
  A.Fire("INICIO_JUGADO")
  REVISA(aLaVista(J.Corto(3 * 86400 + 4 * 3600)), "la ficha no se puso al día al llegar el tiempo jugado (o no usa el formato de Hoy)")
  J.Datos = real
  Fi.Ventana():Hide()
end)

PASO("UX-A14: «Te queda poca XP descansada» lleva a la posada", function()
  local Av = In.Aviso
  local real = Av.Mostrar
  local visto
  Av.Mostrar = function(o) if o.clave == "descansoBajo" then visto = o end end
  A.Set("inicio.recDescanso", true)
  local gx, rest = GetXPExhaustion, IsResting
  IsResting = function() return false end
  GetXPExhaustion = function() return (UnitXPMax("player") or 1000) * 0.2 end
  FIRE_EVENT("UPDATE_EXHAUSTION")
  GetXPExhaustion = function() return (UnitXPMax("player") or 1000) * 0.01 end
  FIRE_EVENT("UPDATE_EXHAUSTION")
  GetXPExhaustion, IsResting = gx, rest
  Av.Mostrar = real
  REVISA(visto ~= nil, "no salió el aviso de poca XP descansada")
  local b = visto and visto.botones and visto.botones[1]
  REVISA(b and b.texto and b.texto:find("posada", 1, true), "el aviso de poca XP descansada no ofrece ir a la posada")
end)

PASO("UX-A15: «Tus personajes» con uno solo dice cómo se llena", function()
  local Fi = In.Ficha
  local real = Fi.Personajes
  Fi.Personajes = function() return { { clave = "Lobato-Reino", nombre = "Lobato", nivel = 23, oro = 100 } } end
  Fi.Abrir("todos")
  REVISA(aLaVista("Entra una vez con cada uno de tus personajes y aparecen aquí, con su oro, su nivel y sus oficios."), "con un solo personaje no dice cómo aparecen los demás")
  Fi.Personajes = function() return { { clave = "A-R", nombre = "A", nivel = 2 }, { clave = "B-R", nombre = "B", nivel = 3 } } end
  Fi.Pintar()
  REVISA(not aLaVista("Entra una vez con cada uno de tus personajes y aparecen aquí, con su oro, su nivel y sus oficios."), "con dos personajes sigue la pista")
  Fi.Personajes = real
  Fi.Ventana():Hide()
  Fi.Abrir("yo")
  Fi.Ventana():Hide()
end)

PASO("UX-A16: «Para subir de nivel» con «—» dice por qué", function()
  local S = In.Sesion
  local real = S.Estado
  local Sb = In.Subir
  local realSb = Sb and Sb.Datos
  S.Estado = function() local e = real() e.subir = nil e.maximo = false return e end
  if Sb then Sb.Datos = function() return nil end end
  local ok, lista = pcall(In.Pagina.Numeros)
  S.Estado = real
  if Sb then Sb.Datos = realSb end
  REVISA(ok and type(lista) == "table", "no pude leer «Hoy en números»: " .. tostring(lista))
  local x
  for _, d in ipairs(type(lista) == "table" and lista or {}) do if d.titulo == "Para subir de nivel" then x = d end end
  REVISA(x and x.ayuda and x.ayuda:find("El tiempo sale cuando Alfa conoce tu ritmo: gana un poco de XP.", 1, true), "el «—» de «Para subir de nivel» no dice cuándo sale")
end)

PASO("UX-A17: de tu temporada a tus logros, y de vuelta", function()
  local Vt, Lo = Ly.VentanaTemporada, Ly.Logros
  Vt.Abrir()
  REVISA(aLaVista("Ver mis logros"), "la temporada no tiene «Ver mis logros»")
  local w = rawget(_G, "AlfaLyaTemporada")
  Lo.Abrir()
  REVISA(aLaVista("Ver mi temporada"), "tus logros no tienen «Ver mi temporada»")
  for _, n in ipairs({ "AlfaLyaLogros", "AlfaLyaTemporada" }) do local f = rawget(_G, n) if f then f:Hide() end end
  for _, f in ipairs(K.VENTANAS or {}) do if f:IsShown() then f:Hide() end end
end)

PASO("UX-A18: usar un perfil guarda antes lo de ahora", function()
  local Pf = Bv.Perfiles
  Pf.Guardar("Prueba uxa")
  local antes = A.Get("lya.mostrar")
  A.Set("lya.mostrar", not antes)
  REVISA(Pf.Aplicar("Prueba uxa"), "no se pudo usar el perfil")
  local hay = false
  for _, n in ipairs(Pf.Lista()) do if n == Pf.ANTES then hay = true end end
  REVISA(hay, "usar un perfil no dejó «Antes de usar un perfil» (lo de antes se perdía)")
  Pf.Borrar("Prueba uxa")
  Pf.Borrar(Pf.ANTES)
end)

PASO("UX-A19: «Escuchar» el sonido de los susurros", function()
  local tocado
  local real = PlaySound
  PlaySound = function(s) tocado = s end
  local ok = Cm.Charla.ProbarSonido()
  PlaySound = real
  REVISA(ok and tocado ~= nil, "«Escuchar» no tocó el sonido de los susurros")
end)

PASO("UX-A20: el recorrido empieza en Hoy aunque lo pidas desde otra página", function()
  local Rc = Bv.Recorrido
  A.UI.ShowOptions("bienvenida")
  Rc.Empezar()
  TIEMPO(1)
  REVISA(Rc.PaginaActual() == "inicio", "el recorrido empezó en «" .. tostring(Rc.PaginaActual()) .. "», no en Hoy")
  local n = #impreso
  Rc.Terminar()
  -- Saltarlo dice cómo verlo otra vez (el botón «Saltar» de Lya).
  local saltar
  local Lya = AlfaLya
  local decir, visible = Lya.Decir, Lya.Visible
  Lya.Visible = function() return true end
  Lya.Decir = function(_, o) for _, a in ipairs(o.acciones or {}) do if a.texto == "Saltar" then saltar = a.fn end end return true end
  Rc.Empezar(true)
  TIEMPO_CORTO(0.3)
  Lya.Decir, Lya.Visible = decir, visible
  REVISA(saltar ~= nil, "no encontré el botón «Saltar» del recorrido")
  if saltar then saltar() end
  REVISA(imprimio("/alfa recorrido", n), "saltar el recorrido no dice cómo verlo otra vez")
  local win = rawget(_G, "AlfaOptions")
  if win then win:Hide() end
end)

PASO("UX-A21: «Respaldos» sin ninguno lo explica", function()
  local real = N.Respaldos
  N.Respaldos = function() return {} end
  Bv.masCopias = true -- (1.7.9, 67: plegada; aquí, con «Más»)
  A.UI.ShowOptions("bienvenida")
  TIEMPO(1)
  local win = rawget(_G, "AlfaOptions")
  O.Select("bienvenida")
  REVISA(aLaVista("Aún no hay respaldos"), "sin respaldos, la sección no dice nada")
  N.Respaldos = real
  if win then win:Hide() end
end)

PASO("UX-A22: «Respaldar ahora» que falla lo dice", function()
  local real = N.Respaldar
  N.Respaldar = function() return false end
  local n = #avisos
  Bv.Respaldos.Ahora()
  N.Respaldar = real
  REVISA(aviso("No pude respaldar", n), "si no pudo respaldar, el botón no dice nada")
end)

PASO("UX-A23: guardar otra vez tu configuración dice que se puso al día", function()
  local Pf = Bv.Perfiles
  local nombre = Pf.NombreSugerido()
  Pf.Guardar(nombre)
  -- El botón de la página: lo busca por su texto en Estilo y sonido.
  A.UI.ShowOptions("bienvenida")
  O.Select("bienvenida")
  TIEMPO(1)
  local boton
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() and f.Texto and f.Texto.GetText and f.Texto:GetText() == "Guardar" and f:GetScript("OnClick") then boton = f end
  end
  REVISA(boton ~= nil, "no encontré «Guardar» en Estilo y sonido")
  local n = #avisos
  if boton then boton:Click() end
  REVISA(aviso("Perfil al día", n), "guardar sobre un perfil que ya existía dice «Perfil guardado» como si fuera nuevo")
  Pf.Borrar(nombre)
  local win = rawget(_G, "AlfaOptions")
  if win then win:Hide() end
end)

PASO("UX-A24: /alfa pantallas <distribución> sin pantallas puestas dice qué hacer", function()
  local Es = Bv.Escritorio
  local d = Es.Distribuciones and Es.Distribuciones()[1]
  REVISA(d ~= nil, "no hay distribuciones de Dos pantallas")
  if not d then return end
  local n = #impreso
  A.RunCommand("pantallas " .. d.id)
  REVISA(imprimio("/alfa pantallas", n), "sin Dos pantallas puesto, «/alfa pantallas " .. d.id .. "» no dice nada")
end)

PASO("UX-A25: Vista sin resultados ofrece borrar la búsqueda", function()
  local V = Vi.Ventana
  V.Abrir()
  V.Buscar:SetTexto("zzzqqq")
  TIEMPO(1)
  REVISA(aLaVista("Borrar la búsqueda"), "«Nada coincide» no ofrece borrar la búsqueda")
  local acc = V.Vacio and V.Vacio.Accion
  if acc and acc.alClic then acc.alClic() end
  REVISA(V.Buscar:Texto() == "", "«Borrar la búsqueda» no la borró")
  V.Cerrar()
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function()
  for _, f in ipairs(K.VENTANAS or {}) do if f:IsShown() then f:Hide() end end
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

N.Imprimir, K.Aviso = imprimirReal, avisoReal
PRUEBA_FIN()
