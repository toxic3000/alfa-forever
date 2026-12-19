-- banco: BANCO_LENGUA=ruRU
-- banco: BANCO_VISTAS=lya
-- Prueba de la 1.9.0 (textos): el título de una tarjeta compacta («Сказанные фразы», «Salchichas que le diste») baja a un segundo renglón en vez de cortarse.
-- Pinta la página con la letra normal, grande y enorme en ruRU (la lengua que más la apretaba) con el detector del banco
-- (render.py: CORTADO / SALE). Los mismos pasos, en las 10 lenguas: python -I tools/lenguas.py --escenas prueba_190_paginas_letra.lua
dofile("tools/banco/prueba_190_paginas_letra.lua")
