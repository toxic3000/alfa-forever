# 1.5.3 — Equipo B: llegar a la Isla Zephras

Prueba nueva: `tools/banco/prueba_153_zephras.lua` (7 pasos). `python -I tools/falla_antes.py prueba_153_zephras.lua`:
**falla con HEAD en los pasos 0 a 5** (20 líneas: «sin ruta», ningún transporte a la isla, el salto pedía dos veces) y
pasa con lo de ahora (0 errores, `ALFA_DIST=dist153-b`).

## Qué averigüé y de dónde (solo el juego instalado)

- **Las tablas DB2 no tienen nombre en la raíz del juego**, pero cada DB2 (WDC5) guarda en su cabecera el hash de
  su nombre (SStrHash de Storm). Lo comprobé con lo que ya sabíamos: `hash_tabla("Map")` = `bd84cd62` = el de
  Map.db2 (1349477); igual AreaTable, UiMap y SpellEffect. Recorrí la raíz (1 251 160 archivos, ~2 min, solo la
  cabecera de cada uno) y salieron 1 160 tablas; las que usa Alfa van en `TABLAS` de `tools/casc.py`
  (TaxiNodes 1068100, TaxiPath 1067802, TaxiPathNode 1000437, AreaTrigger 1354401, GameObjects 841620...).
- **TaxiPathNode.db2 trae dos transportes que entran y salen de la isla** (caminos de TaxiPath sin maestro de
  vuelo, como los barcos y zepelines; el objeto del transporte no viaja al cliente):
  - **11398**: Reinos del Este ↔ isla. Parada de 60 s en el **Bosque de Argénteos (72.0, 40.1)**, mundo
    (0, 544.8, 424.2), a z=107 (el suelo está a ~20: se aborda en lo alto); parada en la isla en (1848.3, 569.1).
  - **11457**: Kalimdor ↔ isla. Parada de 60 s en **Mulgore (34.3, 26.1)**, junto a Cima del Trueno, mundo
    (1, -802, 366.5), a z=188; parada en la isla en (1952.1, 1017.1).
  - Las dos van por el aire (suben y bajan ~690 yd; los barcos de la época clásica van a 0-2 yd del agua): en la
    red son `zepelin` («Toma el zepelín a …», «Camina hasta la torre del zepelín»).
  - Las zonas salen de la rejilla de `tools/mapas.json` (lo que Alfa midió en el juego con `/alfa mapas`).
- **Tiempos:** la velocidad no viaja al cliente. Usé la de todos los barcos y zepelines de VMaNGOS
  (`gameobject_template` data1 = 30 yd/s, data2 = 1 yd/s²) y la calibré con los seis transportes clásicos: el
  período calculado del camino de TaxiPathNode sale 3-6 % largo contra el de VMaNGOS → `AJUSTE_JUEGO = 0,955`.
  Resultado: período ~364 s y viaje ~125 s cada una. Lo que Alfa mide en el muelle (Aprende.lua, «barco») manda
  después, como con cualquier barco.
- **Maestro de vuelo de la isla:** TaxiNodes 3361 (mapa 2991, (3014.2, 134.7), ambas facciones), pero en
  TaxiPath solo tiene el camino 12018 *de 3361 a 3361* (4 puntos que bajan hacia el nodo: un aterrizaje, quizá de
  un vuelo con guion del servidor). Ningún vuelo de la isla a los continentes en los datos del cliente. No lo agregué
  a Nodos.lua (sin vuelos no sirve para rutas); si el juego lo enseña en el mapa de vuelo, `Aprende.lua` ya lo anota.
- **AreaTrigger.db2:** ninguno en el mapa 2991. Los teletransportes de verdad (a dónde llevan) son del servidor.

## Lo que hice (archivos)

- `tools/casc.py`: arreglos en línea de las DB2 salen como tupla (`Pos[3]` de TaxiNodes/TaxiPathNode);
  `hash_tabla(nombre)`, `TABLAS`, `Casc.tabla_por_nombre` (confirma el hash y, si una actualización movió la tabla,
  la busca de nuevo), `Casc.hash_de`, `Casc.buscar_tabla`, `flotante`; uso suelto `casc.py tablas [--buscar]`.
- `tools/viajes.py`: `transportes_del_juego()`: todo transporte del juego con puntos en dos mapas, uno fuera de
  los continentes, y una parada en cada uno (genérico: lo próximo de Forever entra solo al volver a armar).
  Id en la red = id del camino (11398, 11457). `--sin-juego` para armar sin el juego (sin estos transportes).
- `src/Alfa_Viajes/Transportes.lua` (+2 líneas) y `LEEME.md` (dice que las naves salen del juego instalado).
  Formato y `ESQUEMA` sin cambios. Corrí `python -I tools/legal.py --huellas`: solo cambió la huella de
  `Transportes.lua`; después `LEGAL: 0`.
- `motor/Alfa/Viaje/Aprende.lua` (aprender el cambio de mapa): ya existía el aprendizaje de saltos (pantalla de
  carga que te deja lejos sin nada conocido que lo explique), pero pedía verlo **dos veces**. Ahora un salto **a o
  desde un mapa al que la red no llega** (ni nodos, ni transportes, ni portales) sirve **visto una vez**, y entra a
  la red en ese momento (`P.RedCambio`). Entre mapas ya unidos sigue pidiendo dos (un invocador no se vuelve ruta).
  No toqué `src/Alfa_Nucleo/Aprende.lua` (equipo A).
- Ruta/Tramos/Seguir no necesitaron cambios: el buscador ya cruza de mapa con cualquier transporte y camina dentro
  de cada mapa (en la isla, con Senderos de la 1.5.2).
- Sin textos nuevos (la flecha usa «Toma el zepelín a %s», que ya existe): no hay
  `textos/<loc>/Alfa_1.5.3-zephras.json`. Sin ajustes nuevos (`fabrica.py` igual).

Rutas que salen en el banco (sin vuelos conocidos): Cima del Trueno → isla 523 s (a pie, nave, a pie); Entrañas →
isla 623 s; Orgrimmar → isla por el zepelín a Entrañas y la nave del Bosque de Argénteos (1078 s); Ventormenta →
isla por el tranvía y a pie hasta el Bosque de Argénteos (1703 s, sin vuelos conocidos en la prueba); y de vuelta igual.

## Escenas viejas
- `prueba_149_viaje_borde.lua` usaba la isla (2991) como «un mapa de Forever sin datos»: ahora la isla tiene datos,
  así que su paso usa un mapa inventado (`FOREVER = 2992`). Lo que revisa no cambió.
- Corridas con 0 errores (dist153-b): prueba_149_viaje, prueba_150_flecha, prueba_151_navegacion,
  prueba_152_senderos, prueba_150_rutas_sanas, prueba_141_viaje, prueba_149_flecha, prueba_149_viaje_borde, y las
  57 escenas del banco que usan N.Viaje / Alfa_Viajes (todas en 0).
- También: `revisar.py` (sin errores), `sin_polestar.py` (0), `legal.py` (0).

## Pendiente
- **Facción de las naves:** el cliente no la dice; van como de las dos facciones (3). Las dos paradas están en
  tierras de la Horda (Mulgore, Bosque de Argénteos). Si la Alianza no puede subir, poner la facción en
  `transportes_del_juego` (o que Alfa lo aprenda).
- **Cómo se aborda:** las paradas están en lo alto (z 107 y 188, el suelo a ~20). La flecha lleva al punto en
  2D; si hay una torre o un PNJ que sube, revisar que la caminata llegue a su pie.
- **Otros transportes de Forever en el cliente** (no los agregué: cambian rutas de los continentes y piden una
  revisión aparte): 11616 Ventormenta (puerto) ↔ Auberdine; 11167 Menethil ↔ Costasur ↔ Auberdine (tres paradas:
  el formato de dos lados no lo cubre); 11391 Tanaris (-6933, -4951) ↔ un puerto nuevo al este de los Reinos
  (-8232, -5801). Hoy esos se aprenden al jugar (dos viajes vistos). Con `transportes_del_juego` quitando el filtro
  de «mapa fuera de los continentes» saldrían solos (con cuidado de prueba_149_viaje, que los aprende).
- El vuelo con guion de la isla (camino 12018 de 3361 a 3361) no se sabe de dónde sale; si es un vuelo que te
  sube a la isla, el aprendizaje de saltos de una vez lo anotará solo si la isla quedara sin ruta (ahora tiene las
  naves, así que pediría dos).
- Para el coordinador: ningún archivo fuera de mi lista, salvo `tools/banco/prueba_149_viaje_borde.lua` (premisa
  vieja, arriba) y `tools/huellas.json` (lo reescribe `legal.py --huellas`: solo la huella de Transportes.lua).

## Para revisar en el juego
1. En Cima del Trueno, «Llévame a…» un lugar de la Isla Zephras: la flecha debe decir «Camina hasta la torre del
   zepelín» y luego «Toma el zepelín a Isla Zephras», llevarte a Mulgore (34, 26) y, ya en la isla, seguir a pie.
2. Lo mismo desde Entrañas: la nave del Bosque de Argénteos (72, 40). Anotar si ahí hay una torre y dónde
   se sube de verdad (la parada está ~85 yd sobre el suelo).
3. Espera una vez la nave en su parada: la tarjeta de viaje debe pasar de «Sale cada ~6 min» a la cuenta medida
   (se aprende como cualquier barco). Anotar cuánto tarda de verdad el viaje (la estimación es ~2 min).
4. De la isla, «Llévame» a Orgrimmar o Ventormenta: la vuelta en la nave correcta.
5. Con un personaje de la Alianza: ¿puede subir a las naves? Si no, avisar para poner su facción.
6. Si la isla tiene otra entrada (un vuelo, un portal, un PNJ que te sube), anotarla: es lo que no dicen los datos.

## CHANGELOG
- ES: «Llévame» ya sabe llegar a la Isla Zephras: te lleva a la nave de Mulgore (junto a Cima del Trueno) o a la del Bosque de Argénteos, y de vuelta.
- EN: "Take me to" now knows how to reach Zephras Isle: it takes you to the airship in Mulgore (next to Thunder Bluff) or the one in Silverpine Forest, and back.
- ES: Cuando Forever abre un lugar nuevo al que no hay camino conocido, Alfa aprende cómo llegaste desde el primer viaje.
- EN: When Forever opens a new place with no known way in, Alfa learns how you got there from your very first trip.
