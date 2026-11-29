# 1.4.9 — paquete F: Combate, Curación, Comodidades, Pesca y Paisaje

Build `ALFA_DIST=dist9-f`. Textos: `textos/<loc>/Alfa_1.4.9-f.json` (6 por idioma). Prueba nueva:
`tools/banco/prueba_149_f.lua` (11 pasos, 0 errores; **falla con HEAD en los 11 de función**, `tools/falla_antes.py`).

## Migración

- `migrar.py --ver` en las cinco carpetas: 0 cambios automáticos; «NO SE PUDO» en `Minimapa.lua` (Theme.Border),
  `Probador.lua` (Theme.Border/Skin) y `Vuelo.lua` (Theme.Skin, `Nav.GetTravelData`). Todo a mano:
- **`Comodidades/Vuelo.lua` → N.Viaje.** Los maestros de vuelo de cada escala salen del mapa de vuelo abierto
  (`C_TaxiMap.GetAllTaxiNodes`, antes `A.Maps.Client.TaxiSlot`), su lugar de `N.Viaje.Nodo` (antes `Nav.GetTaxiNode`)
  y lo que dura cada tramo de `N.Viaje.Estimar(a, b, { piedra = false })` **una vez al despegar** (`parada.seg`; antes
  `Nav.GetTravelData().flights` en cada vuelta del reloj de 0,5 s). Con `desde` explícito, `Estimar` no usa piedra ni
  hechizos de clase, y sí lo medido al volar. **(Integración: cambiado a `N.Viaje.TiempoVuelo(a.id, b.id)`; `Estimar`
  planea el mejor camino a pie entre los dos puntos y daba 54 s por un tramo de 14 s; ver `integracion.md`.)** Sin N.Viaje (o sin respuesta): la recta x1,15 a 30 yd/s + 2 s, como antes.
  Un viaje guardado antes de la 1.4.9 (sin `seg`) lo estima la primera vez y lo guarda.
- **Interfaz del motor → Kit** (Probador, Vuelo, Minimapa): `W.Text → K.TextoAspecto`, `W.Tex → K.TexturaAspecto`,
  `W.Fill → K.Plano`, `W.Button/SetButtonText → K.Boton/:SetTexto` (sin ancho fijo: «Reanudar» en otro idioma no se corta),
  `W.IconButton → K.BotonIcono`, `W.Tooltip/HideTooltip → K.MostrarInfo/OcultarInfo`, `T.Skin → K.Caja`
  (la línea del vuelo: `fondo/lineaFuerte`, rol ventana; la barra del probador: `panel/linea`). `T.Border` no tiene pareja
  recta en el Kit (`K.Borde` es el de esquinas cortadas, de 1 px): **`M.BordeFino(marco, color, alfa, capa, grosor)`** en
  `Comodidades.lua`, con `K.Pixel`/`K.Pintar` (crece hacia afuera como el del tema y se repinta solo con el estilo).
- **Conteo (`sin_polestar`, por módulo, antes → después):** Comodidades 53 → 20 (Widgets 14 → 0, Theme 8 → 0, Nav 9 → 0,
  Maps 8 → 6), Pesca 18 → 18, Combate 11 → 11, Curación 3 → 3, Paisaje 0 → 0. `--contar`: nada sube (4586 en total con
  lo de todos los paquetes). No corrí `--aceptar`.

### Lo que queda sin pareja propia (no lo inventé en el módulo)
- `Vuelo.lua`: `A.Maps.GetFlightFrame()` (el recuadro del temporizador de vuelo del motor, `maps.flightTimer`, del que
  cuelga la línea de la parada). Sale cuando haya temporizador de vuelo propio.
- `Minimapa.lua`: `A.Maps.RefreshMinimapButton` (el botón de Alfa en el minimapa se recoloca al cambiar la forma). La
  función es de `motor/Alfa/Maps/MinimapButton.lua` (propio) pero solo se publica en `ns.Maps`: **pedido**, un
  `B.BotonMinimapa()`/`N.BotonMinimapa()` en la base, o que MinimapButton.lua escuche un aviso (p. ej. `MINIMAP_SHAPE`).
- `Pesca/Guia.lua`: `A.Pins.SetLayer/ClearLayer` (5): esperan `N.Pines` (1.4.9 B/E). Codex/Lookup (13) son Datos.
- Combate (QuestDB 8, Gear 3), Curación (Gear 3), Comodidades (Engine, Automation, Closes, QoL, L, LogFullHold): datos,
  equipo y motor de guías (1.5.0).

## Mejoras

- **O33** (`Curacion/SinBuff.lua`, `Marcos.lua`): sin el reloj de 1,5 s. `buffFalta` avisa `M.SinBuffCambio()` solo cuando
  el punto azul de un marco cambia; `Sb.Pedir()` cuenta una vez por ráfaga (`N.UnaSiNo`, 0,25 s) y nunca en combate. También
  cuenta con GROUP_ROSTER_UPDATE, SPELLS_CHANGED, el fin del combate y los ajustes. `Sb.Reloj` queda como alias.
- **O36** (`Combate/MarcaMision.lua`): `MM.Recordada(unidad)` recuerda el resultado por GUID de criatura
  (`Creature-`/`Vehicle-`; jugadores y mascotas no) mientras la generación de `N.Diario()` no cambie (tope 300; lo leído
  en combate no se guarda, va a medias). Los cuatro oídos (QUEST_LOG_UPDATE, UNIT_QUEST_LOG_CHANGED, QUEST_ACCEPTED,
  QUEST_TURNED_IN) pasan a `N.AlDiario("combate.marcaMision", ...)`.
- **O38** (`Comodidades/Recargas.lua`): `recargas`, `recargasColor` y `recargasDestello` en locales (`leerAjustes`, al cambiar);
  apagado nunca engancha un botón (como antes) y los ganchos ya puestos (no se pueden quitar) salen sin `pcall`; apagar sin
  nada enganchado no recorre nada. `Rc.Prendido()`.
- **U67** (`Combate.lua`, `Curacion/Marcos.lua`): «Restablecer» guarda el lugar de antes y saca un aviso con «Deshacer» por
  10 s (`M.DeshacerPosiciones` / `M.DeshacerPosicion` para el banco). Combate guarda cuenta y personaje; Curación respeta el
  combate (`N.FueraDeCombate("curacion.lugar")`). Sin nada movido, solo lo dice (sin Deshacer).
- **U68** (`Reacciones.lua`, `Rotacion.lua`): la × solo cierra («Solo esta vez: la próxima vuelve a salir.»); «No volver a
  mostrar» es un enlace aparte (`M.Enlace` en `Combate.lua`: texto chico sin caja, cabe en la línea de 18 px). En el aviso de
  reacción va abajo a la derecha (la fila suma su alto); en la línea de Rotación, junto a la ×. El clic derecho de la línea
  sigue callándola.
- **O64** (`Pesca/Registro.lua`): cada captura del registro se guarda como una línea `"t,id,n,z,s,g,mm"` (antes una tabla
  de 7 campos con nombre, ~9 líneas del archivo guardado × 1500). `M.Registro()` da la misma lista de tablas (armada una vez
  por sesión y al día con cada captura); lo guardado con tablas se compacta solo al leerlo; un id que es nombre va con `~` y
  sus comas escapadas. Tope de 1500 igual. `R.Codificar/R.Decodificar` para el banco.
- **U26** (sobras): `M.Desbloquear(true)` (Combate), `M.Mover(true)` y `M.Prueba(n)` (Curación) en combate ya no se niegan:
  quedan en espera (`N.FueraDeCombate`) y dicen «Lo hago en cuanto termine la pelea.». El «Anunciar» del medidor se queda
  apagado en combate (mandar al chat del grupo solo, después, rompería la regla 3).
- **U31/U75**: `revisar.py` no marca nada en mis cinco carpetas.

## Pruebas (con `dist9-f`)
- `prueba_149_f.lua`: 11 pasos, 0 errores; con HEAD fallan los 11 de función.
- Verdes: 122, 124, 125, 130_combate, 130_curacion, 131_combate, 132_cerca, 137_comodidades, 137_oficios, 137_pesca,
  137b_curacion, 138_curacion, 138_pesca, 140_mundo, 140_dia (96 pasos), 142_combate, 142_economia (escribe el registro de
  pesca con tablas: se compacta solo), 142_social, 143_combate, 143_uxb, 145_ux, 146_pesca, 147_e, 147_mazmorras_combate,
  147_pesca, 148_c_pesca, 148_e, combate, letras (28, 0 descentrados), botones (0 con error), 149_viaje, 149_viaje_borde.
- `build`, `revisar` (sin errores), `humo` (0), `globales` (0), `fabrica` (926, 0 cambiadas), `textos estado` (los 16 que
  faltan son de Interfaz/Viaje y Bienvenida, no míos).

## Revisar en el juego
1. Un vuelo con escalas: la línea «Siguiente parada: … ~1 min» bajo el temporizador; el tiempo debe parecerse al real (con
   vuelos ya medidos, mejor) y avanzar de escala; con un /reload en el aire sigue.
2. La línea de la parada, la barra del probador (flechas, «Pausa/Reanudar») y los botones de ranura en los estilos Alfa,
   Clásico WoW y Cristal: deben verse como antes (la caja del Kit en vez de la piel del motor). Globo de las ranuras: el de
   Alfa (la columna izquierda a un lado del probador).
3. Minimapa cuadrado: la sombra de 3 px y la línea fina, también al cambiar de estilo.
4. En grupo con tu hechizo de apoyo: el ícono «3» aparece y baja al dárselo, sin retraso visible.
5. Placas con misión: la marca aparece igual; al completar el objetivo se va (el registro cambia).
6. Combate > «Volver a su lugar» y Curación > «Restablecer»: aviso con «Deshacer» que los devuelve.
7. Aviso de reacción y línea de Rotación: la × cierra y vuelve a salir; «No volver a mostrar» lo calla.
8. Pesca: tras pescar, «Qué pica aquí», temporadas y mejores lugares igual que antes (el archivo guardado más chico).
