# 1.5.2 — Equipo B: Senderos (zonas unidas e Isla Zephras)

Prueba nueva: `tools/banco/prueba_152_senderos.lua` (5 pasos). `python -I tools/falla_antes.py --ver prueba_152_senderos.lua`:
**falla con HEAD en los pasos 2 y 4** (7 errores) y pasa con lo de ahora (0 errores, `ALFA_DIST=dist152-b`).

## 1. Zonas unidas por celda (formato v5)

**Qué cambia:** cada nodo del paquete sabe a qué zona unida (componente) pertenece. Si la salida y la llegada
están en zonas distintas, `V.Sendero` responde «sinCamino» **al instante y sin recorrer celdas**. Antes hacía una
búsqueda A* de hasta 120 000 celdas que recorría toda tu zona y fallaba (partes de Roca Negra, la Masacre por
fuera, rincones de Forjaz). La 1.5.1 solo la frenaba con tiempos («sinCamino» 180 s / 36 celdas).

- `tools/senderos_empacar.py` (VERSION 5): las zonas se calculan **con los mismos lados que lee el juego**: los que
  se empacan, después de cortar a 8 capas y quitar las zonas de menos de 200 nodos. Así no puede haber diferencias
  con `red["comp"]`. Las diagonales solo unen donde ya unen los dos lados rectos, así que no cambian las zonas.
  Los elevadores ya son lados entre celdas vecinas (`unir`), así que una zona incluye lo que une su elevador.
  Al final de cada pedazo va una sección nueva (ver la cabecera del archivo): cuántas zonas tiene y sus números.
  Con más de una, van en tramos: la de los nodos de capa 0 en orden de celda y luego la de los nodos de más,
  en el orden de los registros. Con una sola zona (442 de 736 pedazos en el Este) no se guarda nada más.
- `motor/Alfa/Viaje/Senderos.lua`:
  - lee la v5 y **sigue leyendo la v4** (`VERSIONES`); con un paquete v4 no se sabe la zona y todo sigue como antes.
  - `zonaDe` / `Se.ZonaDe(mapa, R, C, capa)`.
  - `mismaZona` en `buscar`: sin zona en común da «sinCamino» con 0 celdas recorridas (`b.alInstante`,
    `Se.medidas.alInstante`). Con zona en común, quita los pisos de salida o de llegada de zonas que no tocan la
    otra punta, para no explorar un techo aislado.
  - Un «sinCamino» al instante se recuerda lo de siempre (30 s / 12 celdas), no los 180 s / 36 celdas de uno
    buscado: preguntar de nuevo cuesta casi nada.
- Pisos y capas: la zona es **por nodo**, no por celda. Una celda con un piso de edificio y el suelo de afuera puede
  tener dos zonas, y se usa la del piso que escoge `cercanos` (con la altura, o adentro/afuera).

**Tamaños** (solo los `Mapa*.lua`):

| Paquete | Antes (v4) | Ahora (v5) | Zonas en el mapa | Pedazos con más de una zona |
|---|---|---|---|---|
| Alfa_Senderos_Este | 4 297 031 B (3 archivos) | 4 501 612 B (4 archivos, +4,8 %) | 305 | 294 de 736 |
| Alfa_Senderos_Kalimdor | 5 151 024 B (4 archivos) | 5 368 244 B (+4,2 %) | 371 | 364 de 988 |
| Alfa_Senderos_Zephras | (no había) | 177 075 B (1 archivo) | 14 | 12 de 28 |

(Primero probé guardar la zona de cada nodo de más con 1 byte cada uno: 185 KB de zonas en el Este. En tramos son
153 KB.)

**senderos_revisar --comparar** (400 tramos de los bots por continente, misma semilla; con `.venv`, que trae lupa):

| | Antes (HEAD, hoy) | Ahora |
|---|---|---|
| Reinos del Este (0) | 397/400; mediana 0,95, p90 1,06; nodos p90 1623, máx 120 001 | **398/400**; mediana 0,96, p90 1,06; nodos p90 1533, **máx 98 576** |
| Kalimdor (1) | 397/400; mediana 0,95, p90 1,08; nodos p90 2007, máx 120 001 | 397/400; mediana 0,95, p90 1,08; nodos p90 1978, máx 120 001 |

Ahora son 795/800, contra 794/800 con HEAD hoy. (El «798/800» de la 1.5.0 era con el paquete y el buscador de
entonces: la 1.5.1 cambió el buscador (pueblos enemigos, cachés) y con HEAD hoy da 794.)
- En el Este, Forjaz (461→479), que antes era «lejos» tras 120 000 celdas, ahora es «sinCamino» al instante. El
  479→724 también, y uno que antes fallaba por la caché de fallos ahora se encuentra.
- En Kalimdor quedan los mismos tres: dos «sinDatos» en (-251, -4010) (un punto sin celdas cerca) y un «lejos»
  real, de 1700 yd por montaña.

## 2. Isla Zephras (mapa 2991, Skyborne)

- **Cómo se encontró su WDT:** no tiene nombre en la raíz del juego, pero `Map.db2` (FileDataID 1349477) trae su
  `WdtFileDataID` = **7198644**. Todo sale del juego instalado; no se bajó nada de webs.
- `tools/casc.py`:
  - Ahora lee archivos que solo están en el idioma instalado. `Map.db2` en enUS no está en disco, pero sí en esMX:
    `otras`, `_en_disco`, y `leer_id` prueba con otras ckeys.
  - `blte(..., cifrado_ceros=True)`: los trozos cifrados (las secciones escondidas de las DB2) salen en ceros.
  - Lector mínimo de WDC5: `leer_wdc5`, `Casc.tabla(fid)`, `Casc.wdt_de_mapa(mapa)`.
  - `python -I tools/casc.py mapa 0 1 2991` confirma 775971, 782779 y 7198644. La fila de 2991 está en una sección
    sin cifrar.
- `tools/senderos_terreno.py`: `WDT[2991] = 7198644` y `wdt(casc, mapa)` (para otro mapa, Map.db2).
  `senderos_caminos.py` lo usa.
- `tools/senderos.py`: `PAQUETES[2991] = Alfa_Senderos_Zephras`. El LEEME no nombra a VMaNGOS si el mapa no tiene
  elevadores.
- **Paquete propio, no dentro del de Kalimdor:** el juego da otro número de mapa (2991) y `crudo[mapa]` va por mapa.
  Meterlo en Kalimdor obligaría a cargar 5,4 MB para caminar en una isla de 177 KB, y al revés. Va en
  `Se.ADDONS[2991] = "Alfa_Senderos_Zephras"`, a pedido como los otros (LoadOnDemand). `build.py` lo arma solo,
  desde `src/`.
- Lo que salió: 72 pedazos en su WDT, 28 con celdas (el resto es mar). La extracción tardó 18 s. La isla principal
  tiene 46 375 nodos. Los caminos del suelo son pocos (2 texturas de camino, 0,4 % de las celdas).

## Para el coordinador (archivos que no son míos)
- `tools/empaquetar.py` `A_PEDIDO`: agregar
  `"Alfa_Senderos_Zephras": ["Alfa_Senderos_Zephras.toc", "Mapa2991_1.lua", "LEEME.md"]` (sin LICENSE-VMaNGOS: no
  trae elevadores).
- `tools/legal.py` no necesita a Zephras: es solo terreno del juego.
- Corrí `python -I tools/legal.py --huellas`. Solo cambiaron las huellas de `Alfa_Senderos_Este/Mapa0_*.lua` (sale
  el `Mapa0_4.lua` nuevo) y de `Alfa_Senderos_Kalimdor/Mapa1_*.lua`. Después, `LEGAL: 0`.
- Los `.toc` de Este y Kalimdor se reescribieron (el Este ahora lleva 4 archivos `Mapa0_1..4`).
- Sin textos nuevos para el jugador ni ajustes nuevos: no hay `textos/<loc>/Alfa_1.5.2-senderos.json` y no cambia
  `fabrica.py`.
- Al rehacer los Senderos: `extraer` → `unir` → `empacar`, de uno en uno. Con otro proceso grande en la PC,
  `empacar 0 1 2991` juntos murió sin decir nada (memoria): mejor `empacar 0`, `empacar 1` y `empacar 2991`.
  `senderos_revisar --comparar` necesita `.venv/Scripts/python` (lupa).

## Escenas viejas corridas (todas con 0 errores, dist152-b)
prueba_150_senderos, prueba_151_navegacion, prueba_150_flecha, prueba_145_opt, prueba_149_viaje,
prueba_150_carga_entrada, prueba_151_mapa, prueba_141_viaje, prueba_149_flecha, prueba_150_rutas_sanas,
prueba_149_viaje_borde.
También: `revisar.py` (sin errores), `sin_polestar.py` (0), `legal.py` (0 tras --huellas).

## Pendiente
- Costuras con los caminos de los bots donde queda un corte que no existe en el juego (ahora se ven al instante como
  zonas distintas: Forjaz 461→479/724 es el más claro y vale revisarlo en el juego).
- Isla Zephras no tiene elevadores ni barcos en `Alfa_Viajes` (la red de viaje no sabe llegar). Si se llega por
  portal o barco de Forever, habría que agregarlo a `tools/viajes.py`.
- `Map.db2` trae 3 secciones cifradas (8 mapas que el juego aún esconde). Si un día se abren, `casc.py mapa <id>` los
  encontrará.

## Para revisar en el juego
1. En Isla Zephras, «Llévame a…» o una misión dentro de la isla: la flecha debe rodear cerros y agua (Senderos), no
   ir en línea recta. `/alfa viaje` debe decir que el camino viene de Senderos.
2. A las puertas de Forjaz, una meta dentro de la ciudad (la Gran Fundición): debe haber camino por la puerta. Si
   alguna parte de adentro sale «sin camino», anotar dónde (es un corte del mapa a pie, ahora visible al instante).
3. Con una meta en una parte cerrada (Roca Negra por dentro desde fuera, la Masacre por fuera): la flecha debe pasar
   enseguida a la red de antes, sin tirones ni segundos «preparando».
4. Caminatas normales (Villadorada → Abadía, Los Humedales → Menethil): el mismo camino que en la 1.5.1.
5. Al entrar al juego en Kalimdor o los Reinos del Este: la carga del paquete sigue sin notarse (pesa ~5 % más).

## CHANGELOG
- ES: La flecha ya sabe al instante cuándo un lugar no tiene paso a pie desde donde estás y te guía por otro lado sin quedarse pensando.
- EN: The arrow now knows right away when a place can't be reached on foot from where you are, and guides you another way without stalling.
- ES: La Isla Zephras ya tiene su mapa a pie: la flecha rodea cerros y agua también ahí.
- EN: Zephras Isle now has its walking map: the arrow goes around hills and water there too.
