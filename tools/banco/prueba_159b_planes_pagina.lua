-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9, segunda vuelta (equipo planes): Planes en el menú y su página.
--
-- Toxic: «no quites lo de los planes, es importante ese apartado». Planes vuelve al menú (después de
-- Misiones) con todo lo suyo junto: escribir qué quieres, tus planes (el que sigues primero, con su meta de
-- ahora, dónde y cuánto llevas), las plantillas y las guías que sigues. Falla con la 1.5.9 de antes.
PRUEBA_AREA("1.5.9b planes página")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local O = N.Ventana
local Ru = NS_OF("Alfa_Rutas")
local Pl, Cs, VC = Ru.Planes, Ru.Conseguir, Ru.VistaConseguir
FIEL_POSICION_MAPA(1424, 0.50, 0.57)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
RUN_TIMERS(3)
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()
C_Item = C_Item or {}
C_Item.GetItemCount = function() return 0 end
GetItemCount = C_Item.GetItemCount
for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
Ru.OficiosGuia.Nombre = function(l) return ({ [185] = "Cocina", [186] = "Minería", [356] = "Pesca" })[l] or ("Oficio " .. l) end

local function abrir(clave) N.Emitir("SHOW_OPTIONS", clave) RUN_TIMERS(3) end
local function pagina() local p = O.Pagina() return type(p) == "table" and p.key or p end
local function boton(clave) for _, b in ipairs(O.frame.sectionButtons or {}) do if b:IsShown() and b.psKey == clave then return b end end end
local function clic(b) FIRE(b, "OnClick", "LeftButton") RUN_TIMERS(2) end
local function tiene(t, que) return tostring(t):find(que, 1, true) ~= nil end
local function tarjetas(rejilla)
  local t = {}
  for _, c in ipairs(rejilla and rejilla.pool or {}) do if c:IsShown() and c.alfaDatos then t[#t + 1] = c end end
  return t
end
-- El cuadro de confirmar: su botón de aceptar.
local dialogo
local realDialogo = K.Dialogo
K.Dialogo = function(o) dialogo = o return realDialogo(o) end

PASO("Planes en el menú, después de Misiones", function()
  abrir("inicio")
  local orden = {}
  for i, s in ipairs(O.SECCIONES) do orden[i] = s.key end
  REVISA(table.concat(orden, ","):find("^hoy,aventura,planes,oficios"), "el menú va: " .. table.concat(orden, ", "))
  local b = boton("planes")
  if not REVISA(b, "no hay botón Planes en el menú") then return end
  clic(b)
  REVISA(pagina() == "planes", "el botón Planes abre " .. tostring(pagina()))
  REVISA(O.PageLabel(O.Pagina()) == "Planes", "la página se llama " .. tostring(O.PageLabel(O.Pagina())))
  -- Lo de Misiones: sin la pastilla de antes.
  local t = {}
  for _, p in ipairs(O.PaginasDe("aventura")) do t[#t + 1] = O.PageLabel(p) end
  REVISA(table.concat(t, ", ") == "Mis misiones, Mazmorras", "Misiones trae: " .. table.concat(t, ", "))
end)

PASO("los enlaces de siempre llegan a Planes", function()
  abrir("inicio")
  N.Abrir("planes") RUN_TIMERS(3)
  REVISA(pagina() == "planes", "N.Abrir(\"planes\") abre " .. tostring(pagina()))
  abrir("inicio")
  AlfaRuta.EnCurso() RUN_TIMERS(3)
  REVISA(pagina() == "planes", "«Lo que sigues» abre " .. tostring(pagina()))
  O.SetQuery("planes")
  local enc
  for _, p in ipairs(O.SearchPages()) do if p.key == "planes" then enc = true end end
  REVISA(enc, "el buscador de Alfa no la encuentra")
  O.SetQuery("")
end)

local ui
PASO("de arriba abajo: qué quieres, tus planes, las plantillas y tus guías", function()
  abrir("planes")
  ui = Ru.PlanesUI
  if not REVISA(type(ui) == "table" and ui.buscador, "no está el buscador «¿Qué quieres conseguir?»") then return end
  local function y(f) return f and f:IsVisible() and f:GetTop() or nil end
  local ya, yb, yc = y(ui.buscador.Campo), y(ui.planes.SecPlantillas), y(ui.secGuias)
  REVISA(ya and yb and yc and ya > yb and yb > yc, ("el orden: %s, %s, %s"):format(tostring(ya), tostring(yb), tostring(yc)))
  REVISA(ui.planes.Primero:IsVisible(), "sin planes no dice qué hacer")
  local pl = tarjetas(ui.planes.Plantillas)
  REVISA(#pl >= 2 and #pl <= 5, "se ven " .. #pl .. " plantillas")
  for _, c in ipairs(pl) do REVISA(c.alfaDatos.accion and c.alfaDatos.accion.texto == "Empezar", c.alfaDatos.titulo .. ": no trae «Empezar»") end
  REVISA(ui.ajuste and ui.ajuste:IsVisible(), "se perdió el ajuste de la flecha de los planes")
  REVISA(ui.abandonar ~= nil and ui.restablecer ~= nil, "se perdió «Abandonar una misión» o «Restablecer»")
end)

PASO("escribir una meta arma su plan", function()
  if not ui then return end
  ui.buscador.Campo:SetTexto("Cocina a 300", true)
  clic(ui.buscador.Boton)
  REVISA(VC.Visible(), "«Armar mi plan» no abre el plan")
  local est = VC.Estado()
  REVISA(est.metas and #est.metas >= 1, "«Cocina a 300» no armó sus metas")
  REVISA(ui.buscador.Campo:Texto() == "", "el campo no se limpia")
  local _, seguir = VC.Botones()
  clic(seguir)
  local a = Pl.Activo()
  REVISA(a and #a.metas >= 1 and a.metas[#a.metas].tipo == "prof" and a.metas[#a.metas].linea == 185, "seguirlo no dejó el plan de Cocina")
  REVISA(a and tiene(a.nombre, "Cocina"), "el plan se llama " .. tostring(a and a.nombre))
  if a then Pl.Borrar(a.id) end
  abrir("planes")
end)

local mio, otro
PASO("tus planes: el que sigues primero, con su meta de ahora, dónde y cuánto", function()
  if not ui then return end
  otro = Pl.Nuevo("Mi plan", { { tipo = "objeto", item = 8590, cantidad = 1 } })
  mio = Cs.Seguir(Cs.Armar(2840, 40))
  RUN_TIMERS(5)
  abrir("planes")
  RUN_TIMERS(5)
  local t = tarjetas(ui.planes.Rejilla)
  if not REVISA(#t == 2, "se ven " .. #t .. " planes") then return end
  local d = t[1].alfaDatos
  REVISA(d.elegida and d.titulo == mio.nombre, "el primero no es el que sigues: " .. tostring(d.titulo))
  REVISA(tiene(d.texto, "Ahora: Juntar 40"), "no dice la meta de ahora: " .. d.texto)
  REVISA(tiene(d.texto, "0 de 40") and d.texto:find(", a %d+ min"), "no dice cuánto llevas, dónde y a cuánto: " .. d.texto)
  REVISA(d.accion and d.secundaria and d.secundaria.texto == "Ver" and d.tercera and d.tercera.texto == "Dejar de seguir", "sus botones")
  REVISA(t[1].Tercera:IsVisible(), "«Dejar de seguir» no se ve")
  d = t[2].alfaDatos
  REVISA(d.accion.texto == "Seguir" and d.secundaria.texto == "Ver" and d.tercera.texto == "Quitar", "los del otro: Seguir, Ver y Quitar")
  -- Los tres botones caben en su tarjeta y no se enciman.
  for _, c in ipairs(t) do
    local a, b, e = c.Accion, c.Secundaria, c.Tercera
    REVISA(a:GetRight() <= b:GetLeft() + 0.5 and b:GetRight() <= e:GetLeft() + 0.5, c.alfaDatos.titulo .. ": los botones se enciman")
    REVISA(e:GetRight() <= c:GetRight(), c.alfaDatos.titulo .. ": los botones se salen de la tarjeta")
  end
  -- En las guías que sigues, tu plan no se repite.
  for _, c in ipairs(tarjetas(ui.rejilla)) do REVISA(c.alfaDatos.alfaIt and c.alfaDatos.alfaIt.tipo == "guia", "tu plan se repite abajo: " .. tostring(c.alfaDatos.titulo)) end
end)

PASO("Ver, Seguir, Dejar de seguir (con Deshacer) y Quitar (pregunta antes)", function()
  if not (ui and mio) then return end
  local VP = Ru.VistaPlanes
  local t = tarjetas(ui.planes.Rejilla)
  t[2].alfaDatos.secundaria.alClic() RUN_TIMERS(1)
  REVISA(VP.Mostrando(otro.id), "«Ver» no abre el plan")
  t[2].alfaDatos.secundaria.alClic() RUN_TIMERS(1)
  clic(t[2].Accion)
  REVISA(Pl.Activo() and Pl.Activo().id == otro.id, "«Seguir» no lo sigue")
  abrir("planes")
  t = tarjetas(ui.planes.Rejilla)
  REVISA(t[1] and t[1].alfaDatos.titulo == "Mi plan", "el que sigues no pasó al primer lugar")
  clic(t[1].Tercera)
  REVISA(Pl.Activo() == nil and Pl.De(otro.id), "«Dejar de seguir» no lo dejó (o lo borró)")
  REVISA(Ru.EnCurso.PuedeDeshacer() and Ru.EnCurso.Deshacer() and Pl.Activo() and Pl.Activo().id == otro.id, "no se puede deshacer")
  Pl.Dejar()
  RUN_TIMERS(1)
  abrir("planes")
  t = tarjetas(ui.planes.Rejilla)
  local c
  for _, x in ipairs(t) do if x.alfaDatos.titulo == "Mi plan" then c = x end end
  dialogo = nil
  clic(c.Tercera)
  REVISA(dialogo and Pl.De(otro.id), "«Quitar» no pregunta antes")
  if dialogo then dialogo.alAceptar() end
  if K.CerrarDialogo then K.CerrarDialogo() end
  RUN_TIMERS(1)
  REVISA(Pl.De(otro.id) == nil, "«Quitar» no lo quita")
  Pl.Borrar(mio.id)
end)

PASO("una plantilla que ya sigues no se ofrece otra vez, y «Nuevo plan» no deja planes vacíos iguales", function()
  if not ui then return end
  for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
  abrir("planes")
  local function de(titulo) for _, c in ipairs(tarjetas(ui.planes.Plantillas)) do if c.alfaDatos.titulo == titulo then return c end end end
  local c = de("Mi primera montura")
  if not REVISA(c, "no está la plantilla de la montura") then return end
  c.alfaDatos.accion.alClic()
  RUN_TIMERS(2)
  REVISA(#Pl.Lista() == 1 and Pl.Activo() and Pl.Activo().plantilla == "montura", "«Empezar» no la sigue")
  abrir("planes")
  REVISA(not de("Mi primera montura"), "la plantilla se sigue ofreciendo con su plan sin terminar")
  Ru.VistaPlanes.Nuevo() RUN_TIMERS(1)
  Ru.VistaPlanes.Nuevo() RUN_TIMERS(1)
  REVISA(#Pl.Lista() == 2, "«Nuevo plan» dos veces deja " .. #Pl.Lista() - 1 .. " planes vacíos")
  for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
  abrir("planes")
  REVISA(de("Mi primera montura"), "al borrar su plan, la plantilla no vuelve")
end)

PASO("en Misiones ya no se repite lo de planes", function()
  abrir("rutas")
  Ru.VerMas(true) RUN_TIMERS(2)
  for _, x in ipairs(Ru.OpcionesPagina()) do
    REVISA(x.titulo ~= "Lo que sigues" and x.titulo ~= "Conseguir un objeto", "Misiones repite «" .. tostring(x.titulo) .. "»")
  end
  Ru.VerMas(false)
end)
PRUEBA_FIN()
