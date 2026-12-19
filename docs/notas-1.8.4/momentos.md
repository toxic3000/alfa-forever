# 1.8.4 · frente «momentos» (sin tirones cuando todo pasa a la vez)

Medido con `tools/banco/lento.lua` (PC lenta: todo cuesta x2, reloj con el costo de cada marco, textura, texto y llamada) y la cuenta real
(`BANCO_CUENTA_COPIA=cuenta_actual`). `BANCO_LENTO=3` prueba una PC aún más lenta. Ms = PC x2.

| # | H (hipótesis) | Hecho | KPI (de → a) | Escena |
|---|---|---|---|---|
| 1 | El PLAYER_ENTERING_WORLD de 157 ms (#25) | la recogida de basura de la primera pantalla de carga era `collectgarbage("collect")` de un jalón: ahora `M.RecogerPorPartes` (128 KB por cuadro, espera en pelea) y la base limpia se anota al acabar (`Nucleo/Medidas.lua`) | PLAYER_ENTERING_WORLD 128 → 6 ms | `prueba_184_basura` |
| 2 | Bolsas casi llenas: el primer BAG_UPDATE_DELAYED se come el cuadro | `G.Titulo(id)` le preguntaba el nombre de zona al mapa en cada `G.Actual()` (y se llama por paso de tu guía): ahora una vez por guía (`Alfa_Rutas/Motor.lua`) | preguntas al mapa en 1 000 `G.Actual()`: 1 000 → 0; armar ParaDespues en frío: 319 → 0; primer BAG_UPDATE_DELAYED con 3 libres: 2 034 → 443 ms (el resto es carga de datos, una vez) | `prueba_184_titulo` |
| 3 | PLAYER_LOGIN junto con ~40 partes de Comodidades | las partes se arman ~6 ms por cuadro en el mismo orden (`Alfa_Comodidades/Comodidades.lua`; `BANCO_COMODIDADES_JUNTAS` las junta) | PLAYER_LOGIN 72 → 50 ms | `prueba_184_entrada` |
| 4 | Batería (a) «PC lenta» | `lento.lua` + una sesión: entrar, Hoy, Talentos/Planes, bolsas llenas (dos veces), pelea, nivel, pantalla de carga, comerciante; con un tirón puesto a propósito para ver que ve | con HEAD falla (pantalla de carga 136 ms) | `prueba_184_pc_lenta` |
| 5 | Batería (b) tope por página | las 32 páginas, primera y segunda apertura, incluidas las que nunca abres (Bolsas, Juntar, Pescar, Vender y subastar, Talentos, Lya, Combate, Para ti, Curación); una página nueva no tiene excepción | solo Talentos (66) e Inicio (44) pasan de 40; sus topes quedan anotados | `prueba_184_paginas` |

## Medido y NO arreglado (no se reprodujo o es de otro frente)
- Curación por partes tras la pantalla de carga: era un efecto de la basura (#1); se probó por partes y se quitó (sin ganancia aparte).
- «Lo que te debe tu clase» por partes (`builds.debe`) y `mazmorras.nombresEntrar`: en el banco cuestan 10 y 11 ms (x2); con HEAD no falla la prueba, así que no se tocaron. Falta verlos en el juego con `/alfa rendimiento`.
- Subir de nivel ya se reparte con `N.TrasNivel`/carriles: 2-7 ms. Banco: 5,7 ms. Planes (`rutas.planes`, «Mi primera montura») ya estaba arreglado en la 1.7.9.
- Primer abrir de la ventana de bolsas ~53 ms y MERCHANT_SHOW ~76 ms con 100 objetos (AlVender → Reparto): candidatos para la 1.8.5.
- Enciclopedia, Botín, datos y guías de oficio: frente «datos», no se tocó.

## Solo se ve en el juego
La basura y PLAYER_LOGIN dependen de cuánta memoria tengas: `/alfa rendimiento` debe dejar de mostrar PLAYER_ENTERING_WORLD (#49/#25) arriba.
