# Plan de la 1.5.8 — «La navegación, de raíz»

Pedido de Toxic (02/12/2026, probando en el juego): «el navegador, la ruta y la flecha no sirven». Humano guerrero de
la Alianza, nivel 35, del Marjal Revolcafango a Dirge Hojágil (Gadgetzan) por Cocina Artesano: la flecha marca la
recta «4395 yd · 10 min a pie» y la línea del mapa da una vuelta de 30 000 yd por media Kalimdor. Quiere **la solución
de raíz definitiva**. Seis análisis (`docs/notas-1.5.8/analisis-*.md`) midieron el sistema de hoy contra la 1.4.6
(Polestar), cuadro a cuadro, con el jugador caminando de verdad.

## La conclusión
**El mapa a pie (Senderos) es bueno**: sin tope, sus caminos igualan o ganan a los de Polestar. **Lo que falla es todo
lo que lo rodea**: cómo se pide el camino, cómo se espera, cómo se sigue, qué se dibuja y qué se hace cuando falla.

## Las causas raíz (de más a menos peso en lo que ve Toxic)
1. **La línea del mapa no se entera de un camino nuevo** (`Seguir.lua:732` reusa la misma tabla y `Trayecto.lua:360`
   solo redibuja si cambia la tabla): se queda con el primer camino, que suele ser la red de los bots. En su captura:
   la flecha va por Senderos (4 384 yd) y la línea por la red (29 982 yd, cortada a 700 puntos).
2. **Tras cada pantalla de carga** (entrar, /reload, barco, portal) la búsqueda queda limitada 30 s a 2 500 nodos y la
   flecha sigue **la red de los bots**, que no conoce el Gran Elevador (8,5 veces la recta).
3. **Las búsquedas largas se tiran** si te mueves 66 yd: montado, 26,7 s sin camino (la 1.4.6: 6,1 s). El presupuesto
   compartido de la 1.5.7 lo empeora. Al llegar, el camino no «te alcanza» donde vas.
4. **El seguidor apunta hacia atrás**: sigue puntos por índice; junto al camino apunta atrás casi la mitad del tiempo,
   y al salirte cerca del inicio te regresa al inicio (`desde()`).
5. **La búsqueda plana con tope de 120 000 nodos no alcanza** las caminatas largas (de 3 500 a 6 000 yd solo el 23 %
   sale directo) y cae a un «corredor» o a la red de los bots, con rodeos de 2 a 8 veces.
6. **Ciudades con pisos**: en Ventormenta el 80 % de los caminos va por un suelo escondido bajo la ciudad; en Forjaz 6
   PNJ sin camino (el instructor de Cocina); en Entrañas algunos acaban en las ruinas. No se sigue tu piso.
7. **El plan cuenta toda caminata como la recta × 1,25** y, al desviarte, arma «camina al grifo» (170° del camino).
8. **Datos**: instructor del otro bando; 22 vuelos y 7 maestros de vuelo de Forever que Alfa no tiene; Alfa nunca
   anota tus vuelos (se rinde al aterrizar); Gadgetzan «pueblo enemigo»; «Completa» elige fuentes de nivel 55.
9. **Pendientes**: el camino a pie del Marjal a Tanaris trepa la sierra con 45-49°; si no se puede pasar en el juego,
   la flecha manda contra la montaña. **Bordes del mapa**: la costa con cuadros negros escalonados.
10. **El banco era ciego a todo esto**: buscaba de golpe, teletransportaba al jugador, se saltaba la ventana de entrada,
    su jugador era de la Horda en Durotar, y ninguna prueba comparaba la línea con la flecha.

## El rediseño (con nuestro código y nuestros datos; ideas de antes reimplementadas, nada copiado)
- **Buscador por niveles (HPA\*)**: un grafo de «puertas» entre pedazos de Senderos, hecho en casa (~0,7 MB). La forma
  de la ruta sale al instante; el camino fino se completa por pedazos, sin tope, sin corredor y sin la red de los bots.
- **Una búsqueda por destino que nunca se tira**, urgente (su presupuesto propio), sin recorte al entrar, y que al
  llegar te alcanza donde vas. Tu piso se sigue por continuidad; los suelos escondidos nunca son salida ni llegada.
- **Seguidor nuevo** por proyección: mira 35-45 yd adelante dentro de un corredor, nunca hacia atrás, pide otro camino a
  las 25 yd y usa la vista recta cuando se puede.
- **Una sola verdad**: cada camino lleva su versión y un mensaje; la línea del mapa, el minimapa, el rastreador y Hoy
  dibujan y dicen exactamente lo que sigue la flecha. Mientras busca, la flecha va al primer paso obligado (puerta,
  elevador) o recto con «buscando camino», y la línea no inventa.
- **Cuando falla, honestidad**: flecha recta y reintento; la red de los bots solo si mide menos de 1,6 veces la recta.
- **El plan cuenta caminatas de verdad**, no arma «camina al grifo» y no tira el camino al rehacerse.
- **Datos**: vuelos de Forever del juego, tus vuelos anotados de verdad, instructores de tu bando, pueblos neutrales,
  fuentes de tu nivel, altura de los PNJ en las ciudades, pendiente en el costo del camino.
- **Bordes del mapa** sin cuadros negros.

## Cómo sabremos que funciona
- Pruebas nuevas que **fallan con la 1.5.7** y caminan de verdad: cuadro a cuadro, a 30 cuadros/s, montado, con la
  ventana de entrada, y comparando la línea con la flecha. Casos: el de Toxic (Marjal → Gadgetzan), Ventormenta,
  Forjaz, Entrañas, Thelsamar → Menethil, Encrucijada → Cima del Trueno, desviarse y volver.
- **Antes de publicar, Toxic prueba en el juego una lista corta de recorridos** (su caso de Cocina primero). Las tres
  versiones anteriores salieron sin que el juego las corriera: esta no.

## Decisiones (por omisión; Toxic puede cambiarlas)
1. La 1.5.8 es **solo navegación** (y lo que la toca: datos de destinos y vuelos, y los bordes del mapa).
2. Pendientes de más de 45° sostenidos se evitan salvo que los bots pasen por ahí; se confirma en el juego.
3. La red de los bots ya no guía la flecha salvo como último recurso corto (≤ 1,6 × la recta).
