# 1.8.9, frente «paginas» (menos es más en las páginas, y la batería de ajustes)

Datos de su juego (`tools/leer_juego.py --detalle`, 19/12): botones que nunca tocó: Talentos 10, Inicio 9, Combate 8, Cómo voy 19, Enciclopedia 15. Regla: nada se pierde; lo plegado se encuentra con el buscador (cada grupo plegado trae `alfaDesplegar`, lo que `O.IrAlAjuste` ya sabe llamar). Cambios chicos dentro de lo que ya hay; la franja del lobo de Inicio (`P.saludo`) no se tocó.

KPI «botones a la vista» = los que cuenta `tools/banco/paginas189.lua` (la misma regla que `prueba_botones`), en el banco, personaje guerrero nivel 10, sin nada guardado.

## La lista

| # | H (dato, archivo) | Qué se hizo | KPI | Escena |
|---|---|---|---|---|
| T1 | Talentos: 4 interruptores de avisos (`builds.aviso`, `escalaAuto`, `qol.levelUpSpells`, `qol.oldRanks`) sin tocar. `Alfa_Builds/Pagina.lua` | Van plegados bajo un renglón «Avisos de talentos y entrenador» con «Más»; el buscador los despliega | 4 filas a la vista a 1 | `prueba_189_talentos` |
| T2 | «Abrir la ventana de talentos» salía dos veces (arriba y en «Tu árbol») | Si lo de arriba ya trae ese botón, el enlace de «Tu árbol» no sale | 2 a 1 | `prueba_189_talentos` |
| T3 | El plan por nivel mostraba 6 renglones (`PLAN_VISIBLE`) | Muestra 4, con «Ver todo el plan (N)» | 6 a 4 | `prueba_189_talentos` |
| T4 | «Ayudas de combate» en «Más para tu personaje» repetía la página Combate (ya en el menú) | La tarjeta se quitó | 3 tarjetas a 2 | `prueba_189_talentos` |
| I1 | Inicio: «Llévame a…» con 6 lugares + «Otro lugar…» (`RAPIDOS` en `Inicio.lua`) | De fábrica 4 (vender, reparar, instructor, posada); banco y buzón siguen en «Otro lugar…» y en el engrane; quien eligió los suyos conserva los suyos (solo cambia el valor de fábrica) | 7 botones a 5 | `prueba_189_inicio` |
| I2 | Cómo voy: «Acomodar», «Tus avisos…» y «Lugares de Llévame a…» a la vista siempre (`Inicio.lua`, `nuevosAjustes`) | Plegado queda un renglón («Tus avisos: elige cuáles y cuándo»); «Acomodar» y «Lugares» salen al desplegar | 3 botones a 1 | `prueba_189_inicio` |
| C1 | Combate: «Tu última caída» salía vacía («Si caes…») | Solo sale con una caída guardada | 1 tarjeta menos al estrenar | `prueba_189_combate` |
| C2 | Combate: «Al caer», «Aviso si viene uno más» y «¿Puedo con esto?» sin tocar, en «Cortar, amenaza y recargas» | Grupo propio «Más avisos», plegado bajo «Más ajustes» | 3 interruptores a la vista a 0 | `prueba_189_combate` |
| C3 | Combate: «Cuántos en el top» y «Cuántos se anuncian» (3, 5, 10) sin tocar | Van plegados con el medidor | 4 botones a 0 (con C1 y C2: 25 a 19) | `prueba_189_combate` |
| E1 | Enciclopedia: «Búsquedas a un clic» con 6 tarjetas que decían «Ya hecha» | Las tuyas primero, 3 de las hechas y «Ver todas / 3 más» (y «Ver menos») | 6 tarjetas a 4 | `prueba_189_enciclopedia` |
| B1 | Batería: los ajustes de todas las páginas, de ida y vuelta | `prueba_189_ajustes_todos.lua` (513 ajustes: interruptores, deslizadores y listas de los módulos y los interruptores del motor): cambia, guarda, recarga, lee igual y «Restablecer todos» los devuelve. En `tools/prueba.py` corre en dos fases | 0 a 513 ajustes vigilados | ver abajo |
| B2 | Batería: cada botón de cada página hace algo | `prueba_botones` y `tools/botones.py` se corrieron con lo nuevo; tres renglones informativos del botín de un PNJ («Gris/Blanco/Verde al azar») aceptados en `tools/botones.json` con su razón | sin mudo nuevo | `prueba_botones` |

KPI total de botones a la vista: Talentos 26 a 19, Inicio 14 a 12 (la franja del lobo igual: 5 y 5), Cómo voy 18 a 16, Combate 25 a 19, Enciclopedia 18 a 16. Total 101 a 82 (-19).

## Lo que la batería encontró (tres errores de verdad)

La primera corrida de B1 dio cuatro fallas; las tres que eran de Alfa están arregladas:

1. **«Horarios de barcos» y «Misiones de tu grupo en el mapa» (página Misiones) no se guardaban**: al apagarlos en la página, el juego guardaba bien el ajuste, pero al volver a entrar la capa del mapa (que manda) lo encendía otra vez. `Alfa_Rutas/Barcos.lua` y `MapaGrupo.lua`: lo que eliges en la página es tu elección de la capa (`AlfaMundo.GuardarCapa`), y lo que la capa le dice al ajuste (el modo limpio) no se vuelve elección tuya (`desdeCapa`).
2. **«Restablecer todos los ajustes» no regresaba lo que hoy no aplica** (por ejemplo la especialización de la ayuda de rotación, o «usar siempre la prioridad de Alfa» si tu cliente no trae la de Blizzard): se quedaban con lo que habías puesto. `motor/Alfa/UI/Options.lua` (`restablecerTodo`): también regresa los ajustes que la página no muestra.
3. **«Restablecer todos» dejaba un error de Lua** al repintar las barras de acción (`Alfa_Comodidades/Barras.lua`, `piezaBoton`): un botón que no deja crear texturas tumbaba el repintado de todas. Ahora se salta.

Comprobado: sin estos tres arreglos la fase 2 de la escena falla (la primera corrida, antes de arreglar, dio exactamente esas fallas); con ellos, 513 de 513.

## Escenas

- `tools/banco/prueba_189_talentos.lua`, `prueba_189_inicio.lua`, `prueba_189_combate.lua`, `prueba_189_enciclopedia.lua`: las cuatro fallan con el código de antes (`tools/falla_antes.py`) y pasan ahora.
- `tools/banco/prueba_189_ajustes_todos.lua`: dos fases (`tools/prueba.py`, rama en `_escena_sola`). `falla_antes.py` corre una sola fase, por eso la comprobación contra el código viejo fue a mano (ver arriba).
- Ayudante: `tools/banco/paginas189.lua` (`P189.Etiquetas`, `P189.Filas`, `P189.Textos`).
- Escenas viejas tocadas: `prueba_150_social.lua` (la fila de fábrica ahora es de 4: 5 con la subasta, 8 de tope), `tools/banco/referencia/fabrica.json`.

## Archivos

`src/Alfa_Builds/Pagina.lua`, `src/Alfa_Builds/Textos.lua`, `src/Alfa_Combate/Pagina.lua`, `src/Alfa_Combate/Textos.lua`, `src/Alfa_Inicio/Inicio.lua`, `src/Alfa_Enciclopedia/Pagina.lua`, `src/Alfa_Rutas/Barcos.lua`, `src/Alfa_Rutas/MapaGrupo.lua`, `src/Alfa_Comodidades/Barras.lua`, `motor/Alfa/UI/Options.lua`, `motor/Alfa/UI/IndiceFilas.lua` (generado), `textos/<7 idiomas>/Alfa_1.8.9-paginas.json` (3 textos nuevos) y las `Idiomas/*.lua` generadas, `tools/prueba.py`, `tools/botones.json`.

## Cómo se ve (solo se prueba en el juego)

- Talentos: abajo, donde estaban cuatro interruptores, un renglón «Avisos de talentos y entrenador» con «Más». Arriba, el plan trae 4 talentos y «Ver todo el plan (N)».
- Inicio: la fila «Llévame a…» trae Vender, Reparar, Instructor, Posada y «Otro lugar…».
- Cómo voy: al fondo, un solo renglón «Tus avisos: elige cuáles y cuándo»; al abrirlo salen «Acomodar» y «Lugares».
- Combate: «Tus herramientas» sin la tarjeta de caída vacía; con «Más ajustes» sale «Más avisos» y el medidor completo.
- Enciclopedia: «Búsquedas a un clic» con 3 tarjetas y «Ver todas».

## No hecho / para otra versión

- Comodidades (13 «Ver»), Oficios (12 «Ver su guía»), Curación, Pesca y «Estilo y sonido» (31, frente «ruido» de la 1.8.3) tienen muchos botones; no se revisaron aquí.
- «Probar» de Combate (tres tarjetas con su botón de prueba) se dejó: son pruebas que sí se usan al ajustar.
