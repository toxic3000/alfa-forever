# 1.5.5 — Equipo D: misiones, mapa de la guía, Curación y recompensas

Build propio: `ALFA_DIST=dist155-d`. Prueba nueva: `tools/banco/prueba_155_misiones.lua` (13 pasos).
**Falla con HEAD** (`python -I tools/falla_antes.py prueba_155_misiones.lua`: 25 errores, «sí falla con HEAD») y
pasa con lo de ahora (0 errores).

## Lo que se cerró

1. **Misiones de Forever sin datos (la flecha de la guía).**
   - `src/Alfa_Rutas/Ligero.lua`: `Lg.DelJuego(qid)` (el respaldo del juego vive aquí ahora):
     `C_QuestLog.GetNextWaypoint` y si no la marca de `GetQuestsOnMap` del mapa donde estás y del que lo contiene.
     **Caché por misión y una lista por mapa, 30 s**, que se olvida con `QUEST_POI_UPDATE`, `WAYPOINT_UPDATE`, cambio de
     zona, misión tomada/quitada/entregada y el diario de Rutas (`M.AlDiario("ligeroJuego")`). Lo que no tiene punto
     también se guarda. Nunca dentro de una mazmorra; todo con pcall y `N.LeerNumero`. `Lg.OlvidarJuego()`.
   - `Lg.Entrega(qid)`: sin datos y con la misión lista, lo que marca el juego (la vuelta para entregar y la piedra a
     tiempo ya lo usan).
   - `IrMision.lua`: `Ir.DelJuego` = el de Ligero (mismo comportamiento de «Llévame», ahora con caché).
   - `MotorPasos.lua`: `P.Lugar` = lo de antes (`lugarDatos`) y, si no hay lugar, `P.DelJuego(o)`: solo «hacer»
     mientras la llevas sin terminar y «entregar» ya lista (el juego no sabe dónde se toma una misión). El punto lleva
     `juego = true` y radio 30 yd. Costo: 20 evaluaciones + «Mientras estás aquí» → ≤ 1 pregunta al juego (probado).
2. **Aro «úsalo ya» sin blanco**: sale solo con el punto 1 (la meta ya tiene `mundo` del juego). Probado con una
   misión de Forever con su objeto en el registro. Solo sirve si el juego da coordenadas del mundo para ese mapa
   (`C_Map.GetWorldPosFromMapPos`); si no, el aro no se prende (como antes).
3. **`nav.goals`: decidí publicarla** (no quitarla): el interruptor «Siguiente paso de la guía» (`nav.worldPins`) ya
   prometía «las otras metas del paso» y nadie las ponía. Archivo nuevo `src/Alfa_Rutas/MetasMapa.lua` (en el .toc):
   un pin por cada meta abierta del paso de ahora con lugar, menos la de la flecha; mapa de Alfa siempre, mapa del juego
   con `nav.worldPins`, no en el minimapa. Se rehace con `ALFA_GUIA*` y el diario (0,5 s, una vez por ráfaga).
4. **Minimapa**:
   - Guaridas: ajuste nuevo `manada.guaridasMinimapa` (**apagado de fábrica**: nadie ve cambio), fila «Guaridas en el
     minimapa» en La Jauría bajo «Guaridas en el mapa». `Guaridas.lua` repinta al cambiar el interruptor (antes
     esperaba hasta 10 s).
   - Notas y spots: ya seguían «También en el minimapa» de la manada (`manada.minimapa`, prendido): no cambié nada.
   - Ruta del grupo: ya salía siempre en el minimapa; ahora con interruptor `rutas.rutaGrupoMinimapa` (**prendido de
     fábrica = igual que antes**), en Ajustes › Misiones junto a «Sugerir rutas de mi grupo».
   - Uso la API de `Pines.lua` tal cual (`minimap = …`, `Pn.EnMinimapa`); no toqué Pines/Marcas.
5. **Curación** (`Marcos.lua`): el rojo del tanque bajo es `K.Color("peligro")` (`M.RojoTanque()`); la curva del tanque
   se rehace al cambiar el estilo o `nucleo.daltonico` (`M.OlvidarCurvaTanque`).
6. **`Recompensa.lua`**: el `delta`/`pct` de lo que no es mejora sale del juicio (`r.delta`, `r.pct`), como en
   Comodidades; sin puntos, gana la que menos pierde. `Rc.Juzgar`/`Rc.Elegir` expuestos para el banco.
7. **Rastreador**: el fondo usa siempre `fondoBase()` = `K.OPACIDAD.hud` (el respaldo 0,94 pasó a 0,85, el mismo valor del token).
8. **Latidos y opacidades sueltas**: `tools/latidos.py` da 0. Las 5 opacidades de la lista de la 1.5.1 ya usan el token
   (Arrow/Alerts/Trayecto con `K.OPACIDAD.tarjeta`, Rastreador con `hud`). Encontré una más en mi área:
   `Alfa_Manada/Marcador.lua` (0.92 fijo) → `K.OPACIDAD.tarjeta`.
9. **Pedido urgente del coordinador (bug de Toxic: Cocina 225/225)**:
   - `MotorPasos.lua`: «entrenar» con oficio comparaba tu habilidad (225) con el número de rango (4) → «hecha». Ahora
     separado de «oficio»: hecho cuando tu **tope** (2.º valor de `N.Cliente.RangoOficio`, con `N.LeerNumero`) llega
     al del rango (75/150/225/300, `P.TOPE_RANGO`). Además un paso con meta de rango queda hecho al aprenderlo (así un
     libro ya leído no reabre el paso).
   - `Oficios.lua`: si un rango no tiene instructor ni quien venda su libro, `Of.MisionRango` busca en los datos la
     misión que pide el oficio en el tope anterior y enseña un hechizo (Cocina Artesano → «Clamlette Surprise», 6610,
     de Dirge Quikcleave, PNJ 8125, Gadgetzan): el paso lleva «tomar la misión» (la flecha va ahí) + la meta del rango.
     La nota del paso dice cómo se aprende (instructor, libro, misión, o «no sé: pregúntale a un instructor…»).
     Con libro también se queda la meta del rango.

## Textos
6 + 3 textos nuevos con su inglés (`Alfa_Rutas/Textos.lua`, `Alfa_Manada/Textos.lua`) y las 7 traducciones en
`textos/<loc>/Alfa_1.5.5-misiones.json`; `textos.py generar` corrido; `estado`: 0 faltan.

## Escenas que corrí (dist155-d), todas 0 errores
prueba_155_misiones, prueba_151_misiones, prueba_151_mapa_servicios, prueba_151_mapa, prueba_151_bugs_visual,
prueba_150_comodidades, prueba_130_curacion, prueba_142_objetos, prueba_150_jugador, prueba_150_motor_guias,
prueba_130_manada, prueba_143_manada, prueba_133_rutas, prueba_128_rutas, prueba_142_rutas, prueba_143_rutas,
prueba_147_rutas, prueba_146_datos_juego, prueba_151_oficios, prueba_139_oficios, prueba_140_oficios,
prueba_137_oficios, prueba_138_oficios, prueba_150_o3c_oficios, prueba_letras, prueba_botones
(`BANCO_PAGINAS=rutas,manada,questing`: 0 con error, 14 sin efecto como siempre).
Herramientas: `revisar.py` sin errores, `fabrica.py` 0 cambiadas y **2 nuevas** (`manada.guaridasMinimapa` = false,
`rutas.rutaGrupoMinimapa` = true; ninguna cambia lo que ya veía el jugador), `sin_polestar.py` 0, `latidos.py` 0,
`globales.py` 0.

## Para el coordinador
- `docs/MAPA.md` quedó atrasado por el archivo nuevo `MetasMapa.lua`: correr `python -I tools/mapa.py` al juntar.
- **Me equivoqué una vez**: corrí `python -I tools/build.py` sin `ALFA_DIST` y rearmó `dist/` con el árbol de ese
  momento. No toqué nada más ahí; vuelve a armarlo antes de usarlo.
- `Pines.lua`/`Marcas.lua` no los toqué: `nav.goals` ya estaba en `CAPAS_MOTOR` y `SIEMPRE`.

## Lo que no se pudo / límites
- El punto del juego para «aceptar» una misión de Forever: el juego no dice dónde se toma una misión que no llevas.
- Si `C_Map.GetWorldPosFromMapPos` no da el mundo para ese mapa, la meta tiene lugar en el mapa (la flecha va) pero el
  aro sin blanco no mide la distancia.
- `Of.MisionRango` depende de los datos (VMaNGOS/CMaNGOS); un rango propio de Forever sin datos queda con la nota.

## Para revisar en el juego
1. Una misión propia de Forever (id ≥ 30000) en la guía: la flecha va a la zona que marca el mapa del juego, y al
   terminarla, a quien la recibe.
2. Esa misión con un objeto de usar en un lugar: sin blanco, junto al lugar, el aro del botón late.
3. Un paso con dos metas: abre M o el mapa de Alfa: la otra meta sale con su ícono (la de la flecha no se repite).
4. La Jauría › «Guaridas en el minimapa» prendido: la marca de guaridas sale en el minimapa; Misiones › «La ruta de tu
   compañero en el minimapa» apagado: la ruta de quien sigues ya no sale en el minimapa.
5. Curación con modo para daltonismo: el borde del tanque bajo cambia de rojo con el resto de los colores de peligro.
6. Guía «Cocina 1-300» con Cocina 225/225: el paso «Rango Artesano» queda abierto, dice que se aprende con una misión y
   la flecha te lleva a Dirge Quikcleave (Gadgetzan); con tope 300 se palomea solo.

## CHANGELOG
- ES: La flecha de la guía ya te lleva a las misiones propias de Forever: usa el lugar que marca el mapa del juego.
- EN: The guide arrow now takes you to Forever's own quests, using the spot the game's map shows.
- ES: El aviso de «úsalo ya» del objeto de misión también sale en esas misiones cuando llegas al lugar.
- EN: The quest item's "use it now" glow also shows for those quests when you reach the spot.
- ES: Las otras metas del paso de ahora ya salen en el mapa, no solo la de la flecha.
- EN: The other goals of your current step now show on the map, not just the arrow's.
- ES: Las guaridas de la manada pueden salir en el minimapa, y la ruta de tu compañero tiene su interruptor del minimapa.
- EN: Pack dens can now show on the minimap, and your partymate's route has its own minimap switch.
- ES: El tanque con poca vida en Curación usa el rojo de peligro de tu estilo, también en el modo para daltonismo.
- EN: The low-health tank border in Healing uses your style's danger red, colour-blind mode included.
- ES: «Elige: …» compara mejor las recompensas cuando ninguna es mejora.
- EN: "Choose: …" compares rewards better when none is an upgrade.
- ES: La guía de oficio ya no da por aprendido un rango que no tienes: con tu tope en 225 te lleva al instructor de Artesano (o a la misión que lo enseña, como en Cocina).
- EN: Profession guides no longer mark a rank you don't have as learned: with your cap at 225 they take you to the Artisan trainer (or to the quest that teaches it, like Cooking).
