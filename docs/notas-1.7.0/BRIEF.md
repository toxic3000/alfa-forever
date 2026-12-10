# Brief común de los equipos de la 1.7.0 (10/12/2026)

Toxic pidió (10/12): «no pares hasta terminar todos los puntos del plan; luego arma la versión, instálala y avísame
para probarla en el juego». El plan es `docs/PLAN-1.7.0.md`; lo ya hecho: D1-D4 (botín), la Enciclopedia que cede,
E1-E5 (`docs/notas-1.7.0/economia.md`). Cada equipo hace su frente completo, con la calidad de siempre.

## Las dudas del plan, con lo que se decidió (Toxic pidió no parar)
1. **Número:** sale como 1.7.0 e incluye lo de la 1.6.2 (no publicada).
2. **Grupos:** la distancia en yardas solo de quien comparte su ubicación; de los demás, «misma zona / otra zona». El
   número en el rastreador **reemplaza** el aviso «X también hace Y».
3. **Plano:** las paredes siguen aparcadas (M6); el plano dice «aprox.» lo que no se ha visto en el juego.
4. **Cartel:** dos propuestas (título dorado y título verde de Alfa); Toxic elige. Nada se baja de internet sin su sí:
   si no hay letra con serifa libre en la máquina, la plantilla queda lista con un lugar para ella.
5. **Fondos:** se proponen de sus capturas de `_forever_/Screenshots`, recortadas y revisadas a mano (sin nombres,
   reino ni chat); él confirma.
6. **Oficios y oro:** «Mis oficios» abre con las tres preguntas. Los siete nombres del menú no cambian.

## Reglas (las de `CLAUDE.md` siguen todas)
- **Cada mejora con su prueba que falla primero**: `tools/banco/prueba_170_<nombre>.lua` y
  `python -I tools/falla_antes.py tools/banco/prueba_170_<nombre>.lua` (debe fallar con HEAD).
- **Tu carpeta de armado**: `ALFA_DIST=dist170-<equipo>` en todo (`build.py`, `escena.py`, `falla_antes.py`,
  `globales.py`, `humo.py`…). **Nunca `dist/`** (la batería completa del coordinador corre ahí).
- **No hagas commit, no instales, no publiques.** El coordinador integra, corre `prueba.py` y hace los commits.
- **No corras** `textos.py fuente/generar`, `fabrica.py --aceptar`, `regresion.py --aceptar`, `mapa.py` ni
  `prueba.py` completo: tocan archivos de todos. Sí corre tus escenas, las viejas de tu área y los guardianes que solo
  leen (`revisar.py`, `trampas.py`, `globales.py`, `mensajes.py`, `ajustes_vivos.py`, `humo.py`, `lenguas.py`,
  `restringidas.py`, `sin_polestar.py`, `parecido.py --revisar`, `legal.py`).
- **Archivos tuyos** (ver tu encargo). Fuera de ellos, solo cambios chicos y aditivos (p. ej. una función nueva en el
  Kit), anotados en tus notas. Si otro equipo es dueño de algo que necesitas cambiar, anótalo en tus notas como
  pedido al coordinador en vez de tocarlo.
- **Textos:** el inglés va en el `Textos.lua` del módulo (bloque `-- 1.7.0 (frente X)`; si la edición falla porque otro
  equipo tocó el archivo, vuelve a leerlo). Las traducciones de tus textos nuevos, en
  `textos/<loc>/Alfa_1.7.0-<equipo>.json` (deDE, frFR, ptBR, ruRU, koKR, zhCN, zhTW; clave = el texto en español
  exacto). Para cambiar un texto viejo: `python -I tools/renombrar_texto.py "viejo" "nuevo"`.
- **Botones nuevos** que no hacen nada visible en el banco: su razón en `tools/botones.json` (edición chica).
- **Ajustes nuevos:** dilo en tus notas (el coordinador corre `fabrica.py --aceptar`). Ningún ajuste que nadie lea.
- **Nada en el menú** (los siete nombres se quedan); la franja del lobo de Inicio (`P.saludo`) no se toca. La única
  ventana nueva de la versión es «Cazan contigo» (Grupos).
- **Juego:** nada en combate (ni cargas de datos ni ventanas), `issecretvalue` antes de leer nombres o GUID en
  mazmorras, nada restringido sin botón seguro (revisa la documentación en `referencia/`), nada solo al chat
  público, todo lo que invita o escribe con el clic del jugador, nada de copiar código, arte ni datos de otros addons
  o webs.
- **Lua 5.1 en el juego** (el banco corre 5.5): nada de `goto`, enteros `//`, `<const>`.

## Lo que entregas
1. El código y las pruebas, con 0 errores en tus escenas y en las viejas de tu área.
2. `docs/notas-1.7.0/<equipo>.md`: por mejora, qué se hizo, el KPI medido (base → ahora), la prueba y si falla con
   HEAD, los cambios honestos (lo que no se pudo o se hizo distinto y por qué), ajustes y textos nuevos, archivos
   fuera de tu encargo que tocaste, y **lo que Toxic debe mirar en el juego** (pasos cortos, para
   `docs/notas-1.7.0/pruebas-juego.md`).
3. Un informe final corto para el coordinador: lo hecho, lo que falta y cualquier riesgo.
