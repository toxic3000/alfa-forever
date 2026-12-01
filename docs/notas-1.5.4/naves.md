# 1.5.4 — Equipo A: las otras naves de Forever

Prueba nueva: `tools/banco/prueba_154_naves.lua` (8 pasos). `python -I tools/falla_antes.py prueba_154_naves.lua`:
**falla con HEAD** en los pasos 0, 1, 2, 3, 5, 6 y 7 (las naves no estaban en la red, la ronda no existía, lo
aprendido del barco de Ventormenta salía repetido) y **pasa el 4** (rutas clásicas: mismos transportes y mismos
segundos que la 1.5.3). Con lo de ahora: 0 errores (`ALFA_DIST=dist154-a`).

## Qué averigüé y de dónde (solo el juego instalado, `tools/casc.py`)

TaxiPathNode.db2 + TaxiPath.db2. En el cliente, los barcos clásicos llevan en TaxiPath sus nodos falsos de
transporte (p. ej. el camino 295 va del nodo 50 al 51, el 241 del 34 al 35); los nuevos de Forever van de 0 a 0.
Sin nodos y con paradas (bandera 2) hay exactamente cinco caminos: los dos de la isla (1.5.3) y estos tres.
Todos a z = 0 ± 1 (a ras del agua): **barcos**, no zepelines.

| Camino | Paradas (mapa: x, y del mundo; zona por la rejilla de `tools/mapas.json`) | Tramos (yd → s, con el ajuste 0,955) | Período |
|---|---|---|---|
| 11616 | Auberdine (1: 6548, 942; 1439 30,5/40,9) ↔ Ventormenta, el puerto (0: -8654, 1344; 1453 21,8/56,9) | 1572 yd/79 s; 1265 yd/69 s | 262 s |
| 11167 | Menethil (0: -3709, -575) → Costasur (0: -1103, -555; 1424 50,7/70,4) → Auberdine (1: 6406, 823) → Menethil | 3336/135; 1964/91; 1770/85 | 483 s |
| 11391 | Tanaris (1: -6933, -4951; 1446 68,6/23,0, Puerto Bonvapor) ↔ puerto del este (0: -8232, -5801; zona 2548) | 1561/78; 1588/79 | 272 s |

- **11167 va siempre en el mismo sentido** (es una ronda: el servidor recorre TaxiPathNode en orden):
  Menethil → Costasur → Auberdine → Menethil. Ir de Costasur a Menethil es dar la vuelta por Auberdine.
- **El puerto del este (zona 2548)** tiene dos maestros de vuelo en TaxiNodes, uno de la Horda (3274, montura
  2224) y uno de la Alianza (3275, montura 541): puerto de las dos facciones. Tanaris es Puerto Bonvapor
  (neutral). 11391 va como de las dos (3).
- **Ventormenta, Menethil, Costasur y Auberdine** son puertos de la Alianza: 11616 y 11167 van como los barcos
  clásicos de ahí (facción 1). El cliente no dice la facción de un transporte.
- **TransportAnimation.db2** (1140686, la encontré con `casc.py tablas --buscar`) solo trae elevadores y el
  tranvía; nada de barcos.

## Decisiones

- **11616 (Ventormenta ↔ Auberdine): convive.** Es nuevo; atraca en otro muelle de Auberdine (a ~180 yd del de
  Rut'theran y del de Menethil). Reemplaza en la práctica lo que la 1.4.9 aprendía viéndolo dos veces: un salto
  aprendido que ya hace un transporte de los datos no se suma otra vez (`deDatos` en `P.MezclarAprendido`).
- **11167 reemplaza al barco clásico Menethil ↔ Auberdine (176310, camino 295).** Razones: sus paradas de
  Menethil y Auberdine son **las mismas coordenadas** que las del 295 (dos barcos no atracan en el mismo punto),
  el tramo Auberdine → Menethil es el mismo punto por punto (1770 yd, el mismo cruce de mapa en (5808, 1312)), y
  las paradas del 11167 llevan los avisos de llegada de Forever (10303, 10304, 105951; el resto de los barcos
  vivos tienen la serie 105xxx) mientras el 295 no trae ninguno: quedó en el cliente sin usarse. Consecuencia:
  «Llévame» de Menethil a Auberdine ahora cuenta la vuelta por Costasur (~613 s contra ~334 s de antes). Si en el
  juego el barco directo sigue corriendo, el jugador sube al que llegue primero en el mismo muelle y llega igual.
  `REEMPLAZA` en `tools/viajes.py`; con `--sin-juego` vuelve el 176310.
- **11391 (Tanaris ↔ puerto del este): nuevo**, de las dos facciones.
- **La ronda (formato):** partida en pares de una parada a la siguiente, con **campos opcionales al final** de la
  línea (sin romper lo viejo ni subir el esquema): `tipo;periodo;f;a;b;viaje;vuelta;ronda`. `viaje` = de a a b
  (la parada que sigue), `vuelta` = de b a a dando la vuelta entera (con los 60 s atracada en las de en medio),
  `ronda` = 11167. Ids: camino × 10 + n (111671 Menethil→Costasur, 111672 Costasur→Auberdine, 111673
  Auberdine→Menethil). Un lector viejo ve tres barcos de ida y vuelta normales.
  - `Datos.lua` arma `t.viajeDe = {a, b}`, `t.sigue` (el par que sale de su b), `t.hermanos` y `t.pasaPor` (las
    paradas de en medio de b a a). `P.ViajeDe(t, lado)` y `P.SalidaDe(t, lado)`.
  - `Ruta.lua` cuenta el viaje según el lado (`P.ViajeDe`) y pone `pasaPor` en el tramo que da la vuelta; así
    Menethil → Auberdine es **un** barco (sin la segunda espera de bajarse en Costasur).
  - `Aprende.lua`: la salida de un muelle de la ronda se anota en el par que sale de ahí y sirve para todos
    (`P.Espera` mira `P.SalidaDe`); el muelle donde estás es **el más cercano** (antes el primero de la lista: en
    Auberdine hay tres a menos de 300 yd); al llegar se mira el otro muelle **del barco que tomaste** (no el más
    cercano). Nombres de muelle con `P.ClaveDe`.
  - Tiempos: como la 1.5.3 (30 yd/s, 1 yd/s², ajuste 0,955, un arranque por tramo). Lo que Alfa mide al viajar
    manda después.
- **Muelles en tierra:** una parada a ≤ 40 yd de un muelle conocido usa ese muelle (Menethil y Auberdine de la
  ronda = los de CMaNGOS del 176310). Costasur, el puerto de Ventormenta, Tanaris y el puerto del este usan la
  parada del barco (en el agua, junto al muelle): la flecha llega a 40 yd.

## La flecha y el mapa

- `Seguir.lua`: la tarjeta ya decía «Toma el barco a %s» y «Camina hasta el barco» (sin cambios). En la ronda
  dando la vuelta: `leg.paradas` (los nombres de en medio) y `leg.paraEnMedio`; `Arrow.DatosTarjeta` agrega a la
  nota «Para antes en %s: quédate a bordo» (o «...en otro muelle...» si no sabe el nombre) y, a bordo, «No te
  bajes en %s» en lugar de «A bordo».
- `Barcos.lua` (horarios en el mapa) y `PinesViaje.lua` (maps.docks): de la ronda, **un pin por muelle** (el lado
  a de cada par; antes saldrían dos encimados) que dice a dónde sigue: «Costasur › Auberdine».
- El aviso de barcos (`Alerts.lua`) no necesitó cambios: lee el tramo de la flecha y `X.NextDeparture`, que ya
  cuenta el viaje según el lado.
- Textos nuevos (3, inglés en `motor/Alfa/Viaje/Textos.lua`; 7 idiomas en `textos/<loc>/Alfa_1.5.4-naves.json`).

## Archivos

`tools/viajes.py` (`transportes_del_juego` general, `juntar_del_juego`, `FACCION_JUEGO`, `REEMPLAZA`,
`MUELLE_IGUAL`, formato con `vuelta;ronda`), `src/Alfa_Viajes/Transportes.lua` y `LEEME.md` (regenerados),
`motor/Alfa/Viaje/Datos.lua`, `Aprende.lua`, `Ruta.lua`, `Seguir.lua`, `Textos.lua`, `motor/Alfa/Nav/Arrow.lua`,
`src/Alfa_Rutas/Barcos.lua`, `src/Alfa_Mundo/PinesViaje.lua`, `tools/banco/prueba_154_naves.lua`,
`textos/<loc>/Alfa_1.5.4-naves.json`. **Fuera de mi lista:** `tools/huellas.json` (lo reescribe
`python -I tools/legal.py --huellas`: una línea, la de Transportes.lua). `tools/casc.py` sin cambios.

## Escenas viejas

- Las 71 escenas del banco que usan N.Viaje / Alfa_Viajes / la flecha / Barcos / PinesViaje (todas las
  `prueba_*.lua` que los nombran, sin `prueba_ajustes`): 0 errores en `dist154-a` (la única falla fue la mía, el
  paso 7, antes de escribir `deDatos`).
- Después del último cambio (`deDatos` en Aprende.lua), otra vez en `dist154-a2`: prueba_149_viaje,
  prueba_149_viaje_borde, prueba_150_flecha, prueba_151_navegacion, prueba_150_rutas_sanas, prueba_153_zephras,
  prueba_152_senderos, prueba_149_flecha, prueba_141_viaje, prueba_150_o3b_mapa, prueba_150_o3c_rutas,
  prueba_138_avisos: todas en 0.
- Rutas clásicas sin cambio (paso 4, mismos segundos que la 1.5.3): Orgrimmar > Entrañas 458 s (zepelín 164871),
  Trinquete > Bahía del Botín 358 s (20808), Menethil > Theramore 395 s (176231). Cambia a propósito Menethil >
  Auberdine (334 → 613 s, por Costasur; ver «Decisiones»).
- `revisar.py` sin errores, `sin_polestar.py` 0, `legal.py` 0, `textos.py estado` 0 faltan. Sin ajustes nuevos
  (`fabrica.py` no cambia).

## Pendiente

- Nombres de las paradas nuevas: los da el juego (`GetSubZoneText` al pararte en el muelle, como siempre); sin
  haber pisado el muelle, la flecha dice la zona («Laderas de Trabalomas»).
- Si el barco clásico de Menethil a Auberdine sigue en el servidor, volver a sumarlo es quitar la línea de
  `REEMPLAZA` y rearmar (convivirían en el mismo muelle).
- El puerto del este (zona 2548) no está en la red a pie de CMaNGOS: la caminata ahí va por Senderos/recta.

## Para revisar en el juego

1. En Ventormenta, «Llévame» a Auberdine: «Camina hasta el barco» al puerto (al oeste de la ciudad) y «Toma el
   barco a Costa Oscura/Auberdine». ¿El muelle está donde llega la flecha?
2. En Auberdine, «Llévame» a Costasur: debe tomar el barco de Menethil y decir «Para antes en Menethil: quédate a
   bordo»; a bordo, «No te bajes en ...». Anotar cuánto tarda de verdad cada tramo.
3. En Menethil, ¿sigue saliendo un barco directo a Auberdine (sin pasar por Costasur)? Si sí, avisar (se vuelve a
   sumar el clásico).
4. En Gadgetzan, «Llévame» al puerto del este de los Reinos: el barco de Puerto Bonvapor. Con Horda y Alianza.
5. Abre el mapa en Menethil, Costasur y Auberdine: un solo pin de barco por muelle, con «Costasur › Auberdine».
6. Espera una vez cada barco nuevo en su muelle: la tarjeta pasa de «Sale cada ~4-8 min» a la cuenta medida.

## CHANGELOG

- ES: «Llévame» ya conoce los barcos nuevos de Forever: del puerto de Ventormenta a Auberdine, de Tanaris al puerto nuevo del este de los Reinos y la ruta Menethil > Costasur > Auberdine.
- EN: "Take me to" now knows Forever's new boats: Stormwind Harbor to Auberdine, Tanaris to the new port in the east of the Eastern Kingdoms, and the Menethil > Southshore > Auberdine route.
- ES: En el barco que para en varios muelles, la flecha te avisa dónde para antes para que no te bajes antes de tiempo.
- EN: On boats that stop at several docks, the arrow tells you where it stops first so you don't get off too early.
- ES: En el mapa, cada muelle de esa ruta lleva un solo pin que dice a dónde sigue el barco.
- EN: On the map, each dock on that route has a single pin that says where the boat goes next.
