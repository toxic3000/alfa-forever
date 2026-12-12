-- banco: BANCO_FIEL=1
-- Prueba de la 1.6.1 (rama «Planes»): cuántas veces se usa cada botón de Planes.
--
-- Medido (H): en el juego de Toxic, `bienvenida.usados` guarda 10 claves y ninguna es de Planes; no hay cómo saber qué
-- botón se usa y cuál sobra. «Lo más usado» (Usados.lua) es de ajustes: meter ahí los botones lo ensuciaría. Planes
-- lleva su propia cuenta (AlfaRuta.UsoPlanes), por cuenta, sin crecer, y `/alfa rendimiento` la dice. KPI: botones de
-- Planes con uso registrado (base 0). Falla con la 1.6.0.
-- 1.7.1 (U1): va en la cuenta de toda Alfa (N.Uso) y el detalle por botón lo dice `/alfa uso`, con el nombre del botón.
PRUEBA_AREA("1.6.1 planes uso")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Ru = NS_OF("Alfa_Rutas")
local Pl, EC = Ru.Planes, Ru.EnCurso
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
local menu
K.Menu = function(dueno, op, valor, alElegir) menu = { op = op, elegir = alElegir } end

local Up = Ru.UsoPlanes
local function n(clave)
  local d = Up and Up.Datos and Up.Datos()
  local x = d and d.b and d.b[clave]
  return type(x) == "table" and x.n or 0
end

local ids = {}
for i, q in ipairs({ 783, 7 }) do
  local id = "prueba161uso/" .. i
  Gu.Registrar({ id = id, categoria = "nivel", faccion = "A", niveles = { i, i + 2 }, zona = 1429,
    pasos = { { objetivos = { { tipo = "aceptar", mision = q } } }, { objetivos = { { tipo = "entregar", mision = q } } } } })
  ids[i] = id
end

PASO("Planes lleva su cuenta, aparte de «Lo más usado»", function()
  if not REVISA(type(Up) == "table" and type(Up.Anotar) == "function" and type(Up.Datos) == "function", "no hay cuenta de uso de Planes") then return end
  local antes = 0
  for _ in pairs(N.Datos("bienvenida").usados or {}) do antes = antes + 1 end
  abrir("planes")
  REVISA(n("pagina") == 1, "abrir la página no se cuenta: " .. n("pagina"))
  abrir("planes")
  REVISA(n("pagina") == 1, "volver a pintar la página abierta cuenta otra visita: " .. n("pagina"))
  local ui = Ru.PlanesUI
  -- Una idea de un clic
  local b
  for _, x in ipairs(ui.ideas.botones) do if x:IsVisible() and x.alfaClave then b = x break end end
  if REVISA(b, "no hay ideas") then clic(b) REVISA(n("idea") == 1, "la idea no se cuenta") end
  local despues = 0
  for _ in pairs(N.Datos("bienvenida").usados or {}) do despues = despues + 1 end
  REVISA(antes == despues, "Planes ensucia «Lo más usado»")
end)

PASO("cada botón de Ahora sigues y En espera cuenta lo suyo", function()
  local ui = Ru.PlanesUI
  if not ui then return end
  for i, id in ipairs(ids) do Gu.AbrirPestana(id, i == 1) end
  RUN_TIMERS(3)
  abrir("planes")
  local t = visibles(ui.ahora.pool)
  local g
  for _, c in ipairs(t) do if c.alfaDatos.alfaIt then g = c end end
  if REVISA(g, "no está la tarjeta de la guía") then
    clic(g.Accion)
    REVISA(n("guia.mapa") == 1, "«Ver en el mapa» de la guía no se cuenta")
  end
  local p
  for _, c in ipairs(visibles(ui.ahora.pool)) do if not c.alfaDatos.alfaIt then p = c end end
  if REVISA(p, "no está la tarjeta del plan") then
    clic(p.Secundaria)
    REVISA(n("plan.ver") == 1, "«Ver» del plan no se cuenta")
  end
  abrir("planes")
  local f = visibles(ui.espera.filas)[1]
  if not REVISA(f, "no hay filas en espera") then return end
  menu = nil
  clic(f.Mas)
  REVISA(n("espera.mas") == 1, "«…» no se cuenta")
  if REVISA(menu and menu.op[2], "«…» no abre su menú") then
    menu.elegir(2) RUN_TIMERS(2)
    REVISA(n("espera.fijar") == 1, "Fijar del menú no se cuenta")
  end
  abrir("planes")
  f = visibles(ui.espera.filas)[1]
  clic(f.Seguir)
  REVISA(n("espera.seguir") == 1, "Seguir de la fila no se cuenta")
end)

PASO("no crece sin fin y /alfa uso lo dice", function()
  if not Up then return end
  for i = 1, 50 do Up.Anotar("inventada" .. i) end
  local claves = 0
  for _ in pairs(Up.Datos().b) do claves = claves + 1 end
  REVISA(claves <= #Up.BOTONES, "guarda claves que no son botones: " .. claves)
  local dice
  for _, l in ipairs(N.Uso.Detalle()) do if l:find("^Planes, desde el ") then dice = l end end
  REVISA(dice and dice:find("Ahora sigues › Ver en el mapa 1", 1, true) and dice:find("En espera › Seguir 1", 1, true),
    "/alfa uso no dice el uso de Planes: " .. tostring(dice))
  REVISA(dice and dice:find("sin usar"), "no dice qué botones no se usan: " .. tostring(dice))
end)

PRUEBA_FIN()
