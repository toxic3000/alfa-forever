# 1.9.0 (batería) — Lo que usted prueba en el juego, unos 30 minutos

Esto es lo que el banco de pruebas no puede ver: solo se ve en su juego. Con WoW cerrado se instala; luego entre con su guerrero. Al terminar escriba `/alfa confirmar`: las cinco cosas de arriba son las de esta lista (usted contesta «Sí» o «No» y Alfa lo guarda), y al final `/alfa rendimiento`.

Cada punto dice qué debe ver y qué hacer si no lo ve. Si algo falla, no se preocupe por explicarlo: con `/alfa errores` queda guardado.

## Al entrar (3 min)

1. **Entrar sin ruido.** Al entrar al juego no debe salir ninguna tarjeta ni línea de golpe; lo que se calló aparece con `/alfa perdi` («Lo que me perdí»). *Si no:* escriba `/alfa rendimiento` y dígame qué línea dice el tirón (PLAYER_ENTERING_WORLD ya no debe ir arriba).
2. **Su tecla.** Si Alfa le ofrece una tecla para abrirse, la tecla debe estar de verdad libre (que no esté ya en otra acción). *Si no:* rechácela y dígame cuál era.
3. **Lya al entrar.** Su frase de bienvenida y la línea de la manada salen una sola vez. *Si no:* dígame cuántas veces salió.

## En la ciudad (5 min)

4. **Banco con las bolsas llenas** (confirmar: «Abrir el banco con las bolsas llenas»). Hable con el banquero con las bolsas llenas: debe abrir al momento y sin tirón. *Si no:* anote cuánto tardó y escriba `/alfa rendimiento`.
5. **Vendedor y buzón.** Con el vendedor abierto, «Primero: …» le dice qué vender; en el buzón, una carta por vencer da un solo aviso («Una carta vence pronto»). *Si no:* dígame cuántos avisos salieron.
6. **Subasta.** Abra la subasta con sus ventas: el límite de 200 subastas propias es el de Forever. *Si no:* cuente cuántas tiene y dígame cuántas deja publicar el juego.
7. **Páginas nuevas** (confirmar: «Las páginas nuevas de la 1.8.9»). Abra Talentos («Avisos de talentos y entrenador» con «Más», y su plan con «Ver todo el plan»), Inicio («Llévame a…» con Vender, Reparar, Instructor, Posada y «Otro lugar…»), Cómo voy («Tus avisos»), Combate («Más avisos») y la Enciclopedia («Búsquedas a un clic» con «Ver todas»). Nada debe salir cortado. *Si no:* diga qué página y qué texto.
8. **Letra grande.** Repita el punto 7 con «Letra más grande» prendida. *Si algo se corta:* dígame la página.

## En una misión (7 min)

9. **Registro lleno.** Si llena su registro (25 misiones) y toma otra, el aviso dice el texto del juego. *Si no:* dígame lo que dijo exactamente.
10. **Barco** (confirmar: «La flecha al bajar de un barco»). Con una meta puesta, baje de un barco o zepelín: la flecha lo lleva sola, sin esperar el mapa a pie, y no lo manda hacia atrás al cortar una esquina. *Si no:* dígame el barco y la meta.
11. **Por aquí no.** Si la flecha lo atora, aparece «Otra vez por aquí» con «Por aquí no»; la raya cerrada se ve en el mapa y se reabre con un clic. *Si no:* dígame dónde se atoró.
12. **Pedir grupo.** En una misión de grupo, «Pedir grupo» deja el mensaje en SU caja del chat; usted lo manda con Intro. *Si no:* dígame qué pasó con el texto.

## En una mazmorra (8 min)

13. **Mapa y jefes.** Con M dentro se abre el de Alfa (Alt+M, el del juego), con un punto por jefe. *Si no:* diga la mazmorra.
14. **Consejo largo** (confirmar: «El consejo largo de un jefe»). Toque un jefe con mucho consejo: se lee entero, en 6 líneas como mucho, dentro de su caja. *Si no:* dígame el jefe.
15. **Nombres secretos.** Dentro, ningún texto debe verse roto ni dar error rojo. *Si no:* `/alfa errores` y dígame cuál.
16. **Tarjeta al salir.** Al salir, la tarjeta del resumen sale una vez, sin sombra negra. *Si no:* dígame qué se vio.

## En grupo (5 min)

17. **Lya en un grupo de verdad** (confirmar: «Lya en un grupo de verdad»). En grupo, Lya habla poco; si le sale «¿Te hablo mucho?», responda y vea que se calla después. *Si habla de más:* dígame cuántas veces.
18. **Roles y quién no tiene Alfa.** La línea «Sin Alfa:» al pie del panel del grupo se lee completa, con letra grande también. *Si no:* dígame cuántos eran.
19. **Tiradas de la banda.** Con una banda grande, la tarjeta de tirada y Mazmorras > Tiradas muestran quién tiró, sin mandar nada al chat. *Si no:* dígame el tamaño del grupo.
20. **Pedir un tanque.** Deja el mensaje en su chat, no lo manda solo. *Si no:* dígame qué pasó.

## Banco y subasta (2 min)

21. **Banco entero.** Con muchas cosas, sus pestañas se arman poco a poco y no se traba. *Si no:* `/alfa rendimiento`.
22. **Oro de la hora.** El oro que ve en Hoy es el de la sesión real (el correo no cuenta como ganado). *Si no:* dígame la cifra y la que esperaba.

## Si Alfa le pide algo más

`/alfa confirmar` ya no pide más de cinco cosas; las tres de abajo se marcan solas al verse (registro lleno, carta por vencer y la tecla ofrecida) y no ocupan lugar.
