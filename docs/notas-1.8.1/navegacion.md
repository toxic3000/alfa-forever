# 1.8.1, equipo de navegación (puntos 1, 1b, 5 y 15)

Lo que dijo Toxic (17/12): «a veces genera varios caminos por donde debe de ir uno y por otro lado cuando llegas de un
viaje de barco o grifo globo o así». Lo de «se pierde en el terreno o se va moviendo al caminar» él mismo lo dejó para
después: no se tocó.

H = visto en el código o en el banco. I = deducido (falta verlo en el juego).

## Un solo camino (puntos 1 y 1b)

### La causa de «varios caminos»

**H.** Con la ruta en Puntos (`nav.lineStyle = "dots"`, la que usa Toxic) y un barco de un continente a otro
(Menethil → Theramore, camino a Dirge Hojágil en Tanaris), la 1.8.0 dibujaba **dos caminos** en los tres mapas.
Hay tres causas, las tres medidas con `P181.Contar` (`tools/banco/punteado181.lua`) contra la única verdad
(`V.CaminoFlecha()` y los tramos de `V.Trazos()`):

1. **El muelle de llegada en el continente de salida.** `V.Trazos()` (`motor/Alfa/Viaje/Seguir.lua`) daba el tramo
   del barco como `{ c, x1, y1, x2, y2 }` con un solo continente, el de salida; Trayecto y LineaJuego ponían todos
   los puntos en ese continente. El muelle de Theramore (yardas de Kalimdor) caía en los Reinos del Este: una fila de
   puntos azules desde el muelle de Menethil tierra adentro, hacia el este. Se ve antes de subir y en el barco.
2. **La ruta dos veces en el mapa de Alfa.** `Trayecto.lua` dibujaba cada camino en cada continente de la vista
   (`proyecciones()` y `duenos[c]`): si la ruta pasa por dos continentes, el mismo camino se pintaba dos veces
   (29 a 32 puntos repetidos).
3. **«Tu camino de hoy» anotaba el barco.** `Rastro.lua` anotaba lo que el barco te llevaba como si lo caminaras
   (de 4 a 9 puntos en el barco), con puntos de 5 px y hasta 0,8 de opacidad: con la ruta en puntos parecía otra ruta.

Con grifo, en el banco, no salió un segundo camino al aterrizar (1 camino en los tres mapas); lo que sí salía eran
puntos debajo de tu flecha y del aro de la meta (punto 5, abajo).

| Momento (1.8.0, banco) | Mapa de Alfa | Mapa del juego | Minimapa |
|---|---|---|---|
| En Menethil, rumbo al muelle | 2 caminos; 54 de 64 puntos fuera de la ruta; 32 repetidos | 2 caminos; 81 de 90 fuera | 2 caminos; 12 de 24 fuera |
| En el muelle de Menethil | 2 caminos; 56 de 58 fuera; 29 repetidos | 2 caminos; 83 de 84 fuera | 2 caminos; 8 de 9 fuera |
| En el barco, saliendo | 2 caminos; 56 de 58 fuera; 29 repetidos | 2 caminos; 83 de 84 fuera | 0 |

### El arreglo

- `Seguir.lua`, `V.Trazos()`: cada tramo trae `fin`, el continente de su último punto, cuando no es el de salida.
- `src/Alfa_Mundo/Trayecto.lua`: el último punto de un tramo con `fin` va en su continente, y cada camino se dibuja
  solo en el continente de cada tramo (`trazar(..., dc)`): nada se pinta dos veces ni cruza de un continente a otro.
  LineaJuego ya cortaba al cambiar de continente: con `fin` bien puesto, el muelle de llegada deja de caer en tierra.
- `src/Alfa_Mundo/Rastro.lua`: no anota lo que te lleva un transporte (`enTransporte`: tu ruta sabe que el barco salió
  contigo, vas en un túnel, o vas a bordo quieto y te mueves; y lo que sigue igual hasta el muelle).

### KPI

| | 1.8.0 | Ahora |
|---|---|---|
| Caminos que no son la ruta (14 momentos: barco y grifo, tres mapas) | 1 por mapa antes y durante el barco | 0 |
| Puntos repetidos (mapa de Alfa) | hasta 32 | 0 |
| Puntos de «Tu camino de hoy» mientras el barco te lleva | +5 (9 al salir del muelle) | 0 |

`prueba_181_un_camino`: `momentos=14 otros=0 repetidos=0 bajoYo=0 bajoMeta=0 rastroAbordo=0`.

## Sin puntos debajo de ti ni de la meta, y el rastro más tenue (punto 5)

**H.** En la 1.8.0: en el minimapa 1-2 puntos debajo de tu flecha y 1 debajo de la meta; en el mapa de Alfa 1-4
debajo de tu marca; en el mapa del juego 1 debajo del pin de la meta (al llegar del barco y del grifo).

- Minimapa (`LineaJuego.lua`): hueco de 9 px alrededor de tu flecha y de 14 px alrededor de la meta (`HUECO_YO`,
  `HUECO_META`, `hueco/enHueco`). Mapa del juego: hueco en la meta.
- Mapa de Alfa (`Trayecto.lua`): hueco de 9 px en tu marca (`HUECO_YO`, antes 6) y de 18 px en el aro (antes 10;
  el aro mide 30), puesto donde está el aro (`meta()`): en vuelo el aro va donde aterrizas, no al final del camino.
- «Tu camino de hoy» (`Rastro.lua`): puntos de 3 px (antes 5) y de 0,2 a 0,45 de opacidad (antes 0,3 a 0,8). La
  huella del primero, igual (13 px).
- La ficha del viaje del mapa de Alfa (`PonerFicha`) mide su nombre con 2 px de holgura: «Dirge Hojágil» y «En vuelo
  a Auberdine» salían cortados con «...» en las fotos (`CORTADO` del banco).

KPI: puntos debajo de ti y de la meta, de 1-4 por momento a 0 en los 14 momentos.

## El tiempo de la flecha, por partes (punto 15)

**H.** «7,0 s el peor» (leer_juego, 1.8.0: 106 caminos, 0,2 s de promedio) iba de pedir el camino a tenerlo, todo
junto. Ahora `caminoNuevo` (Seguir.lua) reparte ese tiempo, cuadro por cuadro, en tres partes y `At.Hallado(seg,
datos, pelea, busca)` (Atorado.lua) las suma:

- **esperando el mapa a pie:** el paquete de Senderos, una de sus franjas o el grafo de puertas
  (`V.EsperaDatos(r)`, Buscador.lua: `r.motivo` solo decía lo del paquete, no lo de las puertas);
- **en pelea:** el buscador va a 1 ms por cuadro o espera;
- **buscando:** lo demás.

Medidas nuevas de la sesión (`M.FLECHA` en `src/Alfa_Nucleo/Medidas.lua`): `datosSuma`, `peleaSuma`, `buscaSuma`,
`buscaMax` y las partes del peor (`peorDatos`, `peorPelea`, `peorBusca`). `/alfa rendimiento` dice «la flecha halló
N caminos en X s de promedio; el peor, Y s: A esperando el mapa a pie, B en pelea y C buscando», y `tools/leer_juego.py`
«De ese tiempo (N sesiones con partes): ...» (las sesiones de la 1.8.0 dicen que aún no tienen partes).

**H, banco.** Lo pesado no era buscar:

| Caso (banco) | 1.8.0 | Ahora |
|---|---|---|
| Entrar con una ruta (sin animación de Alfa) | 7,5-8,0 s hasta el primer camino | 2,9 s: 1,6 esperando el mapa a pie y 1,2 buscando |
| Bajar del barco en otro continente | 2,6 s, sin partes | 2,3-2,6 s: 1,6 esperando y 0,7-1,0 buscando |
| Otro destino en plena pelea | sin partes | 3,0 s en pelea y 0,5 buscando |
| Entrar con la intro del lobo | 7,8 s | 7,6 s: 6,5 esperando (a que acabe la intro, a propósito) |
| Memoria a los 12 s de entrar | ~68 MB | ~68 MB |

Al entrar, la flecha esperaba los 8 s de la entrada (`ESPERA_ENTRAR` de Senderos.lua) para cargar su franja. Ahora lo
de la flecha (la franja de su salida y su llegada, y el grafo de puertas) se carga a los 3 s (`Se.ESPERA_FLECHA`,
`Se.PuedeCargarFlecha`; `cargarEspera` de Buscador.lua), uno por cuadro, fuera de pelea y nunca encima de una
animación de Alfa. La memoria no cambia: esa franja se cargaba igual a los 8 s.

**I.** El «7,0 s» de Toxic es casi seguro la entrada con una ruta: en el banco da 7,5-8,0 s y, medido por partes, 6,5 s
de eso es espera.
Con la intro del lobo (de fábrica sale cada vez que entras) la flecha sigue esperando a que acabe, como manda la regla
de la 1.5.6 (R4: nada pesado encima de una animación; la franja es un archivo de ~1,1 MB). Lo que mejora es entrar sin
intro y el /reload (ahí la intro no sale). La próxima sesión de Toxic dirá en `leer_juego.py` cuánto fue espera.

## Pruebas

| Escena | Con lo de ahora | Con HEAD (`tools/falla_antes.py`) |
|---|---|---|
| `tools/banco/prueba_181_un_camino.lua` | 0 errores | sí falla (barco y grifo) |
| `tools/banco/prueba_181_flecha_tiempo.lua` | 0 errores | sí falla (sin partes, sin la línea de /alfa rendimiento) |
| `tools/banco/prueba_181_flecha_entrar.lua` | 0 errores | sí falla (8,0 s al entrar) |
| `tools/prueba_leer_juego.py` | 112 casos, 0 fallas | (caso nuevo «flecha partes») |

Corridas con mi build: `prueba_121`, `prueba_137c_mundo`, `prueba_149_b_mundo`, `prueba_151_mapa`,
`prueba_151_mapa_servicios`, `prueba_155_mapa_vivo`, `prueba_156_mapa`, `prueba_157_memoria`, las 14 `prueba_158_*`,
`prueba_161_medidas`, `prueba_179_errores_rastro`, `prueba_179_mapa_caidas` y `prueba_180_flecha`: 0 errores.
`revisar.py` sin errores; `trampas.py` 0 (y `--secretos` 0).

Ayudas del banco: `tools/banco/punteado181.lua` (`P181`: los dos viajes, el conteo contra la verdad y las fotos).

## Fotos

`python -I tools/escena.py galeria181_punteado.lua` (con `BANCO_LINEAS`). En `tools/banco/`:

- Ahora: `shot-181-barco-{1-menethil,2-muelle,3-a-bordo,4-llegada,5-sigue}-{alfa,juego,mini}.png` y
  `shot-181-grifo-{1-a-pie,2-aire,3-llegada,4-sigue}-{alfa,juego,mini}.png`.
- La 1.8.0: lo mismo con `shot-181-antes-...` (con `ALFA_DIST` de HEAD y `GALERIA181_PREFIJO=antes-`).
- La que mejor lo enseña: `shot-181-antes-barco-1-menethil-juego.png` (la fila azul tierra adentro) contra
  `shot-181-barco-1-menethil-juego.png`.
- `GALERIA181_ESTILO=line` toma las mismas con la ruta en raya (`shot-181-linea-...`).

## Lo que Toxic mira en el juego

1. Con la ruta en Puntos y un barco (Menethil → Theramore o Auberdine): antes de subir y en el barco, una sola fila
   de puntos hasta el muelle, nada más allá del muelle por tierra. Al llegar, una sola fila desde el muelle.
2. Un grifo: al aterrizar, una sola fila. Ni un punto debajo de tu flecha del minimapa ni del aro o pin de la meta.
3. «Tu camino de hoy» se ve más chico y tenue que la ruta, y con una ruta puesta no deja puntos por el mar en el barco.
4. `/alfa rendimiento` dice «la flecha halló … esperando el mapa a pie, … en pelea y … buscando».
5. Tras un /reload con una ruta, la flecha toma su camino en unos 3 s (antes 8). Al entrar con la intro del lobo,
   espera a que acabe la intro.

## Herramientas compartidas que hacen falta al juntar

- `.venv/Scripts/python -I tools/textos.py generar`: un texto nuevo en `motor/Alfa/Interfaz/TextosCalidad.lua`
  (inglés) con sus 7 traducciones en `textos/<loc>/Alfa_1.8.1-nav.json`.
- `python -I tools/mapa.py`: `--revisar` dice MAPA atrasado (también por archivos nuevos de los otros equipos).
- Si `tools/regresion.py` incluye el mapa o el minimapa con ruta, cambian los huecos y el rastro: `--aceptar` tras verlo.

Archivos compartidos que toqué (poco): `src/Alfa_Nucleo/Medidas.lua` (`M.FLECHA` y la línea de la flecha en
`M.Texto`), `motor/Alfa/Interfaz/TextosCalidad.lua` (el inglés de esa línea), `tools/leer_juego.py` y
`tools/prueba_leer_juego.py` (la parte de la flecha).

## Lo que no se alcanzó

- Zepelín y tranvía no tienen escena propia: el zepelín usa lo mismo que el barco (`fin` vale para todo tramo entre
  continentes); el tranvía no cambia de continente.
- Sin ruta puesta, «Tu camino de hoy» todavía anota un barco (solo lo sabe por la ruta).
- La flecha al entrar con la intro del lobo: sigue esperando a que acabe (~7 s). Si Toxic prefiere que cargue durante
  la intro, es cambiar `animando()` en `Se.PuedeCargarFlecha` (Senderos.lua), a cambio de un saltito en la intro.
- «Se pierde en el terreno» y «se va moviendo al caminar»: fuera de esta versión, como dijo Toxic.
