-- banco: BANCO_LENGUA=deDE
-- banco: BANCO_NIVEL_LETRA=2
-- Prueba de la 1.9.0 (textos, mejora 6): las líneas nuevas del recuadro (1.8.5: misión lista, registro lleno, nivel nuevo, dos
-- caídas, «Ver la cadena», «Pedir grupo · Saltar») con la letra ENORME y en alemán, a 344 y a 260 de ancho. Es la escena de la
-- 1.8.5 (prueba_185_letras_diez.lua) con el escalón de letra puesto; en las 10 lenguas:
--   python -I tools/lenguas.py --escenas prueba_190_recuadro_letra.lua
dofile("tools/banco/prueba_185_letras_diez.lua")
