# 1.7.9, equipo «seguimiento» (ronda 1)

## 29. El objeto de misión no se pierde con el recuadro cerrado

**Qué cambió**

- `src/Alfa_Comodidades/Botones.lua`: `Bt.OfrecerTecla(obj)`. La primera vez que el paso pide un objeto (no lo que empieza una misión) con el recuadro cerrado por ti (`ui.shown = false`, botones «guardados» dentro del recuadro) y sin tecla en el objeto ni en la tecla del paso (`Bt.TieneTeclaObjeto`), sale un aviso: «Tu objeto de misión, a la mano», con «Abrir el recuadro» (`AlfaRuta.AbrirRastreador`) y «Ponerle una tecla». Una vez por cuenta (`N.Datos("comodidades").teclaObjetoOfrecida`), nunca en la pelea ni mientras se entra en silencio (se vuelve a intentar en el siguiente repaso), se mira otra vez a los 2 s (al entrar el recuadro aún no se pinta). En «Lo que me perdí» sirve mientras siga cerrado, sin tecla y con objeto (`N.SirveSi("comodidades.teclaObjeto")`).
- `src/Alfa_Bienvenida/Teclas.lua`: grupo nuevo «Botones del paso», arriba de todo (objeto de misión, tecla del paso, enemigo, piedra, raro; `Tc.PASO`). Sin Comodidades, esos atajos se quedan en «Para toda Alfa». `Tc.Abrir({ tecla = accion })` abre con esa fila esperando la tecla (limpia la búsqueda y «Sin tecla»); `Tc.Atajo(accion)`; `AlfaBienvenida.Teclas(op)` pasa `op`.
- Si la tecla que pulsas ya tiene dueño, lo dice el atajo de siempre (`K.Atajo`: «Ya la usa «Saltar»: clic otra vez»): no la pisa a la primera.

**Cómo se probó**

- `tools/banco/prueba_179_seguimiento_tecla.lua` (6 pasos, 0 errores): en la pelea no sale; sale una vez con sus dos salidas; no se repite; «Ponerle una tecla» abre Tus atajos con «Botones del paso» primero y la fila del objeto esperando; la F de «Saltar» se avisa y no se pisa; la G queda en el objeto y `Bt.ConTecla()` ya cuenta uno (la sonda `recuadro.teclas` pasa a «sí»); «Abrir el recuadro» lo abre.
- `falla_antes`: sí falla con HEAD (no salía nada).
- `prueba_148_bienvenida.lua`: ajustada (el primer grupo ahora es «Botones del paso», el segundo «Para toda Alfa»). También pasan `prueba_147_c`, `prueba_130_interfaz`, `prueba_177_recuadro_botones`, `prueba_177_recuadro_mejoras`, `prueba_170_acciones`.

**Qué mirar en el juego (se ve distinto):** con el recuadro cerrado y un paso de «usar» un objeto, un aviso con dos botones (una sola vez). En `/alfa teclas`, el primer grupo es «Botones del paso». Después de ponerle tecla, `/alfa confirmar` debe decir que hay botones del paso con tecla.

## 33. El registro de misiones se lee una vez por ráfaga

**Qué cambió**

- `src/Alfa_Nucleo/Diario.lua`: la lectura que ya hacía para su firma ahora se comparte: `N.DiarioMisiones(conOcultas)` (las misiones de la última lectura, en su orden) y `N.DiarioEstado(q)` (su parte de la firma: lista/fallida, avance y objetivos terminados). La firma y su formato no cambian.
- `src/Alfa_Comodidades/MisionesTiempo.lua`: ya no escucha `QUEST_LOG_UPDATE` ni `QUEST_REMOVED` (cada uno recorría el registro entero): escucha al Diario (`N.AlDiario("comodidades.tiempoMision")`) y solo pregunta `GetTimeAllowed` de las misiones que el Diario leyó, más las que corren y la recién tomada. El reloj de cada segundo también usa esa lista. `Tm.Leer()` a secas (al entrar, el banco) sigue leyendo el registro entero: es el respaldo; sin el Diario, como antes.
- `motor/Alfa/Quests/PartyChat.lua`: con el Diario, ya no escucha `QUEST_LOG_UPDATE`: cuando el Diario cambia, solo pide los objetivos de las misiones cuya parte de la firma cambió (`Cg.PorDiario()`). Al entrar, tras una pantalla de carga y al dejar la banda hace una lectura entera propia (aprende lo de antes, en calma). Sin el Diario, como antes.

**Medido (banco, ráfaga de 5 avisos del juego con 12 misiones):** antes, misiones con tiempo 7 lecturas enteras + chat 1 + Diario 1; ahora Diario 1, con tiempo 0, chat 0.

**Cómo se probó**

- `tools/banco/prueba_179_seguimiento_registro.lua` (5 pasos, 0 errores): cuenta quién llama `GetNumQuestLogEntries` (el primer archivo de Alfa en la pila, sin `Cliente.lua`); el reloj de la misión con tiempo corre, «lista para entregar» y el objetivo terminado salen en tu chat, la misión con tiempo que falla lo dice y deja de contar, todo sin lecturas enteras de esos dos.
- `falla_antes`: sí falla con HEAD (con tiempo 7 y 5 lecturas, chat 1).
- Pasan `prueba_150_o3b_misiones` (avisos de 5 min, 1 min y al fallar), `prueba_177_chat_grupo`, `prueba_177_chat_salida`, `prueba_177_chat_una_voz`, `prueba_172_primeros` («lista para entregar» una vez antes del nivel 5), `prueba_155_misiones`, `prueba_150_motor_guias`, `prueba_139_misiones`, `prueba_156_limpieza`.

**Qué mirar en el juego:** nada se ve distinto. Que las líneas de tus misiones en el chat («[Misión] Jabalí 3/3», «… está lista para entregar») sigan saliendo, y que una misión con tiempo siga contando y avise a los 5 min, al minuto y si se acaba.

**Encontrado en el camino (no es de este equipo):** en la misma ráfaga otros leen el registro entero: `Alfa_Rutas/Cerrar.lua` 14 veces (su oyente del Diario llama `MisionesDelDiario` en cuatro funciones), y una vez cada uno `Alfa_Comodidades/MisionesDatos.lua`, `Alfa_Nucleo/UltimaVez.lua`, `Alfa_Rutas/ListaAviso.lua`, `Alfa_Rutas/Senalar.lua` y `Alfa_Manada/Juntos.lua` (estos dos últimos dentro de su oyente del Diario). Todos pueden usar `N.DiarioMisiones()`.

## 27. Con el recuadro cerrado, elegir una misión solo cambia la flecha

- **Qué cambió:** Toxic cerró el recuadro 8 veces y cada misión que elegía (18 clics) se lo volvía a abrir. `M.Empezar(op)` (`Alfa_Rutas/Base.lua`) recibe `{ mision = true }` desde `Seguida.lua` (Seguir) e `IrMision.lua` (Llévame/La misión más cerca); si `ui.shown` está en `false`, solo pone la flecha (`N.EmpezarRuta(desde, sinRecuadro)` en `Alfa_Nucleo/Nucleo.lua`). La primera vez por cuenta sale «Sigo con la flecha» con el botón «Abrir el recuadro» (`M.SigoConLaFlecha`, `flechaSolaDicha`). `Seguida` ya no deja que `Guias.Abrir` llame `M.Empezar` por su cuenta.
- **Prueba:** `prueba_179_seguimiento_recuadro.lua` (pasos 27; falla con HEAD).
- **En el juego:** cierra el recuadro con la ×, elige una misión desde Mis misiones o con «La misión más cerca»: la flecha cambia y el recuadro sigue cerrado; la línea «Sigo con la flecha» sale una sola vez. Las rutas y guías que abres tú sí siguen abriendo el recuadro (como antes).

## 28. La cuenta de tu meta bajo la flecha, con el recuadro cerrado

- **Qué cambió:** el renglón de cuenta de la flecha (antes solo para misiones con tiempo) dice lo que falta de la meta que sigues: «Enano Hierro Negro 3/15», o «Lista: entrégala». Para un plan, la meta actual («Juntar cobre 3/20»). Solo con el recuadro cerrado (abierto ya lo dice). `Arrow.PonerCuenta(fn)` y `Arrow.TextoCuenta()` en `motor/Alfa/Nav/Arrow.lua`; `P.CuentaFlecha` en `MotorFlecha.lua`; `Pl.EsSuFlecha(t)` en `Planes.lua`. El tiempo de una misión con reloj sigue mandando.
- **Prueba:** `prueba_179_seguimiento_recuadro.lua` (pasos 28).
- **En el juego:** con el recuadro cerrado, la línea pequeña bajo la flecha ahora tiene texto casi siempre. Que no se corte ni se salga de la placa.

## 30. Al entregar, la misión más cercana

- **Qué cambió:** al entregar la misión que seguías, si no hay historia que siga, se sugiere la más cercana del mismo continente: «La más cercana: X (a 2 min)» con «Seguirla». Recuadro abierto: una línea de sugerencia; cerrado: un aviso de 12 s. Dura 90 s, nunca en pelea, nunca la toma sola. `Se.Cercana/Se.SeguirCercana/Se.TextoCercana` (`Seguida.lua`), `Ir.Cercanas(op)` (`IrMision.lua`, con respaldo de los datos de Alfa cuando el motor no sabe el lugar). Se cuentan `cercanaOfrecida`/`cercanaTomada` y `cadenaSinDatos` (misiones de Forever sin datos de lo que abren) en «recuadro» de `N.Uso`.
- **Prueba:** `prueba_179_seguimiento_entregar.lua` (pasos 30; falla con HEAD).
- **En el juego:** entrega la misión que seguías: debe salir cuál queda más cerca y a cuánto. Que el tiempo se parezca al de la flecha.

## 31. «Tus misiones ›» en la flecha y en el menú del recuadro

- **Qué cambió:** el clic derecho de la flecha y el menú «⋯» del recuadro traen «Tus misiones ›»: las 5 más cerca (las listas primero con «Lista para entregar», la que sigues con huella) y «Ver todas» (abre Mis misiones). Elegir una la sigue sin abrir el recuadro. Nada en pelea. `Fl.MisionesOpciones/Fl.OpcionMisiones` (`Flecha.lua`), en `menuGuia` del `Rastreador.lua`. Se cuenta `misionMenu`.
- **Prueba:** `prueba_179_seguimiento_entregar.lua` (pasos 31).
- **En el juego:** que el submenú quepa (260 de ancho) y que los nombres largos no se salgan.

## 32. Pasar el ratón por el recuadro ya no lo repinta entero

- **Qué cambió:** en la vista compacta, entrar y salir con el ratón solo enseñaba el pie y «Mientras estás aquí», pero repintaba todo (dos veces). Ahora `pintarTodo` anota lo de abajo (`cxR.cola`) y `Rs.AlPasarRaton` llama `Rs.PintarCola` (pie, «Antes», lo de cerca y el «⋯» del paso). Si viene una pintada completa pendiente o no hay nada anotado, hace la completa como antes.
- **Prueba:** `prueba_179_seguimiento_recuadro.lua` (paso 32: 0 pintadas completas al pasar el ratón y el mismo alto que una pintada completa). Pasan `prueba_171_seguida`, `prueba_177_recuadro_mejoras`, `prueba_170_recuadro`.
- **En el juego:** nada se ve distinto; pasa el ratón por el recuadro varias veces y mira que el pie aparezca y desaparezca igual que antes, sin brincos.

## 34. Las guías terminadas o muy pasadas de tu nivel se guardan solas

- **Qué cambió:** al entrar y al subir de nivel (fuera de pelea), las guías de nivel de Alfa terminadas o con tu nivel más de 2 arriba de su tope (`EC.PASADA`) se cierran como con la ×: quedan en «Cerradas» con su avance. Nunca la que sigues, una fijada, las tuyas («mis-rutas/…»), las de oficio ni las sin cupo. Una que ya se guardó sola y vuelves a abrir tú no se vuelve a guardar (`rutas.guardadasSolas` del personaje). `EC.Pasada/EC.GuardarPasadas` en `EnCurso.lua`. Sin aviso.
- **Prueba:** `prueba_179_seguimiento_orden.lua` (pasos 34; falla con HEAD). Pasa `prueba_179_errores_pestanas`.
- **En el juego:** sube de nivel con una guía vieja abierta: debe pasar a «Cerradas» en Planes.

## 35. Dentro de una mazmorra, la flecha de una meta de afuera duerme

- **Qué cambió:** `rutas.guia.llegar` y `rutas.guia.moverse` entran a `DE_AFUERA` (`Alfa_Nucleo/Reloj.lua`): duermen dentro de una instancia, salvo que tu meta sea de esa misma instancia (`N.DeAfueraSalvo(clave, fn)`, `P.MetaAdentro` en `MotorFlecha.lua`). Al salir despiertan en ese momento (`N.Reloj.AlSalir`), sin esperar su turno.
- **Prueba:** `prueba_179_seguimiento_orden.lua` (paso 35).
- **En el juego:** entra a una mazmorra con una guía que va afuera: nada debe cambiar a la vista; al salir, la flecha sigue en seguida.

## 38. Una ruta (y un plan) por plantilla

- **Qué cambió:** lo guardado de Toxic tenía «Hacer oro» ×2 y «Subir rápido» ×2. Crear desde una plantilla que ya tienes renueva la que tenías (la que sigues, o la más nueva): toma los tramos de ahora y su id, su guía y su avance se quedan; las demás repetidas que no sigues se van. Aviso «Tu ruta se renovó» con «Deshacer» (`M.DesdePlantilla`, `M.DeshacerPlantilla` en `Base.lua`). Lo mismo para planes de plantilla sin terminar (`Pl.DesdePlantilla`, `Pl.DeshacerPlantilla` en `Planes.lua`): el plan renovado revisa sus metas de nuevo, como uno nuevo.
- **Prueba:** `prueba_179_seguimiento_orden.lua` (pasos 38; falla con HEAD). Pasan `prueba_160_planes`, `prueba_170_plan`, `prueba_148_rutas`.
- **En el juego:** en Planes, crea «Hacer oro» otra vez: debe quedar una sola, con el aviso y «Deshacer». Las dos repetidas que ya tiene se juntan la primera vez que la crea de nuevo (no antes).
- **Queda fuera:** «Juntar N oro» desde Conseguir (`Cs.SeguirOro`) sigue creando un plan nuevo cada vez.

## 37. «La historia sigue» también con el recuadro cerrado

- **Qué cambió:** en 4 días se tomó 0 veces: solo era una línea del recuadro por 120 s. Ahora dura hasta que cambias de zona o 10 min (`Se.CADENA_SEG = 600`); con el recuadro cerrado sale un aviso («La historia sigue: X», «Tómala y la flecha la sigue sola.») que se cierra al tomarla. Se cuentan `cadenaOfrecida`, `cadenaTomada` (y `cadenaSola`) en «recuadro» de `N.Uso` para saber si sirve.
- **Prueba:** `prueba_179_seguimiento_entregar.lua` (pasos 37; falla con HEAD). Pasa `prueba_177_recuadro_mejoras`.
- **En el juego:** entrega una misión de una historia con el recuadro cerrado: el aviso dice cuál sigue; al tomarla, se va y la flecha la sigue.

## 36. La flecha cuenta sus clics

- **Qué cambió:** la flecha, su menú, su placa de llegada y su tarjeta de viaje no contaban nada (0 de 18). Ahora cada acción se cuenta solo en tu PC, en `N.Uso` como «página» `flecha` (igual que el recuadro): abrir el menú (`menu`), cada opción del clic derecho (`otroLugar`, `saltarTramo`, `volverGuia`, `masCerca`, `misiones`, `entregar`, `llevame`, `circuito`, `camino`, `verMapa`, `restablecer`, `esconder`, y `mostrar` del aviso de «Flecha escondida»), y de la flecha misma: el clic que te llevó a otro lugar (`clic`; un clic que no hizo nada no cuenta), «Siguiente lugar» de la placa (`placaSiguiente`), moverla (`mover`) y cerrar la tarjeta de viaje con la X o el clic derecho (`tarjetaCerrar`).
  - `src/Alfa_Rutas/Flecha.lua`: `Fl.USO_CLAVES` (clave y nombre), `Fl.Uso(clave)`; cada opción lleva `uso` y su `valor` se envuelve para contar. Las 18 claves se anotan con 0 al entrar (para ver cuáles nunca usas) y `N.Uso.Nombrar("flecha", …)` les da su nombre en `/alfa uso`. Claves fijas: el conteo no crece fuera de la lista (y `N.Uso` tiene su tope).
  - `motor/Alfa/Nav/Arrow.lua`: `Arrow.AlUsar(fn)` / `Arrow.Usar(clave)` (campos, no locales; por `AlfaBase.Intentar`). Flecha.lua pone quién cuenta al enganchar.
  - `tools/leer_juego.py`: la parte 7 («QUÉ USAS DE ALFA») dice «La flecha: N de 18 acciones usadas (…)» y las que nunca tocas, con sus nombres (los lee de `Fl.USO_CLAVES`); en «Botones que tocaste» salen con su nombre y la página «La flecha».
- **Prueba:** `prueba_179_seguimiento_flecha.lua` (6 pasos; falla con HEAD): las 18 anotadas al entrar, el menú y cada opción, el clic (y que un arrastre o un clic sin destino no cuenten como clic), mover, «Siguiente lugar» de la placa al llegar, los nombres en `/alfa uso` y que no aparezcan claves de más. `tools/prueba_leer_juego.py` con 6 casos nuevos (73 en total, 0 fallas). Pasan `prueba_171_flecha_clic`, `prueba_140_mundo` (la X y el clic derecho de la tarjeta), `prueba_131_rutas`, `prueba_150_o3b_way`, `prueba_179_seguimiento_entregar`, `prueba_179_interfaz_uso`.
- **En el juego:** nada se ve distinto. Usa la flecha unos días (clic, clic derecho, mover) y luego `/alfa uso` debe traer una línea «flecha, …» con lo usado y lo que no; `tools/leer_juego.py` lo dice en la parte 7. La tarjeta de viaje cerrada solo se probó por el código y por `prueba_140_mundo` (que no revisa la cuenta): confírmalo cerrando una tarjeta y viendo «Cerrar la tarjeta de viaje 1».

# Revisión (ronda de arreglos tras el revisor)

## 30 (revisión). «Seguirla» y «Tus misiones ›» siguen lo que solo saben los datos de Alfa

- **Qué estaba mal:** `Ir.Cercanas` ofrecía misiones sin lugar en `Ir.Punto` con un lugar de los datos de Alfa (`puntoDatos`), pero «Seguirla» y elegirla en «Tus misiones ›» pasaban por `Ir.Ir`, que volvía a preguntar a `Ir.Punto`: salía «No sé dónde se hace esa misión: el juego no lo dice.» y no la seguía.
- **Qué cambió (`src/Alfa_Rutas/IrMision.lua`):** `Ir.Respaldo(qid[, desde])` da ese mismo lugar ya pasado a su mapa (`AlfaDatos.EnMapa`), con nombre («Quien recibe la misión» si está lista, o el título). `Ir.ConRespaldo(motivo)` dice cuándo vale (no si ya no está, en la pelea ni dentro de una mazmorra). `Ir.Ir` lo usa cuando `Ir.Punto` no sabe, y `Ir.Cercanas` ofrece exactamente ese punto (si no se puede pasar al mapa, no se ofrece).
- **Prueba:** `prueba_179_seguimiento_respaldo.lua` (falla con HEAD y con el arreglo quitado de `Ir.Ir`). Pasan `prueba_179_seguimiento_entregar`, `prueba_179_seguimiento_flecha`, `prueba_171_seguida`, `prueba_142_rutas`.
- **En el juego:** con una misión de Forever que la flecha no ubicaba, «Tus misiones ›» la ofrece y elegirla pone la flecha en quien la recibe o en lo que pide.

## 38 (revisión). Una ruta y un plan por plantilla, sin pisar lo tuyo

- **Qué estaba mal:** (a) «Copiar y editar» renovaba el plan que ya tenías de esa plantilla (aunque lo hubieras editado) y le borraba lo hecho; igual con una ruta editada. (b) Las rutas y los planes son de la cuenta, pero lo que sigues es de cada personaje: se borraban repetidas que seguía otro personaje. (c) Renovar la ruta que sigues no rehacía su guía, y el menú de plantillas decía «Nueva ruta» junto a «Tu ruta se renovó».
- **Qué cambió:**
  - `Base.lua` y `Planes.lua`: solo se renueva o se va una ruta o un plan **como salió de la plantilla** (con su firma de entonces, `firmaPlantilla`, o igual a la de ahora si es de antes; mismo nombre; no es copia). Los tramos y las metas iguales se quedan con su uid: lo hecho no se pierde (ya no se vacía `planHechas`) y, si nada cambió, la guía ni se toca.
  - Quién sigue qué, en la cuenta: `M.AnotarSiguen()` (al entrar, al seguir una ruta o un plan y al salir) y `M.OtroSigue(campo, id, creada)`. Lo que sigue otro personaje, o lo creado antes de que esto se anotara (`siguenDesde`), nunca se renueva ni se borra: entonces se hace uno nuevo, como antes.
  - `Pl.DesdePlantilla(clave, { copia = true })` para «Copiar y editar» (`VistaPlanes.lua`): siempre uno aparte, que no se renueva solo. `Pl.DesdePlantilla` y `M.DesdePlantilla` devuelven también `renovado`.
  - Renovar la ruta que sigues la rehace con `M.Seguir(r, "callado")` (`Rutas.lua`: «callado» no da «Tu ruta se actualizó» ni «Alfa está armando tu ruta…»: ya habló «Tu ruta se renovó»). Quien la sigue enseguida pasa `{ seguira = true }` (`Asistente.lua`, `Conseguir.lua`). El menú de plantillas (`VistaArbol.lua`) solo dice «Nueva ruta» si de veras es nueva.
- **Prueba:** `prueba_179_seguimiento_plantillas.lua` (falla con HEAD); `prueba_179_seguimiento_orden.lua` (pasos 38) ahora arma las repetidas como salen de la plantilla y revisa que los tramos guarden su uid. `prueba_170_plan` (último paso) borra antes los planes de «montura»: «Empezar» ahora guarda lo hecho del que tenías. Pasan `prueba_160_planes`, `prueba_170_plan`, `prueba_170_azar`, `prueba_148_rutas`, `prueba_171_uso`, `prueba_179_ia_montura`.
- **En el juego:** las repetidas que Toxic ya tiene de antes no se juntan solas (no se sabe si otro personaje las sigue); desde ahora no se suman nuevas. «Copiar y editar» siempre da una copia.
