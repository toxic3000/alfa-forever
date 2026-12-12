# Brief de la tanda 2 de la 1.7.2 (12/12/2026): misiones y rutas

El plan es `docs/PLAN-1.7.2.md` (puntos 12 a 23). **Todas las reglas de `BRIEF-tanda3.md` valen aquí** (pruebas que fallan
primero, sin commit ni instalar, textos, legal, juego, Lua 5.1, WTF de solo lectura). Cambia esto:

- **Tu carpeta de armado:** `ALFA_DIST=dist172-<equipo>`. Nunca `dist/`, `dist-172a` ni `dist-172base` (la base es la 1.7.1).
- **Notas:** `docs/notas-1.7.2/tanda-2-<equipo>.md`. Textos: `docs/notas-1.7.2/textos2-<equipo>.json`.
- **Temporales:** `C:\Users\FER15\AppData\Local\Temp\claude\s\569044986493\scratchpad\t2-<equipo>`.
- **El punto 22 (grupo) no se hace:** Toxic no dio su sí. Nadie lo toca.
- Lo que se mide antes y después, con la misma herramienta y el mismo caso. Si la base no coincide con la del plan, se dice.

| Equipo | Puntos | Archivos suyos |
|---|---|---|
| coordinador | 12, 13 | `Alfa_Rutas/Hacer.lua`, `Ajustar.lua`, `Optimo.lua`, `Hora.lua`, `Rastreador.lua` |
| datos | 14, 15, 16, 17 | `tools/datos.py` y `src/Alfa_Datos*`, `Alfa_Rutas/Cerrar.lua`, `CerrarTodo.lua`, `Indice.lua`, `Disponible.lua`, `Datos.lua`, `Ligero.lua`, `AlDia.lua`, `tools/guias*.py` |
| caminos | 18, 19, 20, 21, 23 | `tools/senderos*.py`, `fuentes/senderos/`, `motor/Alfa/Viaje/*`, `tools/viajes.py`, `tools/andar.py` |

## De dónde salen las bases
- **14:** las misiones clásicas (Alianza) cuyo objetivo no tiene lugar al preguntarle a `Indice.lua` (`I.PasosMision`, «sinCargar»):
  1 050, de las que 529 son objetos que te dan al tomarla (esas están bien) y **~521** sí les falta un lugar: 344 piden un
  objeto sin ninguna fuente, 59 algo de una criatura, 39 matar, 20 de un vendedor, 17 de un objeto, 12 desencantar, 10 de un
  objeto del mundo, y el resto pesca, desuello o correo. Al nivel 36, 123 de las «disponibles» son de esas.
  La tanda 3 dejó `src/Alfa_Enciclopedia/OtrasFormas.lua` y `tools/objetos_prueba.py`: 988 objetos que se consiguen de otra
  forma (al aceptar una misión, al usar otro objeto, al desollar, robar, por correo…). Sirve para esto.
- **15:** `Cerrar.lua` `it.sinDatos` (línea ~126) y `L["Sin datos"]`.
- **16:** 113 de las 864 «disponibles» al nivel 36 de la Alianza no tienen quién las dé ni las reciba.
- **17:** pasos de entrenar en las guías 1-60: 34 del nivel 1 al 20 y 3 del 20 al 60, entre todas.
- **18, 19, 20:** `tools/senderos_medir.py llegadas` (1.6.0): 315 destinos llegan al piso equivocado: 80 porque en el mapa a pie
  no hay suelo ahí (MacKreel, PNJ 2696, en el Puente Thandol), 138 porque su pedazo quedó suelto y 97 por escoger mal.
  Notas: `docs/notas-1.5.10/resumen.md`, `docs/PLAN-1.6.1.md` (rama 2), `docs/notas-1.6.2/rodeos.md` si existe.
- **21:** `tools/banco/analisis159b_nav_planes.lua` con `NAV_BANDO=Horda`; falta armar la lista `NAV_LISTA`. La Alianza: 38 de
  40 con la mejor opción.
- **23:** el tranvía se comprueba en el juego (`rutas.tranvia` en `/alfa confirmar`). Aquí solo se revisa con el banco que lo que
  Alfa dice sea cierto, y que la comprobación se marque sola.
