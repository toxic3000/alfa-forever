# 1.5.8 — Lo que Toxic prueba en el juego antes de publicar

Las tres versiones anteriores salieron sin que el juego las corriera: esta no. El banco ya camina cuadro a cuadro y
compara la línea con la flecha (`docs/notas-1.5.8/banco.md`), pero hay cosas que solo el juego dice: si la cresta del
Marjal se pasa, si el elevador de Las Mil Agujas se une, cómo se ve la línea. Son **8 recorridos, unos 40 minutos**.
Primero el de Cocina.

**Antes de empezar:** instala el paquete de prueba con WoW cerrado. En el juego, escribe `/alfa errores borrar`.
Lleva el mapa (M) a la mano y el minimapa a la vista.

**Si algo no sale como dice aquí:** quédate donde estás y escribe `/alfa viaje`: copia lo que diga (o tómale captura)
junto con lo que dice la flecha, la captura del mapa abierto y el número del recorrido. Si hubo un error de Lua,
`/alfa errores` y «Copiar». Eso basta para reproducirlo en el banco (primero se agrega ahí y luego se arregla).

---

## 1. Tu caso: Cocina Artesano, de Menethil a Gadgetzan (el primero, 15 min)

Con tu humano guerrero (o cualquiera de la Alianza que no conozca el vuelo de Gadgetzan), en Menethil, con la guía de
**Cocina 1-300** en el paso de «Sorpresa de almejate» (Dirge Hojágil).

1. Toma el barco a Theramore. **Al bajar** (tras la pantalla de carga): la flecha **nunca** apunta al norte ni al
   oeste (a Los Baldíos), ni un momento. En 10 s o menos ya apunta al sur/sureste, y no dice «≈ 70 min».
2. Abre el mapa (M): **la línea punteada es el camino que sigue la flecha** (va hacia Tanaris, no sube por Los Baldíos ni
   da la vuelta por Desolace y Feralas). Ciérralo y mira el minimapa: la línea sale de ti hacia donde apunta la flecha.
3. Camina detrás de la flecha 1 o 2 minutos. Ve al Marjal Revolcafango 65,5 66,6 (donde tomaste la captura) y escribe
   `/reload`. **En 10 s o menos** la flecha vuelve a apuntar por su camino; el mapa y el minimapa dibujan lo mismo que
   ella. Nunca la vuelta de 30 000 yd.
4. Sigue la flecha hasta Gadgetzan. Si te lleva por la sierra del sur del Marjal y **llegas** a las Llanuras
   Centelleantes, la sierra vale. Si **topas con una pared** o una cuesta que no se sube: `/alfa viaje` y la coordenada
   (eso se corta en el mapa a pie). Si te lleva por el Gran Elevador de Las Mil Agujas, también vale.
5. En Gadgetzan **no** sale «Pueblo enemigo».
6. Al llegar con Dirge, la flecha dice que llegaste.

**Funciona si:** en ningún momento la flecha y la línea dicen cosas distintas, y nunca te manda al norte.

## 2. Salirte del camino y volver (3 min)

En Elwynn (de Villadorada a la Abadía) o en Los Baldíos (de la Encrucijada a Trinquete), con la flecha puesta:

1. Camina 2 s por el camino y luego **50 yd a un lado** (por el pasto). Para.
2. Vuelve a seguir la flecha: en **1 o 2 s** te manda **hacia adelante** (al camino más adelante o derecho al destino),
   nunca a donde empezaste ni hacia atrás. La línea del mapa cambia a la vez que la flecha.
3. Camina 30 s **junto** al camino, a unos 30 yd (como por un camino paralelo): la flecha apunta adelante todo el tiempo
   y la distancia baja.

**Funciona si:** la flecha nunca da media vuelta ni te regresa al inicio.

## 3. A caballo, una caminata larga (3 min)

De Thelsamar a Menethil por tierra (o cualquier camino de más de 2 km que no tenga vuelo), **montado**, siguiendo la
flecha desde que la pones:

1. En **10 s o menos** la flecha deja de ir derecho por las montañas y sigue su camino (por el túnel de Dun Algaz).
2. No cambia de idea a medio camino ni da media vuelta.

**Funciona si:** el camino llega aunque vayas rápido.

## 4. Ventormenta: a la Cocina por las calles (3 min)

Desde el Distrito de Mercaderes, pon la flecha en el **instructor de Cocina** (en la guía de Cocina, o desde la
Enciclopedia «Guíame»).

1. La línea del mapa va **por las calles** (con sus vueltas), no en diagonal a través de casas y canales.
2. Llegas a él siguiendo la flecha.

**Funciona si:** nunca te manda «por abajo» de la ciudad.

## 5. Forjaz: el instructor de Cocina (3 min)

Desde la Gran Fundición, pon la flecha en el **instructor de Cocina de Forjaz** (Daryl Riknussun).

1. La flecha tiene camino (no se queda derecho ni dice «sin camino»).
2. Te lleva **adentro**, a su cuarto: nunca a la montaña de arriba de la ciudad.

**Funciona si:** llegas a su lado.

## 6. Entrañas (si tienes uno de la Horda, 3 min)

Del posadero de Entrañas a la **instructora de Cocina** (Eunice Burch):

1. La flecha te lleva por los pasillos de abajo; nunca dice «llegaste» arriba, en las ruinas de Lordaeron.

**De paso, en 4, 5 y 6 (un dato para el mapa a pie, 1 min):** escribe `/run print(IsIndoors())` en tres lugares y
anota lo que dice cada uno (`true` o `false`): en una calle de Ventormenta (Distrito de Mercaderes), en la Gran
Fundición de Forjaz y en un pasillo de Entrañas. El mapa a pie escoge tu piso al empezar con eso (calle o adentro);
si en Forjaz o Entrañas dice `false` estando adentro, hay que escogerlo de otra manera.

## 7. Encrucijada → Cima del Trueno (si tienes uno de la Horda, 3 min)

A pie, sin volar: la flecha tiene camino en **10 s o menos** y no da una vuelta enorme. `/alfa viaje` no dice «lejos».
(Con la Alianza, lo mismo de Astranaar a Auberdine a pie.)

## 8. ¿Se guardó tu última salida? (2 min, al final)

1. Juega unos minutos y **sal del juego como siempre** (no con /reload).
2. Entra otra vez y abre `/alfa confirmar` → «¿Se guardó tu última salida?»: dice que **se guardó bien** (unos
   segundos de diferencia). «Abrirlo» dice además «Lo que Alfa guarda está sano».
3. (Opcional) Juega 3 minutos y cierra el juego **a la fuerza** (Administrador de tareas). Al volver, el mismo punto
   dice que Alfa **no vio ~3 min** de juego (y una línea en el chat).

---

## Al terminar

- `/alfa errores`: vacío. Si no, «Copiar».
- Si los 8 salieron bien: la 1.5.8 se puede publicar. Si uno falló: con lo que copiaste se agrega al banco (falla ahí
  primero), se arregla y se vuelve a probar **ese** recorrido.
