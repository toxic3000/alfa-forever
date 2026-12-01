# 1.5.1 — Equipo B: seguimiento de misiones y objetos de misión

Prueba nueva: `tools/banco/prueba_151_misiones.lua` (19 pasos). **Falla con HEAD** (`python -I tools/falla_antes.py
prueba_151_misiones.lua`: 28 errores, uno por cada punto de abajo) y pasa con lo de ahora (0 errores).
Build propio: `ALFA_DIST=dist151-b`.

## Bugs arreglados
1. **Misión fallida** (escolta perdida, tiempo acabado): nadie se enteraba.
   - `src/Alfa_Nucleo/Diario.lua`: la firma del registro suma `C_QuestLog.IsFailed` (listo = 2); el secreto se mira antes del `==`.
   - `src/Alfa_Rutas/MotorPasos.lua`: `fallida(q)` (caché `juego.falla`, `Cl.MisionFallida`), estado nuevo **«fallida»** en
     «hacer» y «entregar» (no cuenta como hecho: el paso sigue vivo; `E_VIEJO.fallida = "failed"`). En `G.Vista` la meta
     fallida va primero (`actual`), su texto es «Fallaste: abandónala y tómala de nuevo», `m.textoMision` el de antes,
     `m.detail` el globo, y su lugar es el de **quien la da** (`P.Lugar` de «aceptar»): la flecha va ahí sola.
   - `Rastreador.lua`: la sublínea de una fallida dice cuál misión es.
2. **«Todos los pasos»** armaba la vista de TODOS los pasos en cada pintada: `G.EstadoPaso(i)` nuevo (MotorPasos.lua,
   los estados ya evaluados) y `estadoPaso(k)` en el rastreador (con un AlfaGuia ajeno del banco, cae a la vista). Con
   una guía de 80 pasos: antes 80 vistas, ahora solo las filas a la vista.
3. **Botón del objeto de misión** (`ObjetoMision.lua`):
   - la cuenta ya no se queda una atrás: escucha `M.AlDiario("objeto")` (el motor ya marcó por evaluar: la vista sale al
     día), `ALFA_GUIA_AVANCE` y `ALFA_GUIA_PASO`, no el `QUEST_LOG_UPDATE` crudo;
   - `Ob.Meta(item)`: la meta con el objeto, o la de la misión que lo pone en tu registro (`GetQuestLogSpecialItemInfo`)
     o lo pide en sus datos (objetivos 2/3); con una sola meta que cuenta, esa. Antes: la primera abierta (otra misión);
   - el aro «úsalo ya» también **sin blanco**: si el objeto se puede usar (`C_Item.IsUsableItem`), sin recarga y estás a
     ≤ radio+15 yd del lugar de su meta. Se revisa con `N.Cada("rutas.objetoLugar", 1)` solo mientras el botón se ve y
     su meta tiene lugar.
4. **«Tienes misiones aquí»** (`Pendientes.lua`): en combate ya no se pierde: `N.FueraDeCombate("rutas.pendientes", Pe.Revisar)`.
5. **Señalar objetos** (`Senalar.lua`): también con objetivos de juntar cuyo objeto sale sobre todo de un objeto del
   mundo (`AlfaDatos.Fuentes(item).obj`, si no hay PNJ o su % es mayor). Nunca carga los datos.
6. **Panel del grupo** (pedido del coordinador, `src/Alfa_Manada/GrupoPanel.lua`): el clic seguía a `U.Clave(nombre corto)`
   y con apellidos de Forever no encontraba a nadie; ahora `fila.clave` (ya existía en `Grupo.lua:G.Lista`, no lo toqué).

## Mejoras
- **Casilla clicable** en cada meta del rastreador (`f.Marca` es un botón: clic = `Gu.MarcarMeta`; clic derecho = el menú;
  globo «Marcar como hecha / Desmarcar»). Una meta que no se marca apunta la flecha, como el clic en la fila.
- **«Lo que sigue»**: 1-2 pasos siguientes tenues bajo el pie, con clic (`Gu.Ir`), con `ui.upcoming`/`ui.upcomingOpen`
  (ya existían de fábrica, nadie los leía). Solo con el pie a la vista (en lo esencial, al pasar el ratón).
- **Menú del rastreador**: «Buscar en la Enciclopedia» (`AlfaEnciclopedia.Abrir()`) y «Reportar un problema»
  (`AlfaReporte.Abrir("error")`), al final.
- **`ui.combat = "fade"` de verdad**: rastreador (`Rs.Atenuar`: 35 %, nada suyo toma clic ni rueda; guarda y devuelve lo
  de cada pieza, salta lo protegido), botón flotante (`motor/Alfa/UI/Lanzador.lua`) y panel del grupo. Lo que se pinta
  nuevo en la pelea también queda sin ratón.
- **Ancho, tamaño y fondo** del rastreador: `rutas.rastreadorAncho` (300-440, 344), `rutas.rastreadorEscala` (0,7-1,5, 1;
  multiplica `K.EscalaVentanas()`), `rutas.rastreadorOpacidad` (0,3-1,15, 1; **multiplica `K.OPACIDAD.hud`** del equipo
  visual, con 0,94 de respaldo si no está). Sección «El rastreador» en Ajustes › Misiones (también el interruptor de «Lo que
  sigue»). Al cambiar la escala su esquina se queda donde estaba.
- **Pregunta de las de grupo** (`behavior.groupQuests = "ask"`, de fábrica): solo, en el paso de ahora, una misión de
  élite/grupo (`Rs.DeGrupo`, ahora también mira `g.grupo` del motor): «%s pide grupo · ¿La haces con tu manada o la
  saltas?» con «La haré» / «Saltarla» (esta usa `Rs.OmitirMision`, con Deshacer). La respuesta se guarda por misión en
  `N.Datos("rutas").grupoRespuesta[q]`. Va antes del aviso de élite de `Grupo.lua` (que sigue igual: tras «La haré» puede
  salir «Llamar a la manada»). Nada en grupo, en pelea ni en modo foco.
- **Destello** corto (0,7 s) en la meta cuando su cuenta sube; nada con «Menos movimiento» (`K.MenosMovimiento`).
- **Colores del Kit**: `K.Tenir("textoTenue")` en los objetivos hechos y `K.Tenir("texto")` en la cuenta (antes
  `|cff808080` y `|cffd8d8d8`). `Rs.SepararConteo` sigue partiendo igual.
- **TitulosGuia retirado**: borrado `motor/Alfa/Interfaz/TitulosGuia.lua` y su línea en `motor/Alfa/Alfa.toc` (sin
  staging en git). Ajustados `prueba_139_interfaz.lua` (RETIRADO) y `prueba_150_ventana_d.lua` (ahora revisa que NO esté).
- **Misiones de Forever sin datos** (`IrMision.lua`): `Ir.DelJuego(q)`: `C_QuestLog.GetNextWaypoint` y si no
  `GetQuestsOnMap` del mapa donde estás, con pcall y `N.LeerNumero`; se usa en «Llévame» cuando los datos no saben (no en
  combate ni dentro de una mazmorra). `Ligero.lua` no lo toqué.

## Textos
- Inglés en `src/Alfa_Rutas/Textos.lua` (final, «1.5.1 (misiones)»); 7 idiomas en `textos/<loc>/Alfa_1.5.1-misiones.json`
  (11 claves nuevas; «Ancho», «Tamaño», «Fondo», «Lo que sigue», «Buscar en la Enciclopedia» y «Reportar un problema»
  ya tenían traducción). `textos.py estado`: 0 con problemas, 0 faltan.

## Escenas viejas corridas (dist151-b, todas 0 errores)
prueba_150_motor_guias, prueba_150_o3a, prueba_139_interfaz, prueba_150_ventana_d, prueba_148_rutas, prueba_130_rutas,
prueba_142_objetos, prueba_150_jugador, prueba_139_misiones, prueba_141_misiones, prueba_129_rutas, prueba_141_raton,
prueba_150_o3b_grupo. `serie150.py --dist dist151-b`: 9 escenarios, 0 fallas. `prueba_botones` (BANCO_PAGINAS=rutas):
160 probados, 0 con error (los 10 «sin efecto» y el «sin nombre» de `Piezas.lua` no son de mis archivos).
`prueba_letras`: 0 descentrados, 0 con poco contraste. `fabrica.py`: 0 cambiadas o perdidas, 4 nuevas (3 mías).
`revisar.py`: sin errores. `textos.py estado`: 0 con problemas.

## Para el coordinador
- `docs/MAPA.md` todavía nombra `TitulosGuia.lua`: correr `python -I tools/mapa.py` al juntar (prueba.py lo revisa).
- `fabrica.py`: 3 rutas nuevas (`rutas.rastreadorAncho/Escala/Opacidad`), ninguna cambiada ni perdida.
- La pregunta de grupo y el aviso de élite de `src/Alfa_Rutas/Grupo.lua` (no es mío) podrían unirse en una sola
  tarjeta: hoy salen uno tras otro si dices «La haré».

## Pendiente
- `Ligero.lua` sin el respaldo del juego (solo `IrMision`); la flecha de la guía para misiones de Forever sin datos
  sigue sin lugar (sería `P.Lugar` en MotorPasos con `Ir.DelJuego`: para otra versión, cuidando el costo por evaluación).
- El aro «úsalo ya» sin blanco necesita que la meta tenga lugar (los datos o la guía); un suceso sin punto no lo prende.

## Revisar en el juego
1. Una escolta (o una de tiempo) que falle: el rastreador dice «Fallaste: abandónala y tómala de nuevo», la flecha va a
   quien la da; al tomarla otra vez sigue normal.
2. Un objeto de misión de usar en un lugar (sin blanco): al llegar, la huella late; lejos, no. Y «Antorcha · N de M»
   sube junto con el rastreador, no uno después.
3. Ajustes › Misiones › El rastreador: ancho, tamaño y fondo; el rastreador no brinca de lugar al cambiar el tamaño.
4. Ajustes › Guía › En combate «Atenuar»: en la pelea el rastreador, el botón flotante y el panel del grupo quedan tenues
   y puedes clicar enemigos y girar la cámara por encima de ellos; al terminar, vuelven.
5. La casilla de una meta (clic la marca), «Lo que sigue» al pasar el ratón, y el menú «⋯» con Enciclopedia y Reportar.
6. Una misión de élite estando solo: «La haré / Saltarla»; tras responder no vuelve a preguntar (ni tras /reload).

## CHANGELOG
- ES: Si una misión falla (escolta perdida, tiempo acabado), la guía te lo dice y la flecha te lleva a tomarla otra vez.
- EN: If a quest fails (escort lost, time ran out), the guide tells you and the arrow takes you to pick it up again.
- ES: El botón del objeto de misión cuenta al día, con la misión correcta, y te avisa al llegar al lugar donde se usa.
- EN: The quest item button counts in real time, for the right quest, and lets you know when you reach the spot to use it.
- ES: «Tienes misiones aquí» ya no se pierde si llegas peleando; las cajas y plantas de misión también brillan.
- EN: «You have quests here» is no longer lost if you arrive mid-fight; quest crates and plants glow too.
- ES: El rastreador: casilla para marcar con un clic, «Lo que sigue», un destello cuando avanzas, buscar en la
  Enciclopedia y reportar desde su menú, y ancho, tamaño y fondo a tu gusto.
- EN: The tracker: one-click checkboxes, «What's next», a short flash when you progress, Encyclopedia search and bug
  reports from its menu, and adjustable width, size and background.
- ES: «Atenuar en combate» ya funciona: la guía, el botón flotante y el panel del grupo quedan tenues y no estorban al clic.
- EN: «Fade in combat» now works: the guide, the floating button and the party panel fade and stay out of your clicks.
- ES: Las misiones de grupo preguntan una vez si las haces con tu manada o las saltas.
- EN: Group quests ask once whether you'll do them with your pack or skip them.
- ES: El panel del grupo sigue bien a compañeros con apellido.
- EN: The party panel now follows party members with surnames correctly.
