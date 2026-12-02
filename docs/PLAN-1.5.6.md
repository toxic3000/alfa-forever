# Plan de la 1.5.6 — «se nota al entrar»

Análisis del 02/12/2026 sobre la 1.5.5, hecho por 6 analistas que solo midieron y leyeron el código, sin tocarlo.
Cada punto trae su evidencia en `docs/notas-1.5.6/analisis-<área>.md`:
- **REN** = rendimiento
- **EXP** = experiencia
- **GUI** = guías de nivel
- **ERR** = errores y juego real
- **ECO** = economía y mundo
- **COM** = combate y social

Las cifras son del banco con el reloj del juego, o de tu WTF (solo cifras).

Esfuerzo: **S** = chico, **M** = mediano, **L** = grande.

---

## Lo que vas a notar al entrar (los 12 de más impacto)

1. **Sabes qué cambió.**
   - Hoy las notas de versión se quedaron en la 1.4.0. «Lo nuevo en Alfa 1.5.5 › Ver» abre las de la 1.4.0. Al actualizar solo sale la intro.
   - Propuesta: una nota por versión con un guardián que falle si falta, «Alfa 1.5.6 ya está aquí» en la intro y una franja de una línea arriba de Hoy. (EXP-H1)
2. **Sin congelones de primera vez.** Tres cosas arman todo el índice de datos de golpe:
   - entregar la primera misión de la sesión: 0,12 s congelado, 22 MB de basura;
   - hablar con el primer comerciante: unos 0,2 s;
   - vencer a un jefe que no está en los datos: unos 20 ms justo al salir el botín.

   Se arman en partes, sin que se sienta. (REN-H1, ECO-A1, REN-H6/COM-C7)
3. **Tu minimapa vuelve a enseñar hierbas y minas.**
   - «Limpiar mapa» las apaga también en el minimapa; en tu WTF hoy están en «no».
   - El mismo clic ensucia «Lo más usado» con 25 capas.
   - Se arregla y una migración repara lo guardado. (ECO-A2)
4. **El mapa enseña lo que buscas.** Con hierbas y minería prendidas salen 0 minerales, porque el tope de 320 pines se llena por orden de lista. Pasaría a una cuota por capa y lo más cercano primero. (ECO-A3)
5. **La Enciclopedia abre sin esperar.**
   - Hoy: unos 6 s de «Preparando…», tirones de 22 a 56 ms y 150 a 250 MB de basura.
   - Los índices se precalculan al armar el paquete.
   - «De dónde sale» aparece en el globo de cada objeto sin tener que abrirla antes. (REN-H2, ECO-A5/A6, idea grande A)
6. **Un tercio menos de ruido en la primera hora.**
   - Hoy salen 37 cosas: 17 son los mismos 5 rincones, 3 o 4 veces cada uno, y 5 son «Sigue la cadena», que ya dice el rastreador.
   - Bajaría a unas 20.
   - El anuncio grande deja de tapar la flecha. (EXP-H2/H3)
7. **Peleas más tranquilas.**
   - Hoy un tanque oye 17 sonidos por minuto, y el aviso para cortar suena aunque el corte esté en recarga. Bajaría a 4 o 5.
   - Los avisos del centro dejan de encimarse.
   - Lya respeta los sonidos apagados y el combate. (COM-C1/C2/C7)
8. **La guía de nivel no te manda a lo imposible.**
   - Hoy hay de 2 a 4 pasos imposibles por raza desde el nivel 4 (Festival de Invierno, Invasión de la Plaga, misiones que no dan experiencia) y 14 a 15 entregas de AQ al 60. Bajaría a 0.
   - El enano y el gnomo ya no cruzan a Teldrassil al nivel 5, ni el orco y el trol caminan a Mulgore al 4. (GUI-H1/H3)
9. **«Ponerte al día» con la guía.** Si la abres a medio camino, por ejemplo con un humano de 35 que subió por su cuenta, hoy del 17 al 22 % de los pasos no se pueden hacer. Un botón marca lo que ya no aplica, con aviso y Deshacer. Es tu caso: 50 de 408 pasos hechos. (GUI-H2)
10. **Tiempos de la guía creíbles.** En los niveles 40 a 60 el «≈ X h» se queda 5 a 7 veces corto: dice 7 h donde el plan da 36 h. Saldría de los segundos que planea el generador. (GUI-H6)
11. **Mazmorras más listas.**
    - El consejo de cada jefe nunca sale, por un filtro de Lya; sale uno genérico sin nombre.
    - Entrar son 4 avisos en 20 s, y «Antes de entrar te falta…» llega cuando ya entraste.
    - Al terminar, el final se cuenta 3 veces.
    - Arreglado, sale un consejo con nombre en el momento justo. (COM-C5/C6)
12. **Alfa más limpia: una sola forma de hacer cada cosa.** Hoy hay:
    - 4 formas de vender grises y 2 «Reponer», las dos prendidas;
    - 2 guías de oficio y 2 de pesca: la de la ventana de Pesca es la vieja, y sus datos vienen del Codex del motor de antes;
    - 3 motores de minimapa;
    - capas repetidas en el mapa;
    - una página Comodidades que mide 7 pantallas.

    Juntar cada par se nota como «todo está más claro». (ECO-B1…B7)

---

## Todo el plan, por tema

### 1. Sin tirones (rendimiento que se siente)
| # | Qué | Evidencia | Esfuerzo |
|---|---|---|---|
| R1 | Índices de datos en partes o precalculados (primera misión, primer comerciante) | REN-H1, ECO-A1 | S (en partes) / M (precalculados) |
| R2 | Enciclopedia: índices y registros precalculados en `datos.py`, sin reordenar entera cada 30 s | REN-H2, ECO-A6 | M-L |
| R3 | Jefe sin datos: `alVencer` en partes, sin cargar datos de golpe | REN-H6, COM-C7 | S |
| R4 | Entrar: los picos (Senderos 5,4 MB en un cuadro, datos y guías en el mismo cuadro) se reparten fuera de la intro; la búsqueda A* respeta sus 3 ms | REN-H4 | S-M |
| R5 | Mapa de Alfa: primera apertura sin tres tirones, nodos que no se tiran al cerrar, y 16 MB/min menos de basura con el mapa abierto | REN-H5, ECO-A7/C1/C2 | M |
| R6 | La página Manada no se rehace entera cada 15 s | REN-H7 | M |
| R7 | La ventana de Alfa se arma en un rato libre después de entrar, no al primer clic (46 ms) | REN-H8 | M |
| R8 | Una sola posición del jugador por cuadro (hoy se pide 1,5 a 3,4 veces y cada vez crea una tabla nueva) | REN-H9 | S-M |
| R9 | Rotación: el 85 % de la basura de Alfa en pelea (56 KB/s) | COM-C10 | S-M |
| R10 | Medir en el juego real: un anillo chico de medidas por entrada (picos y entrada) en lo guardado, para dejar de adivinar | REN-H10 | S |

### 2. Bugs que ya te tocan
| # | Qué | Evidencia | Esfuerzo |
|---|---|---|---|
| B1 | «Limpiar mapa» apaga los nodos del minimapa y ensucia «Lo más usado»; migración que repare tu WTF | ECO-A2 | S |
| B2 | Tu personaje sale dos veces (uno sin reino) y el globo suma de más: «Tienes 17 (12 + 5)» | ECO-A4 | S |
| B3 | 0 minerales en el mapa con hierbas y minas | ECO-A3 | S-M |
| B4 | Avisos con «Objeto 4127» o «#id» en vez del nombre (se vio en tu juego) | ERR-E3, EXP-H9 | S |
| B5 | El Discord del pie (en todas las páginas) y el de «Acerca de» no hacen nada desde la 1.5.0 | EXP-H4 | S |
| B6 | El consejo de cada jefe nunca sale | COM-C6 | S |
| B7 | La guía terminada nunca se festeja (nadie emite `GUIDE_COMPLETED`) | COM-C9 | S |
| B8 | Hoy se contradice («no tiene un paso para ti» y debajo «Sigue tu guía · 55 min») y repite el paso | EXP-H5 | S |
| B9 | Curación pone curas en los clics del paladín reprensión, druida feral, chamán mejora y sacerdote sombras | COM-C4 | S-M |
| B10 | «¿Reiniciar la mazmorra?» estando muerto con el grupo adentro | COM-C8 | S |
| B11 | 15 líneas de los globos que no se pueden apagar desde ninguna página | ECO-A9 | S |

### 3. Menos ruido y más claro
| # | Qué | Evidencia | Esfuerzo |
|---|---|---|---|
| N1 | Rincones de zona: no repetir el mismo antes de **30 o 45 min** (decides tú; hoy 10) | EXP-H3 | S |
| N2 | «Sigue la cadena» solo cuando falta la última; el rastreador ya lo dice | EXP-H3 | S |
| N3 | El anuncio grande no tapa la flecha | EXP-H2 | S |
| N4 | Al subir de nivel habla uno solo (hoy Lya y el anuncio, con 2 s de diferencia) | EXP-H6 | S |
| N5 | Combate: el corte suena solo si está listo; la reacción espera más de 1,5 s; avisos del centro sin encimarse | COM-C1/C7 | S |
| N6 | Lya en «Acompáñame» deja de repetir el objetivo de cada misión: 12 de 14 globos por hora; tu cuenta está así por la migración 9. El aullido respeta sonidos apagados y combate | COM-C2 | S |
| N7 | Entrar a una mazmorra: 1 aviso útil en vez de 4; «antes de entrar» llega antes, y el jefe nuevo dice su nombre | COM-C5 | S |
| N8 | Recordatorio de buff cada 3 min, «¡Repara!» mudo por Lya, festejos raros de Lya (récord de 5 misiones el primer día) | COM-C9, EXP-H10 | S |
| N9 | «Recargar» de un clic sin preguntar en el pie de todas las páginas: que pregunte, y que el pie de las páginas de contenido solo tenga versión y Cerrar | EXP-H7 | S |
| N10 | Vender: una sola línea en el chat y «Recomprar» también en la venta automática | ECO-A8 | S |

### 4. Guías de nivel más listas
| # | Qué | Evidencia | Esfuerzo |
|---|---|---|---|
| G1 | Fuera las misiones de sucesos del calendario, las que no dan experiencia y las entregas de AQ | GUI-H1 | S |
| G2 | «Ponerte al día» al abrir la guía a medio camino, con Deshacer | GUI-H2 | M |
| G3 | Sin excursiones en 1-20 (primer cruce de continente desde el 13), probado en memoria: el total no cambia | GUI-H3 | S |
| G4 | «≈ X h» con los segundos que planea el generador | GUI-H6 | S-M |
| G5 | «Llega a nivel N» con lugar de caza y flecha: hoy es un tercio del tiempo sin lugar | GUI-H4 | M |
| G6 | Objetivos peligrosos: el plan mira el nivel de las criaturas, no solo el de la misión (12 % del humano con criaturas 4 o más niveles arriba) | GUI-H8 | S-M |
| G7 | «Habla con el maestro de vuelo» se da por hecho si ya conoces el vuelo; arreglar las 3 entregas sin paso de hacer | GUI-H10 | S |
| G8 | Regenerar las guías (hoy son del 29/11 y traen el barco que Forever reemplazó) | GUI-H9 | S |

### 5. Forever dentro de Alfa
| # | Qué | Evidencia | Esfuerzo |
|---|---|---|---|
| F1 | Aprender las misiones de Forever del registro de misiones (hoy solo al hablar, tomar o entregar: en tu WTF hay 1) y que `guias.py` no las descarte | GUI-H7 | M |
| F2 | Leer del juego instalado las líneas de historia de Forever y sus zonas de objetivo (`QuestLineXQuest`, `QuestPOIBlob/Point`): 3 líneas, 22 misiones | GUI-H7 | M |
| F3 | El Skyborne empieza en la Isla Zephras: la guía se queda en la isla mientras está ahí | GUI-H7 | S-M |
| F4 | Las mazmorras de Forever (Salón de los Señores Feudales, Sitio de Excavación, Ruinas de Lordaeron, Dalaran) tienen 0 jefes y 0 botín, y son 6 de tus 9 vueltas reales: que Alfa aprenda jefes y botín al jugarlas | COM-C3 | M-L |

### 6. Alfa más limpia (duplicados)
| # | Qué | Evidencia | Esfuerzo |
|---|---|---|---|
| L1 | Una sola venta de grises (hoy 4 bucles con 3 frases) | ECO-dup | S-M |
| L2 | Un solo «Reponer» (hoy 2, los dos prendidos; la pregunta salió 3 veces en tu WTF sin respuesta) | ECO-B4 | S |
| L3 | Pesca: la ventana usa la guía nueva «Pesca 1-300» y los datos de Alfa; se retiran las listas viejas que venían del Codex (66 peces que faltaban y riesgo legal); prender el modo pesca abre una ventana, no tres | ECO-B1/B2/B3 | M |
| L4 | Una sola guía de oficio por oficio (hoy 2 que no dicen lo mismo) | ECO-B5 | M |
| L5 | El mapa sin capas repetidas: «Tu grupo», tesoros y barcos dos veces cada uno | ECO-B6 | S-M |
| L6 | Comodidades en pestañas recorribles: hoy mide 4 888 px, unas 7 pantallas | ECO-B7 | M |
| L7 | Datos muertos fuera con migración 10 y respaldo antes: 144 nombres de otros jugadores en `update.probed` y unos 70 KB que ya nadie lee | ERR-E4 | S |

### 7. Botones que siempre responden y caja negra
| # | Qué | Evidencia | Esfuerzo |
|---|---|---|---|
| C1 | Los 72 botones «sin efecto»: los ~17 de verdad responden («Recalcular», «Quiero unirme», «Ver mi plan», Bolsas/Banco…), los demás quedan marcados como a propósito, y un botón mudo nuevo hace fallar la prueba. Es tu queja más repetida (5 veces) | ERR-E1, EXP-H8 | M |
| C2 | Caja negra: los bloqueos se guardan entre sesiones, las fallas dentro de `pcall` se anotan (`N.Intentar`) y `/alfa errores` muestra las tres cosas | ERR-E2 | S-M |
| C3 | Guardián de objetos de interfaz por addon: falla al 80 % del tope que el juego ya trae (hoy texto al 67 %) | ERR-E5 | S |
| C4 | Revisores sin falsas alarmas (15) y una pelea al azar en el banco, como la de secretos | ERR-E7/E8 | S |
| C5 | El banco con un reloj fiel opcional, para ver ráfagas de avisos como en el juego | EXP-H11 | S |

### 8. «Ah, mira esto»
| # | Qué | Evidencia | Esfuerzo |
|---|---|---|---|
| A1 | «De dónde sale» en el globo de cada objeto desde que entras (8 ms y unos 2 MB en segundo plano) | ECO-A5 | S |
| A2 | Buscar «dónde se consigue X» en 1 clic, no 4 y una espera | ECO-B8 | S-M |
| A3 | La Jauría se ve viva: el censo no responde a toda la hermandad (39 mensajes por lobo), y las secciones vacías dicen cómo prenderlas en vez de «Texto de ejemplo» | COM-C12/C13 | S-M |

---

## Ideas grandes (más caras; recomiendo solo la A en esta versión)
- **A. Precalcular índices y registros en `tools/datos.py`.** Quita de raíz los congelones de R1, la mitad de R2 y A1. **Recomendada.**
- **B. Más paquetes a pedido** (O72/O73, luego Pesca y Curación): unos 35 a 55 ms menos en cada pantalla de carga. Mejor para la 1.5.7.
- **C. Senderos partido en sus 4 archivos** como paquetes aparte. Va con B.
- **D. Planificar las guías por pueblos con caminos reales.** El 34 % del tiempo es viaje y los caminos reales miden 1,28 veces la recta. Es la que más bajaría las horas de 1 a 60, pero es una versión entera.

## Lo que está bien (no se toca)
- 0 errores de Lua en tu juego en 8 días y 12 versiones.
- Combate y banda de 40 sin bloqueos.
- Cambiar de zona, saquear con las bolsas abiertas y la Red con muchos lobos sin tirones (1,2 mensajes por minuto).
- La entrada en silencio y la flecha con destino en el 98 % de los pasos.
- 0 pasos atorados en las 10 rutas.
- Las variables guardadas con tope.

## Decisiones tuyas (si no dices otra cosa, va lo marcado)
1. Rincones de zona: no repetir el mismo antes de **[30 min]** / 45 min.
2. Lya en «Acompáñame» deja de repetir el objetivo de cada misión: **[sí]**.
3. «Recargar» en el pie: **[pregunta antes; en Hoy y páginas de contenido no aparece]**.
4. Migración 10 para limpiar datos muertos, con respaldo antes: **[sí]**.
5. Ideas grandes en la 1.5.6: **[solo A]**; B, C y D para después.

## Cómo se trabajaría
- 7 equipos en paralelo, uno por tema.
- Cada arreglo con su prueba, que primero falla con la 1.5.5.
- Las cifras de «antes» de este plan son las metas a vencer: cada equipo mide el «después».
- Al final, prueba completa, instalar con tu sí, tu prueba en el juego y publicar.
