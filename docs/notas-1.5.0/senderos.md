# Senderos: el mapa a pie propio de Alfa (1.5.0)

Bug de Toxic (30/11/2026, ya con la 1.5.0 instalada): «la flecha sigue algo medio mal, siento que no marca bien por dónde ir, te manda por lugares que no son».

## La causa

La 1.4.6 caminaba por el mapa fino de Polestar_Nav (Shortest Path Forever + los mapas de Leffe, GPL-3: ~92 000 nodos solo en los Reinos del Este, celdas de 4,17 yd, terreno + agua + colisión de modelos, 38 MB). Al quitar Polestar, la 1.5.0 se quedó con la red de bots de CMaNGOS de `Alfa_Viajes/Caminos.lua`: **607 puntos para todos los Reinos del Este** (uno cada ~170 yd) y en línea recta entre ellos y en los extremos. La flecha cruzaba cerros, te regresaba al camino más cercano (a veces atrás) o cortaba por el agua.

Toxic eligió (30/11) un **mapa a pie propio** de Alfa, sin volver lo de Polestar (memoria `mapa-a-pie-propio`).

## Cómo se arma (tools/)

| Herramienta | Qué hace |
|---|---|
| `casc.py` | Lee (solo leer) el almacén CASC del juego instalado: `.build.info` → config → índices locales → `encoding` → raíz MFST → archivo por FileDataID (BLTE N/Z). Producto `wowf` (1.60.1). |
| `senderos_terreno.py` | El WDT de cada continente (`WDT = {0: 775971, 1: 782779}`; MAID = FileDataIDs de cada pedazo) y el ADT raíz: alturas (MCVT), huecos (alta y baja resolución), agua y lava (MH2O, con «profundo» = fatiga), área; el ADT obj0: colocaciones de WMO (MODF) y M2 (MDDF) al sistema del mundo. |
| `senderos_modelos.py` | Triángulos de colisión: WMO (grupos por GFID; MOPY o MPY2: colisión = `0x08` o dibujo sin detalle) y su agua (MLIQ); M2 (MD21/MD20: `collision_indices/positions`). Rotación `Rz(ry)·Ry(rx)·Rx(rz)` en el espacio de dentro (comprobado sobre el minimapa: el techo de la posada de Villadorada calza). Caché en `fuentes/senderos/modelos/`. |
| `senderos_suelo.py` | Columnas de **1,04 yd** (512 por pedazo): el terreno como cáscara delgada + los triángulos recortados por columna (Sutherland-Hodgman) → sólidos; sus tapas son pisos si no son empinadas (50°), cabe tu personaje (2 yd) y no hay lava; agua de más de 1,6 yd = piso «a nado» (no en agua profunda/fatiga). Estorbo bajo (≤ 0,9 yd: raíces, banquetas) se pisa. Unión entre columnas: terreno por pendiente; objetos por escalón de 1,5 yd; salir del agua 1,6 yd. |
| `senderos_celdas.py` | Tapa estorbos chicos (troncos, postes: ≤ 36 columnas, ≤ 6 yd) y agrupa en **celdas de 8,33 yd** (64 por pedazo): cada grupo de pisos unidos dentro de la celda es un nodo (suelo, puente, piso de arriba, abajo del risco). |
| `senderos.py` | `extraer` (12 procesos; ~5 min por continente, sin cambios se salta), `unir` (nodos globales, lados entre pedazos, **elevadores** de `Alfa_Viajes/Elevadores.lua` unidos entre su piso de abajo y el de arriba, componentes), `empacar` (→ `src/Alfa_Senderos_Este` y `_Kalimdor`), `ruta` (A* en Python) y `lua` (el buscador del juego en lupa, con dibujo sobre el minimapa). |
| `senderos_empacar.py` | Formato v4 (ver su cabecera): 4096 bytes por pedazo en tramos (capa 0: hay nodo, abierta, costo, lados E/S/SE/SO) + registros de celdas con varios pisos (altura de cada uno, lados entre capas en 6 bits). Componentes de menos de 200 nodos no van. ~4 MB por continente. |
| `senderos_caminos.py` | Los **caminos** del juego sin nombres de archivo: la textura que más pinta cada texel (ADT tex0: MDID + MCLY + MCAL). Un punto es camino si su textura suele formar bandas (≥ 30 % de sus muestras en el continente) y alrededor de él (ventana de ~35 yd) los de su textura forman una banda alargada que no llena la ventana. Por celda: ≥ 25 % de camino; se rellenan huecos de 1-2 celdas, se quitan los tramos de menos de ~115 yd. Guarda `caminos_celdas.pkl`; `empacar` les da costo 0,8 (la flecha los prefiere) y el alisado no los deja. Cubre bien los caminos anchos (Elwynn, Durotar); los muy delgados salen por partes. |
| `senderos_revisar.py` | Contra la red de bots de CMaNGOS (caminos que de verdad se recorrieron): `revisar` dice dónde hay un corte que no existe en el juego; `--comparar` corre el buscador del juego en 400 tramos al azar y da cuántos encuentra y qué tan largos salen. |

Al 30/11: Alfa encuentra camino en 798 de 800 tramos de los bots; su largo contra el de los bots: mediana 0,95, p90 1,06–1,07. Cortes que quedan: Dalaran (cerrado por su cúpula: correcto), partes de Roca Negra, la Masacre por fuera y rincones de Forjaz y Orgrimmar; ahí la flecha usa la red de antes.

## En el juego (motor/Alfa/Viaje/Senderos.lua)

- `V.Sendero(c, x1, y1, x2, y2, out, alTerminar, z2)` → puntos, yardas | nil, motivo (`buscando`, `sinDatos`, `sinCamino`, `lejos`, `combate`). A* con un poco de prisa (W = 1,2: ~3 veces menos celdas, mismas rutas), en pedazos de 3 ms por cuadro (1 en combate), tope 150 000 nodos; luego se alisa en rectas por celdas abiertas (hasta 60 celdas).
- `V.Camino` (lo que piden la flecha y el dibujo de la ruta) prueba primero los Senderos; mientras buscan contesta «preparando» y al terminar la flecha pregunta sin esperar sus 2 s; sin paquete o sin camino, la red de antes. `V.FuenteCamino()` dice cuál fue.
- Piso de salida y de llegada: con la altura (`z2` del destino: `V.MundoDestino`, o `to.z` del tramo; la tuya con `V.Altura` si el juego la da) el más cercano; sin altura, `IsIndoors()` escoge entre pisos de edificio y terreno.
- Un paquete por continente (`Se.ADDONS`): se precarga solo 8 s después de entrar o de una pantalla de carga (nunca en combate; ~16 ms una vez en el banco); si una petición tiene que cargarlo, la búsqueda empieza en el cuadro siguiente.
- Cada cuadro, como mucho 3 ms o 400 celdas (aunque el reloj del juego no avance); las tablas de la búsqueda se reusan (se sueltan tras una de más de 20 000 celdas) y cada pedazo se lee del texto sin armar tablas de bytes. Lo que no tuvo camino no se vuelve a buscar desde cerca en 30 s (luego sí). En los primeros 30 s tras entrar, una búsqueda se corta a las 2 500 celdas (`despues`): un camino muy largo usa la red de antes y se busca entero pasados esos segundos (entrar no pesa más que en la 1.4.6).
- `Seguir.lua`: «fuera del camino» se mide contra el tramo (45 yd), no contra su punto (los tramos alisados son largos); un destino o tramo nuevo pide su camino sin esperar.
- Para depurar: `V.SenderosMedidas()`, `V.SenderoMeta()`.

## Pruebas

- `tools/banco/prueba_150_senderos.lua` (falla con HEAD de antes): Menethil por la puerta de la muralla y la flecha apuntando a su camino, solo el paquete del continente, Cima del Trueno por el elevador, los dos pisos de la Gran Fundición, lo que cuesta y sin paquete.
- `python -I tools/senderos_revisar.py 0 --comparar` y `1 --comparar` al rehacer los Senderos.

## Pendiente (no bloquea)

- Zephras Isle (mapa 2991, Skyborne): falta su WDT (no está en la raíz por nombre); ahí sigue la red de antes.
- Costuras con los caminos de los bots donde queda un corte que no es del juego (cuidando Dalaran).
- Costo extra por pueblos de la otra facción.
