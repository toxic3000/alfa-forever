-- Prueba de la 1.5.0 (oleada 3, D): las máscaras de territorio de cada zona, propias.
--
-- Hasta ahora src/Alfa_Mundo/Territorios.lua iba vacío (faltaba tools/mapas.json, lo que
-- Alfa mide en el juego con /alfa mapas) y «Más detalle al acercar el mapa» no tenía con
-- qué recortar el arte de cada zona a su tierra. tools/territorios.py las arma de esa
-- rejilla (qué zona dice el juego en cada punto de cada continente), sin nada de otros.
--   1. La lista trae las zonas y cada una tiene su máscara en el paquete (256 x 256, 32 bits).
--   2. Con la lista, el mapa de Alfa dice que hay detalle.
--   3. Al abrir el mapa con «Más detalle», el arte de una zona sale recortado con su máscara.
PRUEBA_AREA("1.5.0 territorios")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Lz = Mu.Lienzo
local dist = os.getenv("ALFA_DIST") or "dist"

PASO("la lista de zonas con su máscara", function()
  local l = Mu.TERRITORIOS
  REVISA(type(l) == "table" and #l >= 40, "Territorios.lua trae " .. tostring(type(l) == "table" and #l or "nada") .. " zonas (se esperaban las de los dos continentes)")
  if type(l) ~= "table" then return end
  local malas = {}
  for _, id in ipairs(l) do
    local f = io.open(dist .. "/Alfa_Mundo/Media/Territorios/" .. id .. ".tga", "rb")
    if not f then malas[#malas + 1] = id .. " (no está)" else
      local cab = f:read(18) f:close()
      local w = cab and cab:byte(13) + cab:byte(14) * 256
      local h = cab and cab:byte(15) + cab:byte(16) * 256
      local bits = cab and cab:byte(17)
      if not (w == 256 and h == 256 and bits == 32) then malas[#malas + 1] = id .. (" (%sx%s, %s bits)"):format(tostring(w), tostring(h), tostring(bits)) end
    end
  end
  REVISA(#malas == 0, "máscaras que faltan o vienen mal: " .. table.concat(malas, ", "))
  -- Durotar y Elwynn (las de los dos continentes) están.
  local hay = {}
  for _, id in ipairs(l) do hay[id] = true end
  REVISA(hay[1411] and hay[1429], "faltan Durotar (1411) o el Bosque de Elwynn (1429)")
  REVISA(Lz.HayTexturas(), "con las máscaras, el mapa dice que no hay detalle")
end)

PASO("el arte de una zona sale recortado con su máscara", function()
  N.PonerAjuste("mundo.detalle", true)
  -- (1.5.0: las máscaras son del estilo clásico; con el terreno, el de fábrica, se ven los
  -- mosaicos del minimapa: prueba_150_terreno.lua)
  N.PonerAjuste("mundo.estiloMapa", "clasico")
  Mu.Ventana.Abrir()
  TIEMPO(3)
  local W = rawget(_G, "AlfaMundoMapa")
  REVISA(W and W:IsShown(), "no se abrió el mapa de Alfa")
  -- Como el jugador: «ir a» Durotar (la vista se acerca a la zona y la arma con su arte).
  Mu.Ventana.IrAZona(1411)
  TIEMPO(5)
  -- (en el banco el mundo es chico y la vista no pasa del zoom de las zonas: se pone cerca a mano,
  -- como lo deja la rueda del ratón, sobre el centro de Durotar)
  local l, t, w, h = Lz.RectZona(1411)
  local a = Lz.Ahora()
  REVISA(l and a and a.vw, "no sé dónde está Durotar en el mapa de Alfa")
  if l and a and a.vw then
    for _ = 1, 6 do Lz.Colocar(l + w / 2, t + h / 2, a.k * 3, a.vw, a.vh, 5) TIEMPO_CORTO(0.3) end
  end
  local usadas = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if f.GetTexture then
      local t = f:GetTexture()
      if type(t) == "string" then
        local id = t:match("Territorios[\\/](%d+)$")
        if id then usadas[#usadas + 1] = tonumber(id) end
      end
    end
  end
  REVISA(#usadas > 0, "ninguna zona del mapa usó su máscara de territorio")
  if Mu.Ventana.Cerrar then Mu.Ventana.Cerrar() elseif W then W:Hide() end
  N.PonerAjuste("mundo.detalle", nil)
  N.PonerAjuste("mundo.estiloMapa", nil)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
