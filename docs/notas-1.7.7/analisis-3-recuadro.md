# Análisis 1.7.7 · Área 3: el objeto que empieza misiones y el recuadro (pedido 4)

Fecha: 13/12/2026. **Solo lectura:** no se cambió nada del repositorio ni del juego. Base: `main` en `4ae0cb64` (la 1.7.6 publicada).

Lo que pidió Toxic: «si cierro el recuadro, el ítem ese de las misiones se sigue quedando ahí. Entonces eso que esté como
ligado o agrupado al recuadro, para que cualquier acción le afecte a ese icono también».

Cómo leer este informe:

- **HECHO**: tiene evidencia que se puede repetir (`ruta:línea`, o el comando y lo que dijo).
- **S**: supuesto (no verificado).
- **H**: problema real, con evidencia.
- **I**: idea o molestia menor.

Rutas relativas a `C:\Users\FER15\Downloads\Alfa Forever`. `referencia/` se lee con
`git -C referencia/wow-ui-source show HEAD:Interface/AddOns/<ruta>`.

---

## 0. Resumen

- El botón del objeto (`AlfaQuestItemButton`) y sus tres hermanos (apuntar, piedra y raro) tienen hoy **dos dueñas**.
  El recuadro (`Rutas/Rastreador.lua`) decide **dónde** van. `Comodidades/Botones.lua` decide **si se ven**, pero solo
  por lo que llevan y por «Alfa oculto». **Nadie** decide «el recuadro se cerró, los botones se van».
- Al cerrar el recuadro, su `OnHide` llama `desacoplar()`, que llama `Bt.Acoplar(nil)` y luego `sueltos()`. Los botones
  **no se esconden, se sueltan**: miden 36 px, llevan su nombre al lado y van a tu lugar guardado
  (`AlfaCharDB.qol.buttonPos`). Si nunca los moviste, van a **CENTER +260, −140** (`LUGAR`). El que empieza una misión
  sigue latiendo. **Confirmado** (pedido c).
- En el juego de Toxic (lo guardado el 13/12 04:23, con la 1.7.5):
  - el recuadro está cerrado (`ui.shown = false`);
  - los botones van «dentro» (de fábrica);
  - su lugar guardado es **RIGHT −367, +223**;
  - lleva **4 objetos que empiezan misión y ha tocado 0** desde el botón.

  Es justo lo que describe: cada vez que entra, el objeto flota a la derecha de la pantalla.
- Falla en **6 de 18** estados del recuadro: la ×, la × en plena pelea, el atenuado, la mazmorra, ocultar Alfa (o Zen) y
  entrar al juego con el recuadro cerrado. La mazmorra **contradice la ayuda del ajuste**, que dice que se ocultan «la
  guía, sus botones y sus avisos».
- **Origen:** la regla «los botones van con la guía» está escrita en la base (`Capa.lua:106-107`, `Interfaz.lua:93-95`;
  el evento `GUIDE_SHOWN` no tiene oyentes en `src/`). El motor de antes la cumplía. Se perdió en la reescritura de la
  1.5.0 (`local visible = not N.Oculto()`). Después la 1.7.0 escribió lo contrario («sin él, sueltos») y lo dejó fijo en
  una prueba (`prueba_170_acciones.lua:333-337`).
- **Recomendación: una sola dueña** en `Botones.lua`, con cuatro estados:
  - **dentro**: el recuadro está a la vista;
  - **guardados**: lo cerraste, estás en una mazmorra, Alfa está oculto o entraste con él cerrado;
  - **quietos**: el recuadro se escondió solo por la pelea;
  - **sueltos**: apagaste «Dentro del recuadro».

  Guardar es **esconder sin borrar la acción**, así que la tecla sigue sirviendo. En pelea el juego no deja esconder un
  botón seguro: se quedan donde estaban (tenues, si se aprueba) y se guardan al terminar, sin saltar. No hacen falta
  marcos seguros nuevos, manejadores seguros, ajustes nuevos ni migración.

---

## 1. El ciclo completo (pedido a)

### 1.1 Las piezas

| Pieza | Dónde | Qué hace | Evidencia |
|---|---|---|---|
| Los 5 botones | `src/Alfa_Comodidades/Botones.lua` | `AlfaQuestItemButton` (objeto), `AlfaHearthButton` (piedra), `AlfaTargetButton` (apuntar), `AlfaRareButton` (raro) y `AlfaStepButton` (solo tecla). Todos son `SecureActionButtonTemplate` e **hijos de UIParent**, no del recuadro | `Botones.lua:8-20`, `509`, `826-886` |
| Qué lleva el del objeto | `Bt.Repasar` | Primero lo del paso (`Bt.Objeto()`). Si no hay, lo que empieza una misión (`M.Empieza.Actual()`), con un borde que late (`Bt.Brillo`, 0,6 s) | `Botones.lua:913-921`, `713-737` |
| Lo que empieza una misión | `src/Alfa_Comodidades/Empieza.lua` | Revisa las bolsas: `GetContainerItemQuestInfo` (questID sin `isActive`), `AlfaDatos.Elegible` y el nivel del objeto. Guarda `AlfaCharDB.qol.questLoot = {seen, used, seq}`. Solo deja el botón si lo usas ahí (PostClick → `Em.Usado`), si tomas la misión o si el objeto sale de tus bolsas | `Empieza.lua:3-8`, `89-130`; `Botones.lua:835-838` |
| El paso | `src/Alfa_Comodidades/Paso.lua` | `Pa.Actual/Abiertos/AlCambiar`, sobre `AlfaGuia.PasoVivo()` | (todo el archivo, 107 líneas) |
| Ajustes | `Calidad.lua`, `Opciones.lua` | `qol.buttonDock` (prendido de fábrica), `qol.itemButton`, `qol.questLoot`, `qol.buttonScale` («Cuando van sueltos»). `buttonPos` se guarda por personaje | `Calidad.lua:56`; `Opciones.lua:63-94`; `Botones.lua:295-298` |
| Decoración | `src/Alfa_Rutas/ObjetoMision.lua` | La etiqueta «Nombre · 2 de 5», el aro y el halo (más chicos si `alfaDentro`). Solo trabaja si `b:IsShown()` | `ObjetoMision.lua:150-151`, `257`, `271-273` |
| El recuadro | `src/Alfa_Rutas/Rastreador.lua` | `AlfaRastreador`, hijo de la capa de Alfa (`K.Raiz()` = N.Capa) | `Rastreador.lua:2180`; `Kit/Tokens.lua:1973` |
| «Dónde», dentro | `acoplar()` | En cada pintada de la fila «Ahora» llama `C.Acoplar(F, PAD, ui.yAhora)`. Botones los pone en coordenadas de la pantalla (no anclados al recuadro), a 28 px y sin etiqueta | `Rastreador.lua:1974-1978`, `1997-2034`; `Botones.lua:341-364`, `392-403` |
| «Dónde», fuera | `desacoplar()` | Corre en el `OnHide` del recuadro. Llama `C.Acoplar(nil)`, salvo en pelea con `ui.shown ~= false` | `Rastreador.lua:2511-2514`, `1983-1988` |
| «Si se ven» | `Bt.Repasar()` | `visible = not N.Oculto()`. Cada botón se muestra si lleva algo | `Botones.lua:912`, `628-637`, `679-694`, `762-771` |
| Pelea | `N.FueraDeCombate(clave, fn)` | Fuera de pelea corre al momento. En pelea espera y se reparte al terminar (20 cosas por cuadro o 4 ms) | `Nucleo.lua:902-935` |
| Cuándo se ve el recuadro | `Rs.DebeVerse()` | Depende de `ui.shown`, de la pelea con `ui.combat = "hide"` y de estar en una instancia con `ui.instance = "hide"` (de fábrica), salvo que lo abras ahí | `Rastreador.lua:4242-4249`; `Interfaz.lua:27-29` |
| Ocultar Alfa o Zen | `B.Ocultar` | `capa:SetShown(false)` y luego `ALFA_HIDDEN`, que hace que `Bt.Pronto` repase al cuadro siguiente | `Capa.lua:79-80`, `115-125`; `Botones.lua:962-968`, `996` |

### 1.2 Clic en la × fuera de pelea, paso a paso

1. `c.Cerrar` llama `Rs.OcultarConAviso()` (`Rastreador.lua:2221`). Eso es `Rs.Ocultar()` = `N.PonerAjuste("ui.shown", false)`
   (`:548-550`) más el aviso «Guardé tu guía» con «Mostrarla» (`:554-560`). La tecla de la guía, `/alfa guia` y el menú
   también terminan en `ui.shown = false`.
2. `SETTING_CHANGED ui.shown` llama `revisarVentana()` (`:4338-4340`). Como `Rs.DebeVerse()` da false, `pedidoVentana`
   hace `F:Hide()` (`:4268`).
3. El `OnHide` llama `desacoplar()` (`:2511-2514`). Como no estás en pelea, llama `C.Acoplar(nil)`
   (`Opciones.lua:328` → `Botones.lua:398-400`), que deja `dentro = nil` y llama `acomodar()`.
4. `acomodar()` llama `N.FueraDeCombate("comodidades.botones.lugar", ponerLugar)`, que corre al momento. `ponerLugar()`
   no tiene marco, así que llama `sueltos()` (`Botones.lua:366-382`, `327-338`):
   - el lugar es `lugarGuardado()` = `buttonPos`, o si no hay, `LUGAR = {"CENTER","CENTER",260,-140}` (`:52`, `:295-298`);
   - la escala es `qol.buttonScale` y el tamaño, 36 px;
   - la etiqueta se ve (`:379`).
5. Nadie los esconde: `Bt.Repasar` solo mira lo que llevan y `N.Oculto()` (`:912`). El objeto que empieza una misión
   sigue con su borde latiendo (`:920`).

**Pedido c, confirmado:** `desacoplar()` los deja en `LUGAR` (CENTER +260, −140) **si nunca los moviste**. Si los moviste
(antes de la 1.7.0, o con «Dentro del recuadro» apagado), van a `buttonPos`. En el juego de Toxic eso es
**RIGHT −367, +223**.

### 1.3 Entrar al juego con el recuadro cerrado (el caso de Toxic)

El recuadro se arma escondido (`F:Hide()` al construirlo, `Rastreador.lua:2515`). Nunca se mostró, así que no hay
`OnHide` ni `acoplar()`. `dentro` empieza en `nil`, y `armar()` llama `acomodar()` y luego `sueltos()`
(`Botones.lua:884`). Por eso, **desde que entras**, todo botón que lleve algo sale suelto.

Ninguna escena del banco entra con el recuadro cerrado: todas llaman `Rs.Mostrar()` después de `T.Entrar()`
(`prueba_170_acciones.lua:40`).

### 1.4 Lo que lee el juego de Toxic (solo lectura)

- `python -I -X utf8 tools/leer_juego.py --detalle`: «Instalada: la 1.7.6. Todavía no la juegas: lo último guardado es de
  la 1.7.5.», «Personajes con Alfa: 1 (guerrero 37).» No hay errores ni bloqueos con la 1.7.5.
- El script de solo lectura
  `C:\Users\FER15\AppData\Local\Temp\claude\s\000783018772\scratchpad\analisis-1.7.7\leer_ajustes_botones.py` (lee el
  WTF con lupa, sin nombres) da:
  - `AlfaDB.settings`: `ui.shown = False`, `ui.compact = True`, `qol.buttonDock = None` (o sea, el de fábrica: prendido);
  - `ui.combat` y `ui.instance` también en `None` (de fábrica: «show» y «hide»);
  - personaje: `buttonPos = RIGHT, RIGHT, -367.0, 223.0`, `questLoot.seen = 4`, `used = 0`; Alfa no está oculto
    (`hidden = None`).
- `seen` solo guarda los objetos que **siguen en las bolsas** y empiezan una misión que puedes tomar (`Empieza.lua:105-112`).
  Así que al salir había 4 de esos objetos en sus bolsas, y ninguno se usó desde el botón.

---

## 2. Tabla: estado del recuadro y lo que hace cada botón hoy (pedido b)

«Botones» son el del objeto (con lo que empieza una misión), el de apuntar, la piedra y el raro, cuando llevan algo.

| # | Estado o acción | El recuadro | Los botones hoy | ¿Van con el recuadro? | Evidencia |
|---|---|---|---|---|---|
| 1 | Abierto, con paso | Fila «Ahora» | Dentro, 28 px, sin etiqueta, de derecha a izquierda. La fila dice qué hace el más útil («Empieza una misión: X» va primero) | Sí | `Botones.lua:341-364`, `428-449`; `prueba_170_acciones.lua:86-128` |
| 2 | Abierto, sin paso o sin guía | «A la mano» | Dentro | Sí | `Rastreador.lua:2010`; `prueba_170_acciones.lua:185` |
| 3 | Plegado | Cabecera y fila | Dentro (la fila solo con botones) | Sí | `Rastreador.lua:3805` (`pintarAhora(..., false, true)`) |
| 4 | Movido (arrastre, `/alfa acomodar`) | Se mueve | Lo siguen cada cuadro. En pelea, con botones, no deja moverlo | Sí | `Rastreador.lua:2046-2057`; prueba «mover el recuadro los lleva» |
| 5 | Otra escala, ancho, vista o dos pantallas | | Lo siguen (escala efectiva, esquina de la pantalla) | Sí | `Botones.lua:342`, `354`; pruebas de «36 combinaciones» y «dos pantallas» |
| 6 | En pelea, con el recuadro a la vista | Clavado | No se mueven y nada se bloquea | Sí | `Rastreador.lua:2059-2077`; `prueba_170_acciones.lua:199+` |
| **7** | **Cerrado con la ×, su tecla o `/alfa guia`, fuera de pelea** | Escondido, con el aviso «Guardé tu guía» | **Se sueltan**: 36 px, con nombre, en `buttonPos` o CENTER +260, −140. El que empieza una misión late | **NO** (lo que reporta Toxic) | §1.2; `prueba_170_acciones.lua:333-337` lo exige |
| **8** | **Cerrado con la × en plena pelea** | Se esconde al momento (no es protegido) | Se quedan donde estaban, sin recuadro alrededor. Al acabar la pelea **saltan** al lugar suelto | **NO** | `Rastreador.lua:1986` (con `ui.shown` ya en false no regresa) → `Botones.lua:398-400` → `Nucleo.lua:918-933` (espera) |
| 9 | Escondido por la pelea (`ui.combat` = «Ocultar») | Vuelve al acabar | Se quedan donde los usas (decisión de la 1.7.0) | Sí, por diseño (duda 3) | `Rastreador.lua:1981-1986`; `prueba_170_acciones.lua:346-353` |
| **10** | **Atenuado en la pelea (`ui.combat` = «Atenuar»)** | Al 35 % y sin ratón | Al 100 %: no son hijos del recuadro y `bajarRaton` se salta lo protegido | **NO** (en parte) | `Rastreador.lua:1920`, `1931-1946` |
| **11** | **Mazmorra, banda o campo (`ui.instance` = «Ocultar», de fábrica)** | Escondido al entrar | **Se sueltan** (fuera de pelea). La ayuda del ajuste dice que se ocultan «la guía, sus botones y sus avisos» | **NO** (contradice su ayuda) | `Rastreador.lua:4242-4249`, `4329-4339`; `motor/Alfa/UI/Options.lua:477` |
| **12** | **Ocultar Alfa (`/alfa ocultar`, botón, Zen)** | Se esconde la capa | En el juego (S): el `OnHide` del recuadro los suelta en ese mismo cuadro, y `Bt.Repasar` los esconde en el siguiente **borrándoles la acción**, así que su tecla deja de servir | **NO**: un cuadro suelto (S) | `Capa.lua:79-80`, `115-125`; `Rastreador.lua:2511-2514`; `Botones.lua:912-922`, `962-968`, `628-637` |
| 13 | Ocultar Alfa en pelea | | Se quedan hasta que acaba la pelea y luego se esconden | Sí (límite del juego) | `Rastreador.lua:1986`; `Botones.lua:630` |
| 14 | Volver a abrirlo | Vuelve | Entran | Sí | `prueba_170_acciones.lua:338-339` |
| **15** | **Entrar al juego con el recuadro cerrado** | No se arma a la vista | Sueltos desde el primer cuadro | **NO** (es el caso de Toxic) | §1.3 |
| 16 | En grifo | Sigue | El que empieza una misión no sale, y la tecla del paso no usa objetos | Sí | `Botones.lua:916`, `787` |
| 17 | Muerte, fantasma, vehículo | Sin cambio | Sin cambio (`PLAYER_CONTROL_*` hace que repasen) | Sin evidencia de fallo | `Botones.lua:988-989`; no hay `PLAYER_DEAD` en Botones.lua ni en Rastreador.lua |
| 18 | «Dentro del recuadro» apagado | | Siempre sueltos (lo eligió el jugador) | Sí, por diseño | `Botones.lua:393`, `1000-1003` |

**Base del KPI principal: en 6 de 18 estados (7, 8, 10, 11, 12 y 15) el botón no va con el recuadro.**

---

## 3. Causa raíz (pedido c, con la fórmula del problema)

- **Proceso:** el jugador sigue la guía con el recuadro y lo cierra (con la ×, su tecla o `/alfa guia`), o el juego lo
  guarda solo (mazmorra, Alfa oculto), o entra al juego con él cerrado.
- **Síntoma:** el objeto que empieza una misión (y apuntar, piedra o raro, si llevan algo) se queda en pantalla. Ahora va
  suelto, más grande (36 en lugar de 28 px), con su nombre al lado y latiendo.
- **Evidencia (H):**
  - la cadena de §1.2 y §1.3;
  - la prueba de la 1.7.0 lo exige (`prueba_170_acciones.lua:333-337`: después de `Rs.Ocultar()` pide
    `b:IsShown() and b:GetWidth() == 36 and b.Etiqueta:IsShown()`);
  - la ayuda de `qol.buttonDock` lo dice: «Apagado (o con el recuadro cerrado), sueltos en la pantalla»
    (`Opciones.lua:64`);
  - lo guardado de Toxic: recuadro cerrado, `buttonPos` RIGHT −367, +223 y 4 objetos que empiezan misión.
- **Impacto:**
  - rompe el «nada flotando» de la 1.7.0 justo para quien cierra el recuadro (R6 midió «Sueltos: 1 a 4 → 0», pero solo
    con el recuadro abierto: `docs/notas-1.7.0/ruta-y-recuadro.md:116`);
  - a Toxic le pasa en **cada sesión**, porque entra con el recuadro cerrado;
  - en mazmorras contradice la ayuda de `ui.instance`;
  - el latido del borde llama la vista todo el tiempo.
- **Solución actual y su límite:** hoy, para quitarlo, hay que apagar «Lo que empieza una misión» (y perderlo también con
  el recuadro abierto), apagar cada botón, o ocultar Alfa entero, que además apaga la tecla. Todo o nada. La 1.7.0 lo
  dejó «suelto, a la mano» a propósito, para que nadie perdiera los botones. Ese era el límite: no preguntó si quien
  cierra el recuadro los quiere.
- **Hipótesis de causa (verificada en el código):** hay dos dueñas.
  - El **recuadro** decide dónde (`acoplar`/`desacoplar`) y **Botones** decide si se ven, solo por lo que llevan y por
    `N.Oculto()`.
  - La regla «los botones van con la guía» está en la base pero nadie la usa:
    - `Capa.lua:106-107`: «Lo que va con la guía (la ventana, los botones de acción...): visible si Alfa no está oculto
      y la ventana de guía está prendida»;
    - `Interfaz.lua:93-95` dice lo mismo, y `Interfaz.lua:96-105` emite `GUIDE_SHOWN`;
    - `grep -rn '"GUIDE_SHOWN"' src` no encuentra oyentes;
    - `B.GuiaVisible()` solo lo usan `Nav/Alerts.lua:316`, `Interfaz.lua:102/106` y `Options.lua:1263`.
  - El motor de antes la cumplía: los botones iban con la ventana de guía, la mazmorra se los llevaba y la pelea no
    (`upstream/polestar-0.3.7.2/Polestar/Core/Init.lua:646-650`, `QoL/Buttons.lua:1733-1740`; leído solo como idea).
  - La reescritura propia de la 1.5.0 la cambió a `local visible = not N.Oculto()`
    (`git show 18a31152:src/Alfa_Comodidades/Botones.lua`, línea 719).
  - La 1.7.0 escribió lo contrario como regla: el comentario de `Botones.lua:313-316`, la ayuda y la prueba.

---

## 4. Diseño: una sola dueña (pedido d)

### 4.1 Lo que el juego no deja hacer, y lo que sí

| Herramienta | ¿Sirve? | Por qué | Evidencia |
|---|---|---|---|
| `Show/Hide/SetShown/SetPoint/ClearAllPoints/SetScale/EnableMouse/SetAttribute` sobre un botón seguro **en pelea** | No | Son funciones protegidas: dan `ADDON_ACTION_BLOCKED` | `SimpleFrameAPIDocumentation.lua`: Hide `:687-689`, SetShown `:1484-1486`, SetScale `:1472-1474`, Show `:1539-1541`; `SimpleScriptRegionAPIDocumentation.lua:73-76` (EnableMouse); `SimpleScriptRegionResizingAPIDocumentation.lua:22-24`, `135-137`; banco: `mock.lua:786-889` |
| Hacer los botones **hijos del recuadro** (como el ObjectiveTracker) | No | Un marco con un hijo protegido queda protegido: el recuadro ya no podría esconderse, moverse, plegarse ni crecer en pelea | `Botones.lua:313-319`; `mock.lua:843-861` (`heredar`); `fiel.lua:41-43` |
| `RegisterStateDriver(f, "visibility", ...)` | No, para esto | Solo entiende condiciones de macro (`[combat]`, `[mounted]`…) por `SecureCmdOptionParse`. No existe «[el recuadro está abierto]» | `Blizzard_RestrictedAddOnEnvironment/SecureStateDriver.lua:95-117` |
| `SecureHandlerStateTemplate` + una × segura (`SecureHandlerClickTemplate`) | Técnicamente sí, en pelea | La × pasaría a ser un botón seguro encima del recuadro. Lo mismo que obliga a soltar `K.Seguro` en pelea (`Kit/Basicos.lua:1995-2069`, `K.Seguro` en `:2045`, se suelta en pelea en `:2034`). Código restringido que el banco no corre. Es más pieza que problema | ver opción C |
| `SetAlpha` en pelea | **Sí** | No es protegida | `SimpleFrameAPIDocumentation.lua:1134-1143` (sin `IsProtectedFunction`); `SimpleRegionAPIDocumentation.lua:123-126` |
| Alfa 0 en pelea con el clic vivo (invisible) | No | Sería un marco invisible que atrapa clics, el bug de la 1.4.1. Y quitarle el ratón (`EnableMouse`) es protegido | `CLAUDE.md` 1.4.1; `Kit/Raton.lua` |
| `PLAYER_REGEN_DISABLED` | Sí, un instante | Llega antes del candado: ahí todavía se puede tocar lo protegido | `Rastreador.lua:1921-1926`; `mock.lua:767-780` |
| `N.FueraDeCombate(clave, fn)` | **Sí** | Lo que se pide en pelea espera y corre al terminar, en orden | `Nucleo.lua:902-935` |

### 4.2 Los estados (una sola dueña: `Comodidades/Botones.lua`)

| Estado | Cuándo | Qué hace cada botón |
|---|---|---|
| **dentro** | «Dentro del recuadro» prendido y el recuadro a la vista con su fila «Ahora» | Igual que hoy |
| **guardados** | «Dentro del recuadro» prendido y el recuadro **no** a la vista, por cualquier razón que no sea solo la pelea: lo cerraste, mazmorra, Alfa oculto, Zen, entraste con él cerrado o todavía no se pinta | `Hide()` **sin borrar su acción** (`type`/`item`/`macrotext` se quedan), así que su tecla sigue sirviendo. No se mueven. Con Alfa oculto se borra la acción, igual que hoy (sin cambio) |
| **quietos** | Escondido **solo** por la pelea (`ui.combat` = «Ocultar») | No se tocan, igual que hoy («ahí es donde los usas») |
| **sueltos** | «Dentro del recuadro» apagado | Igual que hoy: `buttonPos` o `LUGAR`, 36 px, con etiqueta |

Reglas:

1. **El estado se calcula con lo que hay ahora, no con la historia de eventos.** Las entradas son `Ca.On("buttonDock")`,
   `dentro` (lo que dijo el recuadro en su última pintada), `quieto` (lo que dijo al esconderse por la pelea) y
   `N.Oculto()`. Si no es ni dentro, ni quieto, ni suelto, es **guardados**. Ese es el estado seguro: nada flota. Con eso,
   entrar con el recuadro cerrado y cualquier razón futura para esconderlo caen solos en «guardados».
2. **El recuadro solo informa.** Sigue llamando `C.Acoplar(F, x, y)` al pintar. Al esconderse llama `C.Acoplar(nil)` con
   una marca de «solo por la pelea»:
   `quieto = enPelea() and N.Ajuste("ui.shown") ~= false and N.Ajuste("ui.combat") == "hide" and not N.Oculto()`.
   Hoy `desacoplar()` regresa sin avisar (`Rastreador.lua:1986`).
3. **Separar «lleva algo» de «se ve».** Hoy `b:IsShown()` significa las dos cosas en:
   - `Bt.Acciones` (`Botones.lua:434`), `cambioLoQueSeVe` (`:458`) y `enElRecuadro` (`:345`);
   - `ObjetoMision.lua:151`, `257`, `273`;
   - el objeto en la tarjeta del recuadro (`Rastreador.lua:1440`, `1453`).

   Hace falta un campo propio (por ejemplo `b.alfaLleva`): `Show` solo si lleva algo y no está guardado. La firma que
   avisa `ALFA_BOTONES` se arma con lo que llevan, para que al reabrir el recuadro la fila salga bien al primer cuadro.
4. **En pelea:** todo cambio de lugar y de visibilidad va por `N.FueraDeCombate` (como hoy, una clave por botón). Al
   guardarse no se mueven: al acabar la pelea se esconden **donde estaban**, sin saltar al lugar suelto. `SetAlpha` sí
   puede ir al momento (opcional, candidato C2): tenues mientras esperan, y nunca por debajo de 0,5.
5. **Nada nuevo en el juego:** ni marcos nuevos, ni plantillas seguras, ni `SecureHandler`, ni ajustes nuevos, ni
   migración (la siguiente libre sería la 15: `Momentos.lua:1655` usa la 14).

Esbozo (para quien lo haga; no es código final):

```lua
-- Botones.lua (1.7.7): una sola dueña. El recuadro solo dice cómo está.
local quieto = false -- el recuadro se escondió solo por la pelea: se quedan donde los usas
local function estadoBotones()
	if not Ca.On("buttonDock") then return "sueltos" end
	if dentro then return "dentro" end
	if quieto then return "quietos" end
	return "guardados" -- lo cerraste, mazmorra, Alfa oculto, entraste con él cerrado, aún sin pintar
end
-- ponerObjeto/ponerBlanco/ponerRaro: la acción, siempre; verse, solo si lleva algo y no está guardado.
--   b.alfaLleva = x ~= nil ; b:SetShown(b.alfaLleva and estadoBotones() ~= "guardados")   (por N.FueraDeCombate)
-- ponerLugar(): "dentro" -> enElRecuadro(...); "sueltos" -> sueltos(); "guardados" y "quietos" -> no se mueven.

-- Rastreador.lua, desacoplar():
--   local soloPelea = enPelea() and N.Ajuste("ui.shown") ~= false and N.Ajuste("ui.combat") == "hide" and not N.Oculto()
--   C.Acoplar(nil, nil, nil, soloPelea)
```

### 4.3 Compatibilidad

- **«Dentro del recuadro» apagado:** sin cambios. Siguen sueltos aunque cierres el recuadro (duda 6).
- **Quien cerraba el recuadro y usaba los botones sueltos** (S: no hay datos de otros jugadores): los pierde de vista,
  aunque sus teclas siguen sirviendo. Para ellos, el candidato C4: el aviso de la × lo dice y ofrece «Botones sueltos»
  con un clic.
- **Sin migración, a propósito.** Una migración del tipo «si `ui.shown` es false, apaga `buttonDock`» le caería al propio
  Toxic (su juego cumple esa condición) y le devolvería justo lo que pidió quitar. Se probó la idea con la Inversión y se
  descartó.
- **Textos:**
  - la ayuda de `qol.buttonDock` cambia (≤ 200 letras, en 10 idiomas, con `python -I tools/renombrar_texto.py`; luego
    `textos.py generar` y `tools/indice_ajustes.py`, porque cambia un ajuste de una página propia). Propuesta: «Apuntar,
    usar el objeto y lo que empieza una misión van en el recuadro, en la línea «Ahora», y se guardan con él (su tecla
    sigue sirviendo). Apagado, sueltos en la pantalla.»;
  - `qol.buttonScale` («Cuando van sueltos») sigue siendo cierto;
  - la ayuda de `ui.instance` no cambia: ahora el código la cumple.

### 4.4 Idea de Blizzard (solo como idea)

El `ObjectiveTracker` pone su botón del objeto (`QuestObjectiveItemButtonTemplate`, un `Button` normal) **dentro del
bloque de la misión**, con `block:AddRightEdgeFrame` (`Blizzard_QuestObjectiveTracker.lua:9`, `312`;
`Blizzard_ObjectiveTrackerBlock.lua:347`). Así vive y muere con el rastreador. El objeto lo usa con
`UseQuestLogSpecialItem` (`Blizzard_ObjectiveTrackerShared.lua:102`), una función protegida que solo el código seguro de
Blizzard puede llamar.

Alfa no puede copiar ese modelo: un addon que la llame queda bloqueado, y un botón seguro dentro del recuadro lo volvería
protegido. Lo que sí se toma es la idea: el botón **es parte del recuadro** en lo que se ve y en lo que dura. La 1.7.0 ya
logró lo primero; falta lo segundo.

---

## 5. ¿Se puede usar el objeto con el recuadro cerrado? (pedido e)

- **Hoy**, con el recuadro cerrado y «dentro» prendido, el botón queda suelto y a la vista: sirven el ratón y la tecla.
  Con Alfa oculto, `Bt.Repasar` le borra la acción (`SetAttribute("type", nil)`, `Botones.lua:632-635`) y su tecla no
  hace nada.
- **Propuesta:** «guardados» = `Hide()` **sin borrar atributos**. La tecla «Usar el objeto de misión»
  (`CLICK AlfaQuestItemButton:LeftButton`, `Bindings.xml:40`; su nombre en `Teclas.lua:133`) sigue usando lo que lleva,
  sea lo del paso o lo que empieza una misión. Su `PostClick` sigue marcando `Em.Usado` (`Botones.lua:835-838`). Lo mismo
  para apuntar, piedra y raro (`Bindings.xml:41-43`; `Teclas.lua:134-136`). El aviso de raros ya enseña la tecla
  (`Rares/Toast.lua:257`) y seguiría diciendo la verdad.
- **Por qué debería servir (S fuerte):**
  - la tecla hace clic en el botón por su nombre, y `SecureActionButton_OnClick` / `PerformAction` no revisan si se ve
    (`Blizzard_FrameXML/SecureTemplates.lua:729-757`, `759-823`);
  - Alfa ya depende de esto desde la 1.5.0: `AlfaStepButton` vive siempre escondido (`tecla:Hide()`,
    `Botones.lua:860-862`) y solo existe para su tecla (`Bindings.xml:44`).

  Pero no está anotado como visto en el juego: candidato C6 (`/alfa confirmar`).
- **Plan B**, si el juego no lo hiciera: «guardados» = `SetAlpha(0)` más `EnableMouse(false)`, puestos fuera de pelea, en
  lugar de `Hide()`. No atrapa clics y la tecla sirve.
- **`AlfaStepButton`: sin cambios.** Su tecla hace «lo primero que se puede hacer del paso» (`Bt.AccionPaso`,
  `Botones.lua:779-802`) y no depende del recuadro. **No** se le agrega «empezar la misión del objeto»: la tecla del paso
  no debe empezar una misión que no es del paso.

---

## 6. Banco (pedido f)

### 6.1 Escenas que hoy tocan esto

- `tools/banco/prueba_170_acciones.lua`: dentro, orden, la fila dice qué hace cada uno, pelea sin bloqueos, pegado al
  borde, mover, dos pantallas. **Su PASO «sin el recuadro andan sueltos, y al volver entran» (`:333-355`) exige lo de
  hoy:** hay que reescribirlo.
- `tools/banco/prueba_170_azar.lua`: juega al azar y revisa que los botones a la vista queden dentro del recuadro, pero
  solo con el recuadro a la vista (`:171-177`). No tiene jugada «cerrar el recuadro» (su «cerrar mi guía» cierra
  pestañas: `:381-385`) ni «ocultar Alfa».
- `tools/banco/prueba_150_comodidades.lua` (lo que lleva cada botón; en pelea espera: `:79-118`) y
  `tools/banco/prueba_150_o3a.lua` (los nombres de las teclas: `:43-47`).
- **Ninguna** entra con el recuadro cerrado, prueba la mazmorra con los botones dentro, ni oculta Alfa con ellos dentro.

### 6.2 Lo que el banco no imita

- El banco esconde un marco y solo le avisa a él: `Frame:Hide()` hace `if was then fire(self, "OnHide") end`
  (`tools/banco/mock.lua:318-322`; `Show`, en `:313-317`).
- En el juego (S, es el comportamiento normal), esconder la capa le avisa con `OnHide` al recuadro que estaba a la vista.
  Por eso el destello de la fila 12 **no se puede ver en el banco**.
- **Propuesta:** `BANCO_ONHIDE_HIJOS=1`, por cabecera de escena (en `tools/banco/fiel.lua` o en `mock.lua`): `Show`/`Hide`
  de un marco avisan `OnShow`/`OnHide` a los hijos y nietos que tenían `_shown` y cuya visibilidad cambió. Primero solo
  para quien lo pida, para no mover 300 escenas. Después se mide con todo el banco antes de volverlo parte de `BANCO_FIEL`.
- **Lo demás sí lo imita:**
  - funciones protegidas en pelea y su herencia (`mock.lua:786-889`: `FUNCIONES_PROTEGIDAS`, `heredar`, `BLOQUEOS_BANCO`);
  - el instante de `PLAYER_REGEN_DISABLED` antes del candado (`mock.lua:767-780`);
  - `SetAlpha` libre;
  - `Click()` dispara PreClick, OnClick y PostClick sin mirar si se ve (`mock.lua:461`).

### 6.3 La escena nueva, que hoy falla: `tools/banco/prueba_177_recuadro_botones.lua`

Usa el mundo de `ruta170.lua` (`R170`) y el mismo objeto que empieza una misión que ya usa `prueba_170_acciones`
(`T.bolsa[3] = { id = 4056, ... }`). `T.Entrar` respeta un `AlfaDB` puesto antes (`ruta170.lua:85-88`). Los ajustes se
guardan anidados por puntos (`motor/Alfa/Base/Ajustes.lua:41`, `65`).

```lua
-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.7: los botones van con el recuadro.
-- Toxic, 13/12: «si cierro el recuadro, el ítem ese de las misiones se sigue quedando ahí».
PRUEBA_AREA("1.7.7 recuadro y botones")
dofile("tools/banco/ruta170.lua")
local T = R170
T.bolsa[3] = { id = 4056, nombre = "Nota incinerada", mision = 624 } -- empieza una misión
AlfaDB = { settings = { ui = { shown = false } } }                  -- entra con el recuadro cerrado, como Toxic
local N = T.Entrar()
local Ru, Co = T.Ru, NS_OF("Alfa_Comodidades")
local Rs, Bt = Ru.Rastreador, Co.Botones
local function bloqueos() return #(rawget(_G, "BLOQUEOS_BANCO") or {}) end
local B0 = bloqueos()
local candado, lock = false, InCombatLockdown
InCombatLockdown = function() return candado or lock() end
local function pelear() FIRE_EVENT("PLAYER_REGEN_DISABLED") candado = true end
local function calmar() candado = false FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(2) end
local function it() return _G.AlfaQuestItemButton end
local function pintar() Bt.Repasar() RUN_TIMERS(2) Rs.Pintar() RUN_TIMERS(1) end
local function guardado(donde)
  REVISA(not it():IsShown(), donde .. ": el botón sigue a la vista sin el recuadro")
  REVISA(it():GetAttribute("type") == "item" and it():GetAttribute("item") == "item:4056",
    donde .. ": se le borró la acción (su tecla ya no lo usaría)")
end

PASO("entras con el recuadro cerrado: nada suelto", function()                  -- HOY FALLA
  Bt.Repasar() RUN_TIMERS(2)
  REVISA(not Rs.Visible(), "la escena no entró con el recuadro cerrado")
  guardado("al entrar")
end)

PASO("abrirlo los mete; la × los guarda; abrirlo otra vez, dentro", function()  -- la × HOY FALLA
  Rs.Mostrar() pintar()
  REVISA(it():IsShown() and Bt.Dentro(), "abierto, el objeto no entra a la fila")
  Rs.OcultarConAviso() RUN_TIMERS(2)
  guardado("con la ×")
  Rs.Mostrar() pintar()
  REVISA(it():IsShown() and it().alfaDentro, "al volver no entra")
end)

PASO("la × en plena pelea: nada se mueve ni se bloquea; al terminar, guardados sin saltar", function() -- HOY FALLA
  local l, b = RECT_PANTALLA(it())
  pelear() Rs.OcultarConAviso() RUN_TIMERS(2)
  local l2, b2 = RECT_PANTALLA(it())
  REVISA(l2 == l and b2 == b, "en la pelea el botón se movió")
  calmar()
  guardado("al terminar la pelea") -- hoy: suelto en buttonPos o CENTER +260,-140
  Rs.Mostrar() pintar()
end)

PASO("la mazmorra que guarda el recuadro también guarda los botones", function() -- HOY FALLA
  CON(_G, { IsInInstance = function() return true, "party" end }, function()
    FIRE_EVENT("PLAYER_ENTERING_WORLD") RUN_TIMERS(3)
    REVISA(not Rs.Visible(), "en la mazmorra el recuadro no se guardó (ui.instance de fábrica)")
    guardado("en la mazmorra")
    Rs.Mostrar() pintar() -- abrirlo ahí lo deja abierto ahí
    REVISA(it():IsShown() and it().alfaDentro, "abierto en la mazmorra, no entra")
  end)
  FIRE_EVENT("PLAYER_ENTERING_WORLD") RUN_TIMERS(3) pintar()
end)

PASO("ocultar Alfa: ni un cuadro suelto", function()                           -- HOY FALLA
  local F = T.Recuadro()
  N.Ocultar(true)
  if not BANCO_ONHIDE_HIJOS and F:IsShown() then FIRE(F, "OnHide") end -- (el juego avisa al recuadro al esconder la capa)
  REVISA(not (it():IsShown() and not it().alfaDentro), "al ocultar Alfa se soltó un cuadro")
  RUN_TIMERS(2)
  REVISA(not it():IsShown(), "con Alfa oculto el botón sigue a la vista")
  N.Ocultar(false) RUN_TIMERS(2) pintar()
end)

PASO("lo que se queda igual", function()                                       -- pasa hoy y debe pasar después
  N.PonerAjuste("ui.combat", "hide")
  local l = RECT_PANTALLA(it())
  pelear() RUN_TIMERS(1)
  REVISA(not Rs.Visible() and it():IsShown() and RECT_PANTALLA(it()) == l, "escondido por la pelea, el botón se fue")
  calmar() pintar()
  N.PonerAjuste("ui.combat", nil)
  N.PonerAjuste("qol.buttonDock", false) RUN_TIMERS(2)
  Rs.OcultarConAviso() RUN_TIMERS(2)
  REVISA(it():IsShown() and it():GetWidth() == 36, "con «Dentro del recuadro» apagado dejaron de andar sueltos")
  N.PonerAjuste("qol.buttonDock", nil) Rs.Mostrar() pintar()
  REVISA(bloqueos() == B0, "el juego bloquearía algo")
end)
PRUEBA_FIN()
```

Con el código de hoy fallan 5 de los 6 PASO (todos menos el último). Eso se muestra con `tools/falla_antes.py`. El último
es el guardián de lo que no debe cambiar.

Faltaría, como PASO opcional, la muerte con el recuadro abierto y cerrado, usando `FIEL_MORIR`/`FIEL_LIBERAR` de
`fiel.lua:12-16`. No hay evidencia de fallo; solo cuida que nada salte.

### 6.4 Cambios a escenas que ya existen

- `prueba_170_acciones.lua:333-355`: pasa de «sin el recuadro andan sueltos, y al volver entran» a «sin el recuadro se
  guardan (su tecla sigue), y al volver entran». Se quedan las revisiones de «dentro» apagado y de `ui.combat = "hide"`.
- `prueba_170_azar.lua`:
  - jugadas «cerrar o abrir el recuadro» (`Rs.OcultarConAviso` / `Rs.Mostrar`) y «ocultar o mostrar Alfa»;
  - una regla más en `revisa()`: fuera de pelea, con el recuadro escondido (no solo por la pelea) y «dentro» prendido,
    **ningún** botón a la vista.

---

## 7. Opciones

| Opción | Qué es | A favor | En contra | Riesgo | Cómo se prueba |
|---|---|---|---|---|---|
| **A. Una sola dueña en Botones.lua (recomendada)** | El estado se calcula (dentro, guardados, quietos, sueltos); el recuadro solo informa; guardar = esconder sin borrar la acción | Arregla los 6 estados con unas 60-90 líneas. Nada protegido nuevo. La tecla sigue. Cumple la ayuda de mazmorras. Entrar con el recuadro cerrado ya no suelta nada | En pelea la × no puede guardarlos al momento (esperan al final). Cambia lo que significa `IsShown()`, así que hay que revisar sus lectores. Quien usaba los sueltos con el recuadro cerrado los pierde de vista (C4) | Medio | `prueba_177_recuadro_botones` (falla hoy), `prueba_170_acciones` reescrita, `prueba_170_azar` con jugadas nuevas, y en el juego |
| A2. A, pero la × en pelea **pliega** el recuadro y lo cierra al terminar | Nada flota ni en pelea | Los botones siguen dentro de algo visible | La × «no cierra»: confunde. Una regla más que explicar | Medio | PASO de pelea de la escena nueva |
| B. Botones hijos del recuadro (como el ObjectiveTracker) | `SetParent(F)` | Se van solos, con su alfa y su escala | El recuadro queda protegido: en pelea no podría esconderse (`ui.combat` «Ocultar»), moverse, plegarse ni crecer. Da `ADDON_ACTION_BLOCKED` | Alto | `BLOQUEOS_BANCO` lo ve al instante (`heredar`) |
| C. Encabezado seguro más una × segura (`SecureHandlerStateTemplate` / `SecureHandlerClickTemplate`) | La × esconde el grupo con código restringido, también en pelea | Se guardan al momento, incluso en pelea | La × pasa a ser un botón seguro encima del recuadro (lo que obliga a soltar `K.Seguro` en pelea). El banco no corre fragmentos seguros. Más pieza que problema | Alto | Solo en el juego |
| D. `RegisterStateDriver(..., "visibility", ...)` | Visibilidad por condiciones de macro | — | Imposible para esto: no existe «[recuadro]» (`SecureStateDriver.lua:95-117`) | — | — |
| E. Alfa 0 en pelea (invisibles, con clic) | Esconder sin tocar lo protegido | Se «van» al momento | Clics invisibles (el bug de la 1.4.1). `EnableMouse` es protegido en pelea | Alto | `prueba_141_raton` / `RATON_BARRIDO` |
| F. Solo cambiar la ayuda | Decir «se quedan sueltos» mejor | Cero código | No hace lo que pidió Toxic. La mazmorra sigue contradiciendo su ayuda | Bajo | — |

---

## 8. Recomendación

1. **A, una sola dueña**, con los 4 estados de §4.2. Guardar = esconder sin borrar la acción. En pelea esperan sin
   moverse y se guardan al final, sin saltar.
2. Primero el banco: la escena `prueba_177_recuadro_botones.lua`, que falla con HEAD (`tools/falla_antes.py`), la bandera
   `BANCO_ONHIDE_HIJOS` y la reescritura del PASO de `prueba_170_acciones`. Luego el código. Después las jugadas nuevas de
   `prueba_170_azar`.
3. Con A van, chicos: C4 (el aviso de la × dice «con sus botones» y ofrece «Botones sueltos») y C6 (`/alfa confirmar`: la
   tecla con el botón guardado).
4. Opcionales, según lo que diga Toxic: C2 (tenues con el recuadro atenuado o mientras esperan en pelea) y C3 («Ahora no»
   para lo que empieza una misión).
5. Lo que se juega antes de publicar: §9 «pruebas en el juego».

---

## 9. Candidatos (solo lo que no está hecho; revisado en el código)

### C1. Los botones van con el recuadro (una sola dueña)

- **Para el jugador:** «Cierras el recuadro y sus botones se van con él, también el del objeto que empieza una misión.
  Lo abres y vuelven a su fila. Su tecla sigue sirviendo.»
- **H:** §1.2, §1.3 y §3. Filas 7, 8, 11 y 15 de la tabla. La ayuda de `ui.instance` promete lo contrario
  (`Options.lua:477`). En el juego de Toxic: `ui.shown = false` y el objeto suelto en RIGHT −367, +223.
- **I:** el destello de un cuadro al ocultar Alfa o en Zen (fila 12, S).
- **KPI:**
  - botones a la vista con el recuadro escondido (no solo por la pelea) y «Dentro del recuadro» prendido;
  - estados de la tabla en que el botón no sigue al recuadro;
  - bloqueos del juego;
  - si la tecla sirve con el recuadro cerrado.
- **Base:**
  - 1 a 4 botones (Toxic: 1 en cada sesión);
  - 6 de 18 estados;
  - bloqueos: 0;
  - tecla: sirve, porque hoy el botón está suelto.
- **Meta:**
  - 0 botones fuera de pelea; con la × en pelea, 0 al terminar, sin saltar;
  - 0 de 18 estados (la pelea con «Ocultar» se queda, por diseño);
  - bloqueos: 0;
  - tecla: sigue sirviendo (atributos intactos en el banco y confirmado en el juego).
- **Archivos:**
  - `src/Alfa_Comodidades/Botones.lua` (estado, `alfaLleva`, ponerLugar);
  - `src/Alfa_Rutas/Rastreador.lua` (`desacoplar`, unas 5 líneas);
  - `src/Alfa_Rutas/ObjetoMision.lua` (si sigue leyendo `IsShown`);
  - `src/Alfa_Comodidades/Opciones.lua` (ayuda de `qol.buttonDock`) y `textos/<loc>/*.json`;
  - `motor/Alfa/UI/IndiceFilas.lua` (con `tools/indice_ajustes.py`);
  - `tools/banco/prueba_170_acciones.lua`, `tools/banco/prueba_177_recuadro_botones.lua` (nueva) y
    `tools/banco/prueba_170_azar.lua`;
  - `src/Alfa_Bienvenida/Novedades.lua`.
- **Esfuerzo:** M · **Riesgo:** medio.
- **Mapa ≠ Territorio:** el mapa dice que los botones van con la guía (`Capa.lua:106-107`, `Interfaz.lua:93-95`, la ayuda
  de `ui.instance`); el territorio los suelta (`Botones.lua:912`, `Rastreador.lua:1983-1988`). Se corrige el territorio,
  no el mapa.
- **Primeros principios:** un botón seguro no se puede tocar en pelea; todo lo demás es elección nuestra. Así que una
  sola dueña decide con el estado de ahora, y en pelea solo espera.
- **Segundo orden:**
  - quien cerraba el recuadro y usaba los sueltos los pierde de vista (C4 lo dice y lo deshace con un clic);
  - `IsShown()` deja de querer decir «lleva algo»: hay que revisar `Acciones`, `ObjetoMision` y las pruebas;
  - al reabrir, la fila sale al primer cuadro.
- **Inversión:** ¿cómo saldría mal?
  - una tecla que deja de servir (si el juego no hiciera clic en un botón escondido): se confirma en el juego (C6) y hay
    plan B;
  - un salto tras la pelea: lo vigila el PASO de pelea;
  - un bloqueo: lo vigila `BLOQUEOS_BANCO`;
  - una migración que le devuelva a Toxic lo que pidió quitar: no hay migración.
- **Círculo de competencia:** sabemos (por el código y la documentación) qué se bloquea en pelea y cómo va cada flujo. No
  sabemos sin el juego si la tecla sirve con el botón escondido en Forever, ni si el `OnHide` baja a los hijos (S). Se
  confirma con `/alfa confirmar` y la lista de pruebas.

### C2. Tenues con el recuadro (atenuado en pelea, y mientras esperan en pelea)

- **Para el jugador:** «Con "Atenuar en combate", los botones se atenúan junto con el recuadro y se encienden al pasar
  el ratón. Si cierras el recuadro en plena pelea, se quedan tenues hasta que termina y luego se van.»
- **H:** fila 10: el recuadro baja al 35 % y los botones se quedan al 100 % (`Rastreador.lua:1920`, `1937-1946`).
- **I:** la fila 8 (× en pelea) no avisa que se van a ir.
- **KPI:** botones a plena luz con el recuadro atenuado, o cerrado en pelea; y botones invisibles que toman clics.
- **Base:** 1 a 4 botones a plena luz; 0 invisibles con clic.
- **Meta:** 0 a plena luz; 0 invisibles con clic (nunca por debajo de alfa 0,5).
- **Archivos:** `src/Alfa_Comodidades/Botones.lua` (`SetAlpha` y `OnEnter`/`OnLeave`), `src/Alfa_Rutas/Rastreador.lua`
  (`Rs.Atenuar` avisa) y `tools/banco/prueba_177_recuadro_botones.lua`.
- **Esfuerzo:** S · **Riesgo:** bajo.
- **Mapa ≠ Territorio:** «Atenuar» dice que la guía se atenúa, pero lo que parece parte de ella (sus botones) sigue al
  100 %.
- **Primeros principios:** `SetAlpha` no es protegida (`SimpleFrameAPIDocumentation.lua:1134-1143`); `EnableMouse` sí.
  Así que tenues sí, sin clic no.
- **Segundo orden:** un botón tenue puede pasar desapercibido justo cuando lo necesitas. Por eso se enciende al pasar el
  ratón y nunca baja de 0,5.
- **Inversión:** un botón invisible que toma clics (lo que rompió el ratón en la 1.4.1). Nunca alfa 0, y la guardia de
  `Kit/Raton.lua` lo revisaría.
- **Círculo de competencia:** la documentación dice que se puede en pelea; Forever 1.60.1 no se ha medido. Se mira en el
  juego.

### C3. «Ahora no» para lo que empieza una misión

- **Para el jugador:** «Si no quieres empezar esa misión todavía, "Ahora no" en la fila del recuadro: deja de salir hasta
  que vuelvas a conseguir el objeto. Sigue en tus bolsas con su "!".»
- **H:** solo sale del botón si lo usas ahí, si tomas la misión o si el objeto deja tus bolsas
  (`Empieza.lua:3-8`, `112-118`, `126-130`). Mientras tanto late (`Botones.lua:713-737`).
- **I:** en el juego de Toxic hay 4 de esos objetos y 0 tocados desde el botón. No sabemos si los quiere (S).
- **KPI:** clics para quitar del botón un objeto que empieza una misión que no quieres.
- **Base:** imposible sin usarlo o tirarlo. Toxic: 4 en bolsas, 0 tocados.
- **Meta:** 1 clic, que dura mientras el objeto siga en las bolsas.
- **Archivos:**
  - `src/Alfa_Comodidades/Empieza.lua` (`Em.Descartar`, que es `used[id] = true`, igual que `Em.Usado`);
  - `src/Alfa_Rutas/Rastreador.lua` (en la fila «Ahora»: «Ahora no» al pasar el ratón, o una línea en su «⋯»);
  - `src/Alfa_Comodidades/Botones.lua` (`Bt.Acciones` dice cuál es);
  - textos;
  - `tools/banco/prueba_177_recuadro_botones.lua`.
- **Esfuerzo:** S · **Riesgo:** bajo.
- **Mapa ≠ Territorio:** la ayuda dice «mientras el paso no pida otro». En la práctica sale siempre que no haya objeto del
  paso, aunque no quieras esa misión.
- **Primeros principios:** lo que el jugador decidió no hacer no se le vuelve a pedir. Las bolsas (del juego y de Alfa)
  ya marcan el objeto con «!» (`ContainerFrame.lua` Mainline `:1866-1868`; `Alfa_Bolsas/Ventana.lua:115-119`).
- **Segundo orden:** lo descartado vuelve solo si el objeto sale y entra a las bolsas (la misma regla que `used`). No se
  pierde nada: usarlo desde las bolsas empieza la misión.
- **Inversión:** si se quita por error, el objeto sigue en las bolsas con su «!». Va en la fila del recuadro (código
  normal), no en el botón seguro, así que es seguro en pelea: el esconder espera.
- **Círculo de competencia:** toda la lógica ya existe (`Em.Usado`). Falta la entrada; no hace falta ninguna API nueva.

### C4. La × dice que guardó los botones y ofrece dejarlos sueltos

- **Para el jugador:** «Al cerrar el recuadro, el aviso "Guardé tu guía" dice "con sus botones" y, si había alguno, trae
  "Botones sueltos" por si los quieres en la pantalla.»
- **H:** con C1, quien usaba los botones sueltos con el recuadro cerrado los pierde de vista. Hoy esto solo se cambia en
  Ajustes > Misiones > Botones (`Opciones.lua:62-64`).
- **I:** el aviso de hoy no menciona los botones (`Rastreador.lua:554-560`).
- **KPI:** clics para volver a tener los botones sueltos después de cerrar el recuadro; y mensajes nuevos.
- **Base:** unos 4-5 clics (ventana > Misiones > Botones > interruptor); 0 mensajes nuevos.
- **Meta:** 1 clic desde el aviso; 0 mensajes nuevos (es el mismo aviso, con una acción más solo si guardó algo).
- **Archivos:** `src/Alfa_Rutas/Rastreador.lua` (`Rs.OcultarConAviso`), `src/Alfa_Comodidades/Botones.lua` (saber si
  guardó algo) y los textos (10 idiomas, ≤ 200 letras).
- **Esfuerzo:** S · **Riesgo:** bajo.
- **Mapa ≠ Territorio:** el aviso dice «Guardé tu guía»; con C1 también guarda los botones, y debe decirlo.
- **Primeros principios:** un cambio de comportamiento se dice donde pasa, no en un ajuste escondido.
- **Segundo orden:** una acción más en un aviso que ya sale; cero mensajes nuevos (la regla «pocos mensajes»).
- **Inversión:** si estorbara: dura 7 s, sale solo con tu clic en la × y no va a «Lo que me perdí» (`sirve = false`).
- **Círculo de competencia:** `K.Aviso` ya acepta acciones (`accion`; `acciones` desde la 1.3.7).

### C5. Banco fiel: esconder un marco avisa a sus hijos (bandera por escena) y escena 1.7.7

- **Para el jugador:** «Lo que pasa al ocultar Alfa se prueba como en el juego, antes de que llegue a ti.»
- **H:** el banco solo avisa `OnHide` al marco que escondes (`mock.lua:318-322`). La prueba de la 1.7.0 exige lo
  contrario a lo pedido (`prueba_170_acciones.lua:333-337`). Ninguna escena entra con el recuadro cerrado ni prueba la
  mazmorra con los botones dentro.
- **I:** el destello de un cuadro (fila 12) hoy no se puede ver.
- **KPI:** escenas que ven el destello al ocultar Alfa; estados de la tabla con un PASO que falla con lo viejo.
- **Base:** 0 escenas; 0 de 6 estados.
- **Meta:** 1 escena; 5 de 6 estados con un PASO que falla hoy, más 1 guardián.
- **Archivos:** `tools/banco/mock.lua` o `tools/banco/fiel.lua` (`BANCO_ONHIDE_HIJOS`),
  `tools/banco/prueba_177_recuadro_botones.lua` (nueva), `tools/banco/prueba_170_azar.lua` y
  `tools/banco/prueba_170_acciones.lua`.
- **Esfuerzo:** M · **Riesgo:** bajo (la bandera es opcional).
- **Mapa ≠ Territorio:** el banco esconde un padre sin avisar a sus hijos; el juego sí les avisa (S). El bug de la
  fila 12 vive en esa diferencia.
- **Primeros principios:** una prueba que falla primero necesita el mismo orden de sucesos que el juego.
- **Segundo orden:** prenderla en todo el banco podría destapar otros `OnHide` dormidos. Por eso va primero por escena, y
  luego se mide con todo antes de meterla en `BANCO_FIEL`.
- **Inversión:** un banco que miente da «todo bien» con bugs (la 1.5.0). `fiel.lua` existe para esto.
- **Círculo de competencia:** que el `OnHide` baje a los hijos es el comportamiento normal de WoW (S). Hay que verlo una
  vez en el juego antes de volverlo regla de `fiel.lua`.

### C6. `/alfa confirmar`: la tecla del objeto con el botón guardado

- **Para el jugador:** «Alfa se fija sola en que la tecla del objeto sigue funcionando con el recuadro cerrado, y te lo
  dice en /alfa confirmar.»
- **H:** el diseño se apoya en que la tecla hace clic en un botón escondido. Alfa lo usa desde la 1.5.0 con
  `AlfaStepButton` (`Botones.lua:860-862`), pero nunca se anotó como visto en el juego (no hay `N.PorProbar` de teclas:
  `grep -rn "N.PorProbar({" src` da 14, ninguno de teclas).
- **I:** —
- **KPI:** confirmado en el juego que la tecla usa el objeto guardado.
- **Base:** sin ver.
- **Meta:** «SÍ» en `/alfa confirmar` (si sale «NO», se cambia al plan B de §5).
- **Archivos:** `src/Alfa_Comodidades/Botones.lua` (una sonda en el `PostClick`: el botón no se ve y llega `QUEST_DETAIL`
  o `BAG_UPDATE_COOLDOWN` en 2 s, entonces `N.Probado`) y `src/Alfa_Nucleo/Confirmar.lua` (solo usarlo).
- **Esfuerzo:** S · **Riesgo:** bajo.
- **Mapa ≠ Territorio:** que el botón escondido responda a su tecla es lo que el proyecto supone desde la 1.5.0, sin
  haberlo visto.
- **Primeros principios:** lo que no se vio en el juego no se da por hecho.
- **Segundo orden:** ocupa uno de los 5 lugares de `/alfa confirmar` (`N.POR_PROBAR_TOPE = 5`, `Confirmar.lua:122`). Si
  aprieta, se usa `callado = true` o `solo = true`.
- **Inversión:** si sale «NO», el plan B (alfa 0 más sin ratón, fuera de pelea) ya está pensado, y nadie se queda sin
  tecla.
- **Círculo de competencia:** `N.PorProbar` ya existe, con sondas (`hecho`) y su tope (`Confirmar.lua:118-160`).

---

## 10. Restricciones

| Restricción | Evidencia |
|---|---|
| En pelea, desde Alfa, a un botón seguro no se le puede hacer Show, Hide, SetShown, SetPoint, ClearAllPoints, SetScale, EnableMouse ni SetAttribute | `SimpleFrameAPIDocumentation.lua:687-689`, `1472-1474`, `1484-1486`, `1539-1541`; `SimpleScriptRegionAPIDocumentation.lua:73-76`; `SimpleScriptRegionResizingAPIDocumentation.lua:22-24`, `135-137`; `mock.lua:786-889` |
| Un marco con un hijo protegido queda protegido: los botones no pueden ser hijos del recuadro | `Botones.lua:313-319`; `mock.lua:843-861`; `fiel.lua:41-43` |
| `SetAlpha` no es protegida | `SimpleFrameAPIDocumentation.lua:1134-1143` |
| Los manejadores de estado del juego solo leen condiciones de macro | `SecureStateDriver.lua:95-117` |
| Nada invisible que tome el clic. `SetPropagate*` y `SetPassThroughButtons` se bloquean en pelea en cualquier marco | `CLAUDE.md` (1.4.1 y 1.7.0); `Kit/Raton.lua`; `mock.lua:890-906` |
| `PLAYER_REGEN_DISABLED` llega antes del candado | `Rastreador.lua:1921-1926`; `mock.lua:767-780` |
| Menos es más: un solo recuadro, nada flotando, pocos mensajes; textos de 200 letras como mucho, en 10 idiomas | `docs/notas-1.7.0/ruta-y-recuadro.md:16`, `116`, `136`; `CLAUDE.md` 1.7.2 |
| Cada bug primero en el banco, fallando con lo viejo | `tools/falla_antes.py`; memoria «pruebas que fallan primero» |
| Cada versión con su nota; el índice de ajustes al día si cambia un ajuste de una página propia | `tools/notas_version.py --revisar`; `tools/indice_ajustes.py` (`CLAUDE.md` 1.5.6 y 1.7.2) |
| Nada se manda solo al chat del grupo ni a canales (aquí no aplica, pero C4 y C3 solo tocan tu pantalla) | `docs/REGLAS-BLIZZARD.md` regla 3 |

## 11. Supuestos

- S1: el juego hace clic con la tecla (`CLICK ...:LeftButton`) en un botón seguro **escondido**. Es lo que usa
  `AlfaStepButton` desde la 1.5.0, pero no está anotado como visto.
- S2: en el juego, esconder la capa de Alfa dispara el `OnHide` del recuadro (su hijo a la vista), y de ahí el destello
  de un cuadro de la fila 12.
- S3: `SetAlpha` sobre un botón seguro en pelea no se bloquea en Forever 1.60.1. La documentación de `referencia/` no la
  marca protegida.
- S4: otros jugadores cierran el recuadro y usan los botones sueltos. Solo hay un personaje en el juego leído; no hay
  datos de nadie más.
- S5: los 4 objetos que empiezan misión en las bolsas de Toxic son misiones que no quiere hacer ahora (o que no vio).
  Solo se sabe que no se tocaron desde el botón.
- S6: las líneas de `referencia/` y de `upstream/` son de las copias locales (rama forever y Polestar 0.3.7.2).

## 12. Dudas para Toxic

1. Con el recuadro cerrado, ¿la tecla del objeto debe seguir usándolo aunque no lo veas? Recomiendo que sí.
2. Si cierras el recuadro en plena pelea, el juego no deja esconder los botones hasta que termina. ¿Está bien que se
   queden donde estaban, tenues, y se vayan al acabar la pelea?
3. Con «En combate: Ocultar», hoy el recuadro se va en la pelea pero los botones se quedan, para que los uses. ¿Lo
   dejamos así? Esconderlos al empezar la pelea te quitaría el objeto justo cuando lo necesitas.
4. Con «En combate: Atenuar», ¿los botones también se atenúan? Seguirían sirviendo y se encenderían al pasar el ratón.
5. ¿Quieres un «Ahora no» para el objeto que empieza una misión, para que deje de salir hasta que lo vuelvas a conseguir?
   En tu juego llevas 4 de esos objetos y ninguno se ha tocado desde el botón.
6. Con «Dentro del recuadro de tu guía» apagado, ¿siguen sueltos aunque cierres el recuadro? Recomiendo que sí. ¿Y
   quieres que el aviso de la × ofrezca «Botones sueltos» a quien los extrañe?

## 13. Pruebas

| Qué | Dónde | Cómo |
|---|---|---|
| Entrar con el recuadro cerrado, cerrar con la ×, cerrar en pelea, mazmorra, ocultar Alfa, y lo que no cambia | Banco | `tools/banco/prueba_177_recuadro_botones.lua` (§6.3). Con HEAD fallan 5 de 6 PASO (`tools/falla_antes.py`) |
| La prueba de la 1.7.0, reescrita | Banco | `prueba_170_acciones.lua:333-355`: guardados con su acción, y al volver, dentro |
| Partidas al azar con la × y con ocultar Alfa | Banco | `prueba_170_azar.lua`: jugadas nuevas y la regla «nada a la vista con el recuadro escondido, fuera de pelea» |
| El aviso a los hijos al esconder | Banco | `BANCO_ONHIDE_HIJOS=1` y un PASO que la prueba a ella misma: un hijo anota su `OnHide` cuando se esconde su padre |
| La tecla con el botón guardado | Juego | `/alfa confirmar` (C6), con sonda en el `PostClick` |
| Lo que Toxic juega antes de publicar | Juego | Con un objeto que empieza misión en las bolsas: cerrar con la × (se va), abrir (vuelve dentro), apretar su tecla con el recuadro cerrado (lo usa), cerrar en plena pelea (se queda y se va al acabar, sin saltar), entrar a una mazmorra (se guarda), `/alfa ocultar` y `/alfa zen` (nada suelto), plegar (sigue dentro), Atenuar en combate (si se aprueba C2) |

## Anexo: comandos de solo lectura usados

- `python -I -X utf8 tools/leer_juego.py --detalle`. La salida se guardó en
  `C:\Users\FER15\AppData\Local\Temp\claude\s\000783018772\scratchpad\analisis-1.7.7\leer_juego_3.txt`.
- `.venv/Scripts/python -I -X utf8 C:/Users/FER15/AppData/Local/Temp/claude/s/000783018772/scratchpad/analisis-1.7.7/leer_ajustes_botones.py "C:/Users/FER15/Downloads/Alfa Forever"`
  da `ui.shown = False`, `qol.buttonDock = None`, `buttonPos = RIGHT, RIGHT, -366.99…, 223.00…` y
  `questLoot.seen = 4 used = 0`.
- `git show 18a31152:src/Alfa_Comodidades/Botones.lua | grep -n "local visible"` da `719: local visible = not N.Oculto()`.
- `grep -rn '"GUIDE_SHOWN"' src --include=*.lua` no da nada. `grep -rn "GuiaVisible()" src motor` da `Alerts.lua:316`,
  `Interfaz.lua:102`, `Interfaz.lua:106` y `Options.lua:1263`.
- `git -C referencia/wow-ui-source show HEAD:Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleFrameAPIDocumentation.lua | sed -n '684,690p;1132,1144p'`
  muestra `Hide` con `IsProtectedFunction = true` y `SetAlpha` sin ella.
- `git -C referencia/wow-ui-source show HEAD:Interface/AddOns/Blizzard_RestrictedAddOnEnvironment/SecureStateDriver.lua | sed -n 95,100p`
  muestra `SecureCmdOptionParse(values)`.
- `git -C referencia/wow-ui-source grep -n "QuestObjectiveItemButtonTemplate\|AddRightEdgeFrame" HEAD -- Interface/AddOns/Blizzard_ObjectiveTracker/`
  y `... "TEXTURE_ITEM_QUEST_BANG"` (ContainerFrame Mainline `:1866-1868`).
