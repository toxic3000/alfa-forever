-- Prueba de la 1.8.1 (equipo de datos, punto 13): de quién es cada zona, del juego instalado.
--
-- Antes Alfa sabía 17 zonas fijas (las de la Alianza y las de la Horda) y de las demás no decía nada: la pestaña
-- «Para ti» y el mapa no podían decir «disputada» ni «santuario», ni dónde hay un pueblo neutral. Ahora
-- `tools/datos.py --bandos` lee AreaTable del juego (el grupo de facción y la bandera de santuario) y los lugares
-- donde para un grifo de los dos bandos, y escribe un bloque en Alfa_Nucleo/DatosPropios.lua (sin cargar el paquete):
--   AD.BandoZona(mapa | área) -> "A" | "H" | nil   (el contrato de antes, igual)
--   AD.DuenoZona(mapa | área) -> "A" | "H" | "disputada" | "santuario" | nil
--   AD.PueblosNeutrales(mapa) -> { { area, c, wx, wy }, ... };  AD.EsPuebloNeutral(área) -> bool
PRUEBA_AREA("1.8.1 datos: de quién es cada zona")
PRUEBA_ENTRAR()
local AD = rawget(_G, "AlfaDatos")

PASO("el contrato de antes no cambia (17 zonas de un bando, por mapa y por área)", function()
  REVISA(AD.BandoZona(1429) == "A" and AD.BandoZona(12) == "A", "Elwynn ya no es de la Alianza")
  REVISA(AD.BandoZona(1411) == "H" and AD.BandoZona(14) == "H", "Durotar ya no es de la Horda")
  REVISA(AD.BandoZona(1453) == "A" and AD.BandoZona(1458) == "H", "las capitales cambiaron de dueño")
  REVISA(AD.BandoZona(1417) == nil, "Arathi salió de un bando: " .. tostring(AD.BandoZona(1417)))
  REVISA(AD.BandoZona(nil) == nil and AD.BandoZona("x") == nil, "sin zona dijo un bando")
  local unBando = 0
  for m = 1411, 1461 do if AD.BandoZona(m) then unBando = unBando + 1 end end -- (los mapas de las zonas y capitales)
  for m = 2400, 2700 do if AD.BandoZona(m) then unBando = unBando + 1 end end
  REVISA(unBando == 17, "las zonas de un bando no son 17: " .. unBando)
  -- (quien solo quiere un valor sigue teniendo uno: `local b = AD.BandoZona(z)`)
  REVISA(select("#", AD.TierraAjena(1411)) == 1, "AD.TierraAjena devuelve más de un valor")
end)

PASO("de las demás dice si son disputadas o santuario", function()
  REVISA(type(AD.DuenoZona) == "function", "no existe AD.DuenoZona: nadie sabe si una zona es disputada")
  if type(AD.DuenoZona) ~= "function" then return end
  REVISA(AD.DuenoZona(1429) == "A" and AD.DuenoZona(1411) == "H", "la Alianza o la Horda salieron mal")
  REVISA(AD.DuenoZona(1417) == "disputada", "Arathi no es disputada: " .. tostring(AD.DuenoZona(1417)))
  REVISA(AD.DuenoZona(45) == "disputada", "por su área, Arathi no es disputada")
  REVISA(AD.DuenoZona(1434) == "disputada", "Tuercespina no es disputada")
  REVISA(AD.DuenoZona(2521) == "santuario", "la Isla Zephras no es santuario: " .. tostring(AD.DuenoZona(2521)))
  REVISA(AD.DuenoZona(2482) == "disputada" and AD.DuenoZona(2548) == "disputada", "Hyjal o los Riverglades no son disputadas")
  REVISA(AD.DuenoZona(99999) == nil, "una zona que Alfa no conoce tiene dueño")
  local _, tipo = AD.BandoZona(1417)
  REVISA(tipo == "disputada", "el segundo valor de AD.BandoZona no dice «disputada»: " .. tostring(tipo))
  -- todas las zonas de afuera de 1 a 60 tienen dueño (las 50 del juego)
  local sin = {}
  for _, m in ipairs({ 1411, 1412, 1413, 1416, 1417, 1418, 1419, 1420, 1421, 1422, 1423, 1424, 1425, 1426, 1427, 1428,
    1429, 1430, 1431, 1432, 1433, 1434, 1435, 1436, 1437, 1438, 1439, 1440, 1441, 1442, 1443, 1444, 1445, 1446, 1447,
    1448, 1449, 1450, 1451, 1452 }) do
    if not AD.DuenoZona(m) then sin[#sin + 1] = m end
  end
  REVISA(#sin == 0, "zonas sin dueño: " .. table.concat(sin, ", "))
end)

PASO("los pueblos neutrales: donde para un grifo de los dos bandos", function()
  REVISA(type(AD.PueblosNeutrales) == "function", "no existe AD.PueblosNeutrales")
  if type(AD.PueblosNeutrales) ~= "function" then return end
  local p = AD.PueblosNeutrales(1434)
  REVISA(#p == 1 and p[1].area == 35, "Tuercespina no tiene a Bahía del Botín (área 35)")
  if p[1] then
    REVISA(p[1].c == 0 and math.abs(p[1].wx + 14444) < 30 and math.abs(p[1].wy - 510) < 30,
      "Bahía del Botín no está donde para el grifo: " .. tostring(p[1].c) .. " " .. tostring(p[1].wx) .. " " .. tostring(p[1].wy))
  end
  REVISA(#AD.PueblosNeutrales(1446) == 1 and AD.EsPuebloNeutral(976), "Gadgetzan no es pueblo neutral")
  REVISA(AD.EsPuebloNeutral(392), "Trinquete no es pueblo neutral")
  REVISA(not AD.EsPuebloNeutral(12) and not AD.EsPuebloNeutral(nil), "Elwynn o nada salieron pueblo neutral")
  REVISA(#AD.PueblosNeutrales(1429) == 0, "Elwynn tiene pueblos neutrales")
  local total = 0
  for m = 1400, 2700 do total = total + #AD.PueblosNeutrales(m) end
  REVISA(total >= 10, "muy pocos pueblos neutrales: " .. total)
end)

PRUEBA_FIN()
