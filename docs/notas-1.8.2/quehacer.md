# 1.8.2: qué hacer ahora (mejoras 7, 8, 10 y 36)

Plan: `docs/PLAN-1.8.2.md`, §7 «Su hora», §8 «Planes que no se tiran», §10 «Pedir grupo en un clic» y §36 «Mis misiones
abre donde la dejaste». Las 6, 9 y 35 (visuales) no se hicieron: primero se le enseñan a Toxic. Textos nuevos en
español y su inglés en cada `Textos.lua`; los otros siete idiomas en `textos/<idioma>/Alfa_1.8.2-quehacer.json`
(19 textos, ya generados con `tools/textos.py generar`).

## 7. «Su hora»: lo que mejor te funciona

**Un solo cálculo** en `src/Alfa_Nucleo/SuHora.lua` (`N.SuHora`). Cada 15 s mira qué haces y le apunta el tiempo,
la XP y el oro que llegaron a esa actividad y a tu zona. Nadie más cuenta ritmos: «Para ti» lo lee.

- Actividades (`Sh.ACTIVIDADES`): `misiones`, `mazmorra`, `caza`, `oficio`, `viaje`.
- Qué haces: en una instancia de grupo o banda, **mazmorra** (aunque entregues una misión adentro). En grifo o
  barco, viaje. Si no, la señal más reciente (90 s), en este orden: misión aceptada o entregada > pelea > oficio
  (subir una habilidad, abrir la ventana del oficio, pescar o recoger un nodo). Moverte sin señal = viaje.
- Lo que no cuenta: parado más de 60 s (180 s adentro de una mazmorra, entre peleas), JcJ y las pausas de
  `N.Experiencia.Pausado()` (salvo el vuelo). La primera lectura tras una pantalla de carga no es «moverte».
- Las ganancias salen de `ALFA_XP` y `ALFA_ORO` (solo lo «ganado»: el correo no cuenta). Lo que vendes al comerciante
  va a lo último que hacías que no fuera viaje (30 min como mucho).
- Guardado chico: por personaje (`N.DatosPersonaje("suhora")`), 14 días y 40 zonas como mucho.

**La API** (cabecera del archivo):

| Función | Da |
|---|---|
| `Sh.Ritmo(act[, zona])` | `{ seg, xp, cobre, xpHora, oroHora, medido }`; `medido` = 10 min o más |
| `Sh.Ritmos()` | lo mismo para las cinco actividades |
| `Sh.Veces(a, b[, "xp" o "oro"])` | cuántas veces más rinde `a` que `b` (nil si falta medir alguna) |
| `Sh.Mejor(campo, sinViaje)` | la actividad que más rinde y su ritmo |
| `Sh.Zonas(act, campo)` | `{ { zona, r } }` de la mejor a la peor |
| `Sh.Ahora()` | lo que haces ahora (o nil) |
| `Sh.Senal(act)`, `Sh.Tic()`, `Sh.Olvidar()` | marcar una señal, contar ya, borrar |

Avisa con `ALFA_SU_HORA` cada vez que cuenta.

**En «Para ti»** (`ParaTi.lua`, `VistaParaTi.lua`): cada sugerencia de algo que ya mediste trae su ritmo
(`f.suHora`) y el globo de «Ir» lo dice: «Tú, en misiones: 12,000 XP por hora». Si en mazmorras haces 2 veces o más
de lo que haces en misiones, la mazmorra sube al primer renglón con «en mazmorras haces 4 veces más» (y no se repite
abajo). En «Mazmorras y oro», el oro se ordena por lo que tú ganas por hora.

**KPI:** sugerencias de «Para ti» con su ritmo medido: 0 → 28 de 28 en el banco (`prueba_182_su_hora_parati`).

**Escenas:** `prueba_182_su_hora.lua` (el conteo: misiones 600 s / 8000 XP; parado 300 s → 60 s; mazmorra 4,4 veces
más; espera entre peleas 300 s → 45 s; pesca = oficio; guardado con tope) y `prueba_182_su_hora_parati.lua`. Las dos
fallan con HEAD y pasan ahora.

**Solo se ve en el juego:** los ritmos de verdad (cuánto tarda en medir 10 minutos de cada cosa) y si la mazmorra
sube al primer renglón con lo que Toxic juega.

## 8. Planes que no se tiran

Quitar un plan o una guía de Planes ya no saca el aviso «Plan quitado / Dejaste de seguir tu plan». En su lugar, **una
sola vez por tipo de plan**, un menú chico junto a donde lo quitaste: «¿Por qué lo quitaste?» → «Está lejos», «Es
difícil», «Ya no me interesa», «Deshacer» y «Mejor no digo» (o un clic afuera: se salta). Nunca en pelea.

Lo que dices cambia lo que Alfa ofrece (30 días), en `src/Alfa_Rutas/Rechazos.lua` (`M.Rechazos`):

- **Está lejos:** de esa familia, nada más lejos que lo que quitaste (y nunca menos de 5 min).
- **Es difícil:** de esa familia, nada con peligro (élite, de grupo, más alto que tú); las mazmorras, todas.
- **Ya no me interesa:** esa familia entera (de una misión, solo esa misión).

Las familias: misión, mazmorra, oro/«Hacer», cerca, objeto, oficio, montura, guía de nivel y guía. Lo leen las ideas
de Planes (`Pl.Ofrece`, `Pl.Ofrecidas`), el asistente y «Para ti». «Deshacer» devuelve el plan como antes. Guardado:
por personaje, una entrada por familia y una cuenta de quitados por día (35 días).

**KPI:** planes que propone Alfa y quitas. La cuenta por día queda en `Rz.Cuenta(dias)` (para comparar la primera
semana con la siguiente). En el banco, «Está lejos» con una misión a 107 s: 9 misiones más lejos antes, 0 después.

**Escena:** `prueba_182_planes_quitar.lua` (falla con HEAD en Q1-Q6, pasa ahora). Se cambió `prueba_137b_notificaciones`
(esperaba el aviso «Plan quitado» con «Deshacer»: ahora espera que no salga, porque «Deshacer» está en el menú).

**Solo se ve en el juego:** que el menú salga junto al botón que tocaste y que no estorbe.

## 10. «Pedir grupo» en un clic

**Un solo texto**, en `src/Alfa_Nucleo/PedirGrupo.lua` (`N.PedirGrupo`): «Busco grupo para [enlace de la misión] en
[zona] (nivel N). ¡Susúrrame!», de 255 letras como mucho (si no cabe, suelta la zona). `Pg.Escribir(o)` lo **deja
escrito en tu caja del chat** (`N.AbrirChat`); tú eliges el canal y lo mandas con Intro. Nunca se manda solo
(regla 3) y no usa nada restringido: abrir la caja del chat no está protegido, así que sirve también en pelea.

Dónde está el botón:

- **«Para ti»:** cada sugerencia de élite o de grupo trae «Pedir grupo» junto a «Ir»; las mazmorras también.
- **Mis misiones:** Mayús+clic en una misión de grupo o de élite (su globo lo dice). El clic normal la sigue, como antes.
- **El registro de misiones del juego:** «Alfa: busco grupo para esta misión» sale en toda misión de grupo, aunque
  no tengas La Jauría (antes solo con ella).
- **Mazmorras:** «Todavía vas solo» trae «Pedir grupo» para todos (antes solo con hermandad).
- **La Jauría** (el clic derecho del recuadro) usa el mismo texto (`Bu.TextoChat`, `Bu.EscribirEnChat`).

Si tienes hermandad, la de una misión (y la de «Todavía vas solo») también queda en su tablón
(`AlfaManada.AlTablon`, como ya hacía La Jauría), sin mandar nada al chat.

**KPI:** misiones de élite o de grupo con un clic para pedir ayuda: 0 → 4 de 4 en el banco («Para ti» de un guerrero
de 37 en Arathi). En `/alfa confirmar`, «"Pedir grupo" escribe en tu chat» (callado) cuenta cuántas veces quedó escrito.

**Escenas:** `prueba_182_pedir_grupo.lua` (el texto, en pelea, Mis misiones, Mazmorras sin hermandad, La Jauría) y
`prueba_182_pedir_grupo_parati.lua`. Las dos fallan con HEAD y pasan ahora. Siguen pasando `prueba_177_chat_busco` y
`prueba_138_mundo`.

**Para el frente del recuadro:** `Rastreador.lua` no se tocó. Su clic derecho «Busco grupo para esta misión» ya usa el
texto nuevo (pasa por La Jauría). Un botón de un clic ahí sería `AlfaRuta.PedirGrupo(qid)`. Y «Dejar de seguirlo»
desde el recuadro llama `EC.Quitar(it)` sin ancla: la pregunta de la mejora 8 solo sale si Planes está a la vista;
para que salga ahí, `EC.Quitar(it, { dueno = marco })`.

**Solo se ve en el juego:** que el enlace de la misión quede bien en la caja y que se pueda mandar al canal de buscar
grupo (no se le pone «/4» delante: el número del canal cambia por jugador, así que lo eliges tú).

## 36. Cada sección abre donde la dejaste

La ventana ya recordaba la última pestaña de cada sección, pero solo hasta el /reload o la siguiente entrada. Ahora
también se guarda por personaje (`AlfaCharDB.ui.optionsSecciones`, una clave por sección) y `O.SelectSection` la usa
cuando en esta sesión aún no abriste esa sección. Si esa página ya no está, abre la primera, como antes. Vale para
todas las secciones, no solo Misiones. Archivo: `motor/Alfa/UI/Options.lua`.

**KPI:** clics en «Tus misiones» justo después de abrir: 22 en `leer_juego.py` → ~0.

**Escena:** `prueba_182_misiones_pestana.lua` (con /reload: `BANCO_RECARGA=2`). Falla con HEAD y pasa ahora.

## Lo que se corrió

`trampas.py` (0), `revisar.py` (sin errores), `mensajes.py`, `ajustes_vivos.py`, `claves.py`, `botones.py`,
`globales.py`, `textos.py aldia`. Escenas: las seis nuevas y `prueba_181_parati`, `_parati_cerca`,
`_encontrar_que_hacer`, `prueba_177_chat_busco`, `prueba_138_mundo`, `prueba_137e_planes`, `prueba_1511_planes`,
`prueba_137b_notificaciones`, `prueba_179_interfaz_misiones`, `prueba_178_misiones_zonas`, `prueba_141_misiones`,
`prueba_139_modulos`, `prueba_143_combate`, `prueba_171_previas` y `prueba_179_errores_pestanas`: todas con 0 errores.
`docs/MAPA.md` está atrasado por todos los frentes: se rehace al juntar (`python -I tools/mapa.py`).
