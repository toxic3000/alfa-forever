# Alfa 1.8.2: plan, 30 mejoras

Lo que pidió (19/12): un análisis de unas 30 mejoras críticas, útiles y de peso. Afinar mucho lo que ya hay y, en cada afinamiento, sumar lo que Alfa todavía no tiene, para que de verdad sea el todo en uno. «Todo lo de la lista va», en la siguiente versión.

De dónde salen: de lo que guardó su juego (`tools/leer_juego.py`, guardado el 19/12 a las 00:25: 7 días de uso medido, 27 días de experiencia y oro, 3 entradas con la 1.8.1) y del código de hoy. Primero se buscó si ya existía cada idea. Lo que ya está hecho no aparece como nuevo: en su lugar se dice qué se afina.

Cada mejora trae:

- **H (hecho):** lo que se vio en su juego o en el código.
- **I (interpretación):** lo que deduzco y todavía no veo.
- **Solución:** qué se hace.
- **KPI:** cómo sabemos que quedó (de dónde a dónde).
- **Modelos:** solo los que deciden algo.
  - MT: Mapa ≠ Territorio
  - PP: Primeros principios
  - 2O: Segundo orden
  - Inv: Inversión
  - CC: Círculo de competencia
- **Tamaño:** chico, mediano o grande.
- **Afinar** o **Nuevo**: 19 afinan lo que hay, 11 traen algo que Alfa no tiene.

Reglas que siguen valiendo:

- **Nada repetido** (1.8.1): un solo cálculo por dato; cada lugar lo lee. Aquí, «Su hora» (mejora 7) es la única cuenta de experiencia y oro por actividad. La leen «Para ti», el oro, el plan del 40 y Lya.
- **Menos es más:** lo nuevo va donde usted ya mira, no en un nombre nuevo del menú. El menú se queda con sus siete nombres.
- **Pruebas que fallan primero:** cada mejora lleva su escena del banco, que falla con el código de hoy.
- **Lo visual se le enseña antes de hacerlo:** van marcadas con 👁 (mejoras 6, 9, 11, 22, 23, 24, 25 y 27).

---

## Lo que dicen sus números (H de todo el plan)

| Qué | Dato de su juego |
|---|---|
| Carga de Alfa al entrar | 4.282 ms a la mitad (3 entradas); Rutas 607 ms, Núcleo 406 ms. «Guias_Alianza_2» 6.906 ms en una sola entrada (18/12, cuando todo tardó 11,2 s) |
| El cuadro más largo al entrar | 118 ms (`comodidades.bolsas`); antes de la 1.8.1, 234 ms |
| Tirón jugando | 12 de 25 ms o más; los peores, 56 y 54 ms (`mazmorras.nombresEntrar`, en dos sesiones), y 33 y 35 ms (`Bolsas/Bolsas.lua:437`) |
| Trabajo de fondo más largo | 10,1 ms (`Alfa_Rutas/Tareas.lua` «hacer:armar»); `/alfa confirmar` lo marca como NO |
| Memoria | De 42,4 a 62,3 MB en 6 min; Núcleo de 7,8 a 14,5 MB; lo guardado, 777 KB (comercio 286 KB) |
| Muertes | 20 el 11/12 (8 h 25 min) y 24 el 13/12 (6 h 32 min); los otros días, 0 a 2 |
| Experiencia por hora | 4.616 de promedio en 27 días; 18.577 el 18/12 (4 veces más) con 1 sola misión |
| Oro por hora | Menos de 1 de oro en 7 de 10 días (de 17 a 88 de plata); 2 oro 34 el 18/12. Esa cuenta no ve la subasta ni el correo (vendió 20 cosas en la subasta). Es guerrero 38: la montura del 40 cuesta unos 100 de oro |
| Páginas que abre (7 días) | Mis misiones 88, Planes 42, Inicio 36, Mi manada 15, Mis oficios 14, Talentos 14, Enciclopedia 8, Mazmorras 5, «Cómo voy» 1 |
| Nunca abiertas | Para ti, Juntar, Pescar, Vender y subastar, Curación, Bolsas, Lya |
| La flecha | 0 de 19 acciones usadas (su menú tiene hasta 14 opciones); 141 caminos, 0,2 s de promedio y 7,0 s el peor |
| El mapa de Alfa | 10 veces abierto; solo tocó «cerrar» (3 veces); 15 botones sin tocar |
| Ajustes «Estilo y sonido» | 5 visitas, 31 botones sin tocar |
| Avisos | 50 en 7 días (26 distintos): tocó 4, cerró 9 con la X, 8 se fueron solos, 29 los dijo Lya |
| Teclas | Ningún botón del paso tiene tecla; abre Alfa siempre por el minimapa (21 de 21) |
| Su hermandad | Nadie más con Alfa entre 29 conectados |
| Lo que aprendió de Forever | 77 misiones, 143 PNJ, 26 objetos del mundo y el botín de 180; el comparador falla (KeyError) |

---

## Frente 1. Entrar y jugar sin esperas

### 1. La carga, medida de verdad  ·  chico  ·  Afinar

- **H:** `motor/Alfa/Base/Ciclo.lua:77-87` mide cada paquete desde el `ADDON_LOADED` anterior. «Guias_Alianza_2» pesa 60 KB (`Pasos1.lua`) y salió con 6.906 ms en una de tres entradas: la del 18/12, cuando la carga entera fue de 11,2 s (las otras dos, 4,1 y 4,3 s).
- **I:** ese número cuenta también la espera entre un paquete y otro (lo que carga el juego en medio y el momento en que Alfa pide la guía), no lo que cuesta leerla. Hoy no sabemos cuánto tarda de verdad cada parte.
- **Solución:** medir cada paquete que Alfa carga a pedido alrededor de su propia carga (antes y después de `LoadAddOn`), y aparte lo que se espera entre uno y otro. `/alfa rendimiento` y `leer_juego.py` dicen las dos cosas.
- **KPI:** paquetes con su costo propio medido: 0 → todos; «Guias_Alianza_2» con su número real (se espera < 100 ms).
- **Modelos:**
  - MT: el número de 6,9 s es el mapa; el territorio es un archivo de 60 KB.
  - Inv: optimizar la guía equivocada por creerle a la medida. Esta mejora va antes que la 2.

### 2. Alfa entra más ligero  ·  mediano  ·  Afinar

- **H:** 4.282 ms de carga a la mitad (3 entradas); Rutas 607 ms y Núcleo 406 ms son los más pesados.
- **Solución:** con la medida buena (mejora 1), pasar a después de entrar lo que no se ve en los primeros segundos (índices, páginas que no abrió, módulos sin abrir en la sesión), en pedazos y sin tocar lo que se pinta al entrar.
- **KPI:** carga de Alfa a la mitad: 4,3 s → 3,0 s o menos (−30 %), medida igual antes y después.
- **Modelos:**
  - 2O: lo que se pasa a después no debe caer en la primera pelea: se manda al fondo con su tope (`N.Tarea.Limite`).
  - Inv: que algo deje de estar listo cuando lo pide. Cada cosa movida lleva su prueba de «la primera vez que lo abres».

### 3. El primer cuadro al entrar  ·  chico  ·  Afinar

- **H:** el cuadro más largo al entrar es de 118 ms, en `comodidades.bolsas` (antes de la 1.8.1 eran 234 ms). Jugando, el temporizador de `Bolsas/Bolsas.lua:437` dio tirones de 33 y 35 ms en dos sesiones.
- **Solución:** armar las bolsas por partes, como ya se hace con sus casillas (1.7.3), y partir ese temporizador.
- **KPI:** al entrar 118 → 50 ms o menos; el temporizador de las bolsas 35 → 16 ms o menos.
- **Modelos:**
  - PP: un cuadro de 118 ms se siente como un tirón; uno de 50 ms casi no.

### 4. Fondo sin tirones  ·  chico  ·  Afinar

- **H:** el trabajo de fondo más largo dura 10,1 ms (`Alfa_Rutas/Tareas.lua` «hacer:armar»), y `/alfa confirmar` lo marca como NO. Lo apuntado de la 1.8.1: la primera vez que abre «Para ti» o la Enciclopedia hay un cuadro de 27 a 44 ms (`AD.CargarObjetos`).
- **H:** el tirón más largo jugando, 56 ms, y el de 54 ms de otra sesión salen de `mazmorras.nombresEntrar`.
- **Solución:** «hacer:armar» cede antes de pasar el tope; el catálogo de objetos y los nombres de la mazmorra se arman en pedazos.
- **KPI:** fondo más largo 10,1 → 8 ms o menos; primera vez del catálogo 44 → 16 ms o menos por cuadro; `nombresEntrar` 56 → 25 ms o menos.
- **Modelos:**
  - MT: el banco mide 8 ms y su juego 10,1. La vara es la de su juego.

### 5. La memoria que no sube  ·  mediano  ·  Afinar

- **H:** de 42,4 a 62,3 MB en 6 minutos; el Núcleo pasa de 7,8 a 14,5 MB. Lo guardado pesa 777 KB, y 286 KB son de comercio.
- **I:** el Núcleo junta tablas por sesión que no suelta; comercio guarda precios viejos.
- **Solución:** `tools/memoria.py` con una hora de juego del banco para hallar lo que crece; soltar lo que no se usa en 5 minutos y podar los precios de más de 30 días.
- **KPI:** Núcleo a la hora 14,5 → 10 MB o menos; lo guardado de comercio 286 → 150 KB o menos.
- **Modelos:**
  - Inv: borrar precios que sí sirven. Se poda por antigüedad y solo lo que no está en sus bolsas ni en sus oficios.

---

## Frente 2. Qué hacer ahora

### 6. «Para ti» donde usted ya mira  ·  mediano  ·  Afinar  ·  👁

- **H:** «Para ti» no se abrió ni una vez; Mis misiones se abrió 88 veces e Inicio 36, y tocó 14 veces un renglón del recuadro.
- **I:** la pestaña está bien hecha, pero vive donde no pasa.
- **Solución:** cuando la guía no tiene nada cerca o se termina, el «Luego» del recuadro dice la mejor opción de «Para ti», con «Ir». Mis misiones lleva arriba las tres primeras. Es la misma lista, sin otra cuenta.
- **KPI:** usos de «Para ti» (el renglón o la pestaña) 0 → 1 o más por sesión.
- **Modelos:**
  - 2O: si el recuadro gana un renglón, otro se va: la sugerencia de «Para ti» reemplaza a la de hoy, no se suma.
  - Inv: que estorbe a quien sí sigue su guía. Solo sale cuando la guía no tiene paso cerca.

### 7. «Su hora»: lo que mejor le funciona  ·  mediano  ·  Nuevo

- **H:** el 18/12 hizo 18.577 de experiencia por hora con 1 sola misión, y el 13/12, 3.295. Alfa guarda el total por día, pero no qué hizo para lograrlo.
- **Solución:** una sola cuenta, «Su hora». Anota la experiencia y el oro por actividad (misiones, mazmorra, caza, oficio, viaje) y por zona, y deja de contar cuando está quieto. «Para ti» ordena con sus propios números cuando los hay («En mazmorras usted hace 4 veces más»).
- **KPI:** sugerencias de «Para ti» con su ritmo medido: 0 → todas las de actividades que ya hizo.
- **Modelos:**
  - PP: lo que sirve a otros no es lo que le sirve a usted; su propio ritmo es el dato.
  - CC: sé contar experiencia y oro; no sé separar la actividad sin errores. Las mezclas (misión dentro de una mazmorra) se cuentan como mazmorra, y así se dice.

### 8. Planes que no se tiran  ·  chico  ·  Afinar

- **H:** en Planes tocó «Ya no lo quiero» 5 veces y «Quitar» 2. El aviso «Plan quitado» se fue solo 2 de 2.
- **Solución:** al quitar un plan no sale aviso. Una sola vez se pregunta por qué (está lejos, es difícil, ya no me interesa) y Alfa deja de ofrecer los parecidos.
- **KPI:** planes que propone Alfa y usted quita: se mide la base en la primera semana → la mitad.
- **Modelos:**
  - Inv: preguntar siempre sería ruido. Es una pregunta por razón y se puede saltar.

### 9. Una tecla para el paso y la flecha  ·  chico  ·  Nuevo  ·  👁

- **H:** ningún botón del paso tiene tecla (`/alfa confirmar`: NO) y la flecha no tiene ninguna acción usada.
- **Solución:** una vez, en el recuadro: «Póngale una tecla», con una tecla libre sugerida (nunca una de las suyas). Un clic la pone y se puede cambiar en «Tus atajos».
- **KPI:** teclas puestas para el paso: 0 → 1.
- **Modelos:**
  - Inv: pisar una tecla que ya usa. Solo se sugieren teclas sin nada asignado en el juego.

### 10. Pedir grupo en un clic  ·  chico  ·  Nuevo

- **H:** el juego no deja armar grupo para sus misiones (`/alfa confirmar`: NO en 16 de 16), y nadie de su hermandad tiene Alfa, así que el buscador de la manada no encuentra a nadie.
- **Solución:** en una misión élite o de grupo, y en Mazmorras, el botón «Pedir grupo» escribe en su caja de chat «Busco grupo para [misión] en [zona]», con el enlace de la misión. Usted lo manda con Enter. Alfa nunca manda nada solo (regla 3 de Blizzard).
- **KPI:** misiones élite que hoy no tienen camino: un clic para pedir ayuda (0 → todas).
- **Modelos:**
  - 2O: el canal de grupo ya existe en el juego. No se crea otro.
  - Inv: que parezca spam. Solo con su clic y solo en su caja de chat.

---

## Frente 3. Pelear y sobrevivir

H del frente: 20 muertes el 11/12 y 24 el 13/12. El aviso que más toca es «Zona peligrosa» (2 de 5).

### 11. «¿Puedo con esto?»  ·  mediano  ·  Nuevo  ·  👁

- **H:** Alfa avisa de zonas peligrosas (`Rutas/Peligro.lua`) y antes de un jefe (`Mazmorras/AntesDelJefe.lua`), pero no de un grupo de enemigos normales.
- **I:** muchas de esas muertes son jalar a uno y que vengan tres.
- **Solución:** al apuntar a un enemigo fuera de pelea, una línea en su cuadro: cuántos más hay pegados a él (placas de nombre hostiles a pocos metros), su nivel y si son élite. Si la suma pasa de lo que usted aguanta, la línea sale en rojo.
- **KPI:** muertes por hora en días malos: 3,7 → 1,5 o menos.
- **Modelos:**
  - CC: no sé cuáles vienen juntos; el juego no lo dice. Se cuenta la cercanía y así se dice («cerca de él: 3»).
  - Inv: que diga «fácil» y muera. Nunca dice «fácil»: solo «cerca de él» y «peligroso».

### 12. «Viene uno más»  ·  chico  ·  Nuevo

- **Solución:** en pelea, si aparece un enemigo nuevo que va hacia usted, un pulso discreto en el borde y un sonido corto. Una vez por enemigo.
- **KPI:** el mismo de la 11.
- **Modelos:**
  - Inv: que suene a cada rato en una mazmorra. Va apagado dentro de instancias de grupo y solo cuenta enemigos nuevos.

### 13. «¿Qué me tumbó?» que enseña  ·  chico  ·  Afinar

- **H:** al morir salen dos cosas aparte: «¿Qué me tumbó?» (`Combate/Caida.lua`) y «¿Cuerpo o ángel?» (`Comodidades/Fantasma.lua`).
- **Solución:** una sola tarjeta: qué lo tumbó, cuántos le pegaban, un consejo concreto («fueron 3 a la vez: use “¿Puedo con esto?”») y el botón de volver a su cuerpo.
- **KPI:** tarjetas al morir: 2 → 1.
- **Modelos:**
  - 2O: juntar las dos no debe esconder la decisión de cuerpo o ángel: va como botón dentro.

### 14. «Zona peligrosa», antes y con salida  ·  chico  ·  Afinar

- **H:** es el aviso que más toca (2 de 5), pero sale al entrar a la zona (`Rutas/Peligro.lua`).
- **Solución:** que salga cuando la ruta va a cruzar esa zona, no cuando ya está adentro, con «Llévame por otro lado» o la misión de su nivel más cercana.
- **KPI:** avisos de peligro que llegan antes de entrar: 0 → todos los de la ruta.
- **Modelos:**
  - PP: un aviso de peligro sirve antes, no después.

### 15. Lo que lleva para no morir  ·  chico  ·  Afinar + Nuevo

- **H:** `Inicio/Comida.lua` cuenta comida y agua, pero no pociones ni vendas.
- **Solución:** la misma cuenta suma pociones de vida y vendas. Si quedan menos de 2 y va a una zona o mazmorra de su nivel, sale una línea en «Listo para salir» con dónde comprar.
- **KPI:** salidas sin pociones ni vendas: se mide la base → 0.
- **Modelos:**
  - 2O: no debe repetir lo de la comida: es una sola cuenta, «lo que lleva», con tres renglones.

---

## Frente 4. Oro y el nivel 40

H del frente: menos de 1 de oro por hora en 7 de 10 días; Alfa no ha guardado ninguna vuelta de oro. Esa cuenta no ve la subasta ni el correo, y usted vendió 20 cosas en la subasta (`/alfa confirmar`, la comisión). A los 40 la montura cuesta unos 100 de oro y usted es guerrero 38. «Camino a su montura» vive en «Cómo voy», que abrió 1 vez en 7 días.

### 16. Medir el uso donde sí ocurre  ·  chico  ·  Afinar

- **H:** el registro de uso (`Alfa_Nucleo/Uso.lua`) cuenta las páginas de la ventana, el mapa, la flecha y los avisos.
- **I:** «Vender y subastar», «Pescar» y «Juntar» salen como nunca abiertos, pero se usan desde las ventanas del juego (la tarjeta al vender, la barra de pesca, las capas del mapa). Hoy no se sabe si sirven.
- **Solución:** cada módulo anota su uso donde ocurre, con el mismo `N.Uso`.
- **KPI:** módulos con uso medido: los que tienen página → todos.
- **Modelos:**
  - MT: «nunca abierto» puede ser «usado sin abrir». Sin esto, quitar algo sería a ciegas.

### 17. De dónde vino y a dónde se fue su oro  ·  mediano  ·  Nuevo

- **H:** `N.Oro` cuenta el oro de la sesión, pero no lo separa, y lo que se ve por día no incluye la subasta ni el correo.
- **Solución:** «Su hora» (mejora 7) lo separa: misiones, botín vendido, subasta, y en gastos reparar, entrenar, vuelos y compras. Sale en «Cómo voy» y al cerrar la sesión.
- **KPI:** oro de la sesión explicado por partes: 0 → 100 %, con la subasta y el correo dentro.
- **Modelos:**
  - MT: el oro por hora de hoy deja fuera la subasta; puede que gane más de lo que dice.
  - PP: no se puede ganar más oro sin saber dónde se va.

### 18. Juntar en el camino  ·  mediano  ·  Nuevo

- **H:** Recolección arma su propia ruta (`Alfa_Recoleccion/Llevar.lua`), aparte de la guía.
- **Solución:** si tiene un oficio de recolección, los puntos que quedan a 1 minuto o menos de su ruta salen como paradas opcionales en el recuadro («+1 min: Hierro»). Un clic las suma.
- **KPI:** oro por hora en días de misiones: 0,2-0,9 → 1,5 oro o más.
- **Modelos:**
  - 2O: más paradas alargan la ruta. Solo se ofrece lo que suma 1 minuto o menos.
  - CC: no sé qué oficios tiene usted. Se lee del juego, y sin oficio de recolección no sale nada.

### 19. El 40, como plan  ·  mediano  ·  Afinar

- **H:** «Camino a su montura» (`Inicio/Montura.lua`) dice cuánto oro falta; el costo del entrenador se aprende en `TRAINER_SHOW`. Planes se abrió 42 veces.
- **Solución:** un plan «Listo para el 40» en Planes: el oro para la montura y el entrenador, cuánto tarda a su ritmo (de «Su hora») y qué lo acelera (lo que vale más en la subasta, juntar en el camino, misiones que dan oro).
- **KPI:** horas para juntar el oro del 40: a su ritmo de hoy → la mitad con el plan.
- **Modelos:**
  - 2O: el plan lee lo que ya existe (montura, entrenador, «Su hora», «Para ti»). No guarda nada propio.

### 20. Cuánto vale cada enemigo  ·  chico  ·  Nuevo

- **H:** Alfa sabe qué suelta cada enemigo y con qué probabilidad (`Alfa_Datos_Botin`), y el precio de cada objeto (`AlfaComercio.Valor`).
- **Solución:** en la misma línea de la mejora 11, cuánto deja ese enemigo en promedio («deja ~12 de plata»). Los lugares de caza de «Hacer oro» se ordenan con esa cuenta.
- **KPI:** enemigos con su valor: 0 → todos los que tienen botín y precio.
- **Modelos:**
  - CC: el precio de la subasta cambia y el porcentaje es de las bases clásicas. Se dice «en promedio» y con «~».

---

## Frente 5. Menos ruido, todo a la mano

### 21. Avisos que aprenden  ·  mediano  ·  Afinar

- **H:** 50 avisos en 7 días; tocó 4 (8 %). «Plan quitado» se fue solo 2 de 2, y «bolsas.porAbrir» y «rutas.cadena» 1 de 1.
- **Solución:** un tipo de aviso que se va solo o con la X tres veces seguidas deja de salir y se guarda en «Lo que me perdí». Una vez se dice que pasó y cómo volverlo.
- **KPI:** avisos tocados de los que salen: 8 % → 25 % o más; avisos por semana: 50 → 30 o menos.
- **Modelos:**
  - Inv: callar algo importante. Los de peligro y los que llevan botón seguro nunca se callan solos.

### 22. La flecha, simple  ·  chico  ·  Afinar  ·  👁

- **H:** 0 de 19 acciones de la flecha en 5 sesiones (ni el clic ni el menú); el menú tiene hasta 14 opciones (`Alfa_Rutas/Flecha.lua:105-157`).
- **Solución:** el clic derecho deja las 6 que importan (otro lugar, saltar este tramo, por aquí no, volver a la guía, ver en el mapa, esconderla) y lo demás va en «Más». Lya lo enseña una vez, la primera vez que la flecha lo lleva lejos.
- **KPI:** opciones del menú a la vista 14 → 7 o menos; usos por sesión 0 → 1 o más.
- **Modelos:**
  - MT: puede que no le haga falta. Si después de esto sigue en 0, la flecha ya hace lo que necesita y no se suma nada.

### 23. El mapa, con lo que se usa  ·  chico  ·  Afinar  ·  👁

- **H:** 10 aperturas del mapa de Alfa; solo tocó «cerrar» y dejó 15 botones sin tocar.
- **Solución:** la barra deja centrar, «Llévame a…», buscar y capas; lo demás va en «Más».
- **KPI:** botones a la vista 16 → 7 o menos.
- **Modelos:**
  - Inv: esconder lo que alguien sí usa. Nada se borra; solo cambia de lugar.

### 24. Ajustes más cortos  ·  mediano  ·  Afinar  ·  👁

- **H:** «Estilo y sonido» tiene 31 botones y no tocó ninguno en 5 visitas.
- **Solución:** arriba lo que se cambia seguido (estilo, letra, sonido, Lya); respaldos, perfiles e importar en una sección plegada.
- **KPI:** botones a la vista 31 → 12 o menos.
- **Modelos:**
  - 2O: el buscador y «Lo que cambiaste» leen `IndiceFilas.lua`: se regenera (`tools/indice_ajustes.py`).

### 25. Un solo buscador  ·  grande  ·  Nuevo  ·  👁

- **H:** hay cuatro cajas de búsqueda (la ventana, la Enciclopedia, el mapa y las bolsas) y en 7 días terminó 1 búsqueda.
- **Solución:** una caja, con su tecla y en la ventana, que busca en todo: acciones de Alfa, misiones, objetos, PNJ, lugares y ajustes. Cada resultado trae su botón («Llévame», «Ver», «Seguir»). Las otras cajas usan esta misma.
- **KPI:** cajas de búsqueda distintas 4 → 1; búsquedas terminadas 1 por semana → 1 o más por sesión.
- **Modelos:**
  - PP: el jugador no sabe en qué página está lo que busca; sabe qué busca.
  - 2O: buscar en todo a la vez puede trabar. Se busca por partes (`O.SetQuery(texto, porPartes)`, 1.7.3), lo cercano primero.

---

## Frente 6. Compañía y datos de Forever

### 26. Lya con sus números  ·  chico  ·  Afinar

- **H:** Lya dijo 29 de los 50 avisos, y su página nunca se abrió.
- **Solución:** al entrar, una frase con un dato suyo de «Su hora» («Ayer: 36 mil de experiencia en 2 horas, su mejor ritmo»). Una por día, en lugar de una de las de hoy.
- **KPI:** frases de Lya con datos suyos: 0 → 1 por día.
- **Modelos:**
  - 2O: no se suma una frase: reemplaza una.

### 27. Mi manada sin huecos  ·  chico  ·  Afinar  ·  👁

- **H:** nadie más de su hermandad tiene Alfa; en Mi manada hay 16 botones sin tocar y «Seguir» se usó 5 veces.
- **Solución:** lo que necesita otros lobos con Alfa (guarida, llamado, censo, buscador) se junta en una línea: «Nadie de su hermandad usa Alfa todavía». Lo que sirve sin ellos (Seguir, invitar) queda arriba.
- **KPI:** botones a la vista que no hacen nada sin otros lobos: 16 → 0.
- **Modelos:**
  - MT: con otra hermandad esto cambia. La página se arma según cuántos lobos hay, no de una vez para siempre.

### 28. Lo aprendido de Forever, para todos  ·  chico  ·  Afinar

- **H:** su juego aprendió 77 misiones, 143 PNJ, 26 objetos del mundo y el botín de 180; `leer_juego.py` falla al compararlo (KeyError).
- **Solución:** arreglar el comparador y pasar lo aprendido a los datos de Alfa (`tools/aprende.py` → `tools/datos.py`), para que lo tenga todo jugador aunque no tenga manada.
- **KPI:** misiones de Forever con datos en Alfa: lo de hoy → + lo nuevo de sus 77.
- **Modelos:**
  - Inv: meter un dato mal aprendido. Pasa solo lo que el juego dijo igual dos veces o más.

### 29. De quién son Moonglade y Zephras  ·  chico  ·  Afinar

- **H:** lo que dice el juego y `Z.DUENO_ALFA` no coinciden en Moonglade ni en Zephras (pendiente de la 1.8.1).
- **Solución:** usted dice cómo los ve en el juego y se deja una sola fuente.
- **KPI:** zonas donde el juego y Alfa no coinciden: 2 → 0.

### 30. Macros listas para su clase  ·  mediano  ·  Nuevo

- **H:** Alfa no crea macros.
- **Solución:** en Talentos > Ayudas de combate, unas 5 macros probadas por clase (guerrero: cargar y cambiar de postura, interceptar, ejecutar). Se crean con su clic, fuera de pelea, y se arrastran a la barra.
- **KPI:** macros que ofrece Alfa: 0 → unas 5 por clase.
- **Modelos:**
  - CC: no sé si Forever deja a un addon crear macros. Se revisa la función en `referencia/` antes de empezar; si no deja, se ofrece el texto para copiar.
  - Inv: llenar sus espacios de macros. Se dice cuántos quedan antes de crear.

---

## También entra (lo apuntado de la 1.8.1)

- **Tiradas en un grupo de verdad:** ya se vio. `/alfa confirmar` dice SÍ desde el 17/12 (el chat de botín, la ventana de tirada y el historial). No hace falta nada más.
- **El catálogo de objetos en pedazos:** va dentro de la mejora 4.

## Lo que no entra (y por qué)

- **Aviso de jugadores enemigos cerca:** depende de si su reino o su personaje tiene JcJ, y no lo sé. Si me dice que sí, entra en el frente 3.
- **Más páginas o nombres en el menú:** todo lo nuevo va donde ya mira.
- **Las misiones de clase y el «¡Nivel N!»:** ya existen (`Builds/Avisos.lua`, `Inicio/Nivel.lua`).

## Orden

Frente 1 primero: sin la medida buena (mejora 1) no se sabe qué arreglar. Después «Su hora» (7), porque la leen la 6, la 17, la 19 y la 26. Lo visual (👁) se le enseña junto, en una sola hoja, antes de tocarlo.

## La prueba MAPA

### M · Mis hechos

- Todos los números salen de lo que guardó su juego el 19/12 a las 00:25 (`tools/leer_juego.py`, `--detalle`) y de los archivos que se nombran.
- Cada idea se buscó en el código antes de llamarla nueva. Lo que ya estaba (la montura, las misiones de clase, la tarjeta al vender, el aviso de peligro) aparece como afinar.

### A · Admito lo que no sé

- Si su reino tiene JcJ (por eso no entra el aviso de enemigos).
- Si Forever deja crear macros a un addon (mejora 30).
- Qué oficios tiene usted (mejora 18): se lee del juego.
- Por qué murió 24 veces el 13/12: si fue en mazmorras o afuera. La mejora 13 lo empezará a guardar.
- Si «nunca abierto» quiere decir «no lo uso» (mejora 16).
- Con qué hizo 4 veces más experiencia el 18/12, con 1 sola misión (¿una mazmorra?). Eso lo dirá «Su hora» (7).
- Cuánto oro le deja la subasta: la cuenta por hora no la ve (17).

### P · Pido que me cuestione

- ¿Le sirve que el recuadro diga una opción de «Para ti» cuando la guía no tiene nada cerca (6), o prefiere el recuadro como está?
- ¿«Viene uno más» (12) con sonido o solo el pulso?
- ¿Las 30 en una versión o en dos entregas (frentes 1-3 y 4-6), para jugarla a la mitad?

### A · Aporto contexto

- Sus días buenos (18/12: 18.577 de experiencia por hora) y malos (13/12: 24 muertes) son la vara. Una mejora vale si mueve esos números en su juego, no en el banco.
- A los 40 le cambian dos cosas grandes: la montura y lo que cuesta entrenar. El frente 4 está pensado para llegar con el oro.
