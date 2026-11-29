# 1.5.0 — paquete 2: la ventana y la interfaz del motor que quedaba

Build `ALFA_DIST=dist15-ventana`. Textos: `textos/<loc>/Alfa_1.5.0-ventana.json` (54 por idioma). Pruebas nuevas:
`tools/banco/prueba_150_ventana.lua` (mejoras U37/U18/U25/U29/U30/U10 y «la ventana sin el motor») y
`prueba_150_ventana_a..e.lua` (las cinco partes de abajo). Todas fallan con HEAD (ver «Pruebas»).

El trabajo se repartió en cinco partes en paralelo (A–E) sobre un contrato común: tres tablas nuevas del Kit con
nombres de Alfa y **la misma firma** que la función del motor que reemplazan, primero como puente temporal y luego
escritas de cero (leyendo el comportamiento, sin copiar código). La ventana (`Options.lua`) se cableó a esos nombres.

## Lo nuevo del Kit (las tres tablas)

| Tabla | Archivo | Reemplaza | Nombres |
|---|---|---|---|
| `K.Piel` (Pi) | `Kit/Piel.lua` | `Theme.Skin/CutShape/CutBorder/Border/Band/...` y el arte de Clásico WoW de `GameSkins.lua` | `Pintar Tipo Repintar PestanaElegida Enfocada Forma Borde CortesDe BordeRecto OcultarBorde Arista Suelo Banda CoordsBanda ALTO_BANDA ConBanda Velo PintarVelo SombraTexto Lavado Icono IconoVerbo Metrica Clave DelJuego CORTE Esquema Esquemas Pieles PonerSombra Letra BordeVentana AlfaFondo FondoAcento FondoMasClaro EsCristal EtiquetaEnJuego Juego JuegoFila JuegoOcultar JuegoCasilla JuegoDeslizador JuegoFlecha JuegoPestana JuegoBotonIcono JuegoCabecera JuegoTira JuegoEstado` |
| `K.Piezas` (P) | `Kit/Piezas.lua` | `Widgets.lua` 1-2435 (piezas, filas, menú, diálogo, desplazable) | `Divisor Relleno CortesEsquina Globo OcultarGlobo GloboPropio SinGlobo TeclaDe GloboObjeto GloboHechizo ClicObjeto ClicHechizo Resalte BotonIcono PonerIcono Enmarcar EstadoIcono Boton TextoBoton RepintarBoton Enlace TextoEnlace Confirmar Casilla Etiqueta Pildora Chip PonerChip ALTO_CHIP Avance PonerAvance Ligar ApagarCuando Prendido RefrescarTodo Cambiado AlCambiarLetra AltoFila ALTO_FILA AcomodarFila DetallesFila Interruptor Llave Deslizador PielDeslizador Menu CerrarMenu MenuAbierto MANDO_MENU AlCrearMenu Desplegable Muestra FilaInfo FilaAccion Mosaico AcomodarMosaico CajaBusqueda PistaBusqueda CajaCopiar TextoCopiar ElegirCopia Desplazable HijoDesplazable AltoDesplazable DesplazarA AcentoClaro Aro AcomodarAro Bruma Modal CerrarModal ModalAbierto EncabezadoSeccion ALTO_SECCION PanelFila PonerSeccion` |
| `K.Armazon` (Ar) | `Kit/Armazon.lua` | `Widgets.lua` 2436-4277 (el armazón de la ventana) | `Ventana MEDIDAS ARRIBA LADO Pildoras Pestanas Secciones Pie Titulo TituloArriba Cuerpo IconoPagina Estado EstadoArriba PonerEtapa etapa Memoria EscalaCabecera AjustarPartes Personaje AjustarEscala MarcaAgua Riel Nav AltoNav` |

La tabla vieja → nueva (para `tools/migrar.py`) es la de los `MAPA`/`CONST` de los puentes, guardada aquí:
`W.X → P.Y` / `Ar.Y` y `Theme.X → Pi.Y` según esas listas; además `W.Text/Tex/Color/Painter/TextWidth →
K.TextoAspecto/TexturaAspecto/Colorear/Pintar/AnchoTexto`, `Theme.Color/Hex/Accent/Media/Pixel/OnChanged/RetextLater/
Legible/Clase/ClassColor → K.Color/Hex/Acento/Medio/Pixel/AlCambiarEstilo/ReescribirEn/Legible/Clase/ColorClase`,
`W.OnOptionsRegistered → AlfaBase.AlRegistrarPagina`, `ns.T → AlfaBase.T`, `Theme.Refresh → K.Refrescar`,
`Theme.SetShadow → K.SinSombra`. Para quien migre: lo que **guarda** la piel del Kit va en `alfaPiel/alfaBorde/
alfaBordeCorte/alfaSombra` (no `psSkin/psBorder`): no leerlos, usar `Pi.OcultarBorde/Suelo/Arista`; lo que se le
**pide** a un marco sigue siendo `psBare, psCut, psSelected...`. `K.Colorear` y `K.Pintar` comparten un solo pintor
por región: una región que necesita los dos, un solo pintor que haga ambas cosas.

### A — la paleta y la piel (`Kit/Tokens.lua`, `Piel.lua`, `Bando.lua`, `Plantillas.lua`, `Comun.lua`, `Theme.lua`)
- `K.Color` y toda la paleta ya no le piden nada al tema: `K.Paleta()` la arma con los datos de Alfa Forever
  (esquemas, Clásico WoW, Cristal, tu fondo y brillo, piso de lectura, acento tuyo/clase/EllesmereUI/estilo,
  lavados, daltonismo, retoques de alto contraste y bando con `K.Retoque`). `K.Refrescar()` emite `ALFA_PALETA`.
- `motor/Alfa/Theme/Theme.lua` sigue para GuideFrame/Picker/StepList (paquete 1): corre también los retoques del Kit
  (por el global `AlfaNucleo`), se repinta con `ALFA_PALETA` y usa los 3 escalones de letra. Así la ventana de guía
  y las del Kit se ven igual.
- Las pieles ocultas de Polestar (halo, hearth, forever, blizzard) ya se veían como Alfa: no se trajeron.
- Igualdad probada: paleta del Kit = la del tema, color por color, en 21 aspectos; gemelos tema/Kit (DUMP) de 21
  tipos de marco en los 5 estilos, repintado, formas, bordes, banda, velo, sombra y el arte de Clásico.
- **U24** (letra en 3 escalones): `nucleo.letra` = `normal | grande | enorme` (fábrica `normal`), `K.NivelLetra()`
  (0/1/2), `K.PonerNivelLetra(n)`; **migración 8** (`K.MigrarLetra`): quien tenía «Letra más grande» queda en
  `grande` (nadie cambia de aspecto). `nucleo.letraGrande` sigue andando y va de la mano. Cuerpo 13 → 15 → 18.
- **O14** (repintar solo lo visible): un cambio de aspecto pinta lo que se ve; lo escondido espera al `OnShow` de su
  marco oculto más cercano (`K.PintarCuandoSeVea`, `K.Despertar`, `K.Dormidos`); los textos siempre (las páginas los
  miden). Un marco que su pintor esconde/muestra se pinta al momento; al mostrarse cualquier marco vigilado se pinta
  todo lo pendiente que ya se ve. En el banco, un cambio de estilo con la ventana cerrada deja 1086 piezas para
  después (76 ms el cambio).

### B — las piezas (`Kit/Piezas.lua`)
- Todas las de la tabla, de cero, con los mismos campos `ps*` en lo que devuelven (Options y las páginas leen lo de
  siempre). Igualdad: gemelos motor/Kit con DUMP en 12 aspectos, recién armadas, repintadas y con el ratón encima;
  comportamiento (interruptor ligado, depende de otro, clic derecho = fábrica, deslizador, menú, diálogo, Esc,
  combate). La ventana de HEAD con un proxy a las piezas: las 22 capturas iguales con color.
- El menú y el diálogo del Kit son otros marcos que los del motor (que siguen para GuideFrame/Picker): abrir uno cierra
  el otro.

### C — el armazón (`Kit/Armazon.lua`)
- `Ar.Ventana` con las formas lateral, de arriba y clásica (riel, escala en la cabecera), pastillas, pestañas,
  secciones, pie, título, cuerpo, tu personaje... Igualdad: gemelos en 10 aspectos × 6 formas, clics con los mismos
  argumentos, arrastre, X, Esc, escala de la cabecera.
- El pie (`Ar.Pie`) se vuelve a medir con la letra de ahora al cambiar el aspecto y al mostrarse/esconderse un botón
  (antes, igual que en el motor, al 140 % «Restablecer página» se salía de su botón: lo mostró la galería de U74); si
  no cabe, los botones fantasma de la izquierda con ícono quedan solo con el ícono y su nombre en el globo. A tamaño
  normal, igual pixel a pixel.
- Del motor a lo propio: `ns.stage → Ar.etapa` (nil), Discord → `N.Emitir("SHOW_DISCORD")`, la versión →
  `AlfaBase.version`, la rama de tu personaje → `N.Equipo.Rama()` (**revisar en el juego**: puede mostrar «build»/
  «talentos» donde el motor no mostraba nada).

### D — lo suelto del motor (`Toast`, `MinimapButton`, `GameMenu`, `PartyChat`, `Reemplazos`, `Interfaz/*`, `Welcome`, `WhatsNew`, `Lookup`, `Dungeons`)
- Reescritos de cero con nombres de Alfa: `AlfaBase.Tarjeta` (la tarjeta del raro), `.Minimapa`, `.BotonEsc`,
  `.ChatGrupo`, `.Reemplazos`, `.TituloDeGuia`, `.T` (el traductor de la interfaz propia), `.Buscador`, `.Mazmorras`.
  La tarjeta del raro y el lobo del minimapa se ven igual pieza por pieza (`BANCO_FIRMA_TARJETA=1`).
- Bienvenida, Novedades, Buscador y Diario de mazmorras del motor **ya no se arman ni se muestran**: todo va a las
  páginas de Alfa. Los cuatro archivos quedan como ruteadores mínimos: **no se pueden borrar todavía** (el build pone
  `motor/` encima de Polestar: borrarlos traería la ventana de Polestar); salen del orden de carga cuando el paquete C
  saque Polestar del build.
- El chat de misiones: el objeto que inicia una misión lo dice el juego (`C_Container.GetContainerItemQuestInfo`);
  «todos tienen Alfa» por los mensajes ocultos del grupo (sin el `Party.lua` del motor).
- Diferencias que el jugador podría notar: con Bienvenida/Enciclopedia/Mazmorras apagados, `/alfa welcome`,
  `/alfa whatsnew`, «Buscar» y «Mazmorras» ya no abren las ventanas viejas; «Todos tienen Alfa» olvida a alguien solo
  al salir del grupo. Con la nueva `Dungeons.lua` la página de Mazmorras vuelve a mostrar «Para tu nivel ahora» (como
  en la referencia de la 1.4.6) y Hoy dice «· N misiones para recoger» de esa mazmorra.

### E — herramientas y teclas
- **O19**: `tools/ingles.py` (4 líneas en `tools/build.py`, tras el paso de idiomas) lleva todos los `M.EN` de los
  módulos a `Alfa_Ingles` (LoadOnDemand); `Alfa_Nucleo/Ingles.lua` (lo pone el build primero en su .toc) lo carga solo
  si Alfa no está en español. ~1,39 MB que en español ya no se leen (−4,3 MB de basura al entrar en el banco). Queda
  el `ns.EN` del motor (~42 KB).
- **U72**: `prueba_letras` mide el contraste de cada texto contra lo que tiene debajo (≥ 4,5:1; ≥ 7:1 con alto
  contraste). Hoy **falla con 9** (no se bajó la regla; ninguno es de la ventana): el saludo de la Alianza en
  Bienvenida 4,34:1 (`K.TarjetaBando` mide contra «panel» y debajo está el metal), «TU BANDO» de Manada 3,36:1 (rojo de
  la Horda), y con alto contraste el naranja de «aviso» de Fogata (6,73:1: Combate, Mundo, Recolección), el morado de
  Mazmorras (6,85/5,57:1) y la línea de nivel de la Enciclopedia.
- **U74**: `tools/banco/galeria150_accesibilidad.lua` → 20 capturas `shot-150-acc-<modo>-<página>.png` (alto
  contraste, daltónico, letra grande, texto al 140 %, todo junto) sobre la noche. Mostró: al 140 % «Restablecer
  página» se salía del pie (arreglado en C), un texto de Combate se corta, y en Hoy las
  cifras de «Tu sesión»/«Tu guía» pisan su rótulo (Inicio).
- `K.Atajo` sin el servicio de teclas del motor: `K.Teclas` propio (nombres, quién usa una tecla, poner/quitar,
  esperar una tecla en `AlfaTeclaEspera`, nada en combate). No se trajeron las combinaciones de dos botones del mando.

## La ventana (`motor/Alfa/UI/Options.lua`)
- Toda la ventana con el Kit: `Pi.*`, `P.*`, `Ar.*` (proxys perezosos: el Kit carga después del motor); `SH` lee
  `Ar.MEDIDAS` al usarse; el registro de páginas por `AlfaBase.AlRegistrarPagina`; la letra nueva con
  `P.AlCambiarLetra` (al conectar); `T = AlfaBase.T`; la flecha a su lugar con `N.Viaje.RestablecerFlecha`; las
  distancias con `N.Viaje.Distancia`; «la ventana de guía a la vista» con `AlfaBase.GuiaVisible`; lo guardado por
  personaje (`AlfaCharDB.ui`) directo; «¿traducción con IA?» propio (las 7 lenguas que no son español ni inglés: antes
  el motor decía solo 5); «Tu guía» lee primero el motor de guías propio (`AlfaGuia`: Actual/Avance/PasoVivo/Vista/
  Total, con el ícono de cada tipo) y el del motor solo si no está; «Reiniciar el avance» igual (`AlfaGuia.Reiniciar`).
- Las páginas del motor (guías de la comunidad, «Guiding Stars») se registran solo si el motor las trae.
- `SHOW_OPTIONS`/`TOGGLE_OPTIONS`: mientras el motor está, él los atiende con `UI.ShowOptions` (se le publica); sin él,
  la ventana los escucha sola.
- `sin_polestar` (cuenta.py): **237 → 8**, todos en el bloque «COMPATIBILIDAD CON EL MOTOR» del principio y la línea
  `local L = ns.L` (ver «Lo que queda»).
- Visual: con mis archivos y los de A–E contra los mismos de HEAD (`comparar_head.py --color`, el resto del árbol
  igual), las 22 capturas son iguales **salvo la píldora nueva «Lo que cambiaste»** en las páginas de Ajustes
  (pagina-bienvenida, -comodidades, -pantallas: 8 piezas nuevas, ninguna se va ni se mueve). Lo que `regresion.py`
  marca contra la 1.4.6 viene de otros paquetes (mismos avisos con nuestros archivos en HEAD).

## Mejoras de este paquete
- **U18** (una sola escala o las dos juntas): en Ajustes › Apariencia › Ventanas › Menús, «Mismo tamaño que las otras
  ventanas» (`nucleo.escalaJunta`, apagado de fábrica: nadie ve un cambio). Prendido, `ui.menuScale` (70-140 %) y
  `nucleo.escalaVentanas` (80-130 %) van juntas, cada una con su tope; al prenderlo la principal toma la de las demás.
  **Falta (Bienvenida, no es mío):** la misma fila junto a «Tamaño de las ventanas de Alfa»
  (`src/Alfa_Bienvenida/Pagina.lua`, la que dice «La ventana principal de Alfa tiene la suya en Apariencia»):
  `K.Interruptor(fila, { clave = "nucleo.escalaJunta" })` y quitar esa frase cuando esté prendido.
- **U24, O14**: parte A. **O19, U72, U74**: parte E.
- **U25** (teclado en las ventanas del Kit): `K.Teclado(marco)` (`Kit/Ventanas.lua`; `K.Ventana` lo pone solo,
  `opts.teclado = false` lo quita; la ventana principal también). Con el ratón sobre la ventana y fuera de combate,
  Tab / Mayús+Tab recorren los botones en orden de lectura con un aro del acento, Espacio/Intro los pulsan. Las demás
  teclas, y todas con el ratón fuera o en combate, siguen siendo del juego (Tab vuelve a ser «el enemigo más
  cercano»); tras cada tecla propia se devuelve el teclado al juego al siguiente cuadro. `K.Enfocables`, `K.Enfocar`,
  `K.Enfocado`, `K.TeclaVentana`; `boton.alfaSinTeclado = true` deja un botón fuera.
- **U29** («¿Callo estos?»): `K.CerroConX` (`Kit/Ventanas.lua`): el tercer cierre con la X de avisos del mismo módulo
  en una sesión pregunta una sola vez (para siempre, por módulo: `AlfaNucleoDB.kit.preguntoCallar`) «¿Callo estos?»
  con «Sí, cállalos» (`K.CallarFirma`, con su «Deshacer») o «No, déjalos». No pregunta por los errores, por lo ya
  callado ni por la pregunta misma.
- **U30** (una sola ventana de «lo que te perdiste» con pestañas): la ventana «Avisos» (`Momentos.lua`) suma pestañas
  por de dónde vino: «Al entrar», «Con la calma», «De Lya» (solo si separan algo), junto a Todos/Sin ver/módulos;
  `N.VerAvisos(pestana)` abre en una. **Falta (no es mío):** que la fila «Mientras entrabas» de Hoy
  (`Alfa_Nucleo/UltimaVez.lua`/Inicio) abra `N.VerAvisos("deentrada")` y que «Te perdiste esto» de Lya
  (`Alfa_Lya/Guia.lua`) mande a `N.VerAvisos("sinver")` en vez de su propia lista.
- **U37** («Lo que cambiaste» con «Volver a como venía»): página nueva en Ajustes (`cambios`): todos los ajustes que no
  están como venían, juntos por página (las filas registradas se cambian ahí mismo; las del Kit de las páginas
  propias salen con su «Ver»), y «Volver a como venía» con aviso antes y «Deshacer» después (no toca la escala,
  `GUARDAR_AL_RESTABLECER`). `O.Cambiados()`, `O.VolverComoVenia()`.
- **U10** («Enséñame» señala controles reales): `N.Ventana.ControlPrincipal()` da el primer control que se ve y se
  puede tocar en la página (y su nombre); el paso 2 del recorrido de la primera vez (`Alfa_Bienvenida/PrimeraVez.lua`,
  `Pv.ControlPrincipal`) lo señala y dice «Empieza por aquí: «…».» (antes señalaba todo el cuerpo).

## Lo que queda (con su porqué)
- **`local L = ns.L` en Options.lua** (370 textos de Polestar con su traducción de los paquetes de idioma del motor:
  las páginas de la guía, la flecha, el mapa, Acerca de...). Pasarlos a claves en español con traducción propia son
  ~370 × 8 textos, y casi todos son ajustes del motor de guías/la flecha que el motor propio va a rehacer: conviene
  hacerlo cuando esas páginas sean de `AlfaGuia` (paquete 1) para no traducir dos veces. Sin el motor, `ns.L` no
  existe: **antes de sacar Polestar del build hay que hacerlo** (o la ventana sale en inglés).
- **El bloque de compatibilidad de Options.lua** (7): `ns.Nav` (HandoffOption/handoff de Shortest Path Forever,
  ToggleArrow con sus avisos), `ns.Engine` (solo si no hay AlfaGuia), `ns.UI` (Picker, StepSummary/GoalText,
  ShowLineStyle, Packs, Thanks, y publicar `UI.Options/ShowOptions/settingsCategory`), `ns.RouteLines` (estilos de la
  línea de ruta), `ns.Search`/`ns.Codex` (el buscador «En todo Alfa»: AlfaDatos no tiene búsqueda por nombre),
  `ns.Gamepad` (navegar con el mando y las filas de tecla de su página). Cada uno da nil sin el motor.
- **D**: 33 usos en un bloque de compatibilidad por archivo (Lookup 11, Reemplazos 8, MinimapButton 6, Toast 5,
  Dungeons 2, TitulosGuia 1): nombres viejos que piden `tools/parches.py`, GuideFrame/Picker y el Launcher. Quién debe
  cambiar a qué: `C:\...\notas-d` (copiado abajo).
- **Widgets.lua (284) y Theme.lua (6)**: ya **no los usa ningún archivo del paquete 2**; quedan para GuideFrame,
  Picker y StepList (paquete 1) y lo que aún los lea en `src/`. Cuando el paquete 1 termine se pueden quitar del orden
  de carga (no borrar mientras el build ponga `motor/` sobre Polestar).

### Quién todavía llama los nombres viejos (de la parte D)
- `ns.Maps.ButtonTip/PaintHidden/ShowMenu/OpenAlfa` → `AlfaBase.Minimapa.Globo/PintarOculto/Menu/AbrirAlfa`:
  `UI/Launcher.lua` de Polestar (líneas 53, 58, 86, 88 en dist) y su parche `tools/parches.py:125`.
- `A.Maps.RefreshMinimapButton` → `AlfaBase.Minimapa.Refrescar`: `src/Alfa_Comodidades/Minimapa.lua:78`.
- `ns.Reemplazos.*`, `ns.Reemplazo`, `ns.ReemplazoVisible` → `AlfaBase.Reemplazos.*` (`Visible`):
  `tools/parches.py:301-369`, `GuideFrame.lua:4260-4261,5598`, `Picker.lua:2177-2179,3130,3155`, `Base/Puente.lua:306`.
- `ns.TituloDeGuia` → `AlfaBase.TituloDeGuia`: `tools/parches.py:48`.
- `UI.ShowLookup` → `AlfaBase.Buscador.Abrir`: `GuideFrame.lua:5498`; `UI.LookupRows/HideLookupRows/LookupCount/
  LookupTotal` (ya no ponen filas): `Picker.lua:2788-2800`; `A.UI.Lookup.OpenGuide` → `AlfaBase.Buscador.AbrirGuia`
  (o `AlfaGuia.Abrir`): `src/Alfa_Enciclopedia/Pagina.lua:78`.
- `UI.DungeonsSection.HandIn` → `AlfaBase.Mazmorras.Entregar`: `GuideFrame.lua:2861,3041`. **Falta en Alfa_Mazmorras
  (paquete 3): `AlfaMazmorras.Entregar(clave)`**; sin ella, «Entregar lo de la mazmorra» abre la página de esa mazmorra.
- `ns.Rares.Toast.*` → `AlfaBase.Tarjeta.*` (`Show→Mostrar, Hide→Ocultar, Facts→Datos, Distance→Distancia,
  TargetMacro→Macro`): pruebas `prueba_124:85`, `127:111`, `132_cerca:96`, `137_anuncios:541-559`, `140_anuncios:682`,
  `147_motor:54` (siguen andando por el bloque).
- `UI.Options/UI.ShowOptions` (ventana): `GuideFrame.lua:2911,2927,4714`, `Picker.lua:2251,3110` → `N.Ventana.Abrir`.
- Lya (paquete 6), U24: `K.NivelLetra()` (1 = `globoGrande`, 2 = `globoEnorme`) o `SETTING_CHANGED` de `nucleo.letra`.
  Bienvenida: el interruptor «Letra más grande» (`Pagina.lua:96,501`, `Asistente.lua:251`) → desplegable de 3
  (`K.PonerNivelLetra`).

## Para el coordinador
- `src/Alfa_Nucleo/Alfa_Nucleo.toc`: tres líneas nuevas tras `Kit\Comun.lua`: `Kit\Piel.lua`, `Kit\Piezas.lua`,
  `Kit\Armazon.lua`. (`Ingles.lua` lo pone el build en el .toc del dist, no está en el de `src/`.)
- `tools/build.py`: 4 líneas (O19, `import ingles` + `ingles.aplicar(dist, cfg)` tras `shutil.rmtree(idiomas)`).
- Migración 8 tomada (U24). Fábrica: rutas nuevas `nucleo.letra` y `nucleo.escalaJunta` (sin cambiar ninguna vieja).
- Pruebas compartidas que se tocaron: `prueba_148_kit.lua` (un paso llama `K.Refrescar()` en vez de
  `Theme.Refresh()`), `prueba_132_menu.lua` (`AlfaBase.BotonEsc`, el globo en `K.Piezas.Globo`), `prueba_138_avisos.lua`
  (`AlfaBase.ChatGrupo`), `prueba_139_calidad.lua` y `prueba_140_anuncios.lua` (leen también `Alfa_Ingles`).
- `tools/banco/drive.lua`/`shots.lua` (guiones a mano, fuera de `prueba.py`) aún recorren el buscador y el diario del
  motor, que ya no existen.
- Textos sin uso de las ventanas viejas en `Interfaz/TextosGuia.lua`/`TextosVentanas.lua`: no se borraron.

## Pruebas (con `dist15-ventana`, el árbol entero de ahora)
- `prueba_150_ventana` 8 pasos 0 errores; con los archivos del paquete en HEAD falla en 6 de 6 mejoras + «la ventana sin
  el motor» (478 llamadas de la ventana a Widgets/Theme); U30 y U10 fallan con `Momentos.lua`/`PrimeraVez.lua` de HEAD.
  (`falla_antes.py` con TODO el árbol en HEAD se corta a los 300 s: el resto del árbol de HEAD no arma con el Kit nuevo.)
- `prueba_150_ventana_a` 35/0, `_b` 13/0, `_c` 17/0, `_d` 8/0, `_e` 7/0; cada una falla con HEAD.
- Tanda final (dist15-ventana): `prueba_150_ventana` 8/0, `_a` 35/0, `_b` 13/0, `_c` 18/0, `_d` 8/0, `_e` 7/0,
  `prueba_botones` 0 con error, `prueba_141_raton` 0, `prueba_132_menu` 0, `prueba_140_ventana` 0, `prueba_148_kit` 0,
  `prueba_138_avisos` 0, `prueba_137_momentos` 0; humo 0, revisar sin errores, globales 0, `textos.py estado` (los 23
  que faltan son textos de `Nav/Alerts.lua`, no de este paquete). `prueba_letras`: 0 descentrados, 0 cortados, **9 con
  poco contraste** (U72, de otros módulos: ver E). `fabrica.py`: `lya.frecuencia` cambió (paquete 6) y rutas nuevas
  (`nucleo.letra`, `nucleo.escalaJunta`). `sin_polestar.py --contar`: nada sube.

## Revisar en el juego
- La ventana de Alfa en los 5 estilos, con letra grande, alto contraste, daltónico, acento de clase y Fira: igual que
  en la 1.4.9; menús, listas, diálogo «Restablecer todo», buscador, pastillas, pie.
- Ajustes › «Lo que cambiaste»: cambia algo en otra página, ábrela, «Volver a como venía», «Deshacer».
- Con el ratón sobre una ventana de Alfa: Tab, Mayús+Tab, Espacio. Con el ratón fuera, Tab vuelve a seleccionar
  enemigos. En combate nada cambia.
- Cierra con la X tres avisos de Bolsas: sale «¿Callo estos?» una sola vez.
- La campanita › pestañas «Al entrar»/«De Lya» tras entrar al juego.
- La primera vez en una página: «Enséñame» › paso 2 señala un control y lo nombra.
- «Mismo tamaño que las otras ventanas» prendido: mover cualquiera de las dos escalas mueve la otra.
- La tarjeta del raro, el lobo del minimapa, el botón Alfa del menú Esc, el chat de misiones en grupo; un personaje
  nuevo ve la bienvenida de Alfa; un cliente en inglés ve todo en inglés desde la primera pantalla.
