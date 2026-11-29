# Créditos de Alfa_Mundo

Desde la 1.5.0 Alfa_Mundo es todo obra de Alfa (toxic3000 / La Jauría, GPL-3.0): ni código, ni arte, ni datos de otros addons ni de webs.

- **Datos de servidores libres** (solo números; los nombres los da el juego):
  - **VMaNGOS** (https://github.com/vmangos/core, GPL-2.0 o posterior) y **CMaNGOS Classic-DB** (https://github.com/cmangos/classic-db, GPL-3.0), a través de `src/Alfa_Datos` (criaturas, niveles, tiempos de reaparición, lo que vende y hace cada PNJ) y de `src/Alfa_Viajes` (la red a pie, los portales, los vuelos), con sus licencias junto a esos paquetes.
  - `ServiciosDatos.lua` (`tools/servicios.py`): a qué facción atiende cada PNJ con servicios y qué oficio enseña cada entrenador, de VMaNGOS (`creature_template`, `faction_template`, `npc_trainer`, `skill_line_ability`) y CMaNGOS Classic-DB (`npc_trainer`); sus licencias viajan aquí: `LICENSE-VMaNGOS.txt`, `LICENSE-CMaNGOS.md` y `COPYRIGHT-CMaNGOS.md`.
- **Lo que dice el juego**: la geometría de los mapas (`C_Map`), su arte (`GetMapArtLayerTextures`), lo que explora cada personaje (`C_MapExplorationInfo`), los nombres. Las texturas del juego (el arte de los mapas, `MinimapArrow`, `WhiteCircle-RaidBlips`) son de Blizzard y el cliente ya las trae: Alfa no copia ninguna.
- **Hecho por Alfa**: las máscaras de las orillas, las ciudades y los trazos de la ruta (`tools/bordes.py`), las de territorio de cada zona (`tools/territorios.py`, con lo que Alfa mide en el juego con `/alfa mapas`).

Pendiente: los íconos de los pines y de las capas (`Interface\AddOns\Alfa\Media\Map\` y `Media\Nav\`) son los que trae el addon Alfa (vienen del motor, GPL-3.0); se van con él cuando Alfa tenga los suyos.

Hasta la 1.4.9 Mundo usaba ideas, datos y texturas de OpenMap (MIT), TerrainWorldMap (MIT), Shortest Path Forever (GPL-3.0-or-later, por el motor), pfQuest (MIT, los niveles de zona, por el motor) y Polestar (GPL-3.0, el motor). Nada de eso queda en este módulo; gracias a sus autores por lo que aprendimos de su trabajo.
