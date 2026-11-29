# 1.5.0, oleada 3 — B2: el cronómetro de vuelo y las comodidades que quedaban en el motor

Build: `ALFA_DIST=dist15-o3b2`. Textos: inglés en `src/Alfa_Comodidades/Textos.lua` (bloque «oleada 3, B2») y
`src/Alfa_Builds/Textos.lua`; traducciones en `textos/<loc>/Alfa_1.5.0-o3b2.json` (49 por idioma). Prueba nueva:
`tools/banco/prueba_150_o3b_comodidades.lua` (12 pasos, 0 errores propios; **falla con HEAD**, `tools/falla_antes.py`).

Regla de convivencia: cada pieza calla mientras el motor tenga la suya y corre sola sin él.
- Las que el motor mira con su `QoL.On` van a `AlfaComodidades.PROPIAS` (el puente se las apaga al motor ya hoy):
  `questLoot, bagSpace, bagsLow, stepInteract, ridingReminder, breathWarning, instanceTrack, levelUpSpells, oldRanks`.
- `bagGlow` va a `Ca.SIN_PUERTA` (el motor brilla en las bolsas del juego; Alfa en las suyas, solo sin el motor).
- El cronómetro de vuelo y «lo que pide la guía» miran `AlfaBase.MotorTiene("Maps")` / `("QoL")` (puente, nuevo).
- Valores de fábrica de siempre en `Ca.FABRICA` (solo se registran si nadie los registró); `maps.flightTimer` en
  `VueloReloj.lua`. Filas nuevas en `Opciones.lua` (se registran solo si ninguna página las trae: hoy la del motor).

## Lo nuevo (escrito de cero; del motor solo se leyó qué hace)

| Archivo | Reemplaza | Qué hace / guardado |
|---|---|---|
| `Comodidades/VueloReloj.lua` | `Maps/FlightTimer.lua` | `AlfaFlightTimer` (mismo nombre, 220x34, `maps.flightTimer`, `maps.timerPos`, Kit: caja, ícono `icon-fly`, `K.Progreso`); duración = lo medido por este personaje, si no `N.Viaje.TiempoVuelo` medido, si no camino más corto por `AlfaViaje._p.Red().vuelos` con tus nodos conocidos («~»), si no la cuenta sube. Aprende al aterrizar a ≤300 yd. `FLIGHT_STARTED/FLIGHT_ENDED`. Guardado: `AlfaNucleoCharDB.vuelos.tiempos/.ahora` (las claves de la migración 7 de B1); lee `AlfaCharDB.flightTimes/flightNow` si la migración aún no corrió. `VR.EnCurso()`. `Vuelo.lua` cuelga de él por su nombre (se carga antes en el .toc). |
| `Comodidades/Montar.lua` | `QoL/Riding.lua` | 40 y 60, una vez por escalón (`AlfaCharDB.flags.ridingReminder40/60`, `ridingArrow40/60`); aviso del Kit con costo (10 % menos Honorable con tu ciudad: reacción ≥ 6) y «Llévame» al instructor de equitación de tu lado más cercano (`AlfaDatos.Instructores(1)`); brujo y paladín de la Alianza: «viene de una misión de tu clase». `RIDING_DUE`, `RIDING_MONEY`. API `AlfaComodidades.Montar()`, `.CostoMontar(esc, fac)`. |
| `Comodidades/MisionesMazmorra.lua` | `QoL/InstanceTrack.lua` | Misiones seguidas = las de la instancia (`AlfaDatos.Mazmorra(mapa).misiones`); al salir, las de antes en su orden. `AlfaCharDB.qol.instanceTrack` (mismo lugar). Sin los marcadores del motor (`QuestDB.SetTracked`). |
| `Comodidades/Aire.lua` | `QoL/Breath.lua` | Borde rojo que late, alerta de banda y parpadeo a los 10 y 4 s; los eventos solo con el ajuste. |
| `Comodidades/EspacioBolsas.lua` | `QoL/Space.lua` + el botón de bolsas de `QoL/Buttons.lua` | `AlfaBagButton` (mismo nombre, el botón de `Botones.lua`: `Bt.Nuevo`), con `qol.bagsLow` o menos libres y algo para tirar; dos toques en 5 s; nunca lo protegido ni lo de misión. `AlfaCharDB.qol.bagButtonPos`. `BAG_SPACE`. |
| `Comodidades/Empieza.lua` + `Botones.lua` | `QoL/QuestLoot.lua` | Objeto que empieza una misión tomable (`GetContainerItemQuestInfo`, `AlfaDatos.Elegible`; lo de Forever sin datos cuenta) en `AlfaQuestItemButton` con brillo (`Bt.Brillo`, AnimationGroup) mientras el paso no pida otro. `AlfaCharDB.qol.questLoot` (mismo). `QUEST_LOOT_CHANGED`. |
| `Comodidades/TeclaPaso.lua` | `stepInteract` de `QoL/Buttons.lua` | La tecla de `AlfaStepButton` acepta/continúa/entrega en la ventana de la misión del paso, o «Interactuar con el blanco» con su PNJ o el cadáver de su bicho (override bindings, fuera de combate, nunca con mando). |
| `Comodidades/ParaDespues.lua` | `QoL/Keep.lua` | Lo que piden los pasos de AlfaGuia de ahí en adelante (`usar/juntar/comprar/fabricar`, y lo que empieza una misión a aceptar): protector `guia`, línea del globo con el paso (alerta con comerciante), aviso en el chat al abrir un comerciante. |
| `Bolsas/Botones.lua` (`M.DelPaso`) | `QoL/BagGlow.lua` | El objeto del paso (`AlfaComodidades.ObjetoDelPaso`) brilla como uno de misión en las bolsas de Alfa. |
| `Builds/Hechizos.lua` (+ `N.HechizosDeNivel` en `Inicio/Nivel.lua`, `Builds/Avisos.lua` lee `s.texto`) | `QoL/Spells.lua`, `QoL/ClassSpells.lua` | Rangos viejos en las 180 casillas, «Actualizar mis barras», `keptRanks/keptSlots` (mismos lugares), al entrar y tras entrenar. Hechizos nuevos al subir: lo que Alfa leyó en tu instructor justo para ese nivel. Los dibuja `Avisos.lua` (`SPELL_CARDS`), igual que antes. |

## Para D (lo que se puede soltar del motor)

`Maps/FlightTimer.lua`, `QoL/Riding.lua`, `QoL/InstanceTrack.lua`, `QoL/Breath.lua`, `QoL/Space.lua`, `QoL/QuestLoot.lua`,
`QoL/BagGlow.lua`, `QoL/Keep.lua`, `QoL/Spells.lua`, `QoL/ClassSpells.lua` y el botón de bolsas y el `stepInteract`
de `QoL/Buttons.lua`. Muertos para el jugador (ningún reemplazo hace falta): `guideNameTarget` (solo servía en la
ventana de guía del motor, ya oculta; el rastreador propio es de C) y `UI/NameTargets.lua`.

## Lo que cambia para el jugador

- **Hechizos nuevos al subir:** salen solo si Alfa ya conoce a tu instructor (visitarlo una vez). Antes salían
  siempre (lista del motor sacada de TrinityCore). Sin visita, el festejo del nivel ya dice «ve con tu instructor».
- **Equitación:** el aviso es un aviso de Alfa (antes era una franja de la ventana de guía del motor, que hoy está
  oculta: casi nadie lo veía). El instructor sale de los datos de Alfa (el más cerca de tu lado), no de una tabla fija.
- **Brillo del paso en las bolsas:** solo en las bolsas de Alfa (antes, en las del juego y Baganator). Quien usa las
  bolsas del juego (`bolsas.reemplazar` apagado) lo pierde.
- **Mazmorras:** solo la lista de misiones seguidas; los marcadores del motor en el mapa ya no se filtran (no existen).
- **Cronómetro de vuelo:** lo de cada personaje vive en `AlfaNucleoCharDB.vuelos`; lo medido por la cuenta
  (`N.Viaje`) se usa cuando el personaje no lo midió.

## Para otros

- **C** (`src/Alfa_Rutas/Planes.lua:925`): leer el costo con `AlfaComodidades.CostoMontar(1, faccion)` en vez de
  `A.QoL.Riding.EffectiveCost`. `Alfa_Rutas/Ciudad.lua` y `Alfa_Inicio/Recordatorios.lua` leían `QoL.Spells.NewAt`:
  `N.HechizosDeNivel(nivel)` (o `N.PorAprender`) es lo propio.
- **A** (`Options.lua`): nada obligatorio (las filas propias se registran solas sin la página del motor).
- **Coordinador:** `python -I tools/mapa.py` al juntar (9 archivos nuevos); `tools/fabrica.py --aceptar` si marca las
  rutas nuevas (`qol.questLoot/bagGlow/stepInteract/ridingReminder/breathWarning/instanceTrack/levelUpSpells/oldRanks`
  y `maps.flightTimer`, con los mismos valores de fábrica del motor).
- Pruebas viejas: `prueba_116` (la barra de vuelo, puente 1.5.0: `VueloReloj.Armar` sin el motor).
- Las fallas de `prueba_141_raton`, `prueba_146_nivel`, `prueba_137_comodidades`, `prueba_149_flecha` en este árbol
  vienen de `UI/RouteChoice.lua` (`ReemplazoVisible`), `Quests/Party.lua:2225` (`ns.T`) y `AlfaModal` de
  `Theme/Widgets.lua`: no son de B2.

## Revisar en el juego

1. Un vuelo: la barra arriba con el destino y la cuenta; tras un vuelo, el mismo vuelo sale sin «~». `/reload` en el
   aire: sigue la cuenta.
2. Personaje de 40 sin montar: el aviso con costo y «Llévame» al instructor correcto de tu facción.
3. Entrar a una mazmorra con misiones de ella y de fuera: bajo el minimapa solo las de ahí; al salir, las de antes.
4. Bolsas con 2 libres y algo gris: `AlfaBagButton` aparece; dos clics lo tiran; con la tecla de siempre también.
5. Botín que empieza misión: sale brillando en el botón del objeto; clic → se acepta y ya no se ofrece.
6. Con `qol.stepInteract`: la tecla del paso habla con el PNJ del paso y acepta en su ventana.
7. Entrenar un rango nuevo con el viejo en la barra: el aviso y «Actualizar mis barras».
8. Nadar con `qol.breathWarning`: el borde rojo a los 10 s.
