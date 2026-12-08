# Plan de la 1.5.9 — «Más ligera y más completa»

Pedido de Toxic (03/12/2026): «haz todas las recomendaciones para la siguiente versión». Son las de la 1.5.8 y las que
venían de antes. Todo lo de abajo ya tiene su análisis (archivo y cifras) en las notas que se citan.

## Lo que entra
1. **Entrar más rápido: código diferido** (análisis `docs/notas-1.5.7/analisis-rendimiento.md` H4 y el plan de
   `docs/notas-1.5.7/memoria.md` «H4»). Lo que no se usa hasta tocarlo (lore de Lya, clases de Builds que no son la tuya,
   Escritorio, Asistente, Perfiles, vistas de Pesca, partes de Rutas y de la Enciclopedia…) se arma en su primer uso, no
   al entrar. Meta del análisis: ~45-70 ms menos en cada entrada y /reload y ~2 MB menos.
2. **La memoria que sube jugando y la entrada de 4 s del juego real** (`docs/notas-1.5.8/analisis-guardado.md` punto 12:
   el addon `Alfa` pasó de 6,4 a 38,3 MB en 36 min; carga de 4 022 ms; 54 MB a los 30 s y 101 MB al salir). Encontrar qué
   retiene memoria en una sesión larga (navegación nueva incluida) y qué pesa en la carga, y arreglarlo de raíz.
3. **Guías de nivel rehechas** con los datos de la 1.5.8 (hoy siguen las de la 1.5.7 porque humano, enano y gnomo pasaban
   el tope de caza del 40 %: `docs/notas-1.5.8/integracion.md`), y **D2: ordenadas por pueblos** con caminos de verdad
   (`docs/notas-1.5.7/analisis-guias.md` H6 y D2): menos idas y vueltas, menos horas del 1 al 60.
4. **El plano de la mazmorra con paredes**, sacado del juego instalado como Senderos (`docs/notas-1.5.7/analisis-mapa.md`
   H8): Minas, Colmillo Oscuro y las 4 de Forever primero (terreno por pedazos); las de un solo edificio si cabe.
5. **Pruebas más finas de navegación**: `prueba_158_desvio` a) falló 1 vez en ~12 vueltas, y el comparador del banco
   cuenta como «otra» la recta que el minimapa dibuja de ti a la mira (`docs/notas-1.5.8/integracion.md`).

## Lo que depende de Toxic
- **Probar la 1.5.8 en el juego** (`docs/notas-1.5.8/pruebas-juego.md`): lo que encuentre se arregla primero que todo.
- **Oficiales del clan** (`src/Alfa_Manada/Clan.lua`): nombres, con el permiso de cada uno.
- **Reportes de Yuki** en Discord, si hay nuevos.

## Cómo se trabaja
- 5 equipos en paralelo con sus archivos (`docs/notas-1.5.9/BRIEF.md`), cada arreglo con su prueba que falla primero.
- Integración: `prueba.py` en «todo bien» dos veces; instalar con el sí de Toxic; **probar en el juego antes de publicar.**
