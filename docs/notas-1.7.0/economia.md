# Frente E, correcciones primero: E1–E5 (10/12/2026)

Lo que ya existía en Oficios y oro y estaba mal o pesaba. Lo nuevo (E6–E12) espera las respuestas de Toxic a las
dudas del plan y la sesión T1–T4.

## E1. Una sola cuenta del valor

**Antes (H):** cuatro maneras de decir cuánto vale un objeto. El cuadro contaba la subasta aunque el precio fuera de
hace un mes; el oro por hora, solo los precios de estos días; pesca y recolección, la subasta entera (sin la
comisión); «Hacer oro» restaba un depósito que el juego devuelve al vender. Con un precio de hace 10 días, la misma
tela decía 150 en bolsas y oro por hora y 1000 en pesca y recolección (la cuenta buena: 950).

**Ahora:** `AlfaComercio.Valor(id, op)` (`Alfa_Comercio/Valor.lua`) da el neto (sin la comisión), dónde conviene, qué
tan fresco y qué tan seguro (días vistos de 14 y cuántas hay a la venta). Reglas:

- de más de `diasViejo` días (3) sigue contando, pero dice «viejo» y la confianza baja;
- de más de 14 días ya no cuenta: manda al comerciante (el cuadro dice que escanees);
- la subasta gana solo si deja un 10 % más que el comerciante;
- lo de misión vale 0 y lo ligado no va a la subasta.

La usan el cuadro (Consejo), «Hacer oro» (Conseguir), el oro por hora, la reventa, «¿Qué oficio elijo?», pesca,
recolección y el botín de la sesión en Bolsas. Guardián: `tools/valor.py` (en `prueba.py`) falla si un archivo nuevo
lee el precio de la subasta o escucha el dinero sin su razón en `tools/valor.json`.

**Cambio que se ve:** «Hacer oro» ya no resta el depósito (la prueba C27 de `prueba_147_rutas` pasó de 5 485 a 5 500).

## E2. Un solo oro de la sesión

**Antes (H):** cuatro contadores del oro (Bolsas, Hoy, Lya, oro por hora), cada uno con su propia idea de qué era
ganado. Hoy y Lya contaban el oro del correo como ganado: con 52 000 de una venta por correo, Hoy decía «ganaste
57 200».

**Ahora:** `N.Oro` (`Alfa_Nucleo/Oro.lua`) es el único que escucha el dinero y avisa `ALFA_ORO(d, origen, dinero)`
con su origen: correo (buzón abierto o cerrado hace menos de 3 s), misión, botín, comerciante, comercio u otro.
`N.Oro.Que(d, origen)` dice ganado, gastado o correo. Bolsas, Hoy, Lya y el oro por hora lo escuchan.

**Cambio que se ve:** Hoy y Lya ya no cuentan como ganado el oro del correo (Hoy lo guarda aparte en `correo`). La franja
del lobo no cambió de forma; solo su número.

## E3. Las cifras de Forever

**Antes (H):** 0 de 4 confirmadas (comisión 5 %, depósito, espera de 15 min, tablas de desencantar).

**Ahora:** sondas que solo leen (`Alfa_Comercio/Sondas.lua`):

- la carta de una venta (al abrir el buzón, sin tomar nada): comisión / precio, y si el dinero trae el depósito;
- cada escaneo: si llegó y cuánto pasó desde el anterior que llegó;
- desencantar: el objeto que el juego trabó al lanzar Desencantar contra lo que sale en el botín.

`/alfa comercio cifras` dice cada una (coincide, no coincide o aún no) y el punto «Las cifras de la subasta de
Forever» de `/alfa confirmar` explica cómo probarlas. **Confirmar es en el juego** (sesión T2): el KPI 4 de 4 se mide ahí.

## E4. Precios más ligeros

**Medido en lo guardado real (H):**

| Guardado | Archivo | Comercio | Precios del reino | Objetos |
|---|---|---|---|---|
| 09/12 21:24, recién escaneado | 1 011 KB | 565 KB | 453 KB | 7 223 (el tope de 4 000 esperaba a la siguiente sesión) |
| 10/12 11:37, ya podado | 817 KB | 370 KB | 258 KB (135 precios + 118 historia) | 4 000 |

El «646 KB» del plan no salió igual en ningún guardado de estos días: lo que sí se repite es que, tras un escaneo,
los precios pasan del medio mega y la historia crece hasta 14 puntos por objeto (~+416 KB más con el tiempo).

**Ahora:**

- Cada precio guarda en qué días se vio de los últimos 14 (una máscara) y su precio de costumbre (un promedio que se
  mueve con el precio de cada día). Con eso salen las gangas y la tendencia sin guardar 14 días de cada cosa.
- La historia de 14 días, solo para lo que te importa: lo que tienes (bolsas, banco, de tus personajes de esta
  facción; `AlfaBolsas.IdsCuenta`), lo que fabricas (reactivos y productos de tus recetas), tu lista de compras, las
  recetas que buscas y tus subastas.
- El tope de 4 000, al terminar el escaneo (no en la siguiente sesión), sin ordenar miles de tablas: cada precio
  tiene un grado (te importa, días vistos, día) y se van primero los de grado más bajo.
- El escaneo mira el reloj cada 20 precios (antes cada 200) y la poda cada 25.
- `M.DiaDe` recuerda el desfase de cada hora: la poda leía precios de días distintos uno tras otro y lo recalculaba
  en cada uno (7 223 precios: 41 ms → 1 ms en el banco).
- Lo guardado antes saca sus días vistos de su historia, una vez, en la primera poda.

**Medido en el banco** (`prueba_170_precios_peso.lua`: 14 días escaneando una subasta de 7 000 objetos, 150 tuyos):

| | HEAD | Ahora |
|---|---|---|
| Guardado tras el escaneo de hoy | 707 KB, 7 000 precios | 184 KB, 4 000 precios (150 con historia) |
| Pedazo más largo del escaneo | 9 ms | 3 ms |
| Precios entre miradas al reloj | 200 | 20 |
| Pedazo más largo de la poda de 7 223 | (orden con función sobre todos) | 3 ms |

**Cambio honesto:** la prueba usa datos hechos con la forma de los reales (7 000 objetos por escaneo, como el del
09/12), no una cuenta de `tools/banco/cuentas/` (esas no traen precios). El 12,8 ms del juego se vuelve a medir con
`/alfa rendimiento` en la fase 0.

## E5. Qué se usa en Oficios y oro

**Antes (H):** nada contaba qué botones se usan en Mis oficios, Juntar, Pescar y Vender y subastar.

**Ahora:** `N.Uso` (`Alfa_Nucleo/Uso.lua`). Sin lista a mano: cada botón del Kit (`K.Boton`, `K.BotonIcono`) y cada
tarjeta que hace algo al clic dice su clic; sube hasta su página y, si es de las cuatro, lo anota. Al verse una de
esas páginas se anotan todos sus botones con 0, así se sabe también lo que nunca se toca. La clave es su texto sin
números («Armar la ruta con 5» y «… con 7» son uno) o `opts.uso`. Hasta 60 por página. Solo en tu PC
(`AlfaNucleoDB.nucleo.uso`) y lo dice `/alfa rendimiento`. En el banco: 37 botones a la vista en las 4 páginas, los 37
anotados.

## Pruebas nuevas (todas fallan con HEAD)

`prueba_170_valor`, `prueba_170_oro_sesion`, `prueba_170_precios_peso`, `prueba_170_usados`, `prueba_170_cifras`.
Ajustadas: `prueba_147_rutas` (precios de Comercio y sin depósito), `prueba_143_comercio` y `prueba_129_comercio` (la
historia de lo que es tuyo).

## Textos

18 textos nuevos con su inglés y los 7 idiomas (`textos/<loc>/Alfa_1.7.0-economia.json`).
