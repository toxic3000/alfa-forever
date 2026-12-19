# Frente «compañía» (1.8.3): mejoras 26, 27, 28, 29, 30, 46, 47

Escenas en `tools/banco/prueba_183_*.lua`; todas fallan con HEAD (`falla_antes.py`) y pasan hoy. Traducciones en `textos/<loc>/Alfa_1.8.3-compania.json` (38 textos x 7 idiomas, generadas).

| # | Qué | KPI | Escena | Archivos |
|---|---|---|---|---|
| 26 | Lya dice al entrar, una vez al día, un dato de «Su hora» (reemplaza el saludo de entrada) | frases con tus datos 0 -> 1 por día | `lya_su_ritmo` | `Alfa_Lya/SuRitmo.lua` (nuevo), `Cerebro.lua`, `Alfa_Nucleo/SuHora.lua` (`Sh.UltimoDia`) |
| 27 | Mi manada: lo que necesita otros lobos se junta en «Nadie de tu hermandad usa Alfa todavía» | botones que no hacen nada sin lobos 16 -> 0 | `manada_sin_huecos` | `Alfa_Manada/Pagina.lua`, `Textos.lua` |
| 28 | Aprendido en Forever, para todos: se arregló el KeyError de `leer_juego`/`aprende`, se pasó a los datos (79 misiones, 75 PNJ) y `legal.py --huellas` | misiones aprendidas en los datos 59 -> 79 | `aprendido_a_todos` | `tools/aprende.py`, `leer_juego.py`, `Alfa_Datos/*`, `Alfa_Datos_Objetos/Fuentes.lua` |
| 29 | Moonglade (1450) y Zephras (2521): manda el juego (`datos.py --bandos`); `Z.DUENO_ALFA` lee `AlfaDatos.DuenoZona` (una sola fuente). El juego dice 1450 disputada y 2521 santuario; la tabla vieja los tenía al revés | zonas en que no coinciden 2 -> 0 | `dueno_zonas` | `Alfa_Nucleo/Zonas.lua` |
| 30 | Talentos > «Macros para tu clase»: 5 por clase (45 en total), se crean solo con clic, fuera de combate, con cupo dicho; si el juego no deja, se ofrece copiar el texto | macros por clase 0 -> 5 | `macros_clase` | `Alfa_Builds/Macros.lua` (nuevo), `Pagina.lua`, `.toc`, `Textos.lua` |
| 46 | Planes con tu tiempo real: «≈ 20 min para el 31» y el oro, con tu ritmo de los últimos días (`Sh.RitmoTotal`); sin medir, lo de antes | planes con tiempo propio 0 -> los de nivel y oro | `planes_su_tiempo` | `Alfa_Rutas/Planes.lua` (solo `TiempoOro`/`TiempoNivel`), `SuHora.lua` |
| 47 | `/alfa confirmar`: donde se puede ver (mazmorra, ventana de oficio, grupo) Alfa dice UNA línea callada, una vez por cosa; antes repasa y marca lo ya visto | 5 que esperaban a que te acordaras -> 0 (los otros 3 ya se marcaban jugando) | `por_ver` | `Alfa_Nucleo/PorVer.lua` (nuevo), `.toc` |

## Lo que no se pudo hacer solo
- 47: lo que solo contesta el ojo (plano, tonos, botones del recuadro) no se puede marcar sin que lo mires; Alfa solo avisa dónde y cuándo. «Los botones se van con tu recuadro» no tiene regla (no hay forma de saber si hay un botón a la vista sin tocar a Comodidades).
- 30: ningún documento local dice si Forever deja a un addon llamar `CreateMacro`; se llama con pcall y se anota para `/alfa confirmar` («¿El juego deja a Alfa crear una macro?»). Los números de hechizo se escribieron de memoria y se resuelven en el juego a su nombre; si el juego no conoce uno, esa macro no se ofrece.
- 27: en esta versión «Ver» de las guaridas se queda como estaba (1.7.9), así que además de la línea nueva sigue su renglón de guaridas.

## Solo se ve en el juego
- La frase de Lya al entrar (26) y la línea de la manada (27).
- Si el juego deja crear macros (30) y cuáles hechizos reconoce.
- Cómo muestra el juego Moonglade y Zephras (29).

## Cambios que tocaron pruebas viejas
- `prueba_155_planes`: el dato nuevo (un lobo vio que el pescadero 6807 vende la serviola 4603 y otros 5 peces) es correcto; la prueba esperaba que solo se pescara. Ahora espera «lo venden» y un mínimo de 5 min en vez de 30.
- Los textos en inglés de mis módulos pasaron a su `Textos.lua` (ahí los lee `textos.py`).
