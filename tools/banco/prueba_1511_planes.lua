-- banco: BANCO_FIEL=1
-- 1.8.3 (48): esta escena termina con la ventana de Ajustes a medio fundido (alfa 0, sin correr los relojes):
-- lo que nunca debe pasar no puede juzgar el ratón en ese instante.
-- banco: BANCO_NUNCA=raton
-- Prueba de la 1.5.11: Planes, «la misma página, menos cosas».
--
-- Toxic: «siento que está algo rebuscada, sobre todo el tema de los planes». La junta de modelos coincidió en
-- quitar antes que agregar, y Toxic aprobó la maqueta («Sí, así»): arriba lo que quieres conseguir y sus ideas de
-- un clic; «Ahora sigues» en grande (tu guía y tu plan, un solo botón principal); «En espera», una fila por guía o
-- plan con Seguir y «…»; abandonar misiones y restablecer la guía se mudan a Mis misiones. Falla con la 1.5.10.
PRUEBA_AREA("1.5.11 planes")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local O = N.Ventana
local Ru = NS_OF("Alfa_Rutas")
local Pl, EC, VP = Ru.Planes, Ru.EnCurso, Ru.VistaPlanes
local Gu = AlfaGuia
FIEL_POSICION_MAPA(1424, 0.50, 0.57)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
RUN_TIMERS(3)
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()
C_Item = C_Item or {}
C_Item.GetItemCount = function() return 0 end
GetItemCount = C_Item.GetItemCount
for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
for i = #(Gu.Pestanas() or {}), 1, -1 do Gu.CerrarPestana(i, true) end

local function abrir(clave) N.Emitir("SHOW_OPTIONS", clave) RUN_TIMERS(3) end
local function clic(b) FIRE(b, "OnClick", "LeftButton") RUN_TIMERS(2) end
local function visibles(lista) local t = {} for _, c in ipairs(lista or {}) do if c:IsShown() and c.alfaDatos then t[#t + 1] = c end end return t end
local function botonesVisibles(marco)
  local n = 0
  local function ver(f)
    for _, c in ipairs({ f:GetChildren() }) do
      if c:IsVisible() then
        if c.GetObjectType and c:GetObjectType() == "Button" and c.alClic and not c.alfaDatos then n = n + 1 end
        ver(c)
      end
    end
  end
  ver(marco)
  return n
end
local menu
local realMenu = K.Menu
K.Menu = function(dueno, op, valor, alElegir, ancho) menu = { op = op, elegir = alElegir } end

-- Tres guías de prueba con misiones de verdad (el banco no trae las generadas).
local ids = {}
for i, q in ipairs({ 783, 7, 5261 }) do
  local id = "prueba1511/" .. i
  Gu.Registrar({ id = id, categoria = "nivel", faccion = "A", niveles = { i, i + 2 }, zona = 1429,
    pasos = { { objetivos = { { tipo = "aceptar", mision = q } } }, { objetivos = { { tipo = "entregar", mision = q } } } } })
  ids[i] = id
end

local ui
PASO("sin nada que seguir: el buscador, sus ideas y una salida", function()
  abrir("planes")
  ui = Ru.PlanesUI
  if not REVISA(type(ui) == "table" and ui.buscador and ui.ideas and ui.ahora and ui.espera, "no está la página nueva") then return end
  REVISA(ui.vacio:IsVisible(), "sin guía ni plan no dice qué hacer")
  REVISA(not ui.secEspera:IsVisible(), "sale «En espera» vacío")
  -- Las ideas: las plantillas y «Un plan en blanco», en un renglón de botones chicos.
  local textos = {}
  for _, b in ipairs(ui.ideas.botones) do if b:IsVisible() then textos[#textos + 1] = b.Texto:GetText() end end
  REVISA(#textos >= 2 and textos[#textos] == "Un plan en blanco", "las ideas: " .. table.concat(textos, ", "))
  -- Ya no hay misiones ni restablecer en Planes.
  REVISA(ui.abandonar == nil and ui.restablecer == nil and ui.secMisiones == nil, "Planes sigue con «Tus misiones»")
end)

PASO("una idea de un clic: la empieza, la sigue y ya no se ofrece", function()
  if not ui then return end
  local b
  for _, x in ipairs(ui.ideas.botones) do if x:IsVisible() and x.alfaClave == "montura" then b = x end end
  if not REVISA(b, "no está la idea de la montura") then return end
  clic(b)
  REVISA(Pl.Activo() and Pl.Activo().plantilla == "montura", "la idea no se sigue")
  abrir("planes")
  for _, x in ipairs(ui.ideas.botones) do REVISA(not (x:IsVisible() and x.alfaClave == "montura"), "se sigue ofreciendo la montura") end
end)

PASO("Ahora sigues: tu guía y tu plan, en grande y arriba de lo demás", function()
  if not ui then return end
  for i, id in ipairs(ids) do REVISA(Gu.AbrirPestana(id, i == 1), "no se abrió la guía " .. i) end
  Pl.Nuevo("Mi plan", { { tipo = "nota", texto = "Comprar bolsas" } })
  RUN_TIMERS(3)
  abrir("planes")
  local t = visibles(ui.ahora.pool)
  if not REVISA(#t == 2, "en «Ahora sigues» hay " .. #t) then return end
  local g, p = t[1].alfaDatos, t[2].alfaDatos
  REVISA(g.alfaIt and g.alfaIt.activa and g.elegida, "la primera no es tu guía")
  REVISA(g.accion and g.accion.texto == "Ver en el mapa", "el botón principal de la guía: " .. tostring(g.accion and g.accion.texto))
  REVISA(g.tercera and g.tercera.texto == "Ya no lo quiero" and t[1].Tercera:IsVisible(), "la guía no trae «Ya no lo quiero»")
  -- (el paso de ahora, el que dice el rastreador; las guías de prueba del banco no resuelven el suyo)
  CON(N.Guia, { PasoVivo = function() return 1, { texto = "Habla con el alguacil Dughan" } end }, function()
    abrir("planes")
    local d = visibles(ui.ahora.pool)[1].alfaDatos
    REVISA(d.texto and d.texto:find("^Ahora: Habla con el alguacil Dughan"), "no dice el paso de ahora: " .. tostring(d.texto))
    REVISA(d.secundaria and d.secundaria.texto == "Saltar este paso", "con un paso vivo no ofrece «Saltar este paso»")
  end)
  abrir("planes")
  t = visibles(ui.ahora.pool)
  REVISA(p.titulo == Pl.Activo().nombre and p.insignias and p.insignias[1][1] == "Tuyo", "la segunda no es tu plan, marcado «Tuyo»")
  REVISA(p.secundaria and p.secundaria.texto == "Ver" and p.tercera and p.tercera.texto == "Dejar de seguir", "los botones de tu plan")
  -- Un solo botón principal por tarjeta, y nada encimado ni fuera.
  for _, c in ipairs(t) do
    local a, b, e = c.Accion, c.Secundaria, c.Tercera
    if not (b and b:IsShown()) then b = a end -- (sin paso vivo, la guía no trae «Saltar este paso»)
    REVISA(a:GetRight() <= b:GetLeft() + 0.5 or a == b, c.alfaDatos.titulo .. ": los botones se enciman")
    REVISA(b:GetRight() <= e:GetLeft() + 0.5, c.alfaDatos.titulo .. ": los botones se enciman")
    REVISA(e:GetRight() <= c:GetRight(), c.alfaDatos.titulo .. ": los botones se salen")
  end
  REVISA(not ui.vacio:IsVisible(), "con guía sale el vacío")
  local function y(f) return f:IsVisible() and f:GetTop() or nil end
  local ya, yb, yc, yd = y(ui.buscador), y(ui.ideas), y(ui.secAhora), y(ui.secEspera)
  REVISA(ya and yb and yc and yd and ya > yb and yb > yc and yc > yd, ("el orden: %s, %s, %s, %s"):format(tostring(ya), tostring(yb), tostring(yc), tostring(yd)))
end)

PASO("En espera: una fila por guía o plan, con Seguir y «…»", function()
  if not ui then return end
  local f = visibles(ui.espera.filas)
  -- dos guías y tu otro plan
  if not REVISA(#f == 3, "en espera hay " .. #f) then return end
  local guia, plan
  for _, x in ipairs(f) do if x.alfaDatos.alfaIt then guia = guia or x elseif x.alfaDatos.alfaPlan then plan = x end end
  if not REVISA(guia and plan, "faltan la guía o el plan en espera") then return end
  REVISA(plan.Insignia:IsVisible() and not guia.Insignia:IsVisible(), "«Tuyo» va solo en tus planes")
  for _, x in ipairs(f) do
    REVISA(x.Seguir:IsVisible() and x.Mas:IsVisible(), x.alfaDatos.titulo .. ": sin Seguir o «…»")
    REVISA(x.Mas:GetRight() <= x:GetRight() + 0.5 and x.Pct:GetLeft() >= x.Titulo:GetLeft(), x.alfaDatos.titulo .. ": se sale o se encima")
  end
  -- «…» de una guía: Ver en el mapa, Fijar y Quitar; Fijar la marca.
  menu = nil
  clic(guia.Mas)
  local tx = {}
  for _, o in ipairs(menu and menu.op or {}) do tx[#tx + 1] = o.texto end
  REVISA(table.concat(tx, ",") == "Ver en el mapa,Fijar,Quitar", "el «…» de una guía: " .. table.concat(tx, ","))
  local id = guia.alfaDatos.alfaIt.id
  if menu then menu.elegir(2) RUN_TIMERS(2) end
  REVISA(EC.Fijada(id), "«Fijar» no la fijó")
  -- «…» de un plan: Editar y Quitar.
  menu = nil
  clic(plan.Mas)
  tx = {}
  for _, o in ipairs(menu and menu.op or {}) do tx[#tx + 1] = o.texto end
  REVISA(table.concat(tx, ",") == "Editar,Quitar", "el «…» de un plan: " .. table.concat(tx, ","))
  -- Seguir una guía en espera la sube a «Ahora sigues».
  abrir("planes")
  f = visibles(ui.espera.filas)
  for _, x in ipairs(f) do if x.alfaDatos.alfaIt and x.alfaDatos.alfaIt.id ~= id then guia = x end end
  local otra = guia.alfaDatos.alfaIt.id
  clic(guia.Seguir)
  abrir("planes")
  local t = visibles(ui.ahora.pool)
  REVISA(t[1] and t[1].alfaDatos.alfaIt and t[1].alfaDatos.alfaIt.id == otra, "«Seguir» no la subió a «Ahora sigues»")
end)

PASO("tu plan: Dejar de seguir (con Deshacer) y Quitar (pregunta antes)", function()
  if not ui then return end
  local dialogo
  local realDialogo = K.Dialogo
  K.Dialogo = function(o) dialogo = o return realDialogo(o) end
  abrir("planes")
  local a = Pl.Activo()
  local c = visibles(ui.ahora.pool)[2]
  if not REVISA(a and c and c.alfaDatos.titulo == a.nombre, "tu plan no está en «Ahora sigues»") then K.Dialogo = realDialogo return end
  clic(c.Tercera)
  REVISA(Pl.Activo() == nil and Pl.De(a.id), "«Dejar de seguir» no lo dejó (o lo borró)")
  REVISA(EC.PuedeDeshacer() and EC.Deshacer() and Pl.Activo() and Pl.Activo().id == a.id, "no se puede deshacer")
  abrir("planes")
  local fila
  for _, x in ipairs(visibles(ui.espera.filas)) do if x.alfaDatos.alfaPlan then fila = x end end
  if REVISA(fila, "no está tu otro plan en espera") then
    local id = fila.alfaDatos.alfaPlan.id
    menu, dialogo = nil, nil
    clic(fila.Mas)
    if menu then menu.elegir(2) RUN_TIMERS(1) end
    REVISA(dialogo and Pl.De(id), "«Quitar» no pregunta antes")
    if dialogo then dialogo.alAceptar() end
    if K.CerrarDialogo then K.CerrarDialogo() end
    RUN_TIMERS(1)
    REVISA(Pl.De(id) == nil, "«Quitar» no lo quita")
  end
  K.Dialogo = realDialogo
end)

PASO("la página quedó corta: pocos botones a la vista", function()
  if not ui then return end
  abrir("planes")
  -- (antes, con 3 guías y 2 planes: más de 15; ahora, las ideas, 3 por tarjeta grande y 2 por fila)
  local fuera = botonesVisibles(O.Views("planes")[1]) - #ui.ideas.botones - 2 * #visibles(ui.espera.filas)
  REVISA(fuera <= 10, "fuera de las ideas y las filas hay " .. fuera .. " botones")
end)

PASO("Abandonar y Restablecer viven en Mis misiones", function()
  abrir("rutas")
  Ru.VerMas(true) RUN_TIMERS(2)
  local tiene = {}
  for _, x in ipairs(Ru.OpcionesPagina()) do tiene[x.titulo] = x end
  REVISA(tiene["Restablecer la guía que sigues…"], "no está «Restablecer la guía» en Mis misiones")
  -- (con una misión en tu registro)
  CON(N.Cliente, { MisionesDelDiario = function() return { 33 } end, ListaParaEntregar = function() return false end }, function()
    tiene = {}
    for _, x in ipairs(Ru.OpcionesPagina()) do tiene[x.titulo] = x end
    local ab = tiene["Abandonar una misión…"]
    if REVISA(ab, "no está «Abandonar una misión» en Mis misiones") then
      menu = nil
      ab.alClic(O.frame)
      REVISA(menu and #menu.op == 1 and menu.op[1].valor == 33, "«Abandonar una misión…» no enseña tus misiones")
    end
  end)
  Ru.VerMas(false)
end)

K.Menu = realMenu
for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
PRUEBA_FIN()
