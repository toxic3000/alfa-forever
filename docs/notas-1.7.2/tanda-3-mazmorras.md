# 1.7.2, tanda 3, equipo mazmorras: puntos 33, 34 y 35

## 33. Los nombres del plano de mazmorra caben todos

**Cómo se cuentan.** Las 59 vistas de los planos (mazmorra × parte o piso) × 10 idiomas × 6 acercamientos, con los nombres
de verdad de cada idioma (solo para medir, no están en el proyecto). Son 3 900 nombres por acercamiento. Un nombre «no cabe»
si no se ve entero: escondido, cortado, encimado o fuera del recuadro. El plan decía 125; en español a ×1 se midieron **124**,
y en los 10 idiomas juntos eran **1 050**.

| acercamiento | escondidos antes (10 idiomas) | ahora | con línea guía ahora |
|---|---|---|---|
| ×1 | **1 050** (español 124) | **0** | 1 503 |
| ×1,25 | 522 | **0** | |
| ×1,56 | 218 | **0** | |
| ×2 | 154 | **0** | 403 |
| ×4 | 13 | **0** | 113 |
| ×8 | 0 | 0 | |

Encimados: 0. Cortados: de 2 a 5 en ruso → **0**.

- **Cómo:** `src/Alfa_Mazmorras/Rotulos.lua`. Cada nombre busca primero su lugar junto al jefe (los 8 de antes, en uno o dos
  renglones). El que no cabe se va a un hueco del plano o a la orilla, con una línea delgada hasta su jefe, sin cruzar otro
  nombre. Nada de lista aparte ni de ajuste.
- La ventana mide 660 en vez de 600 cuando la parte tiene más de 14 jefes, y la lista de jefes usa hasta 3 renglones. El
  plano más bajo en español pasó de 170 a 202 px.
- Cuesta lo mismo: acomodar un plano en español a ×1, 1,2 ms de media y 4,6 el peor → 1,3 y 3,2.
- **Límite:** con el mapa achicado casi al mínimo (360×280), en **ruso** 4 de 390 nombres no caben a ×1 (queda su número y
  el nombre al pasar el ratón); desde ×1,25 caben todos. Con 520×400 o más, 0 en todos los idiomas.
- **Prueba:** `prueba_172_plano.lua` (6 pasos), falla con HEAD. La medida con nombres inventados del mismo largo:
  `analisis172_plano.lua`. Fotos: `tools/banco/shot-172-plano-nombres.png` y `shot-172-plano-minas.png` (no van a git).

## 34. Tu ficha dice tu pieza más floja y de dónde sale la siguiente

**Antes:** nada lo decía. **Ahora:** un renglón de «Lo que sigue» en `/alfa ficha`, por ejemplo: «Botas: tu pieza más floja.
La siguiente: X, de [jefe], en [mazmorra].» con su botón («Ver» abre la ficha del objeto, «Llévame» va a la
misión o al comerciante).

- **Se reusó:** `In.Leer` (Inspección), `E.Buscar` (Equipo.lua, el mismo catálogo de «mejoras»), `N.Equipo` (puntaje) y
  `AlfaDatos`. Nuevo: `src/Alfa_Builds/Floja.lua`, que escoge la pieza y filtra lo posible.
- **Escoge** la ranura más floja que sí tiene algo mejor a tu alcance y, de lo suyo, lo que antes consigues para lo que ganas
  (lo de tus bolsas tarda cero). Objetos hasta 3 niveles arriba de ti; jefes, hasta 4.
- **Nunca propone:** otra clase, armadura o bando; lo que pide reputación o rango, campos de batalla, misiones repetibles o de banda (jefes de banda, solo al 60); recetas que no
  sabes y ningún instructor te enseña a tu rango; algo que tu oro no alcanza; mazmorras con la puerta en tierra ajena; ni
  mejoras de menos del 10 %, ni lo que un enemigo suelta menos de 5 de cada 100 veces.
- Si no hay nada mejor conocido, no dice nada.
- **Medido** con 11 personajes en 4 casos: todas las propuestas se revisaron una por una y son posibles para ese personaje.
  En la prueba, 22 de 22 con algo mejor. La búsqueda va en 32 a 44 cuadros, fuera de combate; el peor pedazo, 8 a 13 ms.
  Queda guardada por personaje y solo se repite si cambia tu equipo, nivel o rama, o pasa un día. Pintar la ficha: 0,92 → 1,05 ms.
- **De paso:** la búsqueda de mejoras de la página de Equipo revisaba 300 objetos por cuadro sin ningún tope de tiempo; ahora
  respeta el tope de Alfa (`N.Tarea`).
- **Límite:** la primera vez carga `Alfa_Datos_Objetos` (~2,8 MB), que el juego no deja partir: un tirón único (estimado
  ~50 ms, sin medir en el juego) 0,6 s después de abrir la ficha.
- **Prueba:** `prueba_172_pieza_floja.lua` (6 pasos), falla con HEAD. Ayudas: `floja172.lua`, `analisis172_floja.lua`.

## 35. El plano y tu lugar, comprobados solos en el juego

**Antes:** la sonda solo decía si el juego da tu lugar, no si es el del plano. **Ahora** `src/Alfa_Mazmorras/Contraste.lua`
guarda tu lugar al entrar por la puerta, al empezar la pelea con cada jefe y al caer, lo compara con el plano fuera de
combate y `/alfa confirmar` lo dice con números en «El plano y tu lugar coinciden»:

- **Sí:** «4 de 4 lugares coinciden, a 18 yardas en promedio (el más lejano, a 30).» Cerca es 40 yardas en la puerta y 60 en un jefe.
- **No:** cuántos salen lejos y el peor; y si cuadra con norte y oeste cambiados o con otro signo, lo dice (es la pista para
  arreglarlo). También si tu flecha saldría en otro piso.
- **El juego no lo da:** cuántas veces vino vacío, secreto o de otro mapa. Si un día sí lo da, se corrige solo.
- Que te invoquen adentro o recargar no cuenta como error. Recargar ni se anota.
- Se marca solo: no es una de las cinco cosas que hay que probar a mano, y no saca ningún aviso.
- **En combate** solo lee `UnitPosition` y guarda tres números (menos de 0,2 ms). Nunca carga datos por esto. Comparar: dos
  mazmorras por vez (las 19 juntas eran 39 ms).
- **Comprobado en el banco:** si el juego te pusiera justo donde está cada jefe, en los **149** jefes con lugar de 19
  mazmorras tu flecha sale en su piso, y a un 3 % del plano como mucho de su calavera.
- **Lo que sigue abierto:** la respuesta misma. El banco no puede saber qué da el juego.
- **Prueba:** `prueba_172_lugar_mazmorra.lua` (6 pasos), falla con HEAD.

## Pedido aparte: «tu hermandad» en el botín del jefe

`PinJefe.lua`: con `visto.lobos > 0` dice «tu hermandad: 3 de 40» en vez de «tú: 3 de 40».
**Prueba:** `prueba_172_jefe_hermandad.lua` (3 pasos), falla con HEAD.

## Archivos

- **Nuevos:** `src/Alfa_Mazmorras/Rotulos.lua`, `src/Alfa_Mazmorras/Contraste.lua`, `src/Alfa_Builds/Floja.lua`; en
  `tools/banco/`: `prueba_172_plano`, `prueba_172_pieza_floja`, `prueba_172_lugar_mazmorra`, `prueba_172_jefe_hermandad`,
  `analisis172_plano`, `analisis172_floja`, `floja172`; `docs/notas-1.7.2/textos-mazmorras.json` (28 textos × 7 idiomas).
- **Cambiados, de mi encargo:** en Mazmorras, `MapaDentro.lua`, `PinJefe.lua`, `Textos.lua` y el `.toc`; `Alfa_Inicio/Ficha.lua`.
- **Cambiados, fuera de mi encargo:** `Alfa_Mazmorras/Brujula.lua` (una línea en `Bj.Sonda`), `Alfa_Mazmorras/Piezas.lua`
  (lista de jefes a 3 renglones), `Alfa_Builds/Equipo.lua` (`E.Buscar` acepta opciones y respeta el tope), `Alfa_Builds/Textos.lua`
  y su `.toc`, `tools/banco/dump.lua` y `render.py` (dibujan líneas solo con `BANCO_LINEAS = true`).

## Comprobado

28 escenas de mi área en bien (`*plano*`, `*maz*`, `*ficha*`, `*confirmar*`, `*equipo*`, `*talentos*`, `172_paginas` y las del
mapa), y los guardianes de solo lectura sin nada nuevo.

## Para quien integra

- Falta correr `textos.py`, `mapa.py` y las huellas de `legal.py` (hay tres archivos nuevos en `src/`).
- `dist172*/` sale sin ignorar en git (en `.gitignore` están `dist15*`, `dist170*` y `dist171*`).

## Lo que Toxic mira en el juego

1. Entra a una mazmorra por su puerta, vence a un jefe y, al salir, `/alfa confirmar`: lee «El plano y tu lugar coinciden».
2. Dentro, abre el mapa (M): los nombres de los jefes se leen todos sin acercarte.
3. `/alfa ficha`: el renglón de tu pieza más floja, y si el tirón de la primera vez se nota.
