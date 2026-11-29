# 1.5.0 — paquete 4 (comodidades): Bolsas, Comercio, Comodidades, Combate, Curación, Pesca y Paisaje sin el motor

Build: `ALFA_DIST=dist15-comodidades`. Textos: `textos/<loc>/Alfa_1.5.0-comodidades.json` (133 por idioma; los otros 22
ya estaban traducidos en otro archivo de ese idioma y no se pisan) y el inglés en `src/Alfa_Comodidades/Textos.lua`
(bloque «1.5.0 (paquete 4)», 155). Prueba nueva: `tools/banco/prueba_150_comodidades.lua` (22 pasos; **falla con HEAD**,
`tools/falla_antes.py`).

## Conteo `sin_polestar` de mis carpetas

| Módulo | Antes | Después |
|---|---:|---:|
| Alfa_Bolsas | 50 | 0 |
| Alfa_Comercio | 28 | 0 |
| Alfa_Comodidades | 20 | 0 |
| Alfa_Combate | 11 | 0 |
| Alfa_Curacion | 3 | 0 |
| Alfa_Pesca | 18 | 0 |
| Alfa_Vista | 0 | 0 |
| **Total** | **130** | **0** |

Además se quitaron los alias muertos (`local A = N.A`, `M.A`, `local N, A, L = M.N, M.A, M.L`) de las siete carpetas.
`python -I tools/sin_polestar.py --contar`: nada sube (no corrí `--aceptar`). `tools/fabrica.py`: 928 rutas, 0 cambios.

## Las comodidades del motor, ahora de Alfa (`src/Alfa_Comodidades`)

Mismos ajustes `qol.*`, mismos valores de fábrica (`Ca.FABRICA` en `Calidad.lua`; solo se registran si el motor no los
registró) y lo guardado de siempre en `AlfaCharDB.qol` (`buttonPos`, `restock`, `wearDeclined`, `resSickness`, `diedIn`,
`xp`). Escritos de cero contra `referencia/`: del motor solo se leyó qué hace cada ajuste. Texturas propias
(`Media/com-*.tga`, formas blancas que se tiñen) hechas con `tools/comodidades_texturas.py` (nuevo; nada del arte de Polestar).

Archivos nuevos (en el `.toc`, después de `Juego.lua`):

- `Paso.lua` — el paso vivo sin el motor (ver «Contrato con AlfaGuia»).
- `Botones.lua` — `AlfaQuestItemButton`, `AlfaHearthButton`, `AlfaTargetButton`, `AlfaRareButton` y la tecla
  `AlfaStepButton` (mismos nombres: las teclas de siempre sirven). `qol.itemButton`, `hearthButton`, `targetButton`,
  `targetPlate`, `targetAnnounce`, `rareButton`, `markTarget`, `markMob`, `markNpc`, `pingTarget`, `buttonScale`,
  `buttonTextSide`. Atributos, lugar y visibilidad por `N.FueraDeCombate`; los botones seguros se crean fuera de combate
  (un /reload en una pelea los arma al terminar). El de piedra también sale con un tramo «piedra» de la ruta de la flecha.
  Los nombres del de apuntar salen de los objetivos del paso (`nombres`, `pnj`/`nombre`) y de los datos de Alfa
  (`AlfaDatos.Mision(q).objetivos` y `AlfaDatos.Fuentes`, con `AlfaDatos.Nombre("pnj")`).
- `MapaVuelo.lua` — `qol.flightHighlight` (marca y escalas en TaxiFrame, animaciones del juego, `ui.reduceMotion`),
  `qol.flightAutoTake`; `MV.Tomar` es la tecla del paso con el mapa abierto.
- `Dialogos.lua` — un solo GOSSIP_SHOW: `qol.flightAutoOpen` → `qol.autoBind` (posada del paso; `CONFIRM_BINDER`) →
  `qol.stepGossip` → `qol.skipGossip`. Se tomó también `autoBind` porque va en la misma cadena (dos dueños elegirían dos veces).
- `Compras.lua` — `qol.buyGoals` (después de vender y reparar: `Mercader.Ocupado()`, nuevo) y `qol.restock` (botón
  «Reponer» bajo el comerciante, colgado de UIParent; `/alfa restock` solo si nadie más lo registró).
- `Recompensas.lua` — `qol.rewardHighlight`, `rewardAutoPick`, `rewardEquip`, con N.Equipo (`Rc.Leer/Ordenar` también los
  usa «Marcar la mejor recompensa» de `Misiones.lua`).
- `Mejoras.lua` — `gear.tooltip` (línea «Alfa · Rama» en el globo, `N.LineasObjeto`), `gear.pickTooltip` (con
  `AlfaDatos.FuentesDe(id).elegir` y `Mision(q).elegir`, solo con el catálogo ya cargado), `gear.bagArrows` y
  `gear.hideForPawn` en las bolsas del juego, y la oferta `qol.wearOffer` (`Oferta/Ponerla/NoEsta/Cerrar`, avisa `WEAR_OFFER`).
- `Fantasma.lua` — `qol.deathHelper` con los Espíritus sanadores de los datos (`AlfaDatos.Mundo(6491)`), la flecha
  sostenida (`N.Viaje.Sostener`), pines `N.Pines`, la entrada de la mazmorra si moriste dentro (`AlfaDatos.EntradaMazmorra`).
- `Experiencia.lua` — `qol.xpTracker` (datos, `/alfa xp` si nadie lo registró), `qol.xpTargetMark` (rayita en la barra
  del juego con `Paso.MetaNivel`) y `qol.boostedRest`; mensajes `QOL_XP_UPDATED` y `QOL_REST_UPDATED` de siempre.
- `Opciones.lua` — los interruptores de arriba; se registran al entrar **solo los que ninguna página trae** (mientras la
  página del motor siga, no salen dos veces). Y la API para los demás (abajo).

**Quién las hace (nunca dos veces):** las de arriba están en `AlfaComodidades.PROPIAS`, así el envoltorio del puente de la
1.4.8 (`Q.On` → false) ya se las apaga al motor. Dos cosas el motor las hace aunque su ajuste esté apagado para él (no
pasan por su `QoL.On`): la cuenta de experiencia y las líneas/flechas de equipo. Esas (`Ca.SIN_PUERTA = { xpTracker,
equipo }`) Alfa las hace **solo sin el motor** (`Ca.HayMotor()`: `AlfaBase.NavDelMotor()` da nil) o cuando el puente se
las apaga y lo dice (`AlfaBase.ComodidadesApagadas = { xpTracker = true, equipo = true }`).

### API nueva en `AlfaComodidades` (para los demás paquetes)

`Experiencia()`, `ReiniciarExperiencia()`, `Descanso()`, `ConsejoMuerte()` (= el de `QoL.GetDeathAdvice`, mismos campos),
`Vuelo()` → casilla, nombre (en vez de `QoL.Flight.node/destination`), `Oferta()/Ponerla()/NoEsta()/Cerrar()` (en vez de
`QoL.Wear.Offer/Take/Decline/Dismiss`), `LineaEquipo(enlace)`, `FlechaEquipo(enlace)`, `FuenteRaros(nombre, fn)`,
`Botones()` → `{ item, piedra, blanco, raro, tecla }`, `ObjetoDelPaso()`, `Reponer.{Cantidad, PonerCantidad,
CantidadObjeto, PonerCantidadObjeto}`, `BitacoraLlena()`, `ProtegidoPor(id, salvo)`, `LoProtege(nombre, id)`.

### Contrato con AlfaGuia (paquete 1) — acordado con el coordinador

`AlfaGuia.PasoVivo() -> indice, paso` con `paso.objetivos = { { tipo, mision, objeto, pnj, nodo, nivel, hecho, nombre,
nombres, cuantos, dialogo, opcional } }`; tipos que se usan: `usar`, `piedra`, `hacer`, `aceptar`, `entregar`, `hablar`,
`entrenar`, `comprar`, `posada`, `volar`, `subir`. Avisa **`ALFA_GUIA_PASO`** (`N.Emitir`) cuando cambia el paso o sus
objetivos (también escucho `N.AlDiario` y `ALFA_VIAJE_RUTA`). Sin AlfaGuia todo da nada (sin errores).
Revisado contra lo que el paquete 1 ya dejó en `src/Alfa_Rutas/Motor*.lua`: `PasoVivo()` da `i, Vista(i)` y cada objetivo
trae `estado` («hecha», «omitida», «na» no cuentan), `hecho`, `objeto`, `pnj`, `nodo`, `nivel`, `cuantos`, `opcional`;
la posada es `piedra` con `fijar`. Escucho también `ALFA_GUIA` y `ALFA_GUIA_AVANCE`. No trae `dialogo` (la opción de
charla) ni `nombre`/`nombres` de los bichos: sin ellos, stepGossip solo abre comerciante/instructor y el botón de apuntar
usa `AlfaDatos.Nombre("pnj")` (lo aprendido o el globo del juego). `QuiereMision(q, verbo)` con «aceptar»/«entregar».
Además, `Misiones.lua` pregunta `AlfaGuia.QuiereMision(verbo, q)` (antes `Engine.WantsQuest`) y `AlfaGuia.Mantener(seg)`
(antes `Automation.Keep`): sin ellas, ninguna misión es «de la guía» y no se pide que no cierre la ventana.

### Para el coordinador (puente y otros paquetes) — sin esto, algo de fuera de mis carpetas se queda sin dato

1. `motor/Alfa/Base/Puente.lua`: la automatización del motor leía `ns.LogFullHold` (lo escribía `Misiones.lua` en el
   motor, ya no): `ns.LogFullHold = function() local C = rawget(_G, "AlfaComodidades") return C and C.BitacoraLlena and C.BitacoraLlena() or false end`.
2. Raros del motor para el botón de raros (mientras exista): `B.AlConectar(function() local C = rawget(_G,"AlfaComodidades")
   if C and C.FuenteRaros and ns.Rares and ns.Rares.Nearby then C.FuenteRaros("motor", ns.Rares.Nearby) end end)`, y
   emitir `ALFA_RAROS` (o `RARE_NEARBY`, que ya escucho) cuando cambie.
3. Equipo del motor: para que el globo y las bolsas no lleven dos líneas/flechas mientras siga, envolver
   `ns.Gear.TooltipLines` (→ `{}`) y `ns.Gear.Bags.IsOn` (→ false) y poner `B.ComodidadesApagadas = { equipo = true }`.
   Hoy (sin eso) las propias esperan al motor y el motor sigue con las suyas: nada sale doble.
4. Quien lee todavía lo del motor que ahora es de Alfa (el motor ya no lo actualiza porque está cedido):
   `src/Alfa_Lya/Muerte.lua` (`QoL.GetDeathAdvice` → `AlfaComodidades.ConsejoMuerte`), `src/Alfa_Rutas/Vuelo.lua`
   (`QoL.Flight` → `AlfaComodidades.Vuelo`), `src/Alfa_Rutas/ObjetoMision.lua` (`QoL.Buttons` → `AlfaComodidades.Botones`),
   `motor/Alfa/UI/GuideFrame.lua` (`QoL.Wear.*` → `Ponerla/NoEsta/Cerrar`; `QoL.Rest.Parts` → `Descanso`),
   `motor/Alfa/Rares/Toast.lua` (`Buttons.RareCardMacro` → `M.Botones.Macro` de Comodidades, si hace falta publicarlo).
   La experiencia sigue siendo del motor mientras esté (Hoy/Sesión lo leen bien hasta entonces).
5. Si quieren que el viaje del coordinador lo sepa: la rayita de nivel usa `Paso.MetaNivel` (objetivo `subir`).

## Lo que **no** tiene reemplazo propio (siguen en el motor y no los cedí)

`qol.questLoot` (objeto que empieza misión en el botón, con brillo), `bagGlow`, `bagSpace` + `AlfaBagButton` (Space.lua),
`stepInteract` (la tecla del paso habla/despoja/acepta), `guideNameTarget`, `levelUpSpells`/`oldRanks` (datos de hechizos
por nivel), `ridingReminder`, `breathWarning`, `instanceTrack`, `questTooltips`/`questLevels`/`nameplateIcons`/
`mapObjectives`/`minimapObjectives`/`turnInMarkers`/`availableQuests`/`lowLevelQuests` (van con la base de misiones del
motor). Ojo: el motor crea su propio `AlfaStepButton`/`AlfaQuestItemButton` (las teclas ahora llegan a los míos, que se
crean después con el mismo nombre); su `stepInteract` (apagado de fábrica) deja de responder a la tecla mientras siga.
`Comodidades/Vuelo.lua` sigue pegado al temporizador de vuelo del motor (`AlfaFlightTimer`, se busca por nombre): sin el
motor no hay recuadro y la línea de la siguiente parada no sale (no es de mis carpetas rehacer el temporizador).
«Guíame» de Comercio y Pesca ya no arma una guía de pasos (`Lookup.Guide`): lleva la flecha al lugar más cercano de donde
sale (recolección → `AlfaRecoleccion.Llevar`; misión → `AlfaRuta.LlevameMision`; lo demás `AlfaDatos.MejorFuente` +
`Lugares`). Pesca: instructores = los que **enseñan y venden la caña básica** (los datos no dicen el oficio del instructor).

## Mejoras hechas

- **R45** (`Comercio/RecetasZona.lua`): el índice de recetas sale del catálogo de Alfa (`AlfaDatos.CadaObjeto/Objeto`,
  grupo «recipe», oficio, rango, hechizo) y sus vendedores (`FuentesDe/Fuentes`); «existencias limitadas» = el vendedor la
  tiene con tope (`AlfaDatos.Vende`: `maximo > 0`, el maxcount de las bases; `Rz.Tope`).
- **R48** (`Bolsas/ParaMisiones.lua`, `Uso.lua`, `Bolsas.lua` `M.FaltaDeMisiones`): qué misiones piden un objeto
  (`AlfaDatos.PideObjeto`) y cuánto falta según tu registro (`N.Cliente.ObjetivosMision`; sin eso, la cuenta de los datos
  menos lo de tus bolsas). Al pintar las bolsas no carga los datos (solo si ya están, con índices).
- **R49** (`Combate/MarcaMision.lua`): la marca de las placas con los datos de Alfa: los bichos que cuentan para una misión
  de tu registro y los que sueltan lo que te falta juntar (`MM.ArmarFaltan`, una vez por cambio del registro, fuera de
  combate; los datos se cargan 5 s después de que hagan falta, nunca al aparecer una placa).
- **R58** (`Comodidades/Misiones.lua`): no toma sola una misión de un grupo excluyente si aún puedes tomar otra del grupo
  (`AlfaDatos.Mision(q).exclusiva` + `Elegible`); lo dice una vez («No tomé X: tomarla cierra para siempre Y…»). Fuera
  `Alfa.Closes`. (Antes solo con `behavior.warnClosing`; ahora siempre, como decía el comentario.)
- **C59** (`Comercio/Precios.lua`): la tendencia compara contra la **mediana** de los días anteriores (`M.Mediana`).
- **C60** (`Precios.lua`, `Gangas.lua`): el día del historial es el de tu reloj (`M.DiaDe`, desfase por hora).
- **O46** (`Precios.lua`): `M.Anotar`/`M.Historia` leen y escriben el historial en dos listas que se reusan (sin una tabla
  por punto); `M.LeerHistoria` sigue para los demás.
- **O49** (`Comercio/Envios.lua`): sin el sondeo de cada 0,5 s: ganchos `K.Enganchar` al `OnShow/OnHide` de
  `SendMailFrame` y de la placa del buzón, y al combate.
- **U69** (`Curacion/Hechizos.lua` `M.ColorTipo`, `Marcos.lua`): los colores de perjuicio son los del Kit
  (`K.ColorPerjuicio`, con daltonismo); la curva del juego se rehace al cambiar estilo o `nucleo.daltonico`.
- **O75** (`Vista/Filtros.lua`): el grano se mueve con un `AnimationGroup` de `TextureCoordTranslation` (seis saltos de
  0,07 s); sin esa animación, el reloj de antes. `F.GranoEnMovimiento()`.

## Pruebas (con `ALFA_DIST=dist15-comodidades`)

- `prueba_150_comodidades.lua`: 22 pasos, 0 errores; con HEAD falla (`falla_antes.py`).
- Viejas que simulaban el motor y ahora simulan lo propio («puente 1.5.0»): `prueba_128_rutas` (recompensas: `Co.Recompensas`),
  `prueba_129_comercio` (vigía: `AlfaComodidades.Oferta/Ponerla`), `prueba_132_hoy` (grano con animación),
  `prueba_137_comodidades` (`AlfaComodidades.BitacoraLlena`), `prueba_138_candado` (`AlfaComodidades.BasuraEn/LoProtege`;
  lo que pide una misión tampoco se vende, R47), `prueba_138_oficios` (`AlfaDatos` en vez del Codex, con `maximo` = R45),
  `prueba_139_modulos` (`N.Equipo.Rama`), `prueba_140_diario` (`AlfaDatos.PideObjeto` + `N.Cliente`).
- `prueba.py` completo: `prueba_ajustes` 0 errores en sus 3 fases; TEXTURAS 0, GLOBALES 0, IDIOMAS 0 errores; LEGAL:
  «Pawn» en `Mejoras.lua` (convivir con `gear.hideForPawn`) anotado en `PERMITIDOS` de `tools/legal.py`. Las 36 escenas
  que fallan en el árbol de ahora fallan igual (o pasan solo con una copia más nueva de lo de otros) en la copia con mis
  carpetas como en HEAD: ninguna es mía (el `Options.lua:3567` a medias de otro paquete, Rutas/guías, Lya, Manada…).
- Para separar lo mío de lo de los demás paquetes armé una copia del árbol con mis carpetas como en HEAD (lo de los demás
  tal cual) y corrí lo mismo: ver el resultado de `prueba.py` en el informe.

## Qué revisar en el juego

1. Con una guía de Alfa (AlfaGuia): el botón del objeto, el de piedra y el de apuntar salen con el paso; un clic en el de
   apuntar pasa al siguiente nombre; las teclas de siempre funcionan.
2. Maestro de vuelo: el mapa se abre solo, el destino tiene la marca (flecha que sube y baja, aro) y las escalas en el color
   de acento; Mayús al hablar deja la charla.
3. Entregar con dos recompensas: flecha verde en la mejora, marco en la mejor, moneda en la más cara; el globo de cada una
   dice «Alfa · <rama>» (sin el motor: con el motor, la línea es la suya).
4. Morir y salir como fantasma: la flecha va al cuerpo o al ángel con una línea; en una mazmorra, a la entrada.
5. Comerciante con agua/flechas por debajo de la cuenta: «Reponer (x)» bajo la ventana, nada sin el clic.
6. Buzón: la placa «Mandar a tu alt» aparece y se va al cambiar a «Enviar» y volver (sin sondeo).
7. Paisaje con grano: se mueve igual que antes.
