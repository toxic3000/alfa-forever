# 1.5.8 — Equipo 1: senderos (los datos del mapa a pie)

Build en `dist158-senderos`. Dueño de `tools/senderos*.py` (y los nuevos `tools/senderos_*.py`), `src/Alfa_Senderos_*`
(generados), `motor/Alfa/Viaje/SenderosPartes.lua` (generado) y `fuentes/senderos/`.

## Contrato (senderos → buscador)

Todo sale de `python -I tools/senderos.py empacar` (no se edita a mano). Coordenadas como hoy: celda global
`R = floor(2048 - x / CEL)`, `C = floor(2048 - y / CEL)`, `CEL = 1600/3/64` (8,333 yd); pedazo `clave = floor(R/64)*64 +
floor(C/64)` (= `B*64 + A`); dentro del pedazo `cel = (R % 64) * 64 + (C % 64)`; capa 0..7; direcciones
`0 E, 1 S, 2 SE, 3 SO, 4 O, 5 N, 6 NO, 7 NE` (`DR = {0,1,1,1,0,-1,-1,-1}`, `DC = {1,0,1,-1,-1,0,-1,1}`). Nodo global
`idDe(R, C, capa) = (R * 4096 + C) * 8 + capa` (el de hoy).

### 1. El índice: `motor/Alfa/Viaje/SenderosPartes.lua` (generado, carga con el motor)
```lua
AlfaSenderos.PARTES   = { [mapa] = { { paquete, fila desde, fila hasta }, ... } }   -- igual que en la 1.5.7
AlfaSenderos.PUERTAS  = { [0] = "Alfa_Senderos_Este_Puertas", [1] = "Alfa_Senderos_Kalimdor_Puertas",
                          [2991] = "Alfa_Senderos_Zephras_Puertas" }               -- 1.5.8: el grafo de puertas
AlfaSenderos.FORMATO  = 6                                -- el formato del conjunto: pedazos v5 con atributos (§2)
AlfaSenderos.COSTO    = { [0] = 1.0, [1] = 1.3, [2] = 3.0, [3] = 0.8 }   -- suelo, agua baja, a nado, camino (los de hoy)
AlfaSenderos.PENDIENTE = { [0] = 1, [1] = 1.3, [2] = 2.5, [3] = 10 }     -- multiplicador por clase de pendiente (abajo)
```
**El costo de un nodo** es `COSTO[clase de suelo] * PENDIENTE[pendiente]`, y el de un paso de `u` a `v` es
`paso * (costo(u) + costo(v)) / 2` con `paso = CEL` (recto) o `CEL * 1,41421356` (diagonal): el de hoy, con la pendiente.
**El grafo de puertas se calcula con exactamente estos números**: el buscador debe leerlos de aquí (no copiarlos), así
los costos de arriba y los de abajo nunca se separan. Los pueblos de la otra facción (`ENEMIGO_EXTRA`) no van en el
grafo (dependen de tu facción): se suman al refinar, o en el grafo de arriba si el buscador quiere (idea: el pedazo que
toca un pueblo enemigo suma a sus pasos).

### 2. Los pedazos finos: v5 **con atributos** (`src/Alfa_Senderos_<X>[_k]/Mapa<m>_<k>.lua`, mismas franjas)
**El primer byte sigue en 5** (así el lector de hoy los sigue leyendo igual mientras el buscador nuevo llega: no se
rompe nada en medio). Igual que la v5 (`tools/senderos_empacar.py`, cabecera) y **al final**, tras las zonas, una
sección nueva que el lector de hoy no lee:

```
marca:       1 byte 0xA6 (166). Si tras las zonas no hay más bytes, o el que sigue no es 0xA6 (el relleno del base64
             da ceros), el pedazo no trae atributos.
atributos:   1 byte «qué se sabe»: bit 0 pendiente, bit 1 interior, bit 2 áreas, bit 3 alturas exactas
             luego, si bit 0 o bit 1: tramos (varint largo, 1 byte valor) que cubren los nodos en el MISMO orden que
             las zonas (primero los de capa 0 en orden de celda —las celdas con el bit 0 de l0—, luego los nodos de más
             en el orden de los registros), hasta contarlos todos. valor: bits 0-1 pendiente (0..3), bit 2 interior
             (piso bajo techo: ahí IsIndoors() es verdadero), bits 3-7 en 0.
             luego, si bit 2: varint nA y nA varints (ids de AreaTable del juego, números); con nA > 1, tramos
             (varint largo, 1 byte índice 0..nA-1) en el mismo orden de nodos. Con nA == 1, todo el pedazo es esa área.
             luego, si bit 3: varint n y n veces (varint: el índice en ese mismo orden de nodos, como diferencia con el
             anterior, empezando en -1; 2 bytes: z + 32768): la ALTURA EXACTA de un nodo de más cuya diferencia con la
             capa 0 no cabe en ±127 yd. En el registro su «altura respecto a la capa 0» quedó cortada a ±127 (formato de
             la 1.5.0): sin esto, la ciudad de Forjaz (z≈503) bajo su montaña (z≈717) se leía a 590 y con la altura
             del PNJ se descartaba. Son 7 895 nodos en el Este, 11 510 en Kalimdor y 179 en Zephras.
```
Leer el bit 3 en el lector de `Senderos.lua` (tras las áreas; `n0` = cuántas celdas tienen nodo de capa 0, `ORDEN_`
= los nodos de más en el orden de los registros, como ya lo usan las zonas):
```lua
if floor(sabe / 8) % 2 == 1 then
	local q = -1
	for _ = 1, varint() do
		q = q + varint()                         -- índice en el orden completo (0 = primer nodo de capa 0)
		local z = sig() + sig() * 256 - 32768
		local k = ORDEN_[q - n0 + 1]             -- (siempre es un nodo de más: q >= n0)
		local v = p.x[k]
		if v then p.x[k] = v % 512 + 512 * (z + 32768) end
	end
end
```
Sin la marca (un pedazo de antes), pendiente 0, interior y área desconocidos. `AlfaSenderos.FORMATO = 6` dice que
los paquetes traen la marca (el número de formato del conjunto, no el primer byte).

**Pendiente** (0..3): de la subida sostenida en ~25 yd alrededor del nodo (el plano por su altura y la de sus vecinos
unidos, promediado con el de ellos), solo en terreno (no en edificios, objetos, agua ni caminos pintados del juego)
y **nunca** cerca de por donde caminan los bots de CMaNGOS (allí se sabe que se pasa). Clase 3 = muy empinada y
sostenida: casi cerrada (cuesta tanto que solo se usa si no hay otra), pero **no se quita** (nunca deja un lugar sin
camino). Los cortes exactos y los
multiplicadores van en «Pendiente: la decisión» (abajo) y en `AlfaSenderos.PENDIENTE`.

**Interior y área**: para que el buscador siga tu piso y lo escoja al empezar: `interior` = el grupo del edificio trae
la bandera «interior» del motor del juego (MOGP 0x2000; la de «exterior» es 0x8 y ningún grupo trae las dos). **Ojo:** en
Forjaz y Entrañas separa la ciudad (interior) de la cima y de las ruinas (terreno, exterior), que es lo que hace falta;
pero en Ventormenta las calles también son grupos «interior» (Mercaderes: grupo 0x2A41; Casco Antiguo: 0x2805). Si en
el juego `IsIndoors()` da falso en esas calles, `interior` **no** es `IsIndoors()`: úsalo como preferencia (los pisos
cuyo `interior` coincide con `IsIndoors()`, y si con eso no queda ninguno de tu zona, todos), no como filtro. Se
confirma en el juego (ver «Qué revisar en el juego»). `área` = el id de AreaTable del piso (la subzona: el
juego da su nombre con `C_Map.GetAreaInfo(id)`, que se compara con `GetSubZoneText()`). Solo números del juego: ningún
texto. La altura de los nodos de celdas con varios pisos sigue como hoy (`AlturaDe`), **con la corrección del bit 3**.
Ojo: en las ciudades el área de casi todo es la de la ciudad (Ventormenta 1519, Forjaz 1537, Entrañas 1497: el nombre de
barrio que da `GetSubZoneText()` en un edificio sale del nombre del grupo, que no es un id de AreaTable); sirve para
distinguir Entrañas (1497) de las Ruinas de Lordaeron (153) o de Tirisfal (85), no un barrio de otro. `interior` es lo
que más ayuda.

### 3. Lo que ya no está: suelos escondidos y lo que no se pisa
Las zonas unidas que no se pueden pisar en el juego **no van en el paquete**: el suelo bajo Ventormenta (la zona de z≈59
que atravesaba casas y canales), el patio cerrado tras las murallas de Lordaeron, cimas sobre una ciudad. Se reconocen en
`tools/` porque ningún PNJ ni objeto de las bases (sin los invisibles del juego) ni punta de elevador está en ellas y
porque comparten celdas con una zona que sí se pisa (son otro piso del mismo lugar). Como no existen,
nunca son salida, llegada ni paso: el buscador no tiene que hacer nada (ni `ESCONDIDAS`).

### 4. El grafo de puertas (HPA\*): `src/Alfa_Senderos_<X>_Puertas/Puertas<m>.lua`
Un paquete a pedido por continente (`AlfaSenderos.PUERTAS[mapa]`, `LoadOnDemand`, 0,5-0,65 MB): con él solo, sin ninguna
franja fina, se busca la forma de la ruta en todo el continente. Llama:
```lua
local S = AlfaSenderos if not (S and S.AgregarPuertas) then return end
S.AgregarPuertas(mapa, { [clave] = "base64", ... }, version)   -- version = 1 (la del grafo)
```
`AlfaSenderos.AgregarPuertas` la define el buscador (como `Agregar`). Cada pedazo, un texto base64 (bytes):

```
1 byte  versión del grafo (1)
varint  G: grupos del pedazo (partes unidas por dentro del pedazo; dos puertas de grupos distintos no se unen dentro)
por grupo:
  varint k: sus puertas
  k veces (en orden de cel*8+capa):
    2 bytes  cel * 8 + capa (little endian): el nodo-puerta de este lado
    1 byte   m: cuántos cruces tiene
    m veces: 1 byte  d + 8 * capa2: el nodo-puerta del otro pedazo está en (R + DR[d], C + DC[d]) capa capa2
             varint  costo del paso × 4 (cuartos de yarda-costo)
  k*(k-1)/2 varint: costo × 4 entre cada par de puertas del grupo (i < j, en orden (1,2),(1,3)..(1,k),(2,3)..(k-1,k)),
                    por el camino más barato SIN SALIR del pedazo (es simétrico: vale para los dos sentidos)
```
- Una puerta es un nodo fino de verdad (`idDe(R, C, capa)`): su lugar es el centro de su celda; el buscador la reconoce
  igual en el grafo de arriba y en el fino. Cada cruce aparece en los dos pedazos (de ida y de vuelta), con el mismo costo.
- Cómo se escogen: los pasos finos entre dos pedazos (también por la esquina, en diagonal) se juntan por (grupo de este
  lado, grupo del otro) y en tramos seguidos a lo largo del borde por el mismo piso (los nodos de cada lado se unen
  entre sí); cada tramo se parte cada 16 celdas (133 yd) y su puerta es el paso de en medio (recto si hay). Así, si en
  el mapa fino hay paso entre dos grupos, en el grafo también: **el grafo tiene camino si y solo si el mapa fino lo
  tiene** (lo revisa la herramienta en todos los pares de zonas).
- Los elevadores son pasos finos (como hoy): ya van dentro.
- El costo de un grupo es el del mapa fino con `COSTO` y `PENDIENTE` (exacto salvo el redondeo a cuartos).
- Para buscar (idea de HPA\*, Botea y otros 2004): (1) de la salida, A\*/Dijkstra fino dentro de su pedazo hasta sus
  puertas (lo mismo de la llegada, hacia atrás); (2) A\* en el grafo de puertas (heurística: yardas octiles × 0,8, el
  costo más bajo: nunca sobreestima); (3) la forma = la cadena de puertas (rectas entre centros de celda); (4) el camino
  fino, pedazo por pedazo entre puertas seguidas (o en ventanas de 2-3 pedazos para que la puerta de en medio no
  quiebre el camino), sin tope: cada pedazo son ≤ 4 096 celdas por piso.
- Salida y llegada en el mismo pedazo: también puede convenir salir y volver a entrar (el grafo lo resuelve si la
  salida y la llegada se agregan como nodos del grafo de arriba).

### 5. Lo que el buscador tiene que hacer con esto (medido en tools/, ver «Qué hice»)
- **La llegada**: buscar en anillos (hasta 6) hasta hallar nodos de una zona que se una con la salida, no quedarse con
  el primer anillo que tenga algo, **cuando** la celda no tiene nodos o los que tiene están lejos (más de `PISO`) de la
  altura del destino; si hay un piso a la altura justa pero en una zona cerrada (Dalaran, tras la Muralla de Cringris),
  es «sin camino» como hasta hoy. En Forjaz los 6 PNJ «sin camino» (5125, 5133, 5152, 5159 Cocina, 5160, 5170) están
  detrás de su mostrador: ese cuartito es una zona de menos de 200 nodos (no va) y en su celda solo queda la montaña de
  arriba (z≈740, otra zona); el piso de la Gran Fundición está a una celda. Con la altura del destino (`z2`, la da el
  equipo 5), descartar los nodos de altura conocida (`AlturaDe`) a más de `PISO`. Con las dos cosas y sin los suelos
  escondidos, en los PNJ de las capitales (VMaNGOS, con su z): Forjaz 0 de 143 en otro piso, Entrañas 0 de 102,
  Orgrimmar 0 de 132, Cima del Trueno 0 de 91, Ventormenta 4 de 141 (celdas de un solo piso).
- **La salida**: con `interior` (bit 1 de «qué se sabe») preferir los pisos cuyo `interior` coincide con `IsIndoors()`
  (en Forjaz y Entrañas, la ciudad y no la cima ni las ruinas), sin dejar la salida sin pisos de tu zona (ver el «Ojo»
  de §2: en las calles de Ventormenta `interior` es 1).
- **Caminatas cortas** (salida y llegada en el mismo pedazo o en vecinos): A\* fino directo; el grafo sirve de 1 km para
  arriba (en 100-400 yd las puertas suman hasta 12 % antes de alisar; de 1 km en adelante 1-4 %).

### 6. Lo que mide la herramienta (para que el buscador lo use en sus pruebas)
`python -I tools/senderos_puertas.py revisar [0|1|2991]` (nuevo): conectividad (el grafo une lo mismo que el fino) y
calidad (HPA\* en Python sobre el grafo + refinado contra A\* fino sin tope en los 900 pares de
`docs/notas-1.5.8/caminos/`): largo / sin tope, cuántos sin camino. El decodificador del formato en Python
(`tools/senderos_leer.py`, nuevo) es el espejo del lector del juego: sirve de referencia para el de Lua.

---

## Pendiente: la decisión (para confirmar en el juego)

**Lo medido** (`tools/senderos_pendiente.py`; Kalimdor): la pendiente sostenida de cada nodo es el plano que mejor pasa
por su altura y la de sus vecinos unidos, promediado con ellos (unas 25 yd): un borde de risco junto a un camino baja,
una ladera entera se queda. En el terreno: mediana 13°, p99 39°, p99,9 44°. En las celdas por donde caminan los bots de
CMaNGOS: p99 37°, p99,9 42°. A lo largo de 389 tramos de bots (su camino por el mapa a pie): lo más empinado sostenido
en 25 yd tiene p95 39° y p99 43°.

**La cresta del Marjal a Tanaris** (`analisis-caso.md`, C4): el camino de Senderos sube como mucho **43° sostenidos en
25 yd** y 38° en 40 yd; en el plano de cada nodo, 43°. Es el p99 de los bots: **por pendiente no se distingue** de
caminos que sí se recorren (el «45-49°» del análisis es de paso a paso entre centros de celda, que salta en un risco).
Con la regla del plan («más de 45° sostenidos se evitan salvo donde pasan los bots») la cresta no cambia; ni la 1.4.6
la evitaba (Polestar_Nav: 4 482 yd por el mismo lado).

**Lo que quedó** (decisión por omisión):
- Clases por pendiente sostenida, solo en terreno (no edificios, objetos, agua ni caminos pintados del juego) y nunca a
  3 celdas (25 yd) o menos de un camino de los bots: **0** < 35° (× 1) · **1** 35-40° (× 1,3, suave) · **2** 40-44°
  (× 2,5, empinada) · **3** ≥ 44° (× 10, muy empinada: casi cerrada). Los multiplicadores van en
  `AlfaSenderos.PENDIENTE`; el grafo de puertas se calcula con ellos.
- **No se cierra nada a ciegas.** Si Toxic confirma en el juego que la cresta (o cualquier paso) no se puede subir:
  `tools/senderos_cierres.json` (nuevo, vacío): `{"mapa": 1, "x": ..., "y": ..., "radio": ..., "razon": "..."}` (yardas
  del mundo; `zmin`/`zmax` opcionales) y `python -I tools/senderos.py empacar 1` (~15 min con el grafo). Los nodos del
  círculo no van (ni en el mapa fino ni en el grafo de puertas).
- **Cómo probarla** (5 min): Theramore, «Llévame» a Dirge Hojágil (Gadgetzan) o `/alfa viaje` hacia Tanaris 52,6 28,1;
  seguir la flecha al sur por la orilla del Marjal hasta la subida (Marjal ~65,5 66,6 hacia el sur). Si llegas a la
  franja de arena sobre las Llanuras Centelleantes, la cresta vale. Si topas con pared o resbalas: anota la coordenada
  del mapa donde topaste (zona y x, y) para el cierre.

## Qué hice

Todo desde el juego instalado (`tools/casc.py`) y lo de la 1.5.0-1.5.7, sin Polestar ni nada de `upstream/` (HPA\* y
lo demás, escritos desde su descripción). Los paquetes se regeneraron con `python -I tools/senderos.py extraer 0 1 2991
--rehacer`, `unir` y `empacar` (la geometría no cambió: mismos nodos, lados y zonas que en la 1.5.7; solo se agregan
datos a cada piso).

### 1. El grafo de puertas (HPA\*) — causa 5 del plan, C1/C2 de `analisis-caminos.md`
- `tools/senderos_leer.py` (nuevo): el lector de los pedazos en Python, espejo del de `Senderos.lua` (lee la v4, la v5 y
  los atributos). El grafo se arma de los pedazos **tal como los lee el juego**, no de la red de `fuentes/`.
- `tools/senderos_puertas.py` (nuevo): fase A por pedazo (grupos de adentro y pasos al de al lado), fase B (las puertas:
  pasos por pareja de grupos, en tramos seguidos por el mismo piso de los dos lados, partidos cada 16 celdas; el del
  medio y recto), fase C (Dijkstra con el costo del juego entre las puertas de cada grupo, sin salir del pedazo), en 14
  procesos. `comprobar()` falla si una zona unida del mapa fino queda partida en el grafo o un cruce no tiene su vuelta.
- Paquetes nuevos `src/Alfa_Senderos_Este_Puertas`, `_Kalimdor_Puertas`, `_Zephras_Puertas` (a pedido, uno por
  continente) y en el índice `AlfaSenderos.PUERTAS`, `FORMATO`, `COSTO`, `PENDIENTE`.

| | Puertas | Nodos-puerta | Pares | Tamaño |
|---|---|---|---|---|
| Reinos del Este | 9 939 | 19 383 | 135 262 | 0,51 MB |
| Kalimdor | 12 645 | 24 700 | 173 641 | 0,65 MB |
| Zephras | 306 | 585 | 3 367 | 0,01 MB |

(El análisis estimaba 305 000-370 000 pares contando todas las puertas de una misma zona; agrupando por lo que se une
**dentro** del pedazo salen menos de la mitad.) Por pedazo: mediana 23 nodos-puerta (máximo 68), el grupo más grande de 44, el
texto más largo de 2,9 KB: leer un pedazo del grafo es barato (para el lector del equipo 2).

### 2. Zonas escondidas — C5 de `analisis-caminos.md` (Ventormenta)
`tools/senderos_escondidas.py` (nuevo). Una zona unida sin ningún PNJ u objeto de VMaNGOS/CMaNGOS (sin los invisibles:
«World Trigger» y compañía, que el juego pone en cualquier lado, también bajo el suelo de Ventormenta) ni punta de
elevador, y con la mitad o más de sus nodos en celdas donde hay un piso de una zona que sí se pisa, no va. Las que están
apartadas (islas, mesetas, quizá cosas de Forever) se quedan.
- Este: 73 zonas, 47 257 nodos. Las grandes: **el suelo bajo Ventormenta** (8 280 nodos, z≈59), el patio cerrado tras
  las murallas de Lordaeron (2 594), un edificio dentro de la sierra entre el Pantano de las Penas y las Tierras
  Devastadas (2 284) y dos en Alterac (2 969, 1 635).
- Kalimdor: 79 zonas, 35 275 nodos: lo de bajo Tanaris en las Cavernas del Tiempo (2 555; cerradas en el clásico) y lo
  de encima de Orgrimmar (1 332).
- Zephras: nada (las bases no traen sus PNJ: no se quita nada a ciegas).

### 3. Pendiente — C4 de `analisis-caso.md`
`tools/senderos_pendiente.py` (nuevo): ver «Pendiente: la decisión». Nodos por clase (1-3): Este 32 810 / 8 084 / 1 620;
Kalimdor 44 277 / 10 290 / 2 006; Zephras 985 / 393 / 136.

### 4. Pisos: interior, área y alturas exactas — causa 6 del plan, C5 de `analisis-caminos.md`
- `tools/senderos_modelos.py`: cada triángulo de un edificio sabe su grupo (sus banderas: «interior» 0x2000 del motor
  del juego —ver el «Ojo» del contrato §2: en las calles de Ventormenta también vale—; y su número). El área sale de la
  tabla del juego WMOAreaTable (FileDataID 1355528, campo 13 = AreaTable) por (edificio, juego de nombres, grupo).
  Caché nueva `wmo2-*.pkl`.
- `tools/senderos_suelo.py` / `senderos_celdas.py`: el atributo viaja con cada sólido hasta su tapa, con cada piso fino y
  por mayoría a cada nodo (`red.pkl`: campos 10 y 11). Los objetos y el terreno toman el área del trozo de 33 yd.
- **Alturas exactas** (bit 3): arreglo de un fallo de la 1.5.0 que nadie había visto (ver el contrato, §2).
- **Forjaz**: los 6 PNJ «sin camino» están en cuartitos detrás del mostrador (zonas de menos de 200 nodos, no van); en su
  celda solo queda la cima de la montaña. A una celda está el piso de la ciudad (comprobado: paso 6 de la prueba). Es la
  regla de la llegada del contrato (§5) para el buscador, más la altura del PNJ (equipo 5).
- **Entrañas**: con la altura del PNJ y las celdas de varios pisos (el piso de abajo, de adentro y de área 1497) el
  buscador escoge el de Entrañas, no las ruinas.

### La prueba que falla primero
`tools/banco/prueba_158_senderos.lua` (de datos: lee los paquetes del dist con su propio lector en Lua, que sirve de
referencia del formato). `python -I tools/falla_antes.py prueba_158_senderos.lua`: **sí falla con HEAD** (pasos 1 a 6:
sin índice nuevo, sin grafo, sin atributos, con el suelo de z≈59). Con lo de ahora pasa (ver abajo).

## Antes y después (medido)

**El grafo de puertas contra el camino fino sin tope** (`python -I tools/senderos_puertas.py revisar 0 1`; los pares de
`docs/notas-1.5.8/caminos/calidad.json`; HPA\* en Python como lo hará el juego: salida y llegada a las puertas de su
pedazo, A\* de puertas, camino fino pedazo por pedazo; **antes de alisar**):

| Reinos del Este | pares | sin camino (los dos) | uno sí y otro no | costo HPA\*/fino mediana · p95 · máx | puertas vistas mediana · p90 | nodos finos (A\* sin tope) mediana |
|---|---|---|---|---|---|---|
| 100-400 yd | 90 | 0 | 0 | 1,010 · 1,108 · 1,202 | 10 · 39 | 633 |
| 400-1000 | 90 | 0 | 0 | 1,013 · 1,043 · 1,086 | 55 · 203 | 3 998 |
| 1000-2000 | 90 | 3 | 0 | 1,014 · 1,033 · 1,076 | 161 · 846 | 15 840 |
| 2000-3500 | 90 | 0 | 0 | 1,018 · 1,043 · 1,059 | 559 · 2 480 | 55 083 |
| 3500-6000 | 90 | 2 | 0 | 1,019 · 1,029 · 1,048 | 1 531 · 3 725 | 163 952 |
| casos | 6 | 0 | 0 | 1,013 · 1,051 · 1,051 | 127 · 316 | 11 312 |

| Kalimdor | pares | sin camino (los dos) | uno sí y otro no | costo HPA\*/fino mediana · p95 · máx | puertas vistas mediana · p90 | nodos finos (A\* sin tope) mediana |
|---|---|---|---|---|---|---|
| 100-400 yd | 90 | 0 | 0 | 1,000 · 1,063 · 1,463 | 6 · 28 | 482 |
| 400-1000 | 90 | 1 | 0 | 1,011 · 1,055 · 1,091 | 44 · 212 | 3 828 |
| 1000-2000 | 90 | 3 | 0 | 1,019 · 1,042 · 1,054 | 177 · 711 | 16 791 |
| 2000-3500 | 90 | 2 | 0 | 1,020 · 1,040 · 1,050 | 536 · 1 100 | 58 603 |
| 3500-6000 | 90 | 10 | 0 | 1,021 · 1,035 · 1,046 | 1 399 · 2 538 | 158 245 |
| casos | 10 | 0 | 0 | 1,020 · 1,031 · 1,031 | 476 · 2 272 | 53 450 |

- **Nunca «uno sí y otro no»**: el grafo une exactamente lo que une el mapa fino (los «sin camino» son pares entre zonas
  que no se tocan: islas, Teldrassil). Desde 1 km el camino por puertas cuesta 1-2 % más que el óptimo (p95 ≤ 4,3 %)
  **antes de alisar**; mirando de 50 a 120 veces menos nodos. En 100-400 yd el p95 llega a 6-11 %: ahí, A\* fino
  directo (contrato §5). Un par del Este sale 0,5 % «más barato» por puertas: el A\* fino de la herramienta para en la
  primera meta y no suma lo que falta de la celda al punto; no es del grafo.
- **Contra los caminos de los bots** (`python -I tools/senderos_revisar.py 0 --comparar --puertas`, nuevo modo: el HPA\*
  en Python sobre los paquetes de src/): 400 de 400 tramos con camino; largo Alfa/bots mediana 0,98, p90 1,12 (sin
  alisar; la 1.5.0 con el buscador del juego y su alisado daba 0,95 / 1,06-1,07). Los más largos salen de Dalaran
  (209, 189), que el mapa a pie deja cerrada por su cúpula. Kalimdor: 400 de 400, mediana 0,97, p90 1,11; el peor,
  junto a La Masacre (−3730, 934 → −3520, 1078: 2 378 yd contra 373), es un corte de la 1.5.0 que sigue igual con los
  datos de antes (`senderos_revisar.py 1` lo lista: −3800, 1200).
- En Lua (paso 3 de la prueba, A\* con lista abierta simple): Theramore → Dirge 891 puertas vistas, Marjal 65,5 66,6 →
  Dirge 505, Ventormenta → Villanorte 159.

**El camino óptimo con los datos de antes (1.5.7) y los de ahora** (mismos pares; A\* fino sin tope con el costo de
cada uno; `senderos_antes_despues.py` en el scratchpad): en Kalimdor y en las caminatas de 1 km o más del Este,
**igual** (mediana 1,000, máximo 1,01: la pendiente casi no mueve las rutas, que ya iban por caminos y por terreno
suave). En 100-1000 yd del Este, 31 de 180 pares se alargan 15-60 %: **todos de Ventormenta** (Stephen Ryback 5482,
Allison 6740, 1294, 1316...): antes cortaban por el suelo escondido bajo la ciudad, ahora van por las calles. La cresta
del Marjal sigue igual (ver «Pendiente: la decisión»).

**Capitales** (PNJ con servicio de VMaNGOS con su z; buscador en Python con las reglas del contrato §5 —llegada en
anillos por tu zona y descartando las alturas lejanas a la del PNJ—; `senderos_capitales.py`):

| | 1.5.7 (análisis, buscador de entonces, sin z) | 1.5.7 con las reglas de §5 | 1.5.8 con las reglas de §5 |
|---|---|---|---|
| Ventormenta, por el suelo escondido | 98 de 122 desde adentro | 0-1 de 141 | **0 de 141** (el suelo ya no está) |
| Forjaz, sin camino | 6 de 106 | 1 de 143 (5161: su piso leído a z 590, cortado) | **0 de 143** |
| Entrañas, en las ruinas | 12-17 de 89 | 0 de 102 | **0 de 102** |

(Que con las reglas de §5 los datos de antes ya den casi lo mismo dice que lo de las ciudades es mitad datos —el suelo
escondido, las alturas cortadas— y mitad buscador —la llegada—: las dos cosas van juntas.)

**Banco** (`dist158-senderos`, con el `motor/` del árbol de hoy, el buscador y el seguidor de los equipos 2 y 3 a medias;
`python -I tools/prueba.py`): pasan `prueba_158_senderos` (7 pasos), y de las de aceptación `prueba_158_ciudades`
(equipos 1, 2 y 5), `prueba_158_caso_toxic` (el /reload en el Marjal), `prueba_158_montado`, `prueba_158_buscador` y
`prueba_158_planificador`. Fallan, por cosas del seguidor o del banco (no de los datos): `prueba_158_desvio` y
`prueba_158_seguidor` (tiempos de volver al camino), `prueba_158_barco` (1 de 30 muestras del minimapa) y
`prueba_158_cima` (el tope de 2 × la recta, ver «Para el coordinador»).

**Tamaños** (texto de los pedazos, sin contar la cabecera): Este 4,46 MB (1.5.7: 4,66; 1.5.4: 4,50), Kalimdor 5,51 MB
(1.5.7: 5,56; 1.5.4: 5,37), Zephras 0,197 MB (1.5.7: 0,184; 1.5.4: 0,177). Los atributos suman 0,33 / 0,37 / 0,01 MB y
quitar las zonas escondidas resta más de eso en el Este. Más el grafo: 0,51 + 0,65 + 0,01 MB (a pedido).

## Lo que no se pudo / lo que queda
- **La cresta del Marjal**: por pendiente no se separa de lo que caminan los bots; queda para probarla en el juego (ver
  «Pendiente: la decisión»). Si no se pasa, un cierre en `tools/senderos_cierres.json`.
- **El barrio** (Distrito de Mercaderes, Gran Fundición...) no es un id de AreaTable: el área de los pisos de una ciudad
  es la de la ciudad. Para escoger tu piso al empezar sirve `interior` (con el «Ojo» del §2); el barrio no.
- **Caídas de un solo sentido** (bajar de un risco que no se sube) y **pasos en puertas/cuevas** siguen sin modelar
  (`analisis-anterior.md` M11): el grafo es simétrico.
- **Ventormenta, 4 de 141 PNJ** quedan en celdas de un solo piso que no es el suyo (sin altura de celdas de un piso, el
  buscador no los distingue). Guardar la altura de todos los nodos (1 byte por nodo, 2,7 y 3,5 millones de nodos)
  casi doblaría los paquetes finos: no se hizo.

## Para el coordinador
- **Equipo 2 (buscador)**: ya lee el formato (`Puertas.lua`, `Senderos.lua` con la marca 0xA6). Falta que lea el **bit 3
  (alturas exactas)**, que se agregó al final después del primer contrato (al probar Forjaz): sin él, la ciudad de
  Forjaz se lee a z 590 y con la altura del PNJ se descarta. Y la regla de la llegada del §5 (anillos hasta un nodo de
  tu zona): es lo que arregla los 6 PNJ de Forjaz.
- **Guías** (`tools/guias_caminos.json`): el terreno de Senderos cambió (zonas escondidas, pendiente): `tools/guias.py`
  avisa «el terreno de Senderos cambió». Volver a medir con `.venv/Scripts/python -I tools/guias_caminos.py` cuando el
  buscador nuevo esté, y regenerar las guías.
- `tools/banco/prueba_155_senderos.lua` paso 7 (lo que pesan los paquetes): Zephras sube a 13 % sobre la 1.5.4 (los
  atributos; ahí no hay zonas escondidas que quitar). Toque fino con nota.
- `tools/senderos.py empacar` ahora borra las franjas viejas **después** de calcular las nuevas (antes, unos minutos sin
  paquete de Kalimdor para quien corría el banco a la vez).
- **La regla de la llegada (§5) contra las pruebas viejas**: con el buscador a medias del equipo 2, `prueba_152_senderos`
  (paso 2, la Muralla de Cringris) y `prueba_155_senderos` (pasos 3 y 4, Dalaran y la Muralla) esperan «sinCamino» y ahora
  hay camino **hasta el borde**: la llegada busca en anillos un nodo de tu zona. No son los datos: la llegada cae en las
  mismas zonas cerradas que en la 1.5.7 (Dalaran {1, 29} con el piso de adentro aparte; la Muralla {25, 54}, ninguna la
  de la salida). Propuesta (ya en §5): expandir anillos solo cuando la celda no tiene nodos o los que tiene están lejos
  de la altura del destino; un piso a la altura justa en una zona cerrada sigue siendo «sin camino». Lo decide el
  equipo 2 (y quién cambia esas pruebas).
- `prueba_158_cima` (Cima del Trueno → Campamento Mojache, tope 2 × la recta): el óptimo del mapa a pie **sin tope**,
  con los datos de antes y de ahora, mide 7 671 yd = **2,38 ×** la recta de 3 227: ningún buscador cumple ese tope (es
  del banco, equipo 7).
- Con el `motor/` de hoy también fallan `prueba_150_senderos` (la red de antes y la espera al entrar: cambios del
  equipo 2/3) y `prueba_157_navegacion` paso 6 (leer un pedazo deja 128 KB, tope 108): el lector nuevo del equipo 2 arma
  también los atributos de cada pedazo (dos textos y unas tablas más); con el lector de la 1.5.7 no se leen. O se
  leen a pedido (solo la pendiente al buscar; interior y área al escoger el piso) o se sube ese tope.
- `python -I tools/legal.py --huellas` (corrido tras regenerar) anotó también lo que otros equipos tenían a medias en
  ese momento (`src/Alfa_Datos/Indices.lua`, `ObjetosMundo.lua`, `Pnj.lua`; `src/Alfa_Viajes/Andar.lua`, `Nodos.lua`,
  `Vuelos.lua`): quien los regenere después debe volver a correrlo.
- **`python -I tools/prueba.py` con `dist158-senderos`** (840 s): «con problemas», nada de los datos. Pasan
  `prueba_158_senderos`, `_ciudades`, `_caso_toxic`, `_montado`, `_buscador`, `_planificador`, `_destinos`,
  `_bordes`, `_guardado`; IDIOMAS, DATOS, MAPAS, GUIAS (solo el aviso de arriba), POLESTAR 0, PARECIDO 0. Fallan: lo del
  buscador/seguidor a medias (`prueba_150/151/152/155_senderos` y navegación, `prueba_155_flecha` 17, `prueba_149_eta`,
  `prueba_157_navegacion` paso 6, `prueba_158_desvio/seguidor/barco/cima`), las notas de versión y «Lo nuevo» de la
  1.5.8 (coordinador), `prueba_150_carga` (entrar asignó 67 MB, tope 56), `prueba_150_mapa` (122 casillas sin mosaico:
  bordes), `prueba_150_motor_guias` (0,655 ms) y `prueba_156_datos` (103 cuadros). **Serie 1.5.0, escenario 9**:
  «cargó lo que es a pedido: Alfa_Senderos_Kalimdor_Puertas (tras entrar)» y «al entrar cargaron 3 franjas»: es el
  buscador del equipo 2 cargando el grafo y franjas al entrar; el grafo es a pedido a propósito (0,65 MB): que lo cargue
  al primer pedido de un camino largo, en su cuadro, o la serie lo acepta.
- `prueba.py` dice «docs/MAPA.md atrasado»: los archivos nuevos de `tools/` (de este equipo y de otros) entran con
  `python -I tools/mapa.py` al cerrar la versión (lo dejo al coordinador: es un documento de todos).
- El build de `dist158-senderos` da 2 avisos LEGAL que no son de este equipo (`src/Alfa_Mundo/CostaDatos.lua` nombra
  TerrainWorldMap; `CREDITOS.md` desactualizado).

## Qué revisar en el juego
1. Ventormenta, Distrito de Mercaderes → Stephen Ryback (Cocina): la flecha y la línea van por las calles, no en línea
   recta a través de casas y canales.
2. Forjaz, puerta → Daryl Riknussun (Cocina): llega al mostrador de la Gran Fundición (no «sin camino»).
3. Entrañas, Rémol o el elevador → Eunice Burch (Cocina): termina abajo, junto a ella, no en las ruinas.
4. La cresta del Marjal (ver «Pendiente: la decisión»).
5. Una caminata larga (Theramore → Gadgetzan, Encrucijada → Gadgetzan): la forma de la ruta sale en menos de 1 s y va
   por el Gran Elevador o la cresta, nunca por Desolace.
6. (para sumar a `pruebas-juego.md`, recorridos 4-6) `/run print(IsIndoors())` en la calle del Distrito de Mercaderes y en la del Casco Antiguo (Ventormenta), en la Gran
   Fundición (Forjaz) y abajo en Entrañas: si en las calles de Ventormenta da `false`, el atributo `interior` (bandera
   del motor) no es `IsIndoors()` y el buscador lo usa solo como preferencia (contrato, §2).

## CHANGELOG
- ES: «El mapa a pie sabe ahora por dónde se pasa de un pedazo a otro: la forma de una caminata larga sale al instante,
  sin vueltas de medio continente.» · «Ya no hay suelo escondido bajo Ventormenta (ni en otros lugares que no se
  pisan): la flecha no te mete a través de casas y canales.» · «Las laderas muy empinadas cuentan como más largas: la
  flecha prefiere rodearlas si hay por dónde.» · «Cada piso de las ciudades sabe si es de adentro y a qué zona
  pertenece: en Forjaz y Entrañas la flecha te lleva al piso de quien buscas.»
- EN: "The walking map now knows where one map tile connects to the next: the shape of a long walk shows up instantly,
  with no detours across half a continent." · "No more hidden ground under Stormwind (or other places you can't walk):
  the arrow no longer leads you through houses and canals." · "Very steep slopes count as longer: the arrow prefers to
  go around them when it can." · "Every city floor knows whether it is indoors and which zone it belongs to: in
  Ironforge and the Undercity the arrow takes you to the right floor."
