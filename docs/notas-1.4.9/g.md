# 1.4.9 — paquete G (Núcleo, Kit, datos propios, herramientas y banco)

Build propio: `ALFA_DIST=dist9-g`. Textos: `textos/<loc>/Alfa_1.4.9-g.json` (18 claves; inglés en `src/Alfa_Nucleo/Textos.lua`).
Pruebas nuevas: `tools/banco/prueba_149_g.lua` (19 pasos), `tools/banco/prueba_149_cuentas.lua` (6 cuentas viejas x 2 fases, vía `prueba.py`), `tools/prueba_datos.py` (41 casos, línea **DATOS.PY** de `prueba.py`). **Fallan con HEAD**: `prueba_149_g` (los 17 pasos de mejoras, `tools/falla_antes.py`), `prueba_datos.py` con el `datos.py` de HEAD (KeyError `pnj_fiesta`); `prueba_149_cuentas` falla con HEAD en R8 (no hay `AlfaRespaldosDB`).

## Migración
`migrar.py --ver Alfa_Nucleo`: 0 cambios automáticos. `sin_polestar` de Alfa_Nucleo: **105 → 102** (Zonas.lua: el color de los niveles es propio, `N.ColorNiveles`). Lo que queda sin pareja: `A.Maps.GetZoneLevels` (Zonas.lua, solo para lo que `Z.NIVELES` no trae: las 3 zonas nuevas de Forever), `A.Nav.alerts` (muestra del barco en `Zonas.Probar`), `Nav.nearby` (Momentos.lua, tras `AlfaCerca`), `A.Theme.Retoque/Refresh` (Kit/Bando.lua), `A.Gamepad` (Kit/Basicos.lua). Navegación, mapas y raros: no hay más usos en el Núcleo que estos.

## Mejoras hechas
| Id | Qué | Dónde |
|---|---|---|
| O8 | Prueba de `N.AlDiario` (ráfaga de 40 = 1 aviso, sin cambio = 0, error no corta, misma clave reemplaza, quitar, secretos). Además (pedido del coordinador) la firma incluye qué objetivos están **terminados** (`finished`, sin leer secretos): un cambio que no mueve el número ya se ve. `C.IsComplete` con `pcall` | `Diario.lua` |
| O7 | Las lecturas compartidas de la guía (`N.Compartido`, `N.VistaPaso`) se olvidan por `N.AlDiario` (el primero en enterarse, `N.Reloj.AlDiario`) en vez de cada `QUEST_LOG_UPDATE`/`UNIT_QUEST_LOG_CHANGED`; aceptar, entregar, quitar, bolsas y subir de nivel siguen olvidando al momento. `N.Reloj.OlvidosPorDiario()` | `Reloj.lua`, `Diario.lua` |
| O12 | `N.Tarea` (`Abrir/Sigue/Cerrar/Queda/Medidas`, `TOPE = 8` ms por cuadro entre todos, la mitad en modo ligero; un cuadro = un `GetTime`). Siempre avanza al menos una cosa. Lo usan los índices de AlfaDatos, lo que espera a la pelea (`N.FueraDeCombate`) y `/alfa mapas` | `Reloj.lua`, `DatosPropios.lua`, `Nucleo.lua`, `Mapas.lua` |
| C63 | `N.Plural(n, uno, varios, idioma)` con reglas por idioma: francés 0 y 1 singular; ruso 3 formas (`varios` puede traer `pocos||muchos`; con una sola, vale para las dos); `N.FormaPlural(n, idioma)`. `tools/textos.py` acepta las formas con `||` si cada una tiene los huecos del español | `Nucleo.lua`, `tools/textos.py` |
| C64 | `N.NivelMaximo()` (juego, `MAX_PLAYER_LEVEL`, 60; secreto = 60) y `N.NivelTope(nivel)`. Zonas.lua ya no usa 60 fijo | `Nucleo.lua`, `Zonas.lua` |
| O17 | La caché de líneas de AlfaDatos guarda **posiciones** (bloque·2²⁴ + byte), no copias; la línea se saca del bloque al pedirla. Caché fija: un anillo de 3000 por tipo (se va la más vieja; antes se vaciaba entera). `AD.CacheLineas(tipo)` | `DatosPropios.lua` |
| R19/C19 | `pnj_fiesta` / `obj_fiesta`: PNJ y objetos del mundo cuyos puntos salen **solo** en una fiesta (`game_event_creature/gameobject` con `holiday` > 0; solo el número de la fiesta). 153 PNJ y 301 objetos. `AD.Fiesta(ref)`, `AD.EsDeFiesta(ref)` (ref < 0 = objeto). Al juntar, la fiesta viene de la base que dio los lugares. **Esquema del paquete 3** (`AD.ESQUEMA`, `datos.ESQUEMA`) | `tools/datos.py`, `DatosPropios.lua`, `src/Alfa_Datos` |
| C20 | `grupos()` parte (2 semillas, 8 vueltas, sin azar) los grupos de radio > 2·RADIO hasta que quepan; histograma de radios en el resumen y en `docs/notas-1.4.6/datos.md` (hoy ninguno pasa de 120 yd) | `tools/datos.py` |
| R73 | Resumen comparable entre corridas en `tools/datos_resumen.json` (cuentas, lugares, tamaño de cada archivo, radios): avisa `AVISO RESUMEN` caídas > 2 % y crecimientos > 20 %, lo nuevo y lo que ya no está | `tools/datos.py` |
| C69 | `tools/prueba_datos.py`: bases de juguete en SQLite en memoria; quién da/recibe, R15, C15, C16, C17, R19, juntar, C20, R73 y escribir el paquete en una carpeta temporal. En `prueba.py` (DATOS.PY) | `tools/prueba_datos.py`, `tools/prueba.py` |
| C11 | `/alfa mapas`: revisa hasta `Mp.TOPE` (3000) y sigue mientras aparezcan mapas, hasta `Mp.HUECOS` (1500) ids seguidos sin mapa, tope `Mp.TOPE_MAX` 20000 (`Mp.Hasta(t)`); el avance ya empezado dice al menos 1 % | `Mapas.lua` |
| C12 | Una fila de la rejilla se corta a la mitad si se acaba el tiempo (`t.enFila`: columna y lo que va) y sigue en el cuadro siguiente, también tras un /reload (se valida su forma). `Mp.Fila(cont, j, f, queda)` | `Mapas.lua` |
| C71 | Escena de mapas raros en `prueba_149_g`: mazmorra (tipo 4) que sube a su zona, padres en ciclo (da 0, sin colgarse), bordes x = 1 / y = 1, fuera = 0, filas a pedazos = filas de una vez | `tools/banco/prueba_149_g.lua` |
| C6 | AD.Mision de una misión que las bases traen sin «quién la da»: lo aprendido llena `inicio` (o `conObjeto`) y `fin`, en una copia (`r.aprendido`); tomada sin hablar con nadie, se guarda dónde estabas (`m.l` → `lugarInicio`) solo si las bases no saben quién la da (`Ap.ConQuienDa`) | `Aprende.lua` |
| C7 | Al hablar con un PNJ (`GOSSIP_SHOW`, `QUEST_GREETING`, comerciante, instructor...): si las bases lo ponen en otro lado (más allá de su radio + `Ap.LEJOS` 40 yd) se aprende su lugar (`cor = 1`) y `AD.Mundo` lo suma a los de las bases (copia); si aciertan, no se guarda nada. `Ap.AlHablar`, `Ap.BasesAciertan` | `Aprende.lua` |
| R8 | Respaldos en su SavedVariables propio **`AlfaRespaldosDB`** (`## SavedVariables` de `Alfa_Nucleo.toc`); los de `AlfaNucleoDB.respaldos` se mudan solos (queda `{ movido = 1 }`). Copia de lo valioso de `N.Datos` al salir (si cambió): `candado, movibles, inicio, pesca, lya, bienvenida, manada, kit` (≤ 20 000 valores por parte); `N.Valioso(id)` para sumar otras | `Respaldos.lua`, `.toc` |
| R9 | Huella de `AlfaNucleoDB` al salir (valores por parte). Al cargar Alfa_Nucleo, si llega con menos del 5 % de lo que decía la huella (y la huella pasaba de 40): `N.DatosDanados()`, mensaje `ALFA_DATOS_DANADOS`, aviso con «Restaurar» (`N.RestaurarDatos()`: solo las partes vacías) a los 3 s de entrar; mientras, no se respalda ni se pisa la huella | `Respaldos.lua` |
| O18 | El respaldo semanal solo si los ajustes cambiaron desde el último (su firma, `N.FirmaTabla`, sin importar el orden); el manual y el de antes de una migración, siempre (de ese sale «Volver como estaban», `prueba_144_nucman`). Todos guardan solo lo que difiere de fábrica (`N.SinFabrica`) | `Respaldos.lua` |
| U14 | La tecla ocupada dice quién la usa: «Ya la usa «Saltar»: clic otra vez» (22 letras y «…»), «Ya la usa el mando...». `K.TextoTeclaOcupada(quien)` | `Kit/Basicos.lua` |
| U19 | Clic derecho en un `K.Interruptor` con clave = su valor de fábrica, con «Deshacer» (`N.ConDeshacer`); nunca en combate. `K.InterruptorDeFabrica(s)` | `Kit/Basicos.lua` |
| U23 | `K.BotonIcono`: zona de clic de al menos `K.ZONA_CLIC` (24 px) por lado (`SetHitRectInsets` hacia afuera), rehecha en `OnSizeChanged`. `K.ZonaClic(b)` | `Kit/Basicos.lua` |
| U28 | Clic derecho en un aviso: menú con «Callar los avisos de «Módulo»» (con «Deshacer»; queda en Ajustes > Estilo y sonido, `nucleo.avisos.<firma>`) y «Cerrar». Los de errores no se callan desde ahí; nunca en combate. `K.MenuAviso`, `K.CallarFirma`, `K.NombreFirma` | `Kit/Ventanas.lua` |
| U36 | Palabras parecidas en un solo sentido (`N.PARECIDAS`, `N.Parecidas(t)` → `N.Ventana.SINONIMOS`): plata/cobre/vender → Comercio, anzuelo → Pesca, desollar/minerales/menas → Recolección, dps/jefe/clan/xp/grifo/molesta... | `Seguro.lua` |
| R74 | `tools/publicar.py`: **de fábrica un ENSAYO** (no corre nada, no sube nada); `--local` corre build/pruebas/empaquetar/instalador; `--instalar`, `--probado`; subir pide `--subir` y anunciar `--anunciar` a propósito, y **para una versión de antes de la 1.5.0 se niega** salvo `--antes-de-1.5.0` (pedido de Toxic). Se detiene en CurseForge (`--curseforge-listo`). Nunca `git add -A`: con archivos nuevos sin agregar se detiene. Estado en `paquetes/publicar-<versión>.json` | `tools/publicar.py` |
| R75 | `tools/fixture_wtf.py`: de `respaldos/WTF-*.zip`, una cuenta por número de migración (sin número, 1–5), leída con un lector propio del formato de SavedVariables, **sin nombres ni textos** (todo texto que no es un nombre de Alfa se cambia por uno inventado y estable; tu personaje pasa a Lobato-Forever; tablas de más de 30 entradas se cortan, salvo los ajustes) → `tools/banco/cuentas/cuenta_migracion*.lua` (~1 MB). `--revisar` (en `prueba.py`, línea CUENTAS) busca nombres de la carpeta del juego y GUID. `prueba_149_cuentas.lua` entra con cada una dos veces (26 s en total) | `tools/fixture_wtf.py`, `tools/banco/cuentas/`, `tools/prueba.py` |

Pendientes de la 1.4.8 hechos:
- **perfil.lua por módulo**: con `PERFIL_ON`, `tools/banco/api.lua` envuelve `AlfaBase.Evento` en cuanto carga `Base\Eventos.lua` (antes de que el Núcleo copie `N.Evento`): cada oyente sale como «oyente EVENTO archivo:línea» y `perfil.lua` suma por módulo («oyentes de N.Evento por módulo») al entrar, en la mazmorra y en la banda; el marco de `Eventos.lua` cuenta como repartidor. Lo ya envuelto por `ns.RegisterEvent` no se cuenta dos veces (`PERFIL_ENVUELTAS`).
- **Las dos traducciones** («%s: algo falló por dentro (%s)» y «Mapas medidos: ... al recargar la interfaz.»): las 7 lenguas (y el inglés, que aún decía «Lua error» / «/reload») ya no dicen «Lua» ni «/reload» (`textos/<loc>/Alfa_1.4.0-velocidad.json`, `Alfa_1.4.6.json`).

Pedido del coordinador (Kit): el anuncio `AlfaAnuncio` tomaba el clic invisible: su **X** (alfa 0 hasta pasar el ratón) y el bloque al entrar e irse. Ahora el bloque toma el ratón solo con alfa ≥ 0,5 y sin estar yéndose (`f.alfaVisible`), y la X solo cuando se ve (`f.alfaXVisible`). Prueba en `prueba_149_g` («Anuncio: invisible o yéndose...», falló primero con `PLAYER_LEVEL_UP`); `prueba_137_anuncios` ajustada (espera a que se vea y pasa el ratón para la X).

Pruebas viejas ajustadas a lo nuevo: `prueba_129_nucleo` (respaldos en `AlfaRespaldosDB`; O18: cada respaldo con un cambio), `prueba_137_anuncios` (ratón del anuncio).

## Para otros paquetes
- **O12:** las tareas por lotes de Rutas (`Alfa_Rutas/Tareas.lua`, 8 ms propios), Comercio (`Precios.lua` `M.Ceder`), Enciclopedia (`Base.lua`) y Recolección (`Ruta.lua`) pueden usar `N.Tarea.Abrir/Sigue/Cerrar` para no sumarse con los demás en el mismo cuadro.
- **C64:** quedan 60 fijos en `Alfa_Enciclopedia/Coleccion.lua:749` y `Alfa_Inicio/Nivel.lua:326`: `N.NivelMaximo()` / `N.NivelTope()`.
- **C63:** un plural ruso puede traducirse como `"%d задания||%d заданий"` (pocos||muchos).
- **R8:** `N.Valioso("id")` para que lo tuyo vaya en la copia de lo valioso.
- **Niveles de zona:** `N.ColorNiveles(lo, hi, nivel)` (propio, como `Maps.LevelColor`) y `N.NivelesZona(mapa)`.
- **R19:** `AD.Fiesta(ref)` para marcar PNJ de fiesta en Mundo/Enciclopedia.
- **legal.py** da 1: `src/Alfa_Mundo/Niveles.lua:5` (paquete B) nombra a pfQuest en un comentario. Lo mío da 0. `tools/huellas.json` rehecho con `--huellas` (los 3 archivos de `Alfa_Datos` y los de `Alfa_Viajes`).
- `docs/RED.md` sale atrasado (letras nuevas de otro paquete) y `fabrica.py` cuenta 2 rutas nuevas que no son mías.

## Prueba completa (`prueba.py`, `ALFA_DIST=dist9-g`, 240 s)
En verde todo lo mío: DATOS 0, DATOS.PY 0/41, CUENTAS 0, CLAVES/JUEGO/TRAMPAS/RESTRINGIDAS/SECRETOS/GLOBALES/TEXTURAS 0, MEMORIA 0, perfil (entrada 92 ms tope 120, mazmorra 28 ms, banda 106 ms, globo 43 ms), POLESTAR sin subir. Rojo que no es mío (falla también con el Núcleo de HEAD puesto en este build): `prueba_132_personaje` «yendo solo, salió el resumen de una pelea de 20 s» (Alfa_Combate cambiado por otro paquete) y `prueba_137_cierre` «las escalas del vuelo no avanzaron» (Nav/Rutas). LEGAL 1 (Niveles.lua de B), `docs/MAPA.md` y `docs/RED.md` atrasados (archivos nuevos de todos: `python -I tools/mapa.py` / `tools/red.py` al juntar).

## Revisar en el juego
- Con una misión, matar algo y saquear: Alfa no se traba; un objetivo que se completa sin cambiar el número actualiza el rastreador.
- Clic derecho en un interruptor de Ajustes del Kit: vuelve a como venía y sale «Deshacer».
- Clic derecho en un aviso: el menú «Callar los avisos de...»; buscar «plata» o «anzuelo» en Ajustes.
- Una tecla ocupada en «Tus atajos»: dice quién la usa.
- Subir de nivel: el anuncio no estorba clics mientras entra o se va; la X sale al pasar el ratón.
- `/reload` y salir: `WTF/.../SavedVariables/Alfa_Nucleo.lua` trae `AlfaRespaldosDB` (con `huella`, `datos` y la `lista`).
- Hablar con un PNJ que Forever movió: con `/alfa datos` y el PNJ en el blanco, la distancia baja.
