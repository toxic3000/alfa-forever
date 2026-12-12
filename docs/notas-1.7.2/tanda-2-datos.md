# Tanda 2, equipo «datos» (puntos 14 a 17) — 12/12/2026

Todo se midió con las mismas escenas antes (HEAD) y después: `analisis172_sindatos.lua` (14 y 15, `ALFA_BANDO`),
`analisis172_nadie.lua` (16, `ALFA_BANDO` y `ALFA_NIVEL`) y `prueba_150_jugador.lua` (17, `BANCO_CLASE` y `BANCO_RAZAS`).

| | Antes | Ahora | Meta |
|---|---|---|---|
| 14. Misiones que dicen «no se sabe» (Alianza / Horda) | 501 / 515 | **29 / 27** | 250 |
| 14. Las mismas, contadas estricto: sin un lugar en el mapa | 501 / 515 | **318 / 311** | 250 (**no se llega**) |
| 15. «Sin datos» a secas | todas | **0** | 0 |
| 16. Disponibles que nadie da (nivel 36, Alianza) | 113 + 3 | **0** | 0 |
| 17. Pares de niveles junto a tu instructor en que la guía te manda a entrenar, 1–20 | 0 de 191 | **175 de 191** | — |
| 17. Los mismos, 20–60 | 0 de 343 | **294 de 343** | uno cada dos niveles si queda de paso |

## 14. Menos «Sin datos»

**La base.** De las clásicas de cada bando (4 143 y 4 120) tenían un objetivo sin lugar 913 y 855; en 412 y 340 es algo que te dan
al tomarla (no hay nada que buscar). Quedan 501 y 515: el plan decía ~521, con la Alianza. Solo 5 son del 1 al 20; 263, del 51 al 60.

**La meta se cumple solo a medias, y hay que decirlo.** Con un lugar en el mapa salieron ~130 por bando, más 54 que son de un campo
de batalla y las de mazmorra que ya se podían decir (368 → 426). Las otras 318 **no tienen un lugar que poner**: lo que piden se fabrica (108), lo
da otra misión (120), se desencanta, lo suelta alguien que no siempre está… Inventarles un punto sería peor. En 289 de ellas
ahora se dice exactamente cómo se consigue; de verdad no se sabe en 29.

**Qué se hizo** (`tools/metas.py`, lo llama `datos.py`; sale `src/Alfa_Datos/Metas.lua`, **16,2 KB**, dentro de los ~40 KB):
1. *Las partes:* viene dentro de otro objeto o se arma con otros que sí tienen lugar.
2. *La zona que marca el juego* (`quest_poi` de CMaNGOS Classic-DB, GPL-3.0): solo si la misión se entrega donde dicen nuestros datos.
3. *El foco:* lo que te dan se usa en un lugar (llenar un frasco en un pozo) y hay un objeto del mundo que es ese foco.
4. *La manera* (12 formas): se fabrica, lo da otra misión, se pesca, se desuella, se desencanta, sale al usar otro objeto…
- En el juego: `AlfaDatos.Meta`, `AlfaDatos.Manera`, y la flecha de la guía también las usa (`MotorPasos.lua`).
- Lo que vende alguien de tu bando ahora lleva su lugar (5 misiones).
- Lo que te dan al tomarla ya no cuenta como algo que buscar: 837 objetivos, con 4 raros (7907, 7927, 7928, 7929: cartas de la feria).

**Comprobado.** De 4 583 vértices de `quest_poi` de misiones de matar cuyo lugar ya se sabía, 98 % cae a 150 yd o menos de una
criatura de las que pide. A mano: 193 fichas de zona; partes 30, 272, 654, 746, 1195, 2459, 3924, 4513, 5051, 5149; focos 1944, 4201, 5247,
7029, 7041, 8196, 8243, 8246; de mazmorra 2770, 4867, 5384, 7786, 8560, 8933, 8999 a 9022. Lo que se vio mal está en `POI_NO`.

**Lo que salió de más (medido por el coordinador al cerrar la tanda, `analisis172_subir.lua`):** los planes para subir de nivel ya cuentan las misiones de
llevarle algo a alguien, que antes se saltaban por «sin datos». En 24 lugares de los dos bandos, niveles 2 a 43: 563 → 615 misiones, 749,218 →
859,980 de experiencia en casi los mismos minutos (3,182 → 3,055). Por hora, la mitad de los casos gana 15 % o más; 18 mejoran, 5 quedan igual y 1 baja 1 %.
Armar ese plan toma un 15 % más de cuadros (más paradas que ordenar). De paso, `fuenteObjeto` ya no mide los lugares de quien tarda más que el mejor
(el agua del 159 la sueltan 262 criaturas): mismo resultado con un tercio de las cuentas.

## 15. La que no tiene lugar dice qué hacer

En «Mis misiones», en una línea (`src/Alfa_Rutas/SinLugar.lua`), donde antes decía «Sin datos» o «No sé dónde se entrega»:
- cómo se consigue: «Se fabrica con Herrería 125», «Lo da otra misión: …», «Sale al desencantar objetos»;
- si no se sabe, a quién preguntarle: «Pregúntale a …, en Cráter de Un'Goro»; si esa persona está dentro de una mazmorra, «Se entrega
  dentro de Uldaman»; si nadie de tu lado la recibe, la zona de la misión o el título bajo el que sale en tu registro;
- si ni eso: «Tu registro dice a dónde ir». Le toca solo a la que no tiene ni quien la reciba ni zona.
- El nombre llega del juego un momento después: la línea se completa sola.
- **«Llévame»** (el botón que ya estaba): si no se sabe dónde se hace, te lleva con quien la recibe y lo dice; si se sabe cómo se
  consigue, lo dice en vez de «el juego no lo dice». «La más cerca» no cuenta a las de ir a preguntar.
- Sin ventanas, avisos ni ajustes nuevos. «Para después» decía «Sin datos · no sé dónde se hace: no puede entrar»: ahora dice el
  porqué y «no entra en la ruta».

- **«Terminar mis misiones» (lo agregó el coordinador al mirar la foto; venía de antes):** la que se fabrica, se desencanta o la da otra
  misión entraba a la ruta solo con «Entregar», sin nada que dar. Ahora va a «Para después», con su porqué (`it.soloEntregar`, `Cerrar.lua`); si la
  metes tú, entra. La que de verdad no se sabe (las nuevas de Forever) sigue entrando: te lleva con quien la recibe (`prueba_humedales.lua`).

## 16. Las que nadie da

`AlfaDatos.HayQuienLaDe(misión, bando)`, que usan `AD.Elegible` y `Disponible.lua` (motivo nuevo «nadie»: «Nadie la da en el juego»).
**Salió algo más grande que las 113:** Alfa también daba por disponibles las que solo da gente del otro bando. Las bases no traen escrito
el bando de ~2 160 misiones y Alfa no lo miraba en quien la da. Cuenta nueva, guerrero:

| Nivel | Alianza: antes → ahora | nadie la da | del otro bando | Horda: antes → ahora | nadie la da | del otro bando |
|---|---|---|---|---|---|---|
| 10 | 392 → 188 | 92 → 0 | 109 → 0 | 395 → 164 | 92 → 0 | 133 → 0 |
| 20 | 583 → 312 | 96 → 0 | 166 → 0 | 586 → 255 | 95 → 0 | 226 → 0 |
| 36 | 835 → 468 | 116 → 0 | 236 → 0 | 838 → 402 | 116 → 0 | 301 → 0 |
| 50 | 1192 → 719 | 142 → 0 | 310 → 0 | 1190 → 666 | 143 → 0 | 360 → 0 |
| 60 | 1561 → 1002 | 172 → 0 | 344 → 0 | 1557 → 952 | 174 → 0 | 390 → 0 |

(Lo que falta para cuadrar son las que sí toma tu bando pero solo recibe el otro: tampoco se pueden terminar.)

- **La lista completa, con su motivo:** `docs/notas-1.7.2/quitadas-datos.tsv` (misión, nivel, motivo, quién la da, quién la recibe).
- **Nada que exista se pierde.** Se quedan: las de Forever, todas (lo que no se sabe cuenta como que sí); las que empieza un objeto; las de alguien
  que se invoca o está dentro de una mazmorra; las de una fiesta siguen su regla de antes. En cuanto alguien la aprende jugando, vuelve.
- **Son 2 349:** 181 que nadie da, 1 173 solo de la Alianza y 995 solo de la Horda (cada una se quita solo al otro bando).
- **Revisado a mano:** las que nadie da (casi todas son de prueba y están en una sola base; ninguna otra misión las pide antes) y ~115 dadores de
  un solo bando, todos bien: 3641, 870, 5902, 266, 387, 486, 4968, 310, 8821, 1362, 215, 449, 7202, 6622, 376, 1531, 471, 6984, 315, 699, 1436, 330, 6085, 273…
  0 contradicciones con las 459 que sí traen el bando escrito.
- **Un hueco que salió al revisar:** a 10 misiones les faltaba quién la da o la recibe en VMaNGOS y CMaNGOS sí lo trae. Sin eso se habrían quitado
  misiones buenas (2986 «Llamada del agua» de los chamanes tauren, 7462 en La Masacre, 7704). `datos.py` ya las completa: 2986, 7221, 7222, 7462, 7704,
  8793, 8794, 8796, 8797. Es lo único que cambió en `Misiones.lua`.
- **Se quedan 12 a 14 sin lugar de quien la da:** las de los códigos de un refresco de China (8021 a 8026, 9273, 9353) y las de alguien que se invoca.

## 17. La guía recuerda entrenar

**Lo que pasaba de verdad era peor que lo del plan:** los 34 + 3 pasos de entrenar de las guías son opcionales, y en la guía que te sigue (la
de fábrica) un paso opcional **nunca** llegaba a ser el de ahora. En el juego no salía ninguno. Además Inicio prometía «La guía te lleva a entrenar en N
pasos» y no pasaba.

- **Las guías** (`tools/guias.py`): un paso de entrenar por cada dos niveles, la primera vez que la ruta pasa a 300 yd o menos de un instructor.
  De 37 a **227** pasos: 64 hasta el 20 y 163 después. Mismas misiones y mismo orden (`--revisar` en 0).
- **Cuándo te toca** (`AlDia.lua`): cuando te faltan hechizos de este nivel par, el instructor de **tu** clase está a 300 yd o menos, no te desvía más de 300 yd de
  lo que sigue y por el camino son 75 s o menos. Nunca empieza en una pelea, volando ni si pusiste otro destino.
- **Una vez por cada dos niveles:** si lo omites o sigues de largo, no insiste.
- **Una sola voz:** si la guía te lleva, Lya, Inicio y Talentos ya no lo repiten en ese nivel; e Inicio ya no promete un paso opcional: te dice dónde está tu
  instructor, con «Llévame».
- **Medido** con el jugador simulado del 1 al 60: 35 recorridos (las 10 razas con guerrero; cazador, mago, pícaro, sacerdote y brujo con las que los
  tienen). Nunca dos veces en el mismo par.
- **Lo que no cubre:** después del 20 la ruta pasa junto a tu instructor en ~10 de 20 pares (los de mago y sacerdote no-muertos, en 3). En los demás no
  se te manda: sería desviarte. Ahí queda el recordatorio de Inicio. Y con «Seguirla en su orden» tampoco sale: esa va al pie de la letra.

## Riesgos y qué mirar en el juego
- `quest_poi` viene de una versión posterior del juego: si una flecha de «Mis misiones» te deja donde no es, el número de la misión va a `POI_NO` en
  `tools/metas.py`.
- Que al llegar a una ciudad con un nivel par recién hecho, la guía diga «Entrena…» con la flecha a tu instructor, y que al cerrar su ventana siga con lo suyo.
- Que una misión que ves con signo de admiración no diga «Nadie la da en el juego». Si pasa, su número está en la lista de arriba.

## Para el coordinador
- **`Hacer.lua` (no lo toqué):** lo que te dan al tomarla ya no es «sin lugar», así que «Misiones cerca» ve mandados que antes se saltaba (469 en Los
  Humedales, 4581 en Vallefresno: están bien). La 647 (Arathi) lleva reloj de 15 minutos: para que no entre sola a una ruta con otras paradas, `Indice.lua`
  la sigue dando como antes mientras no la tomes. Lo limpio sería pedirlo en `deCerca`: `local pm = q and not q.limit and I.PasosMision(q, desde, ceder)`;
  con el tercer dato, además, esa lectura suelta el cuadro. Así se podría quitar la excepción de `Indice.lua`.
- `tools/huellas.json` se volvió a anotar con todo el árbol: incluye `Andar.lua` y `Transportes.lua` a medio trabajo del equipo de caminos. Cuando
  terminen hay que correr `legal.py --huellas` otra vez.
- `sin_polestar.py` y `datos.py` reescribieron solos `docs/SIN-POLESTAR-INVENTARIO.md` y `docs/notas-1.4.6/datos.md`.

## Cambios chicos en archivos de otros
`Alfa_Nucleo/DatosPropios.lua` (dos tipos y cinco funciones nuevas), `Alfa_Rutas/MotorPasos.lua` y `MotorFlecha.lua` (separar una función), `IrMision.lua`, `Maneras.lua` y
`Alfa_Comodidades/Empieza.lua` (una línea: el motivo nuevo), `Alfa_Inicio/Recordatorios.lua` (una línea), y `Plan.lua`, `Recoger.lua` y `Circuito.lua` (pasan el
respiro a `PasosMision`: lo que venden cincuenta se leía de un tirón). `prueba_150_jugador.lua` acepta otra clase. `prueba_171_previas.lua` usaba dos cadenas de la
Horda (533 y 581) creyendo que eran de la Alianza: ahora usa dos que sí lo son.

## Pruebas
`prueba_172_sin_datos.lua`, `prueba_172_nadie.lua` y `prueba_172_entrenar.lua`: las tres fallan con HEAD. Las 277 escenas del área pasan (todas las `170`, `171` y
`172`, y las que nombran Cerrar, Disponible, Índice, guías o recordatorios).
