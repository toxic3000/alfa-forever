-- Prueba de la 1.4.3: experiencia de usuario en Rutas, Mundo, Bolsas, Comercio,
-- Recolección, Pesca, Combate, Curación, Mazmorras, La Jauría, Enciclopedia y
-- Talentos (área uxb, docs/notas-1.4.3/uxb.md).
--
-- Recorrido como jugador: lo que confunde, cuesta clics o no contesta. Cada
-- paso ejerce una mejora (UX-B1..B25); todas fallan con el código de antes
-- (no existían: botones que no decían nada, vacíos sin salida, cosas que no se
-- podían deshacer, listas sin buscar).
PRUEBA_AREA("1.4.3 uxb")
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(name, root, extra)
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[name] = { entries = entries, l = l, b = b, w = w, h = h }
end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local MN = NS_OF("Alfa_Manada")
local MP = NS_OF("Alfa_Pesca")
local MW = NS_OF("Alfa_Mundo")
local MB = NS_OF("Alfa_Bolsas")
local MR = NS_OF("Alfa_Rutas")
local MC = NS_OF("Alfa_Curacion")
local ME = NS_OF("Alfa_Enciclopedia")
local MT = NS_OF("Alfa_Builds")
local MCo = NS_OF("Alfa_Comercio")
local MRe = NS_OF("Alfa_Recoleccion")
local MCb = NS_OF("Alfa_Combate")
local MM = NS_OF("Alfa_Mazmorras")

-- Lo que Alfa dice: avisos (sin quitarles la ventanita), diálogos e impresos.
local AVISOS, DIALOGOS, IMPRESOS = {}, {}, {}
local avisoReal, dialogoReal, imprimirReal = K.Aviso, K.Dialogo, N.Imprimir
K.Aviso = function(o) AVISOS[#AVISOS + 1] = o return avisoReal(o) end
K.Dialogo = function(o) DIALOGOS[#DIALOGOS + 1] = o return {} end
N.Imprimir = function(...)
  local t = {}
  for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end
  IMPRESOS[#IMPRESOS + 1] = table.concat(t, " ")
  return imprimirReal(...)
end
local function limpiar() AVISOS, DIALOGOS, IMPRESOS = {}, {}, {} end
local function aviso(trozo)
  for i = #AVISOS, 1, -1 do
    local o = AVISOS[i]
    if tostring(o.titulo or ""):find(trozo, 1, true) or tostring(o.texto or ""):find(trozo, 1, true) then return o end
  end
end
local function accionDe(o, texto)
  if not o then return nil end
  if o.accion and o.accion.texto == texto then return o.accion end
  for _, a in ipairs(o.acciones or {}) do if a.texto == texto then return a end end
end
local function impreso(trozo)
  for i = #IMPRESOS, 1, -1 do if IMPRESOS[i]:find(trozo, 1, true) then return IMPRESOS[i] end end
end
local function vacioCon(v, texto)
  return v and v:IsShown() and v.Accion and v.Accion:IsShown() and v.alfaDatos and v.alfaDatos.accion
    and v.alfaDatos.accion.texto == texto
end

---------------------------------------------------------------------------
PASO("UX-B1. «Olvidar a todos» pregunta antes y no borra a quien tiene tu nota", function()
  local Cp = MN.Companeros
  local d = N.Datos("manada")
  local ahora = time()
  d.companeros = {
    ["ana"] = { nombre = "Ana", veces = 5, t = ahora - 100, clase = "PRIEST", claseNombre = "Sacerdotisa", nivel = 30, zona = "Los Baldíos" },
    ["beto"] = { nombre = "Beto", veces = 1, t = ahora - 50, clase = "WARRIOR", claseNombre = "Guerrero", nivel = 28, zona = "Durotar", nota = "buen tanque", estrellas = 4 },
    ["caro"] = { nombre = "Caro", veces = 3, t = ahora - 10, clase = "MAGE", claseNombre = "Maga", nivel = 31, zona = "Mulgore" },
  }
  limpiar()
  Cp.PedirOlvidar()
  local dl = DIALOGOS[1]
  REVISA(dl and dl.peligro and tostring(dl.texto):find("Se queda 1", 1, true), "«Olvidar a todos» borró sin preguntar o no dijo quién se queda")
  REVISA(Cp.De("Ana") ~= nil, "se borró antes de aceptar")
  if dl and dl.alAceptar then dl.alAceptar() end
  REVISA(Cp.De("Ana") == nil and Cp.De("Caro") == nil, "no olvidó a los compañeros sin nota")
  REVISA(Cp.De("Beto") ~= nil, "olvidó a quien tiene tu nota y tus estrellas")
end)

PASO("UX-B2. Con quién cazaste: buscar y ordenar (el orden se recuerda)", function()
  local Cp = MN.Companeros
  local d = N.Datos("manada")
  local ahora = time()
  d.companeros = {
    ["ana"] = { nombre = "Ana", veces = 5, t = ahora - 100, claseNombre = "Sacerdotisa", zona = "Los Baldíos" },
    ["beto"] = { nombre = "Beto", veces = 1, t = ahora - 50, claseNombre = "Guerrero", zona = "Durotar", nota = "buen tanque", estrellas = 4 },
    ["caro"] = { nombre = "Caro", veces = 3, t = ahora - 10, claseNombre = "Maga", zona = "Mulgore" },
  }
  REVISA(#Cp.Filtrada("bald") == 1 and Cp.Filtrada("bald")[1].nombre == "Ana", "buscar por zona no encontró a Ana")
  REVISA(#Cp.Filtrada("tanque") == 1, "buscar por tu nota no encontró a Beto")
  REVISA(Cp.Filtrada("", "veces")[1].nombre == "Ana", "«Más veces» no puso primero a Ana")
  REVISA(Cp.Filtrada("", "estrellas")[1].nombre == "Beto", "«Estrellas» no puso primero a Beto")
  REVISA(Cp.Filtrada("", "reciente")[1].nombre == "Caro", "«Recientes» no puso primero a Caro")
  Cp.SetOrden("veces")
  REVISA(Cp.Orden() == "veces" and N.Datos("manada").companerosOrden == "veces", "el orden no se recuerda")
  REVISA(Cp.Abrir(), "la ventana no abrió")
  TIEMPO_CORTO(0.3)
  Cp.Buscar("zzz")
  TIEMPO_CORTO(0.3)
  local v = Cp.Ventana()
  SNAP("143-uxb-companeros", v)
  -- el vacío de la búsqueda trae «Borrar la búsqueda»
  local vacio
  for _, f in ipairs(ALL_FRAMES()) do if f.alfaDatos and f.alfaDatos.titulo == "Nadie con ese nombre" then vacio = f end end
  REVISA(vacioCon(vacio, "Borrar la búsqueda"), "sin resultados no hay «Borrar la búsqueda»")
  Cp.Buscar("")
  Cp.SetOrden("reciente")
  v:Hide()
end)

PASO("UX-B3. Diario de pesca: el filtro se recuerda y el vacío lo quita", function()
  local V = MP.V
  REVISA(V and V.Abrir, "no hay ventana de pesca")
  if not V then return end
  N.DatosPersonaje("pesca").diarioFiltro = "especial"
  V.Abrir("diario")
  TIEMPO_CORTO(0.5)
  REVISA(N.DatosPersonaje("pesca").diarioFiltro == "especial", "al abrir el diario se perdió el filtro que elegiste")
  local seg
  for _, f in ipairs(ALL_FRAMES()) do
    if f.alfaValorOpcion == "especial" and f:IsShown() then seg = f end
  end
  local bus
  for _, f in ipairs(ALL_FRAMES()) do
    if f.Campo and f.Ayuda and f.Ayuda.GetText and f.Ayuda:GetText() == "Buscar en el diario" then bus = f end
  end
  REVISA(bus ~= nil, "no encontré el buscador del diario")
  if not bus then return end
  bus:SetTexto("zzzqqq")
  TIEMPO(1)
  local vacio
  for _, f in ipairs(ALL_FRAMES()) do
    if f.alfaDatos and f.alfaDatos.titulo == "Nada con ese nombre" and f:IsShown() then vacio = f end
  end
  REVISA(vacioCon(vacio, "Ver todo el diario"), "el vacío del diario no trae «Ver todo el diario»")
  if vacio and vacio.alfaDatos and vacio.alfaDatos.accion then vacio.alfaDatos.accion.alClic() end
  REVISA(N.DatosPersonaje("pesca").diarioFiltro == nil and bus:Texto() == "", "«Ver todo el diario» no quitó el filtro y la búsqueda")
end)

PASO("UX-B4. Cocina: quitar o vaciar la cola se puede deshacer", function()
  local Co = MP.Cocina
  Co.cola = { { hechizo = 1, nombre = "Bagre asado", cantidad = 5, hechas = 0 }, { hechizo = 2, nombre = "Pescado picante", cantidad = 2, hechas = 1 } }
  limpiar()
  Co.QuitarConDeshacer()
  REVISA(#Co.cola == 0, "«Vaciar» no vació la cola")
  local o = aviso("Vacié tu cola de cocina")
  local d = accionDe(o, "Deshacer")
  REVISA(d ~= nil, "vaciar la cola no ofrece «Deshacer»")
  if d then d.alClic() end
  REVISA(#Co.cola == 2 and Co.cola[2].hechas == 1, "«Deshacer» no devolvió la cola como estaba")
  limpiar()
  Co.QuitarConDeshacer(1)
  REVISA(#Co.cola == 1 and aviso("Quité Bagre asado"), "quitar uno no lo dijo")
  Co.Deshacer()
  REVISA(#Co.cola == 2, "deshacer quitar uno no lo devolvió")
  Co.cola = {}
end)

PASO("UX-B5 y B6. Pesca: los vacíos de Sesiones y Estadísticas traen su salida", function()
  local V = MP.V
  if not V then return end
  local s = N.DatosPersonaje("pesca")
  V.Abrir("sesiones")
  TIEMPO_CORTO(0.5)
  local vs
  for _, f in ipairs(ALL_FRAMES()) do
    local t = f.alfaDatos and f.alfaDatos.titulo
    if (t == "Todavía no tienes sesiones" or t == "No hay sesiones con ese filtro") and f:IsShown() then vs = f end
  end
  REVISA(vs ~= nil, "la pestaña Sesiones sin sesiones no dice «Todavía no tienes sesiones»")
  V.Abrir("estadisticas")
  TIEMPO_CORTO(0.5)
  local ve
  for _, f in ipairs(ALL_FRAMES()) do
    if f.alfaDatos and f.alfaDatos.titulo == "Todavía no has pescado nada en esta sesión" and f:IsShown() then ve = f end
  end
  REVISA(ve ~= nil, "no salió el vacío de Estadísticas")
  if ve and not MP.Modo() then
    REVISA(vacioCon(ve, "Abrir el modo pesca"), "el vacío de Estadísticas no trae «Abrir el modo pesca»")
  end
  local menu = MP.Aqui and MP.Aqui.Menu and MP.Aqui.Menu()
  if menu then
    for _, f in ipairs(menu.filas) do
      if f.nombre == "Tus lugares que más dejan" then REVISA(f.icono == "ic-oro", "«Tus lugares que más dejan» sigue con una palomita") end
    end
  end
  local vv = MP.V and MP.V.Visible and MP.V.Visible()
  if vv then for _, f in ipairs(ALL_FRAMES()) do if f:GetName() == "AlfaPescaVentana" then f:Hide() end end end
end)

PASO("UX-B7. Mundo: buscar sin resultados trae «Borrar la búsqueda»", function()
  local Bu = MW.Buscar
  REVISA(Bu and Bu.Abrir, "no existe la búsqueda del mapa")
  if not Bu then return end
  Bu.Abrir(UIParent, "zzzqqq")
  TIEMPO_CORTO(0.5)
  local F = Bu.Marco()
  local vacio = F and F.Lista and F.Lista.Vacio
  REVISA(vacioCon(vacio, "Borrar la búsqueda"), "«Ningún lugar con ese nombre» no trae «Borrar la búsqueda»")
  if F then F:Hide() end
end)

PASO("UX-B8. Tu banco sin foto: «Llévame al banco» en el mismo vacío", function()
  local V = MB.Ventana
  local r = MB.Datos and MB.Datos.Actual and MB.Datos.Actual()
  if r then r.banco, r.bancoVisto = nil, nil end
  V.MostrarBanco(nil)
  TIEMPO_CORTO(0.5)
  local f = V.Ventana("banco")
  REVISA(f and f:IsShown(), "no se abrió la ventana del banco")
  if f and f.Vacio and f.Vacio:IsShown() then
    REVISA(vacioCon(f.Vacio, "Llévame al banco"), "el banco sin foto no ofrece «Llévame al banco»")
    SNAP("143-uxb-banco", f)
  else
    REVISA(false, "el banco sin foto no mostró su vacío (prueba mal armada)")
  end
  if V.CerrarBanco then V.CerrarBanco() end
end)

PASO("UX-B9 y B10. Rutas: «Llévame a…» sin resultado y Guías terminadas vacías", function()
  local vj = MR.Viaje
  local abrir = rawget(_G, "AlfaRuta") and AlfaRuta.Llevame
  local v = MR.VentanaSimple({ nombre = "AlfaUxbPrueba", titulo = "Prueba", buscador = { ayuda = "Buscar", alCambiar = function() end },
    vacio = { lobo = "atento", titulo = "No encontré ese lugar", texto = "Prueba con otra palabra." } })
  v.Buscador:SetTexto("zzz", true)
  v:Llenar({}, "Prueba")
  TIEMPO_CORTO(0.3)
  REVISA(vacioCon(v.Lista.Vacio, "Borrar la búsqueda"), "una lista vacía por la búsqueda no trae «Borrar la búsqueda»")
  v.Buscador:SetTexto("", true)
  v:Llenar({}, "Prueba")
  REVISA(not (v.Lista.Vacio.Accion and v.Lista.Vacio.Accion:IsShown()), "sin búsqueda, el vacío ofreció borrarla")
  v:Cerrar()
  local Hi = MR.Historial
  local d = Hi.Lista and Hi.Lista()
  if type(d) == "table" then for i = #d, 1, -1 do d[i] = nil end end
  Hi.Abrir()
  TIEMPO_CORTO(0.3)
  local w = Hi.Ventana()
  REVISA(w and vacioCon(w.Lista.Vacio, "¿Qué quieres hacer?"), "«Aún no terminas ninguna guía» no trae «¿Qué quieres hacer?»")
  if w then w:Cerrar() end
end)

PASO("UX-B11. La «×» del rastreador dice cómo volver a ver la guía", function()
  local Rs = MR.Rastreador
  limpiar()
  Rs.OcultarConAviso()
  REVISA(A.Get("ui.shown") == false, "la «×» no ocultó la guía")
  local o = aviso("Guardé tu guía")
  local m = accionDe(o, "Mostrarla")
  REVISA(m ~= nil, "ocultar la guía no dice cómo volver (ni trae «Mostrarla»)")
  if m then m.alClic() end
  REVISA(A.Get("ui.shown") == true, "«Mostrarla» no la volvió a mostrar")
end)

PASO("UX-B12. Curación: «Copiar mis atajos» y «Restablecer» siempre contestan", function()
  local M = MC
  local copiar = M.CopiarBlizzard
  limpiar()
  M.CopiarBlizzard = function() return 0, 0 end
  M.CopiarYDecir()
  REVISA(impreso("No había nada nuevo que copiar"), "sin atajos que copiar, el botón no dijo nada")
  M.CopiarBlizzard = function() return 0, 2 end
  M.CopiarYDecir()
  REVISA(impreso("tus 2 atajos de Blizzard son macros"), "con macros, no dijo por qué no copió")
  M.CopiarBlizzard = copiar
  limpiar()
  M.ReiniciarPosicion()
  REVISA(impreso("volvieron a su lugar"), "«Restablecer» de Curación no dijo nada")
end)

PASO("UX-B13. Enciclopedia: «A mi lista de compras» dice cuántas llevas", function()
  local C = rawget(_G, "AlfaComercio")
  REVISA(C and C.Lista, "no hay lista de compras")
  if not (C and C.Lista) then return end
  if C.Lista.Vaciar then C.Lista.Vaciar() end
  local f = ME.F.Objeto(2589)
  REVISA(f and f.acciones and f.acciones.compraCuantas, "la ficha del objeto no sabe cuántas hay en tu lista")
  if not (f and f.acciones and f.acciones.compraCuantas) then return end
  REVISA(f.acciones.compraCuantas() == 0, "sin agregarla ya decía que estaba")
  f.acciones.compra()
  f.acciones.compra()
  REVISA(f.acciones.compraCuantas() == 2, "tras dos clics no dice 2")
  C.Lista.Vaciar()
end)

PASO("UX-B14 y B15. Tus marcadores: la distancia y Enter en el buscador", function()
  local Mk, PM = MW.Marcadores, MW.PanelMarcadores
  local DP = MW.DistanciaPines
  local linea = DP.Linea
  DP.Linea = function() return "A 120 yd, al norte" end
  for i = 1, 8 do Mk.Crear({ mapa = 1411, x = 40 + i, y = 50, nombre = "Punto " .. i }) end
  PM.Alternar(UIParent)
  TIEMPO_CORTO(0.4)
  local F = PM.Marco()
  local fila
  for _, x in ipairs(F.Lista.filas or {}) do if x:IsShown() and x.Donde then fila = x break end end
  REVISA(fila and tostring(fila.Donde:GetText()):find("A 120 yd", 1, true), "la fila del marcador no dice a qué distancia está")
  local ido
  local W = MW.Ventana
  local ir = W and W.IrAMarcador
  if W then W.IrAMarcador = function(m) ido = m end end
  F.Buscador:SetTexto("Punto 3")
  TIEMPO(1)
  FIRE(F.Buscador.Campo, "OnEnterPressed")
  REVISA(ido and ido.nombre == "Punto 3", "Enter en el buscador de marcadores no llevó el mapa al primero")
  if W then W.IrAMarcador = ir end
  F.Buscador:SetTexto("", true)
  DP.Linea = linea
  F:Hide()
  -- La Biblioteca de guías: Enter abre la primera que encontró.
  local B = MR.Biblioteca
  -- (puente 1.5.0: la Biblioteca lista las guías de AlfaGuia; sin guías generadas en
  -- el banco, una de prueba para buscar)
  if AlfaGuia and AlfaGuia.Registrar then
    AlfaGuia.Registrar({ id = "prueba143/a", titulo = "Guía de la manada", categoria = "nivel", niveles = { 1, 60 },
      pasos = { { objetivos = { { tipo = "subir", nivel = 2 } } } } })
  end
  B.Abrir()
  TIEMPO_CORTO(0.4)
  local bus = B.Buscador and B.Buscador()
  local detalle
  local det = B.Detalle
  B.Detalle = function(id) detalle = id end
  if bus then bus:SetTexto("a") TIEMPO(1) FIRE(bus.Campo, "OnEnterPressed") end
  REVISA(detalle ~= nil, "Enter en el buscador de guías no abrió la primera")
  B.Detalle = det
  if bus then bus:SetTexto("", true) end
  for _, f in ipairs(ALL_FRAMES()) do if f:GetName() == "AlfaBiblioteca" then f:Hide() end end
end)

PASO("UX-B16. Quitar el silencio a un lobo se puede deshacer", function()
  local Ca = MN.Callados
  Ca.Poner("Rufo", true)
  local v = Ca.Ventana()
  TIEMPO_CORTO(0.3)
  local boton
  for _, f in ipairs(ALL_FRAMES()) do
    if f.alfaClave and f.Quitar and f:IsShown() then boton = f.Quitar end
  end
  REVISA(boton ~= nil, "no se ve la fila del lobo silenciado")
  limpiar()
  if boton then FIRE(boton, "OnClick", "LeftButton") end
  REVISA(not Ca.Esta("Rufo"), "«Quitar el silencio» no lo quitó")
  local d = accionDe(aviso("ya no está en silencio"), "Deshacer")
  REVISA(d ~= nil, "quitar el silencio no ofrece «Deshacer»")
  if d then d.alClic() end
  REVISA(Ca.Esta("Rufo"), "«Deshacer» no volvió a silenciarlo")
  Ca.Poner("Rufo", false)
  if v then v:Hide() end
end)

PASO("UX-B17. Talentos: la cadena para compartir se selecciona y dice Ctrl+C", function()
  local P = MT.Pagina
  REVISA(P and P.CampoCopia, "no hay página de Talentos")
  if not P then return end
  N.Abrir(MT.ID or "builds")
  TIEMPO_CORTO(0.3)
  P.Ir("compartir")
  TIEMPO_CORTO(0.5)
  local campo = P.CampoCopia()
  REVISA(campo ~= nil, "no se armó la vista Compartir")
  if not campo then return end
  campo:Copiar()
  local _, msg = P.CampoCopia()
  REVISA(msg and msg:find("Ctrl+C", 1, true), "al seleccionar no dijo cómo copiar")
  P.Ir("talentos")
end)

PASO("UX-B18 a B20. Avisos con el siguiente paso: bolsa grande, subastas vendidas, oficios", function()
  -- Bolsa más grande que la tuya más chica: «Abrir mis bolsas».
  local Bn = MB.BolsaNueva
  local nuevas, huecos = Bn.Nuevas, Bn.Huecos
  Bn.Nuevas = function() return { { bolsa = 0, casilla = 1, id = 4500, link = "x" } } end
  Bn.Huecos = function() return 0, { casillas = 6 } end
  local T0, CS0 = rawget(_G, "C_TooltipInfo"), rawget(_G, "CONTAINER_SLOTS")
  CONTAINER_SLOTS = "%d Casillas %s"
  C_TooltipInfo = { GetBagItem = function() return { lines = { { leftText = "Bolsa de lana" }, { leftText = "10 Casillas Bolsa" } } } end }
  limpiar()
  local ok, e = pcall(Bn.RevisarAhora)
  C_TooltipInfo, CONTAINER_SLOTS = T0, CS0
  Bn.Nuevas, Bn.Huecos = nuevas, huecos
  REVISA(ok, "revisar la bolsa nueva dio error: " .. tostring(e))
  local o = aviso("Una bolsa más grande")
  REVISA(o and accionDe(o, "Abrir mis bolsas") ~= nil, "«Una bolsa más grande» no trae «Abrir mis bolsas»")
  -- Se vendió una subasta: «Llévame al buzón».
  local Su = MCo.Subastas
  local leer = Su.Leer
  Su.Leer = function() return {}, 1, 50000 end
  limpiar()
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  Su.AlLlegar()
  Su.Leer = leer
  local s = aviso("tus subastas")
  REVISA(s and accionDe(s, "Llévame al buzón"), "«¡Se vendió…!» no trae «Llévame al buzón»")
  -- La ventana de oficios recuerda el último oficio que viste.
  local VO = MCo.VentanaOficios
  N.DatosPersonaje("comercio").oficioVisto = nil
  local orden = MCo.OFICIOS_GUIA and MCo.OFICIOS_GUIA.ORDEN or {}
  local linea = orden[2] or orden[1]
  VO.Abrir(linea)
  REVISA(linea and N.DatosPersonaje("comercio").oficioVisto == linea, "no se anotó el oficio que viste")
  local v = VO.Ventana()
  if v then v:Cerrar() end
end)

PASO("UX-B21. Lobos con Alfa: buscar, solo conectados y susurrar", function()
  local Ce = MN.Censo
  local d = N.Datos("manada")
  d.censo = { ["luna"] = { nombre = "Luna", version = "1.4.3", nivel = 40, t = time() },
    ["rayo"] = { nombre = "Rayo", version = "1.4.2", nivel = 20, t = time() - 86400 } }
  REVISA(#Ce.Filtrada("lun") == 1, "buscar por nombre no encontró a Luna")
  REVISA(#Ce.Filtrada("", true) == 1, "«Conectados» no dejó solo a Luna")
  local t = Ce.Tarjetas()
  local conSusurro = 0
  for _, x in ipairs(t) do if x.accion and x.accion.texto == "Susurrar" then conSusurro = conSusurro + 1 end end
  REVISA(conSusurro == 1, "el lobo conectado no trae «Susurrar» (o lo trae el desconectado)")
  N.Datos("manada").censoSoloConectados = true
  REVISA(Ce.SoloConectados(), "«Conectados» no se recuerda")
  N.Datos("manada").censoSoloConectados = nil
end)

PASO("UX-B22. Curación: «Guardar mis clics» dice en qué mapa quedaron", function()
  local padre = CreateFrame("Frame", nil, UIParent)
  local b = MC.BloqueMapas(padre)
  limpiar()
  FIRE(b.Guardar, "OnClick", "LeftButton")
  REVISA(impreso("Guardé tus clics de ahora en"), "«Guardar mis clics de ahora» no dijo dónde quedaron")
  padre:Hide()
end)

PASO("UX-B23. Te falta la herramienta: el siguiente paso a un clic", function()
  local Av = MRe.Avisos
  local h = Av.HERRAMIENTAS and Av.HERRAMIENTAS[1]
  REVISA(h, "no hay herramientas de recolección")
  if not h then return end
  local CI = C_Item
  local nombre = CI.GetItemNameByID
  CI.GetItemNameByID = function(id) if id == h.id then return "Pico de minero" end return nombre and nombre(id) end
  limpiar()
  Av.AlError("Requiere Pico de minero")
  CI.GetItemNameByID = nombre
  local o = aviso("Te falta la herramienta")
  REVISA(o and (accionDe(o, "¿Dónde la compro?") or accionDe(o, "Llévame al banco")), "«Te falta la herramienta» no trae qué hacer")
end)

PASO("UX-B24. «Lo que te tumbó» trae «Ver en Combate»", function()
  local Ca = MCb.Caida
  local ult, tx = Ca.Ultima, Ca.Texto
  Ca.Ultima = function() return { t = time() } end
  Ca.Texto = function() return "Lo último que te pegó: Jabalí (120)." end
  limpiar()
  Ca.Ver(true)
  Ca.Ultima, Ca.Texto = ult, tx
  REVISA(accionDe(aviso("Lo que te tumbó"), "Ver en Combate"), "«Lo que te tumbó» no trae «Ver en Combate»")
end)

PASO("UX-B25. El resumen de la mazmorra no se pierde si una pelea lo quita", function()
  local Rs = MM.ResumenVuelta
  local key
  for k in pairs(MM.D and MM.D.Lista and {} or {}) do key = k end
  local lista = MM.D.Lista()
  key = lista[1] and (lista[1].key or lista[1].clave or lista[1].id)
  REVISA(key ~= nil, "no hay mazmorras (prueba mal armada)")
  if not key then return end
  Rs.Pintar(key, { seg = 1800 }, 1)
  REVISA(Rs.Visible(), "no se pintó el resumen")
  local antes = #(N.Perdidos() or {})
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  TIEMPO_CORTO(0.2)
  REVISA(not Rs.Visible(), "el resumen se quedó en combate")
  local l = N.Perdidos() or {}
  REVISA(#l > antes and tostring(l[1].titulo):find("Completaste", 1, true), "el resumen quitado por la pelea no quedó en «Lo que me perdí»")
  REVISA(N.AccionPerdido(l[1]) and N.AccionPerdido(l[1]).texto == "Ver la mazmorra", "lo perdido no trae «Ver la mazmorra»")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

K.Aviso, K.Dialogo, N.Imprimir = avisoReal, dialogoReal, imprimirReal
PRUEBA_FIN()
