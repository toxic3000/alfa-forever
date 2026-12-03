# 1.5.7 — Brief común para cada equipo («mazmorras a fondo»)

Versión 1.5.7, ya abierta con `tools/nueva_version.py` (tema «mazmorras»). El plan está en `docs/PLAN-1.5.7.md` y la
evidencia de cada punto en `docs/notas-1.5.7/analisis-<área>.md` (mapa, seguimiento, rendimiento, contenido, guias).
Las cifras de «antes» de los análisis son lo que hay que vencer: mide el «después» con la misma escena y anótalo.

## Decisiones (tomadas por omisión; Toxic puede cambiarlas)
1. Cargas bajo la pantalla de carga (rendimiento H2): **no** («nada pesado al entrar» sigue).
2. Juntar los tres motores del minimapa: **no**; solo los arreglos chicos (rendimiento H7 a-c).
3. Plano con paredes sacado del juego (mapa H8) y guías D2: **1.5.8**.
4. La Jauría: la pregunta única viene **apagada** hasta que el jugador dice que sí; **nunca** la ubicación; nada sale al
   chat de otros (`docs/REGLAS-BLIZZARD.md`, regla 3). `src/Alfa_Manada/Clan.lua` (oficiales y textos) **no se toca**.
5. Guías: la variante **prudente** de D1 (`LOCAL_S = 340`).

## Reglas (CLAUDE.md de la raíz manda sobre todo esto)
- Todo en español de México. Textos para el jugador claros, cálidos y sin tecnicismos, nuevos con `L["..."]`; su inglés
  en el `Textos.lua` / `M.EN` del módulo y las 7 traducciones en `textos/<loc>/Alfa_1.5.7-<área>.json`. **Después corre
  `.venv/Scripts/python -I tools/textos.py generar`**; revisa con `textos.py estado` y `aldia`. Nada de textos cortados
  ni que se salgan de su caja (`prueba_letras`, `IDIOMAS` en `prueba.py`).
- **Prueba que falla primero.** Cada arreglo se reproduce en el banco ANTES: `tools/banco/prueba_157_<área>.lua` (forma
  de `plantilla_prueba.lua`, ayudantes en `comun.lua`); confirma con `python -I tools/falla_antes.py prueba_157_<área>.lua`
  que falla con HEAD (la 1.5.6) y pasa con lo tuyo. Las escenas `tools/banco/analisis157_*` del análisis sirven de base.
- **Arma y prueba en tu carpeta:** `ALFA_DIST=dist157-<área> python -I tools/build.py` y
  `ALFA_DIST=dist157-<área> python -I tools/escena.py ...`. Nunca `dist/` sin `ALFA_DIST`. Corre las escenas viejas de lo
  que toques (búscalas con grep en `tools/banco/`). Antes de terminar, corre `python -I tools/prueba.py` con tu
  `ALFA_DIST` si puedes y anota lo que falle que no sea tuyo.
- **Nunca uses `BANCO_GUARDADAS` sobre `tools/banco/cuentas/*.lua`**: usa una copia en una carpeta temporal.
- **Combate y juego:** nada protegido en combate (`N.FueraDeCombate`), nada pesado por cuadro (trabajo largo por
  `N.Tarea`), valores secretos con `issecretvalue` / `N.Leer` / `N.LeerNumero`. Ancla invisible: `K.SinRaton`. Gancho a
  un marco del juego: `K.Enganchar`. Animaciones en bucle: `K.Latir`. Antes de usar una función del juego revisa su
  documentación en `referencia/` (nada `HasRestrictions`). Lo que solo se sabe en el juego real: lectura con `pcall`, con
  respaldo si falla, y un punto en `/alfa confirmar` para que Toxic lo vea.
- Nada copiado de otros addons ni de webs (`docs/LEGAL.md`). Ninguna atadura a Polestar (`tools/sin_polestar.py` en 0).
- **Ajustes nuevos:** registra su valor de fábrica y corre `python -I tools/fabrica.py` (sin `--aceptar`; explica en tus
  notas). Si cambiar un valor de fábrica cambiaría a quien ya juega, usa una migración.
- **Migraciones:** bolsas usa la **12**, vuelta la **13**, jauria la **14**, oficios la **15**. Nadie más.
  Pruébala en `tools/banco/prueba_ajustes.lua` (corre por `prueba.py`, 3 fases) o en tu prueba con una cuenta vieja copiada.
- Python en Windows: scripts con Write a un archivo y `read_bytes/write_bytes` (conserva CRLF). Nada de heredocs con `\`.
- **No hagas commit**, ni build en `dist/`, ni instales, ni toques `CHANGELOG.md`, `tools/alfa.json`, `CLAUDE.md`,
  `src/Alfa_Bienvenida/Novedades.lua` ni `src/Alfa_Lya/LoNuevo.lua` (son del coordinador).

## Archivos: quién es dueño
**Dueño** = puede cambiar el archivo como quiera. **Toque fino** = otro equipo puede cambiar ese archivo SOLO con la
herramienta Edit, en las líneas que dice la tabla, sin reescribirlo (nunca Write, nunca un script que lo reescriba).
Los `Textos.lua` de cada módulo y los `.toc` son de toque fino para todos: agrega tus líneas en un bloque propio
`-- 1.5.7 (<área>)`. Si necesitas algo de un archivo que no es tuyo ni de toque fino, pídelo en «Para el coordinador»
(archivo:línea y el cambio exacto) y sigue con lo tuyo.

| # | Área | Dueño de | Toque fino en |
|---|---|---|---|
| 1 | datos | `tools/datos.py`, `tools/casc.py` (solo agregar tablas), `src/Alfa_Datos*` (generados), `src/Alfa_Nucleo/DatosPropios.lua`, `tools/integridad.py` | — |
| 2 | plano | `src/Alfa_Mazmorras/MapaDentro.lua`, `Brujula.lua`, `Piezas.lua`, `Capa.lua`, `SalasManada.lua`, `PinJefe.lua`; `tools/texturas_alfa.py` y sus texturas nuevas | `src/Alfa_Lya/Guia.lua` (~160-164), `src/Alfa_Bienvenida/EscritorioPaneles.lua` (~1499-1520), `src/Alfa_Mundo/Capas.lua` (la ayuda de entradas), `src/Alfa_Mazmorras/Vista.lua` (~522 y ~1401: «Ver el mapa» / «Mapa por dentro») |
| 3 | vuelta | `src/Alfa_Mazmorras/` todo lo demás (Datos, Vuelta nuevo, Cronometro, Intentos, Resumen, BotinGrupo, Vista, Reemplazos, AntesDelJefe, EnVivo, ParaMi, Aprender, Avisos, Plan, Podio, Cotejo, Consumibles, Reiniciar, Ajustes, el .toc), `src/Alfa_Lya/FinMazmorra.lua`, `src/Alfa_Combate/Caida.lua`, `src/Alfa_Nucleo/Aprende.lua`, `src/Alfa_Manada/Aprende.lua`, `tools/aprende.py`, nuevo `src/Alfa_Nucleo/Enlaces.lua` | `src/Alfa_Inicio/Inicio.lua` (~1203-1212), `src/Alfa_Bolsas/Sesion.lua` (~198), `src/Alfa_Manada/Botin.lua` (~254), `src/Alfa_Comercio/Envios.lua` (~494) |
| 4 | navegacion | `motor/Alfa/Viaje/*`, `motor/Alfa/Alfa.toc`, `tools/senderos*.py`, `src/Alfa_Senderos_*` (generados), `tools/empaquetar.py`, `tools/instalar.py`, `instalador/*.py`, `src/Alfa_Nucleo/Viejas.lua`, `src/Alfa_Nucleo/Reloj.lua`, `src/Alfa_Rutas/Tareas.lua`, `src/Alfa_Mundo/Entradas.lua`, `src/Alfa_Recoleccion/Ruta.lua`, `tools/banco/mock.lua`, `tools/banco/api.lua`, `tools/banco/perfil.lua`, `tools/perfil.py`, `tools/prueba.py` | `src/Alfa_Comercio/Precios.lua` (su presupuesto de tarea) |
| 5 | memoria | `src/Alfa_Enciclopedia/Catalogo.lua`, `Ventana.lua`; `src/Alfa_Mundo/Peligros.lua`, `Servicios.lua`, `MisionesColor.lua`, `Pines.lua`, `LineaJuego.lua`; `src/Alfa_Recoleccion/*` (menos Ruta.lua); `src/Alfa_Nucleo/Medidas.lua`, nuevo `Diferido.lua`; `src/Alfa_Lya/Logros.lua`; `tools/build.py`, nuevos `tools/compilar.py`/`tools/diferidos.py` | `tools/empaquetar.py` (solo si el código diferido lo pide), `tools/prueba.py` (una línea si hace falta) |
| 6 | bolsas | `src/Alfa_Bolsas/*` (menos la línea de Sesion.lua), `src/Alfa_Comodidades/*`, `src/Alfa_Comercio/Pila.lua`, `src/Alfa_Inicio/Recordatorios.lua`, `Sesion.lua`, `Ficha.lua`, nuevo `Armas.lua`; `src/Alfa_Rutas/Nivel.lua`; nuevos `src/Alfa_Nucleo/Experiencia.lua` y `Pista.lua`; `src/Alfa_Bienvenida/Pasos.lua`; `src/Alfa_Pesca/*`; `tools/banco/referencia/fabrica_quitadas.json` | `src/Alfa_Inicio/Inicio.lua` (~115-118) |
| 7 | jauria | `src/Alfa_Manada/*` (menos Aprende.lua, Clan.lua y la línea de Botin.lua), `src/Alfa_Bienvenida/Asistente.lua`, nuevos `src/Alfa_Rutas/Historias.lua`, `Legado.lua`, `Fiesta.lua`; `src/Alfa_Enciclopedia/Legado.lua`; `src/Alfa_Inicio/ParaTi.lua`; `src/Alfa_Lya/Festejos.lua`, `Ahora.lua` | — |
| 8 | oficios | `src/Alfa_Rutas/OficiosDatos.lua`, `Oficios*.lua`, `Planes.lua`, `VistaPlanes.lua`, `Plan.lua`, `VistaConseguir.lua`; `src/Alfa_Comercio/*` (menos Pila.lua, Envios.lua y lo de Precios.lua), nuevo `Elegir.lua`; `src/Alfa_Builds/*` (nuevo `Domar.lua`); `src/Alfa_Inicio/Clase.lua`, `Reputacion.lua`; `src/Alfa_Enciclopedia/Base.lua`, `Pagina.lua`; `src/Alfa_Nucleo/Momentos.lua`; `src/Alfa_Lya/Lya.lua`; `src/Alfa_Mundo/Ventana.lua`, `PanelCapas.lua`; `tools/botones.json` | `src/Alfa_Inicio/ParaTi.lua` (una entrada nueva para «¿Qué oficio elijo?») |
| 9 | guias | `tools/guias.py`, nuevos `tools/guias_caminos.py` y `tools/guias_caminos.json`, `src/Alfa_Guias*` (generados), `tools/guias_resumen.json` | — |

`tools/huellas.json` (`python -I tools/legal.py --huellas`): datos y guias lo corren al terminar; la integración lo
vuelve a correr al final. `docs/MAPA.md` (`tools/mapa.py`) lo regenera la integración.

## Acuerdos entre equipos (escríbelos primero en tus notas y respétalos)
- **datos → plano y vuelta.** En los primeros pasos, el equipo 1 escribe en `docs/notas-1.5.7/datos.md` la sección
  **«Contrato»** con los nombres y la forma exacta de lo que va a dar `AlfaDatos` (por ejemplo `AD.PlanoMazmorra(key)`:
  jefes con número, PNJ, lugar y altura; entrada por dentro; pisos por altura; `AD.JefesMazmorra(key)` con el orden y los
  números de encuentro del juego y de Alfa; `AD.EncuentroJuego(id)`; y lo del contenido: bolsas, maestros de armas,
  bestias domables y sus habilidades, misiones de fiesta, especializaciones). Usa las claves de mazmorra que ya usa
  `src/Alfa_Mazmorras/Datos.lua`. Los demás lo leen de ahí y, mientras no exista el dato, prueban con datos de banco y
  dejan un respaldo si `AlfaDatos` no lo trae.
- **vuelta → plano.** En los primeros pasos, el equipo 3 escribe en `docs/notas-1.5.7/vuelta.md` la sección
  **«Contrato»** de `M.Vuelta` (mismo addon, `Alfa_Mazmorras`): al menos `Vu.Actual()`, `Vu.Vencido(key, n)` (en ESTA
  vuelta), `Vu.Cuenta(key) -> vencidos, total|nil, aprendiendo`, `Vu.Tiempo()`, `Vu.Record(key)`, `Vu.Misiones(key) ->
  listas, total`. El equipo 2 la usa en la brújula y el plano, con respaldo a lo de hoy si `M.Vuelta` no está.
- **plano → vuelta.** El equipo 2 publica `Md.HayPlano(key)`; el equipo 3 lo usa en `Vista.lua` si hace falta más allá de
  las dos líneas de toque fino del equipo 2.
- **vuelta (enlaces).** `N.IdDeEnlace(texto)` (nuevo `src/Alfa_Nucleo/Enlaces.lua`) entiende `|Hitem:` y `|cn…`; el
  equipo 3 lo usa en sus toques finos y lo anuncia en sus notas para que nadie más lea enlaces a mano.

## Al terminar
Escribe `docs/notas-1.5.7/<área>.md` con:
- qué hiciste, con el código del análisis (H1, P3, C7…) y el archivo;
- el **antes y después medido**;
- la prueba que falló antes y las escenas viejas que corriste;
- lo que no se pudo y por qué;
- «Para el coordinador»;
- 3 a 6 cosas para revisar en el juego;
- líneas de CHANGELOG en español e inglés, en lenguaje de jugador.

Devuelve un resumen corto.
