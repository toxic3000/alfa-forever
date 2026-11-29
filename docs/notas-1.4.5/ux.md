# 1.4.5, área ux (mejoras 17 a 24 de docs/PLAN-1.4.4.md)

Prueba: `tools/banco/prueba_145_ux.lua` (9 pasos, 0 errores; `falla_antes.py` → «sí falla con HEAD» en los 8 pasos de mejoras).
Textos: `textos/<loc>/Alfa_1.4.5-ux.json` (20 textos × 7 idiomas; `textos.py estado` sin faltantes ni problemas).
`lenguas.py --lenguas deDE,ruRU`: de 2 textos cortados (Talentos «Оружие», Reporte «Комментарий») a 0.
Sin ataduras nuevas a Polestar (todo con APIs del juego y el Kit; lo de `motor/Alfa/Theme/Widgets.lua` es la interfaz propia).

## (a) Cada mejora

### 17. Esc borra el buscador de la ventana de Alfa
`W.SearchBox` (motor/Alfa/Theme/Widgets.lua): con algo escrito, Esc borra la búsqueda y te deja en el campo (vuelve la página al momento: `onSearch("")` → `O.SetQuery("")`); otro Esc sale del campo. Igual que el buscador del Kit desde la 1.4.0.
- ES: Esc en el buscador de Alfa borra lo que buscabas; otro Esc te saca del campo.
- EN: Esc in Alfa's search box clears what you were looking for; another Esc leaves the field.

### 18. Teclado en los menús del Kit
`K.Menu` (src/Alfa_Nucleo/Kit/Basicos.lua): abierto fuera de combate toma el teclado (`EnableKeyboard(true)` + `SetPropagateKeyboardInput(true)`); ↑/↓ mueven un cursor (salta separadores y opciones apagadas, da la vuelta), Enter elige, Esc cierra; cualquier otra tecla sigue al juego (`SetPropagateKeyboardInput(true)` en cada tecla que no es suya). Se suelta (`soltarTeclado`) al cerrar, en `OnHide` y en `PLAYER_REGEN_DISABLED` (que ya cerraba el menú); un menú abierto en combate (`alfaSinCapa`) nunca toma el teclado y en combate `OnKeyDown` no llama a nada restringido. `K.MenuCursor(d)` para quien quiera moverlo. La fila del cursor se ilumina como bajo el ratón (`l.alfaCursor` en `pintarFila`, Kit/Bloques.lua). Anotado en `tools/restringidas.json`.
- ES: Los menús de Alfa se manejan con las flechas y Enter (Esc los cierra); fuera de combate y sin quitarle ninguna tecla al juego.
- EN: Alfa's menus now work with the arrow keys and Enter (Esc closes them), out of combat and without taking any key away from the game.

### 19. «¡Copiado!» con Ctrl+C
`K.AlCopiar(editBox, ancla)` y `K.Copiado(ancla)` (Kit/Basicos.lua): con el foco y texto en el cuadro, Ctrl+C (Cmd+C) saca una pastilla «¡Copiado!» 1,6 s arriba a la derecha del cuadro (sin ratón, estrato TOOLTIP). `K.CopiasVistas()` cuenta cuántas veces salió. Puesto en `W.CopyBox` (motor), el cuadro de copiar de la temporada/Compartir de Lya (`VentanaTemporada.lua`, `Vt.CuadroCopiar`), los cuadros `soloCopiar` del reporte (`Reporte.lua`) y el de solo leer de Talentos (`Builds/Pagina.lua`). El juego no dice si el texto llegó al portapapeles: se cuenta la tecla; en el juego se confirma con `/alfa confirmar` («¡Copiado!» con Ctrl+C).
- ES: Al copiar con Ctrl+C de un cuadro de Alfa, un «¡Copiado!» te lo confirma.
- EN: When you copy from an Alfa box with Ctrl+C, a quick "Copied!" lets you know.

### 20. Pestañas angostas en ruso y alemán
- `K.AnchoEstimado(texto, tam)` (Kit/Tokens.lua): ancho por letras de verdad (minúscula latina 0,56; mayúscula 0,72; cirílica 0,68 / mayúscula 0,78; china/coreana 1,0; sin códigos de color). Medido con Inter: ruso ≈ 0,64-0,68 por letra; el piso de antes era 0,5.
- `K.Segmentos` usa ese piso y, un cuadro después (`K.Despues(0)`), si el juego ya dibujado mide más que el lugar de algún texto, se vuelve a acomodar con el último ancho y avisa a `seg.alRemedir` (opcional, para quien quiera rehacer lo de al lado). Arregla Talentos «Оружие», Enciclopedia «Питомцы»/«NPC», Rutas «Мои маршруты», Pesca «Рыбы», Reporte «Комментарий», Paisaje «Umgebung» (todos son `K.Segmentos`).
- `W.ShellTabs` (motor): la pestaña mide `max(GetUnboundedStringWidth, letras)` y se vuelve a medir un cuadro después (rehace la fila si alguna quedó angosta).
- ES: Las pestañas en ruso y alemán ya no salen cortadas, ni la primera vez que abres una página.
- EN: Tabs in Russian and German are no longer cut off, not even the first time you open a page.

### 21. «Precio sugerido» que no se salga de la pantalla (NO TOCADO: es del agente de oro)
`src/Alfa_Comercio/Vender.lua`, `crear()` ancla el panel a `AuctionHouseFrame` por fuera a la derecha (`TOPLEFT` a `TOPRIGHT` +4) y nunca lo revisa: en un monitor chico queda fuera. Arreglo exacto:
1. En `crear()`, después de `panel:SetWidth(ANCHO)`: `panel:SetClampedToScreen(true)` y quitar el `SetPoint` fijo.
2. Agregar antes de `pintar`:
```lua
-- 1.4.5 (21): a la derecha de la subasta si cabe; si no, a su izquierda; si
-- tampoco, adentro, en su esquina de arriba a la derecha (bajo sus pestañas).
local function colocar(p)
	local AH = rawget(_G, "AuctionHouseFrame")
	if type(AH) ~= "table" then return end
	p:ClearAllPoints()
	local raiz = p:GetParent() or UIParent
	local s = (AH:GetEffectiveScale() or 1) / (raiz:GetEffectiveScale() or 1)
	local der, izq = (AH:GetRight() or 0) * s, (AH:GetLeft() or 0) * s
	local ancho = raiz:GetWidth() or (GetScreenWidth and GetScreenWidth()) or 1920
	if der + 4 + ANCHO <= ancho then
		p:SetPoint("TOPLEFT", AH, "TOPRIGHT", 4, -24)
	elseif izq - 4 - ANCHO >= 0 then
		p:SetPoint("TOPRIGHT", AH, "TOPLEFT", -4, -24)
	else
		p:SetPoint("TOPRIGHT", AH, "TOPRIGHT", -8, -60)
	end
end
```
3. En `pintar(e)`, justo antes de `p:Show()`: `colocar(p)`.
Prueba sugerida: `PANTALLA_SIMULADA(1024, 768)`, subasta abierta con `AuctionHouseFrame` a la derecha; revisar que `panel:GetRight() <= 1024`. CHANGELOG: ES «El precio sugerido de la subasta ya no se sale de la pantalla en monitores chicos.» / EN «The auction house's suggested price no longer slides off the screen on small monitors.»

### 22. La misión gris, dicha en el registro
Pintar sobre las filas del registro del juego (sus botones de título) no es seguro, así que va en su cuadro de ayuda: `Gr.AlCuadro(tip)` (src/Alfa_Rutas/Grises.lua) con `hooksecurefunc(GameTooltip, "Show", …)` y `K.Enganchar(GameTooltip, "OnHide"/"OnTooltipCleared")` para soltar la marca. Solo si el dueño tiene `questID` y cuelga de `QuestScrollFrame`/`QuestMapFrame`/`QuestLogFrame`, la misión es `Gr.EsSoltable` (gris, no lista, no valiosa), fuera de combate y con `rutas.grises` prendido. Dos líneas en gris: «Misión gris: ya casi no te da experiencia» y «Clic derecho para soltarla con Alfa.». Nada se escribe en el cuadro del juego (la marca vive en una tabla débil de Alfa).
- ES: En tu registro, al pasar el ratón por una misión gris, Alfa te dice que ya casi no da experiencia y que el clic derecho la suelta.
- EN: In your quest log, hovering a grey quest now tells you it barely gives experience and that right-click drops it.

### 23. Mayús+clic pega un objeto en Encargos
`En.Pegar(link)` y `En.Campo(editBox)` (src/Alfa_Manada/Encargos.lua): `hooksecurefunc("ChatEdit_InsertLink")` y `hooksecurefunc(ChatFrameUtil, "InsertLink")` (los que existan). Si el foco del teclado es el campo de encargos (lo halla solo: el bloque de Pagina.lua con `.Que.Campo` y `.Preguntar`, o uno marcado con `En.Campo`), el enlace del objeto reemplaza lo escrito. Con el chat abierto, el juego ya lo puso en el chat y no se toca nada; solo enlaces de objeto (`|Hitem:`), nunca en combate.
- ES: En «Encargos de oficio» de La Jauría, Mayús+clic en un objeto lo pega en el campo, como en el chat.
- EN: In La Jauría's "Crafting requests", Shift+click an item to paste it into the field, just like in chat.

### 24. «Lo nuevo para ti» con todo lo de la versión
`src/Alfa_Lya/LoNuevo.lua`: cada punto lleva su `version` (los de antes, «1.4.3»); `Ln.Agregar(id, fn)` (= `AlfaLya.LoNuevoAgregar`) registra una fuente `fn(version) -> puntos` ya traducidos y con etiquetas (`clases`, `oficios`, `sanador`, `nivelMin/Max`, `modulo`, `peso`, `ver`); `Ln.Todos(version)` (= `AlfaLya.LoNuevoTodos`) junta los de Lya y los de cada fuente sin repetir texto; `Ln.Para(nil, n)` usa solo la versión de ahora (antes salían los de la 1.4.3 bajo «Lo nuevo para ti en 1.4.5»). Lya trae 4 puntos de la 1.4.5 (los de esta área). La Bienvenida (`M.LoNuevoDeVersion`, src/Alfa_Bienvenida/Notas.lua) pasa sus notas de la versión (`M.NOTAS`, su 3.er campo como etiqueta y «Ver») y los ajustes nuevos que el Núcleo sabe que llegaron en ella (`N.LoNuevo(version)` + `N.NombreAjuste`, «Nuevo en Ajustes: «…».», etiqueta = el módulo del ajuste). Se registra en `A.OnLogin`.
- Para que salga más: (1) la entrada de la 1.4.5 en `M.NOTAS` (Novedades.lua) cuando se escriban sus notas; (2) correr `tools/llegadas.py` al cerrar la versión (los ajustes nuevos de la 1.4.5 entran solos). Cualquier módulo puede sumar los suyos con `AlfaLya.LoNuevoAgregar("id", fn)` en su `A.OnLogin`.
- ES: «Lo nuevo para ti» en Hoy ahora trae lo de toda la versión (las novedades y los ajustes nuevos), elegido para tu clase, tus oficios y tu nivel.
- EN: "What's new for you" in Today now covers the whole version (the new features and the new settings), picked for your class, professions and level.

### /alfa confirmar
- `src/Alfa_Bienvenida/Confirmar145.lua` (nuevo, al final del .toc): menús con el teclado, «¡Copiado!» con Ctrl+C, Esc en el buscador, pestañas en ruso/alemán.
- Encargos.lua: «Mayús+clic para pegar un objeto en Encargos». Grises.lua: «Misión gris en el registro».

### Otros archivos
- `tools/banco/prueba_143_lya.lua`: el paso 21 pide los puntos de la 1.4.3 con `AlfaLya.LoNuevoTodos("1.4.3")` (sin lista ya solo salen los de la versión de ahora).
- `tools/restringidas.json`: `Kit/Basicos.lua|:SetPropagateKeyboardInput` revisado.
- Textos EN: Núcleo (`¡Copiado!`, al final de Textos.lua), Bienvenida, Lya (antes de `M.L`), Manada y Rutas (solo agregado al final).

## (b) Lo que no se pudo, o a medias
- 21: no tocado (dueño: agente de oro); arreglo exacto arriba.
- 22: no hay marca en las filas del registro: el juego no da un gancho seguro para pintar sus botones de título (son de un pool del juego; sus fuentes de Forever no están en `referencia/`). Va en el cuadro de ayuda.
- 19: el juego no avisa si el texto llegó al portapapeles; se cuenta Ctrl+C con el foco en el cuadro. Si en Forever el EditBox no recibe `OnKeyDown` con Ctrl+C, no sale nada (punto en `/alfa confirmar`).
- 23: `ChatEdit_InsertLink`/`ChatFrameUtil.InsertLink` no están en el banco; se probó `En.Pegar` directo (el gancho se confirma en el juego). Otros cuadros de copiar que no son de esta área (Manada/Pagina.lua, Rutas/VistaArbol.lua) pueden sumar `K.AlCopiar(e, caja)` en una línea.

## (c) Líneas para CLAUDE.md
- **1.4.5 (experiencia):** Esc en `W.SearchBox` borra y luego sale (como `K.Buscador`). `K.Menu` toma el teclado solo abierto fuera de combate (↑/↓/Enter/Esc; lo demás `SetPropagateKeyboardInput(true)`), lo suelta al cerrar y en `PLAYER_REGEN_DISABLED`; `K.MenuCursor(d)`, `l.alfaCursor` en `K.Lista`. `K.AlCopiar(e, ancla)`/`K.Copiado(ancla)` = «¡Copiado!» con Ctrl+C (`W.CopyBox` ya lo trae). `K.AnchoEstimado(texto, tam)`: piso por letras (ruso y mayúsculas más anchos); `K.Segmentos` y `W.ShellTabs` se vuelven a medir un cuadro después (`seg.alRemedir`). Misión gris en el cuadro del registro: `Gr.AlCuadro` (hook de `GameTooltip:Show`, nada escrito en el marco del juego). Encargos: `En.Pegar`/`En.Campo` con `hooksecurefunc("ChatEdit_InsertLink")`. «Lo nuevo para ti»: `AlfaLya.LoNuevoAgregar(id, fn(version))` / `AlfaLya.LoNuevoTodos(v)`; cada punto con `version`; la Bienvenida pasa `M.NOTAS` + `N.LoNuevo(v)` (`M.LoNuevoDeVersion`). Prueba `prueba_145_ux.lua`.

## (d) Qué probar en el juego
1. `/alfa confirmar`: los 6 puntos nuevos (menús con teclado, «¡Copiado!», Esc en el buscador, pestañas en ruso/alemán, Mayús+clic en Encargos, misión gris en el registro).
2. Con un menú de Alfa abierto: caminar (W), saltar, una tecla de la barra: todo debe seguir funcionando; al cerrarlo, las flechas deben girar la cámara otra vez. Entrar en combate con un menú abierto: se cierra y nada se traba.
3. En ruso: Talentos, Enciclopedia, Ruta (Mis rutas), Pesca, Paisaje y el reporte, recién entrado al juego (primera vez que se abre cada página).
4. «Lo nuevo para ti» en Hoy: que salgan puntos de la 1.4.5 (y ya no los de la 1.4.3).
