# Frente «comercio» (1.8.7: bolsas, oficios y oro)

Todas hechas (13 de 13, 11 mejoras y 2 de la batería). Cada escena `tools/banco/prueba_187_*.lua` falla con HEAD (`falla_antes.py`) y pasa ahora.

| # | H (dato y archivo) | Qué se hace | KPI de → a | Escena |
|---|---|---|---|---|
| C1 | `r.p/r.h/r.b` de cada reino: ~171 KB en miles de entradas de tabla (`Comercio/Precios.lua`) | Se guardan como tres textos por reino (`«12345=100,2000,1,1;»`), se abren al primer `M.Datos()` y se cierran en `PLAYER_LOGOUT` (`M.AbrirDatos/CerrarDatos`). El tope de 4000 precios no se tocó; lo viejo en forma de tabla se queda como estaba | entradas de tabla 5 300 → 3 (por reino); lo guardado −26 % (200 → 147 KB con el mismo contenido); abrir 5 300 entradas < 25 ms | `prueba_187_precios_texto` |
| C2 | `MAX_LISTA = 120` en `Subastas.lua`; la subasta deja 200 | Tope a 200; y `Su.Todas()` guarda su lista ordenada mientras nada cambie (antes armaba y ordenaba las 200 en cada pregunta) | subastas contadas con 200 puestas: 120 → 200; 200 preguntas por objeto: 152 ms → 3 ms | `prueba_187_subasta_200` |
| C3 | Aviso de «cartas que vencen» sin cifras (`Buzon.lua`) | Dice lo que valen (`AlfaComercio.ValorNeto`, la cuenta única) | aviso con el valor: no → sí | `prueba_187_correo_vence` |
| C4 | Una carta que vence hoy se dice igual que una a 2 días | «N vencen en menos de un día» y esas van primero (`primero = true`) | cuántas vencen hoy en el aviso: no → sí | `prueba_187_correo_vence` |
| C5 | Solo avisaba si abrías el buzón | Al abrirlo apunta (por personaje, en la cuenta) cuándo vence la primera, cuántas y lo que valen; al entrar al juego, un aviso al día si a algún personaje suyo le vence una en menos de 2 días (`Bz.Apuntar/PorVencer/AvisarAlEntrar`). Nada de mensajes a la subasta | avisos de buzón sin abrirlo: 0 → 1 al día | `prueba_187_correo_vence` |
| C7 | «Tomar todo» decía piezas y oro | Y lo que valía lo recibido: «Lo que tomaste vale unos X» | resumen con valor: no → sí | `prueba_187_correo_vence` |
| C8 | «Lo que sale al desencantar» solo se marcaba al abrir `/alfa confirmar` | `Sd.Desencanto` pide a `N.RevisarPorProbar` (fuera de combate, con respiro): se marca sola al 3.er desencanto | marcada sin abrir nada: no → sí | `prueba_187_confirmar_solo` |
| C9 | Igual con «La vuelta de oro contra lo que calculó Alfa» | `VueltaOro.Cerrar` lo pide cuando la vuelta sirve para medir (una línea en `Alfa_Rutas/VueltaOro.lua`) | marcada sola: no → sí | `prueba_187_confirmar_solo` |
| C10 | «Vender y subastar» nunca abierta; el panel junto a la subasta no decía lo que te queda | Una línea en el panel del juego: «Si se vende a ese precio, te quedan unos X c/u tras la comisión», o «Ojo: el comerciante te da X c/u y aquí te quedarían Y» | línea del neto: 0 → 1 | `prueba_187_en_su_ventana` |
| C11 | «Pescar» nunca abierta; el aviso de la caña no decía el valor | El aviso de lo que sacaste termina con «vale ~X» (`Pesca/Registro.lua` `M.ValeCaptura`, cuenta de Comercio) | aviso con valor: no → sí | `prueba_187_en_su_ventana` |
| C12 | «Juntar» nunca abierta; el cuadro del nodo en el mapa no decía su valor | «Lo que da vale unos X cada uno» (`Recoleccion/Pines.lua`, `R.ValorObjeto`) | línea de valor en el cuadro: no → sí | `prueba_187_en_su_ventana` |
| B1 | Batería: la subasta con 200 objetos | Escena: 200 subastas (20 vendidas) + 200 precios: las cuenta todas, **1** mensaje a la subasta, 0 marcos nuevos, 0 errores, sin volver a contar lo vendido en una segunda visita | — | `prueba_187_subasta_200` |
| B2 | Batería: el correo que vence | Escena: buzón de 60 cartas (4 hoy, 8 a 2 días): **1** aviso al abrir, 0 marcos, 0 mensajes a la subasta, 0 errores; aviso al entrar y su tope de uno al día; Tomar todo con valor | — | `prueba_187_correo_vence` |

## Cómo se ve

- C10: debajo de «La última vez lo pusiste…» del panel junto a la subasta, una línea en gris; en ámbar si el comerciante paga más.
- C11: la segunda línea del aviso de captura, p. ej. «12 de 50 para la siguiente maestría · vale ~19p 95c».
- C12: una línea azul clara bajo «Requiere Minería (65)».
- C3/C4/C5: el mismo aviso de siempre («N cartas con objetos vencen pronto», con «Tomar todo»), con una o dos frases más; al entrar al juego, un aviso nuevo («Una carta vence pronto») con «Comercio > En el juego».

## Solo se ve en el juego

- C1: que el tiempo de abrir (≈ 5–8 ms por 8 000 entradas en el banco) no se note al entrar, y el tamaño real de `Alfa.lua` en `SavedVariables` tras salir (esperado ≈ 171 → ≈ 125 KB de precios).
- C5: que `GetInboxHeaderInfo` dé los días como en el banco (decimales) en Forever.
- C2: el tope real de subastas por personaje en Forever (si fuera mayor de 200, se vería otra vez cortado).
- C8: que el hechizo y el botín de desencantar lleguen como la sonda espera (lo ve `/alfa comercio cifras`).

## Archivos

`src/Alfa_Comercio/{Precios,Subastas,Buzon,Sondas,Vender,Textos}.lua`, `src/Alfa_Pesca/{Registro,Barra,Textos}.lua`, `src/Alfa_Recoleccion/{Pines,Textos}.lua`, `src/Alfa_Rutas/VueltaOro.lua` (una línea), `textos/<7 idiomas>/Alfa_1.8.7-comercio.json`, escenas `tools/banco/prueba_187_{precios_texto,subasta_200,correo_vence,confirmar_solo,en_su_ventana}.lua`.

## Notas

- Sin ajustes ni mensajes nuevos (no hizo falta `indice_ajustes`, `ajustes_vivos` ni `mensajes`). `trampas.py`, `--secretos`, `valor.py`, `textos.py aldia` limpios; `revisar.py` sin errores (sus dos avisos de texto son de antes y no son de comercio).
- Corridas con el cambio, todas bien: `prueba_128/129/142/143/170/172/137/145` de comercio, `prueba_140_dia`.
- `ValorNeto` no se duplicó: el buzón, el aviso de pesca y el cuadro del nodo leen la misma cuenta.
