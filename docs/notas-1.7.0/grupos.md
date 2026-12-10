# 1.7.0 · Frente G: grupos (G1 a G7, E12, C11 y C12)

Equipo grupos, 10/12/2026. Armado en `dist170-grupos`. Sin commit, sin instalar y sin publicar.
Todo lo de aquí se probó en el banco (el juego simulado). **Nada se ha visto todavía en el juego**: lo que falta
por confirmar ahí está en «Lo que Toxic prueba».

## Qué cambió, con su medida

| Punto | Antes | Ahora | Prueba | ¿Falla con HEAD? |
|---|---|---|---|---|
| G1 Botón de la manada en el rastreador | No había camino de «quiero grupo» a invitar | **2 clics** (botón, «Invitar») | `prueba_170_rastreador_manada` | Sí |
| G1 Aviso «X también hace Y» | Uno por cada lobo y misión | **0** (lo reemplaza el botón) | `prueba_127_manada` | Sí |
| G2 Ventana «Cazan contigo» | No existía | Nombre, nivel, idioma, distancia o zona, avance y «+N misiones más contigo» | `prueba_170_buscador` | Sí |
| G3 Pregunta a la red | No existía | **1 mensaje por clic**, 0 en 15 min sin tocar nada | `prueba_170_buscador` | Sí |
| G4 Tu grupo bajo cada objetivo | 0 objetivos con el avance del grupo | «Ana 5/8 · Leo 8/8» y «A Ana le faltan 3» | `prueba_170_grupo_rastreador` | Sí |
| G5 Herramientas de líder | No existían | «¿Todos listos?», «Pasar el mando» y «¿Salir del grupo?»; **0 acciones bloqueadas** en el banco | `prueba_170_lider` | Sí |
| G6 Anunciar | No existía | A los lobos de tu zona, o el texto escrito en tu chat; **0 mensajes enviados solos** | `prueba_170_buscador` | Sí |
| G7 Buscador de grupos del juego | No se sabía si sirve | **Solo la sonda** en `/alfa confirmar`; no hay nada a la vista | `prueba_170_grupos_juego` | Sí |
| E12 El % en el rastreador | Solo en el clic derecho | «Lo suelta un enemigo de nivel 2 · aprox. 80 %» en cada misión que pide juntar y tiene dato | `prueba_170_rastreador_pct` | Sí |
| C11 Letra `q` en `docs/RED.md` | Decía «libre» | Dice «reservada» (la usa `prueba_140_social`) | `red.py --revisar` | No aplica |
| C12 Guarida abierta | Invitaba **sin clic** | Sale «X pide entrar a tu guarida» con «Invitar» | `prueba_124`, `prueba_129_manada` | Sí |

## Cómo quedó cada cosa

- **La red (G3).** Dos letras nuevas: `m` pregunta y `n` contesta, siempre por susurro oculto. Una búsqueda cada 30 s;
  cada quien contesta a la misma persona una vez cada 30 s y como mucho 10 veces en 5 min, con una espera al azar de
  0,5 a 4 s. Nunca en instancias y solo a tu facción. El idioma va al final: un Alfa viejo lo ignora.
- **Quién contesta.** Solo quien comparte con la manada y tiene «Cazar juntos» prendido. «Lo que compartes» ya dice qué
  sale: avance, nivel, zona e idioma; nunca el lugar exacto.
- **Líder (G5).** `/readycheck` y `/promote` van con botón seguro, porque el juego no deja que un addon los llame. El
  botón seguro se pone al pasar el ratón y solo fuera de combate.
- **Guaridas (C12).** El clic del anfitrión vale 28 s. Quien pide espera 30 s antes de probar con otro.

## Dos errores que encontré al final

1. **El pie de la ventana se encimaba** (aviso del coordinador). «Buscar otra vez (28 s)» crecía sobre «Dejar de
   buscar». Ahora cada botón mide lo que pide su texto, aparta desde el principio el lugar de la cuenta más larga (nada
   brinca al bajar) y, si los tres no caben, la ventana se ensancha. El paso nuevo de `prueba_170_buscador` lo revisa en
   los 8 idiomas con la cuenta corriendo y falla con la ventana de antes (26 px en alemán).
2. **Dos cuadritos en el renglón del %.** Un punto medio se rompió al guardar `DeDonde.lua` y salía «nivel 2 ▯94▯83
   aprox. 80 %». Ni `revisar.py` ni mi prueba lo veían; salió al mirar la captura. `prueba_170_rastreador_pct` ahora
   falla con cualquier carácter de control. Revisé `src`, `motor`, `textos`, `tools` y estas notas: no hay otro.
   **Propuesta:** que `revisar.py` lo busque en todo el proyecto (no lo toqué, es de todos).

## Cambios honestos

- **G7 no es una función, es una pregunta.** La sonda solo lee: no busca ni crea grupos. Si T4 dice que no, se quita.
- **Guarida abierta es menos automática que antes**: ahora pide tu clic. Es a propósito (regla 7).
- **Con versiones viejas:** un Alfa 1.6.x que pide entrar a una guarida 1.7.0 no conoce «pregunto» y puede probar con
  otro anfitrión antes de que des clic. Y un anfitrión 1.6.x sigue invitando solo hasta que actualice.
- **Quien no actualice no contesta** búsquedas: al principio «Cazan contigo» puede salir vacía aunque haya lobos.
- **El nombre del enemigo** en el % sale cuando el juego ya lo conoce; si no, dice «un enemigo de nivel N».
- El % es «aprox.» mientras no tengas 10 cuerpos tuyos de esa criatura; con 10 o más dice «en lo que viste».

## Ajustes y textos

- **Ajustes nuevos: ninguno.** Botones sin efecto nuevos: ninguno (1029 probados, 0 con error, 8 sin efecto, los de
  siempre). Nada nuevo en el menú.
- **Textos:** inglés en `Alfa_Manada/Textos.lua` y `Alfa_Rutas/Textos.lua` (bloque «1.7.0 (frente G: grupos)»).
  Traducciones en `textos/<idioma>/Alfa_1.7.0-grupos.json`: 71 textos en cada uno de los 7 idiomas.
- **Retirados (5):** el aviso «%s también hace…», las tres frases de «Alfa lo invita a tu grupo» y la descripción vieja
  de «Cazar juntos».

## Archivos

- **Nuevos:** `src/Alfa_Manada/Buscador.lua`, `CazanContigo.lua`, `GruposJuego.lua`; `tools/banco/manada170.lua` (mundo
  de prueba), `galeria170_grupos.lua` y seis pruebas `prueba_170_*`.
- **Cambiados en mi área:** `Juntos`, `Guaridas`, `LoQueCompartes`, `Util` (`U.Aviso` respeta `repetir`), `Pagina`,
  `Manada`, `Red`, `Textos` y el `.toc` de Manada; `Rastreador`, `DeDonde` y `RutaGrupo` de Rutas; `tools/red.py` y
  `docs/RED.md`.
- **Fuera de mi encargo:** solo mi bloque en `src/Alfa_Rutas/Textos.lua` (8 textos) y tres pruebas viejas puestas al
  día (`prueba_124`, `prueba_127_manada`, `prueba_129_manada`), porque revisaban justo lo que G1 y C12 cambian.

## Comprobaciones

- Pruebas de grupos, Manada, red, rastreador, misiones, rutas y mapa, más `prueba_botones`: sin errores. Después de los
  últimos arreglos repetí las 19 que tocan mi área: 19 bien.
- Sin hallazgos: `revisar`, `humo`, `red --revisar`, `restringidas` (0 usos sin revisar), `trampas`, `globales`,
  `mensajes`, `ajustes_vivos`, `lenguas`, `sin_polestar`, `parecido`, `latidos`.
- `legal.py` marca 2 archivos de `Alfa_Datos_Botin` (`Grupos.lua` y `Quien.lua`): son del equipo botín, no míos.
- `lenguas.py` corrió antes de los últimos arreglos y sin `textos.py generar`: mis textos en otros idiomas solo los
  medí en el pie de la ventana.

## Capturas

En `docs/notas-1.7.0/capturas-grupos/`, con lobos inventados: `shot-170-cazan.png`, `shot-170-cazan-grupo-esMX.png`,
`-deDE.png` y `-ruRU.png` (con solo el pie traducido), `shot-170-rastreador-manada.png` y `shot-170-rastreador-grupo.png`.
Se repiten con `BANCO_CAPTURAS=<carpeta> python -I tools/escena.py galeria170_grupos.lua`.

## Al integrar

1. `textos.py generar` (sin eso, los 71 textos salen en español en los otros idiomas) y luego `lenguas.py`.
2. `python -I tools/red.py`, `mapa.py` y `llegadas.py`.
3. Volver a tomar las tarjetas de los carteles que usen «Cazan contigo»: el pie cambió.

## Lo que Toxic prueba en el juego

Hace falta otra persona con esta misma versión para los pasos 1 a 4.

1. **Buscar (3 min).** Los dos con la misma misión: clic en la huella del rastreador, o clic derecho «Buscar quién la
   hace». *Funciona si* sale su nombre, nivel y avance en unos 5 segundos, y «Invitar» lo mete a tu grupo.
2. **En grupo (3 min).** Maten algo de la misión. *Funciona si* bajo el objetivo sale su avance y cambia solo.
3. **Líder (2 min).** Pulsa «¿Todos listos?» y «Pasar el mando». *Funciona si* hacen lo suyo y `/alfa errores` no dice
   «bloqueado». Es lo que más me importa: el banco no tiene los botones seguros de verdad.
4. **Guarida (2 min).** Abre tu guarida y que la otra persona pida entrar. *Funciona si* te sale el aviso con «Invitar» y
   nadie entra hasta que das clic.
5. **El % (1 min).** Toma una misión de juntar. *Funciona si* dice quién lo suelta y su %, sin cuadritos raros.
6. **T4, el buscador del juego (2 min).** Abre el buscador de grupos del juego, busca algo y escribe `/alfa confirmar`.
   Dime qué dice la línea «buscador de grupos de Forever»: con eso se decide G7.
