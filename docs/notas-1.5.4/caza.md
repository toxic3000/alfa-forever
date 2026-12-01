# 1.5.4, equipo B: la caza de verdad y en el mapa

Los pendientes de `docs/notas-1.5.3/desuello.md` (y de la 1.5.2).

## Qué se hizo

**1. Desollables de verdad** (`src/Alfa_Nucleo/Aprende.lua`, `src/Alfa_Nucleo/DatosPropios.lua`, `src/Alfa_Recoleccion/Desuello.lua`, `tools/datos.py`, `tools/aprende.py`)
- Solo es «desollable» lo que de verdad se desolló: lo de las bases (botín de desuello), o `ds = 1` en lo aprendido (tu hechizo de Desuello + su botín, o dos lobos de la manada). `AD.Desollables()` y `AD.Info(npc).desollable` ya no cuentan una bestia que solo viste.
- La bestia vista y sin desollar va **aparte**: `AD.DesollablesPorConfirmar()` (nuevo; las del paquete con campo 10 = 2 más las aprendidas, sin las ya confirmadas), `Ap.PorConfirmar()`, `Ap.EsDesollable(id)` → `"si" | "quizas" | nil`, `AD.Info(npc).porConfirmar`.
- **Decisión:** «Subir Desuello» sí las sigue contando, pero con **la mitad de peso** (`De.PESO_SIN_CONFIRMAR = 0.5`, encima del peso por color: una verde por confirmar vale 0,125). Así una zona de Forever con solo bestias vistas no desaparece de golpe (en el clásico casi todas las bestias se desuellan), pero una zona con criaturas confirmadas le gana a otra con el mismo número sin confirmar. Al desollar una, pasa sola a confirmada (y la manada la comparte con `1g|c`, como en la 1.5.3). Si la zona elegida tiene alguna por confirmar, el aviso lo dice: «Algunas de aquí nadie las ha desollado todavía: si una no se deja, sigue con las demás.»
- Si las bases dicen que una criatura no se desuella pero en Forever sí la desollaste, `AD.Info` y `AD.Desollables` la toman como desollable (lo que dijo el juego manda).
- `tools/datos.py` (`sumar_aprendido`): campo 10 = 1 solo con `"desollable": 1` de `aprende.py`; una bestia aprendida sin desollar va con **2** (por confirmar); lo demás 0. Si las bases ya traen la criatura con 0 y en Forever se desolló, pasa a 1 (cuenta «desollables confirmadas en el juego»). Un lector de antes solo mira el 1: **el ESQUEMA sigue en 5**. `tools/aprende.py` ya sacaba `desollable` solo de `ds = 1` (sin cambio de lógica; nota en su cabecera). Probado con un `aprendido.json` de mentira (scratchpad): bestia vista → 2, desollada → 1, humanoide → 0, base 0 + desollada → 1. **No corrí `datos.py`** (no hay `aprendido.json` con criaturas todavía).

**2. La vuelta de caza en el mapa** (`src/Alfa_Recoleccion/Desuello.lua`, `src/Alfa_Mundo/Pines.lua`, `src/Alfa_Mundo/Marcas.lua`)
- `De.Pintar()` publica la capa `recoleccion.vuelta` en `N.Pines`: un pin por coto con su número, el de ahora más grande, con brillo y `state = "focus"`; su cuadro dice «Coto 2 de 5: bestias para desollar en …», cuántas hay juntas y «La flecha va aquí ahora.» o «Clic: la flecha va a este coto.». **Clic en un coto** (mapa de Alfa o del juego) = la flecha va a ese (`De.IrA(k)`).
- Se publica al empezar la vuelta y al cambiar de coto (dentro de `apuntar`), y se quita en `De.Parar` (botón, comando, o cuando la flecha pasa a otra cosa). Nada por cuadro: `De.Vigilar` no la vuelve a publicar (la prueba lo revisa con `Pn.Version`). Con otro estilo se repinta (`K.AlCambiarEstilo`).
- **La línea**: nueva opción genérica de `N.Pines`, `op.enlaces = "vuelta" | "camino"` (`Pn.Enlaces(nombre)`; `p.enlaceFuerte` = el tramo que llega a ese pin va entero, los demás al 60 %). La dibujan:
  - el mapa del juego (`Pines.lua`, `trazarMundo`: líneas con contorno en un marco propio bajo los pines, en el mapa de la zona; se rehacen con los pines (`W.sucio`) y al cambiar la escala);
  - el mapa de Alfa (`Marcas.lua`, `enlazar` dentro de `dibujarCapa`, recortadas a la vista con margen; `Mc.Enlaces()` para el banco). La capa va en `CAPAS_MOTOR` (zoom 0) y en `SIEMPRE` (no la tapan otros pines).
  - el minimapa: **solo los pines** (la línea pediría recortarla a su orilla cada vez que te mueves; no vale el costo para 3-6 cotos que caen casi siempre fuera del minimapa).
- «Menos movimiento»: nada se anima (el resaltado es tamaño y brillo fijos), así que no hay nada que parar.

**3. La ayuda de «Avisar al poder recolectar algo nuevo»** (`src/Alfa_Recoleccion/Recoleccion.lua`, `Textos.lua`): ahora «Al subir Minería o Herboristería al nivel de otro recurso, o Desuello cuando tu zona de caza ya casi no da puntos, un aviso con «Llévame» a la zona que te conviene.» Su búsqueda también encuentra «skinning, desuello». No hay ajuste nuevo.

**Textos:** 6 nuevos (inglés en `src/Alfa_Recoleccion/Textos.lua`; el de la ayuda reemplaza al viejo), 7 traducciones en `textos/<loc>/Alfa_1.5.4-caza.json`. `textos.py estado`: lo mío completo; las 2 que faltan por idioma son del equipo A (barcos: «No te bajes en %s», «Para antes en…»).

## Archivos

`src/Alfa_Nucleo/Aprende.lua`, `src/Alfa_Nucleo/DatosPropios.lua`, `src/Alfa_Recoleccion/Desuello.lua`, `Recoleccion.lua`, `Textos.lua`, `src/Alfa_Mundo/Pines.lua`, `src/Alfa_Mundo/Marcas.lua` (CRLF conservado), `tools/datos.py`, `tools/aprende.py` (solo cabecera), `textos/<loc>/Alfa_1.5.4-caza.json`, `tools/banco/prueba_154_caza.lua` (nueva), `tools/banco/prueba_153_desuello.lua` (ajustada, ver abajo). No toqué `src/Alfa_Manada/Aprende.lua` (el mensaje `c` ya mandaba `ds` aparte del tipo).

## Prueba

`tools/banco/prueba_154_caza.lua`: (1) bestia vista ≠ desollable, va por confirmar, pesa `PESO_SIN_CONFIRMAR`, el aviso lo dice, al desollarla pasa a desollable, y el «2» del paquete; (2) la vuelta en el mapa: cotos numerados, el de ahora resaltado, enlaces «vuelta», en el minimapa, sin republicar al vigilar, el resaltado se mueve, clic en un coto, la línea en el mapa del juego (falso, como prueba_151_mapa) y en el de Alfa, todo se va al parar y cuando la flecha pasa a otra cosa; (3) la ayuda nombra Desuello (leída de los archivos que cargó el banco, `PY_ADDON_FILES`).
- `python -I tools/falla_antes.py prueba_154_caza.lua`: **sí falla con HEAD** (pasos 1, 2 y 3).
- Con el arreglo (`ALFA_DIST=dist154-b`): 4 pasos, 0 errores.

## Escenas viejas (dist154-b, todas 0 errores)

prueba_153_desuello, prueba_152_desuello, prueba_147_recoleccion, prueba_150_recoleccion, prueba_151_mapa, prueba_151_mapa_servicios, prueba_147_aprende, prueba_letras, prueba_150_mundo, prueba_140_mundo, prueba_146_datos_propios, prueba_142_economia; prueba_botones con `BANCO_PAGINAS=recoleccion` (156 probados, 0 con error, 11 sin efecto).
- **prueba_153_desuello ajustada a propósito:** en su paso 2 pedía que la bestia vista (210777) fuera «desollable» en `AD.Info` y `AD.Desollables`; ahora acepta `porConfirmar` y la busca también en `AD.DesollablesPorConfirmar` (lo nuevo lo cubre la 154).

Guardianes: `sin_polestar.py` 0, `fabrica.py` 905 rutas, 0 cambios, 0 nuevas (no hay ajuste nuevo), `revisar.py` sin errores, `trampas.py` 0 nuevas, `globales.py` 0, `latidos.py` 0.

## Para el coordinador

- `tools/mapa.py` dirá «MAPA atrasado» si cuenta funciones nuevas (`De.Pintar`, `Pn.Enlaces`, `AD.DesollablesPorConfirmar`): correr `python -I tools/mapa.py` al juntar.
- `textos/fuente.json`: corrí `textos.py fuente` para revisar y lo dejé como estaba (igual a HEAD).
- Cuando haya criaturas aprendidas: `.venv/Scripts/python -I tools/aprende.py`, `python -I tools/datos.py`, `python -I tools/legal.py --huellas`.
- `Pines.lua` y `Marcas.lua` los usa todo el mapa: el cambio solo se activa con `op.enlaces`; ninguna otra capa lo pide.

## Pendientes

- La línea de la vuelta no sale en el minimapa (solo los cotos).
- No se aprende «no se desuella»: una bestia de Forever que no se deja seguirá «por confirmar» (con media fuerza) para siempre. Se podría aprender de un hechizo de Desuello fallido sobre ella (error del juego), pero sin leer tooltips es poco fiable.
- La vuelta solo se dibuja en el mapa de su zona (en el del continente del juego, los pines salen si caen dentro; la línea también, por `enMapa`).

## Para revisar en el juego

1. «Subir Desuello» → abre el mapa (M y el de Alfa): los cotos salen con 1, 2, 3…, unidos por una línea que cierra la vuelta; el que toca está más grande y con brillo.
2. Desuella 6 en el coto o clic en la flecha: el resaltado pasa al siguiente en los dos mapas, sin parpadeos ni tirones al mover el mapa.
3. Clic en otro coto del mapa: la flecha va a ese. «Parar la vuelta» o `/alfa recoleccion parar`: los cotos y la línea se van de los dos mapas y del minimapa.
4. Con el minimapa: el coto cercano sale como un pin con su número.
5. Mira una bestia propia de Forever sin desollarla: `/dump AlfaDatos.Info(<id>)` debe decir `porConfirmar = true` y `desollable = false`; al desollarla, `desollable = true`. Su zona sigue saliendo en «Subir Desuello» y el aviso dice «Algunas de aquí nadie las ha desollado todavía…».
6. Ajustes → Recolección: la ayuda de «Avisar al poder recolectar algo nuevo» nombra Desuello y no se sale de su caja (en los 10 idiomas).

## CHANGELOG

- Español: **La vuelta de caza en el mapa:** los cotos de «Subir Desuello» salen numerados en el mapa de Alfa y en el del juego, unidos por su línea y con el de ahora resaltado (también en el minimapa). Un clic en un coto lleva la flecha ahí; al parar la vuelta todo se quita.
- Español: **Desuello más certero:** Alfa ya solo da por desollable lo que de verdad se ha desollado (tú o tu manada). Las bestias de Forever que solo has visto siguen contando, pero con menos peso, hasta que alguien las desuelle.
- Español: La ayuda de «Avisar al poder recolectar algo nuevo» ahora también habla de Desuello.
- English: **The hunting loop on the map:** "Level Skinning" spots now show up numbered on Alfa's map and the game map, joined by a line with the current one highlighted (also on the minimap). Click a spot to send the arrow there; stopping the loop clears it all.
- English: **Sharper Skinning:** Alfa now only treats as skinnable what has actually been skinned (by you or your pack). Forever's beasts you've only seen still count, but for less, until someone skins them.
- English: The help for "Alert when you can gather something new" now mentions Skinning too.
