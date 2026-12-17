# Lya y la flecha: la hoja de opciones (1.8.0, frente 3, puntos 9, 10 y 13)

Las hojas están en `docs/notas-1.8.0/opciones/`: `A.png`, `B.png`, `C.png` (una por propuesta) y `resumen.png` (las tres junto a la de hoy). Se arman con `.venv/Scripts/python -I tools/lya_hd.py`. Todo va sobre fotos del juego (`marca/fondos/`) a tamaño real de una pantalla de 1920 × 1080 (Lya a 64, la flecha de 64 px), con la Lya, la flecha y el globo de hoy al lado.

## Las propuestas (la misma loba: negra, pañoleta verde #8be04e con su rombo, ojos ámbar)

- **A · Pixel fino**: pixel art como el de hoy, al doble (seis tonos por color, contorno de 1 px, nada suavizado). Es la más parecida a la de hoy; nítida a tamaño 128, a 64 el juego la reduce a la mitad y pierde el filo. Texturas: 2 hojas de 1024 × 1024 = **8 MiB** (hoy: 2 de 1024 × 256 = 2 MiB). Pide poses nuevas: feliz y triste.
- **B · Ilustración lisa**: degradados suaves, luz azulada en la orilla y contorno fino; se dibuja a 4x y se reduce, así que se ve limpia en cualquier tamaño del deslizador (se acaban los pixeles disparejos). Es la más «de peluche». **8 MiB**. Pide poses nuevas: feliz y triste.
- **C · Pegatina**: sombras planas (dos tonos y un brillo), contorno grueso y el borde verde más ancho. La que mejor se lee sobre cualquier fondo y en tamaños chicos; la que más cambia el aire de hoy. **8 MiB**. Pide poses nuevas: feliz y triste.

Lo que comparten:

- Las tres salen de la misma geometría de `tools/lya_cuerpo.py`. Las 39 poses de hoy (correr, saltar y reverencia ya pasaron por el generador sin tocarlas) se vuelven a dibujar solas; lo nuevo es **feliz** (lengua afuera y ojos contentos; hoy solo mueve la cola) y **triste** (cabeza baja, orejas caídas y una lágrima). Con sus parpadeos son unos 45 cuadros de 120 × 108.
- Los 8 MiB son en TGA de 32 bits, cuatro veces lo de hoy. Si pesan, un BLP comprimido (DXT5, un byte por pixel) los deja en 2 MiB, pero hace falta una herramienta nueva para convertirlos.
- Tamaños del deslizador: B y C se ven parejas en todos; A solo queda nítida en 128 (en 64, suave). La de hoy sale dispareja fuera de 64 y 128 (abajo de cada hoja).

## La flecha (la misma familia, en el acabado de cada propuesta)

- **Dardo con huella**: el dardo se tiñe (verde de lejos, turquesa al llegar), con dos caras de luz, y la huella de Lya va en negro. Se lee a 61 px en cualquier ángulo.
- **Rombo de su pañoleta**: el rombo alargado como aguja, con cuatro facetas y el rombo claro al centro. La más sencilla y la que más liga con la pañoleta.
- Se probó la cabeza de Lya vista desde arriba (oscura y teñida): a 61 px parecía una capucha o un bicho, así que se quedó fuera.
- Van en dos texturas, como hoy: lo fijo (huella o rombo claro y contorno) y lo que el juego tiñe (el dardo o el rombo y su halo). 128 × 128 cada una (128 KiB las dos, igual que hoy); en A son de 64 × 64 sin suavizar (32 KiB) y, giradas, se ven dentadas. Si Lya va en A, la flecha puede ir con el acabado de B.

## El globo con colita (igual para las tres)

La caja del Kit de hoy (panel #18201b, línea fuerte #34423a, esquinas cortadas de 6, la marca verde de 28 × 2 y la X), con «Lya:» en el acento y una segunda línea tenue con el dato. La colita sale del borde de abajo, a 16 px de la izquierda, y baja 11 px hacia su cabeza; cuando ella mira al otro lado, la colita se voltea con ella.

## Para usarla después de elegir

Falta generar las hojas de verdad (`lya-cuerpo.tga` y su borde, al doble), sumar feliz y triste a `ORDEN`/`POSES` de `src/Alfa_Lya/Lya.lua`, la colita en `construirGlobo` y las dos texturas de la flecha en `motor/Alfa/Nav/Arrow.lua`. Nada de eso se tocó: esta hoja solo dibuja las opciones.
