-- banco: BANCO_FIEL=1
-- Maqueta (no es prueba ni toca el código): cómo se vería la ventana de Alfa con el menú simple y
-- «¿Qué quieres hacer?» que propone docs/notas-1.5.9/retro-menu.md. Los datos son de ejemplo.
PRUEBA_AREA("analisis 159 maqueta")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
SNAPSHOTS = {}
BANCO_LETRA = 0.64
local N = AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
N.PonerAjuste("bienvenida.modo", "completo")
local O = N.Ventana
local S = O.SECCIONES
local por = {}
for _, s in ipairs(S) do por[s.key] = s end
local function pag(sec, clave) for _, p in ipairs(O.PagesOf(sec)) do if p.key == clave then return p end end end
-- Las páginas a su sección nueva (solo en esta escena)
local function mover(clave, de, a, nombre)
  local p = pag(de, clave)
  if p then p.seccion = a if nombre then p.label = nombre end end
  return p
end
local inicio = pag("hoy", "inicio")
mover("rutas", "aventura", "aventura", "Mi guía y mis misiones")
mover("mazmorras", "aventura", "aventura", "Mazmorras")
mover("planes", "planes", "ajustes")
mover("enciclopedia", "aventura", "ajustes")
mover("comercio", "oficios", "oficios", "Vender y subastar")
mover("recoleccion", "mundo", "oficios", "Juntar")
mover("vista", "mundo", "ajustes")
mover("lya", "personaje", "manada", "Lya")
mover("manada", "manada", "manada", "Mi manada")
por.hoy.label = "Inicio"
por.aventura.label, por.aventura.icon = "Misiones", "ic-misiones"
por.oficios.label = "Oficios y oro"
por.personaje.label = "Mi personaje"
por.mundo.label, por.mundo.icon = "Mapa", "ic-mapa"
por.manada.label = "Manada"
for i = #S, 1, -1 do S[i] = nil end
for _, k in ipairs({ "hoy", "aventura", "oficios", "personaje", "mundo", "manada" }) do S[#S + 1] = por[k] end

inicio.label, inicio.subtitle = "Inicio", "Sigue con lo tuyo o dime qué quieres hacer."
inicio.custom = function(view)
  local t = K.Tablero(view, { margen = N.MargenPagina() })
  t:SetAccion(nil)
  local g = t:AgregarBloque(K.Rejilla(t.Extra, { min = 600, gap = 10, variante = "accion" }))
  g:Llenar({ { icono = "ic-huella", tono = "acento", titulo = "Tu guía: Vega de Tuercespina",
    texto = "Ahora: caza panteras jóvenes, a 2 min de aquí.", accion = { texto = "Seguir", icono = "ic-seguir", alClic = function() end } } })
  t:AgregarBloque(K.Seccion(t.Extra, "¿Qué quieres hacer?  Marca una o varias"), { espacio = K.ESP.m })
  local r = t:AgregarBloque(K.Rejilla(t.Extra, { min = 256, gap = 10, variante = "compacta" }), { espacio = K.ESP.s })
  r:Llenar({
    { icono = "ic-exito", tono = "exito", elegida = true, titulo = "Entregar lo listo", texto = "3 misiones, 2 zonas", valor = "Sí", alClic = function() end },
    { icono = "ic-misiones", tono = "neutro", titulo = "Misiones cerca", texto = "10 de tu nivel aquí", alClic = function() end },
    { icono = "ic-oro", tono = "oro", elegida = true, titulo = "Hacer oro", texto = "Panteras, a 8 min", valor = "Sí", alClic = function() end },
    { icono = "ic-oficios", tono = "neutro", titulo = "Subir un oficio", texto = "Cocina 225, Minería 122…", alClic = function() end },
    { icono = "ic-mazmorra", tono = "neutro", titulo = "Una mazmorra", texto = "Monasterio Escarlata", alClic = function() end },
    { icono = "ic-comercio", tono = "neutro", titulo = "Mandados", texto = "Vender, reparar, instructor", alClic = function() end },
  })
  local e = t:AgregarBloque(K.Rejilla(t.Extra, { min = 600, gap = 10, variante = "accion" }), { espacio = K.ESP.s })
  e:Llenar({ { icono = "ic-ruta", tono = "acento", titulo = "4 paradas, unos 40 min",
    texto = "|cffe8b04bOjo: pasas junto a enemigos de nivel 41.|r", accion = { texto = "Empezar", icono = "ic-seguir", alClic = function() end } } })
  t:AgregarBloque(K.Seccion(t.Extra, "Llévame a…"), { espacio = K.ESP.m })
  local seg = K.Segmentos(t.Extra, { estilo = "pildoras", opciones = { { valor = "v", texto = "Vender" }, { valor = "r", texto = "Reparar" }, { valor = "i", texto = "Instructor" },
    { valor = "b", texto = "Banco" }, { valor = "p", texto = "Posada" }, { valor = "z", texto = "Buzón" }, { valor = "o", texto = "Otro lugar…" } }, valor = "", alCambiar = function() end })
  t:AgregarBloque(seg, { espacio = K.ESP.s })
  K.EnPagina(view, t, function() end)
end
N.Emitir("SHOW_OPTIONS", "inicio")
RUN_TIMERS(3)
local function SNAP(nombre, raiz)
  local entries, l, b, w, h = DUMP(raiz)
  SNAPSHOTS[nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
SNAP("159-menu-propuesta-inicio", O.frame)
for _, s in ipairs(S) do
  local l = {}
  for _, p in ipairs(O.PagesOf(s.key)) do l[#l + 1] = O.PageLabel(p) end
  print("MAQ " .. s.label .. ": " .. table.concat(l, ", "))
end
O.Select("comercio")
RUN_TIMERS(3)
SNAP("159-menu-propuesta-oficios", O.frame)
PRUEBA_FIN()
