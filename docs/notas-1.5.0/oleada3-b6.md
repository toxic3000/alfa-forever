# 1.5.0, oleada 3, B6: tu grupo y el mando sin el motor

Build: `ALFA_DIST=dist15-o3b6`. Textos: `textos/<loc>/Alfa_1.5.0-o3b6.json` (42 por idioma); inglés en
`src/Alfa_Manada/Textos.lua` y `src/Alfa_Nucleo/Textos.lua` (bloques «1.5.0 (oleada 3, B6)»).
Pruebas nuevas (las dos fallan con HEAD, `tools/falla_antes.py`): `prueba_150_o3b_grupo.lua` (7 pasos),
`prueba_150_o3b_mando.lua` (6 pasos). Puente: `AlfaBase.MotorTiene(parte)` en `motor/Alfa/Base/Puente.lua`
(lo agregó B; sin el puente, quien pregunta toma nil = «no está»).

Regla de convivencia: mientras el motor traiga su `Party` / `Gamepad`, lo propio calla (nada sale dos
veces); sin el motor, todo es de aquí. `sin_polestar --contar`: mis archivos suman 0.

## Lo reescrito

| Motor | Alfa | Qué hace |
|---|---|---|
| `Quests/Party.lua` | `src/Alfa_Manada/Grupo.lua` (`AlfaGrupo`, `M.GrupoAlfa`) | Saludo, foto, cambios del registro, nivel/exp. y versión; avisos de versión; aviso de una vez (`AlfaDB.partySyncTold`); registra el prefijo «Alfa» (también lo oyen PartyChat y RutaGrupo). `party.*` de fábrica iguales (solo si nadie los registró). |
| `UI/PartyPanel.lua` | `src/Alfa_Manada/GrupoPanel.lua` | `AlfaPartyPanel` con Kit: nombre en color de clase, nivel, % exp., paso de la guía de Alfa / «Otra guía», caído/lejos/desconectado; clic = `M.Seguir.A` (la flecha lo sigue). `party.panel`, `party.panelPos` (`{ "CENTER", x, y }`), `/alfa party [debug]` (solo sin motor). |
| `UI/PartyLoot.lua` | `src/Alfa_Manada/GrupoBotin.lua` | `AlfaLootNeeds` bajo el botín / la tirada: «Objeto · Para Ana: a ella le faltan 2» con `AlfaDatos` (solo si ya está cargado; nunca lo carga). `party.lootNeeds`. |
| `UI/Gamepad.lua` (núcleo) | `src/Alfa_Nucleo/Mando.lua` (`N.Mando`) | Ventanas registradas: cruceta (por geometría), A, B/Start, X, Y (valor de fábrica: `alfaClave` del Kit o `psPath`), LB/RB; repetición de la cruceta; foco = aro del Kit (`K.Enfocar`); barra `AlfaPadHints`; atajos temporales `AlfaPad<BOTÓN>` con teclado y ratón, lector `AlfaPadInput` con la interfaz de mando; nada en combate. Página «Mando» > Navegación (4 ajustes `gamepad.*`) por `N.Pagina` solo sin motor. |

### El idioma del grupo

Igual que el Alfa de la 1.4 (se entienden): `1H|ver`, `1Y|ver`, `1|…`, `1S|…`, `1R|…`, `1Q|`, `2U|nivel|xp|clase|raza|ver`
(la prueba compara `G.Codificar` con el `Party.Encode` del motor). Nuevo: `3E|<i>|<guía>` (el paso de AlfaGuia; un Alfa
viejo lo tira). Los de la guía del motor (`1P`, `2P`, `2D`, `2B`, `2G`, `2A`) llegan y se ignoran: **muertos**.

## Muerto para el jugador (D lo puede quitar con el motor)

- `UI/GamepadGuide.lua`: el modo foco (`ALFA_FOCUS`) solo sirve en la ventana de guía del motor, ya oculta.
- De `Party.lua`: «Sincronizar con mi guía» (`2G/2A`, `Party.RequestSync/SyncPrompt`), la espera del grupo
  (`party.waitForGroup`, `Party.Waiting/HoldsQuest/GoOn/StepWait`), `Party.Line/StepLine/Share/Lacking/Missing/ShareFor`,
  «N pasos adelante/atrás» (`2P`), lo hecho (`2D`), Descanso reforzado (`2B`, ya no se mandaba). Todo eso solo
  se veía en la ventana de guía del motor, ya reemplazada por el rastreador de Rutas.
- `ns.Update.NotePeer` (las versiones oídas en el grupo para la tarjeta de actualización): la versión ahora la
  dice Grupo.lua en el chat; la tarjeta usa `AlfaManada.VersionNueva()` (Censo).

## Lo que pierde el jugador (no reescrito; para el coordinador)

1. **Acordes del mando** (mantener un botón y pulsar otro para una acción de Alfa, `AlfaDB.gamepad.chords`): no se
   ejecutan sin el motor. Lo guardado no se borra. Necesita las acciones de las teclas (A: `UI/Teclas.lua`).
2. **Pestaña «Teclas» de la página Mando** (una fila por acción, capturar un botón del mando): `N.Mando` no da
   `BindingRow`; `Options.lua` ya la salta si falta. Las teclas se siguen poniendo en Bienvenida > Teclas y en las
   del juego.
3. La ficha «B» junto a la X de la ventana y los glifos de la cruceta con flecha: la barra dice el nombre del botón
   en texto («Cruceta arriba», «A», «Círculo»…).
4. Ajustar deslizadores y desplegables con izquierda/derecha: solo si el control trae `w.alfaAjustar(delta)`.

## Para otros agentes

- **A** (`Options.lua`, `Picker.lua`, `Widgets.lua`): `Motor.Mando()` → `ns.Gamepad or N.Mando` (mismas firmas:
  `Register`, `Within`, `Collect`, `Focused`, `SetFocus`). Si quiere izquierda/derecha en deslizadores y
  desplegables del Kit: `w.alfaAjustar = function(delta) … end`. Filas para Ajustes > Misiones > Grupo (si la página
  del motor se va): `party.share`, `party.show`, `party.lootNeeds`, `party.panel` y las del chat (las mismas de
  `Party.OPTIONS`, menos `party.waitForGroup` y `update.probe`).
- **C** (`src/Alfa_Rutas/RutaGrupo.lua`): `party()`/`P.Members` → `AlfaGrupo.Miembros()` (misma forma:
  `{ name, quests = { [q] = { {cur,max} } } }`; mientras el motor esté, pasa lo del motor).
- **D**: `Quests/Party.lua`, `UI/PartyPanel.lua`, `UI/PartyLoot.lua`, `UI/Gamepad.lua`, `UI/GamepadGuide.lua` se van
  con el motor. `Grupo*.lua` en `Alfa_Manada.toc` (tras `Companeros.lua`) y `Mando.lua` en `Alfa_Nucleo.toc` (antes de
  `Sistema.lua`). Ojo legal: el Gamepad del motor dice «Adapted from Ding! by Yendi»; `Mando.lua` está escrito de cero
  (sin su código): no hace falta ese aviso para Alfa cuando el motor se vaya.

## Revisar en el juego

1. En grupo con alguien que use Alfa 1.4.x y 1.5.0: el panel sale solo, el nivel y el % de exp. cambian, y con la misma
   guía de Alfa sale el paso del otro; clic en una fila: la flecha lo sigue.
2. Botín de misión que le falta al otro y a ti no: la línea bajo la ventana de botín (y en una tirada).
3. Cerrar el panel con la X: no vuelve hasta `/alfa party`.
4. Con mando (interfaz de mando del juego): la ventana de Alfa se lleva con la cruceta, A, B, LB/RB; en combate, el mando
   vuelve al juego; con teclado y ratón solo con «Usarlo también con teclado y ratón».
