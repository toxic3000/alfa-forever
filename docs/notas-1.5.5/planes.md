# 1.5.5 — Equipo F1: lo que dicen los planes (guías de oficio, «Conseguir» y «100 de oro»)

Encargo (segunda ronda): el CONTENIDO de los planes, que sea preciso. Informe de partida:
`docs/notas-1.5.5/analisis-planes.md` (PL#). El lado del motor (que un paso hecho no se reabra, la flecha en
juntar, el banco, la etiqueta del rastreador) es del equipo F2; la capa de datos, del equipo E (su API ya la uso).

Build propio: `ALFA_DIST=dist155-f1`. Prueba nueva: `tools/banco/prueba_155_planes.lua` (15 pasos).

## Lo que se cerró

**PL1 — los materiales van por receta** (`OficiosCrear.lua`)
- Ya no hay un «Tus materiales para 225–300» con el tramo entero (41 serviolas + 30 salmones + 5 langostas + agua
  antes de dejarte cocinar). Antes de cada receta, un paso «Tus materiales para 236–286» con lo que lleva **esa**
  receta desde tu habilidad (`C.DemandaPieza`): lo intermedio que ya tienes hecho se descuenta, y lo que ya apartó
  la receta de antes no se cuenta dos veces. La meta pide lo que la receta necesita en tus bolsas (menos lo de tus
  otros personajes, que la línea dice que mandes por correo).
- Si a esa receta no le falta nada, no hay paso: la nota de la receta dice «Ya tienes lo que lleva: …». **Ningún paso
  queda solo con una nota** (la nota sola nunca se cerraba).
- Todo el tramo va en una línea en la nota del primer paso que te toca de él («Para todo el tramo (225–300) te
  faltan: 70 Serviola, 8 Salmón, 7 Langosta, 3 Agua.»), con el «antes la guía clásica pedía…» de siempre.
- Las metas de material llevan `material = true` (para F2, si quiere tratarlas distinto) y «Comprar lo que falta»
  (OficiosComprar) sigue saliendo en el paso de materiales de cada receta.

**PL3 — los peces** (`Oficios.lua`, `OficiosCrear.lua`, `Conseguir.lua`, `VistaConseguir.lua`)
- `Of.PescaDe(Dt, item, tuPesca)`: dónde se pesca (las áreas con al menos el 3 % y una cuarta parte del % de la
  mejor; lo de menos es casualidad), la Pesca que pide cada una (`AD.Pesca(area).pide`, que el equipo E ya trae con la
  de su zona) y si tu Pesca llega. `Of.TextoPesca`: «se pesca en Zul'Gurub (pide Pesca 130)»; sin la Pesca: «…, pero
  pide Pesca 130 y tienes 100: súbela o cómpralo en la subasta»; sin Pesca: «apréndela o cómpralo en la subasta». Lo
  que también se suelta: «; también sale de botín».
- El optimizador ya no pesa un pez como un material cualquiera: con la Pesca que pide, 2; sin ella, como lo de banda
  (no se elige si hay otra receta).
- La meta de juntar un pez lleva el lugar del banco de peces más cercano donde tu Pesca alcanza
  (`AlfaDatos.DondePescar`, del equipo E) cuando el pez no sale de otra parte.
- «Un plan para conseguir»: un pez es «pesca» (antes «de botín o en la subasta»), con su texto, el ícono de pesca y
  «¿Dónde?» (la flecha al banco de peces); si también lo suelta alguien, «Guíame».

**PL4 — el tiempo y el % de una guía de oficio** (`Hora.lua`, `Oficios.lua`, `OficiosCrear.lua`, `OficiosJuntar.lua`)
- Al instalar la guía, cada armador calcula lo que falta de verdad (`C.Tiempo`, `J.Tiempo`): cada receta las veces que
  aún faltan × 4 s; cada material que te falta por lo que tarda conseguir uno según de dónde sale (una vuelta por
  comerciante, una a la subasta si tiene precio y sale más rápido, pescar por su %, una barra por su mineral y la
  forja, un nodo por el ritmo de ESE recurso, matar por el % de botín); y los rangos que faltan (5 min; 30 con misión).
  Recolección: los nodos que faltan por color × tu ritmo; Desuello: los puntos × 1,2 × 45 s.
- `Hora.Estimado()` en una guía de oficio = `Of.Estimado(id)` (entre rehechuras, en proporción a lo que subiste; con
  tu ritmo de verdad en ese oficio —segundos por punto, `Of.MedirRitmo`, sin huecos de más de 15 min— la parte de
  subir es la tuya). Cocina 225 con los peces por juntar: «≈ 47 min» (antes «≈ 3 min»). Hoy (`AlfaRuta.Estimado`) y la
  página de Rutas usan lo mismo.
- `Hora.Porcentaje()` / `AlfaRuta.PorcentajeOficio()`: el % por tu habilidad (225/300 = 75 %). **El rastreador aún no
  lo usa** (es de F2, ver abajo).
- Los pasos de una guía de oficio ya no ensucian tu ritmo de la guía de nivel (`H.DeOficio`).

**PL5 — el rango con el tope lleno** (`Oficios.lua`, `aGuia`)
- El paso de un rango ya no hereda el «hasta N» del paso que sigue: Minería 150/150 y Herboristería 225/225 dejan el
  rango abierto (vivo «Rango Experto» / «Rango Artesano»). (F2 también lo cuida en el motor.)

**PL7 — la receta comprada** (`OficiosCrear.lua`, `Oficios.lua`)
- Una receta que ya sabes (`N.Cliente.ConoceHechizo` o lo que Comercio vio en tu ventana) no pide comprarla ni
  aprenderla: la nota dice «Ya sabes X.».
- La meta de comprar la receta lleva su hechizo (`spell`, `receta = true`) y «aprende la receta X» va con su
  hechizo y su libro (F2 la convierte en «aprender» y la da por hecha al saberla); la que enseña un instructor lleva
  a ese instructor (`npc`, `candidates`).
- Al aprender una receta que la guía pedía (`NEW_RECIPE_LEARNED`, `LEARNED_SPELL_IN_SKILL_LINE`), la guía se rehace
  (`Of.AlAprenderReceta`, fuera de combate).

**PL8 — «Quiero 100 de oro» y «Conseguir»** (`Conseguir.lua`)
- `Cs.RitmoObjeto(item, zona)`: lo que rinde juntar ESE objeto: su % en cada nodo (datos), cuántos de esos nodos hay
  vivos en la zona entre todos los de su tipo (lo esperado de Recolección) y tu ritmo; con
  `AlfaRecoleccion.RitmoDe` (equipo E) para los objetos por nodo de su ruta. El tiempo es el más lento de los dos (la
  ruta del loto pasa por sus lugares, pero vivos hay uno o dos por zona). Loto negro: ~9 min cada uno (antes «2
  nodos, 2 min» por 3); cristal arcano: 173 nodos; mena de cobre: ~30 s.
- «Junta y vende» elige por oro por hora (precio × los que juntas en una hora), no por el que más vale, y no ofrece lo
  que no llega a 2 nodos suyos por hora. El paso de «Conseguir» dice «Sale poco: de cada 19 nodos de la zona, más o
  menos uno es de los suyos» cuando es raro.

**PL9 — los pesos del optimizador** (`Oficios.lua` `pesoDe`, `OficiosDatos.lua`)
- Lo de un nodo pesa por su % (100 / %, tope 20: el cristal arcano 17, un ópalo grande 20); lo que no tiene fuente en
  los datos, 3 (el cuero y la tela, 1); lo que sale de una caja, 2; lo que fabrica otro oficio con recarga (la
  transmutación de arcanita), 100 (solo si no hay otra receta para ese punto); el Loto negro, 25 (`D.PESO`). `D.PESO`
  ya no puede bajar un peso (antes el ópalo pesaba 5 aunque los datos dijeran 0,8 %).
- **Desde qué habilidad se aprende una receta** (`Of.DesdeReceta`): los datos traen 1 en casi todas y el optimizador
  mandaba a aprender la Hebilla de hierro (150) con Herrería 40. Ahora: la del oficio, 1; la de un libro, lo que pide el
  libro; la de un instructor, por sus colores (2 × amarillo − gris, la regla clásica; nunca después del amarillo).

**PL10 — rangos por misión o sin lugar** (`Oficios.lua`)
- `Of.MisionRango(Dt, linea, tope, ctx)`: solo las de tu lado (la misión o quien la da) y la de quien te queda más
  cerca: Primeros auxilios Artesano → 6624 (Theramore) para la Alianza, 6622 (Sentencia) para la Horda.
- El paso de un rango por misión: tomarla, **hacerla y entregarla** (antes la flecha se quedaba sin destino al tomarla)
  y la nota dice lo que pide («La misión pide: 12 Huevo gigante, 10 Carne de almeja picante, 20 Queso de Alterac.»).
- `Of.MasCercano`: uno con lugar gana a uno sin lugar (otro continente antes que una mazmorra). Alquimia Artesano
  (Alianza) va a Kylanna (7948), con su nombre y su lugar.
- Encantamiento Artesano: quien lo enseña (Annora, 11073) está dentro de Uldaman: la flecha va a la entrada (Tierras
  Inhóspitas, `AlfaDatos.EntradaMazmorra`) y la nota lo dice.

**PL14 — Desuello** (`OficiosJuntar.lua`, `OficiosComprar.lua`)
- Las zonas de bestias salen de `AlfaRecoleccion.ZonasDeNivel` (mira la facción de cada zona): a la Alianza ya no le
  sugiere Claros de Tirisfal ni Bosque de Argénteos.
- La nota de cada paso menciona «Subir Desuello» y bajo el rastreador sale su sugerencia con «Llévame»
  (`Oc.AvisoDesuello` → `AlfaRecoleccion.SubirDesuello`, su API pública; nada editado en Recolección).

**PL13 (parte de armado) — zonas sin lugares** (`OficiosJuntar.lua`): cada parte de Minería/Herboristería usa
`AlfaRecoleccion.ZonaConLugares` (equipo E): nunca «Da la vuelta por los 0 lugares».

**PL16** — lo que Comercio leyó del juego manda sobre los datos en `sumarJuego` (reactivos y colores) también para las
recetas que los datos ya traían (y el equipo E ya lo hace en `AD.Receta`).
**PL17** — «Mi ruta: hacer oro» usa el dinero de cada misión que traen los datos (`Indice.lua`: `money`, `I.Oro`).
**PL19** — `Of.SiguientePaso` da el primer paso que de verdad te falta (el rango si tu tope no llega).
**PL22** — «Primero 65 Rollos…: también dan puntos» solo si a tu habilidad aún dan.
**NAV1 (lo mío)** — con todos los comerciantes en los datos (192 el agua), la meta de comprar lleva solo los 8 más
cercanos de tu lado (`AlfaDatos.MasCercano`, en recta) como candidatos.

## Archivos

`src/Alfa_Rutas/Oficios.lua`, `OficiosCrear.lua`, `OficiosJuntar.lua`, `OficiosDatos.lua`, `OficiosComprar.lua`,
`Hora.lua`, `Conseguir.lua`, `VistaConseguir.lua`, `Indice.lua` (CRLF conservado), `Textos.lua` (inglés al final);
`textos/<loc>/Alfa_1.5.5-planes.json` (7 idiomas; `textos.py generar` corrido: `estado` 0 faltan, `aldia` al día);
`tools/banco/prueba_155_planes.lua` (nueva) y `tools/banco/prueba_139_oficios.lua` (ajustada, ver abajo).

## La prueba

`tools/banco/prueba_155_planes.lua` (`BANCO_FIEL=1`): Cocina 225 (Pesca 100 y 300) con Serviola/Salmón/Langosta y su
pesca; materiales por receta y ningún paso de nota sola (también con todo en bolsas); ETA de Cocina 225 (≥ 30 min) y %
por habilidad; Minería 150/150 y Herboristería 225/225 con el rango abierto (y `SiguientePaso`); receta sabida; «100 de
oro» sin lotos en menos de 15 min y el ritmo por objeto; pesos de arcanita/cristal/sin fuente; Primeros auxilios
Artesano 6624/6622, Cocina Artesano con hacer/entregar, Encantamiento en Uldaman, Alquimia con Kylanna; Desuello sin
zonas de la Horda y con «Subir Desuello»; el dinero de «hacer oro»; «Conseguir» salmones.
- `python -I tools/falla_antes.py prueba_155_planes.lua`: **sí falla con HEAD** (12 de los 13 pasos de revisión).
- Con el arreglo (`dist155-f1`): 15 pasos, 0 errores.

## Escenas viejas (dist155-f1)

0 errores: prueba_155_misiones, prueba_155_datos, prueba_151_oficios, prueba_139_oficios, prueba_140_oficios,
prueba_150_o3c_oficios, prueba_143_oro, prueba_145_oro, prueba_127_rutas, prueba_137_rutas, prueba_142_rutas,
prueba_147_rutas, prueba_148_rutas, prueba_149_rutas, prueba_151_misiones, prueba_138_oficios, prueba_137_oficios,
prueba_141_materiales, prueba_145_opt, prueba_142_economia. Escenas de análisis `analisis_planes_*` (cocina, avance,
oficios A y H, datos, oro): corren sin errores y dicen lo nuevo (Primeros auxilios Artesano A → 6624, Encantamiento →
11073 con la entrada en 1418, Alquimia → 7948; Cocina 225: «≈ 47 min»; loto 3 = 28 min; cristal 5 = 173 nodos).
- **Ajusté a propósito** `prueba_139_oficios.lua` (paso de Herrería con Lobita): buscaba un paso con «75» en el título
  que dijera lo de Lobita (el «Tus materiales para 1–75» del tramo entero, que ya no existe). Ahora busca en el tramo 1
  el paso que lo dice (sale en «Ya tienes lo que lleva: … Lobita tiene 50»). Comentado en la escena.
- `prueba_155_motor` (F2): 1 paso falla, «PL2: un pez tiene lugar» — es del motor de F2 (su guía de prueba arma la meta
  a mano), en curso. `prueba_150_planes`: «el instructor no salió del candidato más cercano» — viene del cambio de F2 en
  `Guias.lua` (candidatos en el motor); el equipo E dice que falla igual sin sus cambios, y yo no toco `Guias.lua`.
- Herramientas: `revisar.py` sin errores; `sin_polestar` 0; `latidos` 0; `globales` 0; `fabrica.py` 0 cambiadas (las 2
  nuevas son de otros equipos; no agregué ajustes); `textos.py estado` 0 faltan.

## Para F2 / el coordinador

- **El % del rastreador (PL4):** en `Rastreador.lua` `Rs.AvanceTexto(done, total)`, después de calcular `pct`:
  `local po = M.Hora and M.Hora.Porcentaje and M.Hora.Porcentaje() if po then pct = po end` (y si se quiere, el texto
  «Cocina 236 de 300 · 78 %» en vez de «14 de 18 pasos»). El tiempo ya llega solo (`H.Estimado`).
- **Hoy (`Alfa_Inicio/Tiempo.lua` ~101):** saca «minutos por misión» de `AlfaRuta.Estimado() / pasos que quedan × 3`;
  con una guía de oficio activa eso no son misiones: saltarlo si `AlfaRuta.PorcentajeOficio()` no es nil.
- **Biblioteca (`B.TiempoDe`):** usa `g.stepCount`, que nadie llena: no enseña tiempo para ninguna guía.
  `H.EstimadoPasos(n, id)` ya acepta el id de una guía de oficio armada.
- **Metas de oficio:** material `{ t = "collect"|"buy", material = true }`; receta `{ t = "buy", spell, receta = true }`
  + `{ t = "learn", spell, item, skillLine }` (lo que ya convierte `Guias.lua` en «aprender»); la de instructor
  `{ t = "learn", spell, skillLine, npc, candidates }`.
- **PL18 (Conseguir en cadena):** «Juntar 40 menas» → «Fundir 40 barras» pide las 40 menas a la vez aunque ya fundiste
  la mitad. Es de `Planes.lua` (meta «objeto»): propuesta, que la meta acepte `equivale = { [barra] = 1 }` (lo fundido
  cuenta como mena) y `Cs.Metas` la llene desde la receta. No lo toqué.
- **Datos (equipo E / `datos.py`):** la habilidad para aprender una receta de instructor existe en `instructores()`
  (`reqskillvalue`, 2.º valor) pero no se exporta; con ella `Of.DesdeReceta` dejaría la regla de colores. Y cuántos da
  un nodo (mincount/maxcount) para el «por nodo».

## Lo que no se pudo (y por qué)

- **El % por habilidad en el rastreador:** `Rastreador.lua` es de F2 (arriba, el cambio de una línea).
- **PL20** (Asistente «llegaste a tu tope» para Cocina/Primeros auxilios; Ficha sin «lo que sigue» con el oficio
  topado): `Asistente.lua` y `Alfa_Inicio/Ficha.lua` no son de mi lista. `Of.SiguientePaso` ya da el rango que falta.
- **PL21 (guía de Pesca):** una guía entera es otra tarea; mientras, los peces dicen dónde, con cuánta Pesca y la
  subasta.
- **El lugar del pez en el banco:** `DondePescar` da el banco de peces de la zona solo si el juego nombra el área igual
  que su mapa (`AD.MapaDeArea`); en el banco no hay nombres de áreas y la meta queda sin lugar (en el juego debería
  tenerlo). La Serviola (también la sueltan los tiburones) sigue con la fuente de botín para el motor.
- **Los tiempos son una estimación** con constantes (4 s por receta, 15-20 s por lance, 3 min por comerciante…):
  Herrería 1-300 juntando todo tú sale «≈ 51 h» (con precios de la subasta, mucho menos).
- **PL13 completo** (la vuelta que se repite dentro del paso con `AlfaRecoleccion.Llevar(clave, { deGuia = true })`):
  la guía sigue con sus 12 lugares; ahora nunca en una zona sin lugares. Llevarlo dentro del paso pide al motor.

## Para revisar en el juego

1. Guía «Cocina 1-300» con Cocina 225: el paso de materiales pide solo lo de la receta que sigue (Serviola), dice
   «se pesca en … (pide Pesca N)» y el rastreador da un tiempo de decenas de minutos, no «≈ 3 min».
2. Con todo en bolsas para una receta: no sale su paso de materiales y la receta dice «Ya tienes lo que lleva».
3. Compra y usa la receta de Salmón: la guía se rehace y el paso ya no pide comprarla.
4. Minería 150/150 sin Experto: el paso vivo es «Rango Experto» con la flecha al instructor.
5. Primeros auxilios 225 con la Alianza: la flecha a Theramore (6624); Encantamiento 225: a la entrada de Uldaman.
6. «Quiero 100 de oro» con Herboristería 300: el loto negro, si sale, dice un tiempo largo (no 2 min); «Conseguir» un
   pez dice dónde se pesca y «¿Dónde?» lleva al banco de peces.

## CHANGELOG

- ES: Las guías de oficio piden los materiales receta por receta (lo de la que sigue, con lo que ya tienes descontado), y ningún paso se queda atorado con una nota.
- EN: Profession guides ask for materials recipe by recipe (what the next one needs, minus what you already have), and no step gets stuck on a note.
- ES: Los peces de Cocina dicen dónde se pescan y con cuánta Pesca; si no te alcanza, te lo dicen y te ofrecen la subasta.
- EN: Cooking fish now say where they're fished and how much Fishing they need; if yours isn't enough, you're told and offered the auction house.
- ES: El tiempo y el porcentaje de una guía de oficio salen de lo que te falta de verdad (habilidad, recetas y materiales), no de los pasos.
- EN: A profession guide's time and percentage come from what you really have left (skill, recipes and materials), not from step counts.
- ES: Minería, Herboristería y Desuello ya no dan por aprendido un rango con tu tope lleno: te llevan al instructor.
- EN: Mining, Herbalism and Skinning no longer mark a rank as learned when you're capped: they take you to the trainer.
- ES: Una receta que ya sabes no vuelve a pedirte comprarla, y la guía se rehace en cuanto aprendes la que pedía.
- EN: A recipe you already know no longer asks you to buy it, and the guide refreshes as soon as you learn the one it wanted.
- ES: «Quiero 100 de oro» y «Un plan para conseguir…» miden lo raro como raro: nada de «3 lotos negros en 2 minutos».
- EN: "I want 100 gold" and "A plan to get…" treat rare things as rare: no more "3 Black Lotus in 2 minutes".
- ES: Las guías de oficio ya no eligen recetas imposibles de subir: ni materiales de una transmutación diaria, ni recetas que tu instructor aún no enseña.
- EN: Profession guides no longer pick impossible recipes: no daily-transmute materials, no recipes your trainer won't teach yet.
- ES: Primeros auxilios Artesano de la Alianza va a Theramore; la misión de Cocina Artesano te guía a hacerla y entregarla; Encantamiento Artesano te lleva a la entrada de Uldaman.
- EN: Alliance Artisan First Aid goes to Theramore; the Artisan Cooking quest guides you to do it and turn it in; Artisan Enchanting takes you to the Uldaman entrance.
- ES: La guía de Desuello sugiere zonas de tu facción y te ofrece «Subir Desuello» para ir por los cotos.
- EN: The Skinning guide suggests zones for your faction and offers «Level Skinning» to tour the hunting grounds.
- ES: «Mi ruta: hacer oro» cuenta el dinero real que da cada misión.
- EN: "My route: make gold" counts the real money each quest gives.
