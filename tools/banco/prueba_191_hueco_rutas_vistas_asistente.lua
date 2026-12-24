-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (huecos): «¿Qué quieres hacer?» y el detalle de la guía, hechos a clics.
--   S1  «Mi propio plan»: una plantilla la sigue ya, tu plan abre su editor y «Nuevo plan» lleva a elegir la meta
--   S2  «Mazmorras»: la recomendada, «Prepárame» y las demás; «Hacer oro»: a cada lugar el suyo; siempre se cierra al elegir
--   S3  «Subir de nivel» → «Mi ruta: subir rápido» crea la ruta y la pone en marcha
--   D1  el detalle: tu plan arriba con su botón, el paso, sus metas y el objeto de misión con cómo usarlo
--   D2  «Todos los pasos»: un clic te lleva a mirar ese; el pie dice cuál omites y «Anterior» vuelve
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
PRUEBA_AREA("1.9.1 asistente y detalle")
local N = R170.Entrar()
local K, Ru = N.Kit, R170.Ru
local Pl, Rs = Ru.Planes, Ru.Rastreador
AlfaDatos.CargarObjetos()

local function dentro(f, raiz)
  while f do if f == raiz then return true end f = f:GetParent() end
  return false
end
local function boton(texto, raiz)
  for _, f in ipairs(ALL_FRAMES()) do
    local t = rawget(f, "Texto")
    if rawget(f, "_kind") == "Button" and not rawget(f, "alfaTarjeta") and type(t) == "table" and t.GetText and t:GetText() == texto
      and f:IsVisible() and dentro(f, raiz) then return f end
  end
end
local function clic(b, que)
  if not REVISA(b, "no está a la vista «" .. tostring(que) .. "»") then return false end
  FIRE(b, "OnClick", "LeftButton")
  RUN_TIMERS(3)
  return true
end
local function asis() return rawget(_G, "AlfaAsistente") end
local function tarjeta(titulo)
  for _, f in ipairs(ALL_FRAMES()) do
    local d = rawget(f, "alfaTarjeta") and rawget(f, "alfaDatos")
    if d and d.titulo == titulo and f:IsVisible() and dentro(f, asis()) then return f end
  end
end
local function camino(titulo)
  Ru.Asistente.Abrir()
  RUN_TIMERS(2)
  clic(tarjeta(titulo), titulo)
end
local function elige(titulo, porBoton)
  local c = tarjeta(titulo)
  if not REVISA(c, "no ofrece «" .. titulo .. "»") then return end
  clic(porBoton and c.Accion or c, titulo)
  REVISA(not Ru.Asistente.Visible(), "«" .. titulo .. "» no cerró la ventana")
end
local function seVe(trozo, raiz)
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and type(rawget(f, "_text")) == "string" and f._text:find(trozo, 1, true) and f:IsVisible() and dentro(f, raiz) then return f._text end
  end
end

PASO("S1: mi propio plan", function()
  for _, p in ipairs(Pl.Lista()) do Pl.Borrar(p.id) end
  local p = Pl.Ofrecidas()[1]
  camino("Mi propio plan")
  elige(p.nombre)
  local a = Pl.Activo()
  if not REVISA(a and a.nombre == p.nombre and #a.metas == #p.metas, "la plantilla «" .. p.nombre .. "» no quedó en marcha") then return end
  camino("Mi propio plan")
  local c = tarjeta(a.nombre)
  REVISA(c and c.alfaDatos.sobre == "Recomendado" and c.Texto:GetText() == "Sigue: " .. Pl.Titulo(Pl.Actual(a, true)), "tu plan no va primero con lo que sigue")
  elige(a.nombre, true)
  REVISA(Ru.VistaPlanes.Mostrando(a.id), "«Ver mi plan» no lo abrió")
  AlfaPlanEditor:Cerrar()
  camino("Mi propio plan")
  elige("Armar un plan nuevo")
  REVISA(#Pl.Lista() == 2 and seVe("Agregar una meta", AlfaPlanEditor), "«Nuevo plan» no te lleva a elegir la meta")
  AlfaPlanEditor:Cerrar()
  local vacio = Pl.Lista()[1]
  Pl.Dejar()
  camino("Mi propio plan")
  REVISA(tarjeta(vacio.nombre) and tarjeta(vacio.nombre).Texto:GetText() == "0 metas" and tarjeta(a.nombre), "sin plan en marcha no enseña los tuyos")
  elige(vacio.nombre)
  REVISA(Ru.VistaPlanes.Mostrando(vacio.id), "tu otro plan no se abrió")
  AlfaPlanEditor:Cerrar()
  Pl.Borrar(vacio.id)
end)

PASO("S2: mazmorras y oro llevan a lo suyo", function()
  local AM = AlfaMazmorras
  local reco = AM.Recomendada()
  if REVISA(reco and reco.key, "no hay mazmorra para el nivel 38 (la prueba no prueba nada)") then
    local hizo = {}
    CON(AM, { Preparar = function(k) hizo.preparar = k end, Abrir = function(k) hizo.abrir = k or "lista" end }, function()
      camino("Mazmorras")
      elige(reco.nombre, true)
      REVISA(hizo.preparar == reco.key, "«Prepárame» no prepara la recomendada")
      camino("Mazmorras") elige("Ver " .. reco.nombre)
      REVISA(hizo.abrir == reco.key, "«Ver» no abre esa mazmorra")
      camino("Mazmorras") elige("Todas las mazmorras")
      REVISA(hizo.abrir == "lista", "«Todas las mazmorras» no abre la lista")
    end)
  end
  camino("Hacer oro")
  elige("¿Qué quieres conseguir?", true)
  local v = Ru.VistaConseguir.Ventana()
  REVISA(v and v:IsShown(), "no abrió «¿Qué quieres conseguir?»")
  if v then v:Cerrar() end
  local abrio
  CON(N, { Abrir = function(k) abrio = k end }, function() camino("Hacer oro") elige("Comercio") end)
  REVISA(abrio == "comercio", "«Comercio» no abre Comercio: " .. tostring(abrio))
end)

PASO("S3: subir rápido crea la ruta y la sigue", function()
  for _, r in ipairs(Ru.Rutas()) do Ru.BorrarRuta(r.id) end
  camino("Subir de nivel")
  elige("Mi ruta: subir rápido")
  R170.Correr()
  local r = Ru.RutaActiva()
  REVISA(r and r.plantilla == "rapido" and #r.tramos == 3 and AlfaGuia.Actual(), "no quedó en marcha")
end)

local D
local Gu = AlfaGuia
PASO("D1: el detalle del paso, con tu plan y el objeto de misión", function()
  for i = #(Gu.Pestanas() or {}), 1, -1 do Gu.CerrarPestana(i, true) end
  Gu.Registrar({ id = "prueba191/detalle", titulo = "Guía de prueba", categoria = "nivel", faccion = "A", niveles = { 36, 40 }, zona = 1417, pasos = {
    { objetivos = { { tipo = "entregar", mision = 322 }, { tipo = "entregar", mision = 657 }, { tipo = "entregar", mision = 1275 } } }, -- (1275 y 1199 no son para tu personaje)
    { objetivos = { { tipo = "entregar", mision = 204 } } },
    { objetivos = { { tipo = "entregar", mision = 1199 } } },
    { objetivos = { { tipo = "entregar", mision = 642 } } },
  } })
  REVISA(Gu.Abrir("prueba191/detalle"), "no abrió la guía de prueba")
  R170.Correr()
  local a = Pl.Nuevo("Mi semana", { { tipo = "nota", texto = "Comprar flechas" }, { tipo = "nivel", nivel = 45 } })
  Pl.Seguir(a.id)
  R170.Correr()
  local b = Ru.Objeto.Boton()
  local campos = REVISA(b, "no hay botón del objeto de misión") and { itemID = 9001, alfaLleva = true } or {}
  CON(b or {}, campos, function()
    clic(Rs.Piezas().mas, "y más")
    D = AlfaRastreadorDetalle
    if not REVISA(D and Rs.DetalleVisible(), "no se abrió el detalle") then return end
    REVISA(seVe("MI PLAN · MI SEMANA · 0 DE 2", D), "tu plan no va arriba con lo que llevas")
    REVISA(seVe("Comprar flechas", D), "no dice la meta de ahora de tu plan")
    local v = Gu.Vista(Gu.Indice())
    REVISA(Rs.TituloPaso(v) ~= "" and seVe(Rs.TituloPaso(v), D), "no dice el paso: " .. tostring(Rs.TituloPaso(v)))
    REVISA(seVe("Brazo bendito", D) and seVe("Manos atadas", D), "no salen las dos metas del paso")
    REVISA(not seVe("Investigando la corrupcion", D), "sale una misión que no es para tu personaje")
    REVISA(seVe("Objeto de misión: úsalo con su botón", D), "no dice cómo usar el objeto de misión")
    b.alfaLleva = false
    Rs.PintarDetalle()
    REVISA(not seVe("Objeto de misión: úsalo con su botón", D), "sin objeto, su tarjeta sigue ahí")
  end)
  clic(boton("Ver el plan", D), "Ver el plan")
  REVISA(Ru.VistaPlanes.Mostrando(a.id), "«Ver el plan» no lo abre")
  AlfaPlanEditor:Cerrar()
  Pl.Dejar()
  Rs.PintarDetalle()
  REVISA(not seVe("MI PLAN", D), "sin plan en marcha, su cabecera sigue")
end)

PASO("D2: todos los pasos, mirar otro y volver", function()
  if not D then return end
  if not Rs.DetalleVisible() then Rs.AbrirDetalle() end
  local vivo = Gu.PasoVivo()
  clic(boton("Todos los pasos", D), "Todos los pasos")
  local filas = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "Hecho") and rawget(f, "Num") and f:IsVisible() and dentro(f, D) then filas[tonumber(f.Num:GetText()) or 0] = f end
  end
  REVISA(filas[1] and filas[2] and filas[4] and not filas[3], "la lista no trae los tres pasos que son para ti, sin el que no")
  if not filas[2] then return end
  REVISA(filas[2].Texto:GetText() == Rs.TituloPaso(Gu.Vista(2)), "el segundo renglón no es el segundo paso")
  clic(filas[2], "el paso 2")
  REVISA(Gu.Indice() == 2 and Gu.PasoVivo() == vivo, "mirar otro paso no te lleva a él, o cambió el tuyo")
  REVISA(seVe("Malas hierbas", D) and not seVe("La princesa atrapada", D), "no enseña solo el paso 2")
  REVISA(boton("Omitir el paso 2", D), "«Omitir» no dice que es el 2")
  clic(boton("Anterior", D), "Anterior")
  Rs.PintarDetalle()
  REVISA(Gu.Indice() == 1 and boton("Omitir", D), "«Anterior» no volvió al tuyo")
  D:Cerrar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
