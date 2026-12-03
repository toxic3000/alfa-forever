# 1.5.7 — Equipo 9 (guías): las guías por caminos de verdad (idea D, parte 1, variante prudente)

Del análisis `docs/notas-1.5.7/analisis-guias.md` (H1, H2, H3, H4, H5). Solo herramientas y lo generado: nada del juego
a mano (`src/` fuera de `Alfa_Guias*`, `motor/`). Sin textos nuevos, sin ajustes ni migraciones.

## Acuerdos y choques
- **Senderos, solo leído.** Los caminos se midieron con `--rev HEAD` (el `Senderos.lua` y los paquetes de la 1.5.6)
  porque el equipo 4 estaba partiendo Senderos en franjas. **Su cambio no me afecta:** el terreno es el mismo (la huella
  por pedazo, `guias.huella_senderos`, da `7e9e7370cf972d6c` con HEAD y con sus franjas). `guias_caminos.py` ya lee las
  franjas (`src/Alfa_Senderos_*/*.lua` y `motor/Alfa/Viaje/SenderosPartes.lua`) para la próxima vez.
- **Datos (equipo 1).** `fuentes/datos/alfa_datos.json` cambió tres veces mientras trabajaba (12:45, 17:10, 17:18, 17:24).
  Las guías se regeneraron al final con el de las 17:24. Con esos datos y SIN caminos el planificador sigue dando
  exacto las guías de la 1.5.6 (huella `7c0787e8973bcd4f`, `python -I tools/guias.py --recta`).

## Qué hice

| Código | Qué | Archivo |
|---|---|---|
| H1, H3 | **Caminos de verdad para el planificador.** Nuevo `tools/guias_caminos.py` (`.venv`, lupa): junta todos los lugares del plan (quién da y recibe, objetivos, maestros de vuelo, muelles, portales, lugares de caza de las rutas en recta) en 1 120 puntos de paso de 150 yd, une cada uno con sus 4 más cercanos y el más cercano de cada octante (≤ 3 000 yd) y mide las 5 876 uniones con `Senderos.lua` sin tope de nodos (202 s con 10 procesos; 5 776 con camino, 82 «sinCamino», 16 «sinDatos», 2 «lejos»). Deja `tools/guias_caminos.json` (109 KB). Volver a correrlo da el mismo archivo (lo comprobé: puntos y uniones iguales). | `tools/guias_caminos.py`, `tools/guias_caminos.json` |
| H1, H3 | **Clase `Caminos`** (Python puro): punto de paso más cercano (≤ 500 yd), Dijkstra por la red desde el de salida (guardado por punto, velocidad y facción), recta × 1,05 hasta 250 yd, × 1,45 sin punto de paso, ajuste × 0,94; caminando nunca menos que la recta. `Jugador.pie_s` la usa en `tiempo`, `_vuelo`, `_barco` e `ir` (para **elegir y para contar**). «A mano» = **340 s** de camino (`LOCAL_S_CAMINOS`, la variante prudente). **Sin el JSON, la recta de antes, bit por bit.** | `tools/guias.py` |
| H2 | **Barcos, zepelín y tranvía del mismo continente** (Rut'theran–Auberdine, Feathermoon, Entrañas–Grom'gol, el tranvía, Menethil–Costasur) y el **portal de Darnassus** (527/542) como saltos de la red, por facción y con el costo de la flecha (`Ruta.lua`: medio período de espera + el viaje medido o un tercio del período; portal 5 s). Sin paso «B» nuevo: la flecha ya los toma. | `tools/guias.py` (`Caminos.cargar`) |
| — | **Regla nueva chica (anti ida y vuelta):** sin nada que aceptar en ningún lado y con todo lo pendiente en el otro continente, se cazan hasta `CAZAR_ANTES` niveles aquí antes de volver a cruzar (`Jugador._cazar_antes_de_volver`, solo con caminos). Sin ella el elfo cruzaba 13 veces (4 de ida y vuelta por una entrega) y `prueba_150_jugador` fallaba (15 cruces con la piedra, tope 14); con ella, 9 y nadie va y viene. Las horas no cambian (159,2 h de media) y la caza máxima queda en 38,3 %. | `tools/guias.py` |
| H1 | **`--revisar`, revisión nueva (la que falla primero):** recorre cada ruta generada paso por paso (aceptar = quien la da, entregar = quien la recibe, hacer = la parte más cercana o el lugar del paso, cazar/vuelo = su lugar; grifo, barco y piedra sin caminar) y cuenta las caminatas con **rodeo grande** (camino de verdad ≥ 2 veces la recta y ≥ 3 min de más): tope **12 por ruta** (`TOPE_RODEOS`). Además «CAMINOS»: ≤ 5 % de lugares sin punto de paso (hoy 0,01 %), falta del JSON = problema, y un aviso si el terreno de Senderos cambió (`caminos_viejos`). | `tools/guias.py` (`revisar`, `andar_paso`, `rodeo`, `huella_senderos`) |
| H3 | `informe` y `tools/guias_resumen.json` con `viaje_h`, `pie_km` (a pie de verdad) y `rodeos` por ruta; `--recta` para comparar sin escribir. | `tools/guias.py` |
| — | Regeneradas `src/Alfa_Guias*` y `tools/guias_resumen.json` (huella `dc4a187b54916f1e`); `python -I tools/legal.py --huellas` (anota también lo de los equipos 1 y 4 que ya estaba en disco). | generados |
| — | Prueba nueva `tools/banco/prueba_157_guias.lua` y escena `tools/banco/analisis157_guias_aldia.lua`; scripts de medida junto al análisis: `docs/notas-1.5.7/guias/d1_contar.py` (recuento con Senderos) y `d1_zonas.py`. | banco, docs |

## Antes y después, medido

Todo contado con **Senderos** (cada caminata medida con el buscador de la flecha; si una nave o el portal sale mucho
antes, eso), con `d1_contar.py recta|base` (mismo método que `contar_senderos.py` del análisis).

| Ruta | Plan antes → después | De verdad antes → después | Plan contra lo real | Rodeos grandes | Cruces | Caza (plan) |
|---|---|---|---|---|---|---|
| Humano | 150,7 → 158,3 h | **167,9 → 157,3 h** | −10,3 % → +0,6 % | 42 → 7 | 11 → 7 | 36,3 → 37,2 % |
| Enano / gnomo | 153,8 → 161,7 | **170,5 → 160,6** | −9,8 % → +0,7 % | 45 → 9 | 8 → 7 | 40,0 → 37,9 % |
| Elfo de la noche | 149,8 → 164,0 | **166,1 → 162,8** | −9,8 % → +0,7 % | 42 → 7 | 9 → 9 | 37,1 → 37,7 % |
| Orco / trol | 147,7 → 155,7 | **160,1 → 154,9** | −7,7 % → +0,5 % | 27 → 2 | 7 → 8 | 32,9 → 36,0 % |
| Tauren | 147,8 → 158,7 | **162,3 → 157,7** | −8,9 % → +0,6 % | 47 → 6 | 6 → 8 | 35,6 → 35,7 % |
| No-muerto | 149,2 → 157,8 | **161,7 → 156,8** | −7,7 % → +0,6 % | 33 → 5 | 7 → 9 | 38,7 → 35,4 % |
| Skyborne (A) | 150,6 → 160,4 | **168,4 → 159,5** | −10,6 % → +0,5 % | 47 → 9 | 11 → 8 | 36,3 → 38,3 % |
| Skyborne (H) | 147,6 → 158,4 | **160,2 → 157,4** | −7,9 % → +0,6 % | 29 → 4 | 7 → 7 | 32,7 → 38,0 % |
| **Media (8 rutas)** | 149,7 → 159,4 | **164,7 → 158,4 h (−6,3 h, −3,8 %)** | **−9,1 % → +0,6 %** | **39 → 6 (5,1 → 0,6 h)** | 8,3 → 7,9 | máx. 40,0 → 38,3 % |

- Las metas del brief: 1-60 de ~165 a ~160 h reales (**158,4**); rodeos grandes ≤ 12 por ruta (**2-9** con Senderos; con
  la revisión de `--revisar`, que reconstruye desde el texto: **3-11**, antes **24-44**); «≈ X h» a menos del 1 % de lo
  real (**+0,5 a +0,7 %**); `--revisar` **0 problemas** (caza ≤ 40 %: máx. 38,3; primer cruce ≥ 13: 13-23; cruces ≤ 14:
  7-9; la primera guía del enano sigue siendo Dun Morogh).
- Caminata de verdad por ruta 53,7 → 45,3 h; km a pie de verdad ~1 290 por ruta (antes ~1 590, del análisis). Más grifo:
  el humano toma 171 vuelos (antes 126): con el camino de verdad, volar sale a cuenta más seguido.
- Los Humedales ↔ Dun Morogh/Forjaz a pie (por encima de la montaña): **5-11 → 0-2** pasos por ruta de la Alianza, y
  los 2 que quedan planean 666-754 s (la vuelta por Loch Modan), no 1-5 min. El tranvía (Ventormenta ↔ Forjaz) entra al
  plan 7-9 veces por ruta y el zepelín Entrañas ↔ Grom'gol 2-5 en la Horda (antes, casi nunca: la recta los ignoraba).
- Paquetes: 29-71 KB (tope 200), catálogo 6,9 KB. `guias.py` tarda ~33 s (antes ~25 s); `--revisar` ~7 s (antes ~5 s).
- Orden: el **44 %** de las líneas de paso de la 1.5.6 queda igual y en su orden (24 % Skyborne H, 60 % elfo).

## Pruebas
- **Falló primero:** `python -I tools/guias.py --revisar` con las guías de la 1.5.6 y el JSON nuevo: **10 problemas**
  («a/humano/1: 41 caminatas con un rodeo grande…», 24-44 por ruta). Con las nuevas: 0.
- `tools/banco/prueba_157_guias.lua` (H1: Los Humedales ↔ Dun Morogh/Forjaz a pie ≤ 3 por ruta; H3: esos pasos planean
  ≥ 400 s): `python -I tools/falla_antes.py prueba_157_guias.lua` → **sí falla con HEAD** (5-11 pasos, de 94 s); con lo
  nuevo, 4 pasos, 0 errores.
- Con `ALFA_DIST=dist157-guias`: `prueba_150_jugador` 0 errores (cruces 7-11 con la piedra, caza 28-32 %, 0 atorados),
  `prueba_156_guias` 0 errores (G2 «Ponerte al día», G3, G4, G5, G7, F3), `prueba_134_guias` 0, `prueba_150_motor_guias`
  0 errores (sola), `prueba_157_guias` 0. `tools/serie150.py --dist dist157-guias`: 8 de 9 bien (el 2, «primeros 15
  minutos» con las guías del humano y el orco, bien); el 5 falla por `Alfa_Nucleo/Experiencia.lua:185` (no es mío).
- `ALFA_DIST=dist157-guias python -I tools/prueba.py` (750 s): **GUIAS: 0 problemas**; el resto de lo que falla no es de
  guías (ver «Para el coordinador»).
- **Quien va a media guía** (`analisis157_guias_aldia.lua`, con las guías de la 1.5.6 sacadas de git en
  `BANCO_GUIAS_VIEJAS`): 6 casos (humano a la mitad de 20-30 y al 30 % de 40-50, enano 10-20, elfo 30-40, orco 20-30,
  no-muerto 40-50). Al abrir la misma guía ya nueva, 26-56 % de sus pasos salen hechos del juego, el paso vivo queda en el
  2-14 (lo que la ruta vieja dejó para después y la nueva hace antes), «Ponerte al día» aparta 0-2 metas y no pregunta, y
  **0 omisiones a mano** al terminarla en los 6.

## Lo que no se pudo / quedó fuera
- **D2** (reordenar por pueblos, menos idas y vueltas): 1.5.8, como dice el plan.
- El costo de los barcos **entre continentes** sigue en 240 s (lo de siempre); probado con el de la flecha: no cambia nada.
- Velocidad montado (11,2 yd/s desde el 40) sigue supuesta: no hay medida del juego.
- Las misiones de Forever aún sin lugar caen a la recta × 1,45 (0,01 % de los lugares de hoy).

## Para el coordinador
- Si `fuentes/datos/alfa_datos.json` cambia otra vez después de esto (equipo 1), vuelve a correr
  `python -I tools/guias.py` y `python -I tools/legal.py --huellas` (las guías salen de los datos; el JSON de caminos no
  hace falta rehacerlo: `--revisar` avisa si más del 5 % de los lugares queda sin punto de paso).
- `tools/guias_caminos.json` **debe subirse con la versión** (`--revisar` falla sin él). Se rehace con
  `.venv/Scripts/python -I tools/guias_caminos.py` (~3,5 min) solo si cambia el terreno de Senderos (`--revisar` lo avisa
  con «GUIAS: aviso: el terreno de Senderos cambió») o muchos lugares de misiones.
- `docs/MAPA.md` sale atrasado en prueba.py (`python -I tools/mapa.py`; hay archivos nuevos de varios equipos, también
  los míos de `tools/banco/`).
- `prueba.py` con mi build (17:40, con lo que los demás equipos tenían a medias en disco): lo que falla **no es de
  guías**: `Alfa_Nucleo/Experiencia.lua:185` con secretos (`prueba_140_dia`, `prueba_140_depuracion`, SERIE 5),
  `prueba_128_lya` (fin de mazmorra), `prueba_137_mundo` (récord), `prueba_146_podio`, `prueba_145_ux` y
  `prueba_156_ruido` (notas de la 1.5.7 aún sin escribir: NOTAS FALTA), `prueba_150_ventana_e`, `prueba_157_jauria`
  (C6), `prueba_157_mazmorras` (P8), `prueba_157_navegacion` (franjas), `TRAMPA DEL SECRETO` en
  `Alfa_Comercio/Elegir.lua:66` y `Alfa_Nucleo/Experiencia.lua:42`, y los de tiempo con la máquina cargada
  (`prueba_150_carga_entrada`, `prueba_150_rendimiento_paginas`, `prueba_156_datos`, `prueba_150_motor_guias`: 0,615 ms
  contra ~0,55; sola dio 0,370 ms y usa guías de prueba, no las generadas).
- `regresion.py`: «ventana-rastreador» y «pagina-inicio» cambiaron; puede ser el primer paso de la guía del banco (las
  guías cambiaron) o `Rutas/MiNivel.lua`. Al cerrar la versión: `python -I tools/regresion.py --aceptar`.
- Archivos nuevos míos: `tools/guias_caminos.py`, `tools/guias_caminos.json`, `tools/banco/prueba_157_guias.lua`,
  `tools/banco/analisis157_guias_aldia.lua`, `docs/notas-1.5.7/guias/d1_contar.py`, `d1_zonas.py`. Cambiados:
  `tools/guias.py`, `tools/guias_resumen.json`, `src/Alfa_Guias*` (generados), `tools/huellas.json`.
- `prueba.py` ya corre `prueba_157_guias.lua` solo (0 errores); la escena `analisis157_guias_aldia.lua` no va en
  `prueba.py` (pide las guías viejas en `BANCO_GUIAS_VIEJAS`).

## Para revisar en el juego (Toxic)
1. Enano o humano en Los Humedales (nivel 20-30): el paso siguiente ya no te manda «por encima» de la montaña a Forjaz;
   cuando hay que ir, el «≈ X min» del paso dice ~11-13 min y la flecha va por Loch Modan.
2. Humano o enano entre Ventormenta y Forjaz: la guía cuenta con el tranvía (la flecha lo toma) y el paso dice ~4-5 min.
3. No-muerto o tauren de 30-40: Entrañas ↔ Tuercespina por el zepelín; el paso planea ~7-13 min (antes la guía casi
   nunca lo usaba: en recta parecía más lejos de lo que es).
4. Quien va a media guía: al entrar con la 1.5.7, su guía sigue (mismo nombre), lo hecho sale hecho y «Ponerte al día»
   aparta lo que ya no se puede; puede pedirte primero algo de lo que la ruta vieja dejaba para después.
5. Las guías de 1 a 60 suman ahora ~156-164 h en la Biblioteca (antes ~148-154 h, y de verdad eran 160-170).
6. Elfo de la noche de 40-59: ya no cruza de ida y vuelta a Kalimdor por una sola entrega.

## CHANGELOG
- **Español:** «Las guías de subir de nivel se rearmaron con los caminos de verdad: ya no te mandan por encima de las
  montañas ni a nado (de Menethil a Forjaz, de Teldrassil a Costa Oscura); cuentan con el tranvía, el zepelín y los
  barcos que toma la flecha; y su «≈ X h» ya es el de verdad (de 1 a 60, unas 6 h menos caminando). Si vas a media guía,
  sigue igual: lo que hiciste sale hecho y «Ponerte al día» aparta lo que ya no se puede.»
- **English:** "The leveling guides were rebuilt around the real walking paths: no more trips straight over mountains or
  across the sea (Menethil to Ironforge, Teldrassil to Darkshore); they plan with the tram, the zeppelin and the boats
  the arrow uses; and their "≈ X h" now matches reality (about 6 fewer hours of walking from 1 to 60). If you're midway
  through a guide, nothing breaks: what you did shows as done and "Catch up" sets aside what no longer fits."
