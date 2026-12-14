-- Prueba de la 1.7.8 (revisión en contra): «Vas por aquí (aprox.)» con jefes vencidos fuera de orden.
--
-- En el esquema del Salón de Señores Feudales (shot-178-mapa-mazmorra-avance.png) caían el 1, el 2 y el 4;
-- el siguiente era el 3. El texto decía «Vas entre el jefe 2 y el 3», pero la huella salía entre el 3 y el 4:
-- Bj.Donde tomaba como «antes» el último vencido de la lista, no el vencido justo antes del siguiente.
PRUEBA_AREA("1.7.8 donde, fuera de orden")
PRUEBA_ENTRAR()
local Mz = NS_OF("Alfa_Mazmorras")
local Bj = Mz and Mz.Brujula

PASO("la huella va entre el vencido de antes y el siguiente, en su orden", function()
  if not REVISA(type(Bj) == "table" and type(Bj.Donde) == "function", "no existe Bj.Donde") then return end
  local pines = {
    { orden = 1, x = 0.1, y = 0.5, vencido = true },
    { orden = 2, x = 0.3, y = 0.5, vencido = true },
    { orden = 3, x = 0.5, y = 0.5, siguiente = true },
    { orden = 4, x = 0.9, y = 0.5, vencido = true },
  }
  local d = Bj.Donde({ ver = -1 }, pines)
  if not REVISA(d ~= nil, "sin lugar aproximado") then return end
  REVISA(math.abs(d.x - 0.4) < 0.001, "la huella no está entre el jefe 2 y el 3: x = " .. tostring(d.x))
end)

PASO("en orden sigue igual: entre el último vencido y el siguiente", function()
  local pines = {
    { orden = 1, x = 0.1, y = 0.5, vencido = true },
    { orden = 2, x = 0.3, y = 0.5, siguiente = true },
    { orden = 3, x = 0.5, y = 0.5 },
  }
  local d = Bj.Donde({ ver = -1 }, pines)
  REVISA(d ~= nil and math.abs(d.x - 0.2) < 0.001, "en orden la huella cambió: " .. tostring(d and d.x))
end)

PASO("solo cayó uno después del siguiente: nada inventado detrás", function()
  local pines = {
    { orden = 1, x = 0.1, y = 0.5, siguiente = true },
    { orden = 2, x = 0.5, y = 0.5, vencido = true },
  }
  local d = Bj.Donde({ ver = -1 }, pines)
  REVISA(not d or d.fuente ~= "camino" or d.x <= 0.1 + 0.001, "la huella salió detrás del siguiente: " .. tostring(d and d.x))
end)

PRUEBA_FIN()
