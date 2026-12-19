# 1.8.7 frente «bolsas»: lo hecho

Pruebas: `tools/banco/prueba_187_*.lua` (ayuda: `bolsas187.lua`). Todas pasan con el código de ahora; las de arreglo fallan con el de antes (`falla_antes.py`). Las baterías de centinela (banco, secretas) pasan con los dos: guardan lo que nunca debe pasar.

| # | H (dato y archivo) | Qué se hizo | KPI | Escena |
|---|---|---|---|---|
| 1 | Cerrar al comerciante daba ~28 ms: invalidaba el análisis (`Sugerencias.lua`, `MERCHANT_*`, y `AlVender` pedía «fresco» al abrir) | El comerciante abierto o cerrado no invalida. «Fresco» solo repite el análisis si algo pudo cambiar (`S.Tocar/S.Fresco`) | análisis por visita al comerciante: 2 → 0 | comerciante_sin_repetir |
| 2 | La franja de «bolsas llenas» solo decía «Quedan 2 casillas libres» | Dice también lo primero que soltar y su precio: «2 libres · Primero: X · 5 pl» (solo si cabe entero; si no, lo de antes) | datos en la franja: 1 → 3 | franja_primero |
| 3 | Con precios aún sin leer decía «no llevas nada que convenga vender» (falso) | Cuenta los sin precio (`est.sinPrecio`), los pide al juego y lo dice: «Aún no sé el precio de 20 objetos» | mentiras en el aviso con 20 sin leer: 1 → 0 | precio_sin_leer |
| 4 | 6 piezas y ninguna ofrecida: faltaba verlo en el comerciante | Flecha verde de mejora en lo que vende el comerciante (`Mejoras.lua`, mismo cálculo y mismo ajuste `gear.bagArrows`; página de la tienda, no en «Recompra») | piezas con flecha en el comerciante: 0 → todas las que sirven | flechas_comerciante |
| 5 | Un saqueo (40 cambios en 2 s) repetía el análisis entero por cada uno (29-35 ms en el juego) | Cambio «suave» (`S.Invalidar(true)`): si hubo un análisis hace menos de 1,5 s se sirve ese y se repinta al acabar el reposo; lo «duro» (marcas, candado, fresco) sigue al instante | análisis tras 40 cambios: 40 → 2; cuadro más largo en la batería: 135 → 67 ms (reloj del banco) | bateria_bolsas_llenas |
| 6 | Batería «las bolsas llenas» | Sin errores, sin cuadro > 150 ms, sin marcos nuevos tras 6 aperturas | marcos nuevos por ciclo: 0 | bateria_bolsas_llenas |
| 7 | Batería «el banco con 200 objetos» | 3 pestañas, 201 casillas pintadas, evento de abrir y cuadros bajo tope, 5 ciclos sin fugas | evento de abrir 29 ms; cuadro más largo 20 ms (tope 120/150) | bateria_banco_200 |
| 8 | Batería «bolsas llenas dentro de una mazmorra con secretos» | Enlaces en secreto en bolsas y comerciante: sin errores; al salir vuelve a ver todo | errores: 0 | bateria_bolsas_secretas |
| 9 | El botón «Vender» no decía cuánto te dan | Su cuadro suma «Te dan unos X» (misma cuenta que la venta: `S.ChatarraAhora`) | precio visible antes de vender: no → sí | vender_cuanto |
| 10 | Al saquear faltaba el vistazo de qué te sirve | Flecha verde en la pieza del botín del juego que te sirve (`LootButtonN`, `GetLootSlotLink`) | 0 → flecha en cada pieza útil | flechas_botin |

## No hecho
- **Primera apertura de la ventana de bolsas (~63 ms en `acomodar`)**: no se tocó. Sin medir en el juego no sé qué parte pesa (el banco de pruebas lo mide ~20-30 ms) y partir `acomodar` por pedazos sin poder verlo es un riesgo para las bolsas en pelea. Queda apuntado: medir con `/alfa rendimiento` y partir por secciones.
- **Análisis de Sugerencias al cerrar el comerciante (~28 ms)**: cubierto por 1 y 5.
- **«Lo útil de la página Bolsas en la ventana»**: la ventana ya trae la franja, «Ordenar», atajos y comparar; lo que faltaba era el precio de lo primero y de la venta (2 y 9).

## Textos nuevos (7 idiomas: `textos/<loc>/Alfa_1.8.7-bolsas.json`)
«Aún no sé el precio de %d objeto(s)…», «Primero: %s (no se vende)», «Primero: %s · %s», «%d libres», «Te dan unos %s.»

## Archivos
`src/Alfa_Bolsas/Sugerencias.lua`, `src/Alfa_Bolsas/Ventana.lua`, `src/Alfa_Comodidades/Mejoras.lua`, `textos/*/Alfa_1.8.7-bolsas.json`, `tools/banco/bolsas187.lua`, `tools/banco/prueba_187_*.lua`.

## Solo se ve en el juego
- La franja con «Primero: …» (cabe o no según el nombre y la letra).
- La flecha en el comerciante y en el botín (las ventanas del juego de Forever: si sus botones se llaman distinto, no sale y no da error).
- Los milisegundos reales de 1, 5 y de abrir el banco.
