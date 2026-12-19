# Alfa 1.8.4 a 1.9.0: el camino a la 1.9.0

Lo que pidió (19/12, 1:20, antes de dormir): hacer las versiones hasta la 1.9.0, cada una con al menos 20 mejoras o cosas nuevas para una mejor experiencia, con pruebas y una batería que ayude a encontrar errores. Al amanecer quiere el addon listo para probar.

- No se sube nada: ni GitHub, ni CurseForge, ni Discord. Los commits y las etiquetas, solo locales.
- Se instala solo la última (1.9.0).
- No sale ningún aviso hasta las 11:00.
- El uso semanal se cuida: a la 1:20 iba en 78 %. Se mide después de cada versión y se para con margen para el fin de semana. Si no alcanza para llegar a la 1.9.0, se dice hasta dónde llegó y lo demás queda aquí, listo.

La 1.8.2 y la 1.8.3 siguen su plan (`docs/PLAN-1.8.2.md`). Este archivo es para las siete siguientes.

## Cómo se arma cada versión

1. Un tema por versión. Las «semillas» de abajo salen de lo que guardó su juego (`tools/leer_juego.py --detalle`, 19/12 00:25) o de pendientes anotados.
2. Quien la haga revisa primero en el código que la semilla no exista ya (en Alfa muchas cosas ya están: ver CLAUDE.md). Luego completa la lista hasta 20 o más y la escribe en `docs/notas-<versión>/plan.md`, cada una con:
   - H (el dato y el archivo),
   - qué se hace,
   - KPI (de dónde a dónde),
   - y, si cambia algo a la vista, cómo se ve.
3. Cada mejora lleva su escena del banco, que falla primero con el código de antes.
4. Lo visual que usted no pudo ver de noche: cambios chicos, siempre con su foto o su descripción en las notas, para que los vea al despertar.
5. La versión cierra con:
   - `tools/prueba.py` en «todo bien»;
   - la sección del CHANGELOG (español e inglés);
   - la nota en `Alfa_Bienvenida/Novedades.lua`;
   - las traducciones (`textos.py generar`);
   - un commit «Alfa <versión>» y una etiqueta local.
6. Reglas de siempre: nada repetido (un solo cálculo por dato), menos es más, textos del juego de «tú» y de 200 letras como mucho, nada pesado en pelea, Blizzard (nada se manda solo al chat).

## La batería de pruebas (crece con cada versión)

Usted pidió saber cuántos errores pueden empezar a salir ahora que Alfa crece. Cada versión suma al menos 3 de sus 20 mejoras a la batería:

- **1.8.2:** partidas al azar con la flecha (40).
- **1.8.3:** lo que nunca debe pasar (48), los errores escondidos (49) y el tablero de cobertura (50).
- **1.8.4:** la PC lenta (todo cuesta el doble) y un tope de milisegundos por página, también para las 7 páginas que nunca abrió.
- **1.8.5:** 100 misiones de Forever al azar (la flecha siempre tiene lugar o dice por qué), el registro lleno y los cuadros de las misiones en los 10 idiomas.
- **1.8.6:** la flecha en las ciudades, con pisos y puertas, y 500 destinos al azar por continente (que siempre llegue).
- **1.8.7:** las bolsas llenas, el banco y la subasta con 200 objetos, y el correo que vence.
- **1.8.8:** una mazmorra entera con secretos (`MAZMORRA_SECRETA`), un grupo de 5 con Alfa y sin Alfa, y las tiradas.
- **1.8.9:** cuentas viejas de cada versión desde la 1.4.6 que entran a la de hoy (`tools/banco/cuentas/`), y los ajustes de todas las páginas, de ida y vuelta.
- **1.9.0:** todo junto:
  - una corrida larga (un día de juego con todo prendido);
  - el informe del tablero, que dice cuánto cubre cada módulo y cuántos errores salieron por versión;
  - una lista corta de lo que usted debe mirar en el juego.

## 1.8.4: sin tirones, segunda vuelta

Semillas (de sus sesiones):

- `Enciclopedia/Ventana.lua:1312` y `:1318`: tirones de 30 a 43 ms (17/12).
- `Enciclopedia/Base.lua:67` y `:139`: 74 y 35 ms (14/12).
- `Enciclopedia/GloboOrigen.lua:131`: 27 ms.
- La tarea `rutas.planes`: 92 ms (14/12). Tocar «Mi primera montura» en Planes: 47 ms.
- `BANKFRAME_OPENED` (#8): 35 ms. `PLAYER_ENTERING_WORLD` (#49): 33 ms.
- El paquete `Alfa_Datos_Botin`: 36 ms al cargarse.
- La guía de un oficio al abrir su pestaña: de 85 a 119 ms (pendiente de la 1.7.1).
- La memoria de todos sus addons pasó de 168,8 a 249,4 MB en 1 h 28 min. `/alfa rendimiento` debe decir la parte de Alfa por módulo, no solo el total.
- Al salir quedaban 21,3 MB de basura sin recoger.
- Al subir de nivel, todo cae en el mismo cuadro: la tarjeta, Lya, el festejo y el entrenador. Hay que repartirlo.
- Paquetes que se cargan en la sesión y nunca se abren.

## 1.8.5: misiones más finas

Semillas:

- «La misión más cerca» (`Ir.MasCerca`) todavía busca solo en su mapa, así que no ofrece una de Forever que esté lejos. Es lo pendiente del arreglo de la flecha.
- Avisos de misiones que se fueron solos: «¡Lista para entregar!» (tocado 1 de 4), `rutas.cadena` (1 de 1) y `rutas.ocultar` (1 de 2). Que pasen a ser una línea del recuadro cuando ya lo dice, o callarlos.
- Mis misiones tiene botones que nunca tocó: «Misiones cerca», «Misiones de tu grupo», «Ocultar» y «Ver».
- El registro casi lleno.
- Una misión con tiempo: la cuenta atrás.
- Objetos de misiones ya entregadas que siguen en las bolsas.
- Si muere 2 veces en el mismo paso, ofrecer saltarlo o pedir grupo.
- En el globo de una misión: cuántas faltan para el final de su cadena y qué da al final (`CadenaObjeto`).
- La zona donde está, arriba en sus listas.

## 1.8.6: el mapa y la flecha

Semillas:

- La flecha: 0 de 19 acciones usadas. «Por aquí no» se enseña una vez, cuando hace falta.
- Las celdas cerradas por «Atorado» (17 en sus sesiones), en el mapa, para que sepa por qué rodea.
- Cuando la meta está lejos, el mapa de Alfa abre centrado en la ruta.
- «Su camino de hoy», con días anteriores (junto con las caídas de la 38).
- La velocidad, aprendida de usted: a pie y montado, en la estimación del tiempo.
- Las zonas sin camino (`sinCamino`) se anotan para revisarlas con las herramientas.
- El mapa del juego: botones de Alfa que nadie usa y repiten algo.

## 1.8.7: bolsas, oficios y oro

Semillas:

- Nunca abrió las páginas Bolsas, Juntar, Pescar ni «Vender y subastar». Lo útil de cada una, en la ventana del juego donde se usa: el comerciante, la subasta y el buzón.
- 6 piezas de equipo y ninguna ofrecida (ver la 39). Que las mejoras salgan donde se ven: al saquear y en el comerciante.
- Lo que sale al desencantar y la vuelta de oro, que siguen sin verse en `/alfa confirmar`.
- Lo guardado de comercio, en texto compacto como el recetario (1.7.2).
- Las bolsas llenas: qué tirar primero, con su precio.

## 1.8.8: mazmorras y grupo

Semillas:

- El juego no da su lugar dentro de las mazmorras: el plano debe ser honesto con eso (las sondas de la 1.7.7).
- El 18/12 hizo 4 veces más experiencia que su promedio, con 1 sola misión. Si fue en mazmorras (lo dirá «Su hora»), que «Para ti» las ofrezca a su nivel con su tiempo.
- La tarea `mazmorras.nombresEntrar` (va en la 4 de la 1.8.2): revisar todo lo que corre al entrar a una mazmorra.
- Las tiradas en grupos grandes, y el botín de bandas por jefe (sin ver).
- «Pedir grupo» (10), también desde Mazmorras, con el papel que le falta al grupo.

## 1.8.9: Lya, la manada y la ventana

Semillas:

- La página de Lya nunca se abrió, pero ella dijo 29 de los 50 avisos. Lo de su página, en sus globos.
- Mi manada sin otros lobos (27, en la 1.8.3).
- Alfa se abre solo desde el minimapa (21 de 21). Que la tecla para abrir Alfa se ofrezca una vez.
- Talentos: 10 botones sin tocar. Inicio: 9. Combate: 8. Revisar cada página con «menos es más».
- `revisar.py` avisa: `Alfa_Nucleo/Guardado.lua:247` manda a `/alfa errores` sin botón.

## 1.9.0: pulido y la batería completa

Semillas:

- Textos cortados o que se salen de su caja, en los 10 idiomas (`prueba_letras` y los idiomas largos: alemán y ruso).
- Accesibilidad: letra grande y daltónico, en las páginas nuevas de la 1.8.x.
- El manual (`docs/manual/`), al día con la 1.8.2 a la 1.9.0, para cuando se publique.
- La batería completa (arriba) y el informe para usted: qué probó el banco, qué falta ver en el juego y en qué orden.
