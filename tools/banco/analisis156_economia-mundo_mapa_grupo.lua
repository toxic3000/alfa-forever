-- Análisis 1.5.6 (economia-mundo, mapa): en grupo, cada compañero sale dos veces en el mapa de Alfa:
-- el punto de «Tu grupo» (esencial.grupo, Marcas.lua dibujarGrupo) y el pin con su nombre de
-- «Tu grupo» de La Jauría (manada.grupo, Alfa_Manada/Mapa.lua). Solo mide.
--   ALFA_DIST=dist156-economia-mundo python -I tools/escena.py analisis156_economia-mundo_mapa_grupo.lua
PRUEBA_AREA("analisis 1.5.6 grupo")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Ma = NS_OF("Alfa_Manada")
local Geo, Mc = Mu.Geo, Mu.Marcas
PASO("un compañero en el mapa", function()
  local u0, v0 = Geo.Jugador()
  CON(_G, { IsInRaid = function() return false end, IsInGroup = function() return true end }, function()
    CON(Geo, { Unidad = function(unidad) if unidad == "party1" and u0 then return u0 + 0.0004, v0 + 0.0004 end return nil end }, function()
      local _, _, mapa, x, y = Geo.Jugador()
      CON(Ma.Gente, { ParaElMapa = function() return { { capa = "grupo", fila = { clave = "Lobo-Reino", nombre = "Lobo", clase = "HUNTER", map = mapa, x = x + 0.5, y = y + 0.5, tipo = "grupo" } } } end }, function()
        FIRE_EVENT("GROUP_ROSTER_UPDATE")
        Ma.Mapa.Refrescar(true)
        Mu.Ventana.Abrir()
        for _ = 1, 40 do RATON_ADELANTAR(0.05, 0.05, true) end
        local Pn = N.Pines
        local pin = (Pn.Lista("manada.grupo") or {})[1]
        local dibujado = false
        for _, f in ipairs(ALL_FRAMES()) do if rawget(f, "amPin") == pin and pin and f:IsVisible() then dibujado = true end end
        local puntos = 0
        for _, f in ipairs(ALL_FRAMES()) do
          local t = rawget(f, "t")
          if rawget(f, "_kind") == "Button" and t and not rawget(f, "icono") and tostring(rawget(f, "_origen")):find("Marcas", 1, true) and f:IsVisible() then puntos = puntos + 1 end
        end
        print(string.format("GRUPO: capa manada.grupo publicada con %d pin(es), dibujado en el mapa de Alfa: %s; puntos de esencial.grupo a la vista: %d; capas activas esencial.grupo=%s manada.grupo=%s",
          #(Pn.Lista("manada.grupo") or {}), tostring(dibujado), puntos, tostring(AlfaMundo.CapaActiva("esencial.grupo")), tostring(AlfaMundo.CapaActiva("manada.grupo"))))
      end)
    end)
  end)
end)
PRUEBA_FIN()
