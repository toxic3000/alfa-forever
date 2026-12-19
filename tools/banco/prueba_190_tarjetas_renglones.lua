-- banco: BANCO_LENGUA=deDE
-- banco: BANCO_VISTAS=combate
-- Prueba de la 1.9.0 (textos): el tope de renglones de una tarjeta sube con la letra: el medidor de Combate no se corta con «…».
-- Pinta la página con la letra normal, grande y enorme en deDE (la lengua que más la apretaba) con el detector del banco
-- (render.py: CORTADO / SALE). Los mismos pasos, en las 10 lenguas: python -I tools/lenguas.py --escenas prueba_190_paginas_letra.lua
dofile("tools/banco/prueba_190_paginas_letra.lua")
