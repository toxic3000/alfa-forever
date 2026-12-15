-- Prueba de la 1.7.9 (revisión del equipo «mapa»): los peligros rojos del minimapa (mejora 46).
--   #3 (cambió en la integración) El minimapa ya no arma el índice de todos los PNJ por su cuenta: con la
--      capa prendida de fábrica eran 9 MB al entrar para todos. Lo arma el mapa al abrirlo.
--   #4 El minimapa tomaba todo grupo «alto», y Pe.Peligro también da «alto» a un raro que no es élite:
--      salía un raro normal en el lugar de un élite rojo. La capa dice «solo élites que te pasan por 3».
PRUEBA_AREA("1.7.9 mapa revisión")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Pe = Mu and Mu.Peligros
local Pn = N.Pines
local function capa(nombre) return (Pn and Pn.Lista and Pn.Lista(nombre)) or {} end

-- Unos datos de Alfa de mentira (solo lo que pregunta Peligros para saber que están listos).
local listos = false
local FALSOS = { Listo = function() return listos end, Cada = function() end, Info = function() end,
  Mundo = function() end, EnMapa = function() end }

-- Integración 1.7.9 (carga al entrar): el índice de todos los PNJ son ~9 MB que se apartan; con la capa del
-- minimapa prendida de fábrica se armaba al entrar para todos (prueba_150_carga_entrada: 79 MB contra el tope
-- de 56). Ahora el minimapa nunca lo pide solo: usa el que arma el mapa al abrirlo una vez en la sesión.
PASO("#3: el minimapa no arma el índice de todos los PNJ por su cuenta; al abrir el mapa, sí", function()
  if not REVISA(Pe and Pe.Olvidar and Pe.CAPA_MINI, "falta Peligros") then return end
  local pedidos, abierto = 0, false
  N.PonerAjuste("mundo.peligros", false)
  N.PonerAjuste("mundo.raros", false)
  Pe.Olvidar()
  CON(_G, { AlfaDatos = FALSOS, InCombatLockdown = function() return false end }, function()
    CON(Mu, { MapaAbierto = function() return abierto end }, function()
      CON(Mu.Descubrir, { Zona = function() return 1426 end }, function()
        CON(Pe, { Indexar = function() pedidos = pedidos + 1 return false end }, function()
          listos = false
          Pe.Refrescar()
          TIEMPO(1)
          REVISA(pedidos == 0, "sin datos cargados se pidió el índice")
          -- La guía carga los datos (sin abrir el mapa): el minimapa no lo pide, ni al cargar ni con su reloj.
          listos = true
          FIRE_EVENT("ADDON_LOADED", "Alfa_Datos")
          TIEMPO(3)
          TIEMPO(21)
          print("PRUEBA: índices pedidos con el mapa cerrado: " .. pedidos)
          REVISA(pedidos == 0, "con el mapa cerrado, el minimapa armó el índice de todos los PNJ (9 MB al entrar)")
          -- Abres el mapa: ahí sí se arma (y el minimapa usa ese).
          abierto = true
          Pe.Refrescar()
          REVISA(pedidos >= 1, "al abrir el mapa no se pidió el índice")
        end)
      end)
    end)
  end)
  listos = false
  N.PonerAjuste("mundo.peligros", nil)
  N.PonerAjuste("mundo.raros", nil)
  Pe.Olvidar()
end)

PASO("#4: en el minimapa, solo élites rojos (un raro normal que te pasa no entra)", function()
  if not REVISA(Pe and Pe.PonerIndice and Pe.Anotar and Pe.PinesMinimapa, "falta Peligros.PinesMinimapa") then return end
  local porZona = {}
  -- Un raro NO élite 4 niveles arriba, junto a ti; y un élite rojo más lejos.
  Pe.Anotar(porZona, 9200, { name = "Raro normal", rare = true, level = 14, spawns = { { map = 1426, x = 50, y = 50 } } })
  Pe.Anotar(porZona, 9201, { name = "Ogro", elite = true, level = 40, spawns = { { map = 1426, x = 20, y = 80 } } })
  local raros = { [1426] = {} }
  for _, c in ipairs(porZona[1426] or {}) do if c.rare then raros[1426][#raros[1426] + 1] = c end end
  Pe.PonerIndice(porZona, raros)
  CON(_G, { UnitLevel = function() return 10 end }, function()
    CON(Mu.Descubrir, { Zona = function() return 1426 end }, function()
      local raro = (porZona[1426] or {})[1]
      for _, c in ipairs(porZona[1426] or {}) do if c.rare then raro = c end end
      REVISA(Pe.Peligro(raro, 10) == "alto", "la escena no armó un raro «alto» (" .. tostring(Pe.Peligro(raro, 10)) .. ")")
      local l = Pe.PinesMinimapa(1426)
      local hayRaro, hayOgro = false, false
      for _, p in ipairs(l) do
        if p.x == 50 and p.y == 50 then hayRaro = true end
        if p.x == 20 and p.y == 80 then hayOgro = true end
      end
      print("PRUEBA: pines del minimapa: " .. #l .. (hayRaro and " (con el raro normal)" or ""))
      REVISA(not hayRaro, "salió en el minimapa un raro que no es élite (la capa dice «solo élites rojos»)")
      REVISA(hayOgro, "el élite rojo no salió en el minimapa")
      -- En el mapa (la capa «Peligros»), el raro sigue saliendo en rojo: eso no cambia.
      local enMapa = false
      for _, p in ipairs(Pe.Pines(1426)) do if p.x == 50 and p.y == 50 and p.priority == 3 then enMapa = true end end
      REVISA(enMapa, "el raro que te pasa dejó de salir en rojo en el mapa")
    end)
  end)
  Pe.Olvidar()
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)

PRUEBA_FIN()
