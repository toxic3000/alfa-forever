# Integración 1.4.9: las dos fallas de `prueba.py` tras juntar los siete paquetes

Las dos pasaban en la 1.4.8 (HEAD). Una era un bug de verdad; la otra, una prueba vieja que no seguía un cambio buscado.

## 1. `prueba_132_personaje.lua` — «yendo solo, salió el resumen de una pelea de 20 s»

**No era el resumen.** `Resumen.lua` y el umbral (`resumenMinSolo` = 30) no cambiaron: la tarjeta salía porque los marcos
de Combate estaban **en modo mover** (todos a la vista con su velo). Causa: el paquete F (U26) hizo que «Mover marcos»
pedido en combate quede en espera con `N.FueraDeCombate("combate.desbloquear", ...)` y se cumpla al terminar la pelea.
El paso de «Mover marcos» de la prueba ponía `combate = true`, clicaba y volvía a `combate = false` **sin
`PLAYER_REGEN_ENABLED`** (en el juego siempre llega), así que el pedido seguía en espera hasta la primera pelea del paso
del resumen, que al salir de combate desbloqueaba los marcos y dejaba ver `AlfaCombateResumen`.

Arreglo (prueba, «puente 1.4.9»): el paso ahora sale de combate con `salir()`, revisa que el pedido se cumplió (prueba
nueva de U26) y fija los marcos con `Co.Desbloquear(false)`. El código está bien.

## 2. `prueba_137_cierre.lua` — «a los 20 s las escalas no avanzaron: 1»

**Bug real** de `src/Alfa_Comodidades/Vuelo.lua` (paquete F). Lo que dura cada tramo salía de
`N.Viaje.Estimar(a, b, { piedra = false })`, que es el planeador de viajes: el mejor camino entre dos puntos (a pie, a
caballo, otros vuelos), no el vuelo entre dos maestros. Con dos escalas a 300 yd daba **54 s** en vez de los ~14 s del
grifo, así que por el reloj las escalas se quedaban atrás (en el juego: «Siguiente parada» atrasada y un tiempo de más).

Arreglo (código): `estimarTramo` usa `N.Viaje.TiempoVuelo(a.id, b.id)` (lo medido de ese vuelo, o las yardas de la ruta
directa a 30 yd/s + 2 s; es de N.Viaje, sin atadura a Polestar) y, si no sabe, la recta ×1,15 como antes.
`prueba_149_f.lua` se ajustó: el N.Viaje simulado da `TiempoVuelo` (40 s por tramo) y su `Estimar` truena si se pide.
