# La versión estable — brief de la retrospectiva (07/12/2026)

Reemplaza a `docs/PLAN-1.5.9.md`. Lo nuevo que iba en la 1.5.9 (código diferido, guías por pueblos, plano con paredes)
quedó detenido y guardado en la rama local `aparcado/1.5.9`.

## Lo que dijo Toxic
Volvió a poner la **1.4.6** en su juego: «para mi consideración, esa es la versión más estable hasta el momento». La 1.5
la siente «muy verde»; «la navegación está ya casi a la par, pero todavía le falta, al igual que otras cosas que están en
el menú». En concreto:
1. «Había bugs inclusive para **quitarle el candado** a los ítems del inventario. En general había muchos bugs.»
2. «Hay ciertas acciones muy en concreto que quieres hacer y que a veces no te lo permite el addon. ¿Qué tal que yo nada
   más quiero **conseguir oro**? Que me haga un plan de acuerdo a la ubicación en la que esté y que me dé qué farmear. ¿O
   que nada más quiero **entregar las misiones** que tengo ya listas? Esa opción no me la da. Hay una opción de "tienes 30
   minutos y entregamos misiones y farmeamos", pero son varias cosas a la vez. Yo quisiera decidir una, o dos, o varias,
   **de elección propia**.»
3. «La navegación **dentro del addon**: hay cosas mal optimizadas y **mal nombradas**. Entre tanta data se está volviendo
   un **monstruo**, complejo de entender.»
4. «**Menos es más**, y que esto es lo mejor que hay para que puedas comenzar a jugar WoW Forever.»
5. «Para la ruta de la **comida**, si quiero subir Cocina, me manda a **zonas muy altas** y es una pérdida de tiempo: estar
   muriendo, y te das cuenta hasta que vas para allá. Si una ruta conlleva **algún peligro** (zona de la Horda o la Alianza
   si eres el contrario, o por el nivel), que mande **una pequeña notificación** que avise.»
6. «**El lobo ya no anuncia su llegada** al inicio.»
7. «Hay **muchos mensajes** que no deberían estar. Están padres, pero hay mucho.»
8. «Una retrospectiva en general… Tárdate lo que te tengas que tardar y prueba lo que tengas que probar. La versión que
   sigue debería ser **la más estable de todas**, y de beneficio para todo el clan.»

## Reglas de esta etapa
- **Solo leer y medir.** No edites `src/`, `motor/` ni `tools/` (salvo escenas nuevas `tools/banco/analisis159_<área>_*.lua`).
  Nada de commits, ni `dist/` sin `ALFA_DIST`, ni tocar la carpeta del juego.
- **La vara es la 1.4.6.** Está entera en `paquetes/Alfa-1.4.6.zip` y en el tag `v1.4.6`. Léela para saber **qué hacía**;
  nunca se copia su código (`docs/LEGAL.md`): lo que falte se vuelve a escribir.
- **Comprueba antes de afirmar.** Cada falla, con cómo se reproduce (qué hace el jugador, qué pasa, qué debería pasar),
  archivo:línea y, si se puede, una escena del banco que la muestre. Si solo lo sospechas, dilo así.
- El jugador de referencia es Toxic: humano guerrero de la Alianza, nivel 35, Cocina 225 (`JUGADOR_TOXIC()` en el banco).
  Copia de sus datos reales: `respaldos/WTF-20261207-antes-de-sobrescribir/` (los `.bak` son de la 1.5.8). No copies
  nombres de otros jugadores a ningún archivo.
- **Menos es más también aquí:** hallazgos que de verdad le cambian algo al jugador, ordenados. No más de 25.
- Escribe para alguien que no programa: qué nota, no cómo está hecho por dentro.
