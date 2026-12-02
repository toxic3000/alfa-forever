# 1.5.6 — equipo 7, «limpieza»

Una sola forma de hacer cada cosa en Comodidades, Comercio, Bolsas y Pesca, y fuera los datos
muertos (migración 11, con respaldo antes). Build propio: `ALFA_DIST=dist156-limpieza`.

## Qué se hizo

| Código | Qué | Archivos |
|---|---|---|
| **ECO-A1** | El primer comerciante ya no congela: `Me.Basura` mira primero si es gris o basura y solo entonces pregunta «¿está protegido?»; además el protector «misión» nunca arma el índice de los datos de un jalón: si no está, lo pide en lotes (`AlfaDatos.PrepararIndices`) y por ahora no protege (la venta ya cuida lo de misión y lo que pide tu bitácora). | `Alfa_Comodidades/Mercader.lua`, `Alfa_Bolsas/ParaMisiones.lua` |
| **L1 + N10** | UNA sola venta para todo Alfa: `Me.Vender(lista, op)` (= `AlfaComodidades.Vender`), la usan la venta sola, «Vender los grises» de Comercio, «Vender la chatarra» y «Vender lo que sobra» de Bolsas (y «Acomodar»). Una sola línea en el chat: «Vendí N cosas… Reparé tu equipo por… [Ver lo que vendí]». El enlace (`addon:alfavendido:<n>`, como los de Conexiones/Charla) abre lo vendido con «Recomprar» (`BuybackItem`, solo con tu clic y mientras sigues con el comerciante): **también en la venta automática**. Comercio y Bolsas ya no tienen bucle propio. | `Mercader.lua`, `Comercio/Grises.lua`, `Bolsas/Bolsas.lua` (`M.Vender/M.Vendiendo/M.CancelarVenta/M.AvanceVenta`), `Sugerencias.lua`, `Sobra.lua`, `Acomodar.lua` |
| **L2** | Un solo «Reponer». Una lista: «Siempre a la mano» de Comercio (la que aprende sola); lo que tenías a mano en Comodidades (`qol.restock.items`) se muda ahí una vez por personaje (`Co.MudarObjetos`) y `/alfa restock <objeto>` escribe ahí. Una salida: el botón bajo el comerciante (`Co.PlanTodo` = bebida/comida/munición por tipo + la lista de Comercio, sin repetir casilla), que compra con la compra de Comercio (paquetes enteros, tope por visita, una línea «Repuse…»). «¿Reponemos lo de siempre?» sale solo la primera vez (enseña el botón); sin el botón, no se repite si no lo contestas (firma de lo que falta). Lo de tu lista de compras («Este comerciante tiene lo que te falta») avisa una vez por lo mismo. | `Comodidades/Compras.lua`, `Comercio/Reponer.lua` (`AlfaComercio.Reponer`) |
| **L3** | Pesca: la pestaña Guía usa «Pesca 1-300» de Rutas (`AlfaRuta.SiguientePasoOficio(356)` para «Tu siguiente paso» y `AlfaRuta.PasosOficio(356)` para «De 1 a 300», con «Guíame paso a paso» y «Abrir la guía»). Fuera `M.TRAMOS`. El catálogo, las recetas de pescado, los bancos de peces y las misiones de pesca ya no son listas fijas del Codex de antes: los arma `Alfa_Pesca/DatosAlfa.lua` desde AlfaDatos (una vez por sesión, al abrir el modo pesca o la ventana; nunca al entrar ni en combate) en las MISMAS tablas (`M.CATALOGO`, `M.CLASE`, `M.RECETAS`, `M.BANCOS`…). `M.EsBanco(id)` para reconocer un banco por su GUID. «Qué pica aquí» sin capturas tuyas dice lo de los datos (`AlfaDatos.Pesca`: qué pica, la Pesca que pide y desde cuál no se escapa). | `Pesca/Guia.lua`, `Datos.lua`, `DatosAlfa.lua` (nuevo, en el .toc), `Aqui.lua`, `Pesca.lua`, `Ventana.lua`, `Metas.lua`, `Diario.lua`; `Rutas/Oficios.lua` (`AlfaRuta.SiguientePasoOficio`, `AlfaRuta.PasosOficio`) |
| **B3** | Prender el modo pesca abre UNA ventana: «Antes de pescar» una vez por sesión (o si cambian tus cañas/cebos: `Pv.Firma`); mientras se ve, la barra espera (fuera de combate; en combate la barra siempre); la ventanita de metas solo con metas tuyas; la meta del día va como una línea en la barra («Pulsa X para lanzar · Hoy: 2 de 10 capturas»). | `Pesca/Previa.lua`, `Barra.lua`, `Metas.lua`, `Pesca.lua` |
| **L4** | Una sola guía de oficio: los oficios de la página de Comercio abren la de Rutas (`M.AbrirOficio`, `M.GuiaRutas`); su texto «Ahora: …» sale de la guía viva de Rutas. La ventana de oficios de Comercio queda para lo que solo tiene Comercio («Fabricar y ganar»: lo que ya puedes fabricar y ganar, lo más barato para subir, recetas cerca); con Rutas ya no enseña los tramos de 1 a 300 ni «lo que te falta» de `OficiosDatos.lua` (los que no decían lo mismo) y «Tu siguiente paso» es el de la guía. Sin Rutas, como antes. | `Comercio/Pagina.lua`, `VentanaOficios.lua`, `Rutas/Oficios.lua` |
| **L6** | Comodidades se recorre: la vista propia tiene secciones plegables (nombre, «N de M» encendidas y «Ver»/«Ocultar»; lo abierto se recuerda en `N.Datos("comodidades").abiertos`) con lo más usado arriba (Minimapa, Tu chat, Tu gente, Barra de información…). Las pestañas propias bajan de 9 a 5: Comerciantes y bolsas · Misiones · Viajes · Social · Pantalla («Al nadar», «Entrenadores», «Bolsas», «Comerciantes» y «Experiencia» se juntaron). | `Comodidades/Pagina.lua`, `Opciones.lua` |
| **B11 (A9)** | Las 15 líneas de los globos ya tienen página: `Op.Registrar` acepta toda clave `qol.*`, `lookup.*`, `gear.*` con valor de fábrica que ninguna página trae (antes solo `Ca.PROPIAS`). Los `gear.*` van en Misiones > Recompensas y equipo > «Consejos de equipo» (8 controles nuevos). | `Comodidades/Opciones.lua` |
| **B2 (A4)** | Un solo personaje: con el reino SUPUESTO (Forever lo da vacío) `D.Clave` junta una vez el registro «Nombre-» con «Nombre-Reino» (mismas guardas: clase y facción). Las recetas «Nombre-?» de Comercio también se juntan con el reino supuesto si no hay otro reino tuyo (antes esperaban un reino seguro que en Forever nunca llega). De paso, la trampa de la 1.4.3 (`local a, b = X and f()`) estaba en mi primer intento: corregida. | `Bolsas/Datos.lua`, `Comercio/Precios.lua` |
| **L7 + migración 11** | `Alfa_Comodidades/Limpieza.lua` (nuevo): quita lo que nadie lee (comprobado con búsqueda en `src/` y `motor/`: 0 referencias): de la cuenta `update` (con los 144 nombres de `probed`), `names`, `gearScales`, `gearScaleSeq`, `transit`, `instanceHint`, `lineStyleKept`, `instances`; de cada personaje `stepKeys`, `shapes`, `ownShapes`, `shapeVersions`, `closedTabs`, `gone`, `guideEnds`, `guideEndsV`, `instanceRuns`, `dungeonPickup`, `dungeonToastSeen`, `pickupOffer`, `classToastSeen`, `added`, `trainDueShown`, `classTrainVisit`, `classTrainLevel`, `passedBefore`, `activeTab`. **No** toca lo que sí se lee aunque venga de antes (`skippedQuests` y `pinnedQuests` los hereda la guía, `skipped`, `when`, `manual`, `flags`, `pins`, `tabs`, `guide`, `qol`, `flightTimes`…). Respaldo antes en `AlfaRespaldosDB.limpieza` (cuenta y cada personaje), que se borra solo a los 14 días (lleva nombres de otros jugadores); `/alfa limpieza volver` lo regresa. Cuenta: en la migración 11; cada personaje: la primera vez que entra con la 1.5.6 (`AlfaCharDB.alfaLimpio = 1`). | `Comodidades/Limpieza.lua` (en el .toc) |
| **ECO-B10** | Comercio sin precios de subasta ya no repite el mismo número 3 veces: sin nada que ganar de más, las tarjetas de números no salen (el número ya está en el título). | `Comercio/Pagina.lua` |
| **ECO-B11 (tarjeta)** | «Enciende las comodidades recomendadas» trae «No, gracias» y deja de pedir. | `Comodidades/Pagina.lua` |

## Antes y después (banco, misma escena)

| Qué | Antes (1.5.5) | Después |
|---|---|---|
| Primer comerciante: `Mercader.AlAbrir` | 174 ms · 23,7 MB · 4 518 lecturas de misiones (`analisis156_economia-mundo_comercio.lua`) | 0–1 ms · 8–24 KB · 0 lecturas al abrir (el índice se arma en lotes después, ~44 ms repartidos en 4 s) |
| Líneas en el chat al vender y reparar | 2 | 1 (con «[Ver lo que vendí]») |
| «Recomprar» en la venta automática | no | sí |
| Bucles de venta / frases | 4 / 3 | 1 / 1 |
| «¿Reponemos lo de siempre?» en 3 visitas sin contestar | 3 | 1 |
| Listas para reponer / salidas | 2 / 2 (los dos prendidos) | 1 / 1 |
| Ventanas al prender el modo pesca | 3 (Previa + barra + metas) | 1 |
| Catálogo de pesca | 106 ids fijos del Codex de antes | 144 de los datos de Alfa (21 recetas, 24 bancos, 54 misiones que piden algo pescado) |
| Guías de pesca / de oficio | 2 / 2 | 1 / 1 (las de Rutas) |
| Comodidades: alto de la vista propia | 4 888 px (~7 pantallas) | 984 px (plegada) |
| Comodidades: pestañas | 12 | 8 (5 mías + «Mercaderes» y «Minimapa y coordenadas» del motor: ver «Para el coordinador») |
| Líneas de los globos sin página (`_comodidades_donde.lua`) | 15 | 0 |
| «Tus personajes» con el mismo personaje / globo | 2 registros · «Tienes 17 (12 + 5)» | 1 · «Tienes 12» |
| Recetas «Nombre-?» en Comercio | 1 | 0 |
| WTF de Toxic (cifras): nombres ajenos en `update.probed` | 144 | 0 (en el respaldo 14 días) |
| WTF de Toxic: lo muerto de la cuenta / del personaje | ~34,6 KB / ~45,1 KB | 0 / 0 |

## Pruebas

- **Nueva:** `tools/banco/prueba_156_limpieza.lua` (12 pasos): A1, L1/N10, L1 Comercio+Bolsas, L2, B2, L7 (la
  migración 11 sobre una COPIA de los datos muertos de `tools/banco/cuentas/cuenta_migracion5.lua`, que solo se
  lee), B11, L6, B3, L3, L4. `python -I tools/falla_antes.py prueba_156_limpieza.lua`: **sí falla con HEAD**
  (A1, L1, L1 Comercio/Bolsas, L2, B2, L7… — las primeras 40 líneas) y pasa con el arreglo (0 errores).
- **Escenas viejas corridas con `dist156-limpieza` (0 errores):** prueba.lua, 128/129_comercio, 130/131_bolsas,
  137_comodidades, 137/138/139/140/150_o3c/151_oficios, 137/138/146/147/155_pesca, 148_c_pesca,
  150_pesca_pelea, 139/140/143_bolsas, 148_d/149_d_bolsas, 150_bolsas_mancha/pelea/sin_datos, 140_dia,
  141_materiales, 142_economia, 142_rutas, 142_mapa, 143_comercio, 143_oro, 148_c_comercio,
  150_comodidades, 150_o3b_comodidades, 150_recoleccion, 153_desuello, 155_caza, prueba_letras,
  **prueba_149_cuentas** (las 6 cuentas viejas, 2 fases: la migración 11 corre y no truena) y
  **prueba_ajustes** (3 fases) por `prueba._escena`.
- **Actualizadas** (pedían la venta vieja; ahora es la única de Alfa): `prueba_131_bolsas.lua` (el reloj es
  `comodidades.vender` y la línea es «Vendí 14 cosas…», sin «1 no se movió»), `prueba_143_comercio.lua` (el
  resumen es la línea del chat, `AlfaComodidades.LineaVenta`), `prueba_149_c.lua` U65 (el enlace
  `addon:alfavendido:` en vez del aviso `comercio.grisesHecho`).
- `revisar.py`: sin errores. `globales.py`: 0. `sin_polestar.py`: 0. `textos.py estado`: 14 712/14 712 en
  los 7 idiomas, `aldia`: al día (corrí `textos.py generar`).

## Lo que no se pudo (y por qué)

- **ECO-B9 (bolsas casi llenas: dos avisos y cinco ajustes):** no lo toqué. Juntar el botón de Comodidades
  (tirar lo que menos vale) con el aviso de Bolsas (vender lo que sobra) pide decidir un solo criterio y un
  solo umbral; con el tiempo de esta tanda preferí no cambiar cómo se ve a medias. Queda para la 1.5.7.
- **ECO-B11, lo demás:** las tres cuentas de XP/h, los dos interruptores de «Ponte esto», los gestos sin
  pista y los 7 controles dobles de `Pesca/Pagina.lua`: sin tocar.
- **L3, clases del catálogo:** salen de lo que es el objeto (de misión, trofeo si se vende caro, del agua o
  pez). «Concurso» y «Sorpresa» ya no se distinguen siempre (los datos no dicen si un pez se abre); salen
  como «De misión» o «Pez». Los cebos siguen en `Pesca/Datos.lua` (`M.CEBOS`, reglas del juego) y en
  `Rutas/OficiosDatos.lua` (`D.CEBOS`): dos tablas que dicen lo mismo, sin juntar.
- **L3, datos en espera:** el catálogo de pesca se arma al abrir el modo pesca o la ventana (carga los datos
  de Alfa, fuera de combate). Antes de eso está vacío: la meta del día elegida antes de armarlo no ofrece
  «peces nuevos» ese día.
- **L4, lo bueno de Comercio en la guía de Rutas:** «Ya puedes fabricar y ganar» y las recetas cerca siguen
  en la ventana de Comercio («Fabricar y ganar»), no dentro de la guía de Rutas; «Comprar lo que falta» de
  cada tramo ya estaba en la de Rutas.
- **L6:** la página Pesca sigue midiendo 4 346 px (no era parte de L6).

## Para el coordinador

1. **`motor/Alfa/UI/Options.lua:807`** (equipo 8): la pestaña «Mercaderes» de Comodidades tiene un solo
   ajuste, «Recordar al instructor», que es copia de Guía > Automático. Quitar esa línea
   (`add({ page = QOL, tab = T("Mercaderes"), section = T("Instructores"), controls = { trainReminder() } }, true)`)
   y, en `:798`, la entrada `{ T("Mercaderes"), {...} }` del `declare(QOL…)`: Comodidades queda en 7
   pestañas. Si además «Minimapa y coordenadas» (`:800`, `{ T("Mapa"), {...} }` → `:339`) pasa a ser una
   sección de «Pantalla», quedan 6.
2. **`prueba_botones` (C1, equipo 8):** salen «sin efecto» `Alfa_Bolsas/Pagina.lua | Bolsas` y `| Banco`
   (los botones de cada fila de «Tus personajes»): con la ventana ya mostrando a ese personaje el clic no
   cambia nada. No los cambié para no chocar con C1; si C1 quiere que respondan, propongo que con la ventana
   ya abierta en ese personaje el clic la cierre (alternar), en `Bolsas/Pagina.lua:439-440`. «Elige una
   captura» (Diario de pesca) ya lleva `sinSalida = true` (la lista está al lado).
3. **`prueba_149_c.lua` U11** («la intro del lobo una vez al día»: «lo que espera a la intro no se enteró»)
   falla con lo que hay hoy en la carpeta, no por mis archivos (Bienvenida/intro, equipo 3).
4. **`tools/fabrica.py`** dice `inicio.buffCada` 3 → 10 (no es mío: N8, equipo 3/4). **`legal.py`** pide
   huellas de `src/Alfa_Datos/Indices.lua` y `src/Alfa_Datos_Objetos/Indices.lua` (equipo 1).
5. **`tools/fixture_wtf.py --revisar`** (E4): sería bueno que avise si una cuenta del banco trae nombres en
   `update.probed`; la migración 11 ya los quita en el juego.
6. **Regresión visual (`tools/regresion.py`):** la página Comodidades cambia a propósito (secciones
   plegadas): aceptar al cerrar la versión.
7. **API nueva para otros:** `AlfaComodidades.Vender/Vendiendo/CancelarVenta/AvanceVenta/UltimaVenta/
   VerVendido/Recomprar/Vendido/LineaVenta`; `AlfaComercio.Reponer` (Plan, Comprar, Cantidad, Poner, Lista,
   Encendido); `AlfaRuta.SiguientePasoOficio(linea) -> título, nota` y `AlfaRuta.PasosOficio(linea)`;
   mensaje `ALFA_VENDIDO(venta)`, `ALFA_RECOMPRADO`, `ALFA_PESCA_DATOS`. Uso `AlfaDatos.LoQueDa` (del equipo 1)
   si existe; si no, las fuentes de cada objeto.
8. Ningún ajuste nuevo (lo que se recuerda va en `N.Datos`: `comodidades.abiertos`, `comodidades.recomendadasNo`,
   `comercio.reponerBotonVisto/reponerIgnorado` por personaje). Migración usada: **11**.

## Para revisar en el juego

1. Habla con el primer comerciante de la sesión con grises en las bolsas: que no se trabe y que salga UNA
   línea («Vendí… Reparé…») con «[Ver lo que vendí]»; clic en el enlace → «Recomprar» los recompra.
2. Con agua en «Siempre a la mano»: «¿Reponemos lo de siempre?» sale una vez y luego solo el botón
   «Reponer (X)» bajo el comerciante, que compra todo con un clic.
3. Prende el modo pesca: solo «Antes de pescar»; al dar «A pescar» aparece la barra con «Hoy: N de M»; la
   segunda vez en la sesión, directo la barra. En la ventana de Pesca > Guía, «Tu siguiente paso» y «De 1 a
   300» dicen lo mismo que la guía «Pesca 1-300».
4. Ajustes > Comodidades: las secciones plegadas («Ver») y las 5 pestañas; en Misiones > Recompensas y equipo,
   «Consejos de equipo» apaga las líneas de equipo del globo.
5. «Tus personajes» (Bolsas): tu personaje una sola vez; el globo de un objeto ya no suma dos registros.
6. `/alfa limpieza`: dice hasta cuándo hay respaldo; tu WTF ya no lleva `update.probed`.

## CHANGELOG

**Español**
- Hablar con un comerciante ya no traba el juego la primera vez, y al vender y reparar sale una sola línea en
  el chat con «Ver lo que vendí»: un clic y puedes recomprar lo que se vendió solo.
- Vender grises, chatarra o lo que te sobra es una sola cosa en todo Alfa, con las mismas reglas y el mismo
  aviso.
- Un solo «Reponer»: tu lista «Siempre a la mano» y el botón bajo el comerciante. La pregunta ya no se repite
  si no la contestas.
- Pesca: al prender el modo sale una sola ventana; la meta del día va en la barra. La guía de la ventana de
  Pesca es la misma «Pesca 1-300» de Rutas, y «Qué pica aquí» te dice qué sale en un agua nueva antes de lanzar.
- Lo que se pesca, sus recetas y sus bancos salen ahora de los datos de Alfa: 144 capturas conocidas (antes 106).
- Los oficios de Comercio abren su guía de 1 a 300: una sola guía por oficio.
- Comodidades se lee mejor: secciones que se abren con un clic y menos pestañas. Las líneas de los globos
  (misiones, de dónde sale, consejos de equipo) ya se pueden apagar desde Ajustes.
- Tu personaje ya no sale dos veces en «Tus personajes» y el globo cuenta bien lo que tienes.
- Alfa quitó de tus archivos datos viejos que nadie usaba (entre ellos nombres de otros jugadores), con
  respaldo por 14 días: `/alfa limpieza volver` los regresa.

**English**
- Talking to a vendor no longer stutters the first time, and selling and repairing leaves a single chat line
  with «See what I sold»: one click and you can buy back what was sold automatically.
- Selling greys, junk or what you don't need is one single thing across Alfa, with the same rules and the
  same message.
- One single «Restock»: your «Always on hand» list and the button under the vendor. The question no longer
  repeats if you don't answer it.
- Fishing: turning on fishing mode opens just one window; the daily goal sits on the bar. The guide in the
  Fishing window is the same «Fishing 1-300» from Routes, and «What bites here» tells you what a new water
  holds before you cast.
- What you can fish, its recipes and its pools now come from Alfa's own data: 144 known catches (106 before).
- Trade's professions open their 1-300 guide: one guide per profession.
- Conveniences reads better: sections that open with a click and fewer tabs. The tooltip lines (quests,
  where it drops, gear advice) can now be turned off from Settings.
- Your character no longer shows up twice in «Your characters», and tooltips count what you own correctly.
- Alfa removed old data nobody used from your files (including other players' names), with a 14-day backup:
  `/alfa limpieza volver` brings it back.
