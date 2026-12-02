# 1.5.5 — Equipo F2: el motor de guías, la flecha de la guía y el rastreador

Build propio: `ALFA_DIST=dist155-f2`. Prueba nueva: `tools/banco/prueba_155_motor.lua` (20 pasos).
**Falla con HEAD** (`python -I tools/falla_antes.py prueba_155_motor.lua`: «sí falla con HEAD», 46 líneas, 15 pasos en
rojo) y pasa con lo de ahora (0 errores). Las guías de la captura se arman en la prueba con la forma que les da Oficios
(`Guias.Convertir` + lo que pone `aGuia`), así no depende de qué recetas elige el optimizador (F1 lo cambió en esta versión).

## Lo que se cerró

| # | Qué | Dónde |
|---|---|---|
| PL1 | El paso de materiales que quedó hecho en orden guarda sus metas de material como juntadas (`P.DeGuia(id).juntado[clave#j]` = tu habilidad del oficio de la guía, o tu nivel): gastarlas al fabricar no regresa la guía. Una meta suelta que se cumple sin cerrar el paso no se guarda (si te tomas el agua antes de terminar de juntar, la flecha vuelve por ella). | `MotorPasos.lua` `guardarJuntado`, `estadoObjetivo`, `P.Evaluar` |
| PL1 | Un paso que solo trae notas: su nota tiene casilla (`tickable`) y se marca con un clic. En una guía de oficio, la nota sola que abre un tramo (su «hasta N» es mayor que el del paso que sigue: «Tus materiales para 225–300 · Nada que comprar…» antes de «Haz Serviola hasta 266») queda hecha sola. | `MotorPasos.lua` `estadoPaso`, `G.Vista` |
| PL2 | «Juntar» busca en todas las fuentes con la API del equipo E: `AlfaDatos.FuentesTodas` (misión + catálogo + aprendido) para quien lo suelta y los objetos del mundo (con su %), `AlfaDatos.VendedoresDe` para quien lo vende y `AlfaDatos.DondePescar` para el agua donde se pesca (los 3 mejores lugares que tu Pesca alcanza; la meta dice «Se pesca: la flecha te lleva a un agua donde sale (pide Pesca N).»). Se elige por tiempo: la recta a pie + lo que tarda en caer (100/% × 20 s) o en picar (100/% × 15 s); sin drops < 2 % si hay algo mejor; sin élites, criaturas de tu lado ni más de 8 niveles arriba si hay otras; con pesca, solo drops de 25 %+. Una evaluación nunca carga el catálogo: sin él, la lista entera de los objetos de misión. | `MotorPasos.lua` `puntosFuentes`, `puntosVende`, `puntosPesca`, `deObjeto`, `elegir` |
| PL2 | «Guíame» hacia un objeto (Mis planes, Conseguir): `AlfaDatos.FuentesTodas` + `AlfaDatos.MejorFuente(item)` (E: lo que menos tarda desde ti). Comprar si es lo mejor (el agua: «Compra»), si no «Junta»; lo que solo se pesca arma «Junta» si hay un agua que tu Pesca alcanza (`DondePescar`) y, si no, devuelve `"pesca"` con su texto. | `Guias.lua` `G.PasosObjeto`, `Planes.lua` (texto) |
| PL5 | Un paso de rango: la meta del rango manda; el «hasta N» heredado del tramo de antes ya no lo da por hecho (Minería 150/150 → «Rango Experto» vivo; 225/225 → «Artesano»). | `MotorPasos.lua` `estadoPaso` |
| PL7 | «Aprende la receta» ya no es una nota: tipo `aprender` (letra `R`), hecha cuando la sabes (`N.Cliente.ConoceHechizo` y, si no, lo que Comercio leyó de tu ventana de oficio, `AlfaComercio.CatalogoRecetas`, una vez cada 10 s por oficio). «Compra la receta» del mismo paso lleva `ensena` y queda hecha al saberla (el libro ya no está en bolsas). La flecha se vuelve a mirar cuando cambia cuántas metas del paso vivo están hechas (antes seguía en el vendedor). | `Guias.lua` `meta`/`AGuia`, `MotorPasos.lua` `sabeReceta`, `P.Evaluar`; `MotorFlecha.lua` (`NEW_RECIPE_LEARNED`) |
| PL11 / NAV5 | La meta de ahora (`v.actual`, `v.flecha`) es a la que va la flecha: si la primera que falta no tiene lugar y otra abierta del paso sí (datos antes que la marca del juego), esa es la de ahora; `v.primera` guarda la del orden. `G.Destino` usa esa (o la que elegiste con un clic, que ahora se queda aunque la vista se rehaga). El rastreador pone primero, con su raya, la meta del destino de la flecha (`Rs.MetaDeLaFlecha`), y si la flecha va a otro lado (otro módulo, otro paso) lo dice bajo la distancia: «La flecha va a: …». `MetasMapa.lua` quita el pin de la meta que dice `G.Destino`. | `MotorPasos.lua` `G.Vista`, `MotorFlecha.lua` `G.Destino`/`G.ApuntarMeta`, `Rastreador.lua` `metasAbiertas`/`pintarFila`/`ponerFlecha`, `MetasMapa.lua` |
| PL12 | Materiales: bolsas + banco (`AlfaBolsas.Cuantos`, lo mismo que la nota de Oficios); la meta dice «Tienes N en el banco: sácalos antes de usarlos.» | `MotorPasos.lua` `cuantos`, `G.Vista` |
| PL15 | «Aprende el rango Artesano de Cocina» (antes «Sube Cocina a 4»). | `MotorPasos.lua` `texto` |
| NAV4 | El rastreador y Hoy (`AlfaRuta.Distancia`) leen la última muestra de la flecha (lo que queda del camino) y el tiempo como la ficha del mapa (`Seguimiento.Remaining`, o distancia/velocidad ×1,25 si no va por un camino medido). Si `N.Viaje` no da `V.UltimaMuestra`, el rastreador envuelve `V.Muestra` una vez y se la da (la ficha de `Trayecto.lua` la lee entonces también; deja de envolver la suya). Sin muestra reciente (2 s), la recta de antes. El latido repinta si cambia lo que queda por el camino. | `Rastreador.lua` `instalarMuestra`, `Rs.ComoLaFlecha`, `Rs.Distancia`, `sinCambio` |
| NAV7 | Los candidatos (instructores, vendedores) viajan en la meta (`o.candidatos`, sin PNJ fijo) y el motor elige el más cercano al mirarla; la etiqueta (`m.pnj`, `m.nombre`) es la del lugar elegido. | `Guias.lua` `candidatos`, `MotorPasos.lua` `lugarDatos`, `G.Vista` |
| NAV9 | «Comprar» sin PNJ fijo va a los vendedores (de tu lado, sin existencias contadas salvo para comprar uno), de todas las listas de los datos; el botín solo si nadie lo vende. | `MotorPasos.lua` `puntosVende`, `lugarDatos` |
| NAV10 | De los 4 mejores en recta, se reordena por `N.Viaje.Estimar` (fuera de combate); lo elegido se guarda por meta y celda de 60 yd, 30 s, y no salta entre dos casi iguales (15 % + 15 s). También el instructor de tu clase. Las misiones (`deMision`) quedan en recta: «Mientras estás aquí» las mira cada 3 s. | `MotorPasos.lua` `elegir`, `deEntrenador` |
| NAV12 | Cada 2 s, solo con un paso vivo y fuera de combate, si te moviste 60 yd la vista del paso vivo se rehace; si su lugar cambió, la flecha y el rastreador también. | `MotorFlecha.lua` `P.AlMoverte` (`rutas.guia.moverse`) |

Costo: las listas de puntos se arman una vez por objeto (y otra si el catálogo de objetos se carga después); elegir es
una pasada por los puntos y, a lo más cada 30 s por meta y celda, 4 `Estimar`. `prueba_150_motor_guias` (costo de 300
pasos y «una pregunta a los datos») sigue en 0 errores: la flecha solo se vuelve a mirar si cambian las metas hechas del
paso vivo, no en cada evaluación.

## Textos
7 textos nuevos con su inglés (`Alfa_Rutas/Textos.lua`) y las 7 traducciones en `textos/<loc>/Alfa_1.5.5-motor.json`;
`textos.py generar` corrido; `estado`: 0 faltan en los 7.

## Escenas que corrí (dist155-f2), 0 errores
prueba_155_motor, prueba_155_misiones, prueba_151_misiones, prueba_150_jugador, prueba_150_motor_guias,
prueba_142_objetos, prueba_letras, prueba_127/128/129/130/131/132/133/137/142/143/147/148/149_rutas, prueba_134_guias,
prueba_150_o3c_rutas, prueba_150_rutas_datos, prueba_150_rutas_sanas, prueba_rutas, prueba_151_oficios,
prueba_137/138/140_oficios, prueba_146_datos_juego, prueba_151_mapa, prueba_151_mapa_servicios, prueba_151_bugs_visual,
prueba_140_dia, prueba_150_planes (con su aserción de NAV7 al día), prueba_155_datos (de E), prueba_botones
(`BANCO_PAGINAS=rutas,questing`: 160 probados, 0 con error, 10 sin efecto). Después de pasar a la API de E volví a
correr 155_motor/misiones, 151_misiones, 150_jugador, 150_motor_guias, 142_objetos, 142/143/148/149_rutas,
150_o3c_rutas, 150_rutas_sanas, 151_oficios, 140_oficios, letras y los análisis: 0 errores.
Análisis (0 errores, dicen lo esperado): `analisis_nav_coherencia` (la meta de ahora ya es la del agua: `v.actual = 2` y
`G.Destino` va ahí; «C159x5» va al vendedor 1328 a 7 yd), `analisis_planes_cocina/avance/oficios/datos/oro`.
Herramientas: `revisar.py` sin errores, `sin_polestar.py` 0, `latidos.py` 0, `globales.py` 0, `fabrica.py` 0 cambiadas
(las 2 nuevas son las de D; yo no agregué ajustes).

**Dos escenas de Oficios en rojo que no son de mi área:** `prueba_139_oficios` (3: «el paso de materiales del primer
tramo no dice lo de Lobita» y Herrería 225–300 pide 12360/12799, «de banda o épico») y `prueba_150_o3c_oficios` (1, lo
mismo de 12360/12799). Son la nota de materiales y las recetas que elige el optimizador (`OficiosCrear.lua`/`Oficios.lua`,
equipo F1, que los está cambiando); mis cambios no tocan `def.steps` ni el optimizador.

## Para el coordinador
- `V.UltimaMuestra` hoy lo pone el rastreador (envuelve `V.Muestra` una vez, solo si `N.Viaje` no lo trae). Lo correcto
  es que viva en `motor/Alfa/Viaje/Seguir.lua` (B/G): si lo agregan con la misma firma (`-> est, yardas, medido`, nil si
  la muestra tiene más de 2 s o es de otro destino), el rastreador y la ficha lo usan solos y el envoltorio no se pone.
- La flecha sin ruta (`Arrow.lua` `tiempoSinRuta`) calcula su tiempo con tu velocidad de acercamiento o distancia/paso
  (×1); la ficha del mapa y ahora el rastreador usan ×1,25 cuando la caminata no va por un camino medido. Con camino
  medido (Senderos) los tres dicen lo mismo. Igualarlo del todo es de `Arrow.lua` (G).
- NAV6 (`STEP_CHANGED` que nadie emite) es de B: con un «Llévame» de otro módulo el rastreador ya lo dice («La flecha va
  a: …»), pero la flecha no vuelve sola a la guía al cambiar de paso.
- `docs/MAPA.md`: correr `python -I tools/mapa.py` al juntar (no agregué archivos, pero sí funciones nuevas).
- La API de E ya se usa: `FuentesTodas`, `VendedoresDe` (192 vendedores de agua; el elegido desde Casco Antiguo es el
  1328), `MejorFuente(item)` en «Guíame» y `DondePescar` para los peces. La elección del motor no llama a
  `AD.MasCercano`/`AD.VendedorCercano` en cada vista: usa las mismas listas y el mismo modelo (recta + espera y
  `N.Viaje.Estimar` para los 4 mejores) con su caché por meta y celda y su margen para no saltar, que hace falta para
  rehacer la vista al moverte cada 2 s sin volver a planear 4 viajes.
- Cambié una escena vieja a propósito: `prueba_150_planes.lua` esperaba que `Guias.AGuia` congelara el instructor en el
  candidato más cercano (`pnj == 777`, `mapa == 1440`); ahora la meta lleva `candidatos` y el motor elige (NAV7).
  Comentado en la escena. (E la vio fallar en su corrida: era por esto, no por sus datos.)

## Lo que no se pudo / límites
- **Pescar**: el lugar sale de `AlfaDatos.DondePescar` (E). Si `AD.MapaDeArea` no halla el mapa de una zona (compara
  nombres del juego) o la zona no tiene bancos de peces conocidos, ese pez queda sin lugar y la flecha va a otra meta
  del paso (el rastreador la pone primero). En el banco no hay nombres de áreas: la prueba pone `AD.MapaDeArea` a mano
  para Elwynn y Tuercespina. Un pez de poco % cerca (Serviola en Elwynn, 3,8 %) puede ganarle a uno de 20 % lejos:
  la espera es por pieza, como la Enciclopedia.
- La regla de la nota sola que se cierra sola es estrecha a propósito (solo guías de oficio y solo la que abre un tramo):
  una nota que pide hacer algo no se da por hecha; se marca con su casilla.
- Lo juntado se guarda hasta que reinicies la guía («Empezar de cero») o tu habilidad baje; si vendes lo juntado después
  de cerrar el paso, la guía no te regresa a juntarlo.

## Para revisar en el juego
1. Guía «Cocina 1-300» en un paso con materiales y un «Compra agua» en Casco Antiguo: la flecha va al vendedor de al lado
   (no a Villanorte), el rastreador pone esa meta primero con su raya y la misma distancia y tiempo que la flecha.
2. Con todo en bolsas, cocina una pieza: la guía no regresa a «Tus materiales…».
3. Minería (o Herboristería) en 150/150 sin Experto: el paso vivo es «Rango Experto» y su meta dice «Aprende el rango
   Experto de Minería», con la flecha al instructor.
4. Una receta por comprar: cómprala y úsala; «Compra la receta» y «Aprende la receta» quedan palomeadas y la flecha deja al
   vendedor.
5. «Junta 41 de Serviola» con Pesca suficiente: la flecha te lleva a un agua donde sale y la meta dice la Pesca que
   pide (revisar que `AD.MapaDeArea` halle la zona en tu idioma).
6. Camina de un barrio a otro de Ventormenta con un «Compra…» en la guía: en unos segundos la flecha cambia al vendedor
   más cercano sin que pase nada más. Clic en otra meta del paso: la flecha se queda en ella aunque camines.
7. Usa «Llévame» de Comercio con una guía abierta: bajo la distancia del rastreador sale «La flecha va a: …».

## CHANGELOG
- ES: La flecha y el rastreador dicen la misma meta: si lo primero del paso no tiene lugar, la meta de ahora es a la que va la flecha, y la distancia y el tiempo son los de la flecha (por el camino, no en línea recta).
- EN: The arrow and the tracker show the same goal: if the first thing in a step has no place, the current goal is the one the arrow points to, and the distance and time are the arrow's (along the path, not a straight line).
- ES: «Compra…» te lleva al vendedor más cercano de verdad (por el camino, no a través de las murallas), y lo vuelve a elegir mientras caminas.
- EN: "Buy…" takes you to the truly nearest vendor (along the path, not through city walls), and picks again as you walk.
- ES: «Junta…» ya sabe de dónde sale lo que pides (criaturas, cajas, vendedores, el agua donde se pesca) y te lleva a lo que más rinde cerca de ti.
- EN: "Gather…" now knows where items come from (creatures, crates, vendors, the water where they're fished) and takes you to the best source near you.
- ES: Gastar tus materiales al fabricar ya no regresa la guía al paso de materiales; lo que tienes en el banco cuenta.
- EN: Using your materials while crafting no longer sends the guide back to the materials step; what you have in the bank counts.
- ES: Una receta que ya sabes no te vuelve a mandar al vendedor, y el rango de un oficio con el tope lleno ya no sale aprendido.
- EN: A recipe you already know no longer sends you back to the vendor, and a profession rank with your cap full no longer shows as learned.
- ES: Un paso que solo trae una nota se marca con su casilla, y el rastreador dice a dónde va la flecha cuando la puso otra ventana.
- EN: A step that only has a note can be ticked off, and the tracker says where the arrow goes when another window set it.
