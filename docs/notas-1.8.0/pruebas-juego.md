# 1.8.0 — Lo que Toxic prueba en el juego

Con WoW cerrado se instala; luego, con tu guerrero. La 1.7.9 nunca corrió en tu juego, así que esta prueba también es la suya: los puntos 1 y 2 sirven para las dos.

1. **Una hora normal.** Juega una hora como siempre, con una mazmorra en medio. Al salir de pelea no debe trabarse. Al final, `/alfa rendimiento` y cierra el juego: con eso mido lo que falta de fluidez.
2. **El minimapa.** Los élites rojos salen después de abrir el mapa una vez (venía de la 1.7.9).
3. **Tus tiradas.** En grupo, cuando algo se tire: a la derecha de la ventana de tirada sale una tarjeta, sin tapar sus botones. Dice quién pidió dado, moneda o pasó, con su número; quien gana va arriba con palomita. Al elegir tú, la ventana del juego se va y la tarjeta se queda; se va sola 20 s después de terminar.
4. **La sonda de las tiradas.** Después de una tirada, `/alfa confirmar` → «Quién tiró qué en el botín»: dice de dónde lo supo. Si no sale nada, una captura del chat de botín.
5. **Mazmorras > Tiradas** (o `/alfa tiradas`): cada objeto con todos los que tiraron; con clic ves a todos. En banda con varios objetos, las tarjetas no se enciman ni tapan «Para ti».
6. **Lya se ve nueva.** Dibujo con más detalle y sin pixeles disparejos en ningún tamaño; poses de feliz, triste, comiendo y olfateando (dale una salchicha). Su globo apunta a ella y cambia de lado si se voltea. Que no se vea borrosa en tu pantalla.
7. **Lya con su voz.** Deja que se gaste el equipo o se llenen las bolsas: el globo dice una entrada suya arriba y el dato abajo, con su botón, en dos renglones y sin cortes. Un dato largo («Cuéntame algo de aquí») sigue con «¿Y luego?».
8. **La salchicha.** Dice «¡Salchicha! Gracias, gracias.» y brinca, sin asteriscos. Con «Menos movimiento» no brinca.
9. **La flecha nueva.** Es un dardo con la huella de Lya. Si prefieres la de antes: Ajustes > Apariencia > Flecha > «Estilo de la flecha» > «Cabeza de lobo».
10. **Atorado.** Camina con la flecha contra una cerca o un poste: a los 8 s cambia de camino. Clic derecho en la flecha → «Por aquí no»: cambia al momento.
11. **Minas y cuevas.** Una veta en Las Estepas Ardientes o un PNJ dentro de una mina: la flecha va a la boca y unos 35 yd antes dice «entra a la cueva», una sola vez. Nada de esto debe salir peleando, hablando o quieto.
12. **La fiesta.** Hoy es la Fiesta de Invierno: un personaje nuevo no recibe la pregunta del adorno en sus primeros 10 minutos, y si entras al juego dentro de una mazmorra te la hace al salir.

Si te lo cruzas:

- En otro idioma del juego, los avisos de Lya siguen con su voz y los cortes se leen bien.
- «Cerrar mis misiones» y el recuadro siguen al día cuando tomas o entregas misiones.

Al final, `/alfa errores`: nada nuevo. Con el juego cerrado leo lo guardado con `tools/leer_juego.py` (tirones, la flecha y las tiradas).
