# 1.5.5 — Análisis de la precisión de la navegación

Solo análisis (no se tocó nada de `src/`, `motor/` ni `tools/` salvo la escena de medición nueva). Punto de partida: las
capturas de Toxic (Alianza, nivel 35, Ventormenta, Casco Antiguo 76.3, 53.8).

## Lo que pasó en la captura, cifra por cifra (reproducido)

| Lo que vio Toxic | De dónde sale | Reproducido |
|---|---|---|
| Agua → un vendedor en Elwynn, con uno **a 7 yd** | La lista de vendedores del catálogo está recortada a los 15 de id más bajo (hallazgo 1): de esos 15 el más cercano en recta es el **PNJ 152 (Villanorte), a 583 yd** | escena: `Of.MasCercano(FuentesDe(159).vende)` = 152 |
| Flecha «**2494 yd** · ≈ 6 min a pie» | Los Senderos dieron «sin camino» (piso falso bajo la ciudad, hallazgo 2) y la flecha cayó a la **red de antes** (bots): sale por la puerta, baja casi a Villadorada y sube a Villanorte. 2494 / 7 yd/s = 356 s ≈ 6 min | red de antes: 2438 yd; Senderos (con el arreglo de C): 1459 yd |
| Ficha del mapa «**2350 yd · ~1 min 44 s**» | yd = el dibujo de la ruta; tiempo = **recta** 584 × 1,25 / 7 = 104 s (fórmula de la 1.5.4) | escena: 104 s |
| Rastreador «**584 yd al sureste · 1 min 23 s**» bajo «Junta 41 de Serviola» | La **recta** al destino de la flecha / 7 yd/s = 83 s; y ese destino es el agua, no la Serviola (hallazgo 5) | escena: «584 yd al sureste» · 83 s |

Escena: `tools/banco/analisis_nav_coherencia.lua` (`ALFA_DIST=dist-analisis-nav python -I tools/escena.py
analisis_nav_coherencia.lua`; imprime cada cifra como `MIDE: ...`, 0 errores). Las medidas de rutas y datos se
hicieron con el buscador real de Senderos en Lua (lupa, como `tools/senderos.py Lua`) y los paquetes de `src/`
(scripts de medición en mi carpeta temporal; el método va en cada hallazgo).

## Resumen por impacto

| # | Hallazgo | Impacto medido | Dueño |
|---|---|---|---|
| 1 | Vendedores del catálogo recortados a 15 (los de id más bajo) | 211 objetos de diario; 25 % de los casos te manda >100 yd más lejos (mediana **+1962 yd**), 16 % **sin vendedor en tu continente** | **nadie** (tools/datos.py; usan Oficios/Conseguir/Enciclopedia) |
| 2 | Senderos sin tu altura escoge el piso falso bajo la ciudad → «sin camino» → red de antes | 1.5.4: 69 % de las calles de Ventormenta, 84 % de Orgrimmar, 33 % de Entrañas | **C (ya arreglado en el árbol)** |
| 3 | Cualquier fallo de Senderos cae a la red de antes **sin volver a intentar** | red de antes: mediana 1,49× la recta, p90 3,17× (Senderos: 1,17× / 1,92×); 4 de 42 viajes «lejos» | **nadie** (B: Seguir.lua / C) |
| 4 | Tres fórmulas de distancia y tiempo (flecha, rastreador/Hoy, ficha del mapa) | 356 s vs 83 s vs 104 s para el mismo destino | ficha: **A (hecho)**; rastreador y Hoy: **nadie** (D) |
| 5 | La flecha va a otra meta del paso y el rastreador pone su distancia bajo la meta de arriba | 72 % de los reactivos de oficio no tienen lugar en `AlfaDatos.Fuentes` | **nadie** (D) |
| 6 | Nadie emite `STEP_CHANGED`/`GUIDE_CHANGED` desde la 1.5.0: un destino puesto por otro módulo nunca le devuelve la flecha a la guía | reproducido: la guía pasa al paso 2 y la flecha sigue en «Llévame» | **nadie** (B: Viaje.lua) |
| 7 | El vendedor/instructor de una guía de oficio se elige **una vez**, al armarla, y se congela | — (por diseño del código) | **nadie** (D) |
| 8 | `AlfaDatos.MejorFuente` no mira la distancia; el «vendedor» es `vende[1]` (id más bajo); un botín al 100 % le gana a comprar | «Guíame» al agua → un PNJ de Trabalomas; «Mis planes» lo vuelve «Junta» agua | **nadie** (Núcleo + D) |
| 9 | «Compra» sin lugar fijo busca primero botín y objetos del mundo | «C159x5» en Casco Antiguo → una caja (5,88 %) a 50 yd, con un vendedor a 7 yd | **nadie** (D) |
| 10 | El más cercano se elige en recta (a través de murallas) | entrenadores: 2 de 100 casos; agua con lista completa: 0 de 13 | baja; D |
| 11 | ETA sueltas: recta/7 con o sin ×1,25, ×35 por % de mapa | ±25 % entre pantallas | varios |
| 12 | Los lugares de la guía solo se recalculan con eventos, no al moverte | — | D |

---

## 1. Vendedores recortados a 15 en el catálogo (el agua de Villanorte)

**Síntoma.** «Compra 5 de Agua…» manda a Villanorte (583 yd en recta, 2494 yd caminando) con un vendedor a 7 yd. Un
elfo de la noche en Darnassus que necesita hilo, viales o especias: la flecha a **otro continente**.

**Causa.** `tools/datos.py:820` escribe en `fuentes` (Alfa_Datos_Objetos) `sorted(f["vende"])[:FUENTES_TOPE]` con
`FUENTES_TOPE = 15` (`:525`): los 15 vendedores de **id más bajo** (casi todos de Elwynn, Páramos de Poniente y
Crestagrana). `AlfaDatos.FuentesDe(item).vende` (`src/Alfa_Nucleo/DatosPropios.lua:1659`) los da tal cual. Lo usan:
- Oficios: `vendedores()` prefiere `FuentesDe` (`src/Alfa_Rutas/Oficios.lua:271-275`) → `compraDe` (`:287-299`) →
  `Of.MasCercano` (`:244-268`) y `Of.Candidatos`.
- Conseguir: `t.vende` (`src/Alfa_Rutas/Conseguir.lua:121-125`) → `Cs.Vendedor`.
- Enciclopedia: `fuentesDe` (`src/Alfa_Enciclopedia/Datos.lua:150`) → «Lo venden» y «Guíame».
- Rutas `Datos.lua:189` (respaldo) y Comercio `Lista.lua:294`.

`AlfaDatos.Fuentes(item).vende` (Alfa_Datos, «objetos») sí trae la lista entera (192 para el agua), pero solo para
objetos de misión.

**Medido** (todos los objetos del catálogo con 15 vendedores y más en `vende` de Alfa_Datos; 10 lugares de cada
facción, recta, vendedores de tu facción): **211 objetos** recortados (agua 15 de 192, leche 15 de 150, hilo basto 15
de 102, vial vacío 15 de 108, especias suaves 15 de 69, fundente, pico de minero, cuchillo de desuello, tintes...).
De 4216 pares (objeto, lugar): **1055 (25 %)** te mandan a más de 100 yd de más (mediana +1962 yd, p90 +10 687 yd) y
**675 (16 %)** no tienen ningún vendedor en tu continente (Kalimdor de la Alianza; Orgrimmar para fundente fuerte,
sal, leña, vara de cobre). Ejemplos (recortado → completo, en recta): agua en Costasur 5462 → 20 yd; vial vacío en
Forjaz 4133 → 83 yd; Ventormenta Casco Antiguo 583 → 7 yd.

**Arreglo.** En `tools/datos.py` no recortar `vende` (la lista es de ids, ~200 × 211 objetos ≈ 40 KB más), o mejor: que
Oficios/Conseguir/Enciclopedia pidan los vendedores a un índice al revés de la tabla `vende` de Alfa_Datos (961
comerciantes, lista completa): `AlfaDatos.Vendedores(item)` armado una vez, fuera de combate. Riesgo bajo; volver a
correr `legal.py --huellas` si cambia el paquete. Prueba: el agua en Casco Antiguo = PNJ 1328.

## 2. El piso falso bajo la ciudad (el rodeo hasta Villadorada) — equipo C, ya arreglado

**Síntoma.** En Ventormenta la flecha sale por la puerta principal y baja casi a Villadorada; la línea arranca rara.

**Causa.** Sin tu altura (`V.Altura()` nil: `UnitPosition` sin z) Senderos escoge el piso de salida con
`IsIndoors()` (`motor/Alfa/Viaje/Senderos.lua:503-543`, `cercanos`): afuera → el piso que «no es de edificio». En
Ventormenta las calles son un edificio del juego (piso a z 103, zona 1) y debajo hay terreno a z 59 en una zona sin
salida (zona 8). Medido en Casco Antiguo: celda (3082, 2000) con capa 0 z=59 «afuera» zona 8 y capa 1 z=103
«edificio» zona 1. Con «afuera» la salida es la zona 8 → `mismaZona` → «sinCamino» al instante → `V.Camino` cae a la
red de antes (`Senderos.lua:1067-1087`).

**Medido** (rejilla cada 4 % del mapa de cada capital, solo puntos con camino; 1.5.4 contra el árbol de ahora):
Ventormenta 80 de 116 (69 %), Forjaz 197 de 280 (70 %, aunque adentro `IsIndoors()` suele ser verdad), Orgrimmar 107 de
128 (84 %), Entrañas 67 de 204 (33 %), Darnassus 14 de 229 (6 %), Cima del Trueno 0. Con el arreglo de C
(`Senderos.lua:691-704`, en el árbol de trabajo; «si el piso adivinado no se une con la llegada, cuentan los otros pisos»): **0 en todas**, y
Casco Antiguo → Villanorte da 1459 yd (antes 2438 por la red de antes).

**Queda (para C):** con altura del juego distinta del piso (z 80 en Casco Antiguo) se escoge el piso de z 59 y el
arreglo no entra (`b.z1 ~= nil`). Sugerencia: aplicar el mismo respaldo también con `z1` cuando la zona no se une.

## 3. La caída silenciosa a la red de antes, sin volver a intentar

**Síntoma.** La flecha hace rodeos por los caminos de los bots (de pueblo en pueblo) todo el viaje; la línea sale con un
tramo recto hasta el punto de bots más cercano (puede cruzar muros).

**Causa.** `Seguir.lua:591-640` (`porCamino`): si Senderos falla («sinCamino», «lejos», «sinDatos», «combate»), `V.Camino`
devuelve la red de antes con `Se.fuente = "red"`. Solo se vuelve a pedir si `V.SenderosPendiente(pc)` (paquete aún
por cargar o recién entrado: `:629-631`); si no, se sigue la red hasta salirse **160 yd** de ella (`FUERA_RED`, `:507`).
Además `fallos` guarda el fallo 180 s / 36 celdas («sinCamino») o 120 s / 30 celdas («lejos») (`Senderos.lua:549-554`).
La red de antes (`motor/Alfa/Viaje/Datos.lua:463-525`) va de ti en recta a **un** punto de bots y luego por sus lados.

**Medido** (42 viajes reales: dentro de ciudades, salidas, pueblos vecinos, túneles, puentes, cuevas; Senderos de ahora
contra la red de antes, Dijkstra sobre `Caminos.lua`): Senderos encuentra 38 de 42; largo/recta **mediana 1,17, p90
1,92**; >1,3× en 7, >2× en 2 (Nido del Águila 111 yd → 236; Kargath → Punta de Torio 1,92×, de terreno). Red de antes:
**mediana 1,49, p90 3,17**. Senderos fue >1,15× más largo que la red solo en 1 de 36 (Nethergarde → Portal Oscuro 1,56
contra 1,40). «Lejos» (tope de 120 000 nodos): Menethil → Thelsamar (2695 yd en recta), posada de Alterac → grifo de
Entrañas (1475), Encrucijada → Campamento Taurajo (4862), Astranaar → Splintertree (2276): ahí la flecha usa la red
(2,24×, 3,02×, 3,63×, 1,27×). Referencia de C (1.5.2): contra los caminos de los bots, mediana 0,95–0,96, p90 1,06–1,08.

**Arreglo** (B en `Seguir.lua`, o C): si el camino es de la red **por un fallo** de Senderos, ponerle `ca.reintento` al
moverte 60–100 yd o a los 20–30 s (la salida cambia de celda/piso y el fallo guardado ya no aplica); y que
`/alfa viaje` diga la fuente. Para «lejos»: probar con tope mayor solo fuera de combate o en dos mitades. Riesgo:
más búsquedas (ya van en pedazos de 3 ms). El planificador (`Ruta.lua:162-170`) cuenta cada caminata como recta ×1,25
salvo la directa ya medida (`P.Rodeo`, `:205-210`): con «lejos» no hay rodeo medido y caminar parece barato.

## 4. Tres distancias y tres tiempos para el mismo destino

| Dónde | Distancia | Tiempo | Archivo |
|---|---|---|---|
| Flecha | lo que queda **por el camino** (Senderos o red), `V.Muestra` | caminando sin otros tramos: `dist / V.Velocidad(estado)` («≈ 6 min a pie»; moviéndote, tu velocidad de acercamiento); con tramos: `S.Remaining` (caminata ×1 si va por camino, ×1,25 si es recta) | `motor/Alfa/Nav/Arrow.lua:2450-2482`, `:2563-2570`; `Seguir.lua:480-499` |
| Rastreador y Hoy (`AlfaRuta.Distancia`) | **recta** al destino final (`V.Desfase`), menos su área | recta / **velocidad de ahora** (`GetUnitSpeed`; parado = 7), sin ×1,25; solo si pasa de 60 s | `src/Alfa_Rutas/Rastreador.lua:1220-1261`, `:1274-1281` |
| Ficha del mapa (1.5.4) | el dibujo de la ruta desde tu avance | **recta ×1,25 / velocidad** (una caminata) | `src/Alfa_Mundo/Trayecto.lua` (HEAD) |

Para la captura: 356 s / 83 s / 104 s. **Equipo A ya lo arregló en la ficha** (`Tr.ComoLaFlecha`: la última muestra de la
flecha y `S.Remaining`). **El rastreador y Hoy siguen con la recta** (nadie lo tiene): que `Rs.Distancia` use lo mismo
que la ficha (si B expone `V.UltimaMuestra() -> est, yardas, medido`, los dos la leen) y deje la recta solo para el
rumbo. Riesgo: el latido del rastreador compara `dn/dw` para no repintar (`sinCambio`, `:1308-1319`): comparar también
la distancia del camino.

## 5. La flecha va a otra meta del paso; el rastreador no lo dice (Serviola contra agua)

**Síntoma.** El rastreador enseña «Junta 41 de Serviola…» con «584 yd al sureste · 1 min 23 s» y la flecha apunta al agua.

**Causa.** `G.Destino` (`src/Alfa_Rutas/MotorFlecha.lua:25-38`): si la meta de ahora (`v.actual`, la primera abierta)
no tiene lugar, toma **otra meta abierta con lugar** sin avisar. La Serviola (4603) no tiene fila en
`AlfaDatos.Fuentes` (solo objetos de misión) → «juntar» sin lugar (`MotorPasos.lua:901-903`). El rastreador pinta la
línea de la flecha siempre que hay paso vivo (`Rastreador.lua:2716` y `:2804-2806`, `ui.conFlecha = live ~= nil`; el
comentario supone que «la flecha va al paso que se ve»), bajo la meta de arriba.

**Medido.** Escena: `v.actual = 1` (Junta Serviola, sin lugar), `G.Destino()` → meta 2 (agua), `DestinoActual().goalIndex
= 2`, rastreador «584 yd al sureste» · 83 s. De los 434 reactivos de las recetas, **311 (72 %) no tienen fila en
`AlfaDatos.Fuentes`** (188 de ellos sí tienen PNJ/objeto/vendedor en el catálogo; 42 se pescan y solo 13 tienen fila).

**Arreglo** (D): (a) el rastreador pinta la línea de la flecha solo si el destino es de la guía y de la meta que se ve
(`AlfaGuia.EsMiDestino(t)` y `t.goalIndex == v.actual`); si no, «La flecha va a: <etiqueta>» o resaltar la meta a la
que va; (b) que la meta «actual» de la vista sea la que tiene lugar cuando la primera no lo tiene (o al revés: darle
lugar a «juntar» con `FuentesDe` —PNJ y objetos— y, si se pesca, la zona de `Alfa_Pesca`). Riesgo bajo.

## 6. Un destino de otro módulo nunca le devuelve la flecha a la guía

**Síntoma.** Usas «Llévame» (Comercio, Recolección, Enciclopedia), un clic en el mapa o un pin; avanzas la guía y la
flecha sigue yendo al lugar de antes mientras el rastreador muestra el paso nuevo (con la distancia de ese otro lugar).

**Causa.** `motor/Alfa/Viaje/Viaje.lua:208-215` suelta lo «puesto a mano» con `STEP_CHANGED` y `GUIDE_CHANGED`, los
mensajes del motor viejo. Desde la 1.5.0 **nadie los emite** (grep en `src/`, `motor/` y el build: solo oyentes). El motor
propio emite `ALFA_GUIA_PASO`/`ALFA_GUIA` (`MotorPasos.lua:721`). `P.Flecha` respeta el destino ajeno
(`MotorFlecha.lua:57`). Solo los viajes con `V.Empezar` terminan solos al llegar (casi ningún módulo lo usa).
También dejan de oírse en `Alfa_Recoleccion/Junta.lua:103`, `Alfa_Inicio/Inicio.lua:2791` y `motor/Alfa/UI/Options.lua:1343`.

**Medido.** Escena, paso 4: «Llévame (de otro módulo)», la guía pasa al paso 2 y la flecha sigue en «Llévame»; al emitir
`STEP_CHANGED` a mano, vuelve a «Ve a Ventormenta».

**Arreglo** (B): en `Viaje.lua` oír también `ALFA_GUIA_PASO` y `ALFA_GUIA` (o que `MotorPasos` emita los dos viejos y así
despiertan también Junta, Inicio y Options). Riesgo: lo puesto a mano se suelta al cambiar de paso, que es lo que dice
el diseño; seguir a un lobo ya usa `V.Retener` (`Alfa_Manada/Seguir.lua:141`). Revisar los demás que esperan quedarse.

## 7. El vendedor de una guía de oficio se congela al armarla

**Causa.** `Of.Instalar` arma la guía al abrirla (`Oficios.lua:631-648`): `compraDe` elige `npc = Of.MasCercano` desde
donde estabas, y `Guias.meta` (`src/Alfa_Rutas/Guias.lua:122-150`) convierte los `candidates` en **un** punto fijo
(`o.mapa, o.x, o.y`) con `candidato()`; el motor devuelve ese punto primero (`MotorPasos.lua:831-840`) y nunca vuelve a
elegir. Además `c.npc = c.npc or k.npc` deja el PNJ de `MasCercano` aunque el lugar sea de otro candidato (la
etiqueta y el lugar pueden ser de PNJ distintos).

**Arreglo** (D): guardar los candidatos (puntos del mundo) en la meta y elegir el más cercano en `P.Lugar` al hacer la
vista; `c.npc = k.npc`. Riesgo bajo (la vista ya se rehace con cada evento).

## 8. `AlfaDatos.MejorFuente`: sin distancia, el vendedor de id más bajo, el botín al 100 % gana

**Causa.** `DatosPropios.lua:1331-1344`: la fuente de mayor porcentaje; un botín al 100 % le gana a comprar; si gana
comprar, es `f.vende[1]` (el id más bajo), sin mirar dónde estás. Lo usan Comercio «Guíame» (`Alfa_Comercio/Lista.lua:346`,
luego el lugar más cercano **de ese PNJ**), Pesca (`Alfa_Pesca/Ventana.lua:200`) y «Guíame» de Mis planes y Conseguir
(`Guias.lua:401-418`, `G.PasosObjeto`).

**Medido.** `MejorFuente(159)` = PNJ 3577 (botín 100 %) en Trabalomas (wx −155, wy 820); `G.PasosObjeto(159, 5)` arma
«collect» (Junta agua) y el motor la busca en el botín. Para un objeto sin botín al 100 %, «el comerciante más
cercano» (dice la nota del paso) es en realidad el de id más bajo.

**Arreglo** (Núcleo/D): `MejorFuente(item, desde)`: si se compra (`ObjetoInfo.compra > 0` o hay vendedores), comprar al
más cercano de la lista completa; el botín solo si no se vende. Riesgo: Pesca y Comercio esperan la forma de hoy
(`{tipo, id, pct}`): mantenerla.

## 9. «Compra» sin lugar fijo busca botín y objetos del mundo primero

**Causa.** `MotorPasos.lua:794-802` (`deObjeto`): PNJ que lo sueltan y objetos del mundo; los vendedores solo si no hay
ninguno. Se usa para «comprar» y «juntar» por igual (`:901-903`). El formato (`docs/notas-1.5.0/formato-guias.md`) dice
«comprar = el vendedor más cercano».

**Medido.** Escena: «C159x5» desde Casco Antiguo → el objeto del mundo 3662 (5,88 %) a 50 yd; el vendedor 1328 está a
7 yd. Hoy no pasa en las guías generadas (no traen «C») ni en Oficios (traen lugar), pero sí en cualquier «comprar»
nuevo sin `@`.

**Arreglo** (D): para «comprar», vendedores primero (lista completa) y luego lo demás. Riesgo nulo.

## 10. «El más cercano» en recta (a través de murallas)

Con la lista completa la recta casi siempre acierta: entrenador de clase en 7 lugares de cada facción, **2 de 100**
elegían uno >100 yd más lejos a pie (Casco Antiguo, brujo → Villanorte 1505 yd contra el de Ventormenta 906; Razor
Hill, mago); agua: 0 de 13. Es el mismo patrón del agua: Villanorte queda «cerca» de Casco Antiguo por encima de la
muralla. Arreglo barato (D): de los 3–4 más cercanos en recta, ordenar con `N.Viaje.Estimar` (ya lo hacen
`Comercio/Reponer.lua:409-414` y `Rutas/CercaBuscar.lua:199`), fuera de combate.

## 11. ETA sueltas por Alfa

Recta / 7 yd/s sin ×1,25: `Rutas/Base.lua:249-266` (`M.LineaRecta`: lo usan Viaje, Datos, Indice, DeDonde, Grifo,
Conseguir, CercaBuscar, Plan), `CercaMisiones.lua:176`, Enciclopedia y Mazmorras (`A_PIE = 7`). Con ×1,25:
`Cerrar.lua:535` (y `:539`: «1 % del mapa ≈ 35 yd», muy burdo en mapas chicos), `Grifo.lua:138`,
`Recoleccion/Llevar.lua:526`. Con el buscador: Reponer y CercaBuscar. Ninguna (salvo la flecha) usa tu montura.
Sugerencia: una sola `N.Viaje.Segundos(desde, hasta)` barata (recta × factor de la zona ya medido por Senderos, a tu
velocidad de estado) para listas, y `Estimar` para lo que se elige.

## 12. Seguimiento en vivo: cada cuánto se actualiza cada cosa

| Qué | Cada cuánto | Nota |
|---|---|---|
| Flecha (rumbo, distancia) | 0,05 s cerca; 0,12 s a más de 400 yd; 0,25 s parado; 0,15 s en otros modos (`Arrow.lua:62-67`) | giro suavizado (12/s, tope 3,5 rad/s) |
| Camino a pie de la flecha | se pide al empezar, al salirte 45 yd (Senderos) / 160 yd (red), cada 2 s como mucho | con la red, ver hallazgo 3 |
| Plan de tramos | se revisa cada 3 s caminando; se rehace a los 30 s y 50 yd, solo si cambia de vuelos/barcos (`Seguir.lua:419-446`) | |
| Rastreador / Hoy | 1 s (`N.Ticker("rutas.rastreador", 1)`, `Rastreador.lua:1737`) | recta (hallazgo 4) |
| Mapa de Alfa | se redibuja al moverte 4 yd; la ruta se rearma por versión o cada 2 s; A: la punta sigue a tu marca cada cuadro | A |
| Lugar de las metas de la guía | **solo con eventos** (diario, bolsas, nivel...: `P.Evaluar`, `MotorPasos.lua:654-742`) | el «punto más cercano» (de una criatura, de quien da la misión) no cambia al cruzar la zona; sugerencia: rehacer la vista del paso vivo al moverte 150 yd |

Ciudades y edificios: todas las distancias van en yardas del mundo (continente), así que pasar de Elwynn a Ventormenta
no cambia nada; lo único sensible era el piso de Senderos (hallazgo 2). Montar: la velocidad entra en la clave del plan
(`Ruta.lua:429-435`), se replanea. Vuelos: la flecha se esconde, `S.despegue` cuenta el vuelo, al aterrizar se replanea.

## Coherencia con varias guías y planes

- La flecha la manda, de arriba abajo: lo **sostenido** (camino a tu cuerpo) > lo **puesto a mano** por cualquier módulo >
  la guía activa (`Viaje.lua:115-154`). La guía pone su propio destino también como «a mano» (`MotorFlecha.lua:78`), y
  respeta cualquier otro (`:57`). Con el hallazgo 6, ese otro no se va nunca solo.
- Dentro de un paso, la flecha va a la meta de ahora o, si no tiene lugar, a otra (hallazgo 5).
- El rastreador enseña la guía activa y la distancia de **lo que sea** que siga la flecha.
- D publicó `nav.goals` (`Alfa_Rutas/MetasMapa.lua`): las otras metas del paso en el mapa, menos la de la flecha. Ayuda a
  ver a dónde va cada cosa, pero no cambia lo de arriba.

## Para revisar en el juego (con la 1.5.5)

1. Casco Antiguo, guía de Cocina con agua por comprar: ¿el vendedor de al lado (tras el hallazgo 1) y el camino por las
   calles (C, 2)?
2. En Orgrimmar y Ventormenta, «Llévame» a algo fuera de la ciudad: la línea y la flecha por las calles, no por la red
   de los bots; `/alfa viaje` debe decir «senderos».
3. Un paso con «Junta» sin lugar y «Compra» con lugar: ¿qué dice el rastreador bajo la meta?
4. «Llévame» desde Comercio y luego avanzar la guía: ¿la flecha vuelve a la guía?
5. Rastreador, flecha y ficha del mapa: la misma distancia y el mismo tiempo (± redondeo).
