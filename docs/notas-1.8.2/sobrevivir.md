# 1.8.2: pelear y sobrevivir (frente 3: mejoras 12, 13, 14, 15, 38 y 39)

Plan: `docs/PLAN-1.8.2.md`, frente 3. La 11 («¿Puedo con esto?») y la 37 (un botón para curarse) son de lo visual y
no entran aquí.

**H (de `tools/leer_juego.py --detalle`, 19/12):** guerrero 38 solo; 20 muertes el 11/12 (8 h 25 min) y 24 el 13/12
(6 h 32 min), 3,7 por hora en días malos. «Zona peligrosa» es el aviso que más toca (2 de 5) y 1 de 5 se va solo.
Llegaron 7 piezas de equipo y ninguna se ofreció (5 «peor», 2 «no es para tu clase»).

Todo lo nuevo que guarda el juego lo lee `tools/leer_juego.py`, parte **9. PELEAR Y SOBREVIVIR** (`parte_sobrevivir`).
Textos para los 7 idiomas en `textos/<loc>/Alfa_1.8.2-sobrevivir.json` (31 textos); el inglés en el `Textos.lua` de
cada módulo.

| Mejora | Escena | Con HEAD | Ahora |
|---|---|---|---|
| 12 Viene uno más | `prueba_182_viene_uno.lua` | falla | 6 pasos, 0 errores |
| 13 Una tarjeta al caer | `prueba_182_una_tarjeta.lua` | falla | 5 pasos, 0 errores |
| 14 Zona peligrosa antes | `prueba_182_peligro_antes.lua` | falla | 6 pasos, 0 errores |
| 15 Lo que llevas | `prueba_182_lo_que_llevas.lua` | falla | 6 pasos, 0 errores |
| 38 Donde caes | `prueba_182_donde_caes.lua` | falla | 6 pasos, 0 errores |
| 39 Por qué no te conviene | `prueba_182_equipo_porque.lua` | falla | 5 pasos, 0 errores |

Siguen bien: `prueba_170_recuadro` (18 pasos, 80 de 80 sugerencias), `prueba_179_mapa_caidas`, `prueba_179_ia_caidas`,
`prueba_179_ia_decision`, `prueba_142_combate`, `prueba_143_combate`, `prueba_159_calma_peligro`, las 8
`prueba_177_equipo_*`, `prueba_128_rutas`, `prueba_133_rutas`, `prueba_137_anuncios`, `prueba_138_avisos`, `prueba_124`,
`prueba_botones` (combate e inicio) y `prueba_letras`. `trampas.py`, `trampas.py --secretos`, `revisar.py`,
`indice_ajustes.py --revisar`, `fabrica.py`, `latidos.py`, `globales.py`, `ajustes_vivos.py`, `mensajes.py`,
`claves.py`, `textos.py estado/aldia` y `prueba_leer_juego.py`: limpios.

## 12. «Viene uno más» (hecha)

**Primero, si el juego deja saberlo.** En pelea el juego da en secreto nombres y vida, pero quién te tiene en su lista
de amenaza se pregunta con `UnitThreatSituation("player", placa)` (nil = no va por ti). Su documentación dice
`SecretWhenUnitThreatStateRestricted`: puede llegar en secreto. Así que:

- Se mira cada placa de nombre que el juego avisa (`UNIT_THREAT_LIST_UPDATE`, `NAME_PLATE_UNIT_ADDED`). Lo que entra en
  los primeros 2,5 s es tu jalón; tu objetivo no cuenta. El que llega después y ya va por ti: un pulso en el borde de la
  pantalla (`AlfaCombateVieneUno`, color «peligro», sin ratón, `K.SinRaton`; con «Menos movimiento», quieto un
  momento) y el sonido de alerta. Una vez por enemigo, uno cada 3 s y 5 por pelea como mucho.
- Si la amenaza llega en secreto, **no suena** (no se adivina) y se cuenta.
- Apagado dentro de cualquier instancia. Sin placas de nombre de enemigos el juego no da unidad para el que llega: no hay
  aviso (el texto del ajuste lo dice).
- El borde se arma al entrar, fuera de pelea; en pelea solo se muestra (nada seguro, nada pesado).

**Ajuste:** Combate > «Aviso si viene uno más» (`combate.vieneUno`, sí de fábrica). Índice del buscador regenerado.
**Sonda:** `N.DatosPersonaje("combate").vieneUno = { legible, secreto, avisos }`; un `N.PorProbar` callado
(`combate.vieneUno`) dice «sí» al primer aviso o «no» si el juego solo la da en secreto.
**KPI:** el de la 11 (muertes por hora en días malos 3,7 → 1,5).
**Archivos:** `src/Alfa_Combate/VieneUno.lua` (nuevo), `Alfa_Combate.toc`, `Pagina.lua`, `Textos.lua`,
`motor/Alfa/UI/IndiceFilas.lua` (generado).
**Solo en el juego:** si Forever da la amenaza legible en el mundo, cómo se ve el pulso y si el sonido no cansa.

## 13. Una sola tarjeta al caer (hecha)

Antes salían aparte «¿Qué me tumbó?» (Caida.lua), la línea de cuerpo o ángel en el chat (Fantasma.lua) y el consejo de
Lya. Ahora es **una tarjeta**: el golpe final, cuántos te pegaban («Te pegaron 3 en esa pelea», contado por quién lanzó
cada hechizo en el medidor oficial), lo que más pegó, un consejo concreto (lo evitable; 3 o más: «Jala de uno en uno…»;
2: «Eran dos…»; menos de 2 pociones o vendas; un hechizo para cortar; si no, empezar con la vida llena) y la decisión
de cuerpo o ángel (de `Ft.AlCaer`, con distancia y tiempo) como botón: «Vuelve a tu cuerpo» / «Ve con el ángel» (libera
el espíritu si sigues muerto, `RepopMe`), más «Ver en Combate». Lya y el chat callan lo que ya dijo la tarjeta.

**Por qué caíste, guardado:** `N.DatosPersonaje("combate").caidas.l` (7 días, 100 como mucho): hora, zona, mapa, si
fue en grupo o banda y la mazmorra, lo que te tumbó, cuántos y lo evitable.
**KPI:** tarjetas al morir 2 → 1 (la escena cuenta 1 aviso, 0 líneas en el chat y 0 de Lya).
**Archivos:** `src/Alfa_Combate/Caida.lua`, `Textos.lua`; `src/Alfa_Comodidades/Fantasma.lua`, `Textos.lua`;
`src/Alfa_Lya/Muerte.lua`, `Cerebro.lua`.
**Solo en el juego:** que el botón libere el espíritu (`RepopMe` no es restringida según su documentación) y cuántos
cuenta el medidor de Forever en una pelea real.

## 14. «Zona peligrosa», antes y con salida (hecha, sin «Llévame por otro lado»)

Cada 2 s, fuera de pelea, de vuelo y de instancias, se mira lo que tienes delante: el camino de la flecha hasta 320 yd
(cada 80 yd) o, sin flecha, hacia dónde caminas. Si eso entra a una zona que empieza 4 niveles o más sobre el tuyo (`ARRIBA`, el mismo umbral del aviso de adentro), sale
«Zona peligrosa adelante: Los Humedales es nivel 20–28 y eres 14.» **antes de entrar**, con la misión de tu nivel más
cercana fuera de esa zona («Una misión de tu nivel») o, sin ella, «Llévame a una zona de tu nivel», más «Ir de todos
modos». Al cruzar ya no se repite el aviso de adentro ni el anuncio grande de peligro (`Z.SucesoAdelante`).

**«Llévame por otro lado» no entra:** el buscador de caminos (`motor/Alfa/Viaje/`) no sabe evitar una zona; hacerlo es
del frente Viaje. Queda apuntado.
**KPI:** `M.Personaje().peligroAvisos = { antes, dentro }` (la escena: caminando, antes 1 y dentro 0; con un salto de
lugar, dentro 1).
**Archivos:** `src/Alfa_Rutas/Peligro.lua`, `src/Alfa_Rutas/Textos.lua`, `src/Alfa_Nucleo/Zonas.lua`.
**Solo en el juego:** que el anuncio grande de la zona no salga tras el aviso de antes (en el banco fiel ese anuncio
no corre).

## 15. Lo que llevas para no morir (hecha)

`AlfaInicio.Comida()` devuelve ahora `comida, agua, curar`: una sola cuenta con pociones de vida y vendas (por nivel,
`Co.CURAR`). Con menos de 2, «Listo para salir» trae la línea con la mejor para tu nivel y quién la vende y dónde, y
«Llévame por pociones». En la entrada de una mazmorra no se repite (ahí ya va «Conviene llevar», Cotejo.lua).
**KPI:** `N.DatosPersonaje("inicio").salidas = { n, sin, desde }`: salidas a otra zona o mazmorra, y cuántas sin
pociones ni vendas (se mide la base → 0).
**Archivos:** `src/Alfa_Inicio/Comida.lua`, `Listo.lua`, `Inicio.lua`, `Textos.lua`; `src/Alfa_Mazmorras/Cotejo.lua`.
**Solo en el juego:** los nombres y vendedores de Forever.

## 38. Donde caes seguido (hecha)

Las caídas se guardan 7 días (`N.DatosPersonaje("mundo").caidasSemana`, 150 como mucho) y se juntan por lugar (40 yd).
Si el camino de la flecha pasa a 60 yd de un lugar con 2 caídas o más (o estás a 120 yd), el recuadro trae **una**
línea, como sugerencia: «En tu camino caíste 3 veces» / «Aquí caíste 3 veces» (`Rs.AvisoCaidas`, se cierra con la X
como las demás). Respeta el ajuste `mundo.caidas`.
**KPI:** `caidasSemana.rep` de `caidasSemana.n` = caídas donde ya habías caído (se mide la base → la mitad).
**Archivos:** `src/Alfa_Mundo/Rastro.lua`, `src/Alfa_Rutas/Rastreador.lua`, `src/Alfa_Rutas/Textos.lua`.

## 39. Mejoras de equipo que sí le sirven (hecha)

Se rehicieron en el banco las piezas de su juego con un guerrero 38 de dos manos y malla: los pesos no castigan de más
(unos guantes de tela con fuerza ganan a unos de malla sin nada); los «peor» lo eran. Lo que faltaba era el porqué: la
decisión guarda su motivo y el globo lo dice («−3 Fuerza», «quitas tu arma de dos manos»; los «no puedes», la habilidad
o la clase, «desde el nivel N»).
**KPI:** piezas con su razón a la vista 0 → todas (`leer_juego.py`, «Por qué no se ofrecieron»).
**Archivos:** `src/Alfa_Builds/Puntaje.lua`, `Textos.lua`; `src/Alfa_Comodidades/Mejoras.lua`, `Textos.lua`;
`tools/leer_juego.py`.

## Para después

- «Llévame por otro lado» (14): que el buscador de caminos pueda evitar una zona (frente Viaje).
- Si la sonda de la 12 dice que Forever da la amenaza en secreto en el mundo, quitar la 12 o cambiarla por la
  cercanía de placas (lo de la 11).
