# 1.6.2 — Los rodeos de la flecha (09/12/2026)

## Problema (fórmula)
- **Proceso:** la flecha pide un camino a pie (Senderos) hasta el destino de la guía, con su altura cuando Alfa la sabe.
- **Síntoma:** 448 destinos con un rodeo «a la misma altura» (más de 3 veces la recta y más de 150 yd de más) en
  `fuentes/senderos/<0|1>/rodeos.json` (KPI de la 1.6.1).
- **Hipótesis de la 1.6.1:** pasos que el mapa a pie no conoce (huecos de la extracción).

## Lo que se midió (H)
Herramienta nueva de diagnóstico: se recorre la recta entre el punto de salida y el destino celda por celda y se
anota dónde se corta y por qué (scripts de una vez, fuera del repo).

| Por qué se corta la recta (445 rodeos) | Cuántos |
|---|---|
| Otro piso u objeto enfrente (casas, cercas, empalizadas, techos) | 158 |
| Escalón (de 2 a 8 yd) | 99 |
| Celda sin suelo (pared, roca) | 45 |
| Suelo a la misma altura pero suelto (islas de 1 a 159 nodos que no se unen con nada) | 62 |
| Misma altura sin lado entre celdas | 76 |
| La recta sí se camina (el rodeo sale del costo del agua) | 5 |

- Al dibujar los mayores sobre el minimapa del juego, se ven: el canal de Ventormenta (se sale solo por escaleras),
  Bahía del Botín (se entra por el túnel), Dalaran (la cúpula), las murallas de Stromgarde y crestas de roca en Mulgore.
- **De dónde se sale:** 83 rodeos empiezan nadando en un canal y 131 encima de un objeto. La medida toma el peor punto a
  40–160 yd, así que cuenta lugares de donde casi nadie sale.

**Interpretación (I):** los rodeos a la misma altura son, casi todos, paredes de verdad. Para tocar el mapa a pie no hay
evidencia. El KPI de rodeos no mide lo que sufre el jugador, y se cambia por el de abajo (Mapa ≠ Territorio).

## Lo que sí estaba mal: el piso de llegada
Con la misma herramienta, en los destinos con «piso equivocado» (el nodo de llegada a más de 8 yd de la altura):
- **Causa (H):** el paquete del juego solo guarda la altura de las celdas con más de un piso. Una celda de un solo piso es
  «terreno» de altura desconocida. Con la altura del destino, `Se.Cercanos` paraba en el primer anillo con terreno. Si lo
  tuyo estaba en una mina o una cueva y el piso de abajo quedaba a 1–2 celdas, ganaba el cerro de encima.
- **Arreglo, cuarto intento (los tres primeros, medidos y descartados):**

  | Regla | Destinos que cambian | Arreglados | Empeorados | Mismo piso, llegada >10 yd más lejos |
  |---|---|---|---|---|
  | 1. El terreno espera 2 anillos a un piso a 15 yd | — | 46 | 18 | — |
  | 2. Igual, pero el piso a 8 yd | 2 809 | 50 | 9 | **558** (rompe la meseta de `prueba_155_senderos`) |
  | 3. Solo si el piso tiene otro encima, a más de 15 yd | 432 | 35 | 6 | 225 |
  | 4. Y ese de encima es terreno (no puente, techo ni árbol), 2 anillos | 154 | 22 | 0 | 79 |
  | **5. Igual, 1 anillo (la que queda)** | **106** | **21** | **0** | **13** |

  `Se.TERRENO_ESPERA = 1`: pasado el terreno, un anillo más; gana un piso a 8 yd del destino (`PISO`) con techo, es
  decir, otro piso de su celda que sea de terreno y esté más de 15 yd encima (el cerro sobre la mina). La meseta de
  Kalimdor no cambia: sus pisos conocidos tienen el otro piso abajo, al pie del risco (Inversión: lo que ya estaba bien
  no se rompe).
- **Segundo orden:** Forjaz ya lo resolvía la «otra llegada» del buscador. Con la misma escena, la 1.6.1 llega a 15 yd o
  menos del PNJ en 99 de 106 y ahora en 101. `prueba_158_ciudades` y `prueba_155_senderos` pasan.

### KPI: llegadas a otro piso, con la altura de Alfa conocida
| | Antes (1.6.1) | Ahora |
|---|---|---|
| A otro piso que se une con el resto (la flecha te lleva ahí) | 156 | 149 |
| A otro piso de una zona aparte (el buscador lo rescataba, con una búsqueda de más) | 21 | 11 |

Lo que se arregló son vetas y hierbas en minas y cuevas: antes la flecha llevaba al cerro, de 30 a 68 yd arriba, o decía
«sin camino». La mejora es chica y segura. Lo grande que queda no es del buscador (abajo).

Prueba: `tools/banco/prueba_162_pisos.lua`. Falla con la 1.6.1 en los 4 casos («sin camino» o el cerro); pasa ahora.

## La altura de los datos de Alfa
- **H:** de 6 417 destinos con altura, en 43 la de Alfa no era la del lugar (de 9 a 76 yd).
- **Causa (H, VMaNGOS):** no eran datos malos. Dos apariciones de lo mismo a 10–25 yd en el mapa, una en la mina y otra
  en el cerro de encima, se juntaban en un solo lugar (`grupos()` en `tools/datos.py` solo mira x, y). Ese lugar llevaba
  una sola altura, la del punto más cercano al centro, y a la otra le tocaba la que no era.
- **Arreglo:** `grupos(puntos, piso)`: con `piso_de(zs)`, un punto solo se junta con un grupo del mismo piso. Son del
  mismo piso los dos sobre el terreno, o los dos fuera a `ALTURA_GRUPO = 15` yd o menos. Lo usan `lugares()` y la zona
  de cada misión (las dos ven los mismos grupos).
- **Segundo orden:** el paquete crece 3 467 lugares (+62 KB, 4 %: `Pnj.lua` 857→895 KB, `ObjetosMundo.lua`
  758→782 KB). Los lugares con altura pasan de 22 043 a 24 869 porque un grupo de un solo piso ya puede llevarla.

| | Antes | Ahora |
|---|---|---|
| Destinos con la altura de Alfa | 6 417 | 7 547 |
| Con la altura de Alfa a más de 8 yd de la de verdad | 43 | 22 |
| Con altura y llegada a otro piso | 160 (2,5 %) | 154 (2,0 %) |

Los 22 que quedan son parejas a 10–15 yd de altura. Caben en el margen con el que la flecha escoge el piso
(`PISO_LLEGADA = 15`), así que no se parten más.

Prueba: paso 3 de `prueba_162_pisos.lua` (tres parejas de vetas, mina y cerro). Falla con la 1.6.1: «z 178, Alfa 102».

Al rearmar: `tools/niveles.py` (NivelesDatos.lua sale de los lugares) y `legal.py --huellas`. Los caminos cambian un poco y
el orco de `serie150_primeros` camina 7 s menos: el paso 5 buscaba la tarjeta de nivel 2 en pantalla, y la tarjeta
(8 s) sale al subir, en medio del paso 4. Ahora vale también si ya salió (`encima`). Sin relación: el juego instalado trae
4 encuentros nuevos (3758–3761) que `datos.py` escribe en `Mazmorras.lua`; se dejaron fuera de este cambio.

## El Valle de Pruebas: la guía escogía la meseta
- **H:** el orco de `prueba_159_recorrido` caminaba ~400 yd para metas a 50–80 yd en recta (3 «largos»: Gornek y
  Galgar). El mapa a pie estaba bien: del llano a Gornek son 58 yd; las 400 yd son subir a la meseta que tapa la guarida.
- **Causa (datos de CMaNGOS/VMaNGOS):** los Escórpidos obreros (3124) viven casi todos sobre la meseta (z 73–77), y las
  Manzanas de cactus (171938) más cercanas a Galgar en recta también (z 77, 56 yd); hay otras en el llano (z 37, 67 yd).
  Dos errores:
  1. La guía escoge en recta: «matar» usa el más cercano (`cercano`) y «juntar» `elegir(..., enRecta)`. Ni
     `N.Viaje.Estimar` sabe de pisos. Mandaba a la meseta.
  2. El lugar de los escórpidos sobre la guarida es un grupo de 25 yd. En un continente solo llevaban altura los de
     15 yd o menos, y sin altura la flecha llegaba al piso de la guarida, debajo de ellos.
- **Arreglo, datos (`tools/datos.py`, `lugares()`):** un grupo de un solo piso fuera del terreno lleva su altura con
  cualquier radio (`grupos(..., con_piso=True)`; desde la parte anterior ya no junta pisos). Y un lugar sobre el
  terreno lleva la suya si otro de lo mismo a 150 yd o menos está a más de 25 yd de altura (`DESNIVEL`,
  `DESNIVEL_YD`): el llano y la meseta. Con altura en todos serían +157 KB; así son +32 KB (2 %): `Pnj.lua` 912 KB,
  `ObjetosMundo.lua` 797 KB. Lugares de continente con altura: PNJ 6 104→11 165, objetos 11 138→15 600.
- **Arreglo, guía (`src/Alfa_Rutas/MotorPasos.lua`, `subida`):** al escoger entre varios lugares, la diferencia de
  altura con la tuya cuesta (diferencia − 8 yd) × 6 yd. Tu altura: la del lugar de la meta junto al que estás (a 25 yd),
  la de la última así a 300 yd o menos, y si no hay, la del mapa a pie (`N.Viaje.MiAltura`, nueva en `Piso.lua`).
  Para «juntar», sin tu altura, la de quien recibe la misión (el ancla). Un lugar sin altura no cobra nada.
  - Con el mapa a pie primero, el caminante del banco (camina en recta) se subía a una roca junto a los jabalíes
    (z 65) y la meta iba y venía entre el llano y la meseta. Por eso mandan los datos de la meta.
- **Resultado (`prueba_159_recorrido`, orco, 40 metas):** largos 3 → 0; 7 214 → 6 665 yd caminadas; sin «no llega»
  ni «brinca». Escórpidos en (-679, -4130) z 36 y manzanas en (-556, -4289) z 37, en el llano.
- **Segundo orden:** destinos con altura (`senderos_medir.py llegadas`) 7 547 → 7 551; con llegada a otro piso
  154 → 161 (los lugares que cambiaron de centro mueven la cuenta; la diferencia es ruido).
- **Prueba:** pasos 4 y 5 de `prueba_162_pisos.lua`. Fallan con el código anterior: «escórpidos sobre la guarida:
  Alfa nil (z 74)» y «escoge la meseta (-520, -4185)».
- **Lo que no cubre:** lo exacto sería escoger por el camino a pie de verdad (buscar caminos a varios candidatos);
  aquí se usa la altura, que es barata. Un lugar sobre el terreno sin otro cerca a otra altura no lleva altura y no
  cobra subida.

## Las cuevas: la flecha avisa y lleva a la entrada (tras jugarla)
- **Comentario de Toxic:** «en misiones de cavernas me manda rutas que luego son montañas; voy por arriba y eran
  montañas con cuevas. Que me avise y que sea más preciso».
- **H:** el camino de Senderos ya llegaba al piso de la mina (paso 1 de `prueba_162_pisos`), pero nada decía que el
  destino estaba bajo tierra. En los tres casos de prueba la boca de la mina queda de 78 a 280 yd por el camino,
  y en uno (Páramos de Poniente) estás a 80 yd en recta de la veta, encima del cerro: la flecha te manda a dar la vuelta
  y parece un error. Ver la recta en el minimapa invita a subir el cerro.
- **Arreglo:**
  - `Se.BajoTierra(mapa, R, C, capa)`: otro piso de la celda, de terreno (no puente, techo ni árbol), a más de 15 yd
    encima. Es la misma regla que el arreglo del piso de llegada.
  - `Se.Puntos` anota en el camino su cueva (`V.CuevaDe(pts)` → `{ x, y, yardas, dentro }`): el primer nodo del tramo
    final que va bajo tierra o por dentro (la boca). `V.CaminoDesde` pasa la anotación a su copia.
  - La flecha (`Arrow.Cueva`, Arrow.lua): bajo la meta, «En una cueva: la flecha va a la entrada»; ya dentro (tu piso va
    bajo tierra o por dentro, revisado cada segundo), «Ya en la cueva: sigue la flecha». Un aviso, una vez por destino,
    con las yardas hasta la entrada. En las capitales (Forjaz, Entrañas) no se habla de cuevas.
- **Segundo orden:** Arrow.lua estaba en el tope de 200 locales de Lua; lo nuevo va en la tabla `Arrow.Cueva`.
- **Prueba:** `tools/banco/prueba_162_cuevas.lua` (falla con la versión de antes: no había `V.CuevaDe`).
- **No cubre:** un destino sin altura (lo aprendido de Forever, lo que no trae `alt` en los datos) puede seguir
  cayendo arriba del cerro; ahí no hay camino que acabe bajo tierra y no se avisa.

## Pendiente
- Los pisos equivocados que quedan. De los 315 pisos equivocados de la 1.5.10 (con y sin altura): 80
  sin piso a esa altura en el mapa (como el puente de MacKreel, 2696), 138 con el piso en una isla suelta y 97 con el piso
  en la red pero mal elegido (lo que arregla esta versión).
- En el juego: caminar a una veta dentro de una mina con «Llévame» de Recolección.
- En el juego, con el orco: «Picadura de escórpido» (789) y «Sorpresa de manzana de cactus» (4402) deben mandar al
  llano, no a la meseta de la guarida.
