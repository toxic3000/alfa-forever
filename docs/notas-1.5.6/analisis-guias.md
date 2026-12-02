# 1.5.6 — Análisis: las guías de nivel 1-60 y el seguimiento de misiones

Área «guias». Solo análisis: no toqué `src/`, `motor/` ni `tools/` (salvo la escena de medición
`tools/banco/analisis156_guias_flecha.lua`). Build propio: `ALFA_DIST=dist156-guias`.

## 1. Resumen

1. **Pasos imposibles desde la primera hora:** cada ruta trae 21-26 misiones de sucesos del calendario (Invasión de la
   Plaga, regalos del Festival de Invierno, esfuerzo de guerra de AQ; 23-28 de 0 de experiencia); cada raza tropieza con
   2-4 de ellas entre el nivel 4 y el 19. El banco no lo ve porque su jugador «hace» todo.
2. **Abrir la guía a medio camino atora:** un humano de 35 que subió por su cuenta (el caso de Toxic: 50 de 408 pasos
   y la cerró) encuentra el 17-22 % de los pasos de «30-40» imposibles, empezando por los 3 primeros.
3. **La ruta va y viene:** 34 % del tiempo planeado es viaje (40-59 % en 11-40), 20-60 regresos a zonas ya dejadas
   cada 10 niveles, enanos a Teldrassil al nivel 5, elfos a Elwynn al 7, orcos a Mulgore al 4.
4. **Un tercio del tiempo (43-50 h) son pasos «Llega a nivel N» sin flecha ni lugar**, y el «≈ X h» de la guía se
   queda 5-7 veces corto en 40-60 porque no cuenta esa caza.
5. **Forever no entra:** 0 misiones propias de Forever en los datos y en las guías (el cliente conoce 2 952 ids que
   Alfa no tiene; 4 de las 14 misiones del registro de Toxic); lo aprendido en su WTF es 1 misión, y aunque se aprenda,
   el generador tira toda misión de Forever con un objetivo de matar. El Skyborne empieza en la Isla Zephras y su
   paso 1 está en Elwynn/Mulgore.

## 2. Cómo medí

| Qué | Dónde | Cómo se corre |
|---|---|---|
| El jugador sintético de cada raza (guías que viajan hoy) | `prueba_150_jugador.lua` | `ALFA_DIST=dist156-guias python -I tools/escena.py prueba_150_jugador.lua` (0 errores, 28 s) |
| Lo que ve el jugador en cada paso vivo (flecha, metas, distancia) | `tools/banco/analisis156_guias_flecha.lua` (nueva, solo mide; armada desde la de arriba por `docs/notas-1.5.6/guias/armar_escena.py`) | `BANCO_FIEL=1 ALFA_DIST=dist156-guias python -I tools/escena.py analisis156_guias_flecha.lua` |
| El planificador de `tools/guias.py` con instrumentos (tiempo, viaje, caza, zonas por tramo) y experimentos con reglas cambiadas **en memoria** | `docs/notas-1.5.6/guias/analisis_rutas.py`, `medir.py`, `experimento.py <variante>` | `python -I docs/notas-1.5.6/guias/analisis_rutas.py` (16 s) y luego `medir.py tabla|zonas` |
| Caminatas largas medidas con Senderos (el buscador de la flecha) | `caminos.py` | `.venv/Scripts/python -I docs/notas-1.5.6/guias/caminos.py "<razas>" 400 400` (73 s) |
| Empezar una guía a la mitad | `mitad.py` | `python -I …/mitad.py` |
| Datos del juego instalado (DB2 de misiones) | `buscar_tablas.py`, `leer_quest_db2.py` (sobre `tools/casc.py`, solo lectura) | `.venv/Scripts/python -I …` (~2 min) |
| Lo que aprendió Alfa en el WTF de Toxic | `.venv/Scripts/python -I tools/aprende.py --ver` y los respaldos `respaldos/WTF-*.zip` | |

No usé `BANCO_GUARDADAS` ni toqué `tools/banco/cuentas/`. Los tiempos «planeados» son los del planificador (a pie 7 yd/s,
11,2 desde el 40; 25 s por criatura; experiencia al 90 %); sirven para comparar, no son reloj de juego.

**Cifras de hoy por raza (las guías que viajan, `prueba_150_jugador`; horas y caza del planificador):**

| Raza | Pasos | Misiones | Horas plan | Viaje | Caza (h / % xp) | Cruces | A pie | Nivel 10 / 20 |
|---|---|---|---|---|---|---|---|---|
| Humano | 1749 | 832 | 145 h | 52 h | 49 h / 30 % | 11 | 1033 km | 3,1 h / 12,9 h |
| Enano, gnomo | 1686 | 828 | 144 h | 50 h | 50 h / 31 % | 12 | 1020 km | 2,9 h / 13,6 h |
| Elfo de la noche | 1723 | 818 | 146 h | 53 h | 49 h / 30 % | 13 | 1043 km | 2,7 h / 13,1 h |
| Orco, trol | 1593 | 731 | 139 h | 45 h | 43 h / 24 % | 8 | 992 km | 3,3 h / 13,9 h |
| Tauren | 1564 | 730 | 138 h | 45 h | 43 h / 24 % | 8 | 1001 km | 2,4 h / 13,0 h |
| No-muerto | 1528 | 700 | 138 h | 42 h | 49 h / 29 % | 8 | 919 km | 2,6 h / 12,8 h |
| Skyborne A / H | 1743 / 1590 | 829 / 725 | 146 / 139 h | 53 / 45 h | 49 / 44 h | 11 / 8 | 1034 / 1003 km | 3,1 / 3,1 h |

Por tramo (humano / orco; `medir.py tabla`):

| Tramo | Horas | Viaje | Caza | Zonas (entradas) | Regresos a una zona ya dejada | Cruces |
|---|---|---|---|---|---|---|
| 1-10 | 3,7 / 3,9 | 42 % / 44 % | 0 / 0 | 5 (14) / 3 (6) | 6 / 2 | 0 / 0 |
| 11-20 | 10,7 / 11,3 | 50 % / 57 % | 0 / 0,6 h | 10 (47) / 9 (43) | 30 / 26 | 0 / 0 |
| 21-30 | 18,7 / 18,3 | 58 % / 39 % | 1,6 / 6,4 h | 18 (78) / 16 (45) | 51 / 25 | 1 / 1 |
| 31-40 | 27,9 / 25,9 | 48 % / 35 % | 5,1 / 8,1 h | 21 (87) / 15 (43) | 58 / 25 | 1 / 1 |
| 41-50 | 37,7 / 29,5 | 27 % / 34 % | 19,1 / 7,4 h | 21 (56) / 23 (77) | 29 / 44 | 3 / 2 |
| 51-60 | 46,7 / 50,3 | 23 % / 21 % | 23,0 / 20,9 h | 29 (95) / 25 (85) | 52 / 41 | 4 / 2 |

Lo que está bien de entrada (banco, `BANCO_FIEL=1`): 0 pasos atorados, 0 misiones bajo su nivel, 0 sin previas en las
10 rutas; la flecha tiene a dónde ir en el **98,4-98,8 %** de los pasos vivos (los que no: piedra de hogar y «Llega a
nivel»).

## 3. Hallazgos, por impacto visible

### H1. Misiones de sucesos del calendario y de 0 de experiencia: pasos imposibles desde el nivel 4

**Qué nota el jugador hoy.** Un enano, gnomo, orco o trol de nivel 4-5 recibe «Acepta “un regalo”» junto al árbol de
Forjaz u Orgrimmar (misión 8744, Festival de Invierno: el regalo solo aparece del 25/12 al 2/1). Humanos y elfos, al 5-9,
«Acepta …» de un iniciado del Alba Argenta (9260-9265, Invasión de la Plaga: suceso apagado hasta en VMaNGOS). La flecha
lleva a un lugar donde no hay nadie y el paso no avanza hasta que lo omite. A nivel 60 la guía pide 14-15 entregas del
esfuerzo de guerra de AQ (8492-8615: «trae 20 barras…», **0 de experiencia**, suceso de una sola vez).

**Evidencia.**
- 45 misiones de las guías tienen su dador o la misión en un suceso del calendario (`game_event_quest`,
  `game_event_creature/gameobject` de VMaNGOS): sucesos 17 (Invasión de la Plaga, `disabled = 1`), 21 (Festival de
  Invierno: regalos), 22 y 62-64 (guerra de AQ, una sola vez). Por ruta: 21-26 pasos «A» así; **en 1-20, 2-4 por raza**:
  humano 9260 (nivel 5), 8803 y 9261 (10); enano/gnomo 8744 (5), 9262 (9); elfo 9260 (9), 9261 (16); orco/trol 8744 (4),
  9263 y 8803 (10), 9264 (15); tauren 9264 (10), 8803 y 9263 (13), 8768 (19); no-muerto 9265 (8), 9263 (15).
- 23-28 misiones de **0 de experiencia** por ruta (la mayoría las de AQ).
- Causa: `tools/datos.py:1009-1012` marca «de fiesta» solo los sucesos con `holiday > 0`; el 17, 21, 22 y 62-64 tienen
  `holiday = 0`, así que `pnj_fiesta/obj_fiesta` no los traen y `tools/guias.py:444` (`ref not in w.fiesta`) los deja
  pasar. El planificador toma todo lo que está «a mano» aunque valga 0 (`Jugador.llegar`).
- `prueba_150_jugador` no lo ve: su jugador da por hechos los objetos que no salen de ningún lado.

**Propuesta.** En `datos.py`: «de suceso» = cualquier `game_event` que hace aparecer el punto o la misión y no está
siempre prendido (sin `holiday` de por medio), y una lista `mision_suceso` con `game_event_quest`. En `guias.py`: fuera
las de suceso y las de 0 de experiencia que no abren otra de la ruta. Una revisión nueva en `guias.py --revisar`
(«ninguna misión de suceso ni de 0 xp») y regenerar (hallazgo H9).

**Cómo se notará.** Ningún paso imposible en 1-20 (hoy 2-4 por raza) ni en 60 (hoy 14-15). Meta: 0 en `--revisar`.
**Esfuerzo:** S. **Riesgo:** bajo (solo saca pasos; el jugador sintético sube igual: valen 405-630 xp las de la Plaga y
0 las demás).

### H2. Abrir la guía a medio camino: 17-22 % de pasos que nunca se cumplen

**Qué nota el jugador hoy.** Quien instala o actualiza Alfa con un personaje ya subido abre la guía de su nivel
(«Subir de nivel» se la sugiere por raza y nivel) y lo primero que ve es «Completa …» / «Entrega …» de misiones que no
tiene (se tomaron en la guía anterior) o «Acepta …» de cadenas cuyas previas hizo de otra forma. Tiene que omitir uno por
uno. Es el caso de Toxic: humano 35, `a/humano/4` con **50 de 408 pasos** hechos y la guía cerrada
(`AlfaCharDB.guia` de Toxic-Darunia).

**Evidencia** (`mitad.py`: un jugador que hizo una parte *p* de las misiones de las guías anteriores de su raza,
encadenadas como el servidor, y recorre la guía de su nivel haciendo todo lo posible; 5 semillas):

| Caso | p = 1 (siguió Alfa) | p = 0,7 | p = 0,4 | p = 0 (otra ruta) |
|---|---|---|---|---|
| Humano 35 → «30-40» (`a/humano/4`) | 0 | **59 de 355 (17 %)**, pasos 1, 2, 3 y 6 | 73 (20 %) | 78 (22 %) |
| Humano 45 → `a/humano/5` | 0 | 14 (6 %) | 21 (9 %) | 27 (11 %) |
| Orco 42 → `h/orco/5` | 0 | 26 (8 %) | 46 (14 %) | 55 (16 %) |
| Orco 22 → `h/orco/3` | 0 | 10 (5 %) | 16 (8 %) | 23 (12 %) |
| Elfo 22 → `a/elfo/3` | 0 | 1 (0 %) | 11 (4 %) | 13 (4 %) |

- Causa: `MotorPasos.lua` `estadoObjetivo/estadoPaso` (~505-690): un «hacer/entregar» de una misión que no llevas ni
  entregaste, o un «aceptar» con previas que faltan (`P.FaltaParaTomar`, 453), queda **pendiente** y el paso vivo se
  queda ahí. `Restablecer.lua` ubica el último paso hecho, pero no salta lo que ya no se puede.

**Propuesta.** «Ponerte al día» al abrir una guía de nivel (y en «Restablecer»): marcar como *fuera de tu camino* (estado
nuevo, como `na`) cada objetivo que no se puede cumplir **dentro de esta guía**: hacer/entregar de una misión que no
llevas y cuyo «aceptar» está en una guía anterior; aceptar con previas que no hiciste y que esta guía no toma antes; y
lo que cuelga de ellos. Un aviso único: «Salté 59 pasos de misiones que hiciste por otro camino · Ver · Deshacer». Si
después tomas esa misión, el paso vuelve solo (el estado se recalcula en cada evaluación).

**Cómo se notará.** De 59-78 omisiones a mano a **0**; la flecha va desde el primer clic a algo que sí puedes hacer.
Meta: escena nueva con el humano 35 de arriba: 0 pasos vivos pendientes por previas o misión ausente.
**Esfuerzo:** M. **Riesgo:** medio (no debe saltar lo que aún puedes tomar: la prueba con *p* = 1 debe seguir en 0
saltos y el jugador sintético igual que hoy).

### H3. Excursiones absurdas en 1-20: otro continente al nivel 5, Mulgore al 4

**Qué nota el jugador hoy.** En su primera hora: el enano y el gnomo dejan Dun Morogh **al nivel 5** para tomar el barco a
Teldrassil; el elfo de la noche deja Teldrassil **al 7** para ir a Elwynn; el orco y el trol, **al 4**, cruzan Los
Baldíos a pie (4 559 yd en recta, 11 min) hasta Mulgore y vuelven al 8 (5 249 yd); el humano va a Dun Morogh y Forjaz al 8;
el no-muerto se va a Los Baldíos al 12 sin hacer el Bosque de Argénteos. En la Biblioteca la primera guía del enano se llama
**«Teldrassil · 1-10»**, la 2.ª del humano «Loch Modan · 10-20» y la última del no-muerto «Orgrimmar · 50-60».

**Evidencia.** `medir.py zonas` (secuencias completas) y `experimento.py base`: primer cruce enano/gnomo nivel 5, elfo 7,
no-muerto 12; secciones `Z1455 5 → Z1439 5 → Z1438 5` en `a/enano/1` y `Z1411 4 → Z1412 4 → Z1411 8` en `h/orco/1`.
Causas en `tools/guias.py`:
- `Jugador.__init__` (538): `self.compromiso = 0`, así que la regla de `BANDA` (12 niveles entre cruces) no protege el
  primer cruce;
- `disponible` (696-700): antes del 10 solo misiones hasta 1 nivel arriba y el «estirar» (un poco más arriba antes de
  irse) solo vale desde el 20, así que al acabarse lo de nivel 7-8 en Teldrassil el planificador cruza;
- el título de la guía es la zona con más pasos (`partir`, 1094).

**Propuesta** (probada en memoria, `experimento.py inicio10+lote+banda1`): `compromiso = 1 + BANDA` al empezar; hasta el
10, nada a más de 2 500 yd de donde empieza tu raza; ir lejos (más de `LOCAL_S`) solo si allá hay 3 cosas que hacer o el
registro va lleno («lote»); «estirar» también antes del 20. Título: la zona del primer tercio de la guía (sin
capitales) o «Zona A → Zona B».

| | Hoy | Con las 3 reglas |
|---|---|---|
| Primer cruce: enano/gnomo, elfo | nivel 5, 7 | 24, 13 |
| Cruces por ruta (media) | 7,8 | **6,4** (−18 %) |
| Nivel 10: humano, orco | 3,06 h, 3,30 h | **2,77 h, 3,02 h** (−9 %) |
| Horas 1-60 (media) | 141,9 h | 142,0 h (igual) |

**Cómo se notará.** La primera hora se queda en la tierra de tu raza; nadie cruza el mar al nivel 5. Meta: primer cruce ≥
nivel 13 en todas las razas (el elfo pide además «estirar» antes del 20) y `prueba_150_jugador` igual o mejor.
**Esfuerzo:** S. **Riesgo:** bajo (lo cuidan los topes de `prueba_150_jugador` y `--revisar`).

### H4. «Llega a nivel N»: un tercio del tiempo sin flecha ni lugar

**Qué nota el jugador hoy.** De 40 a 60 la guía dice «Llega a nivel 47» y nada más: ni flecha, ni dónde, ni cuánto. El
aviso de `Nivel.lua` («dónde rinde más») solo mira criaturas de misiones de tu registro a menos de 1 500 yd.

**Evidencia.**
- 15-17 pasos «subir» por ruta en el banco (22-23 en el planificador, que gana 90 %); **43-50 h de caza planeada de
  138-146 h (31-36 %)**; humano: 19,1 h en 41-50 y 23,0 h en 51-60.
- Sin lugar: `MotorPasos.lua` `lugarDatos` (1255-1346) no tiene caso para «subir»; la escena de la flecha: los únicos
  pasos sin flecha son piedra y «subir» (`AG a/humano/5: 7 sin flecha (subir=7)`).
- `Nivel.lua:99-193` (`enemigosDeMisiones`, `LEJOS = 1500`) no sugiere nada sin misiones en el registro cerca.
- Donde te deja la guía para cazar (`caza.py`, criaturas normales de tu nivel −1/+2 a 1 500 yd, datos de Alfa): en el
  humano, **6 de 22** puntos tienen menos de 15 (al 43: ninguna).

**Propuesta.** El generador escribe el lugar de caza en el paso: `S47=c,x,y,r` (el grupo de criaturas normales de tu
nivel más denso cerca del siguiente pueblo de la ruta, con su tiempo estimado). El motor le da flecha como a un «ir»; el
rastreador dice «Caza aquí ≈ 1 h 20 min · criaturas de nivel 45-47» y, si llevas misiones de matar cerca, las pone primero
(lo de `Nivel.DondeRinde`).

**Cómo se notará.** 0 pasos «Llega a nivel» sin flecha (hoy 15-17 por ruta, 43-50 h). Meta: la escena de la flecha con 0
«sin flecha» salvo la piedra. **Esfuerzo:** M. **Riesgo:** bajo.

### H5. Ir y venir: 34 % del tiempo es viaje y 1 de cada 5 viajes largos es para casi nada

**Qué nota el jugador hoy.** «Me manda de un lado a otro»: en 11-20 el humano entra 47 veces a 10 zonas (Páramos de
Poniente ↔ Ventormenta ↔ Crestagrana ↔ Bosque del Ocaso…), una zona nueva cada ~14 min; en 31-40, 87 entradas.
Al 59, la Alianza cruza a Kalimdor **para una misión** y vuelve **para otra** (2 barcos en 0,2 h).

**Evidencia.**
- Viaje = 48 h de 142 h (34 %); 40-59 % en 11-40 (tabla de arriba). Regresos a una zona ya dejada en el mismo tramo:
  20-62 por tramo.
- `viajes_utiles.py`: 163-210 viajes largos por ruta (≥ 2 000 yd a pie, grifo, barco o piedra, juntando los seguidos);
  **29-40 (17-21 %) terminan en 2 misiones o menos** antes del siguiente.
- El planificador mide en recta (`guias.py:596, 624`): 400 caminatas de ≥ 400 yd de 1-40 medidas con Senderos dan
  **1,28× la recta** (mediana 1,16, p90 1,65, máx 4,6) y 47 (12 %) salen «lejos» para Senderos; 125-156 caminatas por ruta
  de ≥ 3 000 yd en recta (Booty Bay → Trabalomas, 14 476 yd, al 34).
- Cambios chicos no bajan el total: `experimento.py` con `local120`, `zona` (castigo por salir de zona), `lote` y `todo`
  quedan en 141,5-143,6 h; `zona` baja los regresos 184 → 157 (−15 %) pero sube 1,1 cruces y 1 h.

**Propuesta.** Corto plazo (S): la regla «lote» del H3 y no cruzar de continente por menos de 5 misiones o 1 nivel de
experiencia allá (quita el doble cruce del 59). Lo de fondo es el planificador por pueblos con caminos de verdad (idea
grande A).

**Cómo se notará.** Corto plazo: −18 % cruces, sin cruces por una misión. Con la idea A: meta viaje ≤ 25 % (−12 h) y
regresos −50 %. **Esfuerzo:** S (reglas) / L (idea A). **Riesgo:** bajo / medio.

### H6. El «≈ X h que faltan» de la guía de nivel se queda 5-7 veces corto en 40-60

**Qué nota el jugador hoy.** En la Biblioteca, Hoy y el rastreador, una guía de 40-50 dice unas horas y dura días.

**Evidencia.** `Hora.lua:341` (`H.EstimadoPasos`): pasos que faltan × tu ritmo medio por paso; `AFK = 900` (27) saca los
pasos de más de 15 min, o sea, toda la caza. El tiempo por paso del plan crece con el nivel: **84 s** (1-10), 157, 181, 233,
**429 s** (40-50), **460 s** (50-60). `a/humano/5`: 305 pasos, 36,4 h planeadas (18,3 h cazando); al ritmo medido en la
primera guía (~84 s) Alfa diría ≈ 7 h; aun con el ritmo de 30-40 (233 s), ≈ 20 h sin la caza.

**Propuesta.** El generador guarda los segundos planeados de cada guía (y de cada «subir») en el catálogo (un número por
fila, ~60 bytes); el estimado = lo planeado que falta × tu factor (tu tiempo real ÷ lo planeado en los pasos que ya
hiciste). La caza se dice aparte: «≈ 9 h de misiones + 4 h de caza».

**Cómo se notará.** Error esperado de ×5-7 a ±25 %. **Esfuerzo:** S-M. **Riesgo:** bajo.

### H7. Forever no entra en las guías (y lo que se aprende no llegaría)

**Qué nota el jugador hoy.** Las misiones propias de Forever nunca salen en la guía; el Skyborne, que empieza en la Isla
Zephras (mapa 2991), recibe como paso 1 «Acepta …» en Elwynn (Alianza: `A3861@620`) o en Mulgore (Horda); el transporte
de la isla de la Alianza la deja en el Bosque de Argénteos (`Transportes.lua` 11398), a ~10 000 yd en recta de Elwynn.

**Evidencia.**
- Datos de Alfa: 4 433 misiones, **0 con id ≥ 30 000**; 0 PNJ ≥ 200 000.
- El juego instalado (`QuestV2.db2`, leído con `tools/casc.py`): 6 614 ids de misión; **2 952 que Alfa no tiene**
  (2 858 de 50 000 para arriba). No todas existirán en el servidor, pero las del registro de Toxic sí: **4 de sus 14
  misiones** (79363, 79624, 88756, 98283) y la que omitió (96393) están ahí y no en Alfa.
- Lo aprendido: `tools/aprende.py --ver` en el WTF de Toxic = 1 misión (la 203, clásica), 4 PNJ; los respaldos del 27 y
  29/11 no tienen nada (Aprende entró con la 1.4.7+ y se instaló en la 1.5.x).
- `Aprende.lua:570-724`: solo aprende al hablar, tomar o entregar; una misión que ya estaba en el registro al instalar no
  deja nivel ni objetivos. Y los objetivos de matar quedan con id 0 (`objetivos`, 605-624): en `guias.py:470-475`
  (`t == 1` sin puntos → «objetivo sin lugar») **toda misión de Forever con un objetivo de matar queda fuera** aunque se
  aprenda. Además `CONTINENTES = (0, 1)` (115) deja fuera la Isla Zephras.
- Lo que sí cubre hoy: con la misión en el registro, `Lg.DelJuego` (Ligero.lua, 1.5.5) y `P.DelJuego` (MotorPasos 1354)
  dan la flecha para hacer y entregar desde la marca del juego.
- El cliente trae más: `QuestLineXQuest.db2` (3 líneas de historia, 22 misiones en orden: 91564, 92742-92819,
  96912-96921), `QuestPOIBlob/QuestPOIPoint.db2` (57 zonas de objetivo de esas 22, en Elwynn, Páramos de Poniente,
  Ventormenta, Tanaris y el mapa 2482). Y la interfaz del juego tiene `C_QuestLine.RequestQuestLinesForMap` /
  `GetAvailableQuestLines(uiMapID)` (dónde se toman; la usa el proveedor de ofertas del mapa del juego,
  `QuestOfferDataProvider.lua`, que carga en el tipo de juego de Forever): **revisar en el juego con `/dump`**.

**Propuesta** (sin webs):
1. **Aprender del registro** (S): al entrar y con cada cambio del registro, fuera de combate, por cada misión que Alfa no
   conoce: nivel (`C_QuestLog.GetInfo`), objetivos y la zona de su marca (`GetNextWaypoint` / `GetQuestsOnMap`, lo de
   `Lg.DelJuego`). Y al avanzar un objetivo de matar, el id del blanco (`UnitGUID("target")`) y tu lugar.
2. **Que el generador use lo aprendido** (S): un objetivo sin id con zona aprendida entra como `H<q>=c,x,y,r`; sumar 2991 a
   `CONTINENTES` y el punto de inicio del Skyborne (pendiente desde `guias2.md`).
3. **Lo del cliente** (M): `casc.py` + una tabla de misiones de Forever (orden de las 3 líneas, zonas de objetivo) como ya
   se hizo con las naves; `C_QuestLine` en el juego si responde.
4. **Más fuentes de lo aprendido** (S): exportar/importar «Alfa:aprende:1» (como los perfiles) para que Yuki y otros lo
   manden por Discord; hoy `aprendido.json` sale solo del WTF de Toxic.
5. **Skyborne en la isla** (S): mientras estés en el mapa 2991, la guía no te saca: muestra «Misiones de la isla» armadas
   de tu registro con la marca del juego (lo de «Cerrar mis misiones»).

**Cómo se notará.** Las misiones de Forever del registro salen en «Mientras estás aquí» con flecha; un Skyborne nuevo no
recibe un paso en otro continente. Meta: 0 Skyborne de nivel < 10 con paso vivo fuera de la isla; ≥ 1 misión de Forever
en las guías tras la primera recolección. **Esfuerzo:** S-M por parte. **Riesgo:** bajo-medio (todo con pcall,
`N.LeerNumero` y fuera de combate, como Aprende hoy).

### H8. Objetivos peligrosos: criaturas 4+ niveles arriba y mucha misión naranja

**Qué nota el jugador hoy.** Muertes: el humano de nivel 5 va por criaturas de nivel 10 (misión 86), al 16 por las de
20-26 (92), al 18 por las de 24 (385).

**Evidencia** (`rojos.py`): objetivos de matar con criaturas ≥ tu nivel + 4: **humano 54 de 466 (12 %)**, orco 31 de 497
(6 %). Al aceptar (`medir.py`), misiones naranjas (3-4 arriba): humano 36 % en 21-30, **54 % en 31-40**, 60 % en 41-50;
Horda 51-60: 62 %. El planificador mira el nivel de la misión (`disponible`, 696) y no el de sus criaturas (que sí tiene
en `Mision.muertes`), y cuenta 25 s por criatura sin importar el nivel.

**Propuesta.** Un objetivo con criaturas > tu nivel + 3 espera (como hoy con el nivel mínimo) y el costo por criatura sube
con la diferencia; el rastreador marca «Difícil: criaturas de nivel N» en la meta.

**Cómo se notará.** Meta: ≤ 15 objetivos rojos por ruta (hoy 54 en el humano). **Esfuerzo:** S-M. **Riesgo:** bajo
(revisar que la caza no pase del tope de `prueba_150_jugador`).

### H9. Las guías que viajan son del 29/11

`src/Alfa_Guias_*` es de la 1.5.0 (commit 5dcac1e) y `guias.py`/`datos.py` cambiaron en la 1.5.5. Regenerar hoy cambia
0-1 % de las líneas, pero quita los **16 pasos `B176310`** (el barco Menethil↔Auberdine que Forever reemplazó, oculto desde
la 1.5.5): hoy esos pasos dicen «Toma el barco a …» con el tiempo de un barco que no corre (la flecha llega igual por la
ronda de Costasur). H1, H3, H4, H6 y H7 piden regenerar de todos modos. **Esfuerzo:** S (`guias.py`, `legal.py --huellas`,
`mapa.py`, build). **Riesgo:** bajo. Sugerencia: `prueba.py` falle si la huella de `guias_resumen.json` no es la que
saldría con los datos de hoy.

### H10. Pasos que se atoran en el juego y el banco no ve

- **Entregar sin hacer** (1-3 por ruta): 1126 (Silithus, nivel 57; su objeto sale de una criatura sin lugar, 13301), 1261
  y 3506 (Horda). La guía pone `A1126 E1126` en el mismo paso y la entrega espera sin decir cómo (`prueba_150_jugador`:
  «entregas sin paso de hacer»). Propuesta: `guias.py` deja fuera la misión o pone `H<q>?` con la marca del juego. S.
- **«Habla con el maestro de vuelo»** (30-31 pasos `I=…@pnj` por ruta): se cumple solo al llegar a 10 yd aunque ya
  conozcas ese vuelo. `N.Viaje` ya sabe tus vuelos (`motor/Alfa/Viaje/Aprende.lua:85`, `P.Conocidos`): el paso podría darse
  por hecho. S.
- **«Completa …» opcional sin flecha** (`H<q>?`, 28-36 por ruta): misiones cuyo objeto sale de un guion. Con la misión en
  el registro, `P.DelJuego` ya da la marca del juego; queda bien si el juego la da (revisar en el juego).

## 4. Lo que está bien (no tocar)

- **El motor de guías** (`Motor*.lua`): 0 atorados, 0 bajo su nivel y 0 sin previas en las 10 rutas; lo hecho sale del
  juego; evaluar una guía de 300 pasos cuesta 0,44-0,52 ms (1.5.0). La clave del paso por lo que hace (no por su número)
  deja regenerar sin perder lo omitido.
- **La flecha durante la guía:** 98,4-98,8 % de pasos vivos con destino; la meta de ahora es la de la flecha (1.5.5,
  PL11); candidatos y vendedores elegidos por camino (NAV7/9/10); la marca del juego para misiones sin datos (1.5.5).
- **El rastreador:** casilla, «Lo que sigue», fallidas, pregunta de las de grupo, omitir con Deshacer, Restablecer y
  Empezar desde aquí, «Mientras estás aquí», metas en el mapa (1.5.1-1.5.5). Lo que falta es lo de arriba, no estas piezas.
- **Los paquetes:** 24-64 KB por tramo, catálogo de 6,2 KB, carga a pedido fuera de combate.
- **Sin atadura a Polestar ni datos de webs:** todo lo propuesto sale de VMaNGOS/CMaNGOS, del juego instalado o de la
  API del juego.

## 5. Ideas grandes

**A. Planificador por pueblos con caminos de verdad (L, riesgo medio).** Hoy es un «vecino más cercano» en recta. Propuesta:
(1) costo de viaje entre pueblos con Senderos y la red de vuelos, precalculado una vez (los 400 tramos de la medición
tardaron 73 s); (2) elegir el orden de pueblos por tramo de nivel y, dentro de cada pueblo, el vecino más cercano; (3) una
pasada de mejora (2-opt / mover una entrega a la siguiente visita del pueblo) con las previas como restricción. Meta: viaje
34 % → ≤ 25 % (−12 h de 142), regresos −50 %, viajes «para casi nada» 18 % → < 8 %. Se mide con `experimento.py`.

**B. Caza dentro de la ruta (M-L).** Repartir las 43-50 h de caza en los pueblos donde la guía ya pasa (matar de más
lo que piden las misiones de ahí, con su lugar) y ofrecer mazmorras de tu nivel como paso opcional «con tu manada». Meta:
pasos «Llega a nivel» −50 %.

**C. Guía viva de Forever (L).** Una guía que se arma en el juego con lo que Alfa aprende y lo que dice el juego (registro,
marcas, `C_QuestLine`), para lo que las bases no traen: la Isla Zephras, las 3 líneas de historia del cliente y lo que
Forever cambió. Se junta con la de nivel por zona («Mientras estás aquí»).

**D. Rutas a tu medida (M).** Variantes del plan por estilo: «tranquila» (sin naranjas, más caza en lugares seguros) y
«rápida» (la de hoy), o por clase (las que matan rápido aguantan más naranjas). El catálogo ya admite clases.

## 6. Las 10 más importantes

| # | Hallazgo | Hoy | Meta | Esfuerzo |
|---|---|---|---|---|
| 1 | Misiones de sucesos y de 0 xp en las guías | 21-26 por ruta; 2-4 imposibles en 1-20 por raza | 0 | S |
| 2 | Abrir la guía a medio camino | 17-22 % de pasos atorados (humano 35) | 0 omisiones a mano | M |
| 3 | Cruces y excursiones en 1-20 | enano a Teldrassil al 5, elfo a Elwynn al 7, orco a Mulgore al 4 | primer cruce ≥ 13; −18 % cruces; nivel 10 −9 % | S |
| 4 | «Llega a nivel N» sin lugar | 15-17 pasos, 43-50 h (31-36 %) | 0 sin flecha, con tiempo | M |
| 5 | Ir y venir | viaje 34 %; 17-21 % de viajes largos para ≤ 2 misiones; doble cruce al 59 | sin cruces por una misión; idea A: viaje ≤ 25 % | S / L |
| 6 | Estimado de tiempo | ×5-7 corto en 40-60 | ±25 % | S-M |
| 7 | Forever fuera de las guías | 0 misiones; 4/14 del registro de Toxic sin datos; aprendido = 1 | aprender del registro, generar con lo aprendido, Skyborne en su isla | S-M |
| 8 | Objetivos peligrosos | 54 objetivos 4+ niveles arriba (humano); 54-62 % naranjas en 31-60 | ≤ 15 | S-M |
| 9 | Guías del 29/11 | 16 pasos de un barco reemplazado | regenerar + revisión de huella | S |
| 10 | Atorones finos | 1-3 entregas sin hacer; 30 «habla con el maestro de vuelo» que ya conoces | 0 | S |

Archivos del análisis: `tools/banco/analisis156_guias_flecha.lua` (escena) y `docs/notas-1.5.6/guias/` (scripts y
salidas: `experimento_base.txt`, `experimento_inicio10_lote_banda1.txt`, `escena_flecha_fiel.txt`).
