# 1.8.8, frente «mazmorras» (10 mejoras)

Rama del worktree. Archivos de Alfa_Mazmorras salvo Tiradas, BotinGrupo, BotinJefe y VistaTiradas (son del frente «grupo»). `N.SuHora` ya estaba en main (1.8.2): «Para ti» y Mazmorras lo leen, no lo recalculan.
Comentarios en el código: `1.8.8 (N, mazmorras)`. Escenas: `tools/banco/prueba_188_*.lua` (las 4 de mejoras fallan con HEAD, `tools/falla_antes.py`). Traducciones: `textos/<loc>/Alfa_1.8.8-mazmorras.json` (8 textos, ya generadas).

| # | H (dato y archivo) | Qué se hace | KPI (de → a) | Cómo se ve |
|---|---|---|---|---|
| 1 | `MapaDentro.lua` `Md.PosicionPropia` pegaba al borde (0,01 / 0,99) cualquier punto del juego fuera del plano | Un punto a más de 10 % fuera del plano ya no se pinta (`Md.MARGEN_FUERA`) | flecha falsa en el borde: salía → no sale | Sin «tú estás aquí» si no estás en el plano |
| 2 | Mismo archivo: el texto era siempre «El juego no dice dónde estás» | `Md.SinLugar()` dice por qué: `nada`, `secreto`, `otra`, `fuera`; el texto del plano lo usa | porqués distintos: 1 → 3 | Una línea distinta según el caso |
| 3 | `Resumen.lua` guarda tus vueltas pero nadie decía cuánto tardas | `AlfaMazmorras.Duracion(key)` = mediana de tus vueltas completas de 5 min o más; sin ninguna, tu mejor; sin nada, nil | tiempo conocido: 0 → lo que hayas jugado | (la cuenta) |
| 4 | `Rutas/ParaTi.lua` ofrecía la mazmorra sin tiempo | `f.duracion`/`f.duracionDe` en la fila; la 2.ª línea dice «unos 45 min dentro» o «tu mejor: 35 min dentro» (`VistaParaTi.lua`) | renglones de tu mazmorra con tiempo: 0 de 1 → 1 de 1 | «Para ti > Mazmorras y oro» |
| 5 | `Vista.lua`, tarjeta «Para tu nivel ahora» | `V.TiempoTexto(key)`, misma cuenta que el 3, como insignia | 0 → 1 | Insignia verde-azulada en la tarjeta |
| 6 | Al entrar caían 3 tareas de Alfa_Mazmorras a la vez a los 2 s y 3 a los 3 s; el tirón más largo de Toxic fue `mazmorras.nombresEntrar` (54-56 ms) | Cada tarea en su instante: entradaAlEntrar 2,2 s, cuentasRecomendada 2,6, aprenderEntrada 3,4, nombresEntrar 3,8, vueltaRevisar 6,5 | tareas en el mismo instante: 3 → 1 | nada (menos tirón) |
| 7 | «Su hora» (`N.SuHora`) no llegaba a Mazmorras | `V.RitmoTexto()`: «Tú: 48,000 XP por hora, 4 veces más que en misiones» (solo con 10 min medidos; 2 veces o más) | 0 → dicho cuando se mide | Insignia en la tarjeta |
| 8 | `AlfaMazmorras.ConsejoJefe` solo salía en la brújula y con Lya | `Pj.Consejo(pin)`: «Consejo: ...» en la ficha del jefe del plano (`PinJefe.lua`), nunca en pelea y con el secreto preguntado primero | jefes con consejo y ficha que lo enseña: 0 de 66 → 66 de 66 | 2-6 renglones bajo el nombre del jefe |
| 9 | `Reiniciar.lua`: al salir a la mitad ofrecía «reiníciala» aunque borra tus jefes | `Re.TextoAMedias()`: «Tu vuelta sigue abierta: 2 de 7 jefes. Si vuelves pronto...»; todo vencido o 0 jefes: el de siempre | aviso a medias con tu avance: no → sí | Tarjeta al salir |
| 10 | Batería: una vuelta entera con secretos | `prueba_188_mazmorra_entera.lua` (entrar, mapa, cada jefe, wipe, muerte, botín secreto, salir; `BANCO_COMPARA_SECRETOS=1`, también con `BANCO_SECRETOS=azar BANCO_PELEA=azar`) | errores: 0 de 0, bloqueos 0, jefes contados 4 de 4 | (no se ve) |

Sobre el lugar (1 y 2): el juego sigue sin dar tu lugar dentro; `Vu.USAR_JUEGO` queda en `false` y no se toca. La huella aproximada («Estás por aquí», «Vas por aquí (aprox.)») ya era honesta; lo que se arregló es que un punto del juego fuera del plano no se disfrazara de tu posición.

Escenas: `prueba_188_lugar` (1, 2), `prueba_188_tiempo` (3, 4, 5, 7), `prueba_188_entrar` (6), `prueba_188_consejo` (8, 9), `prueba_188_mazmorra_entera` (10).
Revisadas en verde: `trampas.py` y `--secretos` (0), `revisar.py` (sin errores), y las mazmorras de antes (172, 178, 157, 170, 181...).

Archivos: Alfa_Mazmorras (`MapaDentro, Resumen, Vista, PinJefe, Reiniciar, Brujula, Aprender, Nombres, Vuelta, Textos`), Alfa_Rutas (`ParaTi, VistaParaTi, Textos`), `Alfa_Nucleo/Idiomas/*` (generado), textos y escenas.
`Vista.lua`, `Textos.lua` y los de Rutas son CRLF: editar con bytes.

## Solo se ve en el juego
- Que la ficha del jefe con consejo largo no se salga de su caja (6 renglones de tope).
- Que la insignia de ritmo tenga sentido con tus 10 min medidos reales.
- Que el tirón de entrada baje (`/alfa rendimiento`, tarea `mazmorras.nombresEntrar`).
