# 1.5.6 — Integración (los 8 equipos juntos)

Meta: `python -I tools/prueba.py` en **«RESULTADO: todo bien»** con todo el árbol junto (sobre `dist/`, armado con
`python -I tools/build.py`). Sin commit ni instalar; sin tocar `tools/alfa.json` ni `CLAUDE.md`. Los archivos del
coordinador (`CHANGELOG.md`, `Novedades.lua`, `Lya/LoNuevo.lua`, `Lya/Textos.lua`, `textos/*/Alfa_1.5.6.json`) no se
tocaron.

## Primera corrida (árbol de los 8 equipos, sin nada mío): «con problemas»

450 s con 8 a la vez. Fallaron 10 cosas; cada una con su causa y lo que se hizo:

| # | Falla | Causa (equipo, punto del plan) | Qué hice | Tipo |
|---|---|---|---|---|
| 1 | `prueba_133_hoy` «al entrar salieron avisos: ¿Te pongo al día?» | G2 (equipo 5): `Rutas/AlDia.lua` pregunta con `importante = "siempre"` en cuanto llega `ALFA_GUIA`, y al entrar ese mensaje sale solo (la guía que vuelve, o la que Alfa te elige a los 3 s). Rompía el silencio de la entrada (1.3.3). | **Código.** `Motor.lua` marca `P.porEntrada` mientras emite `ALFA_GUIA` desde la entrada (`alEntrar` y `G.ElegirPorTi(true)`); `AlDia.lua` lo lee al oír el mensaje y, si fue la entrada, la pregunta va a «Mientras entrabas» de Hoy con su botón «Ponerme al día» (`N.GuardarAlEntrar`, id `rutas.alDia`) en vez de un aviso encima. Abrir una guía con tu clic pregunta como antes (`prueba_156_guias` G2 sigue en 0 errores). | regresión |
| 2 | `prueba_133_hoy` «al entrar a la mazmorra desde fuera no salió «Antes de…»» | N7 (equipos 6 y 3): `Inicio/Listo.lua` ya no revisa adentro si Mazmorras está; Mazmorras avisa ANTES de cruzar (`Cotejo.lua`) y su tarjeta trae «Te falta: …». A propósito (una sola voz). | **Prueba**, con comentario «1.5.6 (N7…)»: con Mazmorras, Hoy NO repite «Antes de…» adentro; sin Mazmorras (`AlfaMazmorras` quitado un momento), Hoy sí avisa. La prueba sigue atrapando lo de antes en los dos sentidos. | a propósito |
| 3 | `prueba_137_cierre` «sin la receta del juego no usó el pescado de respaldo» | L3 (equipo 7): `Pesca/Datos.lua` ya no trae `M.RECETAS` fijas; las arma `Pesca/DatosAlfa.lua` desde los datos de Alfa al abrir la pesca o su ventana. La prueba leía `Pe.RECETAS[1]` sin armarlas (vacío). | **Prueba**: arma los datos como el juego (`Pe.DatosAlfa.Armar()`) antes de leerlas, y revisa que haya recetas. Lo que prueba (no guardar el respaldo) igual. | a propósito |
| 4 | `prueba_137d_datos` «con un reino supuesto se juntó (o borró) el registro sin reino» | B2 (equipo 7, en el plan): con el reino SUPUESTO, `Bolsas/Datos.lua` junta una vez «Nombre-» con «Nombre-Reino» (antes salías dos veces y el globo sumaba los dos). | **Prueba**: ahora espera que se junte (`Solo-` desaparece y queda `Solo-Tres` con su reino); la certeza sigue sin guardarse (esa revisión no cambió). | a propósito |
| 5 | `fábrica: inicio.buffCada cambió de 3 a 10` | N8 (decisión del plan). | `python -I tools/fabrica.py --aceptar` (`tools/banco/referencia/fabrica.json`). | a propósito |
| 6 | `prueba_148_e` «sin dinero reparó o no lo dijo» | L1 (equipo 7), **bug real**: `Comodidades/Mercader.lua`, `reparar()` devuelve `costo, conHermandad` o `nil, faltó`, pero las dos llamadas lo leían como `c, conH, falta` (tres valores): sin dinero, `sinDinero` quedaba vacío y la línea no decía «No te alcanza para reparar». | **Código**: en `terminar()` y en la reparación sola, el 2.º valor es lo que faltó (`local c, b = reparar(...)`). `prueba_148_e` y `prueba_156_limpieza` en 0 errores. | regresión |
| 7 | `prueba_150_rendimiento_paginas` paso 5 «al abrir un mapa el índice de colores no siguió» | R5 (equipo 2): `Mundo/MisionesColor.lua` junta los ids de misiones POR PARTES (`AD.PrepararIds`) antes de leer misiones. Con el reloj de mentira de la prueba (1 ms por lectura) cada paso junta 256 ids: llegar a la primera misión tarda más de 5 pasos. | **Prueba**: tras reabrir el mapa, hasta 200 pasos hasta que lea la primera misión (antes 5 fijos). Lo de «cerrado se pausa» no cambió. | a propósito |
| 8 | `prueba_150_titulos_fiel` «la flecha dice un número: Habla con Grosk 10880» | La guía nueva (equipo 5) nombra al PNJ en el primer paso, y el PNJ de mentira de la prueba se llamaba «Grosk <id>»: la revisión `%d%d%d` lo tomaba por número de misión. | **Prueba**: el nombre de mentira lleva el id en letras («Grosk BAIIA»); la revisión de cifras sigue igual de estricta (un PNJ del juego nunca trae cifras). | del banco |
| 9 | `prueba_humedales` «el plan no entrega 98208» | F1 (equipo 6) con `Rutas/Datos.lua`, **bug real**: Aprende ya aprende las misiones de Forever **desde tu registro al entrar** (sin saber quién la da ni quién la recibe). `M.BD.Mision` guardaba ese registro a medias en su caché toda la sesión (nadie la vacía), y cuando Alfa aprendía después quién la recibe, «Cerrar mis misiones» seguía diciendo «No sé dónde se entrega». Lo encontré poniendo el `Aprende.lua` de HEAD en una copia del build (pasaba) y mirando `Cerrar.Lista()` (`sinEntrega`). | **Código**: `Rutas/Datos.lua`, `BD.Mision` no guarda en caché lo que viene de lo aprendido (`m.fuente == "aprendido"`): se arma cada vez (son pocas; `Ap.Mision` es barato). La prueba no se tocó. | regresión |
| 10 | `LEGAL` «Pawn» en `Comodidades/Opciones.lua:113` y `Textos.lua:659` | Equipo 7 sacó a la vista el ajuste `gear.hideForPawn` («Con Pawn, sus flechas»), que ya existía para convivir con Pawn (`Mejoras.lua` ya estaba declarado). | `tools/legal.py`: las dos rutas en `PERMITIDOS` con su razón (convivir con Pawn). Es la regla de docs/LEGAL.md (nombrar para convivir, sí). | declarar |

Además, fuera de `prueba.py`:

- **`humo.py`**: `ERROR Kit/Movible.lua:441: 'for' limit must be a number`. Combate (equipo 4) registra «¡Va por tu
  curandero!» con `K.Movible` pasando su marco ya hecho; en el humo un marco simulado no da número en
  `GetNumPoints`. **Código** (sin efecto en el juego): `tonumber(f:GetNumPoints()) or 0`. Humo: 0 errores.
- **`docs/MAPA.md` atrasado**: `python -I tools/mapa.py`; de paso, la fila de síntoma que pidió el equipo 2 en
  `SINTOMAS` de `tools/mapa.py` («El minimapa no enseña hierbas o minas» → `Mundo/Capas.lua`, migración 10).
- Ya conocidas que **no fallaron** en esa corrida: `prueba_144_ruco` (pasa), `prueba_149_c` U11 (pasa) y
  `prueba_150_carga_entrada` (esa vez pasó; en otras falló por tiempo con 8 a la vez: ver «Corridas»).

## R4 (opcional del equipo 8, hecho)

`Rutas/Motor.lua`: la carga de `Alfa_Datos` a los 5 s (al entrar sin guía) espera, si algo de Alfa se anima
(`N.HayAnimacion()`: la intro, las notas, un anuncio), 2 s más cada vez, hasta 30 veces (`G.DATOS_ESPERA`,
`G.DATOS_INTENTOS`; luego carga igual). `Rutas/Guias.lua` ~524: `marcarUsadas` a los 7 s en vez de 5.
Medido con `analisis156_rendimiento_entrada_tiempo.lua` (mismo build, antes = las dos líneas de antes en una copia):
el cuadro de los 5,00 s pasa de **12,1 ms** (8,9 `Motor.lua` + 2,7 `Guias.lua`) a **9,2 ms** (solo la carga);
`marcarUsadas` ya no sale entre los peores cuadros. Con la intro a la vista: 0 cuadros de 8 ms o más.
`prueba_156_calidad`, `prueba_156_guias`, `prueba_150_carga_entrada` y `prueba_133_hoy` en 0 errores.

## Lo demás de la lista

- `.venv/Scripts/python -I tools/textos.py estado`: 14 718/14 718 en los 7 idiomas, 0 con problemas; `aldia`: 0
  atrasados. (No agregué textos para el jugador.)
- `python -I tools/legal.py`: 0 avisos. No cambié datos (no hizo falta `--huellas`).
- `python -I tools/sin_polestar.py`: 0 usos (el inventario suma `motor/Alfa/Interfaz/TextosCalidad.lua`).
- `.venv/Scripts/python -I tools/revisar.py`: 715 archivos sin errores (1 AVISO de texto técnico en
  `Alfa_Nucleo/Comandos.lua:210`, «/reload», que ya estaba en HEAD).
- `.venv/Scripts/python -I tools/humo.py`: 34 módulos, 54 páginas, 0 errores, 0 avisos.
- `tools/banco/cuentas/` sin cambios (E6).

## Archivos que toqué

- Código: `src/Alfa_Rutas/AlDia.lua` y `Motor.lua` (la pregunta de «Ponerte al día» al entrar; R4),
  `src/Alfa_Rutas/Guias.lua` (R4), `src/Alfa_Rutas/Datos.lua` (caché de lo aprendido),
  `src/Alfa_Comodidades/Mercader.lua` (lo que faltó para reparar), `src/Alfa_Nucleo/Kit/Movible.lua` (`tonumber`).
- Pruebas (cada cambio con su comentario «1.5.6: …»): `tools/banco/prueba_133_hoy.lua`, `prueba_137_cierre.lua`,
  `prueba_137d_datos.lua`, `prueba_150_titulos_fiel.lua`, `prueba_150_rendimiento_paginas.lua`.
- Herramientas: `tools/prueba.py` (`SOLAS`), `tools/legal.py` (`PERMITIDOS`), `tools/mapa.py` (`SINTOMAS`).
- Generados: `docs/MAPA.md`, `docs/SIN-POLESTAR-INVENTARIO.md`, `tools/banco/referencia/fabrica.json`.

## Para revisar en el juego

1. Entra con una guía de nivel a medio camino (hecha en parte por tu cuenta): no sale ningún aviso al entrar; en
   Hoy, «Mientras entrabas» trae «¿Te pongo al día?» con «Ponerme al día». Abrir otra guía con tu clic sí pregunta
   con un aviso.
2. Con grises en las bolsas y sin dinero para reparar, habla con un comerciante: la línea del chat dice «No te
   alcanza para reparar (…)».
3. Con una misión de Forever lista en tu registro, habla con quien la recibe y luego «Cerrar mis misiones»: la
   entrega sale en la ruta en la misma sesión (sin /reload).

## Corridas con todo junto (después de los arreglos)

| Corrida | Resultado | Lo que falló | Qué hice |
|---|---|---|---|
| 1 (árbol de los equipos, sin lo mío) | con problemas, 450 s | las 10 de arriba | arriba |
| 2 | con problemas, 436 s | solo `MAPA: docs/MAPA.md atrasado`: corrí `mapa.py` antes de los cambios de R4 y del humo, y `docs/MAPA.md` cuenta las líneas de cada carpeta | `python -I tools/mapa.py` otra vez |
| 3 | con problemas, 433 s | solo `prueba_150_carga_entrada` por tiempo y memoria con 8 escenas a la vez (1 076 ms y 56 733 KB; topes 734 ms y 56 360 KB) | sola, dos veces: **508 ms y 549 ms, 53 996 KB: pasa** (igual que lo que midió el equipo 8: 607 ms, 54 131 KB) |
| 4 | **todo bien**, 437 s | — | — |
| 5 | con problemas, 437 s | solo `prueba_150_carga_entrada` por tiempo (794 ms, tope 734) | sola: **528 ms, 53 996 KB: pasa** |
| 6 | **todo bien**, 437 s | — (con `carga_entrada` sola, ver abajo) | — |
| 7 | **todo bien**, 544 s | — | — |

**`prueba_150_carga_entrada` corre sola** (`tools/prueba.py`, `SOLAS`): mide los ms y los KB de entrar y con 8
escenas a la vez falló en 2 de mis 5 corridas (y en las de los equipos 1 y 8): 794-1 130 ms y hasta 56 826 KB
contra topes de 734 ms y 56 360 KB; sola dio 508, 528, 549 ms y 53 996 KB cada vez (el equipo 8 midió 538-607 ms).
Es la regla que ya tenía `prueba.py` para lo que mide milisegundos (`prueba_140_control`, `prueba_149_viaje`,
`prueba_150_motor_guias`): corre antes de lo demás, con los **mismos topes**. Con eso, las corridas 6 y 7 seguidas
dieron «todo bien».

En la 2, `AVISO BOTONES` dijo «1 ya arreglados»; `python -I tools/botones.py --aceptar` lo volvió a encontrar
(41 conocidos, `tools/botones.json` sin cambios): es un mudo que a veces responde a tiempo y a veces no con 8 a la
vez. Es aviso, no falla.

## Para el coordinador

- **`python -I tools/regresion.py --aceptar`** al cerrar: la prueba visual da 21 de 22 capturas cambiadas desde la
  1.5.0 (aviso, no falla: el pie de las páginas, Comodidades plegada, Hoy con su franja…). No lo acepté porque tus
  notas de versión cambian lo que se ve; córrelo al final.
- Pendientes chicos que los equipos dejaron y no toqué (no rompen nada): Manada/Mapa.lua publica sus capas vacías
  cada segundo (equipo 2, punto 1); `Mazmorras/Capa.lua` `minimapa = true` (hoy lo cubre `Capas.SOLO_MINIMAPA`);
  `pcall` sueltos → `N.Intentar` (equipo 8, punto 4); «1 guía: síguelas o quítalas» con `N.Plural` (equipo 3,
  punto 5); la clave «Todo» compartida en koKR (equipo 3, punto 7; «Tranquilo» ya tiene su contexto `[estilo]`).
- No toqué tus archivos.
