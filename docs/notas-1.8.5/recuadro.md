# 1.8.5, frente «recuadro»: misiones más finas

Semillas de `docs/PLAN-1.8.4-1.9.0.md` (1.8.5) y lo que salió de revisar el recuadro con `prueba_170_recuadro` (BANCO_TODOS=1) y `leer_juego.py`.

Idea de fondo: lo que antes iba a la campanita y se iba solo (`¡Lista para entregar!` tocado 1 de 4; `rutas.ocultar` 1 de 2; `rutas.cadena` 1 de 1)
pasa a ser **una línea del recuadro** cuando el recuadro está a la vista (una sola cuenta, un solo lugar: `Alfa_Rutas/Lineas.lua`), o se calla
cuando solo repite lo que acabas de hacer tú. Con el recuadro plegado, escondido o en «Tu ruta», el aviso sale como siempre.

## Lista (H = hipótesis, KPI = de → a)

| # | H (por qué) | Qué se hace | KPI | Escena |
|---|---|---|---|---|
| 1 | «¡Lista para entregar!» se fue solo 3 de 4 veces: el recuadro ya es donde miras | Con el recuadro a la vista es su línea «X está lista · Llévame a entregarla» (se queda hasta entregarla; X la quita; otra misión lista la trae de nuevo). Plegado: aviso | avisos que se van solos con el recuadro a la vista: 3 de 4 → 0 (aviso 1 → 0, línea 0 → 1) | `prueba_185_lista_linea` |
| 2 | 24 muertes el 13/12, casi todas en los mismos pasos | `Rutas/Muertes.lua`: cuenta caídas por paso (3 días, por personaje); a la 2.ª en el mismo paso, línea «Caíste 2 veces en este paso» con «Pedir grupo» (N.PedirGrupo, nunca se manda) y «Saltarla» (la misión del paso con su Deshacer) o «Saltar el paso». Ya en grupo no ofrece pedir; en mazmorra no cuenta | salidas ofrecidas tras 2 caídas en el mismo paso: 0 → 2 (1 caída: 0) | `prueba_185_muertes` |
| 3 | «Guardé tu guía» se fue solo 1 de 2: repite lo que acabas de hacer | Solo la primera vez (dice cómo volver); después, nada | avisos tras 3 cierres: 3 → 1 | `prueba_185_avisos_callados` |
| 4 | «Antes de abandonarla» (rutas.cadena) 1 de 1 se fue solo, junto a la pregunta del propio juego | Solo si la cadena vale (2 o más misiones, o un premio); una que solo abre 1 misión más, nada | avisos por una cadena de poco valor: 1 → 0 (la valiosa sigue igual) | `prueba_185_avisos_callados` |
| 5 | «Tu registro va 19 de 20» iba a la campanita | Con el recuadro a la vista, línea con «Ver cuáles»; se va al soltar misiones | avisos con el recuadro a la vista: 1 → 0; línea 0 → 1 | `prueba_185_registro_nivel` |
| 6 | «Nivel 12: misiones nuevas» igual | Línea con «Ver cuáles» y el número si se sabe («Nivel 12: 3 misiones nuevas»); se va si cambias de nivel | avisos: 1 → 0; línea 0 → 1 | `prueba_185_registro_nivel` |
| 7 | La cadena (cuántas faltan y qué da) solo estaba en el menú de la misión | En el globo del bicho/objeto/objeto del mundo de una misión: UNA segunda línea del mismo dueño («Cadena: te faltan 3 para terminarla · al final: …»), la misma frase del menú (`Ca.LineaFaltan`, nada repetido); con lugar o con Mayús; guardada 30 s por misión y rehecha al tomar/entregar/soltar | líneas de cadena en el globo: 0 → 1 (máx.); cuentas por 10 pasadas del ratón: 1 | `prueba_185_globo_cadena` |
| 8 | «Mejor no ir sin compañía» traía solo «Entendido»: avisa del peligro y no deja hacer nada | Sin manada cerca: «Pedir grupo» (+ «Entendido»); con la manada sigue «Llamar a la manada»; sin misión, solo «Entendido» | botones útiles de la tarjeta sin manada: 0 → 1 | `prueba_185_elite_pedir_grupo` |
| 9 | `prueba_170_recuadro` decía «CORTADO shot-recuadro-plegado»: el texto medía 223 de 224 y el dibujo real lo cortaba | La cabecera deja 3 px de margen (`Rs.MARGEN_CABECERA`); si no cabe, quita primero los pasos y luego el tiempo | textos cortados en la cabecera de Cocina (6 anchos, plegada o no): 1 → 0; la línea más justa: 223/224 → 221/221 | `prueba_185_cabecera_plegada` |
| 10 | «Sigue la cadena» (al entregar la penúltima) caducaba a los 60 s leído o no | Con el recuadro a la vista, línea 3 min con «Ver la cadena»; plegado, el aviso | avisos: 1 → 0; línea 0 → 1 (caduca a los 3 min) | `prueba_185_cadena_linea` |
| 11 | Batería: «los cuadros de las misiones en los 10 idiomas» | Todas las líneas nuevas (lista, registro, nivel, caídas con sus 2 botones, cadena, élite con «Pedir grupo») pintadas a 344 y a 260 de ancho en las 10 lenguas, con las letras de verdad; la frase del globo medida contra 2 líneas | fotos medidas en 10 idiomas: 0 → 120 (6 estados × 2 anchos × 10 lenguas); textos cortados: 0; errores: 0 | `prueba_185_letras_diez` (`tools/lenguas.py --escenas prueba_185_letras_diez.lua --estricto`) |

Orden en el recuadro (sigue habiendo UNA sugerencia): lo urgente (dos caídas) primero, antes de «Aquí caíste»; la misión lista, el registro lleno, el
nivel nuevo y la cadena van después de lo que pide tu guía (Comprar lo que falta, Grifo, Nivel, Mazmorra) y antes de «Para ti». Siguiendo una misión
elegida, solo ellas.

## Hecho

Las 11. No quedó nada sin hacer de esta lista. Semillas del plan que **no** son de este frente (de «encontrar»): `Ir.MasCerca`, los botones de Mis
misiones, la zona donde estás arriba de sus listas, objetos de misiones entregadas en las bolsas. «Una misión con tiempo: la cuenta atrás» ya existe
(`Comodidades/MisionesTiempo.lua`: la flecha pinta su cuenta y el rastreador la escucha; nada que hacer). «El registro casi lleno» ya existía como aviso
(`Rutas/Diario.lua`): aquí es la línea (mejora 5).

## Archivos

Nuevos: `src/Alfa_Rutas/Lineas.lua` (el registro de líneas: `Ln.ALaVista/Poner/Quitar/Siguiente`), `src/Alfa_Rutas/Muertes.lua`.
Cambiados: `Rastreador.lua` (`Rs.EnRuta`, `Rs.MARGEN_CABECERA`, tres puntos de la línea, «Guardé tu guía» una vez; todo en campos de tabla, el archivo está al
tope de 200 locales), `ListaAviso.lua`, `Diario.lua`, `AlSubir.lua`, `Cadena.lua` (`Ca.LineaGlobo`, `AlfaRuta.LineaCadena`, la línea de «Sigue la cadena»),
`Cadenas.lua`, `Grupo.lua`, `Comodidades/MisionesGlobo.lua`, `Alfa_Rutas.toc` (CRLF: se tocó con bytes), `Textos.lua` (inglés, CRLF).
Traducciones: `textos/<7 lenguas>/Alfa_1.8.5-recuadro.json` + `textos.py generar` (5 textos nuevos; `textos.py aldia` limpio).
Pruebas viejas que cambiaron a propósito: `prueba_142_rutas` (pasos 3 y 4) y `prueba_177_chat_una_voz` esconden el recuadro (prueban el aviso de la campanita);
`prueba_182_donde_caes` pone `Muertes.VECES = 1e9` (prueba solo el lugar).

## Cómo se ve (para quien no puede verlo ahora)

Una línea con ícono, título y su botón debajo si no cabe en el ancho (igual que «Para ti»): fotos en `tools/banco/shot-185-<estado>-<344|260>.png`
(`lista`, `registro`, `nivel`, `muertes`, `cadena`, `elite`). Ninguna ventana nueva, ningún renglón más: una línea reemplaza a un aviso.

## Lo que solo se ve en el juego

- Que el recuadro repinte al instante al quedar lista una misión (en el banco se repinta con `Rs.Luego`).
- Que la segunda línea del globo (cadena) quepa con lugar en un globo ya cargado (siempre sale con Mayús); el orden lo decide `Base/Ganchos.lua`.
- Que `PLAYER_DEAD` traiga el paso vivo de ANTES de caer (se espera 1 s; el paso vivo no cambia al morir).
- «Pedir grupo» desde la línea: queda escrito en tu caja del chat con el enlace de la misión; Intro lo manda tú.
