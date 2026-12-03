# 1.5.8 — Equipo 6: bordes (la costa del mapa de Alfa)

Pedido de Toxic, con dos capturas del mapa de Alfa en Kalimdor (modo limpio): «mira cómo se ve el borde». La costa
salía con **cuadros negros escalonados** sobre el agua de Alfa (punto 9 del plan; punto 11 de `analisis-envivo.md`).

## Contrato

Nadie depende de este equipo y este equipo no depende de nadie. Lo que dejo a la vista de otros:

- `src/Alfa_Mundo/CostaDatos.lua` (generado por `tools/bordes.py costa`): `M.COSTA[uiMapID] = { mar = "clave:fileID:n ...",
  costa = "clave:fileID:n ..." }` (en texto, en rachas como `TerrenoDatos.lua`: n mosaicos seguidos de una columna desde la
  clave `col * 64 + fila`, con fileID seguidos; `Lienzo.lua` lo lee al armar el terreno) y `M.COSTA_LADO = 32`.
- `Lz.Costa(reg, k)` → el archivo de la máscara de costa del mosaico `k` (o nil); `Lz.RectMascara(x0, y0, x1, y1, lado)`
  → dónde va la máscara de un mosaico. Los mosaicos de puro mar **ya no están en `reg.id`** (cuentan como hueco).
- Toques finos fuera de mis archivos: `src/Alfa_Mundo/Alfa_Mundo.toc` (`CostaDatos.lua`, bloque `# 1.5.8 (bordes)`),
  `src/Alfa_Mundo/Textos.lua` (bloque `-- 1.5.8 (bordes)`, el punto de `/alfa confirmar`), `textos/<loc>/Alfa_1.5.8-bordes.json`,
  `tools/banco/render.py` (`arte_terreno_real`: el terreno de verdad en las capturas) y `tools/banco/prueba_150_terreno.lua`
  (paso 3 y el tope del paso 11; ver abajo).

## La causa raíz (medida, no supuesta)

Leí los 1724 mosaicos del minimapa de los dos continentes del juego instalado (`tools/casc.py`) y los medí:

- El minimapa pinta **el mar hondo casi negro** (el canal más claro en 4-7 de 255) y el agua de la orilla como el fondo
  del mar oscurecido (8-60). No es transparente: es un color.
- **486 de 1724 mosaicos (28 %) son puro mar negro** (Kalimdor 277 de 988, Reinos del Este 217 de 736), y casi todos los
  de la costa traen su mar negro hasta su orilla.
- `Lienzo.lua` los cargaba todos y solo fundía (`Lz.Bordes`, máscaras `borde-<n>.tga`) el lado de un mosaico que da a un
  **hueco** (sin mosaico). El mar negro llegaba entonces hasta donde se acaban los mosaicos del juego, que es una escalera de
  533 yardas, y ahí se fundía con el agua de Alfa: **los bloques negros escalonados** de las capturas.

La hipótesis de `analisis-envivo.md` (punto 11) era correcta; lo que faltaba medir es que no hay canal alfa que leer: el mar
es negro opaco, hay que saber dónde está.

Dos causas más que salieron al medir:

1. **El fondo claro de las bahías cortado en recto** (Theramore): el minimapa pinta el fondo de la bahía hasta la orilla de
   un mosaico cuyo vecino es mar negro; aun sin el negro quedaba una raya recta de 533 yardas en el agua.
2. **La orilla de las máscaras a medias**: con `CLAMPTOBLACKADDITIVE` el filtro mezcla con negro la última mitad de texel de
   una máscara; estirada sobre un mosaico (`SetAllPoints`), su orilla quedaba a medias (una raya donde dos mosaicos con
   máscara se tocan, de 4 a 8 píxeles a todo zoom). Pasaba ya con `borde-<n>.tga`; con una máscara en cada mosaico de costa
   se habría visto en toda la costa.

## Qué hice

**`tools/bordes.py costa`** (nuevo paso; sin él, `python -I tools/bordes.py` hace lo de siempre):

- Lee cada mosaico del juego (la primera vez, ~3 min; luego, de `fuentes/terreno/claro/<fileID>.png`, ~30 s) y mide su
  opacidad: la tierra opaca, el mar hondo transparente y el agua de la orilla a medias (`COSTA_OSCURO` 8 → `COSTA_CLARO` 40,
  curva de Perlin). El fondo del agua solo se ve cerca de la tierra (`COSTA_CERCA` ± `COSTA_DIFUSO`, mirando a sus ocho
  vecinos para no dejar costura). La tierra se ensancha 2 píxeles (de 128) antes de achicar: la orilla nunca se come la tierra.
- **Mar abierto** (la máscara no pasa de 2/255): ese mosaico no se carga. 479 mosaicos (Kalimdor 257, Reinos del Este 222).
- **Costa** (algún texel por debajo de 160/255): una máscara propia de 32 × 32 (`Media/Costa/<mapa>_<col>_<fila>.tga`,
  4 KB), con los lados que dan a un hueco, a mar abierto o a lo de fuera del rectángulo del continente fundidos en 0,4 del
  mosaico. 550 máscaras (Kalimdor 278, Reinos del Este 272).
- **Tierra**: como antes (sin máscara, o `borde-<n>.tga` si da a un hueco). Sombras de roca y charcos (por encima de 160) no
  llevan máscara: sobre un agua de Alfa igual de oscura no cambiaría nada.
- Los 45 mosaicos fuera del rectángulo de su continente (la isla de los programadores) no cuentan: `Lienzo.lua` no los pinta.
- Escribe `CostaDatos.lua` con el fileID de cada mosaico: si el cliente cambia un mosaico, ese se pinta como antes. En texto
  y en rachas (6,5 KB): en tablas, el módulo Mundo pasaba su techo de memoria de `prueba_143_nucleo` (668 KB de 600).
- Todas las máscaras del terreno (también las 15 `borde-<n>.tga`, regeneradas) se muestrean **de orilla a orilla**: el
  texel `i` en `i / (lado - 1)` del mosaico.
- `--revisar` (sin el juego): `CostaDatos.lua`, `TerrenoDatos.lua` y las máscaras de acuerdo (fileID, que existan, TGA de
  32 bits sin comprimir de 32 × 32, ninguna de sobra). `--revisar --vistas`: lo que se verá contra los mosaicos del juego.

**`src/Alfa_Mundo/Lienzo.lua`**:

- `armarTerreno`: con `M.COSTA`, los de puro mar salen de `reg.id` (no se cargan ni se cuentan para el tope; los vecinos los
  ven como hueco) y los de costa se anotan en `reg.costa` (solo si el fileID es el medido).
- `ponerMosaico`: un mosaico de costa lleva su máscara de costa; los demás, la de siempre. Toda máscara cubre el **mosaico
  entero** (aunque la textura se recorte al continente) y **medio texel más allá** de cada lado (`Lz.RectMascara`): la orilla
  del mosaico cae en el centro de su primer y su último texel, y el filtro nunca lee el negro de fuera dentro del mosaico.
- Un punto en `/alfa confirmar` (módulo «mundo», «La costa del mapa, sin cuadros negros»; «Abrirlo» lleva a Feralas).

Sin costo nuevo al abrir ni al mover: lo que se agrega por mosaico es una máscara (la misma llamada que ya hacían los de la
orilla) y se quitan los de puro mar. Nada corre en combate que no corriera antes.

## Antes y después (medido en el banco, con el terreno de verdad)

Las capturas (`BANCO_FOTOS_MAPA`, la interfaz de 1920x1080 y la ventana de 1120x761, modo limpio; el banco pinta los mosaicos
del juego con `fuentes/terreno/<fileID>.jpg`):

- `tools/banco/shot-158-bordes-kalimdor-antes.png`: **la captura de Toxic reproducida**: de Vallefresno a Tanaris, bloques
  negros en escalones por toda la costa oeste (Desolace, Feralas) y la este (Marjal Revolcafango).
  `...-kalimdor-despues.png`: la tierra llega al agua de Alfa con una orilla verde oscura suave; las islas de Feralas se ven
  como islas; ni un bloque negro.
- `...-reinos-antes.png`: lo mismo en los Reinos del Este (Dun Morogh a Tuercespina, negro en escalera a los dos lados).
  `...-reinos-despues.png`: costa limpia; el lago de Loch Modan, con el agua de Alfa.
- `...-cerca-antes.png` / `...-cerca-despues.png`: la costa de Feralas de cerca: mar negro opaco → el agua de Alfa con el
  fondo de la orilla a medias.
- `...-isla-despues.png`: la isla frente al Marjal Revolcafango, con su orilla natural y su barco.

| | 1.5.7 | ahora |
|---|---|---|
| Vista de la captura (Kalimdor): mosaicos a la vista / de puro mar / de costa sin máscara | 362 / 59 / 103 | 303 / 0 / 0 |
| Reinos del Este, misma vista: | 324 / 76 / 120 | 248 / 0 / 0 |
| Recorrer Kalimdor al zoom de la captura: pico de mosaicos cargados | 416 | 349 |
| ... texturas de mosaico armadas / con máscara | 1330 / 176 | 971 / 432 |
| ... ms por lugar (banco, el mejor de 7) | 0,60-0,65 | 0,60-0,95 (lo mismo: ruido de la máquina) |
| `prueba_150_terreno` paso 11, pico 1365x768 / 1920x1080 | 599 / 530 | 464 / 439 |
| `bordes.py --revisar --vistas`: texeles de mar hondo a la vista / tierra a medias | — | 0 / 0 (en los 1724) |

Memoria al entrar (`prueba_143_nucleo`, «KB» del banco): Mundo 581 con la 1.5.7, 592 ahora con lo de todos los equipos (lo de
este, ~5 KB: el texto de `CostaDatos.lua`); techo 600.

Peso: 550 TGA de 4 KB (2,2 MB en disco, 243 KB en el zip) y `CostaDatos.lua` (6,5 KB). En el juego, cada máscara de costa se
lee una vez (4 KB) al armar su mosaico; a cambio, al recorrer un continente se cargan ~16 % menos mosaicos de 512 × 512.

## La prueba que falla primero

`tools/banco/prueba_158_bordes.lua` (banco fiel, escala real). Su verdad es `src/Alfa_Mundo/CostaDatos.lua` leída aparte
(no la del build): así falla con la 1.5.7 aunque su build no la traiga. `python -I tools/falla_antes.py prueba_158_bordes.lua`:
**sí falla con HEAD** (12 líneas): 59 mosaicos de puro mar cargados en la vista de la captura, 103 de costa pintando su mar
negro, las 6 islas sin su costa, las máscaras sin el medio texel, las máscaras que no existen. Con el código de ahora: 8 pasos,
0 errores. Pasos: la vista de la captura de Kalimdor; los Reinos del Este; 6 islas por nombre (frente a Feralas, al Marjal
Revolcafango, a Tanaris y a Tuercespina); de cerca en Feralas (toda máscara del terreno, medio texel más allá); cada máscara
de costa en el build; el recorrido de Kalimdor (MEDIDA).

Las viejas del mapa: `prueba_121`, `prueba_150_mapa_aspecto`, `prueba_156_mapa` y `prueba_150_terreno` pasan.
`tools/texturas.py`: 0 que no existen. `tools/revisar.py`: sin errores. `tools/textos.py estado`: los 7 idiomas al día.

**Cambié dos cosas de `prueba_150_terreno.lua`** (toque fino): el paso 3 («la tierra de la vista cubierta») ya no cuenta como
tierra una casilla de la rejilla de zonas sobre un mosaico de puro mar (el juego dice «Ventormenta» en el agua de su puerto,
mosaico 28_48, negro entero: fallaba por 106 de 4744 casillas); y el tope del paso 11 baja a lo medido ahora (464 / 439),
porque esa prueba es un trinquete («no puede crecer»).

## Lo que no se pudo / lo que queda

- No lo vi en el juego. Lo que solo el juego dice: que las 550 máscaras cargan (las rutas son iguales a las de `borde-<n>`) y
  que ya no queda raya en la orilla de los mosaicos de cerca. Por eso el punto de `/alfa confirmar`.
- Un pedazo de tierra cortado por el rectángulo de su continente (el islote al sur de Tanaris, fila 53/54) se funde en ese
  lado; `Lienzo.lua` no pinta nada fuera del rectángulo del continente (como antes).
- El fondo claro de la bahía de Theramore se sigue viendo un poco (fundido en 0,4 del mosaico, ya no en recto). Quitarlo del
  todo (contar como tierra solo lo de más de 60) hacía agujeros en la tierra llana y oscura del norte de las Tierras de la
  Peste del Este (25 773 texeles a medias en `--vistas`): no lo hice.
- Las máscaras de costa se quedan cargadas al soltar su mosaico (como las de siempre): a lo más 550 × 4 KB = 2,2 MB tras
  recorrer los dos continentes.
- Si el cliente cambia los mosaicos (otro parche), sus fileID ya no coinciden y esos se pintan como en la 1.5.7: hay que
  correr `python -I tools/bordes.py costa` otra vez (y `--revisar`).

## Para el coordinador

- `python -I tools/bordes.py --revisar` es rápido y no necesita el juego: vale la pena en `tools/prueba.py` (es del equipo 7).
- `docs/LEGAL.md`: las máscaras de costa salen del minimapa del juego instalado, como Senderos sale de su terreno: Alfa no
  guarda las imágenes, solo dónde hay mar (blanco con alfa, 32 × 32). Si quieres, una línea ahí.
- `fuentes/terreno/` (fuera de git, ~24 MB de vistas + el canal claro): lo deja `bordes.py costa`; sin él el banco dibuja el
  terreno parejo de siempre y las pruebas pasan igual (las capturas no se ven de verdad).
- `textos/<loc>/Alfa_1.5.8-bordes.json` y corrí `tools/textos.py generar` (toca `src/Alfa_Nucleo/Idiomas/*`).
- `Textos.lua:471`: la cadena partida que vio el equipo 5 fue un paso intermedio mío; ya está bien (cargado con `loadstring`
  y `revisar.py` sin errores).
- `docs/MAPA.md`: lo volví a escribir con `python -I tools/mapa.py` (estaba atrasado por todos; ahora nombra `CostaDatos.lua`).
  Si otro equipo agrega archivos, hay que correrlo otra vez al integrar.
- Memoria: Mundo queda en 592 de su techo de 600 en `prueba_143_nucleo` (581 con la 1.5.7). Lo mío son ~5 KB; si el
  seguidor (Trayecto/LineaJuego) crece más, ahí se nota.
- `python -I tools/prueba.py` con `ALFA_DIST=dist158-bordes` (02/12, con el árbol de todos a medias y la máquina cargada,
  1841 s): lo de este equipo pasa (prueba_158_bordes, las del mapa, MEMORIA, TEXTURAS, IDIOMAS AL DÍA, LEGAL sin nada mío,
  MAPA al día tras correrlo). Fallan, de otros: las de navegación (prueba_149_eta/viaje, 150_senderos, 151_navegacion,
  152_senderos, 155_seguir/senderos/viajes, 156_calidad/ruido, 157_navegacion y las 158 de barco, buscador, caso_toxic, cima,
  desvio, montado, seguidor y senderos), LEGAL de los Senderos de Kalimdor (licencias y huellas, equipo 1), 145_ux y NOTAS
  (Lo nuevo y Novedades de la 1.5.8, del coordinador) y las de tiempo con la máquina cargada (140_control, 150_carga_entrada,
  150_motor_guias, escenario 9).

## Qué revisar en el juego

1. Abre el mapa de Alfa en Kalimdor (modo limpio) y aléjalo hasta ver de Vallefresno a Tanaris, como en tus capturas: la
   costa sin bloques negros, la tierra llega al agua de Alfa con una orilla suave.
2. Acércate a la costa de Feralas y a la isla frente al Marjal Revolcafango, hasta el tope del zoom: ninguna raya fina entre
   los cuadros del terreno, ni en la tierra ni en el agua.
3. Lo mismo en los Reinos del Este (las dos costas de Dun Morogh a Tuercespina, Ventormenta y su puerto).
4. `/alfa confirmar` → Mundo → «La costa del mapa, sin cuadros negros».

## CHANGELOG

- ES: **Mapa de Alfa: la costa, limpia.** El mar del minimapa del juego ya no sale como bloques negros en escalones sobre el
  agua de Alfa: la tierra llega al agua con una orilla suave, las islas se ven como islas y de cerca ya no hay rayas entre
  los cuadros del terreno. Además, el mapa carga menos al recorrer los continentes (el mar abierto no se pide).
- EN: **Alfa's map: a clean coastline.** The game minimap's sea no longer shows up as stepped black blocks over Alfa's
  water: the land meets the water with a soft shore, islands look like islands, and up close there are no more lines
  between the terrain squares. The map also loads less while you browse the continents (open sea isn't requested).
