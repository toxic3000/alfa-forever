# 1.7.2, tanda 3, equipo enciclopedia: puntos 28, 29 y 30

| | antes (HEAD) | ahora |
|---|---|---|
| objetos en la lista | 17 718 | **15 844** |
| de prueba en la lista, la búsqueda y las cuentas | 1 874 | **0** |
| fichas sin fuente que no dicen nada | 4 503 de 4 513 (2 669 de objetos reales) | **0** |
| conocer todos los nombres mientras buscas | 1 485 s (24 min 45 s) | **159 s** (2 min 39 s) |
| escribes «Queso de Darnassus» recién entrado: sale en la lista | a los 361 s | **a los 16 s** |
| preguntas por segundo si el juego deja de contestar | 15 | **3** |
| milisegundos de Lua por cuadro mientras llegan (banco) | 1,13 a 1,25 de promedio · 79 el peor | 0,8 a 0,9 de promedio · 30 a 33 el peor |

Medido en el banco, con los datos de los puntos 24 a 27 ya dentro. Las bases del plan casi coinciden: decía ~1 700 de prueba (son
1 874), 2 663 reales sin decir nada (son 2 669) y «hasta 20 min» para los nombres (son casi 25, porque las misiones se pedían en la
misma fila que los objetos).

## 28. Sin objetos de prueba

- `tools/objetos_prueba.py` (nueva, repetible) decide fuera de línea con los nombres en inglés de VMaNGOS y CMaNGOS y escribe
  `src/Alfa_Enciclopedia/ObjetosPrueba.lua`: 3,1 KB, **solo números**. `--lista` dice cada uno con su motivo, `--dudosos` los que se
  quedan, `--revisar` si está al día (ya va en `prueba.py`).
- **Los motivos:** lo que empuña un PNJ (523), «test» (451), descartado (425), equipo de plantilla (118), un lugar apartado (99) y
  otros más chicos; unos pocos, leídos uno por uno (`A_MANO`).
- **La regla manda:** si alguien de verdad lo suelta, vende, da, fabrica o pesca, es real aunque suene a prueba. Suenan a prueba y
  se quedan 4: 19971 (lo da la misión 8224) y tres con su razón escrita en `EXCEPCIONES`: 8527, 11132 y 16785.
- **30 de los 1 874 tenían una «fuente»** en los datos, pero de alguien que no está en el mundo.
- **Lo que viste gana:** si saqueas o ves a la venta uno de la lista, vuelve a salir. Se decide una vez por sesión.
- **Por enlace o por número** (`#42`) su ficha abre igual y dice «El juego lo trae dentro, pero nadie lo da».

## 29. Lo que no se sabe, dicho

- De los 2 669 reales sin fuente, **988 sí se consiguen de otra forma** que los datos no guardaban: al aceptar una misión (645), al
  usar otro objeto (137), lo que trae un personaje nuevo (63), desollar, la magia de una clase, desencantar, robar, por correo… Van en
  `OtrasFormas.lua` (12,9 KB, solo números) y salen en la ficha, la etiqueta de la fila y el cuadro del objeto.
- **Los otros 1 681** dicen «Alfa todavía no sabe de dónde sale. Si lo saqueas o lo ves con un comerciante, lo apunta solo.». Es
  verdad: eso es justo lo que anota `Aprende.lua`; lo de misiones, correo y subasta no lo promete.
- **Filtro «Se sabe cómo»**, dentro de «Más filtros»: quedan 14 163 de 15 844. Se guarda con «Mis búsquedas».
- En el cuadro del objeto, lo que no se sabe sale solo con Mayús: no suma una línea a todos los cuadros.

## 30. Los nombres, mucho antes

- **Solo mientras buscas** (algo escrito, ventana abierta, fuera de combate). Sin buscar, los 15 por segundo de siempre.
- **Primero lo probable:** lo que se consigue y es de tu nivel, luego lo que no pide nivel, luego lo demás, y al final lo que no se
  sabe de dónde sale. Las primeras 920 preguntas fueron todas de los dos primeros grupos.
- **El ritmo lo ponen las respuestas:** empieza en 30 por segundo y sube hasta 100 si contestan en menos de 2,5 s; se parte a la
  mitad si algo tarda más de 4 s, y nunca deja más de 2,5 s de preguntas sin contestar. Los objetos no esperan a las misiones.
- **Sale solo:** lo que va llegando y va con lo que escribiste entra en la lista cada 2 s, sin volver a buscar en todo el catálogo y
  nunca con el ratón encima (las filas no se te mueven). Con una búsqueda amplia (3 279 filas), el peor cuadro fue de 21 ms.
- **Dice cuánto falta**, junto a los resultados: «aprendiendo los nombres: faltan 3 min». Si el juego no contesta, no promete tiempo.
- La ficha abierta se rehace cuando llegan los nombres que esperaba («Cargando nombre…»).
- Nada se guarda en tu archivo (comprobado en la prueba).

**Lo que se supuso:** un juego que no sabe ningún nombre, tarda 0,3 s y contesta hasta 400 por segundo; uno de cada 50 no lo conoce. Con
uno lento (1 s y 40 por segundo) se acomoda a unos 35 por segundo: todos en unos 7 min y medio, **fuera de la meta de 5**. La
velocidad real del juego solo se sabe jugando.

## Pedido del coordinador: el botín de tu hermandad

`Fichas.lua` dice «visto por tu hermandad: 5 de 24» cuando `lobos > 0`, y «Cuerpos abiertos por tu hermandad» con `r.juntos` en «Al
matarla». Con lo tuyo nada más, igual que antes.

## Pruebas

- `prueba_172_enciclopedia_sabe.lua` (8 pasos, 28, 29 y la hermandad) y `prueba_172_enciclopedia_nombres.lua` (10 pasos, 30): bien ahora, y
  las dos **fallan con HEAD**.
- `prueba_138_enciclopedia.lua`: cambió una comprobación. Pedía que la piedra de hogar no tuviera etiquetas; ahora dice «Lo traes al
  empezar».
- `prueba_156_datos.lua` (de otra área): pedía el catálogo en orden justo al terminar de ordenar. Los nombres que llegan mientras
  tanto entran en el siguiente orden, así que ahora esas filas no cuentan; las demás, igual de estrictas. Pasa también con HEAD.
- Corrí las 63 escenas que nombran la Enciclopedia o son de la tanda. Queda una falla que **no es mía**: `prueba_143_nucleo.lua`,
  porque `Alfa_Mundo` guarda 619 KB y su techo es 600 (con `dist-172base` pasa). Es para el equipo mapa.
- Solo miden: `analisis172_enciclopedia.lua`, `analisis172_nombres.lua` (`ALFA_CASO=todos`) y `analisis172_fotos_enc.lua`.

## Fuera de mi encargo

- `tools/prueba.py`: 7 líneas, la revisión de `objetos_prueba.py` (se salta si las bases no están en disco).
- `tools/legal.py`, `CREDITOS.md` y `tools/huellas.json`: 3 avisos y 3 huellas, porque las dos listas salen de VMaNGOS y CMaNGOS y su
  licencia viaja al lado. LEGAL queda en 0.

## Para el coordinador

- **Al volver a correr `datos.py`**, correr también `python -I tools/objetos_prueba.py` y `python -I tools/legal.py --huellas`.
- Textos: 33 nuevos, con el inglés en `Textos.lua` y los 7 idiomas en `textos-enciclopedia.json`. Falta `textos.py generar`.

## Qué debe mirar Toxic en el juego

1. **28:** en la Enciclopedia busca «test» o «monster»: no salen objetos de prueba. Escribe `#42`: su ficha abre y lo dice.
2. **29:** busca «piedra de hogar»: dice «Lo traes al empezar». Luego «Más filtros» > «Se sabe cómo»: la lista baja y ninguno dice «sin
   fuente conocida».
3. **30:** recién entrado, abre Objetos y escribe un nombre. Junto a los resultados dice cuánto falta: cuenta cuánto tarda de verdad en
   irse ese aviso, y si sientes algún tirón mientras baja. Es lo único que el banco no puede saber.
