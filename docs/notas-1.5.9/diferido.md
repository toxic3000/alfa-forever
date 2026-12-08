# 1.5.9 — Equipo 1 (diferido): entrar más rápido

Carpeta: `dist159-diferido`. «Antes» = el mismo árbol armado sin nada de esto, en `dist159-diferido-antes`
(`ALFA_SIN_DIFERIR=1 ALFA_SIN_JUNTAR=1 ALFA_DIST=dist159-diferido-antes python -I tools/build.py`).

## Lo más importante: lo que tarda en frío es ABRIR ARCHIVOS, no compilar

El dato del juego (1.5.8: 3 868-4 749 ms en frío, 455-480 ms tras `/reload`) se explica con una medida en esta PC (solo
lectura, una vez por archivo, con las carpetas sin abrir desde hacía días; NVMe):

| Qué se leyó | Archivos | KB | En frío | Otra vez (caliente) |
|---|---|---|---|---|
| Lo instalado en el juego el 07/12 (es la **1.4.6**) | 782 | 14 930 | **4 689 ms** | 108 ms |
| La 1.5.9 sin juntar (`dist159-diferido-antes`) | 716 | 11 724 | **3 791 ms** | 106 ms |

La mediana es **5,4-5,9 ms por archivo** y los KB casi no cuentan. Compilar todo Alfa son ~380 ms, y diferir el 1,5 MB del
plan ahorraría ~45: **el número de archivos pesa diez veces más que el código**. El análisis de H4 no tenía ese dato; con
él, lo primero fue abrir menos archivos. (Que sea el antivirus revisando cada archivo es lo probable, no lo medí: no quise
tocar su configuración.)

## Qué hice

### 1. Un solo archivo de código por addon (`tools/juntar.py`, nuevo; lo llama `build.py` al final)
- Cada addon con 2 archivos `.lua` o más sale con un **`Junto.lua`** con todos, en el mismo orden (siguiendo `Base.xml` y
  `Viaje.xml`), y su `.toc` carga solo ese. Los `.toc` de `src/` y `motor/` **no cambian**: se programa igual que siempre.
- Cada archivo va como texto (sin comentarios ni sangría, con **las mismas líneas**) y `Junto.lua` lo compila con su nombre
  de siempre (`@Interface/AddOns/Alfa_Rutas/Motor.lua`): `/alfa errores`, la pila y el Lobo Malo dicen el mismo archivo y
  la misma línea. Si un archivo truena, los demás siguen, como los carga el juego.
- Los casi puro texto (`Alfa_Datos`, el inglés, las frases de Lya; 44) van como código, para no leer su texto dos veces:
  en esos un error diría `Junto.lua:línea`. Son datos generados o listas de frases.
- Los originales **se quedan en la carpeta** (con sus comentarios y su licencia): el juego no los abre y ahí está la línea
  que dice un error. `ALFA_SIN_JUNTAR=1` arma como antes.
- Vale también para los paquetes a pedido: `Alfa_Datos` y `Alfa_Viajes` (9 archivos cada uno) se abren ya de un golpe.

### 2. Código diferido, H4 (`tools/diferidos.py` y `src/Alfa_Nucleo/Diferido.lua`, nuevos)
23 grupos, 33 archivos, 710 KB de código. La lista es `GRUPOS` en `tools/diferidos.py`, con su porqué:
- **Lya**: `lore` (Lore, LoreMas), `saberes`, `loreMisiones`. **Builds**: una por clase y la página de Talentos.
- **Rutas**: los bloques de su página, «¿Qué quieres hacer?», restablecer, recoger, quien arma las guías de oficio y
  Pesca, y «Consíguelo». Ni un toque a `Motor*.lua` ni `Guias.lua`.
- **Bienvenida**: el asistente de configuración; los paneles, el editor y el asistente de Dos pantallas. **Pesca**: cinco
  pestañas de su ventana.

Cómo se arma solo: lo que un grupo exporta (`M.X`) se compila la primera vez que alguien lo lee (un `__index` en el espacio
del módulo, que se quita al armar todo); lo que otro archivo captura al cargar va en «tablas»; `N.Diferido.Proxi` para una
tabla de un archivo que sí carga. `N.Diferido.Estado()` dice qué se armó, cuándo y **quién lo pidió** (`por`).

De paso salió un error viejo: `Alfa_Bienvenida/Asistente.lua` ponía `M.Acomodar` (una función) y `Acomodar.lua` la pisaba
con su tabla; nadie la usaba por ese nombre y se quitó.

### 3. Los guardianes
- `revisar.py` y `prueba.py` (toque fino, `juntar.para_prueba`): **cada pedazo de cada `Junto.lua` y cada texto diferido
  da exactamente el mismo bytecode que su archivo** (con sus líneas); el orden es el del `.toc`; un `Junto.lua` de mentira
  corrido con los 5 formatos de pila que puede dar el juego; que nada diferido registre algo al cargar ni otro lo capture;
  y **«ARCHIVOS AL ENTRAR»** con tope de 110.
- `humo.py` arma también los 23 grupos. `tools/compilar.py` (nuevo) mide lo que cuesta compilar al entrar.

## Antes y después

| | Antes | Después |
|---|---|---|
| **Archivos que el juego abre al entrar** | **725** | **84** |
| KB que lee al entrar | 11 732 | 8 612 |
| Abrirlos en frío (a 5,4 ms, la mediana medida) | 3,8 s medidos | **~0,45 s (calculado)** |
| Abrirlos calientes (`/reload`) | 106 ms medidos | ~12 ms (calculado) |

**Lo «calculado» falta verlo en el juego**: aquí no puedo vaciar la caché del disco sin reiniciar la PC de Toxic.

## La prueba que falló antes
`tools/banco/prueba_159_diferido.lua` (15 pasos): con HEAD falla («abren más de un archivo: Alfa 49, Alfa_Bienvenida 30…»
y «no existe AlfaNucleo.Diferido»); hoy, 0 errores. Corre el `Junto.lua` tal cual lo corre el juego
(`BANCO_JUNTO_REAL=1`).

## Lo que no se hizo, y por qué
- **La Enciclopedia** (Ventana, Fichas; 136 KB): son ~20 cambios en 7 archivos (todo lo que le avisa a la ventana con
  `if M.alCatalogo then…` la armaría solo) para ~4 ms. Arriesga más de lo que da.
- **Perfiles, Diagnóstico, Reporte, Acomodar, Teclas, Pasos, Escritorio.lua, Biblioteca, Planes, Oficios.lua**: registran
  comandos, migraciones, eventos o el manejador de errores al cargar; partirlos en talón y cuerpo ahorra ~1 ms cada uno.
- Con el dato de los archivos, seguir difiriendo ya no es lo que hace entrar rápido.
