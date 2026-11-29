# Alfa sin Polestar: motor, datos y guías propios (plan, 28/11/2026)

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
