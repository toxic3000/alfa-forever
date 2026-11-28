# 1.4.4 — área nucman (Núcleo, Bienvenida, La Jauría): arreglos de la revisión de la 1.4.3

Prueba: `tools/banco/prueba_144_nucman.lua` (8 pasos). Con el código de ahora: 0 errores.
Con HEAD (v1.4.3), `tools/falla_antes.py`: **sí falla** en los 8 pasos (19 errores).

Todos los hallazgos eran reales.

## 1. `/alfa seguro` no apagaba lo nuevo de la 1.4.3 (real)

`tools/llegadas.py` juntaba todas las palabras de cada versión, también las de textos y comentarios («encargos» de un texto de Lya de la 1.3.x, «montura», «animo», «jefes», «logros», «voz» eran nombres del código mucho antes de ser ajustes). Arreglo en dos partes:
- Antes de juntar palabras se quitan comentarios y los textos (una cadena que no parece nombre); las cadenas tipo nombre (`"encargos"`, `"manada.encargos"`) se quedan. En `tools/parches.py` se quitan los comentarios de Python y cada cadena se lee como Lua.
- Un ajuste que hoy sale de un `A.RegisterDefaults(<módulo>, { clave = ... })` se busca en los RegisterDefaults **de ese módulo** en cada versión (el módulo sale del primer argumento: `"inicio"`, o `ID`/`M.ID` resuelto con `local ID = "x"`, `M.ID = "x"` o `D.ID = ID` de la carpeta). Así `manada.logros` (de la 1.2.9) no se confunde con `lya.logros` (1.4.3).

`src/Alfa_Nucleo/Llegadas.lua` regenerado (con `dist-nucman`): la 1.4.3 ahora trae `manada.encargos`, `inicio.montura`, `lya.animo`, `lya.descanso`, `lya.jefes`, `lya.logros`, `nucleo.voz`, y además `manada.papel` y `rutas.montura` (también nuevos de la 1.4.3, revisado contra v1.4.2). Revisé las 29 rutas de la 1.4.3 una por una contra `git grep v1.4.2`: ninguna vieja pasó a la 1.4.3. De paso, ~35 ajustes que antes salían como «de antes de la 1.3.0» ahora tienen su versión (p. ej. `bolsas.candado` 1.3.8, `nucleo.avisos.*` 1.3.9, `mazmorras.intentos` 1.4.2, `comodidades.conexiones` 1.4.2), y `acomodar.conMayus` pasó de 1.3.7 a 1.4.0 (donde de verdad llegó).

Ojo: con `tools/alfa.json` en 1.4.4, `/alfa seguro` usa `N.VersionBase()` = 1.4.4, que aún no tiene lista: hay que correr `tools/llegadas.py` al cerrar la 1.4.4 (como ya dice CLAUDE.md).

- ES: «Modo seguro» (/alfa seguro) ahora sí apaga todo lo nuevo de la versión, también los encargos, la montura de Hoy, el ánimo, el descanso, los jefes y los logros de Lya, y la voz.
- EN: Safe mode (/alfa seguro) now really turns off everything new in the version, including crafting requests, Today's mount tip, Lya's mood, rest, bosses and achievements, and read-aloud.

Archivos: `tools/llegadas.py`, `src/Alfa_Nucleo/Llegadas.lua` (generado).

## 2. «Solo lo básico» y Dos pantallas (real)

`N.BASICO` ponía `pantallas.activo = false` sin llamar `Es.Apagar`: el mundo y la interfaz seguían movidos y la ventana estirada no volvía. Arreglo: «Solo lo básico» (y el perfil `JAURIA-BASICO`, que usa `N.BASICO`) ya no toca Dos pantallas: es una decisión de tu pantalla, no un aviso de más, y así «Deshacer» tampoco deja el ajuste a medias. Además `N.SoloLoBasico()` espera al fin de la pelea si se pide en combate (los dos botones de `Alfa_Bienvenida/Pagina.lua` lo llaman directo; el comando ya esperaba).

- ES: «Solo lo básico» ya no deja tu pantalla a medias si usas Dos pantallas (se queda como la tienes), y si lo tocas en plena pelea lo hace al terminar.
- EN: "Just the basics" no longer leaves your screen half-changed if you use Two screens (it stays as you have it), and if you tap it mid-fight it waits until the fight ends.

Archivo: `src/Alfa_Nucleo/Seguro.lua`.

## 3. «Busco mentor» borraba a los demás (real)

`U.Podar(piden, BUSCAR)` borra toda entrada que no sea número, y en `piden` son tablas. Arreglo: `U.Podar(t, edad, ahora, campo)` (nuevo 4.º argumento: la hora va en `x[campo]`), y Mentor poda con `"at"`.

- ES: Si varios lobos de tu hermandad buscan mentor a la vez, ya los ves a todos (antes solo quedaba el último).
- EN: If several wolves in your guild look for a mentor at once, you now see all of them (before, only the last one stayed).

Archivos: `src/Alfa_Manada/Util.lua`, `src/Alfa_Manada/Mentor.lua`.

## 4. Un encargo nuevo borraba todos los vigentes (real)

Mismo error con `U.Podar(pedidos, VIGENCIA)` al llegar al tope (30). Arreglo: se poda por `at` y, si sigue lleno, se quita solo el más viejo.

- ES: Los encargos de la manada ya no desaparecen todos de golpe cuando llegan muchos.
- EN: Pack crafting requests no longer all vanish at once when many arrive.

Archivo: `src/Alfa_Manada/Encargos.lua`.

## 5. Encargos sin freno (real)

Cada `1e|?` corría `En.Mios` (recorre tus recetas), repintaba y podía avisar. Arreglo: freno por remitente (`CADA_OIDO` = 5 s, como el Tablón); la tarjeta «X busca quién le haga…», una vez cada 120 s por remitente (`CADA_AVISO`); el mismo encargo otra vez no repinta; en combate no se busca nada: se guarda y se contesta al terminar (`N.FueraDeCombate("manada.encargos")`).

- ES: Si alguien manda su encargo muchas veces seguidas, Alfa te avisa una sola vez; y en plena pelea espera a que termines.
- EN: If someone sends their request many times in a row, Alfa tells you only once; and mid-fight it waits until you're done.

Archivo: `src/Alfa_Manada/Encargos.lua`.

## 6. «Volver como estaban» restauraba otro respaldo (real)

`Rs.AlMigrar` guardaba la posición del respaldo; con la lista llena, otro respaldo corre las posiciones. Arreglo: el aviso guarda el respaldo mismo; `Rs.Restaurar` acepta el número o la tabla (`Rs.Posicion(r)` la busca al clicar y al aceptar la pregunta; si ya no está, «Ese respaldo ya no está.»). Igual para el aviso de «ajustes vacíos» y su fila en Diagnóstico. `Rs.ultimaMigracion` ahora es el respaldo (nadie lo leía como número).

- ES: «Volver como estaban» después de una actualización restaura justo la copia de antes, aunque se hayan hecho respaldos nuevos.
- EN: "Go back to how they were" after an update now restores exactly the copy from before, even if new backups were made since.

Archivos: `src/Alfa_Bienvenida/Respaldos.lua`, `src/Alfa_Bienvenida/Diagnostico.lua`.

## 7. «Lo que me perdí» juntaba todos los «Listo» (real)

La regla de la 1.4.3 (mismo título y origen = el mismo aviso puesto al día) se aplicaba también sin origen. Arreglo: solo con origen. `prueba_137c_bugs.lua` sigue pasando (los avisos del Kit siempre traen origen).

- ES: «Lo que me perdí» ya no junta en uno avisos distintos que se llaman igual.
- EN: "What I missed" no longer merges different notices that share a title.

Archivo: `src/Alfa_Nucleo/Momentos.lua`.

## Menores

- `Alfa_Manada/Logros.lua` (`Lo.Ayudar`): comentario corregido (qué suma, qué es `que` y el freno de 1 min por ayuda y lobo).
- `Alfa_Manada/Hazanas.lua`: «Diez compañeros de caza» cuenta solo a quien cazó contigo (`veces > 0`), no a quien solo tiene nota.
  - ES: La hazaña «Diez compañeros de caza» ya solo cuenta a quien de verdad cazó contigo.
  - EN: The "Ten hunting companions" feat now only counts people who actually hunted with you.

## Escenas corridas (con `dist-nucman`, sin errores)

prueba_144_nucman, prueba_143_manada, prueba_143_nucleo, prueba_143_uxb, prueba_142_social, prueba_140_pantallas, prueba_140_pulido, prueba_140_interfaz, prueba_140_bugs, prueba_138_pantallas, prueba_137c_bugs (todos los casos), prueba_133/132/131/130_manada, prueba_129_nucleo; `revisar.py` y `humo.py` limpios. (`prueba_ajustes.lua` suelta falla en «barrasGrifos», como siempre: va por `prueba.py`.)

## Para CLAUDE.md

- **1.4.4 (nucman):** `U.Podar(t, edad, ahora, campo)`: con tablas, pasa el campo de la hora (`"at"`); sin campo borra toda entrada que no sea número. `tools/llegadas.py` junta palabras solo del código (sin comentarios ni textos) y un ajuste de `A.RegisterDefaults(<módulo>, {...})` se busca en los de su módulo en cada versión. Un aviso que se clica después guarda la tabla, no su número en una lista que corre (`Rs.Posicion`). «Solo lo básico» no toca Dos pantallas y espera al fin de la pelea.

## Que Toxic pruebe en el juego

- `/alfa seguro` dos veces (en la 1.4.4 ya cerrada, tras `tools/llegadas.py`).
- Con Dos pantallas puesto, Ajustes > Estilo y sonido > «Solo lo básico»: la pantalla se queda como estaba.
