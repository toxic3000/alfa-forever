# 1.5.0, oleada 3, B3: la base de misiones y la búsqueda del motor, propias

Build: `ALFA_DIST=dist15-o3b3`. Textos: `textos/<loc>/Alfa_1.5.0-o3b3.json` (32 por idioma). El inglés va en
`src/Alfa_Comodidades/Textos.lua` y en `src/Alfa_Enciclopedia/Textos.lua`, en los bloques «1.5.0, oleada 3 (B3)».
Prueba: `tools/banco/prueba_150_o3b_misiones.lua` tiene 10 pasos. `tools/falla_antes.py` confirma que **falla con HEAD**.

## Cómo conviven con el motor

`AlfaBase.MotorTiene(parte)` es nuevo, en `motor/Alfa/Base/Puente.lua`, y lo agregó B. Lo propio calla mientras el motor
trae su parte: `MotorTiene("QuestDB")` para lo de misiones y `MotorTiene("Lookup")` para lo de la búsqueda. Así nada
sale dos veces. Sin el motor (o sin el puente: nil = «no está»), todo corre. Los ajustes son los de siempre, con sus
mismos valores de fábrica, y solo se registran si nadie los registró: `qol.questDB`, `qol.questTooltips`,
`qol.questLevels`, `qol.questSellWarning`, `qol.questTimerAlerts`, `ui.newInForever` y `lookup.enabled/tooltip/altClick/mounts`.
`fabrica.py` no cambia nada de esto. Los datos salen de `N.Cliente`, de `AlfaDatos` y del juego, nunca del Codex. Un
globo jamás carga datos: los de Alfa se piden 5 s después de que hagan falta y nunca en combate.

## Lo reescrito

| Del motor | De Alfa | Qué hace |
|---|---|---|
| `Quests/QuestDB.lua`, `Tracker.lua` (los índices) | `Alfa_Comodidades/MisionesDatos.lua` | Arma, una vez por cambio del registro (`N.AlDiario`; en combate, al salir), lo que pide el registro, por PNJ, por objeto, por objeto del mundo y por nombre. Por nombre entran las misiones de Forever que las bases no traen, con «… muerto» quitado. Ofrece `Md.Necesita(item)`, `Md.Titulos`, `Md.Nueva(q)`, `Md.Marca(q)`, `AlfaComodidades.MisionPide/MisionNueva/MarcaNueva` y `N.MisionNueva`. |
| `Quests/Tooltips.lua` (globos) | `MisionesGlobo.lua` | Agrega «Título: Matar X 3/10» en el bicho, «Título: Objeto 3/8» en quien lo suelta, «Título: 3/8» en el objeto y la línea en los objetos del mundo. Va en verde cuando está hecho y tenue cuando falta, con el ∞ en lo nuevo. |
| `Quests/SellWarning.lua` | `MisionesAvisos.lua` | Muestra el cuadro `ALFA_QUEST_BUYBACK` «Vendiste X, que «Y» todavía pide. ¿Lo recompras por Z?»; «Sí» lo recompra. |
| `Quests/DeleteWarning.lua` | `MisionesAvisos.lua` | Agrega «Lo pide: «…»» en los 4 cuadros de borrar del juego. |
| `Quests/QuestLevels.lua` | `MisionesNivel.lua` | Pone «[12]» o «[12+]» en la charla, el saludo y el detalle. El registro y el rastreador ya lo traen del juego. Al apagarlo, devuelve el texto. |
| `Quests/Timed.lua` (avisos y reloj) | `MisionesTiempo.lua` | Avisa a los 5 min, al minuto y al fallar, con chat y sonido. Emite `QUEST_TIMER` cada segundo mientras corre. Con un límite de los datos, guarda en `AlfaCharDB.timedAccepts`, igual que antes. Expone `AlfaComodidades.TiempoMision/MisionConPrisa`. |
| `Quests/NewQuests.lua` | `MisionesDatos.lua` (`Md.Nueva/Marca`) | Una misión es nueva si su número es ≥ 30000 o si no está en las bases de Alfa. El ∞ es propio: `Media/com-infinito.tga`, de `tools/comodidades_texturas.py`. |
| `Lookup/Spotter.lua` (globos y `/alfa mount`) | `Alfa_Enciclopedia/GloboOrigen.lua` | Muestra las 2 mejores fuentes de clases distintas (`M.Lk.Sources`, solo con los datos y el catálogo ya cargados, nunca en combate) y «Alt+clic: de dónde sale». Agrega «Montura: X» en otro jugador (`C_UnitAuras` + `C_MountJournal`). `/alfa montura` es nuevo; `/alfa mount` solo se registra sin el motor. |

Las filas de ajustes están en `Alfa_Comodidades/Opciones.lua`, en Comodidades > Misiones, en las secciones «Tu registro
a la mano» y «De dónde sale». Se registran solo si ninguna página las trae, así que mientras esté la del motor no salen dos veces.

## Lo que D puede quitar

Lo que D puede quitar cuando quite `upstream/`:
- De `Quests/`: `QuestDB.lua`, `Tracker.lua`, `Tooltips.lua`, `SellWarning.lua`, `DeleteWarning.lua`, `QuestLevels.lua`, `Timed.lua`, `NewQuests.lua`, `NewQuestIds.lua`, `BagMarks.lua` y `Options.lua`.
- De `Lookup/`: `Spotter.lua`, `Sources.lua`, `Guide.lua` y `Options.lua`. Alt+clic ya es de `Enciclopedia/Pagina.lua`, y `/alfa lookup` es la Enciclopedia.
- El paquete `Alfa_QuestDB`.

`Quests/Party.lua` y `PartyChat.lua` no son de B3.

## Lo que se pierde (no se rehízo)

- **Las capas de misiones en el mapa** (`qol.mapObjectives`, `minimapObjectives`, `turnInMarkers`, `availableQuests`, `lowLevelQuests`, `questLevelWindow`, `objectiveSpots`, `guideHighlight`, `guideDim`). Todas vienen **apagadas de fábrica**. Quien las prendió pierde los marcadores del motor en el mapa grande y en el minimapa: dónde están los objetivos de su registro, a quién entregar lo terminado y quién da misiones que ya puede tomar. Alfa ya tiene `mundo.misionesColor` (los que dan misiones, por color). Los interruptores de `Alfa_Mundo/Capas.lua` (de C/Mundo) quedarían sin efecto y hay que quitarlos.
- **Las marcas de misión en las bolsas del juego** (`qol.questBagMarks`). No se ven: Alfa_Bolsas reemplaza las bolsas y trae su `brilloMision`. Solo se pierden con las bolsas del juego, Baganator o EllesmereUI.
- **«x/n (sin tomar)» en el globo de un objeto que pide una misión de más adelante en tu guía**, y lo mismo en «¿lo recompras?» y en el cuadro de borrar. Solo cuenta lo de tu registro. Lo de la guía ya lo protege `AlfaComodidades.Proteger("guia")` (Candado y Grises).
- **«Empieza una misión: Título» en el globo de un objeto**: el juego ya pone «Este objeto inicia una misión».
- **De dónde viene una montura en su globo** (columna derecha): sale solo el nombre. «/alfa montura» la busca en la Enciclopedia.
- **El aviso de Timed «el camino a la entrega tarda más que el tiempo que queda» y la fila de una misión con tiempo fuera de la ruta**: vivían en la ventana de guía del motor, que ya está oculta y es de A.

## Para otros

- **A**: quien pinta el ∞ (GuideFrame, la fila `ui.newInForever` de Options.lua) puede usar `AlfaComodidades.MarcaNueva(q)` o `N.MisionNueva(q)`. Las filas de los ajustes de arriba ya están en Comodidades (no hace falta nada en Options.lua).
- **B2** (bolsas casi llenas, `Space`): `AlfaComodidades.MisionPide(item)` responde qué se debe perdonar.
- **Mundo/C**: quitar de `Alfa_Mundo/Capas.lua` los interruptores de las capas «motor» de misiones cuando se vaya el motor, o rehacerlas con N.Pines.

## Pruebas y revisión

- `prueba_150_o3b_misiones.lua`: 10 pasos, 0 fallas.
  - Al correrla después, el árbol de los demás trae 2 errores de carga ajenos: `Quests/Party.lua:2225 ns.T` y `UI/RouteChoice.lua:492 ReemplazoVisible`. Esos 2 salen en todas las escenas.
  - Falla con HEAD.
- `humo.py`: 0 errores, 0 avisos. `globales.py`: 0. `textos.py estado`: lo mío, 0 faltan en los 7 idiomas.
- `revisar.py`: 1 error ajeno, en `Alfa_Mundo/PinesViaje.lua:91`.
- `fabrica.py`: sin cambios míos. Lo que cambió (`ui.upcoming*`) es de otro.

## Revisar en el juego (sin el motor)

1. Pasa el ratón por un bicho de una misión, por quien suelta lo que juntas, por el objeto en tus bolsas y por un objeto del mundo. Cada uno debe llevar su línea, en verde cuando ya está hecho.
2. Vende algo que una misión pide. Debe salir «¿Lo recompras?», y «Sí» lo recompra.
3. Arrastra fuera de las bolsas algo que una misión pide para borrarlo. El cuadro debe decir «Lo pide: …» sin que los botones se salgan.
4. Habla con alguien que da varias misiones. La charla, el saludo y el detalle deben llevar «[12]», sin pasar a dos renglones.
5. Toma una misión con tiempo. Deben llegar los avisos a los 5 min y al minuto, y la flecha debe seguir con su cuenta.
6. Pasa el ratón por otro jugador montado: debe salir «Montura: …».
7. El ∞ debe verse bien tras el título de una misión de Forever: que no se vea pixelado y que su dorado esté bien.
