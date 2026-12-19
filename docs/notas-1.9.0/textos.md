# 1.9.0 (textos y letra): lo hecho y medido

Frente «textos y letra» de la 1.9.0. Se revisó lo que entró de la 1.8.2 a la 1.8.9 en los 10 idiomas (sobre todo alemán y ruso), con letra grande y enorme y con «Colores para daltonismo».

## KPI

| Qué | Antes | Ahora |
|---|---|---|
| Textos cortados o que se salen, páginas de Alfa a letra normal/grande/enorme, 10 idiomas (`prueba_190_paginas_letra`) | 207 (esMX 2, esES 2, enUS 26, deDE 26, frFR 26, ptBR 48, ruRU 54, koKR 23, zhCN 0, zhTW 0) | 0 en los 10 |
| Avisos largos a letra enorme (`prueba_190_avisos_largos`) | 9 (esMX 1, esES 1, deDE 1, frFR 3, ptBR 2, ruRU 1) | 0 |
| Cortes de las galerías viejas en deDE y ruRU (2 tarjetas) | 5 | 0 |
| Textos de Alfa sin inglés en ningún módulo | 7 (6 de Bolsas y «‹ Volver»); 67 caían al español en su módulo | 0 (`tools/ingles_falta.py`); 47 más se resuelven con otro módulo |
| Colores de rojo/verde escritos a mano, sin respaldo | 23 | 0 (2 corregidos, 21 aceptados con razón en `tools/colores_solos.json`) |
| Traducciones nuevas con otro término que las de antes | 17 | 0 (`tools/glosario_textos.py`) |
| Traducciones nuevas en «usted/vosotros» | 8 en francés y 31 en ruso | 0 |

## Mejoras

1. **Barra lateral que crece con la letra** (`Kit/Armazon.lua`): la fila toma dos renglones de la letra y el texto lleva ancho fijo. Quitó ~176 de los 207 cortes («Oficios y oro», «Mi personaje»). Escena `prueba_190_barra_lateral` (deDE).
2. **Tarjetas compactas** (`Kit/Bloques.lua`): el título pasa a 2 renglones y el valor se parte antes de comerse el título; el tope de renglones del texto sube con el nivel de letra. Escenas `prueba_190_tarjetas_compactas` (ruRU) y `prueba_190_tarjetas_renglones` (deDE).
3. **Páginas con letra grande** (`prueba_190_paginas_letra`): recorre todas las páginas de Alfa en normal, grande y enorme y en los 10 idiomas; es la prueba del KPI.
4. **Avisos con letra grande** (`Kit/Ventanas.lua`, `K.Aviso`): el título y el texto toman más renglones con la letra (`prueba_190_avisos_largos`, ruRU, y `lenguas.py` en 10 idiomas). `prueba_190_recuadro_letra` (deDE, enorme) guarda lo que ya estaba bien.
5. **Inglés completo** (`Nucleo.lua`, `Bolsas/Textos.lua`, `Comodidades/Textos.lua`): un texto que un módulo no traduce lo busca en los demás (solo en inglés) y se agregaron los 7 que faltaban. Guardián `tools/ingles_falta.py`; escena `prueba_190_ingles` (también arregló «Consejos» en la página de Lya).
6. **Daltónico** (`Mundo/Cerrados.lua`, `Comodidades/Aire.lua`): el punto de «tramo cerrado» y el borde del aire usan los colores de aviso y peligro del Kit (Okabe e Ito con el modo prendido) y se repintan al cambiar el ajuste; el color nunca es lo único (ícono de alto; el borde late y suena). Escena `prueba_190_daltonico`; guardián `tools/colores_solos.py`.
7. **Una sola palabra por cosa** (`textos/*/Alfa_1.8.*`): alemán «Dungeon» (no «Verlies»), «Tracker» y «Berufe»; ruso «трекер» y «профессии»; portugués «profissões» y «saque». Guardián `tools/glosario_textos.py`.
8. **Trato de «tú»**: 8 textos del francés y 31 del ruso estaban en «usted»; ahora en «tú». En ruso, «Смертей на этом шаге» evita el género.
9. **Dos botones que no cabían**: «Dungeons, Gold» (filtro de «Para ti», alemán) y «Новые» (tiradas, ruso).
10. **«‹ Volver»** sin traducción en los 10 idiomas: se agregó (`Alfa_1.9.0-textos.json`).

## Herramientas

`tools/prueba.py` entiende `-- banco: BANCO_LENGUA=<loc>` en la cabecera de una escena; `tools/falla_antes.py` cuenta también las líneas `SALE`; `prueba_185_letras_diez` lee `BANCO_NIVEL_LETRA`.

## Solo se ve en el juego

El ancho real de la letra (el banco mide el cirílico en negrita algo corto: `BANCO_LETRA=0.7` solo en esa prueba); la altura de las filas de la barra lateral con letra enorme en una ventana real; el inglés con un cliente en inglés; los puntos del mapa y el borde del aire con daltonismo.

## Pendiente

`galeria181_punteado` marca 126 líneas SALE en deDE y ruRU (puntos y rótulos del mapa); no se comprobó si es un error real o del banco. `Comandos.lua:213` nombra «/reload» en un texto (ya estaba).
