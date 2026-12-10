# 1.6.2 — Alfa se destraba solo (09/12/2026)

## Problema (fórmula)
- **Comentario de Toxic tras jugar:** «de vez en cuando se buguea todo; me doy cuenta en el mapa o en las bolsas. No
  me avisa nada, solo deja de funcionar; tengo que desactivarlo y volverlo a activar».
- **Lo que se midió (H):** su `AlfaNucleoDB.errores` no tiene ningún error desde el 24/11; «Fallas en silencio» y
  «bloqueos» están vacíos. Solo Alfa está activo (ningún otro addon de bolsas o mapas).
- **Interpretación (I):** no es un error de Alfa que se repite; es algo que se queda esperando y solo un /reload lo
  suelta. O es un error del juego (mapa o bolsas de Blizzard) sin Alfa en la pila, que Alfa no anotaba.

## Lo que se queda esperando (revisión de todo el núcleo, el mapa y las bolsas)
Nada del núcleo (eventos, reloj, presupuesto de tareas, Momentos) se atora solo. Lo que sí:

| Pieza | Espera | Si no llega | Efecto |
|---|---|---|---|
| `N.FueraDeCombate` (Nucleo.lua) | PLAYER_REGEN_ENABLED | la cola se queda | mapa (tecla M, peligros), bolsas (mostrar, acomodar) |
| `delJuegoEnPelea` (Bolsas/Reemplazo.lua) | PLAYER_REGEN_ENABLED | la tecla B abre las del juego | «las bolsas no funcionan» |
| `esperaCombate` (Mundo/Lienzo.lua) | PLAYER_REGEN_ENABLED | el terreno no aparece | mapa vacío |
| `pasarPendiente` (Mundo/Pines.lua) | PLAYER_REGEN_ENABLED | pines sin su clic | mapa |
| `terrenoMalo` (Lienzo.lua) | — | primeros mosaicos fallaron al entrar | terreno apagado la sesión |
| `sinArte` (Mundo/Ventana.lua) + `Geo.Capa` | — | el arte no estaba al crear la vista | mapa de Alfa vacío la sesión |
| casilla de bolsa `false` (Bolsas/Ventana.lua) | — | no se pudo crear el botón | esa casilla muerta la sesión |
| `cargando` (Mundo/RarosPines.lua) + `Pe.Indexar` | su aviso | el aviso se perdía | pines de raros nunca salen |

El fin de la pelea puede no llegar si la pelea acaba con una pantalla de carga, al morir o con un /reload.

## Arreglo
- `N.Destrabar(clave, atorado, arreglar)` (Nucleo.lua): fuera de pelea, cada 2 s (`nucleo.destrabar`) y tras cada
  pantalla de carga; si algo sigue atorado dos revisiones seguidas, se arregla y se anota en «/alfa errores» (Fallas en
  silencio: «destrabado: <clave>»). Lo usan la cola de `N.FueraDeCombate`, las bolsas, el terreno y los pines.
- Lo que se apagaba para la sesión ahora se vuelve a intentar: el terreno tras cada pantalla de carga, el arte del mapa
  a los 30 s (`Geo.Capa`, `Lz.Reintentar` al abrir), la casilla de bolsa en la siguiente vuelta, el índice de raros
  encadena los avisos y se vuelve a pedir a los 30 s.
- Errores del mapa y las bolsas del juego (sin Alfa en la pila: `WorldMap`, `MapCanvas`, `ContainerFrame`, `BankFrame`)
  se anotan aparte («juego:mapa», «juego:bolsas»): si vuelve a pasar, `/alfa errores` dirá cuál fue.
- `Eventos.lua`: `B.AlRepartir` y `B.AlLento` también protegidos.

## Prueba
`tools/banco/prueba_162_destrabar.lua`: la pelea acaba sin PLAYER_REGEN_ENABLED, y la cola y las bolsas vuelven solas;
sin nada atorado, nada se toca; los errores del juego quedan anotados. Falla con la versión de antes en los 4 pasos.

## No cubre
Si lo que pasa en el juego es otra cosa, ahora queda rastro: pedirle a Toxic que, cuando vuelva a pasar, escriba
`/alfa errores` antes de recargar.
