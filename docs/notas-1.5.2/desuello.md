# 1.5.2, equipo A: «Subir Desuello»

Pendiente 6 de `docs/notas-1.5.1/oficios.md`. Recolección ya subía Minería y Herboristería; Desuello no, porque los datos de Alfa no decían qué criaturas se desuellan.

## Qué se hizo

**Datos (`tools/datos.py` → `src/Alfa_Datos/Pnj.lua`):** `pnj_info` suma dos campos al final:
- campo 9: tipo de criatura (número del juego: 1 bestia, 2 dragonante, 7 humanoide...): VMaNGOS `type`, CMaNGOS `CreatureType`;
- campo 10: `1` si se puede desollar (la plantilla trae botín de desuello: VMaNGOS `skinning_loot_id`, CMaNGOS `SkinningLootId`). En VMaNGOS, la última fila por `patch` (como siempre, `plantillas()`).

Solo números, nada de textos. Van al final de la línea: un lector viejo no los mira, así que **`ESQUEMA` sigue en 5** (no hace falta reinstalar el paquete por formato). 851 criaturas desollables con lugar (casi todas bestias; también dragonantes, huargos humanoides y demás que el juego deja desollar). `Pnj.lua` pasa de ~759 KB a ~828 KB (paquete a pedido). Ya corrí `python -I tools/datos.py` y `python -I tools/legal.py --huellas`.

**Lector (`src/Alfa_Nucleo/DatosPropios.lua`):** `AD.Info(npc)` da también `tipoCriatura` y `desollable`; nuevo `AD.Desollables()` → `{ { id, nivelMin, nivelMax, tipo, rango } }`, de una pasada por el texto del paquete y una sola vez (como `AD.Instructores`; solo parte en campos las líneas que acaban en `;1`).

**Subir Desuello (`src/Alfa_Recoleccion/Desuello.lua`, nuevo, en el .toc tras `Subir.lua`):**
- Fórmula, la del servidor clásico (igual en VMaNGOS y CMaNGOS): lo que pide una criatura es `0` (nivel 1-9), `(nivel − 10) × 10` (10-19) y `nivel × 5` (20+). Es decir: con menos de 100, hasta nivel habilidad/10 + 10; con 100 o más, hasta habilidad/5 (150 → nivel 30, 300 → 60). Colores por lo que te sobra: < 25 naranja, < 50 amarillo, < 100 verde, más gris (los mismos escalones que los nodos de recolección en el servidor). Se usa el nivel **más alto** de cada criatura (así todas las que ves se pueden desollar).
- Naranja y amarillo cuentan entero; lo verde **un cuarto** (`De.PESO_VERDE = 0.25`; en el juego sube más o menos una de cada cuatro, y hay muchas más criaturas verdes que nodos: con 0,5 las zonas de novato le ganaban a las buenas). Sin nada fuerte, lo verde manda entero.
- Fuera: élites y raros (rango ≠ 0) y criaturas más de 4 niveles por encima de ti (`De.SOBRE_TI`).
- Zonas: cuenta los lugares de esas criaturas por zona (`AD.Lugares`) y puntúa con lo mismo que Minería (`Ll.FactorFaccion`, `Ll.FactorNivel`, tu zona ×1,15, `Ll.FactorCerca` con el lugar más cercano a ti).
- «Llévame»: la flecha (`Ruta.LlevarA` → `N.Viaje.Destino`, sale en el mapa como destino) va al **coto** de la zona: el lugar con más criaturas a 150 yd (`De.Coto`). Aviso «A subir Desuello» con los niveles que te dan puntos, hasta 3 nombres (los del juego, si ya los sabe), el motivo de la zona (`Ll.Motivo`) y cuántas hay juntas.
- `De.Opciones`/`De.Elegir(dueno)`: el menú «Cerca de ti / El lugar recomendado / Otra zona» con lo lejos que está (como `Ll.Elegir`).
- Probado en el banco (tiempo de `De.Zonas`: 2-20 ms): Desuello 1 Alianza → Dun Morogh / Elwynn; 1 Horda → Durotar / Mulgore; 80 → Costa Oscura; 150 Horda → Los Baldíos / Vallefresno; 225 → Marjal Revolcafango; 290 Horda → Azshara / Tierras de la Peste del Este.

**Dónde aparece (solo si tienes Desuello y no está al máximo):**
- Recolección, «Qué recolectar»: fila «Desuello» con el botón «Subir Desuello» (abre el menú de zonas).
- Recolección, la tarjeta de arriba: sin Minería ni Herboristería pero con Desuello, «Sube tu Desuello» (antes decía «Aprende Minería o Herboristería»).
- Comercio, ventana de oficios, la tarjeta del paso de Desuello: botón «Llévame a desollar» (`src/Alfa_Comercio/VentanaOficios.lua`, solo para la línea 393).
- `/alfa recoleccion subir desuello` (también `skinning`, `desollar`, `pieles`).
- `AlfaRecoleccion.SubirDesuello([dueno])`, `AlfaRecoleccion.PuedesDesuello()`.

Ayudas chicas: `R.LeerOficio(oficio)` (Nodos.lua, la habilidad de cualquier oficio con bonos), `Ll.NivelesZona`, `Ll.DatosListos` (Llevar.lua), `M.Pagina.Tarjeta()` (Recoleccion.lua, para el banco).

**Textos:** inglés en `src/Alfa_Recoleccion/Textos.lua` y `src/Alfa_Comercio/Textos.lua`; 7 traducciones en `textos/<loc>/Alfa_1.5.2-desuello.json`. `tools/textos.py estado`: 0 faltan.

## Prueba

`tools/banco/prueba_152_desuello.lua` (carga `serie150_comun.lua` para que el juego pase los puntos a su mapa): datos (lobo 1131 bestia y desollable, McBride 197 humanoide y no; `AD.Desollables`), la fórmula y los colores, «Subir Desuello» con 1 (zona de la Alianza, flecha al coto, aviso con tu habilidad), con 150 (solo niveles 21-30 fuertes; zona de la Horda), sin oficio / al tope, la tarjeta de Recolección y el comando.
- `python -I tools/falla_antes.py prueba_152_desuello.lua`: **sí falla con HEAD** (pasos 1, 2 y 3).
- Con el arreglo (`ALFA_DIST=dist152-a`): 6 pasos, 0 errores.

## Escenas viejas corridas (dist152-a, todas 0 errores)

prueba_142_economia, prueba_151_oficios, prueba_146_datos_propios, prueba_146_datos_juego, prueba_150_recoleccion, prueba_141_materiales, prueba_150_datos_api, prueba_149_rutas, prueba_150_o3c_oficios, prueba_140_oficios, prueba_147_recoleccion, prueba_letras, prueba_150_enciclopedia_abrir, prueba_botones (`BANCO_PAGINAS=recoleccion,comercio`: 235 probados, 0 con error, 16 sin efecto como antes).

## Para el coordinador

- `tools/huellas.json`: `legal.py --huellas` anotó también los `Alfa_Senderos_*` del equipo B tal como estaban en disco en ese momento: hay que volver a correrlo al juntar.
- `docs/notas-1.4.6/datos.md` y `tools/datos_resumen.json` los reescribe `datos.py` (solo cambió el tamaño de los paquetes).
- `tools/mapa.py` probablemente diga «MAPA atrasado» (archivo nuevo `Desuello.lua`): correr `python -I tools/mapa.py` al juntar.
- No hay ajustes nuevos (no hace falta `fabrica.py`).
- `VentanaOficios.lua` va con CRLF; lo edité conservándolo.

## Pendientes

- La flecha va al coto, no hace una vuelta por las criaturas (la ruta de `Ruta.lua` es de nodos). Una «vuelta de caza» por varios cotos sería lo siguiente.
- Los nombres de las criaturas en el aviso salen solo si el juego ya los conoce (`AD.Nombre`); si no, solo los niveles.
- Las criaturas propias de Forever (PNJ ≥ 200000) no están en las bases: no salen hasta que «Alfa aprende Forever» las traiga.
- No se avisa al subir de color como en Minería («Avisar al poder recolectar algo nuevo»).

## Para revisar en el juego

1. Con un personaje con Desuello bajo (1-75), Recolección → «Qué recolectar» → «Subir Desuello»: el menú dice zonas de tu facción y la flecha te lleva a un lugar con muchas bestias juntas de tu nivel.
2. Con Desuello ~150-225: que no te mande a criaturas grises ni rojas (prueba a desollar lo que hay en el coto; debe dar puntos casi siempre).
3. Un personaje sin Desuello: la fila «Desuello» no aparece; con Desuello y sin Minería/Herboristería, la tarjeta de arriba dice «Sube tu Desuello».
4. Comercio → oficios → Desuello: el botón «Llévame a desollar» funciona y el aviso se lee bien (sin texto cortado).
5. `/alfa recoleccion subir desuello` en combate: dice «Te llevo en cuanto termine la pelea» y lo hace al terminar.
6. Que el primer clic no trabe el juego (carga los datos de Alfa si aún no estaban).

## CHANGELOG

- Español: **Subir Desuello:** Alfa busca la zona con más criaturas que todavía te dan puntos, de tu facción y tu nivel, y la flecha te lleva a donde hay más juntas. Desde Recolección, desde la ventana de oficios («Llévame a desollar») o con `/alfa recoleccion subir desuello`.
- English: **Level Skinning:** Alfa finds the zone with the most creatures that still give you points, for your faction and level, and the arrow takes you to where most of them are together. From Gathering, from the professions window ("Take me skinning") or with `/alfa recoleccion subir desuello`.
