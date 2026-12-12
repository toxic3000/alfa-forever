-- banco: BANCO_FIEL=1
-- Pruebas de la 1.7.2 (1): la guía de un oficio se arma en el fondo.
--   1. El clic no la arma (la primera vez eran 50-120 ms seguidos); se abre sola en menos de un segundo, completa.
--   2. Si pides dos, se queda la última. En pelea espera a que termine.
--   3. Abrir la ventana de Oficios y la pestaña «Guía» de Pesca no la arma al pintar; su siguiente paso llega solo.
--   4. Lo que se rehace solo (subiste, aprendiste una receta) también va por pedazos.
--   5. El aviso de élite y el de materiales no buscan caminos del paso que sigue.
--   6. De una vez o por pedazos, sale la misma guía.
PRUEBA_AREA("1.7.2 oficios")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
RELOJ_FIEL()
CUADROS_JUEGO(5, 60)
local Ru = NS_OF("Alfa_Rutas")
local N = AlfaNucleo
local Of, T = Ru.OficiosGuia, Ru.Tareas
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()
CUADROS_JUEGO(2, 60)
local function actual() local g = Ru.Guia.Actual() return g and g.id or nil end
local function pasos(id) local g = Ru.Guia.Actual() return g and g.id == id and #g.pasos or 0 end

-- Cuántas veces se arma fuera de una tarea (en el clic o al pintar).
local directas, enTarea = 0, 0
local ctx = Of.Ctx
Of.Ctx = function(...)
  if T.Actual() then enTarea = enTarea + 1 else directas = directas + 1 end
  return ctx(...)
end
local function esperar(fn, seg)
  for i = 1, (seg or 2) * 60 do
    if fn() then return i end
    CUADROS_JUEGO(1 / 60, 60)
  end
  return nil
end

-- 1. el clic
for _, linea in ipairs({ 185, 186, 356 }) do
  directas, enTarea = 0, 0
  AlfaRuta.GuiaOficio(linea)
  REVISA(directas == 0, linea .. ": el clic arma la guía entera")
  local n = esperar(function() return actual() == Of.Id(linea) end, 2)
  REVISA(n ~= nil, linea .. ": la guía no se abrió")
  REVISA((n or 999) <= 60, linea .. ": tardó más de un segundo en abrirse (" .. tostring(n) .. " cuadros)")
  REVISA(enTarea == 1, linea .. ": se armó " .. enTarea .. " veces en el fondo")
  REVISA(pasos(Of.Id(linea)) > 5, linea .. ": llegó sin sus pasos")
end

-- 2. dos seguidas: la última; en pelea, al terminar
AlfaRuta.GuiaOficio(171)
AlfaRuta.GuiaOficio(197)
CUADROS_JUEGO(2, 60)
REVISA(actual() == Of.Id(197), "pedí dos y no quedó la última: " .. tostring(actual()))
local combate = InCombatLockdown
InCombatLockdown = function() return true end
AlfaRuta.GuiaOficio(202)
CUADROS_JUEGO(1, 60)
REVISA(actual() == Of.Id(197), "en plena pelea cambió la guía")
InCombatLockdown = combate
FIRE_EVENT("PLAYER_REGEN_ENABLED")
CUADROS_JUEGO(2, 60)

-- 3. las ventanas que enseñan su siguiente paso
local VO = NS_OF("Alfa_Comercio").VentanaOficios
directas = 0
if VO and VO.Abrir then
  VO.Abrir(164)
  REVISA(directas == 0, "abrir la ventana de Herrería arma la guía al pintar")
  CUADROS_JUEGO(2, 60)
  REVISA(directas == 0, "la ventana de Herrería arma la guía después, de una vez")
  local titulo = AlfaRuta.SiguientePasoOficio(164)
  local visto = VO.UI().paso.datos or VO.UI().paso.d
  local t = VO.UI().paso.titulo and VO.UI().paso.titulo.GetText and VO.UI().paso.titulo:GetText()
  t = t or (visto and visto.titulo)
  if titulo and t then REVISA(t == titulo, "el siguiente paso no llegó a la ventana: " .. tostring(t) .. " / " .. tostring(titulo)) end
  VO.Ventana():Hide()
end
directas = 0
local llego = 0
REVISA(AlfaRuta.PasosOficio(129, function() llego = llego + 1 end) == nil, "sin ninguna armada tenía que decir que espere")
REVISA(directas == 0, "pedir los pasos para pintar arma la guía")
CUADROS_JUEGO(1.5, 60)
REVISA(llego == 1, "no avisó que ya estaban los pasos (" .. llego .. ")")
REVISA(#(AlfaRuta.PasosOficio(129, function() end) or {}) > 3, "los pasos para pintar llegaron vacíos")

-- 4. lo que se rehace solo
AlfaRuta.GuiaOficio(185)
CUADROS_JUEGO(2, 60)
REVISA(actual() == Of.Id(185), "no volvió a Cocina")
directas, enTarea = 0, 0
local hab = Of.Habilidad
Of.Habilidad = function(l) local r, t = hab(l) if l == 185 and r then return math.min(r + 15, 300), math.max(t, 300) end return r, t end
FIRE_EVENT("SKILL_LINES_CHANGED")
CUADROS_JUEGO(3, 60)
REVISA(directas == 0, "subir de habilidad rehace la guía de una vez")
REVISA(enTarea >= 1, "subir 15 de habilidad ya no rehace la guía")
REVISA(actual() == Of.Id(185) and pasos(Of.Id(185)) > 5, "la guía rehecha se perdió")
Of.Habilidad = hab

-- 5. los avisos del recuadro no arman la vista del paso que sigue
AlfaRuta.GuiaOficio(197)
CUADROS_JUEGO(2, 60)
local live = Ru.Guia.PasoVivo()
local v = live and Ru.Guia.Vista(live)
local vistas, otra = 0, Ru.Guia.Vista
Ru.Guia.Vista = function(i, ...) if i ~= live then vistas = vistas + 1 end return otra(i, ...) end
local Gr = Ru.Grupo
if Gr and Gr.Elite then Gr.Elite(v, live) end
local Cm = Ru.Comprar
if Cm and Cm.Faltan then Cm.Faltan() end
Ru.Guia.Vista = otra
REVISA(Gr and Gr.Elite and Cm and Cm.Faltan, "sin Grupo o Comprar: la prueba no miró nada")
REVISA(vistas == 0, "los avisos armaron " .. vistas .. " vistas de pasos que no son el de ahora")

-- 6. la misma guía de las dos maneras
if not Of.EnFondo then REVISA(false, "no hay armado en el fondo") PRUEBA_FIN() return end
local function firma(def)
  local t = {}
  for _, s in ipairs(def.steps) do
    t[#t + 1] = tostring(s.title)
    for _, g in ipairs(s.goals or {}) do t[#t + 1] = tostring(g.t) .. ":" .. tostring(g.item or g.spell or g.npc or g.rank or "") .. "x" .. tostring(g.count or "") end
  end
  return table.concat(t, "|")
end
for _, linea in ipairs({ 333, 182, 165 }) do
  local a = firma((Of.Armar(linea)))
  local b
  Of.EnFondo(linea, function(r) b = r and firma(r.def) end)
  CUADROS_JUEGO(2, 60)
  REVISA(a == b, linea .. ": por pedazos sale otra guía")
end
PRUEBA_FIN()
