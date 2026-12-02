# 1.5.5 — Equipo H3 (tercera ronda): la guía «Pesca 1-300»

Encargo: PL21 de `analisis-planes.md` («No hay guía de Pesca y Cocina depende de ella») y dejar `Of.DesdeReceta` con
la habilidad que pide el instructor (`reqskillvalue`, que exporta H2). Build propio `ALFA_DIST=dist155-h3`.
No toqué el resto de `src/Alfa_Rutas` (H1), `src/Alfa_Pesca`, `src/Alfa_Nucleo`, `datos.py` ni `motor/`.

## Qué se hizo

**La guía «Pesca 1-300»** — `src/Alfa_Rutas/OficiosPesca.lua` (nuevo, en `Alfa_Rutas.toc` después de `OficiosComprar.lua`)
- Pesca entra en `OficiosDatos.lua` (`D.OFICIOS[356]`, `tipo = "juntar"` con `pesca = true`, herramienta = la Caña de
  pescar 6256) y en `D.ORDEN` (después de Cocina): sale en la Biblioteca («Pesca 1-300», categoría Profesiones), en el
  Asistente («Tus oficios») y en `AlfaRuta.GuiaOficio(356)` como las demás. `Of.Armador(o)` elige quién la arma
  (`OficiosPesca`, `OficiosJuntar` u `OficiosCrear`); `Of.Pitch` da su ficha.
- **Los rangos**, de los datos de Alfa (`leerPropios` + `Of.PasoRango`, sin textos de Blizzard): Aprendiz y Oficial con
  el instructor de pesca más cercano de tu facción; Experto con su libro (16083, lo vende el pescador de Bahía del
  Botín: la flecha a quien lo vende); **Artesano con la misión** que pide Pesca 225 y enseña el rango
  (`Of.MisionRango(Dt, 356, 225)` → 6607, Nat Pagle, Marjal Revolcafango), con tomarla, hacerla y entregarla y «La
  misión pide: …». El paso de Artesano va en 225 (la misión pide el tope de Experto) y su nota dice «habilidad 225»
  (antes los rangos por misión decían 200: también corrige la nota de Cocina Artesano).
  - Los datos traen a Katoom (14740, Pueblo Revantusk) como instructor de Artesano de Pesca: viene solo de CMaNGOS
    (enseña 18249); en VMaNGOS solo enseña Aprendiz y Oficial. La guía usa la misión para las dos facciones (ver «Para
    el coordinador»).
- **La caña**: si no tienes una (la básica en bolsas o cualquier caña en la mano: arma de subclase 20 por
  `GetInventoryItemID("player", 16)` y `AlfaDatos.Objeto`), el paso «Aprende Pesca» pide comprarla, con los
  comerciantes más cercanos de tu lado de candidatos (`material = true`: el motor de F2 la da por juntada al cerrar el
  paso, aunque la equipes).
- **El agua de cada parte** (de 25 en 25 puntos, partida en cada tramo y donde se aprende un rango; las seguidas con la
  misma agua se juntan): de las zonas donde se pesca (`AlfaDatos.Cada("pesca")` + `AD.Pesca`: `pide` y `seguro` =
  nivel + 95), las de tu facción o en disputa con sus niveles (`AlfaRecoleccion.ZonasDeNivel`; sin Recolección,
  `AlfaMundo.NivelesZona`), con el mapa del juego (`AD.MapaDeArea`):
  1. las que pican bien (3 de cada 4, o lo mejor que haya) con tu Pesca **más el mejor cebo que te vende alguien de
     tu lado**;
  2. de esas, la mejor «grada» por tu nivel (de tu nivel; un poco abajo; muy abajo; un poco arriba; nunca más de 6
     niveles arriba);
  3. con lugar para la flecha si alguna lo tiene: su **banco de peces más cercano a ti** (`AD.AguaDe`) o, si la zona no
     tiene bancos en los datos, junto a su instructor de pesca o a quien vende la caña ahí;
  4. la que menos tarda: llegar (la recta × 1,25 a pie, otro continente 30 min) + las capturas entre las que pican.
  El paso: «Pesca en Vega de Tuercespina hasta 200», meta «ir» a ese lugar + «Sube Pesca a 200», y la nota: dónde, la
  Pesca que pide y desde cuál no se escapa ninguno, cuántos pican con tu Pesca, cuántas capturas te faltan, lo que más
  pica ahí y lo que sirve para Cocina (los reactivos de las recetas de Cocina de los datos) o se vende.
- **Los cebos**: `D.CEBOS` (OficiosDatos.lua) dice cuánto suma cada uno (los mismos números que `Alfa_Pesca/Datos.lua`
  `M.CEBOS`: el paquete de datos no trae el bono); **desde qué Pesca se usa y quién lo vende salen de los datos**
  (`AlfaDatos.Objeto(id).rango`, comerciantes de tu lado sin existencias contadas). Si el agua elegida lo necesita
  (sin él no pican ni 3 de cada 4), antes del paso del agua va «Cebos para 150–200» (comprar los que dura la parte, un
  cebo cada 10 minutos, tope 20); si solo ayuda, una línea en la nota.
- **Las reglas** (las de los servidores clásicos de donde salen los datos, documentadas en el archivo): pican
  `(Pesca efectiva − la del agua + 5)` de cada 100 si llegas a la del agua; cada captura sube un punto hasta 75 y
  después `25 / (habilidad − 50)` de las veces (1 307 capturas de 1 a 300).
- **El agua depende de tu nivel**: al subir de nivel con la guía de Pesca abierta, se rehace (`PLAYER_LEVEL_UP`, fuera
  de combate, una vez por ráfaga). Como las demás, se rehace cada 10 puntos.

**El tiempo y el %** (la cuenta de F1, sin tocar `Hora.lua`)
- `OficiosPesca.Tiempo(ctx)`: las capturas que faltan por lo que tarda un lance entre las que pican en el agua de
  cada parte, más llegar al agua y cambiar de agua (5 min), los cebos y la caña (3 min), los rangos (5 min; la misión
  de Artesano, 1 h: cuatro peces raros de cuatro zonas). `Of.Estimado` / `H.Estimado` / `H.Porcentaje` lo usan solos.
- **El lance: el tuyo si Alfa lo midió** — `Alfa_Pesca` guarda en `AlfaNucleoCharDB.pesca.vida` el tiempo pescando
  (`activo`) y los lanzamientos: con 50 o más, `activo / lanzamientos` (entre 5 y 60 s); si no, `AlfaDatos.POR_LANCE`
  (15 s, el del equipo E). Y con 10 puntos subidos con la guía abierta manda `Of.RitmoOficio` (tus segundos por punto).
  De 150 a 300 con Elwynn de fábrica: ≈ 5 h 28 min; con 30 s por lance medidos, ≈ 9 h 50 min.

**Cocina ofrece la guía de Pesca** — `OficiosCrear.lua` (`pasoMateriales`), `Oficios.lua` (`Of.Instalar`: `Of.pidePesca`),
`OficiosComprar.lua` (`Oc.AvisoPesca`, en `Oc.Aviso` después de Desuello y antes de «Comprar lo que falta»)
- El paso de materiales que pide un pez que te falta y tu Pesca no alcanza dice «Tu Pesca no alcanza para pescarlo:
  «Abrir la guía de Pesca», bajo el rastreador, te dice dónde subirla.» y bajo el rastreador sale «Abrir la guía de
  Pesca» («Serviola moteada cruda pide Pesca 55 y tienes 30: la guía de Pesca te dice en qué agua subirla.»; sin Pesca,
  «…y aún no la tienes: …dónde aprenderla y subirla.»). El botón abre la guía de Pesca (otra pestaña). Con la Pesca que
  pide, ya no sale.
- Ojo: el optimizador de F1 ya evita los peces que no alcanzas si hay otra receta (Cocina 225 con Pesca 100 no pide
  ninguno que no puedas pescar); la oferta sale cuando no hay otra (sin Pesca o con poca).

**`Of.DesdeReceta` con la habilidad del instructor** — `Oficios.lua`
- Con `AlfaDatos.Receta(h).aprende` (H2, campo 13: `reqskillvalue`; `nil` en un paquete viejo o si no pide nada) y la
  receta enseñada por un instructor, esa es la habilidad desde la que se aprende; sin ella, la regla de colores de F1
  (2 × amarillo − gris). Hebilla de hierro (8768): 150 con los datos de H2.

Archivos: `src/Alfa_Rutas/OficiosPesca.lua` (nuevo), `OficiosDatos.lua`, `Oficios.lua`, `OficiosCrear.lua`,
`OficiosComprar.lua`, `Alfa_Rutas.toc` (una línea), `Textos.lua` (inglés al final, bloque «equipo H3»);
`textos/<loc>/Alfa_1.5.5-pesca.json` (28 textos × 7 idiomas; `textos.py generar` corrido; `estado`: el único que falta
es de Manada, de H2; `aldia`: al día); `tools/banco/prueba_155_pesca.lua` (nueva).

## La prueba

`tools/banco/prueba_155_pesca.lua` (`BANCO_FIEL=1`, 11 pasos; los nombres de las áreas de cada zona se le dan al banco
con `C_Map.GetAreaInfo`, como los da el juego):
- la guía existe, está en `D.ORDEN` y la Biblioteca tiene su ficha;
- Pesca 1 en Elwynn, nivel 5: el agua es la de Elwynn (1429) con lugar; sin caña, el primer paso la pide (con caña, no);
  Oficial con instructor, Experto con el libro 16083, Artesano con la misión 6607;
- Pesca 150 a nivel 35 desde Ventormenta: un agua de su nivel (Vega de Tuercespina, 32-44) con lugar;
- al subir de nivel (12 → 35) con la guía abierta, el agua cambia (Páramos de Poniente → Vega de Tuercespina);
- Pesca 225/225 a nivel 40: el paso vivo es tomar la misión 6607 y la flecha va a Marjal Revolcafango; la Horda
  también va con la misión (no con Katoom);
- el tiempo de 150 a 300 (≈ 328 min) y el % (50); con 30 s por lance medidos en Alfa_Pesca, más tiempo (≈ 590);
- Cocina 225 con Pesca 30: el paso de materiales lo dice, bajo el rastreador sale «Abrir la guía de Pesca» y el botón
  la abre; con Pesca 300 ya no sale;
- `Of.DesdeReceta` con `aprende` (150), sin él o con 0 (colores: 120) y con los datos de verdad (Hebilla de hierro).

`python -I tools/falla_antes.py prueba_155_pesca.lua`: **sí falla con HEAD** (26 líneas: no hay guía de Pesca).
Con lo de ahora (`dist155-h3`): 11 pasos, 0 errores.

## Escenas viejas (dist155-h3)

0 errores: prueba_155_planes, prueba_155_motor, prueba_155_misiones, prueba_155_detalles, prueba_151_oficios,
prueba_139_oficios, prueba_140_oficios, prueba_150_o3c_oficios, prueba_137_oficios, prueba_138_oficios,
prueba_141_materiales, prueba_146_pesca, prueba_137_pesca, prueba_138_pesca, prueba_147_pesca, prueba_148_c_pesca,
prueba_150_pesca_pelea, prueba_140_misiones, prueba_145_oro, prueba_142_economia, prueba_150_planes, prueba_rutas,
prueba_150_rutas_sanas, prueba_150_motor_guias, prueba_134_guias, prueba_letras, analisis_planes_oficios y
prueba_botones con `BANCO_PAGINAS=rutas,questing` (160 probados, 0 con error, 10 sin efecto: lo mismo que midió F2).
- **prueba_145_opt** da 1 error que no es mío: «la línea de la flecha del rastreador dejó 9.0 KB en un minuto (tope 8)»
  (el latido de `Rastreador.lua`, H1/F2, con una guía de nivel). Lo comprobé poniendo en el build el
  `OficiosComprar.lua` de HEAD (lo único mío que llama el rastreador): sigue en 9.0 KB. Con una guía de nivel nada de
  lo demás que toqué corre en ese latido.
- Herramientas: `revisar.py` sin errores; `sin_polestar` 0; `latidos` 0; `globales` 0; `trampas` 0 nuevas;
  `parecido` 0; `legal` 0; `fabrica.py` 0 cambiadas (las 2 nuevas son de otros equipos: no agregué ajustes);
  `textos.py aldia` al día.

## Lo que no se pudo (y por qué)

- **El agua exacta de una zona sin bancos de peces**: los datos solo saben dónde hay bancos (objetos del mundo de
  pesca). En una zona sin ellos la flecha va junto al instructor de pesca o a quien vende la caña ahí (casi siempre en
  un muelle o una orilla, pero no está garantizado) y la nota dice «busca el agua más cercana». Saber dónde hay agua
  de verdad está en Senderos (sus celdas de agua), que es `motor/`.
- **`AD.MapaDeArea` compara nombres del juego** (el área de la zona contra el mapa): una zona cuyo nombre no coincida en
  algún idioma no entra en la guía. Si en un idioma no coincide ninguno, la guía dice «No conozco un agua…» en cada
  parte. Es de la capa de datos (E/H2).
- **El bono de los cebos** no viene en el paquete de datos: va en `D.CEBOS` (los números del juego, iguales a los de
  `Alfa_Pesca`); lo demás de cada cebo sí sale de los datos.
- **Katoom y Artesano de Pesca**: la guía usa la misión de Nat Pagle aunque los datos digan que Katoom enseña Artesano
  (solo CMaNGOS lo trae). Si en Forever Katoom sí lo enseña, la Horda tendría un camino más corto (revisar en el juego).
- **El nivel de los libros de rango** sale de `D.RANGOS` (Experto 20): para Pesca coincide con los datos (16083 pide 20);
  el libro de Cocina Experto (16072) no pide nivel en los datos, pero eso no es de este encargo y no lo cambié.
- **Fuera de mis archivos** (para quien corresponda):
  - `Asistente.lua` (H1): con Pesca 225/225 dice «Llegaste a tu tope: toca ir con el instructor» (es una misión).
  - `Alfa_Pesca/Guia.lua`: su pestaña Guía podría ofrecer «Guíame paso a paso» con `AlfaRuta.GuiaOficio(356)`.
  - `docs/MAPA.md`: archivo nuevo (`OficiosPesca.lua`): correr `python -I tools/mapa.py` al juntar.

## Para el coordinador / H2

- `tools/datos.py` (`instructores`): el rango 4 de Pesca (356) trae a 14740 porque CMaNGOS le pone el hechizo 18249 y
  VMaNGOS no tiene a nadie: si las bases clásicas mandan («VMaNGOS manda; CMaNGOS solo suma lo que falta»), quizá un
  rango que VMaNGOS da por misión no debería tomar instructores de CMaNGOS. La guía de Pesca ya no depende de eso.

## Para revisar en el juego

1. Biblioteca > Profesiones: «Pesca 1-300». Ábrela con Pesca baja en Elwynn (o tu zona de inicio): la flecha va a un
   agua de tu zona y la nota dice qué pica y qué sirve para Cocina. Revisa que el lugar sea agua de verdad.
2. Con un personaje de nivel 30-40 y Pesca 150: el paso dice un agua de tu nivel (Vega de Tuercespina, Arathi,
   Desolace…), pide comprar cebos antes si sin ellos se escapan muchos, y la flecha va primero con quien los vende.
3. Sin caña: «Aprende Pesca» pide comprarla y la flecha va al más cercano; con la caña equipada, ya no la pide.
4. Con Pesca 225/225: el paso es la misión de Nat Pagle (Marjal Revolcafango) con lo que pide; en la Horda, confirmar
   si Katoom (Pueblo Revantusk) enseña Artesano en Forever.
5. Guía de Cocina con poca Pesca (o sin Pesca): en el paso de materiales con un pez, bajo el rastreador sale «Abrir la
   guía de Pesca» y el botón abre la guía de Pesca en otra pestaña.
6. El rastreador de la guía de Pesca: el % es tu habilidad / 300 y el tiempo son horas (unas 5-6 h de 1 a 300), y
   baja a tu ritmo cuando pescas con la guía abierta.

## CHANGELOG

- ES: Nueva guía «Pesca 1-300»: en qué agua pescar con tu habilidad y tu nivel (la más cercana de tu facción, con la flecha a un banco de peces), la caña, los cebos cuando hacen falta, qué pica ahí y para qué sirve, y cómo subir de rango (instructor, el libro de Experto y la misión de Nat Pagle para Artesano).
- EN: New "Fishing 1-300" guide: which water to fish with your skill and level (the nearest one for your faction, with the arrow to a fish school), the pole, lures when you need them, what bites there and what it's good for, and how to rank up (trainer, the Expert book and Nat Pagle's quest for Artisan).
- ES: La guía de Cocina, cuando un pez pide más Pesca de la que tienes, te ofrece «Abrir la guía de Pesca».
- EN: The Cooking guide now offers "Open the Fishing guide" when a fish needs more Fishing than you have.
- ES: Las guías de oficio saben desde qué habilidad te enseña cada receta tu instructor, y el rango que se aprende con una misión dice la habilidad que de verdad pide (225).
- EN: Profession guides know from which skill your trainer teaches each recipe, and ranks learned through a quest show the skill it really needs (225).
