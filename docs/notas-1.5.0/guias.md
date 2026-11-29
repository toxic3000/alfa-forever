# 1.5.0 — paquete 1: el motor de guías propio (AlfaGuia)

## Las firmas finales (para el adaptador `N.Guia` del coordinador)

Todas en `src/Alfa_Rutas/Motor.lua`, `MotorPasos.lua`, `MotorFlecha.lua`; global `AlfaGuia` (= `M.Guia` en Rutas).

| Función | Da |
|---|---|
| `Actual()` | `{ id, titulo, total, pasos }` o nil (espejo: `title`, `steps`) |
| `Indice()` | el paso que se mira: el vivo, salvo que mires otro (`Ir`); nil sin paso vivo |
| `PasoVivo()` | `i, paso` (paso = `Vista(i)`) o nil |
| `Vista(i)` | `{ indice, texto, tipo, estado, objetivos, metas (= objetivos), actual, seccion, por, mapa, x, y, dialogo, clave }` + espejo `index, title, status, goals, current, skipped` (formato-guias.md, «La forma final de un paso») |
| `Avance()` | `hechos, total` (los pasos que aplican; los opcionales sin hacer no cuentan) |
| `QuiereMision(q, verbo)` | bool (`verbo` = `"aceptar"`, `"entregar"` o nil: cualquiera; de aquí en adelante, o fijada) |
| `Total()`, `Ir(i)`, `Siguiente()`, `Anterior()` | |
| `Omitir(i)` → i, `Desomitir(i)` → bool, `Omitido(i)`, `SaltarHasta(i)` → n, `Reiniciar(id)` | (sin i: el vivo) |
| `OmitirMision(q, si)`, `MisionOmitida(q)`, `Fijar(q, si)`, `Fijada(q)`, `Fijadas()` | todas las guías |
| `MarcarMeta(i, j, si)`, `MetaMarcada`, `MetaHecha(i, j)`, `OmitirMeta(i, j)`, `ApuntarMeta(i, j)` → ok, texto | |
| `Pestanas()` → `{ { id, titulo, hechos, total, activa, guideId, title } }, activa` | hasta `MAX_PESTANAS` = 12 |
| `AbrirPestana(id, activar, en)`, `Abrir(id)`, `CerrarPestana(i, callado)`, `ElegirPestana(i)`, `ReabrirCerrada(id)` (vuelve a su lugar), `Cerradas()`, `MoverPestana(a, b)` | `nil, "nada" | "pestanas" | "combate" | "paquete"` |
| `HacerLugar = fn(id) -> true` | lo pone EnCurso.lua: con las 12 llenas quita la más vieja |
| `Destino()` → `mapa, x, y, etiqueta, objetivo, i` | la flecha del paso vivo |
| `EsMiDestino(t)` | la flecha la puso la guía (no tú) |
| `Catalogo(esquema, filas)`, `Registrar(def)`, `Quitar(id)`, `Lista(filtro)`, `Ficha(id)`, `Titulo(id)`, `Hay(id)`, `ParaTi(id)`, `Sugerencias(n)`, `Siguientes(id)`, `Terminada(id)`, `Misiones(id)`, `Progreso(id)` | |
| `Perdida()` → q, título; `ResponderPerdida(q, "volver" | "sacar")` | una tomada que salió del registro |
| `Cerca()` → `{ { paso, meta, texto, mapa, x, y, yardas, mision } }` | «Mientras estás aquí» (lo de 40 pasos adelante a 150 yd) |
| `Entrenar()` → `{ nivel, pnj, mapa, x, y }` o nil | hechizos de clase por entrenar (nivel par) |
| `Mantener(clave, si)`, `Mantenido()` | (paquete 4) el motor propio no cierra ventanas del juego; quien lo haga pregunta antes |

**Mensajes** (`N.Emitir`, nombres estables): `ALFA_GUIA (id)`, `ALFA_GUIA_PASO (vivo, antes)`, `ALFA_GUIA_AVANCE`,
`ALFA_GUIA_VISTA (i)`, `ALFA_GUIA_PESTANAS`, `ALFA_GUIA_OMITIDO (i, q)`, `ALFA_GUIA_FIN (id)`, `ALFA_GUIAS`.
Equivalencias con los del motor viejo: STEP_CHANGED → ALFA_GUIA_PASO, STEP_UPDATED → ALFA_GUIA_AVANCE, GUIDE_CHANGED →
ALFA_GUIA, TABS_CHANGED → ALFA_GUIA_PESTANAS, GUIDE_COMPLETED → ALFA_GUIA_FIN, PLAYER_SKIPPED_STEP/STEP_SKIPPED →
ALFA_GUIA_OMITIDO, GUIDES_REGISTERED/PACKS_CHANGED → ALFA_GUIAS.

**Estados:** paso `vivo | hecho | pendiente | omitido | na | opcional` (solo metas opcionales sin hacer: no detiene ni
cuenta); objetivo `hecha | abierta | pendiente | omitida | na`. Un `aceptar` cuya previa (o nivel) falta está
`pendiente` (espera a la entrega del mismo paso) y nunca lleva la flecha; tampoco un `entregar` sin terminar.

**Formato:** `docs/notas-1.5.0/formato-guias.md` (texto `A783@823 E783@197`…, tabla, catálogo, paquetes
`Alfa_Guias_<Facción>_<tramo>`, estado `AlfaCharDB.guia`, migración 6).

## Qué hice

- **Formato** (`formato-guias.md`) y **motor** (`Motor.lua` registro/estado/pestañas/API, `MotorPasos.lua` leer pasos,
  hecho por objetivo, vista, `MotorFlecha.lua` flecha, llegar, eventos). Lo hecho sale del juego: `C_QuestLog`
  (`GetAllCompletedQuestIDs` una vez por entrega, `IsOnQuest`, listas y objetivos por `N.Cliente`) por `N.AlDiario`,
  `PLAYER_LEVEL_UP`, `BAG_UPDATE_DELAYED`, `SKILL_LINES_CHANGED`, `QUEST_TURNED_IN`, piedra (8690,
  `HEARTHSTONE_BOUND`), entrenador (`TRAINER_SHOW/CLOSED`) y un reloj de 1 s **solo** mientras el paso vivo espera
  que llegues (`ir`, `volar` al aterrizar, `barco`). Lugares de `AlfaDatos` (quien da/recibe, objetivos, fuentes,
  vendedor, entrenador de clase), el más cercano a ti; nombres del juego.
- **Flecha:** `N.Viaje.Destino` con el destino del paso vivo; si pones otro a mano (`DestinoPropio`), no lo pisa
  hasta que lo sueltes. Ajuste nuevo `rutas.guiaFlecha` (sí).
- **Migración 6** (`P.Heredar`, también al entrar con cada personaje porque la 6 corre una vez por cuenta):
  `AlfaCharDB.skippedQuests`/`pinnedQuests` → `AlfaCharDB.guia.omitidas/fijadas`. Copia, no borra.
- **Rastreador.lua en AlfaGuia** (con su propio cuándo verse: `ui.shown`, `ui.combat`=hide, `ui.instance`=hide hasta que
  lo abras dentro; el pedido `GUIDE_FRAME` del motor solo hace que revise). El fin de guía sale de `ALFA_GUIA_FIN`
  (`Rs.PedidoFin`; las especiales no traen tarjeta). Textos de meta propios (`lineaMeta`, `sublinea`, `barraMeta`:
  fuera `A.UI.GoalLine/GoalSubline/GoalBar/PlainGoalText/GuideLabel/StepNo/...`); «Mientras estás aquí» = `AlfaGuia.Cerca`;
  el objeto de misión = el que eligió el botón seguro (`M.Objeto.Boton().itemID`). Ya no pasa `GetStepView` por
  `N.VistaPaso` (sin vuelta con Reloj.lua). Pestañas: el menú de la cabecera (como antes).
- **Dos agentes míos** migraron el resto de Rutas (todas las llamadas a `Engine`, `Guides`, `CharState`,
  `RegisterPack/RegisterGuide`, `Lookup.Guide/BuildGuide/QuestBlock/AcceptPre`): Restablecer, EnCurso, Siguiente,
  Hora, Historial, MiNivel, Nivel, Comprar, Vuelo, AlSubir, Senalar, Flecha, Peligro, Grupo, Entrega, Vuelta,
  Contrato, Cerca, OficiosComprar, ObjetoMision; Guias (convertidor `G.AGuia/G.AMeta/G.Convertir`: lo que arma Rutas →
  formato propio; `categoria = "plan"`, especiales ocultas), Oficios, Biblioteca, Asistente, Pagina, PaginaPlanes,
  Cerrar, CerrarTodo, Conseguir, Camino (`M.Camino.Mostrar(desde)` con `Siguientes`), Recoger, Plan, Indice, Planes.

- **Arreglos que salieron al pasar las pruebas de otros módulos** (dos agentes más): pasos de oficio «hasta rango N»
  (`paso.hastaOficio`, Guias/Oficios/MotorPasos), un «ir» con solo un nombre de lugar lleva verbo («Ve a …»,
  `conVerbo`), el nombre del PNJ de una entrega no se pierde (`o.nombre`), el rastreador lee el global `AlfaGuia` en
  cada llamada (proxy `Gu`). Pruebas con puente 1.5.0: 126, 127_lya, 137_hoy, 137b_notificaciones, 137c_mundo,
  138_cierre, 139_interfaz, 139_misiones, 139_misiones2, 139_oficios, 139_revision, 140_bugs, 140_dia, 140_hud,
  140_misiones, 140_oficios, 143_uxb, 145_opt, humedales. Siguen fallando solo por código de otros paquetes que la
  copia en HEAD no trae: 139_oficios «clic en la flecha» (Recoleccion `N.Viaje.OtroLugar`), 140_oficios paso 73
  (Recoleccion/Junta.lua), 137e «Guíame» (Enciclopedia); 140_dia en la carpeta de todos se corta al entrar en
  `Alfa_Bienvenida/Bienvenida.lua:429` (otro paquete).

## Mejoras
- **R23** Disponible.lua desde `AlfaDatos.Mision` (razas/clases → facción, raza, clase; previas «todas» y cada grupo
  «una de»; las que piden otra activa; excluyentes con `AD.Elegible`; oficio; fiesta si quien la da es de fiesta). El
  motor (`A.QuestDB`) solo para una de Forever (id ≥ 30000) que Alfa no conoce. Fuera el gancho `A.Requisitos`
  (Bloqueo/Cadena para el motor viejo) y `D.Cadena`.
- **R24** Cadenas.lua desde `AD.Siguientes` + `Disp.Estado` (sin QuestDB ni Codex); `Cadenas.Abre(q)` («Esta misión abre
  “X”» / «… N misiones») en la entrega del rastreador; el `por` de un paso de entrega dice cuántas abre. El premio de
  una gris valiosa, del juego (`GetQuestLogRewardInfo`, solo las de tu registro).
- **C31** `Ligero.mundo` solo con `C_Map.GetWorldPosFromMapPos` (fuera `Cl.MapaAMundo` con los marcos del motor; un
  punto «de la época», marco "e", ya no se convierte); `Ligero.Mundo` público para el banco.
- **U47** (agente B) nombres distintos: «ruta de entregas» (Cerrar), «Mis rutas», «Mis planes», guía; Lya lo explica
  (`AlfaLya.Ensenar`, `rutas.nombres`).
- **U50** cada paso dice por qué va así: `Vista(i).por` (por tipo, o el `por` que pone Rutas: «Junto por PNJ: entregas N
  aquí», «Es lo más cerca de donde estás», «Lo que sigue pide nivel N…»).
- **O26** (agente B) «lugar» de Mis planes: radio según el lugar (15 yd servicio, 40 entrada, 25 lo demás, +10 si
  empezó a 1500 yd o más); nunca «llegaste» en un vuelo.

## Lo que queda sin pareja propia (preciso)
- `Oficios.lua` `leerMotor` (7: `Guides.Get/GuideMatches/CandidateMatches`) y `Conseguir.lua` `leerGuias` (3: `Guides.Get`):
  leen las guías de oficio de Polestar **como datos** (entrenadores por rango, recetas, qué comprar). Sin ellas, la
  guía de oficio de Alfa se arma con menos. Falta un dato propio de oficios (recetas por rango y su entrenador).
- `Pagina.lua`: 6 `A.L["Quests"]` (rótulos del motor en la página de ajustes).
- Datos (no eran de este encargo, quedan contados): Indice (Codex 26, Dungeons 17, Lookup 14, Levels 3), Plan (Lookup
  11, Codex 6), Base (Codex 14: `M.XPMision` y búsquedas), Nivel (Levels 9: la tabla de XP del motor), Cerca (`Nav.nearby`,
  Search), Barcos/Entrega/CerrarTodo/MapaGrupo/RutaGrupo (`Pins`), Escolta/EnBanco/Ligero (`QuestDB` para Forever),
  Cadena, Vuelta, Grupo, IrMision, Grises, Circuito, Ciudades (Codex), Recompensa (Gear/ItemDB), Vuelo/ObjetoMision/
  Ciudad/Planes (`QoL`), Peligro (`Maps.GetZoneLevels`), Flecha/Rastreador (`Nav.arrow` modo y `ResetArrowPosition`).
  `Alfa_Rutas`: **819 → 340** usos (motor de guías: 0 salvo los 10 de Oficios/Conseguir).
- `AlfaGuia` no trae: preguntas de grupo («¿la haces con tu manada?»), elección de mazmorra en la guía, puntos
  alternativos de un objetivo (`CycleSpot`), secciones con rango de oficio, ni el «paso de nivel con XP» del motor
  (Nivel.lua lo saca de tu barra). La reputación que pide una misión no está en los datos propios (Disponible no la mira).

## Para el coordinador
- Pedidos ya hechos: `Rastreador.lua` ya no pasa nada por `N.VistaPaso`; `AlfaCerca.Lugar(tipo, linea)` (= `Cerca.Lugar`);
  `AlfaRuta.VerPasos()` (abre «Todos los pasos» del detalle). `Rastreador` lee el global `AlfaGuia` en cada llamada
  (un proxy `Gu`), así que una prueba que lo cambie lo ve igual que Hoy por `N.Guia`.
- **No hecho en esta oleada (paquete 2):** `GuideFrame.lua`/`Picker.lua` del motor (abrir ajustes con `N.Ventana.Abrir`)
  no los toqué: ya no se usan para las guías de AlfaGuia y se borran con Polestar. Las ~370 claves `ns.L` de
  `Options.lua` de guía/flecha/mapa siguen con las del motor: darles claves propias cuando esas páginas pasen a Rutas.
- **N.Viaje no tiene «capa de guía»:** la guía pone su destino como uno propio y lo reconoce con `EsMiDestino`. Con el
  motor de Polestar cargado, su ventana/flecha de guía sigue viva por dentro: si un jugador tiene una guía de Polestar
  abierta, `AlfaGuia` pisa su punto (no hay forma de saber si es «suyo» o tuyo salvo `DestinoPropio`). Al borrar
  Polestar se arregla solo.
- **Sin guías generadas, el rastreador solo muestra «Mis rutas», «Cerrar mis misiones» y oficios** (las de Polestar ya no
  se ven). `tools/guias.py` debe escribir el catálogo (`Alfa_Guias`) y los paquetes con `G.Catalogo/G.Registrar`.
- `ROUTE_CHOICE` del motor ya no llega: el rastreador llama `M.Camino.Mostrar(id)`.
- `tools/prueba_requisitos.py` probaba `Disp.Bloqueo/Cadena` para el motor viejo con el Codex: ya no aplica (no está en
  `prueba.py`); se puede borrar o rehacer sobre `Disp.Estado`.
- **El banco:** su `bit.band` es de mentira (da 0): `Disponible.lua` y `MotorPasos.lua` usan el de verdad solo si
  `bit.band(5, 3) == 1`. `AlfaDatos.Lado/Elegible` usan `bit` directo: en el banco las máscaras de raza no cierran nada.
- Textos: 59 nuevos (inglés en `src/Alfa_Rutas/Textos.lua`, 7 idiomas en `textos/<loc>/Alfa_1.5.0-guias.json`; los ya
  traducidos en otro archivo no se repiten). Falta `tools/textos.py generar`.
- `fabrica.py`: 1 ruta nueva (`rutas.guiaFlecha = true`), 0 cambiadas.

## Pruebas
- Nuevas (fallan con HEAD, `tools/falla_antes.py`): `prueba_150_motor_guias.lua` (aceptar/hacer/entregar con un
  registro simulado y misiones de verdad de Villanorte, omitir/volver, ir, /reload a mitad de paso, combate sin cargar
  paquetes, pestañas, piedra, subir, saltar/reiniciar, omitir misión, migración 6, costo), `prueba_150_rutas_datos.lua`
  (R23, R24, C31), `prueba_150_planes.lua` (agente B: U47, U50, O26). Paquete de prueba hecho a mano:
  `tools/banco/guias_prueba.lua` (solo el banco).
- Puente 1.5.0 en las viejas (sin quitar ninguna revisión): 127 (cadenas a AlfaDatos, Omitir con AlfaGuia), 129 (fin de
  guía por `Rastreador.PedidoFin`, y lo del agente A), 130, 131 (premio del juego), 132, 137 (motor falso = AlfaGuia,
  Camino.Mostrar), 137e (16 guías registradas en AlfaGuia, 12 en `AlfaCharDB.guia`; «la barra de pestañas de la
  ventana del motor» pasó a «el menú del rastreador lista las 12»), 148 (U49 con AlfaGuia), prueba_rutas (Vallefresno
  en el mundo para pasar lugares a mapa).
- En una copia aislada en HEAD con solo Rutas de ahora: 127, 129-134, 137, 142, 143, 147-149, prueba_rutas, 150 ×3
  **verdes**. 128 (recompensas) y 137e «Guíame» fallan allí porque sus pruebas ya esperan lo nuevo de Comodidades y de
  la Enciclopedia (otros paquetes); en la carpeta de todos, 130/148 «el botón del objeto» (`AlfaQuestItemButton` sin
  `Label`) son de Comodidades. Lo que se movía en `motor/Alfa/Viaje` y `Options.lua` mientras probaba (otros paquetes)
  rompió por momentos pruebas de flecha: no es de Rutas.
- `revisar.py`: Rutas sin avisos. `humo.py`: 0 errores. `textos.py estado`: 0 con problemas.
- **Costo** (banco, `prueba_150_motor_guias`): una guía de 300 pasos (100 misiones) se evalúa en **0,44-0,52 ms** cuando
  cambia el registro (lo peor: nada «firme»; un paso hecho por misiones entregadas no se vuelve a mirar) y en ~0,75 ms al
  abrirla; el motor viejo, ~0,55 ms por ráfaga del registro con su guía (`tools/perfil.py`, «reloj Engine.lua:8260»).
  `perfil.py` entero (sin guía propia abierta): carga 104,8 → 97,8 ms, entrar 133,9 → 122,0, ráfagas 99,6 → 83,2,
  cuadros 137 → 128, combate 15,1 → 15,7 (ruido).

## Para revisar en el juego
1. Con «Cerrar mis misiones»: la flecha va a lo que falta, nunca a entregar una sin terminar; al entregar, el paso sigue solo.
2. Un paso «ir»: al llegar se marca; un /reload no lo pierde.
3. Omitir con Deshacer; «Omitir esta misión»; el menú del rastreador con varias guías (cambiar, cerrar, reabrir en su lugar).
4. Dentro de una mazmorra el rastreador espera (ui.instance) y vuelve al salir; «Mostrarla» lo abre ahí.
5. Una misión que pide otra antes (en el mismo paso): no abre «Desbloquear» por eso.
