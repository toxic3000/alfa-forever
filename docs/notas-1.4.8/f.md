# 1.4.8 — paquete F: la ventana de Alfa en el Kit

Build `ALFA_DIST=dist8-f`. Textos: `textos/<loc>/Alfa_1.4.8-f.json` (1 texto nuevo, U31). Prueba nueva: `tools/banco/prueba_148_f.lua` (falla con HEAD: `tools/falla_antes.py prueba_148_f.lua`).

## Qué quedó hecho

### El Kit solo (`src/Alfa_Nucleo/Kit/Comun.lua`, `Tokens.lua`)
- `Comun.lua` ya no lee `A.Theme` (0 usos): `K.ColorClase` (C_ClassColor → RAID_CLASS_COLORS → tabla del juego), `K.Acento` (= `K.Color("acento")`), `K.Letra(rol)` / `K.Letra(fs, rol)` (la escala del aspecto escrita en el Kit: Inter/Fira/Open Sans/la del juego, «Letra más grande», `ui.textSize`, ruso con Fira, CJK con la del juego, la sombra de Alfa y la de Clásico WoW, la letra de la escritura de un texto en hangul/chino), `K.PonerCara`, `K.Contorno`, `K.Medio`, `K.AlCambiarEstilo` (= `K.AlRepintar`).
- La letra del Kit se repinta en `K.AntesDeRepintar` (antes que los pintores: un `K.Pintar` que cambia la sombra de un texto manda, como con el tema).
- `Tokens.lua`: `K.Legible(r, g, b)` y `K.Legible(c, fondos, minimo)` con contraste propio (`K.Luminancia`, `K.Contraste`, WCAG); `K.Pixel` propio (PixelUtil); el retoque de alto contraste usa `K.Luminancia/K.Contraste`. Lo demás de Tokens (paleta `K.Color`, `K.Estilo`, `K.Clase`, `ESTILOS_CASA`, `FontKey/TextScale/Escalon` de `K.Cara/K.Tamano`, `ScriptFont` de `K.Escribir`, `RetextLater`) sigue siendo el puente del Kit al tema: es la paleta, se va con `Theme.lua` en la 1.5.0.
- Nuevos del Kit: `K.LetraDeEscritura(texto)`, `K.AspectoExterno()`, `K.SigueAcentoClase()`, `K.SigueAcentoExterno()`, `K.SigueLetraExterna()`, `K.FamiliaLetra()`, `K.EscalaTexto()`, `K.Escalon(tam)`, `K.ROLES_LETRA`, `K.Colorear(region, color, alfa)` (color nil: deja de seguir la paleta), `K.TextoAspecto(padre, rol, color, capa)`, `K.TexturaAspecto(padre, capa, medio, color, sub)`, `K.ReescribirEn(marco)`, `K.MenosMovimiento()`, `K.TerminarAnimacion(obj, que)`, y `K.Animar(obj, "valor", ...)` (llama `obj.alfaAlValor(obj, v)`).
- `K.Animar` cuenta el tiempo con el `elapsed` de cada cuadro (antes `GetTime`): igual en el juego y en el banco.
- EllesmereUI: se registra el Kit (`EllesmereUI.RegisterSkin("Alfa", ...)`, una vez) y avisa `ALFA_ASPECTO_EXTERNO`; `Theme.lua` ya no se registra, solo escucha ese aviso. `Theme.RetextLater(marco)` llama también `K.ReescribirEn(marco)` (los textos con `K.Letra`).
- Igualdad probada en el banco: en 10 aspectos (Alfa, Clásico WoW, Cristal, Fogata con letra grande, texto al 130 %, Fira, Open Sans, letra del juego, acento de clase y propio) `K.Acento`, `K.ColorClase`, `K.Legible(r,g,b)`, `K.Letra` (14 roles: archivo, tamaño, sombra, contorno), `K.Medio` y `K.Pixel` dan exactamente lo del tema.

### La ventana (`motor/Alfa/UI/Options.lua`)
- Sin `ns.Anim` ni `W.Text/W.Tex/W.Painter/W.Color/W.TextWidth`: `K.TextoAspecto`, `K.TexturaAspecto`, `K.Pintar`, `K.Colorear`, `K.AnchoTexto`, `K.Animar` (la entrada de página con «valor»). `Theme.Color/Hex/Accent/Media/IsEllesmere/Follows*/SkinKey/SkinChoices` → `K.Color/Hex/Acento/Medio/AspectoExterno/Sigue*/Clasico/ESTILOS`.
- El Kit se pide al usarlo (`K` busca `AlfaNucleo.Kit`): el núcleo carga después del motor. Por eso la tarjeta de Ajustes del juego se arma al entrar (`B.AlConectar`, antes `B.AlCargar`).
- Nombres de Alfa en `N.Ventana` (además de los de la base): `Pagina()`, `Vista()`, `UltimaVista()`, `Resultados()`, `PonerBusqueda()`, `BuscarPaginas()`, `SeleccionarSeccion()`, `Vistas()`, `Filas()`, `Paginas()`, `Controles()`, `RestablecerPagina()`, `PestanaSiguiente()`, `FilasKit(clave)`, `PreguntasLya(texto)`, `IrAlAjuste()` (ya estaba).
- Visual: `regresion.py` con `dist8-f` idéntica a la ventana de antes (comparé capturas de la misma build con el `Options.lua` viejo y el nuevo: 0 piezas distintas en las 22). Lo que `regresion.py` marca contra la 1.4.6 son textos de otros paquetes (Bolsas, Comercio, Comodidades, Lya, Mundo, Inicio, Manada, mapa).

### Otros archivos míos
- `Rares/Toast.lua`: textos, texturas, colores, pintores, ancho de texto y la entrada (alpha + bajar 18 con «valor») del Kit; `Cl.EnInstancia`; capa `AlfaBase.Capa`. Quedan `Theme.Skin/Band/BandCoords`, `W.Haze/Rim/LayoutRim/Divider/IconButton/Button/SetButtonText/ProgressLine/SetProgress` (sin pareja en el Kit).
- `Maps/MinimapButton.lua`: el círculo y el brillo (que guarda su alfa tras un `SetAlpha`) con `K.Medio/K.Color/K.Pintar`, el acento del globo con `K.Acento`, el logo con `K.Medio`, `B.MarcoBajo`, el menú por `B.Ventana`. Quedan `W.Tooltip/W.HideTooltip` (el globo del juego: el del Kit, `K.MostrarInfo`, se ve distinto).
- `UI/GameMenu.lua`: `B.MandoActivo`, `B.Ventana`. Queda `W.HideTooltip`.
- `Quests/PartyChat.lua`: todo `ns.Compat` → `B.Cliente` (`Secreto`, `TituloMision`, `ListaParaEntregar`, `ObjetivosMision`, `EnMision`, `MisionHecha`, `PedirMision`, `EtiquetaObjetivo`, `SoyYo`).
- `Theme/Theme.lua`: EllesmereUI por el Kit; `RetextLater` con el Kit (arriba).
- `tools/banco/dump.lua` (compartido, 6 líneas): antes de capturar lleva a su final también las animaciones del Kit (`K.TerminarAnimacion` en «alpha» y «valor»), como ya hacía con `Anim`. Sin esto la captura salía con la página corrida 14 px.

## Mejoras
- **O21** (Arrow.lua): el reloj de arena solo llama `SetRotation` si cambia el ángulo (`glass.alfaAngulo`); derecho no gira nada.
- **O22** (Arrow.lua): el aro (0.94→1.06), el halo (0.35→0.60, π/4 s) y la huella (1→1.05 y 0.8→1, π/2.4 s) laten con `AnimationGroup` BOUNCE, armados en la primera llegada; se paran al viajar, con la placa de Alfa, con la llegada de las pieles y al esconder la flecha (`HookScript("OnHide")`). Antes: `SetSize`/`SetAlpha` en cada cuadro.
- **O23** (Arrow.lua): `SAMPLE_INTERVAL` es una tabla: cerca y caminando 0.05 s; viajando a más de 400 yd 0.12 s; quieto (velocidad 0, misma distancia y rumbo que la muestra anterior) 0.25 s; llegada/búsqueda/otro continente/sin posición/paso de viaje 0.15 s. La cámara sigue girando la flecha cada cuadro. `GetUnitSpeed` secreto cuenta como «moviéndote». (Solo se tocaron los tres lugares; las locales nuevas van en una tabla y en un `do ... end` por el tope de 200 locales del archivo.)
- **U34**: las filas del Kit (`K.FilaAjuste`/`grupo:Fila` con control) de las páginas propias entran al buscador: se anotan al abrir la página (y las páginas propias nunca abiertas se arman ocultas, una por cuadro, la primera vez que buscas; nunca en combate ni en el modo ligero). Se puntúan como cualquier ajuste (título, descripción, la clave de su control), sin repetir una clave ya encontrada; «Ver» abre la página y resalta la fila (`O.IrAlAjuste`). En el banco: 552 filas anotadas.
- **U35**: hasta 2 preguntas de Lya que coinciden, siempre: con resultados, una sección «Pregúntale a Lya» al final; sin nada, como enlaces bajo «Preguntarle a Lya por…». «Ver» abre a Lya contestándola (`AlfaLya.Guia(id)`).
  **Falta una función en `src/Alfa_Lya/Guia.lua` (paquete E / coordinador; no es mío):** sin ella la ventana no muestra nada (y no truena). Dentro del bloque `if type(API) == "table" then`:
  ```lua
  	-- 1.4.8 (U35): las preguntas que coinciden con `texto` (el buscador de la ventana de Alfa).
  	API.Preguntas = function(q, max)
  		local filtro = plegar(type(q) == "string" and q or "")
  		local out = {}
  		if filtro == "" then return out end
  		for _, p in ipairs(PREGUNTAS) do
  			if vigente(p) and coincide(filtro, texto(p, "pregunta"), texto(p, "respuesta"), p.palabras) then
  				out[#out + 1] = { id = p.id, pregunta = texto(p, "pregunta") }
  				if max and #out >= max then break end
  			end
  		end
  		return out
  	end
  ```
  (`plegar`, `coincide`, `vigente`, `texto` y `PREGUNTAS` son locales de Guia.lua; la prueba de la ventana la simula en `prueba_148_f.lua`.)
- **U31**: «Mark quests new in Forever» decía «el Codex»: ahora `T("Una marquita de infinito … en el buscador …")` con inglés (`Interfaz/Textos.lua`) y 7 idiomas. Los otros avisos de «Codex» de `revisar.py` en mis carpetas están en `UI/Lookup.lua` y `UI/Picker.lua` (textos de Polestar con su traducción en sus paquetes de idioma: cambiarlos pide parche o texto propio; quedan para cuando esas ventanas se rehagan, 1.5.0).

## Para el coordinador
- **migrar.py, `ANIM`:** `Anim.Stop` **salta al final** (Polestar: `rec.dur = 1e-9` y `step()`), `K.PararAnimacion` para donde va. La tabla manda `Stop → PararAnimacion`: debería ser `Stop → TerminarAnimacion` (nuevo). Revisar lo que ya se migró con ella.
- **migrar.py `--motor`:** en `Rares/Toast.lua` escribió `B.Cliente` en un archivo sin `local B` (la `B` de ahí era otra cosa, dentro de funciones). Lo arreglé a mano (`AlfaBase.Cliente`).
- **migrar.py, `VENTANA`** (nombres nuevos): `page → Pagina()`, `view → Vista()`, `ultimaVista → UltimaVista()`, `results → Resultados()`, `SetQuery → PonerBusqueda`, `SearchPages → BuscarPaginas`, `SelectSection → SeleccionarSeccion`, `Views → Vistas`, `Rows → Filas`, `Pages → Paginas`, `Controls → Controles`, `ResetPage → RestablecerPagina`, `StepTab → PestanaSiguiente`, `frame → Marco()` (campo → función: a mano). Los módulos que hoy leen `O.frame/O.page/O.view/...` (Bienvenida, Builds, Núcleo/Modo/Seguro/Revisar, Lya, Rutas) siguen andando: el `O` público no se cortó porque esos módulos son de otros paquetes.
- **migrar.py, `TEMA`** (con pareja ya): `Contrast → Contraste`, `Luminance → Luminancia`, `ScriptFont → LetraDeEscritura`, `RetextLater → ReescribirEn`, `FontKey → FamiliaLetra`, `TextScale → EscalaTexto`, `Escalon → Escalon`, `FollowsClassAccent → SigueAcentoClase`, `FollowsEllesmereAccent → SigueAcentoExterno`, `FollowsEllesmereFont → SigueLetraExterna`, `IsEllesmere → (K.AspectoExterno() ~= nil)` (a mano), `EstiloKey → Estilo`, `Clase → Clase`; Widgets: `Text → TextoAspecto`, `Tex → TexturaAspecto`, `Color → Colorear`, `Uncolor → Colorear(region, nil)`, `Painter → Pintar`, `TextWidth → AnchoTexto` (redondea hacia arriba).
- `tools/banco/dump.lua` (no es mío) lleva 6 líneas para las animaciones del Kit (ver arriba).

## Lo que queda (sin pareja propia todavía; 1.5.0 con el motor de guías)
- `Options.lua` sigue armando el armazón con `W.*`: `Shell/ShellPills/ShellTabs/ShellSections/ShellTitle/ShellBody/ShellPageIcon/ShellFooter`, filas (`Toggle/Slider/Dropdown/Swatch/ActionRow/InfoRow/RowPanel/RowDetails/SetDisabledWhen`), `SectionHeader/SetSection`, `ActionTile/LayoutTile/LayoutRow`, `Modal`, `ShowMenu/HideMenu/MenuShown`, `Link/SetLinkText`, `Chip/SetChip/SetStageChip`, `ProgressLine/SetProgress`, `CopyBox/SetCopyText`, `Divider`, `IconButton/Button`, `ScrollTo`, `AddonMemory`, `OnFontChanged/OnOptionsRegistered`; y del tema `SchemeKey/SchemeChoices` (los esquemas), `Skin`, `CutShape/CutBorder/CUT`, `Band/BandCoords/BAND_H` (la vista previa del aspecto y la tarjeta de la guía) y `VerbIcon`. Rehacerlos en el Kit con el mismo aspecto pixel a pixel es la mitad de `Widgets.lua` (4277 líneas): no cabía en esta versión sin cambiar cómo se ve. Del motor de guías (1.5.0): `UI.Picker`, `UI.GoalText`, `UI.StepSummary`, `UI.ClassCard`, `UI.Packs`, `UI.Thanks`, `Engine.*`, `ns.CharState`, `Search/Codex`, `Nav.*`, `Gamepad.*`.
- `sin_polestar` de mis archivos (antes → ahora): Options 318 → 237, Toast 102 → 64, MinimapButton 39 → 26, PartyChat 39 → 19, GameMenu 13 → 9, Kit/Comun 17 → 0, Kit/Tokens 38 → 30. Nada sube (`--contar`).

## Revisar en el juego
- La ventana de Alfa en los 5 estilos y con «Letra más grande», tamaño de texto, otra letra y acento de clase: debe verse igual que en la 1.4.7.
- Cambiar de página: el fundido y el deslizamiento corto de siempre; con «Menos movimiento», solo el fundido.
- Buscar el título de una fila de una página propia que no abriste (p. ej. «Que la manada vea a mi personaje en el mapa»): sale; «Ver» lleva a la fila resaltada. La primera búsqueda arma las páginas que faltan en ~1 s (una por cuadro): mirar que no se note.
- La flecha: el aro y la huella de la llegada laten igual que antes (sin la placa de Alfa); quieto, la distancia y el tiempo siguen al día al echar a andar; el reloj de arena se voltea igual.
- La tarjeta de un raro (con `bienvenida.anuncios` apagado): entra desde arriba con su fundido; el botón del minimapa y su brillo al pasar el ratón.

## Pruebas (con `dist8-f`)
- Nueva `prueba_148_f.lua`: 10 pasos, 0 errores; **falla en los 10 con HEAD** (`falla_antes.py --ver`).
- Verdes: `prueba_148_kit`, `prueba_letras` (28 combinaciones, 0 descentrados), `prueba_botones` (1201 probados, 0 con error, 112 sin efecto), `prueba_141_raton` (barrido), `prueba_132_menu`, `prueba_140_dia` (96 pasos), `prueba_140_ventana`, `prueba_139_flecha`, `prueba_141_viaje`, `prueba_124`, `prueba_127`, `prueba_131_varios`, `prueba_132_cerca`, `prueba_135_cuadros`, `prueba_137_anuncios`, `prueba_137_momentos`, `prueba_137b_notificaciones`, `prueba_138_avisos`, `prueba_140_anuncios`, `prueba_140_pulido`, `prueba_147_motor`, `prueba_nucleo`, `prueba_143_nucleo`; `build`, `revisar` (sin errores), `humo` (0 errores), `globales` (0), `textos estado` (los 5 que faltan son de Alfa_Builds).
- `prueba_140_ventana.lua` (paso 82) miraba `A.Anim` de la entrada de página: ahora mira `K.Animando(v, "valor")` y deja correr el tiempo (`TIEMPO_CORTO`).
- En `prueba.py` fallan también `prueba_137_mundo` (botín de mazmorra), `prueba_137c_personaje` (píldora de mejora), `prueba_138_candado`, `prueba_143_comercio` (vender y reparar) y `galeria142` («¡Lista para entregar!»), y `botones.py` marca botones vacíos nuevos de otras páginas: siguen fallando con todos mis archivos del motor devueltos a HEAD (Bolsas/Comercio/Mazmorras están a medio migrar por sus paquetes). `POLESTAR SUBE motor: Comodidades 44 -> 53` sale de `Base/Puente.lua` (no es mío).
