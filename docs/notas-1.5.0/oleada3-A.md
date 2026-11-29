# 1.5.0, oleada 3 — A: la interfaz de la guía sin Polestar

Build `ALFA_DIST=dist15-o3a` (desde ahora `python -I tools/build.py` arma sin Polestar). Textos:
`motor/Alfa/Interfaz/TextosAjustes.lua` (inglés, 333 claves) y `textos/<loc>/Alfa_1.5.0-o3a.json` (7 idiomas,
292 por idioma; lo demás ya estaba traducido en otros archivos). Prueba nueva: `tools/banco/prueba_150_o3a.lua`
(falla con HEAD: `tools/falla_antes.py`, 5 de 6 pasos).

## Qué quedó de cada pieza

| Pieza | Qué era para el jugador | Qué hice |
|---|---|---|
| `UI/GuideFrame.lua` (762) | la ventana de guía del motor | **Retirada.** Con Rutas cargado el rastreador (`Rastreador.lua`) toma `GUIDE_FRAME` y la vieja solo se escondía (`GuideFrame.lua:4261`); sin el motor no tenía qué mostrar. Inventario de lo que hacía y quién lo hace hoy: abajo. |
| `UI/Picker.lua` (404) | el selector de guías | **Retirado.** `Biblioteca.lua` toma `SHOW_PICKER`/`TOGGLE_PICKER`. |
| `UI/StepList.lua` (79) | la lista de pasos | **Retirada.** «Todos los pasos» del detalle del rastreador (`AlfaRuta.VerPasos`), con su clic derecho (empezar desde aquí / restablecer). |
| `Theme/Theme.lua`, `Theme/Widgets.lua` (290) | el tema y las piezas del motor | **Retirados.** Solo los usaban los tres de arriba; la ventana ya era del Kit (paquete 2). |
| Launcher (parche) | el botón flotante (`ui.launcher`) | **Reescrito de cero:** `UI/Lanzador.lua` (`AlfaBase.Lanzador`, marco `AlfaLauncher`, `ui.launcherPos`, `psMoving` para `/alfa acomodar`). Clic = ventana de Alfa (como el lobo del minimapa), clic derecho = menú, arrastre (Mayús con `ui.lockHud`), reglas del rastreador en combate y mazmorras, gris con Alfa oculto. |
| `UI.lua` del motor (sin archivo propio antes) | los valores de fábrica `ui.*` y el ruteo `TOGGLE_FRAME`/`SHOW_FRAME` | **Nuevo:** `UI/Interfaz.lua` (`AlfaBase.Guia`: `Alternar/Mostrar/Ocultar/Visible`; `HIDE_FRAME`; `B.GuiaAbierta` y `GUIDE_SHOWN` si no hay puente). Registra **todos** los `ui.*`, `update.*` y `behavior.*` de `fabrica.json` con los mismos valores (pedido del coordinador; los leen Rutas, Comodidades, Inicio, el Kit y la ventana). |
| Teclas (`Core/Commands.lua` del motor) | `Alfa.Bindings.*` y `BINDING_NAME_*` | **Nuevo:** `UI/Teclas.lua`. Las 11 `ALFA_*` con AlfaGuia y N.Viaje (Next/Prev = `AlfaGuia.Siguiente/Anterior`; NextWaypoint/PrevWaypoint = `V.OtroPunto(±1)`, luego `V.OtroLugar`, luego la meta siguiente del paso con `AlfaGuia.ApuntarMeta`; ReopenTab = `AlfaGuia.ReabrirCerrada`; Focus = muestra el rastreador y `K.Enfocar`; Menu/Options/Report por sus mensajes) y los nombres de las 18. Crea `_G.Alfa` solo si falta. `AlfaBase.Teclas`, `AlfaBase.NOMBRES_TECLAS`. |
| `Interfaz/TitulosGuia.lua` | traducir títulos en inglés de las guías del motor | Se queda `AlfaBase.TituloDeGuia` (lo prueban 139 y 150_d); fuera su bloque de compatibilidad. Ya no lo llama nadie del juego: se puede retirar en la 1.5.1. |
| `Welcome/WhatsNew/Lookup/Dungeons.lua` | enrutadores | **Renombrados** a archivos propios: `UI/Bienvenida.lua`, `Novedades.lua`, `Buscador.lua`, `Mazmorras.lua` (fuera los bloques del motor). |
| Compatibilidad en `Core/Reemplazos.lua`, `Maps/MinimapButton.lua`, `TitulosGuia.lua` | nombres viejos (`ns.Reemplazo`, `ns.Maps.*`, `ns.TituloDeGuia`) | Quitados. `Rz.Tarjeta` y `Rz.AlCambiarGuia` quedan como ganchos que pone quien dibuje (sin ellos, nada). `Rares/Toast.lua` lo está tocando B: su bloque `ns.Rares` es de B. |
| `UI/Options.lua` | la ventana de Alfa | Sin bloque del motor (`Motor.*`), sin `ns.L`: 298 textos del motor → claves propias en español (escritas de nuevo, con su inglés también nuevo). |

### `Options.lua` en detalle
- `Pr.NOMBRES_VIEJOS` + `Pr.nombre` (`O.Nombre`, `AlfaBase.Ventana.Nombre`): un registro viejo con el nombre del
  motor en inglés («Quests», «Faster questing»…) llega a la misma página, pestaña y sección (en `add()`).
- El buscador de ajustes busca también por el inglés (`englishOf` con `AlfaBase.Ingles` = el `M.EN` de la interfaz).
- «Buscar en todo Alfa» (misiones, raros, PNJ por nombre): con la Enciclopedia (`AlfaEnciclopedia.Resultados`, nuevo
  en `src/Alfa_Enciclopedia/Pagina.lua`; solo con su catálogo ya armado, lo pide fuera de combate).
- El mando: `AlfaBase.Mando = { Register, Within, BindingRow }` si quien lo maneje (B) lo pone; sin él, la ventana
  sin mando. Las filas de tecla (`kind = "binding"`) salen con `K.Atajo` si no hay mando.
- Engrane de las líneas de ruta: solo si alguien pone `AlfaBase.LineasRuta.Ventana` (B).
- La flecha en el menú de Alfa: `nav.arrow` directo (antes `Nav.ToggleArrow`).
- Fuera: la página de la Grabadora (Alfa_Recorder no viaja), «Guías de la comunidad» y «Guiding Stars» (del motor),
  el aviso de Shortest Path Forever en las ayudas, y las filas que solo leía la ventana vieja (`ui.wholeStep`,
  `maxHeight`, `notesOpen`, `upcoming`, `upcomingOpen`, `locked`, `growUp`, `barsBottom`, `pos`, toda «Apariencia ›
  Ventanas › Ventana de guía»: `style`, `backing`, `barShown`, `scale`, `width`, `opacity`) y `update.card` (su
  aviso era del motor: nadie lo muestra sin él). Sus valores de fábrica siguen registrados.
- «Misiones de grupo» (`behavior.groupQuests`) sale solo si AlfaGuia trae `GruposPendientes` (hoy no).
- La vista previa de Apariencia: textos propios, sin nombres del juego.
- «Acerca de»: créditos y la historia con el texto de D (`legal.py --creditos` corrido).

## Lo que cambia para el jugador
- Desaparecen de Ajustes las filas que no hacían nada (las de la ventana de guía del motor, la Grabadora, el aviso de
  versión nueva). Ningún valor guardado se toca.
- Las teclas `ALFA_*` vuelven a funcionar sin Polestar (con el armado sin motor no hacían nada).
- **Rastreador (pedido del coordinador):** botón «‹» (ver el paso anterior) junto a Omitir, la **rueda del ratón**
  sobre el rastreador mira pasos (arriba anterior, abajo siguiente), «Reabrir «X»» en su menú (la última pestaña
  cerrada) y **«Fijar: llevarla por el camino» / «Soltar esta misión»** en el clic derecho de una meta de misión
  (`AlfaGuia.Fijar`, con aviso y Deshacer). `AlfaRuta.AbrirRastreador` (lo usa la tecla).
- Algunos rótulos cambian de redacción (español nuevo): p. ej. «Lobo del minimapa», «Fijar la flecha y los botones».

## Inventario de la ventana vieja (lo que no está en el rastreador, para la 1.5.1)
Nada de esto se veía con Rutas cargado (la ventana vieja se escondía); no se pierde nada de hoy.
- Clic de una vez en la casilla de una meta (hoy, clic derecho › Marcar).
- «Lo que sigue»: vista previa de los 1-2 pasos siguientes, con clic.
- Ancho, escala y opacidad del rastreador (hoy fijo, 344).
- «Reportar un problema» y «Buscar en la Enciclopedia» en el menú del rastreador.
- «Todos los pasos» con las líneas de cada paso, encabezados por rango de oficio y globo por fila.
- Biblioteca: filtros por facción, zona y nivel, carpetas, «cerradas hace poco», chips «De grupo» / «Desde nivel N».
- Pregunta de misiones de grupo que saca la misión de la ruta («Saltarla / Hacerla en grupo»).
- Ciclar el siguiente punto o PNJ de una meta (AlfaGuia no trae `OtroPunto`).
- Menores: combate «Atenuar» (`ui.combat = "fade"`, hoy solo «hide» hace algo), distancia en «Mientras estás aquí»,
  deshacer una meta opcional omitida, la nota «la entrega otra guía» (`m.carried`), fijar desde el registro del juego.

## Para el coordinador / otras letras
- D: orden de carga ya en `motor/Alfa/Alfa.toc`. BASE.json conserva los nombres viejos (D lo quita).
- B: `AlfaBase.Mando` (mando en la ventana), `AlfaBase.LineasRuta.Ventana` (engrane), `Rz.Tarjeta` (tarjeta de avisos
  de clase), el bloque `ns.Rares` de `Rares/Toast.lua`.
- C: `src/Alfa_Rutas/Pagina.lua` ya no lee `A.L` (lo quité: los nombres viejos los acepta la ventana). Quedan en Rutas
  los `M.A` de `Montura.lua:130`, `Barcos.lua:195`, `CerrarTodo.lua:832`, `MapaGrupo.lua:196` (errores de humo sin
  Polestar) y `revisar.py` en `Datos.lua:314,327`.
- `sin_polestar --contar`: lo de A en 0 (Teclas.lua sin contar `Alfa.` al poner el global). La subida «src: Núcleo
  15 → 17» no es mía: `src/Alfa_Enciclopedia/GloboOrigen.lua` (`local A = C_UnitAuras`, falso positivo del contador).
- `fabrica.py`: ningún valor de `ui.*`, `update.*`, `behavior.*` se pierde ni cambia.

## Pruebas
- `prueba_150_o3a`: 6 pasos, 0 fallas propias (con el armado sin Polestar; los errores que quedan en esa escena son de
  Rutas `M.A`). Falla con HEAD (Alfa.Bindings, TOGGLE_FRAME, nombres propios, botón flotante, rastreador).
- `prueba_150_sin_polestar` (de D): 6/0.
- `textos.py estado`: 0 con problemas, 0 faltan. `globales.py`: 0. `humo.py`: 2 errores, ambos de Rutas (`M.A`).
- `prueba_botones`: completa (ya no se corta), sin fallas de A; quedan 2 de Rutas (`Viaje.lua:51` `M.A`, y el botón de
  `Cerca.lua` que toma el clic sin dibujar). `prueba_141_raton`: 1 falla, de Rutas (`Peligro.lua:43` `M.A`).
  `prueba_letras`: 0 descentrados, 0 con poco contraste (las fallas eran los `M.A` de Rutas).
- `regresion.py` contra la 1.4.6: 17 de 22 capturas cambian, por otros paquetes; ningún texto nuevo de A en el pie
  (se quedaron «Recargar» y «Misiones», cortos como antes).
- `humo.py`: 0 errores (ya con lo de C).
- Pendiente: `Options.lua` sigue marcado «reescribe uno de Polestar» (BASE.json/legal) porque el modelo de páginas
  y el buscador vienen del de Polestar. No tiene usos del motor; reescribirlo de cero es para la 1.5.1. Mientras
  tanto, D conserva la línea 4 de los créditos.

## Revisar en el juego
1. Opciones del juego › Atajos › Alfa: los nombres, y que Siguiente/Anterior paso, Reabrir pestaña, Siguiente lugar y
   Mostrar/ocultar la guía hagan lo que dicen (también dentro de una mazmorra: abre la guía ahí).
2. Ajustes › Guía › Mostrar y ocultar › Botón flotante: aparece, clic abre la ventana, se esconde en combate con
   «Ocultar», se mueve con arrastre (Mayús si está fijado) y recuerda su lugar.
3. Rastreador: «‹», la rueda, «Reabrir …» tras cerrar una pestaña, fijar/soltar una misión desde su clic derecho.
4. La ventana de Alfa en inglés y en otro idioma: páginas, pestañas y ayudas traducidas; buscar «minimap» en español.
5. Acerca de: créditos nuevos.

## Segunda tanda (pedidos del coordinador)

### Nada que se parezca de más a Polestar
- **`tools/parecido.py`** (nuevo): compara cada archivo de Alfa con cada uno de `upstream/` (líneas normalizadas, sin
  comentarios ni espacios, Polestar → Alfa, fuera las triviales): % de líneas iguales, el tramo seguido más largo y las
  funciones con el cuerpo igual (3+ líneas no triviales). `python -I tools/parecido.py [archivo...]`; `--revisar` mira el
  build (ALFA_DIST) y falla con un tramo de **8+** líneas; está en `prueba.py` (línea `PARECIDO`), sin `upstream/` pasa.
- **Options.lua reescrito por partes** (35 tramos y 15 funciones iguales → tramo máximo 4, 0 funciones): el modelo de
  páginas (`pageOf/parteDe/vaAntes/paginaConClave`, `Pr.DE_LA_PAGINA`), Acerca de (una pila de bloques), los controles y
  su columna (`PIEZA` por tipo, `O.Rows`, `layoutSections`, `vistaVacia`, `Pr.vistaNueva`), la vista previa, las
  pestañas que se ven, `pageByKey`, `O.Controls`, `O.StepTab`, el cambio de letra y el buscador: **`UI/BuscarAjustes.lua`**
  nuevo (`AlfaBase.BuscarAjustes`: plegar, consulta, palabras, puntaje, sinónimos, errores de dedo; los mismos puntajes).
- Fuera del gate (tramos de 8+): `Kit/Piel.lua` (la tabla del arte del juego, ahora por carpeta y en píxeles del archivo;
  las medidas del Clásico por grupos), `Rares/Toast.lua` (el botón seguro y el degradado), `Builds/Puntaje.lua` (las
  claves de GlobalStrings por estadística de Alfa). También: la paleta del Clásico y `RIVALES` (`Kit/Tokens.lua`), la
  escala de la cabecera (`Kit/Armazon.lua`), `Raros.DecidirFundador` (una lista de reglas) y las 4 funciones iguales
  (`B.NombreCalidad`, `base` de Ajustes, `desplazableDe` de Mando, `colocarMundo` de Pines). Quedan tramos de 5-6 líneas de
  armado de marcos (SetFrameStrata/SetClampedToScreen/EnableMouse...) en Armazon, Piezas, Comandos, VueloReloj, Pesca/Metas,
  Bolsas/Botones, GameMenu, Toast: genéricos.

### Ajustes que vivían en las páginas del motor
- Descubrir › Raros: `rares.enabled/alerts/treasureAlerts/combatAlerts/sound/soundKit/cooldown/toastSeconds/founder`,
  «Ver un aviso de prueba» (`AlfaRaros.Muestra`), `vignettes/nameplates/target/mouseover`, «Borrar el historial»
  (`AlfaRaros.Borrar`, con aviso antes).
- Guía › Flecha y rutas: `nav.mapPlan`, `nav.nearbyMenu` (Otros puntos), `nav.castPrompt` (Flecha).
- Misiones › Grupo: `party.share/show/panel/lootNeeds` y las del chat (`party.chat/chatLoot/chatEcho/chatOnlyNeeded/
  chatHideOthers`).
- Comodidades › Minimapa y coordenadas: `maps.minimapButton`, `maps.minimapCoords`.
- Comodidades (en `src/Alfa_Comodidades/Opciones.lua`, con su inglés en su Textos.lua): `qol.sellJunk/autoRepair/
  repairGuild/itemMarks/instantQuestText/fastLoot/acceptPartyFriends/acceptSummon/acceptResurrect/autoReleasePvP/
  declineDuels/declineGuildInvites/declinePartyStrangers/hideErrors/hideQuestTracker` (las hace Calidad.lua; antes su fila
  era del motor). Sin fila: `qol.guideNameTarget` (nadie lo hace sin el motor).
- La pestaña «Vendors» vuelve a llamarse «Mercaderes» (como la conocían los jugadores; `prueba_132_ajustes`).
- El mando de la ventana: `N.Mando` (Alfa_Nucleo/Mando.lua). «Buscar en todo Alfa»: misiones de AlfaDatos con su nombre del
  juego, los raros que viste (`AlfaRaros.Historial`) y los PNJ del catálogo de la Enciclopedia.
- Los comandos de la guía (`/alfa show, hide [arrow], guides, options, next, prev, skip, reset, reopen, status, guide <id>`)
  en `UI/Interfaz.lua` con AlfaGuia (se registran al entrar si nadie los tomó).
- `Core/Reemplazos.lua` publica `AlfaBase.Reemplazar/Reemplazo/ReemplazoVisible` (sin el puente, `N.Reemplazar` no los
  pasaba al registro de la base).

### Escenas con su puente 1.5.0
128_interfaz (todo Alfa con AlfaDatos/AlfaRaros), 132_menu (menú del Kit), 134_guias (RETIRADO: guías diferidas del
motor), 137e_planes (sin la ventana de guía del motor), 150_ventana_b y _c (RETIRADO: gemelos del motor; las capturas lo
cubren), 150_ventana_d (Buscador/Mazmorras propios). 130, 135_*, 136, 140_ventana, 140_pulido, 148_kit, 150_ventana_a/_e
pasan.
- Misiones › Misiones › Automático: `behavior.autoAccept` y `behavior.autoTurnin` (los hace `Alfa_Comodidades/Misiones.lua`).
- «Créditos y licencias»: la línea de historia de Polestar que pidió D/el coordinador (legal.py la revisa palabra por
  palabra); la historia de «La historia de Alfa» ya no repite lo de Polestar.
- Pendiente de otras letras (no de A): `AlfaGuia.EmpiezaConVerbo` (140_revision2, C), Recolección/Enciclopedia «Guíame» y
  Minería (140/141/142 economía), recompensa (140_misiones), costo de 150_motor_guias bajo carga.
