# 1.4.7, paquete C: Bienvenida, Inicio, Lya, Vista y Curación

Build y pruebas con `ALFA_DIST=dist-c`. Prueba nueva: `tools/banco/prueba_147_c.lua` (21 pasos; falla con HEAD en los 20 de mejoras: `tools/falla_antes.py prueba_147_c.lua`).

## Migración a la base propia

- `python -I tools/migrar.py Alfa_Bienvenida Alfa_Inicio Alfa_Lya Alfa_Vista Alfa_Curacion`: 526 cambios.
- A mano:
  - `Bienvenida/Perfiles.lua`: `A.loadClock` → `N.Base.medidas` (`/alfa rendimiento`).
  - `Alfa_Vista` (Filtros, Motor, Pagina, Ventana): el alias `local N, A, L = M.N, M.A, M.L` no lo sigue `migrar.py`; sus 12 usos pasaron a `N.*` y el alias quedó `local N, L = M.N, M.L`. Vista ya no usa nada de Polestar.
  - `Bienvenida/Intro.lua`: `A.Fire` → `N.Emitir` (y fuera el alias `A`).
  - `A.version` → `N.version` (Diagnóstico, Reporte, Novedades); fuera `A.stage` del reporte (el parche ya lo dejaba en nil).
- Conteo de mis módulos (núcleo + todo lo de Polestar, `sin_polestar.py` por módulo): **1010 → 453** (Bienvenida 395 → 226, Inicio 299 → 151, Lya 225 → 59, Vista 12 → 0, Curación 79 → 17). Ninguna parte sube en mis módulos. Lo que queda del núcleo: `A.DragLocked` (interfaz, 1.4.8), `A.Blocked` (las acciones bloqueadas siguen en `Init.lua`), `A.Update`, `A.L`, `A.GuideShown` (motor de guías).
- Datos: `Camino.lua` y `Tiempo.lua` usan `A.Dungeons.List` (lista con claves de texto) y `VentanaHistorias.lua` `A.Lookup.Guide`; `AlfaDatos` todavía no tiene lista de mazmorras ni guías: quedan para la 1.4.9/1.5.0.

## Mejoras

| Id | Qué | Dónde |
|---|---|---|
| U1 | Una sola función de duración (`M.Duracion`, `asistenteQueAbre`): la portada decía «3 pasos, unos 2 minutos» y la bienvenida corta dura un minuto | `Bienvenida/Asistente.lua` |
| U3 | Aviso final con «Ver mi configuración» | `Asistente.lua` (`terminar`) |
| U9 | Lo principal de recolección, paisaje, comodidades, dos pantallas y estilo; `Pv.Principal(clave)` | `Bienvenida/PrimeraVez.lua` |
| U13 | «Con el ratón» en tus atajos: 8 gestos, cada uno solo si su módulo está (`Tc.GESTOS`, `Tc.Gestos`, `Tc.FilasRaton`) | `Bienvenida/Teclas.lua` |
| U16 | El «‹» dice «Volver a Ruta (Alt+←)» cuando el atajo sirve, y abajo «Vuelve a la página que viste antes.» | `Bienvenida/Ventana.lua` |
| U17 | «No pude respaldar» con «Recargar ahora» | `Bienvenida/Respaldos.lua` |
| R62 | «Revisar Alfa» revisa `Alfa_Datos`: falta, apagado (con «Activar»), otra versión y «no cargó» (lo pide con `AD.Cargar`, nunca en combate) | `Bienvenida/Diagnostico.lua` (`Dg.DatosAlfa`) |
| R27 | `Fi.Podar`: fuera quien no entra en 90 días (nunca el de ahora), entradas rotas reparadas o quitadas; al conectar | `Inicio/Ficha.lua` |
| C32 | El descanso cruza hasta 3 niveles (con el XP del nivel de ahora, una estimación) | `Inicio/Subir.lua` |
| C33 | `e.prom` cuenta solo el rato activo: `a.parado` suma lo ausente, la subasta y el vuelo (en una mazmorra sí se gana: no se resta). `S.Pausado()` da también el motivo | `Inicio/Sesion.lua` |
| C34 | El druida siempre sube de maná (`Nv.TipoPoder`), también al medir | `Inicio/Nivel.lua` |
| R28 | El historial de Lya en `AlfaNucleoCharDB.lya.historial` (texto, hora; nunca un secreto ni los botones), vuelve al conectar | `Lya/Cerebro.lua` |
| U39 | «Cuéntame mi día», «Cuéntame mi semana», «Llamar a la manada», «Abrir Alfa» en vez de «Escribe /alfa…»; `Gi.Pregunta(id)` | `Lya/Guia.lua` |
| U40 | Lo nuevo de la 1.4.6 (¡Nivel N!, podio, botín del jefe) con «Ver», y 6 puntos de la 1.4.7 | `Lya/LoNuevo.lua` |
| U41 | «Callada 42 min más · Quitar» (`Ce.SilencioRestante`, `M.TextoSilencio`) | `Lya/Lya.lua`, `Cerebro.lua` |
| U66 | Un solo `V.BotonReiniciar` (secundario, ícono de reloj) en Herramientas y en el pie | `Vista/Ventana.lua` |
| R50 | Botón de un compañero que entra en plena pelea: a una cola (`curacion.botonesNuevos`) y sus clics se ponen al salir; antes se quedaba sin `AplicarABoton` | `Curacion/Marcos.lua` |
| O30 | `M.EscucharUnidades()`: vida, auras, amenaza… solo con `curacion.activo` | `Marcos.lua` |
| O31 | `M.oyeEscala`: `RegisterUnitEvent("UNIT_HEALTH", "player")`, y se quita al saber la escala | `Marcos.lua` |
| O32 | «¿Listos?» oye `UNIT_AURA` solo con la placa a la vista, con `N.UnaSiNo` (con `N.Una` la ráfaga lo reiniciaba sin fin) | `Curacion/Listos.lua` |

«Lo nuevo para ti» 1.4.7 (`LoNuevo.lua`): la base propia, lo que Alfa aprende de Forever y comparte con la hermandad, los puntos de recolección propios, el historial de Lya, «Con el ratón» y la XP por hora sin pausas.

Textos: inglés en `Alfa_Bienvenida/Textos.lua` y `Alfa_Lya/Textos.lua`; 49 claves en `textos/<loc>/Alfa_1.4.7-c.json` (`textos.py estado`: 0 faltan). Ningún valor de fábrica cambió.

## Qué revisar en el juego

- La bienvenida de una cuenta nueva: la portada y el asistente dicen «3 pasos, como un minuto»; al dar «Listo», el aviso trae «Ver mi configuración».
- `/alfa teclas`: la sección «Con el ratón» al final, sin textos cortados.
- El «‹» de la ventana: su globo «Volver a … (Alt+←)».
- Druida en oso al subir: «+N de maná».
- Curación en grupo: que alguien entre al grupo en plena pelea; al terminar, sus clics curan (y nada de «Alfa se ha bloqueado»).
- Lya: decir algo, `/reload`, «¿Qué me dijiste hace rato?» sigue ahí. Clic derecho con ella callada: «Callada 42 min más · Quitar».
- `UNIT_HEALTH` con `RegisterUnitEvent` en Forever (si el cliente no lo tuviera, cae a `RegisterEvent`).

## Lo que quedó

- `A.DragLocked`, `A.UI`, `A.Widgets`, `A.Theme`, `A.Compat`, `A.Engine`, `A.Nav`, `A.QoL`, `A.Gear`, `A.Dungeons`, `A.Lookup` en mis módulos (1.4.8–1.5.0).
- Mientras probaba, `src/Alfa_Manada/Red.lua` (paquete E) tenía una cadena rota en `cortar` (las `\` perdidas de un heredoc) y tumbaba la carga de Manada; para correr mis pruebas puse en `dist-c/Alfa_Manada` los `.lua` de HEAD (solo en mi build, nada en `src/`). Avisos de `humo.py` en `Alfa_Nucleo/Momentos.lua:285/1460` («compare table with number»): no son de mis carpetas.
