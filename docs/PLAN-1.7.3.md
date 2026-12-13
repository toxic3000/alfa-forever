# Plan de la 1.7.3 (12/12/2026)

**Propuesta: nada de esto está programado todavía.** Espera el visto bueno de Toxic. Versión corta: cuatro puntos que él pidió y tres
que propongo. Nada nuevo en el menú ni textos nuevos, salvo las notas de la versión.

**H** = hecho medido; **I** = interpretación, por comprobar. El «antes» del banco sale de `tools/banco/analisis173_base.lua` y
`analisis173_tramo.lua`; el del juego, de `tools/leer_juego.py` (sesión del 12/12 18:30, 28 min con la 1.7.2).

## Los cuatro que pidió

| # | Mejora | Base → meta | Riesgo |
|---|---|---|---|
| 1 | Ponerte la caña de pescar sin tirón | 60 ms en el juego, 30–41 en el banco → ningún cuadro > 10 ms en el banco y < 25 en el juego | Bajo |
| 2 | Buscar en Alfa sin tirón al escribir | 120–138 ms la primera vez, 20–71 después → ningún cuadro > 16 ms, con los mismos resultados | Bajo |
| 3 | La flecha ya no cruza 99 obstáculos que le faltaban al mapa a pie | 99 objetos sin forma, puestos 6 444 veces en 488 de 1 796 pedazos → 0 | Medio |
| 4 | «Tu ruta» mide el primer tramo por el camino real | 11 de 116 pares de misiones se quedan cortos más de 25 % → ≤ 3 | Medio |

**1. La caña.** H: el juego anotó `PLAYER_EQUIPMENT_CHANGED #15`, 56 de los 60 ms; ese oyente es `Pesca.lua:1423`. No es el equipo en
general: otra pieza cuesta 0 ms. Al ponerte la caña se abre el modo pesca y todo se arma en el mismo cuadro (barra, botones, la
ventana de antes de pescar). Solo la primera vez en cada sesión. Arreglo: en ese cuadro, lo que necesitas para lanzar (tecla y
botón); la barra y la ventana, en los siguientes. *Inversión:* lo que no puede pasar es que lances y la tecla todavía no esté.

**2. El buscador.** H: `O.SetQuery` → `renderSearch` busca en unos 1 300 ajustes (493 páginas y secciones, corregido al medir), páginas, acciones y preguntas de Lya, y crea y acomoda
todas las filas en el cuadro en que escribes. Arreglo: esperar a que dejes de teclear un instante, buscar en el fondo y pintar primero lo que se ve
en pantalla. *Primeros principios:* nadie lee un resultado que está fuera de la ventana.

**3. El mapa a pie.** H: se armó el 2/12, cuando el juego aún no bajaba 99 modelos. La herramienta ya está corregida; falta la corrida
(una hora o más de cómputo, sin que Toxic haga nada). *Mapa ≠ territorio:* aquí el mapa le miente a la flecha. *Segundo orden:* los caminos nuevos cambian las
tablas que salen de ellos (pisos de llegada, saltos, caminatas, guías): se vuelven a medir todas. **Regla: se arma aparte y se
compara; si algún destino empeora sin razón, no entra.**

**4. El primer tramo.** H: entre dos misiones, el plan de viaje usa la tabla de maestros de vuelo o la recta. Caso medido (Este): dice 741 yd y son 1 652.
En 116 pares de misiones (nivel 20 a 45), 11 se quedan cortos más de 25 % y 3 más de la mitad. I: puede cambiar el orden de «Tu
ruta» donde hay cerros; se mide cuántas rutas cambian y cuánto ahorran. *Segundo orden:* medir más no puede alargar los ~0,5 s en que sale la ruta.
Va después del 3, sobre el mapa ya corregido.
*Al medir (corrige el H):* lo corto no era lo supuesto antes de medir, sino lo ya medido: de cada parada a la salida de su
pedazo del mapa a pie se contaba la recta. Ver `docs/notas-1.7.3/hecho.md`.

## Tres que propongo (entran solo con su sí)

| # | Mejora | Base → meta | Riesgo |
|---|---|---|---|
| 5 | Empezar una pelea sin tirón | 28–31 ms en el juego → < 16 | Bajo |
| 6 | El fondo de «¿Qué quieres hacer?», más ligero | 10,7 y 22,2 ms en sus dos sesiones → < 8 | Bajo |
| 7 | Antes del nivel 5, «Lista para entregar» sale solo la primera vez | 4 veces en los primeros 10 min → 1 | Bajo |

- **5.** H: `PLAYER_REGEN_DISABLED #37` es `Alfa_Recoleccion/Minimapa.lua:102` (los puntos de minas y hierbas del minimapa sueltan el ratón al empezar la
  pelea). I: en ese cuadro el juego también limpió memoria, así que primero se mide cuánto es de Alfa. *Círculo de competencia.*
  *Al medir (corrige el H):* el #37 del juego sigue el orden de carga del juego, no el del banco; con ese orden es
  `Alfa_Bolsas/Ventana.lua` (creaba todas las casillas de las bolsas en ese cuadro). Ver `docs/notas-1.7.3/hecho.md`.
- **6.** Es la única meta de la 1.7.2 que el juego contestó «no».
- **7.** Quedó apuntado en `docs/notas-1.7.2/tanda-4-herramientas.md`.

## Lo que esperaría

- **Esconder ajustes poco usados:** van 2 de 7 días de uso medidos.
- **Misiones en común en grupo:** sigue esperando su sí; es algo nuevo y esta versión es de afinar.
- **Las paredes del plano de mazmorra:** falta ver el plano en el juego real.

## Orden

1. La corrida del 3 empieza primero, en el fondo. Mientras: 1, 2 y, si entran, 5, 6 y 7.
2. Comparar y revisar el 3; luego el 4, sobre ese mapa.
3. Revisión completa, instalar con WoW cerrado, él la juega y se publica una sola vez.

Cada arreglo lleva su prueba que falla primero (`tools/falla_antes.py`).
