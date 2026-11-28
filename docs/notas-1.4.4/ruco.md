# 1.4.4 — área ruco (Rutas, Combate, Mazmorras): arreglos de la revisión de la 1.4.3

Prueba: `tools/banco/prueba_144_ruco.lua` (6 pasos, 0 errores). `python -I tools/falla_antes.py prueba_144_ruco.lua`: **sí falla con HEAD** (los 5 pasos de hallazgos).
Escenas viejas que siguen sin errores: `prueba_143_combate`, `prueba_142_combate`, `prueba_143_rutas`, `prueba_142_rutas`, `prueba_141_misiones`, `prueba_143_uxb`, `prueba_127_manada`. `revisar.py`, `humo.py` y `textos.py estado` sin errores.

## 1. El jefe final nunca salía «al intento N» — REAL, arreglado
`src/Alfa_Mazmorras/Resumen.lua`. Al vencer al jefe final, Datos.lua cierra la vuelta (`Cr.Fin` la borra) antes de que Intentos.lua cuente ese jefe. Ahora el envoltorio de `Cr.Fin` recuerda la vuelta recién cerrada (`Rs.CERRADA` = 120 s) y comparte con ella la tabla `jefes`; el envoltorio de `Iv.Fin` la completa y, si la tarjeta ya salió, la pinta otra vez (`t.alfaArgs`). El historial (`ultimas[i].jefes`) guarda también los jefes de la vuelta.
- ES: El resumen al terminar una mazmorra ya dice en qué intento cayó el jefe final («VanCleef al intento 2»), y tu historial también lo guarda.
- EN: The dungeon summary now tells you on which attempt the final boss went down ("VanCleef on attempt 2"), and your history keeps it too.

## 2. «Ya tienes N en tu banco» con lo del banco de otro personaje — REAL, arreglado
`src/Alfa_Rutas/EnBanco.lua` (`Eb.Tienes`). `AlfaBolsas.EnBanco` suma los bancos de todos tus personajes (y de las dos facciones). Ahora tu banco sale de `AlfaBolsas.Cuantos` y tus otros personajes de `AlfaBolsas.QuienTiene` (sin los de la otra facción); `EnBanco` solo se usa, con tu nombre, si no hay `Cuantos`. Así «Saca del banco» ya no sale con lo que no está en tu banco, y sí sale «Tu personaje X tiene…».
- ES: «Eso ya lo tienes guardado» ya no confunde el banco de tus otros personajes con el tuyo: te dice quién lo tiene para que se lo mandes por correo.
- EN: "You already have that stored" no longer mixes up your other characters' banks with yours: it tells you who has it so you can mail it over.

## 3. «Calavera»/«Cruz» quitaban la marca — REAL, arreglado
`src/Alfa_Mazmorras/AntesDelJefe.lua` (`Aj.Seguro(marca)`) y la lista `ATRIB_SEGURO` de `src/Alfa_Nucleo/Kit/Basicos.lua` (+ `unit`, `marker`, `action`). Revisado en `referencia/.../Blizzard_FrameXML/SecureTemplates.lua`: `SECURE_ACTIONS.raidtarget` existe y con `action = "set"` solo pone la marca si el objetivo no la tiene (sin `action` es `toggle`, como `/tm`). Los botones ahora usan `{ type = "raidtarget", unit = "target", marker = 8|7, action = "set" }`. Se actualizó el paso 42/48 de `prueba_143_combate.lua` (pedía `/tm 8`).
- ES: Los botones «Calavera» y «Cruz» ante un jefe ya no le quitan la marca a tu objetivo si ya la tenía: solo la ponen.
- EN: The "Skull" and "Cross" buttons before a boss no longer remove the mark if your target already has it: they only set it.

## 4. Un jefe que empezó sin ti se pegaba a tu siguiente pelea — REAL, arreglado
`src/Alfa_Combate/Resumen.lua`. `Rs.jefeAhora` lleva la hora (`t`); en ENCOUNTER_END se anota `fin` y, si no estás peleando, se olvida. En `Rs.Termina` no cuenta si el encuentro terminó antes de que empezara tu pelea o si es de hace más de `Rs.JEFE_CADUCA` (20 min).
- ES: Si el grupo peleaba con un jefe mientras estabas caído o lejos, tu siguiente pelea normal ya no se guarda como «tu mejor ante ese jefe».
- EN: If your group fought a boss while you were dead or away, your next regular fight is no longer saved as "your best against that boss".

## 5. «Lo último que te pegó» sin isDeadly — REAL, arreglado
`src/Alfa_Combate/Caida.lua` (`Ca.UltimoGolpe`, `mayorDe`), textos en `src/Alfa_Combate/Textos.lua` y `textos/<loc>/Alfa_1.4.4-ruco.json`. DamageMeterDocumentation: `combatSpells` es «aggregated data for all spells of the same ID», sin orden de tiempo garantizado; el último de la lista no es lo último que te pegó. Ahora: un golpe mortal del registro de tu muerte (`Deaths`, `isDeadly`) es «El golpe final»; sin él, el que más te pegó en ese registro, dicho «Lo que más te pegó al caer: …»; del daño recibido de toda la pelea no se inventa golpe final (los tres golpes ya lo dicen). Textos viejos «Lo último que te pegó: …» reemplazados (EN «What hit you hardest as you fell: …»). Se actualizó el paso 5 de `prueba_143_combate.lua`.
- ES: «¿Qué me tumbó?» ya no adivina el último golpe: te dice el golpe final cuando el juego lo sabe y, si no, lo que más te pegó al caer.
- EN: "What took me down?" no longer guesses the last hit: it shows the killing blow when the game knows it, and otherwise what hit you hardest as you fell.

## Para CLAUDE.md
- **1.4.4 (ruco):** `combatSpells` del medidor viene sumado por hechizo, sin orden de tiempo: nunca «el último de la lista». La calavera/cruz va con `{ type = "raidtarget", unit, marker, action = "set" }` (el Kit pasa `unit/marker/action` en `ATRIB_SEGURO`); `/tm` es un interruptor. «Tu banco» = `AlfaBolsas.Cuantos` (3.er valor); `AlfaBolsas.EnBanco` suma todos los personajes. Mazmorras: `Cr.Fin` corre antes que `Iv.Fin` en el jefe final; Resumen.lua guarda la vuelta cerrada (`Rs.CERRADA`) y repinta. Combate: `Rs.jefeAhora` con `t`/`fin`, `Rs.JEFE_CADUCA`.

## Para probar en el juego
- Caer ante el jefe final y luego vencerlo: la tarjeta dice «Jefe al intento 2».
- Con el objetivo ya marcado con calavera, clic en «Calavera»: la marca se queda.
- Una misión que pide algo que solo tiene un alt en su banco: dice «Tu personaje X tiene…», no «en tu banco».
