# 1.7.0 · Frente M: mazmorras y botín (M2 a M5, M7 a M10, C6 a C9)

Equipo mazmorras, 10/12/2026. Armado en `dist170-mazmorras`. Sin commit, sin instalar y sin publicar.
Todo se probó en el banco (el juego simulado). **Nada se ha visto todavía en el juego**: ver «Lo que Toxic prueba».

## Qué cambió, con su medida

| Punto | Antes | Ahora | Prueba (todas fallan con HEAD) |
|---|---|---|---|
| M2 Zoom del plano | Hasta ×4 | **×8**, doble clic acerca donde está el ratón, «Ver todo»; **0 nombres encimados** en 26 planos y 236 vistas | `prueba_170_plano` |
| M3 Ficha del jefe | 1 657 objetos a la vista (los primeros de cada jefe) | **3 258**: todo, con desplazamiento, cantidad, oro, valor, «ya lo tienes», «te sirve» y 3 filtros | `prueba_170_ficha_jefe` |
| M4 Enemigos en el plano | 0 | **2 808 grupos en 26 de 26 planos**, con interruptor; clic = lo que sueltan | `prueba_170_plano` |
| M5 Jefes con lugar | 200 de 226 | **221 de 226**; los que se aprenden dicen «aprox.» | `prueba_170_plano_forever` |
| M7 «Mi blanco» | 253 criaturas con botín completo | **4 611**; botón, tecla y `/alfa botin` | `prueba_170_ficha_criatura` |
| M8 Cuadro de la criatura | 1 objeto, y solo si ya habías abierto la Enciclopedia | Hasta **3 objetos en 2 líneas** y lo que deja matarla | `prueba_170_cuadro_criatura` |
| M9 Dónde conseguirlo | Elegía entre 15 criaturas | Entre **todas** (hasta 100), contando lo que tardan en volver | `prueba_170_rutas_botin` |
| M10 Código que nunca corre | Ver abajo | **435 líneas menos** (no las 1 500 del plan) | Las viejas de mazmorras, en verde |

## Cómo quedó cada cosa

- **Nombres del plano.** Si un nombre no cabe en ninguno de sus 8 lugares, se esconde y queda el número. Pasa en 125 de
  390 con el plano entero, en 3 a ×4 y en 0 a ×8. La lista de abajo siempre los dice todos.
- **Jefes invocados (M5).** 21 salen de los guiones de las bases libres (`JefesInvocados.lua`, lo escribe `tools/botin.py`).
  Su globo dice «No está desde el principio: aparece aquí durante la visita». Siguen sin lugar 5: blackrock-depths 10096,
  scholomance 1853, stratholme 10808 y 10439, molten-core 11502. Se aprenden al pelear.
- **Mazmorras de Forever sin plano.** La ventana lo dice claro y cuenta cuántos lugares ya aprendió.
- **«Mi blanco» (M7).** Abre la página de la criatura en la Enciclopedia, no una ventana nueva. En combate espera a que
  acabe. Con un GUID secreto no hace nada. La tecla viene sin asignar («Lo que suelta mi blanco»). Si la Enciclopedia es
  muy angosta, el botón se esconde y quedan la tecla y el comando.
- **Oro por muerte.** Monedas + cada objeto por su % y su valor (`AlfaComercio.Valor`, la única cuenta). Lo nuevo es
  `AlfaDatos.PorMuerte(npc)`. Si el juego aún no conoce un objeto, la cuenta queda corta y se rehace al llegar el dato.
- **C6** (de dónde sale un objeto sin abrir la Enciclopedia) **ya estaba resuelto desde la 1.5.6**. No cambié nada: ahora
  la prueba del cuadro lo vigila. **C7** se arregló con M8, **C8** con M3 y **C9** con M10.
- **M6 (las paredes)** sigue aparcado en `aparcado/1.5.9`. No traje nada de ahí.

## M9, la revisión

**Objetos de misión:** 144 objetos desde 4 pueblos son 576 casos, y cambian **27**. Los revisé todos y son de 7 objetos,
**todos del Valle de Alterac**. O sea que **en las misiones normales no cambió ningún destino**: ya tenían todas sus
criaturas. Por eso no hay 20 objetos de misión que revisar; completé la lista con objetos de oficio y de botín, que es
donde sí cambia (227 de 936 casos: 154 más cerca, 17 más lejos y **0 más tardados**).

| Objeto | Desde | Antes | Ahora | Veredicto |
|---|---|---|---|---|
| 17306 Sangre de soldado Pico Tormenta | Los 4 pueblos | Nadie, o la capitana Balinda | Troggs Ferrohondo, 100 % | Bien: un enemigo normal, no un jefe |
| 17327 Carne de teniente Pico Tormenta | Los 4 | Nadie, o un guardia (16 %) | Troggs Ferrohondo, 100 % | Bien |
| 17328 Carne de comandante Pico Tormenta | Los 4 | Nadie, o un montaraz (20 %) | Chamán Ferrohondo, 100 % | Bien |
| 17423 Cristal de tormenta | Forjaz | Capitán Galvangar (jefe) | Cabo Teeka (afuera del valle) | Dudoso: es un PNJ de la Horda que está solo |
| 17423 Cristal de tormenta | El Cruce, Orgrimmar | Nadie | Chamán Ferrohondo, 80 % | Bien |
| 17502 Medalla de soldado Lobo Gélido | Villadorada, Forjaz | Arquero (31 %) | Cabo Teeka, 100 % | Dudoso, igual |
| 17502 Medalla de soldado Lobo Gélido | El Cruce, Orgrimmar | Nadie | Troggs Ferrohondo, 100 % | Bien |
| 17503 Medalla de teniente Lobo Gélido | Villadorada, Forjaz | Un jefe de ala | Cabo Teeka, 100 % | Dudoso, igual |
| 17503 Medalla de teniente Lobo Gélido | El Cruce, Orgrimmar | Nadie | Chamán Ferrohondo, 100 % | Bien |
| 17504 Medalla de comandante Lobo Gélido | Los 4 | Nadie, o una criatura al 6,7 % | Supervisor Barbablanca, 100 % | Bien |
| 770 Diente de crocolisco | Forjaz | 1 265 yd, 55 % | 1 188 yd, 41 % | Bien |
| 774 Malaquita | Orgrimmar | Otro continente, 45 % | 538 yd, 1,6 % | Aceptable: el % es bajo, pero el viaje costaba más |
| 818 Ojo de tigre | El Cruce | Veta a 326 yd, 1 % | Tiburón a 1 809 yd, 1,9 % | Aceptable: más lejos y cae el doble |
| 878 Hilera del tamaño de un puño | El Cruce | 2 370 yd, 15 % | 1 860 yd, 11,5 % | Bien |
| 1074 Punta de pata de araña | Forjaz | 3 384 yd, 28 % | 1 640 yd, 14 % | Bien solo a nivel 45+ (la medida no mira tu nivel; el juego sí) |
| 1464 Garra de águila | Villadorada | 3 227 yd, 40 %, nivel 46 | 2 184 yd, 10 %, nivel 18 | Bien |
| 1475 Saco de veneno pequeño | Forjaz | 2 750 yd, 8 % | 1 823 yd, 6 % | Bien |
| 1520 Sudor de trol | Villadorada | 4 082 yd, 32 %, nivel 46 | 3 152 yd, 30 %, nivel 39 | Bien |
| 3010 Arena fina | Forjaz | 6 657 yd, 46 % | 5 644 yd, 14 % | Aceptable |
| 3169 Diente de oso astillado | Villadorada | 3 551 yd, 28 % | **267 yd**, 15 % | Bien |
| 3170 Diente de oso grande | Villadorada | 3 551 yd, 27 % | **267 yd**, 15 % | Bien |
| 3299 Canino roto | Orgrimmar | 3 028 yd, 64 % | 604 yd, 10 % | Bien |
| 3301 Canino afilado | Villadorada | 1 223 yd, 30 % | 660 yd, 21 % | Bien |

(Los nombres son traducción mía del inglés de las bases: en el juego salen los suyos.)

**Dos errores que salieron al revisar, ya arreglados:**

1. **Mandaba a raros solitarios.** 109 de 584 rutas iban a una criatura de uno o dos lugares habiendo otras con muchos.
   `AlfaDatos.MejorFuente` no contaba lo que tardan en volver. Ahora son **8 de 576**.
2. **Mandaba a cazar pociones.** Con todas las criaturas a la vista, Maneras proponía 295 peleas (2 h 19 min) para 10
   pociones que otro jugador fabrica. Lo fabricado que cae menos del 5 % vuelve a ir a la subasta. Lo atrapó
   `prueba_159b_planes`.

## M10, lo que se quitó y lo que se quedó

Forever no trae ni un plano de mazmorra, ni sus pasos entre pisos, ni sus entradas. Se fue lo que solo vivía de eso:
`SalasManada.lua` entero (267 líneas, la letra `s` de la Red y el ajuste `mazmorras.salasManada`), la revisión de «el juego
no trae jefes», la entrada por el mapa del juego y los pasos entre pisos (168 líneas de `Brujula.lua`).

**No llegué a las 1 500 líneas del plan, a propósito.** `Bj.DelJuego` y la rama de pines del juego se quedan: las leen
`Aprender.lua` y `Vuelta.lua`, y siete pruebas viejas las usan para probar cosas que sí viven. Quitarlas pide rehacer esas
pruebas sobre el plano de Alfa.

De paso, algo que nunca funcionaba en Forever ya funciona: la sala donde peleas con un jefe se aprende en el plano de Alfa.

## Pruebas

- **Nuevas:** las 6 del frente, 41 pasos, 0 errores.
- **Viejas:** 66 escenas de mazmorras, Enciclopedia, mapa, datos, planes y rutas, 0 errores al final. `prueba_letras` y
  `prueba_botones` con las páginas `enciclopedia` y `mazmorras`, 0 errores.
- **Adaptadas:** `prueba_145_mapa` (8 pasos retirados con su código), `prueba_146_mapa_botin` (las filas ahora se
  desplazan) y `prueba_157_plano` (Sneed ya tiene lugar).

## Lo que Toxic prueba en el juego (M1)

1. **Las Minas de la Muerte, con la M.** El plano sale con sus jefes, la entrada y los puntos rojos. Con la rueda acerca
   donde está el ratón; doble clic también; «Ver todo» regresa.
2. **¿Los puntos rojos quedan donde están los enemigos?** Es lo más importante: si el primer grupo después de la entrada
   no coincide, dime cuál.
3. **Tu lugar.** Camina un poco y mira si sale tu flecha o «Vas por aquí (aprox.)». Las dos sirven: es lo que falta
   saber del juego.
4. **Clic en VanCleef.** Desplaza la lista y prueba «Para mí» y «De misión». Los nombres pueden tardar un segundo.
5. **Un jabalí cualquiera.** Ratón encima: la primera vez quizá no diga nada; al segundo siguiente, lo que suelta y lo
   que deja. Luego `/alfa botin`: su página completa. Otra vez: se cierra.
6. **`/alfa botin` en plena pelea.** No debe abrir nada hasta que termine.
7. **Una mazmorra de Forever** (el Salón de los Señores Feudales). Antes de pelear dice que no tiene plano; después de un
   jefe, que ya aprendió su lugar.
8. Al final, `/alfa errores`.

## Para el coordinador y otros equipos

- **Grupos, una línea:** quitar de `src/Alfa_Manada/LoQueCompartes.lua` (línea 49) la fila `mazmorras.salasManada`. Ese ajuste
  ya no existe; la fila no sale, pero queda huérfana.
- **Ajuste nuevo:** `mazmorras.planoEnemigos` (de fábrica, sí). Falta `fabrica.py --aceptar`.
- **Al cerrar:** `textos.py fuente` y `generar`, `mapa.py` (aún nombra `SalasManada.lua`), `llegadas.py` y `regresion.py`.
- **`docs/RED.md`:** corrí `red.py` y lo reescribió. Quedó con las letras de grupos y con la `s` libre.
- **`llegadas.py`:** lo arranqué por error entre los guardianes y lo paré. `Llegadas.lua` no cambió.
- **Conseguir y DeDonde:** aprovechan M9 si el botín ya está cargado. Para asegurarlo, pueden llamar
  `AlfaDatos.CargarBotin()` fuera de combate, como hace Maneras.
- **Archivos fuera de mi lista que toqué:** `src/Alfa_Nucleo/DatosBotin.lua`, `tools/botones.json` (una línea),
  `tools/huellas.json` (dos huellas) y las tres pruebas viejas de arriba.

## Capturas

En `docs/notas-1.7.0/capturas-mazmorras/`: `plano-enemigos.png`, `mapa-con-ficha.png`, `ficha-vancleef.png`,
`plano-forever.png` y `ficha-criatura.png`. Son del banco: los íconos salen como rombos y algunos nombres como «Pieza 769».
