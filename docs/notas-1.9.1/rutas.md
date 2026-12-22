# 1.9.1 · Rutas y flecha (mejoras 8 a 14)

Medido en el banco, con el mismo guion y la misma semilla antes (código de la 1.9.0) y después. En su juego todavía no ha corrido.

| # | Mejora | Antes | Después | Escena | Archivos | Qué solo se ve en el juego |
|---|---|---|---|---|---|---|
| 8 | Volver a buscar solo si vas a seguir la flecha | 21 vueltas a buscar tras 15 presas (1,40 por presa) | 15 (1,00 por presa) | `prueba_191_caza` | `Buscador.lua`, `Atorado.lua`, `Seguir.lua` | Las búsquedas repetidas por camino de una sesión entera (eran 3,9; la meta es 1): `leer_juego.py`, «volvió a buscar» |
| 9 | No pedir dos veces el mismo destino | 7 veces en la misma escena | 0 | `prueba_191_caza` | `Seguir.lua`, `Buscador.lua` | «el mismo destino otra vez» de la sesión (eran 13) |
| 10 | La flecha casi no espera el mapa a pie | 1,60 s al entrar, 1,50 tras un barco, 1,60 lejos | 0,13, 0,20 y 0,30 s | `prueba_191_entrar` | `Senderos.lua` | La espera con el disco y la PC de verdad |
| 11 | Hallar el camino más rápido | en medio 0,30 s; el peor 1,03 s | 0,18 a 0,20 s; el peor 0,50 a 0,53 s | `prueba_191_busca` | `Buscador.lua`, `Senderos.lua` | La búsqueda más larga (era 1,3 s) |
| 12 | Camino a donde se entra buceando | 6 de 7 destinos bajo el agua sin camino | 0 de 7 | `prueba_191_buceo` | `tools/senderos_buceo.py`, `tools/senderos_buceos.json`, `tools/senderos_saltos.py`, `tools/senderos_bajadas.json`, datos de Senderos, `Arrow.lua` | Entrar de verdad buceando a esos lugares, y el aviso «bucea aquí» |
| 13 | Ningún viaje que te deje donde empezó | 1 de 72 («vuela de Forjaz a Forjaz», 214 s) | 0 de 72 | `prueba_191_acaba` | `Ruta.lua`, datos de la 12 | — |
| 14 | El tiempo prometido se corrige con lo que tardas | error en medio 33 %, y siempre corto (8 de 8) | 3 % desde el cuarto viaje; corto 5 de 8 | `prueba_191_tiempo` | `Cumple.lua` (nuevo), `Velocidad.lua`, `Ruta.lua`, `Seguir.lua`, `tools/leer_juego.py` | El error con tus peleas de verdad: `leer_juego.py`, «El tiempo que promete la flecha» |

## Metas que quedan en el borde o sin comprobar

- **8**: la meta (1 búsqueda repetida por camino) es de una sesión real; el banco solo mide presas.
- **11**: el peor caso queda en 0,50 a 0,53 s y la meta era menos de 0,5. Es el primer camino, el que ya sigue la flecha; el afinado
  completo en los viajes largos sigue después (el peor, de 2,33 a 1,77 s).
- **12**: la meta de 0 no se cumple. De 1 020 destinos al azar (tres semillas, los dos continentes; aparte los que salen de una isla sin barco),
  13 se quedaban sin camino y ahora 7: los pedazos sin entrada hallada que se dicen abajo.
- **14**: las peleas del banco son inventadas (de 5 a 13 s cada 12 a 24 s de camino). Hacen falta tres caminatas de 150 yd o más,
  por personaje y por modo (a pie o montado), para que empiece a corregir.

## La 12, con los archivos del juego

Se pudo: los datos del terreno están en este equipo y solo se leyeron. El bolsillo que se creía de Piedramar y «Stonard» de la prueba
de la 1.8.6 eran el **Templo Sumergido**. Se abrieron las entradas que el terreno enseña: Templo Sumergido, Cavernas de Brazanegra y el fondo
de Azshara. No se halló entrada, y no se inventó, en: la cripta de Karazhan (-11069, -1975), lo alto de la montaña de Forjaz, el pedazo de
(-13107, -561) y cinco pedazos de Kalimdor (25_42, 40_24, 31_29, 34_34, 34_18). Dalaran y lo de atrás de la Muralla de Cringris siguen
cerrados porque en el juego lo están.

## La 13

La semilla 7 (2911 -> 15186) no era un camino malo: el plan camina al maestro de vuelo de Menethil y vuela; la prueba leía ese primer tramo
como el camino entero. Se corrigió la lectura (`prueba_186_caminatas`), sin subir su tope. Buscándolo salió un viaje que sí estaba mal, el
de Forjaz a Forjaz. Lo quitó el camino nuevo de la 12; además `Ruta.lua` ya no puede armar un vuelo que baje donde subió. Esa guarda no
tiene una escena que falle sin ella: con otros tres vuelos forzados el viejo no dio la vuelta.

## Cambios a escenas que ya existían

- `prueba_186_sincamino`: usaba el Templo Sumergido como lugar sin camino y ya lo tiene. Ahora usa Dalaran y la Muralla de Cringris.
- `prueba_186_caminatas`: un plan que cambia a vuelo después de los primeros 6 s se cuenta como «con vuelo o barco».

## Textos nuevos

`"bucea aquí"` («dive here») y `"Bucea aquí"` («Dive here»): español e inglés listos; faltan los demás idiomas.

## Pruebas corridas

Con la versión final: las seis escenas nuevas y unas 50 que ya existían del área (viaje, flecha, senderos, navegación, barco, tranvía, 158, 159b,
181, 182, 186), sin errores. Aparte:

- `prueba_150_carga_entrada` pasa su tope de tiempo en este equipo ocupado y con prioridad baja, igual antes que después (961 y 1 008 ms
  antes; 941 y 992 después; tope 734). Hay que correrla con la PC libre.
- `prueba_182_azar_flecha` no cabe entera en 300 s aquí: se corrieron 6 de sus 40 partidas, sin errores.
- `prueba_186_destinos_azar`, partida en 170 destinos por continente y semilla, con el código de antes del último arreglo de `Seguir.lua`
  (no toca al buscador).
- No se corrió `tools/prueba.py` completo.
