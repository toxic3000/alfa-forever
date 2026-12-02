# 1.5.5, equipo E: la capa de datos (lo que usan todos)

Encargo de la segunda ronda: NAV1/PL6, NAV8, PL3, PL16-22 y la parte A de PL13 y PL8
(`docs/notas-1.5.5/analisis-navegacion.md` y `analisis-planes.md`). Todo en la capa de datos y en
Recolección; **no toqué `src/Alfa_Rutas`, `motor/Alfa/Viaje`, `src/Alfa_Inicio` ni Senderos**. Lo
que esos equipos tienen que cambiar para aprovecharlo va al final («Para el coordinador»).

## Qué se hizo

**1. Todos los comerciantes (NAV1 / PL6)** — `tools/datos.py`, `src/Alfa_Datos_Objetos/Fuentes.lua` (generado)
- `fuentes` ya no recorta `vende` a los 15 de id más bajo: van **todos** (agua 159: 192; pico de minero,
  hilo basto, viales, fundente... 211 objetos que estaban recortados). `AlfaDatos.FuentesDe(item).vende`
  es la lista entera; Oficios, Conseguir, Enciclopedia, Comercio y `Rutas/Datos.lua` la reciben sin tocar nada.
- Las áreas de pesca de cada objeto (`fuentes.pesca`) tampoco se recortan (el pez más común sale en 143 áreas;
  la más cercana con tu Pesca puede no estar entre las 15 de más %).
- Lo que sueltan los PNJ, cofres y contenedores sigue con su tope (los 15 más probables).
- Tamaños: `Fuentes.lua` 1 058 674 → 1 097 855 B (+39 KB, +3,7 %); `Mazmorras.lua` 76 129 → 77 961 B
  (+1,8 KB, la zona de cada área de pesca). Ningún otro archivo del paquete cambió. Carga del catálogo en el
  banco: ~10-13 ms, igual que antes; `prueba_150_carga_entrada` pasa (el catálogo sigue a pedido).
- `python -I tools/datos.py` y `python -I tools/legal.py --huellas` corridos (huellas de `Fuentes.lua` y
  `Mazmorras.lua` al día). `tools/integridad.py`: 0 problemas.

**2. «Lo más cercano» de verdad: `AlfaDatos.MejorFuente` con distancia (NAV8)** — `src/Alfa_Nucleo/DatosPropios.lua`
- `AD.MasCercano(refs, op)`: de unos PNJ u objetos del mundo, el que menos tarda desde ti (o desde
  `op.desde = { c, wx, wy }`): recta a su lugar más cercano × `AD.RODEO` (1,25) / 7 yd/s y, para los
  `AD.CANDIDATOS` (4) más cercanos en recta, el camino de `N.Viaje.Estimar` (una muralla de por medio ya no es
  «al lado»; nunca en combate). Los PNJ del otro lado no cuentan (`op.lado`). Otro continente: siempre detrás.
- `AD.VendedoresDe(item)`, `AD.VendedorCercano(item, op)` (`op.sinLimite`: sin existencias contadas) y
  `AD.FuentesTodas(item)` (objetos de misión + catálogo + lo aprendido, sin repetir).
- `AD.MejorFuente(item, desde, op)`: la fuente que **menos tarda**: camino + lo que tarda en caer (100 / %
  intentos de `AD.POR_INTENTO` = 20 s, como la Enciclopedia) o en comprar (`AD.COMPRAR` = 5 s). Primero los
  comerciantes; un botín que solo en caer ya tarda más que comprar ni se mira (así no se leen los cientos de
  lugares de los cofres). Agua desde Casco Antiguo: **PNJ 1328 a 7 yd** (antes: el PNJ 3577, botín al 100 % en
  Trabalomas). Sin saber dónde estás: comprar (antes ganaba el botín al 100 %). Usa el catálogo si se puede
  cargar (nunca en combate): antes solo veía los objetos de misión.
- **Compatible:** sigue devolviendo `{ tipo = "pnj" | "objeto" | "vende", id, pct }` (Comercio `Lista.lua`, Pesca
  `Ventana.lua`, Rutas `Guias.lua` no cambian) y además `lugar = { map, x, y, c, wx, wy }`, `yardas`, `segundos`,
  `espera`, `total`, `medido`.

**3. Los peces (PL3)** — `tools/datos.py`, `DatosPropios.lua`
- `datos.py`: la Pesca de un área es la suya o, si no trae (0), **la de su zona** (como el servidor), y cada área
  lleva su zona (`area_template.zone_id`). Ej.: Zul'Gurub (19) daba 0, ahora 130 (Tuercespina).
- `AD.Pesca(area)` gana `zona`, `pide` (la Pesca con la que ya sale algo: el nivel, 1 como poco) y `seguro`
  (nivel + 95: nunca se escapa; regla clásica de las bases). Con un paquete viejo, el nivel 0 se busca en la zona.
- `AD.MapaDeArea(area)` → el mapa (uiMapID) de su zona: el nombre que el juego da al área de la zona
  (`C_Map.GetAreaInfo`) contra el de cada mapa de zona (`C_Map.GetMapChildrenInfo`), en tu idioma, sin textos en
  el paquete; una vez por sesión.
- `AD.AguaDe(mapa)` → dónde salen bancos de peces en ese mapa (agua donde se puede pescar).
- `AD.DondePescar(item, op)` → `{ area, zona, pct, nivel, pide, seguro, map, puedes, aqui, lugar, yardas, segundos,
  banco }`: de su lista de pesca y de los bancos de peces que lo dan; `lugar` = el banco de peces de esa zona más
  cercano a ti; `puedes` = tu Pesca (`op.pesca` o la del juego) llega; en orden: lo que puedes y, de eso, lo que
  menos tarda (llegar + lances hasta que pique, `AD.POR_LANCE` = 15 s). Langosta pinza oscura: Bahía de las
  Tormentas, zona Azshara (mapa 1447), pide 330.

**4. Lo que Alfa leyó en Forever gana a lo clásico (PL16-22)** — `DatosPropios.lua`, `src/Alfa_Nucleo/Aprende.lua`, `tools/datos.py`
- Recetas (PL16): `AD.Receta(h)` toma de **lo que leyó Comercio en tu oficio** (`AlfaComercio.CatalogoRecetas`)
  los reactivos y el gris exactos del juego (y el amarillo de tus colores si el gris cambió) cuando no dicen lo
  mismo que las bases: devuelve una copia con `juego = true`. `AD.RecetaBase(h)` es la de las bases tal cual. Así
  las guías de oficio (que arman con `AD.Receta`), la Enciclopedia y Conseguir usan las de Forever.
- Lugares: un PNJ que las bases ponen en **un solo lugar** y tú encontraste en otro (C7, al hablar con él) se queda
  solo con el tuyo (Forever lo movió); con varios lugares, el tuyo va primero (`AD.Mundo`, y todo lo que sale de
  él). Lo mismo al armar el paquete con `aprendido.json` (`sumar_aprendido`: «pnj movidos en Forever»).
- Botín: lo que viste caer y las bases no traen se suma a `AD.Fuentes`, `AD.FuentesDe` y `AD.Botin`; con
  `Ap.BOTIN_SEGURO` (10) aperturas o más, tu % manda sobre el suyo (con menos, el de las bases: pocas aperturas
  mienten). Índice al revés con versión (`Ap.botinVersion`), nada se rehace si no abriste botín.

**5. La vuelta de recolección nunca vacía (PL13 parte A)** — `src/Alfa_Recoleccion/Llevar.lua`, `Ruta.lua`
- `Ruta.Cuantos(tipo, recurso, mapa)` (cuántas paradas tendría la vuelta, sin armarla) y `Ruta.MIN_PARADAS` (3).
- `Ll.ZonaConLugares(cosa, op)` / `AlfaRecoleccion.ZonaConLugares`: la zona preferida si tiene lugares; si no, la
  siguiente de `Ll.Zonas` que sí, y cuál era la que no tenía.
- `Ll.Llevar` («Llévame» de Enciclopedia, Comercio, Pesca, Avisos): si la zona elegida no tiene lugares en la base
  de Recolección, va a la siguiente que sí y lo dice («En Cuna del Invierno aún no conozco lugares de esto: te
  llevo a Bosque de Elwynn, que sí tiene.»); sin ninguna, no arma nada y lo dice.
- La vuelta de `Ruta.lua` **ya** empezaba en lo más cercano a ti y daba vueltas sin fin (`siguienteLibre` con
  módulo): lo que fallaba es la guía de oficio (`OficiosJuntar.lua`, de Rutas), que no la usa. Ver abajo.

**6. El ritmo de UN recurso (PL8 parte A)** — `Llevar.lua`
- `Ll.RitmoDe(item)` / `AlfaRecoleccion.RitmoDe(item)` → `{ clave, pct, parte, porNodo, segPorNodo, nodosPorHora,
  tuyo, nodosPara(n), segundosPara(n) }`: el % de cada nodo que lo da (`FuentesDe(item).obj`), qué parte de los
  nodos de su ruta es de ese nodo (`M.ESPERADO_ALFA` contra sus puntos, comparado con todo su tipo; los raros que
  salen en lugar de otro con `M.EN_LUGAR_ALFA`) y tu ritmo de segundos por nodo. Solo nodos con puntos en zonas
  abiertas (la veta de Hakkari está en Zul'Gurub).
- Cristal arcano: veta rica de torio, 2,9 %, **5 = 173 nodos** (antes «unos 3»). Loto negro: 0,32 de los nodos de
  su ruta, **3 = 5 nodos** (antes «unos 2»). Mena de cobre: igual que antes (su veta, ~2 por nodo).
- `Ll.Ritmo(tipo, item)` / `AlfaRecoleccion.Ritmo(tipo, item)`: lo de siempre; con `item`, el 2.º valor (objetos por
  nodo) es el de ese objeto. Sin `item`, idéntico a antes.

Textos nuevos: 2 en Recolección (inglés en `Alfa_Recoleccion/Textos.lua`, 7 idiomas en
`textos/<loc>/Alfa_1.5.5-datos.json`, `textos.py generar` corrido; `IDIOMAS AL DÍA`). Los 5 que faltan en
`textos.py estado` son de `Alfa_Rutas` (otro equipo).

## La prueba

`tools/banco/prueba_155_datos.lua` (`BANCO_FIEL=1`, datos y mapas reales). **Falla con HEAD** en sus 6 pasos
(`python -I tools/falla_antes.py prueba_155_datos.lua`): «el catálogo trae solo 15 de los que venden agua», «el
comerciante de agua más cercano a Casco Antiguo está a 583 yd (PNJ 152)», «MejorFuente(159) no dice comprar: pnj
3577», «AlfaDatos.Pesca(1227) no dice su zona», «un área sin nivel no toma el de su zona: 0», «AD.Fuentes no suma lo
que viste caer», «con 12 aperturas tu % no manda: 100», sin `RitmoDe`/`ZonaConLugares`. Pasa con el arreglo.

## Escenas viejas

Corridas con `ALFA_DIST=dist155-e`, todas en 0 errores: `prueba_146_datos_propios`, `prueba_146_datos_juego`,
`prueba_150_datos_api`, `prueba_150_datos_enciclopedia`, `prueba_147_recoleccion`, `prueba_150_recoleccion`,
`prueba_155_caza`, `prueba_142_economia`, `prueba_149_g`, `prueba_150_carga_entrada`, `analisis_planes_cocina`.
Después del último cambio, también `prueba_137_receta`, `prueba_138_oficios`, `prueba_139_oficios`, `prueba_140_oficios`,
`prueba_141_materiales`, `prueba_143_oro`, `prueba_145_oro`, `prueba_145_opt`, `prueba_147_aprende`, `prueba_150_o3c_oficios`,
`prueba_155_misiones` y `prueba_155_motor`: 0 errores. `.venv/Scripts/python -I tools/revisar.py`: sin errores;
`sin_polestar` 0, `parecido` 0, `integridad` 0, `legal` 0, `IDIOMAS AL DÍA`.

Suite completa (`ALFA_DIST=dist155-e python -I tools/prueba.py`, con el árbol de todos a media ronda): «con problemas»,
**ninguno mío** (lo comprobé armando el mismo árbol sin mis archivos): `prueba_150_planes` («el instructor no salió del
candidato más cercano») y `prueba_145_ux` («Lo nuevo para ti» de la 1.5.5 sin puntos: el CHANGELOG del coordinador)
fallan igual sin mis cambios; `docs/MAPA.md` atrasado (`python -I tools/mapa.py`, coordinador). Las fallas de oficios y
`prueba_155_motor` que salieron en esa corrida eran del árbol a medias de otros equipos: con el árbol de ahora pasan.
`fabrica.py`: 2 rutas nuevas, de otros equipos (yo no agregué ajustes).

**Cambié una escena vieja a propósito:** `prueba_149_g.lua` (C7) esperaba que el lugar aprendido de un PNJ de un
solo lugar se sumara **detrás** del de las bases; ahora (lo del juego gana) queda **solo** el aprendido. Comentado
en la escena.

## Lo que no se pudo (y por qué)

- **Cuántos da un nodo** (1-3 de mena, 1 loto): los datos solo traen el %, no las cantidades. `RitmoDe` usa tu
  ritmo de verdad (objetos por nodo de ese tipo) o 2; el loto sale «0,63 por nodo» cuando en realidad es 1 por
  loto vivo × 0,32. Habría que sumar `mincount/maxcount` en `datos.py` (cambia el formato de `fuentes`).
- **Lo que vende cada comerciante en Forever** no se aprende todavía (Aprende solo sabe que es comerciante, el papel
  `v`): los comerciantes nuevos de Forever no entran en `VendedoresDe`. Haría falta guardar `GetMerchantItemID` con
  el id del PNJ en `MERCHANT_SHOW` (Aprende.lua) y pasarlo por `aprende.py`.
- **`AD.MapaDeArea`** compara nombres del juego: si en algún idioma el área de una zona y su mapa no se llaman igual,
  da nil (la entrada sale sin `map` ni `lugar`, pero con su área para nombrarla con `AD.Nombre("area", zona)`).
- **Lugar de pesca**: solo donde hay bancos de peces conocidos en esa zona (agua segura); una zona sin bancos sale sin
  `lugar`.
- **La Enciclopedia con 192 comerciantes**: `Lk.Sources("item", 159)` arma 230 filas (antes ~53): ~22-33 ms en el
  banco al abrir el agua (una vez, luego queda en su caché). No es mi archivo: sugerencia en «Para el coordinador».
- No hay ajustes nuevos (`fabrica.py` sin cambios).

## Para el coordinador (lo que tienen que usar los otros equipos)

- **F1/F2 (Rutas):** `MotorPasos.lua` `deObjeto` y `Guias.lua` `G.PasosObjeto` siguen leyendo `AD.Fuentes` (solo
  objetos de misión): usen `AD.FuentesTodas(item)` (y para «comprar», `AD.VendedorCercano(item)`), `AD.MejorFuente(item)`
  ya mira distancia. Peces: `AD.DondePescar(item)` (zona, mapa, Pesca que pide, lugar) y `AD.Nombre("area", e.zona)`.
  `Of.MasCercano` ya recibe la lista completa; para elegir por camino, `AD.MasCercano(npcs)`.
- **Conseguir / «100 de oro»:** `Cs.Ritmo(tipo)` → pasar el objeto: `R.Ritmo(tipo, item)` (mismo formato) o
  `R.RitmoDe(item).nodosPara(n)` / `.segundosPara(n)`.
- **Guías de recolección (`OficiosJuntar.lua`):** antes de «Da la vuelta por…», `AlfaRecoleccion.ZonaConLugares(clave,
  { preferida = mapa })`; o mejor, dentro del paso, `AlfaRecoleccion.Llevar(clave, { deGuia = true, silencio = true,
  cuenta = n })`, que arma la vuelta que se repite desde lo más cercano y nunca vacía.
- **Enciclopedia:** con todos los comerciantes, mostrar los N más cercanos (`AD.MasCercano(vendedores)` devuelve la
  lista ordenada) en vez de armar 192 filas.
- `OficiosCrear.lua:267` (PL16) puede quedarse: `AD.Receta` ya trae lo del juego.

## Para revisar en el juego

1. Casco Antiguo de Ventormenta, «Guíame» al Agua de manantial refrescante (Comercio o Enciclopedia): la flecha al
   comerciante de al lado, no a Villanorte ni a Trabalomas.
2. En otra ciudad (Forjaz, Orgrimmar, Darnassus), lo mismo con el hilo basto o un vial vacío: alguien de la ciudad,
   nunca de otro continente.
3. La Enciclopedia: Langosta pinza oscura (o cualquier pez de zona alta) dice la Pesca de su área (330 en la Bahía de
   las Tormentas), no 0.
4. «Un plan para conseguir…» 5 Cristales arcanos o 3 Lotos negros: el tiempo ya no sale en minutos de risa (cuando
   Rutas pase el objeto a `Ritmo`).
5. «Llévame» a una mena desde la Enciclopedia en una zona sin lugares conocidos: dice que te lleva a otra zona que sí
   tiene, y la vuelta tiene paradas.
6. Con Comercio leído (abre tu oficio una vez), una receta que Forever cambió sale con sus reactivos de Forever en la
   guía de oficio y en la Enciclopedia.

## CHANGELOG

Español:
- «Guíame» a algo que se compra te lleva al comerciante más cercano de verdad: antes solo conocía a unos pocos y te
  mandaba lejos (el agua de Casco Antiguo, a Villanorte) aunque hubiera uno al lado.
- Lo que más rinde gana: comprar al lado ya no pierde contra un botín en otra zona, y entre criaturas cuenta lo
  seguido que lo sueltan.
- Los peces dicen dónde se pescan y con cuánta Pesca, también en las áreas pequeñas de cada zona.
- Lo que Alfa ve en Forever manda sobre los datos clásicos: recetas con otros materiales, PNJ que cambiaron de lugar y
  botín nuevo.
- «Llévame» a juntar nunca te deja en una vuelta sin lugares: si en esa zona no conoce ninguno, te lleva a la
  siguiente que sí y te lo dice.
- Lo raro cuenta como raro: el tiempo para juntar cristales arcanos o lotos negros es el de verdad.

English:
- "Guide me" to something you can buy now takes you to the truly nearest vendor: before, Alfa only knew a few and could
  send you far away (water in Old Town, to Northshire) even with one right next to you.
- The fastest source wins: buying next door no longer loses to loot in another zone, and among creatures it counts how
  often they drop it.
- Fish now say where they are caught and how much Fishing you need, including the small areas of each zone.
- What Alfa sees in Forever overrides the classic data: recipes with different materials, NPCs that moved and new loot.
- "Take me" to gather never leaves you on a loop with no spots: if it knows none in that zone, it takes you to the next
  one that has them and tells you.
- Rare things count as rare: the time to gather Arcane Crystals or Black Lotus is the real one.
