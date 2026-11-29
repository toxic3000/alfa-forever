# Alfa sin Polestar: motor, datos y guías propios (plan, 28/11/2026)

> **1.5.0:** Alfa ya no se arma desde Polestar: tools/parches.py, tools/motor.py, tools/diferir.py, tools/tramos.py y tools/fetch_upstream.py y `motor/BASE.json` se quitaron (ver `docs/notas-1.5.0/oleada3-D.md`). Lo de abajo es la historia de cómo era.

Pedido de Toxic: «quita todo lo que tenga que ver con Polestar; no quiero tener nada que ver con ese addon. Busquemos nuestras propias fuentes, nuestro propio entorno, para no estar vinculados».

## Qué es Polestar hoy dentro de Alfa (medido)
Polestar 0.3.7.2 pesa 103 MB (Alfa propio: `src/` 31 MB + `motor/` 2,4 MB). `tools/build.py` convierte 606 archivos suyos y les aplica 193 parches.
| Parte | Qué hace en Alfa | Cómo se reemplaza |
|---|---|---|
| `Polestar/Core` (Engine, Compat, Init, Locale) | Motor de guías: pasos, metas, avance, eventos; capa de compatibilidad con el cliente | **Motor propio** `Alfa_Motor`: pasos y metas en formato de Alfa, compatibilidad propia (ya hay mucha en `src/Alfa_Nucleo`) |
| `Polestar/Nav`, `Polestar_Nav*` | Flecha, camino más corto con vuelos/barcos/portales (datos de Shortest Path Forever, GPL) | **Navegación propia**: grafo de vuelos, barcos y portales armado por Alfa (datos del juego: `C_TaxiMap`, nodos de vuelo vistos, transporte), flecha propia (la placa y la tarjeta ya son de Alfa) |
| `Polestar/Quests`, `Lookup`, `Polestar_QuestDB` | Rastreador, base de misiones, cadenas, requisitos | **Base de misiones propia** (ver «Datos») + rastreador propio (`Alfa_Rutas` ya tiene el suyo) |
| `Polestar_Codex`, `Polestar_ItemDB` | Enciclopedia: PNJ, objetos, objetos del mundo, botín | **Codex propio** (ver «Datos») |
| `Polestar_Guides*` (13 carpetas) | Guías de subir de nivel 1–60 por raza y facción | **Guías de La Jauría**, escritas por Alfa con su propio formato (como las guías de profesión de la 1.3.9) |
| `Polestar/Maps`, `UI`, `Theme`, `QoL`, `Talents`, `Rares`, `Dungeons`, `Gear`, `Alts` | Mapa, ventana, estilos, comodidades, talentos, raros, mazmorras | Casi todo ya tiene versión de Alfa en `src/` o `motor/`; lo que falta se rehace en el Kit |
| `Polestar_<idioma>` | Nombres del juego en 9 idiomas | Del propio cliente en cada idioma (el juego ya los da) |

## Datos: de dónde salen
**Decidido (28/11/2026): Opción B** — el juego + bases libres de servidores (VMaNGOS/CMaNGOS, GPL), con crédito. **Transición por fases**: Polestar se borra en la última, cuando todo lo propio funciona. La fase 1 va en la 1.4.5.

- **Opción A — solo el juego:** todo sale del cliente (APIs del juego al jugar) y de lo que Alfa aprende y comparte la manada (como las salas y los nodos de recolección). Cero dependencia; los datos tardan en llenarse.
- **Opción B — el juego + bases libres de servidores (VMaNGOS/CMaNGOS, GPL):** datos de servidores emulados, no de otros addons ni de webs, con su crédito. Datos completos desde el día 1.
- (No se usarían pfQuest, Questie ni ningún otro addon, ni sitios web.)

## Fases (cada una es una versión que funciona sola; nada se rompe en el camino)
1. **Inventario y pruebas de contrato:** cada uso de `A.*` desde `src/` (≈700) queda listado y con prueba; `tools/sin_polestar.py` cuenta lo que falta.
2. **Datos propios:** herramienta que arma la base de misiones, PNJ, objetos y botín desde la fuente elegida; comparación automática contra lo de hoy.
3. **Motor de guías propio** con el formato de Alfa; las guías de profesión y «Un plan para conseguir» pasan primero.
4. **Navegación propia** (grafo de viajes + flecha).
5. **Guías de La Jauría** 1–60 (Horda y Alianza), escritas de cero.
6. **Fuera Polestar:** se borra `upstream/`, `tools/parches.py`, los créditos y licencias de Polestar y de lo que solo venía con él; el build ya no lo baja. Alfa sigue siendo GPL-3.0 (es de Toxic).

## Fase 2: las bases ya están (28/11/2026, para la 1.4.6)
`python -I tools/fuentes.py` baja y revisa (firma SHA256 en `tools/fuentes.json`) las dos bases en SQLite a `fuentes/` (fuera de git):
| Base | Licencia | Archivo | Pesa | Misiones | PNJ | Objetos | Objetos del mundo |
|---|---|---|---|---|---|---|---|
| VMaNGOS (`vmangos/core`, `db_latest` 6a1409d) | GPL-2.0 o posterior | `fuentes/vmangos/mundo.sqlite` | 139 MB (zip 42 MB) | 4727 | 15217 | 20034 | 9530 |
| CMaNGOS Classic-DB (`cmangos/classic-db`, 04bc476) | GPL-3.0 | `fuentes/cmangos/mundo.sqlite` | 113 MB (zip 38 MB) | 4245 | 10384 | 17718 | 10744 |

VMaNGOS guarda una fila por parche del juego (columna `patch`): hay que quedarse con la última de cada id. Ambas son compatibles con la GPL-3.0 de Alfa; CMaNGOS pide que su `LICENSE.md` viaje con lo que se reparta.
**Qué se toma:** solo números, lugares y relaciones (ids, coordenadas, quién da y recibe cada misión, requisitos, qué suelta qué y en qué %, comerciantes). **Qué no:** los textos de las misiones y nombres (son de Blizzard; el juego los da en cada idioma). Siguiente paso: `tools/datos.py` arma `Alfa_Datos` desde ahí y lo compara con lo de Polestar.

### Primer armado (`tools/datos.py`, 28/11/2026)
`python -I tools/datos.py` arma `fuentes/datos/Alfa_Datos/` (formato propio, sin un solo nombre: misiones 221 KB, PNJ 538 KB, objetos del mundo 611 KB, objetos de misión 307 KB) y escribe la comparación en `docs/notas-1.4.6/datos.md`. Lo que salió:
- **Lo clásico coincide casi entero:** de 4432 misiones que tienen las dos, nivel 99 %, razas 99 %, quién la da 98 %, quién la recibe 98 %, objetivos 98 %, requisitos 92 %. Los PNJ quedan a 17 yd (mediana) de donde los pone Polestar.
- **Lo propio de WoW Forever no está en ninguna base de servidor:** 978 misiones (972 con id ≥ 30000), 750 PNJ, 227 objetos del mundo y 1126 objetos de misión. Eso tiene que salir del propio juego (lo que el cliente dice al jugar y lo que la manada comparte) — es el trabajo grande que queda de la fase 2.
- **Dato para la decisión de Toxic:** el aviso de licencias de `Polestar_QuestDB` dice que sus datos vienen de pfQuest, de QuestieDB (cuyos autores piden tratarlo como «todos los derechos reservados») y de páginas web de bases de misiones. Otra razón para tener los nuestros.
- **Mapas medidos por Alfa (hecho en código, falta correrlo en el juego):** `/alfa mapas` → salir o `/reload` → `.venv/Scripts/python -I tools/mapas.py` → `tools/mapas.json` → `python -I tools/datos.py`. Antes de esto, el paso del mundo al mapa usaba los marcos de mapa que Polestar leyó del cliente; se cambian por los que mida Alfa en el juego (`/alfa mapas` → `tools/mapas.json`, con `C_Map.GetWorldPosFromMapPos`). Con los marcos de hoy, el 71 % de los PNJ cae en los mismos mapas: los bordes entre zonas se enciman y hace falta saber la zona de cada punto.
