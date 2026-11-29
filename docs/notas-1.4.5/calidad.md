# 1.4.5, área calidad

Prueba: `tools/banco/prueba_145_calidad.lua` (4 pasos). Build: `ALFA_DIST=dist-calidad`.

## Mejoras

### 26. La galería sin nombres inventados
- `tools/banco/galeria143.lua`: ya no le inventa a la zona 2521 el nombre «Isla de Zephras». Para la captura de «Un plan para conseguirlo», `Llevar.Puntos` solo deja zonas que el banco conoce con su nombre real del juego (`BANCO_ZONAS` de `api.lua`); la de más nodos sale ahora **Mulgore**.
- Imagen nueva: `tools/banco/shot-143-conseguir.png` → `curseforge/galeria/71-143-conseguir.png` y `docs/web/img/71-143-conseguir.jpg` (960 px, JPG 82). Solo se rehízo esa imagen (con las funciones de `tools/galeria.py`), sin tocar las otras.
- CHANGELOG: — (galería, no es del juego). Si hace falta: «La imagen del plan para conseguirlo ya no muestra una zona con nombre inventado.» / «The "plan to get it" picture no longer shows a zone with a made-up name.»

### 27. `tools/galeria.py` nunca borra imágenes
- Antes borraba cada imagen que ya no salía de `VISTAS` ni enlazaba `curseforge/descripcion.md` (en la 1.4.4 hubo que restaurar 7 a mano). Ahora no borra nada: las que sobran se quedan y sale `AVISO: N imágenes viejas ... se quedan (bórralas a mano si de verdad sobran): ...`.
- Cuenta como enlazadas también las de `README.md`, `CHANGELOG.md`, `docs/anuncios/*.md` y `docs/web/**/*.html` (la web usa la copia JPG con el mismo nombre).
- `nombre_de(archivo)`: el nombre de la imagen sin su número (lo usa el bucle y el aviso).
- Probado en una copia de la galería con una imagen de sobra: se queda y se avisa.

### 28. `SetScale` de verdad en el banco (opt-in: `BANCO_ESCALA`)
- `tools/banco/mock.lua`: con `BANCO_ESCALA = true` en la escena (o `BANCO_ESCALA=1` en el entorno), cada marco mide en sus unidades como en el juego: `GetRect/GetLeft/GetWidth/...` dan lo de la pantalla dividido entre su escala efectiva; las anclas se desplazan en sus unidades; `GetEffectiveScale` = su escala por la de cada padre (se corta en `SetIgnoreParentScale(true)`); `SetScale(0)` o algo que no es número es un error. Sin la variable, todo como antes (`GetEffectiveScale` = 1).
- Ayudantes: `RECT_PANTALLA(f)` (rectángulo en la pantalla), `ESCALA_EFECTIVA(f)`, `ESCALA_REAL()`; `IsIgnoringParentScale`.
- `tools/banco/dump.lua` (cambio compatible): dibuja con `RECT_PANTALLA` y la letra multiplicada por la escala; sin la variable da lo mismo que antes.
- Pendiente: `raton.lua` (solo se podía agregar) sigue usando `GetRect`: con `BANCO_ESCALA` y un marco escalado, el barrido del ratón mide en las unidades del marco.
- **Corrida de todas las escenas con `BANCO_ESCALA=1`** (`tools/prueba.py` en `dist-calidad`, 379 s): de ~180 escenas, **2 cambian por la escala** (cada una pasa sin ella):
  - `prueba_143_nucleo.lua` paso 81 («al cambiar el tamaño la ventana se movió»): la prueba compara `GetCenter()` en las unidades de la ventana antes y después de `SetScale`; `K.PonerEscalaVentana` sí conserva el centro en la pantalla (`RECT_PANTALLA` igual). Es la prueba, no el código: con escala real debe comparar en pantalla.
  - `prueba_140_pantallas.lua` (2 pasos, 4 revisiones): mide `UIParent:GetWidth()` y `GetLeft()` del escritorio en pixeles con la escala de la interfaz puesta (`ESCALA_AUTO`); con escala real esas medidas salen en unidades de la interfaz. Para quien lleve el Escritorio: revisar si las cuentas de `Escritorio*.lua` asumen escala 1.
  - `prueba_botones.lua` se cortó a los 300 s con 8 escenas a la vez; sola y con escala pasa (762 botones, 0 errores, 169 s): medir con escala recorre los padres y es más lento.
  - Lo demás que falló en esa corrida falla igual sin escala (`prueba_137b_bugs.lua`: un secreto en `Alfa_Mazmorras/SalasManada.lua:217`, de otra área; `prueba_140_control.lua` por tiempo, y `prueba_143_lya.lua`, que sola pasa).
  - Por eso queda opt-in: una escena nueva que mida escalas pone `BANCO_ESCALA = true`.

### 29. Hojas de traducción para el Discord
- `docs/revisores/<lengua>-1.4.csv` (7 lenguas, 2 067 textos de la serie 1.4 cada una) y `docs/revisores/LEEME.md` (cómo repartirlas, cómo meterlas y el mensaje en inglés para quien revisa).
- `tools/revisores.py exportar ... --carpeta docs/revisores --nombre 1.4` (opciones nuevas, compatibles). `docs/IDIOMAS.md` lo menciona.

### 30. `tools/revisar.py`: valores truncados
- Nuevo `revisar.truncados()`: falla con `local a, b = X and f()` (o `f() or g()`, o la asignación sin `local`) en `src/` y `motor/`: una sola expresión con `and`/`or` de nivel cero y una llamada → solo llega el primer valor. Sigue la expresión por varias líneas si hay paréntesis abiertos. Una línea que de verdad lo quiere lleva `-- revisar: ok`.
- **Encontró 2 errores reales** (con HEAD/v1.4.4 falla en los dos; arreglados con `if X then a, b = f() end`):
  - `src/Alfa_Bolsas/Ranuras.lua:119`: el nivel de objeto en las ranuras del personaje solo recibía el rojo del color de su calidad (verde y azul en blanco).
  - `src/Alfa_Builds/Pagina.lua:905`: «Tus flechas de mejora no usan tu plan» decía siempre «Ahora usan: automático» aunque usaras otros pesos.
- CHANGELOG: «El nivel de objeto en las ranuras de tu personaje vuelve a salir del color de su calidad.» / «Item level on your character's slots is shown in its quality colour again.» — «Talentos: el aviso de las flechas de mejora dice bien qué pesos usan ahora.» / «Talents: the upgrade-arrow notice now names the weights they really use.»

### Fase 1 de `docs/PLAN-SIN-POLESTAR.md`
- `tools/sin_polestar.py` escribe `docs/SIN-POLESTAR-INVENTARIO.md`; `--contar` solo da el número. Cuenta por texto (aproximado):
  1. usos del motor desde `src/` (`A.*`, `Alfa.*`, `N.A.*`, alias `local C = A.Compat`, accesores del módulo como `M.Codex()`/`QD()`, y `M.Motor("Engine")`), por parte, por módulo y por función; y lo que `src/` escribe en `A.*`;
  2. `motor/`: archivos nuevos vs. los que reescriben uno de Polestar (`motor/BASE.json`) y sus usos de `ns.*`;
  3. los parches de `tools/parches.py` (193 + 3 agregados) por archivo y por parte;
  4. **datos para la fase 2**: funciones de Codex, QuestDB, ItemDB, Lookup, Nav, Dungeons, Guides, Levels, Search y Names que llama Alfa, con los campos que lee de lo que devuelven, más los campos que arma cada `decode*` del Codex del motor.
- Hoy: **POLESTAR ≈ 10 000 usos** (src ≈ 6 270, motor/ ≈ 3 520, parches 196, archivos reescritos 16). El plan decía «≈700 usos de A.*»: esa cuenta no tenía los alias, los accesores ni el núcleo del motor (eventos, ajustes, tiempos: ≈2 300 de los de src).
- `tools/prueba.py` imprime `POLESTAR: N usos (...)` antes de `TIEMPO:`; es informativa, nunca falla.
- No se borró nada de Polestar.

## Lo que no se pudo
- `raton.lua` con escala real (ver 28). `prueba_145_calidad.lua` prueba la escala con marcos propios y la ventana de Alfa; no hay aún una prueba de pestañas o barras de otro módulo que la use (cada área puede poner `BANCO_ESCALA = true` en su escena).
- El inventario de Polestar es por texto, no un analizador: un alias reutilizado puede caer en otra parte; vale para medir avance, no como lista exacta.

## Líneas para CLAUDE.md
- **1.4.5 (calidad):** banco con escala real opt-in: `BANCO_ESCALA = true` (o en el entorno) → `GetRect` y compañía en unidades del marco, `GetEffectiveScale` de verdad, `RECT_PANTALLA(f)`/`ESCALA_EFECTIVA(f)` (mock.lua; dump.lua dibuja en pantalla). `tools/revisar.py` falla con `local a, b = X and f()` (`revisar.truncados()`, se salta con `-- revisar: ok`). `tools/galeria.py` ya no borra imágenes: avisa. Hojas de traducción en `docs/revisores/` (`revisores.py exportar --carpeta --nombre`). Sin Polestar fase 1: `tools/sin_polestar.py` → `docs/SIN-POLESTAR-INVENTARIO.md`, línea `POLESTAR: N usos` en `prueba.py` (informativa); correrlo al cerrar cada versión para ver cuánto baja.

## Qué probar en el juego
- Personaje (C): el número de nivel de objeto en cada ranura sale del color de su calidad (verde, azul, morado), no blanco.
- Ajustes > Talentos, con un plan sin pesos activados: «Ahora usan: …» dice el nombre de los pesos que usa el juego, no siempre «automático».
