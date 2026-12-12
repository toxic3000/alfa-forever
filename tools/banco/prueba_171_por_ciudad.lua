-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.1 (L3): «Llévame a… > Por ciudad», la primera vez, sin trabar el juego.
--
-- La lista de servicios de una ciudad (banco, subasta, instructores, buzón, posada) se armaba en una tarea de fondo,
-- pero por dentro iba de un jalón: para saber quién es banquero se leía la ficha de las ~7 900 criaturas (0,1 s), luego
-- otra vez para los posaderos, y para el buzón se armaban los ~1 000 objetos del mundo. Ahora «quién hace qué» sale de
-- una sola pasada con respiros, y la lista sale igual.
PRUEBA_AREA("1.7.1 por ciudad")
dofile("tools/banco/ruta170.lua")
local T = R170
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
local N = T.Entrar()
RELOJ_FIEL()
local Ru, AD = T.Ru, AlfaDatos
local Ta, Cu, BD = Ru.Tareas, Ru.Ciudades, Ru.BD
local ms, format = debugprofilestop, string.format
CUADROS_JUEGO(3, 60)

local ROLES = { innkeeper = "posada", flightmaster = "vuelos", vendor = "vende", repair = "repara", banker = "banco", auctioneer = "subasta",
  stablemaster = "establos", trainer = "entrena" }
-- Como se hacía: la ficha de cada criatura.
local function aMano(rol)
  local out = {}
  AD.Cada("pnj_info", function(id)
    local i = AD.Info(id)
    if i and i.es and i.es[ROLES[rol]] then out[#out + 1] = id end
  end)
  return out
end

-- Los tramos entre un respiro y otro: lo que se lee y lo que tardan (sin los paquetes a pedido, que no se parten).
local van, peorVan, peorMs, desde, cargado = 0, 0, 0, nil, 0
local function respira()
  if van > peorVan then peorVan = van end
  if desde then peorMs = math.max(peorMs, ms() - desde - cargado) end
  van, cargado = 0, 0
end
do
  for _, k in ipairs({ "Info", "ObjetoMundoInfo", "Lugares" }) do
    local f = AD[k]
    AD[k] = function(...) van = van + 1 return f(...) end
  end
  local carga = N.Tarea.Carga
  N.Tarea.Carga = function(nombre, t0, ...) if t0 then cargado = cargado + (ms() - t0) end return carga(nombre, t0, ...) end
  local lanzar, cede0 = Ta.Lanzar, Ta.Ceder
  local function cede(ya) respira() cede0(ya) desde = ms() end
  Ta.Lanzar = function(clave, fn, fin, avanza)
    return lanzar(clave, function()
      van, cargado, desde = 0, 0, ms()
      local r = fn(cede)
      respira()
      desde = nil
      return r
    end, fin, avanza)
  end
end

local function pedir(mapa)
  local lista, por, hecho
  Cu.Servicios(mapa, function(l, p) lista, por, hecho = l, p, true end)
  T.Cuadros(function() return hecho end, 30, 60)
  return lista, por
end
local function texto(lista)
  local out = {}
  for _, s in ipairs(lista or {}) do out[#out + 1] = format("%s|%s|%s|%d|%.2f|%.2f", s.tipo, s.nombre, tostring(s.quien), s.map, s.x, s.y) end
  return table.concat(out, "\n")
end

local nueva = {}
PASO("la primera ciudad se arma con respiros", function()
  collectgarbage()
  collectgarbage("stop")
  N.Tarea.Reiniciar()
  nueva[1453] = pedir(1453)
  collectgarbage("restart")
  REVISA(type(nueva[1453]) == "table" and #nueva[1453] >= 12, "Ventormenta no trajo sus servicios: " .. tostring(nueva[1453] and #nueva[1453]))
  print(format("KPI ciudad: %d servicios; sin un respiro, lo más %d fichas y %.1f ms; el cuadro más cargado, %.1f ms (meta < 8 ms)",
    #(nueva[1453] or {}), peorVan, peorMs, N.Tarea.Medidas().max))
  REVISA(peorVan <= 300, format("se leyeron %d fichas sin soltar el cuadro (tope 300)", peorVan))
  REVISA(peorMs < 60, format("un pedazo de %.0f ms", peorMs))
  nueva[1455] = pedir(1455)
  REVISA(type(nueva[1455]) == "table" and #nueva[1455] >= 12, "Forjaz no trajo sus servicios")
  REVISA(peorVan <= 300, format("se leyeron %d fichas sin soltar el cuadro en la segunda ciudad", peorVan))
end)

PASO("quién hace qué: la misma lista que leyendo cada ficha", function()
  for rol in pairs(ROLES) do
    local a, b = table.concat(aMano(rol), ","), table.concat(BD.ConRol(rol), ",")
    REVISA(#b > 20, rol .. ": salió vacía")
    REVISA(a == b, rol .. ": no es la misma lista")
  end
end)

PASO("la lista de la ciudad sale igual que como se armaba antes", function()
  local conRol, objeto = BD.ConRol, BD.ObjetoMundo
  BD.ConRol = function(rol) if ROLES[rol] then return aMano(rol) end return conRol(rol) end
  BD.ObjetoMundo = function(id) return objeto(id) end
  Cu.Olvidar()
  for _, mapa in ipairs({ 1453, 1455 }) do
    local vieja = pedir(mapa)
    REVISA(texto(vieja) ~= "" and texto(vieja) == texto(nueva[mapa]), format("%d: cambió la lista\n%s\n---\n%s", mapa, texto(vieja), texto(nueva[mapa])))
  end
  BD.ConRol, BD.ObjetoMundo = conRol, objeto
  local tipos = {}
  for _, s in ipairs(nueva[1453] or {}) do tipos[s.tipo] = (tipos[s.tipo] or 0) + 1 end
  for _, t in ipairs({ "bank", "auction", "class", "trainer", "mailbox", "innkeeper" }) do REVISA(tipos[t], "Ventormenta sin " .. t) end
end)

PASO("ningún buzón se queda fuera: los mismos que leyendo cada objeto del mundo", function()
  local todos, buzones, mal = 0, 0, {}
  BD.Each("object", function(id)
    todos = todos + 1
    local o = BD.ObjetoMundo(id)
    local es, dice = o ~= nil and o.mailbox == true, BD.ObjetoMundo(id, "buzon") ~= nil
    if es then buzones = buzones + 1 end
    if es ~= dice then mal[#mal + 1] = id end
  end)
  print(format("KPI buzones: %d de %d objetos del mundo, %d distintos", buzones, todos, #mal))
  REVISA(buzones > 50 and #mal == 0, format("%d buzones y %d que no cuadran: %s", buzones, #mal, table.concat(mal, ",", 1, math.min(#mal, 10))))
end)

PASO("la segunda vez sale de lo ya armado, y en pelea no arma nada", function()
  local lista = pedir(1453)
  REVISA(texto(lista) == texto(nueva[1453]), "la segunda vez no salió la misma")
  Cu.Olvidar()
  local pelea = InCombatLockdown
  InCombatLockdown = function() return true end
  local l, por
  Cu.Servicios(1455, function(a, b) l, por = a, b end)
  InCombatLockdown = pelea
  REVISA(l == nil and por == "combat", "en pelea no dijo que espera: " .. tostring(por))
end)

PRUEBA_FIN()
