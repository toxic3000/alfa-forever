# 1.8.6, frente «mapa»: los tramos que la flecha rodea, tus días anteriores y menos botones

Área: `src/Alfa_Mundo/*` y los pines del mapa (`N.Pines`). Lo de la flecha y `motor/Alfa/Viaje` es del otro frente: aquí solo se LEE
(`Senderos.CerradasDe/Centro/Cierres/OlvidarCierres`, nada cambia en Atorado.lua).

Semillas del plan: las celdas cerradas por «Atorado» en el mapa, el mapa que abre en la ruta, «Tu camino de hoy» con días anteriores
y las caídas guardadas de la 1.8.2, los botones del mapa del juego que nadie usa, el minimapa.

## Las mejoras (H, qué se hace, KPI, cómo se ve)

| N.º | H (el problema) | Qué se hace | KPI (de → a) | Cómo se ve |
|---|---|---|---|---|
| M1 | La flecha rodea un tramo (Atorado lo cerró 30 min) y no sabes por qué. 17 cierres en sus sesiones. | `src/Alfa_Mundo/Cerrados.lua`: capa `mundo.cerrados` (N.Pines) con un punto por grupo de celdas cerradas (a menos de 40 yd son uno). Va con «Tu camino de hoy». | Cierres que se ven en el mapa: 0 → todos. 20 celdas = 2 puntos (no 20). | Un punto naranja con el ícono de «alto» donde te atoraste, en el mapa del juego, el de Alfa y el minimapa. |
| M2 | El cierre se vence solo a los 30 min y nadie lo sabe; si el cierre estorba, no hay cómo quitarlo. | El globo dice «La flecha lo rodea N min más»; el clic izquierdo dice «ya puedo pasar» (`Se.OlvidarCierres`, aviso «Tramos abiertos»). | Maneras de quitar un cierre: 1 («Por aquí no» solo cierra) → 2. | Globo de 3 renglones; un clic y el punto se va. |
| M3 | Con la meta lejos el mapa abre en ti y la meta queda fuera de la vista. | `V.AbrirEnRuta()` (Ventana.lua): si de ti a la meta (con su camino) no cabe en la vista de tu zona, abre encuadrando todo el trayecto. Con meta cerca o pidiendo una zona (botón «Mapa de Alfa» del mapa del juego) abre como siempre. | Clics para ver la meta lejana: alejar + arrastrar (≥2) → 0. | Abre ya con ti y la meta a la vista. |
| M4 | «Tu camino de hoy» se borraba al cambiar de día. | El día que se va queda (`d.antes`, hasta 2 días y 4 días de edad), ralo y muy tenue (0,16 ayer, 0,10 antes), debajo de lo de hoy; la huella sigue siendo la de hoy. | Días de camino en el mapa: 1 → 3. | Puntitos casi transparentes del color de Alfa de ayer, bajo los de hoy. |
| M5 | Las caídas de la semana (1.8.2) solo salían en una línea del recuadro. | Capa `mundo.caidasSemana`: una calavera chica y tenue por lugar, con «Caíste aquí 2 veces esta semana (la última, el 12/12)». | Caídas de la semana en el mapa: 0 → todas, por lugar. | Calaveras más chicas que las de hoy. |
| M6 | Tres botones junto a la lupa del mapa del juego; en 5 aperturas no tocó ninguno y el de capas repite el menú de la lupa. | Se quita el ícono de capas (`barra.Capas`) y su cuenta de uso; quedan «Limpiar mapa» y «Mapa de Alfa». | Botones de Alfa en el mapa del juego: 3 → 2. | Barra más corta. Las capas siguen en la lupa («Capas de Alfa»). |
| M7 | Un tramo cerrado cerca de ti importa justo al caminar, y el minimapa no lo decía. | La capa `mundo.cerrados` también en el minimapa (Pines lo recorta a lo de cerca). | Mapas con el dato: 2 → 3. | El mismo punto, chico, en el minimapa. |
| M8 | Dónde caes seguido solo se sabía con la flecha en camino. | Capa `mundo.caidasRepetidas`, solo del minimapa: los lugares de 2 caídas o más de la semana. | Avisos de lugar peligroso sin la flecha: 0 → siempre que estés cerca. | Calavera en el minimapa al acercarte. |
| M9 | `PodarSemana` solo corría al caer otra vez: caídas de hace 9 días seguían en lo guardado (y se habrían pintado). | `Ra.CaidasAntes()` poda antes de leer; lo de más de 7 días ni se pinta ni se guarda. | Caídas viejas pintadas: cualquiera → 0. | — |
| M10 | La calavera de hoy no decía que ahí ya habías caído. | Su globo agrega «Esta semana has caído aquí 3 veces» (una sola cuenta: `LugaresDeCaida`). | Renglones nuevos de cuenta: 0 (la cuenta ya existía; solo se lee). | Un renglón más en el globo, solo con 2 caídas o más. |
| M11 | Guardar días enteros pesa. | Cada día de antes se adelgaza a 120 puntos como mucho (conserva el primero y el último); dos ratos del mismo día se juntan. | Lo guardado por día de antes: 1800 puntos × 3 listas → 120 × 3. | — |

El interruptor es el de siempre: «Tu camino de hoy» (`mundo.rastro`) para M1/M2/M4/M7 y «Dónde caíste hoy» (`mundo.caidas`) para M5/M8/M10.
No hay ajustes nuevos.

## Textos
Solo se cambiaron dos descripciones (renombradas con `tools/renombrar_texto.py`: la del camino de hoy y la de las caídas, que decían «se borra con tu camino del día»);
los 9 textos nuevos van en `textos/<loc>/Alfa_1.8.6-mapa.json` y el inglés en `src/Alfa_Mundo/Textos.lua`.

## Escenas (fallan con la 1.8.2 y pasan ahora; `tools/falla_antes.py`)
- `tools/banco/prueba_186_cerrados.lua` (M1, M2, M7)
- `tools/banco/prueba_186_ruta_lejos.lua` (M3)
- `tools/banco/prueba_186_dias.lua` (M4, M5, M8, M9, M10, M11)
- `tools/banco/prueba_186_boton_mapa.lua` (M6)

También pasan las de antes del mapa: 121, 132_rutas, 137c, 138_candado, 142_mapa, 149_b_mundo, 151_mapa, 151_mapa_servicios, 179_* del mapa y de las caídas, 181_un_camino y 182_mapa_antes.

## Archivos
Nuevo: `src/Alfa_Mundo/Cerrados.lua`. Cambiados: `Rastro.lua`, `MapaJuego.lua`, `Ventana.lua` (solo `V.AbrirEnRuta`, su llamada en `encuadrar` y una línea de uso),
`Marcas.lua` (dos capas en `CAPAS_MOTOR`), `Capas.lua`/`Textos.lua` (dos descripciones), `Alfa_Mundo.toc`, `motor/Alfa/UI/IndiceFilas.lua` (regenerado), `docs/MAPA.md` (regenerado).

## Lo que solo se ve en el juego
- Atorarte de verdad (o «Por aquí no») y abrir el mapa: que el punto salga donde corresponde y que el clic lo quite y la flecha vuelva a usarlo.
- Abrir el mapa de Alfa (M o el minimapa) con una meta en otro continente: que el encuadre se vea cómodo (el 0,75 de holgura de `zoomCaja`).
- Ayer y antier: se ven a partir del segundo día de juego; deben verse casi transparentes, sin confundirse con la ruta.
- El minimapa con puntos de tramo cerrado y de calavera repetida.
- Pendiente de ver con el otro frente (Ventana.lua de la 1.8.3): que `V.AbrirEnRuta` no choque con la barra nueva al juntar las ramas.
