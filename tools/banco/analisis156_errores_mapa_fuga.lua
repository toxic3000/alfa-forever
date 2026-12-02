-- banco: BANCO_FIEL=1
-- Análisis 1.5.6 (área «errores»): ¿el mapa de Alfa crea marcos y textos
-- nuevos cada vez que se abre? (en analisis156_errores_recursos.lua, Alfa_Mundo
-- pasó de 114 a 984 textos entre la 2.ª y la 3.ª vuelta). Abre y cierra el
-- mapa varias veces, y lo mueve de zona, y cuenta lo de Alfa_Mundo.
-- Solo mide: no cambia nada de Alfa.
PRUEBA_AREA("analisis 1.5.6 errores: el mapa de Alfa abre y cierra")
PRUEBA_ENTRAR()
local Mu = NS_OF("Alfa_Mundo")
local function cuenta()
  local m, t, x = 0, 0, 0
  for _, o in ipairs(ALL_FRAMES()) do
    local p, origen = o, nil
    for _ = 1, 60 do
      if type(p) ~= "table" then break end
      origen = rawget(p, "_origen")
      if origen then break end
      p = rawget(p, "_parent")
    end
    if type(origen) == "string" and origen:find("^Alfa_Mundo") then
      local k = rawget(o, "_kind")
      if k == "FontString" then t = t + 1 elseif k == "Texture" or k == "Line" then x = x + 1 else m = m + 1 end
    end
  end
  return m, t, x
end
local V = Mu and Mu.Ventana
print("Ventana:", V and "sí" or "no", V and type(V.Abrir), V and type(V.Cerrar))
local filas = {}
for i = 1, 6 do
  PASO("abrir el mapa " .. i, function()
    if V and V.Abrir then V.Abrir() end
    TIEMPO(2)
    local m, t, x = cuenta()
    filas[#filas + 1] = ("abierto %d: %d marcos, %d textos, %d texturas"):format(i, m, t, x)
    local f = V and (V.Marco and V.Marco() or rawget(_G, "AlfaMundoVentana"))
    if V and V.Cerrar then V.Cerrar() elseif f and f.Hide then f:Hide() end
    TIEMPO(1)
  end)
end
for _, l in ipairs(filas) do print("== " .. l) end
PRUEBA_FIN()
