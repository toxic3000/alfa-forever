# Plan de la 1.5.7 — «Mazmorras a fondo»

Pedido de Toxic (02/12/2026): la siguiente versión con un paquete de optimizaciones y contenido nuevo, **mejorar el
mapa de mazmorras y su seguimiento**, y lo que quedó pendiente. Sale de cinco análisis medidos
(`docs/notas-1.5.7/analisis-*.md`). No hay visto bueno en medio: al terminar se le avisa para que cierre el WoW y se
instala con su sí.

## Lo más importante que encontramos
1. **WoW Forever no trae ningún plano de mazmorra** (0 mapas de instancia, 0 pisos, 0 diario de encuentros en las
   tablas del juego instalado). La M dentro de una mazmorra abre una caja vacía y la brújula nunca enseña su flecha.
   Alfa tiene con qué dibujar su propio plano: el 88 % de los jefes clásicos con lugar y altura, la entrada de las 26
   mazmorras clásicas, y el juego trae la lista y el orden de los jefes de las 4 de Forever.
2. **El seguimiento cuenta los jefes vencidos «alguna vez», no los de esta vuelta**: al repetir una mazmorra dice
   «¡Ya cayeron todos los jefes!» desde la puerta. Con los datos reales de Toxic salen mal sus 4 mazmorras.
3. **El botín de Forever no se lee** (sus enlaces son `|cnIQ2:`): la tarjeta del final contó 1 de 15 objetos.
4. **Una vuelta que no termina en el jefe final se pierde entera**, y la primera vuelta a una de Forever no guarda nada.
5. **El tirón más grande que queda** es cargar el mapa a pie: 24-31 ms en un cuadro, justo después de la intro.
6. **Las guías dicen 148-154 h de 1 a 60 y caminando de verdad son 161-171 h**; usando el camino real al planear,
   baja a ~160 h y los rodeos grandes de 38 a 7 por ruta.
7. **Pendientes que se notan**: dos voces para las bolsas llenas que ofrecen cosas distintas, tres números de XP por
   hora a la vez, «Ponte esto» que no se apaga, botones mudos.

## Lo que entra (por equipo)

### 1. Datos (`tools/datos.py`, `DatosPropios.lua`)
- Plano esquemático por mazmorra: jefes con lugar y altura, entrada por dentro, pisos por altura.
- Jefes de las 4 de Forever con su orden, leídos del juego (`DungeonEncounter` con `casc.py`).
- Números de encuentro del juego junto a los de Alfa (adiós a los «jefes fantasma» en 10 mazmorras).
- Datos para el contenido nuevo: bolsas, maestros de armas, bestias domables y sus habilidades, misiones de fiesta,
  especializaciones de oficio.

### 2. El plano de la mazmorra (mapa)
- **Plano propio de Alfa** dentro de cada mazmorra: jefes numerados, camino, «estás aquí», vencidos, el siguiente,
  consejo y botín al pasar el ratón, pisos por altura.
- Nada promete un plano que no existe (la M, «Ver el mapa», «Mapa por dentro», Lya, Escritorio).
- **La brújula honesta y como rastreador compacto**: «3 de 7 · 18:32 · récord 13:09 · misiones 1 de 3», con el detalle
  al pasar el ratón; en Forever, «Alfa aprende sus jefes: llevas 2», nunca «¡Ya cayeron todos!» sin pelear.
- Las entradas vuelven al mapa del mundo (desaparecieron en la 1.5.0).
- Sondas de solo lectura para confirmar en el juego: posición dentro de la instancia, jefes derrotados de la copia.

### 3. La vuelta (seguimiento)
- **Un solo registro por vuelta** con «vencido en esta vuelta» (adiós a los cuatro registros distintos).
- Toda vuelta se cierra (completa, a medias o sin final conocido) y queda en **«Tus vueltas»** en la página: tiempo,
  caídas, botín, récord, tus caídas por jefe.
- El botín de Forever se lee (`|cn…`) en la tarjeta, en Lya y en el resto de Alfa.
- «Tu daño» en la tarjeta del final; un solo aviso por caída; las marcas una vez por vuelta; «Para ti» sin nombres.
- La línea en vivo dice algo útil o se calla.

### 4. Mapa a pie y trabajo de fondo (navegación)
- **Senderos por franjas**: se carga solo la parte que tu búsqueda necesita (adiós al tirón de 24-31 ms).
- Un solo presupuesto para todo el trabajo de fondo (hoy seis, hasta 25 ms juntos en un cuadro).
- El banco mide sin cobrarse su propia basura.

### 5. Memoria y minimapa
- El mapa y la Enciclopedia sueltan su memoria a los 5 minutos de cerrarlos (hoy 91 MB tras abrir todo).
- Tesoros una sola vez, la Recolección duerme sin nada cerca, la línea de la ruta no se repinta de más.
- Código diferido en una primera tanda (lo que nadie más toca): se arma al primer uso, no al entrar.

### 6. Bolsas y comodidades (pendientes)
- **Bolsas casi llenas con una sola voz**: un criterio (lo que menos te dan por casilla), un umbral y 3 ajustes en vez
  de 5 (migración 12).
- **Una sola XP por hora** en todo Alfa; «Ponte esto» con un solo interruptor que sí apaga.
- Las pistas de los gestos (Alt+clic, Mayús al vender, el candado); Pesca sin controles dobles.
- Nuevo: **«Tu siguiente bolsa»** y **«Tus armas»** (tu habilidad y quién te enseña la que te falta).

### 7. La Jauría y Forever (contenido)
- **«¿Compartes con tu hermandad tu clase, nivel, semana y logros?»**: una sola pregunta, nunca dónde estás; cada
  sección dice cuántos lobos comparten. Los oficiales del clan no se tocan (necesitan el permiso de cada persona).
- Nuevo: **la meta de la manada**, **las 3 historias de Forever**, **los retos del Legado en tu camino** y **la fiesta
  de hoy**.

### 8. Oficios, clase y botones (contenido)
- Nuevo: **especializaciones de oficio**, **«Lo que tu mascota puede aprender»** (cazador), **metas de reputación** en
  Mis planes y **«¿Qué oficio elijo?»**.
- Los botones mudos que de verdad deben responder («‹ Otra cosa», «Reactivar todos», «Volver a Combate», Reiniciar…).

### 9. Guías por caminos reales (idea D, parte 1)
- `guias.py` planea con el camino de verdad (Senderos) y con los barcos y tranvías del mismo continente: 1-60 baja
  ~5 h, el «≈ X h» deja de quedarse 10 % corto y los rodeos grandes bajan de 38 a 7 por ruta.

## Decisiones tomadas por omisión (Toxic puede cambiarlas)
- **Cargas bajo la pantalla de carga** (rendimiento H2): **no**; se respeta «nada pesado al entrar».
- **Juntar los tres motores del minimapa**: **no**; se medió y casi no se nota. Van los arreglos chicos.
- **Plano con paredes sacado del juego**: para la 1.5.8 (es L y toca Senderos).
- **Guías D2 (reordenar por pueblos)**: para la 1.5.8. Esta versión hace la parte prudente (D1).
- **La Jauría**: la pregunta única viene apagada hasta que el jugador diga que sí; nada sale al chat de otros.

## Cómo se trabaja
- 9 equipos en paralelo, cada uno con sus archivos (`docs/notas-1.5.7/BRIEF.md`).
- Cada arreglo con su prueba, que primero falla con la 1.5.6.
- Al final, un equipo de integración: `prueba.py` en «todo bien» dos veces.
- Toxic cierra el WoW, se instala, lo prueba y publica.
