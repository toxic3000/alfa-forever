# 1.5.6 — Equipo 1: datos (R1, R2 / idea grande A, A1, A2, F2)

Todo medido en el banco con el juego fiel (`BANCO_FIEL=1`, `BANCO_PERFIL=1`), comparando **HEAD (1.5.5)** contra
**HEAD + solo lo del equipo 1** (dos builds aparte, para que lo de los otros equipos no ensucie la cuenta). La
máquina estaba compartida: ±20-30 % entre corridas.

## Qué hice

### R1 + idea grande A — los índices al revés vienen hechos en el paquete
- `tools/datos.py` (`alreves_misiones`) arma lo que antes armaba `DatosPropios.lua` (`indices()`) en el juego, en el
  mismo orden, y lo escribe en `src/Alfa_Datos/Indices.lua` (al final del `.toc`):
  - `alreves`: por id, 10 campos (`qid,qid,...` en orden de id): 1 las que da el PNJ id, 2 las que recibe,
    3 las que da el objeto del mundo id, 4 las que recibe, 5 las que siguen a la misión id, 6 las del grupo
    excluyente id, 7 las que piden juntar el objeto id, 8 las que piden matar al PNJ id, 9 las que empieza el objeto
    id, 10 las que se toman en la zona id (uiMapID; en orden de nivel y de id, como la Enciclopedia).
  - `roles`: 1 los PNJ que dan misiones, 2 los que las reciben (`AD.ConRol`), 3 los comerciantes de objetos de
    misión, 4 las misiones cuya zona el paquete no sabe (428: mazmorras y las de Forever).
- `src/Alfa_Nucleo/DatosPropios.lua`: `AD.DaMisiones / RecibeMisiones / Siguientes / PideObjeto / ObjetivosDeObjeto /
  ObjetivosDePnj / ConRol / Pnj / ObjetoMundo / Elegible` leen lo hecho (una búsqueda binaria por pregunta). En el juego
  solo se arma lo que llega **después** de los índices hechos (un bloque de misiones u objetos que agrega una prueba,
  o un paquete viejo sin ellos: entonces todo, como antes), en lotes y nunca en combate. Nuevos:
  `AD.EmpiezanCon(item)`, `AD.MisionesDeZona(mapa)`, `AD.MisionesSinZona()`, `AD.IndicesArmados()` (cuántas misiones
  se indexaron en el juego: 0 con el paquete), `AD.IndicesHechos()`, `AD.LadoDeRazas(máscara)`, `AD.Ids(tipo)`.
- El paquete exige los tipos nuevos (`AD.TIPOS`: `historia`, `poi`, `alreves`, `roles`); `AD.ESQUEMA` no cambia.

### R2 — la Enciclopedia sin «Preparando…» largo ni tirones
- `tools/datos.py` (`alreves_objetos`) → `src/Alfa_Datos_Objetos/Indices.lua`: `alreves_obj` (lo que suelta cada PNJ,
  lo que da cada objeto del mundo, lo que hay dentro de cada objeto, el objeto de cada receta) y `listas_obj`
  (monturas y mascotas del catálogo). Era la tarea «registros» (0,5 s y 74 MB). `AD.LoQueSuelta / LoQueDa /
  LoQueContiene / ObjetoDeReceta / Monturas / Mascotas`. Lo que vende cada comerciante ya viajaba (`AD.Vende`).
- `DatosPropios.lua`: `AD.Recorrer(tipo, fn, cursor, sigue)` lee un tipo entero línea por línea sin buscar cada id
  (la búsqueda binaria cuesta ~6 µs por id), `AD.CamposEn` / `AD.CamposEnLista` (enteros de una línea, sin copias),
  `AD.AvanceRecorrer`.
- `Catalogo.lua`: el catálogo de objetos de **una sola pasada** por el texto, con tipo, ranura, nivel y profesión
  de cada fila (ya no hay tarea «facetas») y «sin fuente» de la lista de ids de las fuentes a la par; monturas y
  mascotas de su lista hecha (antes recorrían los 17 700 objetos cada una); PNJ y raros de una pasada por
  `pnj_info` (sin armar la ficha de cada uno); el orden por partes (tramos de 1 024 con `table.sort` y mezcla por
  partes, `Cat.OrdenPorPartes`) y, al llegar nombres, **solo las filas que cambiaron** se ordenan y se mezclan con
  las demás (`Cat.Reordenar`, una tarea por partes; `Nombres.lua` lo usa). `Coleccion.lua`: `completar` devolvía
  `nil` siempre (su «por partes» no servía): ahora devuelve lo suyo.
- `Indices.lua`: con lo hecho, «registros» no corre (`I.UsarHechos`) y la tarea «misiones» solo lee 4 columnas por
  pasada (`AD.Recorrer`) y calcula la zona de las 428 que el paquete no sabe; `I.DaNpc / RecibeNpc / DaObjeto /
  EmpiezaItem / PideItem / PideMatar / PorZona` leen de `AlfaDatos`. Lo que viste caer en Forever
  (`N.Aprende.BotinDe`) se suma a lo que suelta cada quien, como antes.
- `Ventana.lua`: lo que llega solo (el catálogo que termina, nombres nuevos) ya no arma la ficha de la primera fila
  en ese cuadro (sin nada escrito queda «Elige algo de la lista»; con una búsqueda, la primera se elige en el cuadro
  siguiente). `Origen.lua`: las etiquetas de «cómo se consigue» de cada fila salen si ya se saben; las demás, en
  los cuadros siguientes (`O.EtiquetasSiSe`, tarea «etiquetas», `M.alEtiquetas` repinta).

### A1 — «De dónde sale» en el globo desde que entras
- `GloboOrigen.lua` (`Go.PedirDatos`): el primer globo de un objeto pide los datos en segundo plano: 1 s después,
  fuera de combate, Alfa_Datos (si falta) y 0,5 s después, en otro cuadro, Alfa_Datos_Objetos. Nunca en el globo
  mismo. Si el paquete no cargó por otra razón que una pelea, no insiste en cada globo. No se hace con un reloj al
  entrar: así la carga al entrar no sube (`prueba_150_carga_entrada`).

### A2 — «¿dónde se consigue X?» en un paso
- Tecla nueva `ALFA_ENCICLOPEDIA` («Enciclopedia: ¿dónde se consigue…?», `src/Alfa_Enciclopedia/Bindings.xml`,
  `AlfaEnciclopedia.Tecla()`): abre con el buscador listo para escribir; otra vez la cierra. Con lo de R2, lo que
  escribes sale al momento y con una búsqueda la primera ficha (con «Cómo se consigue») se elige sola.
- El buscador ya no promete «en español o en inglés» (desde la 1.5.0 el catálogo solo guarda tu idioma). Sin
  resultados y con nombres que el juego aún no dice: «Todavía estoy aprendiendo los nombres del juego (X de Y)…».
- `AlfaEnciclopedia.Resultados("objeto", texto, n)` ya sirve para «Buscar en todo Alfa» (ver «Para el coordinador»).

### F2 — las líneas de historia de Forever, del juego instalado
- `tools/casc.py` (solo funciones nuevas): `TABLAS.update(...)` con `QuestLine` 973430, `QuestLineXQuest` 973441,
  `QuestPOIBlob` 1251882, `QuestPOIPoint` 1251883; `con_signo_wdc5` (los campos empacados con signo: las X, Y, Z de
  los puntos son de 15, 13 y 12 bits), `relaciones_wdc5` (la columna de relación: el QuestPOIBlob de cada punto, la
  QuestLine de cada fila) y `tabla_completa(c, nombre)`.
- `tools/datos.py` (`historia_forever`, `lineas_historia`): 3 líneas, 22 misiones y 57 zonas → `src/Alfa_Datos/
  Historia.lua` (solo ids y coordenadas; copia en `fuentes/datos/historia_forever.json` para armar sin el juego).
  Comprobado: la entrega de cada misión es donde empieza la siguiente en las 3 líneas.
- **Para el equipo 5 (formato y API):**
  - `historia`: `línea<TAB>qid,qid,...` en su orden. `poi`: `qid<TAB>objetivo,uiMapID,continente,x,y[,x,y...]|...`
    (objetivo: **32 = dónde empieza, -1 = dónde se entrega**, 0, 1... cada objetivo; x, y en yardas del mundo).
    En `fuentes/datos/historia_forever.json`: `{"lineas": {línea: [qid...]}, "zonas": {qid: [[objetivo, uiMapID,
    continente, [[x, y], ...]], ...]}}`.
  - En el juego: `AlfaDatos.LineasHistoria() -> { { id, misiones = { qid... } } }`, `AlfaDatos.LineaDeMision(qid) ->
    línea, posición`, `AlfaDatos.ZonasMision(qid) -> { { objetivo = "inicio" | "entrega" | n, mapa, c, puntos =
    { {wx, wy} }, wx, wy } }` (el lugar en el mapa: `AlfaDatos.EnMapa(z.c, z.wx, z.wy, z.mapa)`).

### Pedidos de otros equipos (del coordinador)
- **Equipo 6:** `datos.py` (`sumar_mazmorras_aprendidas`) toma de `aprendido.json` `mazmorras` (jefes `orden:
  encuentro:PNJ`, el orden desde 0 como el de las bases; las de Forever entran con sus niveles y 5 jugadores),
  `encuentros` (→ `AD.JefeDeEncuentro`) y el `botin` de esos jefes; las bases mandan; sin las claves no hace nada.
  Probado con un `aprendido.json` de mentira (entra la 3065 con su jefe, su encuentro y su botín) y sin él (el
  paquete sale igual). `prueba_156_forever` y `prueba_145_mapa` pasan con mi build.
- **Equipo 5:** `sumar_aprendido` pasa `zonas` de cada misión aprendida a `alfa_datos.json` (solo ahí; el paquete
  del juego no lo lleva). Probado igual.

## Antes y después (medido)

| Qué | Antes (HEAD) | Después | Escena |
|---|---|---|---|
| Primera consulta de los índices (entregar la 1.ª misión / un PNJ / ¿es de misión?) | 125,8 ms y 22 195 KB en un cuadro | 0,1 ms y 5 KB | `prueba_156_datos` |
| La llamada más larga del día de juego | `Cadena.lua:293` 125,5 ms, 21,8 MB | ya no hay ninguna de datos ≥ 16 ms | `analisis156_rendimiento_dia` |
| Primer comerciante (`Mercader.AlAbrir`) | 195 ms, 23 161 KB | 0,0 ms, 27 KB (MERCHANT_SHOW 197 → 3 ms) | `analisis156_economia-mundo_comercio` |
| Enciclopedia: la lista de objetos sale | cuadro 47 | cuadro 19-21 | `prueba_156_datos` |
| Enciclopedia: hasta vaciar la cola | 237 cuadros, 518 pasos, 1 622 ms | 46-48 cuadros, 72-74 pasos, 262-269 ms | `prueba_156_datos` |
| Enciclopedia: basura al abrirla | 139 MB (el análisis: 150-250 MB) | 28 MB | `prueba_156_datos` |
| Enciclopedia: el paso más largo | 18 ms | 6-7 ms | `prueba_156_datos` |
| Fichas armadas solas al terminar el catálogo | 2 (~30 ms) | 0 | `prueba_156_datos` |
| Reordenar al llegar 400 nombres | 31 ms en un cuadro | 5,7 ms el cuadro más largo | `prueba_156_datos` |
| Tareas: registros / misiones | 500 ms, 74 MB / 137 ms, 30 MB | no corre / 28 ms, 4 MB | `analisis156_economia-mundo_enciclopedia_tareas` |
| Tareas: montura / mascota / pnj / raro | 125 / 130 / 109 / 132 ms | 14 / 8 / 52 / 39 ms | ídem |
| Tareas: cat:objeto + facetas | 297 + 135 ms | ~160 ms (todo junto) | ídem |
| Lo que corre al terminar el catálogo de objetos | 57-65 ms, 9,5 MB | 26 ms, 3,7 MB (ver abajo) | `analisis156_rendimiento_enciclopedia` |
| Globos con «de dónde sale» sin abrir la Enciclopedia | 0 de 5 | 5 de 5 (desde 1,5 s después del primero) | `prueba_156_datos` |
| Un globo nuevo (los datos ya cargados) | 1,8-1,9 ms de media, peor 13-15 ms | 1,9 ms de media, peor 12-15 ms (igual) | escena propia de 50 objetos |
| Paquete Alfa_Datos | 2 468 732 bytes | 2 647 835 (+179 KB: Indices 176 KB, Historia 3 KB) | |
| Paquete Alfa_Datos_Objetos | 1 994 093 bytes | 2 841 320 (+847 KB: Indices) | |
| Cargar Alfa_Datos / Alfa_Datos_Objetos (un cuadro) | 13-14 ms / 10-12 ms | 15-16 ms / 14-15 ms | escena propia |
| Carga al entrar (`prueba_150_carga_entrada`) | 432 ms, 54 045 KB | 437 ms, 54 400 KB (tope 56 360) | |

## Pruebas
- **Nueva:** `tools/banco/prueba_156_datos.lua` (9 pasos: R1 ×2, A1 ×2, R2 ×2, A2, F2, ratón). `falla_antes.py`:
  **sí falla con HEAD** en los 8 primeros (los números de la tabla); pasa con lo nuevo, con mi build y con el árbol
  entero (`dist156-datos`).
- **Viejas que corrí** (HEAD + equipo 1 contra HEAD, y luego con el árbol entero): `prueba_146_datos_juego`,
  `prueba_146_datos_propios`, `prueba_150_datos_api/builds/enciclopedia/enmapa/mazmorras`, `prueba_155_datos`,
  `prueba_155_datos2`, `prueba_150_carga_entrada`, `prueba_145_opt`, `prueba_156_forever`, `prueba_145_mapa`, las 30
  que tocan la Enciclopedia (`prueba_137b_enciclopedia`, `prueba_138_enciclopedia`, `prueba_150_enciclopedia_abrir`,
  `prueba_139_calidad`, `prueba_141_materiales`, `prueba_149_d_mazmorras`…), `prueba_kit`, `prueba_rutas`,
  `prueba_140_dia`, `prueba_140_diario`, `prueba_127/147/148/149_rutas`, `prueba_147_nucleo`,
  `prueba_146_podio/mapa_botin`, `prueba_147_mazmorras_combate`, `prueba_137c_bugs`, `prueba_botones`
  (`BANCO_PAGINAS=enciclopedia`). Todas como con HEAD (`prueba_149_d_mazmorras` pasa ahora y fallaba con HEAD;
  `prueba_letras` falla igual con HEAD; `prueba_botones` igual: lo del Discord del pie).
- **Puentes 1.5.6 en pruebas viejas** (decían lo de antes): `prueba_146_datos_juego` (R18: los índices vienen hechos;
  un bloque nuevo se arma en lotes y nunca en combate), `prueba_150_carga_entrada` (paso 3: `AD.IndicesArmados() == 0`
  en vez de «no listos»), `prueba_139_calidad` (paso 20: los filtros de objetos quedan listos con el catálogo, sin
  tarea «facetas»).
- `datos.py` y `legal.py --huellas` corridos; `integridad.py`: **0 problemas**; `sin_polestar.py`: 0; `revisar.py`:
  sin errores; `textos.py generar/estado/aldia`: al día, 0 faltan.

## Lo que no se pudo (y por qué)
- **La primera vez que se pintan las filas** al terminar el catálogo: ~19 ms en el banco para 13 filas (pintarlas
  otra vez: 1,4 ms). Es la primera colocación de los textos e íconos de la lista en el banco, no datos; en el juego
  debería ser mucho menos: revisar en el juego. Ya no hay ficha ni etiquetas en ese cuadro.
- **Cargar Alfa_Datos_Objetos** es un cuadro de ~15 ms en el banco (2,8 MB): un paquete se carga entero. Pasa una vez,
  fuera de combate, 1,5 s después del primer globo de un objeto.
- **Un globo nuevo** cuesta lo de siempre (`Lk.Sources`: ~2 ms de media, ~13 ms el peor, objetos con muchos
  comerciantes) y queda en caché; no lo toqué.
- **Las tarjetas de «Lo último que consultaste»** (`Pagina.lua:217`, botón mudo si esa ficha ya está abierta,
  anotado para el equipo 1 en `calidad.md`): no me dio el tiempo.
- **La marca «de suceso»** (opcional del equipo 5, `guias.md` punto 2): no la hice.

## Para el coordinador
1. **`motor/Alfa/UI/Options.lua` (~2008, `TODO_GRUPOS`, equipo 8) — objetos en «Buscar en todo Alfa» (A2, 2 clics):**
   agregar después de `buscarPnj`:
   ```lua
   local function buscarObjetos(_, n, q)
   	local E = encAPI()
   	if not (E and type(E.Resultados) == "function") then return nil end
   	local ok, filas = pcall(E.Resultados, "objeto", q, n)
   	return ok and filas or nil
   end
   TODO_GRUPOS[#TODO_GRUPOS + 1] = { kind = "item", tipo = "objeto", titulo = "Objetos", buscar = buscarObjetos }
   ```
   (`O.AbrirTodo` ya abre su ficha: cae en `E.Abrir(r.kind, r.id)`). Necesita el texto «Objetos» en los textos del
   motor (`T("Objetos")`) y su inglés «Items» si no está. La primera búsqueda arma el catálogo (por partes, ~0,3 s).
2. **`tools/empaquetar.py`:** `DATOS_ARCHIVOS` + `"Historia.lua", "Indices.lua"`; `A_PEDIDO["Alfa_Datos_Objetos"]` +
   `"Indices.lua"` (sin ellos el paquete sale «a medias» y Alfa no lo usa).
3. **`tools/integridad.py` (opcional):** mínimos para `alreves` (6 000), `roles` (4), `historia` (3), `poi` (20) y,
   en `OBJETOS_TIPOS`, `alreves_obj` (5 000) y `listas_obj` (2).
4. **`docs/MAPA.md`:** `python -I tools/mapa.py` (archivos nuevos `Indices.lua`, `Historia.lua`, `Bindings.xml`).
5. `docs/SIN-POLESTAR-INVENTARIO.md` cambió al correr `sin_polestar.py` (cuenta un archivo nuevo del motor del equipo 8:
   `TextosCalidad.lua`); es generado.
6. Información: con el árbol entero, la entrada a veces hace más búsquedas de Senderos (vi 3 búsquedas y 62 199 nodos;
   HEAD: 2 y 16 140) y `prueba_150_carga_entrada` puede pasar del tope de tiempo cuando la máquina va cargada (sola:
   589 ms, pasa). No es de datos.

## Para revisar en el juego
1. Entrega la primera misión de la sesión (o tras un /reload): el juego no se queda quieto ni un instante.
2. Habla con el primer comerciante de la sesión: abre al momento.
3. Recién entrando, pasa el ratón por un objeto de tus bolsas: el primero no dice nada; un par de segundos después,
   cada globo dice «Lo suelta X · Zona · %» sin haber abierto la Enciclopedia.
4. Abre la Enciclopedia: la lista de objetos sale casi al instante; déjala abierta mientras aprende nombres (cada 30 s):
   sin saltitos.
5. Pon la tecla «Enciclopedia: ¿dónde se consigue…?» (Atajos > Alfa): abre con el buscador listo; escribe un objeto y
   sale su ficha con «Cómo se consigue».
6. `/dump AlfaDatos.LineasHistoria()` y `/dump AlfaDatos.ZonasMision(92742)`: 3 líneas; la 92742 empieza y se entrega
   en los Páramos de Poniente.

## CHANGELOG
- **Español:**
  - Entregar tu primera misión y hablar con el primer comerciante de la sesión ya no traban el juego: Alfa trae hecho
    lo que antes armaba en ese momento.
  - La Enciclopedia abre casi al instante: sin la larga espera de «Preparando…» y sin saltitos mientras aprende los
    nombres del juego.
  - «De dónde sale» aparece en el globo de cada objeto desde que entras, sin abrir antes la Enciclopedia.
  - Nueva tecla «Enciclopedia: ¿dónde se consigue…?»: abre la Enciclopedia lista para escribir.
  - Alfa conoce las líneas de historia de Forever y dónde se hace cada una de sus misiones.
- **English:**
  - Turning in your first quest and talking to the first vendor of the session no longer freeze the game: Alfa now
    ships what it used to build on the spot.
  - The Encyclopedia opens almost instantly: no long «Preparing…» wait and no hitches while it learns the game's names.
  - «Where it comes from» shows up in every item tooltip as soon as you log in, without opening the Encyclopedia first.
  - New key «Encyclopedia: where do I get…?»: opens the Encyclopedia ready to type.
  - Alfa knows Forever's storylines and where each of their quests takes place.
