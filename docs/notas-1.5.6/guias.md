# 1.5.6 — Equipo 5 «guías»: notas

Puntos del plan: **G1, G2, G3, G4, G5, G6, G7, G8, F1 (mi parte) y F3**. Evidencia de partida en
`analisis-guias.md` (H1-H10). Build propio: `ALFA_DIST=dist156-guias`.

## Qué hice

| Punto | Qué | Dónde |
|---|---|---|
| **G1** | Fuera de las guías lo que solo existe en un suceso del calendario: misiones de `game_event_quest`, y las que da o recibe un PNJ u objeto del mundo que solo APARECE en un suceso que no está casi siempre prendido (Invasión de la Plaga 17, regalos del Festival de Invierno 21, esfuerzo de guerra de AQ 22/52-65…). También objetivos y fuentes que solo salen en un suceso. Y fuera las de 0 de experiencia que no abren otra de la ruta (las entregas de AQ). `--revisar` falla si vuelve una. | `tools/guias.py`: `Mundo._sucesos` (lee `game_event*` de VMaNGOS y CMaNGOS: `w.suceso`, `w.q_suceso`), `Plan._armar`, `Plan.__init__` (0 xp), `revisar()` |
| **G3** | Sin excursiones en 1-20: (1) el primer cruce también espera `BANDA` niveles (`compromiso = 1 + BANDA`); (2) hasta el 10, nada a más de 2 500 yd de donde empieza tu raza (`INICIO_YD`); (3) «lote»: ir lejos solo si allá hay 3 cosas o el registro va casi lleno (`Jugador.costo`, solo para elegir; el tiempo contado no cambia); y «estirar» desde el 10 (antes desde el 20). Título de la guía: la zona del primer tercio, sin capitales. | `tools/guias.py`: `Jugador.__init__`, `disponible`, `costo`/`_cosas_cerca`, `partir` |
| **G6** | Una misión cuyas criaturas pasan de tu nivel + 3 espera a que subas (`PELIGRO`), y cada nivel de diferencia cuesta 15 % más por criatura en el tiempo planeado (`PELIGRO_COSTO`). | `tools/guias.py`: `disponible`, `hacer_aqui` |
| **G7** | (a) Un objeto que da otra misión solo cuenta como «ya lo tienes» si la da una misión de **su** cadena (`_dado_en_cadena`): 1126, 1261 y 3506 ya no entran con «Entrega» sin «Completa». (b) «Habla con el maestro de vuelo» se da por hecho si conoces un vuelo a menos de 120 yd de ahí (`N.Viaje.NodosConocidos`). | `tools/guias.py`; `src/Alfa_Rutas/MotorPasos.lua` (`vueloConocido`, en `estadoObjetivo`) |
| **G4** | El generador anota los segundos que planea para cada paso (viaje y caza incluidos): `segundos = "…"` en cada guía y `minutos, minutosCaza` en el catálogo (campos 11 y 12). `AlfaGuia.Segundos(id)`. `Hora.Estimado()` = lo planeado de los pasos que faltan × **tu factor** (lo que tardas de verdad ÷ lo planeado en los pasos que ya mediste; 1 hasta tener 5 medidas; entre 0,5 y 3); 2.º valor = cuánto es de caza. `Hora.EstimadoPasos(n, id, total)` usa los minutos del catálogo (Biblioteca, sin abrir la guía). Rastreador, Hoy (`AlfaRuta.Estimado`), la página de Rutas y la Biblioteca leen eso. | `tools/guias.py` (`accion` guarda `t`, `lineas`, `partir`, `escribir_todo`); `Motor.lua` (`G.Catalogo`, `G.Registrar`, `G.Segundos`); `Hora.lua` (`H.Factor`, `H.Muestra(seg, plan)`, `H.Planeado`, `H.Estimado`, `H.EstimadoPasos`); `Biblioteca.lua` (`tiempoDe`) |
| **G5** | «Llega a nivel N» con dónde cazar: el generador busca el grupo más denso de criaturas normales de tu nivel (de L-1 a L+2; sin guardias, vendedores, alimañas ni de un suceso) cerca de donde estás (3 000, 6 000 y 15 000 yd), te lleva ahí en el plan y escribe `S47v44,48=0,x,y,r`. En el juego: «Caza aquí hasta nivel 47», debajo «Criaturas de nivel 44 a 48 · unos 1 h 20 min» (lo planeado por tu factor), y la flecha va ahí (el motor ya da lugar a cualquier objetivo con `=`). | `tools/guias.py` (`Mundo.lugar_caza`, `Jugador.cazar`, `tokens`); `MotorPasos.lua` (modificador `v` en `LeerObjetivo`, `texto`, `P.NotaCaza`, `P.MinutosPaso`, la meta de la vista) |
| **G2** | «Ponerte al día»: recorre la guía como la jugarías desde hoy (lo entregado y tu registro, del juego) y deja **fuera de tu camino** cada meta que no se puede dentro de esta guía: aceptar con previas que no hiciste y que la guía no toma antes, aceptar una gris para tu nivel, hacer/entregar una misión que no llevas y que la guía no toma antes. Se guarda por meta en `AlfaCharDB.guia.guias[id].fuera` (como lo omitido, por la clave del paso: sobrevive a regenerar); si después tomas o entregas esa misión, su meta vuelve sola. Aviso con **Deshacer**. En el menú (+) del rastreador y en el de un paso (`Restablecer.Opciones`); al abrir una guía de nivel con 3+ metas así, Alfa lo pregunta **una vez** (con `N.AlLibre`, fuera de combate). | `src/Alfa_Rutas/AlDia.lua` (nuevo, en `Alfa_Rutas.toc` tras `Restablecer.lua`); `MotorPasos.lua` (`g.fuera` en `estadoObjetivo` y `P.Evaluar`); `Rastreador.lua` (menú); `Restablecer.lua` (`Rb.Opciones`) |
| **F1** (mi parte) | El generador acepta las misiones de Forever aprendidas (id ≥ 30000) aunque su objetivo de matar (u objeto, u objeto del mundo) venga con id 0: con la zona aprendida de su objetivo (`misiones[q].zonas = { "<k>": [[c, x, y], …] }`, el formato de `tools/aprende.py` del equipo 6; o `lugares_obj`) el paso sale `H<q>=c,x,y,r`; sin ella, «Completa…» opcional (la flecha del juego, `P.DelJuego`). Las de Forever no se sacan por traer 0 de experiencia. Probado en memoria: `docs/notas-1.5.6/guias/forever156.py`. | `tools/guias.py`: `lugar_aprendido`, `Plan._forever_sin_lugar`, `tokens` |
| **F3** | La Isla Zephras (2991) entra en `CONTINENTES` (lo aprendido de ella ya cabe en las guías). En el juego, estando en la isla, si lo de ahora de la guía de nivel queda en otro continente, el paso espera con «Estás en la Isla Zephras: termina aquí tus misiones. La guía sigue cuando salgas de la isla.» y la flecha va a la misión de tu registro más cercana de la isla (si no hay, no se pone): la guía no te saca. | `tools/guias.py`; `MotorPasos.lua` (`v.isla`, `v.why`); `MotorFlecha.lua` (`P.DestinoIsla`, `G.Destino`) |
| **G8** | Guías regeneradas (`python -I tools/guias.py`): 0 problemas en `--revisar`; `tools/guias_resumen.json` al día; huellas de `src/Alfa_Guias*` anotadas en `tools/huellas.json` (solo las mías). | `src/Alfa_Guias*`, `tools/guias_resumen.json`, `tools/huellas.json` |

Textos nuevos (12 claves, con su inglés en `src/Alfa_Rutas/Textos.lua` y las 7 lenguas en
`textos/<loc>/Alfa_1.5.6-guias.json`): «Caza aquí hasta nivel %d», la línea de la isla, «Ponerte al día»,
«Ponerme al día», «¿Te pongo al día?», «Te puse al día», «Deshacer «Ponerte al día»» y sus avisos. «Criaturas de
nivel %d a %d» y «unos %s» ya existían (traducidos; agregué su inglés a Rutas). Corrí `textos.py generar`:
`aldia` = 0 atrasados; `estado` = 0 con problemas (los 114 que faltan son de otros equipos).

## Antes y después (medido)

Mismas escenas y scripts que el análisis; «antes» = las guías y el código de HEAD (29/11).

| Qué | Antes | Después | Cómo |
|---|---|---|---|
| Pasos imposibles de suceso / 0 xp, 1-19 (por raza) | 2-4 | **0** | `docs/notas-1.5.6/guias/medir156.py` sobre las guías viejas y nuevas |
| … de 20 a 59 (incluye 14-15 entregas de AQ al 58-60) | 24-28 | **0** | idem |
| En todas las guías (prueba G1 con HEAD) | 47 de suceso + 145 entregas de AQ | **0** | `prueba_156_guias.lua` |
| Primer cruce de continente: enano/gnomo, elfo, no-muerto | 5, 7, 12 | **23, 13, 13** | `prueba_156_guias` (G3) |
| … humano, orco/trol, tauren, Skyborne A/H | 24, 29, 28, 24/29 | 19, 21, 33, 19/21 (todos ≥ 13) | idem |
| El orco entra a Mulgore | nivel 4 | nivel 12 | idem |
| Título de la 1.ª guía del enano | «Teldrassil · 1-10» | «Dun Morogh · 1-10» | idem |
| Nivel 10 (horas del plan): humano, orco | 3,06 h, 3,30 h | **2,93 h, 3,17 h** | `docs/notas-1.5.6/guias/experimento.py base` |
| Nivel 20: humano, orco | 12,9 h, 13,9 h | 13,9 h, 13,9 h | idem (el humano espera a las criaturas de su nivel: G6) |
| Cruces por ruta, media (plan / jugador sintético) | 7,8 / 9,9 | 8,1 / 9,1 | experimento / `prueba_150_jugador` (humano 11 → 13, enano 12 → 10, elfo 13 → 11; tope 14) |
| Horas 1-60, media del plan | 141,9 h | 149,9 h (145,1 h sin contar el nuevo costo de pelear con criaturas más altas) | experimento |
| «≈ X h» de `a/humano/5` (40-50) con el ritmo de la primera guía | ≈ 417 min (7 h) | ≈ 2 252 min (37,5 h) = el plan | `prueba_156_guias` (G4) |
| Error contra el plan en 40-60 | −81 % (5-7 veces corto) | **0 %** con tu factor en 1; sigue tu ritmo (prueba: tardar el doble da factor 2) | idem |
| «Llega a nivel» con lugar y flecha | 0 de 15-17 por ruta | **todos** (25-28 por ruta) | `medir156.py`, `prueba_156_guias` (G5) |
| Pasos vivos sin flecha (escena de la flecha, `BANCO_FIEL=1`) | 20-25 por raza (1,2-1,6 %), casi todos «Llega a nivel» | 2-13 por raza (0,1-0,7 %), **solo la piedra de hogar** | `tools/banco/analisis156_guias_flecha.lua` |
| Objetivos de matar con criaturas 4+ niveles arriba: humano, orco | 54 de 466, 31 de 497 | **0 de 470, 0 de 489** | `docs/notas-1.5.6/guias/rojos.py` |
| Entregas sin paso de hacer (1126, 1261, 3506) | 1-3 por ruta | **0** | `prueba_150_jugador` («entregas sin paso de hacer» ya no sale), `prueba_156_guias` (G7) |
| Pasos de barco 176310 (el que Forever reemplazó) | 16 | **0** | `grep B176310 src/Alfa_Guias_*` |
| Humano de 35 que subió por su cuenta (p = 0,7) abre la guía de 30-40: omisiones a mano | 21 / 26 / 22 (3 semillas; guías nuevas) | **0** tras «Ponerte al día» (salta 15-20 pasos) | `prueba_156_guias` (G2); el antes con `BANCO_SIN_ALDIA=1` |
| Quien siguió Alfa (p = 1) | — | 0 metas saltadas | idem |
| Skyborne en la isla con el paso 1 en Elwynn | la flecha lo saca de la isla | el paso espera y lo dice; la flecha, a sus misiones de la isla | `prueba_156_guias` (F3) |
| Misión de Forever aprendida con objetivo de matar id 0 | fuera («objetivo sin lugar») | entra: `H<q>=c,x,y,r` con su zona aprendida, `H<q>?` sin ella | `docs/notas-1.5.6/guias/forever156.py` |

`prueba_150_jugador` (todas las razas): 0 atorados, 0 bajo su nivel, 0 sin previas, 0 sin lugar; caza 26-34 % (tope
35 %: el enano queda en 34 %, cerca); cruces 6-13 (tope 14: humano y Skyborne de la Alianza en 13).

## Pruebas

- **Nueva:** `tools/banco/prueba_156_guias.lua` (14 pasos: G1, G3 ×2, G4 ×2, G5, G7 ×2, G2 ×3, F3, ratón).
  `python -I tools/falla_antes.py prueba_156_guias.lua` → **sí falla con HEAD** (G1, G3, G4, G5, G7, G2 y F3 fallan;
  con el código de hoy, 0 errores).
- **Escenas viejas corridas** con `dist156-guias`: prueba_127/128/129/131/132/133_rutas, prueba_134_guias, prueba_137_rutas,
  prueba_139_misiones(2), prueba_140/141_misiones, prueba_142_rutas, prueba_147_motor/rutas, prueba_148/149_rutas,
  prueba_150_comandos_motor, prueba_150_motor_guias, prueba_150_o3b_misiones(mapa), prueba_150_o3c_rutas,
  prueba_150_planes, prueba_150_rutas_datos/sanas, prueba_151_misiones, prueba_155_detalles/misiones/motor/planes,
  prueba_150_jugador, prueba_letras, analisis156_guias_flecha: **todas bien** salvo dos que no son mías (abajo).
- `prueba_155_detalles` (Biblioteca) se cuidó: `Hora.EstimadoPasos` solo recibe el id de las guías que traen sus
  minutos (las generadas); las demás siguen con sus pasos por tu ritmo.

## Lo que no se pudo y por qué

- **Horas totales:** el plan pasó de 141,9 a 149,9 h de media. Unas 5 h son cuenta nueva (pelear con criaturas
  2-3 niveles arriba ahora cuesta lo que cuesta) y ~1 h es caminar al lugar de caza; lo demás es el precio de no
  tomar misiones con criaturas 4+ niveles arriba (G6) y de sacar las de suceso (G1). Lo de fondo (viaje 34 %) es la
  idea grande D (planificar por pueblos con caminos reales), fuera de esta versión.
- **Cruces:** la media del jugador sintético bajó (9,9 → 9,3) pero el humano subió de 11 a 13 (tope 14): el
  planificador es caótico y cada regla mueve la ruta entera. Se probó «no cruzar por menos de 5 misiones o 1 nivel
  allá»: no cambia nada (los cruces de hoy son por mucho que hacer allá o por lo que llevas a medias).
- **F1 en las guías de hoy:** el código acepta lo aprendido, pero `fuentes/datos/aprendido.json` aún no trae
  misiones de Forever con zonas (lo junta el equipo 6 en el juego) y `datos.py` no pasa `zonas` a
  `alfa_datos.json` (ver «Para el coordinador»). Al llegar, `python -I tools/guias.py` las mete solas.
- **F3 completo** (misiones propias de la isla en la guía) pide lo aprendido de la isla; hoy la guía «se queda» en la
  isla y la flecha usa tu registro.
- **G2 con la cuenta de Toxic:** no hay una cuenta anonimizada con su guía (`tools/banco/cuentas/` no trae
  `a/humano/4`); se probó el caso sintético del análisis (humano 35, p = 0,7, 3 semillas).

## Para el coordinador

1. **`tools/datos.py` (equipo 1), `sumar_aprendido` (~1230):** pasar a `alfa_datos.json` el campo `zonas` de cada
   misión aprendida tal cual (`{ "<k>": [[c, x, y], ...] }`, de `tools/aprende.py` del equipo 6). Hoy
   `CAMPOS_MISION` no lo trae y se pierde. Cambio: después del `for k, vacio in CAMPOS_MISION.items()` agregar
   `z = m.get("zonas"); if isinstance(z, dict) and z and not base.get("zonas"): base["zonas"] = {str(k): [list(p)[:3] for p in v if isinstance(p, (list, tuple)) and len(p) >= 3] for k, v in z.items() if isinstance(v, list)}`.
   `tools/guias.py` ya lo lee (`lugar_aprendido`). Luego `python -I tools/guias.py` y el script de huellas.
2. **(Opcional, equipo 1)** una marca «de suceso» en los datos del juego, para que lo que ofrece misiones en el juego
   (Cerca, Recoger, «Lo que sigue») tampoco proponga las de la Invasión de la Plaga o los regalos del Festival de
   Invierno: en `datos.py`, además de `pnj_fiesta/obj_fiesta` (solo `holiday > 0`), los PNJ/objetos cuyos puntos
   salen todos en un `game_event` que no está casi siempre prendido (fiesta, `disabled`, `hardcoded`, o prendido
   menos de la mitad del tiempo) y `game_event_quest`. La regla exacta está en `tools/guias.py`, `Mundo._sucesos`.
3. **`docs/MAPA.md`:** correr `python -I tools/mapa.py` al juntar (archivo nuevo `src/Alfa_Rutas/AlDia.lua` y prueba
   nueva).
4. **`prueba_130_rutas` («el premio final no es el de la última») y `prueba_143_rutas` («al entregar, no dice
   cuántas faltan de la cadena») fallan con el árbol de hoy** y pasan con HEAD (`falla_antes.py`): tocan
   `src/Alfa_Rutas/Cadena.lua`/`Cadenas.lua`, del equipo 3. No es de lo mío.
5. **`tools/huellas.json`:** anoté solo las huellas de `src/Alfa_Guias*`. Quedan las de `src/Alfa_Datos*/Indices.lua`
   (equipo 1) y el aviso de «Pawn» en `src/Alfa_Comodidades/Opciones.lua:113` (equipo 7).
6. **Hoy (`src/Alfa_Inicio/Tiempo.lua` ~105, equipo 3):** usa `AlfaRuta.Estimado()` ÷ pasos × 3 como minutos por
   misión. Ahora el estimado de una guía generada incluye la caza; para no inflarlo, restar el 2.º valor:
   `local m, caza = llamar(est); m = m and (m - (tonumber(caza) or 0))`.
7. **Textos:** correr `.venv/Scripts/python -I tools/textos.py generar` al juntar (mis 11 textos están en
   `textos/<loc>/Alfa_1.5.6-guias.json`).
8. No agregué ajustes ni migraciones (no hace falta `fabrica.py`).
9. `docs/SIN-POLESTAR-INVENTARIO.md` quedó reescrito al correr `tools/sin_polestar.py` (solo suma
   `motor/Alfa/Interfaz/TextosCalidad.lua`, del equipo 8; sigue en 0 usos).
10. **Lo de `prueba_botones` (tu mensaje):** `src/Alfa_Lya/Guia.lua` y `src/Alfa_Lya/Lya.lua` son del **equipo 3**
    según la tabla del BRIEF (`Alfa_Lya/Guia.lua` es «Pregúntale a Lya», no las guías de nivel), y el equipo 3 está
    editando `src/Alfa_Lya/` ahora mismo: no los toqué para no pisarlo. Los revisé y **los dos responden en el
    juego**; la prueba no ve su efecto:
    - `Alfa_Lya/Lya.lua:845` (la × del globo tras «Probar un aviso»): llama `UI.Callar()`, que hace un fundido de
      0,35 s (`g.Sale:Play()`) y oculta el globo en su `OnFinished`. En el banco `CreateAnimationGroup` es un comodín
      (`tools/banco/mock.lua:409`): `Play` no hace nada y `OnFinished` nunca llega, así que el globo «sigue a la
      vista». Arreglo en el banco (equipo 8): que `Play` de un grupo llame su `OnFinished` (al momento o en el
      siguiente `RUN_TIMERS`); arregla también cualquier otro «se va con un fundido». Mientras, en
      `tools/botones.json`: «a propósito: se cierra con un fundido de 0,35 s; el banco no corre animaciones».
    - `Alfa_Lya/Guia.lua:442` (una pregunta del «?» de Combate, «¿Qué habilidad uso en combate?»): `decir(r, p)`
      escribe la respuesta en el globo de Lya de esa misma ventana (`b:Decir`, Guia.lua:336): cambia un texto que
      ya está a la vista, sin mostrar ni ocultar nada. Arreglo en la prueba: contar como efecto que cambie el
      texto de un `FontString` visible de la ventana; o, en `Guia.lua` (equipo 3), emitir un aviso de Alfa al
      contestar (`N.Emitir("ALFA_LYA_RESPUESTA", p and p.id)` en `decir`), que la prueba ya cuenta. Mientras, en
      `tools/botones.json`: «responde: la respuesta sale en el globo de Lya de la ventana».
11. **Los pedidos del equipo 6 que me llegaron** (B6/N7: `Alfa_Lya/Cerebro.lua` `API.Decir` con `enMazmorra`;
    `Alfa_Inicio/Listo.lua` `alEntrar`; `Alfa_Lya/TuHistoria.lua` y `FinMazmorra.lua` `Fm.Salir`; `Alfa_Nucleo/Zonas.lua`
    en mazmorras): **no los hice**. Todos esos archivos son del **equipo 3** («ruido») en la tabla del BRIEF, y
    `Cerebro.lua` y `Zonas.lua` ya traen cambios suyos sin guardar en el árbol: tocarlos desde aquí pisaría su trabajo.
    Van para el equipo 3 tal cual están en `docs/notas-1.5.6/forever.md`.

## Para revisar en el juego

1. Un enano nuevo: la primera hora se queda en Dun Morogh/Loch Modan (ningún barco antes del 13) y la guía se
   llama «Dun Morogh · 1-10». Un orco no camina a Mulgore antes del 10.
2. Abrir la guía de tu nivel con un personaje que ya subió por su cuenta (Toxic-Darunia, 35): debe preguntar
   «¿Te pongo al día?»; con «Ponerme al día» el paso de ahora es algo que sí puedes hacer, y «Deshacer» lo regresa.
   El menú (+) del rastreador trae «Ponerte al día».
3. En 40-60, un paso «Caza aquí hasta nivel N»: la flecha lleva a un lugar con criaturas de tu nivel y debajo dice
   «Criaturas de nivel … · unos …». El «≈ X h más» del rastreador y Hoy dicen horas creíbles (no 7 h para 40-50).
4. Con un vuelo ya aprendido, «Habla con el maestro de vuelo» sale hecho solo.
5. Un Skyborne en la Isla Zephras: la guía no lo manda fuera de la isla (dice por qué) y la flecha va a sus misiones
   de la isla; al salir, la guía sigue.
6. Que no salgan pasos del Festival de Invierno, de la Invasión de la Plaga ni entregas de AQ.

## CHANGELOG

**Español**
- Las guías de nivel ya no te mandan a lo imposible: fuera las misiones de sucesos del calendario (Festival de
  Invierno, Invasión de la Plaga), las entregas del esfuerzo de guerra de Ahn'Qiraj y lo que no da experiencia.
- Tu primera hora se queda en la tierra de tu raza: nadie cruza el mar al nivel 5 ni camina a otra zona al 4; el
  primer barco llega desde el 13. La guía del enano ya no se llama «Teldrassil».
- «Ponerte al día»: si abres la guía a medio camino, Alfa salta lo que hiciste por otro camino o ya no puedes hacer,
  te avisa y puedes deshacerlo. Si hay varios pasos así, te lo pregunta al abrirla.
- «Llega a nivel N» ahora te dice dónde cazar: la flecha te lleva a criaturas de tu nivel y ves cuánto te toma.
- El tiempo que falta de tu guía es creíble: sale de lo que planea Alfa para cada paso (caza incluida) y se ajusta a
  tu ritmo. En 40-60 ya no dice 7 h donde son 36.
- La guía evita misiones con enemigos 4 o más niveles arriba de ti hasta que subes.
- «Habla con el maestro de vuelo» se da por hecho si ya conoces ese vuelo, y ya no hay entregas sin su paso.
- Skyborne: en la Isla Zephras la guía no te saca de la isla; termina tus misiones ahí y sigue al salir.
- Guías regeneradas con los barcos de Forever de hoy.

**English**
- Leveling guides no longer send you to the impossible: calendar-event quests (Winter Veil, Scourge Invasion), the
  Ahn'Qiraj war effort turn-ins and quests that give no experience are gone.
- Your first hour stays in your race's land: no one crosses the sea at level 5 or walks to another zone at 4; the
  first boat comes from level 13. The dwarf guide is no longer called "Teldrassil".
- "Catch up": if you open a guide halfway, Alfa skips what you did another way or can no longer do, tells you, and
  you can undo it. If there are several such steps, it asks when you open it.
- "Reach level N" now tells you where to hunt: the arrow takes you to creatures of your level and shows how long it
  takes.
- The time left on your guide is believable: it comes from what Alfa plans for each step (hunting included) and
  adjusts to your pace. At 40-60 it no longer says 7 h when it's 36.
- The guide holds off quests with enemies 4 or more levels above you until you level up.
- "Talk to the flight master" counts as done if you already know that flight, and there are no more turn-ins
  without their step.
- Skyborne: on Zephras Isle the guide doesn't pull you off the island; finish your quests there and it continues
  when you leave.
- Guides regenerated with today's Forever boats.
