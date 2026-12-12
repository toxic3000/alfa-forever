# 1.7.1 — equipo «confirmar» (P1, P2, P3 y U1)

Todo medido en el banco (`ALFA_DIST=dist171-confirmar`) y con lo que guardó el juego de Toxic (solo leído). Nada se probó
en el juego: lo que hay que mirar, al final.

## P1. `/alfa confirmar`, la única lista de pruebas

| | Base (1.7.0) | Ahora |
|---|---|---|
| Lo que Toxic hace a mano | 10 partes, 141 renglones | **5 cosas, unos 13 min** (con lo de «ruido»; 4 y 12 min sin eso) |
| Puntos que se marcan con lo que Alfa ve | 0 | 8 de 10 (los otros dos, solo su ojo: plano y cuadro) |
| La comisión del 5 % | sin marcar | **ya sale vista**: «Comisión de 5.0 % en 20 ventas (Alfa usa 5.0 %). El depósito volvió en 20 de 20 cartas» |

- Abre en **lo de esta versión**: cinco cosas como mucho (`N.POR_PROBAR_TOPE`), un paso cada una. Si hay más, esperan en
  «Después de estas». Debajo: lo que se marca solo jugando, lo ya visto con su dato y lo que ese personaje no puede probar
  (a Toxic no le pide desencantar: no tiene Encantamiento). El catálogo de siempre queda en «Todo lo demás».
- Lo visto se guarda en `AlfaNucleoDB.confirmar.pv` con fecha, versión y dato, y va en `/alfa reportar`. No se borra si luego
  la sonda ya no lo ve.
- Se revisa al abrir la lista y un minuto después de entrar; nunca en combate ni al salir del juego. **Ningún aviso nuevo.**
- En una pelea no abre ventana: la abre al terminar.
- Prueba: `prueba_171_confirmar.lua` (9 pasos, con los datos de Toxic). Falla con HEAD.

### Cómo registra un punto otro equipo

```lua
if N.PorProbar then
	N.PorProbar({ id = "ligera.fondo", titulo = L["…"], paso = L["…"], orden = 12, minutos = 2,
		hecho = function() return "si" | "no" | nil, "lo que vio" end })
end
```

- `hecho` devuelve `"si"` (ya se sabe y va bien), `"no"` (ya se sabe y no va como esperábamos), `nil` (aún no) o `"falta"` (lo
  guardado ya no vale). El segundo valor es el dato que se enseña.
- Si solo el ojo lo dice: `ojo = { pregunta = L["…"], si = L["…"], no = L["…"] }` en vez de `hecho`.
- Si no hay nada que hacer, solo jugar: `solo = true` (no cuenta entre las cinco).
- Si la sonda ve pasar algo que luego no se puede volver a leer: `sonda = true` y, al verlo, `N.Probado(id, "si", dato)`.
- También `aplica` (¿este personaje puede?), `abrir` y `abrirTexto`. Todo explicado al inicio de `Alfa_Nucleo/Confirmar.lua`.

## P2. Las dudas de la 1.7.0, ahí dentro

| Duda | Punto | Cómo se marca |
|---|---|---|
| Tranvía | `rutas.tranvia` | Sola: esperaste en el andén y luego salió. Si Alfa te da por subido estando quieto, dice que no |
| T1, plano | `mazmorras.plano` | Su ojo: «¿Con el plano supiste hacia dónde ir?» (decide M6, las paredes) |
| T1, tu lugar dentro | `mazmorras.lugar` | Sola, al entrar a una mazmorra (la sonda que ya existía) |
| T2, escaneo | `comercio.escaneo` | Sola: un segundo escaneo que llega entre 15 y 30 min después |
| T2, desencantar | `comercio.desencantar` | Sola, con 3; solo si el personaje tiene Encantamiento |
| T2, comisión | `comercio.comision` | **Ya** |
| T3, lobos | `manada.lobos` | Sola: se mide 80 s después de entrar y al abrir `/alfa lobos`; guarda el mejor momento |
| T4, buscador del juego | `manada.gruposJuego` | Sola: tras una búsqueda hecha por él, o si Forever no lo trae (decide G7) |

Dudas resueltas en el juego: **sigue en 1 de 6** hasta que Toxic juegue. Lo que cambió es que ya no tiene que contarlas.

**Un «coincide» que no era cierto:** `/alfa comercio cifras` daba por buena la espera de 15 min con un solo escaneo, que llegó
21 h después del anterior. Ahora solo la confirma uno que llega entre 15 y 30 min después.

## P3. Los contadores que no cuadraban

**La ficha en 0 de oro: era un error, arreglado.**
- Hecho: la ficha guardó `oro = 0` y ningún oficio en el segundo exacto en que cerró la sesión. Bolsas, 22 s antes, tenía
  320 736 de cobre (32 de oro), y Comercio, sus 5 oficios.
- Interpretación: al salir (`PLAYER_LOGOUT`) el juego ya no da tu dinero ni tus habilidades, y la ficha escribía esos ceros
  encima de lo bueno. La prueba lo imita y con HEAD deja justo lo que hay en su archivo (0 de oro, 0 oficios).
- Ahora al salir solo se pone al día cuándo, dónde, tu nivel y lo jugado (`Fi.AlSalir`). Los oficios se leen además uno por uno,
  por si la lista de habilidades del juego está plegada.
- Su ficha se corrige sola la próxima vez que entre.
- Leí los demás guardados al salir: ninguno escribe ceros de dinero, experiencia u oficios encima de lo bueno. **Queda una duda,
  sin tocar:** `Alfa_Nucleo/UltimaVez.lua` cuenta ahí las misiones listas para entregar. Si el juego también vacía el registro,
  «La última vez…» diría 0. En su archivo dice 0, pero puede ser cierto: no se puede saber con esos datos.

**Oficios y oro sin visitas: no encontré un error en el contador.**
- Hecho: en el juego no existe ni la tabla de la cuenta, así que el contador nunca llegó a correr. En el banco, con el mismo
  código, sí cuenta. Planes, con su propia cuenta, sí anotó 8 visitas en el juego.
- Interpretación (no probada): no abrió esas páginas con la 1.7.0; vender y escanear pasan en la ventana de la subasta.
- Para no volver a dudar, la cuenta nace al entrar y guarda cuántas veces entró y cuántas abrió Alfa. Con la 1.7.1, un cero en
  Oficios ya significa «no la abrió».

**Ningún botón de Planes: el contador funciona.** Se clicó cada botón a la vista de Planes (14) y cada uno contó una vez. Lo más
probable es que entrara a mirar y no tocara nada. Su recuadro de la derecha no cuenta ahí: es otra pieza.

- Prueba: `prueba_171_contadores.lua` (5 pasos). Falla con HEAD.

**Contadores sin explicar: 2 → 1 arreglado y 1 explicado a medias** (Oficios lo termina de decir la próxima sesión).

## U1. Qué se usa de toda Alfa

| | Base | Ahora |
|---|---|---|
| Páginas con uso medido | 5 de 31 (4 y Planes) | **31 de 31** |
| Cuentas distintas | 2 | 1 (`N.Uso`); lo que Planes llevaba contado pasa solo, sin perderse |

- `/alfa rendimiento` lo dice en **cuatro líneas como mucho**: lo que más abre, lo que nunca, sus botones más usados y cuántos
  botones no toca en lo que sí abre. El detalle por página, que antes salía ahí, está en **`/alfa uso`** (comando nuevo).
- Solo en su PC, en `AlfaNucleoDB.nucleo.uso`. Topes: 60 botones por página y 800 entre todas.
- Nada corre por cuadro. Los botones de una página se anotan una vez por sesión y fuera de combate (antes, cada vez que se veía).
- **Nada se escondió.** Con una o dos semanas de datos se puede decidir qué sobra.
- Prueba: `prueba_171_uso.lua` (6 pasos). Falla con HEAD.

## Pruebas viejas que cambié

- `prueba_170_usados`: pedía que lo de Inicio **no** se contara; ahora sí se cuenta, en su página. El detalle lo busca en `/alfa uso`.
- `prueba_161_planes_uso`: el detalle por botón se lee en `/alfa uso`, con el nombre del botón en vez de su clave.
- `prueba_140_misiones`: abre la ventana en una cosa concreta, porque sin decir cuál ahora abre lo de esta versión.

## Archivos

- **Míos:** `Alfa_Nucleo/{Confirmar,Uso}.lua`, `Alfa_Rutas/{Confirmar,UsoPlanes}.lua`, `Alfa_Inicio/Ficha.lua`,
  `Alfa_Comercio/Sondas.lua`, y las sondas: `Alfa_Mazmorras/Brujula.lua` (los puntos), `Alfa_Manada/GruposJuego.lua` (el punto),
  `Alfa_Manada/Censo.lua` (`Ce.Medir`), `motor/Alfa/Viaje/Seguir.lua` (`sondaTunel`, mensaje nuevo `ALFA_TRANVIA`).
- **`Alfa_Nucleo/Medidas.lua` no se tocó:** ya tenía dónde agregar líneas (`N.Medidas.AgregarLineas`).
- **De otro equipo:** puse en `Alfa_Rutas/Confirmar.lua` los dos puntos que pide «ruido» (el cuadro y la vuelta de oro).
- **Textos:** 72 nuevos en 5 módulos (bloque `-- 1.7.1 (confirmar)`), con su inglés y los 7 idiomas en
  `textos/<loc>/Alfa_1.7.1-confirmar.json`. **Ajustes nuevos: ninguno.** Botones que no hacen nada: ninguno nuevo.

## Pedidos al coordinador

1. `textos.py fuente` y `generar`.
2. **`prueba_143_rutas` falla en el paso 40 y no es por lo mío:** con HEAD pasa. Viene de `BD.EsBuzon` (`Alfa_Rutas/Datos.lua` y
   `Ciudades.lua`, de «ligera»): el buzón simulado de la prueba no está en los datos y ya no cuenta como buzón.
3. El punto de «ligera» (fondo más largo y tirones) falta: que lo registren ellos con `solo = true`, porque se mide jugando.

## Lo que Toxic debe mirar en el juego

Escribe `/alfa confirmar` y sigue la lista; casi todo se marca solo. Además, una vez:

1. Que «La comisión de la subasta» ya salga vista, sin hacer nada.
2. `/alfa ficha` > «Tus personajes», después de salir y volver a entrar: su oro y sus oficios, no 0.
3. Tras un par de días, `/alfa rendimiento`: si lo que dice que más usa y nunca usa le suena cierto.
