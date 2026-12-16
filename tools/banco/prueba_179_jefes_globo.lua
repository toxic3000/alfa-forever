-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9: el cuadro de un objeto dice qué jefe lo suelta y en qué banda, y no queda escondido por el
-- precio y el equipo. Antes decía «Lo suelta Ragnaros · Cumbre de Roca Negra», la zona de la entrada, y solo con Mayús.
PRUEBA_AREA("1.7.9 globo del jefe")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local J = dofile("tools/banco/jefes179.lua")
local N, E, AD = J.N, J.E, AlfaDatos
local Go = E.GloboOrigen
if not REVISA(Go.LineaJefe, "no hay línea del jefe") then PRUEBA_FIN() return end
local z0 = GetRealZoneText
GetRealZoneText = function(id) if id == 409 then return "Núcleo de Magma" elseif id == 2981 then return "La Cima Hyjal" end return z0(id) end
local n0 = AD.Nombre
AD.Nombre = function(t, id, ...) if t == "pnj" and id == 11502 then return "Ragnaros" end return n0(t, id, ...) end

PASO("sin datos cargados: lo que viste en tu banda", function()
  REVISA(not AD.ObjetosListos(), "el catálogo ya estaba cargado")
  local antes = AD.Listo()
  J.Entrar(2981)
  J.Vencer(3337, { { 241001, 4 } })
  local izq, der = Go.LineaJefe(241001)
  REVISA(izq and (tostring(izq) .. tostring(der)):find("La Cima Hyjal", 1, true), "no dice la banda: " .. tostring(izq) .. " / " .. tostring(der))
  REVISA(not AD.ObjetosListos(), "el globo cargó el catálogo en el momento")
  J.Entrar(nil)
end)

-- Un objeto de Ragnaros que solo suelte él
local deRagnaros
PASO("«Lo suelta Ragnaros · Núcleo de Magma · N %» con precio y equipo en el mismo cuadro", function()
  AD.Cargar() AD.CargarObjetos() AD.CargarBotin()
  E.Datos()
  E.NombreSiSe("npc", 11502) E.Nombre("npc", 11502)
  for _, o in ipairs(AD.SueltaDe(11502).objetos) do
    local f = AD.FuentesDe(o.id)
    if f and #(f.pnj or {}) == 1 and not (f.obj and f.obj[1]) and (o.pct or 0) > 1 then deRagnaros = deRagnaros or o.id end
  end
  REVISA(deRagnaros, "no hay un objeto solo de Ragnaros")
  local izq, der = Go.LineaJefe(deRagnaros)
  REVISA(izq == "Lo suelta Ragnaros", "no dice quién: " .. tostring(izq))
  REVISA(tostring(der):find("^Núcleo de Magma · [%d,.]+ ?%%"), "no dice la banda y el %: " .. tostring(der))
  -- En el cuadro de verdad, con el precio y el equipo: la línea del jefe se ve sin Mayús, y una sola vez
  local puestas = {}
  for _, d in ipairs({ "comercio", "comodidades.equipo", "Alfa_Bolsas_Comparar" }) do
    N.LineasObjeto(d, function(g) N.AgregarLinea(g, d, "x", 1, 1, 1, 1, 1, 1) end)
  end
  local g = GameTooltip
  TooltipUtil = false
  g.GetItem = function() return "Pieza", J.Enlace(deRagnaros) end
  g:SetOwner(UIParent, "ANCHOR_NONE") g:Show()
  local a0, d0 = g.AddLine, g.AddDoubleLine
  g.AddLine = function(_, t) puestas[#puestas + 1] = tostring(t) end
  g.AddDoubleLine = function(_, i, d) puestas[#puestas + 1] = tostring(i) .. " | " .. tostring(d) end
  AlfaBase.AlGloboObjeto(g, { id = deRagnaros })
  g.AddLine, g.AddDoubleLine = a0, d0
  local veces = 0
  for _, t in ipairs(puestas) do if t:find("Lo suelta Ragnaros", 1, true) then veces = veces + 1 end end
  REVISA(veces == 1 and #puestas <= 2, "en el cuadro sale " .. veces .. " veces, con " .. #puestas .. " líneas: " .. table.concat(puestas, " // "))
  -- El orden: antes que el precio
  local lugar = {}
  for k, d in ipairs(AlfaBase.ORDEN_GLOBO) do lugar[d] = k end
  REVISA(lugar["enciclopedia.jefe"] and lugar["enciclopedia.jefe"] < lugar.comercio, "el precio va antes que el jefe")
end)

PASO("lo de fuera de las mazmorras sigue diciéndolo «de dónde sale»", function()
  REVISA(Go.LineaJefe(2589) == nil, "el lino salió como de un jefe")
  REVISA(#Go.LineasObjeto(deRagnaros) > 0, "«de dónde sale» se quedó sin la fuente")
end)
PRUEBA_FIN()
