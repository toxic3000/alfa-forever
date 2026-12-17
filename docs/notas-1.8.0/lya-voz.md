# 1.8.0, frente 2: Lya habla con su voz (puntos 4 a 7)

Lo decidido: Lya habla **tan poco como antes** (de fábrica «Lo importante»), pero con su voz. No sube cuántas veces habla ni se agregan pláticas. Código nuevo en `src/Alfa_Lya/Voz.lua`; lo demás, cambios chicos en `Cerebro.lua`, `Lya.lua`, `Memoria.lua`, `Frases.lua`, `Textos.lua` e `Inicio/Avisos.lua`.

## Lo que se midió (antes → después)

| KPI del plan | Antes | Después | Cómo |
|---|---|---|---|
| 4. De los avisos que más salen, con su voz | 0 de 11 | 11 de 11 | `prueba_180_lya_voz.lua` (13 avisos armados como sus módulos) |
| 4. Largo medio del aviso que dice Lya | 88,2 letras | 59,5 letras | la misma prueba; en la semana del banco (`analisis180_lya_avisos.lua`): 74,0 → 65,2 |
| 4. Renglones del globo de un aviso (letra de fábrica) | hasta 5 | 2 en los 13 | la misma prueba (`GetNumLines` del banco, que mide de más) |
| 5. Categorías que se repiten con menos de 6 frases | 25 (20 con 2-3 y 5 con 4-5) | 0 | 79 frases nuevas, al final de cada lista |
| 5. Frases repetidas en una semana del banco | 8 (de fábrica) · 18 (en «Normal») | 0 · 0 | `analisis180_lya_avisos.lua` sobre `prueba_140_dia.lua` (7 días) |
| 6. Frases con asteriscos en el globo | 14 frases (el plan decía 45; en español son 14) · 11 globos en la semana en «Normal» | 0 · 0 | la prueba (las 14) y la semana del banco |
| 7. Textos de Lya de más de 120 letras que salen enteros | 252 en español, 194 en inglés | 0 (partidos en 2 o 3 globos) | la prueba (español e inglés) y `analisis180_lya_largos.lua` (9 idiomas) |
| Globos por hora (no debe subir) | 19,83 (sin pedir 16,89) | 13,95 (sin pedir 11,02) | semana del banco, de fábrica; en «Normal»: 30,84 → 19,83 |

Bajan porque las frases de ánimo al caer ya no se repiten: en la semana del banco caes 13 veces; antes salían las 6 frases una y otra vez y ahora salen 6 y luego calla (el consejo de dónde quedó tu cuerpo sale igual, es un dato).

Textos de más de 120 letras por idioma (todos quedan en 120 o menos al partirlos; chino y coreano cuentan doble):

| Idioma | Más de 120 | Cortados al final de una frase | En una pausa con «…» |
|---|---|---|---|
| español | 252 | 128 | 124 |
| inglés | 194 | 106 | 88 |
| alemán | 330 | 150 | 180 |
| francés | 360 | 165 | 195 |
| portugués | 216 | 112 | 104 |
| ruso | 137 | 74 | 63 |
| coreano | 56 | 46 | 10 |
| chino simpl. | 5 | 3 | 2 |
| chino trad. | 6 | 4 | 2 |

## Punto 4: los avisos con su voz

**Qué cambió.** Cuando un aviso de Alfa pasa por el globo de Lya (`K.AvisoPorLya`, Cerebro.lua), `Vz.Aviso` (Voz.lua) arma: una entrada suya, corta, y el dato (el número, el nombre), en dos renglones. Si el dato es largo va seguido de su voz; si ni así cabe, prueba un dato más corto (el número antes que la lista); si nada cabe con su voz, va el dato solo. Los botones son los del aviso. El aviso completo («título. texto») queda en su historial (`c.completo`) y como visto (`N.Visto`). La entrada que dijo se anota solo cuando sale (`alDecir`), por personaje en `d.voces`, y la siguiente vez dice la que hace más que no dice.

**Los 11 tipos.** No hay cuentas del juego real (lo guardado de Toxic no trae avisos todavía: `momentos.recientes` vacío), así que salen de la semana del banco y de lo que más pasa al jugar: en `prueba_140_dia` (7 días) salen «¡Lista para entregar!» ×6 (4 por Lya), pantallas ×1, pestaña de grupo ×1; en `prueba_178_dia_mazmorra` bolsas por abrir ×4, jefe descubierto ×2, bolsa nueva ×2, bolsas llenas ×2, entrada a mazmorra ×2, al salir ×1; en `prueba_148_sesion` «Se acabó tu XP descansada» ×1. Elegidos (los que pueden salir por Lya; «Ponte esto» y las bolsas por abrir no pasan por ella: botón seguro o `lya = false`):

1. lista para entregar (una o varias), 2. bolsas llenas (Bolsas y Hoy), 3. reparar (Hoy), 4. entrenar (Hoy e `inicio.entrenar`), 5. XP descansada, 6. se acabó la XP descansada, 7. bolsa nueva, 8. entraste a una mazmorra, 9. descubriste a un jefe, 10. al salir de la mazmorra, 11. subiste de oficio (recolección y desuello).

Se reconocen por `id`, por `lyaVoz` (Hoy los pasa con su renglón de dato `lyaDato`: un cambio de una línea en `Inicio/Avisos.lua`) o por su título en tu idioma (`Vz.POR_TITULO`). 3 o 4 entradas por tipo (34) más «%d listas: %s» para varias misiones.

**Arreglo de paso.** `K.AvisoPorLya` solo copiaba los botones con `fn`; los de `K.Aviso` traen `alClic` y se perdían (la bolsa nueva salía sin «Ponérmela»). Ahora pasan los dos.

## Punto 5: menos repetición

**Qué cambió.** 79 frases nuevas al final de 25 listas de `Frases.lua` (volver, llegada, reparar, bolsas, entrenar, entregar, descanso, misiones de hoy, cariño, los 4 saludos y las 3 llegadas por hora, mazmorra sin consejo, consuelo, racha, pedir salchicha, gracias, total de salchichas, antes de irte, adiós con y sin resumen): ninguna categoría que se repite tiene menos de 6. Ninguna se reordenó ni se borró.

- «Cuándo» (`d.cuando`) se anota cuando la frase sale en el globo (`Ce.Decir`), ya no al elegirla.
- `decirDe` prueba de la que hace más que no dice a la más reciente y se salta las que ya dijo esta semana; si dijo todas, esa frase no sale. Vale para toda categoría, también las de lo importante (morir); lo que pides con clic sí lo repite.
- `Memoria.lua` (`Me.Aplica`) cubre toda categoría de `Frases.lua`, no solo ánimo, cariño y comentarios.

## Punto 6: el cuerpo

**Qué cambió.** `Vz.Cuerpo` (al empezar `Ce.Decir`) quita `*acción*` del texto y deja `c.accion` (en tu idioma) y `c.poseAccion`. `UI.Hablar` (Lya.lua) pone la pose; las de una vez (estirarse, buscarse la cola) pasan y vuelve a la de hablar. Con «Menos movimiento» no hay pose y el texto dice «(la acción)» en color suave. `c.cara`: `feliz` brinca, `triste` se sienta, `atenta` atenta. Las frases de consuelo van tristes; gracias, total de salchichas y misiones de hoy, felices.

**Las 14 acciones y su pose** (`Vz.POSE_ACCION`): mueve la cola → atenta; mueve la cola despacito → sentada; mueve la cola a toda velocidad → brinca; se estira y bosteza → estirarse; bosteza → estirarse; olfatea el aire → atenta; olfatea el suelo → atenta; persigue su cola → cola; se rasca la oreja → sentada; se echa un ratito → dormir (los ojos cerrados, como dice la frase); se sienta y te mira con ojitos tiernos → pedir; levanta la manita → pedir; la devora en un segundo → brinca.

**Poses nuevas que pediría el dibujo nuevo** (lo hace otro equipo): **colita** (de pie moviendo la cola; hoy «cola» es buscarse la cola), **olfatear** (la nariz al suelo o al aire), **bostezo**, **rascarse** (la oreja con la pata de atrás), **comer** (la salchicha) y **triste** (las orejas abajo; hoy se sienta).

## Punto 7: 120 letras por globo

**Qué cambió.** Antes de dibujar, `Ce.Decir` parte el texto con `Vz.Partir` (120 letras; una letra china o coreana cuenta doble). Corta en dos partes parejas al final de una frase; si no se puede, en dos puntos, punto y coma o coma, con «…» al final de la primera y al principio de la segunda; si es muy largo, en tres. El primer globo trae «¿Y luego?» (`Vz.EnPartes`) y el último, los botones de siempre. Lo que sigue cuenta como pedido (no aúlla ni brinca otra vez). El historial guarda el texto entero.

## Cómo se probó

- `tools/banco/prueba_180_lya_voz.lua` (13 pasos, 0 errores). **Falla con HEAD** (`python -I tools/falla_antes.py prueba_180_lya_voz.lua`: 33 líneas: faltan Voz.lua y la pose, 25 categorías con menos de 6, «cuándo» anotado sin decirla, la semana repite, asteriscos en el globo, «Menos movimiento», los largos y los avisos sin su voz).
- Las escenas de Lya de antes: `prueba_127_lya`, `prueba_128_lya`, `prueba_129_lya`, `prueba_130_lya`, `prueba_143_lya`, `prueba_letras`: todo bien. También las 52 escenas que leen el globo o los avisos por Lya: todo bien salvo `prueba_156_ruido`, que falla igual con HEAD (la 1.8.0 todavía no tiene sus notas en `Novedades.lua`: es del cierre de la versión).
- `revisar.py`, `humo.py`, `trampas.py` (también `--secretos` y `--sueltos`), `claves.py`, `latidos.py`: sin errores. `textos.py estado`: 0 faltan, 0 con problemas en los 7 idiomas.
- Medidas: `tools/banco/analisis180_lya_avisos.lua` (cuenta avisos, los que dice Lya, globos por hora, frases repetidas, asteriscos y largos sobre `prueba_140_dia.lua`; `ANALISIS_LYA_FRECUENCIA=normal` para «Normal») y `tools/banco/analisis180_lya_largos.lua` (los 9 idiomas; necesita `LYA_IDIOMAS=<archivo.lua>` con los textos).

## Para rehacer al juntar equipos

- `.venv/Scripts/python -I tools/textos.py generar`: 115 textos nuevos (79 frases, 34 entradas de su voz, «¿Y luego?» y «%d listas: %s») traducidos en `textos/<loc>/Alfa_1.8.0-lya.json`; hoy `textos.py aldia` dice 7 idiomas atrasados.
- `python -I tools/mapa.py` (archivo nuevo `src/Alfa_Lya/Voz.lua`).
- No hace falta `fabrica.py` ni `indice_ajustes.py` (no hay ajustes nuevos).

## Qué mirar en el juego

1. Con Lya a la vista, deja que se te llenen las bolsas o que se gaste el equipo: el globo dice una entrada suya arriba y el dato abajo («Ojo, tu equipo se gasta.» / «Pecho: 18 %»), con su botón. Dos renglones; nada cortado.
2. Termina una misión de las que avisan «¡Lista para entregar!»: su voz, la misión y con quién se entrega, y «Llévame a entregarla».
3. Pídele un dato largo (clic derecho, «Cuéntame algo de aquí»): si pasa de 120 letras sale en dos globos con «¿Y luego?»; los botones van en el último.
4. Dale una salchicha: dice «¡Salchicha! Gracias, gracias.» y brinca (ya no «*mueve la cola a toda velocidad*»). Con «Menos movimiento» (Ajustes, Color y letra > Letra y movimiento), el texto dice la acción entre paréntesis y no brinca.
5. En el idioma del juego distinto al español, que los avisos sigan saliendo con su voz (se reconocen por id o por su título traducido) y que los cortes con «…» se lean bien en alemán y francés (son los que más se parten).

## 10 ejemplos, antes → después

1. Reparar (Hoy): «¡Repara tu equipo! Pecho: 18 % Pasa con un herrero antes de la siguiente pelea.» → «Ojo, tu equipo se gasta.» / «Pecho: 18 %» [Llévame a reparar].
2. Lista para entregar: «¡Lista para entregar! «Los kobolds de la mina»: se entrega con Guardia Thomas.» → «Huelo una recompensa… «Los kobolds de la mina»: se entrega con Guardia Thomas.» [Llévame a entregarla].
3. Varias listas: «3 misiones listas para entregar. «Lobos a la vista», «Pieles», «Carne»» → «¡Eso era todo, bien hecho! 3 listas: «Lobos a la vista», «Pieles», «Carne»».
4. Bolsas: «Tus bolsas se están llenando. Te quedan 2 casillas libres. Lo primero que puedes soltar: Piel ligera (5 c). En total, 4 cosas por unos 12 c.» → «¡Uf, ya no cabe nada!» / «Te quedan 2 casillas libres.» [Tu siguiente bolsa] (lo demás, en su historial).
5. Jefe: «Descubriste a Rhahk'Zor. Minas de la Muerte» → «¡Uno más para la lista!» / «Descubriste a Rhahk'Zor» [Ver su botín].
6. Bolsa nueva: «Ponte la bolsa. Bolsa de lino (6 casillas) está dentro de tus bolsas. Póntela y gana espacio.» (sin botón: se perdía) → «¡Una bolsa nueva! Bolsa de lino (6 casillas) está dentro de tus bolsas.» [Ponérmela].
7. Su cuerpo: «*se echa un ratito* No estoy dormida, estoy vigilando con los ojos cerrados.» → «No estoy dormida, estoy vigilando con los ojos cerrados.» y se echa con los ojos cerrados.
8. La salchicha: «¡Salchicha! *mueve la cola a toda velocidad* Gracias, gracias.» → «¡Salchicha! Gracias, gracias.» y brinca.
9. Un dato largo (159 letras): «Los cinco Aspectos Dragón recibieron su poder de los titanes: Alexstrasza la vida, Ysera el sueño, Nozdormu el tiempo, Malygos la magia y Neltharion la tierra.» → «Los cinco Aspectos Dragón recibieron su poder de los titanes…» [¿Y luego?] → «…Alexstrasza la vida, Ysera el sueño, Nozdormu el tiempo, Malygos la magia y Neltharion la tierra.»
10. Una semana de caídas (13 en el banco): antes las 6 frases de ánimo («¡Arriba, lobo! …») se repetían 8 veces; ahora salen las 6 una vez y luego calla (el consejo de tu cuerpo sigue saliendo). Y los saludos por la mañana: de 2 frases a 6 («¡Arriba, %s! Mañana fresca, buena para cazar.»).
