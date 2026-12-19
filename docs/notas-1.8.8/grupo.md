# 1.8.8, frente «grupo»: tiradas de banda, botín por jefe, «Pedir grupo» con papel, buscador y grupo sin Alfa

Rama del trabajo: `worktree-agent-ad2f557866803a90c`. Todo solo local; nada instalado ni subido.

## Lista (H, qué se hace, KPI, cómo se ve)

| # | H (dato y archivo) | Qué se hace | KPI | Cómo se ve |
|---|---|---|---|---|
| M1 | Detalle de una tirada, `Alfa_Mazmorras/VistaTiradas.lua` | Con más de 12 jugadores, los que pasaron y los que aún no eligen van en una fila cada grupo, con sus nombres (`VT.FilasDetalle`) | filas con 40 jugadores: 40 -> 11 | «20 pasaron» y «10 todavía no eligen» en una fila cada uno |
| M2 | Tarjeta y detalle, `TarjetaTirada.lua`, `Tiradas.lua` (`Ti.Jugadores().yo`) | Tu fila va justo después de quien gana; en el detalle dice «(tú)» | tu fila visible en banda de 40: no -> sí | tu nombre ya no se va a «y N más» |
| M3 | `Tiradas.lua` `grupoActual` | Una lectura de la banda por segundo (y otra al cambiar el grupo) | llamadas a UnitName con 4 tiradas a la vez en 40: 160 -> 40 | nada a la vista (menos trabajo al empezar una tirada) |
| M7 | `Alfa_Nucleo/PedirGrupo.lua` (`Pg.Falta`, `Pg.Texto{falta}`), `Cotejo.lua` | Con 2 a 4 en el grupo, ve el papel que no tiene nadie (por `UnitGroupRolesAssigned`, o la clase) y ofrece «Pedir un tanque/sanador» en Mazmorras; el mensaje queda en TU caja del chat | pedir el papel desde Mazmorras: imposible -> un clic | la fila «Vas con tu grupo» pasa a «A tu grupo le falta un tanque» con su botón |
| M9 | `Alfa_Manada/Buscador.lua` | Con el grupo lleno (5, no banda) no se pregunta a la manada («Tu grupo ya está completo») | preguntas a la red con el grupo lleno: 1 -> 0 | el aviso del motivo |
| M10 | `Buscador.lua` `Resultados` | Quien ya va en tu grupo no sale entre las respuestas | respuestas con 1 del grupo: 2 -> 1 | una fila menos |
| M12 | `Manada/Grupo.lua` (`AlfaGrupo.SinAlfa`), `GrupoPanel.lua` | Quien no usa Alfa (12 s después de llegar) se dice en una línea al pie del panel: «Sin Alfa: Caro, Dani» | grupo de 5 con 2 sin Alfa: sin pista -> dicho una vez | una línea chica al pie del panel del grupo |
| BJ1 | `Mazmorras/BotinJefe.lua` (`Visto` trae `u`), `Enciclopedia/BotinJefe.lua` `Linea` | «visto en 1 de 2 veces · hace 3 días» | cuándo fue la última vez: no se sabía -> dicho | línea de cada objeto en el filtro «Jefe» |
| B1 | batería `prueba_188_bateria_grupo5` | Un grupo de 5, dos con Alfa y dos sin: saludo único, foto solo a quien contesta, solo por PARTY, basura y desconocidos ignorados, 20 cambios de grupo seguidos, 15 min sin tocar = 0 mensajes | errores y avisos de más: 0 | |
| B2 | batería `prueba_188_bateria_tiradas` | Necesidad, codicia, pasar, desencantar, empate, todos pasaron, 40 jugadores, 60 tiradas al azar con líneas repetidas y texto secreto: tope de 100, sin jugador repetido, nada al chat | errores: 0 | |
| BJ2 | `prueba_188_botin_banda` | 28 objetos de una banda de 40 por tres caminos (aviso del juego, historial, chat) cuentan una vez por derrota | objetos contados mal: 0 de 28 | |

Con las 2 baterías y BJ2 son 11 entradas, de las cuales 8 cambian código.
No se hizo: tarjetas de más de 6 tiradas a la vez (queda solo en lo guardado; no sale a la vista) y nada de «Lo que ve un grupo» más allá de M12.

## Escenas (`tools/banco/`)

`prueba_188_tiradas_banda` (M1, M2, M3), `prueba_188_bateria_tiradas` (B2), `prueba_188_pedir_papel` (M7), `prueba_188_buscador_grupo` (M9, M10), `prueba_188_bateria_grupo5` (B1, M12), `prueba_188_botin_banda` (BJ1, BJ2). Ayuda común: `tiradas188.lua`. Cada una falla con HEAD (`tools/falla_antes.py`) y pasa ahora; las viejas relacionadas (180 tiradas, 182 pedir grupo, 150 o3b grupo, 170 buscador, 179 jefes, 170 grupo rastreador, 172 jefe hermandad) siguen pasando.

## Textos

`textos/<loc>/Alfa_1.8.8-grupo.json` (11 textos en 7 idiomas) y `textos.py generar` (regeneró `src/Alfa_Nucleo/Idiomas/*.lua`). Inglés en los `M.EN` de Núcleo, Mazmorras y Manada.

## Solo se ve en el juego

- Que Forever dé `UnitGroupRolesAssigned` con papeles puestos (si no, se usa la clase).
- La fila «Sin Alfa» al pie del panel del grupo y su altura con letra grande.
- Cómo se ve el detalle de una tirada de banda de verdad (filas resumidas) y que «Pedir un tanque» deje el mensaje en el chat.
