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
  REVISA(table.concat(t, ", ") == "Mis misiones, Para ti, Mazmorras, Enciclopedia", "Misiones trae: " .. table.concat(t, ", "))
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

-- (1.5.11: el orden y las tarjetas de la página nueva los revisa prueba_1511_planes.lua)
local ui
PASO("escribir una meta arma su plan", function()
  abrir("planes")
  ui = Ru.PlanesUI
  if not REVISA(ui and ui.buscador, "no está el buscador") then return end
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

PASO("en Misiones ya no se repite lo de planes", function()
  abrir("rutas")
  Ru.VerMas(true) RUN_TIMERS(2)
  for _, x in ipairs(Ru.OpcionesPagina()) do
    REVISA(x.titulo ~= "Lo que sigues" and x.titulo ~= "Conseguir un objeto", "Misiones repite «" .. tostring(x.titulo) .. "»")
  end
  Ru.VerMas(false)
end)
PRUEBA_FIN()
