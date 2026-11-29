# 1.5.0 — paquete 6 (social): Núcleo, La Jauría, Lya, Bienvenida, Hoy y el banco

Build: `ALFA_DIST=dist15-social`. Textos: `textos/<loc>/Alfa_1.5.0-social.json` (68 por idioma; el inglés en cada
`Textos.lua`). Migración: **9** (Lya en 3 niveles). Pruebas nuevas: `prueba_150_social.lua` (17 pasos),
`prueba_150_recarga.lua` (BANCO_RECARGA=2), `prueba_150_idiomas.lua`, `prueba_150_entregas.lua`,
`prueba_150_primerdia.lua`; escena de medida `tools/banco/medir_entregas.lua`.

## Sin el motor: 243 → 0 usos

`tools/sin_polestar.py` contado solo en mis carpetas (Alfa_Nucleo sin Kit ni DatosPropios, Manada, Lya, Bienvenida,
Inicio): Núcleo 36 → 0, Manada 45 → 0, Lya 29 → 0, Bienvenida 34 → 0, Inicio 99 → 0. También se quitaron los
`local A = N.A` que ya no se usaban (51 archivos) y los `rawget(A, "Nav")` que el contador no veía. El total del
proyecto no sube (POLESTAR 2421 al cerrar; ninguna parte SUBE).

Lo propio nuevo (en mis carpetas, para que lo usen los demás):

| Nuevo | Dónde | Reemplaza |
|---|---|---|
| `N.Guia` (Actual, Indice, PasoVivo, Vista, Avance, QuiereMision(q, verbo), Lista, Hay, Texto) | `Alfa_Nucleo/Guia.lua` | `A.Engine.*`, `A.UI.GuideLabel/StepSummary/GoalText`, `A.Guides.List/GuideMatches` |
| `N.VistaPaso(i)` sobre `N.Guia.Vista` (misma memoria de 1 s; se olvida también con `ALFA_GUIA*`) | `Reloj.lua` | `Engine.GetStepView` |
| `N.Reemplazar` propio (`N.Reemplazo`, `N.ReemplazoVisible`); los `SHOW_*` por `N.Desviar`; lo que dibuja el motor, por `AlfaBase.Reemplazar` (puente) | `Nucleo.lua` | `A.Reemplazar` |
| `N.MargenPagina/RehacerPagina/SubirPagina` medidos en la ventana (`N.MedirCuerpoVentana`) | `Nucleo.lua` | `A.Widgets.SHELL/ShellBody/ScrollTo` |
| `N.Mazmorras()`, `N.MazmorraEnemiga(key, lado)`, `N.MAZMORRA_CAPITAL` | `Alfa_Nucleo/Lecturas.lua` | `A.Dungeons.List/EnemyCapital/BestAt/Meta` |
| `N.PorAprender(nivel)` -> n, costo, conocido (lo que Alfa leyó en tu instructor: ahora guarda «ya lo sabes» y el costo) | `Alfa_Inicio/Nivel.lua` | `A.QoL.Spells.NewAt` |
| `N.Bloqueos()`, `N.AnotarBloqueo` (ADDON_ACTION_BLOCKED/FORBIDDEN) | `Errores.lua` | `A.Blocked` |
| `N.LetrasDinero()` (las del juego si el idioma es el suyo; si no, las de cada idioma) | `Nucleo.lua` | — (C75 lo encontró: alemán, francés, ruso y chino salían con «g s c») |
| `Z.ProbarTransporte(tipo, lugar)` (la muestra del aviso de barco/zepelín/tranvía con `K.Anuncio`) | `Zonas.lua` | `A.Nav.alerts.ShowSample` |
| `Z.Niveles`: el rango de siempre; las nuevas de Forever, `AlfaMundo.NivelesZona`; si no, `C_Map.GetMapLevels` | `Zonas.lua` | `A.Maps.GetZoneLevels` |
| `U.HistorialRaros()` (solo lee `AlfaDB.rares.history[reino]`), `U.FUNDADOR` | `Alfa_Manada/Util.lua` | `A.Rares.History/FOUNDER` |
| `AlfaManada.VersionNueva()` (Censo) | `Censo.lua` | `A.Update.Notice` (tarjeta de actualización de Hoy) |
| Pines de La Jauría por `N.Pines.Capa/Visible` | `Mapa/Notas/Guaridas.lua` | `A.Pins.SetLayer/SetLayerVisible` |
| Equipo por `N.Equipo.Rama/EsMejora/LlenaHueco/Activo` | `Inicio/Clase.lua`, `Bienvenida/Pasos.lua` | `A.Gear.*` |
| Instructor más cercano por `AlfaCerca.Lugar` (o `.Texto`) | `Lya/Oficios.lua`, `Inicio/Recordatorios.lua` | `A.Nav.nearby.Find/Go` |
| La flecha por `N.Viaje.Flecha()` / `V.RestablecerFlecha()` | `Bienvenida/Acomodar.lua`, `Pagina.lua` | `A.Nav.arrow`, `Nav.ResetArrowPosition` |
| «Fijar» suelto mientras acomodas: `ui.lockHud` apagado y devuelto al salir (y al entrar si el juego se cerró a la mitad) | `Acomodar.lua` | escribir `A.DragLocked` |
| Lya al caer: la cuenta es solo de Alfa (debilidad por nivel; la flecha y «Vuelve a tu cuerpo» siempre) | `Lya/Muerte.lua` | `A.QoL.GetDeathAdvice/Death/State` |
| La XP de la sesión, solo de `UnitXP` | `Inicio/Sesion.lua` | `A.QoL.XP.GetStats` |
| Bolsas libres y «lo que menos vale» del juego (`R.LoQueMenosVale`) | `Inicio/Recordatorios.lua` | `A.QoL.Space.*` |
| «Dónde entrenar»: los próximos 15 pasos de tu guía (`R.PasosAEntrenar`) o «Buscar cerca» | `Recordatorios.lua` | `Engine.TrainingAdvice` |

**Lo que no tiene reemplazo propio todavía (anotado, no inventado):**
- `src/Alfa_Rutas/Rastreador.lua:70` (paquete 1) pasa `GetStepView` del motor por `N.VistaPaso`; ahora `N.VistaPaso` lee `AlfaGuia`. Mientras el rastreador siga en `A.Engine`, ese atajo mezcla dos motores: hay que quitarlo al pasarlo a `AlfaGuia` (avisado). Las pruebas del rastreador (`prueba_138_cierre`) son del paquete 1.
- `AlfaCerca.Lugar` no se publica en `src/Alfa_Rutas/Cerca.lua` (existe `Ce.Lugar`): falta `G.Lugar = function(t, l) return Ce.Lugar(t, l) end`. Mientras, Lya y Hoy usan `AlfaCerca.Texto` (sin zona aparte).
- `AlfaRuta.VerPasos()` no existe: «Ver pasos» de Hoy abre la página Ruta hasta que el paquete 1 lo ofrezca.
- `AlfaMazmorras.Lista()` no existe: `N.Mazmorras` lee lo que Alfa_Mazmorras guardó (`N.Datos("mazmorras").entradas`, se llena al abrir su página con el diario del motor). Una cuenta nueva sin motor queda sin lista hasta que Mazmorras la ofrezca con la forma `{ key, nombre, zona, min, max, tipo, jefes }`.
- El historial de raros: `U.HistorialRaros` lee la ruta de siempre; si la migración 7 lo muda a otra clave, cambiar solo esa función.
- La entrega a «Shortest Path Forever» (`Nav.SayHandedOff`) se fue con el motor (la flecha propia no la tiene). `Nav.SayGuideHidden` quedó como un aviso propio con `N.FlechaOculta()`.
- Siguen escuchando mensajes del motor que dejarán de llegar solos: `TRAIN_DUE` (Hoy), `RARES_HISTORY`/`RARE_SPOTTED` (Manada), `STEP_*`/`GUIDE_*` (Reloj); no rompen nada sin el motor.
- `AlfaBase.Reemplazar` (línea del coordinador en `Puente.lua`): sin ella, las tarjetas que dibuja el motor (CLASS_TOAST, UPDATE_CARD, LEVEL_TIP, WHILE_HERE, GUIDE_FRAME...) volverían a salir mientras exista.

## Mejoras

- **U7** Lya en tres niveles: «Acompáñame» (`muchos`), «Lo importante» (`importantes`, **nuevo de fábrica**) y «Cuando la llame» (`llamada`: nada por su cuenta, ni lo importante; lo pedido sí; sus avisos salen como avisos). «Acompáñame, a ratos» (`pocos`) sigue en modo Completo (o si ya lo tenías). Migración 9 (`Ce.Migracion150`): quien ya tenía Alfa y nunca eligió queda en `muchos`; lo elegido no se toca; una cuenta nueva empieza en «Lo importante». «Tranquilo» (¿Cuánto ruido?) deja a Lya en «Cuando la llame» (texto nuevo con sus 7 traducciones). `fabrica.py` lo marca: **falta `--aceptar`** (lya.frecuencia muchos → importantes).
- **R11** `N.MigracionDatos(id, n, fn)`, `N.VersionDatos(id)`, `N.CorrerMigracionesDatos(id?)`: por módulo, en `AlfaNucleoDB[id]._v`; en orden, una vez, al entrar (o en el siguiente cuadro si el módulo se registra después); datos vacíos quedan en la última; una que falla se reintenta y a la tercera se salta (`_vf`).
- **R65** el perfil de cada personaje: si este personaje tiene su perfil (guardado con su nombre o elegido) y tus ajustes son otros, al entrar (12 s después, `N.AlLibre`) un aviso «Ponerlo» / «Siempre con este personaje» (este último lo pone solo cada vez, con «Deshacer»); sin perfil suyo pero con perfiles de otros, ofrece «Guardar su perfil» una vez. `Pf.DelPersonaje/Vincular/Difiere/Automatico/OfrecerAlEntrar` (`Perfiles.lua`).
- **U43** Hoy > Buscar cerca: los lugares de la fila se eligen (botón de ajustes al final de la fila: un menú con palomitas, «Como venían»), hasta 8, nunca vacía. Ruta nueva `inicio.cercaRapidos` (de fábrica los 6 de siempre: **ruta nueva en fabrica.json**, sin migración).
- **U58** La Jauría > Tu rastro: «Lo que compartes con la manada» (todo lo que sale de tu juego, por destinatario, incluidos censo, ficha, notas, spots, logros, semana, botín, ¿quién tiene?, lo aprendido, ignorados, el saludo de Lya, salas de mazmorra y el chat de misiones si existen) con «Dejar de compartir todo» (`N.ConDeshacer`). `AlfaManada.LoQueCompartes()`, `AlfaManada.DejarDeCompartir()`. `src/Alfa_Manada/LoQueCompartes.lua`.
- **U59** el asistente (paso La Jauría) dice que el censo y la ficha comparten aunque digas que no (`M.NotaComparte`), y la tarjeta también.
- **U60** «Cómo funciona la Red»: qué es, por dónde va ahora (canal oculto con su nombre, hermandad, entrando o sin vía), el último que salió y el último que llegó (hace cuánto y por dónde) y cuántos en la sesión (`R.diag.ultimoEn`, `recibidoEn`, `recibidoPor`).
- **O51** `N.AlVerUnidad(clave, fn, op)` (`Alfa_Nucleo/Unidades.lua`): un solo oído de NAME_PLATE_UNIT_ADDED / UPDATE_MOUSEOVER_UNIT / PLAYER_TARGET_CHANGED; la unidad llega revisada (nunca secreta) con su GUID leído una vez. Migrados: Manada `Cerca.lua`, `Guaridas.lua`, Núcleo `Aprende.lua`. **Para otros paquetes:** `Combate/MarcaMision.lua`, `Mazmorras/Cronometro.lua`, `Mundo/Peligros.lua` siguen con sus propios oyentes.
- **O66** `N.Pesado(clave, evento, unidades, fn, activo)` (`Eventos.lua`): el evento se registra solo mientras `activo()`; se revisa con ajustes, grupo, zona y al entrar. Lya `Dia.lua` (UNIT_LEVEL solo en grupo y con «aullar por tu grupo»).
- **O68** los cuadros de Lya los pasa un AnimationGroup que se repite (OnLoop), sin despertar el reloj; si el juego no lo corre (el banco), el `N.Ticker` de siempre. `UI.ComoAnda()`.
- **O69** `firmaPaso` de Hoy sin tablas: una versión que sube solo si cambió algo (2000 firmas: < 30 KB de basura).
- **O70** `alertas()` de Hoy se arma solo si cambió su firma de entrada (valores sueltos); `P.alertasArmadas`, `P.OlvidarAlertas()`.
- **O72 no se hizo**: pasar Escritorio (≈200 KB, 8 archivos) y el Asistente a un paquete a pedido pide exportar el `M` de Bienvenida, cargarlo antes de su página de ajustes, al entrar si tienes dos pantallas armadas, desde `/alfa pantallas`, el asistente de la primera vez y el resumen; y que `prueba.py` y ~15 escenas lo carguen. Con el árbol a medio cambiar por los demás paquetes era más riesgo que mejora: queda para la 1.5.1 con ese plan.
- **C72** `tools/banco/referencia/entregas.json`: 24 entregas (Villanorte, Valle de los Retos, Narache, Cañada Umbría, Crestanevada, Camposanto) con quien da, quien recibe, dónde (mundo) y el viaje (`N.Viaje.Estimar`), todas «por confirmar en el juego». Se miden con `medir_entregas.lua`; `prueba_150_entregas.lua` falla si cambia quién da/recibe, si quien recibe se movió más de 5 yd o si el viaje cambia más de 25 % (y 10 s). (En el banco `AlfaDatos.Lugares` no proyecta a mapas: el lugar va en coordenadas del mundo.)
- **C73** `BANCO_RECARGA=n` (`tools/banco/run.py`): n vueltas en procesos de Lua nuevos con lo guardado de la anterior (PLAYER_LOGOUT antes de escribir); la escena lee `BANCO_FASE_RECARGA` y `BANCO_VUELTAS`. Una escena lo pide en su cabecera con `-- banco: BANCO_RECARGA=2` (`prueba.entorno_de`: vale para `prueba.py`, `escena.py` y `falla_antes.py`).
- **C74** `BANCO_SECRETOS=azar` (`api.lua`, semilla `BANCO_SEMILLA`, de fábrica 150): `SECRETOS_PRENDER` responde en secreto al azar. `prueba_140_dia` los prende todo el día así; `prueba.py` la corre dos veces (normal y al azar).
- **C75** `prueba_150_idiomas.lua`: miles y decimales, `N.Duracion` con los textos de cada idioma (huecos iguales), la regla de plurales (francés, ruso) y el dinero en letras en los 9 idiomas. Encontró y arregló las letras del dinero.
- **U73** `prueba_150_primerdia.lua`: 10 minutos de un personaje nuevo (misiones, botín, dos niveles, otra zona) con los momentos de verdad: tope de 12 cosas encima (hoy salen 7: 4 avisos, 2 anuncios de nivel y 1 de Lya importante) y Lya nunca platica sola.

## Banco (mis archivos)

- `comun.lua`: `GUIA_FALSA(o)` (el motor de guías propio simulado para el puente 1.5.0) y `CON(t, campos, fn)` / `CON_NADA`.
- Puentes 1.5.0 en pruebas viejas (simulan lo propio en vez del motor): `prueba_127_manada`, `128_manada`, `130_manada`, `131_manada`, `insignias` (N.Pines y el historial guardado), `128_lya` (AlfaCerca.Lugar), `129_inicio` (AlfaGuia.Lista y AlfaMazmorras.Lista), `129_lya` (el consejo propio al caer, reescrito), `137_anuncios`, `140_anuncios`, `139_bandos` (Z.Niveles / AlfaMundo.NivelesZona), `137_hoy`, `137_cierre`, `139_calidad` (#19 con AlfaGuia), `140_ventana` (portada), `137_nivel` (N.PorAprender).

## Para quien junta / revisar en el juego

- `fabrica.py --aceptar` (lya.frecuencia → importantes; ruta nueva inicio.cercaRapidos) y `textos.py generar`.
- Ver en el juego: el menú de lugares de Hoy (que quepa la fila con el botón), las dos tarjetas de La Jauría (texto largo), «Cuando la llame» (que Lya calle de verdad y conteste al clic), el aviso del perfil por personaje al entrar con otro personaje, la animación de Lya (AnimationGroup: que no se congele al ocultarla y mostrarla), el aviso de Lya al caer sin el motor.
- `prueba_140_dia` con `BANCO_SECRETOS=azar` puede encontrar fallas de otros módulos: es su trabajo.
