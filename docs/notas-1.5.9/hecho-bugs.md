# Equipo bugs: lo hecho en la 1.5.9

## Qué cambió

| # | Qué | Dónde | Prueba |
|---|---|---|---|
| 1 | Alfa vuelve a **tomar y entregar solas las misiones de tu guía** (desde la 1.5.0 no lo hacía nadie). Con Mayús, todo queda en tus manos; lo que rechazas o abandonas no se vuelve a tomar; nunca las que se repiten, piden oro o JcJ, ni elige recompensa por ti | `Comodidades/Misiones.lua`, `MotorPasos.lua` | `prueba_159_bugs_misiones` |
| 2 | La guía ya no se atora con **lo que solo fabrica un oficio que no tienes** | `MotorPasos.lua` | `prueba_159_bugs_fabrica` |
| 3 | **«Hacer lugar»**: el segundo clic siempre contesta (lo pone en tu cursor o dice por qué no) | `Comodidades/EspacioBolsas.lua` | `prueba_159_bugs_lugar` |
| 4 | El aviso de **«antes de irte de la zona»** y el del **grifo** oyen la ruta de Alfa (`ALFA_VIAJE_RUTA`) | `SalirZona/Grifo/Viaje.lua` | `prueba_159_bugs_camino` |
| 5 | **Instructor al subir de nivel**: un mensaje, con «Llévame»; se calla si el festejo de nivel ya lo dijo | `Inicio/Recordatorios.lua` | `prueba_159_bugs_instructor` |
| 6 | **Misión de tu clase**: un aviso al nivel que toca, con «Llévame»; una vez por misión | `Builds/Avisos.lua` | `prueba_159_bugs_clase` |
| 7 | Vuelven a servir **«Saltar las grises»**, **«Seguir solo»** al terminar una guía y el interruptor de **«Mientras estás aquí»**. De paso, la tarjeta «Final de…» se quita al cambiar de guía | `MotorPasos`, `MotorFlecha`, `Rastreador` | `prueba_159_bugs_ajustes` |
| 8 | Para materiales, la guía manda con enemigos **hasta 2 niveles arriba y sin élites**; si nadie más lo da, el más bajo | `MotorPasos.lua` (`NIVEL_ARRIBA`) | `prueba_159_bugs_nivel` |
| 9 | **«Desbloquear» ya no te cambia la guía sola**: pregunta «Aún no puedes tomar …» con «Llévame a lo que falta», «Saltarla» o la X | `Rastreador.lua` | `prueba_159_bugs_desbloquear` |
| 10 | **Tres guardianes** (abajo) | `tools/` | |

Todas las pruebas fallan con la 1.5.8 (`falla_antes.py`) y pasan ahora. Sin migración (la 16 queda libre). Textos en
los 7 idiomas (`Alfa_1.5.9-bugs.json`); no corrí `generar`.

## Los guardianes: qué meter en `tools/prueba.py`

En el bucle de «claves» y «juego» (línea ~469), dos más:

```python
for herramienta, etiqueta in (("claves", "CLAVES"), ("juego", "JUEGO"),
                              ("ajustes_vivos", "AJUSTES VIVOS"), ("mensajes", "MENSAJES")):
```

- `tools/ajustes_vivos.py`: ajuste a la vista que nadie lee. Hoy **0** de 251; con la 1.5.8, 14.
- `tools/mensajes.py`: mensaje que se oye y nadie emite. Hoy 0 nuevos y 19 del motor de antes, inofensivos, en
  `tools/mensajes.json` (por archivo: otro que empiece a oírlos también falla). Con la 1.5.8 caza TRAIN_DUE,
  CLASS_TRAINED y ROUTE_CHANGED.
- Las misiones de la guía: `prueba_159_bugs_misiones.lua`; `prueba.py` la encuentra sola.

## Qué debe ver Toxic en el juego

1. Con tu guía abierta, háblale a quien da la misión del paso: **se toma sola**; al volver, **se entrega sola**. Con
   Mayús al hablarle, no.
2. Con las bolsas llenas, «Hacer lugar» dos veces: el objeto queda en tu cursor (o te dice por qué no).
3. Sube a un nivel par: **un solo** mensaje del instructor. En su nivel, uno de tu misión de clase.
4. Cuando la guía llega a una misión que aún no puedes tomar, **pregunta** y no te cambia nada.
5. **Ojo:** tú tienes prendidos «Saltar las grises» y «Seguir solo» desde la 1.4. Ahora sí funcionan: la guía se salta
   las grises y, al terminar una, abre la siguiente. Se apagan en Ajustes.

## Para el CHANGELOG

- Alfa vuelve a tomar y entregar las misiones de tu guía, y ya no se atora con lo que solo fabrica un oficio que no tienes. / *Alfa accepts and turns in your guide's quests again, and no longer gets stuck on things only a profession you don't have can make.*
- Al subir de nivel te recuerda al instructor y tu misión de clase, una sola vez y con «Llévame». / *When you level up it reminds you of your trainer and your class quest, just once and with "Take me".*
- La guía ya no cambia sola: si todavía no puedes tomar una misión, te pregunta. «Saltar las grises», «Seguir solo» y «Hacer lugar» vuelven a funcionar. / *The guide no longer switches on its own: if you can't take a quest yet, it asks. "Skip grey quests", "Continue on its own" and "Make room" work again.*

## Para otros equipos

- **menu:** la página «Tu guía» (`Options.lua`, ~1275) solo oye mensajes del motor de antes: abierta, no se mueve con tu
  paso. Le falta oír `ALFA_GUIA`, `ALFA_GUIA_PASO` y `ALFA_GUIA_FIN`.
- **menu:** la ayuda de «Ofrecer las misiones de clase» dice que ofrece su guía; ahora «te avisa y te lleva».
- **calma/menu:** `tools/claves.py` marca como nuevos `nucleo.tope` y `anuncios.zonaSoloNueva` (sin valor de fábrica).
- **Para otra versión:** que la guía te mande a entrenar o comprar después del 20.
- **Escenas viejas que fallan por el menú y la portada nuevos** (no por esto; corrí 94 de mi área): `129_inicio`,
  `137_hoy`, `137_rutas`, `137e_planes`, `139_misiones`, `142_rutas`, `143_rutas`, `143_lya`, `149_c`, `149_g`,
  `150_o3a`, `157_integracion` (menu/hacer), `138_avisos` (calma) y `156_ruido` (faltan las notas de la 1.5.9).
