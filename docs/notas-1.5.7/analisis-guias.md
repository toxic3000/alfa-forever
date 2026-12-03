# 1.5.7 — Análisis: idea D, «planificar las guías por pueblos con caminos reales»

Área «guias». Solo análisis: no toqué `src/`, `motor/` ni `tools/`. Todo lo medido corre el planificador de
`tools/guias.py` **en memoria** (no escribe guías en `src/`) y el buscador de la flecha (`motor/Alfa/Viaje/Senderos.lua`
con los paquetes `src/Alfa_Senderos_*`) en lupa. Scripts y salidas en `docs/notas-1.5.7/guias/`.

## 1. Resumen

1. **El plan se queda 10 % corto y la caminata es 1,41-1,47 veces la recta, no 1,28.** Hoy las guías dicen 148-154 h
   de 1 a 60; caminando lo que hace caminar la flecha son **161-171 h** (+14 a +18 h por ruta) y el viaje es el
   **36-42 %** del tiempo (no 30-36 %). La cifra de la 1.5.6 (1,28: 400 caminatas de 1-40, sin las «lejos», el 12 %) dejaba fuera justo las peores y el 41-60 (1,42-1,67).
2. **Dónde se pierde:** rodeos normales de camino (51 % del tiempo de más), **rodeos grandes** de 2× o más (36 %:
   montañas, riscos e islas — 26 a 48 caminatas así por ruta, 3,1-6,6 h) y **barcos, zepelín y tranvía del mismo
   continente** que el planificador no conoce (13 %). Además 98-137 vueltas por ruta a un pueblo que ya dejaste: 8,6-16,3 h
   de viaje de verdad, la mitad para entregar.
3. **Lo que cabe en una versión (D1, tamaño M):** que `guias.py` mida con el costo de caminar de verdad (una red de
   «puntos de paso» medida una vez con Senderos), con los transportes del mismo continente y «a mano» en segundos de
   verdad. Medido: **−4,8 h de 1 a 60** (165,0 → 160,2 h contadas con Senderos), **−82 % de rodeos grandes** (38 → 7 por
   ruta), −13 % de caminata, −18 % del viaje de las vueltas, y el plan queda a menos de 1 % de lo real. `--revisar`: 0 problemas.
4. **Lo que no cabe (D2, tamaño L):** reordenar por pueblos de verdad (un recorrido por tramo con previas). Dos reglas
   sencillas de «agrupar / no volver» se probaron y no sirven (una empeora +6,9 h, la otra no cambia nada).
5. **Recomiendo hacer D1 en esta versión**, con la variante prudente (la agresiva gana −8,9 h pero salta las Tierras
   de la Peste para cazar en Silithus y rompe el tope de caza de `--revisar` en 3 rutas). D2 para la 1.5.8 o después.

## 2. Cómo medí

| Qué | Script (en `docs/notas-1.5.7/guias/`) | Cómo se corre |
|---|---|---|
| Cada caminata que cuenta el plan (al muelle, al grifo, desde donde te deja y la directa) y cada viaje, por raza | `tramos_pie.py` (copia anotada de `Jugador.ir`: mismas horas que el plan, 150,7 h del humano) | `python -I tramos_pie.py` (20 s) |
| Esas caminatas con el buscador de la flecha (Senderos), sin el tope de nodos del juego | `medir_caminos.py` (en memoria sube `TOPE`, `MS` y `POR_CUADRO` y hace avanzar `P.Ahora` para no reusar fallos) | `.venv/Scripts/python -I medir_caminos.py 60 12` (4 793 caminatas, ~6 min) → `caminos_pie.json` |
| Tabla por raza y tramo, peores caminatas, vueltas | `idas.py tabla\|peores\|vueltas` | → `salida_tabla.txt`, `salida_peores.txt` |
| En qué se va el tiempo de más | `perdidas.py` | → `salida_perdidas.txt` |
| La red de puntos de paso (lo que propongo para `guias.py`) | `pueblos.py puntos` y `pueblos.py lados` | 1 088 puntos, 5 703 uniones medidas con Senderos en 393 s con 4 procesos → `pueblos.json` |
| El costo de caminar para el planificador (Python puro) | `oraculo.py`; su error contra Senderos: `validar_oraculo.py` | suma 1,005 de Senderos; mediana 0,99, p10 0,86, p90 1,19 → `salida_validar_oraculo.txt` |
| Variantes del planificador, **todas contadas con el camino de verdad** | `experimento157.py <variante>` (`+rev` escribe las guías en el scratchpad y corre `guias.revisar`) | ~30 s por variante → `exp_*.txt`, `salida_comparar.txt` |
| Recuento de las variantes con Senderos (no con el oráculo) | `contar_senderos.py` | → `salida_senderos.txt` |

Los JSON grandes (`tramos_pie.json`, `exp_*.json`) no se dejan en `docs/`: se rehacen con `tramos_pie.py` y
`experimento157.py`. Senderos es una medida buena de «lo que se camina»: contra los caminos de los bots de CMaNGOS sale
mediana 0,95 y p90 1,06 (`docs/notas-1.5.0/senderos.md`). Velocidad a pie 7 yd/s (la de Toxic medida en su WTF:
`alfaViaje.velocidad.pie = 7`); montado 11,2 desde el 40 (el supuesto del plan).

**Base:** el planificador de hoy reproduce exacto las guías publicadas (huella `7c0787e8973bcd4f` = `tools/guias_resumen.json`);
la variante «recta» (elige como hoy, cuenta de verdad) da guías 100 % iguales a las de `src/`.

## 3. Hoy, medido (pregunta 1)

**Por raza** (plan de hoy contra la caminata medida con Senderos; `salida_tabla.txt`):

| Ruta | Horas plan | Horas reales | Viaje plan → real | Caminata recta → real | Camino/recta |
|---|---|---|---|---|---|
| Humano | 150,7 | **168,4** | 36 % → 42 % | 42,5 → 60,3 h | 1,43 |
| Enano / gnomo | 153,8 | **170,3** | 33 % → 40 % | 40,4 → 56,9 h | 1,41 |
| Elfo de la noche | 149,8 | **166,6** | 34 % → 41 % | 40,9 → 57,8 h | 1,43 |
| Skyborne (A) | 150,6 | **168,6** | 36 % → 42 % | 42,5 → 60,5 h | 1,43 |
| Orco / trol | 147,7 | **161,6** | 31 % → 37 % | 36,8 → 50,7 h | 1,41 |
| Tauren | 147,8 | **163,2** | 30 % → 37 % | 35,0 → 50,4 h | 1,47 |
| No-muerto | 149,2 | **163,0** | 30 % → 36 % | 35,5 → 49,3 h | 1,42 |
| Skyborne (H) | 147,6 | **161,7** | 31 % → 37 % | 36,9 → 50,9 h | 1,41 |

**Por tramo** (media de las 8 rutas): el tiempo de más crece con el nivel.

| Tramo | Horas plan | Viaje (plan) | Caminata recta → real | De más | Camino/recta |
|---|---|---|---|---|---|
| 1-10 | 3,7 | 36 % | 1,3 → 1,6 h | +0,3 h | 1,13-1,31 |
| 11-20 | 11,7 | 53 % | 5,2 → 6,9 h | +1,7 h | 1,26-1,44 |
| 21-30 | 20,2 | 48 % | 8,0 → 11,2 h | +3,3 h | 1,30-1,52 |
| 31-40 | 29,0 | 45 % | 10,3 → 13,5 h | +3,2 h | 1,23-1,36 |
| 41-50 | 35,7 | 25 % | 6,3 → 9,4 h | +3,1 h | 1,42-1,63 |
| 51-60 | 49,4 | 20 % | 7,8 → 12,1 h | +4,3 h | 1,49-1,67 |

**Dónde se pierde más** (`salida_perdidas.txt`, `salida_peores.txt`; 10 763 caminatas de 60 yd o más):

- Camino/recta: mediana 1,15, p75 1,38, p90 1,84, p99 5,33. Las de **2× o más son el 8 % de las caminatas y el 43 % del
  tiempo de más**; las de 3× o más, el 3 % y el 24 %.
- Reparto de las 16,9 h de más por ruta: rodeo normal (1,1-2×) **8,6 h (51 %)**; **rodeo grande (≥ 2×) 6,0 h (36 %)**;
  transporte del mismo continente que el plan no usa **2,2 h (13 %)**; ir al muelle a pie sin grifo 0,2 h (1 %).
- **Cruces de montaña, riscos e islas** (las peores, con su nivel):
  - Los Humedales: Menethil ↔ las afueras de Forjaz, ~970 yd en recta por encima de la montaña y **7 500 yd** de camino (+15 min cada vez; 3,8 veces por ruta de media, todas en la Alianza: ~7-8 en cada una, niveles 18-32).
  - Feralas (isla de Feathermoon) → Silithus: 2 958 → 16 913 yd (+20,8 min, tauren y no-muerto 57-59).
  - Frondavil ↔ Costa Oscura (los riscos): 636 → 11 678 yd (18×, +16,4 min, elfo y Skyborne 57).
  - Cuna del Invierno → Azshara: 1 378 → 13 069 yd (+17,4 min, enano 55).
  - Zonas con más tiempo de más por ruta: Forjaz 0,97 h (0,74 de rodeos grandes), Tuercespina 0,88, Los Humedales 0,77
    (0,53), Las Mil Agujas 0,75, Vallefresno 0,75, Sierra Espolón 0,72, Feralas 0,70, Frondavil 0,68, Cuna del Invierno
    0,64, Azshara 0,53 (0,46).
- **Transportes del mismo continente que el planificador ignora** (`_barco` solo cruza de continente): tranvía
  Ventormenta–Forjaz (176080), zepelín Entrañas–Grom'gol (176495), Rut'theran–Auberdine (176244), transbordador de
  Feathermoon (177233), Menethil–Costasur (111671). Ejemplos: humano 28 camina de Dun Morogh a Ventormenta (3 394 yd en
  recta, 11 311 de camino, +18,9 min); Skyborne de la Horda 22 camina de Entrañas a Grom'gol (11 933 → 19 801 yd, 47 min;
  en zepelín ~5 min); el elfo «camina» de Teldrassil a Costa Oscura por el mar (Senderos: «sin camino»). **La flecha del
  juego sí los usa** (`motor/Alfa/Viaje/Ruta.lua:105-114`): el plan y la flecha no dicen lo mismo.
- **Ir y volver** (`idas.py vueltas`, con el tiempo de verdad): 98-137 llegadas por ruta a un pueblo (600 yd) que ya
  dejaste en el mismo tramo, estando a más de 1 500 yd: **8,6-16,3 h de viaje real** (Alianza 10,8-16,3 h; Horda
  8,6-10,7 h). Por qué vuelve: a **entregar 4,5-8,0 h**, a aceptar lo que se abrió después 1,8-6,5 h, a hacer el resto.
  Hay vueltas de 2 a 6 horas después por una sola misión (humano 33-35 entre Marjal Revolcafango, Desolace, Las Mil
  Agujas y Vallefresno). Del viaje del plan, 22,3 h por ruta son para entregar, 16,5 h para aceptar, 8,8 h para objetivos.
- **Misiones dispersas:** el plan acepta lo que encuentra «a mano» aunque sus objetivos queden a hasta 6 000 yd
  (`guias.py:755`); con la recta parecen cerca.

## 4. Hallazgos, por impacto visible

### H1. La guía te hace rodear montañas, riscos e islas

**Qué nota el jugador hoy.** El paso siguiente «está ahí» (970 yd en el mapa), pero la flecha da una vuelta de 7 500 yd para
ir de Menethil a las afueras de Forjaz; de Dun Morogh a Ventormenta lo manda a pie en vez del tranvía; en Feralas y Azshara, vueltas de
15-20 min por un paso que parecía al lado. «Me manda de un lado a otro» y «la guía no sabe dónde está el camino».

**Evidencia.** 26-48 caminatas por ruta con camino ≥ 2× la recta y 3 min de más o más (**3,1-6,6 h por ruta**;
`comparar.py`, por ruta: humano 45 / 5,9 h, enano 45 / 6,1 h, elfo 42 / 5,6 h, tauren 42 / 5,1 h, orco 26 / 3,1 h). El
planificador mide en recta: `tools/guias.py:857` (`tiempo`), `:808` (`_vuelo`), `:833` (`_barco`), `:885-893` (`ir`).

**Propuesta (D1).** Costo de caminar de verdad en el generador:
- `tools/guias_caminos.py` (nuevo, `.venv` con lupa): los puntos de paso (radio 150 yd) de todos los puntos del plan de
  las 10 rutas (dador, receptor, centro de objetivos), los nodos de vuelo, los muelles y los lugares de caza; cada punto
  se une con sus 4 más cercanos y el más cercano de cada octante (hasta 3 000 yd; si tiene menos de 3, sus 3 más cercanos)
  y cada unión se mide con `Senderos.lua` y los paquetes `src/Alfa_Senderos_*` (como `pueblos.py lados`). Escribe
  `tools/guias_caminos.json` (~130 KB: 1 088 puntos, 5 635 uniones con camino, 68 sin camino). ~3 min con 12 procesos.
- `tools/guias.py`: una clase `Caminos` como `oraculo.py` (Dijkstra desde el punto de salida, guardado; recta ×1,05
  hasta 250 yd; ×1,45 sin punto de paso a 500 yd; ajuste ×0,94) y `pie(a, b)` en `Jugador.tiempo`, `_vuelo`, `_barco` e
  `ir` (para elegir **y** para contar). Sin el JSON, la recta de hoy (mismas guías).

**Cómo se va a notar.** Rodeos grandes por ruta **38 → 7 de media** (4-9 por ruta, 0,4-1,0 h); Los Humedales
(Menethil ↔ Forjaz) 3,8 → 0 veces por ruta; Dun Morogh/Forjaz → Ventormenta a pie 0,5 → 0,1. Caminata medida con Senderos 54,2 → 47,1 h por ruta (−13 %),
km a pie 1 589 → 1 367 (−14 %). **Esfuerzo:** M. **Riesgo:** medio (ver H5).

### H2. El plan y la flecha no usan los mismos barcos

**Qué nota el jugador hoy.** La guía cuenta (y elige) como si se caminara de Entrañas a Tuercespina o de Teldrassil a Costa
Oscura; la flecha toma el zepelín o el barco. El «≈ X min» del paso y el orden salen de una caminata que no existe.

**Evidencia.** 5 transportes de un mismo continente en `src/Alfa_Viajes/Transportes.lua` que `_barco` salta
(`e1[0] != e2[0]`, `tools/guias.py:832`); 13 % del tiempo de más (2,2 h por ruta), 0,85 h por ruta que se ahorrarían con
ellos (`salida_perdidas.txt`: tranvía 0,42 h, zepelín 0,24 h). La flecha sí los usa (`Ruta.lua:105-114`), con su espera
de `período / 2` y su viaje de `período × 0,33` (`Ruta.lua:51, 200`).

**Propuesta (parte de D1).** En `Caminos`, una unión entre los dos muelles de cada transporte del mismo continente de tu
facción (y el portal de Darnassus, `Portales.lua` 527/542), con el mismo costo que la flecha (`0,83 × período`). No hace
falta un paso «B» nuevo: la flecha ya los toma.

**Cómo se va a notar.** El plan elige y cuenta lo que la flecha hace. Solo (sin H1) baja 0,6 h por ruta; con H1 corrige las
caminatas imposibles (Teldrassil por el mar). **Esfuerzo:** S (dentro de D1). **Riesgo:** bajo.

### H3. «≈ X h» de la guía: 10 % corto desde la primera guía

**Qué nota el jugador hoy.** La Biblioteca, Hoy y el rastreador dicen las horas del plan (`minutos` del catálogo,
`segundos` de cada paso, 1.5.6 G4) × tu factor; el factor empieza en 1 hasta tener 5 medidas (`Hora.lua`). Con la recta,
la guía de 1 a 60 dice ~150 h y son ~165 h.

**Evidencia.** Tabla de la sección 3: plan 147,6-153,8 h, real 161,6-170,3 h (−8 a −11 %); en 51-60 el plan cuenta 7,8 h de
caminata y son 12,1 h.

**Propuesta.** Con D1 el plan cuenta con el mismo costo: la variante prudente dice 157,6-166,3 h y Senderos da
156,8-165,0 h (**menos de 1 % de diferencia**, `salida_senderos.txt`). Si D1 no entrara, se puede hacer solo esto (D0: elegir
como hoy y contar de verdad): las guías salen **100 % iguales** y solo cambian `segundos`/`minutos` (+10 %).

**Cómo se va a notar.** El primer «≈ X h» de cada guía ya es creíble antes de que Alfa mida tu ritmo. **Esfuerzo:** S
(dentro de D1). **Riesgo:** bajo (`prueba_156_guias` G4 compara el estimado con el plan, no con un número fijo).

### H4. Horas de 1 a 60: lo que gana D1, medido

Todas las variantes del mismo planificador, contadas con el camino de verdad (`salida_comparar.txt`; media de 8 rutas):

| Variante | Horas | Viaje | Caza (% máx.) | Km a pie | Rodeos grandes | Vueltas (h) | Cruces | `--revisar` |
|---|---|---|---|---|---|---|---|---|
| Hoy, contado de verdad («recta») | 166,5 | 65,8 | 49,7 h (40,0 %) | 1 589 | 38 (4,9 h) | 116 (12,3) | 8,2 | 0 problemas |
| **D1 prudente** (`real+tr+L340`: costo de verdad, transportes, «a mano» = 340 s) | **161,1** | 60,9 | 50,1 h (**38,3 %**) | 1 367 | **7 (0,7 h)** | 107 (10,1) | 8,9 | **0 problemas** |
| D1 agresiva (`real+tr`, «a mano» = 240 s) | 156,9 | 57,1 | 51,4 h (43,7 %) | 1 263 | 5 (0,4 h) | 97 (8,4) | 7,1 | **3 problemas** (caza 42-44 %) |
| `real+tr+L280` | 155,6 | 56,3 | 53,5 h (43,7 %) | 1 232 | 5 | 93 (8,3) | 7,4 | (caza > 40 %) |
| `real+tr+lote1` (sin la regla «lote») | 161,7 | 61,0 | 48,9 h (40,0 %) | 1 334 | 5 | 105 (9,7) | 7,9 | — |

Recontado con Senderos (no con el oráculo; `contar_senderos.py`): **hoy 165,0 h → D1 prudente 160,2 h (−4,8 h, −2,9 %)
→ D1 agresiva 156,1 h (−8,9 h, −5,4 %)**. Por ruta, la prudente: humano 168,3 → 161,9, enano 170,8 → 160,9, elfo
166,4 → 165,0, orco 160,6 → 156,8, tauren 162,4 → 159,1, no-muerto 162,0 → 158,2, Skyborne A 168,8 → 162,6, Skyborne H
160,7 → 157,4. Por tramo: 1-20 igual (±0,3 h), 21-30 −1,5 h, 31-40 −0,8 h, 41-50 −1,1 h, 51-60 −2,1 h. Primer cruce
13-23 (meta G3 ≥ 13), cruces 7-11 (tope 14), título de la 1.ª guía del enano: Dun Morogh, paquetes 30-72 KB.

Por qué la agresiva no: con «a mano» de 240 s en costo de verdad, la Alianza deja las Tierras de la Peste (20 misiones del
51-60) y caza en Silithus del 57 al 59: el humano gana ~19 h pero caza el 42,4 % de su experiencia y `--revisar` falla
(`a/enano/1`, `a/gnomo/1`, `a/humano/1`: 42-44 %, tope 40 %). «A mano» = 340 s es la misma distancia de hoy (240 s en recta
× 1,41 de camino).

**Esfuerzo:** M. **Riesgo:** medio — el planificador es caótico: 340 s, 300 s y 280 s dan −5,4, −8,5 y −10,9 h y cambian la
caza; hay que elegir con los topes (`--revisar` y `prueba_150_jugador`), no por la media.

### H5. Riesgos de regenerar con D1 (lo que cuidan las pruebas de hoy)

- **El orden cambia mucho:** solo el **36 %** de las líneas de paso quedan iguales y en su orden (prudente contra hoy).
  Quien va a media guía: lo hecho sale del juego, lo omitido va por la clave del paso y «Ponerte al día» (1.5.6 G2) salta lo
  que hiciste por otro camino. Conviene decirlo en el CHANGELOG («las guías se rearmaron con caminos de verdad»).
- **Topes:** `guias.py --revisar` (en `tools/prueba.py`, línea GUIAS): con la prudente 0 problemas (escrita en el
  scratchpad). **No corrí `prueba_150_jugador`** (pide las guías en `src/`): su tope de caza es 35 % con su propia cuenta
  (hoy el enano queda en 34 %); la prudente baja el máximo del plan de 40,0 % a 38,3 %, así que debería quedar igual o mejor,
  pero hay que correrlo. `prueba_156_guias` (G3: primer cruce ≥ 13, orco en Mulgore ≥ 10, título del enano; G4; G5)
  también: los primeros cruces y el título ya los revisé en lo generado; lo del orco, no.
- **Una dependencia nueva:** `tools/guias_caminos.json` (lo arma `.venv` con lupa; `guias.py` sigue en el Python del sistema y
  sin él da las guías de hoy). Si cambian los datos (otra misión, otro dador) los puntos nuevos caen a su punto de paso más
  cercano o a la recta × 1,45: hay que volver a correrlo cuando cambien `src/Alfa_Senderos_*` o muchos puntos.
- **Tiempo de `guias.py`:** de ~20 s a ~30 s para las 10 rutas (medido: 27-29 s las 8 rutas distintas).
- **Choque con otros equipos:** cualquier cambio de datos (`datos.py`, lo aprendido de Forever) reordena todo. Regenerar
  **una sola vez, al final**, con los datos ya juntos.

### H6. Agrupar por pueblo y no volver: las reglas sencillas no sirven (D2 es otra cosa)

**Qué nota el jugador hoy.** Vueltas a un pueblo que dejaste hace horas por una misión (H4: 98-137 por ruta).

**Evidencia** (mismas mediciones):
- «acepta» (no aceptar al pasar lo que se hace lejos, salvo con el registro casi vacío): **163,8 h, +6,9 h peor** que D1
  agresiva, más caza (máx. 41,8 %).
- «region» (lo que dejas atrás pesa en contra de irte): **ningún cambio** (las guías salen idénticas a la prudente: ya
  existe `aca` en `jugar`, `guias.py:1162-1185`).
- Con D1 las vueltas bajan solas: 116 → 107 (12,3 → 10,1 h de viaje).
- Lo que queda son cadenas (entregar aquí abre la de allá) y misiones que se abren por nivel: eso pide **planear el
  recorrido de pueblos por tramo** (un orden de pueblos con las previas como restricción y una pasada de mejora 2-opt /
  «mover la entrega a la siguiente visita»), no una regla más en el vecino más cercano.

**Propuesta (D2, para después).** Sobre la red de D1 (que ya da el costo entre pueblos): por tramo, el orden de pueblos;
dentro de cada uno, lo de hoy; y la pasada de mejora con `--revisar` como guardián. Meta: vueltas −50 % (≈ −4 a −5 h más de
viaje real). **Esfuerzo:** L (una versión). **Riesgo:** medio-alto (caza y cruces se mueven con cada regla).

## 5. Qué datos faltan (pregunta 3)

Nada de webs ni de otros addons; todo sale del juego instalado o de lo que ya tiene Alfa:

| Dato | ¿Está? | De dónde |
|---|---|---|
| Por dónde se camina | Sí | Senderos (`src/Alfa_Senderos_*`, del terreno del juego con `tools/casc.py` + `senderos*.py`) |
| Costo de caminar entre puntos del plan | **Falta** (es D1) | `tools/guias_caminos.py` sobre Senderos (en memoria, como `pueblos.py`) |
| Barcos, zepelín, tranvía, portales, vuelos | Sí | `src/Alfa_Viajes` (VMaNGOS/CMaNGOS + naves de Forever leídas con `casc.py`): solo falta que `guias.py` use los del mismo continente y `Portales.lua` |
| Espera real de cada transporte | A medias | Hoy `período / 2` como la flecha (`Ruta.lua:200`); la flecha aprende salidas (`P.Espera`): se podría leer del WTF si alguien las midió |
| Velocidad montado y nivel de montura en Forever | Supuesto (40 / 11,2 yd/s) | Medirlo en el juego (`motor/Alfa/Viaje/Velocidad.lua`; el WTF de Toxic solo tiene `pie = 7`) o leer la habilidad de montar del cliente con `casc.py`. Mueve 41-60 |
| Ritmo real por paso (para validar las horas) | **No hay** | Toxic cerró `a/humano/4` con 50 de 408 pasos; ninguna medida de `Hora.lua` en su WTF. Pedir a Yuki/testers su WTF tras jugar una guía 1.5.6+ |
| Isla Zephras | Senderos sí (`Alfa_Senderos_Zephras`) | Las misiones vienen de lo aprendido (1.5.6 F1); `pueblos.py` aún no la incluye (no hay puntos del plan ahí) |
| VMaNGOS / CMaNGOS | Nada nuevo | Sus caminos de bots eran la red de antes; Senderos ya es igual o mejor |

## 6. Lo que está bien (no tocar)

- **El planificador es reproducible**: con los datos de hoy da exacto las guías publicadas (huella `7c0787e8973bcd4f`).
- **Las reglas de la 1.5.6 aguantan** con D1: primer cruce ≥ 13, 0 sucesos, «Llega a nivel» con lugar, caza con tope,
  cruces ≤ 14; `--revisar` 0 problemas.
- **La flecha ya hace lo correcto** (Senderos + transportes + vuelos): D1 no toca nada del juego, solo el generador y las
  guías generadas. Sin textos nuevos ni migraciones.
- **Senderos es buen juez**: mediana 0,95 contra los caminos de los bots; y la red de puntos de paso (lo que usaría
  `guias.py`) suma 1,005 de Senderos (mediana 0,99).
- **Los paquetes** quedan en 30-72 KB (tope 200 KB) y el catálogo en 6,9 KB.

## 7. Para repartir

| Propuesta | Archivos | Choca con |
|---|---|---|
| D1 (H1+H2+H3) | **nuevo** `tools/guias_caminos.py`, **nuevo** `tools/guias_caminos.json`; `tools/guias.py` (`Caminos`, `Jugador.tiempo/_vuelo/_barco/ir`, `LOCAL_S = 340`, transportes del mismo continente y portal de Darnassus, `informe` con viaje real y rodeos, `revisar`: «rodeos grandes ≤ 12 por ruta» —hoy 26-48: **falla primero**— y «CAMINOS: ≤ 5 % de puntos sin punto de paso»); regenerados `src/Alfa_Guias*`, `tools/guias_resumen.json`, `tools/huellas.json` (`legal.py --huellas`), `docs/MAPA.md` (`mapa.py`); quizá una línea en `tools/prueba.py` (CAMINOS) | Quien toque `tools/datos.py` o lo aprendido de Forever: regenerar al final. Nadie más toca `tools/guias.py` |
| D0 (solo contar de verdad, si D1 no entra) | `tools/guias.py` (`ir` cuenta con `Caminos`), regenerar | — |
| D2 (después) | `tools/guias.py` (planificador por pueblos) | — |
| Pruebas a correr tras regenerar | `guias.py --revisar`, `prueba_150_jugador`, `prueba_156_guias`, `prueba_134_guias`, `prueba_150_motor_guias`, `analisis156_guias_flecha` | — |
