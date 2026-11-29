# 1.5.0, oleada 3, B1: el olfato de raros propio y la migración 7

Build: `ALFA_DIST=dist15-o3b1`. Textos: `textos/<loc>/Alfa_1.5.0-o3b1.json` (7 por idioma); el inglés en
`src/Alfa_Nucleo/Textos.lua` y `src/Alfa_Mundo/Textos.lua` (bloque «oleada 3, B1»).

## Lo nuevo

| Archivo | Qué | Reemplaza (motor) |
|---|---|---|
| `src/Alfa_Nucleo/Raros.lua` (`AlfaRaros` = `N.Raros`) | Olfato de raros, tesoros y del fundador: viñetas (`VIGNETTE_MINIMAP_UPDATED`, `VIGNETTES_UPDATED`, barrido cada 2 s, nunca en combate), placas/objetivo/ratón por `N.AlVerUnidad` (en combate también, para la espera), decisión, historial, «cerca» para el botón de raros, espera de la pelea, aviso de muestra, `/alfa rares [prueba]` | `Rares/Rares.lua`, `Rares/Detect.lua` |
| `src/Alfa_Mundo/RarosPines.lua` | Capas `rares.rare` / `rares.treasure` de `N.Pines` (mapa y minimapa) con `rares.worldRares/worldTreasures/minimapRares/minimapTreasures/hideGrey` | `Rares/Pins.lua` |
| `motor/Alfa/Rares/Toast.lua` | `Tr.PedirSonido()` (el olfato pide el sonido; suena cuando sale el aviso). Sin `ns.Rares`, su bloque de compatibilidad no hace nada | — |

Mismos ajustes `rares.*` y valores de fábrica (se registran solo los que nadie registró), mismos mensajes
(`RARE_SPOTTED(aviso)`, `RARES_HISTORY(clave)`, `RARE_NEARBY`) y la misma forma del aviso que lee la tarjeta
(`kind, id, key, source, name, level, levelMax, elite, vignette, map, x, y, yards | inSight | spawnYards, zone`;
el fundador: `enemy, button`). Identidad de un raro: la clasificación del juego (`rare`/`rareelite`) o los datos de
Alfa ya cargados (`AlfaDatos.Info(id).rango` 2 o 4); nombre, nivel y lugares de aparición de `AlfaDatos` (nunca el
Codex, nunca carga los datos en combate). Valores secretos: `N.Leer`/`N.Si`/`N.LeerNumero` en todo lo del juego.

**Convivencia:** mientras el motor tenga su módulo de raros (`AlfaBase.MotorTiene("Rares")`, puente), `AlfaRaros`
calla: no pone oídos, `R.Avistar` da `skip/motor`, `R.Historial()` lee la tabla del motor (para que La Jauría y la
Enciclopedia sigan viendo lo mismo). Sin el motor: corre solo, registra `/alfa rares` y le da al botón de raros
`AlfaComodidades.FuenteRaros("alfa", AlfaRaros.Cerca)`.

**Pines:** los raros salen de lo que `Alfa_Mundo/Peligros.lua` junta por zona desde `AlfaDatos` (rango 2 y 4) más
los vistos; los tesoros, **solo de lo que tu cuenta vio** (el historial): los datos de Alfa no dicen qué cofre es un
«tesoro» (el motor lo sacaba de su Codex). Con un ajuste de pines prendido y los datos sin cargar, los carga fuera
de combate (como el motor cargaba su Codex). Clic: su ficha (`SHOW_RARES`); Mayús+clic: la flecha.

## Migración 7 (de B)

`N.Migracion(7, ...)` en `Raros.lua` → `AlfaRaros.TraerDelMotor(db)`:
- raros: `AlfaDB.rares.history[reino]` → **`AlfaNucleoDB.raros.historial[reino]`** (todos los reinos; cada entrada
  copiada, no la misma tabla) y `AlfaDB.rares.founderAt` → **`AlfaNucleoDB.raros.fundadorEn`** (el mayor);
- vuelos (de cada personaje): `AlfaCharDB.flightTimes` → **`AlfaNucleoCharDB.vuelos.tiempos`** (`["<de>><a>"] = s`,
  mismas claves: id de nodo o nombre en minúsculas) y `AlfaCharDB.flightNow` → **`AlfaNucleoCharDB.vuelos.ahora`**
  (`{ from, to, fromName, toName, started }`, solo si no hay uno).
- **Se copia, nunca se borra**; lo de Alfa más nuevo no se pisa (raros: solo si la entrada vieja es más reciente;
  vuelos: solo claves que faltan). Como los vuelos son de cada personaje y los raros pudieron seguir anotándose en
  el motor hasta que se fue, la misma copia corre también **en cada entrada sin el motor** (barata: ≤ 400 + pocos).
- **Para B2 (reloj de vuelo):** lee y escribe `N.DatosPersonaje("vuelos").tiempos` y `.ahora` (las claves de arriba).

Lectores cambiados: `U.HistorialRaros` (`src/Alfa_Manada/Util.lua`) y `B.HistorialRaros`
(`src/Alfa_Enciclopedia/Datos.lua`) preguntan primero a `AlfaRaros.Historial()`.

## Pruebas

- `tools/banco/prueba_150_o3b_raros.lua` (15 pasos, 0 errores propios): con el motor calla; raro en el objetivo
  (aviso, historial en `AlfaNucleoDB.raros`, «cerca», `RARE_NEARBY`); 10 min sin repetir; espera en la pelea; tesoro
  de una viñeta con su lugar; ignorado; nombre secreto; fundador una vez al día; la copia (no borra, no pisa, copia
  real, otros reinos, vuelos); La Jauría lee lo propio; pines (juntar puntos, grises, prender/apagar la capa); la
  tarjeta tiene `PedirSonido`; el puente de las pruebas viejas. **Falla con HEAD** (`falla_antes.py`).
- `prueba_ajustes.lua` (3 fases): fase 0 deja raros y vuelos guardados por el motor; fase 1 la migración 7 los copió
  sin borrarlos y quedó anotada; fase 2 no se repite y lo copiado sigue (lo de Alfa no se pisa). 0 errores.
- Puente 1.5.0 de las pruebas viejas: `RAROS_MOTOR()` en `tools/banco/comun.lua` (el `ns.Rares` del motor si sigue;
  si no, la tarjeta `AlfaBase.Tarjeta` con los nombres de antes y el fundador/«cerca» de `AlfaRaros`); usado en
  `prueba_124`, `127`, `132_cerca`, `137_anuncios`, `140_anuncios`, `147_motor`.
- `tools/falla_antes.py`: agregué `ingles.py` a `HERRAMIENTAS` (el `build.py` de HEAD lo importa; sin eso no
  construía HEAD).
- Al correr las viejas en este árbol salen errores de otros (no míos): `Quests/Party.lua:2225` (`ns.T` nil) y
  `UI/RouteChoice.lua:492` (`ReemplazoVisible` nil) al entrar/terminar una pelea; `Alfa_Nucleo/Mando.lua` (global
  `esAjuste`) y `Alfa_Mundo/PinesViaje.lua:91` en revisar/globales. Mis archivos: revisar, humo, globales y textos
  limpios.
- Ojo para quien junta: `src/Alfa_Nucleo/Alfa_Nucleo.toc` y `src/Alfa_Mundo/Alfa_Mundo.toc` son CRLF; el `sed -i`
  de Git Bash los pasa a LF (me pasó y lo devolví con read_bytes/write_bytes).

## Para D (lo que puede quitar)

`Rares/Rares.lua`, `Rares/Detect.lua`, `Rares/Pins.lua`, `Rares/Options.lua` (la pestaña «Raros» de Descubrimiento
del motor: sin ella, los ajustes de alertas/sonido/espera quedan sin fila; ver abajo), `Rares/View.lua` (ya muerto),
`Rares/Rares.xml`. `motor/Alfa/Rares/Toast.lua` se queda (es de Alfa). El bloque `FuenteRaros("motor", ...)` de
`Puente.lua` se va con el puente.

## Para A (filas de ajustes, Options.lua)

Sin `Rares/Options.lua` no hay filas para: `rares.enabled`, `vignettes`, `nameplates`, `target`, `mouseover`,
`alerts`, `treasureAlerts`, `founder`, `combatAlerts`, `sound`, `soundKit` (raid / ready / whisper), `cooldown`
(min), `toastSeconds` y «Probar» (`AlfaRaros.Muestra()`), «Borrar el historial» (`AlfaRaros.Borrar()`). Los pines
ya tienen fila en Mundo > Capas.

## Qué cambia para el jugador

Con el motor cargado: nada (el motor sigue avisando). Sin el motor: lo mismo de siempre, más los pines de raros
también con lo que viste; los **tesoros en el mapa solo salen si alguien de tu cuenta ya los vio** (antes, todos los
del Codex). El aviso de muestra dice «Un raro» a tu nivel (antes, el raro conocido más cercano del Codex).

## Qué revisar en el juego (sin el motor)

1. Un raro con viñeta en el minimapa: sale la tarjeta/anuncio con la distancia; «Ir de caza» lleva la flecha.
2. Seleccionar un raro sin viñeta: «A la vista»; el botón de raros lo ofrece; a los 45 s sin verlo se va.
3. Un raro en plena pelea: espera y sale al terminar (si sigue en 60 s).
4. Un cofre con viñeta: «Lya encontró un tesoro» con su lugar.
5. `/alfa rares prueba`: el aviso de muestra con sonido. `/reload`: lo visto sigue en la Enciclopedia y La Jauría.
6. Los pines de tesoros/raros (Mundo > Capas) en el mapa y en el minimapa.
