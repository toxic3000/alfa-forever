# 1.5.0 — oleada 2: las guías de subir de nivel propias (1-60, cada raza)

## Qué hay

| Archivo | Qué hace |
|---|---|
| `tools/guias.py` | El generador: `python -I tools/guias.py` (genera), `--revisar` (revisa lo generado sin generar; está en `prueba.py` como línea `GUIAS`), `--solo=humano,orco` (solo planea e informa). Determinista (misma entrada, misma salida: huella en `tools/guias_resumen.json`). |
| `src/Alfa_Guias/` | El catálogo, **siempre cargado** (6,2 KB, 60 filas; tope 8 KB que revisa `--revisar`): `G.Catalogo(1, {...})`. `## Dependencies: Alfa_Rutas`. |
| `src/Alfa_Guias_<Alianza|Horda>_<1|2|3>/` | Los pasos, **a pedido** (`## LoadOnDemand: 1`, `## X-Alfa-Guias: 1`): tramo 1 = guías que empiezan bajo el 20, 2 = 20-39, 3 = 40-60. Cada uno con `LEEME.md` y las licencias de VMaNGOS y CMaNGOS. `Pasos<n>.lua` (≤ 60 KB por archivo). |
| `tools/banco/prueba_150_jugador.lua` | La puerta de la 1.5.0: un jugador sintético por raza del 1 al 60 con `AlfaGuia` de verdad. `BANCO_RAZAS=Human,Orc` para solo unas. ~55 s las 10. |
| `tools/guias_resumen.json` | Lo que dijo el planificador por raza y el tamaño de cada paquete. |

Ganchos en archivos de otros (pequeños): `tools/legal.py` (`GUIAS`: avisos en el build y huellas; correr
`python -I tools/legal.py --huellas` cada vez que se regeneran), `tools/prueba.py` (línea `GUIAS` y la escena en
`LARGAS`), `tools/empaquetar.py` (el zip no se arma sin los 7 paquetes y sus avisos), `src/Alfa_Rutas/MotorPasos.lua`
(un `ir` con `@pnj` dice «Habla con <nombre>», para aprender el vuelo; `["Habla con %s"]` en `Textos.lua`, ya
traducido en los 7 idiomas por la Enciclopedia). `build.py` e `instalar.py` no necesitaron cambio: copian todas las
carpetas de `src/` y de `dist/`. `docs/MAPA.md` regenerado (`tools/mapa.py`).

## Cómo ordena la ruta el generador (propio; nada de las guías de Polestar ni de otro addon o web)

Un planificador que juega la ruta: empieza donde el juego pone a cada raza (`playercreateinfo`), nivel 1.

1. **Qué misiones entran** (`Plan._armar`): de tu facción (máscara de raza, o el lado de quien la da y la recibe,
   `pnj_info` campo 8); fuera las de clase (van aparte), de grupo/élite/mazmorra/banda/JcJ (`Type`, `SuggestedPlayers`),
   repetibles, con tiempo, de oficio, de fiesta; quien la da con lugar en un continente; los PNJ que pide matar,
   normales (rango 0); los objetos con fuente (PNJ normal ≥ 5 %, cofre u objeto del mundo, o vendedor de tu lado; un
   objeto que da otra misión de la cadena no necesita lugar). Las que empieza un objeto (`con_objeto`) entran con el
   lugar de quien lo suelta (`A<q>` sin `@`). Las de suceso usan el `areatrigger` de las bases (`H<q>=c,x,y,r`); las
   escoltas o charlas, el lugar de quien las da.
2. **Cuándo se puede tomar** (como el motor): todas las «antes» entregadas, una de cada grupo «una de», la «activa
   antes» en el registro, nivel mínimo alcanzado, nivel a lo más 2 arriba del tuyo (1 antes del 10) y no gris
   (experiencia ≥ 80 %). Grupos excluyentes: tomada una, fuera las otras. Registro de 18 (dos de holgura).
3. **El vecino más cercano en tiempo**: de lo que llevas (entregar pesa 0,7, hacer 1) y lo que puedes tomar a ≤ 4 min
   de viaje, lo más cerca primero. Al llegar a un punto se hace todo lo de ahí (entregas y tomas a 30 yd, objetivos a
   150 yd). Lo que llevas de otro continente se entrega al ir allá (no se cruza por una entrega).
4. **El siguiente pueblo** cuando no queda nada a mano: el grupo de misiones disponibles con más experiencia por
   tiempo (lo del pueblo + la mitad de lo de 1500 yd alrededor + la mitad de lo que llevas y se hace por ahí, entre el
   viaje y el trabajo), en el continente que toca por tramo (segunda vuelta, abajo). Con posada y ≥ 4 misiones, «hazla tu
   hogar» (`P1@posadero`).
5. **Viajes**: a pie (7 yd/s; 11,2 desde el 40), grifo por los vuelos aprendidos (`V<nodo>` cuando ahorra ≥ 20 %; al
   pasar a 300 yd de un maestro de vuelo de tu lado, `I=…@pnj` «Habla con…»), barco o zepelín de tu lado al cambiar de
   continente (`B<transporte>=muelle`), piedra (`P0`) si te regresa al pueblo a donde vas y pasó 1 h de juego. Los
   tramos finos los arma la flecha (`N.Viaje`).
6. **Experiencia**: la de la misión (`RewXP` de las bases) con el castigo clásico por diferencia de nivel, más lo que
   matas para sus objetivos (lo que pide y, para soltar un objeto, `n / %`, tope 5n); todo al 90 % (margen). Sin
   misiones para tu nivel: `S<n>` («Llega a nivel N», cazar).
7. **Las de clase**: opcionales (`k<máscara>?`) y solo las que empiezan donde pasa la ruta, a su nivel, y se hacen y
   entregan a 400 yd. `T0?` (entrenar, opcional) en los niveles pares cerca de 3+ instructores.
8. **Texto**: una línea por lugar (entregas y tomas del mismo PNJ juntas, objetivos a 150 yd juntos), `Z<uiMapID>
   <nivel>` al cambiar de zona (la zona la vota cada PNJ con misiones cercano por el `ZoneOrSort` de sus misiones; la
   tabla AreaTable → uiMapID es del cliente), `r<máscara>` en las de raza. Guías de ~10 niveles (corte en el primer
   cambio de zona tras el 10, 20, 30, 40, 50). Dos razas con la cadena idéntica se unen (hoy ninguna lo es del todo).

## Resultados

Ver «Segunda vuelta» al final (la tabla de ahora).

## Lo que falta para lo propio de Forever

- **Skyborne:** no está en las bases. Su zona de inicio (mapa 2521) es de Forever y su número de raza tampoco lo
  conocen las bases. Hoy su ruta (`a/celeste/*`, `h/celeste/*`, `razas = "Skyborne"`) empieza en Villadorada (Alianza)
  y en Poblado Pezuña de Sangre (Horda) y usa las misiones sin máscara o con la de **toda su facción** (segunda vuelta:
  el motor, `Disponible.lua` y `AD.Elegible` dan esas por buenas para una raza que no es de las 8 clásicas). Falta: (1) que Alfa aprenda su zona de inicio (`src/Alfa_Nucleo/Aprende.lua` → `tools/aprende.py`
  → `fuentes/datos/aprendido.json` → `datos.py`); (2) sumar su mapa a `CONTINENTES` y su punto de inicio a `SKYBORNE`
  en `guias.py`; (3) saber su número de raza (`UnitRace` 3.º valor) para las máscaras.
- **Misiones de Forever (id ≥ 30000, PNJ ≥ 200000):** no están en las bases. Lo aprendido entra solo (datos.py lo suma
  a `alfa_datos.json` y el planificador lo usa); `--revisar` no se queja de una misión ≥ 30000 sin datos. Hoy no hay
  `aprendido.json`, así que no hay ninguna.
- Lo que no se puede generar sin Forever: el puerto de Ventormenta y otros cambios de Forever a pueblos y vuelos.

## Lo que hay que revisar en el juego

1. Un personaje nuevo de cada raza: «Subir de nivel» (Asistente y Biblioteca) ofrece la guía 1 de su raza; al
   abrirla se carga `Alfa_Guias_<Facción>_1` (fuera de combate) y el rastreador enseña el paso.
2. Los nombres (misiones, PNJ, maestro de vuelo en «Habla con…») los da el juego: revisar que salgan y no «la misión N».
3. Un paso `A<q>` sin `@` (la empieza un objeto que suelta un PNJ): la flecha va a quien lo suelta.
4. Las escoltas y charlas (`H<q>=…` en el lugar de quien la da): se cumplen por el registro.
5. Las zonas de las secciones (`Z<uiMapID>`) y el título de cada guía («Bosque de Elwynn · 1-10»).
6. Los barcos y zepelines (`B`) y los grifos (`V`): que la flecha (N.Viaje) lleve al muelle o al maestro de vuelo.
7. Empezar una guía a la mitad (un personaje que ya subió solo, o un Skyborne al salir de su zona): los pasos cuyas
   previas no hizo quedan «pendientes» (no se esconden); el jugador puede omitirlos. Mejora para otra versión: que la
   guía salte lo que pide previas que ya no se pueden hacer.

## Para el coordinador

- **Previas:** ya como el servidor (segunda vuelta, abajo).
- `Alfa_Guias` **no está en `MODULOS` de `prueba.py`** (el banco no lo carga en las otras escenas, como antes; la
  escena nueva lo carga con `LoadAddOn`). En el juego sí se carga al entrar. Si se agrega a `MODULOS`, revisar las
  escenas que cuentan guías o sugerencias (137e, galerías).
- Al regenerar: `python -I tools/guias.py`, `python -I tools/legal.py --huellas`, `python -I tools/mapa.py`, build.
- `tools/sin_polestar.py --contar`: nada sube (los paquetes solo llaman `AlfaGuia`).

## Pruebas

- `prueba_150_jugador.lua`: falla con HEAD (`tools/falla_antes.py`: «no hay AlfaGuia»); pasa con las 10 rutas.
  También revisa que `AlfaGuia.Sugerencias` dé la guía de tu raza y nivel (humano 1, orco 25, Skyborne de la Horda 10).
- `guias.py --revisar`: 0 problemas (previas, nivel mínimo con la misma cuenta de experiencia, máscaras de raza y clase,
  registro ≤ 20, catálogo ↔ paquetes, tamaños, avisos, `.toc` a pedido).
- Con `ALFA_DIST=dist15-guias2`: `prueba_150_motor_guias`, `prueba_150_planes`, `prueba_150_rutas_datos` verdes;
  `revisar.py` sin errores; `humo.py` 0 errores; `legal.py` solo «CREDITOS.md» (de otro paquete); `textos.py estado`:
  0 con problemas (2 que faltan, de otros paquetes).

## Segunda vuelta (pedido del coordinador: previas como el servidor y menos cruces)

### 1. Las previas como el servidor (`tools/datos.py`, `previas()`)
Como `SatisfyQuestPreviousQuest` de mangos: las previas de una misión son su `PrevQuestId` y cada misión cuyo
`NextQuestId` apunta a ella; **basta una** entregada, salvo las de un `ExclusiveGroup < 0`, que piden **todo su grupo**.
`PrevQuestId < 0` / `NextQuestId < 0` = la otra en tu diario (`activa_antes`, como antes). Sin cambio de formato (el
`ESQUEMA` sigue en 4): una sola previa posible → `antes`; varias → un grupo `antes_una`; solo un grupo de «todas» →
`antes` con el grupo; la mezcla (una de éstas **o** todo ese grupo, 3 misiones en la base) se guarda como «una de» las
sueltas (más estricta que el servidor, nunca más suelta). El motor (`MotorPasos.FaltaParaTomar`), `AD.Elegible` y
`Disponible.lua` ya leían `antes` (todas) + `antesUna` (una de cada grupo): no cambiaron para esto. Casos nuevos en
`tools/prueba_datos.py` (53 casos, 0 fallas): dos que apuntan sin grupo → basta una; grupo < 0 → todas; `PrevQuestId` + una
que apunta → basta una; una sola que apunta → obligatoria; `PrevQuestId < 0` → en el diario; `PrevQuestId` en un grupo
< 0 → el grupo entero. `datos.py` regenerado (`src/Alfa_Datos`, `fuentes/datos/alfa_datos.json`).

**Lo que de verdad volvió:** en la base, solo 48 misiones tienen más de una previa posible (la mayoría encadena con
`PrevQuestId`): la regla nueva devolvió ~20 de las 130 de la Alianza que quedaban fuera. Las otras ~110 quedaban fuera
porque **su previa misma** no entra (de grupo/élite, objeto sin fuente, PNJ de otro lado). Para esas, dos reglas
nuevas del generador: (a) una de «grupo» (`Type 1`) entra si todo lo que pide es de PNJ normales; (b) un objeto que no
sale de ningún lado en las bases (lo crea un hechizo o un guion: usar algo donde dice la misión) ya no tumba la misión:
va un `H<q>?` opcional sin flecha justo tras aceptarla. Con eso el humano pasa de 783 a 832 misiones.

**Skyborne y las máscaras:** `MotorPasos` (`P.RazaParaTi`), `AD.Elegible` y `Disponible.cerrada` dan por buena para una
raza > 8 (no clásica) una máscara que trae **a toda su facción** (77 Alianza, 178 Horda, 255 todas). Así Skyborne
toma las de toda la Alianza o la Horda (de 736 a 829 misiones en la Alianza). **Revisar en el juego** que Forever se las
dé de verdad. Si no, quitar esa regla y regenerar.

### 2. Menos cruces: el continente por tramo de nivel (`Jugador.pueblo`)
Encima del vecino más cercano, primero se elige el **continente**: te quedas en el tuyo mientras tenga qué hacer.
Cambias cuando ya pasaron `BANDA` (12) niveles desde el último cruce y lo de allá vale `CRUCE_VALE` (1,5) veces lo de aquí (la
experiencia de todo lo disponible en cada continente). Si aquí se acabó antes de tiempo: primero lo de aquí un nivel
más arriba (hasta +4) y lo que quedó atrás (hasta el 40 % de su experiencia), luego cazar hasta `CAZAR_ANTES` (2) niveles,
y solo cruzas antes si allá hay `VALE_CRUZAR` (1,5) niveles de experiencia esperándote. Dentro del continente, el pueblo
como antes. Desde el 20, misiones hasta 3 niveles arriba y hasta el 60 % de experiencia (antes 2 y 80 %).

**Topes nuevos (una regresión falla):** `prueba_150_jugador` falla con más de 14 cruces o más de 35 % de cazar por ruta.
`guias.py --revisar` falla con más de 14 barcos por ruta o más de 40 % de cazar con la cuenta del planificador (al
90 %). Una prueba nueva en la escena: un Skyborne de la Alianza entra en las de toda la Alianza y no en las de la Horda
ni en las de solo humanos (falla con el motor de antes: no hay `P.RazaParaTi`).

### La tabla de ahora (prueba_150_jugador, 29/11/2026)
0 atorados, 0 bajo su nivel, 0 sin previas, 0 sin lugar y 0 fuera de ventana en las 10. Antes: 31-39 % cazando y 40-51 cruces.

| Raza | Pasos | Misiones | Cazar | Cruces | A pie | Grifo | Vuelos | Piedras |
|---|---|---|---|---|---|---|---|---|
| Humano | 1749 | 832 | 30 % | 11 | 1022 km | 768 km | 143 | 7 |
| Enano / Gnomo | 1686 | 828 | 31 % | 12 | 1014 km | 639 km | 116 | 5 |
| Elfo de la noche | 1723 | 818 | 30 % | 13 | 1034 km | 766 km | 140 | 3 |
| Orco / Trol | 1593 | 731 | 24 % | 8 | 979 km | 507 km | 113 | 7 |
| Tauren | 1564 | 730 | 24 % | 8 | 988 km | 494 km | 106 | 4 |
| No-muerto | 1528 | 700 | 29 % | 8 | 908 km | 500 km | 108 | 3 |
| Skyborne (Alianza) | 1743 | 829 | 30 % | 11 | 1023 km | 767 km | 142 | 6 |
| Skyborne (Horda) | 1590 | 725 | 24 % | 8 | 990 km | 510 km | 114 | 6 |

Paquetes de pasos: Alianza 1/2/3 = 24,5 / 54,8 / 56,4 KB; Horda 1/2/3 = 24,0 / 38,4 / 62,7 KB (en dos archivos, ≤ 60 KB
cada uno); catálogo 6,2 KB. La Alianza cruza más que la Horda porque su contenido de 20-50 va repartido en los dos
continentes; bajar de 11 cruces sube la caza (con `CAZAR_ANTES` 3 baja a 4-10 cruces pero sube 3-5 puntos de caza).

Archivos tocados en esta vuelta: `tools/datos.py`, `tools/prueba_datos.py`, `src/Alfa_Datos/*` (regenerado),
`src/Alfa_Rutas/MotorPasos.lua` (`P.RazaParaTi`), `src/Alfa_Rutas/Disponible.lua` (`cerrada`, CRLF),
`src/Alfa_Nucleo/DatosPropios.lua` (`AD.Elegible`, `jugadorDelJuego` con la facción), `tools/guias.py`,
`tools/banco/prueba_150_jugador.lua`, los paquetes `src/Alfa_Guias*`, `tools/huellas.json`, `docs/MAPA.md`.
