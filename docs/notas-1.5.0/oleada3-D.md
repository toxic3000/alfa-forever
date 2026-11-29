# 1.5.0, oleada 3 · D: armado e instalador

## Armar sin Polestar

**Desde el 29/11 (decisión del coordinador) es lo de fábrica:** `python -I tools/build.py` ya arma sin Polestar y `tools/prueba.py` prueba ese build. El camino de Polestar no se mantiene (sin parches para `Quests/Party.lua` ni `UI/RouteChoice.lua`); queda solo `--con-polestar` hasta borrar sus herramientas. `fabrica_quitadas.json` tiene las 5 rutas que firmó el coordinador (TomTom ×2, Shortest Path Forever, OpenMap, Questie).

Para la 1.5.1: `Alfa_Builds/Builds/*.lua` a un paquete a pedido (~18 ms al entrar).

`python -I tools/build.py --sin-polestar` (o `ALFA_SIN_POLESTAR=1`) arma `dist/` (o `ALFA_DIST`) **sin ningún archivo de `upstream/` ni parche**:

1. `motor/` entero (menos `BASE.json`) → `dist/Alfa/...`; `marca/` encima; `LICENSE` de la raíz → `Alfa/LICENSE`; `Alfa/README.txt` desde `build._README`.
2. `Alfa/Alfa.toc` sale de **`motor/Alfa/Alfa.toc`** (las líneas de identidad, de `tools/alfa.json`, como siempre con `ajustar_toc`).
3. Los módulos de `src/` y lo demás de siempre (`modulos_y_textos`: vendor, orillas, idiomas, inglés a pedido, idioma elegible), igual en los dos caminos.
4. Los textos de cada idioma: **`Alfa_Textos_<loc>`** (7 paquetes LoadOnDemand, uno por idioma; antes iban dentro de `Alfa_<loc>` del motor). Los pide `Alfa_Nucleo/CargaIdioma.lua` (lo escribe build.py, primer archivo del núcleo) solo si Alfa está en ese idioma.
5. Se detiene si queda una carpeta del camino de Polestar (`build.CARPETAS_VIEJAS`), si el `.toc` pierde lo fijo (`TOC_FIJO`) o si `Bindings.xml` pierde un atajo (`ATAJOS_FIJOS`); avisa de un `.lua` de `motor/Alfa` que no esté en el `.toc` y de un botón CLICK que nadie crea.

Sin la bandera, el camino de Polestar sigue igual (606 archivos convertidos, 193 parches): `motor/Alfa/Alfa.toc` y `motor/Alfa/Bindings.xml` se saltan ahí (`SOLO_SIN_POLESTAR`).

Carpetas del build sin Polestar: `Alfa`, los 31 de `src/` (con `Alfa_Datos`, `Alfa_Datos_Objetos`, `Alfa_Viajes`, `Alfa_Guias` y `Alfa_Guias_<Alianza|Horda>_1..3`, `Alfa_Recoleccion_Nodos`, `Alfa_Mazmorras_Consejos`, `Alfa_Idioma`), `Alfa_Ingles` y `Alfa_Textos_{deDE,frFR,koKR,ptBR,ruRU,zhCN,zhTW}`. Ya no: `Alfa_Codex*`, `Alfa_Guides*`, `Alfa_Nav*`, `Alfa_QuestDB`, `Alfa_ItemDB`, `Alfa_{deDE,esES,esMX,frFR,koKR,ptBR,ruRU,zhCN,zhTW}`.

## El .toc de Alfa: lo que el de antes declaraba y se conserva

| Línea | Antes (motor renombrado + parches) | Ahora (`motor/Alfa/Alfa.toc`) |
|---|---|---|
| `## Interface` | 16001 | 16001 (fijo: build.py se detiene si cambia) |
| `## SavedVariables` | `AlfaDB` | `AlfaDB` (fijo) — el archivo `WTF/.../SavedVariables/Alfa.lua` es el mismo |
| `## SavedVariablesPerCharacter` | `AlfaCharDB` | `AlfaCharDB` (fijo) |
| `## IconTexture` | `Interface\AddOns\Alfa\Media\UI\logo` | igual (fijo; `marca/` trae `logo.tga`) |
| `## AddonCompartmentFunc*` | `Alfa_OnAddonCompartmentClick/Enter/Leave` | igual (fijo; los define `Maps/MinimapButton.lua`) |
| Title, Notes-*, Author, X-Website, Category, X-Curse-Project-ID, OptionalDeps, Version | de `tools/alfa.json` | igual (de `tools/alfa.json`) |
| `## X-License` | GPL-3.0-only | igual |
| Nombre y carpeta | `Alfa` | `Alfa` |
| Orden de carga de lo propio | Base.xml, Viaje.xml, (Init, Puente), Reemplazos, Interfaz/Textos*, Theme…, Nav/Arrow, Alerts, Quests/PartyChat, Maps/MinimapButton, UI…, Options, Rares/Toast | el mismo orden de lo propio, con lo que A cambió (lista de A, 29/11): Base.xml, Viaje.xml, Core\Reemplazos, Interfaz\Textos, TextosGuia, TextosVentanas, TextosAjustes, TitulosGuia, UI\Interfaz, UI\Teclas, Nav\Arrow, Nav\Alerts, Quests\PartyChat, Maps\MinimapButton, UI\Lanzador, UI\GameMenu, UI\Buscador, UI\Mazmorras, UI\Bienvenida, UI\Novedades, UI\Options, Rares\Toast |
| `ClientInfo.lua` (`AlfaClientInfo`) | lo leía `Core/Update.lua` del motor | fuera (no guarda nada: era un archivo vacío del cliente de Polestar) |
| `Base/Puente.lua` | después de `Core/Init.lua` | fuera (solo une con el motor; decisión del coordinador) |

Lo guardado de los módulos no cambia: cada `.toc` de `src/` sigue declarando lo suyo (`AlfaNucleoDB`, `AlfaRespaldosDB`, `AlfaNucleoCharDB`, `AlfaIdiomaDB`). Ninguna carpeta vieja del motor declaraba SavedVariables (revisado en el build viejo), así que quitarlas no pierde nada guardado.

**Atajos:** `motor/Alfa/Bindings.xml` escrito de nuevo, con los mismos 18 nombres (el juego guarda cada tecla por nombre): `ALFA_TOGGLE, ALFA_HIDE, ALFA_NEXT, ALFA_PREV, ALFA_FOCUS, ALFA_MENU, ALFA_OPTIONS, ALFA_REPORT, ALFA_NEXT_WAYPOINT, ALFA_PREV_WAYPOINT, ALFA_REOPEN_TAB` → `Alfa.Bindings.<Toggle|Hide|Next|Prev|Focus|Menu|Options|Report|NextWaypoint|PrevWaypoint|ReopenTab>()` (con guarda; los define A en `UI/Teclas.lua`, que también pone los `BINDING_NAME_*`), y los 7 `CLICK Alfa{QuestItem,Target,Rare,Hearth,Step,Travel,Bag}Button:LeftButton`.

## Las piezas viejas

- **Instalador** (`instalador/instalador.py`): `es_de_alfa` también reconoce `Author: Alfa` (las carpetas del motor). Las de Alfa que ya no vienen se quitan como antes y, antes de borrarlas, van a `%LOCALAPPDATA%\AlfaInstalador\respaldos\AddOns-viejas-<fecha>.zip` (las 3 últimas). Prueba: `python -I instalador/prueba_viejas.py` (falla con HEAD: 12 fallas). No construí el `.exe`.
- **`tools/instalar.py`**: quita de AddOns las carpetas de Alfa que el build ya no trae (solo las que su `.toc` dice que son de Alfa), con copia en `respaldos/AddOns-viejas-<fecha>.zip`, y las saca de cada `AddOns.txt`. Respeta `ALFA_DIST`.
- **En el juego** (`src/Alfa_Nucleo/Viejas.lua`, antes de `Sistema.lua`): al entrar, cada carpeta vieja de Alfa encendida (por nombre y autor) se apaga con `C_AddOns.DisableAddOn` (sin `HasRestrictions` en `referencia/.../AddOnsDocumentation.lua`; `AllowedWhenUntainted`) y se dice una sola vez por carpeta (`N.Datos("viejas").dichas`): «Quité una pieza vieja de Alfa; se va del todo al reiniciar.» (o en plural). Nunca borra archivos. Textos: inglés en `Alfa_Nucleo/Textos.lua`, los 7 idiomas en `textos/<loc>/Alfa_1.5.0-o3d.json` (falta `textos.py generar`, del coordinador).
- Bienvenida: `Diagnostico.lua` y `Rendimiento.lua` conocen las partes nuevas; las viejas solo cuentan mientras haya `Alfa.Engine`.
- La migración 7 es de B.

## Banco

- `tools/banco/prueba_150_sin_polestar.lua`: parte 1, las piezas viejas (falla con HEAD); parte 2, solo con un build sin Polestar: sin carpetas viejas, lo guardado del `.toc`, los atajos (`HUECO atajo: …` hasta que A los dé).
- `tools/banco/puente_sin_polestar.lua` (lo carga `run.py` si el build no trae `Alfa_Codex`): las escenas viejas encuentran `Alfa.*` en lo propio; lo que no tiene pareja sale «SIN MOTOR: Alfa.X».
- `comun.lua` (`PRUEBA_ENTRAR` sin `Alfa`), `prueba.py` (`MODULOS` solo lo que existe; el tope de entrada sin «GUÍAS al entrar»; «FABRICA SIN POLESTAR»).
- `tools/fabrica.py --sin-polestar` y `tools/banco/referencia/fabrica_quitadas.json` ({ruta: razón}; cada dueño dice cuáles y por qué).

## Lo legal

- `tools/legal.py`: los avisos de `Alfa_Codex/Guides/Nav` solo con el build de Polestar; `DERIVADOS_POLESTAR` (lo que todavía viene de Polestar: 7 archivos de `motor/` y los builds de 8 clases); sin Polestar pide VMaNGOS, CMaNGOS, OFL, Polestar (mientras haya derivados) y OpenMap (mientras viaje su aviso); «LEGAL AVISO» si la página nombra lo que ya no viaja sin decir «Inspirado en». Huellas de las letras (ahora en `motor/Alfa/Media/Fonts`). `_ingles` lee todos los `Interfaz/Textos*.lua`. PERMITIDOS: `TextosAjustes.lua` y `Viaje/Fabrica.lua` (TomTom).
- `docs/LEGAL.md`: sección «Sin Polestar en el armado».
- Texto nuevo de «Créditos y licencias» y de la historia: mandado a A (él edita Options.lua); luego `legal.py --creditos`.
- GatherLite, pfQuest, TerrainWorldMap: nada suyo viaja (revisado en el build: ningún aviso ni archivo; solo los nombran los créditos y su inglés). OpenMap: solo el aviso de `Alfa_Manada` (idea con código propio).

## Paso 2 (cuando A, B y C den 0)

- `tools/build.py`: sin Polestar por omisión; quitar `main` viejo, `ajustar_toc` (lo de Core.xml), `import parches, diferir, tramos`, la carga de `BASE.json`, `SOLO_SIN_POLESTAR`.
- Borrar `tools/fetch_upstream.py`, `parches.py`, `motor.py`, `diferir.py`, `tramos.py`, `motor/BASE.json` (con las líneas viejas de A).
- Referencias: `prueba.py` (124-133 y 353: guías diferidas; el «FABRICA SIN POLESTAR» pasa a ser la prueba normal), `falla_antes.py:36` (HERRAMIENTAS), `flecha_lobo.py` y `interfaz.py` (anotan en BASE.json), `juego.py:10,114` y `restringidas.py:138` (dicen que referencia/ sale de fetch_upstream: no es así), `llegadas.py:6,22,102,225,261` (lee parches.py), `mapa.py:40` (tramos.py), `sin_polestar.py` (ya tolera que no estén: sin BASE.json usa `legal.DERIVADOS_POLESTAR`), `legal.py` (`AVISOS_CON_POLESTAR`, `revisar_datos`), `tools/banco/run.py` y `prueba.py` (`MODULOS` viejos), `texturas.py` (SALTAR), docs (`ARQUITECTURA.md`, `DISENO-GUIAS-DIFERIDAS.md`, `INTERFAZ.md`, `KIT.md`, `MAPA.md`, `PLAN.md`, `PLAN-SIN-POLESTAR.md`, `README.md`).
- `tools/sin_polestar.py --aceptar` en 0 (el trinquete sigue fallando si algo vuelve).

**Para CLAUDE.md** («Dónde está cada cosa», lo edita el coordinador):
- `motor/` → «El addon Alfa entero (su `.toc` propio `motor/Alfa/Alfa.toc` y sus atajos `Bindings.xml`); nada viene de Polestar.»
- `upstream/` → quitar la fila (ya no se baja; `referencia/` sigue: el código de la UI de WoW).
- «Publicar una versión», paso 2: `python -I tools/build.py` ya arma sin Polestar; `tools/fabrica.py` compara contra la referencia (y `fabrica_quitadas.json`).
- Nueva línea 1.5.0: «Sin Polestar en el armado: `motor/Alfa/Alfa.toc` (cada archivo nuevo de motor/Alfa va ahí), textos por idioma en `Alfa_Textos_<loc>` (`CargaIdioma.lua`), piezas viejas: instalador/`instalar.py` las quitan con copia y `Alfa_Nucleo/Viejas.lua` las apaga en el juego; banco: `puente_sin_polestar.lua`.»

## Tiempo de carga (perfil.py, tope 120 ms; la máquina estaba ocupada con otros agentes)

Ver el informe final de D (números de `tools/perfil.py --veces 3`).

## Escenas viejas sin el motor (pedido del coordinador, 29/11)

Ayudantes nuevos en `tools/banco/comun.lua`: `CON_MOTOR()` (el build trae `Alfa_Codex`) y `RETIRADO(que, cubre)` (dice en la salida lo que se dejó de probar a propósito y quién lo cubre ahora). El puente de banco (`tools/banco/puente_sin_polestar.lua`) da a las escenas viejas, **solo con piezas de Alfa**: `A.UI.Options` = `B.Ventana` (la tabla de la ventana), `A.Theme` = funciones del Kit con la misma firma (Refresh, Palette, Contrast, Clase, Retoque, EstiloKey, SkinKey…), `A.Widgets` = `Kit/Armazon` y `Kit/Piezas` (SIDE/TOP/SHELL, CopyBox, TeclaDe, OptionsRegistry), `A.Gamepad` = `K.Teclas`, `A.CharState()` = `AlfaCharDB`, `A.T` = `B.T`, `A.Nav` = N.Viaje, `A.Compat` = N.Cliente; lo mismo en `NS_OF("Alfa")`. Evita vueltas sin fin si una escena apunta lo propio de vuelta al nombre viejo.

**Retirado (probaba algo del motor que ya no existe) y qué lo cubre:**
| Escena | Qué se retiró | Lo cubre |
|---|---|---|
| prueba_116 | `Automation.Keep` (parche del motor de guías) | prueba_150_motor_guias (AlfaGuia) |
| prueba_135_rendimiento | `ns.Coalesced`, `Nav.Refresh`, `Names.learnGuid`, `Guides.Release`, la siguiente guía armada, `ClassGuide`/`FollowLog` | N.Juntar (mismo paso), prueba_149_viaje/150_flecha, prueba_150_datos_api, prueba_150_motor_guias |
| prueba_135_escenarios | `Names.Learn` con un GUID secreto | — (los nombres los da el juego) |
| prueba_136_ventana | el selector de guías del motor (`ShowPicker`) | prueba_150_ventana_c (página Ruta) |
| prueba_140_velocidad (entera) | guías del motor por tramo (`tramos.py`) y Codex en partes | prueba_150_motor_guias, prueba_150_datos_api |
| prueba_143_opt (entera) | `Engine.GetStepView` compartida (parche del motor) | prueba_150_motor_guias (costo por cuadro) |
| prueba_143_uxa | UX-A6, la lista de pasos del motor (`StepList`) | prueba_150_ventana_c |
| prueba_149_viaje | 3 pasos que comparaban contra el motor (`GetTravelData`, su estimado ±25 %, `FormatDistance`) | «Lo aprendido» y «Lo que cuesta» (siguen), prueba_150_flecha |
| prueba_141_viaje | los textos del elevador en `Alfa_esMX/Interface.lua` del motor | «La tarjeta del elevador» (Arrow.lua) |
| prueba_139_interfaz | `TituloDeGuia` del motor | la tarjeta de Hoy sin inglés (mismo paso) |
| prueba_150_ventana_a | Kit contra el tema del motor (`PASO_TEMA`) | prueba_150_ventana_b, prueba_letras, galeria150_accesibilidad |
| prueba_130_interfaz | `Theme.Legibility` (la de toda la paleta) | los contrastes con `K.Color` del mismo paso |

**Pasadas a lo propio:** prueba_148_cliente (`Cl.MARCOS_ERA` en vez de `A.MapFrames.era`), prueba_148_rutas (`R.CercaBuscar`), prueba_137_rutas (`Ru.XP.NIVEL`, `N.Viaje.Flecha`), prueba_138_mundo (`AlfaMundo.NivelesZona`), prueba_137_cierre/137_hoy/137_rutas/138_mundo/129_rutas/131_rutas/139_revision/142_rutas (su `con` no finge el motor si no está: la parte con AlfaGuia sigue), prueba_130_rutas y 148_rutas (la letra del botón de prueba: era el «SetText: Font not set»).

**Errores reales arreglados:** `Alfa_Bienvenida/Bienvenida.lua:429` (el saludo con `UnitName` en secreto: `N.Leer`), con su paso en prueba_150_sin_polestar (falla con HEAD). «SetText: Font not set» ×2: no era de Alfa: el botón falso de las escenas no tenía letra.

**Hueco de producto (no del banco):** `Cl.MARCOS_ERA` (los marcos clásicos «e») los llenaba Puente.lua desde el motor; sin él está vacío y `Alfa_Mundo/Datos.lua:373` (`C.MapaAMundo(..., "e")`) da nil en el juego. Hace falta llenarlo con datos propios (los marcos que mide `/alfa mapas` → `tools/mapas.json`, que todavía no existe). También `tools/datos.py` (`marcos()`) cae a `upstream/.../MapFrames.lua` sin `tools/mapas.json`: el paso 2 no puede borrar upstream/ hasta tenerlo. En el banco, sin esos marcos `C_Map` no da coordenadas (prueba_149_eta, 149_flecha).

## Los marcos de los mapas propios (tools/mapas.json, 29/11)

`tools/datos.py marcos()` lee solo `tools/mapas.json` (59 mapas y la rejilla de 4 continentes que Toxic midió con `/alfa mapas`); sin él se detiene y dice cómo hacerlo. Fuera el respaldo `upstream/.../Polestar_QuestDB/MapFrames.lua`. Al volver a correr `datos.py`, los paquetes (`src/Alfa_Datos`, `src/Alfa_Datos_Objetos`) salen **idénticos byte por byte**: guardan los lugares en yardas del mundo, y los marcos solo sirven para el informe contra Polestar (`docs/notas-1.4.6/datos.md`, que ahora dice «con tools/mapas.json»: mediana 17 → 4 yd, 90 % por debajo de 410 → 40 yd). Ningún punto se movió; no hizo falta `legal.py --huellas`. `tools/prueba_datos.py`: 0 fallas en 63 casos. La comparación con Polestar de `datos.py` sigue siendo opcional (sin `upstream/` la salta).
`tools/territorios.py` esperaba este archivo (sin él, `src/Alfa_Mundo/Territorios.lua` va vacío y no hay `Media/Territorios/`): queda para el dueño de Mundo.

## Las máscaras de territorio (tools/territorios.py, 29/11)

Corrido con `tools/mapas.json`: 49 zonas con máscara (`src/Alfa_Mundo/Media/Territorios/<zona>.tga`, 256 x 256, 32 bits, blanco con alfa difuminado en la orilla; 13 MB sin comprimir, 243 KB en el zip) y `Territorios.lua` con su lista. Solo usa `tools/mapas.json` (la rejilla y los marcos que dio el juego); nada de OpenMap. Viajan en el build (src/ entero) y `legal.py` las trata como propias (no están en TERCEROS). Prueba nueva: `tools/banco/prueba_150_territorios.lua` (falla con HEAD: la lista iba vacía): la lista y cada archivo, y que al acercar el mapa sobre Durotar el arte de una zona se recorta con su máscara.
Lo que ve el jugador: con «Más detalle al acercar el mapa» (`mundo.detalle`) y de cerca, el arte del juego de cada zona sale solo sobre su tierra (sin el rectángulo que se encima con las vecinas); la máscara no tiene color: el color es el del arte del mapa del juego.
Sin máscara: 2521 (su padre, 947, no tiene rejilla) y 2665 (sin padre). Falta un dato: `tools/mapas.json` no dice qué mapas son ciudades (el juego lo dice con `C_Map.IsCityMap`, que /alfa mapas no guarda); si 1453–1458 son las capitales, sus 6 máscaras viajan sin usarse (Lienzo pinta las ciudades con su orilla redonda antes de mirar la máscara). Para no inventarlo, se quedan; arreglo: que `/alfa mapas` anote `ciudad` y `territorios.py` las salte.

## Paso 2 hecho (29/11): sin las herramientas del camino de Polestar

Borrados: `tools/fetch_upstream.py`, `tools/parches.py`, `tools/motor.py`, `tools/diferir.py`, `tools/tramos.py`, `motor/BASE.json` y `motor/Alfa/Base/Puente.lua` (no se cargaba: solo unía con el motor). `tools/build.py` ya no tiene el camino viejo (`--con-polestar`): una sola forma de armar (`armar()`). Fuera de `tools/prueba.py` las guías diferidas, el «FABRICA SIN POLESTAR» y los módulos del motor de MODULOS; la línea POLESTAR falla con un solo uso. `tools/sin_polestar.py` cuenta 0 (sin BASE.json ni parches) y su trinquete quedó en 0 (`--aceptar`); probado: un `A.Codex` nuevo en src/ da «SUBE». `fabrica.py` sin `--sin-polestar` (siempre con `fabrica_quitadas.json`); `legal.py` sin `con_polestar`/`AVISOS_CON_POLESTAR`; `empaquetar.py`/`publicar.py` sin la excepción del build de Polestar; `falla_antes.py` arma versiones viejas (con sus herramientas, si las traen) y nuevas; `flecha_lobo.py`/`interfaz.py` ya no anotan en BASE.json; `llegadas.py` lee parches.py solo de las versiones viejas en git; `juego.py`/`restringidas.py`/`mapa.py` sin esas herramientas. Docs: README.md y ARQUITECTURA.md al día; aviso al principio de DISENO-GUIAS-DIFERIDAS.md, INTERFAZ.md y PLAN-SIN-POLESTAR.md. `upstream/` queda en disco (parecido.py lo usa si está). Quedan `dist-*` de versiones viejas (no pedidas).

### Para CLAUDE.md (lo pega el coordinador)

Filas nuevas de «Dónde está cada cosa»:
| `motor/` | El addon `Alfa` entero (su `.toc` propio `motor/Alfa/Alfa.toc` y sus atajos `Bindings.xml`): base, navegación, interfaz y texturas propias. Cada archivo nuevo va en `Alfa.toc` |
| `upstream/` | Ya no se usa para armar (se quitó `fetch_upstream.py`): si está en disco, `tools/parecido.py` compara contra Polestar |

(y quitar `upstream/` de la fila de `upstream/, referencia/`: `referencia/` sigue siendo el código de la UI de WoW, rama «forever»).

Línea 1.5.0:
- **1.5.0, sin Polestar en el armado (oleada 3):** `python -I tools/build.py` arma solo con `motor/` y `src/` (ningún archivo de upstream/ ni parche): el `.toc` del addon Alfa es `motor/Alfa/Alfa.toc` (no puede perder `AlfaDB`/`AlfaCharDB`/16001 ni un atajo: `TOC_FIJO`, `ATAJOS_FIJOS`); los textos de cada idioma en `Alfa_Textos_<loc>` (`Alfa_Nucleo/CargaIdioma.lua`). Las carpetas de antes (`Alfa_Codex*`, `Alfa_Guides*`, `Alfa_Nav*`, `Alfa_QuestDB`, `Alfa_ItemDB`, `Alfa_<idioma>`) no se arman: el instalador y `instalar.py` las quitan con copia, y en el juego `Alfa_Nucleo/Viejas.lua` las apaga (una vez, sin borrar). `tools/sin_polestar.py` en 0 y `prueba.py` falla con un solo uso; `legal.py` pide la historia `HISTORIA_POLESTAR` y `DERIVADOS_POLESTAR` está vacía; `fabrica.py` con `tools/banco/referencia/fabrica_quitadas.json` ({ruta: razón}). Banco: `tools/banco/puente_sin_polestar.lua` (las escenas viejas leen `Alfa.*` de lo propio), `CON_MOTOR()`/`RETIRADO()` en `comun.lua`. Mapas: `tools/mapas.json` (de `/alfa mapas`, ahora con `ciudad`) para `datos.py` y `territorios.py`.
