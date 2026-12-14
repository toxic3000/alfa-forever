-- Prueba de la 1.7.8: la memoria de la Enciclopedia, con tope.
--
-- La revisión de la 1.7.8 vio que, con el núcleo ya con tope (prueba_178_memoria_nucleo), lo que seguía
-- creciendo en una sesión larga era la copia de nombres de la Enciclopedia (M.nombresPnj en
-- Alfa_Enciclopedia/Base.lua): cada criatura que el juego contestaba se quedaba toda la sesión.
-- Ahora tiene tope (M.PNJ_TOPE): al pasarlo se vacía y los nombres se vuelven a pedir.
PRUEBA_AREA("1.7.8 memoria de la Enciclopedia")
PRUEBA_ENTRAR()
local M = NS_OF("Alfa_Enciclopedia")

PASO("5000 nombres de PNJ: la copia de la Enciclopedia no pasa del tope", function()
  if not REVISA(type(M) == "table" and type(M.nombresPnj) == "table", "no se encontró la tabla de nombres de la Enciclopedia") then return end
  local tope = M.PNJ_TOPE or 1500
  for i = 1, 5000 do M.nombresPnj[700000 + i] = "Criatura de prueba " .. i end
  local n = 0
  for _ in pairs(M.nombresPnj) do n = n + 1 end
  print(("PRUEBA: nombres guardados %d (tope %d)"):format(n, tope))
  REVISA(n <= tope, "la Enciclopedia guardó " .. n .. " nombres de PNJ (tope " .. tope .. ")")
  REVISA(M.nombresPnj[705000] == "Criatura de prueba 5000", "el último nombre no se guardó")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
