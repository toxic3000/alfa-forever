# 1.5.9, la versión estable: quién hace qué (07/12/2026)

Toxic vio las imágenes y dijo **«Sí, empieza»**: los ocho arreglos, el menú y la portada de las imágenes, el lobo en cada
entrada y menos mensajes. Las imágenes son la meta: `tools/banco/shot-159-maqueta2-{inicio,misiones,oficios,menu-y-aviso}.png`
(la escena: `analisis159_menu_maqueta2.lua`). Los análisis: `retro-menu.md`, `retro-calma.md`, `retro-bugs.md`, `ESTABLE.md`.

## Reglas para todos
- **Menos es más.** Solo lo de tu lista. Lo que se te ocurra de más, a tus notas, no al código.
- **Cada arreglo, con su prueba que falla antes** (`tools/falla_antes.py`, gesto real del jugador, sin piezas de mentira).
- **Solo tus archivos** (abajo). Si necesitas algo de otro equipo, pídelo por el contrato de abajo; si no está, escríbelo en
  tus notas y sigue con un respaldo que no truene.
- Sin commits, sin instalar, sin tocar la carpeta del juego, sin `dist/`: tu build es `ALFA_DIST=dist159-<equipo>`.
- No corras `tools/prueba.py` completo: tus escenas y las viejas de tu área (`tools/escena.py`). La completa es mía.
- Nada copiado de la 1.4.6 anterior a la 1.5.0 ni de otros addons; `sin_polestar.py` en 0.
- Textos: español en el código, inglés en `M.EN`/Textos.lua y los 7 idiomas en `textos/<loc>/Alfa_1.5.9-<equipo>.json`. **No**
  corras `textos.py generar` (al final lo corro yo). Para cambiar un texto que ya existe: `tools/renombrar_texto.py`.
- Nada que abra ventanas del juego, atrape clics o trabaje pesado en combate. Textos secretos: `N.Leer`.
- Python en Windows: conserva los finales de línea (`read_bytes`/`write_bytes`).
- Al terminar: `docs/notas-1.5.9/hecho-<equipo>.md`, corto: qué cambió, qué probaste, qué debe ver Toxic en el juego y
  2 o 3 renglones de CHANGELOG (español e inglés). Tu reporte final, en menos de 25 renglones.

## Equipos y archivos

| Equipo | Hace | Archivos |
|---|---|---|
| **bugs** | `retro-bugs.md` 1, 2, 4, 6, 8; del 5, todo menos Peligro; del 3, **revivir** «saltar las grises», «seguir solo con la siguiente guía» y el interruptor de «Mientras estás aquí»; tres guardianes (ajuste que nadie lee, mensaje que nadie emite, misiones de la guía) | Comodidades/{Misiones,EspacioBolsas}, Rutas/{MotorPasos,MotorFlecha,SalirZona,Grifo,Viaje,Rastreador}, Inicio/{Recordatorios,AvisosMotor}, Builds/Avisos, tools/ (guardianes) |
| **hacer** | «Entregar lo listo» (4 trabas), «¿Qué quieres hacer?» (entregar, misiones cerca, oro, mandados; el motor, sin página) y «Hacer oro» | Rutas/{Cerrar,CerrarTodo,Vuelta,Conseguir,VistaConseguir,Circuito,Plan,Ligero} y `Rutas/Hacer.lua` (nuevo), `Rutas/Oro.lua` (nuevo), tools/datos.py + `src/Alfa_Datos*` |
| **menu** | Las imágenes: menú de 6 nombres, portada (la franja del lobo **intacta**), Misiones, Oficios y oro, buscador con acciones primero, clic derecho de 8, Sencillo con menú completo, un nombre por cosa, quitar los ajustes muertos de `retro-bugs.md` 3 | motor/Alfa/UI/*, src/Alfa_Nucleo/Modo, Inicio/{Inicio,Textos,Tiempo,Franja}, Rutas/Pagina, Comercio/Pagina (o la que pinte la página), Bienvenida/Pasos |
| **calma** | `retro-calma.md` 1 a 8 (el 9, las recetas de Cocina por nivel, solo si sale chico): aullido, lobo en cada entrada, Lya al quitarse la pantalla de carga, regla de nivel y bando, aviso antes de salir, menos mensajes con «Déjalo como estaba» | Lya/*, Manada/Rezagados, Nucleo/{Momentos,Entrada,Zonas,DatosPropios}, motor/Alfa/Base/Varios, Bienvenida/{Bienvenida,Pagina}, Rutas/{Peligro,Guias,Oficios*}, Recoleccion/Llevar, Comercio/Lista, Pesca/Ventana |

`MotorPasos.lua` es de **bugs**; si calma necesita bajar `NIVEL_ARRIBA` (líneas ~1148-1230), se lo pide a **bugs** (bugs: hazlo, +2
y sin élites, y si no hay nadie, el más bajo). `datos.py` es de **hacer**; calma necesita ahí el **bando por zona**
(`area_template.team`: 2 Alianza, 4 Horda): **hacer** lo agrega como `AlfaDatos.BandoZona(area|uiMapID) -> "A"|"H"|nil` y calma lo usa
si existe. `Rastreador.lua` es de **bugs**; si calma necesita sacar el peligro de la fila del rastreador, lo hace desde `Peligro.lua`.

Migraciones: **14** para calma, **15** para menu, **16** para bugs, **17** para hacer (solo si hace falta).

## Contrato entre hacer y menu: `AlfaRuta.Hacer`

```lua
H.Opciones() -> { { clave = "entregar"|"cerca"|"oro"|"mandados", titulo, texto, icono, tono, puede = true|false, porque = "..." }, ... }
   -- en ese orden; barata (se llama al pintar): lo lento se calcula aparte y avisa con el mensaje de abajo
H.Elegida(clave) -> bool          H.Elegir(clave, si)          -- lo elegido se recuerda por personaje
H.Resumen() -> nil (nada elegido) | { estado = "pensando"|"lista"|"nada", titulo = "4 paradas, unos 40 min", texto, peligro = "Ojo: ..."|nil }
H.Empezar() -> true | false, "por qué"
N.Emitir("ALFA_HACER")            -- cambió algo: quien pinta, repinta
H.Oro() -> nil | { titulo, texto, minutos, porHora, ir = fn }  -- «Hacer oro cerca de ti» para la página Oficios y oro
H.Entregar() -> true | false, "por qué"   H.Listas() -> n, zonas, minutos|nil
H.Misiones() -> { listas = { {qid, titulo, texto, minutos, ir} }, faltan = {...} }   -- para la página Misiones
```

Con una casilla sin nada (`puede = false`) la tarjeta sale apagada y dice `porque`. Lo que no marcaste no entra; si tomas una misión en
el camino, no se mete sola.

## Contrato de calma para todos: el peligro

```lua
AlfaRuta.Riesgo(destinos, op) -> nil | { texto = "Tanaris es nivel 42-50 y eres 35.", razon = "nivel"|"bando", indice }
   -- destinos = lista de { mapa = uiMapID, x = 0..100, y = 0..100, npc = id|nil }
AlfaRuta.AvisarRiesgo(destinos, { clave, seguir = fn, otra = fn|nil }) -> true si avisó (una vez por clave)
```
Quien no lo encuentre (`rawget`), sigue sin avisar.
