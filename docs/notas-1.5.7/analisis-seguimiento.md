# 1.5.7 — Análisis: el seguimiento de las mazmorras (`seguimiento`)

Pedido de Toxic: «mejorar el seguimiento de las mazmorras». Aquí, todo lo que te acompaña durante una vuelta:
antes de entrar, al entrar, en cada jefe, al caer, al terminar, al salir y al repetirla.

Evidencia:
- **Escena `tools/banco/analisis157_seguimiento_vuelta.lua`** (build `dist157-seguimiento`): las Minas de la Muerte en grupo de 5
  (tú tanque), una caída del grupo y tu muerte en el jefe 2, botín con los enlaces como los da Forever (`|cnIQ2:`); luego otra
  vuelta reiniciada que se deja a la mitad; luego el Salón de los Señores Feudales (Forever) dos veces. En cada momento, una
  «foto» de lo que se ve: la brújula, la línea en vivo, Hoy, el aviso del rastreador, el cronómetro y lo guardado.
- **Escena `tools/banco/analisis157_seguimiento_real.lua`**: el progreso real de Toxic-Darunia (solo ids de jefes y vueltas
  hechas, del WTF del 01/12) y qué dice Alfa al entrar a una copia **recién reiniciada** de cada mazmorra que ya pisó.
- **El juego real** (solo lectura, `WTF\Account\389859538#1\...\Alfa_Nucleo.lua`): `AlfaNucleoCharDB.mazmorras`
  (`vuelta`, `crono`, `hechas`, `jefes`, `historial`, `vueltas`, `intentos`) y lo de Lya (`lya.historia`, `lya.temporada`).

Para correrlas: `ALFA_DIST=dist157-seguimiento python -I tools/build.py` y
`ALFA_DIST=dist157-seguimiento .venv/Scripts/python -I tools/escena.py analisis157_seguimiento_vuelta.lua analisis157_seguimiento_real.lua`.
Las dos terminan con 0 errores de Lua y 0 bloqueos.

---

## 1. Resumen

1. **Alfa no sabe qué jefes cayeron en ESTA vuelta**: todo el seguimiento (brújula, Hoy, rastreador, tarjeta de entrada,
   marcas del tanque, consejo de Lya) usa los jefes vencidos *alguna vez*. La segunda vez que entras a una mazmorra, la brújula
   dice «7 de 7 · ¡Ya cayeron todos los jefes!» desde la puerta. Con los datos reales de Toxic, las 4 mazmorras que ya pisó salen mal.
2. **El botín de Forever no se lee**: los enlaces del juego vienen como `|cnIQ2:|Hitem:...` y tres lectores buscan `|cff...`. La
   tarjeta del final dice «Esta vez no te tocó nada poco común» con 7 verdes en la bolsa; en el WTF real, 89 de las 100 entradas del
   «botín del grupo» son grises o blancas (debían filtrarse).
3. **Una vuelta que no termina en su jefe final no queda en ningún lado** (ni tiempo, ni jefes, ni botín). La vuelta real de Toxic a
   las Cuevas de los Lamentos (40 min, 1 jefe) solo la anotó Lya; la primera vuelta a una de Forever tampoco se guarda.
4. **No hay un rastreador de mazmorra compacto**: la brújula es lo único que se ve siempre, y solo dice el siguiente jefe; el
   tiempo vive en la página y tus misiones de ahí solo en la «tarjeta» en vivo (no viene de fábrica). El rastreador de Rutas, que sí
   tiene un aviso de mazmorra, se oculta dentro de las instancias de fábrica.
5. Lo que hace falta ya está casi todo medido y guardado (cronómetro, intentos, caídas, botín, últimas 5 vueltas): falta **una sola
   «vuelta» compartida** y enseñarla en la brújula. Leer todo cuesta 0,02–0,06 ms: cabe repintarlo cada segundo.

---

## 2. Una vuelta hoy, paso a paso (lo que ve el jugador)

Escena `analisis157_seguimiento_vuelta.lua`, de fábrica (Lya «Lo importante», brújula y línea en vivo prendidas, rastreador
`ui.instance = "hide"`).

| Momento | Lo que sale | Lo que falta o sobra |
|---|---|---|
| **Antes de entrar** | Hoy (a un clic): «Tu mazmorra · 7 misiones para recoger · Prepárame». Cerca de la entrada, «Antes de entrar a X» si falta algo (`Cotejo.lua:272`). | Bien. |
| **Al entrar (1.ª vez)** | 1 tarjeta: «Entraste a X · 7 jefes, 0 vencidos · Te falta: comida» con «Ver sus jefes / Ver el mapa». Brújula: «Jefe 1 · 0 de 7». | Nada del tiempo ni de tus misiones de ahí. |
| **Durante** | Brújula: siguiente jefe y cuenta. Al apuntar a un jefe: la línea en vivo «Nombre · lo que más importa». Tanque: «Marcas para X» en **cada** jefe. | Tiempo: solo en la página (`Vista.lua:511-518`). Misiones de la mazmorra y su avance: solo en la forma «tarjeta» (`EnVivo.lua:333-341`; de fábrica es «línea», `Vista.lua:1442`). |
| **Caída del grupo + tu muerte** | «Cayeron ante X · Primer intento…» (s 283) y «Lo que te tumbó…» (s 285): **dos avisos del mismo momento**. Al volver a apuntarle: «X · Intento 2 · …». | El segundo aviso sobra (o va dentro del primero). |
| **Cada jefe (1.ª vez)** | «Descubriste a X» con «Ver su botín». | Vuelta 1 entera (13 min): **14 avisos**, 7 de ellos «Marcas para el jefe». |
| **Al terminar** | La tarjeta: «Primera vez · ¡Completaste X! · 13 min 09 s · **1 objeto de botín** · Caíste 1 vez · Jefe al intento 2 · Más daño: tú». | Se recogieron 15 objetos (7 verdes): contó 1, el único con color viejo. «Tu daño» no sale (ver H6) aunque dice «Más daño: tú». |
| **Al salir** | «¿Reiniciar la mazmorra? … Esta hora llevas 1 de 5» (por Lya). Lya: «Nueva página en tu historia». | Bien. |
| **Al repetirla (reiniciada)** | «Entraste a X · **7 jefes, 7 vencidos**». Brújula toda la vuelta: «**7 de 7 · ¡Ya cayeron todos los jefes!**». Hoy: «Ya venciste a todos sus jefes». Marcas: **0** (antes 7). Lya: nada. | Todo contradice lo que ves. |
| **Salir a la mitad** | Lya: «¡Salimos de X! 4 min adentro. Y sin caer ni una vez». | Mazmorras no guarda nada: ni el tiempo, ni los 3 jefes; la vuelta queda abierta para siempre. |

---

## 3. Hallazgos, por lo que se nota

### H1. En una vuelta repetida, el seguimiento dice que ya no queda ningún jefe (o empieza a la mitad)
**Lo que nota hoy.** La segunda vez en una mazmorra (lo normal: subir de nivel, buscar una pieza), al cruzar la puerta:
«Entraste a X · 7 jefes, 7 vencidos»; la brújula dice «7 de 7 · ¡Ya cayeron todos los jefes!» toda la vuelta; Hoy dice «Ya venciste
a todos sus jefes»; el tanque ya no recibe «Marcas para X» y Lya no dice el consejo del jefe. Si la vez anterior quedó a medias,
el «siguiente jefe» se salta los que ya habías vencido.

**Evidencia.**
- La única noción de «vencido» es de por vida: `D.Vencido` (`Datos.lua:1313-1317`, `prog().jefes[key]`, nunca se borra) y
  `D.Cuenta` (`Datos.lua:1328-1349`). La usan `V.SiguienteJefe` (`Vista.lua:478-484`), la brújula (`Brujula.lua:166,175,475-483`),
  `AlfaMazmorras.Dentro()` para Hoy y el rastreador (`Reemplazos.lua:240-245`), la tarjeta de entrada (`Vista.lua:1387`),
  el mapa de jefes (`Vista.lua:487-496`) y las marcas/consejo (`AntesDelJefe.lua:220`: `if ... D.Vencido(...) then return end`).
- Escena, vuelta 2: tarjeta «7 jefes, 7 vencidos»; brújula «7 de 7 / ¡Ya cayeron todos los jefes!» antes y después del jefe 1;
  avisos «Marcas para X»: **7 en la vuelta 1, 0 en la vuelta 2**.
- **Con el progreso real de Toxic** (`analisis157_seguimiento_real.lua`), al entrar a una copia recién reiniciada:

  | Mazmorra | La brújula dice | Hoy dice |
  |---|---|---|
  | Cavernas de Brazanegra | «6 de 7» y manda al jefe 4 | «Siguiente jefe: el jefe 4 (7 de 7)» |
  | Cuevas de los Lamentos | «Jefe 1 · 1 de 8» | «el jefe 1 (2 de 8)» |
  | Sitio de Excavación (Forever) | «2 de 4 / ¡Ya cayeron todos los jefes!» | «Ya venciste a todos sus jefes» |
  | Salón de los Señores Feudales (Forever) | «4 de 4 / ¡Ya cayeron todos los jefes!» | «Ya venciste a todos sus jefes» |

  Las 4 salen mal. Además, Hoy y el rastreador cuentan «(vencidos + 1) de total» (`Inicio.lua:1207`, `Rastreador.lua:2131`),
  no el número del jefe: «el jefe 4 (7 de 7)», «el jefe 1 (2 de 8)».
- Ya existe una lista de jefes **de esta vuelta**, pero nadie la lee para esto: `vuelta.jefes` de `Resumen.lua:186-187`
  (en el WTF real: `vuelta.jefes = { { nombre = "Kresh", intento = 1 } }`) y `Fa.Vuelta().ya` en `Aprender.lua:99-103` (solo en memoria).
- El juego sí sabe qué jefes cayeron en tu copia: el mapa de Forever pinta «Derrotado» con
  `C_EncounterJournal.IsEncounterComplete(diario)` (`referencia/.../EncounterJournalDataProvider.lua:109-121`), y existen
  `GetInstanceLockTimeRemaining()` / `GetInstanceLockTimeRemainingEncounter(i)` (InstanceDocumentation, sin `HasRestrictions`).
  Alfa no los llama en ningún lado (`grep`: 0 usos).

**Propuesta (P1, «La vuelta»).** Un registro de la vuelta de ahora, uno solo (ver H8), con «vencido en esta vuelta»:
- Nuevo `src/Alfa_Mazmorras/Vuelta.lua`: `Vu.Actual()`, `Vu.Vencido(key, jid)`, `Vu.Cuenta(key) -> vencidos, total`,
  `Vu.Siguiente(key) -> jefe, índice`. Se llena desde `Datos.lua` `alVencer` (junto a `D.MarcarJefe`), empieza con
  `Cronometro.lua` `empezar` y se corta con una copia nueva (la huella de `Cr.Huella`, `Cronometro.lua:119-170`, que hoy solo
  corrige la cuenta de la hora) o un reinicio visto.
- Si P8 confirma que funciona en Forever, al entrar (fuera de combate) se completa con `C_EncounterJournal.IsEncounterComplete`
  de cada jefe del diario (sirve tras /reload, reconexión o si entraste a una copia que tu grupo ya empezó).
- Dentro de una mazmorra, `V.SiguienteJefe`, `D.Cuenta` (o un `D.CuentaVuelta`), `AlfaMazmorras.Dentro()`, la brújula, el mapa
  de jefes, la tarjeta de entrada y `AntesDelJefe.lua:220` usan la vuelta; afuera, y para el modo historia (`D.Descubierto`), lo de
  por vida se queda como está. Hoy y el rastreador no cambian de código: leen `Dentro()` (que pasa a dar `jefe.n` y la cuenta de la vuelta).
- La tarjeta de entrada: «7 jefes · tu récord 13:09 · vuelta 2» en vez de «7 jefes, 7 vencidos».

**Cómo se va a notar.** La brújula de la segunda vuelta dice «Rhahk'Zor · 0 de 7» al entrar y cuenta de verdad; el tanque tiene
sus marcas y Lya su consejo en cada vuelta; Hoy dice «el jefe 4 (4 de 7)».
**Esfuerzo:** M-L. **Riesgo:** medio (muchos lectores; `prueba_137_mundo`, `prueba_143_mapa`, `prueba_145_mapa`,
`prueba_148_d_mazmorras`, `prueba_156_forever` leen `SiguienteJefe`/`Dentro`/`D.Cuenta`). La prueba nueva: entrar dos veces y
que la brújula cuente desde 0 la segunda.

### H2. El botín con los enlaces de Forever no se cuenta (y el historial se llena de grises)
**Lo que nota hoy.** La tarjeta del final dice «0 objetos de botín · Esta vez no te tocó nada poco común. ¡La próxima!» aunque
te tocaron verdes; Lya nunca dice «Lo mejor que sacaste»; la página nunca enseña «Tu botín aquí»; y en Mazmorras > Tu progreso
el «botín del grupo» está lleno de dientes y cueros grises.

**Evidencia.**
- En el WTF real, los 100 enlaces del historial del grupo vienen como `|cnIQ0:|Hitem:...|h[...]|h|r` (calidad en `IQ<n>`):
  **0 de 100** casan con `(|c%x+|Hitem:...)` de `Resumen.lua:120` y `Lya/FinMazmorra.lua:159`.
- `BotinGrupo.lua:41-45` saca la calidad del color hexadecimal: con `|cnIQ` da `nil`, y `anotar` solo descarta si `q and q < 2`
  (`BotinGrupo.lua:100-101`): entra todo. WTF real: **40 grises + 49 blancos + 9 verdes + 2 azules** (89 % basura; el tope de
  100 lo llenó una sola vuelta a las Cuevas, 87 entradas, y se perdió lo de antes).
- `Resumen.lua` usa esa misma calidad (`Rs.Anotar`, l. 124-128): ningún verde entra a `v.botin`.
- Escena: con el enlace de Forever, `objetos = nil, verdes = 0`; el mismo objeto con color viejo: `1, 1`. Tarjeta final: «1 objeto»
  de 15 recogidos. El historial del grupo: 22 entradas, 14 grises o blancas.
- Ninguna prueba del banco usa `|cnIQ` (más de 50 usan `|cff...|Hitem`): por eso no se vio.
- Lo mismo pasa fuera de esta área: `Alfa_Bolsas/Sesion.lua:198`, `Alfa_Manada/Botin.lua:254`, `Alfa_Comercio/Envios.lua:494`.
  (`Alfa_Comodidades/MisionesNivel.lua:84` y `Alfa_Recoleccion/Deteccion.lua:66` ya conocen `|cn...:`.)

**Propuesta (P3).** Un lector de enlaces que acepte los dos colores (`|c%x%x%x%x%x%x%x%x` y `|cn[%w_]+:`) y saque la calidad de
`IQ<n>`, del hexadecimal o de `C_Item.GetItemQualityByID`: en `Datos.lua` (`D.Enlace(texto) -> link, id, calidad`), usado por
`Resumen.lua:120-128`, `BotinGrupo.lua:41-46,98-101` y `Lya/FinMazmorra.lua:126,159`. `Hb.Lista` deja fuera al leer lo gris y
blanco que ya quedó guardado (sin migración). Una prueba con enlaces `|cnIQ2:`.
**Cómo se va a notar.** La tarjeta del final enseña los íconos de tus verdes; el historial del grupo es solo lo que vale la pena;
Lya dice lo mejor que sacaste. **Esfuerzo:** S. **Riesgo:** bajo.

### H3. La vuelta que no termina en su jefe final se pierde entera
**Lo que nota hoy.** Si el grupo se deshace, te vas a la mitad o no llegan al último jefe, Mazmorras no guarda nada: ni el
tiempo, ni los jefes que cayeron, ni el botín. En una de Forever, la primera vuelta completa tampoco: no sale «¡Completaste!» y la
segunda dice «Primera vez».

**Evidencia.**
- La vuelta solo se cierra en el jefe final: `Cr.Fin` (`Cronometro.lua:239-257`) lo llama `alVencer` solo si `j.final`
  (`Datos.lua:1794-1814`); el historial (`Rs.Guardar`, `Resumen.lua:266-284`) cuelga de `Cr.Fin`.
- **Juego real:** la vuelta del 29/11 a las Cuevas de los Lamentos (20:54–21:35) sigue abierta en `mazmorras.vuelta`
  (`key = wailing-caverns`, 1 jefe); `crono` no tiene las Cuevas; `vueltas = {}`. Lya sí la anotó: «Última mazmorra: Cuevas de
  los Lamentos, 2400 s, 0 caídas» (`lya.historia`). Lya cuenta 5 mazmorras en su temporada; Mazmorras, 2 vueltas.
- Escena, vuelta 2 dejada a la mitad: 3 jefes, 4 min; 40 min después `crono` y `vueltas` siguen igual y la vuelta abierta no se
  cierra nunca (se pisa al volver a entrar).
- Escena, Salón (Forever) 1.ª vez: 4 jefes vencidos, `crono = nada`, `historial = nada`. 2.ª vez: tarjeta «**Primera vez**».
- Por el código: la vuelta sigue si vuelves a la misma mazmorra antes de 30 min y no viste el reinicio
  (`Cronometro.lua:222-235`). Si reinició quien dirige el grupo, tu chat no recibe «X se ha reiniciado» (verificar en el juego):
  tu tiempo de la vuelta nueva cuenta desde la vieja. La huella de la copia ya se calcula, pero solo para la cuenta de la hora.

**Propuesta (P4).** Toda vuelta se cierra, con su motivo: «completa» (jefe final), «a medias» (saliste vivo y no volviste en
30 min, o entraste a otra copia) o «sin final conocido» (Forever: al salir vivo, con lo vencido). `Cr.Cerrar(key, motivo)` en
`Cronometro.lua`; `Rs.Guardar` guarda `completa = false` y los jefes x/y; en Forever, si al salir se aprende el final y la vuelta
venció a todos, cuenta como completa (y su tiempo como récord). Lya (`FinMazmorra.lua`) lee ese mismo registro en vez de llevar su
propia corrida.
**Cómo se va a notar.** En la página: «29/11 · 40 min · 1 de 8 jefes · a medias»; la primera vuelta de Forever ya tiene su tarjeta
y su tiempo. **Esfuerzo:** M. **Riesgo:** medio (toca la cuenta de «veces» y el récord; pruebas `prueba_136_resumen`,
`prueba_156_forever`).

### H4. No hay un rastreador de la vuelta a la vista (tiempo, jefes, misiones)
**Lo que nota hoy.** Mientras juegas solo ves la brújula: «Siguiente jefe · x de y» y hacia dónde. Para saber cuánto llevas o
cómo van tus misiones de ahí hay que abrir la página o Hoy.

**Evidencia.**
- La brújula (`Brujula.lua:588-706`, `TOPRIGHT -240,-200`, 300×68, se mueve con «Acomodar», sin ratón en combate) es lo único
  que se ve siempre dentro (`mazmorras.brujula` de fábrica sí). Su título es «nombre · x de y» y su texto, el rumbo.
- El tiempo de la vuelta solo está en la página (`Vista.lua:511-518`, «Llevas 13 min aquí; tu récord es…»). El límite de
  5 instancias por hora, también (`Vista.lua:429`), y en el aviso de reiniciar.
- Tus misiones de la mazmorra y su avance: solo en la forma «tarjeta» de la línea en vivo (`EnVivo.lua:333-341`); de fábrica
  es «línea» (`Vista.lua:1442`), sin misiones.
- El rastreador de Rutas sí tiene «Siguiente jefe: X (n de m) · Te faltan 2 misiones aquí» (`Rastreador.lua:2116-2135`), pero
  es la **última** sugerencia de su lista (`Rastreador.lua:2097-2098`) y el rastreador **se oculta dentro de las instancias** de
  fábrica (`ui.instance = "hide"`, `motor/Alfa/UI/Interfaz.lua:29`, `Rastreador.lua:3302`). Escena: «Rastreador: OCULTO» en
  todas las fotos de dentro.
- Leer todo es barato: `AlfaMazmorras.Dentro()` **0,02 ms y 1,7 KB**; `Brujula.Pintar()` **0,04-0,06 ms y 2,4 KB** (escena, 50 llamadas).

**Propuesta (P2, la brújula como rastreador de la vuelta).** La brújula ya está donde debe (chica, movible, no invasiva): se le
agrega una segunda línea, propia de la vuelta:
- Título: «Siguiente: Gilnid · 3 de 7» (con P1).
- Línea nueva: «18:32 · récord 13:09 · Misiones 1 de 3» (el reloj de `Cr.Estado().dentro.seg`, el récord de `Cr.Record`, las
  misiones de `Ev.LeerMisiones`: cuántas listas de cuántas). Cada segundo con `N.Cada("mazmorras.brujulaReloj", 1, …)`, que solo
  hace `SetText` de esa línea (nada de medidas ni `D.Jefes`), y solo con la placa a la vista.
- Al pasar el ratón (fuera de combate, `K.ConInfo` como hoy): los jefes con ✓ y su intento, tus misiones de ahí con su avance
  («Cabeza de Gilnid 0/1»), y «Esta hora: 1 de 5». Lo detallado sigue en la página (un clic: el mapa, como hoy).
- En combate: solo texto propio (la hora sale de `GetServerTime`, las misiones de lo último leído fuera de combate); sin ratón
  (ya es así), sin `SetAttribute`, sin leer nada del enemigo.
- Ajuste `mazmorras.brujulaVuelta` (sí) para quien la quiera solo de brújula.
**Cómo se va a notar.** De un vistazo, sin abrir nada: qué jefe sigue, cuántos van, cuánto llevas contra tu récord y cuántas misiones
te faltan ahí. **Esfuerzo:** M. **Riesgo:** bajo-medio (la brújula también es del equipo del mapa: ver «Para repartir»).

### H5. La primera vez en una de Forever, el seguimiento se contradice
**Lo que nota hoy.** Al entrar: «Entraste a X · Alfa aprende sus jefes al pelear con ellos» y 20 s después la brújula dice
«¡Ya cayeron todos los jefes!» (y Hoy «Ya venciste a todos sus jefes») sin haber peleado. Después de cada jefe: «2 de 2 · ¡Ya
cayeron todos!». La segunda vez, al apuntar a un jefe la línea en vivo solo dice «Sin consejos para este jefe: vayan con calma y
escuchen al tanque».

**Evidencia.**
- Escena, Salón 1.ª vez: brújula «Brújula de la mazmorra / ¡Ya cayeron todos los jefes!» recién entrado; «2 de 2 / ¡Ya cayeron
  todos!» tras el jefe 2. `Brujula.lua:480-483`: sin siguiente jefe → «¡Ya cayeron todos!», aunque no se sepa cuántos tiene
  (`D.TotalAprendido(key, true)` da `nil`).
- Escena, Salón 2.ª vez: línea en vivo «Señor 1 · Sin consejos para este jefe…» (`EnVivo.lua:273`).
- Solo 11 de las 30 mazmorras tienen consejos (`Alfa_Mazmorras_Consejos/Consejos/*.lua`): ninguna de Forever y ninguna de nivel
  45 o más (Zul'Farrak, Maraudon, el Templo Sumergido… lo que le toca a Toxic, nivel 39). En todas ellas la línea es ese relleno.

**Propuesta (P5).** Sin total conocido: «Alfa aprende sus jefes: llevas 2» (brújula, `Dentro()` con `t.aprendiendo`, el texto de
Hoy `Inicio.lua:1211`). La línea en vivo sin consejos: «Nombre · jefe 3 de 7 · Intento 2» y, si lo hay, «Para ti: X» o «Suelta X
para tu misión» (de `ParaMi`/`vistos`), y si no hay nada que decir, no sale (`EnVivo.lua:268-286`).
**Cómo se va a notar.** Nada dice lo contrario de lo que pasa; la línea en vivo dice algo útil o se calla. **Esfuerzo:** S. **Riesgo:** bajo.

### H6. «Tu daño» no sale en la tarjeta del final (o saldría inflado)
**Lo que nota hoy.** La tarjeta dice «Más daño: tú» pero no enseña tu número de daño.

**Evidencia.**
- **Juego real:** en la vuelta de las Cuevas, `vuelta.dano0 = false` y `cura0 = false` (Resumen no pudo leer el medidor al
  entrar), mientras `vuelta.podio0.dano` del podio, leído en el mismo momento, sí tiene tu fila (993 522).
- `Resumen.lua:57-69` (`tuyo`) descarta todo si el medidor marca `r.secreto`, y el medidor lo marca si **cualquier** campo de
  cualquier fila es secreto, incluso el «por segundo» (`Alfa_Combate/Medidor.lua:190,206`). El podio lee fila por fila
  (`Podio.lua:95-121`). `Rs.QuienHizo` no mira `r.secreto` (`Resumen.lua:213-228`): de ahí «Más daño: tú» sin número.
- Escena (tu fila legible, su «por segundo» en secreto): `dano0 = false`; la tarjeta sin «Tu daño». Si al final el medidor se
  leyera, `resta(dano, false)` (`Resumen.lua:433-437`) daría todo lo de la sesión «todo» (los 993 522 de antes incluidos).

**Propuesta (P6).** «Tu daño/curación» de tu propia fila (`totalAmount` con `N.LeerNumero`), o de la foto del podio
(`vuelta.podio0` y `Po.Calcular`), que ya resta bien. Solo `Resumen.lua`. **Cómo se va a notar.** «Tu daño: 41 k» en la tarjeta.
**Esfuerzo:** S. **Riesgo:** bajo.

### H7. Ruido: dos avisos por caída y «Marcas para X» en cada jefe
**Lo que nota hoy.** Al caer el grupo salen «Cayeron ante X» y, 2 s después, «Lo que te tumbó», los dos con lo mismo. Si
tanqueas, cada jefe de tu primera vuelta trae «Marcas para X» (15 s); en la segunda, ninguno.

**Evidencia.** Escena, vuelta 1 (13 min): **14 avisos**, 7 «Marcas para el jefe» (`AntesDelJefe.lua:191-206`, una por jefe),
«Cayeron ante Jefe» (s 283, `Intentos.lua:180`) y «Lo que te tumbó» (s 285, `Alfa_Combate/Caida.lua:273`). Vuelta 2: 0 marcas (H1).

**Propuesta (P7).** En una caída ante un jefe, un solo aviso: el de Intentos con «Te tumbó: X» (la lectura de `Ca.Leer`) y
«¿Qué me tumbó?» como acción; `Caida.lua` no saca el suyo si Intentos lo dice (equipo de Combate). Marcas: una vez por vuelta
(el primer jefe que apuntas) y, con P1, en todas las vueltas. **Cómo se va a notar.** La mitad de avisos en una vuelta de tanque
(14 → 7); en la caída, una sola tarjeta. **Esfuerzo:** S. **Riesgo:** bajo.

### H8. Cuatro registros de la misma vuelta, y lo guardado no se enseña
**Lo que nota hoy.** Lya y Mazmorras cuentan cosas distintas de la misma vuelta («¡Salimos! 4 min adentro» contra nada); tus
últimas vueltas y tus caídas por jefe no se ven en ningún lado.

**Evidencia.**
- Cuatro «vueltas» con reglas distintas: `mazmorras.vuelta` (Cronómetro + Resumen + Podio, se sigue 30 min), `vueltaIntentos`
  (`Intentos.lua:48-60`, 2 h por jefe y sigue tras un reinicio), `Fa.Vuelta()` (`Aprender.lua:99`, solo en memoria) y `lya.corrida`
  (`FinMazmorra.lua:76-91`, hasta salir vivo). Tres cuentan caídas o botín por su lado.
- Se guarda y nunca se enseña: `Rs.Historial(key).ultimas` (las últimas 5 vueltas con fecha, tiempo, caídas, objetos y jefes al
  intento N, `Resumen.lua:281-283`) y `Iv.Historial` (victorias y caídas por jefe, `Intentos.lua:116`). `grep`: ningún lector
  fuera de su archivo; la página solo enseña «Veces completada», «Tu récord / la última» y «Tu botín aquí» (`Vista.lua:661-676`).
  En el WTF real, `intentos["wailing-caverns:3653"] = { victorias = 1, caidas = 0 }` sin dónde verse.

**Propuesta.** Dentro de P1/P4: un solo registro (`Vuelta.lua`) que leen Cronómetro, Intentos, Resumen, Podio, Aprender y Lya.
En la página (pestaña Resumen), una sección «Tus vueltas»: las últimas 5 con fecha, tiempo, jefes x/y, caídas y «Jefe al intento 3»;
en la pestaña Jefes, «Lo venciste 4 veces · caíste 2». **Cómo se va a notar.** Tu historial de cada mazmorra, a la vista, y Lya y
la tarjeta dicen lo mismo. **Esfuerzo:** S-M (la sección) sobre P1. **Riesgo:** bajo.

### H9. Lo del juego para «tu copia» y los cierres no se usa
**Lo que nota hoy.** Tras un /reload o al entrar a una copia que tu grupo ya empezó, Alfa no sabe qué cayó; en bandas no hay
«cerrada hasta…».

**Evidencia.** `C_EncounterJournal.IsEncounterComplete`, `C_RaidLocks.IsEncounterComplete`, `GetInstanceLockTimeRemaining` y
`GetInstanceLockTimeRemainingEncounter` existen en la referencia de Forever, sin `HasRestrictions`; el mapa del juego de Forever usa
el primero para «Derrotado» (`EncounterJournalDataProvider.lua:109-121`). Alfa: 0 usos. No hay `GetSavedInstanceInfo` en la
interfaz de Forever (no hay ventana de bandas guardadas).

**Propuesta (P8, sonda).** Fuera de combate, al entrar y tras cada jefe, anotar en `AlfaNucleoDB.medidas` qué responden esas cuatro
para los jefes de la mazmorra (solo `true/false` y números), y enseñarlo en `/alfa mazmorras estado`. Con eso, en la 1.5.8 o al final
de la 1.5.7, P1 las usa para completar la vuelta y la página de una banda dice «Cerrada: 3 de 10 jefes, se abre en 2 días».
**Esfuerzo:** S. **Riesgo:** bajo (solo lectura).

### H10. «Qué me falta de aquí» la primera vez, en modo historia
**Lo que nota hoy.** La primera vez que entras, «Para ti en X» (en la tarjeta de entrada y en la línea en vivo) no dice nada de
los jefes que aún no venciste: justo cuando más sirve.
**Evidencia.** `ParaMi.lua:40` solo mira jefes descubiertos (`D.Descubierto`), y el modo historia viene prendido
(`Vista.lua:1438`). (En el banco no hay mejoras que medir: 0 con y sin modo historia; es por el código.)
**Propuesta (P9).** En modo historia, sin nombres: «2 mejoras para ti de jefes por descubrir». `ParaMi.lua`. **Esfuerzo:** S. **Riesgo:** bajo.

---

## 4. Las preguntas, en corto

1. **Una vuelta completa** — tabla de la sección 2. Se repite: el final (tarjeta + Lya + historia; ya era 3 veces, 1.5.6 lo dejó en
   1-2) y la caída (2 avisos). Se contradice: todo lo de «vencidos» en una vuelta repetida (H1) y en la 1.ª de Forever (H5); «Más daño:
   tú» sin número (H6). Falta: tiempo y misiones a la vista (H4), el registro de las vueltas a medias (H3). Sobra: 7 avisos de marcas
   por vuelta de tanque, «Descubriste a X» en cada jefe de la primera vuelta, la línea «Sin consejos…» (H5, H7).
2. **Rastreador de mazmorra** — no hay uno: la brújula es lo más cercano (siguiente jefe + cuenta). Encaja haciendo de la brújula el
   rastreador de la vuelta (P2): una línea más, el detalle al pasar el ratón y en la página; sin ratón en combate, sin
   `SetAttribute`, sin leer al enemigo (todo sale de la vuelta propia y de `GetServerTime`).
3. **Forever** — la primera vuelta: sin jefes en la página, brújula «¡Ya cayeron todos!», sin línea en vivo (no hay PNJ que
   reconocer), sin tarjeta del final, sin tiempo ni historial; al salir, «Alfa aprendió 4 jefes». La segunda ya funciona como una
   clásica (tarjeta, tiempo, línea en vivo), salvo los consejos (no hay) y que dice «Primera vez».
4. **Historial** — se guarda: veces, récord, última, botín (con H2 roto en Forever), las últimas 5 vueltas, intentos por jefe. Se ve:
   solo veces, récord y «Tu botín aquí». Cierres (lockouts): nada (H9). «Qué me falta para tu clase»: la pestaña Botín con «Lo mío» y
   «Para ti» (sin los jefes por descubrir en modo historia, H10).
5. **Propuestas** — P1 a P9 arriba; tabla de archivos abajo.

---

## 5. Lo que está bien (no tocar)

- **La línea en vivo** (`EnVivo.lua`): nunca toma el ratón, lee el GUID solo si no es secreto, indexa fuera de combate, se va sola;
  «Intento 2» al volver a apuntarle a un jefe que los tumbó es justo lo que se necesita.
- **El cronómetro** (`Cronometro.lua`): hora del servidor, sobrevive a /reload y a salir a reparar, cuenta las 5 instancias por hora
  con la huella de la copia (bien pensado; P1 lo puede reutilizar).
- **La tarjeta del final** (`Resumen.lua`): sale una vez, espera a estar libre, se va al empezar una pelea y queda en «Lo que me
  perdí»; el podio va dentro (1.5.6, N7).
- **«¿Reiniciar la mazmorra?»** no sale muerto ni con tu grupo adentro (1.5.6, B10).
- **«Antes de entrar»** al llegar a la entrada, cuando aún puedes comprar (1.5.6).
- **Aprender Forever** (`Aprender.lua`): al salir de la primera vuelta ya sabe cuántos jefes y cuál cierra (escena: `total = 4,
  final = 3004`); la segunda vuelta tiene su tarjeta.
- **El botín por jefe** (`Datos.lua` `registrarBotin`) usa `|Hitem:(%d+)` y sí funciona con Forever (6 objetos marcados en el WTF real).
- **Costo**: leer el seguimiento 0,02-0,06 ms; vencer a un jefe conocido ~1 ms (escena 1.5.6). 0 errores, 0 bloqueos en las escenas.

---

## 6. Para repartir

| Propuesta | Archivos | Depende de |
|---|---|---|
| **P1 La vuelta** (H1, H8) | nuevo `src/Alfa_Mazmorras/Vuelta.lua` (+ `.toc`, después de `Datos.lua`); `Datos.lua` (`alVencer`, `D.Cuenta`/`D.CuentaVuelta`, tarjeta de entrada en `Vista.lua:1382-1402`); `Vista.lua` (`siguienteJefe`, `datosMapa`, `accionMazmorra`); `Reemplazos.lua` (`Dentro`); `Brujula.lua` (`Pines` l.166-175, `Leer` l.475-483); `AntesDelJefe.lua:220`; `Cronometro.lua` (`empezar`, huella); `Intentos.lua` (`vuelta`) | P8 (opcional) |
| **P2 Brújula = rastreador** (H4) | `Brujula.lua` (`armar`, `Pintar`, `ayuda`), `Reemplazos.lua` (`Dentro`: misiones listas/total, `jefe.n`), `Ajustes.lua`, `Textos.lua` + `textos/*/Alfa_1.5.7.json` | P1 |
| **P3 Enlaces de Forever** (H2) | `Datos.lua` (`D.Enlace`), `Resumen.lua:116-130`, `BotinGrupo.lua:40-46,97-101,147-155`, `src/Alfa_Lya/FinMazmorra.lua:122-170`; avisar a Bolsas (`Sesion.lua:198`), Manada (`Botin.lua:254`), Comercio (`Envios.lua:494`) | — |
| **P4 Cerrar toda vuelta + «Tus vueltas»** (H3, H8) | `Cronometro.lua` (`Cr.Cerrar`), `Resumen.lua` (`Guardar`, `Historial`), `Aprender.lua` (`AlSalir`), `Vista.lua` (`llenarResumen`, pestaña Jefes), `Piezas.lua`, `src/Alfa_Lya/FinMazmorra.lua` (leer la vuelta) | P1 |
| **P5 Forever sin contradicciones** (H5) | `Brujula.lua:480-483`, `Reemplazos.lua` (`t.aprendiendo`), `EnVivo.lua:268-286`, `src/Alfa_Inicio/Inicio.lua:1203-1212` (solo el texto) | — |
| **P6 Tu daño** (H6) | `Resumen.lua` (`tuyo`, `anotarInicio`, `pintar`) | — |
| **P7 Menos ruido** (H7) | `Intentos.lua` (`Iv.Avisar`), `AntesDelJefe.lua` (`Aj.Marcas`); `src/Alfa_Combate/Caida.lua` (equipo de Combate) | P1 para las marcas en cada vuelta |
| **P8 Sonda del juego** (H9) | `Datos.lua` o `Vuelta.lua` (lectura), `Vista.lua` (`/alfa mazmorras estado`) | — |
| **P9 Para ti, sin nombres** (H10) | `ParaMi.lua` | — |

**Choques a cuidar.**
- `Brujula.lua` y `MapaDentro.lua` son también del equipo del **mapa de mazmorras** (el otro pedido de Toxic): P1 cambia lo que
  `Bj.Pines`/`Bj.Leer` entienden por «vencido» y P2 agrega una línea a la placa. Que un solo equipo toque `Brujula.lua`, o que el del
  mapa reciba `Vu.Vencido`/`Vu.Cuenta` hechos y solo los conecte.
- `Resumen.lua` lo tocan P3, P4 y P6: mismo equipo («la vuelta»: P1 + P3 + P4 + P6).
- `Vista.lua`: P1 (siguiente jefe, tarjeta de entrada) y P4 (sección «Tus vueltas»): mismo equipo.
- `Intentos.lua`: P1 (su vuelta) y P7 (su aviso): primero P1.
- Reparto sugerido: **equipo «la vuelta»** P1, P3, P4, P6, P8 (Datos, Vuelta, Cronometro, Intentos, Resumen, BotinGrupo, Vista,
  Lya/FinMazmorra); **equipo «en pantalla»** P2, P5, P7, P9 (Brujula —coordinado con el mapa—, EnVivo, AntesDelJefe, ParaMi,
  Reemplazos `Dentro`, Inicio texto).

**Pruebas que tocan esto:** `prueba_136_resumen`, `prueba_137_mundo`, `prueba_143_mapa`, `prueba_145_mapa`, `prueba_146_podio`,
`prueba_147_mazmorras_combate`, `prueba_148_d_mazmorras`, `prueba_150_mazmorra_nivel`, `prueba_156_forever`. Las nuevas: entrar dos
veces (la brújula cuenta desde 0), botín con `|cnIQ2:`, salir a la mitad (queda en «Tus vueltas»), Forever 1.ª vez sin «¡Ya cayeron
todos!». Las dos escenas de este análisis sirven de base.
