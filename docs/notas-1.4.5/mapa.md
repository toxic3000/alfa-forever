# 1.4.5 — área mapa (mazmorras por dentro y brújula)

Mejoras del `docs/PLAN-1.4.4.md`: 2, 3, 4, 6, 7, 8, 9 y 10. Prueba: `tools/banco/prueba_145_mapa.lua` (18 pasos, 0 errores; `falla_antes.py` confirma que falla con HEAD). La de la 1.4.3 (`prueba_143_mapa.lua`) y la de la 1.4.2 (`prueba_142_mapa.lua`) siguen en 0 errores. `revisar.py`, `humo.py`, `texturas.py` y `globales.py` sin errores.

Sin ataduras nuevas a Polestar: los eventos nuevos (PLAYER_ENTERING_WORLD con sus argumentos, UPDATE_BINDINGS, PLAYER_LOGIN de SalasManada) van con marcos propios; los `A.RegisterEvent`/`A.On` que quedan ya estaban. `SalasManada.lua` no usa `A.On`.

## (a) Mejoras

### 2. Selector de color de Curación sin ShowUIPanel (diagnóstico)
`src/Alfa_Curacion/Color.lua`: mientras Alfa abre el selector con `SetupColorPickerAndShow`, un `hooksecurefunc("ShowUIPanel")` (no contamina) mira si el juego mete `ColorPickerFrame` en su gestor de paneles. Si pasa: se anota una vez en `/alfa errores` y desde entonces Alfa lo abre a la antigua, solo con `:Show()` (`AlfaNucleoDB.curacion.selectorSinPanel`, `M.SelectorSinPanel()`); la forma antigua ahora también pone el color en `ColorPickerFrame.Content.ColorPicker`. Punto `curacion.selectorColor` en `/alfa confirmar` (sus textos en inglés van en el mismo Color.lua, `M.EN[...]`).
- ES: «Elegir color» en Curación se revisa solo: si el juego abre el selector de una forma que luego bloquea otros botones, Alfa lo anota y cambia sola a la forma segura.
- EN: «Pick color» in Healing checks itself: if the game opens the picker in a way that later blocks other buttons, Alfa notes it and switches to the safe way on its own.

### 3. Los jefes del plano (diagnóstico)
`Brujula.lua` `Bj.RevisarJefesDelJuego(s)`: si en una mazmorra que Alfa conoce `C_EncounterJournal.GetEncountersOnMap` no trae a nadie en ninguno de sus pisos, se anota una vez por mapa y sesión en `/alfa errores` («…no trae jefes en <mazmorra> (mapa N)»). El mapa dice «El juego no marca a los jefes de esta mazmorra: Alfa los aprende al pelear con ellos (N de M ya en el plano)» y la brújula lo mismo. Punto `mazmorras.jefesPlano`.
- ES: Si el juego no marca a los jefes de una mazmorra, el mapa te lo dice y Alfa los va aprendiendo al pelear con ellos.
- EN: If the game doesn't mark a dungeon's bosses, the map tells you and Alfa learns them as you fight them.

### 4. La M al salir (diagnóstico y arreglo solo)
`Bj.RevisarTecla()`: fuera de la mazmorra, si la tecla del mapa (o la que Alfa tomó, o M) sigue dando `CLICK AlfaMazmorraMapaTecla` (`GetBindingAction(tecla, true)`), se devuelve sola (`ClearOverrideBindings`) y se anota en `/alfa errores`. Corre cada vez que `Bj.Teclas` decide que no toca (al entrar al mundo y al cambiar de zona). Si el jugador mueve su tecla del mapa dentro de la mazmorra, `UPDATE_BINDINGS` vuelve a poner la de Alfa en la tecla nueva (solo si cambió la tecla: sin vueltas sin fin). Punto `mazmorras.teclaM`.
- ES: La tecla del mapa vuelve a ser la del juego al salir de una mazmorra, aunque algo se quede pegado; y si cambias tu tecla del mapa dentro, Alfa se va a la nueva.
- EN: The map key goes back to the game's when you leave a dungeon, even if something got stuck; and if you change your map key inside, Alfa follows the new one.

### 6. Consejo por jefe en el mapa
`AntesDelJefe.lua`: `Aj.ConsejoJefe(key, jefe, papel)` y `AlfaMazmorras.ConsejoJefe(key, jefe, papel)` -> texto, papel (nil = consejo para todos). `jefe` puede ser la tabla de `D.Jefes`, su id, su encuentro, su PNJ o su nombre; `papel` de fábrica el tuyo (`Ev.Papel`). Primero el de tu papel con más peso, si no, el general del jefe. `MapaDentro.lua`: cada pin toma el ratón (fuera de combate, `ratonPlano` lo apaga en combate) y su globo (`Md.InfoPin`) dice si ya cayó o es el siguiente y el consejo. La ayuda de la brújula (`Bj.Ayuda`) trae el del siguiente jefe. Lya puede usarlo (mejora 75 de la 1.4.3).
- ES: En el mapa de la mazmorra, pasa el ratón por un jefe: te dice lo que te toca a ti (tanque, cura o daño). La brújula también.
- EN: On the dungeon map, hover a boss: it tells you what's yours to do (tank, healer or damage). The compass too.

### 7. La entrada marcada
`Brujula.lua`: `Bj.Entrada(mapa)` -> x, y, fuente. Si el juego la da (`C_EncounterJournal.GetDungeonEntrancesForMap` sobre el plano de la mazmorra), esa; si no, se aprende al entrar (PLAYER_ENTERING_WORLD sin login ni recarga): tu primera posición del juego en los primeros 60 s (reloj `mazmorras.entrada` cada 3 s) o la sala en la que apareces, que se vuelve lugar cuando Alfa conoce esa sala. Guardado en `AlfaNucleoDB.mazmorras.entradas[mapa]`. En el plano: la reja con «Entrada», el camino punteado empieza ahí, y sin jefes vencidos la brújula dice «Desde la entrada, el siguiente jefe queda al …». Punto `mazmorras.entrada`.
- ES: El mapa de la mazmorra marca la entrada y el camino de jefes empieza ahí.
- EN: The dungeon map marks the entrance and the boss path starts there.

### 8. Brújula con aro propio
Textura `src/Alfa_Mazmorras/Media/brujula-aro.tga` dibujada por `tools/brujula.py` (dibujo propio: aro con huecos en los cuatro puntos, marcas en las diagonales, disco tenue; blanco que el Kit tiñe). Las letras N/O/S/E son texto del Kit (claves `N [rumbo]`, `O [rumbo]`, `S [rumbo]`, `E [rumbo]`: en inglés N/W/S/E, en cada idioma la suya); la N en el color de acento. Con tu posición y rumbo reales, el aro y las letras giran contigo (`Bj.GirarRosa`). Aro de 56 px, flecha de 26 a 32 px; la placa pasa de 290 a 300 de ancho.
- ES: La brújula de la mazmorra estrena su propio aro con norte, sur, este y oeste, y una flecha más grande.
- EN: The dungeon compass gets its own ring with north, south, east and west, and a bigger arrow.

### 9. Pisos en la brújula
`Bj.HaciaPiso(s, destino)` («sube»/«baja» por `relativeHeightIndex` de `GetMapGroupMembersInfo`), `Bj.Enlace(mapa, destino)` (el paso a ese piso si el juego lo marca con `C_Map.GetMapLinksForMap`: la flecha apunta a él). Textos «Sube: el siguiente jefe está arriba, en X.», «Baja a X: el paso queda al norte.»… Botón «Ver ese piso» en la placa (y su clic) abre el mapa en ese piso: `Md.VerPiso(mapa)` / `Md.Abrir(mapa)`. En combate el botón no toma el ratón. Punto `mazmorras.pisos`.
- ES: Si el siguiente jefe está en otro piso, la brújula te dice si subir o bajar, y «Ver ese piso» abre el mapa justo ahí.
- EN: If the next boss is on another floor, the compass tells you whether to go up or down, and «See that floor» opens the map right there.

### 10. Salas aprendidas de la manada
Nuevo `src/Alfa_Mazmorras/SalasManada.lua` (en el .toc tras Brujula.lua). Ajuste `mazmorras.salasManada` (Ajustes > Mazmorras, apagado de fábrica). Red de La Jauría tipo **`s`** (minúscula, libre: revisé `R.Oyentes` y los `TIPO`/`Escuchar` de todo `src/`: usados A-H J-Y, a b e h i k p r t z), solo por la hermandad (`EnviarHermandad` + `Escuchar(..., libre=true)`), nunca dentro de una instancia: `1s|<idioma>|<mapa>|<x en milésimas>|<y>|<sala>`. Solo salen las salas que aprendes tú (nunca se reenvía lo de otro), hasta 12 al salir de la mazmorra. Lo que llega se valida entero: canal GUILD, mismo idioma, mapa solo dígitos y de tipo mazmorra según el juego, x/y solo dígitos 0-1000, sala ≤ 48 bytes sin `|`, `\`, ni caracteres de control; 30 salas por lobo y sesión, 40 por mapa, 120 mapas; cada lobo vota una vez y un lugar lejano solo reemplaza si lo dicen más lobos de los que coinciden; tus propias salas siempre ganan y no se tocan. `Bj.LugarSala` devuelve `"tuya"` o `"manada"`; el mapa dice «Estás por aquí (según la manada)». Punto `mazmorras.salasManada`.
- ES: Nuevo y opcional: comparte con tu hermandad las salas de cada mazmorra que Alfa aprende, y el «estás por aquí» te sirve desde tu primera visita.
- EN: New and optional: share with your guild the dungeon rooms Alfa learns, so «you're around here» works from your very first visit.

### Arreglo de paso
- `SalasManada`: `%c` en un patrón de Lua cuenta letras con acento como «control» en algunos clientes (salió en el banco con «La Galería»): se usa la lista explícita `[%z\001-\031\127|\\]`.
- El texto del mapa decía «la huella marca el tramo entre jefes» cuando en realidad partía de la entrada: ahora dice «el camino empieza en la entrada».

## Archivos
- `src/Alfa_Mazmorras/Brujula.lua`, `MapaDentro.lua`, `AntesDelJefe.lua`, `Ajustes.lua`, `Textos.lua` (34 textos nuevos), `Alfa_Mazmorras.toc`, `LEEME.md`, nuevo `SalasManada.lua`, nueva `Media/brujula-aro.tga`.
- `src/Alfa_Curacion/Color.lua`.
- `tools/brujula.py` (nuevo), `tools/banco/prueba_145_mapa.lua` (nuevo).
- `textos/<loc>/Alfa_1.4.5-mapa.json` para deDE frFR ptBR ruRU koKR zhCN zhTW (incluye los 2 textos de Curación).

## (b) Lo que no se pudo / queda abierto
- Si `relativeHeightIndex` más alto es de verdad el piso de arriba en Forever no se puede saber en el banco: lo dice el punto `mazmorras.pisos`. Si sale al revés, basta invertir la comparación en `Bj.HaciaPiso`.
- `GetDungeonEntrancesForMap` sobre el plano de la mazmorra casi seguro viene vacío (es para el mapa de afuera); por eso la entrada se aprende. Si Forever no da tu posición dentro, la entrada solo se ve cuando Alfa conoce la sala en la que apareces (o si la manada la comparte).
- Salas de la manada: el nombre de la sala viene en el idioma del cliente, así que solo se comparten entre clientes del mismo idioma. Necesita gente real para probarse (punto en `/alfa confirmar`). El coordinador debe revisar que ningún otro agente de la 1.4.5 haya tomado también el tipo `s` de la Red.
- El selector de color «a la antigua» (solo `:Show()`) depende de cómo arma su ventana el selector de Forever; si `/alfa errores` dice ShowUIPanel, hay que probar que esa forma pinte bien.

## (c) Líneas para CLAUDE.md
- **1.4.5 (mapa de mazmorra):** `AlfaMazmorras.ConsejoJefe(key, jefe, papel)` -> texto, papel (AntesDelJefe.lua; jefe = tabla, id, encuentro, PNJ o nombre). Entrada: `Bj.Entrada(mapa)` (API `GetDungeonEntrancesForMap` o aprendida al entrar, nunca al recargar: argumentos de PLAYER_ENTERING_WORLD; `mazmorras.entradas`). Aro `Media/brujula-aro` (`tools/brujula.py`; letras N/O/S/E como texto `X [rumbo]`). Pisos: `Bj.HaciaPiso`, `Bj.Enlace` (`GetMapLinksForMap`), `Md.VerPiso(mapa)`. Diagnósticos a `/alfa errores`: `Bj.RevisarJefesDelJuego`, `Bj.RevisarTecla` (devuelve la M sola), selector de color con `hooksecurefunc("ShowUIPanel")` (`curacion.selectorSinPanel`). Salas de la manada: `SalasManada.lua`, Red tipo `s` por la hermandad, `mazmorras.salasManada` apagado; tus salas ganan (`Bj.LugarSala` -> x, y, "tuya"|"manada"). En patrones de Lua no uses `%c` para filtrar texto con acentos: `[%z\001-\031\127]`. Prueba `prueba_145_mapa.lua`.

## (d) Qué probar en el juego
1. `/alfa confirmar`: los 5 puntos de Mazmorras y el de Curación.
2. Entrar a una mazmorra por su puerta: la reja «Entrada» en el mapa y el camino desde ahí; `/reload` dentro no la cambia.
3. La brújula: el aro con N/O/S/E sin cortarse (ruso «С/З/Ю/В», chino «北/西/南/东»), la flecha más grande; si el juego da tu posición, que el aro gire contigo.
4. Pasar el ratón por un jefe del mapa: su consejo para tu papel; arrastrar el mapa sigue funcionando (empezando fuera de un pin).
5. Una mazmorra de varios pisos: «Sube»/«Baja» correcto y «Ver ese piso».
6. Salir de la mazmorra y apretar M: el mapa del juego. `/alfa errores` sin «seguía abriendo» (si aparece, ya se devolvió).
7. Curación > Color > «Elegir color», luego comprar una casilla del banco; `/alfa errores`.
8. Con dos de la hermandad y el ajuste prendido: las salas compartidas.

## Salida de la escena
```
-- prueba_145_mapa.lua (dist-mapa)
errores al entrar:	0
PRUEBA: 1.4.5 mapa de mazmorra, 18 pasos, 0 errores
errors: 0
-- prueba_143_mapa.lua: PRUEBA: 1.4.3 mapa de mazmorra, 13 pasos, 0 errores
```
