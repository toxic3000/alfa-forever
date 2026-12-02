# 1.5.5 — Análisis: ¿qué tan precisos son los planes de Alfa?

Investigación pedida por el coordinador tras las capturas de Toxic («los planes no son del todo precisos»:
Alianza, nivel 35, Cocina 225/225, guía «Cocina 1-300»). **Solo análisis**: no toqué `src/`, `motor/` ni `tools/`
(salvo escenas nuevas de medición). Todo lo de aquí está medido en el banco o leído en el código, con archivo y línea.

## Cómo se midió

- Build propio con el árbol de trabajo del 01/12 (incluye lo que llevaban los equipos de la 1.5.5, entre ellos el
  arreglo del rango de Cocina del equipo D): `ALFA_DIST=dist-analisis-planes python -I tools/build.py`.
- Escenas nuevas (solo miden e imprimen líneas `AP ...`; no son pruebas, todas con `-- banco: BANCO_FIEL=1`, mapas reales
  de `tools/mapas.json`):
  - `tools/banco/analisis_planes_cocina.lua` — arma, abre y evalúa la guía de un oficio como la vería el jugador
    (pasos, metas, estados, la flecha, la línea del rastreador). Variables: `AP_LINEA` (185), `AP_RANK`, `AP_TOPE`,
    `AP_NIVEL`, `AP_MAPA`/`AP_X`/`AP_Y` (de fábrica: Casco Antiguo de Ventormenta).
  - `tools/banco/analisis_planes_avance.lua` — Cocina de 225 a 300: qué pasa con el paso vivo mientras cocinas.
  - `tools/banco/analisis_planes_oficios.lua` — las 11 guías, por facción (`AP_FAC=A|H`): rangos y si cada meta de
    material tiene lugar para la flecha.
  - `tools/banco/analisis_planes_datos.lua` — instructores, misiones de rango y pesos del optimizador.
  - `tools/banco/analisis_planes_oro.lua` — «Quiero 100 de oro» y «Un plan para conseguir…» con precios de ejemplo.
- Corre: `ALFA_DIST=dist-analisis-planes python -I tools/escena.py analisis_planes_cocina.lua` (y las demás).

## Lo que vio Toxic, explicado

Reproducido en el banco con los mismos números (`analisis_planes_avance.lua`, Cocina con tope 300 y nada en bolsas):

| En la captura | Qué es en realidad | Causa |
|---|---|---|
| «Rango Artesano» con palomita y el tope en 225 | Comparaba la habilidad (225) con el número de rango (4) | `MotorPasos.lua` ~497. **Ya lo arregló D** para Cocina; sigue pasando en Minería, Herboristería y Desuello por otro camino (hallazgo 5). |
| «14 de 18 pasos · 77 % · ≈ 3 min más» | Banco: `14 de 18 pasos · 77 % · ≈ 3 min más` | 4 pasos que faltan × tu ritmo medio por paso (~40 s, medido en la guía de nivel) (hallazgo 4). |
| «Junta 41 de Serviola moteada cruda · 584 yd al sureste · 1 min 23 s» | Los 584 yd **no son de la serviola**: son de la flecha, que apunta al **agua** (banco: 582 yd, dn −235, dw −533 = sureste; 582/7 yd/s = 1 min 23 s), a un comerciante en el Bosque de Elwynn (PNJ 152) | La meta de la serviola no tiene lugar; la flecha salta a la siguiente meta con lugar y el rastreador escribe su distancia debajo de la primera meta (hallazgos 2 y 11). |
| La flecha dice «Compra 5 de Agua de manantial refrescante» | Es la 4.ª meta del mismo paso «Tus materiales para 225–300» (el Estofado de langosta lleva agua) | `MotorFlecha.lua` 25-38 (`G.Destino`) |
| Ese comerciante está a 582 yd | Hay uno a **50 yd** en Casco Antiguo (PNJ 1328) | La lista de vendedores del paquete se recorta a 15 (hallazgo 6). |

## Resumen por impacto

| # | Hallazgo | Impacto | Equipo |
|---|---|---|---|
| 1 | «Tus materiales» bloquea, se reabre al cocinar y se atora como nota | Alto: la guía regresa o se queda en el paso de materiales mientras subes | D |
| 2 | Las metas de juntar no tienen lugar: la flecha va a otra meta | Alto: 56/106 (Alianza) y 57/106 (Horda) metas de material sin flecha | D |
| 3 | Los peces: nadie usa los datos de pesca | Alto: Cocina 225-300 pide peces de zona alta sin decir «pesca», ni dónde, ni tu Pesca | D |
| 4 | El tiempo y el % de las guías de oficio | Alto: «≈ 3 min» para 75 puntos de Cocina | D |
| 5 | Rangos de recolección dados por aprendidos con el tope lleno | Alto: el mismo síntoma de la captura, en 3 oficios | D (su arreglo no lo cubre) |
| 6 | «El más cercano» entre solo 15 comerciantes | Medio-alto: 211 objetos (agua, pico, fundente, frascos, hilo) | datos.py (coordinador/A) o D |
| 7 | La receta comprada reabre su paso | Medio-alto: la flecha vuelve al vendedor mientras fabricas | D |
| 8 | Tiempos de «Conseguir» y «100 de oro» para lo raro | Medio-alto: «3 lotos negros, 2 min» sale primero | D (+A) |
| 9 | Pesos del optimizador irreales | Medio: Herrería pide 35 barras de arcanita | D |
| 10 | Rangos por misión o sin lugar | Medio: la Alianza va a la misión de la Horda (Primeros auxilios) | D |
| 11-22 | Coherencia, conteos, vueltas, textos (detalle abajo) | Medio-bajo | D, A |

---

## Detalle

### 1. El paso «Tus materiales para 225–300» bloquea, se reabre y se atora (ALTO, D)

**Lo que ve el jugador** (medido, `analisis_planes_avance.lua`):
- Con nada en bolsas: paso vivo 15 «Tus materiales», meta «Junta 41 de Serviola». Para pasar al 16 («Haz Serviola hasta
  266») hay que tener **todo el tramo a la vez en bolsas**: 41 serviolas + 30 salmones + 5 langostas + 5 aguas.
- Con todo en bolsas: pasa al 16. **Cocinas una serviola** (40 en bolsas, habilidad 226): **el paso vivo vuelve al 15**
  («Junta 41 de Serviola»), el % baja de 83 % a 77 %.
- A 236 la guía se rehace (cada +10 puntos) y, como ya tienes lo que falta, el paso 15 queda solo con la nota «Nada que
  comprar ni juntar: sigue al siguiente paso.»: una nota sola **nunca se cierra**, así que la guía se queda en el paso 15
  hasta 300 (a 270 seguía ahí, con el 16 ya hecho).

**Causa:**
- `OficiosCrear.lua:587` y `:613`: la meta pide `lleno` (lo del tramo entero, desde 225) menos lo de tus otros personajes,
  no lo que te falta desde tu habilidad. El comentario de `:611-612` («el motor le quita lo que ya usaste mientras
  subes») es del motor viejo: `MotorPasos.lua` no tiene nada así.
- `MotorPasos.lua:511-515`: «juntar»/«comprar» está hecho solo mientras `tengo >= n` en ese instante; nada lo guarda.
- `OficiosCrear.lua:634` + `MotorPasos.lua:581`: un paso cuya única meta es una nota cuenta la nota como requerida
  (`hayNoNota = false`) y nunca la da por hecha.

**Arreglo propuesto** (riesgo bajo-medio; prueba: el rebote 225→226 y la nota sola):
1. En `materiales()`: si no falta nada, no armar el paso (o poner la nota en la primera receta del tramo).
2. La meta pide `necesita` (desde tu habilidad, ya descuenta lo que tienes) en vez de `lleno`; la guía ya se rehace cada
   10 puntos.
3. Que el paso de materiales, una vez cumplido, quede cumplido (como `Planes.lua` `Pl.Actual`, que «marca» las metas ya
   cumplidas: `P.Lograr` al cumplirse por primera vez), o marcar sus metas `opcional` y que el paso no bloquee.

### 2. Las metas de «juntar» no tienen lugar: la flecha salta a otra meta (ALTO, D)

**Lo que ve el jugador:** el rastreador dice «Junta 41 de Serviola» y la flecha va al agua (la captura). La nota del paso
promete «se junta: la flecha te lleva» (`OficiosCrear.lua:569`) y no es cierto.

**Medido** (`analisis_planes_oficios.lua`): de 106 metas de material de las 11 guías, **56 (Alianza) y 57 (Horda) no
tienen lugar**; las que sí, casi siempre son de comprar. En Herrería, Ingeniería, Encantamiento, Peletería y Cocina
la mayoría de las de juntar no tienen lugar (Cocina: ninguna).

**Causa:** el motor busca dónde sale un objeto con `AD.Fuentes` (`MotorPasos.lua:794-795`, `deObjeto`), que **solo trae
los objetos que piden o entregan misiones** (`tools/datos.py:1636`: `if i in de_mision`). El catálogo completo con
botín, objetos del mundo, vendedores y pesca es `AD.FuentesDe` (Alfa_Datos_Objetos). Lo mismo en `Guias.lua:405`
(`G.PasosObjeto`, el «Guíame» de Conseguir: «No hay un camino que Alfa pueda guiar» para la serviola, el torio, la
arcanita…) y en `AD.MejorFuente` (`DatosPropios.lua:1331`). Además `deObjeto` toma el PNJ más cercano **sin mirar su %**
(un 0,1 % cercano le gana a un 70 % lejano; el «Guíame» de la Enciclopedia ya lo corrigió en la 1.5.1).

Y `G.Destino` (`MotorFlecha.lua:25-38`): si la meta de ahora no tiene lugar, la flecha va a «otra meta abierta con lugar»
sin que el rastreador lo diga (hallazgo 11).

**Arreglo propuesto** (riesgo medio: el motor lo usan todas las guías; `FuentesDe` pide el catálogo cargado, que la guía
de oficio ya carga; nunca en combate):
- `deObjeto`: si `AD.Fuentes` no trae el objeto, usar `AD.FuentesDe` (pnj/obj con %, vendedores, pesca); elegir por
  camino + lo que tarda en caer (como `E.Lk.BestSource` de la 1.5.1), sin drops < 2 % si hay algo mejor.
- `G.PasosObjeto` y `AD.MejorFuente`: lo mismo.
- La nota solo dice «la flecha te lleva» si la meta tiene lugar.

### 3. Los peces: los datos de pesca existen y nadie los usa (ALTO, D)

**Lo que ve el jugador:** Cocina 225-300 pide 41 Serviolas, 30 Salmones escama de sol y 5 Langostas pinza oscura.
Salmón y Langosta **solo se pescan** (medido: sin PNJ, sin objeto, sin vendedor; pesca en áreas que piden Pesca 205-330).
La guía dice «en la subasta o de botín»; «Un plan para conseguir» dice «Sale de botín o en la subasta» y «Si se fabrica,
Alfa aún no sabe qué lleva…» (es un pez crudo); el «Guíame» no encuentra nada. La guía no mira tu habilidad de Pesca:
si no llegas a la que pide el área, no los puedes pescar. Hay **62 objetos que solo se pescan** en el paquete.

**Causa:** el paquete ya trae `AD.FuentesDe(item).pesca = { {area, pct} }` y `AD.Pesca(area)` (lo que se pesca y la
Pesca que pide), pero solo los lee la Enciclopedia (`Alfa_Enciclopedia/Datos.lua:172`). `OficiosCrear.lua` `origen()`
(546-571), `Conseguir.lua` `Cs.Como` (343-354) y el motor no. El optimizador (`Oficios.lua:312-342`, `pesoDe`) pesa un
pez 1 (como cualquier material base): **de 91 a 300 todas las recetas elegidas son de pescado** (y de 46 a 75 también),
aunque no tengas Pesca. La Pesca (356) no tiene guía (`OficiosDatos.lua` `D.OFICIOS`).

**Arreglo propuesto** (riesgo bajo-medio):
- `origen()`: «se pesca en Tanaris, Feralas… (Pesca 205+)» con el nombre del área del juego (`C_Map.GetAreaInfo`) y la
  Pesca del área (si el área da 0, la de su zona).
- `pesoDe`: un objeto que solo se pesca pesa según tu Pesca (`N.Cliente.RangoOficio(356)`): sin la Pesca que pide,
  `PESO_ELITE` (no se elige); con ella, ~2 (pescar es lento).
- `Cs.Como`: un tipo «pescar» con la zona y «Llévame» (el módulo de Pesca ya sabe llevarte a pescar).
- Meta de juntar de un pez: lugar = la zona de pesca más cercana con tu nivel de Pesca.

### 4. El tiempo y el % de las guías de oficio (ALTO, D)

**Lo que ve el jugador:** «≈ 3 min más» para 75 puntos de Cocina con 76 peces por juntar. En la Biblioteca y en Hoy, lo
mismo (`Biblioteca.lua:285`, `Contrato.lua:168` → `AlfaRuta.Estimado`). Desuello 1-300: «≈ 7 min»; Minería: «≈ 10 min».

**Causa:** `Hora.lua:336-345`: minutos = pasos que faltan × `ritmo.prom` (segundos por paso). El ritmo es **uno por
personaje para todas las guías** y se mide en la guía de nivel (pasos de 30-60 s). En una guía de oficio un paso es
«junta 41 peces» o «haz 41 recetas». El % (`Rastreador.lua:2135-2146`) también es por pasos.
Además el ritmo se ensucia: los pasos de más de 15 min no cuentan (`Hora.lua:27`, sesgo hacia abajo en la guía de nivel)
y el rebote del paso de materiales (hallazgo 1) mete muestras de segundos.

**Arreglo propuesto** (riesgo bajo):
- Guías con `oficio` (`g.oficio`, lo pone `Oficios.lua` `aGuia`): el % por tu habilidad (`rank/300`) y **sin «≈»**
  mientras no haya un ritmo de ese oficio. Ritmo propio: segundos por punto de habilidad (de `SKILL_LINES_CHANGED`
  con la guía activa, huecos de más de 15 min fuera), y para materiales que faltan, el tiempo de juntarlos (hallazgo 8).
- `Hora`: un ritmo por categoría (`nivel` / `oficio` / otras), para que una no ensucie a la otra.

### 5. Rangos de Minería, Herboristería y Desuello dados por aprendidos con el tope lleno (ALTO, D)

**Lo que ve el jugador** (medido con el árbol actual, que ya trae el arreglo de D): Minería 150/150 → «Rango Experto»
**hecho** y el paso vivo es «Depósito de hierro hasta 155» (imposible: estás topado). Minería 225/225 → «Rango Artesano»
hecho, vivo «Filón de indurio hasta 230». Igual en Herboristería (150/150: «Experto» hecho) y Desuello (150/150).
Es el mismo síntoma de la captura de Toxic. Las notas de D dicen «La guía de oficio ya no da por aprendido un rango que no
tienes»: en las de fabricación es cierto; en las de recolección no.

**Causa:** `Oficios.lua:597-603` (`aGuia`) le pone a cada paso sin `when` el «hasta N» del paso que sigue. En las guías de
recolección el rango se mete **antes de la parte que empieza en su `desde`** (`OficiosJuntar.lua:223-224` y `:312`), y esa
parte termina en el tope viejo (125→150, 200→225, 150→200 en Desuello…). Así el paso del rango hereda `hastaOficio = 150`
o `225` y `MotorPasos.lua:546-551` lo da por hecho **antes** de mirar el rango (`:552-563`, lo nuevo de D).

**Arreglo propuesto** (riesgo bajo): en `estadoPaso`, si el paso tiene meta de rango (`rangoMeta`), decide el rango y no
el `hastaOficio`; o en `aGuia` no heredar `hastaOficio` a pasos de rango. Agregar a `prueba_155_misiones` Minería
150/150 y 225/225 (falla hoy).

### 6. «El comerciante más cercano» se elige entre solo 15 (MEDIO-ALTO, datos.py → coordinador/A, o D)

**Lo que ve el jugador:** la flecha te manda a 582 yd (Elwynn) por agua habiendo un vendedor a 50 yd (medido).

**Causa:** `tools/datos.py:820`: `sorted(f["vende"])[:FUENTES_TOPE]` (15) guarda **los 15 comerciantes de id más bajo**,
no los más cercanos. Medido en el paquete: **211 objetos** tienen más de 15 vendedores (agua 192, pico de minero 110,
fundente débil 110, frasco vacío 108, hilo basto 102, frasco de plomo 96, fundente fuerte 94…), todos materiales de
oficio. Lo usan `Oficios.lua:271-275` (`vendedores`: prefiere `FuentesDe`), la herramienta del paso «Aprende…», los
reactivos de cada tramo y `Conseguir.lua` `t.vende`.

**Arreglo propuesto** (riesgo bajo): en `datos.py`, no recortar `vende` (son ids chicos; o tope 250) y correr
`legal.py --huellas`; o, sin tocar el paquete, un índice al revés armado una vez del tipo `vende` (completo por
comerciante), `AD.VendedoresDe(item)`, como `indiceInstructores`. `tools/datos.py` lo tocó A en esta versión: coordinar.

### 7. La receta comprada reabre su paso (MEDIO-ALTO, D)

**Lo que ve el jugador** (medido a 270, receta de salmón ya aprendida): el paso vivo «Haz Salmón hasta 295» tiene como meta
de ahora «Compra la receta» y **la flecha vuelve al vendedor de Gadgetzan** mientras cocinas.

**Causa:** la meta de comprar la receta (`OficiosCrear.lua:681`) es «comprar» y se cumple solo con el objeto en bolsas
(`MotorPasos.lua:511-515`); al usarla, desaparece. «Aprende X con su receta» es `t = "learn"`, que `Guias.lua` convierte en
nota (`:186-190`): nunca se cierra y, arreglando lo anterior, sería la nueva «meta de ahora».

**Arreglo propuesto** (riesgo medio): la meta de comprar una receta lleva su `hechizo` y queda hecha si ya la sabes
(`N.Cliente.ConoceHechizo`, que ya mira `C_TradeSkillUI`; de respaldo, el `sabe` del catálogo de Comercio); «learn» pasa a
una meta real «aprender» con la misma regla.

### 8. Tiempos de «Un plan para conseguir…» y «Quiero 100 de oro» para lo raro (MEDIO-ALTO, D + A)

**Medido** (`analisis_planes_oro.lua`, Herboristería y Minería 300, precios de ejemplo):
- «Quiero 100 de oro»: **1.º lugar «Junta y vende 3 × Loto negro: unos 2 nodos, 2 min»** (3 420 g/h). 3.º «264 Veraplata:
  132 nodos, 2 h 12 min».
- «Conseguir 20 Lotos negros: unos 10 nodos (≈ 10 min)»; «5 Cristales arcanos: unos 3 nodos (≈ 3 min)» (salen de un
  5,8 % de las vetas ricas de torio: ~86 vetas).

**Causa:** `Conseguir.lua:745` y `:1203-1205`: nodos = cuántos / objetos por nodo (2 de fábrica, o tu promedio de
**todo** lo que juntas), tiempo = nodos × segundos por nodo de **cualquier** nodo. Supone que cada nodo que encuentras es
de ese recurso y que da 2. `LoQueJuntas` (Llevar.lua) incluye lo más raro.

**Arreglo propuesto** (riesgo bajo-medio): por recurso: objetos por nodo = % del objeto en ese nodo (`FuentesDe(item).obj`)
× cantidad; nodos de ese tipo por hora = lo menor entre tu ritmo × la parte de ese tipo en la zona y lugares × 3600 /
reaparición (`R.Reaparece`). «Junta y vende» sin lo que no llega a N nodos por hora. Arcanita: decir su recarga
(`Receta.recarga`).

### 9. Pesos del optimizador irreales (MEDIO, D)

**Medido:** Herrería 225-300 pide **35 Barras de arcanita** (Llave esqueleto de arcanita) y **28 Ópalos grandes**; la nota
dice de la arcanita «en la subasta o de botín» (se transmuta, con recarga). Peletería pide 94 de un cuero sin fuente en
los datos.

**Causa:** `Oficios.lua:312-342` (`pesoDe`): lo que sale de un objeto del mundo pesa 1 **sin mirar su %**
(`:330-331`; el Cristal arcano, 5,8 %, pesa 1 → la arcanita, 2); lo que no tiene ninguna fuente en los datos también pesa 1
(`:313`, cueros y polvos de encantamiento); una receta de otro oficio con recarga (transmutación) se cuenta como si se
pudiera hacer sin límite. `OficiosCrear.lua:328`: el modo es «todo con precio o todo por peso».

**Arreglo propuesto** (riesgo medio: cambia recetas elegidas; correr `prueba_150_o3c_oficios`, `139/140_oficios`): objeto
del mundo con % como el botín (`min(PESO_RARO_TOPE, 10/pct)`); sin fuente, 3; con recarga, `PESO_ELITE`; si hay precio de
subasta de un material, usarlo aunque falten otros (modo mixto).

### 10. Rangos que se aprenden por misión o sin lugar (MEDIO, D)

Medido en `analisis_planes_oficios.lua` / `_datos.lua`, las 11 guías × 4 rangos × 2 facciones:
- **Primeros auxilios Artesano**: las dos facciones van a la misión 6622 (Doctor Gregory Victor, PNJ 12920, en Hammerfall,
  Tierras Altas de Arathi: **pueblo de la Horda**). La de la Alianza es la 6624 (Doctor Gustaf VanHowzen, 12939, Theramore).
  Causa: `Oficios.lua:375-390` (`Of.MisionRango`, nuevo de D) elige la de id menor sin mirar el lado de quien la da.
- **Cocina Artesano**: la flecha va a Dirge (bien), pero el paso solo tiene «tomar la misión»; después no hay metas de
  hacerla ni de entregarla: pide 12 Huevos gigantes, 10 Carne de almeja picante (sin fuentes en los datos: sale de
  almejas) y 20 Queso de Alterac. Al tomarla, la flecha se queda sin destino.
- **Encantamiento Artesano** (las dos facciones): instructor 5038, **sin ningún lugar** en los datos; el otro (11073,
  Annora) está dentro de Uldaman. La nota dice «la flecha te lleva al más cercano…» (`Oficios.lua:528`) y no hay flecha.
  Causa: `Of.MasCercano` (`:244-268`) cae en «el primero» aunque no tenga lugar.
- Alquimia Artesano (Alianza): la meta lleva el PNJ 5032 (sin lugar) con el lugar de Kylanna (7948, Feralas): el nombre
  y el lugar no son del mismo instructor.

Arreglo (riesgo bajo): `MisionRango` prefiere la de quien es de tu lado (`AD.Info(npc).lado`) o neutral y la más cercana,
y agrega «hacer» + «entregar» de esa misión; `MasCercano` prefiere uno con lugar (otro continente antes que ninguno); un
instructor dentro de una mazmorra → la entrada (`AD.EntradaMazmorra`) y una nota que lo diga.

Lo demás de los rangos está bien (ver «Lo que está bien»).

### 11. El rastreador junta la meta de ahora con la distancia de otra (MEDIO, D)

`Rastreador.lua:2705-2726`: escribe `abiertas[1]` y debajo `textoFlecha()` (`:1274`), que mide a `N.Viaje.DestinoActual()`,
sea de esta meta, de otra meta del paso (hallazgo 2), de «Mis planes», de «Subir Minería» o puesta a mano. Nunca dice a
qué. Arreglo: si el destino no es el de la meta que se muestra, escribir su etiqueta («Agua: 582 yd al sureste») o
mostrar como meta de ahora la que lleva la flecha. (`MetasMapa.lua` de D ayuda en el mapa, no en el rastreador.)

### 12. El motor cuenta solo bolsas; la nota, bolsas y banco (MEDIO, D)

Medido: 41 serviolas en el banco → la meta dice «Junta 41» (0/41) y no avanza. `MotorPasos.lua:345-347` llama
`CuantosObjetos(item)` sin banco; `Oficios.lua:107-120` (`Of.Aqui`) cuenta bolsas + banco. El correo no lo vi contado en ninguno de los dos. Arreglo: que la
meta diga «sácalo del banco» (o cuente el banco con una meta «traer», como Conseguir) en vez de pedir juntarlo otra vez.

### 13. La vuelta de las guías de recolección (MEDIO, D + A)

- Una sola pasada: cada «Ve a Filón de cobre» se logra para siempre al llegar (`MotorFlecha.lua:181`); tras los 12
  lugares, si te faltan puntos, el paso queda sin flecha.
- Empieza en el lugar con más nodos, no en el más cercano (`OficiosJuntar.lua:103`): desde Ventormenta, la 1.ª parada de
  cobre estaba a 1 550 yd, en la orilla oeste de Elwynn.
- Zona elegida por los datos de Alfa sin lugares en la base de Recolección: «Da la vuelta por los **0 lugares**»
  (Minería 230-275 a nivel 35, Marjal Revolcafango, 16 puntos) y sin flecha.
- «Dan puntos aquí» (`:240`) lista todos los nodos que dan puntos, no los de la zona (Indurio, Torio de Hakkari).

Arreglo: usar `AlfaRecoleccion.Subir`/`Ruta.Crear` (la vuelta que se repite, desde lo más cercano) dentro del paso; si la
zona no tiene lugares, la siguiente.

### 14. Desuello en la guía: solo texto (MEDIO, D + A)

La guía de Desuello no tiene flecha ni cotos (solo «Sube Desuello a 50») y sus zonas no miran facción
(`OficiosJuntar.lua:258`): a la Alianza le sugiere Claros de Tirisfal y Bosque de Argénteos. «Subir Desuello» de la
1.5.2 (`Alfa_Recoleccion/Desuello.lua`) ya hace cotos, facción y vuelta: el paso debería usarlo.

### 15. «Sube Cocina a 4» (BAJO-MEDIO, D)

`MotorPasos.lua:1108`: el texto de la meta de rango usa el número de rango como si fuera habilidad («Sube Cocina a 4»,
«a 2», «a 1»). Medido en la vista de los pasos 1, 5 y 14. La misma confusión de unidades del arreglo de D, en el texto.
Arreglo: «Aprende Cocina Artesano» / «Tu tope de Cocina sube a 300».

### 16-22. Otros (BAJO-MEDIO)

16. **Lo que leyó Alfa del juego no manda** (`OficiosCrear.lua:267-268`): si Forever cambió colores o reactivos de una
    receta y Comercio ya los leyó, gana VMaNGOS. Al revés: el juego primero. (D)
17. **«Mi ruta: hacer oro» calcula el dinero con la XP** (`Indice.lua:278-287`, «el juego no publica el dinero»), pero los
    datos ya traen el dinero de cada misión (`Datos.lua:244`, `money`); la entrada del índice (`Indice.lua:180-186`) no
    lo copia. (D)
18. **Conseguir en cadena** («Juntar 40 menas» → «Fundir 40 barras»): si fundes a medias, la meta de menas no se cumple
    (pide 40 menas en bolsas a la vez) y terminas juntando de más. Contar lo ya fundido. (D)
19. **`Of.SiguientePaso`** (`Oficios.lua:704-713`) devuelve siempre «Aprende X» (el paso 1 no tiene `when`). Nadie lo
    usa hoy: quitarlo o arreglarlo antes de usarlo. (D)
20. **Asistente**: «Llegaste a tu tope: toca ir con el instructor» (`Asistente.lua:106`) también para Cocina y Primeros
    auxilios, que suben con libro o misión. **Ficha** (`Alfa_Inicio/Ficha.lua` «Lo que sigue»): con el oficio topado no
    dice nada (es justo cuando hay que ir a aprender el rango). (D / Inicio)
21. **No hay guía de Pesca** y Cocina depende de ella. (D)
22. **«Primero 65 Rollos… también dan puntos»** (`OficiosCrear.lua:712`): a esa habilidad el rollo ya es gris. Decirlo
    solo si da puntos. (D)

## Lo que está bien (revisado)

- La probabilidad por color (`OficiosCrear.lua` `prob`: naranja 1; amarillo y verde `(gris − x)/(gris − amarillo)`) es la
  regla clásica; «más o menos 41 veces» para la serviola de 225 a 266 sale bien.
- Lo que rinde cada receta (`rinde`) se aplica en los intermedios y en Conseguir.
- Rangos: habilidad y nivel (50/10, 125/20, 200/35) correctos; instructores de Herrería, Peletería, Ingeniería,
  Sastrería y Alquimia por facción, correctos; libros de Cocina Experto (Shandrina / Wulan) y Primeros auxilios Experto
  (Deneb Walker / Balai Lok'Wein), correctos.
- El arreglo de D funciona en las guías de fabricación: Cocina 225/225 → «Rango Artesano» abierto y la flecha a Dirge
  Quikcleave (Gadgetzan); con tope 300, hecho.
- Conseguir sí cuenta bolsas, banco y otros personajes (con «Sacar de lo guardado»).

## Para los equipos

- **D** (src/Alfa_Rutas): 1, 2, 3, 4, 5 (su arreglo no cubre recolección), 7, 9, 10, 11, 12, 15-22 y su parte de 8, 13, 14.
- **A** (Recolección): ritmo por recurso para 8 (`Ll.Ritmo`, `LoQueJuntas`), y que la guía use «Subir…» (13, 14).
- **Coordinador / A**: 6 (`tools/datos.py` lo tocó A en esta versión; después, `legal.py --huellas`).
- **B, C**: nada de esto es de su área.
- Ninguno de estos hallazgos aparece en las notas de la 1.5.5 salvo el rango de Cocina (D, ya arreglado).

## Para revisar en el juego (después de arreglar)

1. Cocina 225 con todo en bolsas: cocina una serviola; la guía no debe volver a «Tus materiales».
2. Minería 150/150 sin Experto: el paso vivo debe ser «Rango Experto» con la flecha al instructor.
3. «Junta 41 de Serviola»: la flecha y el rastreador dicen lo mismo, y la nota dice dónde se pesca y con cuánta Pesca.
4. «Compra 5 de agua» en Ventormenta: el vendedor de al lado, no uno de Elwynn.
5. Primeros auxilios 225 con un personaje de la Alianza: la flecha a Theramore.
