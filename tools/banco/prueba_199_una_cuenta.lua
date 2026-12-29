-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9: «¿qué me mejora?» se contesta con una sola cuenta (N.Equipo.QueMejora) en toda Alfa.
--
-- Hasta la 1.9.8 «Para ti», la página «Equipo» y tu pieza más floja la hacían cada una por su lado, y no decían lo mismo.
--   U1  donde ya era correcto no cambia: con piezas de verdad del catálogo, en las ranuras de una sola pieza, anillos y abalorios,
--       la cuenta nueva da lo mismo que la de antes (copiada aquí)
--   U2  un arma de dos manos se compara con las dos que llevas, también en «Para ti»
--   U3  con una de dos manos puesta, una de una mano cuenta con lo mejor que traes para la otra
--   U4  las mismas piezas, la misma respuesta: «Para ti», «Equipo», mazmorras y recompensas
--   U5  lo que el juego aún no dice de lo que llevas no se cuenta como cero: no se afirma nada
--   U6  con otros pesos (un plan que no es el activo) no se ensucia la cuenta de siempre
--   U7  lo que tu clase no puede usar, o aún no alcanzas, no es mejora
PRUEBA_AREA("1.9.9 una sola cuenta")
JUGADOR({ bando = "Horda", raza = "Orco", clase = "WARRIOR", nivel = 39 })
PRUEBA_ENTRAR()
dofile("tools/banco/floja172.lua")
local N, AD = AlfaNucleo, AlfaDatos
local E = N.Equipo
local Pt = NS_OF("Alfa_Rutas").ParaTi
local Be = NS_OF("Alfa_Builds").Equipo
local Dm = NS_OF("Alfa_Mazmorras").D
local SOLO = { catalogo = "solo" }

-- La cuenta de antes de «Para ti»: puntos de la pieza menos lo peor que llevas donde iría.
local function deAntes(id)
  local o = AD.Objeto(id)
  local info = E.DeRegistro({ inv = o.inv, clase = o.clase, subclase = o.subclase, req = o.req, calidad = o.calidad, stats = o.stats, allow = o.clases, velocidad = o.velocidad }, id)
  if not info or not E.Usable(info) then return nil end
  local nuevo, viejo = E.Puntuar(info), nil
  for _, s in ipairs(E.Ranuras(info.inv)) do
    local l = GetInventoryItemLink("player", s)
    local p = l and E.Puntuar(l) or 0
    if not viejo or p < viejo then viejo = p end
  end
  return nuevo - viejo, viejo > 0 and (nuevo - viejo) / viejo * 100 or nil
end
local UNA_SOLA = { [1] = true, [2] = true, [3] = true, [5] = true, [6] = true, [7] = true, [8] = true, [9] = true, [10] = true, [11] = true, [12] = true, [16] = true, [20] = true }

local muestra = {}
AD.CadaObjeto(function(id)
  local o = AD.Objeto(id)
  if o and (o.calidad or 0) >= 2 and (o.calidad or 0) <= 4 and (o.req or 0) >= 25 and (o.req or 0) <= 42 and E.Ranuras(o.inv) then muestra[#muestra + 1] = id end
end)

local function busca(inv, desde, hasta, menor)
  local mejor, s
  for _, id in ipairs(muestra) do
    local o = AD.Objeto(id)
    if o.inv == inv and o.req >= desde and o.req <= hasta and o.clase == 2 then
      local p = E.Puntuar(E.DeRegistro({ inv = o.inv, clase = o.clase, subclase = o.subclase, req = o.req, stats = o.stats, allow = o.clases }, id))
      if p and (not s or (menor and p < s) or (not menor and p > s)) then mejor, s = id, p end
    end
  end
  return mejor, s
end

PASO("U1: donde ya era correcto no cambia", function()
  REVISA(type(E.QueMejora) == "function", "no hay una sola cuenta (N.Equipo.QueMejora)")
  if not E.QueMejora then return end
  local n, distintas = 0, 0
  for _, op in ipairs({ { floja = 3 }, { atras = 12, vacias = { 2, 12, 14 } } }) do
    F172.Vestir(op)
    local llevo = {}
    for _, id in pairs(F172.PUESTO) do llevo[id] = true end
    for _, id in ipairs(muestra) do
      local o = AD.Objeto(id)
      if UNA_SOLA[o.inv] and not llevo[id] then
        local d, pct = deAntes(id)
        local r = E.QueMejora(id, SOLO)
        if d then
          n = n + 1
          local igual = r and r.usable and math.abs(r.delta - d) < 1e-6 and (r.pct == nil) == (pct == nil) and (not pct or math.abs(r.pct - pct) < 1e-6)
          if not igual then distintas = distintas + 1 if distintas <= 3 then print("distinta", id, o.inv, d, r and r.delta, pct, r and r.pct) end end
        elseif r and r.usable then distintas = distintas + 1 end
      end
    end
  end
  print("MEDIDA comparadas " .. n .. ", distintas " .. distintas)
  REVISA(n > 500, "solo se compararon " .. n)
  REVISA(distintas == 0, distintas .. " piezas cambiaron de respuesta")
end)

PASO("U2: la de dos manos, contra las dos que llevas", function()
  F172.Vestir({})
  local una = busca(13, 36, 39)
  F172.Poner(16, una) F172.Poner(17, una)
  E.Invalidar()
  -- (una de dos manos que gana a la principal sola, pero no a las dos juntas)
  local l1 = E.Puntuar(F172.Enlace(una))
  local l2 = E.Puntuar(F172.Enlace(una), nil, true)
  local id
  for _, x in ipairs(muestra) do
    local o = AD.Objeto(x)
    if o.inv == 17 and o.clase == 2 then
      local p = E.Puntuar(E.DeRegistro({ inv = 17, clase = 2, subclase = o.subclase, req = o.req, stats = o.stats, allow = o.clases, velocidad = o.velocidad }, x))
      if p and p > l1 * 1.02 and p < (l1 + l2) * 0.8 then id = x break end
    end
  end
  REVISA(id, "la prueba no halló su arma de dos manos")
  if not id then return end
  REVISA(Pt._.juzgar(id, nil, E) == nil, "«Para ti» dice que un arma de dos manos te mejora comparándola con una sola mano")
  local r = E.QueMejora(id, SOLO)
  REVISA(r and not r.gana and r.delta < 0, "la cuenta dice que mejora")
end)

PASO("U3: una de una mano, con lo mejor que traes para la otra", function()
  local dos = busca(17, 30, 33, true)
  local una = busca(13, 36, 39)
  F172.Vestir({})
  F172.Poner(16, dos) F172.Poner(17, nil)
  E.Invalidar()
  local sola = E.QueMejora(una, SOLO)
  -- en las bolsas, otra igual para la segunda mano
  AlfaNucleo.BolsasOlvidar()
  BANCO_BOLSAS[0] = { [1] = { itemID = una + 0, stackCount = 1, quality = 2, hyperlink = F172.Enlace(una) .. " ", iconFileID = 1 } }
  E.Invalidar()
  local con = E.QueMejora(una, SOLO)
  REVISA(sola and con and con.nuevo > sola.nuevo, "no cuenta lo que traes para la otra mano: " .. tostring(sola and sola.nuevo) .. " y " .. tostring(con and con.nuevo))
  local j = Pt._.juzgar(una, nil, E)
  REVISA((j ~= nil) == con.gana and (not j or math.abs(j.delta - con.delta) < 1e-6), "«Para ti» dice otra cosa")
  BANCO_BOLSAS[0] = {}
  AlfaNucleo.BolsasOlvidar()
end)

PASO("U4: las mismas piezas, la misma respuesta", function()
  F172.Vestir({ floja = 7 })
  local Rc = NS_OF("Alfa_Rutas").Recompensa
  local op0 = Rc.Opciones
  local n, mal = 0, {}
  local Pesos = E.Pesos()
  for i = 1, #muestra, 7 do
    local id = muestra[i]
    local r = E.QueMejora(id, SOLO)
    if r then
      n = n + 1
      local j = Pt._.juzgar(id, nil, E)
      if (j ~= nil) ~= (r.gana and r.puntos > 0) then mal[#mal + 1] = id .. " Para ti" end
      -- (el juego del banco da el mismo objeto con las estadísticas que conoce: se compara cuenta con cuenta)
      local x = E.QueMejora(F172.Enlace(id))
      local si, pct, nivel = Dm.Mejora(id)
      if x and (si ~= x.mejora or (x.luego and nivel ~= x.nivelMin)) then mal[#mal + 1] = id .. " mazmorras" end
      if x and E.EsMejora(F172.Enlace(id)) ~= x.mejora then mal[#mal + 1] = id .. " flechas" end
      Rc.Opciones = function() return { id } end
      local e = (Rc.Juzgar(1) or {})[1]
      if x and e and e.upgrade ~= x.mejora then mal[#mal + 1] = id .. " recompensa" end
      local inv = AD.Objeto(id).inv
      for _, g in ipairs(Be.GRUPOS) do
        for _, k in ipairs(g.inv) do
          if k == inv and #g.slots == 1 and #E.Ranuras(inv) == 1 and r.usable then
            local it = { id = id, puntos = r.puntos }
            Be.Mejoras({ grupos = { { slots = g.slots, items = { it } } } }, Pesos)
            if (it.mejora or 0) ~= (r.pct or 0) then mal[#mal + 1] = id .. " Equipo " .. tostring(it.mejora) .. " y " .. tostring(r.pct) end
          end
        end
      end
    end
  end
  Rc.Opciones = op0
  print("MEDIDA piezas " .. n)
  REVISA(n > 100, "solo " .. n)
  REVISA(#mal == 0, #mal .. " respuestas distintas: " .. table.concat(mal, " | ", 1, math.min(6, #mal)))
end)

PASO("U5: sin datos de lo que llevas no se afirma nada", function()
  F172.Vestir({})
  local info0, id = C_Item.GetItemInfo, F172.PUESTO[5]
  C_Item.GetItemInfo = function(x) if tostring(x):find("item:" .. id, 1, true) or x == id then return nil end return info0(x) end
  E.Invalidar()
  local malas = 0
  for _, x in ipairs(muestra) do
    if AD.Objeto(x).inv == 5 and x ~= id then
      local r = E.QueMejora(x, SOLO)
      if E.EsMejora(F172.Enlace(x)) or (r and r.mejora) then malas = malas + 1 end
    end
  end
  C_Item.GetItemInfo = info0
  E.Invalidar()
  REVISA(malas == 0, malas .. " petos «mejoran» un peto del que el juego aún no dice nada")
end)

PASO("U6: con otros pesos, la de siempre queda igual", function()
  F172.Vestir({ floja = 7 })
  local id = muestra[1]
  for _, x in ipairs(muestra) do local r = E.QueMejora(x, SOLO) if r and r.gana and AD.Objeto(x).inv == 7 then id = x break end end
  local a = E.QueMejora(id, SOLO)
  local pesos = {}
  for k, v in pairs(E.Pesos()) do pesos[k] = type(v) == "number" and v * 3 or v end
  local b = E.QueMejora(id, { catalogo = "solo", pesos = pesos })
  local c = E.QueMejora(id, SOLO)
  REVISA(math.abs(b.delta - a.delta * 3) < 1e-6, "no usa los otros pesos: " .. b.delta .. " y " .. a.delta)
  REVISA(c.delta == a.delta and c.viejo == a.viejo, "la cuenta de siempre cambió")
end)

PASO("U7: lo que no puede usar o aún no alcanza", function()
  F172.Vestir({ atras = 15 })
  local usa, nivel = 0, 0
  for _, id in ipairs(muestra) do
    local r = E.QueMejora(id, SOLO)
    if r and r.mejora then
      if not r.usable then usa = usa + 1 end
      if AD.Objeto(id).req > 39 then nivel = nivel + 1 end
    end
    if r and r.luego then REVISA(r.nivelMin > 39, "«luego» sin faltarle nivel: " .. id) end
  end
  REVISA(usa == 0, usa .. " que no puede usar")
  REVISA(nivel == 0, nivel .. " que pide más nivel")
end)
RATON_LIMPIO("al final")
PRUEBA_FIN()
