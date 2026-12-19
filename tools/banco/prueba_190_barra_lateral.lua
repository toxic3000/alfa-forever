-- banco: BANCO_LENGUA=deDE
-- banco: BANCO_VISTAS=inicio
-- Prueba de la 1.9.0 (textos): la barra lateral crece con la letra: «Berufe und Gold» a dos renglones no se sale de su fila (letra enorme).
-- Pinta la página con la letra normal, grande y enorme en deDE (la lengua que más la apretaba) con el detector del banco
-- (render.py: CORTADO / SALE). Los mismos pasos, en las 10 lenguas: python -I tools/lenguas.py --escenas prueba_190_paginas_letra.lua
dofile("tools/banco/prueba_190_paginas_letra.lua")
