-- banco: BANCO_FIEL=1
-- Maqueta 2 (no es prueba ni toca el código): el menú simple con la franja del lobo TAL COMO ESTÁ HOY
-- (Toxic, 07/12: «lo del lobo del inicio que muestra tu nick y tiempos se deja; lo demás cámbialo y
-- muéstrame antes»). Los datos son de ejemplo.
PRUEBA_AREA("analisis 159 maqueta 2")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
SNAPSHOTS = {}
BANCO_LETRA = 0.64
local N = AlfaNucleo
local K = N.Kit
local ESP = K.ESP
if N.Entrando then N.Entrando = function() return false end end
N.PonerAjuste("bienvenida.modo", "completo")
UnitName = function(u) return "Toxic" end
GetRealZoneText = function() return "Vega de Tuercespina" end
local Inicio = NS_OF("Alfa_Inicio")
if Inicio.Ficha then Inicio.Ficha.Conocida = function() return true end end

local O = N.Ventana
local S = O.SECCIONES
local por = {}
for _, s in ipairs(S) do por[s.key] = s end
local todas = {}
for _, s in ipairs(S) do for _, p in ipairs(O.PagesOf(s.key)) do todas[p.key] = p end end
for _, p in ipairs(O.PagesOf("ajustes")) do todas[p.key] = p end
local function poner(clave, seccion, nombre, sub)
  local p = todas[clave]
  if not p then print("MAQ falta la página " .. clave) return end
  p.seccion = seccion
  if nombre then p.label = nombre end
  if sub then p.subtitle = sub end
  return p
end
local pInicio = poner("inicio", "hoy", "Inicio", "Sigue con lo tuyo o dime qué quieres hacer.")
local pMis = poner("planes", "aventura", "Mis misiones", "Lo que llevas, qué ya puedes entregar y la guía que sigues.")
poner("rutas", "aventura", "Lo que sigo")
poner("mazmorras", "aventura", "Mazmorras")
poner("enciclopedia", "oficios", "Vender y subastar")
local pOfi = poner("comercio", "oficios", "Mis oficios", "Sube tus oficios y haz oro, a tu nivel y cerca de ti.")
poner("recoleccion", "oficios", "Juntar")
poner("pesca", "oficios", "Pescar")
poner("vista", "aventura", "Elegir otra guía")
poner("lya", "manada", "Lya")
poner("manada", "manada", "Mi manada")
por.hoy.label = "Inicio"
por.aventura.label, por.aventura.icon = "Misiones", "ic-misiones"
por.oficios.label = "Oficios y oro"
por.personaje.label = "Mi personaje"
por.mundo.label, por.mundo.icon = "Mapa", "ic-mapa"
for i = #S, 1, -1 do S[i] = nil end
for _, k in ipairs({ "hoy", "aventura", "oficios", "personaje", "mundo", "manada" }) do S[#S + 1] = por[k] end

local nada = function() end

-- Un renglón con su botón a la derecha.
local function barra(padre, d)
  local c = K.Tarjeta(padre, { variante = "compacta" })
  c:Set(d)
  local b = K.Boton(c, d.boton, nada, { tipo = d.tipo or "primario", tam = d.tam or "normal", conIcono = d.botonIcono and true or nil })
  if d.botonIcono then b:SetIcono(d.botonIcono) end
  local acomodar = c.Acomodar
  function c:Acomodar(ancho)
    local h = acomodar(self, ancho, d.alto or 54)
    b:ClearAllPoints()
    b:SetPoint("RIGHT", self, "RIGHT", -ESP.m, 0)
    return h
  end
  return c
end

-- Una casilla: la tarjeta de siempre con su cuadrito a la derecha.
local function casillas(padre, lista)
  local r = K.Rejilla(padre, { min = 190, gap = 10, variante = "compacta" })
  r:Llenar(lista)
  for i, t in ipairs(r.pool) do
    local d = lista[i]
    local q = CreateFrame("Frame", nil, t)
    q:SetSize(20, 20)
    q:SetPoint("RIGHT", t, "RIGHT", -ESP.m, 0)
    q.caja = K.Caja(q, { corte = K.CORTE.chico })
    q.caja:Estilo({ fondo = d.elegida and "acento" or "hundido", borde = d.elegida and "acento" or "lineaFuerte" })
    if d.elegida then
      local m = K.Icono(q, "check", 14, "fondo")
      m:SetPoint("CENTER")
    end
  end
  return r
end

local function SNAP(nombre, raiz)
  local entries, l, b, w, h = DUMP(raiz)
  SNAPSHOTS[nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

---------------------------------------------------------------------------
-- Inicio
---------------------------------------------------------------------------
pInicio.custom = function(view)
  local t = K.Tablero(view, { margen = N.MargenPagina() })
  t:SetAccion(nil)
  -- La franja del lobo, sin tocarla.
  local franja = Inicio.Pagina.NuevoSaludo(t.Extra)
  franja:Llenar()
  local ejemplo = { sesion = "48 min", guia = "12 %", manada = "5" }
  local llenar = franja.LlenarCifras
  function franja:LlenarCifras()
    llenar(self)
    for i = 1, self.alfaN or 0 do
      local c = self.cifras[i]
      if ejemplo[c.alfaClave] then K.Escribir(c.Valor, ejemplo[c.alfaClave]) end
    end
  end
  franja:LlenarCifras()
  t:AgregarBloque(franja)
  t:AgregarBloque(barra(t.Extra, { icono = "ic-huella", titulo = "Sigue tu guía: Vega de Tuercespina",
    texto = "Ahora: caza panteras jóvenes, a 2 min de aquí.", boton = "Seguir", botonIcono = "ic-seguir" }), { espacio = ESP.m })
  t:AgregarBloque(K.Seccion(t.Extra, "¿Qué quieres hacer?  Marca una o varias"), { espacio = ESP.m })
  t:AgregarBloque(casillas(t.Extra, {
    { icono = "ic-exito", tono = "exito", elegida = true, titulo = "Entregar lo listo", texto = "3 misiones, 2 zonas", alClic = nada },
    { icono = "ic-misiones", tono = "neutro", titulo = "Misiones cerca", texto = "10 de tu nivel aquí", alClic = nada },
    { icono = "ic-oro", tono = "oro", elegida = true, titulo = "Hacer oro", texto = "Panteras, a 8 min", alClic = nada },
    { icono = "ic-comercio", tono = "neutro", titulo = "Mandados", texto = "Vender y reparar", alClic = nada },
  }), { espacio = ESP.s })
  t:AgregarBloque(barra(t.Extra, { icono = "ic-ruta", elegida = true, titulo = "Tu ruta: 4 paradas, unos 40 min",
    texto = "|cffe8b04bOjo: pasas junto a enemigos de nivel 41.|r", boton = "Empezar", botonIcono = "ic-seguir" }), { espacio = ESP.s })
  t:AgregarBloque(K.Seccion(t.Extra, "Llévame a…"), { espacio = ESP.m })
  t:AgregarBloque(K.Segmentos(t.Extra, { estilo = "pildoras", opciones = { { valor = "v", texto = "Vender" }, { valor = "r", texto = "Reparar" },
    { valor = "i", texto = "Instructor" }, { valor = "b", texto = "Banco" }, { valor = "p", texto = "Posada" }, { valor = "z", texto = "Buzón" },
    { valor = "o", texto = "Otro lugar…" } }, valor = "", alCambiar = nada }), { espacio = ESP.s })
  K.EnPagina(view, t, nada)
end

---------------------------------------------------------------------------
-- Misiones
---------------------------------------------------------------------------
pMis.tabs = {}
pMis.custom = function(view)
  local t = K.Tablero(view, { margen = N.MargenPagina() })
  t:SetAccion(nil)
  t:AgregarBloque(barra(t.Extra, { icono = "ic-exito", tono = "exito", elegida = true, titulo = "3 misiones listas para entregar",
    texto = "2 zonas, unos 15 min. Solo las listas, ninguna más.", boton = "Entregar lo listo", botonIcono = "ic-seguir", alto = 60 }))
  local function filas(lista)
    local r = K.Rejilla(t.Extra, { min = 600, gap = 6, variante = "compacta" })
    r:Llenar(lista)
    return r
  end
  t:AgregarBloque(K.Seccion(t.Extra, "Listas"), { espacio = ESP.m })
  t:AgregarBloque(filas({
    { icono = "ic-exito", tono = "exito", titulo = "Misión de ejemplo 1", texto = "Se entrega en Bahía del Botín", valor = "4 min", alClic = nada },
    { icono = "ic-exito", tono = "exito", titulo = "Misión de ejemplo 2", texto = "Se entrega en Bahía del Botín", valor = "4 min", alClic = nada },
    { icono = "ic-exito", tono = "exito", titulo = "Misión de ejemplo 3", texto = "Se entrega en Ventormenta", valor = "11 min", alClic = nada },
  }), { espacio = ESP.s })
  t:AgregarBloque(K.Seccion(t.Extra, "Por terminar"), { espacio = ESP.m })
  t:AgregarBloque(filas({
    { icono = "ic-misiones", tono = "neutro", titulo = "Misión de ejemplo 4", texto = "7 de 10 panteras", valor = "2 min", alClic = nada },
    { icono = "ic-misiones", tono = "neutro", titulo = "Misión de ejemplo 5", texto = "0 de 12 colmillos", valor = "6 min", alClic = nada },
    { icono = "ic-alerta", tono = "aviso", titulo = "Misión de ejemplo 6", texto = "Nivel 41, te conviene ir en grupo", valor = "9 min", alClic = nada },
  }), { espacio = ESP.s })
  K.EnPagina(view, t, nada)
end

---------------------------------------------------------------------------
-- Oficios y oro
---------------------------------------------------------------------------
pOfi.tabs = {}
pOfi.custom = function(view)
  local t = K.Tablero(view, { margen = N.MargenPagina() })
  t:SetAccion(nil)
  t:AgregarBloque(barra(t.Extra, { icono = "ic-oro", tono = "oro", elegida = true, titulo = "Hacer oro cerca de ti: panteras y raptores",
    texto = "A 8 min de aquí, de tu nivel. Cálculo: unas 4 de oro por hora.", boton = "Llévame", botonIcono = "ic-seguir", alto = 60 }))
  t:AgregarBloque(K.Seccion(t.Extra, "Tus oficios"), { espacio = ESP.m })
  local function oficio(d, primero)
    t:AgregarBloque(barra(t.Extra, { icono = d[1], titulo = d[2], texto = d[3], boton = "Subir", tipo = "secundario", alto = 52 }), { espacio = primero and ESP.s or 6 })
  end
  oficio({ "ic-oficios", "Cocina  225 de 225", "|cffe8b04bOjo: el siguiente rango está en Tanaris, zona de nivel 42 a 50.|r" }, true)
  oficio({ "ic-pesca", "Pesca  225 de 225", "Llegaste al tope: falta aprender el siguiente rango." })
  oficio({ "ic-curacion", "Primeros auxilios  225 de 300", "Te falta tela. Te llevo a juntarla a tu nivel." })
  oficio({ "ic-recoleccion", "Minería  122 de 150", "Hay vetas de tu nivel en Los Humedales." })
  oficio({ "ic-oficios", "Herrería  51 de 75", "Te faltan materiales. Te digo cuáles y dónde." })
  K.EnPagina(view, t, nada)
end

N.Emitir("SHOW_OPTIONS", "inicio")
RUN_TIMERS(3)
SNAP("159-maqueta2-inicio", O.frame)
for _, s in ipairs(S) do
  local l = {}
  for _, p in ipairs(O.PagesOf(s.key)) do l[#l + 1] = O.PageLabel(p) end
  print("MAQ " .. s.label .. ": " .. table.concat(l, ", "))
end
O.Select("planes")
RUN_TIMERS(3)
SNAP("159-maqueta2-misiones", O.frame)
O.Select("comercio")
RUN_TIMERS(3)
SNAP("159-maqueta2-oficios", O.frame)

---------------------------------------------------------------------------
-- El clic derecho del lobo (8 renglones) y el aviso de peligro
---------------------------------------------------------------------------
O.frame:Hide()
local ancla = CreateFrame("Frame", "AlfaMaquetaAncla", UIParent)
ancla:SetSize(220, 20)
ancla:SetPoint("CENTER", UIParent, "CENTER", 0, 200)
K.Menu(ancla, {
  { valor = 1, texto = "Mostrar o esconder mi guía", icono = "ic-guia" },
  { valor = 2, texto = "Abrir Alfa", icono = "ic-lobo" },
  { valor = 3, texto = "¿Qué quieres hacer?", icono = "ic-ruta" },
  { valor = 4, texto = "Llévame a…", icono = "ic-seguir" },
  { valor = 5, texto = "Mapa", icono = "ic-mapa" },
  { valor = 6, texto = "Mostrar u ocultar la flecha", icono = "ic-flecha" },
  { valor = 7, texto = "30 min sin avisos", icono = "ic-aviso" },
  { valor = 8, texto = "Reportar un problema", icono = "ic-alerta" },
}, nil, nada, 240)
RUN_TIMERS(2)
local menu
local f = EnumerateFrames and EnumerateFrames()
for _, h in ipairs(UIParent._children or {}) do
  if rawget(h, "dueno") == ancla then menu = h end
end
if menu then SNAP("159-maqueta2-clic", menu) else print("MAQ sin menú") end
local fondo = CreateFrame("Frame", nil, UIParent)
fondo:SetSize(420, 190)
fondo:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
K.AnclaAvisos():ClearAllPoints()
K.AnclaAvisos():SetPoint("TOPLEFT", fondo, "TOPLEFT", 20, -20)
local av = K.Aviso({ duracion = 600, modulo = "ruta", titulo = "Ojo antes de salir", texto = "Esta ruta entra a una zona de nivel 41 y tú eres 35.",
  icono = "ic-alerta", pedido = true, lya = false, importante = "siempre",
  acciones = { { texto = "Buscar otra", alClic = nada }, { texto = "Ir de todos modos", alClic = nada } } })
if type(av) == "table" then
  av:Show()
  av:SetAlpha(1)
  if K.RecolocarAvisos then K.RecolocarAvisos() end
  local entries, l, b, w, h = DUMP(fondo, { av })
  SNAPSHOTS["159-maqueta2-peligro"] = { entries = entries, l = l, b = b, w = w, h = h }
else print("MAQ sin aviso") end
PRUEBA_FIN()
