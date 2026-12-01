# Datos de terceros que usa Alfa_Mundo

## TerrainWorldMap (el terreno del mapa de Alfa)

| | |
|---|---|
| Addon | TerrainWorldMap **v2.4.0** (`## Version: 2.4.0` en `TerrainWorldMap_Camelot.toc`), de Dramacydal |
| Licencia | MIT (`LICENSE-TerrainWorldMap.txt`, junto a los datos en `src/Alfa_Mundo/`) |
| Código fuente | https://github.com/Dramacydal/TerrainWorldMap |
| Archivo de origen | `Data_Forever/mapdata_tiles_continents.lua`, tablas `Twm_TileFileID["Kalimdor"]` y `["Azeroth"]` (generadas por su `scripts/parse_wdt.js --bake-tile-fileids` desde los WDT del cliente 1.60.1 y el listfile de la comunidad; coinciden 1:1 con `Twm_WDTValidTiles`) |
| Destino | `src/Alfa_Mundo/TerrenoDatos.lua` (2,4 KB, en el `.toc`: no hace falta cargarlo aparte) |
| Herramienta | `python -I tools/terreno.py` lo revisa (cuántos mosaicos, ninguno repetido, y que el archivo sea byte por byte lo que la herramienta escribe con sus datos); `python -I tools/terreno.py --desde <mapdata_tiles_continents.lua>` lo escribe de nuevo desde el archivo de TerrainWorldMap (para otra versión del cliente); después, `python -I tools/legal.py --huellas` |

**Formato propio:** `M.TERRENO[uiMapID] = { col, fila, n, fileID, ... }`, de cuatro en cuatro: n mosaicos seguidos de la columna `col` desde la fila `fila`, con fileID consecutivos. 1414 = Kalimdor (988 mosaicos, 36 rachas), 1415 = Reinos del Este (736, 70 rachas). El mapa 2991 de TerrainWorldMap (72 mosaicos) no se incluye: no está en el mapa 947.

**Historia:** la tabla llegó en la 1.1.0 (estilo «terreno»), se quitó en la primera versión de la 1.5.0 (cuando Alfa dejó de traer cosas de otros addons) y volvió en la misma 1.5.0, a pedido de Toxic: el mapa tenía que verse como en la 1.4.6 o mejor. Es la misma tabla, byte por byte (la de la etiqueta `v1.4.6`), con su aviso MIT y su crédito en «Créditos y licencias». Ningún otro addon hace falta en el juego.

**Aviso (NOTICE):** las imágenes de los mosaicos (`World/Minimaps/...`) son arte de Blizzard que ya trae el cliente; ni TerrainWorldMap ni Alfa las copian: Alfa solo guarda sus fileID (números) y el juego las carga. No se copia nada más de TerrainWorldMap (ni su código, ni sus íconos, ni sus mapas de mazmorras): cómo se colocan, se cosen y se funden los mosaicos en el mapa de Alfa es código propio (`Lienzo.lua`, GPL-3.0).
