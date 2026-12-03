# 1.5.7 — Equipo 3: la vuelta (seguimiento de las mazmorras)

## Contrato

`M.Vuelta = Vu` (nuevo `src/Alfa_Mazmorras/Vuelta.lua`, se carga justo después de `Datos.lua`). Un solo registro
por vuelta: lo leen la brújula, el plano, Hoy, la tarjeta de entrada, AntesDelJefe, Consumibles, la línea en vivo,
Intentos, el resumen del final, el podio, Aprender y Lya. Todo es de solo lectura para quien no sea `Vuelta.lua`
(quien escribe en ella —Intentos, Resumen, AntesDelJefe— la pide con `Vu.Abierta`).

**La vuelta** = `N.DatosPersonaje("mazmorras").vuelta` (el mismo lugar de siempre, así lo de antes sigue sirviendo):

```
v = { key, inicio, visto,          -- hora del servidor (D.Ahora): empezó, la última vez que te vimos dentro
      n,                           -- qué vuelta es en esa mazmorra (1, 2, 3…: las cerradas antes + 1)
      h,                           -- la huella de la copia de la instancia (Cr.HuellaDe), si ya se vio
      vencidos = { [jid] = { t, i, enc, intento } },   -- jid: el id del jefe en D.Jefes ("644", "e3495"); i: su lugar
      jefes = { { nombre, intento } },            -- para la tarjeta del final (como antes)
      caidas = { [clave del jefe] = n },          -- las del grupo ante cada jefe en ESTA vuelta (Intentos)
      muertes, wipes, objetos, botin = { { id, link, q } }, dano0, cura0, podio0, marcas }
```

Y la **vuelta completa de esta copia** = `N.DatosPersonaje("mazmorras").vueltaCerrada = { key, t, visto, h, vencidos,
total, inicio }`: al vencer al jefe final la vuelta se cierra, pero mientras sigas en esa misma copia (sin reinicio, sin
otra copia, menos de media hora afuera) la mazmorra cuenta «con todos vencidos» y un /reload o salir a reparar no
empiezan otra vuelta.

Funciones (todas protegidas: nunca dan error, nada pesado, nada en combate que no sea leer tablas):

| Función | Da |
|---|---|
| `Vu.Actual()` | la vuelta abierta que **sigue contando** (menos de 30 min sin verte dentro, sin reinicio visto) o `nil` |
| `Vu.De(key)` | la vuelta de esa mazmorra si es la actual; dentro de `key`: la completa de esta copia, o una vacía (0 vencidos) si aún no hay registro |
| `Vu.Abierta([key])` | la vuelta para escribir (estando dentro, la abre si no la hay; `nil` en la copia ya completa) |
| `Vu.Vencido(key, jefe)` | el registro `{ t, i, enc, intento }` si cayó **en esta vuelta**, o `nil`. `jefe`: su id de `D.Jefes`, la tabla del jefe o su lugar (1..n) |
| `Vu.Vencer(key, jefe, enc)` | (Datos.lua al vencerlo) cuenta en esta vuelta |
| `Vu.Cuenta(key)` | `vencidos, total \| nil, aprendiendo` — `total` nil si no se sabe cuántos tiene (una de Forever sin datos ni aprendida); `aprendiendo` = la lista aún no está completa |
| `Vu.Siguiente(key)` | `jefe, indice` (el primero en orden sin vencer en esta vuelta) o `nil` |
| `Vu.Tiempo()` | segundos de la vuelta abierta (o `nil`) |
| `Vu.Record(key)` | tu mejor tiempo en una vuelta completa (o `nil`) |
| `Vu.Misiones(key)` | `listas, total` de tus misiones de esa mazmorra (lo último leído fuera de combate) |
| `Vu.Numero(key)` | qué vuelta es (1, 2, 3…) |
| `Vu.Historial(key)` | las últimas 5 vueltas cerradas, lo más nuevo primero: `{ t, inicio, seg, motivo, vencidos, total, muertes, wipes, objetos, jefes = { { nombre, intento } } }` |
| `Vu.Cerrar(key, motivo)` | cierra la vuelta (`"completa"`, `"aMedias"`, `"sinFinal"`; sin motivo, lo decide: todos vencidos, final sabido o no); la guarda en «Tus vueltas»; da `{ seg, record, antes, primera, motivo, vuelta }` |
| `Vu.Cerrada()` | la última vuelta cerrada si fue hace menos de 2 min (lo que llega tarde: el intento y el botín del jefe final) |
| `Vu.Sonda(key, motivo)`, `Vu.SondaDe(key)`, `Vu.SondaConfiable()`, `Vu.Lineas()` | P8: lo que el juego dice de tu copia (`/alfa mazmorras estado`) |

`D.Vencido(key, jid)` y `D.Cuenta(key)` **dentro de la mazmorra donde estás** dan lo de la vuelta (igual que
`Vu.Vencido`/`Vu.Cuenta`; `D.Cuenta` da `total` = los conocidos si no se sabe, y `aprendiendo` de tercer valor); afuera,
lo de siempre. Lo de por vida: `D.VencidoSiempre`, `D.CuentaSiempre` (el modo historia, «Tu progreso», la lista).
`V.SiguienteJefe(key)` y `V.DatosMapa(key)` también siguen a la vuelta dentro. `D.MarcarJefe(key, jid)` estando dentro
(sin `por` o `por = "jefe"`) cuenta también en la vuelta.

`D.JefesDeDatos(key) -> { { npc, encuentro, idEnc }, ... }`: los jefes que traen los datos, en orden. Las 4 de Forever
salen de la lista del juego (`AD.JefesMazmorra`, equipo 1: número de encuentro del juego y su orden) y se llaman por su
encuentro (`"e3493"`, el mismo id que tenían los aprendidos en la 1.5.6: lo vencido de antes sigue valiendo); lo que Alfa
aprendió al pelear (PNJ, nombre, lugar, niveles) se les junta en `D.Jefes`. Sin esa lista, lo de siempre (`AD.Mazmorra`).

Para otros addons (Lya, Hoy, el rastreador): `AlfaMazmorras.Vuelta() -> { key, nombre, mapa, inicio, seg, vencidos, total,
aprendiendo, muertes, mejor = { link, q }, objetos, abierta, motivo } | nil` (la abierta, o la recién cerrada de los
últimos 15 min). `AlfaMazmorras.Dentro()` sigue igual y suma `jefe.n` (el número del jefe), `jefe.aprendiendo`,
`vencidos`, `total` (nil: no se sabe), `aprendiendo` y `todos` (de verdad cayeron todos). `AlfaMazmorras.CaidaEnJefe()
-> "pelea" | "cayeron" | nil` (P7, para Combate).

**Mensajes**:
- `D.AlCambiar(fn(que))` con `que = "vuelta"` cada vez que la vuelta empieza, cae un jefe o se cierra (y `"crono"`, como antes).
- `N.Emitir("ALFA_MAZMORRA_VUELTA", que, key, motivo)` con `que = "empieza" | "jefe" | "cierra"` (`motivo` solo al cerrar).

**Enlaces** (para todos): `src/Alfa_Nucleo/Enlaces.lua`. Nadie lee enlaces a mano: `|cff…` y `|cnIQ2:` (Forever).
- `N.Enlace(texto[, tipo]) -> link, id, calidad | nil` (el primero de ese tipo; de fábrica `"item"`)
- `N.IdDeEnlace(texto[, tipo]) -> id, link, calidad | nil`
- `N.CalidadDeEnlace(link) -> 0..8 | nil` (de `IQ<n>`, del color o de `C_Item.GetItemQualityByID`)
- `N.EnlacesDe(texto[, tipo]) -> { { link, id, calidad }, ... }` y `N.CambiarEnlaces(texto, fn(link, id)[, tipo]) -> texto`

## Qué hice

| Código | Qué | Dónde |
|---|---|---|
| **P1** (H1, H8) | Un solo registro por vuelta con «vencido en esta vuelta». Empieza al entrar (Cronómetro), sigue tras salir a reparar o un /reload, se corta con un reinicio visto o con **otra copia** (la huella de `Cr.Huella`, que antes solo corregía la cuenta de la hora). La vuelta completa de una copia sigue «completa» mientras sigas en ella. `D.Vencido`/`D.Cuenta` dentro = la vuelta; `D.VencidoSiempre`/`D.CuentaSiempre` = de por vida (modo historia, Tu progreso, la lista, la recomendación). La vuelta de los intentos (`vueltaIntentos`, 2 h por jefe) pasa a `v.caidas` (se borra lo viejo al entrar). La tarjeta de entrada: «7 jefes · récord 13 min 09 s · vuelta 2». Hoy: `jefe.n` (no «vencidos + 1») y «Alfa aprende sus jefes» sin total. Página: «Sigue: X» de esta vuelta, «Alfa aprende sus jefes…: llevas N» | `Vuelta.lua` (nuevo), `Datos.lua`, `Cronometro.lua`, `Intentos.lua`, `Reemplazos.lua`, `Vista.lua`, `Inicio.lua` (toque fino ~1203) |
| **P3** (H2) | Lector único de enlaces `N.Enlace`/`N.IdDeEnlace`/`N.CalidadDeEnlace`/`N.CambiarEnlaces` (los de siempre y `|cnIQ<n>:`). La tarjeta del final, el botín del grupo (ya no guarda grises ni blancos y no enseña los que ya quedaron guardados), Lya («Lo mejor que sacaste»), la sesión de Bolsas, el botín de la Manada y `/alfa comercio alt` | `src/Alfa_Nucleo/Enlaces.lua` (nuevo, en el `.toc` tras `Lecturas.lua`), `Resumen.lua`, `BotinGrupo.lua`, `Lya/FinMazmorra.lua`; toques finos `Bolsas/Sesion.lua:198`, `Manada/Botin.lua:254`, `Comercio/Envios.lua:494` |
| **P4** (H3, H8) | Toda vuelta se cierra: completa (jefe final), a medias (te fuiste y pasó media hora, entraste a otra o a otra copia) o sin final conocido; las vueltas sin jefes y de menos de 3 min no se guardan. «Tus vueltas» en la pestaña Resumen (las últimas 5: fecha, tiempo, jefes x de y, completa o a medias, tus caídas, «X al intento N») y en la pestaña Jefes «Lo venciste 4 veces · caíste 2». Una de Forever sin final sabido: al salir vivo, si Alfa aprende cuántos tiene y cayeron todos, la vuelta cuenta como completa (tarjeta, tiempo, récord) y «Alfa aprendió N jefes» va en esa tarjeta (un aviso menos). El botín y el intento que llegan después del jefe final entran a esa vuelta y a su tarjeta. Lya cuenta el tiempo, las caídas y lo mejor de esa misma vuelta | `Vuelta.lua`, `Resumen.lua` (`Guardar`, `Historial`, `LineaVuelta`), `Aprender.lua` (`AlSalir`), `Vista.lua`, `Lya/FinMazmorra.lua` (`conMazmorras`, espera 4 s) |
| **P5** (H5) | Sin total conocido nada dice «¡Ya cayeron todos!» (Hoy, la página, la tarjeta de entrada; la brújula es del equipo 2). La línea en vivo sin consejos: «Nombre · jefe 3 de 7 · Intento 2 · Para ti: X · Es de tu misión Y»; si no hay nada que decir, no sale (la tarjeta igual) | `Reemplazos.lua` (`Dentro`), `Vista.lua`, `EnVivo.lua` (`Ev.SinConsejo`), `Inicio.lua` |
| **P6** (H6) | «Tu daño/curación» de tu propia fila aunque otro campo del medidor llegue secreto (o de la del podio); sin lo de al empezar (ni el medidor ni la foto del podio), no sale (antes salía todo lo de la sesión) | `Resumen.lua` (`tuyo`, `desdeInicio`) |
| **P7** (H7) | Una caída ante un jefe = un aviso: el de Intentos, con «Te tumbó: X, de Y» y «¿Qué me tumbó?»; Combate espera a que termine la pelea con el jefe y solo saca el suyo si lo vencieron. Marcas una vez por vuelta (y en cada vuelta) | `Intentos.lua` (`CaidaEnJefe`, `TuCaida`), `Combate/Caida.lua` (`Ca.Decir`, `AlfaCombate.LeerCaida/GolpeFinal/VerCaida`), `AntesDelJefe.lua` |
| **P8** (H9) | Sonda de solo lectura con `pcall`: `GetInstanceLockTimeRemaining(Encounter)`, `C_RaidLocks.IsEncounterComplete(mapa, encuentro)` (con los números de las bases y los del juego) y `C_EncounterJournal.IsEncounterComplete` si el juego trae el diario. Al entrar y tras cada jefe; se compara con la vuelta (aciertos/fallos; un jefe que el juego daba por caído y cae en esta vuelta es un fallo). `/alfa mazmorras estado` y 3 puntos en `/alfa confirmar`. Completar la vuelta con lo del juego está escrito pero **apagado** (`Vu.USAR_JUEGO = false`) hasta que Toxic lo confirme | `Vuelta.lua`, `Cronometro.lua`, `Vista.lua` |
| **P9** (H10) | «Para ti» en modo historia cuenta lo de los jefes por descubrir sin su nombre: «2 mejoras para ti de jefes por descubrir» | `ParaMi.lua` |
| **H4** (mapa) | Los números de encuentro del juego de Forever: un encuentro se busca por su número, por el de las bases (`AD.EncuentroJuego`, equipo 1), por su PNJ (datos, lo aprendido, boss1..5 al empezar); en una mazmorra con datos no se aprende un jefe nuevo si su PNJ es de uno de sus jefes o si no se sabe quién es, ni uno «solo del juego» (3676). `D.Jefes` no lista un aprendido con el PNJ de un jefe de los datos. Lo que ya quedó guardado: **migración 13** (marca la cuenta) y `D.JuntarFantasmas` con los datos cargados (al entrar a una mazmorra o abrir la página): borra el fantasma, anota `jefesNpc[encuentro]` y pasa lo vencido al jefe de verdad (cada personaje una vez). La Red no acepta fantasmas de otros lobos | `Datos.lua`, `Aprender.lua`, `Intentos.lua` |
| **H6** (con el equipo 1) | Las 4 de Forever tienen sus jefes desde la primera visita: `D.Jefes` usa la lista del juego (`AD.JefesMazmorra`; `AD.Mazmorra` de Forever se quedó como en la 1.5.6) vía `D.JefesDeDatos`, que también usan el índice de encuentros, los PNJ de los datos (H4) y Aprender. Cada jefe toma lo aprendido al pelear (PNJ, nombre, lugar, niveles) y sigue con su id `e<encuentro>`; de ellos se aprende lo que falta (su PNJ, su nombre). El último de la lista es el final: «¡Completaste!» al vencerlo | `Datos.lua` (`D.JefesDeDatos`, `D.Jefes`), `Aprender.lua` (`enLosDatos`, `completoEnLosDatos`) |
| **H5** (mapa) | La entrada de las de Forever: la que aprendes se comparte con tu hermandad (Red g, tipo `e`: `1g|e|<mapa>|<plano>|<x>|<y>`, con la espera de los lugares y nunca desde dentro), entra con dos lobos que la vieron en el mismo lugar (celdas de 2 %), la tuya manda; `tools/aprende.py` la lleva a `aprendido.json` (`"entrada": [plano, x, y]`) | `Datos.lua` (`D.AprenderEntrada`), `Aprender.lua`, `Nucleo/Aprende.lua`, `Manada/Aprende.lua`, `tools/aprende.py` |

## Antes y después (medido)

Escena del análisis `analisis157_seguimiento_vuelta.lua` (dist157-vuelta, mismas acciones):

| | Antes (1.5.6) | Después |
|---|---|---|
| Vuelta 2 (reiniciada), al entrar | tarjeta «7 jefes, 7 vencidos»; brújula «7 de 7 / ¡Ya cayeron todos!»; Hoy «Ya venciste a todos» | tarjeta «7 jefes · récord 13 min 09 s · vuelta 2»; brújula «Jefe 1 · 0 de 7»; Hoy «el jefe 1 (1 de 7)» |
| Avisos en la vuelta 1 (tanque) | 14 (7 «Marcas para X», la caída 2 veces) | 7 (1 «Marcas», la caída 1 vez con «Te tumbó») |
| Marcas en la vuelta 2 | 0 | 1 |
| Tarjeta del final | «1 objeto de botín» de 15 | «15 objetos de botín» con los íconos de los verdes |
| Botín del grupo | 22 entradas, 14 grises o blancas | 8 entradas, 0 grises o blancas |
| Vuelta 2 dejada a la mitad, 40 min después | nada guardado, la vuelta abierta para siempre | en «Tus vueltas»: «a medias», 3 de 7 |
| `dano0` (tu daño al empezar, con el «por segundo» secreto) | `false` | 993 522 (tu fila) |
| `AlfaMazmorras.Dentro()` | 0,02 ms y 1,7 KB | 0,04 ms y 2,6 KB |
| `D.Cuenta()` dentro | 0,000 ms | 0,02 ms y 0,55 KB |

Escena `analisis157_seguimiento_real.lua` (progreso real de Toxic, copia recién reiniciada): **las 4 salen bien**.
Brazanegra «6 de 7» y al jefe 4 → «Jefe 1 · 0 de 7»; Cuevas «Jefe 1 · 1 de 8» → «0 de 8»; Sitio de Excavación y Salón
«¡Ya cayeron todos!» → «Jefe 1 · 0 de 4» y Hoy «el jefe 1 (1 de 4)» (con la lista del juego, H6). La escena de la
vuelta del análisis usa números de encuentro inventados para el Salón (3001…): con la lista del juego salen como jefes
de más; con los de verdad (3493…) no (mi prueba, paso H6).

## Pruebas

- **Nueva:** `tools/banco/prueba_157_mazmorras.lua` (10 pasos, 0 errores). `python -I tools/falla_antes.py
  prueba_157_mazmorras.lua`: **sí falla con HEAD** (36 errores: enlaces, botín, caída, marcas, vuelta 2, a medias,
  fantasmas, sonda, Forever, «Para ti»). El paso H6 (el Salón con la lista del juego) se agregó después.
- **Viejas que corrí (todas en 0 errores, con lo último):** `prueba_128_lya`, `prueba_133_hoy`, `prueba_136_resumen`,
  `prueba_137_mundo`, `prueba_137_revision`, `prueba_138_oficios`, `prueba_139_modulos`, `prueba_143_combate`,
  `prueba_143_mapa`, `prueba_144_ruco`, `prueba_145_mapa`, `prueba_146_podio`, `prueba_147_mazmorras_combate`,
  `prueba_148_d_mazmorras`, `prueba_149_d_mazmorras`, `prueba_150_datos_mazmorras`, `prueba_150_mazmorra_nivel`,
  `prueba_156_forever`, `prueba_157_plano` y `prueba_157_datos`; y las dos escenas del análisis (0 errores).
- **Viejas que cambié** (lo que revisaban cambió a propósito):
  - `prueba_148_d_mazmorras` (C45): las caídas de la vuelta ya no viven en `p.vueltaIntentos` sino en `p.vuelta.caidas`.
  - `prueba_147_mazmorras_combate` (O56): el jefe lleva un consejo (P5: la línea en vivo se calla sin nada que decir).
  - `prueba_156_forever`: el Salón va sin su lista del juego (es la prueba de aprender una de Forever que el juego no
    da); y al salir vale el aviso «Alfa aprendió 3 jefes» **o** esa línea en la tarjeta del final.
  - `prueba_150_datos_mazmorras` (Forever): el jefe de las Ruinas con su número real (3353, de la lista del juego), no 9101.
- **`prueba_128_lya` y `prueba_146_podio`** (los vio fallar el equipo 1): arreglados. Lya tomaba el tiempo de la vuelta
  de Mazmorras aunque esa vuelta viniera de una visita de antes (una visita de un minuto «duraba» 25); ahora solo si la
  vuelta es esta visita, y no le pone el nombre de Mazmorras a una instancia cuyo nombre llega secreto. El podio pedía
  `Cr.Empezar` en una copia ya completa: pedida a mano, la vuelta empieza igual.
- `revisar.py`, `globales.py`, `trampas.py` (0 nuevas), `sin_polestar.py` (0), `textos.py estado` (0 faltan) y `aldia`.
- **`prueba.py` con mi carpeta** (antes de los últimos arreglos): «con problemas», nada mío salvo `prueba_128_lya` (ya
  arreglada). Lo demás es de otros equipos o del coordinador: `Alfa_Nucleo/Experiencia.lua:135/185` compara un secreto
  (`prueba_140_dia`, `prueba_140_depuracion`, `prueba_157_bolsas`, serie 5), las notas de la 1.5.7 (`prueba_145_ux`,
  `prueba_156_ruido`, NOTAS), `prueba_156_datos` R2 (la Enciclopedia, 67 cuadros), `docs/MAPA.md` atrasado, una trampa
  del secreto en `Comercio/Elegir.lua:66`, y `prueba_150_carga_entrada` (1121 ms: también falla con HEAD en esta
  máquina, 1201 ms, con los demás equipos corriendo pruebas a la vez).

## Lo que no se pudo y por qué

- **P2 (la brújula como rastreador)** y el texto de la brújula (H3) son del equipo 2 (`Brujula.lua`): ya leen `M.Vuelta`.
- **El rastreador de Rutas** (`Rastreador.lua:2131`) sigue diciendo «(vencidos + 1) de total»: no es mío (ver abajo).
- **Completar la vuelta con lo que dice el juego** (P8): escrito y apagado (`Vu.USAR_JUEGO`). En una mazmorra sin cierre
  (las de 5) no se sabe si el juego dice lo de tu copia o lo de otra: que lo confirme Toxic en el juego.
- `/alfa mazmorras` no nombra «estado» en su ayuda: cambiar ese texto toca las traducciones de `Alfa_Mazmorras.json`
  (`tools/renombrar_texto.py`), mejor en la integración.

## Para el coordinador

1. `src/Alfa_Rutas/Rastreador.lua` ~2131 (`Rs.AvisoMazmorra`): usar `m.jefe.n or ((m.jefe.vencidos or 0) + 1)` en vez de
   `(m.jefe.vencidos or 0) + 1`, y sin `m.jefe` con `m.aprendiendo` decir «Alfa aprende sus jefes: llevas %d»
   (`m.vencidos`) en vez de callar.
2. Equipo 1 (`tools/datos.py`): `aprendido.json` trae `mazmorras[mapa].entrada = [plano, x, y]` (0-100) para las de
   Forever (y una mazmorra con entrada y sin jefes también sale). Según su contrato ya la lee (`sumar_entradas_aprendidas`).
   `D.Jefes` ya usa `AD.JefesMazmorra` para las 4 de Forever (su aviso del 02/12): `AD.Mazmorra` puede quedarse así.
3. `docs/RED.md` (`tools/red.py`): mensaje nuevo `1g|e|<mapa>|<plano>|<x>|<y>` (Alfa_Manada/Aprende.lua).
4. Ayuda de `/alfa mazmorras`: sumar «estado» (`python -I tools/renombrar_texto.py`).
5. `.toc` del Núcleo: `Enlaces.lua` va tras `Lecturas.lua`. El `.toc` de Mazmorras: `Vuelta.lua` tras `Datos.lua`.
6. **Migración 13** usada (marca la cuenta para juntar los jefes fantasma; lo hace `D.JuntarFantasmas` con los datos cargados).
7. Mi sonda va en `N.Datos("mazmorras").sondaCopia` (la del equipo 2, de la posición, es `.sonda`).
8. `AlfaMazmorras` ya no se tapa en `Reemplazos.lua`: suma sus funciones a lo que ya había.
9. Mientras armaba, `Alfa_Bolsas.toc` nombraba `Siguiente.lua` antes de que existiera: en mi carpeta de build puse un
   archivo vacío solo para que el banco cargara (nada en `src/`; ya existe).
11. Pedido del equipo 2: el ajuste «La vuelta en la brújula» (`mazmorras.brujulaVuelta`) está en `Ajustes.lua` tras
    «Brújula dentro de la mazmorra» (con `help`, como los demás de ese archivo), con su inglés y sus 7 traducciones en
    `Alfa_1.5.7-vuelta.json`; su valor de fábrica lo registra `Brujula.lua`.
10. Las de Forever ahora tienen jefes de datos: «Alfa aprendió N jefes» al salir ya casi no sale (sus jefes se conocen
    desde la primera visita); lo que se aprende de ellos (PNJ, nombre, lugar) sigue saliendo a la manada.

## Para revisar en el juego

1. Repite una mazmorra reiniciada: la tarjeta de entrada dice «N jefes · récord … · vuelta 2», la brújula y Hoy empiezan
   en el jefe 1 con 0; las marcas (si tanqueas) salen una vez.
2. Termina una mazmorra con botín verde: la tarjeta del final cuenta todo y enseña los íconos; en Tu progreso no hay grises.
3. Sal a la mitad y espera media hora (o entra a otra): en la página de la mazmorra, «Tus vueltas» la dice «a medias».
4. Cae con el grupo ante un jefe: un solo aviso, con «Te tumbó: …» y el botón «¿Qué me tumbó?».
5. En una de Forever por primera vez: nada dice «¡Ya cayeron todos!»; al terminar sale «¡Completaste!» (o al salir).
6. Tras dos jefes, `/alfa mazmorras estado`: ¿qué dice el juego de tu copia? (punto en `/alfa confirmar`).

## CHANGELOG

- **Español:**
  - Al repetir una mazmorra, la brújula, Hoy y la tarjeta de entrada cuentan desde cero: ya no dicen «¡Ya cayeron todos
    los jefes!» desde la puerta. La tarjeta de entrada te dice tu récord y qué vuelta es.
  - El botín de Forever por fin se cuenta: la tarjeta del final enseña tus verdes, Lya dice lo mejor que sacaste y el
    botín del grupo ya no se llena de cosas grises.
  - Toda vuelta queda guardada, aunque no llegues al último jefe: en la página de cada mazmorra, «Tus vueltas» con la
    fecha, el tiempo, cuántos jefes cayeron y tus caídas; y en cada jefe, cuántas veces lo venciste.
  - Las mazmorras de Forever conocen sus jefes y su orden desde la primera visita, y esa primera vez ya tiene su
    tarjeta del final y su tiempo.
  - Una caída ante un jefe es un solo aviso, con lo que te tumbó; las marcas del tanque salen una vez por vuelta.
  - «Tu daño» sale en la tarjeta del final; la línea del jefe dice algo útil o se calla; «Para ti» cuenta lo de los
    jefes por descubrir sin adelantar sus nombres.
- **English:**
  - When you run a dungeon again, the compass, Today and the entry card count from zero: no more "All bosses are down!"
    at the door. The entry card shows your record and which run this is.
  - Forever loot is finally counted: the end card shows your greens, Lya mentions your best drop and the group loot log no
    longer fills up with grey items.
  - Every run is saved, even if you don't reach the last boss: each dungeon's page has "Your runs" with the date, time,
    bosses down and your deaths; and each boss shows how many times you beat it.
  - Forever dungeons know their bosses and their order from your first visit, and that first run now gets its end
    card and its time.
  - A wipe on a boss is a single notice, with what took you down; the tank's marks show once per run.
  - "Your damage" shows on the end card; the boss line says something useful or stays quiet; "For you" counts upgrades
    from bosses you haven't discovered yet without spoiling their names.
