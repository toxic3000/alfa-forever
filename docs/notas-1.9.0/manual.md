# 1.9.0, frente «manual y pulido»

Rama `worktree-agent-a6ef6d664d0eed0c1`, sobre «Alfa 1.8.9». Quien actualiza va de la 1.8.1 directo a la 1.9.0.

| # | H (qué se creía) | Qué se hizo | KPI | Cómo se ve |
|---|---|---|---|---|
| 1 | Al saltar de la 1.8.1 a la 1.9.0 llegarían una tarjeta y un globo por versión (8-9 en total). | `Bienvenida.lua`: `M.Salto`, `M.ResumenDeSalto`, `M.NotasPorVer`; cada punto de `Novedades.lua` lleva un peso `top`; un solo resumen de 6 puntos (el mejor de cada versión, de la más nueva a la más vieja). `Notas.lua` lo pinta «De la 1.8.1 a la 1.9.0» y «Ver todo lo nuevo» despliega las demás. Hoy: una sola tarjeta (`ParaTi.lua`) y Lya dice una cosa (`LoNuevo.lua`, `Ln.Para(.., versiones)`). Desde la 1.8.8 solo ve la 1.8.9 y la 1.9.0. | Tarjetas/globos al entrar: de 2 por versión a 1; versiones juntas en el primer vistazo: 6 | La franja de Hoy dice «Lo más importante de N versiones»; la ventana de notas, «Lo nuevo desde tu última versión». Escena `prueba_190_salto.lua` (falla con HEAD). |
| 2 | Abrir el banco armaba dos ventanas y reacomodaba 294 casillas en el mismo evento (45 ms). | `Reemplazo.lua`: el banco abre solo; las bolsas se crean un cuadro después y se muestran en otro, con guardas si el banco se cerró. `Ventana.lua`: `acomodar` corre por partes (`N.EnPedazos` + `N.Respiro`, 8 ms por cuadro). Nunca se oculta `AlfaBolsasBanco` en vivo. | `BANKFRAME_OPENED` (PC x2): 49 a 22 ms; cuadro más largo 68 a 37 ms | Al hablar con el banquero la pantalla no se detiene. |
| 3 | La primera apertura de las bolsas gastaba 44 ms de golpe. | Creación de 14 botones por cuadro la primera vez, pintado de 16 en 16, y OnShow arma desde el cuadro siguiente. Si empieza una pelea a medias, `listaParaPelea` termina el trabajo antes. | Llamada de abrir: 44 a 3 ms; cuadro más largo 44 a 26 ms | Abrir la mochila por primera vez no da tirón. |
| 4 | `/alfa update` hablaba de `/reload` (aviso de `revisar.py` en `Comandos.lua`). | Texto nuevo: «actualízalo con la app de CurseForge o con el zip más reciente y luego reinicia el juego», en español, inglés y 7 idiomas. | Avisos de texto técnico: 1 a 0 | `/alfa update`. |
| 5 | El manual se quedó en la 1.8.1. | Caja «De la 1.8.2 a la 1.9.0: lo que cambió» (8 puntos) y 6 bloques nuevos (ventana, ruta, mazmorras, bolsas, Lya, comercio) en los 10 idiomas, con la misma forma; 2 entradas nuevas en «Quiero…». | 10 PDF regenerados; ver el resultado en `/tools/manual.py` | `docs/manual/*.pdf` |
| 6 | Quien publica no tiene un resumen de 1.8.2 a 1.9.0. | `notas-publicar.md`: 8 grupos en español y en inglés. | 2 x ~30 líneas | Se pega en CurseForge y GitHub. |

Pruebas: `prueba_190_salto.lua`, `prueba_190_pulido.lua` (las dos fallan con HEAD, `tools/falla_antes.py`), 22 escenas de bolsas y banco y 12 de Novedades, Franja y Lya, todas en verde.

Lo que solo se ve en el juego: las medidas de bolsas y banco salen del modelo de PC lenta (x2); hay que mirar el tiempo real con `/alfa rendimiento`.
