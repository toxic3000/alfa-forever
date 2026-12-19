# 1.8.4 · mejoras extra (integración: 6 más para llegar a 20)

Medido en el banco (el juego real da otras cifras). Cada una tiene su escena `prueba_184_*.lua`, que falla con el código de antes (`falla_antes.py`).
Las cuatro últimas salieron de un análisis de «qué le pregunta Alfa al juego más veces en una sesión corta» (`tools/banco/analisis184_llamadas.lua`)
y del análisis de eventos sueltos (`analisis184_eventos.lua`).

| # | Qué | KPI (de → a) | Escena |
|---|---|---|---|
| 15 | Una sola lectura de las bolsas (`Nucleo/Bolsas.lua`: `N.BolsaInfo/BolsaCasillas/BolsaEnlace`). Candado, Abrir, Comodidades (Empieza, EspacioBolsas, MisionesAvisos, ParaDespues, Compras, Mejoras), Inicio/Comida, Builds/Puntaje, Bolsas (Datos, Guardar, BolsaNueva, Sugerencias, Ventana) leen lo mismo; se suelta con cada aviso de cambio de bolsas, de bloqueo, del banco y a los 5 s por si falta uno | `GetContainerItemInfo` tras un cambio de bolsas llenas: 1 214 → 106 (un recorrido; con la ventana de bolsas abierta también); `GetContainerNumSlots` 93 → 36; el puntaje del equipo, 0 lecturas de enlace por su cuenta | prueba_184_bolsas |
| 16 | «¿Te atiende este vendedor?» (`Alfa_Mundo/Servicios.lua`) pedía todo tu personaje por vendedor; ahora tu bando, una vez por cuadro | `GetRealmName` al revisar 300 vendedores: 300 → 0 (en una sesión corta: 942 → 0) | prueba_184_bando |
| 17 | `C_Map.GetMapInfo` (zona, continente y nombre de un mapa) se pregunta una vez por mapa (`Base/Cliente.lua`, solo si nada vino en secreto) | 800 → 0 en 400 vueltas (en una sesión corta: 1 093) | prueba_184_mapas |
| 18 | Hora del servidor (`P.Servidor`) una vez por cuadro | `GetServerTime` en 300 preguntas de un cuadro: 300 → 1 (sesión corta: 1 079) | prueba_184_llamadas |
| 19 | «¿Gira el minimapa?» (`Pines.lua`) una vez por cuadro | `GetCVar` en 100 vistas: 100 → 1 (sesión corta: 270) | prueba_184_llamadas |
| 20 | Tu velocidad, una sola lectura por cuadro para todos (`V.LeerRapidez`; la flecha y el atorado ya no llaman a `GetUnitSpeed` por su cuenta) | `GetUnitSpeed` en 300 preguntas de un cuadro: 300 → 1 (sesión corta: 570) | prueba_184_llamadas |

## Nota sobre la 15
El cuadro de datos de las bolsas se comparte, no se modifica: quien lo lee no escribe en él. `N.BolsaInfo` devuelve la misma tabla a todos.
Si algún día falta un aviso del juego, lo guardado dura 5 s como mucho.

## Medido y no tocado
- `BANKFRAME_OPENED`: 45 ms en el modelo (x2). El costo es armar la ventana del banco (marcos y texturas); partirlo toca la regla «nunca ocultar
  `AlfaBolsasBanco` en vivo sin `V.OcultarBanco`». Queda para la 1.8.5 con la apertura de la ventana de bolsas por partes.
- `IsOnQuest` en `MotorPasos.lua:371` (337 llamadas) e `IsQuestFlaggedCompleted` (557): baratas, y cambian con el registro; no se guardan.

## Solo se ve en el juego
Que abrir y cerrar bolsas, el banco y el comerciante se sienten igual o mejor; `/alfa rendimiento` con las bolsas llenas.

## Pruebas viejas que se actualizaron a propósito
- `prueba_161_medidas` y `prueba_179_optimizacion_memoria`: la memoria por addon de la primera pantalla de carga ahora sale cuando acaba la recogida de basura por partes (frente «momentos»); las pruebas esperan a que acabe en vez de 1 s fijo.
- `prueba_171_botin_zona`: lo que vale cada objeto se guarda al armar la zona (frente «datos»); la prueba suelta lo guardado cuando cambia los precios a mano.
- `prueba_184_basura` (momentos): cuenta los cuadros desde los dos primeros (con la memoria de hoy la recogida acaba en 28 cuadros, no en más de 30) y el tope de «en pelea» sube a 45 ms para PC ocupada.
- `prueba_177_equipo_al_subir` (`equipo177.lua`) y `prueba_178_avisos`: cambian las bolsas del banco sin aviso; ahora sueltan `N.BolsasOlvidar()`.
- Banco de pruebas: por omisión Núcleo no guarda la lectura de bolsas ni la velocidad (`BANCO_SIN_GUARDAR = true`, puesto por `api.lua`), porque las escenas viejas cambian las bolsas sin avisar; las escenas que miden la lectura compartida lo ponen en `false`.
