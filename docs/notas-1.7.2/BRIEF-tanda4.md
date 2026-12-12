# Brief de la tanda 4 de la 1.7.2 (12/12/2026): menos ruido, oro y limpieza

El plan es `docs/PLAN-1.7.2.md` (puntos 36 a 50). **Todas las reglas de `BRIEF-tanda3.md` valen aquí** (pruebas que fallan primero,
sin commit ni instalar, textos, legal, juego, Lua 5.1, WTF de solo lectura, 3 hilos como mucho). Cambia esto:

- **Tu carpeta de armado:** `ALFA_DIST=dist172-<equipo>`. Nunca `dist/` ni `dist-172base` (la base es la 1.7.1).
- **Notas:** `docs/notas-1.7.2/tanda-4-<equipo>.md`. Textos: `docs/notas-1.7.2/textos4-<equipo>.json`.
- **Temporales:** `C:\Users\FER15\AppData\Local\Temp\claude\s\569044986493\scratchpad\t4-<equipo>`.
- **El punto 41 no se hace:** espera el sí de Toxic. Nadie mueve, esconde ni quita un ajuste, un botón o una página.
- **Menos es más, de verdad:** esta tanda es para quitar ruido. Ningún aviso, ventana, ajuste ni página nuevos.
- La memoria al entrar está en 55,9–56,1 MB con tope de 56,36 (`prueba_150_carga_entrada.lua`): lo nuevo en Lua, mínimo.
- Lo que se mide antes y después, con la misma herramienta y el mismo caso. Si la base no coincide con la del plan, se dice.

| Equipo | Puntos | Archivos suyos |
|---|---|---|
| coordinador | 36, 37, 38, 39, 40, 44, 45 | `Alfa_Nucleo/Momentos.lua`, páginas y textos de los módulos, `tools/mensajes.json`, `claves.json`, `botones.json` |
| oro | 42, 43, 46 | `Alfa_Nucleo/Confirmar.lua`, `Alfa_Rutas/Confirmar.lua`, `Alfa_Rutas/VueltaOro.lua`, `Alfa_Comercio/Sondas.lua`, `Subasta.lua`, `Alfa_Manada/Censo.lua` y `GruposJuego.lua` (solo su `PorProbar`), `Alfa_Mazmorras/Contraste.lua` |
| herramientas | 47, 48, 49, 50 | `tools/*.py` nuevos, `tools/prueba.py`, `tools/escena.py`, `tools/banco/run.py`, `Alfa_Nucleo/Uso.lua` (o donde viva `N.Uso`) |

## De dónde salen las bases
- **42:** lo que pide `/alfa confirmar` (todos los `N.PorProbar`, 12 entre Comercio, Enciclopedia, Manada, Mazmorras, Núcleo y Rutas). Lo guardado está
  en `AlfaNucleoDB.confirmar` del WTF de Toxic. La meta no es esconder dudas: es que cada una se marque sola con lo que pasa al jugar. La que solo
  resuelve el ojo se queda como pregunta, y la que ya no haga falta se retira diciendo por qué.
- **43:** `Alfa_Rutas/VueltaOro.lua` y `N.PorProbar` «ruido.vueltaOro». Aquí: que la comparación se guarde completa y bien (lo prometido, lo ganado, los minutos,
  por qué se cortó), probada con vueltas simuladas, y que la cifra que promete salga de ahí cuando haya vueltas tuyas. El ±30 % solo lo dirá el juego.
- **46:** `Alfa_Comercio/Subasta.lua:141`: recorre `minimo` con `pairs` cediendo a la mitad. Busca también los demás `pairs` que ceden sobre una tabla que otro
  puede escribir (la regla está en `CLAUDE.md`, 1.4.4) y, si se puede, que `tools/trampas.py` los vea.
- **47:** `N.Uso` (1.7.0) cuenta visitas y clics en la cuenta. No se quita nada: es el informe de qué se toca y qué no, con cuántos días hay medidos.
- **48:** `python -I -X utf8 tools/leer_juego.py` (nombre tuyo si hay uno mejor): en menos de un minuto y solo leyendo, un resumen en español claro de lo que guardó su juego:
  versión y sesiones, errores y bloqueos nuevos (por versión), tirones y memoria (`Medidas`), oro y experiencia por hora, lo de `confirmar`, lo aprendido y el
  uso. Sin nombres de otros jugadores en la salida. Revisa `tools/aprende.py` y `tools/mapas.py`, que ya leen esos archivos.
- **49:** `tools/prueba.py`: ~760 s con 8 a la vez (16 hilos en la PC). Mide qué escenas pesan y qué fases van solas en fila. Las fallas falsas: topes de tiempo
  que se pasan cuando la PC está ocupada. Un tope de velocidad tiene que seguir fallando cuando Alfa se vuelve lento: **no subas topes para que pasen**; repite
  sola la que falló por tiempo, o mide trabajo en vez de reloj. Ninguna escena se quita para ganar tiempo.
- **50:** un personaje de nivel 1 recién creado, cuenta sin datos de Alfa: los primeros 10 minutos en el banco fiel (`prueba_150_*primeros*`, la serie 1.5.0 trae
  «primeros 15 minutos»). Cuenta cada mensaje, globo de Lya, anuncio y ventana que sale sin que él toque nada, con su segundo. Meta: 3 mensajes y 1 ventana. Si pasa,
  di cuáles sobran y cómo los juntarías; arréglalo solo si es un cambio chico con los sistemas que ya hay (`N.AlLibre`, `N.Suceso`, `N.Entrando`).
