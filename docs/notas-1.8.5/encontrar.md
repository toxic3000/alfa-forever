# 1.8.5 · frente «encontrar» (misiones más finas)

Formato: H = qué se vio, qué se hizo, KPI de → a, escena. Todas las escenas fallan con el código de antes (`tools/falla_antes.py`) salvo las baterías 8 y 9, que son guardias.

| # | H (lo visto) | Qué se hizo | KPI | Escena |
|---|---|---|---|---|
| 1 | «La misión más cerca» solo buscaba en tu mapa: una de Forever lista para entregar en otro continente nunca se ofrecía. | `Ir.MasCerca` pide el lugar «con todo» (como `Ir.Ir` desde la 1.8.2): un clic también busca en los mapas de las demás zonas (`IrMision.lua`). | misiones de Forever lejanas ofrecidas 0 → 1 de 1 | `prueba_185_mas_cerca` |
| 2 | El juego dice «tu registro está lleno» al querer tomar otra y Alfa callaba (su aviso salía al tomar, no al no poder). | `Diario.Lleno` escucha `UI_ERROR_MESSAGE` con `ERR_QUEST_LOG_FULL`: «Suelta X (porqué) y vuelve a tomarla», con «Ver cuáles». Una vez cada 20 s (`Diario.lua`). | avisos al toparse con el tope 0 → 1 | `prueba_185_registro_lleno` |
| 3 | Una misión con tiempo mostraba su cuenta atrás solo en la flecha y el recuadro, no en Mis misiones. | El renglón dice «Quedan 4 min»; mientras corre un reloj la página se repinta cada 15 s (`Pagina.lua`, lee `AlfaComodidades.TiempoMision`). | renglones con cuenta 0 → 1 | `prueba_185_mision_con_tiempo` |
| 4 | Con una misión a punto de vencer, «la más cerca» podía mandarte a otra. | La que tiene reloj con ≤ 10 min va primero (`Ir.QuePrisa`, `Ir.PRISA`). | acierta 0 → 1 (con 50 min no manda) | `prueba_185_mas_cerca` |
| 5 | «Para ti» (y los 3 renglones de Mis misiones) no miraban dónde estás. | `zonaPrimero` en `Pt.Lista`: lo de tu zona arriba, el resto en su orden, sin recalcular (`ParaTi.lua`). | primer renglón de tu zona: no → sí | `prueba_185_parati_zona` |
| 6 | Objetos de misiones ya entregadas se quedaban en las bolsas para siempre (candado de «misión» y nadie los ofrecía). | `AlfaBolsas.SobraDeMisiones(id)`: todas las misiones que lo piden entregadas, ninguna en el registro ni repetible, datos listos y no en pelea. Se quita su candado y `Sugerencias` lo ofrece (vender con su precio, o tirar si no vale) con el motivo «De una misión que ya entregaste». | objetos ofrecidos 0 → 1 | `prueba_185_objetos_sobrantes` |
| 7 | «Misiones cerca» salía dos veces en Mis misiones (línea de arriba y «Más para tus misiones»). | Sin nada listo ya no se repite abajo (`Pagina.lua` `opciones`). «Misiones de tu grupo» y «Ocultar/Ver» se dejaron: son encabezados de lo que solo sale con grupo o lo que ya estaba plegado, no botones repetidos. | «Misiones cerca» visibles 2 → 1 | `prueba_185_menos_botones` |
| 8 | Batería: 100 misiones de Forever al azar (marcadas, con siguiente punto, sin nada; listas o no). | La flecha apunta a un lugar o Alfa dice por qué; nunca «listo» sin lugar ni error de Lua. Semilla 185; `BANCO_AZAR=<n>` la cambia (probadas 1-4). | fallas 0 de 100 (74 con lugar, 26 con motivo) | `prueba_185_cien_forever` |
| 9 | Batería: el registro lleno (25). | Con 25 de 25: aviso, sugerencias (nunca una lista para entregar), «la más cerca» y el cliente siguen. | errores 0 | `prueba_185_registro_lleno` |
| 10 | El menú «Tus misiones ›» de la flecha tampoco ofrecía las de Forever lejanas. | `Ir.Cercanas` busca en todas las zonas salvo con `mismoContinente` (lo que Seguida y Peligro piden a cada rato). | ofrecidas 0 → 1; «este lado» no se contagia | `prueba_185_mas_cerca` |
| 11 | Sin lugar para ninguna, decía solo «tus misiones» en general. | Dice cuántas: «No sé dónde se hacen 2 de tus misiones…». | cuenta: no → sí | `prueba_185_mas_cerca` |

## Archivos
`src/Alfa_Rutas/IrMision.lua`, `Diario.lua`, `Pagina.lua`, `ParaTi.lua`, `Textos.lua`; `src/Alfa_Bolsas/Bolsas.lua`, `Candado.lua`, `Sugerencias.lua`, `Textos.lua`; `textos/<7 idiomas>/Alfa_1.8.5-encontrar.json` y `src/Alfa_Nucleo/Idiomas/*.lua` (generados). Escenas `tools/banco/prueba_185_*.lua` (7).

## Cómo se ve
Nada de ventanas ni botones nuevos: una línea de más en el renglón de una misión con tiempo («Quedan 4 min · …»), un botón de menos, un aviso de más al toparte con el registro lleno, y objetos viejos en «Lo que me sobra».

## Solo se ve en el juego
- Que `ERR_QUEST_LOG_FULL` sea el texto exacto que Forever da (la escena lo simula con la variable global; si el texto llega distinto, el aviso no sale).
- Que Forever dé el tiempo de una misión (`GetTimeAllowed`) y que el repintado cada 15 s no se note en la página.
- Que los datos de Alfa traigan qué misiones piden cada objeto (`PideObjeto`): para las de Forever (id ≥ 30000) no hay, así que sus objetos no se ofrecen.
- El orden por zona de «Para ti» con tu zona real.

## No hecho
- «Ocultar», «Ver» y «Misiones de tu grupo»: se conservan (arriba).
- «Si muere 2 veces» y «globo de cadena»: no eran de mi frente.
- Tablero de errores y `tools/prueba.py` entero: no se corrieron (regla del brief).
