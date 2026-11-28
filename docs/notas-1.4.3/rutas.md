# 1.4.3 — Rutas, misiones y la flecha (mejoras 31-40 y la parte Rutas de la 1)

Build propio: `dist-rutas`. Prueba: `tools/banco/prueba_143_rutas.lua` (13 pasos, 0 errores; `tools/falla_antes.py` confirma que falla con HEAD). Escenas viejas de rutas corridas sin errores: 127-133, 137, 139 misiones (1 y 2), 140 misiones y mundo, 141 misiones/viaje/materiales, 142 rutas/mapa/objetos, y `prueba_botones` con `BANCO_PAGINAS=rutas,questing` (160 botones, 0 errores). `revisar.py`, `humo.py` (19 módulos, 30 páginas, 0 errores) y `globales.py` (0) limpios.

Textos: 95 claves nuevas en `M.EN` de `src/Alfa_Rutas/Textos.lua` (bloque al final) y 98 en `textos/<loc>/Alfa_1.4.3-rutas.json` (7 idiomas, mismos huecos, sin `%1$s`).

## (a) Mejoras y arreglos

**31. Circuito de la zona a un clic.** Ya existía (`Circuito.lua`: recoger, hacer y entregar en un recorrido con vecino más cercano + 2-opt), pero solo desde la página Ruta, el rastreador y la Enciclopedia. Ahora también: tecla `ALFA_RUTAS_CIRCUITO` (Bindings.xml), el clic derecho de la flecha (`Flecha.lua`) y `/alfa rutas circuito`. Archivos: `Circuito.lua`, `Bindings.xml`, `Flecha.lua`, `Rutas.lua`.
- ES: «Circuito de la zona» a un clic: con su tecla, desde el clic derecho de la flecha o con /alfa rutas circuito; todas las misiones de aquí (tomar, hacer y entregar) en un solo recorrido.
- EN: The zone circuit in one click: with its key, from the arrow's right-click or with /alfa rutas circuito; every quest here (pick up, do and turn in) in a single run.

**32. Aviso de escolta o con tiempo antes de aceptarla.** Nuevo `Escolta.lua`: en `QUEST_DETAIL` mira el texto de la misión (palabras de escolta en los 10 idiomas) y el límite de tiempo de la base del motor (`QuestDB.TimeLimit`, sin cargarla); si se aceptó sin ventana, `QUEST_ACCEPTED` + `C_QuestLog.GetTimeAllowed`. Una vez por misión; en combate espera (`N.FueraDeCombate`); nunca en instancias. Ajuste `rutas.avisoEscolta`.
- ES: Antes de aceptar una misión de escolta o con reloj, Lya te avisa: cuánto tiempo tendrás y que no dejes sola a quien acompañas.
- EN: Before you accept an escort or timed quest, you get a heads-up: how much time you'll have and to stay close to whoever you're escorting.

**33. Misiones grises en el registro, soltarlas de un clic.** `Grises.EsSoltable(qid)` + el menú del registro y del seguimiento (`Contrato.lua`): una gris que no vale la pena dice «Misión gris: ya casi no te da experiencia» y trae «Alfa: soltar esta misión gris», que pide confirmación (`Grises.Abandonar` → `K.Dialogo` con `peligro`). `AbandonQuest`/`SetAbandonQuest` no tienen `HasRestrictions` en `QuestLogDocumentation.lua`; igual solo pasa con el clic del jugador y su confirmación. Las que dan algo raro o abren la cadena no se ofrecen (con el Codex cargado).
- ES: Clic derecho en una misión gris de tu registro: Alfa te dice que ya casi no da experiencia y la sueltas de un clic (siempre te pregunta antes).
- EN: Right-click a grey quest in your log: Alfa tells you it barely gives experience and you can drop it in one click (it always asks first).

**34. «Eso ya lo tienes guardado».** Nuevo `EnBanco.lua`: los objetos que pide la misión (`QuestDB.GetQuest`, objetivos `item`) contra lo de Bolsas: `AlfaBolsas.EnBanco(id)` si existe (acepta número o tabla `{ banco, bolsas, otros }`), si no `AlfaBolsas.Cuantos` y `AlfaBolsas.QuienTiene`. Avisa al ver o tomar la misión y, al abrir el banco, «Saca del banco: …». Ajuste `rutas.avisoBanco`.
- ES: Si una misión pide algo que ya guardaste en tu banco o que tiene otro de tus personajes, te lo digo; y al abrir el banco, qué sacar para tus misiones.
- EN: If a quest asks for something already in your bank or on another of your characters, I'll tell you; and at the bank, what to take out for your quests.

**35. Elegir recompensa: lo puesto y el precio de venta.** Ya había dos partes: la marca en la ventana de la misión (`Alfa_Comodidades/Misiones.lua`, no es de Rutas) y «Elige: …» en el rastreador. Nuevo en `Recompensa.lua`: `Rc.Comparar/Rc.Decir` y en el menú del registro «Alfa: ¿qué recompensa me conviene?»: la mejor para tu clase con su % sobre lo puesto (`Gear.QuestPick`) y la que más vale al venderla (`C_Item.GetItemInfo`, precio 11), antes de llegar a entregarla.
- ES: Desde tu registro, «¿qué recompensa me conviene?»: la mejor para tu clase comparada con lo que traes puesto, y la que más vale si la vendes.
- EN: From your quest log, "which reward suits me?": the best one for your class compared with what you're wearing, and the one worth the most if you sell it.

**36. Flecha a pie o en montura.** Nuevo `Montura.lua`: un gancho `Travel.WalkCostHook` del motor abarata los tramos a pie según tu montura (velocidad real montado, si no +60 %); los tramos rectos de más de 2500 yd no (pueden cruzar agua). Solo cambia la elección del camino; los tiempos siguen siendo los reales. Ajuste `rutas.montura` = `auto` (de fábrica: en montura si vas montado) / `pie` / `montura`, en Ajustes > Misiones y en el clic derecho de la flecha («Camino: …», cada clic pasa al siguiente). Rehace el camino al cambiar (o al montarte en `auto`), nunca en combate. El factor se guarda 1 s (el planificador llama el gancho miles de veces).
- ES: La flecha piensa el camino a pie o en montura: montado, prefiere cabalgar en vez de esperar un barco o un vuelo que casi no ahorra. Cámbialo con clic derecho en la flecha.
- EN: The arrow plans the route on foot or mounted: when mounted it prefers riding over waiting for a boat or flight that barely saves time. Switch it by right-clicking the arrow.

**37. Tiempo de llegada a tu velocidad real.** `Arrow.Velocidad()` (motor/Alfa/Nav/Arrow.lua): la velocidad de ahora si te mueves, si no la de correr; un valor secreto se descarta antes de compararlo (7 yd/s). La tarjeta de viaje camino al muelle dice «~20 s» a tu paso (`d.eta`): en la tarjeta grande y en el globo siempre; en la compacta solo si cabe entero (el renglón «1066 yd · Maestro de vuelo» manda, lo pide `prueba_140_mundo`). El total («llegas en») sigue siendo el del motor.
  - Error del juego real de la 1.3.9 `Rastreador.lua:1007: attempt to compare local 'vel' (a secret number value)`: ya no es posible (se arregló en la 1.4.0 con `N.Leer`); el paso 37 lo vuelve a probar con `GetUnitSpeed` secreta en `Rs.Distancia` y en la tarjeta.
- ES: La tarjeta del viaje dice cuánto tardas en llegar al muelle a tu paso de verdad: caminando, corriendo o en montura.
- EN: The travel card tells you how long it takes to reach the dock at your real pace: walking, running or mounted.

**38. Aviso antes de salir de la zona.** Nuevo `SalirZona.lua`: con misiones listas para entregar bajo el encabezado de esta zona en tu registro (sin cargar nada; las que tu guía entrega no cuentan), avisa al abrir el mapa de vuelos (`TAXIMAP_OPENED`), al empezar a lanzar la piedra de hogar (8690, `RegisterUnitEvent` del jugador: hay 10 s para cancelar) y cuando la flecha arma un camino que sale en vuelo/barco/zepelín/tranvía/portal/piedra (`ROUTE_CHANGED`). «Entregarlas primero» (vuelta a entregar o la más cerca) / «Me voy igual». Una vez por zona cada 10 min. Ajuste `rutas.avisoSalir`.
- ES: Antes de volar, tomar el barco o usar tu piedra, si dejas misiones listas para entregar en la zona, te lo digo y te llevo a entregarlas primero.
- EN: Before you fly, take the boat or use your hearthstone, if you're leaving ready-to-turn-in quests in the zone, I'll tell you and can take you to turn them in first.

**39. Cadenas: cuántas faltan y qué da al final.** `Cadena.lua`: `Ca.Faltan`, `Ca.LineaFaltan` («Cadena: te faltan 3 para terminarla · al final: Espada…») en el menú del registro; la ventana de la cadena dice «faltan N»; al entregar una de una cadena de 3 o más, aviso «Te faltan 2 de 4 para terminar la cadena. Al final: …» con «Ver la cadena». Solo con el Codex ya cargado. Ajuste `rutas.cadenaFalta`.
- ES: En las cadenas de misiones, Alfa te dice cuántas te faltan para terminarla y qué te dan al final.
- EN: In quest chains, Alfa tells you how many are left to finish it and what you get at the end.

**40. «Llévame a…» por ciudad.** Nuevo `Ciudades.lua` + `Viaje.lua`: un botón «Por ciudad» en la ventana: las capitales de tu bando (y la ciudad donde estás si tiene banco) y, en cada una, banco, casa de subastas, maestro de tu clase, maestros de oficio (los tuyos primero, resaltados), buzón y posada, con el nombre del PNJ; un clic pone la flecha y el viaje (sigue tras /reload, `IrMision.Recordar`). Datos del Codex (papeles de PNJ y buzones), amistosos y fuera de instancias, leídos poco a poco (`Tareas.lua`), guardados en la sesión. `/alfa llevame ciudad`; `AlfaRuta.LlevamePorCiudad(map?)`.
- ES: «Llévame a…» ahora tiene «Por ciudad»: elige una capital y ve directo a su banco, la subasta, tus maestros, el buzón o la posada.
- EN: "Take me to…" now has "By city": pick a capital and go straight to its bank, auction house, your trainers, the mailbox or the inn.

**1 (parte Rutas). /alfa confirmar.** 10 cosas nuevas en `Confirmar.lua` (142.llevame, 142.flecha, 142.lista, 142.recarga, 143.escolta, 143.banco, 143.salir, 143.ciudad, 143.montura, 143.eta) y una API para los demás módulos: `AlfaConfirmar.Agregar({ id, area, titulo, texto, abrir? })` (textos = claves de L de su módulo; id repetido se ignora).
- ES: /alfa confirmar trae lo nuevo de rutas para probarlo contigo en el juego.
- EN: /alfa confirmar now includes the new route features to try them with you in game.

## (b) Lo que no se pudo y por qué

- **33, marcar dentro de la lista del registro:** la lista del registro del juego (QuestMapFrame) no está en `referencia/` y engancharle texturas a sus botones sería a ciegas; la marca va en su menú de clic derecho (y el juego ya pinta en gris su título).
- **35, la ventana de la misión:** su marca y «Alfa te recomienda» viven en `Alfa_Comodidades/Misiones.lua` (no es de Rutas). Lo de Rutas es el aviso desde el registro y el rastreador. El precio de venta puede llegar vacío la primera vez (el juego aún no tiene el objeto): se pide y sale la siguiente.
- **36:** el motor nunca baja el precio de los tramos «medidos» por su motor de caminata más allá del gancho; el gancho no distingue nadar de cabalgar, por eso el tope de 2500 yd.
- **37:** el «llegas en» total y el tiempo de la flecha común siguen con la velocidad que el motor midió al planear (`planSpeed` de `Nav/Travel.lua`, upstream parcheado por `tools/parches.py`, que no toqué: lo comparten todos). En la tarjeta compacta el «~20 s» no sale si no cabe entero.
- **34:** `AlfaBolsas.EnBanco` aún no existía al escribirlo; se usa si aparece (número o tabla) y si no, `Cuantos`/`QuienTiene`.
- **38:** no hay evento para «vas a cruzar el borde de la zona» a pie; se avisa en los momentos de irte que sí se ven (vuelo, piedra, camino de la flecha con transporte).
- No anoté `Alfa_Nucleo/Zonas.lua:172: bad argument #1 to 'tonumber'` como mío (es del Núcleo; en el archivo de hoy esa línea ya no es un `tonumber`).
- `tools/lenguas.py` no corrió (estaba a medias: `prueba.hilos` no existía); los JSON nuevos entran al juego con `textos.py generar` (coordinador).

## (c) Líneas para CLAUDE.md

- **1.4.3 (rutas, 31-40):** Circuito a un clic (`ALFA_RUTAS_CIRCUITO`, menú de la flecha, `/alfa rutas circuito`). `Escolta.lua` (QUEST_DETAIL: palabras de escolta en 10 idiomas + `QuestDB.TimeLimit`; `rutas.avisoEscolta`). `EnBanco.lua` (`QuestDB.GetQuest` objetivos `item` vs `AlfaBolsas.EnBanco`/`Cuantos`/`QuienTiene`; `BANKFRAME_OPENED` «Saca del banco»). `Grises.EsSoltable` + «Alfa: soltar esta misión gris» en el menú del registro. `Recompensa.Comparar/Decir` («Alfa: ¿qué recompensa me conviene?»). `Montura.lua`: `Travel.WalkCostHook` (factor guardado 1 s, tope 2500 yd), `rutas.montura` auto/pie/montura, `Travel.Replan` al cambiar. `Arrow.Velocidad()` (secreta → 7) y `d.eta` en la tarjeta (compacta: solo si cabe). `SalirZona.lua` (TAXIMAP_OPENED, piedra 8690 por `RegisterUnitEvent`, ROUTE_CHANGED con tramo no a pie). `Cadena.Faltan/LineaFaltan/AlEntregar` (`rutas.cadenaFalta`). `Ciudades.lua` + «Por ciudad» en `Viaje.lua` (`/alfa llevame ciudad`, `AlfaRuta.LlevamePorCiudad`). `AlfaConfirmar.Agregar(x)` para que cada módulo sume lo suyo a `/alfa confirmar`. Prueba `prueba_143_rutas.lua`.
- **Banco (1.4.3):** con 9 agentes a la vez, otro módulo a medio editar rompe tu build; corre las escenas igual reponiendo en tu `dist-<area>` (no en `src/`) los `.lua` ajenos que no compilan con su versión de HEAD.

## (d) Para probar en el juego real

1. Una misión de escolta (p. ej. de acompañar a alguien) y una con reloj: el aviso sale al abrir su ventana, antes de aceptar, una sola vez.
2. Guarda en el banco algo que pide una misión, tómala: «Eso ya lo tienes guardado»; abre el banco: «Saca del banco». Con otro personaje que lo tenga: dice su nombre.
3. Clic derecho en una misión gris del registro: el título y «Alfa: soltar esta misión gris» con su confirmación; en una que no es gris, no sale.
4. Clic derecho en una misión con recompensas a elegir: «Alfa: ¿qué recompensa me conviene?» (la mejora y la que más vale; la primera vez el precio puede faltar).
5. Montado, «Llévame a…» un pueblo con vuelo cerca: con «Camino: en montura» cabalga, con «a pie» puede tomar el vuelo; el camino se rehace al cambiar. Revisar que no mande a nadar un lago.
6. Camino a un muelle: la tarjeta dice «~N s» a tu paso y baja al montar; en combate y en mazmorras, ningún error.
7. Con una misión lista en la zona: hablar con el maestro de vuelo, empezar la piedra y pedir un viaje en barco: «Antes de irte…» (una vez cada 10 min); moverse cancela la piedra.
8. Entregar una misión de una cadena larga (Codex cargado: abre la Enciclopedia antes): «Sigue la cadena» con cuántas faltan y el premio.
9. `/alfa llevame ciudad`: las capitales de tu bando; en una, banco, subasta, maestro de tu clase, tus oficios arriba, buzón y posada; un clic y la flecha va al PNJ correcto (y sigue tras /reload).
10. `/alfa confirmar`: las 10 cosas nuevas de rutas, con «Abrirlo» en «Llévame a…» por ciudad.
