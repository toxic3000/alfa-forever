# 1.4.3 — Bolsas (notas del agente de Bolsas)

Build propio: `dist-bolsas`. Prueba: `tools/banco/prueba_143_bolsas.lua` (11 pasos). Textos:
`textos/<loc>/Alfa_1.4.3-bolsas.json` (7 idiomas, 33 claves) + `M.EN` de `src/Alfa_Bolsas/Textos.lua`.

## (a) Arreglos y mejoras

### Bug 1 (el más importante): no se podía comprar la casilla del banco
**Causa (comprobada en el banco):** `Banco.Comprar()` → `R.SoltarBanco()` devolvía `BankFrame` a su padre, pero
la ventana de banco de Alfa (`AlfaBolsasBanco`, estrato HIGH, en `TOPLEFT 40,-110`, casi el mismo lugar que el
banco del juego) se quedaba encima: tapaba las pestañas y el botón de comprar. Y si el juego bloquea
`C_Bank.PurchaseBankTab` (restringida) porque la visita llegó tocada por Alfa (BankFrame metido en un marco
oculto antes de abrirse), Alfa no ofrecía nada: había que quitar el addon.
**Arreglo, por capas** (`Reemplazo.lua`, `Ventana.lua`, `Banco.lua`):
1. «Comprar» (y el «+» de la barra): BankFrame a su padre (estrato y nivel solo si cambiaron: `restaurar`), la
   ventana de banco de Alfa se esconde **sin cerrar la visita** (`V.OcultarBanco`, bandera `alfaSinCerrar`; el
   `OnHide` tampoco cierra la visita mientras `R.VisitaJuego()`), las ventanas de Alfa que le caen encima se hacen
   a un lado (`V.ApartarDe(BankFrame)`, sin guardar ese lugar; `V.Recolocar` al cerrar), `BankFrame:Raise()`.
   Alfa no lo vuelve a tomar en esa visita (R.Aplicar solo actúa con el banco cerrado).
2. «Usar el banco del juego»: botón **«Banco del juego»** en la franja de la ventana de banco de Alfa y
   `/alfa banco juego` (`R.PedirJuego`). Deja la **siguiente visita** (por personaje: `D.Actual().bancoJuego`) con
   BankFrame sin ningún toque: `R.Aplicar` lo devuelve a su padre con el banco cerrado y no lo esconde. Si se
   pide con el banquero abierto, además se muestra ya el del juego (capa 1). El pedido se gasta con una visita
   que empezó limpia (`visitaLimpia`) o al comprar; luego todo vuelve a la normalidad.
3. Bloqueo detectado: `ADDON_ACTION_BLOCKED` / `ADDON_ACTION_FORBIDDEN` con `PurchaseBankTab` → se pide solo el
   banco del juego y un aviso cálido: «Cierra el banco y vuelve a hablar con el banquero: esta vez sale el banco
   del juego, sin Alfa de por medio.»
4. `BANK_TABS_CHANGED` con más casillas que al abrir → aviso «¡Casilla comprada!» («Tu banco ya tiene N de M
   casillas de bolsa…») y el pedido se borra.
5. En una visita del juego (la primera de un personaje, el ajuste apagado o pedida) Alfa no toca BankFrame; solo
   aparta sus ventanas (`R.Apartar` a los 0 y 0,3 s, y al abrir las bolsas o el banco de Alfa).
- Prueba (falla con el código de antes, comprobado: 19 errores): BankFrame de mentira con botón de comprar y dos
  pestañas, `C_Bank` simulado, la compra se bloquea (`FIRE_EVENT("ADDON_ACTION_BLOCKED", ...)`) si BankFrame no
  estaba con su padre al abrir o Alfa lo tocó en la visita (se cuentan `SetParent/SetFrameStrata/...` desde
  archivos de Alfa). Revisa: nada de Alfa con ratón encima del rectángulo, `RATON_ARRIBA` sobre el botón y las
  pestañas, el padre, que la visita siga abierta, la oferta, la visita siguiente sin un solo toque y con compra,
  el aviso, que todo vuelva, el botón, el comando, las bolsas apartadas y que cerrar la ventana de Alfa no cierre
  la visita del juego.
- CHANGELOG: «**Comprar casillas del banco, otra vez sin problemas:** al pedir comprar, el banco del juego queda
  al frente y nada de Alfa le tapa sus pestañas ni su botón. Si aun así el juego no te deja, Alfa te lo dice y la
  siguiente visita al banquero sale el banco del juego, sin Alfa de por medio (también con el botón «Banco del
  juego» o `/alfa banco juego`); al comprar, te avisa y todo vuelve a la normalidad.»
  / «**Buying bank slots works again:** when you ask to buy, the game's bank comes to the front and nothing from
  Alfa covers its tabs or its button. If the game still won't let you, Alfa tells you and your next visit to the
  banker opens the game's bank with no Alfa in between (also with the "Game's bank" button or `/alfa banco
  juego`); once you buy, it lets you know and everything goes back to normal.»

### 52. Bolsas por uso
`src/Alfa_Bolsas/Uso.lua` (nuevo, en el .toc tras Objetos.lua): cuarta vista `uso` (`M.VISTAS.uso`): Para
misión (marca del juego, clase 12 o lo que pide una misión de tu registro: `Alfa.QuestDB.ObjectivesForItem`),
Para oficio (materiales, Artesanía/Componentes, `AlfaComercio.Usan`), Para equipar, Para usar (consumibles),
Para vender (chatarra y lo que Sugerencias aconseja vender) y Lo demás. Botón nuevo en el grupo de vistas de la
cabecera (ícono `ic-filtro`; el grupo pasa de 3 a 4), en el selector de la página y en la búsqueda de ajustes.
Las secciones se pliegan aparte (`uso:<clave>`); quieta bajo el ratón como «por categorías».
- CHANGELOG: «**Tus bolsas por uso:** una vista nueva que junta lo que llevas para misión, para tu oficio, para
  equipar, para usar y para vender.» / «**Your bags by use:** a new view that groups what you carry for quests,
  for your profession, to equip, to use and to sell.»

### 53. El banco de todos tus personajes, buscable desde cualquiera
Ya existía la búsqueda en todos (`Todos.lua`, página). Se completó con el filtro **«Dónde»** (en los bancos, en
las bolsas, lo que llevan puesto: `Bt.Buscar(texto, { donde })`) en la página, y `/alfa banco <qué buscas>`, que
lo busca en los bancos de todos tus personajes y dice quién tiene cuánto (hasta 5 líneas).
- CHANGELOG: «**El banco de todos tus personajes, a la mano:** en Bolsas, «Dónde: en los bancos», o escribe
  `/alfa banco lino` desde cualquier personaje para saber quién lo guarda.» / «**All your characters' banks at
  hand:** in Bags, "Where: in banks", or type `/alfa banco linen` from any character to see who keeps it.»

### 34 (API para el agente de Rutas)
`AlfaBolsas.EnBanco(itemID) -> cantidad, { [nombre del personaje] = cantidad }` (Datos.lua, `D.EnBanco`):
suma lo guardado en el banco de este personaje (su foto, al día mientras el banco está abierto) y de los demás
(su última foto), de todas las facciones; la tabla va por nombre (o clave si no hay nombre). Nunca falla (pcall):
sin datos, `0, {}`. Ya existían `AlfaBolsas.Cuantos(id)` (tuyos, bolsas, banco, cuenta) y `AlfaBolsas.QuienTiene`.

### 13 (parte de Bolsas): poda de personajes viejos
`D.Podar([ahora])` (Datos.lua): olvida (con `D.Olvidar`, que también limpia lo de Comercio) a los personajes que
no entran hace más de `D.DIAS_OLVIDO` = 365 días y, si aun así pasan de `D.TOPE_PERSONAJES` = 60, a los que
llevan más tiempo sin entrar. Nunca el actual. Borra las secciones plegadas de personajes que ya no están. Corre
una vez por sesión, 30 s después de entrar; si olvidó a alguien, una línea («Olvidé N personajes que no entraban
hace mucho.»).
- CHANGELOG: «Alfa olvida solo a los personajes que no entran hace más de un año, para no cargar datos de más.»
  / «Alfa now forgets characters who haven't logged in for over a year, so it doesn't carry extra data.»

## Revisión de todo Alfa: marcos del juego que intervienen en compras o ventanas con pestañas (para el coordinador)
No edité nada fuera de Bolsas. Lo que encontré:
1. **`src/Alfa_Nucleo/Kit/Ventanas.lua` l.21-27 (`table.insert(UISpecialFrames, nombre)`)** y
   **`src/Alfa_Rutas/Cerca.lua` l.733-734**: escribir en `UISpecialFrames` desde un addon es una fuente clásica de
   taint: `CloseSpecialWindows` (Escape) recorre la tabla y puede contaminar lo que el juego haga después en ese
   mismo camino. Riesgo medio. Propuesta: usar `A.CloseOnEscape` del motor si ya lo hace de otra forma, o un
   `OnKeyDown` propio con `SetPropagateKeyboardInput` en las ventanas de Alfa en lugar de UISpecialFrames.
2. **`src/Alfa_Nucleo/Kit/Ventanas.lua` l.563-580 (`K.AVISOS_TAPAN`, StaticPopup1..4):** solo lee posición
   (`GetLeft/GetBottom`), no escribe en los cuadros: sin riesgo de taint. Sin cambio.
3. **`src/Alfa_Bolsas/Candado.lua` l.498-576 (mío, revisado):** `hooksecurefunc("StaticPopup_Show")` (no
   contamina) y, solo con un cuadro `DELETE_*` de un objeto con candado, `Disable()` del botón, `SetText` y
   `HookScript("OnHide")` del cuadro. No toca el cuadro de comprar casilla (`CONFIRM_BUY_BANK_TAB`) ni
   `StaticPopupDialogs`. Riesgo bajo; se deja.
4. **`src/Alfa_Comercio/Subasta.lua` l.351-385 (barra «Escanear con Alfa»):** hija de `K.Raiz()`, anclada
   `TOPRIGHT` a `AuctionHouseFrame` `BOTTOMRIGHT` (debajo de las pestañas, con `lugar()` que mide las pestañas),
   **`EnableMouse(true)`** y el estrato de la subasta. Si `lugar()` no encuentra las pestañas (nombres distintos en
   Forever) la barra puede quedar encima de ellas y tragarse el clic. Riesgo medio. Propuesta: que la barra nunca
   cruce el rectángulo de ninguna pestaña visible (si cruza, moverla abajo de la más baja o a la izquierda), y
   una prueba con `RATON_ARRIBA` sobre cada pestaña de la subasta (como la de `prueba_143_bolsas.lua` con el banco).
5. **`src/Alfa_Comercio/Buzon.lua` l.287-300 y `Envios.lua` l.282-330:** placas ancladas bajo `MailFrame`
   (`TOPLEFT` a `BOTTOMLEFT`), con el estrato del buzón; no escriben en MailFrame. Riesgo bajo (fuera del marco).
6. **`src/Alfa_Comercio/Pila.lua` l.124-131:** `HookScript("OnClick")` en `MerchantItem1..20ItemButton`. No
   contamina (HookScript) y el botón ya toma el ratón; riesgo bajo.
7. **`src/Alfa_Curacion/Color.lua` l.286:** `ShowUIPanel(ColorPickerFrame)` desde código de Alfa (solo en el
   camino viejo sin `SetupColorPickerAndShow`): `ShowUIPanel` desde un addon contamina el gestor de paneles
   (UIParent) y puede bloquear después cosas del juego que pasan por él (BankFrame, MerchantFrame son paneles).
   Riesgo medio/bajo (solo si falta la API nueva). Propuesta: `ColorPickerFrame:Show()` en lugar de ShowUIPanel.
8. **`motor/Alfa/UI/Options.lua` l.3416-3422 y `motor/Alfa/UI/GameMenu.lua` l.62:** `HideUIPanel(SettingsPanel /
   GameMenuFrame)` desde código de Alfa (tras un clic). Mismo riesgo de contaminar el gestor de paneles hasta el
   siguiente /reload; bajo. Sin propuesta urgente.
9. En `src/` y `motor/` no hay más escrituras en `BankFrame`, `AuctionHouseFrame` (ni sus pestañas),
   `MerchantFrame`, `MailFrame`, `ProfessionsFrame`/`TradeSkillFrame`, ni en `StaticPopupDialogs`.
No pude confirmar en el código del juego qué contamina la compra en Forever: no hay fuente del BankFrame de
Forever en `referencia/` (solo `BankDocumentation.lua`). Por eso la capa 2 (la visita sin ningún toque) es la
que de verdad garantiza que se pueda comprar.

## (b) Lo que no se pudo
- Saber con certeza qué contamina `PurchaseBankTab` en el juego real (falta el código del BankFrame de Forever).
  El arreglo cubre las dos causas posibles (tapado y contaminado) y la prueba simula las dos.
- La vista por uso clasifica «para vender» solo en tus propias bolsas en vivo (lo que dice Sugerencias); en las
  fotos de otros personajes, solo la chatarra.

## (c) Líneas nuevas para CLAUDE.md
- **1.4.3 (el banco del juego, bug de Toxic «no puedo comprar la casilla»):** `Reemplazo.lua`: `R.SoltarBanco()`
  (BankFrame a su padre, `V.OcultarBanco()` esconde el banco de Alfa sin cerrar la visita, `V.ApartarDe(BankFrame)`
  aparta las ventanas de Alfa y `V.Recolocar` las devuelve), `R.VisitaJuego()`, `R.PedirJuego()` (botón «Banco del
  juego» y `/alfa banco juego`), `R.JuegoPedido()`/`R.UsarJuego(si)` (`D.Actual().bancoJuego`: la siguiente visita
  BankFrame sin ningún toque; se gasta con una visita limpia o al comprar), `ADDON_ACTION_BLOCKED` con
  `PurchaseBankTab` → la oferta, `BANK_TABS_CHANGED` → «¡Casilla comprada!». Nunca ocultar `AlfaBolsasBanco` en
  vivo sin `V.OcultarBanco` (su OnHide cierra la visita). Banco: BankFrame y C_Bank de mentira en
  `prueba_143_bolsas.lua` (la compra se bloquea si Alfa tocó BankFrame).
- **1.4.3 Bolsas:** vista `uso` (`Uso.lua`, `U.De(ent)`, `U.GRUPOS`); `Bt.Buscar(..., { donde })` y
  `/alfa banco <texto>` (`M.ComandoBanco`); `AlfaBolsas.EnBanco(id) -> n, {nombre = n}`; `D.Podar()` (365 días,
  tope 60, nunca el actual, una vez por sesión).

## (d) Para que Toxic pruebe en el juego real
1. Con un personaje que ya usa el banco de Alfa: habla con el banquero, clic en el «+» de la barra del banco (o
   «Comprar» en la página): debe quedar a la vista el banco del juego, **sin la ventana de Alfa encima**, con sus
   pestañas y su botón libres, y la visita sigue abierta. Compra la casilla.
2. Si sale «Acción bloqueada por un addon»: debe salir el aviso de Alfa «El juego no dejó comprar la casilla…».
   Cierra el banco, vuelve a hablar con el banquero: sale el banco del juego (sin Alfa); compra. Debe salir
   «¡Casilla comprada!». Cierra y vuelve: otra vez el banco de Alfa.
3. En la ventana de banco de Alfa, el botón «Banco del juego»; y `/alfa banco juego` lejos del banquero (la
   siguiente visita, la del juego; la de después, la de Alfa).
4. Con el banco del juego abierto, si tus bolsas de Alfa estaban encima de él, se hacen a un lado; al cerrar el
   banco vuelven a su lugar.
5. La vista «Por uso» (cuarto botón de la cabecera de las bolsas): que nada se corte en alemán/ruso en el título.
6. `/alfa banco lino` (o cualquier objeto que tenga un alt en el banco) y el filtro «Dónde» en Personaje > Bolsas.
