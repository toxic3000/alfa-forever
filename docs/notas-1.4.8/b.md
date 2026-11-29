# 1.4.8 — paquete B (Bienvenida e Inicio)

Build y pruebas con `ALFA_DIST=dist8-b`. Textos en `textos/<loc>/Alfa_1.4.8-b.json` (20 claves nuevas, las 7 lenguas; `textos.py estado` limpio).

## Migrado

- `python -I tools/migrar.py Alfa_Bienvenida Alfa_Inicio`: 44 cambios automáticos (`N.Ventana`, `N.Cliente`, `K.Copiar`, `K.Medio`, `N.ArrastreBloqueado`).
- A mano:
  - `Inicio/Clase.lua` y `Inicio/Recordatorios.lua`: el alias `C` chocaba con otro `C`; ahora `local Cl = N.Cliente` (`CuantosObjetos`, `IconoObjeto`, `IconoHechizo`, `ConoceHechizo`, `HechizoDelJugador`). Quité también las guardas sobrantes `A.Compat and ...` que dejó la migración en `Recordatorios.lua`.
  - `Inicio/AvisosMotor.lua`: la misión de clase ya no lee la tarjeta del motor (`UI.ClassCard.RewardName`, `UI.ClassName`, `UI.MapName`): el nombre de la recompensa sale del cliente (`C_Spell.GetSpellName`/`GetSpellInfo`, `N.Cliente.NombreObjeto`), la clase de `LOCALIZED_CLASS_NAMES_MALE` y la zona de `N.Cliente.NombreMapa`. Escrito por Alfa (nada copiado).
  - `Bienvenida/Bienvenida.lua`: el aullido al abrir Alfa engancha `N.Ventana.Abrir` (los módulos) **y** `A.UI.ShowOptions` (el minimapa y el menú Esc, mientras la ventana sea del motor). Antes solo el segundo: lo que ya abría por `N.Ventana.Abrir` no aullaba.
  - `Bienvenida/Acomodar.lua`: al acomodar se sueltan `N.ArrastreBloqueado` (las ventanas del Kit) y `A.DragLocked` (lo que sigue en el motor) y vuelven las dos al salir. La migración había dejado guardado `N.ArrastreBloqueado` y restaurado solo el del motor (las del Kit se quedaban bloqueadas con «Fijar la interfaz»).
  - `Bienvenida/Ventana.lua`: el margen de la página es `N.MargenPagina()` (antes `A.Widgets.SHELL.pad`).
- **Compatibilidad: 0** en los dos módulos (Bienvenida 4 → 0, Inicio 35 → 0).
- **Interfaz del motor:** Bienvenida 191 → 15, Inicio 16 → 8. Lo que queda no tiene pareja propia todavía (no la inventé):
  - `Ventana.lua`: `A.Widgets.TOP.pills` (alto de la banda de pastillas) y `A.Widgets.TOP.height` (alto de fábrica de la ventana). Para F: un `N.Ventana.Medidas()` o similar.
  - `Bienvenida.lua`: `A.UI.ShowOptions` (el gancho de arriba; sobra cuando la ventana sea del Kit: que `N.Ventana` avise al abrirse, p. ej. `N.Ventana.AlAbrir(fn)`) y `A.UI.RouteChoice.IsShown` (el elegidor de ruta del motor).
  - `EscritorioPaneles.lua` e `Inicio.lua`: `UI.StepSummary`, `UI.GoalText`, `UI.StepList` (resumen del paso, texto de la meta, lista de pasos): son del motor de guías, para la 1.5.0.
  - `Acomodar.lua`: `A.DragLocked` (2 escrituras): el motor lee `ns.DragLocked`, una copia de `B.ArrastreBloqueado` hecha al cargar; para quitarla, la base tendría que ofrecer soltar el arrastre (p. ej. `N.SoltarArrastre(si)` que `B.ArrastreBloqueado` respete).
  - `Recordatorios.lua`: `A.GuideShown` (en la base solo `B.GuiaVisible`, sin `N.`).
- Usos de Polestar en mis módulos (mismo contador de `sin_polestar.py`, archivo por archivo): **Bienvenida 224 → 44, Inicio 151 → 108**. Ninguna parte sube por estos módulos. (Al correr `--contar` sale «SUBE src: Datos 657 → 659»: no es de B, los Datos de Inicio siguen en 17 y Bienvenida en 0.)
- Lo que queda en Inicio es motor de guías (`Engine.*`, `Guides`, 42), datos (`QuestDB`, `Dungeons`, 17), equipo (`Gear.*`, 13: espera `N.Equipo`), comodidades (`QoL.XP/Space/Spells`, 13: espera las comodidades propias de E) y navegación (11, 1.4.9).

## Mejoras

- **R64 (`Perfiles.lua`):** «Exportar» escribe arriba `_alfa.conFin=b:1` y cierra con `_alfa.fin=s:n=<líneas> s=<suma>` (suma de cada letra, `% (2^31-1)`, con cada línea sin espacios a los lados). `Pf.Leer` da `false, "cortado"` si falta el final, sobra algo después, cambió o falta una línea, o una línea se rompió; nada se toca y el aviso lo dice con palabras del jugador. **Diferencia con lo escrito en MEJORAS («#fin n=… s=…»):** la línea es `_alfa.fin=s:…` para que una versión vieja de Alfa pueda leer un texto nuevo (con `#fin` el lector de la 1.4.7 lo rechazaba entero); las dos líneas son `_alfa.`, que nunca son ajustes. Un texto de antes (sin `_alfa.conFin`) se lee como siempre.
- **O71 (`Escritorio.lua`):** `Es.RevisarRaton` recorre los paneles solo si el ratón se movió, cambió el modo de editar o los paneles se acomodaron (`Es.ratonSucio`, lo ponen `Es.Acomodar` y el `OnShow`). Antes: `IsMouseOver` de cada panel cada 0,15 s con el escritorio a la vista.
- **C35 (`Inicio/Sesion.lua`):** el bono de descanso aparte: lo que baja `GetXPExhaustion` al ganar experiencia, hasta la mitad de lo ganado (el descanso duplica lo de cazar; si el juego lo baja un poco después, `UPDATE_EXHAUSTION` lo suma a la última ganancia de hace ≤ 2 s; llenarlo en la posada no cuenta). Se guarda en `actual.bono` y en cada sesión del diario (`bono`); `Estado()` da `e.descansoXP` y `e.ritmoBase` (el ritmo sin el bono). El diario, el aviso de vuelta y `/alfa sesion` dicen «+12,340 XP (2,100 de tu descanso)»; la tarjeta «Tu sesión» y «XP por hora» lo dicen en su ayuda. `Subir.lua` cuenta con `e.ritmoBase` (antes el descanso se contaba dos veces: en el ritmo y en «cazar»).
- **C36 (`Inicio/Sesion.lua`):** el ritmo lo mide Alfa (`S.Medir`): últimos 15 min de juego **activo** (el tiempo ausente, en la subasta o en vuelo no cuenta) y solo cerca de tu nivel (lo de dos niveles abajo se deja fuera). Muestras en memoria (una cada 15 s de juego activo a lo más, hasta 100; el reloj de la sesión anota una cada 30 s aunque no ganes nada). Sin medida propia: el del motor y luego el promedio. Lo medido sale con «≈» (`S.Aprox`): «XP por hora», «Para subir de nivel», «Nivel N en ≈ 1 h a tu ritmo», la tarjeta «Tu sesión» y `/alfa sesion`.
- **U2 (`Asistente.lua`):** «Para leer mejor» (Letra más grande, Alto contraste, Colores para daltonismo, con textos cortos) en la pantalla «Tu estilo» de la bienvenida corta (`M.LEER_MEJOR`).
- **U4 (`Asistente.lua`, `Notas.lua`):** la portada trae arriba **todo** lo nuevo de tu versión (`M.LoNuevoPortada`: `AlfaLya.LoNuevoTodos(versión)` ya traducido y en orden por `AlfaLya.LoNuevoParaTi`, sin el filtro de clase/oficio/nivel; sin Lya, `M.LoNuevoDeVersion`), con el «Ver» de cada punto. Las notas de las versiones de antes y lo de la 1.0 salen plegadas bajo «Versiones anteriores (n)» con «Ver»/«Ocultar» (`M.PlegarViejas`); cada vez que se abre, plegadas. `M.BloquePuntos` acepta una nota ya traducida (`nota.traducido`).
- **U12 (`Teclas.lua`):** «Tus atajos» por módulo (Para toda Alfa, Ruta, Lya, Mundo, Mazmorras, Pesca; `Tc.ModuloDe` por el nombre de la acción, solo módulos cargados), buscador (por lo que hace, su tecla o su grupo, sin acentos) y el filtro «Todos / Sin tecla», con un vacío que dice qué pasó. Las filas se arman una vez (antes, cada vez que abrías la ventana se volvían a crear todas); buscar y filtrar solo las esconden (`Tc.Filtrar`).
- **U26:** quedan en espera (`N.FueraDeCombate`) y avisan «Lo abro / Lo hago en cuanto termine la pelea.»: «Acomodar» (`Ac.Abrir`), el editor del escritorio (`Ed.Abrir`), «¿Reparo tu pantalla?» (`Rp.Preguntar`), «Reparar mi pantalla» (`Rp.Reparar`) y «Tomar foto» de la ficha (si la ficha sigue abierta). Abierto a mano antes de que termine la pelea, la espera se suelta (misma clave). **No** las puse en espera: «Probar» y «En un clic» de dos pantallas (estirar la ventana y reiniciar los gráficos solos tras una pelea no es seguro) y la vista previa; siguen diciendo «Las pantallas se acomodan fuera de combate.».
- **U31/U75 (avisos de `revisar.py` en mis archivos, ahora 0):**
  - `Perfiles.lua` (/alfa rendimiento): ya no pide «/console scriptProfile 1» ni «/reload»: `/alfa rendimiento medir` prende la medida del procesador y recarga, `/alfa rendimiento normal` la apaga (solo cuando tú lo escribes; si el juego no deja, lo dice y no recarga).
  - `Respaldos.lua`: «…o recarga la interfaz con el botón.» (el aviso ya traía «Recargar ahora»).
  - `AvisosMotor.lua`: «…y luego cierra y vuelve a abrir el juego.» (archivos nuevos no entran con una recarga).
  - `PrimeraVez.lua`: sin el «?» de la página, la franja trae el botón «Pregúntale a Lya» (`AlfaLya.Guia(nil, página)`) en vez de «Escribe /alfa ayuda».
  - Textos nuevos con claves nuevas (con traducción nueva: `renombrar_texto.py` habría dejado «/reload» en las traducciones). Quité del inglés de mis `Textos.lua` las 6 claves viejas que ya nadie usa.

## Pruebas

- Nuevas: `prueba_148_perfiles.lua` (R64), `prueba_148_escritorio.lua` (O71), `prueba_148_sesion.lua` (C35, C36), `prueba_148_bienvenida.lua` (U2, U4, U12, U26, U75, U31). Las cuatro verdes con `dist8-b` y **fallan con HEAD** (`tools/falla_antes.py`, ver el informe).
- `prueba_138_pantallas.lua`: el editor pedido en combate ahora se abre al terminar la pelea (U26): la prueba lo revisa y lo cierra.
- Pruebas viejas puestas al día (comportamiento nuevo, a propósito): `prueba_129_nucleo` (la copia de errores va por `K.Copiar`; el texto del procesador nombra `/alfa rendimiento medir`), `prueba_137_hoy` («Nivel 34 en ≈ 27 min a tu ritmo»), `prueba_143_uxa` («Tomar foto» en combate dice «…en cuanto termine la pelea»).
- `Es.RevisarRaton()` llamada desde fuera revisa siempre; solo el latido de 0,15 s pasa `soloSiCambio` (así `prueba_140_pantallas`/`_revision`, que cambian `IsMouseOver` sin mover el ratón, siguen igual).
- Verdes con `dist8-b`: las ~110 escenas que tocan Bienvenida/Inicio (más `prueba.lua`), `prueba_letras` (0 descentrados), `humo.py` (0/0), `revisar.py` (0 avisos en mis archivos), `fabrica.py` (926, sin cambios), `textos.py estado` (0 faltan). Fallan y no son de B: `prueba_131_manada`, `137_comodidades`, `137_mundo`, `138_mundo`, `140_depuracion`, `140_ventana` (animación de página del motor) y en `prueba_botones` filas «nuevas» de comodidades, combate, comercio, lya, manada, pesca, recolección y dos de la página Hoy que no son de mis archivos (`Momentos.lua` del Núcleo, `VistaArbol.lua` de Rutas) más un botón sin nombre en `Ficha.lua` que yo no toqué (seguramente el Kit nuevo); no corrí `botones.py --aceptar`.
- Durante el trabajo, `motor/Alfa/Nav/Arrow.lua` (de otro paquete) daba «main function has more than 200 local variables» al entrar en algunas escenas, y `revisar.py` marca 2 errores en `Alfa_Manada/Guaridas.lua` (global `K`): no son de B.

## Qué revisar en el juego

1. Ajustes > Estilo y sonido > «Exportar» y pegar el texto en «Importar»: entra. Pegar solo la mitad: «Al texto le falta un pedazo…» y nada cambia.
2. Dos pantallas: con el escritorio a la vista, «…» y «×» salen al pasar el ratón por un panel y se esconden al irte; al editar se ven todos.
3. Hoy: «XP por hora» y «Para subir de nivel» con «≈»; descansado, la ayuda de «Tu sesión» dice cuánto fue del descanso y el tiempo para subir no baja de golpe al gastarlo. `/alfa sesion` igual.
4. Cuenta nueva: la bienvenida corta, pantalla 2, trae «Para leer mejor»; prender «Letra más grande» se ve al momento.
5. La portada (Notas > ver todo lo nuevo): arriba lo de tu versión; «Versiones anteriores» plegado, «Ver» lo abre.
6. `/alfa teclas`: grupos por módulo, buscar «mapa» o «ctrl», «Sin tecla».
7. En combate: `/alfa acomodar` → «Lo abro en cuanto termine la pelea.» y se abre al terminar.
8. `/alfa rendimiento medir` (recarga con la medida) y `/alfa rendimiento normal`.

## Para el coordinador

- Marcar en `docs/MEJORAS-1.4.7-1.5.0.md`: R64, O71, C35, C36, U2, U4, U12 hechas; U26, U31, U75 hechas en Bienvenida e Inicio.
- Claves que ya tenían traducción y solo agregué a mi inglés: «Ocultar», «Todos», «Sin tecla», «Pregúntale a Lya», «Lo abro en cuanto termine la pelea.», «Lo hago en cuanto termine la pelea.» (las dos últimas vienen de los json de D).
