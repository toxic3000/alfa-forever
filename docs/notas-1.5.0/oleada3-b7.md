# 1.5.0, oleada 3, B7: tus misiones en el mapa sin el motor

Pedido del coordinador: las 11 capas/ajustes de misiones del mapa que el motor tenía
(`Quests/Tracker.lua`) no se quitan: se rehacen en Alfa con las mismas rutas y valores.

## Qué hay

`src/Alfa_Mundo/MisionesMapa.lua` (en el `.toc` tras `MisionesColor.lua`), escrito de cero.
Del motor solo se leyó qué hacía cada ajuste.

| Ajuste (fábrica) | Qué hace |
|---|---|
| `qol.mapObjectives` (false) | capa `quests.objectives` en el mapa del juego y el de Alfa: a quién matar, quién suelta lo que juntas, qué usar, quién lo vende |
| `qol.minimapObjectives` (false) | las tres capas también en el minimapa (entregas y disponibles, solo si su capa está prendida) |
| `qol.turnInMarkers` (false) | capa `quests.turnin`: quien recibe lo que ya está listo (`AlfaDatos.Mision(q).fin`) |
| `qol.availableQuests` (false) | capa `quests.available`: dadores con misiones que puedes tomar ya (`AD.ConRol("da")`, `DaMisiones`, `Elegible`, `Lado`) |
| `qol.lowLevelQuests` (false) | con él, también las grises (`AD.NivelGris`) |
| `qol.questLevelWindow` (5) | hasta tu nivel + la ventana |
| `qol.objectiveSpots` ("groups") | «groups»: 3+ puntos a menos de 150 yd = mancha suave con una marca al centro; «icons»: cada punto su marca; «areas»: solo manchas (vendedores siempre marca) |
| `qol.objectiveAreaAlpha` (0.6) | la opacidad de la mancha (0,35 × el ajuste) |
| `qol.questMarkerSize` (1) | el tamaño de todas las marcas (0,6–1,6) |
| `qol.guideHighlight` (true) | lo del paso vivo de la guía de Alfa (`N.Guia.PasoVivo`, `objetivos[].mision`): ×1,35, aro de acento, más prioridad; la entrega brilla |
| `qol.guideDim` (false) | con el resalte, lo demás tenue (0,45) |

Los valores se registran solo si nadie los registró (`N.AjusteDeFabrica == nil`). `qol.questDB` lo
registra B3 (`Alfa_Comodidades/MisionesDatos.lua`): apagarlo apaga estas capas y Capas.lua ya lo pide.
Los interruptores siguen en `Alfa_Mundo/Capas.lua` (vuelven a verse: sus valores de fábrica existen).
Glifos `map:kill/loot/use/vendor/quest-turnin/quest-available` y la mancha `Media/Map/glow` (los redibuja E).

**Costo:** nada se arma con las capas apagadas. Se arma al cambiar tu registro (`N.AlDiario`), tu zona,
tu nivel, un ajuste o al llegar los datos (`ALFA_DATOS_LISTOS`), nunca en combate (`N.FueraDeCombate`)
ni los primeros 6 s al entrar. Hasta 60 puntos por objetivo (los más cercanos, en tu continente) y 6 por
entrega. Las disponibles se buscan por lotes de 250 dadores por cuadro, solo para tu zona y la zona que
abres en el mapa del juego, y quedan guardadas por mapa hasta que cambie tu registro o tu nivel. Cambiar
de paso de la guía o un ajuste de aspecto solo vuelve a vestir los pines.

## Prueba

`tools/banco/prueba_150_o3b_misionesmapa.lua` (9 pasos, 0 errores propios; falla con HEAD: `falla_antes.py`).
El único error de la escena es de carga de `Alfa_Rutas/Montura.lua:130` (C). `prueba_150_mundo` 13/0.
`fabrica.py --sin-polestar`: 901 rutas, 0 perdidas (las 11 ya no salen). revisar (2 errores de
`Alfa_Rutas/Datos.lua`, C), humo 0/0, globales 0, textos 0 faltan.

Ojo (de B4, no mío): `prueba_150_o3b_mapa` falla 2 pasos ahora que `Puente.lua` no carga
(«falta AlfaBase.MotorTiene»): la prueba debe aceptar que ya no haya motor.

## Para el jugador

- Quien había prendido estas capas las sigue teniendo, con su mismo ajuste.
- Cambia: las misiones de Forever que los datos no conocen no traen objetivos ni entregas en el mapa
  (el motor tampoco las tenía en su base); las disponibles se ven en tu zona y en la que abres en el
  mapa, no en todas a la vez; la mancha es un disco suave (el motor dibujaba el contorno del grupo).

## Revisar en el juego

1. Prender «Objetivos de tus misiones»: manchas y marcas donde están los bichos; Mayús no hace falta.
2. Terminar una misión: sale la marca de entrega en quien la recibe.
3. «Misiones que puedes aceptar» en Durotar a nivel 10: solo las de tu nivel; con «grises», también esas.
4. Con una guía de Alfa: lo del paso más grande con aro; con «atenuar», lo demás tenue.
5. Entrar en combate con el mapa abierto: nada se recalcula hasta salir.
