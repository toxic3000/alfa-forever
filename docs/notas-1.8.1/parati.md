# 1.8.1, equipo del lanzador: «Para ti» (puntos 10, 11, 12 y 14, y «nada repetido»)

Terminado el 17/12. Todo está en el código y sus pruebas pasan en el banco. Nada está subido, instalado ni en un commit.

## Hechos e interpretaciones, por separado

**Hechos (medidos en el banco, con Toxic: guerrero humano 37 en el Refugio de la Zaga, Tierras Altas de Arathi):**

- Antes, «Misiones para ti» de «Llévame a…» armaba su propio mapa de misiones (`armarMapa`, `CercaMisiones.lua` de HEAD).
  - `falla_antes.py` lo enseña: «armó su propio mapa… (1 veces)».
  - Con «Para ti» habría sido una segunda cuenta de lo mismo.
- Ahora hay una sola cuenta (`M.ParaTi`):
  - Al abrir «Llévame a…» y luego «Para ti»: `MEDIDA CALCULOS 1`.
  - 319 misiones posibles. «Misiones para ti» enseña 8, todas sacadas de esas 319.
- 27 renglones entre los tres filtros calculados:
  - 0 misiones de tu registro;
  - 0 repetidas entre filtros (un mismo destino o un mismo premio sale una sola vez);
  - 7,0 datos por renglón en promedio (zona, niveles, bando, minutos, lo que ganas, peligro y el tipo).
- «Ir» en una misión cambia la guía que sigues de «Mi ruta de antes» a «desbloquear».
  - Deja anotada la de antes para volver (`Personaje().vuelta`).
  - El recuadro queda abierto.
- Cuadros:
  - Con la cuenta ya hecha, el peor es de 5,2 a 6,1 ms.
  - Armar la página (`prueba_172_paginas`) toma 12 ms como mucho.
  - La primera cuenta de la sesión llega a 27–44 ms en un cuadro; está detallado más abajo, en «El cuadro de la primera vez».

**Interpretaciones (lo que creo, sin medirlo en el juego):**

- Con la zona, el nivel, el bando, los minutos, lo que ganas y el peligro en el mismo renglón, ya no hace falta abrir la misión para decidir.
  - Por eso «quiero eso» pasa de 3 clics a 2: la pestaña y «Ir».
- Los minutos en línea recta del renglón 6 en adelante pueden quedarse cortos en zonas con montañas.
  - Las primeras 5 de cada filtro se miden por el camino de verdad (`N.Viaje.Estimar`).

## Cómo y cuándo se calcula la lista

Archivo: `src/Alfa_Rutas/ParaTi.lua` (`M.ParaTi`). El contrato completo está en la cabecera del archivo.

- **Solo si alguien la mira.**
  - `Pt.Pedir()` la piden la pestaña a la vista (`VistaParaTi.lua`) y «Misiones para ti» abierta (`CercaMisiones.lua`).
  - Con la ventana cerrada no se calcula nada; esto lo comprueba P7.
- **En el fondo.**
  - Corre con `M.Tareas` (`parati`). Cede por misión.
  - Nunca cede dentro de un pcall: los pcall (`N.Intentar`) envuelven llamadas sueltas, nunca un `ceder`.
  - En pelea no empieza. Si la estaban mirando, empieza al terminar la pelea (`N.FueraDeCombate`).
- **Qué hace, en orden:**
  1. Toma el índice de Rutas (`I.Pedir`).
  2. Por cada misión que no hiciste ni llevas en tu registro y que no pasa de tu nivel + 4 (`Pt.ROJA`):
     - `D.Faltan` (si la tomas ya o qué le falta, la misma cuenta de «Llegar a X»);
     - quien la da más cerca (o quien da la primera previa);
     - minutos en recta, experiencia y dinero;
     - el premio juzgado con `N.Equipo` y el catálogo de Alfa:
       - «≈» si el juego aún no trae el objeto;
       - una bolsa cuenta si es más grande que tu bolsa más chica;
       - un arma cuenta si es de un tipo que puedes usar y además mejora lo que llevas.
  3. Arma los filtros:
     - «Subir de nivel»: experiencia por minuto, con 2 previas como mucho.
     - «Objetos para ti»: lo que te sirve hasta tu nivel + 3. La cadena sale de `AlfaRuta.CadenaDeObjeto` (equipo DATOS, con `if`).
     - «Cadenas»: las que acaban en un premio, sin pasar de tu nivel + 6 al final (`Pt.FINAL`).
  4. A las 16 mejores de cada filtro les mira el peligro:
     - élite;
     - «De grupo» (dentro de una mazmorra o campo de batalla: así las de la Cuenca de Arathi ya no salen arriba);
     - «nivel alto (+N)».
     Luego se queda con 8 y mide por el camino las 5 primeras.
- **«Mazmorras y oro» no se calcula aquí.** Al pintar se leen dos cosas que ya existen:
  - la mazmorra de tu nivel (`AlfaMazmorras.Recomendada/Lista`);
  - la vuelta de oro que ya piensa «¿Qué quieres hacer?» (`AlfaRuta.Hacer.Oro`).
- **Hasta cuándo vale.** Lo calculado sirve hasta que pasa alguna de estas cosas:
  - subes de nivel;
  - tomas, entregas o quitas una misión;
  - cambias de zona;
  - llegan los datos (`ALFA_DATOS_LISTOS`).

  Mientras se vuelve a calcular se enseña lo de antes. Lo que tomas se quita al leer, no al calcular, así que desaparece al momento (P3).
- **Nada repetido.**
  - Un destino o un premio que ya salió en «Subir de nivel» no vuelve a salir en «Objetos» ni en «Cadenas».
  - Lo que llevas en tu registro está solo en «Mis misiones». La línea de abajo lo dice.

## La página

Archivo: `src/Alfa_Rutas/VistaParaTi.lua` (`N.Modulo` «parati», sección Misiones, entre «Mis misiones» y «Mazmorras»; la entrada está en `SECCIONES` de `motor/Alfa/UI/Options.lua`).

- **Los filtros.** Cuatro píldoras (`K.Segmentos`) con su cuenta, salvo «Mazmorras y oro»: esa se lee al pintar. El filtro elegido se guarda por personaje (`paratiFiltro`).
- **El renglón.**
  - Ícono por tipo.
  - Línea 1: el nombre y, tenue, el tipo (· misión / · cadena de N / · mazmorra / · vuelta de N min).
  - Línea 2 (`M.LineaParaTi`), en este orden:
    - zona;
    - niveles, con el color de tu nivel;
    - bando (Disputada, De la Alianza / De la Horda, Santuario, o nada si es tuya);
    - «a N min»;
    - lo que ganas (XP en acento, oro, o «premio: <objeto en su color>» con «≈ mejora» o «mejora +N %» en éxito);
    - peligro (Élite, De grupo, nivel alto (+N)).
  - «Ir» a la derecha, con su ayuda al pasar el ratón.
- **El armado.** Se arma por partes (`N.Respiro` por renglón nuevo).
- **Cuándo se repinta.** Solo a la vista: 0,3 s después de un cambio (`N.Despues`).
- **Los clics.** `N.Uso` cuenta los filtros (`filtro.*`) y el «Ir» de cada tipo (`ir.*`).
- **Vacíos.** Cada vacío lleva su salida («Ver Mis misiones») o `sinSalida`.

**«Ir» (`Pt.Ir`):**

| Renglón | Qué llama |
|---|---|
| Misión o cadena | `AlfaRuta.Desbloquear(qid)`: el plan «Llegar a X», con recuadro y flecha juntos, que recuerda tu guía para volver al acabar |
| Mazmorra | `AlfaMazmorras.Preparar(key)` |
| Oro | `AlfaRuta.Hacer.Rato(30)` |

## «Misiones para ti» de «Llévame a…»

Archivo: `src/Alfa_Rutas/CercaMisiones.lua`, reescrito.

- Ya no calcula nada. Lee `M.ParaTi.Candidatos()` y se queda con:
  - las que tomas ya;
  - que no son grises ni de tu registro;
  - dentro de `CM.RADIO` (2500 yd);
  - ordenadas por distancia, 8 como mucho.
- Se repinta cuando «Para ti» avisa (`PARATI`).
- Se quitaron `armarMapa`, `CM.ArmarMapa`, `DE_UNA` y `CANDIDATOS`; nadie más los usaba.

## KPI, antes → después

| KPI | Antes | Después | Cómo se midió |
|---|---|---|---|
| Datos por renglón | 1–2 | **7,0** | `MEDIDA DATOS POR RENGLON` (27 renglones) |
| Clics de «quiero eso» a seguirlo | 3 | **2** | la pestaña + «Ir»; P5 prueba que un clic en «Ir» cambia la guía |
| Cuentas al abrir «Para ti» y «Llévame a…» | 2 | **1** | `MEDIDA CALCULOS 1` (en HEAD, «Llévame a…» armaba la suya: `falla_antes`) |
| Misiones repetidas entre Mis misiones y Para ti | — | **0** | `MEDIDA REPETIDAS 0 de 27` |
| Cuadro | ≤ 25 ms | **5–6 ms** con la cuenta hecha; 12 ms al armar la página | `MEDIDA CUADRO PEOR`, `prueba_172_paginas` |

### El cuadro de la primera vez

- La primera cuenta de la sesión llega en el banco a 27–44 ms en un cuadro. Varía de corrida en corrida.
- Con el recolector de basura detenido baja a 14–15 ms.
- Ese cuadro es la carga del catálogo de objetos (`AD.CargarObjetos`, del equipo DATOS: 15–17 ms):
  - ya va sola en su cuadro (`ceder(true)` antes y después);
  - es un paquete que no se puede partir;
  - pasa una vez por sesión, la primera vez que alguien en Alfa necesita el catálogo (la Enciclopedia paga lo mismo).
- Yo quité las tablas de paso que se creaban por cada misión (en `premioDe` e `inicioDe`). Bajó de 44 a 28 ms en una corrida, pero en la siguiente volvió a 44.
- Lo que queda es del paquete y de la recolección que dispara. Si el coordinador quiere bajarlo, se tendría que cargar el catálogo en otro momento (DATOS).

## Pruebas nuevas y resultados (con mi `ALFA_DIST`)

| Prueba | Resultado |
|---|---|
| `tools/banco/prueba_181_parati.lua` | 9 pasos, 0 errores. `falla_antes`: **sí falla con HEAD** (no hay `ParaTi` ni pestaña) |
| `tools/banco/prueba_181_parati_cerca.lua` | 4 pasos, 0 errores. `falla_antes`: **sí falla con HEAD** («armó su propio mapa», «sin Para ti») |
| `prueba_149_rutas.lua` (R20, adaptada) | 13 pasos, 0 errores |
| `prueba_172_paginas.lua` | 0 errores; 32 miradas, el cuadro más largo 12 ms |
| `prueba_botones.lua` con `BANCO_PAGINAS=parati` | 160 probados, 0 con error; 2 «sin efecto» del Mapa ya aceptados; 0 sin nombre, 0 vacíos sin salida, 0 nombres repetidos |
| `prueba_letras.lua` | 0 descentrados, 0 con poco contraste |
| `humo.py` | 45 módulos, 56 páginas, 0 errores |
| `revisar.py` | sin errores (sus 2 avisos son de Comandos.lua y Guardado.lua, de antes) |
| `trampas.py` (y `--secretos`) | 0 |
| `mensajes.py`, `ajustes_vivos.py`, `globales.py`, `legal.py`, `restringidas.py`, `latidos.py` | 0 |
| `textos.py estado` | 0 faltan en los 7 idiomas |

**Qué revisa `prueba_181_parati`, paso por paso:**

- P1: el orden de las pestañas.
- P2: una sola cuenta para las dos vistas.
- P3: nada del registro; un destino o premio en un solo filtro; tomar una misión la quita al momento.
- P4: los datos por renglón, la nota de abajo y que cada renglón tenga su «Ir».
- P5: «Ir» con misión, mazmorra y oro; un clic de verdad; la guía cambia y recuerda la de antes.
- P6: bolsas y «≈».
- P7: nada en pelea; al subir de nivel con la página a la vista se recalcula; con la ventana cerrada, nada.
- P8: el cuadro.
- Al final: el ratón queda para el jugador.

**`prueba_149_rutas` R20 (no es mía, la adapté):**

- La misión 990504 que esperaba la prueba está a ~1880 yd, no a más de 2500.
- La prueba vieja pasaba solo porque 7 misiones de la Feria de la Luna Negra llenaban los 8 lugares. Con la cuenta nueva esas misiones ya no salen.
- Cambios:
  - `CM.RADIO = 1500` mientras dura ese paso (se restablece al final);
  - `ESPERA_FONDO(200)` en vez de `RUN_TIMERS(20)`, porque la cuenta corre en `M.Tareas`, que `RUN_TIMERS` no mueve.
- Cada cambio va comentado en la prueba.

## Fotos

`BANCO_FOTO_ESCALA=2`, guerrero 37 como Toxic. Los nombres de misiones y objetos son inventados.

- Escena: `tools/banco/galeria181_parati.lua`.
- Fotos:
  - `tools/banco/shot-181-parati-nivel.png`
  - `tools/banco/shot-181-parati-objetos.png`
  - `tools/banco/shot-181-parati-cadenas.png`
  - `tools/banco/shot-181-parati-oro.png`

## Cómo se verían Planes e Inicio leyendo «Para ti»

No los toqué (pedido del plan). La idea es que ninguno vuelva a calcular nada.

**Planes, las ideas de un clic (`PaginaPlanes.lua`, `ideas()`):**

- Hoy son plantillas fijas.
- Leyendo «Para ti» serían:
  - una idea por filtro con el primer renglón de `Pt.Lista(filtro)`;
  - el título, la línea de `M.LineaParaTi(fila)` como subtítulo y el clic en `Pt.Ir(fila)`;
  - debajo, «Ver todo en Para ti» (`N.Abrir("parati")`).
- La plantilla «Un plan en blanco» se queda.
- Así Planes queda para tus metas largas y lo de ahora vive en un solo lugar.

**Inicio, «¿Qué quieres hacer?» > «Misiones cerca» (`Rutas/Hacer.lua`, `deCerca`):**

- Hoy recorre `AD.MisionesDeZona` y `D.Estado` por su cuenta para las nuevas («nuevas»).
- Leyendo «Para ti» haría esto:
  - Tomaría `Pt.Candidatos()` con `que == "ya"`, en tu zona y dentro de `CERCA_SEG`. Es la misma selección que hace ya «Misiones para ti».
  - Solo a esas les pediría `I.PasosMision`, para armar la vuelta.
  - La cuenta «N de tu nivel aquí» saldría de esa misma lista.
- Las que llevas en el registro («mias») siguen saliendo de `Cr.RevisarAhora`, porque «Para ti» no las tiene a propósito.
- La franja del lobo (`P.saludo`) no se toca.

## Qué debe mirar Toxic en el juego

1. **Dónde está.** Misiones > «Para ti», entre «Mis misiones» y «Mazmorras». Los cuatro filtros: Subir de nivel, Objetos para ti, Cadenas, Mazmorras y oro.
2. **Los renglones.** Que cada uno traiga zona, niveles en color, bando, «a N min», lo que ganas y el peligro, y que nada se corte.
3. **Las mejoras.** Con tu equipo puesto, que los premios digan «mejora +N %» (en el banco no hay equipo y sale «≈ mejora»). Que una bolsa solo salga si es más grande que tu bolsa más chica.
4. **«Ir» en una misión.**
   - El recuadro y la flecha cambian juntos al plan.
   - Al terminarlo, vuelves a la guía que llevabas.
5. **«Ir» en Mazmorras y oro.** En la mazmorra arma «Prepárame»; en el oro, la vuelta de 30 min.
6. **Que nada se repita.**
   - Al tomar una misión, desaparece de «Para ti» al momento y aparece solo en «Mis misiones».
   - Ningún destino sale en dos filtros.
7. **«Llévame a…» > «Misiones para ti».** Que enseñe lo mismo que «Para ti» cerca de ti y que abrirlo no se sienta más lento.
8. **Sin tirones.**
   - Abrir «Para ti» la primera vez de la sesión puede tardar un par de segundos en llenarse. Debe hacerlo sin congelar el juego; el único tirón posible es la carga del catálogo de objetos, una sola vez.
   - En pelea no calcula nada.

## Lo que no se hizo

- «Mazmorras y oro» no lleva cuenta en su píldora: se lee al pintar, no se calcula.
- Planes e Inicio no se cambiaron. Arriba está cómo se verían, para decidirlo con Toxic.
- «Un arma solo si es de un tipo que puedes usar» lo interpreté como «que puedas usar Y que te mejore». Un arma usable que no mejora lo tuyo no sale en «Objetos para ti».
- El cuadro de la primera vez (la carga del catálogo de objetos) es de DATOS y no lo bajé de 25 ms en el banco.

## Para el coordinador

**Archivos compartidos que toqué:**

- `motor/Alfa/UI/Options.lua`: solo la línea de `SECCIONES` de «aventura» (`"parati"` entre `"rutas"` y `"mazmorras"`).
- `src/Alfa_Rutas/Alfa_Rutas.toc`: dos líneas al final, `ParaTi.lua` y `VistaParaTi.lua`, después de `Fiesta.lua` (CRLF).
- `src/Alfa_Rutas/Textos.lua`: una sección al final, «-- 1.8.1 (Para ti, el lanzador…)», con unas 46 líneas `M.EN[...]`.
- `tools/banco/prueba_149_rutas.lua`: el paso R20 (lo explicado arriba).

**Archivos nuevos:**

- `src/Alfa_Rutas/ParaTi.lua`
- `src/Alfa_Rutas/VistaParaTi.lua`
- `textos/<7 idiomas>/Alfa_1.8.1-parati.json`
- `tools/banco/prueba_181_parati.lua`
- `tools/banco/prueba_181_parati_cerca.lua`
- `tools/banco/galeria181_parati.lua`
- `src/Alfa_Rutas/CercaMisiones.lua` no es nuevo: está reescrito.

**Lo que hay que correr y yo no corrí (reescriben archivos compartidos):**

- `.venv/Scripts/python -I tools/textos.py generar`: los JSON nuevos y el inglés.
- `python -I tools/mapa.py`: `docs/MAPA.md` con `ParaTi.lua` y `VistaParaTi.lua`.
- `python -I tools/regresion.py --aceptar`, si la barra de pestañas de Misiones (ahora con «Para ti») cambia alguna imagen de referencia.
- `botones` aceptar: no hace falta, porque nada nuevo falló.
- `indice_ajustes.py` y `fabrica.py`: no hacen falta, porque no agregué ajustes. El filtro elegido es dato del personaje.
