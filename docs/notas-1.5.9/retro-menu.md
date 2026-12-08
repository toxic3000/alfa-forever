# Menos es más: el menú de Alfa y «¿Qué quieres hacer?»

Retrospectiva del 07/12/2026, sobre la 1.5.8. Solo se leyó y se midió; no se cambió nada.
Lo que tienes que decidir está en la **parte 6**: 12 cambios, sí o no a cada uno.

## 1. Lo corto

1. **Tenías razón con «entregar».** La opción existe, pero te falló. El 5 de diciembre elegiste «Solo listas» y Alfa te armó
   una ruta de 5 misiones **de las que solo 2 estaban listas**. La primera parada era una misión de grupo sin terminar.
   Son cuatro trabas y se arreglan fácil (parte 2).
2. **Tenías razón con el oro.** Alfa te propone **lo mismo en Menethil, Bahía del Botín, Theramore y Ventormenta**, y en
   ninguna te dice qué cazar. Eso falta de verdad. Hice la cuenta con los datos libres que Alfa ya usa y sí se puede.
3. **El monstruo, en números:** 28 páginas, 694 ajustes a la vista, 110 comandos y **10 maneras distintas de armar un plan**.
   De todos esos ajustes, el contador de Alfa anota **9** cambiados por ti.
4. **Propongo:** 6 nombres claros en el menú, una portada que cabe en una sola pantalla y en ella «¿Qué quieres hacer?» con
   casillas. Nada de lo que usas se pierde.

Así se vería, hecho con las piezas reales de Alfa (los datos son de ejemplo): `tools/banco/shot-159-menu-propuesta-inicio.png`

## 2. Por qué no encontraste lo que ya existía

### Entregar mis misiones listas

| Qué pasa hoy | Qué debería pasar |
|---|---|
| **«Solo listas» mete misiones sin terminar.** Si alguna vez metiste una a mano, se queda metida para siempre, aunque pidas solo las listas. Te metió 3 así: una de grupo y dos dentro de Cavernas de Brazanegra que ya ni dan experiencia. | Solo las listas. Siempre. |
| **El botón se esconde.** Mientras sigues «Cerrar mis misiones», desaparecen «Entregarlas ahora» y la oferta del rastreador. | Siempre en el mismo lugar. |
| **Con una sola lista se niega:** «Necesitas al menos 2 misiones». | Con una también te lleva. |
| **Las misiones propias de Forever quedan fuera.** Alfa dice que no sabe dónde se entregan. De tus 9 misiones, 3 son así, y una ya estaba lista. **La 1.4.6 sí conocía esas 3; la 1.5 las perdió.** | Preguntarle al juego. Alfa ya lo hace en «Llévame»; aquí no. |

Las tres primeras ya estaban en la 1.4.6. La cuarta es un paso atrás de la 1.5.
Así te quedó la portada ese día, reproducida con una copia de tus datos: `tools/banco/shot-159-menu-solo-listas.png`.

Además, la misma acción tiene **cinco nombres** (Entregarlas ahora, Vuelta a entregar, Cobra tus misiones, Entrega tus
misiones, Solo listas) y en la portada no está con ninguno, salvo dentro del plan de 30 minutos, mezclada con otras cosas.

### Hacer oro según dónde estoy

Probado con tu personaje (guerrero 35, 24 de oro, Minería 122) en cuatro lugares. En los cuatro sale lo mismo:

1. Vende lo que no usas.
2. Cobra tus misiones listas.
3. «Mi ruta: hacer oro», que son misiones.

- Para decirte qué cazar, Alfa necesita haber visto 8 botines del mismo enemigo. En tu archivo hay 9 botines **en total**.
- Primero tienes que escribir una cantidad. No puedes pedir solo «quiero hacer oro un rato».
- El «oro por hora» de vender tus cosas no es real: multiplica una venta de una sola vez como si la repitieras toda la hora.
- Tu archivo lo confirma: armaste la ruta «Hacer oro» **dos veces**, y la segunda no pasó de un minuto.

### El buscador encuentra interruptores, no acciones

| Escribes | Te da |
|---|---|
| entregar | 30 ajustes y 2 preguntas a Lya; nada que te lleve |
| cocina | te manda a Pesca |
| mapa | 99 ajustes |
| vender | 110 ajustes |
| guía | 126 ajustes |
| farmear · subir cocina · quitar candado | nada |

Captura: `shot-159-menu-buscar-entregar.png`.

## 3. Lo que hay hoy

«Pantallas» es cuánto hay que bajar para ver la página entera.

| Menú | Página | Qué hace | Botones | Ajustes | Pantallas | A dónde iría |
|---|---|---|---|---|---|---|
| **Hoy** | Hoy | Portada: guía, tiempo, avisos, números | 52 | 1 | 4 | **Inicio** (una pantalla) |
| **Planes** | Planes | Las guías que sigues | 5 | 0 | 1 | Misiones |
| **Aventura** | Ruta | Guía, misiones, planes y rutas propias | 39 | 7 | 5 | Misiones |
| | Mazmorras | La de tu nivel y todas | 13 | 0 | 1 | Misiones |
| | Enciclopedia | Solo botones que abren otra ventana | 13 | 2 | 2 | El buscador de arriba |
| **Personaje** | Talentos | Qué talento poner | 31 | 4 | 4 | Mi personaje |
| | Combate | Medidor y avisos de pelea | 30 | 48 | 4 | Mi personaje |
| | Curación | Marcos para curar | 58 | 30 | 8 | Mi personaje |
| | Bolsas | Bolsas y banco | 56 | 32 | 7 | Mi personaje |
| | Lya | Tu loba | 52 | 34 | 7 | Manada, y un clic en Lya |
| **Mundo** | Mundo | Abrir el mapa y sus capas | 34 | 10 | 4 | Mapa (se abre directo) |
| | Recolección | Minas y hierbas | 20 | 17 | 4 | Oficios y oro |
| | Paisaje y gráficos | Filtros de imagen | 21 | 5 | 2 | Ajustes |
| **Oficios** | Comercio | Precios, subasta **y tus oficios hasta abajo** | 64 | 29 | 9 | Oficios y oro |
| | Pesca | Pescar | 63 | 48 | 9 | Oficios y oro |
| **Manada** | La Jauría | Tu clan y tu grupo | 63 | 47 | 12 | Manada |
| **Ajustes** | Estilo y sonido | Aspecto, sonido y avisos | 139 | 61 | 13 | Ajustes |
| | Misiones · Comodidades · Guía | Lo automático, la flecha, el rastreador | 93 | 242 | 2 a 9 | Ajustes |
| | Descubrir | En realidad, mazmorras y raros | 40 | 36 | 5 | Ajustes |
| | Apariencia · Mapa · Mando · Otros addons · Acerca de · Dos pantallas · Lo que cambiaste | | 46 | 44 | 0 a 3 | Ajustes; las vacías se esconden |

### Cuántos clics cuesta cada cosa

El primer clic es el lobo del minimapa. «Bajar» es deslizar la página.

| Quiero… | Hoy | Con la propuesta |
|---|---|---|
| Entregar mis misiones listas | 4 y bajar (y sale mal) | **3** |
| Hacer oro desde donde estoy | 5 y bajar, en 3 ventanas (y no sirve) | **3** |
| Subir Cocina | 3 y bajar. Si entras por «Oficios», está en la **4.ª pantalla de Comercio** | **3** |
| Seguir mi guía | 2 | **2** |
| Ir con un instructor | 2 y bajar dos pantallas | **2** |
| Vender | 4 y bajar dos pantallas (no hay botón «Vender») | **2** |
| Ver mi mapa | 3 | **2** |
| Hacer una mazmorra | 4 | **3** |

Con la propuesta nunca hay que bajar.

### Lo que está repetido

- **10 maneras de armar un plan:** Tu guía · ¿Cuánto tiempo tienes? · ¿Qué quieres hacer? · Cerrar mis misiones · Vuelta a
  entregar · Recoger misiones · Circuito de la zona · Un plan para conseguir · Mi ruta (con 5 plantillas) · Mis planes.
- **11 botones para pedir menos Alfa:** Sencillo · Solo lo básico · Modo seguro · ¿Cuánto ruido? · Calma · Callar lo que se
  repite · Modo ligero · Modo Zen · Mapa limpio · Modo foco · Esconder todo Alfa. La página de ajustes hasta pregunta «¿Te abruma?».
- **Misiones se ajusta en 3 páginas**, la flecha y el mapa en 4, y los avisos casi en todas.
- **El clic derecho del lobo** abre un menú de 21 renglones.
- **«Sencillo» esconde lo equivocado:** quita Oficios, Mazmorras y Manada, pero deja la página de 139 botones. Así viene
  de fábrica para quien instala Alfa por primera vez.

### Lo que está mal nombrado

| Hoy dice | Propongo | Por qué |
|---|---|---|
| Hoy | **Inicio** | Es la portada |
| Aventura / Ruta / Planes | **Misiones** | Son tres nombres para tus misiones y guías |
| Oficios | **Oficios y oro** | Hoy abre precios y subasta; tus oficios van primero |
| Mundo | **Mapa** | Es el mapa |
| Personaje | **Mi personaje** | |
| Manada / La Jauría | **Manada** | Un solo nombre |
| Cerrar mis misiones | **Terminar mis misiones** | «Cerrar» suena a borrarlas |
| Vuelta a entregar, Cobra, Entregarlas… | **Entregar lo listo** | Una acción, un nombre |
| Recoger misiones / Circuito de la zona | **Misiones cerca** | |
| Un plan para conseguir… | **Conseguir un objeto** | |
| Buscar cerca / Llévame a… / Más lugares | **Llévame a…** | |
| Biblioteca de guías | **Elegir otra guía** | |
| Comodidades | **Ayudas automáticas** | Vender lo gris, reparar, aceptar… |
| Descubrir | **Mazmorras y raros** | |
| Estilo y sonido | **Cómo se ve** y **Cuánto habla** | Son dos cosas |

### Lo que sí usas (según tu archivo)

Las guías de zona, las de Cocina y Primeros auxilios, las misiones de mazmorra y la pesca. **Lo que más tocas es mostrar y
esconder la ventana de guía: 51 veces.** Todo eso queda a uno o dos clics.

## 4. El menú que propongo

```
┌──────────────────┬───────────────────────────────────────────────────────┐
│  ALFA            │  Guerrero · Nivel 35                  [ Buscar…     ] │
│                  ├───────────────────────────────────────────────────────┤
│ > Inicio         │  Tu guía: Vega de Tuercespina              [ Seguir ] │
│   Misiones       │  Ahora: caza panteras, a 2 min                        │
│   Oficios y oro  │                                                       │
│   Mi personaje   │  ¿Qué quieres hacer?  Marca una o varias              │
│   Mapa           │  [x] Entregar lo listo  [ ] Misiones cerca [x] Oro    │
│   Manada         │      3 misiones             10 aquí     panteras      │
│                  │  [ ] Subir un oficio    [ ] Mazmorra   [ ] Mandados   │
│                  │                                                       │
│                  │  4 paradas, unos 40 min                   [ Empezar ] │
│                  │  Ojo: pasas junto a enemigos de nivel 41              │
│   Avisos         │                                                       │
│   Ajustes        │  Llévame a…  Vender · Reparar · Instructor · Banco …  │
└──────────────────┴───────────────────────────────────────────────────────┘
```

| Menú | Adentro | Se junta o se muda aquí |
|---|---|---|
| **Inicio** | Tu guía · ¿Qué quieres hacer? · Llévame a… | Lo urgente (reparar, bolsas llenas) sale como un renglón, máximo dos |
| **Misiones** | Lo que sigo · Mis misiones · Elegir guía · Mazmorras | Ruta y Planes se vuelven una |
| **Oficios y oro** | Mis oficios · Juntar · Pescar · Vender y subastar | Tus oficios, que estaban hasta abajo de Comercio |
| **Mi personaje** | Talentos · Bolsas · Combate · Curación · Mi ficha | Los números de la portada: experiencia por hora, camino al 60, tu sesión |
| **Mapa** | Se abre el mapa, sin página en medio | Sus capas se eligen desde el mapa |
| **Manada** | Mi manada · Lya | Lya se queda tal cual, con sus historias y sus salchichas |
| **Ajustes** | 8 grupos con lo importante; el resto en «Ver todos» | Los interruptores de todas las páginas |

Los 8 grupos: Cómo se ve · Cuánto habla · Flecha y mapa · Misiones y guía · Ayudas automáticas · Bolsas y comercio ·
Pelea, mazmorras y raros · Manada. Al pie: reportar un problema, respaldos y acerca de.

**Se esconde, no se borra:** Otros addons y Mando (solo si los tienes), Dos pantallas (en «Cómo se ve») y los comandos, con
12 a la vista. **Se quitaría:** el editor «Mi ruta» con sus 5 plantillas, porque las casillas hacen lo mismo. De tus 6 rutas
guardadas, las dos que aparecen en tu historial suman dos minutos de uso.

## 5. «¿Qué quieres hacer?»

### Cómo funciona

1. Marcas una, dos o varias casillas.
2. Alfa arma **una sola ruta solo con eso**, desde donde estás, por el camino más corto, con vuelos y barcos.
3. Antes de salir te dice en un renglón: cuántas paradas, cuánto tardas y **si hay peligro** (zona del otro bando o enemigos
   muy arriba de ti). Si lo hay: «Ir de todos modos» o «Quitar esa parada».
4. Das **Empezar**. El rastreador dice «Parada 2 de 4», con «Saltar» y «Terminar».
5. Al acabar, un solo mensaje, y la flecha vuelve a tu guía.

**Reglas:**
- Lo que no marcaste no entra. Si tomas una misión en el camino, no se mete sola.
- Una casilla vacía sale apagada y dice por qué: «No tienes ninguna lista».
- Subir de nivel es «Tu guía» o «Misiones cerca».

### Qué ya hay y qué falta

| Casilla | Ya hay | Falta |
|---|---|---|
| **Entregar lo listo** | El orden, la flecha y juntar por personaje | Quitar las 4 trabas. *Chico* |
| **Misiones cerca** | Funciona: 10 misiones de tu nivel en Bahía del Botín, 4 en Costasur | En Menethil solo halló 1, porque no mira fuera de la zona. *Chico* |
| **Mandados** | Vendedor, reparar e instructor más cercanos | Meterlos a la ruta. *Chico* |
| **Hacer oro** | Vender y entregar | **Decirte qué cazar cerca de ti.** *Mediano* |
| **Subir un oficio** | Las guías de oficio | Meter su siguiente parada y que no mande a zonas altas. *Mediano* |
| **Una mazmorra** | La recomendada y «Prepárame» | Ponerla al final de la ruta. *Chico* |
| **Juntar todo en una ruta** | Ya se ordenan misiones entre sí | Que acepte también lo demás. *Mediano* |
| **Aviso de peligro** | Solo avisa cuando ya entraste a la zona | Avisar antes de salir. *Mediano* |

### ¿Se puede lo del oro?

Sí. Con los mismos datos libres que Alfa ya usa se puede saber cuánto deja cada enemigo, cuántos hay juntos y qué tan lejos
están. Hice la cuenta para un personaje de nivel 35, vendiendo todo al comerciante:

| Si estás en… | Te diría… | Deja más o menos |
|---|---|---|
| Bahía del Botín | Panteras y raptores, a unos 8 min | 4.8 de oro por hora |
| Theramore | Arañas del Marjal, a unos 5 min | 4.3 de oro por hora |
| Costasur | Espías del Sindicato, a unos 4 min | 4.1 de oro por hora |
| Menethil | Raptores y arañas de Arathi, a unos 7 min | 4.0 de oro por hora |

Ahora sí cambia según dónde estás. **Es cuenta de papel:** los minutos son en línea recta y en el juego dejará menos. Sirve
para elegir lugar; la cifra se corrige con lo que de verdad ganes.

## 6. Dime sí o no

| # | Cambio | Tamaño | Mi consejo |
|---|---|---|---|
| **1** | Arreglar «Entregar lo listo» (las 4 trabas) | Chico | **Sí, primero** |
| **2** | «¿Qué quieres hacer?» con casillas: entregar, misiones cerca y mandados | Mediano | **Sí, en esta versión** |
| **3** | Menú de 6 nombres | Chico | **Sí, en esta versión** |
| **4** | Portada de una sola pantalla | Chico | **Sí, en esta versión** |
| **5** | Un solo nombre para cada cosa | Chico | **Sí, en esta versión** |
| **6** | El buscador muestra primero acciones | Chico | **Sí, en esta versión** |
| **7** | El clic derecho del lobo, de 21 renglones a 8, con «Mostrar o esconder mi guía» arriba | Chico | **Sí, en esta versión** |
| **8** | Que «Sencillo» tenga el menú completo y esconda ajustes, no actividades | Chico | **Sí, en esta versión** |
| **9** | «Hacer oro» según dónde estás y tu nivel | Mediano | **Sí**, pero lo pruebas tú en el juego antes de publicarla |
| **10** | Casillas de oficio y mazmorra en la misma ruta | Mediano | Sí, en la siguiente |
| **11** | Ajustes en 8 grupos, y un solo botón de «menos Alfa» en vez de 11 | Grande | Sí, en la siguiente |
| **12** | Quitar el editor «Mi ruta» y sus plantillas | Mediano | Sí, cuando las casillas ya estén probadas |

Del 1 al 8 casi todo es acomodar y renombrar lo que ya funciona, con poco riesgo. El 11 toca muchas páginas: por eso no lo
pondría en la versión que debe ser la más estable.

---

## Apéndice para quien lo programe

**Entregar**
- `src/Alfa_Rutas/Cerrar.lua:233`: `incluir` se revisa antes que el filtro. Igual en `v1.4.6`.
- `src/Alfa_Rutas/Vuelta.lua:39`: `MIN_LISTAS = 2`. Igual en `v1.4.6`.
- `src/Alfa_Rutas/Pagina.lua:44` y `Vt.Aviso`: se esconden con `Vt.Entregando()`. Igual en `v1.4.6`.
- `Vt.Listas()` con los datos cargados usa `C.Mision(qid)` y `I.FinDe`; sin ficha da `p = nil`. `Lg.DelJuego(qid)`
  (`Ligero.lua:269`) sí pregunta al juego, pero solo lo usan `IrMision`, `MotorPasos` y la rama `sinCargar`.
- `Cerrar.lua`, `it.despues = r[1]`: en una lista sin ficha puede decir «Ya no da XP» en vez de «No sé dónde se entrega».

**Oro**
- `Conseguir.lua`, `Cs.Oro`: pide una meta en cobre; `porHora = gana * 60 / minutos` también en «vender».
- `Cs.Cazar` pide `CAZA_MIN = 8` botines por PNJ en `N.Aprende`. Con los datos de Toxic, `k` máximo 2: conviene revisar por
  qué `Ap.AlBotin` anota tan poco en el juego.
- Boceto: en VMaNGOS, por PNJ, `gold_min/gold_max` más la suma de probabilidad × `sell_price` de `creature_loot_template` y
  `reference_loot_template` (sin objetos de misión). Da un número por PNJ para `pnj_info`. Grupos de 130 yd con 8 o más
  enemigos, 30 s por pelea más caminar, topado por lo que tardan en volver. Falta medir el viaje con `N.Viaje`.

**Armar la ruta:** `Plan.PasosDe(lista, desde, costo, ordenador)` ya sirve a Cerrar y a Circuito. El mezclador junta las
`pm` de cada casilla y usa `Cr.Medidor` y `Ci.Ordenar`; el oro y los mandados entran como paradas `ir`. Se instala con
`Guias.Def`, `Instalar` y `Abrir`. Sin el rearmado solo de `Cr.Actualizar`.

**Menú:** `SECCIONES` y `ORDEN_AJUSTES` en `motor/Alfa/UI/Options.lua:2535`, `N.ESENCIALES` y `N.AVANZADAS` en
`src/Alfa_Nucleo/Modo.lua`. La maqueta lo hace sin tocar código.

**Escenas** (`tools/banco/`): `analisis159_menu_inventario.lua` (páginas y largos; `BANCO_MODO=sencillo`),
`_ajustes.lua` (claves y comandos), `_acciones.lua` (entregar, oro y asistente; con `BANCO_GUARDADAS` sobre una **copia** de
los datos de Toxic), `_buscar.lua` (buscador, circuito y recoger) y `_maqueta.lua`. El banco no trae las bolsas reales de
Toxic ni nombres de misiones. Capturas: `tools/banco/shot-159-menu-*.png`.
