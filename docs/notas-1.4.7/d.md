# 1.4.7 — paquete D (Enciclopedia, Mazmorras, Builds, Combate)

## Migración a la base propia

- `tools/migrar.py` en las cuatro carpetas: 133 cambios (Enciclopedia 5, Mazmorras 101, Combate 27).
- `migrar.py` no sigue los alias en asignación múltiple (`local N, A, K, L = M.N, M.A, M.K, M.L`, el patrón de
  Builds, Combate y casi toda la Enciclopedia): con un envoltorio que le da esos alias a `migrar_texto` salieron
  101 cambios más (Enciclopedia 20, Builds 36, Combate 45). Mismo `MAPA`, mismas reglas; `A` se quita de la línea
  si ya no se usa. **Para el coordinador:** vale la pena que `_ALIAS` de `migrar.py` entienda la asignación
  múltiple (otros módulos la usan igual).
- Nada quedó «NO SE PUDO»: ya no hay `A.On/Fire/RegisterEvent/Get/Set/After/OnLogin/RegisterCommand/PlaySound/Hidden`
  en las cuatro carpetas.
- `Mazmorras/EnVivo.lua`: su `secreto()` usaba `A.Compat.IsSecret`; ahora `N.Secreto` (y fuera el alias `A`).
- **Datos (`Dungeons.*`, `Codex`, `Lookup`, `ItemDB`, `QuestDB`): no se movió nada a `AlfaDatos`.** Lo que piden
  (lista de mazmorras, entradas, jefes con nombre, misiones de la mazmorra, sintonías, piezas del mapa, botín con
  calidad y nivel, nombres de objetos sin caché del juego, objetivos por PNJ) no está todavía en `AlfaDatos`:
  `AD.Mazmorra` da nil hasta que haya jefes aprendidos y `AD.Nombre` nunca da nombres del paquete. Lo único que ya
  sirve (`AD.JefeDeEncuentro`, `AD.Botin`) ya lo usaba `PinJefe.lua`. Queda para la 1.4.8–1.5.0.

`sin_polestar.py` por módulo (inventario): Enciclopedia 360 → 335, Mazmorras 278 → 174, Builds 166 → 130,
Combate 105 → 33 (total 909 → 672). Lo que queda: Theme/UI/Compat/Gear/Talents (1.4.8) y Dungeons/Codex/Lookup
(1.4.9–1.5.0).

## Mejoras

- **C40** `Mazmorras/PinJefe.lua`: `Pj.Npc` pregunta primero a los datos de Alfa (`AD.JefeDeEncuentro`) y luego a
  lo aprendido. `Pj.Aprender`: si los datos (ya cargados: en una pelea no se cargan) conocen el PNJ del encuentro,
  solo se aprende cuando ese PNJ está en boss1..5, y se elige a él; si no está, no se guarda nada. En una pelea
  (ENCOUNTER_START) los datos no se leen: lo visto en boss1..5 se apunta (`Pj.Pendientes()`) y se decide con
  `N.FueraDeCombate("mazmorras.jefeAprender", ...)`; `Pj.Aprender(encuentro, nombre, alTerminar)`.
- **C41** `Mazmorras/Brujula.lua`: en `armarPines` el número del diario ya no se compara con el del encuentro de
  los jefes de Alfa (antes `porEnc[e.encuentro]`): primero el encuentro que da el juego, luego el nombre y solo si
  el juego no dio el encuentro, el número del diario. Lo mismo en `ENCOUNTER_START` (aprender la sala).
- **O56** `Mazmorras/EnVivo.lua`: `QUEST_LOG_UPDATE` con `N.UnaSiNo("mazmorras.envivoMisiones", 0.5, ...)`
  (antes un `K.Despues` por evento: 30 eventos, 30 lecturas; ahora una).
- **O34** `Combate/Combate.lua`: `UNIT_THREAT_LIST_UPDATE`/`UNIT_THREAT_SITUATION_UPDATE` solo piden repintar con
  `player` o `target` (y nunca con una unidad secreta).
- **O37** `Combate/MarcaMision.lua`: la «otra mirada» a las placas nuevas es una sola pasada por cuadro
  (`N.UnaSiNo("combate.marcaNuevas", 0, ...)` sobre una lista) en vez de un temporizador por placa.
- **U51** «Centrar en mí» igual en los dos mapas: el de la mazmorra (`Mazmorras/MapaDentro.lua`) pasa de
  «Centrar» con la flecha a «Centrar en mí» con la mira (`ic-raros`) y el mismo globo (solo el título «Centrar en
  mí», como el del mapa de Alfa). En `Alfa_Mundo/Ventana.lua` solo un comentario en ese botón (ya era así).
  Textos: en `Mazmorras/Textos.lua` sale «Centrar» y «En ti, si el juego da tu posición…» y entra «Centrar en mí»
  (sus 7 traducciones ya existen, de Alfa_Mundo): **no hay `Alfa_1.4.7-d.json`**, no hizo falta ningún texto nuevo.

## Pruebas

- Nueva: `tools/banco/prueba_147_mazmorras_combate.lua` (C40, C41, O56, O34, O37, U51 + ratón). Pasa con el código
  nuevo; `tools/falla_antes.py` dice «sí falla con HEAD» en los 8 pasos de las mejoras.
- `prueba_130_combate`, `prueba_132_personaje`, `prueba_133_personaje` contaban los sonidos envolviendo
  `A.PlaySound`; Combate ya suena con `N.Sonido`: ahora envuelven los dos (base.md, punto 5).
- Corridas con `ALFA_DIST=dist-d` (57 escenas que tocan estos módulos, más build/revisar/humo/fabrica/globales/
  textos estado): sin fallas de Enciclopedia, Mazmorras, Builds ni Combate.
- En el banco de ahora salen errores de carga de `Alfa_Manada` (`Red` nil) y de `Alfa_Rutas` (global `N`), de
  otros paquetes a medio hacer: no son de aquí. Revisar las pruebas de este paquete otra vez con todo junto.

## Qué revisar en el juego

- Mapa de una mazmorra: los pines de los jefes con sus nombres; clic en una calavera (botín) de un jefe con
  ayudantes en boss1 (probar en las Minas de la Muerte y en Uldaman): debe salir el botín del jefe, no del ayudante.
- La tarjeta en vivo al cambiar misiones dentro de una mazmorra (se rehace medio segundo después).
- La barra de amenaza en grupo: sigue al cambiar de objetivo y al subir tu amenaza.
- Marcas de misión en placas al llegar a un campamento con muchos enemigos.
- «Centrar en mí» en el mapa de la mazmorra: ícono de mira, cabe en su barra.
