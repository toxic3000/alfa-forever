# 1.5.8 — Brief común para cada equipo («la navegación, de raíz»)

Versión 1.5.8, ya abierta (`tools/nueva_version.py`). Plan: `docs/PLAN-1.5.8.md`. Evidencia en
`docs/notas-1.5.8/analisis-{anterior,caso,caminos,envivo,coordenadas,guardado}.md` (léelos: cada causa raíz tiene
archivo:línea, cifras y escenas `tools/banco/analisis158_*.lua` que la reproducen). **Toxic pide la solución definitiva:
que en el juego la flecha y la línea te lleven bien, siempre.** No vale «pasa el banco»: vale que la prueba camine de
verdad y que el diseño aguante el juego real.

## Reglas (CLAUDE.md de la raíz manda sobre todo esto)
- **Nada copiado** de Polestar, Shortest Path Forever ni nada en `upstream/`: las ideas y algoritmos de
  `analisis-anterior.md` se escriben desde la descripción, sin tener `upstream/` abierto (`tools/parecido.py --revisar`
  falla con 8+ líneas iguales). Los mapas de Leffe no se usan. Ninguna atadura nueva a Polestar (`sin_polestar.py` en 0).
- **Prueba que falla primero**, y que **camine**: el jugador se mueve cuadro a cuadro (no teletransportado), a 30
  cuadros/s cuando importe, con `BANCO_FIEL=1` y `RELOJ_FIEL()`/`BANCO_TEMPORIZADORES_REALES=1`, sin saltarse la ventana
  de entrada. Confirma con `python -I tools/falla_antes.py <prueba>` que falla con HEAD (la 1.5.7). El equipo 7 (banco)
  hace los ayudantes y las pruebas de aceptación: úsalos (`docs/notas-1.5.8/banco.md`).
- Arma en tu carpeta: `ALFA_DIST=dist158-<área> python -I tools/build.py` y `ALFA_DIST=... python -I tools/escena.py`.
  Nunca `dist/` sin `ALFA_DIST`. Antes de terminar corre `python -I tools/prueba.py` con tu `ALFA_DIST` y anota lo que
  falle que no sea tuyo.
- **Juego real**: nada pesado en un cuadro (trabajo repartido, que ceda), nada en combate que el juego prohíba, valores
  secretos con `N.Leer`/`N.LeerNumero`/`issecretvalue`. Lo que solo se sabe en el juego: lectura con `pcall`, respaldo, y
  un punto en `/alfa confirmar` para que Toxic lo vea.
- Textos nuevos para el jugador: `L["..."]`, inglés en el `Textos.lua` del módulo (o `motor/Alfa/Viaje/Textos.lua`) y
  las 7 traducciones en `textos/<loc>/Alfa_1.5.8-<área>.json`; luego `.venv/Scripts/python -I tools/textos.py generar`.
- Python en Windows: scripts con Write a un archivo y `read_bytes/write_bytes`. No metas el scratchpad común al
  `sys.path` (en la 1.5.7 un script viejo se coló así); tus archivos temporales con prefijo `<área>_`.
- **No hagas commit**, ni build en `dist/`, ni instales, ni toques `CHANGELOG.md`, `tools/alfa.json`, `CLAUDE.md`,
  `src/Alfa_Bienvenida/Novedades.lua` ni `src/Alfa_Lya/LoNuevo.lua`.
- Migraciones (si hacen falta): planificador **14**, seguidor **15**. Nadie más.

## Archivos: quién es dueño
**Dueño** = lo cambia como quiera. **Toque fino** = solo con la herramienta Edit, en lo que dice la tabla, sin
reescribir el archivo. Los `Textos.lua`, `.toc`, `Viaje.xml` y `tools/legal.py`/`tools/empaquetar.py` son de toque fino
para todos (bloque propio `-- 1.5.8 (<área>)`).

| # | Área | Dueño de | Toque fino en |
|---|---|---|---|
| 1 | senderos | `tools/senderos*.py` (y nuevos `tools/senderos_*.py`), `src/Alfa_Senderos_*` (generados), `motor/Alfa/Viaje/SenderosPartes.lua` (generado), `fuentes/senderos/` | — |
| 2 | buscador | `motor/Alfa/Viaje/Senderos.lua` y archivos nuevos del buscador en `motor/Alfa/Viaje/` | — |
| 3 | seguidor | `motor/Alfa/Viaje/Seguir.lua`, `Viaje.lua`, `Velocidad.lua`, nuevo `Seguidor.lua`; `motor/Alfa/Nav/Arrow.lua`; `src/Alfa_Mundo/Trayecto.lua`, `LineaJuego.lua`, `Rastro.lua` | `src/Alfa_Rutas/Rastreador.lua` (el rumbo que dice el rastreador) |
| 4 | planificador | `motor/Alfa/Viaje/Ruta.lua`, `Datos.lua`, `Puentes.lua`, `Aprende.lua`, `Comando.lua`, `Fabrica.lua`; `tools/viajes.py`, `src/Alfa_Viajes` (generado) | `src/Alfa_Comodidades/` (lo del cronómetro de vuelo `VueloReloj`, para una sola cuenta de vuelos) |
| 5 | destinos | `src/Alfa_Rutas/MotorPasos.lua`, `tools/datos.py`, `src/Alfa_Nucleo/DatosPropios.lua`, `src/Alfa_Datos*` (generados), `tools/mapas.py`/`tools/mapas.json` | `src/Alfa_Rutas/` fuera de MotorPasos (solo lo de destinos: «pueblo enemigo», «Completa», especialización/Artesano), `tools/banco/prueba_150_jugador.lua` (revisar el bando) |
| 6 | bordes | `src/Alfa_Mundo/Lienzo.lua`, `tools/bordes.py` y sus texturas | — |
| 7 | banco | `tools/banco/comun.lua`, `tools/banco/api.lua`, `tools/banco/mock.lua`, `tools/escena.py`, `tools/prueba.py`, las pruebas de aceptación `tools/banco/prueba_158_*.lua` que no sean de otro equipo, nuevo `src/Alfa_Nucleo/Guardado.lua` (testigo de guardado) | `src/Alfa_Nucleo/*.toc` |

## Acuerdos entre equipos (escríbelos PRIMERO en tus notas, sección «Contrato», y respétalos)
- **senderos → buscador** (`docs/notas-1.5.8/senderos.md`): el formato del grafo de «puertas» por pedazo (HPA\*) y de lo
  que agregues (zonas escondidas que nunca son salida ni llegada, costo por pendiente, piso por área), con nombres de
  archivo y cómo se carga a pedido.
- **buscador → seguidor y planificador** (`docs/notas-1.5.8/buscador.md`): la API: pedir un camino a un destino (una
  búsqueda por destino que nunca se tira), su estado (buscando / forma lista / camino fino listo / falló), la forma
  inmediata, el camino con **número de versión**, alcanzar al jugador al llegar, y un costo rápido de caminar entre dos
  puntos para el planificador.
- **seguidor → todos** (`docs/notas-1.5.8/seguidor.md`): el mensaje `ALFA_VIAJE_CAMINO` (versión) y la función que da el
  camino que sigue la flecha; la línea del mapa, el minimapa, el rastreador y Hoy usan SOLO eso.
- **banco → todos** (`docs/notas-1.5.8/banco.md`): los ayudantes para caminar cuadro a cuadro, la ventana de entrada, 30
  cuadros/s, montado, y la lista de pruebas de aceptación con su estado (falla con HEAD / pasa).

## Al terminar
`docs/notas-1.5.8/<área>.md`: qué hiciste (con la causa raíz de cada análisis que resuelve), antes y después medido, la
prueba que falló antes, lo que no se pudo, «Para el coordinador», qué revisar en el juego, y líneas de CHANGELOG en
español e inglés. Devuelve un resumen corto.
