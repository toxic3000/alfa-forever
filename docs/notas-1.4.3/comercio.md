# 1.4.3: Comercio (notas del agente)

Build propio: `dist-comercio`. Prueba: `tools/banco/prueba_143_comercio.lua` (17 pasos, 0 errores). Con
el Comercio de HEAD la misma escena falla en los 14 pasos de mejoras y arreglos, así que cada paso mide
algo nuevo. Escenas viejas corridas sin errores: 128_comercio, 129_comercio, 130_bolsas, 131_bolsas,
132_hoy, 133_hoy, 137_oficios, 137_oro, 140_velocidad, 141_raton, 141_materiales, 142_economia.
`revisar.py` y `humo.py` salen limpios.

## (a) Mejoras y arreglos

### 0. Nada de Alfa encima de las pestañas de la subasta, el comerciante y el buzón (pedido de Toxic)
- **Bug encontrado:** la placa «Tomar todo / Cargando tus cartas» (Buzon.lua) iba pegada bajo `MailFrame` y
  **se dibujaba encima de las pestañas Buzón y Enviar** en todas las resoluciones. Lo mismo pasaba con
  «Mandar a tu alt» (Envios.lua) cuando salía sola.
- **Riesgo que señaló Bolsas:** si Forever nombra las pestañas de la subasta de otra forma, `pestanas()` no
  las encontraba y la barra (que toma el ratón) quedaba encima de ellas. Lo reproduje con pestañas de
  nombres raros: la barra vieja se dibujaba sobre la 2.ª y 3.ª.
- **Arreglo:** `src/Alfa_Comercio/Pestanas.lua` (nuevo): `M.PestanasDe`, `M.Colgantes` (todo hijo/nieto
  visible de la ventana que cuelga bajo su borde cuenta como pestaña, se llame como se llame),
  `M.BajoPestanas`, `M.CruzaAlgo`. Las dos placas del buzón van bajo las pestañas. La barra de la subasta
  usa también lo que cuelga y, si aun así cruza algo, baja de todo.
- **Contaminación / límite de mensajes:** nada de Comercio llama funciones restringidas ni crea marcos dentro
  de las ventanas del juego (todo cuelga de `K.Raiz()`). Encontré otro riesgo: `Subastas.lua` volvía a pedir
  `QueryOwnedAuctions` solo al publicar o cancelar. La subasta tiene un límite de mensajes
  (`AUCTION_HOUSE_THROTTLED_*`) y eso podía comerse tu siguiente publicación o compra. Ahora pide una sola vez
  al abrir, y solo si `IsThrottledMessageSystemReady()` y no mandaste algo en los últimos 3 s.
- Escena: pasos 0a/0b/0c, con 8 combinaciones de pantalla y escala (1024x768 a 3840x2160, escala 0,64 a
  1,6) y punto por punto con `RATON_ARRIBA` sobre cada pestaña y botón.
- CHANGELOG es: «Alfa ya no tapa las pestañas del buzón (Buzón y Enviar), y su barra de la subasta nunca
  queda encima de una pestaña ni de un botón del juego, se llamen como se llamen.»
- CHANGELOG en: «Alfa no longer covers the mailbox tabs (Inbox and Send), and its auction house bar never
  sits on top of a game tab or button, whatever they're called.»

### 3. «Comprar» de Siempre a la mano: la cantidad justa y un tope por visita (Reponer.lua)
- La cantidad de `BuyMerchantItem(i, n)` va en objetos: lo dice el `StackSplitFrame` de referencia/
  (`minSplit = stackCount`). Alfa compra paquetes enteros sin pasar de lo que falta. Solo si un paquete es
  más grande que todo lo que pediste, compra uno. Antes redondeaba hacia arriba (te faltaban 17 de agua en
  paquetes de 5 y compraba 20).
- Tope nuevo, `comercio.reponerTope` (10 de oro por visita; en 0 no hay tope): un deslizador en
  Comercio > En el juego, y el aviso dice «(Hasta tu tope de … por visita.)».
- es: «“Comprar” de Siempre a la mano compra paquetes enteros, nunca de más, y no pasa de tu tope de oro por visita (10 de oro de fábrica; lo cambias en Comercio).»
- en: «“Buy” in Always on hand buys whole packs, never too many, and never goes past your gold limit per visit (10 gold by default; change it in Trade).»

### 4. Tus subastas: el precio por unidad sin adivinar (Subastas.lua, Precios.lua)
- Lo saqué de la documentación: `PostCommodity(..., unitPrice)` contra `PostItem(..., buyout)`. Un
  «commodity» devuelve el precio por unidad y un objeto suelto devuelve el total de la pila. Cuál es cada uno
  lo dice `GetItemKeyInfo(itemKey).isCommodity`; si no, lo que Alfa vio en tus búsquedas
  (`M.EsCommodityVisto`); y si tampoco, lo toma como total (como PostItem). Además, `hooksecurefunc` sobre
  `C_AuctionHouse.PostCommodity/PostItem` anota el precio exacto que pusiste.
- `prueba_142_economia.lua` paso 3: le agregué `GetItemKeyInfo` (la mena es commodity), porque la prueba
  daba por buena la adivinanza vieja.
- es: «Tus subastas cuentan bien el precio de cada pieza, sean materiales o equipo, y “la última vez lo pusiste a…” es el precio exacto que pusiste.»
- en: «Your auctions now count each piece's price correctly, whether materials or gear, and “last time you listed it at…” is the exact price you set.»

### 12. Precios más ligeros y el reino «?» se junta cuando llega (Precios.lua)
- Medición en la cuenta de Toxic: `AlfaNucleoDB` pesa 1,38 MB y Comercio se lleva 1,1 MB (historial
  `h` = 693 KB, precios `p` = 288 KB). Historial compacto: «20773:1090,+3:2799» (el día completo solo en el
  primer punto). Se lee la forma vieja y la nueva (`M.LeerHistoria`), y lo viejo se reescribe al podar. En
  la escena (3000 objetos con 10 días) baja un 22 %. Además, tope de 6000 objetos (antes 8000) y 45 días
  (antes 60).
- `M.JuntarSiHace()`: si el juego da el reino tarde, lo guardado con «?» se junta a los 20 s de entrar y al
  abrir la subasta, un comerciante o el buzón (antes solo al entrar).
- es: «Alfa guarda los precios de la subasta en menos espacio (el juego entra y sale más rápido), y lo que se guardó sin nombre de reino vuelve al tuyo en cuanto el juego lo dice.»
- en: «Alfa stores auction prices in less space (the game loads and logs out faster), and anything saved without a realm name moves back to yours as soon as the game tells it.»

### 13 (parte Comercio). Limpieza con fecha y tope (Precios.lua, `podarResto`)
- Fotos de tus subastas de más de 14 días, tus últimos precios de más de 45 días y lo «visto» de
  Siempre a la mano (tope de 150 por personaje).
- es: «Las notas viejas de tus subastas se limpian solas.» · en: «Old notes about your auctions clean themselves up.»

### 18. Lo pesado de Comercio ya no corre al entrar (Precios.lua, `M.PodarLuego`)
- Podar miles de precios y sus historiales antes iba al entrar. Ahora va por partes (`M.Tarea`, cede el
  cuadro, nunca en combate) la primera vez que abres la subasta o un comerciante, o a los 10 min fuera de
  combate. Lo de la subasta y la reventa (Subastas, Reventa, Vender, Gangas) ya solo corría con su ventana
  abierta.
- es: «Entrar al juego es más ligero: Alfa ordena tus precios después, cuando abres la subasta o un comerciante.»
- en: «Logging in is lighter: Alfa tidies your prices later, when you open the auction house or a vendor.»

### 51. Vender los grises y reparar con un clic (Grises.lua, nuevo)
- El motor ya vende y repara solo (`qol.sellJunk`, `qol.autoRepair`). Si los apagaste o abriste con Mayús,
  un aviso: «¿Vendo los grises y reparo? 3 grises: 21c · reparar: 45p» con un botón. Vende lo mismo que el
  motor (`A.QoL.Vendor.JunkAt`), sin candado, y vuelve a leer cada ranura antes de vender. Después repara y
  al final da el resumen («Te quedaron…» / «Pagaste … de más»). Nada pasa sin el clic.
  `/alfa comercio grises`. Ajuste `comercio.grises`.
- es: «Si no quieres que Alfa venda y repare solo, al hablar con un comerciante te ofrece hacerlo con un solo botón y te dice cuánto te quedó.»
- en: «If you don't want Alfa to sell and repair on its own, a vendor now offers to do it with one button and tells you what you kept.»

### 54. La lista de un oficio por tramos, que se arma sola (ListaSola.lua, nuevo)
- En «Agregar a mi lista» hay una opción nueva, «Sastrería: solo el siguiente tramo (se rearma sola)», y
  también `/alfa comercio tramo <oficio>`. La lista llega hasta el fin del tramo de la guía en el que vas; al
  terminarlo (`SKILL_LINES_CHANGED`) se rearma con el siguiente y avisa «¡Tramo listo!».
- es: «Tu lista de compras de un oficio puede ir tramo por tramo: cuando terminas uno, se arma sola con lo del siguiente.»
- en: «Your profession shopping list can go stretch by stretch: when you finish one, it builds itself for the next.»

### 55. La receta que buscas (RecetasBuscadas.lua, nuevo)
- Se anota con `/alfa comercio receta <enlace o nombre>`, y la página tiene una sección nueva, «Recetas que
  buscas». Avisa cuando la receta aparece en tus búsquedas o en el escaneo de la subasta, y cuando un
  comerciante la vende (con su precio y cuántas le quedan). Un aviso por visita, y la receta sale sola de la
  lista cuando la tienes. Ajuste `comercio.recetasAviso`.
- es: «Anota la receta que buscas y Alfa te avisa cuando sale en la subasta o con un comerciante.»
- en: «Note the recipe you're after and Alfa tells you when it shows up at the auction house or a vendor.»

### 56. Precio sugerido con tendencia (Precios.lua `M.TextoTendencia`, Vender.lua)
- En la ayuda al subastar, bajo el precio sugerido: «Va subiendo: 12 % sobre lo de estos días», «Va
  bajando…» o «Estable». Usa tus propias lecturas y pide 3 días de historial.
- es: «Al subastar, Alfa te dice si el precio va subiendo o bajando estos días.»
- en: «When you auction something, Alfa tells you whether its price is going up or down these days.»

### 57. Mandar materiales a tu personaje con el oficio (Envios.lua)
- Sin armar listas, la placa del buzón sugiere «Brisa · lo que usan sus recetas de Alquimia» para cada
  personaje tuyo cuyas recetas usan algo que llevas y que tus recetas no usan. Un clic en «Preparar» pone el
  nombre y adjunta; el clic en «Enviar» sigue siendo tuyo. Si armaste una lista para ese personaje, manda la
  tuya. Ajuste `comercio.buzonSugerir`.
- es: «En el buzón, Alfa sugiere qué mandarle a cada personaje tuyo según sus recetas: un clic y la carta queda lista.»
- en: «At the mailbox, Alfa suggests what to send each of your characters based on their recipes: one click and the letter is ready.»

### 60. Oro por hora (OroHora.lua, nuevo)
- `AlfaComercio.OroPorHora()` devuelve `{ porHora, caza, recoleccion, pesca, total, segundos }` (cobre por
  hora) o nil antes del primer minuto.
  - Caza: el dinero de los cuerpos, las misiones y el botín de criaturas.
  - Recolección: hierbas, minerales, piedra y cuero.
  - Pesca: lo que sacas con el modo pesca a la vista.
  - Lo recogido vale su precio de subasta neto si está al día, o el de comerciante si no.
  - Ventas, compras y correo no cuentan. Sigue tras un /reload.
- Hoy (Alfa_Inicio, `P.OroPorHora` en Inicio.lua) ya lo lee con guardas: no hay que engancharlo.
- es: «Tu oro por hora de la sesión, separado en cazar, recolectar y pescar.»
- en: «Your gold per hour this session, split into hunting, gathering and fishing.»

### API para el agente de Oro (Consejo.lua)
- `AlfaComercio.Precio(itemID) -> cobre (bruto, por unidad), fecha, tendencia | nil`
- `AlfaComercio.Vendedor(itemID) -> cobre por unidad, "Nombre (Zona)" | nil` (lo anota `leerComerciante`:
  `d.comerciantes`, como mucho 300, y `d.comprarDe[id]`).
- También: `AlfaComercio.OroPorHora()`, `AlfaComercio.VenderGrises(reparar)`, `AlfaComercio.BuscarReceta(id)`,
  `AlfaComercio.RecetaBuscada(id)`, `AlfaComercio.Lista.ArmarSola(linea)`.

## (b) Lo que no se pudo o quedó a medias
- **Escala real:** el banco no aplica `SetScale` a las posiciones (`GetEffectiveScale` = 1). Las escalas se
  simulan con marcos más grandes o más chicos. `Pestanas.lua` sí convierte escalas, pero eso solo se prueba
  en el juego.
- **Panel «Precio sugerido»** (Vender.lua): con la subasta muy ancha en una pantalla chica (1024 de ancho,
  escala 1,2) sale por la derecha, fuera de la pantalla. No tapa nada del juego, así que no lo moví; queda
  pendiente.
- **No es de Comercio (para el coordinador):**
  - El globo de Lya (`AlfaLyaGlobo`, sus botones) queda sobre el botón «Enviar» del buzón en 1024x768 con
    escala 1,2. La escena lo anota como NOTA y no como error.
  - El botón «Reponer» del motor (`QoL/Restock.lua`, upstream) se crea como hijo de `MerchantFrame`, dentro
    de una ventana del juego. Es lo que Subasta.lua evita por la contaminación. No es mi archivo.
  - `prueba_137c_bugs` falla en `AlfaNucleoCharDB.momentos.perdidos` (17 -> 47) también con el Comercio de
    HEAD, así que no viene de Comercio (es de Momentos.lua).
- 13: solo la parte de Comercio. Compañeros y capturas son de otros agentes.

## (c) Líneas para CLAUDE.md
- **1.4.3 (comercio):**
  - Pestañas: `Pestanas.lua` (`M.PestanasDe`, `M.Colgantes` = lo que cuelga bajo la ventana aunque no
    sepas su nombre, `M.BajoPestanas`, `M.CruzaAlgo`). Nada se ancla «justo bajo» una ventana del juego sin
    bajar de sus pestañas.
  - La subasta tiene límite de mensajes: nada de `QueryOwnedAuctions`/búsquedas automáticas al publicar o
    comprar; `Su.Libre()` (`IsThrottledMessageSystemReady` + 3 s).
  - `buyoutAmount`: por unidad si `GetItemKeyInfo().isCommodity`, si no el total. Ganchos seguros a
    `PostCommodity/PostItem`.
  - `BuyMerchantItem(i, n)`: n en objetos (múltiplo de `stackCount`). Tope `comercio.reponerTope`.
  - Historial compacto `M.LeerHistoria/EscribirHistoria` («día:p,+d:p»): nunca `gmatch("(%d+):(%d+)")` a mano.
  - Poda por partes en la primera subasta o comerciante (`M.PodarLuego`). `M.JuntarSiHace()` cuando llega el reino.
  - Nuevos: `Grises.lua`, `ListaSola.lua` (`m.sola`), `RecetasBuscadas.lua`, `OroHora.lua`
    (`AlfaComercio.OroPorHora`), `AlfaComercio.Precio/Vendedor`, `En.Sugeridas()`.
  - Prueba: `prueba_143_comercio.lua`. Su `tapan(widgets)` sirve para cualquier ventana del juego.

## (d) Para que Toxic pruebe en el juego
1. Buzón, pestaña Buzón: «Tomar todo» cuando las cartas aún cargan; la placa sale bajo las pestañas Buzón y
   Enviar, sin taparlas. En Enviar: «Mandar a tu alt» también queda bajo las pestañas.
2. Subasta: la barra de Alfa nunca encima de Comprar/Vender/Subastas. Comprar y publicar varias cosas
   seguidas sin que ninguna falle (antes Alfa pedía tus subastas al publicar).
3. Publicar una pila de mena y una pieza de equipo; luego, en Comercio > Tus subastas, el valor por pieza
   debe ser el correcto. Confirmar en el juego `GetItemKeyInfo(...).isCommodity`.
4. Comerciante con flechas (de 200 en 200) y agua: «Comprar» de Siempre a la mano compra paquetes enteros y
   respeta el tope de 10 de oro.
5. Con Calidad de vida > Mercaderes > Vender grises y Reparar apagados: el aviso «¿Vendo los grises y
   reparo?», su botón y el resumen.
6. `/alfa comercio receta [enlace]`: el aviso en la subasta y con un comerciante.
7. `/alfa comercio tramo sastrería`: al subir el tramo, el aviso «¡Tramo listo!» y la lista nueva.
8. Poner algo a subastar con 3 días de precios: la línea «Va subiendo / bajando / Estable».
9. Buzón en Enviar con un alt que tiene recetas guardadas: su fila sugerida y «Preparar».
10. Hoy: el oro por hora con cazar/recolectar/pescar tras unos minutos.
11. Medir `WTF/.../SavedVariables/Alfa_Nucleo.lua` antes y después de abrir la subasta una vez (la poda
    reescribe el historial compacto).
