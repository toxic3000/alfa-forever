# Alfa 1.7.9: las 80 mejoras propuestas

Propuesta para que la revises: nada de esto se desarrolla hasta que des el visto bueno.

Cada mejora trae:

- **H (hecho):** lo que se midió o se vio en tu juego o en el código.
- **Solución:** qué se haría.
- **KPI:** cómo sabemos que quedó (de dónde a dónde).
- **Modelos:** los cinco modelos mentales.
  - MT: Mapa ≠ Territorio
  - PP: Primeros principios
  - 2O: Segundo orden
  - Inv: Inversión
  - CC: Círculo de competencia
- **Tamaño:** chico o mediano.

De 112 ideas se quedaron 80. Al final están las que se descartaron y por qué.

## Ya arreglado en la 1.7.9 (antes de la lista)

1. **El tirón al salir de pelea (624 ms).** Lo causaba el ciclo que ya se quitó en la 1.7.8. Además, ahora lo que espera al fin de la pelea se reparte entre cuadros. Lo que se vuelve a pedir sin fin se suelta tras 3 vueltas y se anota.
2. **El trabajo de fondo «del Núcleo» (621 ms).** Ahora el reporte dice qué módulo lo pidió de verdad. Antes todo salía como Nucleo.lua.
3. **La memoria del Núcleo de 10 a 20 MB.** No era una fuga: al salir se contaba la basura que el juego aún no recogía. Ahora se recoge antes de contar y la basura sale aparte. Además, las preguntas al mapa ya no dejan un vector nuevo cada vez.
4. **Secretos fuera de pelea.**
   - El Podio leía 598 veces nombres escondidos del medidor. Ahora, al ver el primero, solo lee tu fila (que antes también tiraba).
   - Los nombres de PNJ: un globo secreto basta para no preguntar por los demás de esa mazmorra.

## Errores que se encontraron (14)

### 1. «Lo guardado es de antes» salía sin razón  ·  chico

- **H:** El 14/12 Alfa anotó «otro (-26228 s)»: son 7 h 17 min, justo el hueco entre dos sesiones. Guardado.lua:114 mezcla el fin de una sesión con el tiempo jugado de otra anterior.
- **Solución:** Comparar solo si el fin y el tiempo jugado son de la misma sesión; si no, sumar la duración de las sesiones o decir «sin datos». Prueba que falle primero: dos sesiones con 7 h de hueco.
- **KPI:** Avisos «otro» falsos: 1 en 6 entradas -> 0.
- **Modelos:** MT: el banco siempre da el /played. PP: el hueco cuadra exacto con el tiempo fuera. 2O: deja de mandar a buscar respaldos que no existen. Inv: también probar un cierre forzado real. CC: alto.

### 2. Talentos «aplicados» sin comprobar que se aplicaron  ·  chico

- **H:** Si el juego no confirma en 6 s, Arbol.lua:723-730 da los talentos por aplicados y olvida el pedido; un fallo que llegue después ya no se ve.
- **Solución:** Al vencer los 6 s, volver a leer el árbol y comparar puntos y rangos; si nada cambió, avisar «El juego no confirmó». Escuchar un fallo tardío 20 s más.
- **KPI:** «Aplicado» sin rangos comprados de verdad: posible -> 0 (prueba de banco).
- **Modelos:** MT: en el banco la confirmación llega al instante. PP: el plazo da éxito sin leer. 2O: menos avisos repetidos de «talento que toca». Inv: comparar por rangos, no por textos. CC: medio.

### 3. Dos textos de Talentos que no cuadran  ·  chico

- **H:** Builds.lua:365 dice «Con tu punto libre…» aunque tengas 3 libres; Builds.lua:357 puede decir «te toca en el nivel 61» estando en el máximo.
- **Solución:** Decidir el texto por los puntos libres reales («1 de tus 3 puntos») y, en el nivel máximo, decir que el plan pide más puntos de los que hay.
- **KPI:** Textos falsos al aplicar talentos: 2 casos -> 0.
- **Modelos:** MT: el banco prueba con libres = compras. PP: la condición mira compras, no libres. 2O: menos dudas en el único botón de Talentos que usas. Inv: revisar que no se corte (prueba_letras). CC: alto.

### 4. La misión elegida se puede quedar pegada tras un error  ·  chico

- **H:** Seguida.lua:118-127 prende una bandera, llama al motor de guías sin protección y la apaga después; si algo truena, la misión ya no se suelta ni cambia hasta /reload.
- **Solución:** Proteger esa parte con N.Intentar y apagar la bandera siempre, también si hay error (igual en quitar()).
- **KPI:** Estados pegados tras un error al elegir misión: posible -> 0 (prueba de banco).
- **Modelos:** MT: el banco nunca hace tronar Guias.Abrir. PP: la bandera no tiene protección. 2O: un error ya no deja el seguimiento raro. Inv: N.Intentar anota el error, no lo esconde. CC: alto.

### 5. Al entrar lento, se suelta la misión que seguías  ·  chico

- **H:** 5 s después de entrar, Seguida.lua:207-212 pregunta si sigues en la misión y la suelta si dice que no; tus entradas tardaron hasta 10 s, así que el registro puede no haber llegado.
- **Solución:** Esperar a que el registro de misiones tenga misiones antes de revisar; nunca soltar con el registro vacío (tope 60 s).
- **KPI:** Misión elegida perdida tras /reload con entrada lenta: posible -> 0 (banco con registro que llega a los 8 s).
- **Modelos:** MT: en el banco el registro existe desde el primer cuadro. PP: plazo fijo de 5 s contra cargas de hasta 10 s. 2O: tus elecciones sobreviven al /reload. Inv: tope por si nunca llega. CC: medio.

### 6. Textos cortados a media letra  ·  chico

- **H:** Lya/Aprende.lua:107, Curacion/Perfiles.lua:122 y Comercio/Semana.lua:43 cortan por bytes; con acentos o en chino sale un cuadrito roto al final.
- **Solución:** Un solo cortador que respete las letras y usarlo en esos 3 lugares; que trampas.py avise de un corte por bytes en texto que se muestra.
- **KPI:** Cortes por bytes en texto visible: 3 -> 0.
- **Modelos:** MT: el banco juega en español y casi no llega al tope. PP: los cortes están en el código. 2O: los otros idiomas dejan de verse rotos. Inv: probar con cirílico y chino. CC: alto.

### 7. Tu diario olvida oro, misiones y muertes de días viejos  ·  chico

- **H:** Del 19/11 al 04/12 tus días tienen experiencia pero no oro, misiones ni muertes: Sesion.lua guarda solo 30 sesiones y con ~6 entradas al día eso es menos de una semana.
- **Solución:** Al recortar sesiones viejas, sumarlas a su día (oro, misiones, muertes, tiempo) en vez de tirarlas.
- **KPI:** Días con datos completos: 9 de 24 -> 24 de 24, con menos de 5 KB más.
- **Modelos:** MT: el banco juega 1-3 sesiones. PP: el tope y los días sin datos se ven en lo guardado. 2O: «Cómo voy» y los récords comparan días completos. Inv: marcar lo ya sumado para no contar dos veces. CC: alto.

### 8. «Entregar lo listo» cierra la ventana antes de saber si hay ruta  ·  chico

- **H:** Rutas/Pagina.lua:55-58 cierra la ventana en cuanto la tarea empieza; si la ruta no se arma, la explicación llega sola después. Lo tocaste 3 veces.
- **Solución:** Cerrar la ventana solo cuando la ruta ya quedó armada; mientras, el botón dice «Armando…» y no se puede volver a tocar.
- **KPI:** Ventana cerrada sin ruta: posible -> 0; toques repetidos en menos de 10 s: se miden -> 0.
- **Modelos:** MT: en el banco la tarea termina al instante. PP: devuelve «listo» antes de armar. 2O: Hoy y Mis misiones se portan igual. Inv: si tarda, mostrar el avance. CC: alto.

### 9. «Deshacer» de quitar planes los regresa en desorden  ·  chico

- **H:** EnCurso.lua:281 anota el lugar de cada guía después de cerrar la anterior; con 3 o más, todas quedan en el mismo lugar y vuelven revueltas.
- **Solución:** Anotar todos los lugares antes de cerrar ninguna y reabrir de menor a mayor.
- **KPI:** Orden igual tras Deshacer con 3+ guías: 0 de 1 -> 1 de 1.
- **Modelos:** MT: la prueba usa 1-2 guías. PP: los índices se toman tarde. 2O: confianza en «Deshacer» en Planes (32 aperturas). Inv: con pestañas llenas revisar HacerLugar. CC: alto.

### 10. Dos guías pedidas en pelea: solo se abre la última  ·  chico

- **H:** Motor.lua:439 y :481 esperan el fin de la pelea con la misma clave «rutas.guia.abrir»; la segunda reemplaza a la primera y ésta se pierde sin aviso.
- **Solución:** Una clave por guía y pasar su lugar a la llamada que espera.
- **KPI:** Guías pedidas en pelea que no se abren: posible -> 0 (prueba de banco con dos pedidos).
- **Modelos:** MT: el banco abre una a la vez. PP: clave compartida comprobada. 2O: lo que pides en pelea llega completo. Inv: muchas a la vez: HacerLugar ya lo cubre. CC: alto.

### 11. Un envío de la manada pisa a otro  ·  chico

- **H:** Censo.lua:527 (subir de nivel, forzado) y :529 (cambio de zona, normal) usan la misma clave; el normal reemplaza al forzado y tu nivel nuevo puede no compartirse.
- **Solución:** Si hay un envío forzado esperando, no reemplazarlo con uno normal (dos claves o recordar el «forzar»).
- **KPI:** Subidas de nivel no compartidas por cambiar de zona en 5 s: posible -> 0.
- **Modelos:** MT: hoy nadie más usa Alfa en tu hermandad, pero afecta a quien sí. PP: la clave compartida está en el código. 2O: el censo dice el nivel real. Inv: los frenos de la Red siguen. CC: alto.

### 12. La caja negra cuenta como falla lo que no es falla  ·  chico

- **H:** Tu lectura dice «1 falla que Alfa atrapó»: es el testigo de guardado, que escribe en la misma lista que los errores de código (N.AnotarSilencio).
- **Solución:** Una lista aparte de «avisos del sistema» para el testigo y los destrabes, con su propia línea en /alfa errores y en leer_juego.py.
- **KPI:** Entradas que no son de código entre las fallas: 1 de 1 -> 0.
- **Modelos:** MT: el banco no corre el testigo con datos viejos. PP: Guardado usa la lista de errores. 2O: la cuenta de fallas vuelve a servir para decidir versiones. Inv: lo del sistema sigue visible. CC: alto.

### 13. El último jefe de la mazmorra se queda sin nombre  ·  chico

- **H:** Nombres.lua aprende el nombre al acabar la pelea, pero vacía lo pendiente en cada pantalla de carga; si sales justo tras el último jefe, se queda como «Jefe N».
- **Solución:** Si no hay pelea, aprenderlo al momento; si la hay, guardar ese jefe y, al salir, completarlo con el PNJ conocido. Sumar una sonda en /alfa confirmar.
- **KPI:** Jefes vencidos que siguen como «Jefe N»: se miden -> 0 tras una vuelta completa.
- **Modelos:** MT: el banco no sale justo al vencer. PP: el reinicio está en el código; que salgas rápido es supuesto. 2O: menos «Jefe 4» en el plano. Inv: solo con un jefe pendiente y su PNJ sabido. CC: medio.

### 14. «Tu camino de hoy» se borra a medianoche jugando  ·  chico

- **H:** Rastro.lua compara la fecha en cada anotación (cada 5 s): si pasas la medianoche jugando, el rastro se borra a media sesión. Juegas de noche seguido.
- **Solución:** El día del rastro es el de la sesión: se empieza de nuevo al entrar si es de otro día o tras 4 h quieto, nunca a media sesión.
- **KPI:** Puntos perdidos al pasar la medianoche: todos -> 0 (prueba de banco a las 23:59).
- **Modelos:** MT: el banco casi nunca cambia de día. PP: la fecha se compara siempre. 2O: el rastro de una noche larga queda entero. Inv: no juntar días distintos para siempre. CC: alto.

## Optimización (12)

### 15. Tu plan no traba el juego mientras caminas a una meta  ·  mediano

- **H:** Tirón de 92 ms en «tarea rutas.planes» y 47 ms al tocar «Mi primera montura». Cada 1,5 s Planes revisa todo, busca el lugar sin ceder (Ce.Lugar) y repinta tres vistas solo porque cambian las yardas.
- **Solución:** El reloj solo mide la distancia; la búsqueda del lugar va por partes y reintenta al cambiar de zona, no cada 30 s; la distancia se repinta sola sin rehacer recuadro ni páginas.
- **KPI:** Tirón más largo de rutas.planes: 92 ms -> menos de 16 ms; repintados por minuto caminando: ~40 -> 2 o menos.
- **Modelos:** MT: el banco tiene el entrenador cerca y pintar es gratis. PP: el reloj de 1,5 s y la firma con yardas están en el código. 2O: menos basura y menos tirones. Inv: dejar una revisión completa cada 15 s. CC: alto.

### 16. Que todo no despierte a la vez en el segundo 30  ·  chico

- **H:** En 4 de 5 sesiones largas hay un tirón de 36-50 ms justo a los 30 s de entrar: medir memoria, la flecha y los senderos caen en el mismo cuadro. Varias piezas esperan exactamente 30 s.
- **Solución:** Lo que espera a que pase la entrada va a la cola del orquestador, uno por cuadro; separar los tiempos de la flecha y de la medida.
- **KPI:** Tirón a los 30 s: 36-50 ms -> menos de 20 ms; trabajos pesados en el mismo cuadro: 3 -> 1.
- **Modelos:** MT: el banco enciende una pieza a la vez. PP: misma tríada en 4 sesiones. 2O: la flecha fina llega antes. Inv: si hay pelea, la cola espera sin perder nada. CC: alto.

### 17. Que medir la memoria no cueste un tirón  ·  chico

- **H:** Contar la memoria por addon costó 22-30 ms en tu juego; por eso la muestra de cada 10 min nunca corre y las sesiones largas solo tienen 2 puntos.
- **Solución:** Durante el juego, solo el total barato cada 5 min fuera de pelea; el conteo por addon, solo bajo la pantalla de carga y al salir.
- **KPI:** Costo visible de medir: 22-30 ms -> 0; puntos de memoria por sesión de 1 h+: 2 -> 12 o más.
- **Modelos:** MT: en el banco contar es inmediato. PP: el medidor mismo marcó su costo. 2O: con la curva se ve cuándo crece. Inv: el total incluye otros addons: guardarlo aparte. CC: medio-alto.

### 18. Saber qué parte de Alfa hace la basura que traba  ·  mediano

- **H:** Hubo recolecciones de 31-55 MB en un cuadro con tirones de 35-611 ms; el reloj mide el tiempo de cada tarea pero nadie mide cuánta memoria aparta.
- **Solución:** En los embudos de Alfa (reloj, esperas y eventos), sumar los KB que aparta cada clave y mostrar las 5 peores en /alfa rendimiento; arreglar la primera en la misma versión.
- **KPI:** Tirones por recolección en sesión de 1 h+: 1-2 -> 0; cuadros de Alfa de más de 5 ms por hora: hasta 1 490 -> menos de 300.
- **Modelos:** MT: el banco no cobra la basura como el juego. PP: recolecciones y tirones coinciden. 2O: cada versión baja basura con datos. Inv: medir no debe crear basura. CC: medio-alto.

### 19. Preparar la ventana sin el tirón de los 21 segundos  ·  chico

- **H:** Dos sesiones de la 1.7.8 tienen 49-58 ms a los 21 s, en Pedazos.lua:108: es la página que se prepara de antemano a los 20 s, con un pedazo que no cede.
- **Solución:** Medir el prearmado de cada página en el banco, partir el bloque sin respiro y sumar el caso «prearmado» a prueba_172_paginas con tope de 25 ms.
- **KPI:** Tirón del prearmado: 49-58 ms -> menos de 16 ms.
- **Modelos:** MT: el banco no prearma salvo que se le pida. PP: 2 tirones en la misma línea. 2O: la ventana sigue abriendo al momento sin pagarlo al entrar. Inv: probar también abrir a medio prearmar. CC: alto.

### 20. Abrir Alfa al instante  ·  mediano

- **H:** Abrir o tocar la ventana dio 5 tirones de 32-60 ms (1.7.6 a 1.7.8) sin causa; Medidas ya guarda la página del clic pero leer_juego.py no la muestra. Abriste Alfa 88 veces en 4 días.
- **Solución:** Anotar la causa por fase al abrir y mostrar la página del clic; dejar para el cuadro siguiente lo que no se ve al abrir (índice del buscador, avisos de página) y partir lo que pase de 25 ms.
- **KPI:** Tirón al abrir Alfa: 32-60 ms -> menos de 25 ms; tirones sin causa al abrir: 5 de 5 -> 0.
- **Modelos:** MT: prueba_172 pasa con 25 ms y el juego mide 60. PP: los tirones son hechos; la fase, a medir. 2O: abrir seguido deja de molestar. Inv: el buscador debe esperar al índice. CC: alto.

### 21. Enciclopedia: cada paso de fondo dice su nombre y cede  ·  chico

- **H:** Al tocar «Buscar en la Enciclopedia» en un jefe hubo 74 ms en Enciclopedia/Base.lua:157, la línea común a todas sus tareas: no se sabe cuál fue. Su cola nunca anota la causa.
- **Solución:** Si un paso pasa de 8 ms, anotar el nombre de la tarea; con eso, poner su «¿sigo?» al paso largo (índices, orígenes).
- **KPI:** Paso más largo de la Enciclopedia: 74 ms -> menos de 12 ms; tirones sin nombre de tarea: 3 de 3 -> 0.
- **Modelos:** MT: el banco tiene pocas criaturas por zona. PP: 74 ms medidos tras el clic. 2O: el mismo nombre sirve a todo lo que usa la cola. Inv: cortar de más alarga la espera; medir los dos. CC: alto.

### 22. Entrar a una mazmorra sin el tirón de la brújula  ·  chico

- **H:** Las dos sesiones que empezaron dentro de una mazmorra tienen 78-80 ms al entrar; la brújula (Brujula.lua:982) arma la placa, lee el plano y pinta todo en un cuadro.
- **Solución:** Partir la primera pintura en tres cuadros y recordar lo leído del plano por mazmorra.
- **KPI:** Tirón al entrar a una mazmorra: 78-80 ms -> menos de 35 ms; parte de la brújula: 50-55 -> menos de 12 ms.
- **Modelos:** MT: en el banco no despierta todo Alfa junto. PP: 2 de 2 entradas con la misma causa. 2O: la placa sale medio segundo después y nadie la espera antes. Inv: si entra en pelea, se reanuda al terminar. CC: alto.

### 23. El botín de la mazmorra carga bajo la pantalla de carga  ·  chico

- **H:** El paquete de botín se cargó con tirón (30-36 ms) en las tres sesiones de mazmorra del 14/12, ya con la pantalla visible.
- **Solución:** Al entrar a una mazmorra, cargarlo mientras sigue la pantalla de carga (si el plano con enemigos está prendido); afuera, pedirlo en la cola de lo pesado.
- **KPI:** Cargas del botín con la pantalla visible: 3 de 3 -> 0.
- **Modelos:** MT: el banco no tiene pantalla de carga salvo que se le pida. PP: 20-26 ms de carga medidos. 2O: unos MB más dentro de mazmorras. Inv: si entra en pelea, se carga después como hoy. CC: medio-alto.

### 24. Abrir el banco sin trabarse  ·  chico

- **H:** Abrir el banco dio 35 ms en un oyente: la ventana del banco de Alfa (Bolsas/Ventana.lua:2057) repinta todas las casillas de un jalón.
- **Solución:** Pintar primero la pestaña visible y el resto por partes; lo que solo anota espera al cuadro siguiente.
- **KPI:** Tirón al abrir el banco: 34-35 ms -> menos de 16 ms.
- **Modelos:** MT: el banco de pruebas está casi vacío y el tuyo lleno. PP: la causa medida apunta a ese oyente. 2O: las casillas salen en 2-3 cuadros. Inv: si cierras a medias, cortar. CC: alto.

### 25. Que cada tirón diga de dónde vino  ·  mediano

- **H:** 4 de 13 tirones de la 1.7.8 no traen causa, uno con +9,7 MB en un cuadro. Hay 47 RegisterEvent y 73 OnUpdate propios que no pasan por los embudos medidos.
- **Solución:** Una envoltura que mida OnEvent y OnUpdate propios y anote la causa si pasa de 6 ms, más un guardián en trampas.py que solo falle con los nuevos sin medir.
- **KPI:** Tirones sin causa por sesión: 31 % -> 0.
- **Modelos:** MT: el banco no reproduce esos +9,7 MB. PP: 4 sin causa, 120 puntos sin medir. 2O: arreglar con datos, no adivinando. Inv: la envoltura no debe crear basura. CC: alto.

### 26. Saber qué parte de Alfa tarda en cargar al entrar  ·  chico

- **H:** La carga de Alfa al entrar varió de 542 ms a 10 099 ms en la 1.7.8, y solo se guarda un total: no se sabe cuál de los 21 addons tardó.
- **Solución:** Guardar el momento en que carga cada addon de Alfa y mostrar los tres más lentos en /alfa rendimiento y leer_juego.py, apartando los /reload.
- **KPI:** Addons con tiempo de carga conocido: 0 de 21 -> 21 de 21.
- **Modelos:** MT: el banco carga de un disco rápido. PP: hecho el rango; no se sabe cuánto es de Alfa. 2O: con datos, cargar a pedido lo que no usas. Inv: medir no suma trabajo. CC: medio.

## Seguimiento (recuadro y flecha) (12)

### 27. Elegir una misión no te reabre el recuadro que cerraste  ·  chico

- **H:** Cerraste el recuadro con la × 8 veces y lo abriste a mano 1; su menú tiene 0 usos. Cada misión elegida (18 clics) lo vuelve a abrir (Seguida.lua:136).
- **Solución:** Si lo cerraste tú, elegir misión, cadena o «la más cerca» solo cambia la flecha. Se abre con su tecla o el menú. Una línea la primera vez: «Sigo con la flecha».
- **KPI:** Cierres con la × por misión elegida: 0,44 -> 0,05 o menos.
- **Modelos:** MT: el banco abre el recuadro y lo da por bueno. PP: 8 de 9 movimientos fueron cerrarlo. 2O: va junto con la idea del objeto de misión. Inv: un novato debe saber cómo volver a verlo. CC: alto.

### 28. Con el recuadro cerrado, la cuenta de tu misión bajo la flecha  ·  mediano

- **H:** Juegas con el recuadro cerrado y la lista del juego oculta: afuera no ves «7/10» en ningún lado. La flecha tiene un renglón de cuenta que solo usan las misiones con tiempo.
- **Solución:** Si el recuadro no está a la vista, ese renglón dice lo que falta de la meta («Pantera joven 7/10» o «Lista: entrégala»), también para metas de un plan.
- **KPI:** Aperturas de Mis misiones por hora: ~3,1 -> 1,5 o menos.
- **Modelos:** MT: el banco juega con el recuadro abierto. PP: no hay lista a la vista. 2O: menos aperturas son menos tirones al abrir. Inv: no cortar la meta (prueba_letras). CC: alto.

### 29. El objeto de misión no se pierde con el recuadro cerrado  ·  chico

- **H:** Con el recuadro cerrado los botones del paso se guardan y ninguno tiene tecla (/alfa confirmar dijo NO); el objeto de misión se usó 0 veces. Los atajos de esos botones están escondidos en una lista larga.
- **Solución:** La primera vez que un paso pide un objeto sin tecla ni recuadro: un aviso único con «Abrir el recuadro» o «Ponerle una tecla». En Atajos, un grupo «Botones del paso» arriba.
- **KPI:** Botones del paso con tecla: 0 -> 1 o más; la sonda pasa de NO a SÍ.
- **Modelos:** MT: el banco probó con tecla; en el juego nadie la tiene. PP: 0 teclas y 0 usos. 2O: avisar si la tecla ya estaba ocupada. Inv: nunca en pelea ni repetido. CC: medio.

### 30. Entregaste la que seguías: te sugiere la más cercana  ·  chico

- **H:** Al entregar la misión elegida, Seguida.lua solo sugiere su cadena; sin cadena vuelve a la guía de antes. Abres Mis misiones 76 veces para elegir la siguiente y Alfa ya sabe cuál queda más cerca.
- **Solución:** Sin cadena, una línea por 1-2 min: «La más cercana: X (a 2 min) · Seguirla». En el recuadro si está abierto; si no, un aviso corto. Nada se toma solo.
- **KPI:** Elecciones de misión hechas desde la sugerencia: se miden; meta 50 % o más.
- **Modelos:** MT: el banco sigue guías, tú saltas entre misiones. PP: el código solo ofrece la cadena. 2O: menos aperturas de ventana. Inv: no ofrecer si está en otro continente ni en pelea. CC: alto.

### 31. «Tus misiones ›» en el clic derecho de la flecha  ·  chico

- **H:** El menú de la flecha (Flecha.lua) ofrece «La misión más cerca» pero no deja elegir cuál; el del recuadro solo abre la ventana. Para cambiar de misión abres Mis misiones.
- **Solución:** Un submenú «Tus misiones ›» con las 5 más cercanas (las listas primero, la que sigues marcada) en la flecha y en el menú del recuadro; «Ver todas» abre la página. Nada en pelea.
- **KPI:** Elecciones de misión sin abrir la ventana: 0 % -> 40 % o más.
- **Modelos:** MT: diseñamos para elegir en la ventana. PP: el menú ya existe y es seguro. 2O: juntar las opciones parecidas para que no crezca. Inv: tope de 5. CC: alto.

### 32. Pasar el ratón por el recuadro no lo repinta entero  ·  mediano

- **H:** Rs.Encima (Rastreador.lua:3801) repinta todo el recuadro al entrar y otra vez al salir el ratón, solo para mostrar el pie.
- **Solución:** Al pasar el ratón, solo mostrar u ocultar el pie; repintar entero solo si algo cambió.
- **KPI:** Repintados completos por pasada del ratón: 2 -> 0, sin cambio en la foto de regresión.
- **Modelos:** MT: el banco no mueve el ratón como en pelea. PP: mostrar un botón no exige medir textos. 2O: el pie va abajo, no mueve nada. Inv: «Leer mi avance» con estado fresco. CC: alto.

### 33. El registro de misiones se lee una vez por ráfaga  ·  mediano

- **H:** Con cada bicho, MisionesTiempo, el aviso de misiones y el Diario leen el registro completo cada uno: unas 3 lecturas por ráfaga.
- **Solución:** Que los dos primeros usen lo que el Diario ya leyó, dejando su lectura propia solo de respaldo.
- **KPI:** Lecturas completas del registro por ráfaga: ~3 -> 1.
- **Modelos:** MT: el juego manda más ráfagas que el banco. PP: un dato se lee una vez. 2O: menos basura en peleas largas. Inv: las misiones con tiempo siguen con su reloj. CC: alto.

### 34. Las guías terminadas o ya pasadas se guardan solas  ·  chico

- **H:** Tu guerrero tiene 6 pestañas de guía: 2 terminadas y 2 de niveles muy atrás.
- **Solución:** Al entrar y al subir de nivel, mover en silencio a «Cerradas» las terminadas o pasadas de nivel (se reabren con un clic); nunca la activa ni una de oficio.
- **KPI:** Pestañas terminadas o pasadas abiertas: 4 de 6 -> 0.
- **Modelos:** MT: el banco empieza limpio; tú arrastras semanas. PP: terminadas y pasadas es un hecho. 2O: la flecha no te lleva a zonas viejas. Inv: van a Cerradas, no se borran. CC: alto.

### 35. Dentro de la mazmorra, la guía de afuera descansa  ·  chico

- **H:** Las tareas de la guía de nivel siguen corriendo cada 1-2 s dentro de mazmorras, donde el juego no da tu lugar; el modo mazmorra solo duerme a Recolección (Reloj.lua:84).
- **Solución:** Dormir también la guía de afuera dentro de una instancia, salvo si la meta es de esa mazmorra; al salir, revisar en el primer cuadro.
- **KPI:** Corridas de la guía por minuto dentro de una mazmorra: 30-90 -> 0.
- **Modelos:** MT: el banco da posición adentro y el juego no. PP: sin lugar, revisar si te moviste no sirve. 2O: más presupuesto al salir de la pelea. Inv: las misiones de adentro se cuentan por el Diario. CC: alto.

### 36. La flecha cuenta sus clics  ·  chico

- **H:** Lo único que tienes siempre a la vista es la flecha, y ni su menú, ni «Otro lugar», ni la placa de llegada cuentan sus usos (Flecha.lua y Arrow.lua: 0).
- **Solución:** Contar cada opción de la flecha, solo en tu PC, y mostrarlo en «Qué usas de Alfa».
- **KPI:** Acciones de la flecha medidas: 0 de ~10 -> 10 de 10.
- **Modelos:** MT: ya pasó con el recuadro (menú 0, cerrar 8). PP: sin número no hay «sobra». 2O: alimenta las ideas 30-31. Inv: el conteo tiene tope. CC: alto.

### 37. «La historia sigue» también con el recuadro cerrado  ·  chico

- **H:** La siguiente misión de una cadena solo se sugiere como línea del recuadro por 120 s; con el recuadro cerrado nunca la ves. Se tomó 0 veces en 4 días.
- **Solución:** Si el recuadro está cerrado, ir al renglón de la flecha o a un aviso que se va al tomarla; esperar hasta cambiar de zona o 10 min. Contar ofrecidas y tomadas.
- **KPI:** Cadenas ofrecidas y tomadas: no se cuentan -> se cuentan; meta 50 % tomadas.
- **Modelos:** MT: el banco acepta al instante. PP: el 0 es un hecho; la causa no. 2O: solo si no sigues otra cosa. Inv: misiones de Forever sin datos se cuentan aparte. CC: medio.

### 38. Un plan por plantilla: el nuevo toma el lugar del viejo  ·  chico

- **H:** Tienes 2 planes de oro y 2 de «rápido» repetidos; Planes solo evita repetir si todo es idéntico. Limpiaste a mano 4 veces.
- **Solución:** Al crear desde una plantilla que ya tienes sin terminar, el nuevo reemplaza al viejo, guardando lo hecho, con «Deshacer».
- **KPI:** Planes repetidos por plantilla: 2 -> 1 o menos; limpiezas a mano: 4 -> 1 o menos.
- **Modelos:** MT: el banco crea un plan una vez. PP: los repetidos están en lo guardado. 2O: menos trabajo de revisión. Inv: si querías dos, «Deshacer». CC: alto.

## Mapa (11)

### 39. Saber qué usas: mapa, entradas, buscadores y avisos  ·  chico

- **H:** El uso no cuenta el mapa (lo abre la M), ni por dónde abres Alfa, ni los buscadores y filtros, ni qué haces con los avisos (Uso.lua). Así «menos es más» se decide a ciegas.
- **Solución:** Contar, solo en tu PC: botones y capas del mapa, puertas de entrada (tecla, minimapa, Esc, recuadro), búsquedas terminadas (sin guardar el texto) y si cada aviso se tocó o se fue solo.
- **KPI:** Lugares medidos: 0 -> mapa, 5 entradas, 5 buscadores y todos los avisos; 7 días antes de decidir.
- **Modelos:** MT: solo tu juego dice qué usas. PP: hoy no se cuenta. 2O: con datos se quitan capas y avisos sin quejas. Inv: contar no debe costar (una suma, con tope). CC: alto.

### 40. Una sola capa para quién te da misiones  ·  mediano

- **H:** «Misiones que puedes aceptar» y «Misiones por color» pintan lo mismo y cada una arma su propio índice de misiones.
- **Solución:** Una sola capa con los pines de la primera y el color de dificultad de la segunda; una migración la deja prendida si tenías cualquiera.
- **KPI:** Capas para lo mismo: 2 -> 1; índices armados por sesión: 2 -> 1.
- **Modelos:** MT: verificar que no se pierdan misiones aprendidas de Forever. PP: dos índices, dos capas. 2O: panel más corto y menos memoria. Inv: comparar listas antes y después. CC: alto.

### 41. Raros: una sola capa en vez de dos  ·  chico

- **H:** «Raros en el mapa» y «Raros de tu zona» salen del mismo índice y pueden salir encimados.
- **Solución:** Fundirlas en «Raros de tu zona», con reaparición y «recién visto» en un pin; mientras, que una tape a la otra (CUBRE).
- **KPI:** Capas de raros: 2 -> 1; pines encimados: los de hoy -> 0.
- **Modelos:** MT: no perder raros vistos solo en Forever. PP: un índice, dos capas. 2O: panel más corto. Inv: los tesoros quedan aparte. CC: alto.

### 42. El mapa suelta su terreno al cerrarlo  ·  chico

- **H:** El mapa guarda hasta 440 piezas de terreno y no las suelta al cerrarlo (Lienzo.lua); se quedan en memoria toda la sesión.
- **Solución:** 2 min después de cerrarlo, fuera de pelea, soltar el terreno; al reabrir se pide otra vez con su fundido.
- **KPI:** Piezas cargadas 5 min después de cerrar: hasta 440 -> 0; reabrir antes de 2 min: sin cambios.
- **Modelos:** MT: la memoria de texturas no sale en el banco. PP: no se sueltan al cerrar. 2O: reabrir tarde cuesta unos cuadros. Inv: nunca en pelea. CC: alto.

### 43. Dónde caíste hoy, en el mapa  ·  chico

- **H:** Moriste 24 veces el 13/12 y 20 el 11/12, y Alfa no guarda dónde caes fuera de instancias.
- **Solución:** Una capa «Dónde caíste hoy»: una calavera tenue por caída, con la hora y qué te tumbó; se borra con el rastro del día. Sin avisos.
- **KPI:** Caídas del día con su lugar: 0 % -> 100 % fuera de instancias; menos de 1 KB al día (tope 50).
- **Modelos:** MT: en pelea la posición puede ser secreta: sin dato, no se anota. PP: mueres mucho y no se guarda dónde. 2O: luego puede ayudar a Peligros. Inv: tope y tenues. CC: alto.

### 44. Los jefes que marcas en el plano, en la siguiente versión  ·  chico

- **H:** Solo 1 de 4 mazmorras de Forever con plano real tiene jefes y entrada en su lugar. Los que tú marcas se guardan, pero ninguna herramienta los lee.
- **Solución:** Que tools/aprende.py lea tus marcas (solo números) y las pase a LugaresForever.lua, con revisión a mano.
- **KPI:** Mazmorras de Forever con jefes en su lugar: 1 de 4 -> 4 de 4 cuando las marques.
- **Modelos:** MT: Forever no da tu lugar adentro; tus marcas son lo único real. PP: se guardan y no se usan. 2O: la brújula deja de ser esquema. Inv: revisar contra el plano. CC: alto.

### 45. La lupa del mapa encuentra PNJ, mazmorras y coordenadas  ·  chico

- **H:** La lupa solo busca continentes, zonas, ciudades y tus marcadores; /alfa ir ya encuentra PNJ y /way entiende coordenadas.
- **Solución:** Que la lupa use la misma búsqueda de /alfa ir, sume mazmorras por nombre y entienda «45 60». Clic: el mapa va ahí; Mayús+clic: la flecha.
- **KPI:** Tipos que encuentra la lupa: 3 -> 6.
- **Modelos:** MT: PNJ de Forever solo si Alfa los aprendió. PP: dos buscadores que no se hablan. 2O: menos comandos que recordar. Inv: solo números si el texto entero son dos números. CC: alto.

### 46. Los peligros rojos también en el minimapa  ·  chico

- **H:** Los élites que te pasan por 3+ niveles solo se ven abriendo el mapa (Peligros.lua:527, minimapa apagado). Juegas solo y mueres seguido.
- **Solución:** Pasar al minimapa solo los peligros rojos, máximo 5, tenues; con su interruptor y respetando el Modo limpio.
- **KPI:** Peligros rojos visibles sin abrir el mapa: 0 -> hasta 5.
- **Modelos:** MT: zonas de Forever pueden no tener datos. PP: mueres mucho; cuántas por élite, lo dirá Caída. 2O: puede asustar de más: solo rojos. Inv: medir el costo del minimapa. CC: medio.

### 47. «Ver en el mapa» una sola misión  ·  mediano

- **H:** Mis misiones es tu página más abierta, pero nada abre el mapa en una misión: hay que prender una capa que enseña todas.
- **Solución:** En el menú del renglón de la misión, «Ver en el mapa»: abre el mapa encuadrado en esa misión y la pinta sola, sin tocar tus capas.
- **KPI:** Clics para ver dónde se hace una misión: 3+ -> 1.
- **Modelos:** MT: misiones de Forever sin lugar aprendido: el botón no sale. PP: no hay camino de la página al mapa. 2O: menos capas fijas prendidas. Inv: la capa temporal se va al cerrar. CC: alto.

### 48. El globo del pin dice cuánto tardas, aun en otro continente  ·  chico

- **H:** El globo de cada pin dice yardas, pero «en otro continente no dice nada» (DistanciaPines.lua), aunque Alfa ya calcula tiempos de viaje.
- **Solución:** En otro continente, «~14 min de viaje (barco)»; lejos en el mismo, el tiempo junto a las yardas. Solo al pasar el ratón, recordado unos segundos.
- **KPI:** Pines lejanos con tiempo: 0 % -> 100 % de los que se pueden estimar.
- **Modelos:** MT: el barco depende de cuándo sale: se dice «~». PP: el dato existe y no se usa. 2O: decides mejor si vale ir. Inv: usar la estimación barata. CC: alto.

### 49. La entrada de la mazmorra dice tus misiones de ahí  ·  chico

- **H:** El pin de entrada dice niveles y jefes, pero no tus misiones de adentro; esa cuenta solo la muestra la brújula ya dentro.
- **Solución:** El globo de la entrada suma «Tienes 2 misiones aquí» (con Mayús, cuáles). Si son 0, nada.
- **KPI:** Entradas que dicen tus misiones de ahí: 0 -> todas las que tengan alguna.
- **Modelos:** MT: en Forever puede faltar qué misión es de qué mazmorra. PP: la cuenta existe y solo se usa adentro. 2O: decides antes de ir. Inv: dos líneas como mucho en el globo. CC: alto.

## Filtrados y búsqueda (11)

### 50. La Enciclopedia filtra sin trabarse  ·  mediano

- **H:** Al terminar sus tareas, la Enciclopedia busca y cuenta todo el catálogo en un cuadro (Ventana.lua:1214, Catalogo.lua:1140): tirones de 35-74 ms.
- **Solución:** Buscar por partes: primero el tipo que ves y sus primeras filas, luego las cuentas de los demás; si escribes otra letra, se deja la búsqueda vieja.
- **KPI:** Tirón más largo con la Enciclopedia abierta: 74 ms -> 16 ms o menos; la sonda «Alfa sin tirones» pasa a SÍ.
- **Modelos:** MT: el catálogo del banco es más chico. PP: buscar y contar son de un jalón. 2O: las cuentas llegan un instante después. Inv: cada búsqueda con su turno. CC: alto.

### 51. Buscar un ajuste no carga todos los datos de misiones  ·  chico

- **H:** Escribir 3 letras en el buscador de Ajustes recorre las misiones de AlfaDatos y lo carga entero (Options.lua:1979, DatosPropios.lua:1411), aunque busques «sonido».
- **Solución:** Si los datos aún no están cargados, el grupo Misiones muestra «Buscar también en las misiones» en vez de cargar solo.
- **KPI:** Cargas de datos causadas por buscar un ajuste: 1 por sesión -> 0.
- **Modelos:** MT: en el banco los datos suelen estar cargados. PP: buscar llama a cargar. 2O: un clic de más para quien busca misiones ahí. Inv: revisar que PNJ y objetos tampoco carguen a escondidas. CC: medio.

### 52. Tus misiones salen primero en el buscador, con zona y nivel  ·  chico

- **H:** El buscador muestra las 5 primeras misiones por número, sin mirar tu registro, sin zona ni nivel, y su clic abre una ficha en vez de llevarte.
- **Solución:** Un grupo «Tus misiones» arriba con las de tu registro (clic: te lleva; Mayús: ficha) y debajo de cada misión «Nv 32 · zona».
- **KPI:** Una misión de tu registro buscada sale primera: 0 % -> 100 % (banco).
- **Modelos:** MT: títulos de Forever pueden tardar o venir secretos: leer con N.Texto. PP: orden por número, tope 5. 2O: llegar sin abrir Mis misiones. Inv: el subtítulo se esconde si no cabe. CC: alto.

### 53. Filtro «Zona» en las misiones de la Enciclopedia  ·  mediano

- **H:** Objetos y PNJ tienen filtro de zona con «Donde estoy», pero Misiones solo tiene Nivel y «Para mí», aunque el índice por zona ya existe.
- **Solución:** El mismo filtro «Zona» en Misiones; con «Para mí» da «lo que aún puedo hacer aquí», y se puede guardar en Mis búsquedas.
- **KPI:** Clics para ver las misiones que te quedan aquí: 4+ -> 2.
- **Modelos:** MT: misiones de Forever sin área no saldrán: decirlo. PP: el índice existe. 2O: útil para subir de nivel. Inv: en cuevas usar la zona madre. CC: alto.

### 54. «Lo que cae aquí» desde tu mazmorra  ·  chico

- **H:** El botín por lugar funciona en mazmorras, pero nada en Mazmorras ni en la tarjeta de mazmorra de Mis misiones lleva a él: hoy son 3-4 clics en la Enciclopedia.
- **Solución:** Un enlace «Lo que cae aquí» en la tarjeta de tu mazmorra y en su ficha, fuera de pelea.
- **KPI:** Clics para ver el botín de la mazmorra donde estás: 3-4 -> 1.
- **Modelos:** MT: adentro los textos son secretos; la lista usa datos, no globos. PP: el camino existe pero escondido. 2O: espera al fin de la pelea. Inv: la cola se pausa en combate. CC: medio.

### 55. Cada zona de «Por terminar» te lleva con un clic  ·  chico

- **H:** La cabecera de cada grupo solo tiene «Ver/Ocultar», con 0 clics en 4 días; tocaste renglones de misión 18 veces.
- **Solución:** Cambiar ese enlace por «Ir»: la flecha a la más cercana del grupo (o a la entrada si es mazmorra). Plegar queda en el nombre del grupo.
- **KPI:** Clics para ir a la zona más cercana: 2 -> 1; uso de «Ir» medido.
- **Modelos:** MT: no sabemos qué modo de agrupar usas. PP: 0 clics en plegar. 2O: plegar sin querer solo dura la sesión. Inv: elegir la primera con tiempo medido. CC: alto.

### 56. Las misiones grises se ven en su lista  ·  chico

- **H:** Las grises solo se avisan en una tarjeta plegada que nunca abres; en «Por terminar» se ven igual que las demás, aunque Alfa ya sabe cuáles son.
- **Solución:** Las grises van al final de su grupo, en tono apagado, con «gris: ya no vale la pena». Nada se abandona solo.
- **KPI:** Grises marcadas a la vista: 0 -> todas.
- **Modelos:** MT: sin datos cargados no se marca nada. PP: la tarjeta está escondida. 2O: puede liberar espacio en el registro. Inv: decir «no vale la pena», no «suéltala». CC: alto.

### 57. Mis misiones no se rehace con cada botín  ·  chico

- **H:** Con Mis misiones abierta, cada cambio de bolsas la rehace entera (Pagina.lua:418), aunque el avance ya llega por el Diario.
- **Solución:** Con un cambio de bolsas, rehacer solo si cambió algo que la página muestra (misiones listas u objeto de misión).
- **KPI:** Repintados al vender 10 objetos con la página abierta: hasta 10 -> 0.
- **Modelos:** MT: el comerciante dispara muchos eventos. PP: la página escucha bolsas. 2O: menos basura. Inv: «junta 10» debe pasar a Listas igual. CC: medio.

### 58. El buscador de Alfa también busca en tus bolsas y banco  ·  chico

- **H:** Alfa ya sabe buscar en bolsas y banco de todos tus personajes, pero solo desde la página Bolsas, que nunca abriste.
- **Solución:** Un grupo «En tus bolsas y banco» en el buscador, hasta 5 objetos con dónde están («7 en bolsas · 5 en banco»). Solo lee lo guardado.
- **KPI:** Saber si tienes un material lejos del banco: abrir una página que no usas -> escribirlo en el buscador.
- **Modelos:** MT: el banco del juego solo está al día tras visitarlo: decir «la última vez». PP: la función existe y no se ve. 2O: menos viajes al banco. Inv: tope de 5, lo tuyo primero. CC: alto.

### 59. Dentro de una mazmorra, Mis misiones enseña lo de ahí  ·  chico

- **H:** Adentro, Mis misiones pone primero lo de la mazmorra, pero los demás grupos siguen abiertos debajo y nunca usas «Ocultar».
- **Solución:** Dentro de una instancia, los grupos de otras zonas empiezan plegados (solo esa visita), con «y N misiones de otras zonas».
- **KPI:** Renglones dentro de una mazmorra con 20 misiones: ~20 -> las de ahí + 1 línea.
- **Modelos:** MT: los títulos pueden ser secretos; el grupo sale de los datos. PP: todo sigue abierto. 2O: menos trabajo al pintar. Inv: si no se sabe la mazmorra, no plegar. CC: medio.

### 60. El botín de las mazmorras de Forever suma lo que venciste  ·  mediano

- **H:** «Lo que cae donde estoy» solo suma criaturas aprendidas en zonas abiertas (DatosBotin.lua:363); en tu juego salen 6 de 8 que venciste.
- **Solución:** Al contar botín dentro, anotar también el mapa de la instancia (si no es secreto) y sumarlo a la lista de esa mazmorra.
- **KPI:** Criaturas vencidas que salen en su lista: 6 de 8 -> 8 de 8.
- **Modelos:** MT: probar con FIEL_MAZMORRA y confirmar en el juego. PP: la rama de mazmorras no suma lo aprendido. 2O: mejora para todos con la manada. Inv: si el mapa es secreto, no se anota. CC: medio-bajo.

## Interfaz (10)

### 61. Nivel, color y «De grupo» en cada misión de Mis misiones  ·  chico

- **H:** Los renglones solo llevan título, lo que falta y minutos; Alfa ya sabe el nivel y si es de grupo, pero no lo muestra. Juegas solo y mueres seguido.
- **Solución:** Cada renglón lleva «[38]» con el color de dificultad del juego (respetando el modo daltónico) y la insignia «De grupo» cuando aplica.
- **KPI:** Renglones con nivel: 0 % -> 100 % de los que tienen nivel conocido.
- **Modelos:** MT: misiones de Forever pueden no traer nivel. PP: el dato existe y no se pinta. 2O: eliges mejor yendo solo. Inv: el nivel va aparte del título para no cortarlo. CC: alto.

### 62. Tu montura a la vista en Inicio cuando ya casi toca  ·  chico

- **H:** La tarjeta «camino a tu montura» vive en «Cómo voy», que nunca abriste. Eres nivel 37 y ya tocaste «Mi primera montura».
- **Solución:** Del 36 al 39, sin montura, la portada usa un renglón libre de abajo: «Montura: te faltan 2 niveles y 34 de oro · Ver». La franja del lobo no se toca.
- **KPI:** Veces que ves el camino a tu montura: 0 -> en cada visita a Inicio del 36 al 39.
- **Modelos:** MT: el precio cambia con la reputación: «aproximado». PP: la tarjeta está en una página sin visitas. 2O: se va sola al tenerla. Inv: solo si sobra un renglón. CC: alto.

### 63. «Mientras entrabas: Ver» sin mandarte a otra página  ·  chico

- **H:** Ese «Ver» abre «Cómo voy» (Portada.lua:161), que tiene 0 visitas; nunca lo tocaste.
- **Solución:** «Ver» abre ahí mismo un menú con lo guardado al entrar, cada cosa con su acción, y al final «Ver todo en Lo que me perdí».
- **KPI:** Páginas cambiadas para leerlo: 1 -> 0; toques en «Ver»: 0 -> se miden.
- **Modelos:** MT: probar con la entrada en silencio del banco. PP: lleva a una página sin visitas. 2O: la portada sigue siendo una pantalla. Inv: tope de 5 cosas. CC: alto.

### 64. «Mi manada» compacta cuando nadie más usa Alfa  ·  mediano

- **H:** Nadie más con Alfa entre 22 conectados; en Mi manada solo tocaste «Seguir» y quedan 14 botones apagados con el mismo aviso repetido.
- **Solución:** Sin respuesta en la sesión, guarida, llamado y plano se juntan en un renglón; se abren solos en cuanto alguien responde.
- **KPI:** Botones apagados a la vista: ~6 -> 1 renglón.
- **Modelos:** MT: el banco simula lobos. PP: 0 de 22. 2O: página más ligera. Inv: decidir con la sesión, no con el primer segundo. CC: alto.

### 65. Esconder del menú las páginas que nunca abres  ·  mediano

- **H:** 8 páginas del menú tienen 0 visitas en 4 días. Solo existe el modo Sencillo, que esconde una lista fija, no las tuyas.
- **Solución:** Con 7 días medidos, una tarjeta en Ajustes (no un aviso) ofrece esconderlas con casillas; siguen en el buscador y se vuelven con un clic.
- **KPI:** Entradas del menú: 17 -> las que decidas; escondidas sin querer: 0.
- **Modelos:** MT: 4 días no alcanzan: por eso 7. PP: 0 visitas es un hecho; esconder es tu decisión. 2O: menos páginas armadas. Inv: N.Abrir las abre igual. CC: alto.

### 66. «Mi primera montura» se abre sin tirón  ·  chico

- **H:** Tocarla dio 47 ms: la ficha recorre en el mismo cuadro todo lo que vende el vendedor (Coleccion.lua:729-745).
- **Solución:** Pintar primero lo que ya se sabe (nivel, equitación, oro) y las monturas del vendedor en el cuadro siguiente, recordándolas por vendedor.
- **KPI:** Cuadro más largo al abrir la ficha: 47 ms -> menos de 20 ms.
- **Modelos:** MT: en el juego el catálogo puede no estar cargado. PP: tirón medido al clic. 2O: el patrón sirve a otras fichas. Inv: reservar el alto para que no salte. CC: alto.

### 67. «Estilo y sonido» más corta: copias y errores plegados  ·  chico

- **H:** La página muestra siempre perfiles, respaldos y errores; sus 25 botones quedaron sin tocar.
- **Solución:** Juntarlos bajo «Copias, perfiles y errores ›», plegado y con la cuenta de errores en el renglón; «Reportar» se queda a la vista.
- **KPI:** Alto de la página: -40 %.
- **Modelos:** MT: con 2 visitas no sabemos qué buscas ahí. PP: 25 botones, 0 clics. 2O: correr indice_ajustes.py para el buscador. Inv: el buscador debe desplegar lo que encuentra. CC: alto.

### 68. Mis misiones: tu lista primero, sin tarjeta grande vacía  ·  chico

- **H:** La página abre con una tarjeta de 60 px; sin nada listo dice «Ninguna misión lista» con un botón de 0 usos y empuja tu lista hacia abajo.
- **Solución:** Con misiones listas, igual que hoy; sin ninguna, una línea delgada arriba de la lista. La que sigues va primero.
- **KPI:** Alto antes de tu primera misión sin nada listo: 60 px -> 24 px o menos.
- **Modelos:** MT: diseñamos pensando en un botón que nadie usa. PP: lo más usado va arriba. 2O: con las ideas 28-31 la abrirás menos. Inv: «Misiones cerca» sigue en la línea. CC: alto.

### 69. Botones con nombre propio en el informe de uso  ·  chico

- **H:** El uso cuenta cada botón por su texto: varios «Ver», «Seguir» o «Elegir» de una misma página suman juntos y no se sabe cuál sobra.
- **Solución:** Un guardián que liste los textos repetidos por página y darles un nombre propio («bloque › texto»).
- **KPI:** Nombres repetidos por página: al menos 5 -> 0.
- **Modelos:** MT: prueba_botones ya ve todos los botones. PP: la clave es el texto. 2O: los datos viejos dejan de compararse: anotar la versión. Inv: actualizar botones.json con razón. CC: alto.

### 70. Panel de capas: cuántos hay aquí y lo vacío en tenue  ·  chico

- **H:** El panel tiene unas 50 capas y cada fila solo dice su nombre, sin decir si hay algo en tu zona (PanelCapas.lua:29).
- **Solución:** Junto a cada capa, su cuenta en la zona a la vista («Peligros · 7»); las de 0 en tenue y un grupo vacío plegado. No se apaga nada.
- **KPI:** Filas con número: 0 -> todas las que pintan pines.
- **Modelos:** MT: con datos parciales decir «0 que conozca Alfa». PP: el panel no da cuentas. 2O: menos necesidad del Modo limpio. Inv: solo leer tamaños, sin armar nada. CC: alto.

## Lya y lo que Alfa piensa por ti (10)

### 71. Lya y la tarjeta del jefe dicen el mismo papel  ·  chico

- **H:** Lya (Jefes.lua:48) decide tu papel sin mirar tu actitud: un guerrero siempre sale «daño». La tarjeta del jefe sí sabe que en defensiva eres tanque.
- **Solución:** Que Lya pregunte el papel a Mazmorras cuando esté cargado y use el suyo solo de respaldo.
- **KPI:** Papeles distintos en la misma situación: 2 de 4 casos -> 0 de 4.
- **Modelos:** MT: el banco prueba cada módulo aparte. PP: dos reglas distintas en el código. 2O: los consejos se mejoran en un solo lugar. Inv: si Mazmorras no cargó, queda lo de hoy. CC: alto.

### 72. Si vas solo a la mazmorra, consejos para uno  ·  chico

- **H:** Yendo solo, Lya te dice «Deja que el tanque lo tome…»: no hay papel «solo» y nadie revisa si estás en grupo (Jefes.lua).
- **Solución:** Un papel «solo» fuera de grupo: consejos de «todos» y de tanque, más unos cortos para uno («Jálalo lejos de los demás»). Sin avisos nuevos.
- **KPI:** Consejos que nombran tanque o grupo yendo solo: 1 de 3 -> 0.
- **Modelos:** MT: el banco arma grupos de 5; tú vas solo. PP: no se consulta el grupo. 2O: abre paso a decir el nivel del jefe. Inv: no contar como solo el instante de entrar. CC: medio.

### 73. Cuando un jefe te gana yendo solo: su nivel y el tuyo  ·  chico

- **H:** El aviso de caída (Intentos.lua:169) dice siempre «Respiren, esperen el maná» en plural. El 13/12 caíste 24 veces; Alfa ya sabe el nivel y si es élite.
- **Solución:** Solo y con 2 caídas ante el mismo jefe, la misma línea dice «Es nivel 42 de élite y eres 37: vuelve en 3-4 niveles». Solo con los datos ya cargados.
- **KPI:** Tercera caída seguida ante el mismo jefe yendo solo: se mide -> la mitad.
- **Modelos:** MT: adentro los nombres son secretos: ir por número de encuentro. PP: texto fijo comprobado. 2O: puede llevar a misionar, que rinde más. Inv: sin nivel conocido, solo singular. CC: medio.

### 74. Tras varias caídas, «¿Qué me tumbó?» en vez de pedir a la manada  ·  chico

- **H:** Tras 3 caídas, Lya ofrece «Pedir ayuda a la manada» solo porque el módulo existe (Momentos.lua:147), aunque nadie más usa Alfa.
- **Solución:** Usar la misma regla que la tarjeta de élite: sin nadie en la red, el botón pasa a «¿Qué me tumbó?», que ya guarda la última caída.
- **KPI:** Botones del consuelo que llevan a nada: 1 de 2 -> 0.
- **Modelos:** MT: el banco siempre tiene lobos. PP: la condición está en el código. 2O: te enseña Combate, que nunca abriste. Inv: si un lobo se conecta, vuelve la manada. CC: alto.

### 75. «Tu ruta» calcula con tu ritmo, no con 25 s fijos  ·  mediano

- **H:** Cada objetivo de misión vale 25 s fijos (Cerrar.lua:583, Rinde.lua:26); Alfa ya mide tu ritmo real, pero solo lo usan las guías.
- **Solución:** Multiplicar el trabajo de objetivos (no el camino) por tu ritmo medido, con tope 0,5-3 y solo con 5+ medidas.
- **KPI:** Error entre minutos prometidos y reales: se empieza a medir; meta 20 % o menos.
- **Modelos:** MT: el banco mata a ritmo fijo. PP: constantes fijas comprobadas. 2O: cambia qué misiones «dan poco». Inv: el ritmo ya aparta AFK y vuelos. CC: medio.

### 76. Las historias de Lya ocupan menos  ·  chico

- **H:** Lo guardado de Lya pesa ~180 KB, casi todo historias de misiones que se guardan siempre, aun con el modo «nunca»; la página Lya nunca se abrió.
- **Solución:** Con «nunca», no guardar; si no, solo título, zona y quién. Bajar el tope a 60 000 letras con migración y copia de respaldo.
- **KPI:** Peso de lo guardado de Lya: ~180 KB -> 80 KB o menos.
- **Modelos:** MT: el banco no mide el tamaño real. PP: se guarda sin mirar el modo. 2O: entrar y guardar más ligero. Inv: copia antes de recortar. CC: medio.

### 77. Al nivel 40, Lya ofrece el plan de la montura  ·  chico

- **H:** En el 40 Lya prende la montura en «Cómo voy», página que nunca abres; tú usas Planes (32 veces) y ya tocaste «Mi primera montura».
- **Solución:** El globo de Lya del nivel 40 suma «Seguir el plan de la montura», si no lo sigues ya y no tienes montura.
- **KPI:** Clics del aviso a seguir la montura: sin camino -> 1.
- **Modelos:** MT: el banco no sabe qué páginas usas. PP: el destino del aviso está en el código. 2O: la flecha te lleva al instructor. Inv: no ofrecer si ya la tienes. CC: alto.

### 78. Misión de élite o de grupo: según tu nivel  ·  chico

- **H:** La tarjeta de élite (Grupo.lua:139-160) sale igual para una misión de nivel 28 que de 40, sin mirar tu nivel.
- **Solución:** 5+ niveles arriba: no sale; 2-4: «A tu nivel se puede solo con cuidado»; abajo: la de hoy con los niveles.
- **KPI:** Tarjetas siendo tú 5+ niveles arriba: todas -> 0.
- **Modelos:** MT: llegas pasado de nivel a misiones viejas. PP: no se mira el nivel. 2O: más confianza en las que salen. Inv: sin niveles conocidos, queda la de hoy. CC: medio.

### 79. «Ponte esto»: saber por qué no salió ni una vez  ·  chico

- **H:** En ~6 h de juego, mucho en mazmorras, las ofertas de equipo marcan «nada medido»: solo se anota cuando una oferta sale, nunca por qué no salió.
- **Solución:** Al llegar una pieza nueva, anotar el motivo si no se ofrece (peor, sin datos, pelea, calma, apagado) y mostrarlo en leer_juego.py.
- **KPI:** Piezas nuevas con decisión medida: 0 % -> 100 %.
- **Modelos:** MT: en el banco siempre llega una pieza mejor. PP: 0 ofertas; si hubo mejores, no se sabe. 2O: si es un freno, calla otras cosas útiles. Inv: tope de 30. CC: bajo hasta medir.

### 80. La manada descansa cuando nadie más usa Alfa  ·  mediano

- **H:** Con 0 de 22 conectados usando Alfa, siguen corriendo unas 16 tareas de la manada (botín, logros, mentor, tablón…).
- **Solución:** Si en 10 min no se oyó a nadie, solo corren las tareas locales; las demás despiertan con el primer mensaje.
- **KPI:** Tareas de la manada sin lobos: ~16 -> 3 o menos.
- **Modelos:** MT: el banco siempre simula lobos. PP: tareas contadas, censo en cero. 2O: el primer lobo espera un ciclo. Inv: marcar las tareas locales para que no se duerman. CC: medio.

## Descartadas

| Idea | Por qué no |
|---|---|
| El podio no se arma cuando vas solo (ia) | Ya se arregla aparte (lecturas secretas del podio). |
| El podio trabaja aunque juegues solo (bugs) | Mismo arreglo que el de las lecturas secretas del podio, que va aparte. |
| El podio te premia por toda la sesión | Toca la foto del podio que se está cambiando aparte; se revisa después de ese arreglo. |
| Memoria del núcleo: la caché de zonas sin tope | Es el crecimiento de memoria de Alfa_Nucleo, que se arregla aparte. |
| Ponerle tope a las cachés de zonas del Núcleo | Lo mismo: crecimiento de memoria del Núcleo, ya en arreglo aparte. |
| Un presupuesto para salir de la pelea | Se cruza con el diagnóstico del tirón de fin de pelea, que va aparte. |
| Limpiar la basura durante la pantalla de carga | Efecto incierto en Forever; primero va la 18 (saber quién hace la basura). |
| Peligros y misiones del mapa: solo tu continente | Se basa en el crecimiento del Núcleo (arreglo aparte); falta medir cuánto pesa. |
| Plano real en las mazmorras clásicas | No se sabe si el juego trae las piezas; es una sonda sin resultado seguro. |
| Escribir coordenadas en la lupa del mapa | Fusionada en la 45. |
| Alfa recuerda dónde caes y lo usa al avisar peligro | Fusionada en la 43; usarla en el riesgo espera a ver si los lugares se repiten. |
| Al entregar, la siguiente más cerca (ia) | Repetida; queda como la 30. |
| Tu plan revisa tu lugar sin trabarse (ia) | Fusionada en la 15. |
| Planes sin congelón mientras sigues un lugar (interfaz) | Fusionada en la 15. |
| Un plan con meta de lugar no repinta todo cada 1,5 s | Fusionada en la 15. |
| Lo guardado más liviano: las historias de Lya (optimización) | Fusionada en la 76. |
| Contar qué avisos sirven y cuáles se ignoran | Fusionada en la 39. |
| Saber cómo abres Alfa: tecla, minimapa, recuadro, buscador y Mapa | Fusionada en la 39. |
| Saber si se usan los buscadores y filtros | Fusionada en la 39. |
| Cuánta experiencia te dio cada vuelta de mazmorra | No se confirmó que el dato no llegue secreto adentro; queda para después de la sonda. |
| Abrir y tocar la ventana de Alfa sin tirones (interfaz) | Fusionada en la 20. |
| Elegir otra misión desde el recuadro, sin abrir la ventana | Fusionada en la 31: el recuadro casi siempre está cerrado. |
| Ponle tecla a los botones del paso en dos clics | Fusionada en la 29. |
| La lista de la Enciclopedia pinta sin congelar (interfaz) | Repetida con la 50 y la 21. |
| Cada tirón de la Enciclopedia dice qué tarea fue (filtrados) | Fusionada en la 21. |
| Cada misión del buscador dice su zona y su nivel | Fusionada en la 52. |
| El renglón de misión dice si es de grupo y si ya pasaste su nivel | Fusionada en la 61 (grupo) y la 56 (grises). |
| Portada: lo que no usas, en una línea | Cambia sola la portada que Toxic aprobó; con 4 días medidos no alcanza. |
| Morir siguiendo la flecha: Alfa ofrece otro camino | Agrega avisos nuevos; primero se ve el lugar de las caídas (43). |
| Medir en el juego lo que cuesta seguir (recuadro y flecha) | El recuadro casi siempre está cerrado; las 15, 25 y 32 ya traen su medida. |
| El buscador de las bolsas enseña lo que sabe | Poco efecto: no se sabe si usas ese buscador; se decide con los datos de la 39. |
| «Lo que cae en esta zona» desde el mapa de Alfa | Falta saber cuánto usas el mapa; esperar a los datos de la 39. |
