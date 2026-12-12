# Plan de la 1.7.1 — afinar, no crecer (11/12/2026)

La 1.7.0 fue grande (cinco frentes y 18 puntos solo del recuadro). La 1.7.1 no agrega áreas: afina lo que ya está, con
lo que **guardó el juego de Toxic** en sus cuatro sesiones con la 1.7.0 (10 y 11/12, unas 2 h 20 min;
`WTF\Account\...\SavedVariables\Alfa_Nucleo.lua`: `medidas`, `errores`, `comercio.sondas`, `rutas.usoPlanes`,
`nucleo`). Toxic eligió los tres frentes el 11/12.

## Lo que dijo el juego (H = hecho, I = interpretación)

| | Hecho | Interpretación |
|---|---|---|
| H1 | Errores de Lua: ninguno desde el 24/11 (1.3.9). Un bloqueo, en la 1.6.1 (`SetPropagateKeyboardInput`), ya corregido en la 1.7.0 | Lo que falla no son errores: es lo que pesa y lo que confunde |
| H2 | Pedazo de fondo más largo en las cuatro sesiones: **33,3 / 21,8 / 14,9 / 20,2 ms**, siempre `Alfa_Rutas/Tareas.lua:75` o `:96` (base 1.6.1: 12,8 ms; meta de la 1.7.0: < 8 ms) | Algo de Rutas nuevo en la 1.7.0 (orden óptimo, `Ajustar`, o lo que pinta al terminar una tarea) corre de un jalón |
| H3 | Un cuadro de **308 ms** sin causa anotada (10/12 17:09, minuto 49). También en 1.5.9 (578 ms), 1.6.0 (305) y 1.6.1 (281) | Las medidas no saben qué pasó en ese cuadro; puede ser recolección de basura u otro trabajo sin nombre |
| H4 | Pico al entrar: **214 ms** la primera vez con la 1.7.0; luego 138 y 122 ms (base 158,7) | La primera entrada tras instalar arma algo de una vez (migraciones, índices, novedades) |
| H5 | Comisión de la subasta de Forever: **5 %** en 27 ventas (4,8–5,0 %). Escaneos: uno (hacían falta dos a 15 min). Desencantar: sin datos | `pruebas-juego.md` (141 renglones, 10 partes) es demasiado; quedaron partes sin hacer |
| H6 | `N.Uso` (botones de Oficios y oro): **ninguna visita** anotada en cuatro sesiones. Planes: 8 visitas desde el 09/12 y ningún botón | O no abrió esas páginas en el juego o el contador no anota en el juego |
| H7 | La ficha de su personaje guardó **0 de oro** | O no tenía oro o la ficha no lo lee bien |

## Las mejoras

### A. Más ligera
| # | Mejora | KPI (base → meta) | Prueba |
|---|---|---|---|
| L1 | Partir el trabajo de Rutas que corre de un jalón; cada tarea nombrada en las medidas | Pedazo de fondo más largo: 33,3 ms (juego) → **< 8 ms**, medido en el banco con reloj fiel y luego en el juego | `prueba_171_fondo_rutas` |
| L2 | Que las medidas digan qué hizo el cuadro largo (evento, tarea, pantalla, memoria antes y después) y arreglar la causa | Cuadros > 100 ms sin causa: 1 por sesión → **0** | `prueba_171_tiron` |
| L3 | «Llévame a… > Por ciudad»: la lista se arma en pedazos | 0,1 s de un jalón → **ningún pedazo > 8 ms** | `prueba_171_por_ciudad` |
| L4 | La primera entrada tras instalar, en pedazos | Pico: 214 ms → **≤ 158 ms** | `prueba_171_primera_entrada` |

### B. Cerrar lo que quedó abierto de la 1.7.0
| # | Mejora | KPI | Prueba |
|---|---|---|---|
| P1 | `/alfa confirmar` es **la única lista de pruebas en el juego**: cada punto se marca solo cuando Alfa ve que ya pasó (la comisión del 5 % ya está) | Pasos que Toxic hace a mano para probar una versión: 10 partes / 141 renglones → **≤ 5 puntos, ≤ 15 min** | `prueba_171_confirmar` |
| P2 | Ahí van las dudas de la 1.7.0 (T1 plano de mazmorra, T2 segundo escaneo y desencantar, T3 lobos con Alfa, T4 buscador de grupos del juego, el tranvía). M6 (paredes) y G7 (buscador del juego) se deciden con lo que diga | Dudas resueltas en el juego: 1 de 6 → **6 de 6** | idem |
| P3 | Revisar los contadores que no cuadran: Oficios sin visitas (H6) y la ficha en 0 de oro (H7). Si son errores, se arreglan con su prueba que falla primero | Contadores sin explicar: 2 → **0** | `prueba_171_contadores` |

### C. Menos ruido
| # | Mejora | KPI | Prueba |
|---|---|---|---|
| U1 | Contar el uso de **todas** las páginas (solo en tu PC); `/alfa rendimiento` dice lo que no se usa. Nada se esconde sin el visto bueno de Toxic | Páginas con uso medido: 4 + Planes → **todas** | `prueba_171_uso` |
| U2 | Cuadro de un objeto y de una criatura: como mucho **2 líneas de Alfa**; lo demás con Mayús | Líneas de Alfa en el cuadro: medir → **≤ 2** (con Mayús, todo) | `prueba_171_cuadro` |
| U3 | Al terminar una vuelta de oro, **una** tarjeta: lo que estimó Alfa y lo que ganaste (sin el correo) | «¿La cifra se parece?» sin respuesta → respuesta en cada vuelta; meta ±30 % | `prueba_171_vuelta_oro` |

### D. Enciclopedia (pedido de Toxic a media versión, 11/12)
| # | Mejora | KPI | Prueba |
|---|---|---|---|
| E1 | De vuelta en el menú, como tercera pestaña de Misiones | Sin el comando: imposible → **2 clics** | `prueba_171_enciclopedia` |
| E2 | Lo que sueltan los enemigos de cada zona y mazmorra, con su % y a quién cazar | Zonas con su botín a la mano: 0 → **72** | `prueba_171_botin_zona` |
| E3 | Búsquedas personalizadas: se guardan con un clic, y cuatro ya hechas | Repetir una de 4 filtros: 4 menús → **2 clics** | idem |

El porqué con los cinco modelos y las medidas, en `docs/notas-1.7.1/enciclopedia.md`.

## Los cinco modelos, para la versión entera
- **Mapa ≠ territorio:** la 1.7.0 pasó el banco y en el juego el fondo salió tres veces peor que la meta. Cada número de
  la 1.7.1 se da por bueno **con las medidas del juego** de Toxic, no solo con las del banco.
- **Primeros principios:** H1–H7 son hechos del archivo guardado; lo demás se dice como interpretación hasta probarlo.
- **Segundo orden:** más medidas pueden pesar más: lo que anoten las medidas y el uso tiene tope y no corre por cuadro.
- **Inversión (¿cómo falla?):** partir trabajo puede hacer que la ruta tarde más en salir (meta: la ruta sigue saliendo
  en menos de 1 s); esconder líneas del cuadro puede esconder lo que alguien usa (Mayús lo muestra todo y hay ajuste).
- **Círculo de competencia:** no sabemos por qué el contador de Oficios está vacío ni si la ficha miente: P3 primero lo
  averigua.

## Reglas de la versión
- El menú sigue en siete nombres (la Enciclopedia vuelve como pestaña, con el sí de Toxic); la franja del lobo de Inicio no se toca; menos avisos, no más (U3 es una tarjeta por vuelta).
- Cada mejora con su prueba que falla con HEAD (`tools/falla_antes.py`).
- La prueba de Toxic en el juego vive en `/alfa confirmar`: cinco puntos como mucho.
