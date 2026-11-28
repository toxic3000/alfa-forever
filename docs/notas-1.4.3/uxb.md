# 1.4.3: 25 mejoras de experiencia de usuario (área uxb)

Área: Rutas, Mundo, Bolsas, Comercio, Recolección, Pesca, Combate, Curación, Mazmorras (sin el mapa), La Jauría, Enciclopedia y Talentos.
Build propio: `dist-uxb`. Prueba: `tools/banco/prueba_143_uxb.lua` (21 pasos, 0 errores; `tools/falla_antes.py` dice «sí falla con HEAD»). Capturas: `tools/banco/shot-143-uxb-companeros.png`, `shot-143-uxb-banco.png`.

Cómo se eligieron: recorrí las ventanas y avisos como jugador (capturas del banco y código de cada vista) buscando lo que no contesta, los vacíos sin salida, lo que no se puede deshacer, las listas sin buscar y los avisos que dicen qué pasa pero no qué hacer. Antes de cada una revisé que no existiera (varias ya estaban: «Deshacer» al borrar un marcador, el anuncio apagado con su motivo, la Biblioteca con «Ver todas», la lista de compras con confirmación…; esas se descartaron).

Textos: 36 claves nuevas con traducción en `textos/<loc>/Alfa_1.4.3-uxb.json` (7 idiomas, mismos huecos) y su inglés en el `M.EN` de cada módulo (bloque «1.4.3: experiencia de usuario (área uxb)» al final de cada `Textos.lua`; en Comercio, antes de `M.L =`). Otras 8 claves ya traducidas en otros JSON («Deshacer», «Olvidar», «Todos»…) solo llevan su inglés en el módulo. `tools/textos.py estado`: 0 faltan en las 7 lenguas.

## (a) Las mejoras

**UX-B1. «Olvidar a todos» pregunta antes.** `Alfa_Manada/Companeros.lua`: `Cp.PedirOlvidar()` (diálogo de peligro que dice cuántos se quedan); `Cp.Olvidar(todo)` ya no borra a quien tiene tu nota o tus estrellas (antes borraba todo de un clic, sin preguntar, incluso tus notas).
- ES: «Con quién cazaste»: «Olvidar a todos» ahora pregunta antes, y quien tiene tu nota o tus estrellas se queda.
- EN: “Who you hunted with”: “Forget everyone” now asks first, and anyone with your note or stars stays.

**UX-B2. Con quién cazaste: buscar y ordenar.** Misma ventana: buscador (nombre, clase, zona o tu nota) y orden «Recientes / Más veces / Estrellas» que se recuerda (`N.Datos("manada").companerosOrden`); sin resultados, «Borrar la búsqueda». `Cp.Filtrada(texto, orden)`, `Cp.Buscar`, `Cp.SetOrden`.
- ES: «Con quién cazaste» se puede buscar (nombre, clase, zona o tu nota) y ordenar por recientes, más veces o estrellas; Alfa recuerda tu orden.
- EN: “Who you hunted with” can be searched (name, class, zone or your note) and sorted by recent, most often or stars; Alfa remembers your order.

**UX-B3. Diario de pesca: el filtro se recuerda y el vacío tiene salida.** `Alfa_Pesca/Diario.lua`: el filtro (Peces, Trofeos…) queda en `N.DatosPersonaje("pesca").diarioFiltro`; sin resultados, «Ver todo el diario» quita búsqueda y filtro (antes solo decía «quita el filtro»).
- ES: El diario de pesca recuerda tu filtro, y si no encuentra nada, «Ver todo el diario» lo deja como al principio.
- EN: The fishing log remembers your filter, and when nothing matches, “See the whole log” resets it.

**UX-B4. Cocina: quitar y vaciar se deshacen.** `Alfa_Pesca/Cocina.lua` (`Co.Deshacer`, `Co.QuitarConDeshacer`) y `VistaCocina.lua`: quitar una receta de la cola (un clic, sin preguntar) o «Vaciar» dicen qué pasó con «Deshacer».
- ES: Si quitas algo de tu cola de cocina o la vacías sin querer, el aviso trae «Deshacer».
- EN: If you remove something from your cooking queue or empty it by accident, the notice has “Undo”.

**UX-B5. Pesca > Sesiones: un vacío que se entiende.** `Alfa_Pesca/VistaSesiones.lua`: sin ninguna sesión dice «Todavía no tienes sesiones» (antes «No hay sesiones con ese filtro» aunque no hubiera filtro); con filtro, cuántas quedan fuera y «Ver todas».
- ES: Pesca > Sesiones distingue «todavía no tienes» de «tu filtro las esconde», con «Ver todas» a un clic.
- EN: Fishing > Sessions tells “none yet” apart from “your filter hides them”, with “See all” one click away.

**UX-B6. Pesca > Estadísticas: abrir el modo pesca desde el vacío.** `Alfa_Pesca/Estadisticas.lua`: «Abrir el modo pesca» en el vacío (o «ya estás en modo pesca»). Y en «Qué pica aquí» (`Aqui.lua`) el renglón «Tus lugares que más dejan» lleva una moneda en lugar de una palomita que parecía «hecho».
- ES: Estadísticas de pesca vacía: «Abrir el modo pesca» a un clic. En «Qué pica aquí», tus mejores lugares llevan su moneda.
- EN: Empty fishing stats: “Open fishing mode” in one click. In “What's biting here”, your best spots get a coin icon.

**UX-B7. Mapa: buscar sin resultados.** `Alfa_Mundo/Buscar.lua` y `PanelMarcadores.lua`: «Ningún lugar con ese nombre» y «Ninguno coincide» traen «Borrar la búsqueda».
- ES: En el mapa, cuando una búsqueda no encuentra nada, «Borrar la búsqueda» te devuelve la lista entera.
- EN: On the map, when a search finds nothing, “Clear the search” brings the whole list back.

**UX-B8. Tu banco sin foto: «Llévame al banco».** `Alfa_Bolsas/Ventana.lua`: la ventana del banco de tu personaje, antes de visitarlo, trae la flecha al banquero en el mismo vacío (solo el tuyo; otro personaje no puede).
- ES: Si Alfa aún no tiene foto de tu banco, la ventana trae «Llévame al banco».
- EN: If Alfa doesn't have a snapshot of your bank yet, the window offers “Take me to the bank”.

**UX-B9. Listas de Rutas con buscador: «Borrar la búsqueda».** `Alfa_Rutas/VentanaSimple.lua`: toda ventana sencilla con buscador («Llévame a…») agrega el botón al vacío cuando la búsqueda no encuentra nada.
- ES: «Llévame a…»: si no encuentra el lugar, «Borrar la búsqueda» a un clic.
- EN: “Take me to…”: if the place isn't found, “Clear the search” is one click away.

**UX-B10. Guías terminadas, vacía: por dónde empezar.** `Alfa_Rutas/Historial.lua`: «¿Qué quieres hacer?» abre el asistente.
- ES: «Guías terminadas» vacía te ofrece «¿Qué quieres hacer?» para empezar una.
- EN: An empty “Finished guides” offers “What do you want to do?” to start one.

**UX-B11. La «×» del rastreador dice cómo volver.** `Alfa_Rutas/Rastreador.lua` (`Rs.OcultarConAviso`): «Guardé tu guía: sigue donde la dejaste; vuelve con /alfa guia o desde Hoy», con «Mostrarla». Antes desaparecía sin decir cómo traerla de vuelta.
- ES: Al cerrar la guía con su «×», Alfa te dice que sigue guardada y cómo volver a verla, con «Mostrarla».
- EN: Closing the guide with its “×” tells you it's still saved and how to bring it back, with “Show it”.

**UX-B12. Curación: los botones siempre contestan.** `Alfa_Curacion/Pagina.lua` (`M.CopiarYDecir`) y `Marcos.lua` (`M.ReiniciarPosicion`): «Copiar mis atajos de Blizzard» dice por qué no copió (nada nuevo, o macros que no se pueden poner); «Restablecer» dice que tus marcos volvieron (o que vuelven al salir de combate). Antes, en silencio.
- ES: Curación: «Copiar mis atajos de Blizzard» y «Restablecer» siempre te dicen qué hicieron, también cuando no había nada que copiar.
- EN: Healing: “Copy my Blizzard bindings” and “Reset” always tell you what they did, even when there was nothing to copy.

**UX-B13. Enciclopedia: cuántas llevas en tu lista.** `Alfa_Enciclopedia/Fichas.lua` (`acciones.compraCuantas`) y `Ventana.lua`: el botón dice «En tu lista (2): una más» en vez de repetir «A mi lista de compras».
- ES: En la Enciclopedia, el botón de la lista de compras dice cuántas ya pediste de ese objeto.
- EN: In the Encyclopedia, the shopping-list button shows how many of that item you already asked for.

**UX-B14. Tus marcadores: a qué distancia.** `Alfa_Mundo/PanelMarcadores.lua`: en tu continente cada marcador dice «A 120 yd, al noreste · zona» (la misma línea de los pines, `DistanciaPines.Linea`; respeta `mundo.distanciaPines`).
- ES: En «Tus marcadores» ves a qué distancia y hacia dónde queda cada uno.
- EN: “Your markers” shows how far away and in which direction each one is.

**UX-B15. Enter en los buscadores.** `Alfa_Rutas/Biblioteca.lua` (Enter abre la primera guía encontrada) y `Alfa_Mundo/PanelMarcadores.lua` (Enter lleva el mapa al primer marcador). Accesos para el banco: `B.Buscador()`, `PM.Marco()`.
- ES: En la biblioteca de guías y en tus marcadores, Enter abre el primero que encontró.
- EN: In the guide library and your markers, Enter opens the first match.

**UX-B16. Quitar el silencio a un lobo se deshace.** `Alfa_Manada/Callados.lua`: el aviso «ya no está en silencio» trae «Deshacer» (vuelve con su fecha de antes).
- ES: Si le quitas el silencio a un lobo por error, «Deshacer» lo vuelve a callar.
- EN: If you unmute a wolf by mistake, “Undo” mutes them again.

**UX-B17. Talentos: compartir sin adivinar cómo copiar.** `Alfa_Builds/Pagina.lua`: un clic en la cadena la selecciona entera y la línea de abajo dice «pulsa Ctrl+C… Ctrl+V en el chat o en Discord». `P.CampoCopia()` para el banco.
- ES: Compartir tus talentos: un clic selecciona la cadena y Alfa te dice cómo copiarla y pegarla.
- EN: Sharing your talents: one click selects the string and Alfa tells you how to copy and paste it.

**UX-B18. «Una bolsa más grande» abre tus bolsas.** `Alfa_Bolsas/BolsaNueva.lua`: el aviso trae «Abrir mis bolsas» para hacer el cambio ahí.
- ES: Cuando consigues una bolsa más grande que la tuya más chica, el aviso abre tus bolsas para cambiarla.
- EN: When you get a bag bigger than your smallest one, the notice opens your bags so you can swap it.

**UX-B19. «¡Se vendió tu subasta!»: al buzón.** `Alfa_Comercio/Subastas.lua`: «Llévame al buzón» (el más cercano, `Nav.nearby.Go("mailbox")`).
- ES: El aviso de subastas vendidas trae «Llévame al buzón».
- EN: The auctions-sold notice now has “Take me to the mailbox”.

**UX-B20. La ventana de oficios recuerda tu oficio.** `Alfa_Comercio/VentanaOficios.lua`: abre en el último oficio que viste, también tras /reload (`N.DatosPersonaje("comercio").oficioVisto`).
- ES: La ventana de oficios de 1 a 300 abre en el último oficio que miraste.
- EN: The 1–300 professions window opens on the last profession you looked at.

**UX-B21. Lobos con Alfa: buscar, solo conectados y susurrar.** `Alfa_Manada/Censo.lua` (`Ce.Filtrada`, `Ce.SoloConectados`): buscador (nombre, zona o versión), «Todos / Conectados» (se recuerda) y «Susurrar» en los conectados; vacío con «Ver a todos».
- ES: «Lobos con Alfa» se puede buscar, ver solo a quien está conectado y susurrarle de un clic.
- EN: “Wolves with Alfa” can be searched, filtered to who's online, and whispered in one click.

**UX-B22. Curación: dónde quedaron tus clics.** `Alfa_Curacion/Perfiles.lua`: «Guardar mis clics de ahora» (y «Guardar aquí…») dice en qué mapa quedaron; con tus talentos de ahora se guardan en el de esa rama, no en uno nuevo, y antes no se veía.
- ES: Al guardar tus clics de Curación, Alfa te dice en qué mapa quedaron.
- EN: When you save your Healing clicks, Alfa tells you which map they went to.

**UX-B23. «Te falta la herramienta»: qué hacer.** `Alfa_Recoleccion/Avisos.lua`: «Llévame al banco» si la tienes ahí; si no, «¿Dónde la compro?» abre su ficha en la Enciclopedia (de dónde sale y «Guíame»).
- ES: Si te falta el pico o el cuchillo, el aviso te lleva al banco (si ahí lo tienes) o te dice dónde comprarlo.
- EN: If you're missing your pick or knife, the notice takes you to the bank (if it's there) or shows where to buy one.

**UX-B24. «Lo que te tumbó»: «Ver en Combate».** `Alfa_Combate/Caida.lua`: abre la página con tu última caída (en combate, avisa que se puede al salir). El texto del aviso no cambia (sigue sin cortarse: `prueba_143_combate` 0 errores).
- ES: «Lo que te tumbó» trae «Ver en Combate» para ver tu caída con calma.
- EN: “What took you down” has “See in Combat” to look at your death calmly.

**UX-B25. El resumen de la mazmorra no se pierde.** `Alfa_Mazmorras/Resumen.lua` (`Rs.Perder`): si una pelea o un cambio de zona quita la tarjeta antes de que la cierres, queda en «Lo que me perdí» (`N.Perdido`) con «Ver la mazmorra». Cerrada por ti o por su tiempo, no.
- ES: Si una pelea o salir de la mazmorra te quita su resumen, lo encuentras en «Lo que me perdí».
- EN: If a fight or leaving the dungeon hides its summary, you'll find it in “What I missed”.

## (b) Lo que no se pudo o se descartó
- Varias ideas ya existían y no se repitieron: «Deshacer» al borrar un marcador, «Anunciar en el grupo» apagado con su motivo, el vacío de la Biblioteca con «Ver todas», la lista de compras con confirmación, la pestaña recordada de Pesca, la Enciclopedia con «Quitar los filtros/Borrar la búsqueda».
- Mazmorras «Antes de X te falta…»: no lleva botón porque sale dentro de la instancia (la flecha no sirve ahí).
- Hacer clicable la línea de la flecha del rastreador (abrir el mapa en el destino): se dejó, el rastreador es muy usado en las pruebas y es del motor en parte.
- No toqué `motor/`, `Kit/`, `Options.lua` ni `MapaDentro.lua`/`Brujula*.lua`.

## (c) Para CLAUDE.md
- **1.4.3 (UX de los módulos, uxb):** un vacío por búsqueda lleva «Borrar la búsqueda» (en Rutas sale solo con `M.VentanaSimple` si tiene buscador); lo que se quita de un clic sin preguntar lleva «Deshacer» (Cocina `Co.QuitarConDeshacer`, Callados); lo destructivo de toda una lista pregunta (`Cp.PedirOlvidar`). Compañeros: `Cp.Filtrada(texto, orden)`, orden en `N.Datos("manada").companerosOrden`; Lobos con Alfa: `Ce.Filtrada`, `censoSoloConectados`. Pesca: `diarioFiltro`; Comercio: `oficioVisto`. Resumen de mazmorra quitado por pelea/zona → `N.Perdido` (`Rs.Perder`). Rastreador: la «×» usa `Rs.OcultarConAviso`. Curación: `M.CopiarYDecir()`. Accesos de banco: `P.CampoCopia` (Builds), `B.Buscador` (Biblioteca), `PM.Marco` (marcadores). Prueba `prueba_143_uxb.lua`.
- Ojo al escribir Lua desde un heredoc de bash con Python: `"\\194\\183"` puede llegar como `\194` y Python lo vuelve un carácter de control; usar el Write o revisar con `grep -P "[\x01-\x08]"`.

## (d) Para probar en el juego
1. `/alfa companeros`: buscar, cambiar el orden, cerrar y abrir (el orden se queda); «Olvidar a todos» pregunta y deja a quien tiene nota.
2. `/alfa lobos`: buscar, «Conectados», «Susurrar» abre la caja del chat.
3. Pesca: filtro del diario tras /reload; quitar una receta de la cola de cocina y «Deshacer».
4. La «×» del rastreador: el aviso y «Mostrarla».
5. Al vender una subasta (abrir la casa de subastas después): «Llévame al buzón» pone la flecha.
6. «Lo que te tumbó» → «Ver en Combate».
7. Terminar una mazmorra y salir enseguida: el resumen aparece en «Lo que me perdí».
8. Sin pico en las bolsas: el aviso con «¿Dónde la compro?».
9. Talentos > Compartir: clic en la cadena, Ctrl+C, pegar en el chat.
10. Mapa > Tus marcadores: la distancia de cada uno en tu continente.

## (e) Pruebas corridas (dist-uxb)
- `prueba_143_uxb.lua`: 21 pasos, 0 errores; `falla_antes.py`: sí falla con HEAD.
- Escenas viejas sin errores: 140 bolsas/misiones/mundo/oficios/social/diario, 141 materiales/misiones/viaje, 142 combate/economía/mapa/rutas/social, 143 bolsas/combate/comercio/manada/oro/rutas.
- `prueba_letras` y `prueba_botones` con `BANCO_PAGINAS=rutas,questing,planes,mundo,bolsas,comercio,recoleccion,pesca,combate,curacion,mazmorras,manada,enciclopedia,builds`: letras 0 descentrados, 0 errores; botones 534 probados, 0 con error.
- `revisar.py` sin errores, `humo.py` 0 errores, `globales.py` 0, `textos.py estado` 0 faltan.
