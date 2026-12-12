# Tanda 2, equipo «caminos» (puntos 18 a 21 y 23) — 12/12/2026

Todo se midió antes (HEAD) y después con la misma herramienta y los mismos casos: `tools/senderos_medir.py` (18 a 20, los 27 261
lugares a donde Alfa te puede llevar), `analisis159b_nav_planes.lua` (21) y el juego instalado más el banco (23).

| | Plan | Base de hoy | Ahora | Meta |
|---|---|---|---|---|
| 18. La flecha llega a otro piso habiendo uno bueno al lado | 97 | 98 | **1** | 30 |
| 19. El mapa a pie no tiene suelo ahí | 80 | 39 + 27 en agua honda | **31** + 27 | 40 |
| 20. Su pedazo quedó suelto | 138 | 83 + 57 en agua honda | **36** + 57 | 60 |
| 21. Viajes largos de la Horda por la mejor opción | sin medir | 39 de 40 | **40 de 40** | 38 de 40 |
| 21. Los de la Alianza | 38 de 40 | 39 de 40 | **40 de 40** | — |
| 23. El tranvía | sin ver | horario mal, techo en vez de puerta, no siempre se marcaba | corregido en el banco; **falta verlo en el juego** | visto |

**Con la cuenta del plan, 19 y 20 no llegan** (58 y 93). Esa cuenta suma 84 lugares del fondo del mar, a más de 60 yardas de
hondo, y ahí la flecha ya hacía lo correcto: dejarte en la superficie justo encima. Sin ellos, las dos metas se cumplen.

## La causa que se sospechaba no era

Los 99 modelos que faltaban el 2/12 **no arreglan ninguno** de los 304 lugares. Se volvió a extraer el terreno de los tres mapas
en una carpeta aparte y se comparó lugar por lugar: 0 cambian. **No se tocó `src/Alfa_Senderos_*`.**

## 18, 19 y 20. Llegar por donde se llega a pie

- **Qué se hizo:** una tabla de 90 renglones (3,3 KB) con los lugares donde la altura engaña, y a qué piso se llega de verdad:
  el piso a su altura a dos o tres pasos, la orilla desde donde te dejas caer, el portal del juego que te deja ahí, o la
  superficie donde te zambulles. La arma `tools/senderos_pisos.py armar`; la lee `Se.Llegada` (`Senderos.lua`).
- **En todo el mundo:** 152 lugares cambian, **152 arreglados y 0 empeorados**.
- **MacKreel (2696):** la flecha termina en el puente de donde se brinca, a su altura (83), y no en el fondo del barranco.
- **También:** los magos del Santuario de Ventormenta, por el portal de su torre, y Haleh, por la runa de Mazthoril.
- Si el mapa a pie se vuelve a armar y ahí ya no hay un piso a esa altura, el renglón no cuenta: no puede mandar a un lugar malo.

**Lo que queda, y no se inventa un puente:**
- Dalaran, tras su cúpula: no se entra (la mayoría de lo que queda en las Montañas de Alterac).
- Cosas que flotan (cuatro objetos en -1025, -238 y el PNJ 14990), sin suelo debajo.
- La cantera de la Garganta de Fuego (5844, 8444, 8447 y sus cofres), Faucedraco (2102), la cripta de Wallace y vetas en riscos.
- El único piso mal escogido es el PNJ 8598 (3030, -4598). Otros 6 no tienen nada cerca (cuatro están fuera
  del terreno del mapa).
- Además, 56 lugares tienen su piso bien pero no hay camino a pie que llegue (sin contar Teldrassil, a donde se va en barco): sobre
  todo el Templo Sumergido y Cavernas de Brazanegra, donde se entra buceando, y Dalaran. Se intentó sacar el buceo del terreno del
  juego; la búsqueda no terminó en 30 minutos y se dejó. No están en la cuenta de arriba: es un hueco aparte.

## 21. Los viajes largos

- **El malo de la Horda:** del Pantano de las Penas a las Estepas Ardientes volaba a Flama Cresta creyendo que faltaban 1 499 yd a pie, y
  son 4 078 (hay una sierra). 817 s; ahora vuela a otro lado y son 466.
- **La causa:** lo que se camina de un maestro de vuelo al destino se medía en línea recta hasta la salida de su zona del mapa.
  Ahora cada maestro de vuelo, muelle y portal trae medido lo que cuesta llegar a cada salida (192 lugares, en `Andar.lua`).
- **El plan toma lo que la flecha va midiendo.** Antes, si el camino era el mismo, seguía diciendo el tiempo supuesto al empezar.

| Error del tiempo que dice | Antes: la mitad / 9 de cada 10 | Ahora |
|---|---|---|
| Horda | 7 % / 19 % | **0 % / 6 %** |
| Alianza | 11 % / 22 % | **0 % / 2 a 3 %** |

**Los dos lados**, en 447 caminatas de un maestro de vuelo o muelle a un destino: 91 mejoran y 27 empeoran. Se quedan cortas de más
de 25 %: 63 → **14**. Se pasan de 25 %: 14 → **20** (las peores, junto a Plumaluna, donde se cuenta más caro nadar). El error de
9 de cada 10 baja de 46 % a 21 %.

**Queda:** de un punto cualquiera (una misión, no un maestro de vuelo) la primera parte se sigue midiendo en línea recta. Ejemplo: de
-1511, -2170 a -2087, -2029 dice 641 yd y son 1 305. Afecta al orden de «Tu ruta» en lugares con cerros; es de otra versión.

## 23. El tranvía

**Revisado con el juego instalado** (`TransportAnimation`) y las puertas de VMaNGOS:

| | Decía | Es |
|---|---|---|
| Cada cuánto sale uno de tu andén | 2 min | **1 min 12 s** |
| De puerta a puerta, con la espera | 2 min 22 s | **2 min 4 s** |
| A dónde te lleva la flecha en Ventormenta, viniendo de fuera | el techo de la estación (altura 122) | **la puerta** (92) |
| En Forjaz | la puerta | la puerta |

- **Al salir en Ventormenta** la flecha te creía en el techo y trazaba el camino desde ahí. Ahora sabe dónde te dejó el tranvía
  (vale igual para barcos y zepelines con altura sabida).
- **Si la flecha decía «vuela» y te subes al tranvía**, te mandaba a salir por donde entraste y `rutas.tranvia` no se marcaba. Ahora
  el viaje pasa a ser el tranvía, se marca sola cuando sale y al llegar sigue la flecha. Si lo tuyo queda de este lado, no te manda
  al otro.
- Desde Forjaz y Ventormenta se volvieron a medir las caminatas: 108 que no había (la puerta de Forjaz) y 88 corregidas.

## Peso, memoria y tiempo

| | Antes | Ahora |
|---|---|---|
| Paquete de viajes y tabla nueva | — | +23,6 KB |
| Memoria que se pide al entrar | 55,55 MB | **55,3 a 55,5 MB** |
| Buscar un camino (la mitad / 9 de cada 10) | 88 / 196 ms | 78 / 173 ms (repartidos en cuadros, como siempre) |
| Medir hacia un destino | 31 a 40 / 44 a 57 ms | 32 / 45 ms |

Los tiempos son iguales: la diferencia es ruido de la PC, que corría otras pruebas a la vez.

Las caminatas entre lugares ahora se guardan una vez, no de ida y de vuelta: eso compensó lo nuevo. `prueba_150_carga_entrada` tiene
tope en 56,36 MB; con lo del equipo «datos» sumado queda entre 55,85 y 56,13: **hay poco margen para lo que falta de la 1.7.2**.

## Pruebas

- Nuevas, y fallan con HEAD: `prueba_172_pisos.lua` (6 pasos), `prueba_172_lejos.lua` (7), `prueba_172_tranvia.lua` (5).
- Las del área (viaje, flecha, senderos, guías, planes y todas de la 1.5.8 a la 1.7.2): 182 de 183 bien. La que falla es
  `prueba_172_sin_datos.lua`, en «la 8196, que sí tiene lugar, quedó fuera». Es del equipo «datos», que la estaba cambiando: **falla
  igual quitando todo lo de este equipo**.
- Guardianes: `revisar`, `trampas`, `globales`, `mensajes`, `ajustes_vivos`, `restringidas`, `latidos`, `parecido`, `humo`, `viajes --revisar`,
  `andar --revisar` y `senderos_pisos --revisar`, sin nada nuevo.

## Para el coordinador

- `legal.py --huellas`: cambiaron `Alfa_Viajes/Andar.lua` y `Transportes.lua` (y su LEEME: el origen del horario del tranvía).
- `mapa.py`: archivos nuevos `motor/Alfa/Viaje/LlegadasPie.lua` y `tools/senderos_pisos.py`. `docs/SIN-POLESTAR-INVENTARIO.md` cambió solo por eso.
- `tools/senderos_pisos.py --revisar` (con `.venv`) puede ir en `prueba.py`.
- No hay textos nuevos: no hay `textos2-caminos.json`.
- Si se rearman los Senderos: `senderos_medir.py llegadas --sin-tabla`, `senderos_pisos.py armar` y `andar.py`, en ese orden.

## Cómo volver atrás

- **18 a 20:** quitar `LlegadasPie.lua` de `Viaje.xml`. Todo vuelve a la altura sola.
- **21:** quitar el bloque «puertas» de `Andar.lua` (`V.Agregar("puertas", …)`). El plan vuelve a la línea recta.
- **23:** en `Transportes.lua`, el renglón 176080 como estaba: `3;120000;1;0,-8346.5,514;0,-4840.3,-1330.5;82`.

## Qué mirar en el juego

1. **Puente Thandol, Foggy MacKreel** (misión «MacKreel's Moonshine»): la flecha te deja en el puente roto, arriba, no en el agua.
2. **Ventormenta, el tranvía viniendo de Villadorada:** te lleva a la puerta, por las calles.
3. **Súbete al tranvía aunque la flecha diga «vuela»:** en el andén debe cambiar a tranvía y, al arrancar, `/alfa confirmar` marca
   «El tranvía de Forjaz» sola.
