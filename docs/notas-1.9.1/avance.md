# 1.9.1 · Avance, oro y equipo (28 a 35) y menos ruido (36 a 38)

«Antes» es el código de la 1.9.0 (commit 0e28eb04) y «después» el de esta rama, con la misma escena del banco. Nada de esto se ha visto en el juego.

| Mejora | Antes (medido) | Después (medido) | Escena | Cómo se ve |
|---|---|---|---|---|
| 28. Ritmo bajo | 0 propuestas a menos de la mitad del promedio | 1 línea con «Ir»; 0 en pelea, a tu paso o a nivel máximo | `prueba_191_avance_oro.lua` (R1 a R3) | «Vas a 2,100 XP/h; lo tuyo son 4,400. Te rinde más: …» |
| 29. Contra tu promedio | «≈ 3,341 XP/h» | «≈ 3,341 XP/h (-28 %)» | la misma (S) | En «Tu sesión»; el promedio completo, al pasar el ratón |
| 30. «Ya no lo quiero» | «Deshacer» en 1 de 5; 5 de 5 quitadas se volvían a ofrecer | 5 de 5; vuelven 0 de 4 (la quinta se recuperó con «Deshacer») | `prueba_191_ya_no_lo_quiero.lua` | Menú junto al botón |
| 31. «Plan quitado» | 1 aviso al quitar los que no sigues | 0 avisos, «Deshacer» ahí mismo | la misma (D5) | Menú junto al botón |
| 32. Meta de la montura | «faltan 2 niveles y 62 de oro» | «faltan 2 niveles · hoy, 3 de 9» | `prueba_191_avance_oro.lua` (M) | Mismo renglón de la portada, niveles 36 a 39 |
| 33. Vuelta de oro | 0 ofertas junto a un lugar que rinde | 1 al día, a 3 min o menos y si deja el doble que tú | la misma (O) | «Aquí cerca hay unas 9 de oro por hora», «30 min de oro» |
| 34. Pieza descartada | El globo no dice nada más | El globo dice qué misión da la mejora de esa ranura y en qué zona | la misma (E) | «Mejora para ahí: …, de la misión «…» (zona)» |
| 35. Por abrir | 2 avisos, 0 marcas | 0 avisos, 2 marcas | `prueba_191_abrir_marca.lua` | Marca en la esquina del objeto |
| 36. Avisos | 62 de los 66 sucesos | 41 | `prueba_191_ruido.lua` | Lo demás queda en la campanita |
| 37. Los que dice Lya | 38 | 22 | la misma | Igual |
| 38. Importantes sin botón | 6 de 6 revisados | 0 de 6 | `prueba_191_avisos_boton.lua` | «Seguirla», «Llévame al banco», «Llévame al buzón», «Elegir otro lugar» |

## La 36 y la 37 no llegan a la meta

El plan pedía 35 avisos y 20 de Lya; quedan 41 y 22. De los 41, 19 son peligro, tiempo, tu caída o algo listo por entregar, y no se callan. Casi todo lo demás salió una o dos veces.

La escena repite los 66 sucesos con la cuenta real de cada tipo. Dos cosas son supuestas: el reparto en 9 días (solo se guarda la hora del último de cada tipo) y que Lya dice los mismos que dijo. Con el código de antes salen 62 y no 66: «Guardé tu guía» ya había bajado de 3 a 1 en la 1.8.5, y los 2 saludos de la manada no salen en el banco.

Qué cambió:
- Lo que dice Lya y no tocas cuenta como ignorado. A la segunda vez queda en la campanita, y a la semana vuelve a salir una vez. Vale también para «Tus bolsas están llenas» y «Te quedaste sin comida».
- «Lo que llevas vale» deja de ser importante, así que puede callarse.
- El saludo de la manada y la hora del pez van directo a la campanita.
- «Vamos a X» y «Plan en marcha» solo se dicen si el recuadro no se ve.
- Al abrir el banco, Rutas no repite lo que Bolsas ya dice.

## La 38, aviso por aviso

- Escolta y con tiempo: «Seguirla». Si aún no la tomas, la sigue al tomarla.
- Guardado en el banco o con otro personaje: «Llévame al banco» o «Llévame al buzón».
- «Saca del banco»: «Sacarlo».
- «Llévame a…» sin lugar: «Elegir otro lugar».
- Qué recompensa te conviene: «Seguirla», si la llevas.
- «Te atacan con la caña»: ya decía qué hacer; solo salió de la lista.
- «Tienes algo por abrir»: ya no es aviso (35).
- «Compra una casilla del banco»: solo existía en una escena.

`tools/banco/nunca.lua` ya no perdona a ninguno: solo a los que arman las escenas.

## Límites

- 28 y 33: con el recuadro cerrado salen como aviso, uno al día entre las dos. La 28 necesita 2 h medidas y 20 min activos seguidos sin `/reload`.
- 30: «Es difícil» no cambia las guías, porque Alfa no propone guías en otro lado.
- 32: paladines y brujos no llevan meta (su montura es de clase). Sin días medidos, la meta reparte lo que falta en 7 días.
- 34: solo mira premios de misiones que «Para ti» ya armó. No busca en mazmorras ni en la subasta. Si la lista no está armada, no dice nada.

## Archivos

- Núcleo: `Momentos.lua`, `SuHora.lua`, `Kit/Ventanas.lua`
- Rutas: `Base`, `Cerca`, `Ciudades`, `Contrato`, `EnBanco`, `EnCurso`, `Escolta`, `IrMision`, `ParaTi`, `Planes`, `Rechazos`, `Recoger`, `Recompensa`, `Viaje`, `VueltaOro`
- Inicio: `Camino`, `Inicio`, `Montura`
- Bolsas: `Abrir`, `Bolsas`, `Botones`, `Candado`, `ParaMisiones`, `Ventana`
- Otros: `Comodidades/Mejoras`, `Comercio/AlVender`, `Lya/Cerebro`, `Manada/Saludo`, `Pesca/Temporada`

## Escenas viejas ajustadas

- `prueba_140_diario.lua` (92 y 93) y `prueba_178_avisos.lua` (pasos 1 a 6): esperaban el aviso de «por abrir»; ahora, la marca.
- `prueba_182_planes_quitar.lua` (Q3): esperaba el aviso «Plan quitado»; ahora, el menú con «Deshacer».
- `prueba_127_manada.lua`: el saludo se busca en la campanita, y se revisa que no salga aviso.
- `prueba_143_rutas.lua` (34): revisa que Rutas calle si Bolsas avisa, y que avise si lo de Bolsas está apagado.
- `prueba_171_previas.lua`: esperaba un aviso «Plan en marcha»; ahora ninguno con el recuadro a la vista, y uno si está escondido.
- `prueba_179_interfaz_portada.lua` (62): el oro que falta en total se busca en la ayuda, y en el renglón la meta de hoy.
- `prueba_143_nucleo.lua` y `prueba_141_mover.lua`: el aviso inventado ahora empieza con «Prueba:».

## Falla que ya venía

`prueba_150_carga_entrada.lua` pasa del tope de 734 ms también con el código de antes: 961 y 1060 ms antes, 859 y 1143 después, con la PC compartida y prioridad baja. No distingue si esta rama hace la entrada más lenta.

## Solo se ve en el juego

- Si las líneas de la 28 y la 33 caben con letra grande y salen en buen momento.
- El renglón de la montura con los íconos de moneda.
- La marca sobre los íconos de verdad y el globo de la 34 junto a los de otros addons.
- Cuántos avisos salen de verdad en una semana.
