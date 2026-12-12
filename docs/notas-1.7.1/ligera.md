# Equipo «ligera» (1.7.1): L1, L2, L3 y L4

Todo medido en el banco (`ALFA_DIST=dist171-ligera`) y con lo que guardó el juego de Toxic (solo leído). **Nada se probó en el
juego.** Para pasar del banco al juego: un clic tarda allá unas 1,5 veces más; la primera entrada, unas 3 veces más.

## Resumen

| | Base | Ahora (banco) | Meta | Prueba, ¿falla con HEAD? |
|---|---|---|---|---|
| L1, trabajo de fondo más largo de Rutas | juego 14,9–33,3 ms; banco 17–21 ms (207–245 con «Mandados») | 5–9 ms | < 8 ms | `prueba_171_fondo_rutas`, sí |
| L2, tirón sin causa, uno por sesión | juego 281 y 308 ms; banco 200–224 ms | 9–47 ms, y con su causa | explicado | `prueba_171_tiron`, sí |
| L3, «Por ciudad», la primera vez | banco 110–141 ms de un jalón | 5 ms el cuadro más cargado | < 8 ms | `prueba_171_por_ciudad`, sí |
| L4, peor cuadro de la primera entrada | juego 214 ms; banco 50–76 ms | banco 20–22 ms | juego ≤ 158 ms | `prueba_171_primera_entrada`, sí |

L4 en el juego: si guarda la proporción del banco, unos 80–90 ms. Es una cuenta, no una medida.

## L1. Rutas sin pedazos largos

- El final de cada tarea (abrir la ruta, pintar) va en su propio cuadro. Antes se pegaba al último tramo de pensar.
- `Tareas.Luego(fn)`: lo pesado de un final, en el cuadro que sigue. Desde un clic corre de una vez, como siempre.
- Las medidas dicen **qué tarea** fue («hacer:armar», «ciudades:1453»), ya no solo `Tareas.lua:96`.
- El camino de la flecha, pedido desde una tarea, espera a su propio cuadro (`N.Tarea.Dentro`).
- «Entrenar» y «Reparar» dentro de «Mandados» se leen con respiros: de ahí salían los 207–245 ms.

Del clic a la ruta puesta, HEAD → ahora, con la misma carga en la máquina:

| Qué pides | La primera vez | Después |
|---|---|---|
| Entregar | 0,11 → 0,24 s | 0,02 s |
| Entregar y cerca | 2,20 → 1,78 s | 0,02 s |
| Entregar, cerca y mandados | 2,07 → 2,34 s | 0,02 s |
| Entregar y cerca, 18 misiones | 0,76 → 0,79 s | 0,02 s |

- **La meta de 1 s no se cumple la primera vez con «cerca»:** tampoco se cumplía en la 1.7.0. Ese tiempo es buscar los caminos a
  pie, y no lo cambié. Con la máquina libre medí 1,3–1,7 s en las dos versiones.
- **Revisado por el coordinador (11 corridas):** lo que mide el juego (el pedazo más largo, sus 33,3 ms) ya no pasa de 8 ms en
  ninguna; lo que da 9–11 ms es el **cuadro** completo, la suma de dos pedazos.
- Los pedazos se quedan cerca de 8 ms, no siempre debajo: vi de 5 a 9 ms y dos picos sueltos (11 y 19 ms) en 24 corridas, con
  otros equipos usando la máquina. No se repiten en el mismo lugar.
- **Lo que no se puede partir:** cargar `Alfa_Datos_Objetos` (11–17 ms). Va en su propio cuadro.

## L2. El tirón sin causa

**La causa: el primer «Buscar cerca» de la sesión.** Ese clic armaba de un jalón el índice de todo (unas 7 900 criaturas, sus
ventas y los objetos del mundo). Lo dicen los horarios guardados en el juego:

| Día | Tirón | Respuesta de «Buscar cerca» guardada |
|---|---|---|
| 10/12 | 308 ms, a las 17:58:22 | el buzón de Forjaz, a las 17:58:21 |
| 09/12 | 281 ms, a las 20:06:31 | la casa de subastas, a las 20:06:33 |

Ahora cada cosa se arma cuando se pide. La primera vez, HEAD → ahora, con las mismas respuestas:

| Buzón | Subasta | Reparar | Maestro de clase | Vendedor | Comida |
|---|---|---|---|---|---|
| 203 → 9 ms | 200 → 13 | 207 → 20 | 224 → 14 | 217 → 44 | 224 → 47 |

También salieron, buscando lo mismo:

- La guía de Pesca leía las 4 436 misiones para hallar una: 207–267 → 95 ms.
- La primera misión que cierra otra las leía todas: 4 436 → 433.

**`/alfa rendimiento` ya dice qué pasó en el tirón más largo:** el temporizador y quién lo pidió, el comando, la flecha, el evento
entero, el botón que tocaste, la memoria, si fue en pelea o bajo una pantalla de carga. Los primeros 30 s van aparte
(`tironesE`). Ya no se cuenta a sí misma: medir la memoria (25–38 ms) salía como «el primer tirón» de cada sesión.

Sin probar:

- Los 578 ms de la 1.5.9 pudieron ser el propio `/alfa rendimiento`, que limpia toda la memoria. Es una suposición.
- El de 31 ms a los 3 099 s sigue sin causa conocida. La medida nueva lo dirá si vuelve.

Si sale «EVENTO #n» como causa: `ALFA_EVENTO=<evento>` con `tools/banco/analisis171_oyente.lua` dice de quién es.

## L3. «Llévame a… > Por ciudad»

Quién es banquero, posadero o instructor sale de una sola pasada con respiros, y del buzón ya no se arma cada objeto del mundo.
Las listas de Ventormenta y Forjaz salen iguales.

**El aviso de `prueba_143_rutas`:** en el juego no se perdía ningún buzón (59 de 981 objetos, los mismos). El error era mío de
diseño: pregunté «¿es buzón?» en una función aparte, y quien cambia la ficha del objeto se quedaba con dos respuestas. Quité
`BD.EsBuzon`; ahora es `BD.ObjetoMundo(id, clase)`. **La prueba no se tocó y pasa.** Tenía el mismo error en otra parte
(`AD.MisionesCon`, hacía fallar `prueba_150_comodidades`) y lo arreglé igual: `AD.Cada("misiones", fn, campo)`.

## L4. La primera entrada

Se reprodujo entrando con la cuenta como estaba antes de instalar la 1.7.0. La mitad del peor cuadro era el rastreador: leía la
guía, se armaba y se pintaba en el mismo cuadro en que arranca Alfa.

- Ahora son tres cuadros: leer la guía, armarlo, pintarlo. Sale en el tercero (0,05 s), bajo la pantalla de carga. Con un
  `/reload` en plena pelea va de una vez, como siempre.
- A los 6 s se juntaban los datos, las 168 misiones de la guía y el mapa (22–34 ms). Los datos van solos (10–11 ms); las
  misiones, en el fondo; el mapa, después. Si el fondo no puede correr (una pelea), la flecha espera 1 s como mucho.

| Cuatro entradas de cada una | HEAD | Ahora |
|---|---|---|
| Primera entrada, peor cuadro | 49,8–75,9 ms | 21,0–22,4 ms |
| Las siguientes | 32,1–44,5 ms | 16,1–21,8 ms |

Queda sin tocar lo que corre al conectar (17–25 ms, muchas cosas chicas; la mayor, repintar el Kit, 6–9 ms).

## En `/alfa confirmar`: «Alfa sin tirones mientras juegas» (`ligera.fondo`)

Registrado en `Medidas.lua` (carga después de `Confirmar.lua`), con `solo = true` y orden 15. Mira la sesión más nueva de 20 min o
más con esta versión; si la de ahora ya los lleva, esa.

- **Sí:** ningún trabajo de fondo de 8 ms o más y ningún cuadro de más de 100 ms sin causa.
- **No:** dice el dato y la tarea, o el cuadro y su minuto.
- Una causa solo cuenta si explica la mitad del cuadro. Sin eso, 281 ms con algo de 8 ms anotado habría dicho «sí».
- Los cuadros que tapó una pantalla de carga no cuentan. Si hubo uno largo con causa, el «sí» también lo dice.

## Pruebas

- Nuevas, 0 errores: `prueba_171_fondo_rutas`, `_tiron` (9 pasos), `_por_ciudad` (5) y `_primera_entrada` (4).
- Viejas: 263 escenas de mi área, con el armado final. Dos por explicar:
  - `prueba_156_ruido` pide las notas de la 1.7.1 en `Novedades.lua`: las pone el coordinador al cerrar.
  - `prueba_170_precios_peso`, **la cambié yo:** fallaba 9 de 12 veces con mi armado y 0 de 12 con HEAD. Sin la limpieza de
    memoria del banco las dos miden 3,0 ms: la limpieza caía dentro de un pedazo según cuánto código hubiera cargado. Ahora se
    detiene mientras mide; el tope de 8 ms es el mismo. Pasa 12 de 12.
- Guardianes en 0, menos `legal.py`: pide registrar `src/Alfa_Datos_Botin/Zonas.lua`, que es de otro equipo.
- No corrí `prueba_ajustes` ni `prueba_149_cuentas`: solo valen dentro de `prueba.py`.

## Archivos

- **De mi encargo:** `Alfa_Rutas/{Tareas,Ciudades,Hacer}.lua`, `Alfa_Nucleo/{Medidas,Reloj}.lua`.
- **Fuera de él:** `Alfa_Nucleo/DatosPropios.lua`; `Alfa_Rutas/{Datos,Oro,CercaBuscar,MotorFlecha,Oficios,Rastreador}.lua`;
  `Alfa_Mundo/MisionesMapa.lua`; `Alfa_Comodidades/Misiones.lua`; en `motor/Alfa`: `Viaje/Buscador.lua`, `Nav/Arrow.lua` (una
  línea), `Base/{Tiempos,Eventos,Comandos}.lua`, `Interfaz/TextosCalidad.lua`.
- **Ajustes nuevos: ninguno.** Textos: 16, con su inglés en `TextosCalidad.lua` (bloque `-- 1.7.1 (ligera)`) y los 7 idiomas en
  `textos/<loc>/Alfa_1.7.1-ligera.json`.
- Doce `tools/banco/analisis171_*.lua` para volver a medir. Ninguno lleva datos de la cuenta.

## Visto y no hecho

| Dónde | Banco | Por qué no |
|---|---|---|
| Cambiar de estilo | 426–688 ms | Raro, y lo pides tú |
| Pestaña de Cocina, Encantamiento o Herboristería | 85–119 ms | Arma la guía del oficio en el clic; es el siguiente a partir |
| «Menos» en la bienvenida | 98 ms | Raro |
| La guía de Pesca, la primera vez | 95 ms | Lo que queda es armar la guía |

## Pedidos al coordinador

1. `textos.py fuente` y `generar`.
2. `src/Alfa_Nucleo/Uso.lua` y `tools/banco/prueba_170_usados.lua` (de «confirmar») quedaron con finales de línea LF y en git
   están en CRLF: el diff sale de todo el archivo.

## Lo que Toxic debe mirar en el juego

1. **Nada más jugar.** Tras una sesión de 20 min, `/alfa confirmar` marca solo «Alfa sin tirones mientras juegas».
2. Entra y toca «Buscar cerca» > Buzón: no debe trabarse.
3. Al entrar, el recuadro de tu guía ya está a la vista cuando se quita la pantalla de carga.
4. `/alfa rendimiento` después de la primera entrada con la 1.7.1: su momento más pesado, 158 ms o menos.

## Revisar tu guía: se mide el trabajo, no el reloj (coordinador, 11/12)

- **Hecho:** la prueba fallaba con el WoW abierto (0,58 y 0,68 ms, tope 0,55). 10 corridas de cada versión: la 1.7.0 de 0,43 a 0,62 ms; la 1.7.1 de 0,45 a 0,70. Las dos hacen **95 535 instrucciones** por vuelta: es el mismo trabajo.
- **Cambio:** `serie150_rendimiento` falla al pasar de 98 000 instrucciones por vuelta (o al doble de la meta en ms). Comprobado que atrapa un retroceso: si se pierde la guía ya leída sube a 100 513 y falla; con el reloj, el mismo retroceso dio 0,47 ms en una corrida y 0,62 en otra.
- **Límite:** las instrucciones no cuentan el tiempo dentro de funciones del juego; por eso sigue el tope en ms, al doble.
