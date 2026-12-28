# De la 1.9.4 a la 2.0.0: siete versiones

Escrito el 28/12/2026, antes de programar nada. Espera el visto bueno de Toxic.

**Meta:** que Alfa le haga subir más rápido, juntar más oro, caer menos y entrar a mazmorras cuando de verdad le conviene, sin tener que buscarlo en el menú.

**Cómo salió:** seis revisiones del código, una por frente, y otras tres que intentaron tumbar cada idea (si ya existe, si Blizzard no la permite, si promete lo que no se puede medir). Lo que sigue es lo que quedó en pie, ya corregido.

## De dónde partimos (medido en su juego hasta el 25/12, con la 1.9.1)

| Qué | Hoy |
|---|---|
| Experiencia por hora, por actividad (20 al 25/12) | misiones, unas 23 000; caza, unas 15 000; viaje, casi nada |
| Tiempo que se va en viaje | 29 % |
| Caídas en 7 días | 9 (4 en Arathi, 3 en Shen'dralas) |
| Ventas en la subasta en el mes | 248, por 45,9 de oro, que Alfa no cuenta como ganado |
| Para la montura | tiene 68,6 de oro y le falta un nivel; Alfa calcula que faltan unas 31 |
| Páginas que abre | Mis misiones 110, Planes 54, Inicio 51; Mazmorras 5; Juntar y Vender 0 |
| Vueltas de mazmorra desde el 14/12 | ninguna guardada |

Son pocas horas de juego: sirven de punto de partida, no de promesa. La experiencia por hora cambia cinco veces de un día a otro, así que ninguna versión promete una cifra de experiencia.

## Reglas de las siete

1. **Lo nuevo sale donde ya entra:** Mis misiones, Planes, Inicio, el recuadro y la ventana de la subasta. Nada nuevo en el menú.
2. **Cada versión quita algo repetido** (se dice en «Se funde»).
3. **Una sola línea de sugerencia en el recuadro**, con una regla de cuál gana y un tope por sesión.
4. **Cada mejora trae su prueba** que falla con el código de antes.
5. **Se juega entre versión y versión.** Lo aprendido en una corrige la siguiente.
6. Alfa nunca publica, compra, lanza ni aprieta por el jugador. Nada tomado de otros addons ni de sitios web.

---

## 1.9.4 — Rumbo al 40

Lo urgente (está a un nivel de la montura) y la base para medir lo demás.

1. **La tanda en Mis misiones.** Donde hoy sale «Misiones cerca», un botón arma la tanda y la empieza.
2. **La experiencia completa de cada misión:** la de entregar y la de los enemigos. La tanda deja de prometer de menos.
3. **Tu oro de verdad:** las ventas de la subasta cuentan en el oro del día y en la meta de la montura. El depósito devuelto no se cuenta como ganancia.
4. **El oro que ya tiene en el banco:** qué materiales valen, cuánto suman (entre 4 y 8 de oro, con la foto del 14/12) y cuáles sacar, sin tocar lo que piden sus misiones y oficios.
5. **El día del 40 en un solo viaje:** buzón, banco, instructor, equitación y montura, en el orden más corto.
6. **Caídas por misión.** Hoy se suman las de misiones distintas. Lo que ya lo tumbó dos veces baja de lugar en la tanda.
7. **Al acabar, dice cómo salió:** minutos y experiencia prometidos contra los reales.
8. **Medida por versión** en `leer_juego.py`, con el viaje separado en vuelo, caminata y ciudad.
9. **Preguntas calladas al juego** (`/alfa confirmar`): si su vida se lee fuera de pelea, si responden la actitud y las habilidades en combate, si se pide grupo por el chat.
10. **Revisar la 1.9.3 con una partida suya** y corregir lo que salga.

**Se funde:** «Misiones cerca» y la tanda.
**Sabremos que funcionó si:** empieza 3 tandas o más por semana; el oro de ventas bien contado pasa de 1 % a 95 %.

## 1.9.5 — Ningún viaje en balde

1. **Mis misiones dice cuánto rinde cada una:** experiencia y minutos totales, con una marca en la mejor. El orden no brinca mientras la mira.
2. **Sigue una y haz las de al lado:** el recuadro enseña lo que otras misiones piden en el mismo lugar.
3. **De camino:** en un viaje largo, ofrece lo que se puede hacer o entregar con poco rodeo.
4. **Tiempos creíbles por parada:** cuentan la probabilidad de que caiga lo que pide la misión.
5. **«¿Cuánto tiempo tienes?»:** una tanda de 30 min, 1 h o 2 h, que acaba entregando y, si queda cerca, en una posada.
6. **Este paso se alarga:** si revisó muchos cuerpos y casi no cae lo que busca, ofrece otro lugar u otra misión.
7. **Vender, reparar y entrenar entran a la ruta** cuando hacen falta y quedan a 4 minutos o menos.
8. **Si va lento, ofrece una tanda completa** en vez de una misión suelta.
9. **Una sola regla para la línea del recuadro.**

**Se funde:** los dos planes de «una hora» (el de Inicio y la tanda).
**Sabremos que funcionó si:** el viaje baja de 29 % a 24 % o menos; 6 de cada 10 tandas acaban dentro del rato elegido.

## 1.9.6 — Mazmorras que convienen

1. **¿Mazmorra o misiones?** Un renglón en Mis misiones: mejoras para él, misiones que ya lleva y viaje. Sin una vuelta medida, no inventa minutos ni experiencia.
2. **El Monasterio Escarlata en sus cuatro partes,** cada una con su nivel, sus jefes, su botín y su final.
3. **Lo que rinde cada vuelta:** experiencia y oro guardados, aparte lo recogido. Antes se corrige el registro de vueltas a medias.
4. **«Prepárame» con la cadena completa:** separa las misiones listas hoy de las que piden pasos antes.
5. **Mejoras seguras:** las recompensas de misión cuentan junto al botín de los jefes.
6. **Aviso antes de que se queden grises** las misiones de una mazmorra.
7. **Consejos de jefes** de Zul'Farrak, Maraudon y el Templo Sumergido.
8. **Voy de tanque o voy de daño:** cambia el texto para pedir grupo y dice si falta escudo o arma de una mano.
9. **Lo que conviene llevar,** con «Llévame» al vendedor.
10. **Quién busca grupo ahora,** leído del chat. *Solo si la 1.9.4 confirma que en su reino se pide por ahí.*

**Se funde:** la cadena de «Prepárame» con la que ya existe en Rutas.
**Sabremos que funcionó si:** toca el renglón en 1 de cada 3 sesiones; todas las vueltas nuevas guardan experiencia y oro.

## 1.9.7 — Caer menos, pegar mejor

1. **Quién lo tumbó y cuántos eran,** en la tarjeta de siempre.
2. **«Cuidado con este»:** al apuntar a la criatura que ya lo tumbó.
3. **«¿Puedo con esto?» que sí avisa.** Hoy nunca sale en rojo.
4. **La rotación también defiende:** qué usar con dos o tres encima. Guerrero primero; las demás clases, después.
5. **Cambio de actitud** cuando de verdad hay algo que ganar: cortar un hechizo, alcanzar o defenderse.
6. **Vida baja:** la poción, venda o defensa lista, a la vista. *Depende de lo que conteste el juego en la 1.9.4.*
7. **Revive donde no lo vuelvan a tumbar,** desde la segunda caída seguida.
8. **Caídas por otros jugadores:** propone otra zona desde la primera.
9. **Dónde se va su hora:** peleando, comiendo, caminando o muerto, con un solo consejo, en Inicio.
10. **Comida y filo:** un botón para lo que ya lleva y no trae puesto, fuera de pelea.
11. **Barra propia de lanzamiento y de recurso** con puntos de combo.

**Se funde:** la línea de «¿Puedo con esto?» con la de «Cuidado con este».
**Sabremos que funcionó si:** las caídas en 7 días bajan de 9 a 5 o menos, con horas de juego parecidas.

## 1.9.8 — Oro en cada parada

1. **La visita a la subasta en una lista:** qué publicar, a cuánto y qué sigue. Él publica.
2. **Lo que no paga la subasta, al comerciante:** una de cada tres ventas dejó menos de 5 de plata.
3. **Aprende de sus ventas:** hoy 166 de 248 no se reconocen.
4. **Una sola parada en la ciudad:** buzón, banco, subasta, comerciante e instructores.
5. **Oro por hora con el botín,** por actividad, marcado como estimado.
6. **Destrabar oficios:** los que llegaron a su tope van arriba con «Llévame». Minería primero, que abre el mitril.
7. **La tanda dice su oro** y lo usa para desempatar si junta para la montura.
8. **Su siguiente bolsa,** con la subasta o el comerciante abiertos.
9. **Lo que compra siempre:** «suele pagar 42; hoy está a 34».
10. **Arreglo del historial de minería,** que pierde lo que saca.

**Se funde:** las dos rutas de ciudad.
**Sabremos que funcionó si:** 95 % de las ventas nuevas se reconocen; las de menos de 5 de plata bajan de 36 % a 10 %.

## 1.9.9 — Su equipo y sus metas

1. **En la subasta, lo que lo mejora y le alcanza:** hasta cinco piezas, sin tocar lo apartado.
2. **Su mejor arma alcanzable:** de misión, comerciante o subasta, con lo que cuesta.
3. **«Mejorar mi equipo» en Planes:** sus tres piezas más flojas y de dónde sale cada mejora.
4. **Marca en Mis misiones** cuando la recompensa le mejora.
5. **Planes dice cuánto falta y qué toca hoy:** «en unos 3 días de juego».
6. **Perseguir una pieza de mazmorra,** con sus intentos contados.
7. **Las zonas que le rinden a él** cuentan al elegir a dónde ir, cuando haya medidas suficientes.
8. **El peligro que elige** manda también en la guía y en Mis rutas.
9. **Los vuelos que le faltan** y **dónde dejar la piedra de hogar,** si de verdad le ahorran 5 minutos.
10. **Metas del 40 al 60:** un primer escalón corto después de la montura.

**Se funde:** las cuentas separadas de «qué me mejora».
**Sabremos que funcionó si:** se pone 2 mejoras o más por semana (hoy, 1).

## 2.0.0 — Redonda

Casi nada nuevo: que todo lo anterior quede fino, ligero y claro.

1. **Un camino después del 60:** accesos, mejora de equipo y oro, solo con lo que el juego confirme.
2. **Primeros niveles de la mano:** entregar, entrenador, posada, vuelo y primera caída, en los avisos que ya salen.
3. **De vuelta tras días sin jugar:** dónde se quedó y un botón para retomar.
4. **Personaje nuevo a su medida:** los ajustes recomendados para su clase, con «Deshacer».
5. **La flecha dice un rango** («5 a 8 min») cuando el camino varía, y recuerda dónde se atoró.
6. **Menos memoria:** el buscador de caminos deja de apartar unos 300 MB por sesión larga, y se averigua qué crece en el Núcleo.
7. **Alfa se ajusta a una PC lenta** sin que nadie toque nada.
8. **Sin saltitos en la Enciclopedia.**
9. **Detalles pendientes:** el buscador de ajustes abre el grupo, teclas largas recortadas, efectos con letra grande, nombres en el editor de planes y la fila de Inicio que se esconde.
10. **Poda de código sin uso** y repaso de los nueve idiomas, el manual y la descripción.
11. **La batería completa en verde, de una sola corrida.**

**Sale solo si:** cero errores en sus partidas de la 1.9.9, ningún tirón nuevo y todo lo importante visto en el juego.

---

## Lo que se quedó fuera, y por qué

| Idea | Razón |
|---|---|
| Ordenar las misiones según el descanso | El descanso se gasta igual; no da más experiencia |
| Lista de compañeros para repetir | Ya existe, y casi todos estarían desconectados |
| Embate según el golpe de arma | La barra de golpe ya sirve para eso |
| Atajos aprendidos por la flecha | Caro, y solo se atoró una vez |
| Glosario de 60 palabras | No ayuda a subir ni a ganar oro |
| Partir archivos grandes del código | El jugador no gana nada |
| Más consejos de Lya | Ya dice 60 de 93 avisos |

## Riesgos

- **La 1.9.3 no tiene ninguna partida guardada.** La 1.9.4 se apoya en ella; por eso revisa eso primero.
- **Lo que el juego no deje leer** (su vida, sobre todo) puede quitar el punto 6 de la 1.9.7. Se sabrá con la 1.9.4.
- **Muchas cosas en poco tiempo** fue lo que hizo inestable a la 1.5. Si una versión sale con fallas, la siguiente las arregla antes de sumar.
- **Nivel:** si sube rápido, el Monasterio le quedará bajo antes de la 1.9.6. En ese caso se adelantan los consejos de Zul'Farrak.
