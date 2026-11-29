# 1.4.5 — área oro (banco, escalas de Comercio y planes de oro)

Prueba: `tools/banco/prueba_145_oro.lua` (9 pasos, 0 errores con `dist-oro`; `tools/falla_antes.py` → «sí falla con HEAD», 19 errores). Escenas viejas corridas sin errores: 137_oro, 137_oficios, 139_bolsas, 140_bolsas, 140_oficios, 141_materiales, 142_economia, 143_oro, 143_bolsas, 143_comercio, 144_econ. `revisar.py`, `humo.py`, `globales.py` limpios; `textos.py estado` sin problemas de huecos.
Textos: `M.EN` de Bolsas, Comercio y Rutas + `textos/<loc>/Alfa_1.4.5-oro.json` (30 claves, 7 idiomas). Hay que correr `tools/textos.py generar` (coordinador).

## (a) Lo hecho

### 1. Banco: qué estaba tocado cuando el juego bloquea `PurchaseBankTab`
- `src/Alfa_Bolsas/Reemplazo.lua`: un diario por visita al banco. Cada toque de Alfa a BankFrame (`SetParent(oculto)`, `SetParent(suyo)`, `SetFrameStrata`, `SetFrameLevel`, `Raise`) se anota (tope 12); lo de antes de abrir va aparte (`antes=`). Al llegar `ADDON_ACTION_BLOCKED/FORBIDDEN` con `PurchaseBankTab`, `R.Diagnostico(addon, evento)` arma una línea y va a `/alfa errores` (`N.AnotarError` con ruta de Alfa_Bolsas, una vez por visita): `culpa=<addon que culpó el juego> visita=alfa|juego[/limpia] alAbrir=oculto|suyo pedido=… soltado ahora=… toques=… antes=… bolsasOcultas=N [combate] [mando] [ventanaAlfa]`. Sin nombres de personaje ni reino. `AlfaBolsas.DiagnosticoBanco()` da el último.
- `/alfa confirmar`: punto `bolsas.casilla` (comprar con «Comprar» y con el banco del juego; si bloquea, copiar `/alfa errores`).
- La causa de raíz no se puede cerrar desde el banco: con esta línea, la primera vez que le pase a Toxic se sabe si fue «tapado», «contaminado al abrir» (alAbrir=oculto) o algo de otra carpeta (culpa=).
- CHANGELOG es: «Si el juego no te deja comprar una casilla del banco, Alfa anota qué tenía tocado en ese momento (lo ves en `/alfa errores`) para arreglarlo de raíz; y te sigue ofreciendo el banco del juego.»
- CHANGELOG en: «If the game won't let you buy a bank slot, Alfa notes what it had touched at that moment (see `/alfa errores`) so it can be fixed for good; and it still offers you the game's bank.»

### 5. Escala real en la subasta y el buzón
- Las cuentas ya iban en píxeles de pantalla con `GetEffectiveScale` (1.4.3); se comprobaron con marcos de mentira a 0,8/0,64, 1,2/0,96 y 1,2/1,5 (paso 5a).
- Nuevo en `src/Alfa_Comercio/Pestanas.lua`: con `UI_SCALE_CHANGED`/`DISPLAY_SIZE_CHANGED` la barra de la subasta y las placas del buzón («Tomar todo» y «Mandar a tu alt») se vuelven a colocar (`M.Recolocar`); `M.VigilarEscala()` (1,5 s tras abrir la subasta o el buzón, y tras recolocar) revisa que no crucen ninguna pestaña o botón y, si cruzan, lo anota en `/alfa errores` con `ui= ventana= alfa=` (una vez por sesión y combinación). `M.Escalas(propio, marco)`.
- `/alfa confirmar`: punto `comercio.escala` (escala 0,8 y 1,2).
- CHANGELOG es: «La barra de la subasta y las placas del buzón se vuelven a acomodar solas si cambias la escala de la interfaz con la ventana abierta.»
- CHANGELOG en: «The auction house bar and the mailbox plates rearrange themselves if you change the UI scale with the window open.»

### 11. Precio del comerciante: comprar contra subasta contra juntar
- Ya se aprendía el precio al abrir un comerciante (`d.comprar`); ahora con fecha (`d.comprarT`, día), tope `M.TOPE_COMPRAR` = 2500 (se va lo más viejo, `M.PodarComprar`), sin leer valores secretos, y el lugar del comerciante (`d.comerciantesPos[idx] = { mapa, x, y }` en 0-100, con `C_Map`, nunca en instancias: `M.MiLugar()`). `AlfaComercio.Vendedor(id)` da además `{ mapa, x, y }`. (`src/Alfa_Comercio/Precios.lua`, `Consejo.lua`.)
- Conseguir (`src/Alfa_Rutas/Conseguir.lua`): `Cs.PrecioComerciante`, `Cs.MejorCompra` (lo más barato), `Cs.Comparar(p)` («Con el comerciante: ≈ X c/u…», «En la subasta: …», «Comprarlo al comerciante te sale más barato.» / «En la subasta te sale más barato.»), en cada paso. Lo que viste con un comerciante sale como «Comprar» aunque las guías no lo traigan; «Llévame» va a ese comerciante. El costo del plan usa lo más barato («Comprar los materiales (comerciante o subasta, lo más barato): ≈ X.»). Juntar sigue con su tiempo (ahora tu ritmo real, 13).
- CHANGELOG es: «En "Un plan para conseguir…", Alfa compara lo que cuesta con el comerciante (lo aprende cuando abres su ventana) contra la subasta, te dice qué sale más barato y "Llévame" te lleva al comerciante donde ya lo compraste.»
- CHANGELOG en: «In "A plan to get…", Alfa compares the vendor price (learned when you open their window) against the auction house, tells you which is cheaper, and "Take me" leads you to the vendor where you bought it before.»

### 12. Forjas y yunques
- Nuevo `src/Alfa_Comercio/Forjas.lua` (en el .toc): con `UNIT_SPELLCAST_SUCCEEDED` del jugador, si la receta es de Minería (forja) o Herrería (yunque) según `C_TradeSkillUI.GetProfessionInfoByRecipeID` y `GetRecipeRequirements` dice que pide un foco (type 0), se anota el lugar (`C_Map`), el nombre del foco que da el juego, cuántas veces y tu facción; mismo mapa a menos de 1,5 = la misma. Tope 40 por tipo. Nada en combate; lo que no es de esos oficios se recuerda para no volver a preguntarle al juego. `AlfaComercio.Forjas(tipo)`, `AlfaComercio.ForjaCercana(tipo)` (misma facción; distancia con `C_Map.GetWorldPosFromMapPos`, o en el mismo mapa si el juego no la da).
- Conseguir: «A la forja» y «Al yunque» van a la más cercana conocida; el paso dice «… la más cercana que ya usaste está en Forja (Orgrimmar) · 120 yd». Sin ninguna, como antes (instructor de Minería/Herrería).
- `/alfa confirmar`: punto `comercio.forja`.
- CHANGELOG es: «Alfa aprende dónde están las forjas y los yunques cuando fundes o forjas ahí; "A la forja" de tus planes te lleva a la más cercana que ya usaste.»
- CHANGELOG en: «Alfa learns where forges and anvils are when you smelt or smith there; "To the forge" in your plans takes you to the nearest one you've used.»

### 13. Tu ritmo real de recolección
- Bug de cuenta encontrado: la sesión de Recolección va desde que entras hasta que sales (o 15 min sin recolectar), así que «segundos por nodo» contaba también las misiones, la charla, la ciudad… (en la escena, 10 h con 30 nodos = 20 min por nodo).
- `src/Alfa_Recoleccion/Nodos.lua`: `R.Anotar` suma `s.activo` = el hueco entre dos nodos seguidos hasta `R.HUECO_MAX` (5 min), y por tipo (`s.activoTipos`, `s.nodosTipos`).
- `src/Alfa_Recoleccion/Llevar.lua`: `Ll.Ritmo(tipo)` → `segPorNodo, porNodo, nodos, nodosPorHora`; usa lo nuevo (por tipo si hay 10 o más medidos) y las sesiones viejas solo si aún no hay nuevas. `AlfaRecoleccion.Ritmo(tipo)`, `AlfaRecoleccion.TipoDe(item)`.
- Conseguir: el paso dice «Unos N nodos (≈ T a tu ritmo: X nodos por hora).» y «Junta y vende» de los planes de oro usa el ritmo de ese tipo.
- CHANGELOG es: «Tu ritmo al recolectar se mide de verdad: solo el tiempo entre una mina o una hierba y la siguiente (no las pausas), por tipo, y los planes te dicen cuántos nodos por hora sacas tú.»
- CHANGELOG en: «Your gathering pace is now measured for real: only the time between one node and the next (not your breaks), per type, and plans tell you how many nodes per hour you get.»

### 14. Recetas que aún no abres (sin el Codex de Polestar)
- Nuevo `src/Alfa_Comercio/RecetasManada.lua` (en el .toc): `AlfaComercio.MaterialesDe(item)` busca en (1) el recetario de tu cuenta (lo que Comercio guardó al abrir un oficio con cualquiera de tus personajes), (2) lo que te dijo tu manada y (3) el juego (`C_TradeSkillUI.GetRecipeSchematic` con el número de la receta, que manda sobre lo que llegó por la red).
- La manada: `AlfaComercio.PreguntarMateriales(item)` pregunta por la hermandad (`AlfaManada.Red`, tipo **«f»**: `1f|?|<item>`); el Alfa de quien tiene la receta en su cuenta contesta por susurro oculto `1f|s|<item>|<receta>|<rinde>|<m1,n1,...>` (hasta 8 materiales, una respuesta cada 5 s por persona, apagado si `manada.encargos` está apagado). Se valida y se guarda (`d.manadaRecetas`, tope 300, lo más viejo se va); `ALFA_MATERIALES` rehace el plan abierto. Sin respuesta en 20 s: «Nadie de tu manada con Alfa conectado sabe esa receta…». Frenos: una pregunta cada 15 s y la misma cosa cada 5 min.
- Conseguir: el índice lee también las recetas de la manada (`leerManada`, fuente «manada»: «Lo que lleva te lo dijo Beto, de tu manada.»); lo que no sabe dice claro «Si se fabrica, Alfa aún no sabe qué lleva: abre ese oficio una vez (con cualquiera de tus personajes) o pregúntale a tu manada.» y su tarjeta trae «Preguntar a mi manada» (`VistaConseguir.lua`).
- `/alfa confirmar`: punto `comercio.materialesManada`.
- CHANGELOG es: «"Un plan para conseguir…" ya desarma recetas que no has abierto: usa lo que vieron tus otros personajes y, si no, le pregunta a tu manada qué lleva (con "Preguntar a mi manada"). Si nadie lo sabe, te lo dice claro.»
- CHANGELOG en: «"A plan to get…" now breaks down recipes you haven't opened: it uses what your other characters saw and, if not, asks your pack what it takes (with "Ask my pack"). If nobody knows, it tells you plainly.»

## (b) Lo que no se pudo (o a medias)
- **1:** la causa de raíz del bloqueo solo se sabrá con el diagnóstico del juego real; el banco no puede reproducir el sistema de contaminación.
- **5:** el banco no tiene `SetScale` real (plan 28, de otra área): la escala se probó con marcos de mentira que dan sus coordenadas en su propia escala. Confirmarlo en el juego.
- **12:** `GetRecipeRequirements`/`GetProfessionInfoByRecipeID` son de la documentación del cliente; si Forever no da el foco, se aprende igual por el oficio (Minería = forja, Herrería = yunque) pero solo si el juego dice el oficio. Las forjas de otra facción no se ofrecen. Sin forjas conocidas en tu continente se va al instructor como antes.
- **14:** la manada solo contesta si el otro lobo tiene Alfa 1.4.5 y está conectado; las recetas de NPC que nadie abrió siguen sin saberse (se dice).
- **Ataduras a Polestar:** ninguna nueva. Los «Llévame» a la forja, al yunque y al comerciante usan la misma flecha que ya usaba Conseguir (`flecha()` → `A.Nav.SetTarget`); cuando haya navegación propia (fase 4 de PLAN-SIN-POLESTAR) se cambia solo ahí. Lo demás es del juego (`C_Map`, `C_TradeSkillUI`) o de Alfa (`AlfaManada.Red`).
- Tipo de la Red usado: **«f»** (minúscula, libre). Si el área de manada reserva letras, anotarlo.

## (c) Para CLAUDE.md
- **1.4.5 (oro):** banco: diario de la visita en `Alfa_Bolsas/Reemplazo.lua` (`R.Tocar`, `R.Diagnostico(addon, evento)`, `AlfaBolsas.DiagnosticoBanco()`): el bloqueo de `PurchaseBankTab` va a `/alfa errores` con `culpa= visita= alAbrir= toques= antes=…`. Comercio `Pestanas.lua`: `M.Recolocar` (UI_SCALE_CHANGED/DISPLAY_SIZE_CHANGED), `M.VigilarEscala()` anota lo que cruza una pestaña con `M.Escalas`. Precio del comerciante con fecha/tope/lugar (`d.comprarT`, `M.TOPE_COMPRAR`, `M.PodarComprar`, `d.comerciantesPos`, `M.MiLugar()` con `C_Map` en 0-100; `AlfaComercio.Vendedor` da `{mapa,x,y}`). `Comercio/Forjas.lua` (`AlfaComercio.Forjas/ForjaCercana`, aprende con UNIT_SPELLCAST_SUCCEEDED + `GetRecipeRequirements`). `Comercio/RecetasManada.lua` (`AlfaComercio.MaterialesDe/PreguntarMateriales/RecetasManada`, Red tipo `f`, mensaje `ALFA_MATERIALES`). Recolección: `s.activo/activoTipos/nodosTipos` (huecos hasta `R.HUECO_MAX`), `Ll.Ritmo(tipo)` → `seg, por, nodos, nodosPorHora`, `AlfaRecoleccion.TipoDe`. Conseguir: `Cs.PrecioComerciante/MejorCompra/Comparar/Forja/TextoLugar/TipoNodo`, `Cs.Ritmo(tipo)`. Prueba `prueba_145_oro.lua`.

## (d) Para probar en el juego
1. Banco: comprar una casilla con «Comprar» (o el «+»). Si el juego bloquea, `/alfa errores` debe tener la línea «el juego bloqueó PurchaseBankTab · culpa=…»: copiarla para Toxic. Luego la visita siguiente con el banco del juego.
2. Escala de la interfaz 0,8 y 1,2 (y cambiarla con la subasta abierta): la barra de Alfa y las placas del buzón bajo las pestañas; `/alfa errores` sin «la placa de … cruza».
3. Abrir un comerciante que venda Hilo grueso; `/alfa conseguir` algo que lo pida: el paso dice «Lo vende … (zona)», «Con el comerciante: …» y «Llévame» va a él.
4. Fundir una barra en una forja de Orgrimmar/Forjaz; irse a otra zona del continente; `/alfa conseguir 10 barras de cobre` → «A la forja» va a esa forja y el paso dice cuál.
5. Recolectar un rato (con pausas): `/alfa conseguir 20 menas de cobre` dice «a tu ritmo: N nodos por hora» con un número creíble.
6. Con alguien de la hermandad con Alfa 1.4.5 que sepa Alquimia: `/alfa conseguir 5 pociones…` sin Alquimia propia → «Preguntar a mi manada» → «… te dijo qué lleva» y el plan se desarma.
