# 1.7.3: lo hecho y lo medido

Plan: `docs/PLAN-1.7.3.md` (los siete puntos con su visto bueno del 12/12). Cada punto tiene su prueba, que falla con la 1.7.2
(`ALFA_DIST` con la 1.7.2) y pasa ahora. **H** = medido; **I** = interpretación.

## 1. La caña de pescar

- **H:** el cuadro de ponerte la caña costaba 30–41 ms en el banco (60 en el juego: `PLAYER_EQUIPMENT_CHANGED #15`, `Pesca.lua`). Ahora 1 ms;
  lo demás (lo que se pesca, los bancos, las recetas) se arma por partes con `Da.ArmarLuego()` (`Alfa_Pesca/DatosAlfa.lua`), a 4 ms por
  cuadro, fuera de pelea. `Da.Armar()` termina de una vez lo que falte si algo lo pide antes.
- Prueba: `prueba_173_pesca.lua`. Pasan las de pesca de antes (137, 138, 146, 147, 148c, 150 pelea, 155, 156 limpieza).
- Trampa del banco: `debugstack()` del banco devuelve "", y `N.Respiro` nunca cedía. La escena define uno con `debug.traceback`.

## 2. El buscador

- **H:** de 120–138 ms la primera vez a 10–14 ms por cuadro, con los mismos resultados (`O.SetQuery(text, porPartes)` en
  `motor/Alfa/UI/Options.lua`: ajustes, resultados y filas por partes; lo que se ve primero).
- Prueba: `prueba_173_buscar.lua`. Pasan 128, 132, 136, 137c, 137e, 138, 140 (interfaz, pantallas, revisión, ventana), 172 buscador y páginas.

## 5. Empezar una pelea

- **H:** la causa no eran los puntos del minimapa, como decía el plan: el «EVENTO #37» del juego es el orden de oyentes según el
  orden de carga del juego, y el banco cargaba en otro. Con el orden real (`tools/prueba.py` `orden_juego()`, `BANCO_ORDEN_JUEGO=1`),
  #37 es `Alfa_Bolsas/Ventana.lua`: `V.Preparar(200)` creaba todas las casillas de las bolsas en el cuadro de `PLAYER_REGEN_DISABLED`
  cuando el enemigo te veía antes de que lo seleccionaras.
- Ahora se crean de 4 en 4 cada 0,1 s desde los 6 s de haber entrado (`bolsas.casillasAntes`, fuera de pelea); al seleccionar un
  enemigo empiezan antes; las que falten, justo antes del candado. En el banco: de 10 ms y 2 MB a 1,5 ms y 38 KB.
- Prueba: `prueba_173_pelea.lua`. `prueba_150_carga_entrada` cuenta esas casillas aparte (son los mismos 2 MB, en otro momento).

## 6. El fondo de «¿Qué quieres hacer?»

- **H:** con el reloj del juego (`BANCO_RELOJ_X=2`), de 10–16 ms a 5–6,6 ms por cuadro. Lo que cede: el paquete de datos en su propio
  cuadro, las mazmorras, cada misión de la zona y cada objetivo (`Hacer.lua`, `Cerrar.lua`, `Indice.lua`, `MotorPasos.lua`, `Datos.lua`).
- Queda: la primera carga del paquete del botín (3 ms en el juego).
- Prueba: `prueba_173_fondo.lua`; `prueba_171_fondo_rutas` sigue bien.

## 7. «Lista para entregar» antes del nivel 5

- **H:** en los primeros 10 minutos de un personaje nuevo salían 4 renglones (`motor/Alfa/Quests/PartyChat.lua`, `Cg.SoltarListas`) más
  el aviso de `Rutas/ListaAviso.lua`. Ahora, antes del nivel 5, una sola vez por personaje (`Cg.ListaDeMas`, `AlfaCharDB.listaDicha`);
  al grupo (con `party.chat`) se dice siempre. Desde el nivel 5, como siempre.
- Prueba: `prueba_172_primeros.lua` (tope del chat de 5 a 2 y un paso nuevo para el nivel 5).

## 4. El primer tramo de «Tu ruta»

- **Lo que de verdad pasaba (corrige el plan):** el plan medía lo supuesto contra lo medido en el fondo, pero lo medido también se
  quedaba corto. Contra el camino fino de la flecha (`analisis173_tramo2.lua`, 120 pares de misiones 20–45): 9 se quedaban cortos más
  de 25 %. La causa: de cada parada a las puertas de su pedazo del mapa a pie se contaba la recta × 1,1.
- **Arreglo** (`motor/Alfa/Viaje/Buscador.lua`, `delPunto`): de cada punto, lo que se camina sin salir de su pedazo hasta cada puerta y
  hasta los demás puntos del mismo pedazo. Se busca una vez por punto (lo de una parada sirve cuando es llegada y cuando es salida) y
  hacia él, como lo camina la flecha (a una saliente se llega dejándose caer). Las medidas se reparten el trabajo en vez de
  esperarse. `lista.finos = true` (las paradas de tu ruta) lee el mapa de cada punto aunque su franja no esté cargada.
- **H:** cortos de más de 25 %: 9 → 0 (con otras dos muestras al azar: 1 y 0). Error de 9 de cada 10: 23 % → 9–12 %.
- **Segundo orden:** la ruta salía más tarde (0,50 → 0,65 s) por tres cosas, las tres resueltas: dos medidas esperaban el mismo pedazo;
  con prisa, al quitar una misión que rinde poco se volvían a preguntar los mismos viajes (ahora se recuerdan mientras dura la prisa:
  `Cr.Prisa`); y cada vuelta volvía a acomodar lo que se hace de paso (con prisa, una vez: `op.quieto`). Ahora sale en 0,33–0,37 s
  (la 1.7.2: 0,43–0,48). Se probó también descartar sin preguntar los vuelos que no pueden ganar; no ahorró nada y se quitó.
- **Lo que cambia para el jugador:** de 72 misiones de Arathi, solo las 7 de la Cala de Faldir (662–668) cambian: antes entraban solas
  «de paso» y son de 8 a 12 minutos más; ahora se ofrecen con su precio. `prueba_170_ruta_mixta` usaba una de ellas como «de paso»: ahora usa
  la 633 y, para «sigue por tomar», la 681.
- Prueba: `prueba_173_tramo.lua` (con la 1.7.2: 6 errores). Pasan 170 óptimo, ruta mixta, plan, tranvía, 172 lejos, cerca, rinde, 158
  buscador, planificador, desvío, senderos, 159 hacer.

## 3. El mapa a pie

(abajo, al terminar de comparar)
