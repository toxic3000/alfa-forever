# 1.5.1 — Equipo E: corrida de bugs y mejoras visuales del Kit

Prueba nueva: `tools/banco/prueba_151_bugs_visual.lua` (11 pasos). Con el código de
HEAD falla en cada paso de bug y de lo visual (`python -I tools/falla_antes.py
prueba_151_bugs_visual.lua`: «sí falla con HEAD»); con el de ahora, 0 errores.
Revisión nueva: `tools/latidos.py` (enganchada a `tools/prueba.py`, línea `LATIDOS:`).

## Bugs arreglados

1. **Recompensas a medias** (`src/Alfa_Comodidades/Recompensas.lua`, `Rc.Leer`): cuando
   una pieza se puede usar pero no es mejora, `N.Equipo.EsMejora` da solo `false` (sin
   cuánto); `c.delta` quedaba nil y la lista «a medias»: tras 3 reintentos no se tomaba
   nada (`qol.rewardAutoPick`) ni salía el aro (`qol.rewardHighlight`). Ahora el cuánto
   sale del juicio (`r.delta`) y solo falta de verdad si el juicio tampoco lo sabe.
   La simulación de `prueba_150_comodidades.lua` ya es fiel (lo que no es mejora da solo
   `false`); la prueba nueva usa el `EsMejora` de verdad con `Comparar` simulado y llega
   de punta a punta hasta `GetQuestReward`.
2. **El salero siempre «listo»** (`src/Alfa_Inicio/Ficha.lua`, `Fi.Recargas`): el
   `pcall(function() return C and C.f and C.f(id) end)` cortaba a un valor. Llamada directa.
3. **Lya en «Cuando la llame»** (`src/Alfa_Lya/Cerebro.lua`, `K.AvisoPorLya`): ya no dice
   los avisos de Alfa, tampoco los `pedido` (un clic en Alfa es pedirle a Alfa, no llamar
   a Lya); salen como aviso de siempre.
4. **«Prepárame» sin la misión** (`src/Alfa_Mazmorras/Datos.lua`, `extremo`): uno con
   lugar le gana siempre a uno sin lugar (antes, sin `D.Aqui()`, el primero sin lugar se
   quedaba en `misionesCache`).
5. **Nivel secreto = 1** (`src/Alfa_Builds/Equipo.lua`): `E.MiNivel()` (el último legible,
   o el de `N.Equipo.Jugador()`), en `PuedeDosArmas`, en el trabajo de «el mejor equipo» y
   en `E.Resultado` (antes, en mazmorras, la caché nunca servía). El resto de
   `tonumber(leer(...))` de mis carpetas da nil con un secreto y cada uno tiene su respaldo
   (no cuenta 1): se quedan.

## Visual

6. **Colores del Kit:** token nuevo `info` (Kit/Tokens.lua, `DEL_TEMA.info = "npc"`, un azul
   claro legible; también en `DISENO_A`). `Curacion/Mana.lua`: los % con
   `peligro`/`aviso`/`info`, el título con el acento de verdad y `textoSuave`, el fondo
   del Kit; `Curacion/SinBuff.lua` y el punto de buffo de `Curacion/Marcos.lua`
   (`azulBuff()`) con `info` y repintado (`K.Pintar`). `Kit/Piel.lua` (`Pi.JuegoEstado`):
   la barra verde del Clásico usa el `exito` del Kit con daltonismo.
   **A propósito sin cambiar:** `Marcos.lua` ~361/363/650/1521 (nombre blanco y estado
   gris claro con contorno sobre la barra de color de clase: el contraste es contra la
   barra, no contra la ventana; con un estilo claro el texto del Kit sería oscuro sobre la
   barra). El `ROJO` del tanque bajo sigue fijo (no estaba en la lista; candidato a
   `peligro` en otra versión).
7. **«Menos movimiento»:** con `K.Latir` `Combate/MarcaMision.lua`, `Comodidades/MapaVuelo.lua`,
   `Curacion/Peligro.lua`, `Inicio/Inicio.lua` (la pista del lobo). Lya (`Lya/Lya.lua`): no
   brinca ni corre ni cruza la pantalla al llegar (la pose sí); `Lya/VentanaTemporada.lua`: el
   lobo no sube (el fundido sí). `Inicio/Avisos.lua:120` es solo un fundido: se queda.
   El reloj de cuadros de Lya (`reloj.grupo`, una animación vacía que no se ve) lleva
   `-- latido: ok`. Lo del coordinador (`K.Latir` en Bolsas, Rotación, Marcos, Lya, Vuelo,
   Basicos y el aviso de Ventanas) se queda; la revisión nueva lo cubre (con HEAD marca 17).
8. **Esquinas:** `Builds/Lienzo.lua` `corte = 2` → `K.CORTE.casilla`. `Mazmorras/Piezas.lua`
   `corte = 0` es a propósito (el arte de la mazmorra es cuadrado): con comentario.
9. **`K.OPACIDAD = { hud = 0.85, tarjeta = 0.92, velo = 0.6 }`** (Kit/Tokens.lua). Usado en
   Combate (Ventana, Panel, Rotación, MarcaMision, Corte, Detalle, Reacciones, Resumen),
   Comodidades (Info, Misiones), Curación (Mana, SinBuff, el asa de Marcos).
   **Para el coordinador (otros equipos):** `motor/Alfa/Nav/Arrow.lua:747` (0.9) y `:1389`
   (0.92) → `K.OPACIDAD.tarjeta`; `motor/Alfa/Nav/Alerts.lua:126` (0.94) → `tarjeta`;
   `src/Alfa_Rutas/Rastreador.lua:1301` (0.94) → `hud` o `tarjeta` (el rastreador se queda
   en pantalla: `hud`); `src/Alfa_Mundo/Trayecto.lua:801` (0.92) → `tarjeta`.
10. **Título largo de página** (`Kit/Armazon.lua`, `Ar.EncajarTitulo`, llamado desde
    `acomodarCabezaPagina`): deja lugar al «?» de Lya (`Ar.LUGAR_AYUDA`), baja de `pagina`
    (22) a `display` (18) (`Ar.ROLES_TITULO`) y si ni así cabe se corta con «…»
    (`SetWidth`). Anota `f.psTituloRol` y `f.psTituloCabe`.
11. **`tools/latidos.py`:** cada `X:SetLooping("BOUNCE"|"REPEAT")` de `src/`, y los campos
    donde se guarda, debe arrancar con `K.Latir` o con la guarda (`MenosMovimiento` /
    `reduceMotion`) en la misma línea o hasta 3 antes; un caso a propósito lleva
    `-- latido: ok`. Trae su autoprueba (lo viejo falla, lo nuevo y un fundido pasan).
    **Hoy marca 2 de otros equipos** (por eso `prueba.py` dirá LATIDOS: 2 hasta que se
    arreglen): `src/Alfa_Mundo/Marcas.lua` (~1020, `if not ag:IsPlaying() then ag:Play() end`
    → `N.Kit.Latir(ag)`) y `src/Alfa_Vista/Filtros.lua:134` (`animGrano` → `K.Latir(animGrano)`
    o la guarda).

## Escenas que corrí (ALFA_DIST=dist151-e)

Todas con 0 errores: prueba_151_bugs_visual, prueba_150_comodidades (con la simulación fiel),
prueba_142_ficha, prueba_150_ux_ficha, prueba_129_lya, prueba_143_lya, prueba_143_combate,
prueba_131_combate, prueba_143_uxa, prueba_147_mazmorras_combate, prueba_148_d_mazmorras,
prueba_149_d_mazmorras, prueba_150_datos_mazmorras, prueba_150_datos_builds, prueba_149_d_bolsas,
prueba_150_ventana, prueba_150_ventana_a/b/c, prueba_140_ventana, prueba_150_rendimiento_paginas,
prueba_150_paridad146, prueba_143_manada, prueba_149_f, prueba_147_c, prueba_150_carga_entrada,
prueba_141_raton, prueba_150_o3b_marcos, prueba_150_idiomas, prueba_letras, prueba_botones.
Herramientas: revisar.py sin errores, textos.py estado (0 faltan; no hay textos nuevos para
el jugador, por eso no hay `Alfa_1.5.1-bugs.json`), fabrica.py 0 cambiadas, globales.py 0.
`falla_antes.py`: los 10 pasos de la prueba nueva fallan con HEAD.

## Pendiente

- Los 2 latidos de otros equipos y las 5 opacidades de otros equipos (arriba).
- `ROJO` del tanque bajo en `Curacion/Marcos.lua` → `peligro` (daltonismo), en otra versión.
- `src/Alfa_Rutas/Recompensa.lua` (no es mío) lee `EsMejora` igual que Comodidades; ahí no
  marca la lista a medias, pero su `delta` de lo que no es mejora queda nil (solo ordena por puntos).

## Para revisar en el juego

1. Entregar una misión con dos recompensas, una que puedes usar pero no es mejora y otra
   que sí: con «Tomar la mejor recompensa» la toma sola; sin él, sale el aro en la mejora.
2. Usar el salero (o una piedra de transmutación) y abrir tu ficha (`/alfa ficha`): la
   recarga dice cuánto falta, no «lista».
3. Lya en «Cuando la llame»: los avisos de Alfa salen en su tarjeta de siempre, no en el globo.
4. En un grupo con curanderos y «Modo para daltonismo»: los % de maná en naranja/amarillo/azul;
   con «Menos movimiento», nada late ni brinca (el lobo de Hoy, Lya, la marca del mapa de vuelo).
5. Ajustes en alemán o francés con la barra lateral: un título largo no tapa el «?».
6. Un guerrero o cazador dentro de una mazmorra: las flechas de mejora de armas de una mano
   siguen como fuera.

## Para el CHANGELOG

- ES: «Tomar la mejor recompensa» y el aro de la mejor ya funcionan aunque una de las piezas
  no sea mejora para ti.
- EN: "Take the best reward" and the best-reward ring now work even when one of the items isn't an upgrade for you.
- ES: Tu ficha ya dice cuánto le falta a la recarga del salero.
- EN: Your character sheet now shows the real cooldown of the salt shaker.
- ES: Con Lya en «Cuando la llame», los avisos de Alfa salen en su tarjeta y no en el globo de Lya.
- EN: With Lya set to "When I call her", Alfa's notices show in their usual card instead of Lya's bubble.
- ES: «Prepárame» ya incluye las misiones de mazmorra cuyo primer contacto no tenía lugar en el mapa.
- EN: "Get me ready" now includes dungeon quests whose first giver had no spot on the map.
- ES: Dentro de mazmorras, Alfa ya sabe tu nivel para juzgar armas y equipo.
- EN: Inside dungeons, Alfa now knows your level when judging weapons and gear.
- ES: Modo para daltonismo y estilos: el maná del grupo, el punto de buffo y la barra del estilo Clásico siguen tus colores.
- EN: Color-blind mode and styles: group mana, the buff dot and the Classic style bar now follow your colors.
- ES: «Menos movimiento» ahora calma también a Lya, la pista del lobo en Hoy, el mapa de vuelo y las marcas de misión y de peligro.
- EN: "Reduce motion" now also calms Lya, the wolf hint on Today, the flight map and quest/danger highlights.
- ES: Los títulos largos de las páginas (alemán, francés) se ajustan en vez de encimarse.
- EN: Long page titles (German, French) now shrink to fit instead of overlapping.
