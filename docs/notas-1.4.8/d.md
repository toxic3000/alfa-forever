# 1.4.8 — paquete D (Enciclopedia, Mazmorras, Builds, Bolsas)

Build: `ALFA_DIST=dist8-d`. Textos nuevos: `textos/<loc>/Alfa_1.4.8-d.json` (10 claves; el inglés en el `Textos.lua` de cada módulo).

## Migración

- `tools/migrar.py` en las cuatro carpetas: 151 cambios automáticos (Enciclopedia 49, Mazmorras 50, Builds 31, Bolsas 21). A mano: `Enciclopedia/Fichas.lua` (el alias `C` de Compat se reusaba: `Cl.Trivial`, `Cl.Jugador`, `Cl.PosicionEnMapa`), `Bolsas/Botones.lua` (`Theme.Media/Pixel/FontSpec/Legible` → `K.Medio/K.Pixel/K.Letra("number")/K.Legible(r, g, b)`), `Builds/Datos.lua` (`M.A.Compat.Readable` → `N.Leer`), `Builds/Avisos.lua` (`A.UI.MapName` → `N.Cliente.NombreMapa`).
- **Trampa del conteo:** una función que tras migrar usa una sola parte del motor pasa a contarse como «accesor» y suben las de quien la llama (`Mazmorras/Datos.lua` `D.Objeto`: Codex 9 → 27). Se arregla con la búsqueda en un ayudante cuyo resultado se asigna (`registroDelCodex(id)`).
- `sin_polestar.py` por módulo (antes de migrar → ahora):

| Módulo | Antes | Ahora | Queda |
|---|---|---|---|
| Enciclopedia | 335 | 179 | Codex 57, Lookup 48, Engine 9, Pins 9, ItemDB 8, PlayerPoint 8, Guides 8, Search 6, Maps 6, Rares 5, Nav 5, QoL 4, Levels 4, UI 2 |
| Mazmorras | 174 | 105 | Dungeons 84, Codex 9, Pins 6, UI 3, L 1, DirectTravelCost 1, PlayerPoint 1 |
| Builds | 130 | 46 | ItemDB 9, Codex 9, Lookup 8, Widgets 6, Nav 5, Engine 3, Names 3, UI 2 |
| Bolsas | 111 | 52 | QoL 29, QuestDB 11, Codex 7, Theme 3, Nav 2 |
| **Total** | **750** | **382** | Compatibilidad, Equipo y Talentos en **0** en los cuatro |

- Interfaz del motor que queda (sin pareja en el Kit, para el paquete F; no se inventó en el módulo): `Theme.Wash("border")` (`Bolsas/Botones.lua`), `Widgets.ScrollTo` (`Builds/Pagina.lua`: además de mover, repinta la barra de la ventana del motor), `A.UI.ClassCard.RewardName` (`Builds/Avisos.lua`), `A.UI.ClassToast` / `.current` (`Mazmorras/Reemplazos.lua`), `A.UI.Lookup.OpenGuide` (`Enciclopedia/Pagina.lua`). `A.L` en `Mazmorras/Ajustes.lua` son los nombres de página del motor.
- `sin_polestar.py --contar` (todo el repositorio, con lo de los demás paquetes): ninguna parte de `src/` sube; sube `motor: Comodidades del motor 44 → 53`, que no es de este paquete.

## N.Equipo (Alfa_Builds/Puntaje.lua + PesosAlfa.lua)

`N.Equipo` (= `AlfaNucleo.Equipo`) reemplaza al Gear del motor en Alfa. Todo sale del juego (`C_Item.GetItemInfo`, `C_Item.GetItemStats`, `GetInventoryItemLink`, las bolsas, tus talentos) y de los pesos escritos por Alfa. Nada de bases de objetos: un objeto que el juego aún no conoce se pide (`Cl.PedirObjeto`) y al llegar se avisa con el mensaje **`ALFA_EQUIPO`** (también al cambiar lo puesto, el nivel, los talentos o un ajuste `gear.*`; con antirrebote de 0,2 s).

Lo define Alfa_Builds (carga después de `Builds\*.lua`, antes de `Arbol.lua`). **Con Builds apagado `N.Equipo` es nil**: quien lo usa no da consejo de equipo y nunca da error (Bolsas lo pone en `OptionalDeps`). Para el coordinador: si se quiere que el consejo exista sin Builds, los dos archivos pueden pasar a `Alfa_Nucleo` tal cual (solo leen `M.N`, `M.L`, `M.DatosClase` y `M.Arbol`, y los dos últimos son opcionales).

| Función | Da |
|---|---|
| `E.Activo()` | bool (ajuste `gear.enabled`, de fábrica sí) |
| `E.Jugador()` | `{ clase, idClase, nivel, raza, idRaza, faccion }` (solo leer; el nivel nuevo llega con `PLAYER_LEVEL_UP`) |
| `E.Info(enlaceOId)` | `{ id, enlace, inv, clase, subclase, nivelMin, calidad, nivelObjeto, stats, unico, nombre }` o nil (no se equipa o el juego aún no lo da). Caché por enlace (tope 400). Acepta una tabla y la devuelve. |
| `E.DeRegistro(rec, id)` | la misma forma desde un registro de base (`inv/class/subclass/req/quality/stats/allow/unique`): lo usa la búsqueda de equipo meta de Builds |
| `E.Usable(infoOEnlace)` | usable, razón (`"class"`, `"armor"`, `"weapon"`, `"skill"`, `"dualwield"` o nil), nivel desde el que se puede llevar (placas o malla aprendidas en el 40 suben el nivel a 40). Acepta registros con `inv/class/subclass/req/allow` (la Enciclopedia). Con el id, también pregunta `C_PlayerInfo.CanUseItem` (objetos de una sola clase). |
| `E.PuedeLlevar(clase, claseObjeto, subclase)` | si la clase lo puede llevar alguna vez (sin nivel) |
| `E.Puntuar(enlaceOInfo, pesos?, comoSegunda?)` | número o nil (no se puede usar). Un arma en la otra mano vale la mitad de su DPS. |
| `E.Comparar(enlace)` | `{ puntos, viejo, nuevo, delta, pct, ranura, usable, razon, nivelMin, puesto, vacia, ahora }` (solo leer; caché hasta que cambie algo). Anillos y abalorios contra el más flojo o contra su misma copia; dos manos contra principal + secundaria; una mano con un dos manos puesto se junta con lo mejor de tus bolsas para la otra mano (las bolsas se leen solo fuera de combate); quien usa dos armas también la prueba en la secundaria. `pct` es nil con la ranura vacía. |
| `E.EsMejora(enlace)` | bool, delta, pct: te la puedes poner ya y gana al menos `gear.minUpgrade` % |
| `E.LlenaHueco(enlace)` | ranura vacía y no resta |
| `E.Flecha(enlace)` | la flecha de las bolsas (`gear.enabled`, `gear.bagArrows`, Alfa no oculto, y `EsMejora` o `LlenaHueco`) |
| `E.Pesos(clase?, rama?, nivel?)` | sin nada: los que se usan ahora (los de la rama elegida en Ajustes, si no los de tu plan, si no los de tu rama por talentos); con datos, los de Alfa para esa rama y nivel |
| `E.Rama()` | clave, etiqueta (en tu idioma), fuente: `"ajuste"` (`gear.spec.<CLASE>` con una rama), `"build"` (pesos de un plan), `"talentos"` (la rama con más puntos), `"fabrica"` |
| `E.PonerPesos(dueno, pesos, etiqueta, rama)`, `E.QuitarPesos(dueno)`, `E.PesosDe(dueno)` | pesos de un dueño (Builds usa `"build"`); manda el último puesto |
| `E.TextoGanancia(pct)` | «+12 %», «+<1 %», «mucho mejor» (100 % o más) y si es grande |
| `E.NombreRanura(r)`, `E.Ranuras(inv)`, `E.IdDe(x)`, `E.Invalidar(que)`, `E.INV`, `E.STATS`, `E.PUEDE` | nombre del juego de la ranura; ranuras de un tipo; id; rehacer; tablas |

Lo que el Gear del motor hacía y N.Equipo no (anotado, a propósito):
- **Bonos de equipar que el juego no lista en `GetItemStats`:** el motor los sacaba de su base de objetos (Polestar ItemDB); N.Equipo solo usa lo que da el juego. Si en Forever `GetItemStats` no trae «Equipar: aumenta el daño de hechizos…», esos objetos valen menos para los lanzadores. **Revisar en el juego** con una pieza de tela con poder de hechizos.
- Escuelas de hechizo sueltas (+fuego, +sombras), rasgos de raza en armas y la escala importada de Pawn (`custom:`): no se cuentan. Con `gear.spec.<CLASE> = "custom:…"` N.Equipo usa los pesos del plan o los de tus talentos.
- Objetos únicos: el juego no dice «único» sin leer el cuadro; con la misma pieza puesta se compara contra esa copia (nunca sugiere una segunda).

### Los pesos de Alfa (PesosAlfa.lua)

Escritos por Alfa con lo que se sabe del juego clásico, sin copiar ninguna escala de una web ni de un addon. La unidad es la estadística principal de cada rama (1 punto de fuerza, agilidad, poder de hechizos o sanación = 1). Por qué:

- **Guerrero, paladín de reprensión, chamán de mejora (fuerza):** 1 fuerza = 2 de poder de ataque (`ap` 0,5); 14 de poder de ataque = 1 de DPS, así que en un arma de dos manos 1 DPS del arma ≈ 7 de fuerza (`dps` 7; furia 5, con dos armas de una mano el DPS se reparte); 1 % de crítico ≈ 11 de fuerza y 1 % de golpe ≈ 9 (furia 12 y 11: con dos armas falla más); la agilidad da algo de crítico y armadura (0,6); el aguante (0,4) cuenta porque subiendo de nivel morir cuesta tiempo.
- **Tanques (guerrero y paladín de protección):** aguante 1, defensa 1,2, esquivar 13 y parar 11 por %, bloquear 8, armadura 0,06; la fuerza y la agilidad algo (amenaza y evasión), el golpe 6.
- **Pícaro (agilidad):** 1 agilidad = 1 de poder de ataque y crítico; fuerza 0,55; golpe 11 (pelea con dos armas); crítico 10 (asesinato 12, vive del crítico); DPS del arma principal 4,5 (asesinato 3,5: dagas rápidas).
- **Cazador (agilidad a distancia):** agilidad 1, poder de ataque a distancia 0,4 (el de los dos 0,4), DPS del arco 4; un poco de intelecto (0,3, maná) y nada de fuerza; el arma cuerpo a cuerpo casi no cuenta (0,3).
- **Lanzadores (mago, brujo, sacerdote de sombras, chamán elemental, druida equilibrio):** poder de hechizos 1, golpe con hechizos 10, crítico con hechizos 8 (fuego y destrucción 9; aflicción y demonología 4, sus daños en el tiempo no hacen crítico), intelecto 0,5 y espíritu 0,35. El brujo valora más el aguante (0,5–0,6: Toma vida).
- **Sanadores (sagrado, disciplina, restauración):** sanación 1 y poder de hechizos 1 (el de los dos también cura), intelecto 0,9, maná cada 5 s 1,7 (restauración de chamán 1,9; el sacerdote prefiere espíritu, 0,7–0,8).
- **Druida feral:** fuerza 1 y agilidad 1, crítico 10, golpe 9, aguante y armadura para el oso; **el DPS del arma no vale nada** (en forma no pega con el arma).
- **Por nivel:** antes del 20 el golpe pesa la mitad, el crítico 0,8 y el aguante 1,25 (los monstruos son de tu nivel: casi todo entra, y aguantar te salva de más peleas); del 20 al 39 el golpe 0,75 y el aguante 1,1; desde el 40, entero. Los tanques no ganan más aguante por nivel (ya lo tienen como base).
- **Rama sin puntos:** guerrero armas, paladín reprensión, cazador bestias, pícaro combate, sacerdote sombras, chamán mejora, mago escarcha, brujo aflicción, druida feral (las de subir de nivel).

### Quién lo usa

- **Builds:** `Pesos.lua` (los pesos de un plan: `E.Pesos(clase, rama, nivel)` con los ajustes de estilo y objetivo; «Usar los pesos de mi plan» → `E.PonerPesos("build", …)`; se vuelven a poner al entrar y al subir de nivel con `P.Renovar`; «Volver a automático» los suelta). Quien tenía activo un plan de antes (escala del motor `custom:<id>` en `gear.spec.<CLASE>`) lo sigue teniendo: al entrar `P.Renovar` le da sus pesos a N.Equipo, y al activar o soltar otro, si el ajuste era la escala que Alfa puso, vuelve a «auto». `Equipo.lua` (equipo meta: `E.DeRegistro` + `E.Usable` + `E.Puntuar`; el Codex/ItemDB de la búsqueda se queda, es de datos). `Pagina.lua` («Ahora usan: …» con `E.Rama()`).
- **Bolsas, Mazmorras, Enciclopedia:** ver abajo.
- **Para los demás paquetes:** `Alfa_Inicio/Clase.lua`, `Alfa_Rutas/Recompensa.lua`, `Alfa_Combate/Prioridad.lua`, `Alfa_Curacion/Perfiles.lua`, `Alfa_Comercio/Recompra.lua`, `Alfa_Bienvenida/Pasos.lua` siguen con `A.Gear` (`GetSpec`, `IsUpgrade`, `GainText`, `QuestPick`…): pueden pasar a `E.Rama`, `E.EsMejora`, `E.Comparar`, `E.TextoGanancia`. `QuestPick` (la mejor recompensa de misión) no tiene pareja: se arma con `E.Comparar` de cada recompensa.
- **El motor sigue con su Gear** (cuadro de los objetos, recompensas, flechas en las bolsas del juego): con sus pesos, no con los de Alfa. Ya no recibe los pesos de un plan (antes sí, por la escala importada). Para el coordinador / F: apagar esas líneas del motor o pasarlas a N.Equipo, para que el cuadro y las flechas de Alfa digan lo mismo.

## Talentos leídos del juego (Builds/Arbol.lua)

El plan decía `GetTalentInfo`; Forever usa `C_Traits` (árbol de la clase en tres grupos) y Builds ya lo leía vivo. Lo que faltaba era quitar la foto del árbol del motor (`A.Talents.Data`: filas, columnas, flechas y nombres en inglés):
- **Filas y columnas** salen de `posX/posY` de cada nodo (`rejilla`): el paso de la rejilla es la menor distancia entre dos posiciones distintas; columna desde la más a la izquierda de su rama, fila desde la más alta del árbol.
- **La última lectura** se guarda por clase en `N.Datos("builds").arboles[CLASE]` (`{ tree, specs, nodes = { [id] = { spell, max, spec, row, col, name } }, edges }`, unos 60 nodos) y sirve para dibujar el plan cuando el juego no da el árbol (pantalla de carga) y para resolver por nombre.
- **Sin `C_Traits`** (otro cliente): `T.LeerClasico()` con `GetNumTalentTabs`, `GetTalentTabInfo`, `GetNumTalents`, `GetTalentInfo`, `GetTalentPrereqs`, `UnitCharacterPoints` (nodo = rama·100 + índice; se resuelve por nombre; aplicar sigue pidiendo `C_Traits`, la ventana lo dice).
- Resolver un talento del plan: hechizo → lectura guardada → nombre del hechizo en tu idioma → **el nombre del plan** (inglés, sirve en clientes en inglés).
- La rama de N.Equipo por talentos sale de `T.Actual().specs[i].gastado` (o de `GetTalentTabInfo`).
- Primera vez de un personaje sin lectura guardada y sin árbol del juego (antes de cargar): el árbol sale vacío hasta que el juego lo da (antes salía la foto del motor). Para el banco: no tiene árbol vivo; `prueba_132_personaje.lua` siembra la lectura guardada. **Para el coordinador:** `prueba_letras`, `prueba_botones` y la galería ya no ven el árbol de Talentos en el banco; un árbol de `C_Traits` simulado en `api.lua` lo devolvería (el de `prueba_148_d_equipo.lua` sirve de modelo).

## Mejoras

### Builds
- **R61** «Talentos aplicados a medias»: al confirmar, `M.FaltaPorAplicar()` vuelve a leer el árbol; si todavía se puede comprar algo del plan con tus puntos libres, el aviso dice «Te faltan N puntos del plan» con **Seguir** (vuelve a «Aplicar»), en vez de «Listo». `M.AlTerminarAplicar` queda expuesto para el banco.
- **U26** en combate, sin «Se puede al salir de combate»: «Aplicar» (la ventanita de confirmar sale al terminar: `builds.aplicar`), ver el equipo de otro (`builds.inspeccion`, solo si sigue siendo la misma persona) y «Buscar equipo para mi nivel» (`builds.buscarEquipo`, razón `"espera"`), con «Lo abro / Lo hago en cuanto termine la pelea.».
- **U31/U75** «No se pudo abrir el Codex de Alfa…» → «No pude abrir la lista de objetos de Alfa. Revisa Alfa: te digo qué prender.» (`renombrar_texto.py` + inglés y 7 traducciones), y la tarjeta trae el botón **Revisar Alfa** (el diagnóstico de Bienvenida) en vez de «Buscar» cuando esa es la razón. La búsqueda ya no escucha `GEAR_UPDATED` del motor (`PLAYER_EQUIPMENT_CHANGED`).

### Bolsas
- **U32** subtítulo «Tus bolsas, tu banco y lo de cada personaje.» (44 letras, con punto; antes 85), con `renombrar_texto.py` y sus 7 traducciones e inglés nuevos.
- **O40** `Ventana.lua`: `BAG_UPDATE` (`V.AlCambiarBolsa`) e `ITEM_LOCK_CHANGED` recorren las ventanas sin crear una función por evento; `despertar` usa una sola envoltura `N.Protegido(trabajar)` (3000 eventos: de 281 KB de basura a < 8 KB).
- **O44** `Guardar.lua`: las misiones de cada personaje se anotan con `QUEST_ACCEPTED`/`QUEST_REMOVED`; `QUEST_LOG_UPDATE` solo para la primera lectura al entrar (luego `N.QuitarEvento`).
- **R46** `Datos.lua` `D.JuntarDuplicados()` (al entrar, a los 2 s): junta el registro sin reino de un alt («Toxic-» o «Toxic») con el único «Toxic-Reino» de la misma clase y facción; gana el más nuevo, el banco y la compra salen del lado que los trae; con dos reinos posibles no toca nada.
- **Equipo:** `Comparar.lua` (`E.Comparar`, `E.Info`, `E.Pesos`), `Mejora.lua` («Ponte esto» con `E.EsMejora` + `E.Comparar` + `E.TextoGanancia`; fuera el camino de `QoL.Equip.Placement`, que pedía el Gear del motor), `Guardar.lua`, `Sugerencias.lua` y `Ventana.lua` (la flecha es `E.Flecha`; la ventana repinta con `ALFA_EQUIPO`). `Alfa_Bolsas.toc`: `OptionalDeps: Alfa_Comercio, Alfa_Builds`.
- **U26** (solo lo seguro): «Ver bolsas» (abre al terminar), depositar, «Al banco» y ponerse la bolsa nueva (se hacen al terminar). Se quedan: lo que vende o gasta (vender, correo, comprar espacio, «Acomodar», que puede vender), los menús y `Lotes.Iniciar`.

### Enciclopedia
- **Equipo:** `Catalogo.lua` y `Fichas.lua` con `E.Usable` sobre los registros de la base.
- **U26:** «Guíame» y la guía de zona «Te llevo en cuanto termine la pelea.»; la ventana que espera al combate, «Lo abro en cuanto termine la pelea.».
- **U31:** `Base.lua` «Los datos de la Enciclopedia están apagados. Revisa Alfa: te digo cuáles prender y cómo.» (con su botón «Revisar Alfa») y `Coleccion.lua` «Alfa todavía no sabe de dónde sale; …».

### Mazmorras
- **Equipo:** `D.MeSirve` y `D.Mejora` con `N.Equipo` (`Info`, `Usable`, `Jugador`, `PuedeLlevar`, `Puntuar`, `EsMejora`, `Comparar`). La mejor armadura sale de `PuedeLlevar`; malla o placas se cuentan desde el 40. Sin `N.Equipo`: `MeSirve` da nil y `Mejora` false.
- **R38** `Pj.Validar()`: olvida lo aprendido que no es un PNJ o que contradice a AlfaDatos, y los nombres que apuntaban a él (al primer `Pj.Abrir` de la sesión, nunca en combate); `Pj.Npc` limpia al leer.
- **C42** «Cargando…» con tiempo límite: a los `Pj.ESPERA` (5 s) se pide otra vez; si tampoco llega, «Un objeto que el juego no conoce». Con `N.Una` (`N.UnaSiNo` dentro de su propia tarea no la vuelve a armar).
- **C43** alas que comparten mapa de instancia: decide el plano de la interfaz (`GetBestMapForUnit`): lo aprendido al vencer a un jefe (`alas[uiMap]`, `D.AprenderAla`), luego los jefes con pin en ese plano (`D.EncuentrosEnPlano`). Empate ordenado. (La lista del motor hoy tiene una clave por instancia: se nota cuando los datos traigan alas.)
- **C44** huella de la copia (campos 4 y 5 del GUID de una criatura; blanco, ratón o placa; una vez por visita; nada secreto ni en combate): otra copia del mismo mapa suma una hora al límite; la misma copia que el aviso de reinicio contó como nueva se descuenta.
- **C45** la vuelta de intentos en `N.DatosPersonaje("mazmorras").vueltaIntentos` (sobrevive a /reload), clave por encuentro (`e167`); el historial viejo pasa a la clave nueva al leerlo.
- **U54** mapa vacío: fuera, «Ver la que te toca» y «Llévame a la entrada» (sin buscar en combate); dentro sin plano, «Ver su camino» (`Md.AccionesVacio`).
- **O55** brújula: `Bj.Girar` cada 0,2 s (solo el giro) y el repintado completo con los eventos y cada 2 s (`Bj.REPINTE`, `Bj.GIRO`); las dos tareas paran al esconderse.
- **U26:** «Prepárame» / «Entregar» cuando el motor dice "combat", «Probar la línea de tiempo» y el podio, al terminar la pelea. No se encolan compartir el podio (manda al chat) ni reiniciar la instancia.
- **U31:** los dos textos de ayuda de la brújula sin «/reload» («recarga la interfaz (o vuelve a entrar al juego)»).

## Pruebas

- Nuevas: `prueba_148_d_equipo.lua` (N.Equipo con `A.Gear = nil` y `A.Talents = nil`: pesos, qué puedes llevar, comparar, flecha, `ALFA_EQUIPO`, rama y pesos del plan; árbol por posiciones, lectura guardada, API clásica; R61; U26; U31), `prueba_148_d_bolsas.lua`, `prueba_148_d_mazmorras.lua`. Las tres **fallan con HEAD** (`tools/falla_antes.py`).
- Cambiadas: `prueba_129_comercio`, `prueba_130_bolsas`, `prueba_140_bolsas` (simulan `AlfaNucleo.Equipo` en vez de `A.Gear`), `prueba_146_podio` (en combate el podio se abre una vez al terminar), `prueba_132_personaje` (siembra la lectura guardada del árbol).
- Verde con `dist8-d`: build, revisar (sin errores; ningún aviso de estos cuatro módulos), humo (0/0), `textos.py estado` (0 faltan), y las escenas de la lista del informe.

## Qué revisar en el juego

- **Equipo:** la flecha verde de las bolsas, «Ponte esto», «Contra lo que llevas» y la ficha de Talentos > Equipo («Ahora usan: …») con un guerrero, un cazador antes y después del 40 (malla) y un mago: que una pieza de tela con poder de hechizos sí cuente (si no cuenta, el juego no da ese bono en `GetItemStats`).
- «Usar los pesos de mi plan», `/reload`, subir de nivel: las flechas siguen con el plan; «Volver a automático» las devuelve.
- **Talentos:** el árbol de cada clase con las filas y columnas en su lugar (comparar con la ventana del juego), las flechas y, tras `/reload`, que se dibuje enseguida. «Aplicar» con más puntos de los que el juego deja en un paso: el aviso «Te faltan N puntos del plan» con «Seguir».
- En combate: «Aplicar», ver el equipo de otro y «Buscar equipo» se hacen al terminar la pelea.
- Mazmorras: Monasterio Escarlata / La Masacre («Estás en» y los jefes del ala correcta), dos entradas a la misma mazmorra dentro de la hora (con y sin reinicio), la brújula girando suave, un `/reload` a mitad de los intentos contra un jefe, botín que tarda en llegar (a los 10 s ya no dice «Cargando…»).
- Bolsas: un alt que salía dos veces en «Tus personajes» sale una vez.

## Nota sobre los textos

`Lo hago / Lo abro / Te llevo en cuanto termine la pelea.` también están en `Alfa_1.4.8-a.json` y `-c.json` (otros paquetes, mismo texto); al juntar las traducciones de este paquete, esas líneas de `a`/`c` quedaron con las mismas traducciones que `d` (eran iguales o casi).
