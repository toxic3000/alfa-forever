# Versiones de Alfa

Alfa es un addon para un juego masivo: cada versión publicada debe poder identificarse, reconstruirse y explicarse.

## Números

`MAYOR.MENOR.PARCHE` (versionado semántico):
- **MAYOR**: cambios grandes que rompen ajustes o cómo se usa (1.0.0 es la primera versión pública buena).
- **MENOR**: funciones nuevas que no rompen nada.
- **PARCHE**: correcciones.

Regla de Toxic desde la 1.0.0 (16/11/2026): **cada cambio publicado sube el PARCHE** (1.0.1, 1.0.2, ...). Cuando un cambio es más grande, se decide con él si pasa a la siguiente MENOR (1.1.0) y desde ahí se sigue con 1.1.1, 1.1.2, etc.

La versión vive en un solo lugar, `tools/alfa.json` (`version`). `tools/build.py` la estampa en todos los `.toc`. Los jugadores comparan versiones entre sí, así que **nunca se baja el número**.

## Historial

| Versión | Fecha | Etiqueta en git | Qué fue |
|---|---|---|---|
| 0.1.0 | 16/11/2026 | `v0.1.0` | Primera beta interna, la que Toxic llama "0.5": 12 módulos sobre el motor de Polestar renombrado, interfaz con el diseño A. Probada en el juego sin errores. |
| 1.0.0 | 16/11/2026 | `v1.0.0` | Probada en el juego sin errores. Interfaz propia con el Kit, ruta guiada, Enciclopedia, Talentos, Combate, La Jauría solo con usuarios de Alfa ([PLAN-1.0](PLAN-1.0.md)). |

## Cómo se publica una versión

1. `python -I tools/nueva_version.py <versión> "tema"` (1.4.1): sube `version` en `tools/alfa.json`, agrega la sección vacía al `CHANGELOG.md` (español e inglés), crea `textos/<idioma>/Alfa_<versión>.json`, deja la prueba de la versión desde `tools/banco/plantilla_prueba.lua` y pone al día `docs/MAPA.md`. Un error del juego real va primero a esa prueba (que falle con el código de antes) y luego se arregla.
2. Repasar `docs/REGLAS-BLIZZARD.md` (sin donaciones ni anuncios en el juego, nada que escriba solo en el chat de otros, créditos al día).
3. `python -I tools/build.py`, `revisar.py`, `humo.py` y `textos.py estado` sin errores ni textos faltantes.
   Después, `python -I tools/prueba.py`: usa Alfa como un jugador en el banco (la bienvenida completa, todas las páginas en los 3 estilos, el mapa con zoom, arrastre, inercia, bordes, capas y cambio de tamaño, las ventanas de cada módulo, Lya, combate y eventos) y revisa que ningún texto salga cortado (`CORTADO`) ni se salga de su caja (`SALE`: desalineado o desbordado). Tiene que decir `RESULTADO: todo bien`. Desde la 1.4.1 también revisa el ratón (`tools/banco/raton.lua`: ningún marco de Alfa que no se vea puede tomar el clic, el paso del ratón ni la rueda) y que `docs/MAPA.md` esté al día. El banco se comporta como el juego en lo que ya nos mordió (un texto sin letra es error, el mapa tiene arte, el chat y el minimapa existen); si sale un error nuevo del juego real, primero se agrega al banco para que la prueba lo atrape y después se arregla.
   - Si cambió un ajuste de una página propia: `python -I tools/indice_ajustes.py` antes de armar (1.7.2: el buscador lee ese índice en vez de armar todas las páginas; `--revisar` dice si está atrasado).
   - 1.7.2: `prueba.py` tarda de 5 a 8 min, todo a la vez. Lo que falla solo por tiempo se repite solo al final y queda escrito como «REPETIDA SOLA».
     Que un Alfa lento siga fallando lo prueba `tools/prueba_prisa.py`.
   - 1.7.2: antes de abrir una versión, `python -I -X utf8 tools/leer_juego.py` dice qué pasó en el juego de verdad (errores, tirones, memoria, oro y
     experiencia por hora, qué páginas se usan y qué dudas siguen sin verse). Solo lee.
4. Probar en el juego con `tools/instalar.py --aplicar` (con WoW cerrado).
5. `python -I tools/empaquetar.py` → `paquetes/Alfa-<versión>.zip`.
6. Commit "Alfa <versión>", etiqueta `git tag -a v<versión> -m "Alfa <versión>"` y `git push --follow-tags`.
7. Subir el zip a CurseForge (Beta o Release) con las notas del `CHANGELOG.md`, y crear la versión en GitHub (Releases) con el mismo zip **y `paquetes/Instalar-Alfa.exe`** (`python -I instalador/construir.py`). El enlace del instalador apunta siempre a la última versión publicada, así que las dos cosas tienen que ir en cada una.
8. Avisar a la manada: `python -I tools/anunciar.py version <versión>` publica el póster de la versión en #wow-addon-alfa-actualizaciones del Discord de La Jauría con el bot Jesus GPT (sin menciones). Antes, escribir `docs/anuncios/<versión>.json` y revisarlo con `--vista` (no publica, no lee la clave ni usa la red). Para publicar necesita `tools/anunciar_local.json`, que no se sube a git.
   - **Desde la 1.7.0, formato 2:** una tarjeta de 1080×1080 por frente (mira `docs/anuncios/1.7.0.json` y la ayuda de `tools/cartel.py`): `titulo`, `subtitulo`, `fondo` (de `marca/fondos/`), `capturas` (una o dos ventanas de Alfa, del banco), `llamada` (el globo y el botón que señala) y `alt` (lo que oye quien no ve la imagen). Van todas en un solo mensaje. Las versiones de antes (tema y cuatro puntos con ícono) siguen saliendo igual.
   - Con la versión ya en `tools/alfa.json` y armada: `python -I tools/cartel.py <versión> --repintar` saca las capturas otra vez y dibuja `paquetes/anuncio-<versión>-N.png`. Se niega si una captura es de otra versión, si un texto no cabe, si no se lee sobre el fondo o si el botón señalado no está. `--revisar` solo revisa; `--propuestas` saca los dos estilos.
   - Verlas una por una antes de publicar, y que un fondo nuevo cumpla `docs/LEGAL.md` («Los carteles»).
   - **Galería de CurseForge:** `python -I tools/galeria.py --revisar` dice qué imágenes son viejas; `--repintar` las pinta con lo de hoy en `paquetes/` y deja hojas de «antes / ahora» en `paquetes/galeria-comparar/`, sin tocar lo publicado; lo que guste entra con `--capturas paquetes/galeria-capturas --solo N,...` (`--estilo dorado|verde`, con la cara de los carteles).
