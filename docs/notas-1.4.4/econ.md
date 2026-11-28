# 1.4.4 — econ (Comercio, Bolsas, Recolección): arreglos de la revisión

Prueba: `tools/banco/prueba_144_econ.lua` (5 pasos + ratón). `falla_antes.py`: sí falla con HEAD en los 5 pasos.
Sin textos nuevos para el jugador (nada que traducir).

## 1. Limpieza de precios: «invalid key to 'next'» (real)
`M.Podar` (dentro de `M.Tarea`, cede con `M.Ceder`) borraba claves en `pairs(r.p)`/`pairs(r.h)` y cedía; mientras cedía, `M.Anotar`/`M.Historia` metían ids nuevos → rehash → `next` sobre una clave ya borrada: error de Lua al abrir la subasta y la poda quedaba a medias (800 de 1000 sin limpiar en la prueba).
Arreglo: `claves(t)` toma la lista antes de recorrer `d.reinos`, `r.p` y `r.h`; cada entrada se vuelve a leer al llegar (si se fue mientras cedía, se salta). `src/Alfa_Comercio/Precios.lua`.
- ES: Abrir la subasta mientras Alfa ordenaba tus precios guardados ya no da un error de Lua, y la limpieza termina completa.
- EN: Opening the auction house while Alfa was tidying your saved prices no longer throws a Lua error, and the cleanup finishes.

## 2. Tope de «¿Siempre a la mano?» (real)
`podarResto` dejaba 150 en `reponerVistos` borrando los ids más bajos (materiales básicos). Ahora ordena por la última visita (`v[2]`) y, a la par, por id.
Además (mismo bug de fondo): `visita` en `Reponer.lua` era un contador que volvía a 0 en cada sesión, así que «última» no servía para ordenar y la 1.ª visita de hoy se confundía con la 1.ª de ayer (no contaba como visita distinta). Ahora la visita lleva la hora: `visita = max(visita + 1, time())`. `src/Alfa_Comercio/Precios.lua`, `src/Alfa_Comercio/Reponer.lua`.
- ES: «¿Siempre a la mano?» ya no olvida los materiales que más compras; lo que se olvida es lo que hace más que no compras, y comprar lo mismo en dos días distintos sí cuenta como dos visitas.
- EN: "Always on hand?" no longer forgets the materials you buy most; it forgets what you haven't bought in the longest time, and buying the same thing on two different days now counts as two visits.

## 3. Reaparición de nodos de 1 minuto (real)
Varias recolecciones del mismo nodo vivo (hierbas juntas, veta dos veces, tras pelear) o del mismo banco de peces contaban como «volvió» (piso de 60 s) → reaparición de 60–90 s, pines tenues y ruta mal.
Arreglo: `R.HUECO_MIN` 60 → 240 s; los bancos de pesca no se miden (`anotarNodo`, `tipo ~= "pesca"`); lo medido con el piso viejo (`e.min < HUECO_MIN`) se ignora en `R.Reaparece` y se reinicia en la siguiente medida. `src/Alfa_Recoleccion/Nodos.lua`.
- ES: Recolectar varias veces seguidas el mismo nodo (o pescar en el mismo banco) ya no hace creer a Alfa que reaparece en un minuto: los pines tenues y la ruta vuelven a esperar lo justo.
- EN: Gathering the same node several times in a row (or fishing the same pool) no longer makes Alfa think it respawns in a minute: faded pins and routes wait the right time again.

## 4. Bolsas encima del banco del juego con otra escala (real)
`encima`/`V.ApartarDe` mezclaban `GetRect` de BankFrame (unidades de UIParent) con el de las ventanas de Alfa (`K.ConEscala`, 0,8–1,3) y ponían el desplazamiento en unidades de UIParent en una ventana con su propia escala.
Arreglo: `rectUI(f)` = `GetRect` × `f:GetEffectiveScale() / UIParent:GetEffectiveScale()`; todo se compara en unidades de UIParent y el `SetPoint` se divide entre la escala de la ventana. `src/Alfa_Bolsas/Ventana.lua`. La prueba simula la escala con `GetEffectiveScale` (el banco de pruebas no la aplica a `GetRect`): 0,8 en dos posiciones (una que la versión vieja ni detectaba) y 1,3.
- ES: Con la escala de las ventanas de Alfa cambiada, tus bolsas vuelven a hacerse a un lado del banco del juego en vez de quedar encima.
- EN: With Alfa's window scale changed, your bags step aside from the game's bank again instead of covering it.

## 5. Mayús al abrir el comerciante (real)
`Gr.Ofrecer` corre 1 s después de `MERCHANT_SHOW` y preguntaba `Q.Shift()` entonces; quien abrió con Mayús (el motor se salta vender y reparar) ya la había soltado → Alfa creía que el motor lo hizo y no ofrecía nada.
Arreglo: `conMayus` se anota en `MERCHANT_SHOW` (`Gr.AbrioConMayus()`); `motorVende/motorRepara` usan eso. `src/Alfa_Comercio/Grises.lua`.
- ES: Si abres al comerciante con Mayús para que no venda solo, Alfa ahora sí te ofrece «¿Vendo los grises y reparo?» con un clic.
- EN: If you open a vendor holding Shift so nothing sells on its own, Alfa now does offer "Sell grays and repair?" with one click.

## Para CLAUDE.md
- **1.4.4 econ:** una tarea que cede (`M.Ceder`) nunca recorre con `pairs` una tabla que otro puede llenar mientras tanto: toma la lista de claves antes. Comparar rects de marcos con escala distinta: en unidades de UIParent (`GetRect × GetEffectiveScale / UIParent:GetEffectiveScale`, `rectUI` en Bolsas/Ventana.lua). Mayús se lee al abrir (`MERCHANT_SHOW`), no cuando sale el aviso. Reaparición de nodos: piso de 4 min, sin bancos de pesca. `reponerVistos[id][2]` es una hora (`time()`).

## Para probar en el juego
- Abrir la subasta justo al entrar (con muchos precios guardados): sin error de Lua.
- Escala de Alfa en 0,8 o 1,3, bolsas encima del lugar del banco, «Banco del juego»: las bolsas se apartan.
- Abrir un comerciante con Mayús, soltarla: sale «¿Vendo los grises y reparo?».
