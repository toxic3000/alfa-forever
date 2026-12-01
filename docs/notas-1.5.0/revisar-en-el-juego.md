# Revisar en el juego antes de publicar

Generado por `python -I tools/listo.py` (se reescribe) desde `tools/banco/referencia/en_juego.json` y las
secciones «Revisar en el juego» de las notas (1.4.7 a 1.5.0). Se marca en
`tools/banco/referencia/revisado_en_juego.json` con el id (`{"j01": "ok"}` o `{"j01": "falla: qué pasó"}`).

## Las 15 que solo el juego puede probar (15 de 15 revisadas; bloquean)

1. [x] `j01` Mapa de Alfa: de fábrica, el terreno del minimapa como en la 1.4.6 (sin rayas entre mosaicos, orillas suaves hacia el agua, ciudades encima, nombres de salidas sin encimarse) y de cerca nada estirado ni borroso; con «Clásico» en el engrane, las zonas como su tierra (sin rectángulos encimados).  
   _Por qué en el juego:_ Error visto por Toxic (y su pedido: el mapa como en la 1.4.6 o mejor); los mosaicos del minimapa, el arte del mapa y las máscaras de verdad solo están en el juego. (el banco ya lo cubre en `prueba_150_terreno.lua`; falta verlo de verdad)
2. [x] `j02` Flecha: a un objetivo cercano va por donde se camina: rodea cerros y riscos, cruza por el puente, entra por la puerta (Menethil, Orgrimmar) y sube en el elevador (Cima del Trueno); prefiere el camino; sin vuelos absurdos (como a Colina del Centinela desde Los Humedales).  
   _Por qué en el juego:_ Error visto por Toxic dos veces («te manda por lugares que no son»); el mapa a pie (Senderos) sale del terreno del juego y las respuestas de C_Map son del juego. (el banco ya lo cubre en `prueba_150_rutas_sanas.lua, prueba_150_senderos.lua`; falta verlo de verdad)
3. [x] `j03` Morir, liberar y revivir en tu cuerpo: la flecha deja «Vuelve a tu cuerpo» y vuelve a lo que seguías.  
   _Por qué en el juego:_ Error visto por Toxic; el orden real de PLAYER_ALIVE/PLAYER_UNGHOST ya está en el banco, falta verlo con la flecha de verdad. (el banco ya lo cubre en `prueba_129_lya.lua`; falta verlo de verdad)
4. [x] `j04` Bolsas abiertas y botín en pelea: ningún «Alfa_Bolsas se ha bloqueado de una acción…».  
   _Por qué en el juego:_ Error visto por Toxic; lo protegido del juego (el banco imita la regla, no el juego). (el banco ya lo cubre en `prueba_150_bolsas_pelea.lua`; falta verlo de verdad)
5. [x] `j05` Enciclopedia: abre rápido la primera vez (con objetos que el juego aún no tiene) y su ventana queda en su lugar.  
   _Por qué en el juego:_ Error visto por Toxic; cuánto tardan de verdad los nombres de objetos en llegar. (el banco ya lo cubre en `prueba_150_enciclopedia_abrir.lua`; falta verlo de verdad)
6. [x] `j06` Al entrar con un personaje sin guía: Alfa elige la de tu zona y la flecha va a su primer paso; los nombres de los PNJ en la flecha («Tabernero Grosk», no «Posadero»).  
   _Por qué en el juego:_ Diferencia con la 1.4.6; los nombres salen de C_TooltipInfo del juego. (el banco ya lo cubre en `prueba_150_paridad146.lua`; falta verlo de verdad)
7. [x] `j07` Curación en grupo: que alguien entre al grupo en plena pelea; al terminar, sus clics curan (y nada de «Alfa se ha bloqueado»).  
   _Por qué en el juego:_ Marcos seguros de verdad con gente de verdad.
8. [x] `j08` Mapa del juego (M) y minimapa: salidas, portales, vuelos que faltan, peligros, misiones por color, entrenadores y tus marcadores se ven como antes; en combate no atrapan clics.  
   _Por qué en el juego:_ El mapa y el minimapa de Blizzard no existen en el banco.
9. [x] `j09` Talentos: el árbol de cada clase con filas y columnas en su lugar (comparar con la ventana del juego), los talentos propios de Forever, y «Aplicar» fuera de combate.  
   _Por qué en el juego:_ El árbol de Forever 1.60.1 no es el del 1.12.
10. [x] `j10` Hablar con un PNJ de misión de Forever, aceptar y entregar: QUEST_ACCEPTED llega con el questID y `/alfa aprende` sube.  
   _Por qué en el juego:_ Eventos y misiones propias de Forever (id ≥ 30000).
11. [x] `j11` Pesca: cerrar el juego de golpe pescando y entrar: el aviso y los clics/sonido de vuelta (SoftTargetInteract, arco y alcance).  
   _Por qué en el juego:_ Variables del cliente que solo guarda el juego.
12. [x] `j12` Mazmorras: «Llévame a la entrada» (Minas de la Muerte, Sima Ígnea) termina al cruzar el portal; Monasterio Escarlata y La Masacre dicen el ala correcta; dos entradas dentro de la hora.  
   _Por qué en el juego:_ Portales, alas e instancias de verdad.
13. [x] `j13` Escanear la subasta en un equipo modesto: sin tirón; entrar en combate a mitad: sigue al terminar.  
   _Por qué en el juego:_ Los límites de la casa de subastas del servidor.
14. [x] `j14` La ventana de Alfa en los 5 estilos, con letra grande, alto contraste, daltónico, acento de clase y Fira: se ve igual que en la 1.4.6 y nada se corta.  
   _Por qué en el juego:_ Las letras y texturas de verdad en pantalla (el banco solo las aproxima).
15. [x] `j15` Con BugSack/BugGrabber u otro addon de errores: los errores le siguen llegando y Alfa no los cuenta dos veces.  
   _Por qué en el juego:_ Otros addons solo están en el juego.

## Probadas en el banco (no hace falta mirarlas en el juego)

| nota | prueba | estado |
|---|---|---|
| `bd3b4be9` Al entrar: Hoy no dice «Tus bolsas están llenas» si no lo están. (visto en el juego (1.5.0)) | `prueba_150_bolsas_sin_datos.lua` | sin correr |
| `638a58c3` `UNIT_HEALTH` con `RegisterUnitEvent` en Forever (si el cliente no lo tuviera, cae a `RegisterEvent`). (notas-1.4.7/c.md) | `prueba_131_nucleo.lua` | sin correr |
| `2476a267` Al final de mi prueba, el anuncio de nivel (`AlfaAnuncio`) toma el clic con alfa 0 unos segundos (antes de los 20 s): mirar `Kit/Anuncio.lua (notas-1.4.9/c.md) | `prueba_141_raton.lua` | sin correr |
| `ed03d3db` Soltar Mayús muchas veces seguidas no da tirones (la guardia del ratón corre una vez cada 0,5 s). (notas-1.4.7/g.md) | `prueba_141_raton.lua` | sin correr |
| `aac2e95d` El «‹» de la ventana: su globo «Volver a … (Alt+←)». (notas-1.4.7/c.md) | `prueba_botones.lua` | sin correr |
| `33712bc5` `/alfa teclas`: la sección «Con el ratón» al final, sin textos cortados. (notas-1.4.7/c.md) | `prueba_letras.lua` | sin correr |
| `4ae7a471` El «⋯» del rastreador: que no tape «PASO N · AHORA» en otros idiomas (le deja 22 px). (notas-1.4.8/a.md) | `prueba_letras.lua` | sin correr |
| `3248f78b` La cabecera de Bolsas angosta y ancha (nombres que aparecen y desaparecen sin cortar el título) y el globo de la leyenda. (notas-1.4.9/d.md) | `prueba_letras.lua` | sin correr |
| `d228590e` `/alfa conseguir` sin nada: los tres ejemplos bajo el buscador, que no se corten en otros idiomas. (notas-1.4.7/a.md) | `prueba_150_idiomas.lua` | sin correr |
| `69903a4e` Menú de Alfa (clic derecho al lobo del minimapa, Esc → Alfa): «30 min de calma» / «Quitar la calma». (notas-1.4.7/f.md) | `prueba_botones.lua` | sin correr |
| `76afd0b9` `/alfa errores`: abre la ventana; «Copiar» deja el texto seleccionado (Ctrl+C); `/alfa errores borrar`. (notas-1.4.7/g.md) | `prueba_botones.lua` | sin correr |
| `c7454b4b` En combate: «Llévame a…» / «Misiones grises» / «Abandonar misión» dicen que esperan y lo hacen al terminar. (notas-1.4.8/a.md) | `serie150_pelea.lua` | sin correr |
| `1dda16d3` En combate: «Aplicar», ver el equipo de otro y «Buscar equipo» se hacen al terminar la pelea. (notas-1.4.8/d.md) | `serie150_pelea.lua` | sin correr |
| `3f07fae2` Recolección: «Llévame» montado dice «montado» y el tiempo de tu montura; «Subir» en combate espera a que termine la pelea. (notas-1.4.9/b.md) | `serie150_pelea.lua` | sin correr |
| `2b3fa49b` Salir de una pelea larga con muchas cosas en espera (banda): sin tirón; lo que esperaba sale en los cuadros siguientes. (notas-1.4.8/g.md) | `serie150_pelea.lua` | sin correr |
| `af96b672` Cambiar de página: el fundido y el deslizamiento corto de siempre; con «Menos movimiento», solo el fundido. (notas-1.4.8/f.md) | `prueba_botones.lua` | sin correr |
| `c260dc60` Clic derecho en un interruptor de Ajustes del Kit: vuelve a como venía y sale «Deshacer». (notas-1.4.9/g.md) | `prueba_botones.lua` | sin correr |
| `bae46f68` Quitar una meta en Mis planes → «Deshacer». (notas-1.4.9/a.md) | `prueba_150_planes.lua` | sin correr |
| `0fb2e5cf` Ajustes del Kit: clic en el nombre de un interruptor lo cambia; una hija apagada dice qué prender; lo nuevo lleva «Nuevo» y se encuentra bus (notas-1.4.8/g.md) | `prueba_botones.lua` | sin correr |
| `5b1a826e` Mapa de Alfa: las zonas se ven como su tierra (sin rectángulos encimados) y de cerca no se ve el continente estirado y borroso. (visto en el juego (1.5.0)) | `prueba_150_mapa_aspecto.lua` | sin correr |
| `a7a037d0` Flecha: a un objetivo cercano va derecho (sin vuelos absurdos, como a Colina del Centinela desde Los Humedales). (visto en el juego (1.5.0)) | `prueba_150_rutas_sanas.lua` | sin correr |
| `28378a77` Morir y revivir en tu cuerpo: la flecha deja «Vuelve a tu cuerpo» y vuelve a lo que seguías. (visto en el juego (1.5.0)) | `prueba_129_lya.lua` | sin correr |
| `9cd4a3d5` Enciclopedia: abre rápido y su ventana queda en su lugar (sin moverse ni salirse). (visto en el juego (1.5.0)) | `prueba_150_enciclopedia_abrir.lua` | sin correr |
| `e7f3b568` Bolsas abiertas y botín en pelea: ningún «Alfa_Bolsas se ha bloqueado de una acción…». (visto en el juego (1.5.0)) | `prueba_150_bolsas_pelea.lua` | sin correr |
| `9c60f76d` Curación en grupo: que alguien entre al grupo en plena pelea; al terminar, sus clics curan (y nada de «Alfa se ha bloqueado»). (notas-1.4.7/c.md) | `j07` | va en `j07` |
| `7ed715e2` Mapa del juego (M): salidas de zona, portales, por descubrir, vuelos que faltan, peligros, misiones por color, entrenadores/provisiones y tu (notas-1.4.9/b.md) | `j08` | va en `j08` |
| `b5a754c8` Minimapa: marcadores y salidas/portales cercanos; con el minimapa que gira y con uno cuadrado; en combate no atrapan clics. (notas-1.4.9/b.md) | `j08` | va en `j08` |
| `6d4e5d55` **Talentos:** el árbol de cada clase con las filas y columnas en su lugar (comparar con la ventana del juego), las flechas y, tras `/reload` (notas-1.4.8/d.md) | `j09` | va en `j09` |
| `e94cb431` El árbol de Forever 1.60.1 no es el del 1.12 en todo: tiene talentos propios (por (notas-1.5.0/oleada3-F.md) | `j09` | va en `j09` |
| `dec1d4b5` Ningún build usa los talentos propios de Forever (no están en VMaNGOS ni hay árbol (notas-1.5.0/oleada3-F.md) | `j09` | va en `j09` |
| `6fffa1a1` Hablar con un PNJ de misión de Forever, aceptar, entregar: `/alfa aprende` sube. Tras `/reload`, `/dump AlfaNucleoDB.aprende.m[<qid>]`. (notas-1.4.7/e.md) | `j10` | va en `j10` |
| `06aa79bc` Que `QUEST_ACCEPTED` en Forever llegue con el questID (uno o dos argumentos: los dos se aceptan). (notas-1.4.7/e.md) | `j10` | va en `j10` |
| `77cd4567` Pesca: cerrar el juego de golpe pescando (o poner a mano SoftTargetInteract 3, arco 2, alcance 60) y entrar: el aviso y los clics/sonido de  (notas-1.4.8/c.md) | `j11` | va en `j11` |
| `d361c543` «Llévame a la entrada» (Minas de la Muerte, Sima Ígnea): la flecha, el viaje que termina al cruzar el portal, el aviso de tierra enemiga par (notas-1.4.9/d.md) | `j12` | va en `j12` |
| `31c6fe7d` Mazmorras: Monasterio Escarlata / La Masacre («Estás en» y los jefes del ala correcta), dos entradas a la misma mazmorra dentro de la hora ( (notas-1.4.8/d.md) | `j12` | va en `j12` |
| `3cf33eb3` Escanear la subasta en un equipo modesto: menos tirón; entrar en combate a mitad: sigue al terminar. (notas-1.4.8/c.md) | `j13` | va en `j13` |
| `5e9b2991` La ventana de Alfa en los 5 estilos y con «Letra más grande», tamaño de texto, otra letra y acento de clase: debe verse igual que en la 1.4. (notas-1.4.8/f.md) | `j14` | va en `j14` |
| `4dd98900` La ventana de Alfa en los 5 estilos, con letra grande, alto contraste, daltónico, acento de clase y Fira: igual que (notas-1.5.0/ventana.md) | `j14` | va en `j14` |
| `debe76a4` Con BugSack/BugGrabber o otro addon de errores: los errores siguen llegándole y Alfa no los cuenta dos veces. (notas-1.4.7/g.md) | `j15` | va en `j15` |

## Otras de las notas (62; no bloquean: si hay tiempo)


### notas-1.4.7/a.md

- [ ] `229ccfff` Entregar una misión con su PNJ en dos lugares (la flecha va al más cercano).
- [ ] `616b3d5d` «Sube al nivel N» y «Llévame a la misión» con una misión de cofres o de usar un objeto.
- [ ] `760527e9` Hoy: «Cierra misiones de esta zona» con misiones de clase u oficio en tu zona (antes no contaban) y con misiones de otra zona bajo el encabezado de la tuya.
- [ ] `20f2925a` `/alfa conseguir 100 de oro`: «Junta y vende» y «Haz y vende» con números algo más bajos (5 % y depósito). El depósito es estimado (15 % de lo que paga el comerciante): si en Forever es otro, cambiar `Cs.DEPOSITO`.

### notas-1.4.7/c.md

- [ ] `bf59987f` La bienvenida de una cuenta nueva: la portada y el asistente dicen «3 pasos, como un minuto»; al dar «Listo», el aviso trae «Ver mi configuración».
- [ ] `98eee281` Druida en oso al subir: «+N de maná».
- [ ] `0bd4e7b1` Lya: decir algo, `/reload`, «¿Qué me dijiste hace rato?» sigue ahí. Clic derecho con ella callada: «Callada 42 min más · Quitar».

### notas-1.4.7/d.md

- [ ] `e3f40921` Mapa de una mazmorra: los pines de los jefes con sus nombres; clic en una calavera (botín) de un jefe con
- [ ] `d752b2d9` La tarjeta en vivo al cambiar misiones dentro de una mazmorra (se rehace medio segundo después).
- [ ] `1c667afc` La barra de amenaza en grupo: sigue al cambiar de objetivo y al subir tu amenaza.
- [ ] `0ab2837a` Marcas de misión en placas al llegar a un campamento con muchos enemigos.
- [ ] `6ae32d59` «Centrar en mí» en el mapa de la mazmorra: ícono de mira, cabe en su barra.

### notas-1.4.7/e.md

- [ ] `1e6df538` Que `GetLootSourceInfo` dé el GUID del cuerpo / del objeto al abrir el botín.
- [ ] `00d9c049` Con dos personajes en la misma hermandad: lo aprendido sale por GUILD y no aparece en el chat.
- [ ] `44a953e8` Que «Compartir lo que Alfa aprende» se apague y deje de oír/mandar.
- [ ] `7df842ed` Comercio: fundir en una forja sigue anotando la forja (O50).

### notas-1.4.7/f.md

- [ ] `56428eda` El aviso del barco y la tarjeta de raros: la línea y la huella siguen bajando suaves.
- [ ] `6808ec2a` La flecha: el estimado de tiempo tras la piedra, un portal o al bajar del grifo empieza en el estimado «a tu paso» y no da cifras raras; corriendo, el estimado no salta.

### notas-1.4.7/g.md

- [ ] `ac65492c` `/alfa datos` con Alfa_Datos apagado en la lista de addons: sale «Activar» y lo carga sin recargar.

### notas-1.4.8/a.md

- [ ] `e62328d7` «Llévame» a entregar sin la flecha puesta: va al PNJ más cercano a ti.
- [ ] `5fc9bdac` El aviso de nivel con descanso: «unos N» baja (la mitad, con descanso de sobra).
- [ ] `d7d9ee33` «Seguir este plan» de un objeto que el juego aún no trae: el plan se llama con el nombre en cuanto llega; un plan viejo «Conseguir 40 × Objeto 1234» se arregla solo.
- [ ] `9e7c4462` El botón del objeto de misión: la huella late al llegar al alcance con objetivo, se apaga con la recarga y vuelve al terminar (sin el OnUpdate).
- [ ] `62dd19dd` Conseguir 100 de oro sin precios: «Abrir mi oficio» abre tu oficio (botón seguro; con Minería, Fundir).

### notas-1.4.8/c.md

- [ ] `19f58082` Mapa de Alfa: el ícono nuevo de capas (cabecera, mapa del juego, panel); los nombres de zona se ven igual que antes (letra, contorno, color de niveles) y cambian con el estilo.
- [ ] `eb877de4` Ficha de un marcador: palomita y nombre del color, sobre el blanco y el oro se lee.
- [ ] `0d2a6096` Comerciante con objetos que tardan en cargar: los precios se aprenden sin cerrar.

### notas-1.4.8/d.md

- [ ] `a094e3b6` **Equipo:** la flecha verde de las bolsas, «Ponte esto», «Contra lo que llevas» y la ficha de Talentos > Equipo («Ahora usan: …») con un guerrero, un cazador antes y después del 40 (malla) y un mago: que una pieza de tela con poder de hechizos sí cuente (si no cuenta, el juego no da ese bono en `GetItemStats`).
- [ ] `79d8fb58` «Usar los pesos de mi plan», `/reload`, subir de nivel: las flechas siguen con el plan; «Volver a automático» las devuelve.
- [ ] `3599bb2c` Bolsas: un alt que salía dos veces en «Tus personajes» sale una vez.

### notas-1.4.8/f.md

- [ ] `8f5ee844` Buscar el título de una fila de una página propia que no abriste (p. ej. «Que la manada vea a mi personaje en el mapa»): sale; «Ver» lleva a la fila resaltada. La primera búsqueda arma las páginas que faltan en ~1 s (una por cuadro): mirar que no se note.
- [ ] `f4479f44` La flecha: el aro y la huella de la llegada laten igual que antes (sin la placa de Alfa); quieto, la distancia y el tiempo siguen al día al echar a andar; el reloj de arena se voltea igual.
- [ ] `e35f11d9` La tarjeta de un raro (con `bienvenida.anuncios` apagado): entra desde arriba con su fundido; el botón del minimapa y su brillo al pasar el ratón.

### notas-1.4.8/g.md

- [ ] `6f66f8ad` `/alfa errores` tras un error: la línea «@ página…, en combate, instancia…, tarea…» y nada de tu nombre ni reino.
- [ ] `01bfa87b` `/alfa mapas`, `/reload` a la mitad: a los 10 s sigue sola donde iba.
- [ ] `4c53b7b8` «Comandos de Alfa»: Ctrl+clic en `/alfa datos` lo usa; en `/alfa hide` lo deja escrito con su aviso.
- [ ] `5a1ebd06` La bienvenida (asistente): Enter avanza, Alt+← regresa, y el chat se sigue abriendo con Enter cuando el asistente no está a la vista.
- [ ] `cb99e83c` El anuncio chico (raro en plena pelea) entra y se va suave.
- [ ] `e6c85112` `/alfa datos` con el paquete nuevo (2 MB): carga sin pausa notable y los índices se arman en lotes.

### notas-1.4.9/a.md

- [ ] `ea16f4ca` Buscar cerca → «Misiones para ti»: la primera vez dice «Buscando…» un momento; luego las de tu nivel junto a ti, y «Llévame» pone la flecha en quien la da.
- [ ] `5ca2fd22` Clic derecho en una meta de juntar → «¿De dónde sale?»: el % y la zona de los que lo sueltan; con un comerciante que lo vende, su precio.
- [ ] `e1e33fc2` Conseguir oro con unos botines ya hechos en una zona de tu nivel: «Caza y vende en …».
- [ ] `bbc28adb` «Toma el grifo» con `nav.travel` apagado (tus vuelos conocidos) y el peligro del camino (la zona que dice el juego).

### notas-1.4.9/b.md

- [ ] `4b51ccf2` `/alfa niveles todas` tras abrir el mapa de Alfa (calcula unos segundos): comparar con «antes»; los nombres y niveles de zona del mapa de Alfa cambian a los propios.
- [ ] `0dd22408` Peligros con AlfaDatos: los guardias de las ciudades no salen; los raros sí (y su nombre, si ya lo viste).

### notas-1.4.9/d.md

- [ ] `d6d314f4` Llegar a la entrada tras «Prepárame»: el aviso «Antes de entrar a…», una sola vez.
- [ ] `26600813` Apuntar a VanCleef sin la misión de los pañuelos: «Suelta … para una misión que no tienes».
- [ ] `cb2d87b3` Vender chatarra con un objeto gris o blanco que pida una misión que puedes tomar: no se vende.

### notas-1.4.9/g.md

- [ ] `06145030` Con una misión, matar algo y saquear: Alfa no se traba; un objetivo que se completa sin cambiar el número actualiza el rastreador.
- [ ] `52a6ab6f` Clic derecho en un aviso: el menú «Callar los avisos de...»; buscar «plata» o «anzuelo» en Ajustes.
- [ ] `73c836fd` Una tecla ocupada en «Tus atajos»: dice quién la usa.
- [ ] `a8207b19` Subir de nivel: el anuncio no estorba clics mientras entra o se va; la X sale al pasar el ratón.
- [ ] `6f3aef50` `/reload` y salir: `WTF/.../SavedVariables/Alfa_Nucleo.lua` trae `AlfaRespaldosDB` (con `huella`, `datos` y la `lista`).
- [ ] `f2ca4bcd` Hablar con un PNJ que Forever movió: con `/alfa datos` y el PNJ en el blanco, la distancia baja.

### notas-1.5.0/social.md

- [ ] `d70d551d` Ver en el juego: el menú de lugares de Hoy (que quepa la fila con el botón), las dos tarjetas de La Jauría (texto largo), «Cuando la llame» (que Lya calle de verdad y conteste al clic), el aviso del perfil por personaje al entrar con otro personaje, la animación de Lya (AnimationGroup: que no se congele al ocultarla y mostrarla), el aviso de Lya al caer sin el motor.

### notas-1.5.0/ventana.md

- [ ] `1faf0922` Ajustes › «Lo que cambiaste»: cambia algo en otra página, ábrela, «Volver a como venía», «Deshacer».
- [ ] `e1764ab8` Con el ratón sobre una ventana de Alfa: Tab, Mayús+Tab, Espacio. Con el ratón fuera, Tab vuelve a seleccionar
- [ ] `ef3ac97a` Cierra con la X tres avisos de Bolsas: sale «¿Callo estos?» una sola vez.
- [ ] `b80779d1` La campanita › pestañas «Al entrar»/«De Lya» tras entrar al juego.
- [ ] `b2d5052c` La primera vez en una página: «Enséñame» › paso 2 señala un control y lo nombra.
- [ ] `d76b6a48` «Mismo tamaño que las otras ventanas» prendido: mover cualquiera de las dos escalas mueve la otra.
- [ ] `6e877fc6` La tarjeta del raro, el lobo del minimapa, el botón Alfa del menú Esc, el chat de misiones en grupo; un personaje

## Descartadas (notas de trabajo, no del juego)

- `211a6e74` `prueba.py` con mi build: fallan otros (Respaldos O18, Zonas, flecha, bolsas, combate, `V.Lejania`, … — nota de trabajo de un agente (prueba.py con su build)
- `5e64f45f` Falta `tools/textos.py generar`, `fabrica.py --aceptar` (ruta nueva `bienvenida.introCada`) y `sin_p… — nota de trabajo (herramientas por correr al cerrar)
- `6900998f` `fabrica.py --aceptar` (lya.frecuencia → importantes; ruta nueva inicio.cercaRapidos) y `textos.py g… — nota de trabajo (fabrica.py y textos.py)
- `dc5dea53` `prueba_140_dia` con `BANCO_SECRETOS=azar` puede encontrar fallas de otros módulos: es su trabajo.… — nota de trabajo (prueba_140_dia con secretos al azar)
- `0a2a6a90` Puente 1.5.0 en más escenas: `prueba_140_depuracion` (el Codex de mentira en «Alfa»; lo de «partes s… — nota de trabajo (puente 1.5.0 en escenas)
- `b8bedb0f` **Bucle sin fin arreglado** (`prueba_140_misiones` se cortaba a los 300 s, también antes): la vista … — nota de trabajo (bucle del banco ya arreglado, prueba_140_misiones)
- `25fb97ba` AlfaGuia: `AlfaGuia.EmpiezaConVerbo(t)` (MotorPasos.lua, propio): «Ve a Ve a la posada» nunca sale; … — lo prueba prueba_150_motor_guias.lua (EmpiezaConVerbo)
- `58bf29fd` Cualquier cosa de la ventana de guía, Picker, Lookup, Mazmorras, Bienvenida y Novedades (migración m… — la migración mecánica de la 1.4.7: la reemplazó la 1.5.0 (sin el motor)
- `756d9144` En el juego: el pliegue de La Jauría, la fila de ruido (que quepa), Ctrl+Z en Acomodar, «Ver lo que … — nota de trabajo con varias cosas; cada una tiene su punto propio
