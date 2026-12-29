-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.5: las piezas nuevas a la vez. Cada una tiene su escena; esta cuida que no se estorben.
--
--   J1  una tanda de una hora con las bolsas casi llenas y una posada cerca: vende, cabe en la hora y acaba en la posada
--   J2  sumarle una misión de camino no saca la parada de vender ni pone nada después de la posada
--   J3  con tres cosas que decir a la vez, el recuadro dice una, y al cerrarla sale la que sigue
--   J0  una tarea que solo espera (un camino por medir) no deja paradas a las demás: «De camino» piensa sola en cada viaje
--   J4  el mismo tiempo de una misión en «Tu ruta», en «Para ti» y en la regla común
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.5 todo junto")
local libres = 14
C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and libres or 0, 0 end
local N = R170.Entrar()
local T, Ru = R170, R170.Ru
local Pt, Td, H, Cb, Md, Ln, G = Ru.ParaTi, Ru.Tanda, Ru.Hacer, Ru.CercaBuscar, Ru.Mandados, Ru.Lineas, Ru.Guia
PASO("J0: la que espera cede su cuadro", function()
  local fin, otra = nil, nil
  T.Correr()
  -- (varias que esperan: sin importar en qué orden las recorre)
  for i = 1, 6 do Ru.Tareas.Lanzar("prueba195:espera" .. i, function() return Ru.Tareas.Esperar(function() return fin end, 60) end) end
  for i = 1, 6 do Ru.Tareas.Lanzar("prueba195:otra" .. i, function(ceder) ceder() return true end, function() otra = (otra or 0) + 1 end) end
  T.Cuadros(function() return otra == 6 end, 2, 30)
  REVISA(otra == 6, "con seis esperando, de seis trabajos acabaron " .. tostring(otra or 0) .. " en 60 cuadros")
  fin = true
  T.Correr()
  REVISA(not Ru.Tareas.Corriendo("prueba195:espera1"), "la que esperaba no terminó")
end)
if not REVISA(Md and Ln.REGLA and Ru.DeCamino and Td.PonerRato and Ru.Rinde.Segundos, "faltan piezas de la 1.9.5") then return PRUEBA_FIN("1.9.5 todo junto") end
AlfaBolsas.Venta = function() return 3, 3000 end
local buscar = Cb.Find
Cb.Find = function(tipo, linea, desde, ceder)
  if tipo ~= "innkeeper" then return buscar(tipo, linea, desde, ceder) end
  return { kind = "npc", id = 1, name = "Tabernera Prueba", map = desde.map, x = desde.x, y = desde.y }, 60
end
Pt.Pedir() T.Cuadros(function() return Pt.Estado() == "listo" end, 120, 30)
local function corre(fn)
  local r, ya
  Ru.Tareas.Lanzar("prueba195j", fn, function(x) r, ya = x, true end)
  T.Cuadros(function() return ya end, 200, 30)
  return r
end
local function meta(s) return (s.goals or s.objetivos)[1] end
local function mira(pasos)
  local vende, posada, n = nil, nil, #pasos
  for i, s in ipairs(pasos) do
    local m = meta(s)
    if type(m.mandado) == "string" and m.mandado:find("^md") then vende = i end
    if tostring(m.texto):find("Tabernera Prueba", 1, true) then posada = i end
  end
  return vende, posada, n
end

local res
PASO("J1: una hora, bolsas casi llenas y posada", function()
  libres = 1
  res = corre(function(ceder) return Td.Armar(ceder, { rato = 60 }) end) or {}
  if not REVISA(res.pasos, "no hay tanda: " .. tostring(res.porque)) then return end
  local v, p, n = mira(res.pasos)
  print(string.format("MEDIDA %d misiones, %d min, vender en la %s, posada en la %s de %d", res.n, res.seg / 60, tostring(v), tostring(p), n))
  REVISA(v, "con un lugar libre no pasa a vender")
  REVISA(p == n, "la posada no es la última: " .. tostring(p) .. " de " .. n)
  REVISA(res.seg <= 3600, "con las dos paradas se pasa de la hora: " .. math.floor(res.seg / 60))
end)

PASO("J2: sumar una misión respeta las dos paradas", function()
  if not (res and res.pasos) then return end
  local ok
  H._.instalarLuego(res, function(si) ok = si end)
  T.Correr()
  local r = H._.ruta()
  if not REVISA(ok and r and r.md and r.md[1], "la tanda no abrió con su parada de vender") then return end
  local otra
  for _, f in ipairs(Pt.Lista("nivel") or {}) do
    if f.qid and r.misiones[f.qid] == nil and not otra and Ru.BD.Mision(f.qid) then otra = f.qid end
  end
  if not REVISA(otra, "la prueba necesita otra misión que sumar") then return end
  Ru.DeCamino.Sumar({ qids = { otra }, partes = { {} } }) -- (lo mismo que su botón, «Sumar»)
  RUN_TIMERS(4) T.Correr() RUN_TIMERS(4) T.Correr()
  local pasos = Ru.Personaje().especiales.hacer.steps
  local v, p, n = mira(pasos)
  local esta = false
  for _, s in ipairs(pasos) do for _, g in ipairs(s.goals or {}) do esta = esta or g.quest == otra end end
  REVISA(esta, "no entró la misión " .. otra)
  REVISA(v, "al sumarla se perdió la parada de vender")
  REVISA(p == n, "algo quedó después de la posada: " .. tostring(p) .. " de " .. n)
end)

PASO("J3: una sola línea", function()
  for _, c in ipairs({ "ritmo", "camino", "alarga" }) do
    Ln.Poner(c, { titulo = "T-" .. c, clave = c .. ":prueba", uno = { "Ir", function() end } }, function() return true end, 600)
  end
  for _, e in ipairs(H._.ruta() and H._.ruta().md or {}) do e.visto = true end
  local salen = {}
  for i = 1, 3 do
    local d = Ln.Elegir({ ruta = true })
    if not REVISA(d, "se quedó sin nada que decir en la " .. i) then return end
    salen[i] = d.titulo
    d.cerrar()
  end
  REVISA(table.concat(salen, " ") == "T-alarga T-camino T-ritmo", "el orden no es el de la regla: " .. table.concat(salen, " "))
  REVISA(Ln.Elegir({ ruta = true, pelea = true }) == nil, "en la pelea sale algo")
end)

PASO("J4: una sola cuenta del tiempo", function()
  local n = 0
  for _, pm in ipairs(res and res.partes or {}) do
    if not pm.listo and pm.q.id > 0 and #pm.objetivos > 0 and n < 5 then
      local x = Ru.Rinde.Completa(pm.q.id, pm)
      n = n + 1
      REVISA(math.abs(x.seg - Ru.Rinde.Segundos(x.cosas)) < 1, "la " .. pm.q.id .. " tarda distinto de la regla")
      local suma, una = 0, {}
      for _, s in ipairs(Ru.Plan.Paradas({ pm }, 60)) do if s.tipo == "O" then suma = suma + Ru.Cerrar.Trabajo(s) una[#una + 1] = s end end
      if x.cosas < Ru.Rinde.TOPE_COSAS then REVISA(math.abs(suma - x.seg) < 2, ("la %d: en tu ruta %d s y en la tanda %d s"):format(pm.q.id, suma, x.seg)) end
    end
  end
  REVISA(n > 0, "la prueba necesita una misión por hacer")
end)
H.Terminar(true)
Cb.Find = buscar
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.9.5 todo junto")
