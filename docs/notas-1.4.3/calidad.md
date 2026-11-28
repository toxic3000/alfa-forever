# 1.4.3 — área calidad (herramientas, legal, idiomas, manual)

Build propio: `dist-calidad`. No hay `prueba_143_calidad.lua`: todo lo de esta área son herramientas de `tools/` y documentos (no hay código de `src/` que ejercitar); cada herramienta se probó corriéndola (salidas abajo).

## (a) Mejoras hechas

### 10 · Errores del juego real (revisión de los registros de Toxic)

Leídos (solo lectura) `WTF/Account/389859538#1/SavedVariables/Alfa_Nucleo.lua` (+ `.bak`), los de `91/Toxic-Darunia/` y `Logs/taint.log`. `AlfaNucleoDB.buzon.pendientes` (Lobo Malo): **vacío**. `errores.lista`: 6 errores, más 2 avisos de mancha (taint) en `taint.log`.

| Error (versión, veces) | ¿Sigue? | Dónde |
|---|---|---|
| `Alfa_Nucleo/Zonas.lua:172: bad argument #1 to 'tonumber' (value expected)` (1.3.7, ×4) | **Arreglado.** | `src/Alfa_Nucleo/Zonas.lua:70` (comentario del arreglo); prueba en `prueba_137_anuncios.lua:325`. |
| `Alfa_Inicio/Sesion.lua:304: attempt to compare a secret boolean value` (1.3.7, ×5) | **Arreglado.** | `src/Alfa_Inicio/Sesion.lua:300-306` (`N.SiJuego`); prueba en `prueba_137b_bugs.lua:225`. |
| `Alfa_Mazmorras/Vista.lua:559: attempt to call a nil value` (1.3.7, ×1) | Lo trae el agente de **combate/mazmorras** en esta versión. | Su prueba ya lo nombra: `tools/banco/prueba_143_combate.lua:18`. |
| `Alfa_Nucleo/Nucleo.lua:585: attempt to index global 'L'` y `:596 ... global 'K'` (1.3.7 de desarrollo, ×1 c/u) | **Arreglado.** Hoy cada uso de `K` en `Nucleo.lua` va con `local K = N.Kit` (líneas 204, 495, 517) y no hay `L` global. **Nuevo guardia:** `tools/globales.py` ahora falla si un archivo lee como global una o dos letras mayúsculas (`L`, `K`, `N`...), que en Alfa siempre son locales (antes solo revisaba minúsculas). | `tools/globales.py` (`LEE_CORTOS`). |
| `Alfa_Rutas/Rastreador.lua:1007: attempt to compare local 'vel' (a secret number value)` (1.3.9, ×8) | **Arreglado.** | `src/Alfa_Rutas/Rastreador.lua:1079` (`N.Leer` sobre `GetUnitSpeed`); prueba en `prueba_139_flecha.lua:102`. |
| `taint.log` (24/11): «An attempt to perform arithmetic on a secret value was blocked because of taint from Alfa - Alfa/Nav/Travel.lua:1486» y «Execution tainted by Alfa while reading field y ... Vector2D.lua:78» desde `Compat.lua:881`, llamados por `Alfa_Manada/Seguir.lua:106` → `Nav.MoveTarget` → `Travel.Replan` | **Sigue** (sin error visible: va en `pcall`, pero el juego lo anota como mancha). | **Para el área de Manada/Rutas:** `src/Alfa_Manada/Seguir.lua:106` mueve la flecha con la posición de otro jugador, que en mazmorra/combate llega secreta; y en el motor `Alfa/Nav/Travel.lua:1483-1486` (`runSpeed`, `run + 0` sin `issecretvalue`) necesita un parche en `tools/parches.py`. Arreglo sugerido: en `Seguir.lua`, no llamar a `Nav.MoveTarget` si `issecretvalue(x)`/`(y)` o `N.Leer` da nil; en el parche, `if issecretvalue and issecretvalue(run) then return nil end` antes de la suma. |

Reportes de Yuki y Discord (`conversaciones/1-Plan y analisis addon WoW Forever.md`, líneas 9103-10613): los tres de la 1.1.3/1.1.4 (bloqueo de Alfa_Builds al abrir talentos, la flecha que llevaba a una entrega sin terminar, la barra del druida en forma) **ya estaban arreglados en la 1.1.5** con prueba en el banco. No encontré reportes nuevos de Yuki en `docs/` ni en las conversaciones.

**Encontrado de paso (para el área de Bolsas/Pesca):** el texto «Espacio» choca en las 7 lenguas: `textos/<loc>/Alfa_1.1-b-2.json` lo traduce como la tecla (Leertaste, Пробел…) y `Alfa_1.3.7-oro.json` como el lugar en las bolsas (Platz, Место…); gana el segundo, así que la pesca dice «Нажмите Место чтобы забросить» / «Drücke Platz…». Arreglo: clave con contexto `L["Espacio [bolsas]"]` en `src/Alfa_Bolsas/Ventana.lua:1263` (y su inglés y traducciones), como dice `docs/IDIOMAS.md`. Para encontrar más así: `tools/textos.py colisiones` (nuevo, abajo).

### 30 · Manual con índice «Si quieres… ve a…»

- `tools/manual.py`: bloque nuevo `objetivos` (`Armado.objetivos()`), una página después del índice por capítulos: lo que quieres hacer → capítulo (ícono, título y página, con enlace) y el comando si hay. `cap` es campo fijo (`FIJAS`), así que el generador avisa si un idioma lo cambia o si apunta a un capítulo que no existe. Estilo `.ob-*` (sin cortar textos: envuelven).
- `docs/manual/textos/*.json` (los 10): `"objetivos"` con 9 grupos y 25 objetivos (Empezar, Subir de nivel, Conocer el mundo, Oficios y oro, Pelear y curar, Tus cosas, Con la manada, A tu gusto, Si algo falla). Las novedades de la 1.4.3 las agrega el coordinador como objetivos nuevos en el grupo que toque.
- `docs/manual/LEEME.md`: cómo se escribe.
- No regeneré los PDF (lo hará el coordinador con las novedades): `python -I tools/manual.py`.

CHANGELOG: «El manual en PDF trae un índice nuevo, «Si quieres… ve a…»: busca lo que quieres hacer y te dice en qué página está.» / «The PDF manual has a new index, "If you want to… go to…": look up what you want to do and it tells you which page explains it.»

### 84 · Traducciones revisadas por gente nativa (lo que se puede sin gente)

- `tools/revisores.py exportar [lenguas] [--solo Alfa_1.4.2] [--faltan]`: una hoja CSV por lengua en `textos/revision/<loc>.csv` (UTF-8 con BOM para Excel): id, español, inglés, traducción de ahora, estado, dónde sale (módulo y `archivo:línea`), **corrección** y **nota** vacías.
- `tools/revisores.py importar <loc> hoja.csv`: mete las correcciones en `textos/<loc>/zzz_Revisada.json` (gana sobre lo demás), rechazando las que cambian los huecos.
- `tools/textos.py colisiones [loc]` (nuevo): textos iguales en español con traducciones distintas en dos archivos (36 en alemán, 61 en ruso; casi todos otra redacción, pero salió «Espacio» y en ruso «En %s» = «В: %s» / «Через %s» / «В разделе %s», que conviene separar con contexto).
- `docs/IDIOMAS.md`: sección «Revisión por gente nativa (1.4.3)» con el proceso de 7 pasos y el párrafo para mandar a quien revisa.

CHANGELOG: «¿Hablas alemán, francés, portugués, ruso, coreano o chino? Ahora puedes ayudarnos a pulir Alfa en tu idioma: pídenos tu hoja en el Discord de La Jauría.» / «Do you speak German, French, Portuguese, Russian, Korean or Chinese? You can now help us polish Alfa in your language: ask for your sheet on La Jauría's Discord.»

### 87 · Textos de la 1.4.2 que se cortan en alemán o ruso

Corrí con Alfa en alemán y en ruso (`tools/lenguas.py`, ver 97): `vistas.lua`, `galeria142.lua`, `galeria.lua`, `galeria110.lua`, `galeria137.lua`, `galeria138.lua` y todas las `prueba_141_*`/`prueba_142_*`.

- **Lo nuevo de la 1.4.2 (galeria142 y las prueba_142): nada se corta** ni en alemán ni en ruso.
- Acorté (en `textos/deDE/`, archivos viejos): «Salchichas que le diste» → «Würstchen von dir» (página de Lya, `Alfa_1.2.7.json`), el aviso del medidor oficial de Combate → «Dein Client hat den Schadensmesser des Spiels nicht, darum zeigt Alfa das Diagramm nicht von selbst.» (`Alfa_1.3.7-combate.json`, se salía de renglones) y «Tenga o no» → «Alle» (Monturas, `Alfa_1.1-3.json`, se salía de su caja). Entran con `tools/textos.py generar`.
- **Para las áreas (no se arregla con traducción: son pestañas/píldoras angostas):**
  - Talentos (`pagina-builds`, `g-builds`): «Оружие» (Armas) se corta.
  - Enciclopedia / Monturas (`v-enciclopedia`, `monturas`): «Питомцы» (Mascotas) y «NPC» se cortan.
  - Rutas (`v-biblioteca`): «Мои маршруты» (Mis rutas); Hoy «Lo que me perdí» (`137-perdi`): «Маршрут».
  - Pesca (`pesca-diario`): «Рыбы» (Peces).
  - Reporte (`ventana-reporte`): «Комментарий» (Comentario).
  - Paisaje (`vista`): «Umgebung» (Entorno), alemán.
  Las pestañas deberían medir su texto (`K.Encajar` o ancho por texto) en lugar de un ancho fijo.

CHANGELOG: «En alemán ya no se cortan unos textos de Lya, de Combate y de Monturas.» / «A few German texts in Lya, Combat and Mounts no longer get cut off.»

### 90 · `UI.HubKit` documentado

`docs/INTERFAZ.md`, sección «El kit del centro de guías (`UI.HubKit`)»: dónde vive, quién lo usa, sus medidas (`HUB_W`…`FOLDER_H`), cada pieza (tarjeta, arte con esquinas cortadas, fichas, carpeta, píldora de filtro, rejilla) con sus parámetros, y las reglas que cumple (la rejilla se cierra en combate y al esconder Alfa, Esc, mando, colores del tema).

### 91 · `tools/legal.py`: nombres de otros addons y sitios de datos

`legal.py` ahora busca en `src/` y `motor/` (Lua, XML, TOC):
- nombres de otros addons (Questie, TomTom, Baganator, Details!, DBM, Pawn, Mastercraft…) fuera de la lista blanca `PERMITIDOS` (archivo → nombres → por qué: Diagnóstico, Compat de bolsas y pesca, otros medidores, créditos, licencias, palabras de búsqueda, traducciones de los créditos);
- sitios de datos (Wowhead, warcraft.wiki.gg, Icy Veins, wowpedia, wago.tools…): **nunca**, en ningún archivo;
- direcciones web que no son de Alfa (solo GitHub, CurseForge, Discord, los formularios de Google del reporte y blizzard.com).

**Falla hoy (a propósito), para el área de Enciclopedia:** `src/Alfa_Enciclopedia/Legado.lua:223-224` y `Coleccion.lua:63` dicen que los puntos de cada premio del Legado (15, 25, 40 y 55) salen «según warcraft.wiki.gg e Icy Veins» y lo muestran como fuente. Es justo la regla 3 de `docs/LEGAL.md` (ningún dato sacado de sitios web). Arreglo: leer esos puntos del juego (o quitarlos y decir «míralo en la ventana del Legado») y quitar los textos de `Textos.lua` (y sus traducciones). Mientras siga, `prueba.py` dirá `LEGAL ... nombra el sitio de datos` (21 líneas, con las de `Idiomas/*.lua`).

### 92 · Huellas de lo de terceros

`tools/huellas.json` (59 archivos: `vendor/**`, `src/Alfa_Recoleccion/Base.lua` de GatherLite, `src/Alfa_Mundo/TerrenoDatos.lua` de TerrainWorldMap, cada `src/**/LICENSE-*.txt` y `LICENSE`), con su sha256. `legal.py` falla si uno cambia, falta o aparece sin anotar, o si falta el aviso que debe ir a su lado. Tras revisar un cambio legítimo: `python -I tools/legal.py --huellas`. También agregué a `AVISOS` los que ya viajaban sin revisarse: `Alfa_Manada/LICENSE-OpenMap.txt`, `Alfa_Builds/LICENSE-Polestar.txt` y el `NOTICE.md` de las máscaras.

### 93 · `CREDITOS.md` público

`CREDITOS.md` en la raíz, **generado** por `python -I tools/legal.py --creditos` desde «Acerca de» > Créditos y licencias (`motor/Alfa/UI/Options.lua`) y su inglés (`motor/Alfa/Interfaz/Textos.lua`), más la tabla de avisos de licencia del paquete. `legal.py` falla si no dice lo mismo que el juego. (Conviene enlazarlo desde el README.)

CHANGELOG: «Los créditos y licencias de Alfa ahora también están en GitHub, igual que en el juego (CREDITOS.md).» / «Alfa's credits and licenses are now on GitHub too, the same as in game (CREDITOS.md).»

### 94 · La fuente de cada tabla del Codex

`LICENSE-DATA.txt` en la raíz: fuente por fuente (abreviadas) y tabla por tabla (`Alfa_Codex`, `_Objetos`, `_Mundo`, QuestDB, ItemDB, guías, idiomas y lo que agrega Alfa en `src/`). `legal.py` falla si una tabla del Codex del paquete no está nombrada ahí.

**Hallazgo importante para Toxic (no se puede arreglar en esta versión sin rehacer los datos del motor):** el Codex de Polestar 0.3.7.2 **sí trae datos de la web**. Su `Meta.lua` y sus `LICENSE-DATA.txt` declaran: «the web quest database» (páginas públicas de Forever: PE, listas de misiones por zona, páginas de PNJ y objetos, descripciones de objetos), «two Forever web quest databases» (PE de 522 misiones), entradas de instancias, requisitos de reputación y sintonizaciones curados de **warcraft.wiki.gg**, y tablas del cliente bajadas de **wago.tools**. Están marcadas `[WEB]` en `LICENSE-DATA.txt`. No dicen qué sitio es «the web quest database» (casi seguro una base tipo Wowhead para Forever). Es el mismo tipo de riesgo que lo de Mastercraft. Opciones: (1) preguntar a Polestar si su `forge data build` puede salir sin las fuentes web y reconstruir; (2) pasar a una versión de Polestar con su base abierta `forever-db`; (3) dejarlo así, acreditado, y quitarlo si alguien lo pide. Lo anoté también en el plan de «Si alguien pide algo».

### 95 · `tools/prueba.py` en paralelo

Ver la medición en (e). Las escenas, las galerías, la comparación de guías y las 20 corridas de lenguas van en un `ThreadPoolExecutor` (cada una en su proceso del banco, como antes); lo que se imprime sale **en el mismo orden y formato**, y `RESULTADO: todo bien / con problemas` igual. `ALFA_PRUEBA_HILOS=n` elige cuántos a la vez (de fábrica, la mitad de los núcleos, hasta 8; `1` = como antes). `tools/perfil.py` (mide tiempos) corre **solo y antes** de todo; su línea sale en su lugar de siempre. `prueba_ajustes.lua` sigue con sus 3 fases en orden dentro de un mismo trabajo (igual `prueba_140_revision.lua` y los casos de `prueba_137c_bugs.lua`), y sus archivos de guardadas ahora son de cada corrida (`tempfile.mkdtemp`): dos pruebas a la vez ya no se pisan. Compatible: `correr(escena, entorno, modulos)` igual (más un `dist=` opcional), `DIST`, `MODULOS`, `guias_iguales()`, `tope_entrada()` siguen. Se aplicó de una vez (archivo nuevo y `os.replace`). Al final dice `TIEMPO: n s con k a la vez`.

### 96 · `tools/falla_antes.py`

`python -I tools/falla_antes.py prueba_143_x.lua [--ref v1.4.2] [--ver]`: saca `src/ motor/ marca/ vendor/` y las herramientas de construcción de `git archive <ref>` (de fábrica `HEAD`) a una carpeta temporal, enlaza `upstream/` (unión, sin copiar), construye y corre la escena de **ahora** contra ese build viejo. Dice «sí falla con HEAD» (bien) o «NO falla» (la prueba no prueba el arreglo; sale con 1). Nunca toca la carpeta de trabajo (ni stash ni checkout); las capturas de la corrida vieja van a la carpeta temporal. Tarda ~30 s. Probado con `prueba_143_combate.lua`: «sí falla con HEAD (CORTADO shot-143-caida...)».

### 97 · Escenas visuales en las 10 lenguas

`tools/lenguas.py` (`--lenguas`, `--escenas`, `--estricto`): corre `vistas.lua` (cada página y las ventanas de `regresion.py`) y `galeria142.lua` con Alfa en cada lengua (Alfa_Idioma + `AlfaIdiomaDB.idioma` en las guardadas + el paquete de esa lengua). Un error de Lua falla; un texto cortado sale `AVISO IDIOMA` (no falla, salvo `--estricto`). `prueba.py` lo corre en paralelo y resume `IDIOMAS: 10 lenguas, 20 escenas, n textos cortados, m errores`.

### 98 · Funciones restringidas

`tools/restringidas.py`: lee las 283 funciones con `HasRestrictions = true` de `referencia/.../Blizzard_APIDocumentationGenerated` (con espacio de nombres, globales y **métodos de marco** como `:SetPropagateKeyboardInput`, más los nombres viejos `SendChatMessage`/`RunMacroText`), busca cada uso en `src/` y `motor/` (sin comentarios ni textos de macros; sí `rawget(_G, "X")`) y falla con cualquier pareja archivo+función que no esté en `tools/restringidas.json` con su porqué. Hoy: 15 parejas revisadas (envíos al chat solo desde un clic o con `party.chat` apagado de fábrica; `SetPropagateKeyboardInput` siempre fuera de combate). `--lista` enseña cada llamada; `--anotar` agrega las nuevas como «por revisar» (que también falla hasta escribir el porqué).

### Extra: el banco y las traducciones con posición

`tools/banco/comun.lua` (agregado al final): con `BANCO_FORMATO_POSICIONAL=1`, `string.format` acepta `%2$d` como el juego (solo lo usa `lenguas.py`).

### Conectado a `tools/prueba.py`

Además de lo de arriba: `legal.py` ampliado, `restringidas.py` (línea `RESTRINGIDAS: n usos sin revisar`), `lenguas.py` (`IDIOMAS: ...`) y `memoria.py` si el agente de Núcleo lo deja con `revisar()` (línea `MEMORIA: n módulos pasan su techo`; si truena, lo dice y falla).

## (b) Lo que no se pudo y por qué

- **84:** la revisión misma necesita gente nativa; quedó el proceso y las herramientas.
- **94:** quitar los datos web del Codex necesita reconstruir los datos del motor (Polestar); quedó documentado tabla por tabla y marcado `[WEB]`.
- **87:** los cortes en pestañas angostas no se arreglan acortando una palabra («Оружие», «NPC»): van para cada área (lista arriba).
- **96:** el plan decía «automático con git stash»; el encargo pedía no usar stash/checkout, así que va con `git archive` a una carpeta temporal.
- **10:** la mancha de `Seguir.lua`/`Travel.lua` y el choque de «Espacio» son de otras áreas (anotados con archivo y línea).

## (c) Para CLAUDE.md

- **1.4.3 (calidad):** `tools/prueba.py` corre en paralelo (`ALFA_PRUEBA_HILOS`, de fábrica la mitad de los núcleos hasta 8; `correr(..., dist=)` no toca `DIST`); `tools/perfil.py` va solo y antes. `tools/falla_antes.py prueba_x.lua [--ref]` confirma que una prueba falla con el código viejo (`git archive` a una carpeta temporal, nunca stash). `tools/lenguas.py`: las escenas clave en las 10 lenguas (`AlfaIdiomaDB.idioma` en `BANCO_GUARDADAS` + `Alfa_Idioma` + el paquete de la lengua); cortes = `AVISO IDIOMA`. `tools/restringidas.py` + `tools/restringidas.json`: cada uso de una función `HasRestrictions` (también métodos `:X(`) necesita su porqué en la lista. `tools/legal.py`: otros addons solo en `PERMITIDOS`, sitios de datos nunca, huellas de terceros en `tools/huellas.json` (`--huellas`), `CREDITOS.md` generado (`--creditos`) y `LICENSE-DATA.txt` (raíz) con cada tabla del Codex. `tools/globales.py` también falla con un global de 1-2 mayúsculas (`L`, `K`). `tools/textos.py colisiones`; `tools/revisores.py exportar/importar` (hojas CSV para revisores, `textos/<loc>/zzz_Revisada.json`). Manual: bloque `objetivos` («Si quieres… ve a…», `cap` = id de capítulo, campo fijo). Banco: `BANCO_FORMATO_POSICIONAL=1` hace que `string.format` acepte `%2$d` como el juego (traducciones del motor en coreano/chino).
- **Escribir archivos desde Python en Windows:** `write_text` convierte `\n` en `\r\n`; para respetar el final de línea del archivo, `read_bytes`/`write_bytes` (muchos archivos del repo son CRLF y otros LF).

## (d) Lo que Toxic debe probar en el juego real

- Nada nuevo dentro del juego en esta área. Sí: decidir qué hacer con los datos `[WEB]` del Codex (94) y con los puntos del Legado de la Enciclopedia (91).
- Si quiere, pedirle a alguien de La Jauría que hable alemán o ruso que pruebe una hoja de `tools/revisores.py exportar deDE --solo Alfa_1.4.2`.
- Con Alfa en alemán (tras `tools/textos.py generar`): la página de Lya («Würstchen von dir»), el aviso de Combate cuando el cliente no trae el medidor oficial («Dein Client hat den Schadensmesser des Spiels nicht…») y el filtro de Monturas («Alle»).

## (e) Pruebas y salidas

**`prueba.py` antes y después** (mismo `dist-calidad`, misma máquina de 16 núcleos, con los demás agentes trabajando):
- antes (una por una): **782 s**;
- después (8 a la vez): **189 s**, y eso que ahora también corre 20 escenas de lenguas (10 lenguas × 2) y las revisiones nuevas. Mismas escenas en el mismo orden (`-- prueba_x.lua`), mismo formato, sin trazas de Python; `GUÍAS DIFERIDAS: 271 comparadas, 0 distintas`, `PERFIL: 94 ms (tope 120)`, `VISUAL: 22 capturas, 0 cambiaron`. El `RESULTADO: con problemas` de las dos corridas es por las escenas 1.4.3 de otras áreas a medio hacer, la trampa del secreto en código nuevo de Comercio/Rutas/otros (28), `docs/MAPA.md` atrasado y el `LEGAL` de la Enciclopedia (91).

**Lenguas** (`tools/lenguas.py`, todas): `IDIOMAS: 10 lenguas, 20 escenas, 0 errores` tras el arreglo del banco de abajo. Textos cortados que quedan (avisos, para las áreas): los de 87 en ruso; en inglés «Comment» del reporte; en francés «Saucisses que tu lui as données» (Lya); y en chino simplificado ~40 títulos de tarjeta de las páginas (`你有多少时间？`, `你的银行和随身物品`…): **revisar si es real o si el banco mide de más el chino** (render.py con letras CJK) antes de tocar traducciones.

**Arreglo del banco (agregado a `tools/banco/comun.lua`, sin cambiar nada de lo que había):** las traducciones del motor en coreano y chino usan huecos con posición (`"%2$d단계까지 레벨 %1$s"`), que el `string.format` del juego acepta y el Lua 5.1 del banco no: salía un error falso `GuideFrame.lua:5658: invalid option '%$'`. Con `BANCO_FORMATO_POSICIONAL=1` (lo pone `lenguas.py`) el banco los acepta como el juego.

**Alemán (87):** con las 3 traducciones acortadas (probadas parchando el `Alfa_deDE/AlfaModulos.lua` de `dist-calidad`): `lenguas.py --lenguas deDE --escenas vistas.lua` → `0 textos cortados, 0 errores` (antes: Combate y Lya cortados); Monturas ya no se sale. Queda «Umgebung» (pestaña de Paisaje).

**Otras salidas:** `restringidas.py` → `283 funciones restringidas en el juego, 0 usos sin revisar`; `legal.py` → 21 líneas, todas de warcraft.wiki.gg/Icy Veins de la Enciclopedia (91); `globales.py` → 0; `falla_antes.py prueba_143_combate.lua` → «sí falla con HEAD»; manual `tools/manual.py esMX` → `71 páginas (bien) · RESULTADO: todo bien` (el índice por objetivo ocupa 2 páginas; las 10 lenguas pasan la revisión de estructura).

**Ojo:** mi primera prueba de `falla_antes.py` (antes de mandar sus capturas a la carpeta temporal) pisó `tools/banco/shot-143-caida.png` con la imagen del código viejo; el agente de combate la vuelve a sacar al correr su escena. También corrí `galeria142.lua` en alemán antes de usar `BANCO_CAPTURAS` y luego la volví a correr en español para dejar sus `shot-142-*.png` como estaban.
