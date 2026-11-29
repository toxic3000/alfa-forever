# 1.4.7 — paquete B (Mundo, Recolección, Pesca, datos.py + Alfa_Datos)

Build y pruebas con `ALFA_DIST=dist-b`.

## Migrado a la base propia

- `python -I tools/migrar.py Alfa_Mundo Alfa_Recoleccion Alfa_Pesca`: 301 cambios (Mundo 203, Recolección 44, Pesca 54), ningún «NO SE PUDO».
- `src/Alfa_Mundo/Ventana.lua` también (11 nombres del núcleo); el botón «Centrar en mí» no se tocó (es del paquete D).
- Datos: `MisionesColor.lua` usa `AlfaDatos.NivelGris` en vez de `QuestDB.GreyLevel`. Lo demás de datos se queda a propósito: `MisionesColor` (QuestDB) y `Ir.lua`/`Marcas.lua`/`Peligros.lua`/`Servicios.lua` (Codex) y `Pesca/Ventana.lua` (Codex, `Lookup.Guide`) necesitan nombres, las ~970 misiones propias de Forever (id ≥ 30000) o la guía del motor, que AlfaDatos todavía no tiene (lo aprendido de E y la 1.5.0).
- Usos de Polestar (`sin_polestar.py`, mismo contador archivo por archivo contra HEAD): Mundo 684 → 475, Recolección 204 → 160, Pesca 106 → 52, Alfa_Datos 0 → 0. Ninguna parte sube por estos módulos.

## Mejoras

- **C23 (legal) + nodos propios:** `tools/nodos.py` arma `src/Alfa_Recoleccion/BaseAlfa.lua` (89 ids, 28 522 puntos, 344 KB, ya compacta: cada zona un texto `"x,y,..."` que `build.py` deja igual) desde `gameobject` + `pool_gameobject` de VMaNGOS y CMaNGOS (y `gameobject_spawn_entry` para los puntos de id 0). La lista de 61 recursos (minería, hierbas, cofres, baúles, bancos de peces, con su nivel) está escrita a mano en `RECURSOS`; las variantes salen de `gameobject_template` (mismo tipo, cerradura y botín; los cofres no se expanden). Licencias al lado (`LICENSE-VMaNGOS.txt`, `LICENSE-CMaNGOS.md`, `COPYRIGHT-CMaNGOS.md`), `CREDITOS.md` y `LEEME.md` al día, `BaseAlfa.lua` en el `.toc` después de `Base.lua`.
  - En el juego (`Nodos.lua`): primero la propia; de GatherLite solo entra lo que la propia no tiene a menos de `RANGO` (0.0065 del mapa). `R.Bases()`, `R.BaseEn(oid, mapa)`, `R.ZonasDe(oid)`, `R.VistaBase` (lo que da `AlfaRecoleccion.Datos().base`: las dos juntas, de solo lectura, para `Rutas/OficiosJuntar.lua`). Los ids nuevos se suman a su recurso del catálogo (`M.RECURSO_ALFA`). `R.Conteos` y `Llevar.Puntos` cuentan por zona la base que más trae (no suman las dos).
  - Cobertura (`docs/notas-1.4.7/nodos.md`): **75,4 %** de los puntos de GatherLite tienen uno de la propia del mismo recurso a ≤ 40 yd (minería 83,5 %, hierbas 72,6 %, tesoros 66,8 %, pesca 37,3 %). Falta lo propio de Forever (zonas 2482, 2521, 2548, 2652 y los recursos nuevos: cold iron, starsilver, moonroot...), puntos que Forever agregó en Mulgore/Felwood y bancos de peces. GatherLite sigue de respaldo (con su crédito) hasta el 95 %.
  - `Base.lua`: cabecera nueva que dice que es respaldo y por qué se va (su encabezado original dice que la armaron desde un sitio web); los datos, sin tocar. **C23 queda a medias** hasta quitar `Base.lua` (meta 95 % o la 1.5.0).
  - Sin la rejilla de `/alfa mapas` (`tools/mapas.json` no existe todavía: en el WTF no hay mapas medidos) los puntos del borde van a la zona más chica que los contiene (marcos de Polestar): en la misma zona cae el 57,7 %. Cuando Toxic corra `/alfa mapas` y `.venv/Scripts/python -I tools/mapas.py`, volver a correr `python -I tools/nodos.py` y `python -I tools/datos.py`.
- **R15:** `datos.py` resuelve los puntos de id 0 de CMaNGOS (`creature_spawn_entry`, `gameobject_spawn_entry`), no escribe ids ≤ 0 ni registros sin lugar, y `revisar(d)` para el paquete si hay ids ≤ 0, lugares vacíos o % fuera de 0-100 (avisa de objetivos/quién da/fuentes a ids que no existen). Salió: el objeto del mundo 0 ya no está; entraron 2 PNJ y 6 objetos del mundo que solo tenían puntos de id 0.
- **C15:** las fuentes de cada objeto (`Objetos.lua`) usan `_probabilidades` (grupos: los de 0 % se reparten lo que queda) igual que el botín de jefes.
- **C16:** una referencia con `maxcount = n` vale `1-(1-p)^n` (`veces()` en `probabilidades_botin`); p. ej. el botín de 10508 pasa de 8,3 % a 16 % por objeto.
- **O62:** `Recoleccion/Ruta.lua`: el cálculo de la vuelta (corrutina en OnUpdate) no avanza en combate (`Ruta.EnCombate`) y sigue solo al salir.
- **O65:** `Pesca/Barra.lua`: el tiempo se escribe solo al cambiar el segundo que enseña (`B.PonerTiempo`, también en `Refrescar` y la vista mínima); la baldosa se pinta solo al cambiar el modo.
- **Lo aprendido en Forever:** `datos.py` suma `fuentes/datos/aprendido.json` si existe (`sumar_aprendido`). Las bases mandan: lo aprendido llena lo que no tienen.

### Formato de `fuentes/datos/aprendido.json` (para `tools/aprende.py`, paquete E)

```json
{
  "misiones": { "30123": { "nivel": 12, "min": 10, "inicio": [3456], "fin": [3456, -178000],
                           "objetivos": [1, 3098, 8, 2, 4752, 5], "area": 1429 } },
  "pnj": { "3456": [[0, -9461.2, 47.1]] },
  "objetos_mundo": { "178000": [[1, 1234.5, -4321.0]] },
  "objetos": { "4752": { "pnj": [[3098, 35.5]], "obj": [[178001, 100]], "vende": [3456] } }
}
```

- Claves: ids como texto (JSON). Ids siempre > 0.
- `misiones[id]`: cualquier subconjunto de los campos de `alfa_datos.json` (`nivel, min, razas, clases, inicio, fin, con_objeto, antes, activa_antes, exclusiva, objetivos, area, oficio, limite, entrega_obj`). `inicio`/`fin`: PNJ > 0, objeto del mundo < 0. `objetivos` de 3 en 3: tipo (1 matar, 2 juntar, 3 usar), id, cuántos. Una misión que no está entra entera; en una que está, solo los campos vacíos.
- `pnj[id]` / `objetos_mundo[id]`: `[[mapa, x, y], ...]` en coordenadas del mundo (número de mapa del mundo: 0 Reinos del Este, 1 Kalimdor, ...; x, y como `UnitPosition`/las bases). Entran los PNJ nuevos y, de los conocidos, los lugares a más de 60 yd de todos los suyos.
- `objetos[id]`: `pnj`/`obj` = `[[fuente, %], ...]` (0-100), `vende` = `[pnj, ...]`; se suman las fuentes y comerciantes que falten.
- Nada de nombres ni de jugadores. Lo que no tenga la forma se salta sin parar el armado.

## Pruebas

- Nuevas (las tres **fallan con HEAD**, `tools/falla_antes.py`): `prueba_147_recoleccion.lua` (base propia con sus ids en el catálogo; en el mapa salen los de la propia y los que solo tiene GatherLite; `Datos().base` ve la propia; la ruta no se calcula en combate y termina al salir), `prueba_147_pesca.lua` (el tiempo solo al cambiar el segundo; la baldosa una vez por modo), `prueba_147_datos.lua` (ningún id ≤ 0 en lo que llega a `AlfaDatos.Agregar`; % de fuentes en 0-100).
- Verdes con `dist-b`: build, `revisar.py` sin errores, `legal.py` 0 (tras `--huellas`: cambiaron `Alfa_Datos/*.lua` y `Base.lua`, nuevo `Alfa_Recoleccion/LICENSE-VMaNGOS.txt`), `globales.py` 0; 137/138/140 mundo, 137c mundo, 137d datos, 137/138/146 pesca, 137-140 oficios, 141 materiales, 142 economía y mapa, 146 datos (juego, propios, mapa/botín), 128 interfaz, 143/145 oro, 144 econ; `prueba_botones` con `BANCO_PAGINAS=mundo,recoleccion,pesca`: 284 botones, 0 con error.
- Durante el trabajo Alfa_Manada (paquete E) estaba a medias y daba 20 errores de carga en cada escena, `fabrica.py` («mundo.capas.manada_*» los registra Manada) y una falla de `prueba_141_raton` («al soltar Mayús la guardia no revisó», del Kit): no son de B.
- Textos: ninguno nuevo para el jugador (no hay `Alfa_1.4.7-b.json`).

## Qué revisar en el juego

1. Abrir el mapa en Elwynn, Los Baldíos y Mulgore con Minería y Herboristería: salen los nodos de siempre y algunos nuevos; sin pines dobles en el mismo nodo.
2. Una zona propia de Forever (de las que en `nodos.md` dicen 0 %): siguen los nodos (de respaldo).
3. Armar una ruta de recolección, entrar en combate a medio cálculo: la página dice «Calculando…» hasta salir de la pelea y luego termina.
4. Pescar: el tiempo de la barra y de la vista mínima baja segundo a segundo, sin parpadeo.
5. Correr `/alfa mapas` una vez (y luego `tools/mapas.py`, `tools/nodos.py`, `tools/datos.py`): sube la parte «en la misma zona» de `nodos.md`.

## Para el coordinador

- Marcar en `docs/MEJORAS-1.4.7-1.5.0.md`: R15, C15, C16, O62, O65 hechas; C23 a medias (base propia primero, GatherLite de respaldo hasta el 95 %).
- `tools/legal.py` podría anotar `Alfa_Recoleccion/LICENSE-VMaNGOS.txt`, `LICENSE-CMaNGOS.md` y `COPYRIGHT-CMaNGOS.md` en `AVISOS`, y `src/Alfa_Recoleccion/BaseAlfa.lua` en `TERCEROS` (como `Alfa_Datos/*.lua`); no lo toqué (no es mío).
- `docs/notas-1.4.6/datos.md` lo reescribe `datos.py` al correrlo (la comparación con Polestar, con los datos nuevos).
