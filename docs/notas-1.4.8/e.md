# 1.4.8 — paquete E (La Jauría, Lya, Comodidades, Combate, Curación, Paisaje)

Build: `ALFA_DIST=dist8-e`. Textos: `textos/<loc>/Alfa_1.4.8-e.json` (56 por idioma). Prueba nueva: `tools/banco/prueba_148_e.lua` (18 pasos; falla con HEAD en todos, `tools/falla_antes.py`).

## Migración (`tools/migrar.py`)

- `migrar.py Alfa_Manada Alfa_Lya Alfa_Comodidades Alfa_Combate Alfa_Curacion Alfa_Vista`: 132 cambios automáticos.
- A mano (lo que dijo «NO SE PUDO» y lo que quedaba): `Comodidades/Vuelo.lua` (`Cl.PosicionJugador`, `Cl.EnVuelo`, `K.Hex`), `Combate/Combate.lua` (`M.Conoce` ya no pregunta por `A.Compat`), `Curacion/Hechizos.lua` (`Cl.RangoOficio`), `Manada/Insignias.lua` (`K.Medio`), `Comodidades/Minimapa.lua` (`K.Color`, `K.AlCambiarEstilo`), `Comodidades/Probador.lua` (`K.Color`, `K.Medio`), `Comodidades/Formas.lua` (el libro de hechizos lo lee Alfa: `M.LibroDeHechizos`, antes `QoL.Spells.BookBest`), `Lya/Cerebro.lua` (las casillas libres, `AlfaComodidades.Libres`).
- **Ojo, error de `migrar.py`:** en `Manada/Invitar.lua` cambió `UI.ShowCopy` por `K.Copiar` en un lugar donde `K` todavía no existía (el `local K = N.Kit` estaba más abajo en la función): habría dado «attempt to index a nil value» al invitar a una comunidad. Lo arreglé a mano. Lo mismo en `Manada/Guaridas.lua`: `A.Theme.Accent/Media` pasó a `K.Acento/K.Medio` en un archivo sin `local K` (las guaridas del mapa dejaban de pintarse, en silencio por el pcall de quien llama); lo atrapó `revisar.py` (global «K»). Conviene revisar los demás paquetes (`revisar.py` lo dice como «lee el global K»).
- `prueba_137_oficios.lua` (la venda de Curación) también espía ahora `N.Cliente.RangoOficio`.
- Pruebas viejas que espiaban `A.Compat` / `A.UI.ShowCopy` y ahora también espían `N.Cliente` / `N.Kit.Copiar`: `prueba_122.lua`, `prueba_125.lua`, `prueba_132_cerca.lua`, `prueba_137_comodidades.lua`, `prueba_142_social.lua` (las cinco en 0 errores).

### Conteo `sin_polestar` de mis módulos (antes → después)

| Módulo | Antes | Después | Compat | Interfaz | Comodidades |
|---|---:|---:|---|---|---|
| Alfa_Manada | 146 | 83 | 33 → 0 | 30 → 0 | — |
| Alfa_Lya | 59 | 41 | 12 → 0 | 4 → 0 | 15 → 13 |
| Alfa_Comodidades | 104 | 53 | 27 → 0 | 44 → 22 | 4 → 2 |
| Alfa_Combate | 33 | 11 | 16 → 0 | 6 → 0 | — |
| Alfa_Curacion | 17 | 3 | 3 → 0 | 11 → 0 | — |
| Alfa_Vista | 0 | 0 | — | — | — |
| **Total** | **359** | **191** | | | |

`sin_polestar.py --contar`: nada mío sube («src: Datos 657 → 659» es de otro paquete: Manada 6, Lya 3 y Combate 8 siguen igual). No corrí `--aceptar`.

Lo que queda sin equivalente propio (no lo inventé en el módulo):
- **Interfaz (22, Comodidades):** `Theme.Border`, `Theme.Skin`, `Widgets.Text/Tex/Button/IconButton/Tooltip/HideTooltip/SetButtonText/Fill` en `Probador.lua` y `Vuelo.lua` (la línea de la siguiente parada va pegada al recuadro del temporizador del motor y se viste igual que él). Son los nombres que el paquete F lleva al Kit.
- **Comodidades del motor (Lya 13, Comodidades 2):** `Lya/Muerte.lua` lee el consejo de «Cuerpo o ángel» del motor (`QoL.GetDeathAdvice`, `QoL.Death.Sickness`) para que Lya y la flecha digan lo mismo (va con los ángeles y la flecha propia, 1.4.9); `Lya/Cerebro.lua` cuenta lo que hay por entrenar con `QoL.Spells.NewAt` (los datos de hechizos por nivel del motor); `Comodidades/Misiones.lua` usa `QoL.Rewards.Rank/ReadChoices` para «Tomar la mejor recompensa» (va con `N.Equipo`).

## Las comodidades del motor, propias (plan 1.4.8)

Archivos nuevos en `src/Alfa_Comodidades` (en su `.toc`, después de `Comodidades.lua`): `Calidad.lua`, `Mercader.lua`, `Marcas.lua`, `Peticiones.lua`, `Juego.lua`. Escritos de cero contra `referencia/` (leí el motor solo para saber qué hacía cada ajuste).

- **Mismos ajustes y valores:** `qol.sellJunk`, `autoRepair`, `repairGuild`, `itemMarks`, `bagSpace`, `bagsLow`, `instantQuestText`, `fastLoot`, `hideErrors`, `autoReleasePvP`, `hideQuestTracker`, `declineDuels`, `declineGuildInvites`, `declinePartyStrangers`, `acceptPartyFriends`, `acceptSummon`, `acceptResurrect`. Se registran con `N.Fabrica("qol", …)` **solo las que el motor no registró** (con el motor, los suyos ya están: no se pisan; sin motor, los mismos valores, con la misma regla de EllesmereUI). `tools/fabrica.py`: 926 rutas, 0 cambiadas.
- **Lo guardado de siempre:** `AlfaCharDB.qol.marks` (las marcas de basura/guardar que ya tenías) y `AlfaCharDB.qol.instantPrev` (tu valor del texto instantáneo).
- **Nunca dos veces:** Alfa solo las hace si el puente se las cede (`AlfaBase.ComodidadesCedidas = true`, o una tabla `{ clave = true }`). Sin eso Alfa no hace nada y el motor sigue como hoy (la prueba lo revisa). Cada evento se escucha solo con su ajuste prendido y cedido (`Ca.MientrasOn`).
- Hechas: vender (gris con precio y lo marcado como basura; nunca lo marcado para guardar, lo que otro protege con `AlfaComodidades.Proteger`, un objeto de misión o que empieza una, lo que una misión de tu bitácora pide juntar según `AlfaDatos.Mision`; 6 casillas cada 0,2 s y cada una se relee), reparar (con el banco de la hermandad como el botón del juego; sin dinero lo dice), Mayús salta todo; Ctrl+Alt+clic (basura → guardar → nada) y su línea en el globo; invocaciones, resurrecciones (espera del cuerpo, quien revive en combate, Hardcore), grupos de amigos/extraños, hermandad, duelos; texto instantáneo, botín rápido, avisos rojos del combate, liberar en campos de batalla, esconder el seguimiento del juego.
- Quedan en el motor (van con la guía o el equipo): botones de paso/objetivo/raro/piedra, brillo en bolsas, botín de misión, compras y reponer, vuelos (`flight*`), vincular la piedra, `skipGossip` (va en la misma cadena de GOSSIP_SHOW que los ayudantes de vuelo y piedra del motor: cederla sola podía elegir dos veces), recompensas y equipo, hechizos al subir, equitación, «Cuerpo o ángel», aliento, XP y descanso, misiones de clase, seguimiento en mazmorras.

### API para los demás módulos (`AlfaComodidades`, en lugar de `A.QoL`)

`On(clave)` (el ajuste `qol.<clave>`, lo haga quien lo haga), `Manda(clave)`, `Mayus()`, `Libres()` → libres, total, `Marca(id)`, `PonerMarca(id, marca)` (avisa `ITEM_MARKS`, el mismo mensaje del motor), `Protegido(id)`, `EsBasura(id)`, `BasuraEn(bolsa, ranura)` → id, cantidad, precio, `Proteger(nombre, fn)`, `PROPIAS`.

Equivalencias para quien todavía usa `A.QoL` en `src/` (no son mis carpetas): `Q.On(k)` → `AlfaComodidades.On(k)`; `Q.Shift()` → `AlfaComodidades.Mayus()`; `Q.Marks.Get/Set/Protected/Junk` → `Marca/PonerMarca/Protegido/EsBasura`; `Q.Vendor.JunkAt` → `BasuraEn`; `Q.Space.Count/Free` → `Libres`. Sin equivalente todavía: `Q.Kept`, `Spells.NewAt/BookBest` (BookBest: copia `M.LibroDeHechizos` de `Comodidades/Formas.lua` si hace falta), `Rewards`, `Wear`, `Equip`, `Riding`, `Flight`, `Buttons`, `XP`, `GetDeathAdvice`, `CurrentStep`.

### Para el puente (coordinador) — sin esto, lo propio no se usa

En `motor/Alfa/Base/Puente.lua` (después de que cargue el QoL del motor, p. ej. en `B.AlCargar`):

```lua
-- 1.4.8 (paquete E): lo que Alfa ya hace con código propio
-- (src/Alfa_Comodidades/Calidad.lua, AlfaComodidades.PROPIAS) el motor no lo hace.
B.ComodidadesCedidas = true
B.AlCargar(function()
	local Q = ns.QoL
	if type(Q) ~= "table" or type(Q.On) ~= "function" or Q.alfaCedido then return end
	local on = Q.On
	Q.alfaCedido = true
	Q.On = function(clave)
		local C = rawget(_G, "AlfaComodidades")
		if type(C) == "table" and type(C.PROPIAS) == "table" and C.PROPIAS[clave] then return false end
		return on(clave)
	end
end)
-- Lo que la guía pide para un paso de más adelante tampoco se vende.
B.AlConectar(function()
	local C, Q = rawget(_G, "AlfaComodidades"), ns.QoL
	if type(C) == "table" and C.Proteger and type(Q) == "table" and type(Q.Kept) == "function" then
		C.Proteger("guia", function(id) return Q.Kept(id) ~= nil end)
	end
end)
```

Sin `Alfa_Comodidades` cargado, el envoltorio deja todo al motor (`AlfaComodidades` no existe). **Hay que cambiar a la vez** `src/Alfa_Comercio/Grises.lua` (`motorVende/motorRepara`, líneas 126-137): con el envoltorio, `A.QoL.On("sellJunk")` da `false` y Grises ofrecería «Vender y reparar» aunque ya se venda solo; debe leer `AlfaComodidades.On("sellJunk")` / `On("autoRepair")` (y `AlfaComodidades.Mayus()` en vez de `Q.Shift()`). La prueba `prueba_148_e.lua` hace lo mismo que este envoltorio en sus pasos con cesión.

## Mejoras hechas

- **R35** (`Manada/Red.lua`): sin oír a ningún lobo en 10 min (`SOLO_TRAS`), tu posición sale cada 60 s (`SOLO_ENVIO`); al oír a alguien vuelve a 10 s y sale ya (`R.Ritmo`, `R.OirLobo`). `/alfa manada estado` lo dice.
- **R36** (`Red.lua`, `Manada.lua`): `R.Costo()` cuenta mensajes y bytes por tipo, salen y llegan; `/alfa manada estado` muestra los 6 que más pesan de cada lado.
- **O52** (`Manada/Guaridas.lua`): con tu guarida confirmada hace < 10 s (y sin una pedida en camino) no se lee el GUID de otra criatura (`Gu.RecienConfirmada`); otra zona la olvida y un cambio de grupo la envejece.
- **O53** (`Red.lua`): patrones fijos al leer (`PATRON_PROTO`, `PATRON_TIPO`), tablas que se reusan para Gente (`datoSaludo`, `datoPos`) y la cola reemplaza un mensaje que espera en su misma tabla.
- **R51** (`Curacion/Mapa.lua`, `Hechizos.lua`): tras `SPELLS_CHANGED` (2 s de calma, fuera de combate), un clic cuyo hechizo ya no está en tu libro avisa «Tu clic derecho ya no tiene hechizo…» con «Elegir otro»; se compara con lo que sabías antes (al entrar no hay falsas alarmas) y no repite lo que ya ofrece una mejora (`M.SabeEntrada`, `M.RevisarPerdidos`).
- **R57** (`Comodidades/Misiones.lua`): con las bolsas llenas no toma sola una misión que da un objeto (`AlfaDatos.Mision(q).entregaObj`, solo se pregunta con las bolsas llenas) y lo dice una vez; la que Alfa tomó y lleva tiempo (`C_QuestLog.GetTimeAllowed`, o `limite` de los datos) dice «… lleva tiempo: tienes 15 min…».
- **O35** (`Combate/Recargas.lua`, `Combate.lua`): `SPELL_UPDATE_COOLDOWN` se registra solo mientras corre alguna recarga larga (y la barra está prendida).
- **O39** (`Comodidades/Info.lua`): solo se escribe el texto que cambió y solo se acomoda la barra si cambió un ancho o algo apareció o se fue; forzado al mostrarla y al cambiar de estilo.
- **C52** (`Comodidades/Vuelo.lua`): `dondeVoy` salta los tramos sin lugar (o de otro continente) en vez de rendirse; sin ninguno, sigue por el tiempo.
- **U38** (`Lya/Guia.lua`): nueve lecciones nuevas en los datos de la guía de Lya (Conseguir, mapa por dentro, podio, ¡Nivel N!, dos pantallas, acomodar, modo, perfiles, calma), con su botón cuando lo hay y solo si su módulo está.
- **U32** (`Lya/Pagina.lua`): el subtítulo de Lya, «Tu loba compañera: consejos, ánimo y siempre a tu lado.» (55 letras; con `renombrar_texto.py` y sus 8 idiomas al día).
- **U26** (mis módulos): «Ver en Combate» de la caída, el color de Curación, «¿Listos?» / bufos de Curación y «Seguir» de las historias de Lya: en combate quedan en espera (`N.FueraDeCombate`) y dicen «Lo abro en cuanto termine la pelea.» (o «Lo hago…»). Los demás «al salir de combate» de mis módulos ya esperaban o son explicaciones (no acciones).
- **U31** (`renombrar_texto.py`, con el inglés y los 7 idiomas reescritos): fuera «/reload» en dos textos de Comodidades (minimapa, chat) y uno de Paisaje.
- **U75**: «El diario está apagado…» y «Préndelos abajo…» (Lya) y «Está apagado… Préndelo en Ajustes > La Jauría» (Censo) ya traen su botón «Prenderlo/Prenderlos», que lo prende y repinta.
- **«Lo nuevo para ti» 1.4.8** (`Lya/LoNuevo.lua`): seis puntos (la ventana y los ajustes propios, comparar objetos, las comodidades propias, las misiones con bolsas llenas y tiempo, el clic de Curación sin hechizo, las lecciones nuevas de Lya). `prueba_145_ux` paso 24 pasa.

## Pruebas (con `ALFA_DIST=dist8-e`)

- `prueba_148_e.lua`: 18 pasos, 0 errores; con HEAD falla en los 18.
- Las viejas de mis módulos: 122, 125, 127/128/130/143_manada, 130/131/142/143_combate, 130_curacion, 132_cerca, 137_comodidades, 137_oficios, 142_social, 143_lya, 145_ux, 147_e, prueba_letras: 0 errores. `prueba.py` entero (con lo de todos los paquetes a medias): fallan 131_manada (lo de Rutas en MapaGrupo; el paquete A ya la está cambiando), 137_mundo, 138_mundo, 137c_personaje (bolsas), 140_depuracion (Rutas) y 140_ventana (transiciones de la ventana): ninguna es de mis archivos.
- `revisar.py`: sin errores; `humo.py`: 0 errores; `textos.py estado`: 0 faltan.
- `tools/fabrica.py`: 926 rutas, 0 cambiadas.

## Qué revisar en el juego

1. **Sin el cambio del puente nada cambia** (el motor sigue vendiendo/reparando). Con él: abrir un comerciante con grises y un objeto marcado (Ctrl+Alt+clic): una sola línea «Vendí N cosas…» y «Reparé tu equipo…»; con Mayús, nada.
2. Ctrl+Alt+clic en un objeto: basura → guardar → nada, y el globo dice la marca. Las marcas de antes siguen.
3. Prender «rechazar duelos» y pedirle un duelo a un amigo y a un desconocido.
4. Con las bolsas llenas, hablar con un PNJ que da una misión con objeto (con «Aceptar todas» prendido): no la toma y lo dice.
5. Curación: olvidar un rango (o cambiar de talentos) con ese hechizo en un clic: sale «Un clic de Curación se quedó sin hechizo».
6. `/alfa manada estado`: las líneas «Lo que sale/llega, por tipo».
