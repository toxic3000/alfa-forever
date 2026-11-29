# 1.4.8 — paquete C: Mundo, Recolección, Pesca y Comercio

Build: `ALFA_DIST=dist8-c`. Textos: `textos/<loc>/Alfa_1.4.8-c.json`. Pruebas nuevas: `tools/banco/prueba_148_c_pesca.lua`, `prueba_148_c_comercio.lua`, `prueba_148_c_mundo.lua` (las tres fallan con HEAD: `tools/falla_antes.py`).

## Migración

`python -I tools/migrar.py Alfa_Mundo Alfa_Recoleccion Alfa_Pesca Alfa_Comercio`: 246 cambios automáticos; a mano los 12 «NO SE PUDO» y lo que salió después (alias `C`/`T` con otro uso en el archivo, `compat()` de RecetasZona, `A.Widgets` de Marcas, `A.RegisterEvent` de Pesca/Compat.lua).

| Módulo | Antes | Después | Compatibilidad | Interfaz | Núcleo |
|---|---:|---:|---|---|---|
| Alfa_Mundo | 475 | 239 | 151 → 0 | 91 → 6 | 21 → 21 |
| Alfa_Recoleccion | 160 | 54 | 85 → 0 | 20 → 0 | 4 → 3 |
| Alfa_Pesca | 52 | 18 | 22 → 0 | 7 → 0 | 5 → 0 |
| Alfa_Comercio | 103 | 34 | 64 → 0 | 5 → 0 | 0 |

Nada sube (Datos, Navegación, Mapas, Motor de guías, Comodidades y Equipo quedan igual en los cuatro).

A mano, con forma (no solo nombre):
- `A.Theme.Color` con `pcall` → `K.Color` (Descubrir, Entradas, Trayecto); `T.OnChanged` → `K.AlCambiarEstilo` (Descubrir, Entradas, Trayecto).
- Marcas.lua: los nombres y niveles de zona del mapa de Alfa ya no usan `A.Widgets.Text/Color`: `K.Letra(fs, "label"|"number")` + `K.Contorno` y el color con `K.Color`, repintado con `K.AlCambiarEstilo` (misma letra y colores que antes).
- Ventana.lua `V.AlMapaDelJuego`: `Cl.PuedeAbrirMapa`, `Cl.PosicionEnMapa`, `Cl.AbrirMapa`.
- Recoleccion/Nodos.lua: `R.PosicionJugador` (`Cl.PosicionEnMapa/MapaAMundo/ZonaUnidad/MundoAMapa`), `R.Limites`, `R.EnInstancia`, íconos (`Cl.IconoObjeto/IconoHechizo`), habilidad (`Cl.RangoOficio`), nombre de oficio (`Cl.NombreOficio`).
- Pesca/Compat.lua: `M.Pesado/M.Dormir` con `N.Evento/N.QuitarEvento`.

**Queda (sin equivalente propio, no se inventó):** `A.UI.ZoneArt` (`FullOverlays`, `EachOverlayTile`) en `Mundo/Descubrir.lua` (2) y `Mundo/Lienzo.lua` (1): las piezas del mapa por descubrir; va al Kit o a la 1.4.9 con los mapas propios. `A.Debug` (Trayecto, Lienzo, Capas) es núcleo del motor sin pareja en `N`.

**Pruebas viejas tocadas** (fingían `A.Compat.X` y los módulos ya leen `N.Cliente`): se finge también la pareja de `N.Cliente` y se devuelve al final (comentario «puente 1.4.8»): `prueba_121`, `prueba_129_lya`, `prueba_137c_mundo`, `prueba_139_oficios`, `prueba_139_modulos`, `prueba_139_revision`, `prueba_140_dia`, `prueba_140_diario`, `prueba_140_oficios`, `prueba_141_materiales`, `prueba_142_economia`, `prueba_143_comercio`, `prueba_147_recoleccion`. `prueba_137_oficios` paso 6 dispara `PLAYER_REGEN_ENABLED` (O45). Los demás paquetes que migren algo que estas pruebas fingen necesitan lo mismo.

## Mejoras

- **R30** (Pesca.lua `M.DevolverSobras`): al entrar, sin modo que vuelva, sin pescar y sin respaldo, si la interacción quedó en 3/2/60 (la señal de un cierre de golpe pescando) vuelve a la de fábrica del juego y, solo entonces, la música, el ambiente y las mascotas que quedaron mudos; un aviso lo dice. En combate espera (`N.FueraDeCombate("pesca.sobras")`). Sin la señal no escribe nada (prueba_140_control sigue en verde: ningún sonido escrito al entrar).
- **C57** (Precios.lua): `MERCHANT_UPDATE` vuelve a leer el comerciante (con `N.UnaSiNo`, solo con el comerciante abierto).
- **O45** (Precios.lua): `M.PRESUPUESTO_MS = 3` (sin reloj, 150 pasos); en combate el motor de tareas se apaga (`Hide`) y lo prende `PLAYER_REGEN_ENABLED`. `M.UsarReloj(fn)` para las pruebas.
- **U52**: `ic-capas` (tools/iconos.py `i_capas`: la capa de arriba llena y dos debajo), `motor/Alfa/Media/UI/ic-capas.tga` y su línea en `motor/BASE.json` (dibujado solo ese ícono, como `interfaz.py`, sin regenerar los demás). Lo usan el botón del mapa de Alfa, el del mapa del juego (MapaJuego.lua), el panel y la tarjeta de la página. `tools/texturas.py` en verde.
- **U53** (Editor.lua): palomita `ic-exito` sobre el color elegido (oscura sobre colores claros, clara sobre los oscuros) y su nombre junto a «Color».
- **O58** (Ventana.lua `pintarBotones`): compara los cinco valores sueltos; ya no arma un texto con `format` cada medio segundo.
- **U32**: subtítulo de Comercio «Lo que más oro te deja: vender, subastar o transformar.» (55 letras), con `renombrar_texto.py`; inglés y los 7 idiomas acortados a mano en `textos/<loc>/Alfa_Comercio.json`.
- **U26**: «Guíame» de Pesca (Ventana.lua) y de la lista de Comercio (Lista.lua) → «Te llevo en cuanto termine la pelea.» y guían al terminar; «Tomar todo» del buzón y «Preparar la carta» de Envíos → «Lo hago en cuanto termine la pelea.» y lo hacen al terminar si el buzón sigue abierto (en «Enviar»). No son «abrir», por eso el texto no es «Lo abro…».
- **U31**: «Los datos del mundo (Codex) no están…» (Pesca/Guia.lua) sin «Codex», en los 8 idiomas. `revisar.py` ya no avisa nada de mis carpetas (ni texto técnico ni sin botón: U75 sin casos).

## Revisar en el juego

- Pesca: cerrar el juego de golpe pescando (o poner a mano SoftTargetInteract 3, arco 2, alcance 60) y entrar: el aviso y los clics/sonido de vuelta.
- Mapa de Alfa: el ícono nuevo de capas (cabecera, mapa del juego, panel); los nombres de zona se ven igual que antes (letra, contorno, color de niveles) y cambian con el estilo.
- Ficha de un marcador: palomita y nombre del color, sobre el blanco y el oro se lee.
- Comerciante con objetos que tardan en cargar: los precios se aprenden sin cerrar.
- Escanear la subasta en un equipo modesto: menos tirón; entrar en combate a mitad: sigue al terminar.
