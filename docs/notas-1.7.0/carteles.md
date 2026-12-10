# 1.7.0 · Frente A: los carteles

Equipo carteles, 10/12/2026. Solo herramientas, arte propio y documentos: Alfa (el addon) no cambia.
Nada se publicó ni se mandó a ningún lado, y no se bajó nada de internet.

## Lo que Toxic tiene que ver

`paquetes/anuncio-1.7.0/propuestas.png`: las cuatro tarjetas en los dos estilos, una fila por estilo.
Cada tarjeta suelta, en `paquetes/anuncio-1.7.0/dorado/` y `paquetes/anuncio-1.7.0/verde/`.

Decide él:

1. **Estilo:** dorado o verde. Queda en `"estilo"` de `docs/anuncios/1.7.0.json` (hoy «dorado»).
2. **Los 7 fondos** de `marca/fondos/` (recortes de sus capturas): que los vea y diga si alguno no va.
3. **La letra:** Cormorant Garamond normal, la única que había en esta PC. Si la quiere más gruesa hay que
   bajarla (unos 650 KB, licencia libre OFL) y eso pide su sí.
4. **La galería de CurseForge:** con su marco de siempre o con la cara de los carteles (`--estilo`).

## Lo hecho

| Punto | Qué quedó |
|---|---|
| A1 | `tools/cartel.py`: tarjetas de 1080×1080 (fondo, título, una o dos ventanas, globo con su anillo, lobo y «ALFA»). El globo busca dónde estorba menos. `--revisar` mide textos con la letra real, contraste, archivos y que el botón señalado exista. El póster de antes sale idéntico, pixel por pixel |
| A2 | `marca/letras/` con la letra y su licencia; `legal.py` falla si una letra no trae la suya |
| A3 | `marca/fondos/`: 7 recortes y `fondos.json` (de qué captura, qué parte, quién y cuándo se revisó). Vistos uno por uno a tamaño completo: sin nombres, reino, chat ni hermandad. Uno se descartó y dos se recortaron otra vez porque se asomaba la interfaz |
| A4 | El banco pinta a 2× y anota dónde quedó cada botón (`BANCO_FOTO_ESCALA`, `BANCO_FOTO_BOTONES`). `galeria.py --revisar` / `--repintar` |
| A5 | Formato 2 en `docs/anuncios/`; `anunciar.py` manda varias imágenes en un mensaje, cada una con su texto para quien no la ve; `--vista` no lee la clave ni usa la red. `docs/VERSIONES.md` (paso 8) y `CLAUDE.md` (paso 7) al día |
| A6 | `docs/LEGAL.md`, «Los carteles»; `legal.py` lo revisa |

Escena nueva `tools/banco/galeria170.lua`: «Cazan contigo» con cuatro lobos inventados y la ficha de un jefe
sobre su plano. De ahí salen las tarjetas 3 y 4.

### En números

- Imágenes por anuncio: de 1 a 4. Fondos del juego: de 0 a 7.
- Galería de CurseForge: 77 de 77 imágenes son de versiones de antes. El banco repinta 71 en 40 s; 65 entran
  solas, 6 salen peor que las publicadas y 6 no tienen escena (abajo).

## Al cerrar la versión (en este orden)

1. `version` 1.7.0 en `tools/alfa.json` y `python -I tools/build.py` (hoy las capturas dicen 1.6.1; por eso
   `--revisar` avisa y `anunciar.py` se niega a publicar).
2. `python -I tools/cartel.py 1.7.0 --repintar`, y ver las cuatro.
3. `python -I tools/galeria.py --repintar`, ver las hojas de `paquetes/galeria-comparar/`, y
   `python -I tools/galeria.py --capturas paquetes/galeria-capturas`.
4. Después de CurseForge, `python -I tools/anunciar.py version 1.7.0 --vista` y sin `--vista`.

## Falta

- **6 imágenes que salen peor hoy** (5, 11, 15, 69, 71 y 72): sus escenas no ponen los nombres que ahora da el
  juego. `galeria.py` las deja como están (`SE_QUEDAN`); hay que rehacer esas escenas.
- **6 sin escena:** lya-poses, lya-globo, notas, 137-nivel (la tarjeta de nivel cambió en la 1.4.6),
  138-curacion-todos y 150-senderos (la hace `tools/senderos.py`).
- La 50 (`140-ventana-bienvenida`) enseña las novedades de la 1.4.0 a propósito: conviene sacarla o cambiarla.

## Íconos en el banco

`render.py` confundía el número de un ícono del juego (132000 a 137999) con una pieza de mapa y pintaba un cuadro
morado. Ahora sale la ficha sobria de siempre. Es el único cambio en lo que el banco pinta sin las variables
nuevas: en tres escenas (28 capturas), 25 iguales y 3 distintas, las tres solo en sus íconos.

## Fuera de mi lista

- `tools/build.py`: dos renglones para que `marca/letras` y `marca/fondos` no viajen en el addon (comprobado en un
  armado nuevo: no van).
- `tools/prueba.py`: cinco renglones, `CARTEL: N problemas` junto a `LEGAL` (unos 12 s).
- `.gitignore`: `dist170*/` y `tools/banco/foto-*.json`.

## Para otros equipos

- **Grupos:** en «Cazan contigo», el botón «Buscar otra vez (28 s)» pisa 29 px a «Dejar de buscar»: el pie se
  acomoda antes de que el texto crezca con la cuenta (`CazanContigo.lua`, `SetPie` y luego `SetTexto`). Se ve en la
  tarjeta 4, así que hay que arreglarlo antes de repintar los carteles.
- **Botín:** `Alfa_Datos_Botin/Grupos.lua` y `Quien.lua` son nuevos para `legal.py`: falta
  `python -I tools/legal.py --huellas`.
