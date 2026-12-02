# 1.5.6 — Brief común para cada equipo («se nota al entrar»)

Versión 1.5.6, ya abierta con `tools/nueva_version.py`. El plan aprobado por Toxic está en `docs/PLAN-1.5.6.md`
(cada punto con su código: R1, B3, N6…) y la evidencia de cada punto en `docs/notas-1.5.6/analisis-<área>.md`.
La meta es que **se note** al actualizar: las cifras de «antes» del análisis son lo que hay que vencer. Mide el
«después» con la misma escena y anótalo.

## Decisiones de Toxic (ya tomadas)
1. Un rincón de zona no se repite antes de **30 min** (hoy son 10).
2. Lya en «Acompáñame» deja de repetir el objetivo de cada misión: **sí**.
3. «Recargar» en el pie de la ventana **pregunta antes** y no aparece en Hoy ni en las páginas de contenido.
4. Migración que limpia los datos muertos, **con respaldo antes**: **sí**.
5. De las ideas grandes, solo la **A** (precalcular índices y registros en `tools/datos.py`).

## Reglas (CLAUDE.md de la raíz manda sobre todo esto)
- Todo en español de México. Los textos para el jugador deben ser claros, cálidos y sin tecnicismos, y nuevos con `L["..."]`. Lleva su inglés (en `Textos.lua` / `M.EN` del módulo) y las 7 traducciones en `textos/<loc>/Alfa_1.5.6-<área>.json`. **Después corre `.venv/Scripts/python -I tools/textos.py generar`**; si no, no llegan al juego. Revisa con `textos.py estado` y `aldia`.
- **Prueba que falla primero.** Cada arreglo se reproduce en el banco ANTES. Haz `tools/banco/prueba_156_<área>.lua` (forma de `plantilla_prueba.lua`, ayudantes en `comun.lua`) y confirma con `python -I tools/falla_antes.py prueba_156_<área>.lua` que falla con HEAD y pasa con el arreglo. Las escenas `tools/banco/analisis156_*` del análisis sirven de base.
- **Arma y prueba en tu carpeta:** `ALFA_DIST=dist156-<área> python -I tools/build.py` y `ALFA_DIST=dist156-<área> python -I tools/escena.py ...`. Nunca uses `dist/` sin `ALFA_DIST`. Corre las escenas viejas de lo que toques (búscalas con grep en `tools/banco/`).
- **Nunca uses `BANCO_GUARDADAS` sobre `tools/banco/cuentas/*.lua`**; usa siempre una copia en una carpeta temporal.
- **Toca SOLO tus archivos** (tabla de abajo). Si necesitas un cambio en un archivo de otro equipo, descríbelo en tus notas en «Para el coordinador», con archivo:línea y el cambio exacto, y sigue con lo tuyo.
- **Combate:** nada protegido en combate (`N.FueraDeCombate`), nada pesado por cuadro, valores secretos con `issecretvalue` / `N.Leer` / `N.LeerNumero`. Ancla invisible: `K.SinRaton`. Gancho a un marco del juego: `K.Enganchar`. Animaciones en bucle: `K.Latir`.
- Nada copiado de otros addons ni de webs (`docs/LEGAL.md`). Ninguna atadura a Polestar (`tools/sin_polestar.py` en 0).
- **Ajustes nuevos:** registra su valor de fábrica y corre `python -I tools/fabrica.py` (sin `--aceptar`; explica en tus notas). Si cambiar un valor de fábrica cambiaría a quien ya juega, usa una migración.
- **Migraciones:** el equipo 2 usa la **10** (mapa/minimapa) y el equipo 7 la **11** (datos muertos, con respaldo). Nadie más agrega migraciones; si te hace falta una, dilo en tus notas.
- Python en Windows: scripts con Write a un archivo y `read_bytes/write_bytes` (conserva CRLF). Nada de heredocs con `\`.
- **No hagas commit**, ni build en `dist/`, ni instales, ni toques `CHANGELOG.md`, `tools/alfa.json` o `CLAUDE.md`.

## Qué archivos son de quién
| Equipo | Área | Archivos |
|---|---|---|
| 1 | datos | `tools/datos.py`, `src/Alfa_Datos*` (generados), `src/Alfa_Nucleo/DatosPropios.lua`, `src/Alfa_Enciclopedia/*`, `tools/casc.py` (solo agregar) |
| 2 | mapa | `src/Alfa_Mundo/*`, `src/Alfa_Recoleccion/*`, `src/Alfa_Bienvenida/Usados.lua` |
| 3 | ruido | `src/Alfa_Nucleo/Zonas.lua`, `Kit/Anuncio.lua`, `Momentos.lua`; `src/Alfa_Lya/*`, `src/Alfa_Inicio/*`, `src/Alfa_Bienvenida/*` (menos Usados.lua), `motor/Alfa/UI/Novedades.lua`; `src/Alfa_Rutas/Cadena.lua`, `Cadenas.lua` y la línea del nombre de objeto en `Base.lua` (~204); las líneas «#id» de `src/Alfa_Comercio/RecetasManada.lua` y `src/Alfa_Comodidades/Mejoras.lua` |
| 4 | combate | `src/Alfa_Combate/*`, `src/Alfa_Curacion/*`, `src/Alfa_Manada/*` (menos Aprende.lua) |
| 5 | guias | `tools/guias.py`, `src/Alfa_Guias*` (generados), `src/Alfa_Rutas/*` MENOS Cadena.lua, Cadenas.lua, Oficios*.lua y Barcos.lua (y en Base.lua no toques la línea del nombre de objeto) |
| 6 | forever | `src/Alfa_Mazmorras/*`, `src/Alfa_Nucleo/Aprende.lua`, `src/Alfa_Manada/Aprende.lua`, `tools/aprende.py` |
| 7 | limpieza | `src/Alfa_Comodidades/*` (menos la línea de Mejoras.lua del equipo 3), `src/Alfa_Comercio/*` (menos esas líneas de RecetasManada.lua), `src/Alfa_Pesca/*`, `src/Alfa_Bolsas/*`, `src/Alfa_Rutas/Oficios*.lua` |
| 8 | calidad | `motor/Alfa/*` (menos UI/Novedades.lua), `src/Alfa_Nucleo/Errores.lua`, archivos NUEVOS en `src/Alfa_Nucleo/` (agregados a su .toc), `tools/prueba.py`, `tools/botones.py`, `tools/trampas.*`, `tools/banco/comun.lua`, `tools/banco/api.lua` |

Si algo no está en la tabla y lo necesitas, pregúntalo en tus notas.

## Al terminar
Escribe `docs/notas-1.5.6/<área>.md` con:
- qué hiciste, con código del plan y archivo;
- el **antes y después medido**;
- la prueba que falló antes y las escenas viejas que corriste;
- lo que no se pudo y por qué;
- «Para el coordinador»;
- 3 a 6 cosas para revisar en el juego;
- líneas de CHANGELOG en español e inglés, en lenguaje de jugador.

Devuelve un resumen corto.
