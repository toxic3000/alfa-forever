# 1.5.7 — Navegación (equipo 4): el mapa a pie por franjas, un solo cuadro de trabajo de fondo y el banco que mide bien

De `docs/notas-1.5.7/analisis-rendimiento.md`: H6 (medir bien), H1 (Senderos por franjas), H3 (un solo presupuesto) y la
parte de Senderos de H8 (basura al leer el mapa). Build en `dist157-navegacion`; el «antes» es HEAD (la 1.5.6) armado
aparte con `tools/falla_antes.py` (`construir`) y medido con las mismas escenas en la misma máquina (compartida con los
otros equipos: ±20-30 % en los ms; los KB y las cuentas no cambian).

## Lo que hice

### H6 · Medir bien (el banco)
- `tools/banco/mock.lua`: la clave de cada función («OnUpdate archivo:línea») se arma una vez y se guarda (tabla de
  claves débiles) **antes** de tomar la marca de memoria; `PERFIL_SUMAR` lee la memoria antes de anotar (una clave nueva
  agrandaba las tablas del perfil dentro de la medida); `PERFIL_MEDIR(clave, fn, ...)` mide sin armar `{ fn(...) }` por
  llamada; `fire` sin una tabla vacía nueva por script. `PERFIL_CLAVE` ahora es la guardada.
- `tools/banco/api.lua`: `RUN_TIMERS` arma la clave del temporizador antes de medir; el reloj fiel (`RELOJ_FIEL`) usa dos
  colas que se turnan (sin tabla nueva por cuadro) y mide cada temporizador con su clave (antes el perfil solo veía el
  OnUpdate del motor del banco); los envoltorios de `N.Evento` y de `ns.RegisterEvent` ya no arman una tabla por llamada.
- `tools/banco/perfil.lua`: las tareas del reloj medidas sin tabla por llamada; **la mazmorra y la banda con una cuenta ya
  configurada** (sin la bienvenida abierta, como `PRUEBA_ENTRAR`): la mitad de la basura de la mazmorra eran los relojes
  del asistente de la primera vez, que se cerraba al pelear y se volvía a abrir.
- `tools/banco/analisis156_rendimiento_quieto.lua`: el reloj fiel (`RELOJ_FIEL()`) en vez de `RUN_TIMERS(1) NOW = NOW - 1`
  cada 20 cuadros (el reloj de Alfa corría sus tareas «cada 120 s» 60 veces por minuto, y lo que espera un
  `C_Timer.After(0)` —el pedazo de la flecha— corría una vez por segundo en vez de en cada cuadro).
- No cambia nada de lo que miden las pruebas: ninguna `prueba_*` usa el perfil (solo `perfil.py`, `medir_entrada`,
  `paridad_carga` y las escenas de análisis). `prueba.py` antes y después: mismas fallas ajenas (ver abajo).

### H1 · Senderos por franjas
- `tools/senderos_empacar.py`: `partir(salida, PARTE_MAX = 1 250 000)` reparte cada mapa en franjas de filas de pedazos
  (533 yd de alto) parejas, sin partir una fila; `escribir(..., claves, parte, partes)` escribe una franja por archivo y
  le dice a `S.Agregar(mapa, t, franja, franjas)` de cuál es.
- `tools/senderos.py empacar` (de fábrica, los 3 mapas): una carpeta por franja; **la primera conserva el nombre de
  siempre** (`Alfa_Senderos_Este`, `_Kalimdor`, `_Zephras`) y las demás son `<nombre>_2..n`, cada una con su `.toc`
  (`## X-Mapa`, `X-Parte`, `X-Filas`), su LEEME y, en los continentes, la licencia de VMaNGOS (los elevadores). Escribe el
  índice **`motor/Alfa/Viaje/SenderosPartes.lua`** (`AlfaSenderos.PARTES[mapa] = { { paquete, desde, hasta }, ... }`,
  cargado en `Viaje.xml` antes de `Senderos.lua`). Nuevas: `senderos.archivos_lua(mapa)` (todos los archivos de un mapa,
  para las herramientas), `carpetas_partes`, `texto_indice`. El `Lua` de `senderos.py` carga el índice y todas las franjas.
- Resultado: Este 4 franjas (filas 20-30, 31-41, 42-48, 49-61; 1,13-1,21 MB), Kalimdor 5 (0-23, 24-28, 29-36, 37-42,
  43-55; 1,07-1,16 MB), Zephras 1. Los pedazos son los mismos que antes (comparé los 1 752 textos: iguales).
- `motor/Alfa/Viaje/Senderos.lua`:
  - `Se.Cargar(mapa, k)` carga una franja (de omisión, la de donde estás); al entrar o cambiar de continente
    (`precargar`, a los 8 s y nunca encima de la intro) solo la franja donde estás.
  - `leer()`: un pedazo de una franja que no ha llegado → `traerFranja`: la búsqueda la pide y **cede**; `paso()` la carga
    sola en el cuadro que sigue (`cargarEspera`: nunca en combate, ni recién entrado, ni con una animación de Alfa a la
    vista; si el cuadro de Alfa ya va gastado a la mitad, espera hasta 10 cuadros) y la búsqueda sigue en el otro. Sin
    cuadros (`P.sincrono`), de una vez. Una franja que no está (apagada, borrada) se pide una sola vez: sus pedazos
    cuentan como vacíos (sin errores; la flecha sigue con la red de antes).
  - Tras cargar una franja, 0,5 s de pedazos de 1 ms (`CALMA`): el juego recoge lo que dejó la carga poco a poco.
  - Para las herramientas (`P.sincrono` sin `LoadAddOn`): si falta una franja, **falla en voz alta** (no un camino a
    medias). `V.SenderosListos`, `V.SenderosPendiente`, `Se.ADDONS` siguen igual (la primera franja).
- **Bug de la 1.5.6 que salió al medir (arreglado):** `terminar()` marcaba la búsqueda «hecha» antes de alisar el camino;
  alisar uno largo cede el cuadro (1.5.6, R4) y `paso()` ya no seguía una búsqueda hecha: se quedaba sin puntos, la flecha
  tomaba la red de antes y a los 2 s buscaba lo mismo otra vez. En el banco fiel, 9 de 12 viajes entre pueblos
  quedaban así en modo síncrono; cuadro a cuadro, «Astranaar → Splintertree» se buscó 3 veces. Ahora «hecha» va al final.
- Instalación: `tools/empaquetar.py` saca las franjas del índice (`senderos_a_pedido()`: cada una con su `.toc`, su
  `Mapa<m>_<k>.lua`, LEEME y licencia) y falla sin índice. **Carpetas viejas:** como la primera franja conserva el nombre,
  ninguna carpeta queda huérfana; `tools/instalar.py` (reemplaza cada carpeta entera y quita las de Alfa que el build ya
  no trae) y el instalador (`instalador.py`, mueve todas las de Alfa a un lado y pone las nuevas) ya dejan todo bien sin
  cambios. Quien copie el zip a mano encima sin borrar se queda con `Mapa0_2..4.lua` / `Mapa1_2..4.lua` sueltos dentro de
  la carpeta de siempre: su `.toc` ya no los nombra y no se cargan (solo ocupan disco). Por eso no toqué
  `src/Alfa_Nucleo/Viejas.lua` ni el instalador.
- Pruebas viejas ajustadas a las franjas (sin cambiar lo que cuidan): `prueba_150_senderos` paso 2 («solo el paquete del
  continente, una vez» → ninguna franja del Este al entrar en Kalimdor y cada franja una vez), `prueba_152_senderos`
  paso 5 y `prueba_155_senderos` paso 7 (suman los bytes de todas las franjas del índice), `serie150_rendimiento`
  (tras entrar puede cargar la franja de donde estás; nunca dos continentes ni más de una franja).

### H3 · Un solo cuadro de trabajo de fondo
- `src/Alfa_Nucleo/Reloj.lua`: `N.Tarea.Limite(propio, minimo)` = lo que queda del cuadro de Alfa, hasta `propio` y nunca
  menos de `minimo` (para que nadie se quede sin avanzar).
- Ahora piden su parte a `N.Tarea` (Abrir/Limite/Cerrar), y lo gastado cuenta para los demás:
  - `src/Alfa_Rutas/Tareas.lua`: 5 ms propios (antes 8) y lo que deje el cuadro; 0,5 como mínimo. Lo que hace quien
    esperaba la tarea al terminar (`alTerminar`) también cuenta en el cuadro.
  - `motor/Alfa/Viaje/Senderos.lua`: la búsqueda toma lo que queda, hasta 3 ms (1 en pelea), nunca menos de 1; **cede
    antes de leer un pedazo nuevo** si ya gastó la mitad; las tablas de una búsqueda grande ya no se vacían de un jalón
    (`empezar`: con más de 1 500 nodos se sueltan: vaciar 120 000 lugares al pasar al corredor eran 20-25 ms en un
    cuadro); el conjunto de pueblos enemigos y el corredor, cada uno en su pedazo; la carga de una franja también cuenta.
  - `src/Alfa_Comercio/Precios.lua` (toque fino, `M.Ceder` y `correr`): 3 ms y lo que deje el cuadro; 0,5 mínimo.
  - `src/Alfa_Mundo/Entradas.lua`: 3 ms y lo que deje el cuadro; además se puede cortar a la mitad de un punto con varias
    fronteras (`b.vec`, `b.j`): antes un solo punto pasaba de 8 ms.
  - `motor/Alfa/Viaje/Datos.lua` (la red a pie): 2 ms y lo que deje el cuadro; mira el reloj cada 25 líneas (antes 200).
  - `src/Alfa_Recoleccion/Ruta.lua`: 6 ms y lo que deje el cuadro; 0,5 mínimo (`Ruta.Ordenar` de una vez, como antes).

### H8 · La basura al leer el mapa (Senderos)
- `leer()`: los 4 096 bytes de la fila de un pedazo en un solo texto (`char(unpack(fila, 1, 4096))` con `pcall`; si el
  juego no deja pasar tantos valores, en bloques de 200 como antes) en vez de 21 textos de paso y `concat`, para la capa 0
  y para las zonas; un solo lector (sin funciones nuevas por pedazo); `olvidarMitad` sin tabla nueva.
- Lo que más pesa de un pedazo (sus registros, `p.x`/`p.l`, ~40 KB en las zonas densas) **no es basura de paso**: son
  datos que se quedan mientras el pedazo está abierto (crecer una tabla libera la vieja al momento, sin pasar por el
  recolector). Probé reusar las tablas de los pedazos olvidados: bajaba a 45 KB por pedazo pero subía 1,2 MB la memoria
  viva (tablas de más tamaño) y obligaba a que nadie mirara un pedazo olvidado: lo quité. Queda como idea si se cambia la
  forma de guardar los registros (1.5.8).

## Antes y después (medido)

| Qué | Antes (1.5.6) | Después | Escena |
|---|---|---|---|
| Cargar el mapa a pie al entrar (un cuadro) | 24,2-30,1 ms, 11 061 KB asignados | **6,4-7,4 ms, 2 113-2 147 KB** | `analisis156_rendimiento_entrada_tiempo`, `_tirones`, `prueba_157_navegacion` |
| Lo que se carga (leer+compilar+correr) | el continente: Kalimdor 20-23 ms | la franja más pesada 4-5 ms (22-29 % del continente) | `prueba_157_navegacion` paso 1 |
| Memoria viva del mapa a pie | 4,6 MB (Este) / 5,5 MB (Kalimdor) | **1,05-1,19 MB por franja**; una sesión en una región: 1-2 franjas | `vivos.py` (lupa) |
| Primeros pedazos de la búsqueda tras la carga | 10,3-16,6 ms | 5,7-7,6 ms | `entrada_tiempo` (13,45-13,52 s) |
| Cuadros ≥ 8 ms en los primeros 30 s | 9-11 (≥ 16 ms: 1-2) | **4** (≥ 16: 1, el de `Alfa_Datos` a los 5 s, H2) | `entrada_tiempo` |
| Total de Alfa en los primeros 30 s | 259-277 ms | 189-245 ms | `entrada_tiempo` |
| Pedazo más largo de Senderos (camino largo con corredor) | 24 ms | 11 ms | diag (banco fiel) |
| Entradas / red a pie, el pedazo más largo | 8,4-10 ms / 8,5-11,7 ms | 7,2 ms / 6,0 ms (lo que queda es el recolector) | `entrada_tiempo` |
| Flecha + Rutas + Comercio a la vez, ms por cuadro | 14+ (3 + 8 + 3) | **8,8-9,4 en promedio** (peor 9-10) | `prueba_157_navegacion` paso 5 |
| Basura por pedazo leído (todo Kalimdor / zona densa) | 66,6 / 112,9 KB | 59,5 / 104,2 KB (-11 % / -8 %) | `basura_leer.py`, `prueba_157` paso 6 |
| Caminos de 12 viajes entre pueblos | — | **iguales** con franjas a pedido y con todo cargado | `prueba_157` paso 3, lupa |
| `senderos_revisar --comparar` | Este 400/400, 0,94/1,05; Kalimdor 400/400, 0,94/1,06 | **igual** | |
| perfil.py: mazmorra 60 s / banda 40 | 1 389 / 2 692 KB | **329 / 471 KB** | `tools/perfil.py` |
| perfil.py: ráfagas x100 (todas) / reloj 60 s / mapa 60 s | 6 396 / 239 / 190 KB | 1 892 / 124 / 70 KB | `tools/perfil.py` |
| El perfil cobrado a un OnUpdate vacío | ~1,1 KB por llamada | 0 | `prueba_157` paso 7 |

`analisis156_rendimiento_quieto` (base nueva, H6): con el reloj fiel aparece lo que la escena vieja escondía. Antes, el
minuto «quieto» daba 3,5 ms y 827 KB porque lo que espera un `C_Timer.After(0)` corría una vez por segundo; ahora, mientras
la flecha busca un camino largo hacia la guía (un «lejos» de 120 000 nodos y el corredor), son ~1,2 ms por cuadro y
~5,8 MB por minuto (`reloj Senderos.lua` x388 de 3,5 ms): es lo de verdad, a 3 ms por cuadro. Los minutos sin búsqueda
(tras cerrar el mapa, bolsas, pelea): 123-133 KB/min y ~0,11 ms por cuadro. El mapa de Alfa abierto: 21,6 MB/min de
sus índices (`MisionesColor`, `Peligros`, `Servicios`: equipo de memoria).

Lo que no bajó: los cuadros de 6-8 ms que siguen a la carga de una franja son sobre todo el recolector cobrando los ~2 MB
de la carga (en el juego también); la calma de 0,5 s los reparte. Abrir Rutas sigue con un cuadro de 10-12 ms, pero no es
del repartidor: es el `alTerminar` de `cerrar:revisar` (`Alfa_Rutas/Cerrar.lua`, ~12 ms de una vez: ver «Para el
coordinador»).

## Pruebas
- **Nueva `tools/banco/prueba_157_navegacion.lua`** (banco fiel, en `SOLAS` de `prueba.py`: mide ms). Falla con HEAD
  (`falla_antes.py`: pasos 1, 2, 3, 3b, 4, 5 y 6) y pasa con lo mío:
  1. al entrar en Kalimdor, primero la franja donde estás; cada carga < 4 000 KB; la franja más pesada < 12 ms y ≤ 40 %
     del continente; 2. una búsqueda que llega a otra franja la espera, no la carga en pelea, la carga sola en su cuadro
     (la búsqueda no corre en ese cuadro) y termina; 3. los 12 viajes dan los mismos caminos con franjas a pedido que con
     todo cargado; 3b. 5 caminos largos cuadro a cuadro terminan con puntos y sin buscarse otra vez (el bug de «hecha»);
     4. una franja que no está no da errores (la flecha sigue con la red); 5. flecha + Rutas + Comercio ≤ 10,5 ms por cuadro
     en promedio; 6. basura por pedazo < 108 KB en la zona densa (1.5.6: ~113); 7. el perfil no cobra su basura.
- Corridas con lo mío (todas pasan): `prueba_150_senderos`, `prueba_151_navegacion`, `prueba_152_senderos`,
  `prueba_155_senderos`, `prueba_149_flecha`, `prueba_150_flecha`, `prueba_150_o3b_flecha`, `prueba_154_naves`,
  `prueba_155_viajes`, `prueba_156_calidad`, `prueba_145_opt`, `prueba_148_c_comercio`, `prueba_rutas`,
  `prueba_139_misiones`; `tools/senderos_revisar.py 0 1 --comparar` igual que la 1.5.5.
- `prueba.py` con `ALFA_DIST=dist157-navegacion` (526 s, 8 a la vez): **serie 1.5.0 9/9, LEGAL 0, GLOBALES 0, TRAMPAS 0
  nuevas, IDIOMAS 0, GUIAS 0, PERFIL** (lectura 42 ms; mazmorra 329 KB, banda 518 KB). Fallan, y no son mías:
  `prueba_145_ux` y `prueba_156_ruido` (notas y «Lo nuevo» de la 1.5.7: coordinador; ya fallaban antes de tocar nada),
  `TRAMPA DEL SECRETO src/Alfa_Comercio/Elegir.lua:66` (equipo 8), `docs/MAPA.md` atrasado (integración) y
  `prueba_150_carga_entrada` (abajo).
- **`prueba_150_carga_entrada` (pedido del coordinador), sola, la misma máquina, dos corridas cada una:**

  | Build | entrar | KB asignados | Senderos |
  |---|---|---|---|
  | HEAD (la 1.5.6 entera) | 518-540 ms | 53 789-53 837 | cargar 16-18 ms; 2 búsquedas, 1 hallada, 32 350 nodos, 265-272 ms buscando |
  | árbol de hoy con el `Senderos.lua` y los paquetes de la 1.5.6 | 758-765 ms | 49 058 | cargar 15 ms; 2 búsquedas, 500 ms buscando |
  | árbol de hoy con lo mío | **731-733 ms** | **40 353** | cargar 3 ms; 2 búsquedas, 480-491 ms buscando |

  Lo que sube contra HEAD no son las franjas: es **la caminata de la flecha al primer paso de la guía elegida al entrar**.
  Con las guías de hoy el personaje del banco (en Durotar, `h/orco/3`) arranca en «Completa una misión aquí» en la Sierra
  Espolón (mapa 1442, (1529, 718)): un tramo a pie de 5 527 yd en línea recta y 987 s; en la 1.5.6 era «Acepta una misión
  aquí» en Orgrimmar a 1 575 yd. La búsqueda entera de ese tramo (pasada la entrada: primero con tope de 2 500 nodos,
  «despues», luego la completa y el corredor) cae dentro de los 200 s de «entrar» de la escena (`hastaQuieto`). En el juego
  va a 3 ms por cuadro tras la intro. Con las franjas ninguna carga cae antes de la intro (`entrada_tiempo`: intro de 7,00 a
  12,82 s sin cuadros de 8 ms; la franja carga a los 13,43 s) ni en los primeros 8 s. `prueba_149_viaje` está en `SOLAS`
  de `prueba.py` y sola pasa (franja de Kalimdor 4 ms, tope 60; camino largo 7 ms, tope 15); con 8 a la vez también pasó
  en mi corrida.

## Lo que no se pudo (y por qué)
- Las cargas bajo la pantalla de carga (H2): decisión de no hacerlo (BRIEF). Los cuadros de 15-17 ms del primer minuto
  que quedan son de ahí (`Alfa_Datos` a los 5 s, `Alfa_Viajes` a 1 s).
- Reusar las tablas de los pedazos (H8 de fondo): ver arriba; la basura de una búsqueda larga es sobre todo de sus tablas
  (120 000 nodos) y de los pedazos que lee; soltar las tablas grandes (para no vaciarlas de un jalón) deja algo más de
  basura en búsquedas grandes seguidas (12 viajes en lupa: 58 → 63 MB asignados), a cambio de no tener cuadros de 20 ms.
- Franjas que se traslapan (para que un viaje que cruza una orilla no cargue dos): no; cruzar cuesta otra carga de ~5 ms
  en su propio cuadro, una vez por sesión.

## Para el coordinador
1. **Herramientas que leen Senderos en lupa:** deben ejecutar `motor/Alfa/Viaje/SenderosPartes.lua` y todos los archivos
   de `senderos.archivos_lua(mapa)` (las franjas). Si no, el buscador en modo síncrono falla en voz alta («falta la
   franja…»). `tools/senderos.py` (`Lua`) y `senderos_revisar.py` ya lo hacen; `tools/guias_caminos.py` (equipo 9) ya lee
   las franjas según sus notas. `docs/notas-1.5.7/guias/medir_caminos.py` (análisis) sigue leyendo solo la carpeta de
   siempre.
2. `tools/legal.py` (no es de nadie): para que las franjas nuevas queden en las huellas y en «Créditos y licencias», agregar
   junto a las líneas 64-65 y 186-187 una por franja nueva, por ejemplo
   `("Alfa_Senderos_Kalimdor_2/LICENSE-VMaNGOS.txt", "el mapa a pie de Alfa (Kalimdor, parte 2): los elevadores, de VMaNGOS (GPL-2.0 o posterior)")`
   y `("src/Alfa_Senderos_Kalimdor_2/*.lua", "src/Alfa_Senderos_Kalimdor_2/LICENSE-VMaNGOS.txt", "mapa a pie de Alfa: elevadores desde VMaNGOS (GPL-2.0 o posterior)")`
   (Este _2.._4, Kalimdor _2.._5). Hoy `LEGAL: 0` igual (las licencias de las franjas ya están en las huellas por
   `src/**/LICENSE-*.txt`). Luego `python -I tools/legal.py --huellas` y regenerar `CREDITOS.md`.
3. `docs/MAPA.md` (`tools/mapa.py`): las carpetas `Alfa_Senderos_*_k` y `motor/Alfa/Viaje/SenderosPartes.lua` son nuevas.
4. `src/Alfa_Rutas/Cerrar.lua` (no es mío): el `alTerminar` de `cerrar:revisar` (línea ~206) hace ~12 ms de una vez al
   abrir Rutas (lo que queda de «abrir:rutas» en `_tirones`). Que reparta su repintado o lo deje para el cuadro siguiente.
5. `src/Alfa_Bienvenida/Intro.lua:563` (no es de nadie en el BRIEF): en una cuenta nueva, un OnUpdate de la intro asigna
   7,6 MB de una vez (`perfil.py`, «CUADROS x300»). Vale una mirada en la 1.5.8.
6. Si cambia el terreno de Senderos: `python -I tools/senderos.py empacar` (rehace las franjas y el índice) y después
   `legal.py --huellas`. El índice y las carpetas siempre salen juntos.
7. **`prueba_150_carga_entrada` (733 ms sola, tope 734):** su subida es el primer paso de la guía al entrar (ver
   «Pruebas»): que el equipo 9 confirme que `h/orco/3` debe empezar en la Sierra Espolón para un personaje en Durotar (y
   por qué el viaje es un tramo a pie de 987 s y no un vuelo). Si es correcto, la escena mide ahora una búsqueda larga de
   la flecha que antes no había: subir el tope o medir «entrar» sin la flecha (`nav.navRouting` apagado en la escena) es
   decisión tuya; yo no lo cambié.

## Para revisar en el juego
1. Entra con un personaje en Kalimdor (o los Reinos del Este) y espera a que se vaya la intro: no debe haber saltito a los
   ~13 s. En `/alfa viaje` (o el ratón por la lista de AddOns) deben verse cargadas una o dos «Alfa - Senderos (…, parte k
   de n)», no todas.
2. Pide con la flecha un camino largo que cruce de zona (Encrucijada → Cima del Trueno, Forjaz → Menethil): la flecha debe
   tomar el camino de Senderos (no la línea de la red de antes) y no repetir la búsqueda cada 2 s.
3. Toma un barco o zepelín a otro continente: al llegar, ni un saltito al cargar el mapa a pie de allá.
4. Con Rutas abierta y la flecha buscando, camina un rato: el juego no debe bajar de cuadros.
5. Si alguien desactiva a mano una «Alfa - Senderos (…, parte k)»: la flecha debe seguir guiando (con la red de antes en
   esa franja), sin errores.

## CHANGELOG
- **Español:** El mapa a pie de la flecha ahora se carga por partes: solo la de la región donde andas, y las demás cuando
  un camino las necesita. Se acabó el saltito al entrar al juego y al llegar a otro continente, y usa unos 3-4 MB menos de
  memoria. La flecha ya no vuelve a buscar el mismo camino largo una y otra vez (a veces se quedaba con la ruta de antes),
  y lo que Alfa hace por detrás (rutas, precios, el mapa) comparte un solo tiempo por cuadro: nada se amontona.
- **English:** The arrow's walking map now loads in parts: only the region you're in, and the others when a path needs
  them. No more hitch when you log in or arrive on another continent, and it uses about 3-4 MB less memory. The arrow no
  longer searches the same long path over and over (it sometimes fell back to the old route), and Alfa's background work
  (routes, prices, the map) now shares a single time budget per frame, so nothing piles up.
