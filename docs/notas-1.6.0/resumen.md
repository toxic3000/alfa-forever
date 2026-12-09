# 1.6.0: el camino, más claro

Toxic (09/12): la 1.5.10 (navegación, `docs/notas-1.5.10/`) y la 1.5.11 (Planes) no salieron por separado; van juntas como 1.6.0,
con todo lo que dijo la junta de modelos mentales sobre Planes (Darth Vader, Messi, Santa Claus, Sheinbaum, Snoopy).

## La junta, punto por punto
| Quién | Qué pidió | Qué se hizo |
|---|---|---|
| Messi (primeros principios) | Un plan y una guía son lo mismo; ¿hace falta seguir 12? | En Planes todo es «plan»: los de Alfa con la insignia «De Alfa», los tuyos «Tuyo». Tope de **5** (antes 12): `G.MAX_PESTANAS` (Motor.lua). |
| Messi | «Seguimiento»: ¿dónde voy o cuánto llevo? | «Ahora sigues» trae las dos cosas: el paso de ahora con su distancia y la barra de avance (1.5.11). |
| Sheinbaum (inversión) | Menos puertas, menos botones por tarjeta, menos guías a la vez, abandonar fuera de Planes | Una sola puerta: `SHOW_PICKER` abre Planes (Biblioteca.lua); el catálogo se abre desde Planes o con su tecla (`TOGGLE_PICKER`). Unos 8 botones a la vista (1.5.11). Abandonar y restablecer en Mis misiones (1.5.11). Tope 5. |
| Santa Claus (segundo orden) | No mover Planes otra vez; no retrasar la flecha | Planes conserva nombre y lugar en el menú. La flecha sale ya (Toxic eligió juntar). |
| Vader / Snoopy (mapa y círculo de competencia) | Ver a otro jugador usar Planes antes de dar por bueno | No es código: **pendiente de Toxic** (dárselo a Yuki o a alguien de La Jauría sin explicarle). |

## Quien traía más de 5
`EC.Recortar()` (EnCurso.lua), al entrar y fuera de la pelea: cierra como la X las que tocó hace más tiempo (su avance se queda, vuelven desde el catálogo), nunca la que sigue ni las fijadas, con un aviso. Sin migración: es por personaje y no hace nada si ya caben.

## Pruebas
`prueba_160_planes.lua` (4 pasos) falla con la 1.5.10 y pasa. Ajustadas al tope nuevo y a la puerta única: `prueba_137e_planes`, `prueba_137b_notificaciones`, `prueba_1511_planes`, `prueba_159_menu_ventana`.

## Para probar en el juego (además de los 6 lugares de `docs/notas-1.5.10/pruebas-juego.md`)
1. Entra con el personaje que tenga más guías abiertas: debe salir «Ahora sigues hasta 5 planes» y quedar 5 en Planes (la que sigues y las fijadas, siempre).
2. En Inicio y en Misiones, «Elegir otra guía»: debe abrir Planes, no el catálogo. Desde Planes, «Elegir otro plan de Alfa» abre el catálogo.
3. Planes: la tarjeta de arriba dice «De Alfa» (o «Tuyo»), y en toda la página no aparece la palabra «guía».
4. Con 5 abiertos, abre uno más: guarda el que tocaste hace más tiempo y deja deshacerlo.

`tools/prueba.py`: RESULTADO: todo bien (09/12, 6 a la vez). Instalada en el juego. Sin commit, sin publicar.
