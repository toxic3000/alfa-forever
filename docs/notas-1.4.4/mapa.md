# 1.4.4 — Mapa y brújula de la mazmorra (coordinador)

Prueba: `tools/banco/prueba_143_mapa.lua` (ahora con números del diario 901–903 distintos de los del encuentro 101–103, como en el juego, y nombres del diario no idénticos): con la 1.4.3 da 17 errores; con el arreglo, 0.

1. **Dos números por jefe** (`Brujula.lua`, `deEncuentro`): `GetEncountersOnMap` da el número del diario; `ENCOUNTER_START` y los jefes de Alfa usan el del encuentro (7.º valor de `EJ_GetEncounterInfo`). Antes nunca se aprendían las salas y los jefes se emparejaban solo por nombre.
   CHANGELOG: «El mapa de la mazmorra reconoce bien a cada jefe y aprende de verdad la sala en la que peleas.» / «The dungeon map recognizes each boss properly and really learns the room you fight in.»
2. **En otro piso no se inventa «vas por aquí»** (`Bj.Donde`).
   CHANGELOG: «En un piso donde no estás, el mapa ya no marca por dónde vas.» / «On a floor you're not on, the map no longer marks where you are.»
3. **Alt + tu tecla del mapa solo si está libre** (`Bj.Teclas`, `GetBindingAction`).
   CHANGELOG: «Alt + tu tecla del mapa ya no pisa lo que tengas en esa tecla.» / «Alt + your map key no longer overrides what you already have on it.»
4. **Caché de pines por cuadro** (`Bj.Pines`, `Bj.OlvidarPines`): arrastrar y hacer zoom ya no rearma todo en cada cuadro.
   CHANGELOG: «El mapa de la mazmorra va más ligero al arrastrarlo y acercarlo.» / «The dungeon map is lighter when you drag and zoom it.»
5. **El título de la brújula baja de tamaño hasta caber** (`K.Encajar`).
