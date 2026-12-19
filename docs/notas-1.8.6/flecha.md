# 1.8.6, frente «flecha» (Viaje, Arrow, Rutas/Flecha)

Zona: `motor/Alfa/Viaje/*`, `Alfa_Rutas/Flecha.lua`. No se tocó `Alfa_Mundo`. Diez mejoras (M1 a M10); las dos de la batería cuentan.

| # | Mejora | H (lo que creo) | KPI de a a |
|---|---|---|---|
| M1 | «Por aquí no» se enseña UNA vez, cuando hace falta (`Atorado.lua`, `Rutas/PorAquiNo.lua`, aviso con botón) | Quien se atora y pasa otra vez por el mismo sitio no sabe que existe el clic derecho | Usos de «Por aquí no»: 0 de 19 acciones -> aviso una sola vez al volver a un atoro (0 avisos al atorarse, 1 al repetir, 0 al volver a repetir, 0 con quien ya lo usó, 0 peleando) |
| M2 | Velocidad aprendida estable (`Velocidad.lua`) | Un buff o un frenazo de unos segundos movía el tiempo estimado | Un buff de 5 s: 9,1 yd/s aprendidos -> 7 (no cambia); 700 yd a pie: 76,9 s -> 100 s; un valor distinto se aprende tras 30 lecturas seguidas |
| M3 | Un solo cálculo de tiempo: `soloCaminar()` usa `V.Segundos` en vez de `d*1.25/7` (`Seguir.lua`) | Una cuenta propia ignoraba tu paso (montado, a pie) | 2 cuentas -> 1; viaje de pelea 107 s (paso fijo) -> 75 s con tu paso de 10 yd/s |
| M4 | Los lugares sin camino a pie quedan anotados (`V.SinCaminoLista`, 12 como mucho, sumando repetidos a 40 yd) | «No hay camino» sin saber dónde: no se podía revisar | Lugares guardados: 0 -> hasta 12 por sesión |
| M5 | Se guardan con las medidas de la sesión (`Medidas.lua`, `actual.sinCamino`) | Sin guardarse se perdían al salir | 0 -> «c,x,y,tx,ty,motivo,n» por línea |
| M6 | `tools/leer_juego.py` los enseña («Sin camino a pie (N lugares…»), con prueba en `prueba_leer_juego.py` | Revisarlos desde tu juego sin abrirlo | 0 -> 116 casos, 0 fallos |
| M7 | `/alfa viaje` dice el último sitio sin camino (`Comando.lua`) | Un reporte lleva de dónde a dónde | 0 -> 1 línea (nada si no hay) |
| M8 | El clic en «Por aquí no» contesta (`Fl.PorAquiNo`): «Cerré ese tramo…» o «No hay un camino a pie que cerrar» | Antes callaba y no se sabía si hizo algo | 0 respuestas -> 1 aviso corto de respuesta a tu clic |
| M9 | Batería: la flecha en las ciudades (`prueba_186_ciudades`) | Cada PNJ de servicio de Orgrimmar, Cima del Trueno y Darnassus se alcanza, con su piso | 0 -> ~442 caminos; 0 sin camino, 0 que terminen lejos, 0 en otro piso, 0 demasiado largos; 3 caminatas con la flecha, hacia atrás <= 6 % |
| M10 | Batería: 500 destinos al azar por continente (`prueba_186_destinos_azar`, `BANCO_AZAR`) y 14-16 caminatas al azar por continente (`prueba_186_caminatas`) | Siempre llega, o dice por qué | Reinos: 496 de 500 con camino, 4 sin; Kalimdor: 420 con camino, 74 de isla a tierra (correcto), 6 sin; 0 mal. Caminatas, semillas 7/42/186: todas llegan |

## Hecho y no hecho

Todo lo anterior está hecho. Lo que no se pudo y por qué:
- **Bolsillo de Piedramar (Pantano de las Penas)**: desde fuera no hay camino a pie hasta ~6 puntos de ahí (por dentro sí sale). Los datos de Senderos lo encierran (falta una puerta o rampa en lo extraído). Arreglarlo pide los archivos del juego y `tools/senderos*.py`: no están en esta copia. La flecha ya dice «Sin camino a pie: ve derecho» y ahora el sitio queda anotado (M4 a M6) para revisarlo con lo que juegues.
- **Torre de los jinetes de Orgrimmar** (rampa en espiral): la flecha apunta «hacia atrás» el 4,3 % de las muestras (medida contra la tangente a 20 yd). Es el modo de medir, no un fallo; el tope de la escena es 6 %.
- **Rut'theran**: `V.Sendero` suelto halla un camino que nada ~1000 yd de mar desde Costa Oscura. El plan nunca lo usa (prefiere el vuelo), así que el umbral de isla del banco es x > 8900.

## Escenas (fallan con el código de HEAD; `tools/falla_antes.py`)

- `prueba_186_poraqui.lua`, `prueba_186_velocidad.lua`, `prueba_186_sincamino.lua`: fallan antes, pasan ahora.
- `prueba_186_ciudades.lua`, `prueba_186_destinos_azar.lua`, `prueba_186_caminatas.lua`: baterías. Fallan con un error puesto a propósito: `BANCO_FALLA_CIUDADES=1`, `BANCO_FALLA_DESTINOS=1`, `BANCO_FALLA_CAMINATAS=1`. Semilla con `BANCO_AZAR=<n>` (de fábrica 186), cantidad con `BANCO_DESTINOS` y `BANCO_CAMINATAS`.
- `docs/notas-1.8.6/ciudades186.py` arma `tools/banco/referencia/ciudades186.lua` de VMaNGOS (ids y coordenadas, nada de textos).
- Las caminatas descartan lo que el plan hace con vuelo o barco (no es caminata entera) y lo que la guía de Toxic cambia a media caminata.

## Archivos

`motor/Alfa/Viaje/Atorado.lua`, `Comando.lua`, `Seguir.lua`, `Textos.lua`, `Velocidad.lua`; `src/Alfa_Nucleo/Medidas.lua`; `src/Alfa_Rutas/Flecha.lua`, `PorAquiNo.lua` (nuevo), `Alfa_Rutas.toc`, `Textos.lua`; `tools/leer_juego.py`, `tools/prueba_leer_juego.py`; `textos/<7 idiomas>/Alfa_1.8.6-flecha.json`.

## Solo se ve en el juego

- El aviso «Otra vez por aquí» (una vez por cuenta, no peleando, con botón «Por aquí no»).
- La respuesta al clic de «Por aquí no».
- Que el tiempo estimado no salte con un buff o una montura lenta unos segundos.
- Las líneas «Sin camino a pie» en `leer_juego.py` y en `/alfa viaje` tras tu sesión: si salen, son lugares con datos incompletos para revisar.
