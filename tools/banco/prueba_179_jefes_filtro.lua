-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9: el botín de una banda, jefe por jefe. Antes, con Núcleo de Magma en «Zona», salía todo
-- revuelto: para saber qué suelta Ragnaros había que leer fila por fila.
PRUEBA_AREA("1.7.9 filtro por jefe")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local J = dofile("tools/banco/jefes179.lua")
local N, E, V, AD = J.N, J.E, J.E.V, AlfaDatos
if not REVISA(AlfaEnciclopedia.BotinJefe and E.BotinJefe, "no hay botín por jefe") then PRUEBA_FIN() return end

local function encuentro(npc)
  for _, j in ipairs(AD.JefesMazmorra(409)) do if j.npc == npc then return j.encuentro end end
end

PASO("la primera tarjeta abre Núcleo de Magma con sus jefes en orden", function()
  REVISA(E.Busquedas.LISTAS[1].nombre == "Botín por jefe", "la primera búsqueda no es «Botín por jefe»")
  REVISA(not AD.ObjetosListos(), "el catálogo se cargó antes de abrir la ventana")
  V.UsarBusqueda(E.Busquedas.LISTAS[1])
  REVISA(J.Quieta() and #J.Filas() > 50, "la lista de la banda no llegó: " .. #J.Filas())
  REVISA(V.est.filtros.objeto.zona == "m409", "no abrió Núcleo de Magma: " .. tostring(V.est.filtros.objeto.zona))
  local c = J.Control("jefe")
  REVISA(c and c:IsShown(), "no se ve el filtro «Jefe»")
  REVISA(c and #c.opciones == 11 and c.opciones[1].texto == "Todos los jefes", "no están los diez jefes: " .. #(c and c.opciones or {}))
  local jefes = AD.JefesMazmorra(409)
  for k = 1, 10 do REVISA(c.opciones[k + 1].valor == jefes[k].encuentro, "el jefe " .. k .. " no va en su lugar") end
  -- (y al revés: el cofre de Mayordomo también sale en la lista de toda la banda)
  local ids = J.Ids()
  local suyos = AD.LoQueDa(179703)
  for k = 1, #suyos, 2 do REVISA(ids[suyos[k]], "en la banda entera falta " .. suyos[k] .. " del cofre de Mayordomo") end
end)

PASO("Ragnaros: solo lo suyo, con su %", function()
  local enc = encuentro(11502)
  REVISA(enc == 672, "Ragnaros no es el 672: " .. tostring(enc))
  local todo = #J.Filas()
  J.Elegir("jefe", enc)
  local ids, lista = J.Ids()
  local suelta = {}
  for _, o in ipairs(AD.SueltaConLoVisto(11502).objetos) do if AD.PctBotin(o) > 0 then suelta[o.id] = AD.PctBotin(o) end end
  REVISA(#lista > 10 and #lista < todo, "no filtró: " .. #lista .. " de " .. todo)
  for _, id in ipairs(lista) do REVISA(suelta[id], "salió " .. id .. ", que no es de Ragnaros") end
  for id in pairs(suelta) do REVISA(ids[id] or E.DePrueba(id) or not AD.Objeto(id), "falta " .. id .. " de Ragnaros") end
  TIEMPO(1)
  local f = J.Fila(lista[1])
  if REVISA(f, "la primera fila no se ve") then
    local _, linea = J.Textos(f)
    REVISA(linea ~= "" and not linea:find("Lo suelta", 1, true), "con un jefe elegido la fila no dice qué es el objeto: " .. linea)
    REVISA(f.pildoras[1] and f.pildoras[1]:IsShown(), "la fila no dice el %")
  end
end)

PASO("escribir se combina con el jefe", function()
  local _, lista = J.Ids()
  local uno = lista[3]
  V.ui.buscador:SetTexto(tostring(uno))
  TIEMPO(1) J.Quieta()
  local ids, l = J.Ids()
  REVISA(ids[uno] and #l < #lista, "buscar dentro del jefe no funcionó: " .. #l)
  V.ui.buscador:SetTexto("")
  TIEMPO(1) J.Quieta()
end)

PASO("los que no dejan cuerpo traen su cofre", function()
  J.Elegir("jefe", 671)
  local ids = J.Ids()
  local l = AD.LoQueDa(179703)
  for k = 1, #l, 2 do REVISA(ids[l[k]], "a Mayordomo le falta " .. l[k]) end
  J.Elegir("zona", "m533")
  REVISA(V.est.filtros.objeto.jefe == nil, "al cambiar de banda se quedó el jefe de la otra")
  J.Elegir("jefe", 692)
  ids = J.Ids()
  l = AD.LoQueDa(181366)
  for k = 1, #l, 2 do REVISA(ids[l[k]], "a los Cuatro Jinetes les falta " .. l[k]) end
end)

PASO("las bandas van antes que las mazmorras, también las de Forever", function()
  local ops = E.BotinZona.Opciones()
  local lugar = {}
  for k, o in ipairs(ops) do if o.valor then lugar[o.valor] = k end end
  REVISA(lugar.m409 and lugar.m36 and lugar.m409 < lugar.m36, "Núcleo de Magma va después de las Minas")
  REVISA(lugar.m2981 and lugar.m3052 and lugar.m2981 < lugar.m36, "faltan las bandas de Forever")
end)

PASO("en una zona normal no hay filtro de jefe, y la próxima vez abre la última banda", function()
  J.Elegir("zona", 1436)
  REVISA(not J.Control("jefe"):IsShown(), "el filtro «Jefe» se quedó en los Páramos")
  V.Cerrar()
  Alfa.RunCommand("botin jefes")
  J.Quieta()
  REVISA(V.est.filtros.objeto.zona == "m533", "/alfa botin jefes no abrió la última banda: " .. tostring(V.est.filtros.objeto.zona))
  V.Cerrar()
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
