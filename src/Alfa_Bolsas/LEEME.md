# Alfa - Bolsas

Tus bolsas, tu banco y el inventario de todos tus personajes en una ventana de Alfa hecha con el Kit. Todo es código propio.

## Qué hace

- **Tus bolsas en una ventana de Alfa** que se abre en lugar de las de Blizzard: con la B, Mayús+B, la tecla de cada bolsa, los botones de la barra, al visitar un comerciante, el correo o el banco, y al hacer clic en una alerta de botín. Escape o la X la cierran. Vive en UIParent: se abre aunque ocultes Alfa.
- **Tres vistas** (botones de la cabecera): *todo junto* (cada casilla en su lugar, llavero al final), *por categorías* (Recientes, Equipo, Consumibles, Misiones, Artesanía y comercio, Componentes, Monturas y mascotas, Chatarra, Otros y Espacio libre, con encabezados que se pliegan) y *por bolsa* (cada bolsa en su bloque con su ícono, nombre y "N libres de M" o "llena").
- **Barra de tus bolsas** (ajuste `barra`): la mochila, las cuatro bolsas, la de componentes y el llavero, con su ícono, sus casillas y una raya de lo ocupado. Al pasar el ratón se resalta lo que lleva esa bolsa (un clic lo deja fijo); se cambia una bolsa arrastrando otra encima (fuera de combate).
- **Cuando las bolsas se llenan** (ajustes `avisoLleno` y `avisoLibres`, 4 casillas): un aviso del Kit y una franja en la ventana dicen qué vender y qué conservar, con acciones de un clic: *Marcar como chatarra* (las marcas del motor: se vende sola al abrir un comerciante), *Llévame al comerciante* o *al banco* (la flecha del motor) y, con el comerciante abierto, *Vender la chatarra*. Usa el consejo y el valor de Comercio.
- **Ordenar** con `C_Container.SortBags` (y `SortBank` en el banco), con la opción de ordenar de derecha a izquierda.
- **Buscar** por nombre, tipo, calidad (también "verde", "azul", "morado"...) o nivel de objeto ("20", ">20", "<=30", "20-30"). Lo que coincide se resalta y lo demás se atenúa.
- **Marcas sobre cada objeto:** nivel de objeto, borde del color de la calidad, moneda sobre la chatarra (y lo marcado como chatarra), brillo en lo nuevo, flecha verde de mejora (`Alfa.Gear.Bags.IsUpgrade`) y marco de objeto de misión.
- **Objetos de misión que brillan** (ajuste `brilloMision`, encendido): lo que el juego marca como de misión (`C_Container.GetContainerItemQuestInfo`: `isQuestItem` o `questID`) y lo de la clase Misión (12) lleva un borde dorado (el color de misiones del tema) que late y una insignia «!» arriba a la izquierda; la insignia va **llena** si el objeto empieza una misión que aún no tienes (`questID` sin `isActive`). Sin el brillo queda el marco dorado fijo del juego (`marcaMision`). Las piezas del brillo se crean solo en los botones que lo necesitan; aceptar, entregar o abandonar una misión vuelve a leer las bolsas a la vista. Un cambio del ajuste (también desde el asistente de inicio) repinta al momento.
- Los objetos de misión **del mundo** (cajas, plantas...) no se pueden resaltar desde un addon: los muestran los marcadores del motor en el mapa y el minimapa.
- **El banco** en la misma clase de ventana: en vivo con un banquero y, si no, la última foto.
  - **Depositar rápido:** un botón y un menú: *lo que ya tienes en el banco*, *todos los materiales*, *una categoría…* y *todo lo que no sea equipo* (sin misiones, la piedra de hogar ni lo que tu guía aún necesita). Antes cuenta cuánto cabe; mueve por lotes tras tu clic y se detiene al entrar en combate o cerrar el banco. Otro clic lo detiene.
  - **Comprar espacio:** la barra del banco muestra la siguiente casilla de bolsa del banco con su costo; un clic vuelve a mostrar el banco del juego (sin cerrar la visita) para comprarla con su botón: `C_Bank.PurchaseBankTab` es restringida y un addon no puede llamarla. La casilla nueva se lee del juego al cambiar (`BANK_TABS_CHANGED`). Después se pone una bolsa en ella.
- **El inventario de todos tus personajes:** reino, facción, clase, nivel, dinero, bolsas (con la bolsa misma), banco, equipo y lo que cuesta su siguiente casilla del banco. En el cuadro de cada objeto: *"Tienes 12 (Lobato: 7 en bolsas, Alt: 5 en banco)"*.
- **Pie de la ventana:** tu dinero, el de toda la cuenta y el espacio libre (al pasar el ratón: el detalle y el dinero de cada personaje).
- En la vista por categorías, mientras el ratón está sobre la ventana nada cambia de lugar: lo vendido queda vacío donde estaba y se acomoda al salir.

## Página (Personaje > Bolsas)

Plantilla Tablero del Kit: arriba, cómo están tus bolsas y la acción de ahora (abrirlas; si se llenan, marcar la chatarra o ir al comerciante; si otro addon las tiene o usas mando, por qué). Debajo: tu banco (en vivo o foto, o "Llévame al banco"), más espacio en el banco (casillas compradas, el costo de la siguiente, comprar o ir), y qué vender y conservar (con enlace a Comercio). Luego tus personajes (bolsas, banco, olvidar) y los ajustes en grupos.

## Comandos

- `/alfa bolsas`: la página de Bolsas.
- `/alfa bolsas abrir`: abre o cierra tus bolsas.
- `/alfa bolsas banco`: tu banco (en vivo o la última foto).

## Lo que permite Forever para el espacio del banco

Forever (tipo de juego "Camelot" en el código de Blizzard) vende **casillas de bolsa del banco** una tras otra, no casillas sueltas: `C_Bank.FetchNumPurchasedBankTabs` / `FetchMaxNumBankTabs`, `FetchNextPurchasableBankTabData` (`tabCost`, `canAfford`), `CanPurchaseBankTab`, `HasMaxBankTabs` y `PurchaseBankTab` (pide un clic del jugador). La primera casilla es el banco base (gratis); de la segunda en adelante cada una guarda una bolsa en `(Enum.BagIndex.Characterbanktab, casilla)`. `GetBankSlotCost` y `PurchaseSlot` no existen en Forever. También hay `Enum.BankType.Account` (banco de cuenta); Alfa solo usa el del personaje.

## Cómo está hecho (lo seguro)

- Los botones de tus bolsas y de tu banco abierto son `ContainerFrameItemButtonTemplate` de Blizzard, hijos de un marco con `SetID(bolsa)` y con `SetID(casilla)` propio: su clic es el de Blizzard, así que el clic derecho usa o equipa también en combate. Alfa nunca escribe en la tabla del botón. **En pelea (1.7.1)** las bolsas abren, cierran y se acomodan como siempre: esa plantilla no es protegida (`B.Protegidas` se lo pregunta al juego con la primera casilla). Las casillas se crean antes: al seleccionar al primer enemigo, y las que falten justo antes del candado (`V.Preparar`). Si un día el juego las protegiera, `M.Bloqueado()` deja en pelea las bolsas del juego, como en la 1.5.0.
- La barra de bolsas son botones simples de Alfa (no las plantillas de casilla de bolsa del juego, que se registran en la barra de Blizzard y necesitan nombres globales): llaman `PickupBagFromSlot` / `PutItemInBag` con la ranura de `C_Container.ContainerIDToInventoryID`, y `C_Container.PickupContainerItem(Characterbanktab, casilla)` en el banco, como los botones del juego. Nunca en combate.
- Depositar y vender usan `C_Container.UseContainerItem` (con el banco: `bankType` del personaje), a lo sumo 6 casillas cada 0,2 s, releyendo cada casilla antes de moverla. Siempre empieza con un clic y nunca se repite solo.
- Nada reemplaza funciones de Blizzard: `hooksecurefunc` en ToggleAllBags, ToggleBackpack, ToggleBag, OpenAllBags, OpenBackpack, OpenBag, CloseAllBags y CloseBackpack.
- Por lotes: un cambio solo marca qué falta; se leen las bolsas marcadas, se crean a lo sumo 40 botones y se pintan a lo sumo 48 casillas por cuadro.
- Si hay otro addon de bolsas activo (solo para no chocar; la lista está en `Compat.lua`) o la interfaz para mando, Alfa no reemplaza las bolsas del juego. Alfa no lee nada de otros addons.

## Para verificar en el juego

1. B, Mayús+B, la tecla de una bolsa y los botones de la barra abren y cierran la ventana de Alfa, una sola vez por pulsación.
2. **En combate:** clic derecho sobre una poción la usa y sobre un arma la equipa, sin "Acción bloqueada".
3. Las tres vistas (botones de la cabecera y en la página); en *por bolsa*, el nombre y el ícono de cada bolsa.
4. Barra de bolsas: pasar el ratón resalta su contenido; clic lo fija; arrastrar una bolsa de las bolsas a una casilla de la barra la equipa o la cambia, y arrastrar desde la barra la recoge (sin errores, fuera de combate).
5. Con 4 casillas libres o menos: aparece el aviso y la franja; *Marcar como chatarra* pone la moneda y la mueve a Chatarra; en un comerciante se vende sola (o con *Vender la chatarra*); *Llévame al comerciante* pone la flecha.
6. Banco: *Depositar* con cada opción mueve lo que dice y se detiene al cerrar el banco; con el banco lleno avisa cuántos no cupieron.
7. Banco: la casilla "+" muestra el costo correcto; su clic muestra el banco del juego sin cerrar la visita, su botón compra y aparece la casilla nueva en Alfa; al cerrar el banco, el de Blizzard vuelve a ocultarse; arrastrar una bolsa a ella la pone.
8. Ordenar, buscar ("espada", "verde", ">20", "20-30"), las marcas y el cuadro "Tienes N".
9. Apagar "Usar las bolsas de Alfa" devuelve las de Blizzard sin recargar (con las bolsas cerradas).
10. Objetos de misión: brillan con su «!»; uno que empieza misión lleva la insignia llena y deja de llevarla al aceptar la misión; apagar `brilloMision` vuelve al marco fijo sin recargar.

## 1.2.9

- **«Ponte esto» (`Mejora.lua`).** Equipo nuevo que es mejor para tu clase (lo decide `Alfa.Gear` del motor; la oferta, su vigía `QoL.Wear` o, si está apagado, Alfa mirando tus bolsas): un aviso con «Ponérmelo», solo con tu clic y fuera de combate (en combate, al terminar). Ajuste `bolsas.ponteEsto`.
- **Qué guardar (`Guardar.lua`).** En la página, lo que te sirve más en el banco o con otro personaje: materiales de sus recetas (`AlfaComercio.Usan`), objetos que piden sus misiones (cada personaje anota sus misiones; el Codex dice qué piden) y equipo que se liga al equiparlo y tu clase no usa. Con un banquero, «Al banco» (por lotes, `Banco.PlanCasillas` y `Banco.Mandar`). Ajuste `bolsas.queGuardar`.
- **Para Comercio:** `AlfaBolsas.Cuantos(id)` -> tuyos (bolsas + banco), en bolsas, en banco, en toda la cuenta; `AlfaBolsas.QueGuardar()`.

## 1.3.0

- **Arreglos de la mochila** (cada uno con su paso en `tools/banco/prueba_130_bolsas.lua`): el carcaj y las bolsas especiales ya no cuentan como espacio libre (van aparte en el pie: `D.Familia`); depositar nunca se lleva flechas, balas ni fragmentos de alma (`D.EsMunicion`); lo bloqueado al depositar o vender espera a la siguiente vuelta (`Lotes.lua`); «Ponérmelo» pedido en combate no vuelve a poner lo que ya llevas; la búsqueda encuentra el sufijo del enlace («Espada del mono»: `O.NombreEnlace`); un objeto que el juego no contestó se vuelve a pedir a los 10 s; `PLAYERBANKSLOTS_CHANGED(slot)` relee el banco base (`D.CambioBanco`); la sugerencia de qué vender no se vacía si el motor no trae `Marks.Get`. `C_Container` se lee al usarlo (`M.CC`).
- **Conjuntos de equipo (`Conjuntos.lua`).** Guarda lo que llevas con un nombre y póntelo con un clic (botón en la cabecera de tus bolsas, la página o `/alfa bolsas conjunto <nombre>` / `guardar <nombre>`). `C_Item.EquipItemByName` pieza por pieza, nunca en combate (espera con `N.FueraDeCombate`). Por personaje en `N.DatosPersonaje("bolsas").conjuntos`. Ajuste `bolsas.conjuntos`.
- **Comparar (`Comparar.lua`).** En el cuadro del equipo: «Contra lo que llevas: +5 Fuerza · −3 Aguante», con las cifras de `Alfa.Gear.GetItemInfo` y la ranura de `Gear.CompareToEquipped`. Ajuste `bolsas.comparar`.
- **Buscar en todos tus personajes (`Todos.lua`).** En la página: bolsas, bancos y equipo guardados, con filtros de tipo, calidad y personaje. Ajuste `bolsas.buscarTodos`.
- **Acomodar (`Acomodar.lua`).** Un botón en tus bolsas: con un comerciante vende la chatarra; con un banquero guarda los materiales (por lotes, tras tu clic). Ajuste `bolsas.acomodar`.

## 1.3.1

- **Conjuntos y las ranuras gemelas.** Una pieza puesta en su ranura gemela (anillos 11↔12, abalorios 13↔14, armas 16↔17) cuenta como puesta (`Cj.DondeLaLlevas`): los anillos al revés ya no salen como «faltan 2» y el conjunto sale «Puesto». Si al ponerte un conjunto una pieza que comparte con otro queda debajo de otra y cae a tus bolsas, una segunda pasada la pone en su ranura al llegar `PLAYER_EQUIPMENT_CHANGED` (`N.Una("bolsas.conjuntoSegunda")`, fuera de combate, una vez por clic y solo en los 5 s siguientes). Prueba: `tools/banco/prueba_131_bolsas.lua`.
- **Olvidar un personaje** (`D.Olvidar`) también le pide a Comercio que olvide sus recetas y su Encantamiento (`AlfaComercio.OlvidarPersonaje(r.nombre, r.reino)`); el diálogo lo dice.
- **`AlfaBolsas.Cuantos(id)` en una sola pasada.** Lo que llevas se cuenta una vez (id → cantidad) y se guarda hasta que cambian tus bolsas o el banco (`BAG_UPDATE`, `BAG_UPDATE_DELAYED`, `BAG_CONTAINER_UPDATE`, `PLAYERBANKSLOTS_CHANGED`, `BANKFRAME_*`) o pasa el cuadro; lo de tus otros personajes se suma sin ordenarlos (`D.Sumas`). Antes la lista de compras y «Fabricar» recorrían tus bolsas una vez por material.
- **Lotes con el reloj de Alfa** (`N.Ticker("bolsas.lote.<nombre>")`) y lo que no se movió: al vender la chatarra se suma solo lo vendido de verdad, y vender y depositar dicen «N no se movieron» (ya no estaban ahí, por ejemplo porque el motor las vendió al abrir, o siguieron bloqueadas). `mover(bolsa, casilla, info, entrada)` y `alTerminar(hechos, total, corte, saltados)`.

## 1.3.2

- **«Esta sesión»** (`Sesion.lua`): el oro que sale del buzón (con el buzón abierto y 3 s después) va en `correo`, fuera de lo ganado y del oro por hora; el cuadro del pie dice «Del buzón: …».
- **La página rehace solo lo que cambió** (`P.Rehacer(que)`, `P.BLOQUES`): con el oro, solo la tarjeta de la sesión; con los conjuntos, solo su bloque; con la búsqueda, solo la búsqueda. Sin nombre (un clic, un ajuste, al abrirla), toda. Los conjuntos de un mismo cuadro comparten una lectura de tus bolsas (`Cj.LeerBolsas`, `Cj.Estado(c, lista)`, `Cj.Puesto(lista)`).
- **«Acomodar»** dice «Detener (x/y)» con el ícono de parar mientras trabaja (`Ac.Avance()`), como Depositar.
- **Qué vender**: `revisar` mira primero `S.Espacio()`; lejos del umbral no hace el análisis completo (lo piden la ventana y la página al dibujarse).
- Prueba: `tools/banco/prueba_132_hoy.lua`.

## 1.3.3

- El aviso de bolsas llenas es el único (id `bolsasLlenas`: si Lya está a la vista, lo dice ella) y no sale al entrar con las bolsas ya llenas: la base se toma al entrar y tras `/reload` (`S.TomarBase`).
- Conjuntos: «Otro nombre…» abre una caja de texto del Kit (`Cj.PedirNombre`); el nombre se corta por letras completas (`Cj.Cortar`, `Cj.MAX_LETRAS = 32`). Prueba: `tools/banco/prueba_133_hoy.lua`.

## 1.3.8

- **Candado de objetos (`Candado.lua`).** Alt+clic derecho sobre un objeto (bolsas de Alfa o del juego) abre su menú: «Ponerle candado» / «Quitarle el candado» y «En toda la cuenta» (en combate cambia sin menú). Un candado chico arriba a la derecha de la casilla y «Con candado» en su cuadro. Se guarda por número o, si es equipo único con sufijo, por `id:sufijo:único` (sin nivel ni especialización); por personaje (`AlfaNucleoCharDB.candado.o`) o para la cuenta (`AlfaNucleoDB.candado.o`); `false` = sin candado aunque el automático lo pondría.
  - **Borrar:** en `DELETE_ITEM_CONFIRM` (y tras `StaticPopup_Show` de los cuadros `DELETE_*`) el objeto del cursor (`GetCursorInfo`) con candado vuelve con `ClearCursor`; el cuadro se cierra solo y, mientras, su Aceptar va apagado y dice «¡Este objeto tiene candado!». Alfa nunca llama `DeleteCursorItem`.
  - **Vender:** con un comerciante (y fuera de combate) una capa propia cubre cada casilla con candado: el clic derecho no vende, el izquierdo la toma, Mayús enlaza. Lo vendido de todos modos se avisa (pestaña «Recompra», `MERCHANT_UPDATE`).
  - **Nada de Alfa lo toca:** `Alfa.QoL.Marks.Protected` dice «protegido» (venta sola de lo gris, chatarra marcada, borrar para hacer espacio del motor); la sugerencia de qué vender, «Separar», «Marcar para vender», «Acomodar» y «Mandar a tu alt» se lo saltan.
  - **Avisos:** al ponerlo en el comercio, una carta, la subasta (Comercio `Vender.lua` llama `AlfaBolsas.AvisarCandado`) o al desencantarlo.
  - Ajustes `candado`, `candadoAuto` (épico y legendario, misión, piedra de hogar, conjuntos) y `candadoCuenta`. Prueba: `tools/banco/prueba_138_candado.lua`.

## 1.4.3

- **Comprar casillas del banco (bug de Toxic: «se solapan las pestañas y no puedes comprarla»).** `Reemplazo.lua`: «Comprar» deja el banco del juego al frente: `R.SoltarBanco()` lo devuelve a su padre, `V.OcultarBanco()` esconde la ventana de banco de Alfa sin cerrar la visita y `V.ApartarDe(BankFrame)` aparta las de Alfa que le caen encima (`V.Recolocar` al cerrar). «Banco del juego» (botón en la franja del banco de Alfa) y `/alfa banco juego` (`R.PedirJuego`) dejan la siguiente visita con BankFrame sin ningún toque de Alfa (`D.Actual().bancoJuego`, se gasta con esa visita o al comprar). `ADDON_ACTION_BLOCKED` con `PurchaseBankTab` lo pide solo y lo explica; `BANK_TABS_CHANGED` avisa «¡Casilla comprada!». Prueba: `tools/banco/prueba_143_bolsas.lua`.
- **Por uso (`Uso.lua`):** la cuarta vista: para misión, para oficio, para equipar, para usar, para vender y lo demás.
- **El banco de todos:** el filtro «Dónde» en «Buscar en todos tus personajes» (`Bt.Buscar(texto, { donde })`) y `/alfa banco <texto>`.
- **Para Rutas:** `AlfaBolsas.EnBanco(id) -> cantidad, { [nombre] = cantidad }`.
- **Poda (`D.Podar`):** olvida a los personajes que no entran hace más de un año (y, sobre 60, a los más viejos); nunca al actual.
