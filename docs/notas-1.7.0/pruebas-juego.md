# 1.7.0 — Lo que Toxic prueba en el juego antes de publicar

La 1.7.0 junta la 1.6.2 (que no salió) con lo nuevo de oro, botín, mazmorras y grupos. Todo pasó el banco, pero el
banco no es el juego: aquí va lo que solo el juego dice. Ve en orden; cada parte dice cuánto tarda y cuándo
«funciona». Si no tienes tiempo para todo, las partes 1, 2, 5 y 7 son las importantes.

**Antes de empezar:** el paquete ya está instalado. Entra con tu personaje de siempre y escribe `/alfa errores borrar`.

**Si algo no sale como dice aquí:** escribe `/alfa errores` (y «Copiar» si hay alguno), toma captura y dime el número
de la parte y del paso. Eso basta para reproducirlo en el banco antes de arreglarlo.

---

## 1. Al entrar y al jugar un rato (5 min)

1. Entra: nada de errores ni avisos de golpe. El lobo de Inicio sigue igual.
2. Juega 5 minutos normal (mata algo, abre bolsas, abre el mapa con M, ciérralo).
3. Escribe `/alfa rendimiento`: dime el pico y el «trabajo de fondo más largo» (la base de la 1.6.1: pico 158,7 ms,
   fondo 12,8 ms).

**Funciona si:** ningún error en `/alfa errores` y el fondo más largo es menor que 12,8 ms.

## 2. Tu ruta y el recuadro de la derecha (15 min; lo que pediste el 10/12)

1. **Sin nada suelto:** ya no hay botones flotando. El de apuntar al objetivo y el del objeto que empieza una misión
   están dentro del recuadro, en la fila de «AHORA». Pásales el ratón: dicen qué hacen. Dales clic.
2. **Qué matar o juntar:** toma una misión que pida dos cosas. Sale **una vez**, y debajo cada cosa con su cuenta («3/8
   Arpía del cañón»). Mata una: la cuenta cambia sola.
3. **Una sugerencia es una línea abajo**, con su ×. Acéptala («Entregar lo listo»): el recuadro entero pasa a ser esa
   ruta. Al terminar, vuelve tu guía.
4. **La ruta más corta:** en Inicio, «¿Qué quieres hacer?», deja marcadas «Entregar lo listo» y «Misiones cerca» y dale
   a empezar. Arriba dice «Parada 1 de N» y cuánto falta en total. Puede mezclar: tomar dos, entregar una, tomar otra…
   Si algo queda muy lejos, no entra callado: te lo ofrece abajo con su zona y lo que suma («Brazo bendito, en
   Ventormenta: +9 min»). Si dices que sí, entra donde menos alarga.
5. **Entrega una misión:** debe desaparecer al momento y la ruta sigue con lo que falta.
6. **«Leer mi avance»:** pasa el ratón por el recuadro y dale clic abajo. Dice cuántas ya hiciste y qué te toca. Úsalo
   si algún día sale una que ya entregaste (y dime cuál). Pruébalo también en una guía de oficio: te deja en lo que le
   falta a tu habilidad.
7. **Otro personaje** que ya tenga misiones hechas: abre su guía y mira que ninguna de las hechas salga.
8. **En una pelea:** los botones se quedan en su lugar y sirven igual.
9. **Una meta larga:** en Planes, sigue «Mi primera montura». En el recuadro sale un renglón con tu plan: qué toca
   («Juntar 100»), cuánto llevas y, si ya ganaste oro en esta sesión, en cuánto lo juntas a tu ritmo. Su clic derecho
   tiene «Ya la hice» y «Dejar de seguirlo». Cierra tu guía un momento: el recuadro entero pasa a ser tu plan.

**Funciona si:** de un vistazo sabes qué hacer, cómo llegar y qué sigue. Si algo sigue confundiendo, mándame captura.

## 3. Lo de la 1.6.2 (10 min)

1. **Se destraba solo:** pelea con algo, y al terminar abre las bolsas (B) y el mapa (M). Si algún día «se traba
   todo», ya no debería quedarse así: escribe `/alfa errores` y dime si dice algo de «juego:mapa» o «juego:bolsas».
2. **Cuevas:** pon la flecha a algo que esté dentro de una cueva o mina (por ejemplo, una misión de minas de Elwynn o
   de los Baldíos). La flecha dice que está en una cueva y te lleva **a su entrada**, no al cerro de encima.
3. **El llano, no la meseta:** con una guía de nivel bajo, cuando pida juntar o matar algo que hay arriba y abajo, la
   flecha escoge lo de abajo si está más cerca caminando.

**Funciona si:** la flecha nunca te deja arriba de una mina cuando lo tuyo está adentro.

## 4. Oro: las cifras de siempre (15 min, con la subasta)

1. **Una sola cifra:** pasa el ratón por una tela o mena que tengas. Abre Oficios y oro > Vender y subastar y busca la
   misma: **el valor dice lo mismo** en el cuadro y en la página.
2. **El oro de la sesión:** recoge una carta con oro del buzón. En Inicio, «ganaste» **no** sube por ese oro (sale
   aparte como correo).
3. **Las cifras de Forever** (T2), escribe `/alfa confirmar` y sigue el punto «Las cifras de la subasta de Forever»:
   1. vende algo barato en la subasta y, cuando llegue la carta, abre el buzón;
   2. escanea la subasta dos veces, con 15 min o más entre una y otra;
   3. desencanta tres cosas verdes o mejores (si tienes Encantamiento);
   4. escribe `/alfa comercio cifras` y dime qué dice cada línea.
4. **Precios más ligeros:** después de escanear, sal del juego (yo leo el tamaño de lo guardado de Comercio en
   `WTF\Account\<tu cuenta>\SavedVariables\Alfa_Nucleo.lua`).

**Funciona si:** cada cifra dice «coincide» y los precios guardados quedan por debajo de 300 KB.

## 5. Oro: lo nuevo (10 min)

1. Abre **Mis oficios**: tres tarjetas (qué vendo, qué compro, dónde hago oro), cada una con su cifra y su botón.
2. Habla con un comerciante llevando cosas en la bolsa: sale **una** tarjeta. «Vender lo del comerciante» vende solo lo
   que dice la tarjeta. Cierra y vuelve a abrir: otra vez una, nunca dos.
3. Abre la subasta: la misma tarjeta, sin botón de vender. Pon algo a la venta que tenga una subasta suelta muy barata:
   el precio sugerido no la copia y te dice por qué.
4. En «¿Dónde hago oro?», pide **Una vuelta de oro** de 30 min. El rastreador dice «Parada 1 de N» y la última es
   vender. Si el camino es peligroso, te avisa antes.

**Funciona si:** la cifra de «oro por hora» se parece a lo que ganaste de verdad (dime las dos).

## 6. Lo que suelta una criatura (5 min)

1. Pasa el ratón por un jabalí o un lobo. La primera vez quizá no diga nada; un par de segundos después, dice hasta tres
   objetos con su porcentaje y lo que deja matarlo.
2. Selecciónalo y escribe `/alfa botin`: su página completa. Otra vez: se cierra.
3. Escríbelo en plena pelea: no abre nada hasta que termines.

**Funciona si:** los porcentajes se parecen a lo que ves caer.

## 7. Una mazmorra por dentro (15 min; T1)

Entra a las Minas de la Muerte, o a la que te toque por nivel.

1. Abre el plano (tecla M). Salen los jefes numerados, la entrada y puntos rojos. Con la rueda o con doble clic se acerca
   donde está el ratón; «Ver todo» regresa.
2. **¿Los puntos rojos quedan donde están los enemigos?** Si el primer grupo después de la entrada no coincide, dime cuál.
3. Camina un poco: ¿sale tu flecha, o dice «Vas por aquí (aprox.)»? Cualquiera de las dos me sirve.
4. Clic en un jefe: desplaza la lista y prueba «Para mí» y «De misión». Los nombres pueden tardar un segundo.
5. Adentro, escribe `/alfa confirmar` y sigue «¿Alfa sabe dónde estás dentro de una mazmorra?»: dime qué viste.

**Funciona si:** con el plano sabes hacia dónde va el siguiente jefe. Si no se entiende sin paredes, dímelo: ahí
decidimos si las dibujo.

## 8. Grupos (10 min; hace falta otra persona con esta misma versión)

1. Los dos con la misma misión: clic en la huella del rastreador, o clic derecho en la misión y «Buscar quién la hace».
   En unos 5 segundos sale su nombre, nivel y avance. «Invitar» la mete a tu grupo.
2. Ya en grupo, maten algo de la misión: bajo el objetivo sale el avance de cada quien y cambia solo.
3. Como líder, pulsa «¿Todos listos?» y «Pasar el mando». **Es lo que más me importa de esta parte.**
4. Abre tu guarida y que la otra persona pida entrar: te sale el aviso con «Invitar» y nadie entra hasta tu clic.
5. Toma una misión de juntar algo: el rastreador dice quién lo suelta y con qué porcentaje.

**Funciona si:** `/alfa errores` no dice «bloqueado» en ningún momento.

Si hoy no hay nadie contigo, haz solo el paso 5 y escribe `/alfa lobos` a una hora de mucha gente (T3): dime cuántos
con Alfa se ven.

## 9. El buscador de grupos del juego (2 min; T4)

Abre el buscador de grupos del juego, busca cualquier cosa y escribe `/alfa confirmar`. Pulsa «El
buscador de grupos de Forever» y dime qué dice: con eso se decide si Alfa puede usarlo.

## 10. Al final

`/alfa errores` (debe estar vacío) y `/alfa rendimiento`. Dime el pico, el fondo más largo y la memoria.

---

## Lo que tú decides (no hace falta el juego)

Los cinco carteles están en `paquetes/` (de `anuncio-1.7.0-1.png` a `anuncio-1.7.0-5.png`).

Ya decidido (10/12): título **dorado** y los **7 fondos**.

1. ¿Quieres una letra más gruesa en el título? Hay que bajar una fuente libre de 650 KB: dime sí o no.
2. ¿La galería de CurseForge se queda con su marco de siempre o usa el estilo de los carteles?
