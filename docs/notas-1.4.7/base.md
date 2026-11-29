# 1.4.7 — la base propia de Alfa (coordinador)

Lo que hizo el coordinador antes de los seis paquetes, y lo que cada paquete tiene que saber.

## Qué hay

- `motor/Alfa/Base/` (archivos nuevos de Alfa, `null` en `motor/BASE.json`): `Base.xml` carga `Base.lua`, `Eventos.lua`, `Mensajes.lua`, `Ajustes.lua`, `Ciclo.lua`, `Comandos.lua`, `Tiempos.lua`, `Paginas.lua`, `Ganchos.lua`, `Varios.lua`. Global **`AlfaBase` (B)**.
- `tools/build.py` (`ajustar_toc`) pone `Base\Base.xml` en `Alfa.toc` **antes** de `Core\Core.xml`.
- `motor/Alfa/Base/Puente.lua`: carga justo después de `Core/Init.lua` (la línea `..\Base\Puente.lua` del parche de `Core.xml` en `tools/parches.py`, el de `Reemplazos.lua`). El motor corre **encima** de la base: un bus, un registro de ajustes, un `/alfa`.
- `src/Alfa_Nucleo/Nucleo.lua` copia en N cada nombre de `AlfaBase.API` (`N.Evento = B.Evento`, ...) y deja `N.Base = B`. Todo `src/Alfa_Nucleo/*` (Kit incluido) ya usa `N.*` para eventos, mensajes, ajustes, comandos, tiempos y escribir.

## La API (firmas exactas)

| Archivo | En N (y en B) | Igual que el motor |
|---|---|---|
| `Base.lua` | `N.Protegido(fn) -> fn` (nil -> nil), `N.LlamarProtegido(fn, ...)` | `ns.Safe`, `ns.SafeCall` |
| | solo B: `B.Error(err)`, `B.AnotarSinAvisar(err)`, `B.AlAnotar(fn)`, `B.version`, `B.medidas` (`start`, `last`, `login`; lo que da `ns.loadClock`) | `NoteError` + manejador del juego, el mismo mensaje máx. 1 vez cada 30 s (lo que no se avisa va a `N.AnotarError`) |
| `Eventos.lua` | `N.Evento(ev, fn) -> bool`, `N.QuitarEvento(ev, fn) -> bool` | `ns.RegisterEvent/UnregisterEvent`: `fn(ev, ...)`, sin duplicados, `false` si el cliente no conoce el evento, quitar durante el reparto solo marca |
| `Mensajes.lua` | `N.Escuchar(msg, fn) -> h`, `N.Soltar(h)`, `N.Emitir(msg, ...)`, `N.Desviar(msg, fn)`, `N.PonerPuerta(fn)` | `ns.On/Off/Fire`; `ns.DesviosDeMensajes` es `B.Desvios`; la puerta solo con `SHOW_*`/`TOGGLE_*` (nunca `SHOW_WELCOME`) |
| `Ajustes.lua` | `N.Fabrica(seccion, t)`, `N.Ajuste(ruta)`, `N.AjusteDeFabrica(ruta)`, `N.PonerAjuste(ruta, valor)`, `N.RestablecerAjustes(seccion)`, `N.BaseAjustes() -> AlfaDB` | `RegisterDefaults/Get/GetDefault/Set/ResetSettings/DB`. Lo igual a fábrica se borra; `SETTING_CHANGED(ruta, valor de ahora)`; restablecer: `SETTING_CHANGED(seccion or "", nil)`; tablas de solo lectura |
| | solo B: `B.AntesDePoner(fn)`: `fn(ruta, valor, como)` con `como = "poner"` o `"restablecer"` (ruta = sección o nil). `return true, r` = lo hizo fn y la llamada devuelve r. `B.Fabricas()` (todo lo de fábrica) | el deshacer y «Restablecer todo» de `Options.lua` viven aquí |
| `Ciclo.lua` | `N.AlCargar(fn)`, `N.AlConectar(fn)`, `N.Conectado()`, `N.CuentaNueva()`, `N.PersonajeNuevo()` | `OnInit/OnLogin/IsLoggedIn/IsNewAccount/IsNewCharacter`; lo que llega tarde corre al momento. No confundir con `N.AlEntrar` (Entrada.lua) |
| `Comandos.lua` | `N.Comando(nombre, fn, ayuda, callado)`, `N.CorrerComando(texto)`, `N.ListaDeComandos() -> { {nombre, ayuda} }` | `RegisterCommand/RunCommand`; `/alfa` solo -> `TOGGLE_FRAME` (Options.lua lo cambia por su gancho a abrir/cerrar la ventana); `help`; uno no callado muestra a Alfa oculto; sin registro con la interfaz de mando; `/rl` |
| | solo B: `B.AntesDeComando(fn)`: `fn(nombre, resto, texto)`, nombre en minúsculas (`""` con `/alfa` solo). `return true` = atendido; `return function` = se llama al terminar. El último registrado corre primero. `B.LeerMando()`, `B.PonerBarra(conMando)` | los envoltorios de `Comandos.lua`, `Entrada.lua` y `Options.lua` pasaron a ganchos |
| `Tiempos.lua` | `N.Despues(seg, fn)`, `N.Temporizador(seg, fn) -> t` | `After/NewTimer` (protegidos). `ns.NewTicker` -> `B.Repetidor(seg, fn, n)`, pero en módulos usa `N.Cada/N.Ticker` |
| `Paginas.lua` | `N.Pagina(spec) -> ok, err` | `RegisterOptions` con las mismas validaciones y mensajes; `B.AlRegistrarPagina(fn)`, `B.Paginas()` (lo que lee `W.OptionsRegistry`) |
| `Ganchos.lua` | `N.LineasObjeto(dueno, fn(globo, enlace, id))`, `N.LineasUnidad(dueno, fn(globo, unidad))`, `N.LineasObjetoMundo(dueno, fn(globo, id, nombre))`, `N.ClicObjeto(dueno, fn(enlace, id))`, `N.AgregarLinea(globo, izq, der, r, g, b, rd, gd, bd)` | `ns.Hooks.ItemLines/UnitLines/ObjectLines/ItemClick/AddLine` (`ns.Hooks` ES la tabla de la base; `Core/Hooks.lua` ya no se usa) |
| `Varios.lua` | `N.Escribir(...)`, `N.Sonido(sonido, canal, flecha)` (número: PlaySound; texto: PlaySoundFile), `N.Comillas(nombre)`, `N.NombreReputacion(n)`, `N.NombreCalidad(q)`, `N.DISCORD`, `N.Oculto()`, `N.Ocultar(si)`, `N.OcultoConFlecha()`, `N.OcultarConFlecha(si)` | `Print`, `PlaySound/PlaySoundFile`, `Quoted`, `StandingName`, `QualityName`, `DiscordURL`, `Hidden/SetHidden/HideKeepsArrow/SetHideKeepsArrow`. En la 1.4.7 lo oculto sigue siendo del motor (el puente pone `B.LeerOculto` y compañía) |

`N.Get(id, clave)` y `N.Set(id, clave, valor)` (los de cada módulo) siguen como antes, ahora sobre `N.Ajuste/N.PonerAjuste`.

## Para los seis paquetes

1. `python -I tools/migrar.py Alfa_Rutas` (o tus carpetas; `--ver` primero para ver). Cambia solo en código, sigue los alias (`local A = N.A`, `M.A`, `Alfa`, `local H = A.Hooks`), la guarda `A and A.Get` queda `N.Ajuste`, y quita la línea del alias si ya no se usa. Al final dice **NO SE PUDO** con `archivo:línea`: eso va a mano.
2. La tabla de nombres (`MAPA` de `tools/migrar.py`): `On→Escuchar`, `Off→Soltar`, `Fire→Emitir`, `RegisterEvent→Evento`, `UnregisterEvent→QuitarEvento`, `Get→Ajuste`, `Set→PonerAjuste`, `GetDefault→AjusteDeFabrica`, `RegisterDefaults→Fabrica`, `ResetSettings→RestablecerAjustes`, `DB→BaseAjustes`, `IsNewAccount→CuentaNueva`, `IsNewCharacter→PersonajeNuevo`, `OnInit→AlCargar`, `OnLogin→AlConectar`, `IsLoggedIn→Conectado`, `After→Despues`, `NewTimer→Temporizador`, `Safe→Protegido`, `SafeCall→LlamarProtegido`, `RegisterCommand→Comando`, `RunCommand→CorrerComando`, `Print→Escribir`, `RegisterOptions→Pagina`, `Hidden→Oculto`, `SetHidden→Ocultar`, `HideKeepsArrow→OcultoConFlecha`, `SetHideKeepsArrow→OcultarConFlecha`, `PlaySound/PlaySoundFile→Sonido`, `Quoted→Comillas`, `StandingName→NombreReputacion`, `QualityName→NombreCalidad`, `DiscordURL→DISCORD`; `Hooks.ItemLines→LineasObjeto`, `UnitLines→LineasUnidad`, `ObjectLines→LineasObjetoMundo`, `ItemClick→ClicObjeto`, `AddLine→AgregarLinea`.
3. A mano (no tienen la misma firma): `A.NewTicker` → `N.Ticker(clave, seg, fn)` o `N.Cada`; `A.Puerta = fn` → `N.PonerPuerta(fn)`; `A.DesviosDeMensajes.X = fn` → `N.Desviar("X", fn)`; `A.loadClock` → `AlfaBase.medidas`; `A.NoteError` → `AlfaBase.AnotarSinAvisar` o `N.AnotarError`. **Lo que se escribe en el motor** (`A.Print = ...`, `A.RunCommand = function`, envolver `A.Set`) ya no sirve: los módulos llaman a `N.*` directo. Usa `N.Base.AntesDeComando` o `N.Base.AntesDePoner`.
4. Paquete F (`motor/`): `python -I tools/migrar.py --motor motor/Alfa/Rares/Toast.lua` cambia `ns.X → B.X` y agrega `local B = AlfaBase`. Los 16 archivos que reescriben uno de Polestar y `Options.lua` usan `Base` (ya es local en `Options.lua`: `local Base = AlfaBase`).
5. Las pruebas que envuelven `A.Fire/A.Set/A.Print` para contar respuestas tienen que envolver también `N.Emitir/N.PonerAjuste/N.Escribir` (como `prueba_139_calidad.lua`). En el banco un `Alfa.Hidden = function() return false end` sigue mandando (B lo lee por el puente).
6. **Trinquete:** `tools/sin_polestar.json` (aceptado por el coordinador al cerrar su parte). `tools/prueba.py` falla con «POLESTAR SUBE» si una parte sube. Cuando tu parte baje sale «POLESTAR BAJA»: acéptalo solo al final, con todo junto (`python -I tools/sin_polestar.py --aceptar`), para no pisar el json de otro paquete.
7. **Fábrica:** `prueba_147_fabrica.lua` + `tools/fabrica.py` comparan cada valor de fábrica con `tools/banco/referencia/fabrica.json` (925 rutas, las de la 1.4.6). Si al rehacer algo una ruta falta o cambia, falla. A propósito: `python -I tools/fabrica.py --aceptar` y, si quien ya jugaba debe quedarse como estaba, una migración (la siguiente libre es la 6).
8. `AlfaDatos` (src/Alfa_Nucleo/DatosPropios.lua) tiene ya `AD.Pnj`, `AD.ObjetoMundo`, `AD.Cada`, `AD.ConRol`, `AD.Siguientes`, `AD.Lado`, `AD.Elegible`, `AD.NivelGris`, `AD.ObjetivosDeObjeto`, `AD.ObjetivosDePnj`, `AD.MasCerca`, `AD.MejorFuente`, `AD.Mazmorra`, `AD.Nombre`. Lo aprendido entra por un solo gancho que llena el paquete E: **`AD.DeLoAprendido(tipo, id, campo)`** (`campo = "nombre"` para `AD.Nombre`, `"jefes"` para `AD.Mazmorra`). `AD.Mazmorra` da nil hasta que haya jefes (de lo aprendido o del paquete de datos). `AD.ConRol` sabe `"da"`, `"recibe"` y `"vende"`; otros roles (instructor, posadero) llegan con lo aprendido.
9. `src/Alfa_Nucleo/Aprende.lua` y `src/Alfa_Manada/Aprende.lua` existen (vacíos, solo cabecera) y ya están en sus `.toc` (Nucleo: después de `DatosPropios.lua`; Manada: al final). Nadie más toca `.toc` en esta versión.

## Banco

- `mock.lua`: `BANCO_EVENTOS_DESCONOCIDOS = { NOMBRE = true }` hace que `RegisterEvent` truene como el juego con un evento que no existe; `PERFIL_CLAVE` mira dentro de `N.Protegido` igual que de `ns.Safe`.
- `api.lua` (perfil): vuelve a envolver `ns.RegisterEvent` si el puente lo cambió. Lo que los módulos registran con `N.Evento` directo no sale por módulo en `tools/perfil.py` (sale en el marco de la base).
- `prueba_147_base.lua` (falla con HEAD: `tools/falla_antes.py`), `prueba_147_fabrica.lua`.
- `tools/humo.py` carga `dist/Alfa/Base` antes de los módulos y conecta su motor simulado a la base (como el puente).

## Lo que queda (no es de esta parte)

- En `src/Alfa_Nucleo` siguen, a propósito: `A.UI`, `A.Theme`, `A.Widgets`, `A.Gamepad`, `A.DragLocked`, `A.CloseOnEscape`, `A.GamepadUI`, `A.UIParent` (interfaz y capa oculta: 1.4.8), `A.Reemplazar` (las ventanas del motor) y `A.Engine/A.Nav/A.Maps/A.Codex/A.Compat` (1.4.8-1.5.0).
- Lo oculto (`N.Oculto`) todavía lee el del motor; en la 1.4.8 será propio (`AlfaCapa`).
- `Core/Init.lua` sigue cargando: sus propios oyentes (su ADDON_LOADED, PLAYER_LOGIN, las acciones bloqueadas) quedan en su marco; el puente se los devuelve cuando los quita. Sus colas de carga quedan vacías.
