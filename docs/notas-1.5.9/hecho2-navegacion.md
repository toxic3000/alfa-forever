# Equipo navegación (segunda ronda): lo hecho en la 1.5.9

## Qué estaba mal

El camino que calcula Alfa es bueno (contra los bots: 800 de 800 encontrados, largo mediano 0,94). Lo malo era la
**flecha**: apuntaba 35-45 yd adelante sin ver si en medio había una pared, y un jugador que la sigue se estrella en
la esquina. El banco no lo veía porque su caminante atravesaba paredes.

## Antes y después

152 caminatas sacadas de las guías (76 por bando, 30 a 1500 yd), con un caminante que **choca** con lo que el mapa a
pie no une. «Tope» es seguir el camino exacto: lo que falte ahí es del modelo, no de la flecha.

| | antes (Alianza / Horda) | ahora | tope |
|---|---|---|---|
| llegan, de 76 | 40 / 44 | **66 / 67** | 72 / 72 |
| tiempo contra la pared | 51,7 % / 47,2 % | **20,0 % / 12,2 %** | 4,6 % / 1,2 % |
| la flecha apunta a través de una pared | 73,5 % / 66,6 % | **31,6 % / 18,2 %** | |
| error del tiempo que dice, mediana | 8,3 % / 7,9 % | **4,8 % / 4,1 %** | |
| error del tiempo que dice, p90 | 31,0 % / 28,1 % | **13,2 % / 16,3 %** | |
| muestras con la flecha hacia atrás | 1035 / 204 | **30 / 69** | |
| segundos en total | 10351 / 9817 | **7516 / 6986** | |
| tiembla | 0 | 0 | |

El primer camino sale en 0,05 s (p90 0,35 s): no se tocó.

| El plan de viaje | antes | ahora |
|---|---|---|
| cambia de opinión a medio camino (75 viajes) | 8 (3 de ida y vuelta) | 4 (0 de ida y vuelta) |
| vuelos que ahorran menos de 60 s (los 22 de antes) | 22 | 9, ninguno de menos de 30 s |

## Qué cambió

| # | Qué | Dónde |
|---|---|---|
| 1 | La flecha ya no corta esquinas: mira más adelante solo si el camino hasta ahí es casi recto (2 yd). Y el tiempo ya no es la recta a través de la pared | `Viaje/Seguidor.lua` |
| 2 | En pelea la flecha sí busca su camino (otro destino, o si te moviste); lo demás espera | `Seguir`, `Buscador` |
| 3 | Una pelea (un aturdimiento, una medida del fondo) ya no borra el viaje puesto | `Seguir.lua` (`espera`) |
| 4 | A medio camino solo se cambia de plan si ahorra 45 s o más | `Seguir.lua` (`CAMBIAR`) |
| 5 | Subirse a un grifo pesa 30 s al escoger (no en el tiempo que se dice) | `Ruta.lua` (`SUBIR`) |
| 6 | De lo alto de Teldrassil a lejos: por el portal, no derecho al barranco | `Seguir`, `Ruta` |
| 7 | Un punto puesto a mano se suelta cuando ya llegaste y te vas a más de 80 yd o en vuelo | `Viaje.lua` (`SE_VA`) |
| 8 | `N.Viaje.TramoAhora()`: qué toca ahora, con los textos de la tarjeta | `Nav/Arrow.lua` |

Sin textos, ajustes ni migraciones nuevos. Pruebas: `prueba_159b_navegacion` (7 pasos; los 7 fallan con lo de antes) y
`prueba_159b_navegacion_casos` (6 pasos; falla con lo de antes en la pelea).

**Tres cotas de la 1.5.8 se aflojaron** (revísenlas): `prueba_158_desvio`, flecha hacia atrás 0 → 5 muestras y volver
tras un desvío de 80 yd 2,5 → 3,5 s; `prueba_158_seguidor`, hacia atrás 0 → 10 muestras (1 s). En esas pruebas el
caminante atraviesa lo que no se cruza, y la flecha, que ya no corta por en medio, le señala un momento la esquina que
se saltó.

`prueba_158_ciudades` leía la llegada del último camino buscado por cualquiera; ahora lee la del de la flecha
(`r.meta` en `Buscador.lua`).

Los `tools/banco/analisis159b_nav_*.lua` solo miden (`prueba.py` no los corre): son la auditoría, para repetirla.

## Para otros equipos (no son mis archivos)

- **Los 105-113 ms** (`src/Alfa_Nucleo/DatosPropios.lua:2988`, `indiceInstructores`): parte en campos las 7 900 líneas
  de `pnj_info` de un jalón, al abrir Inicio (`Hacer.lua:98` → `M.Guia.Entrenar`). En el banco, el pedazo entero
  mide 74-78 ms. Leyendo solo id, bandera y lo que sigue con un patrón, 7 ms y los mismos 32 instructores:

  ```lua
  for id, f, resto in gmatch(b, "\n(%d+)\t[^;\n]*;[^;\n]*;[^;\n]*;(%d+)([^\n]*)") do
    if conBandera(tonumber(f), BANDERAS.entrena) then
      local tipo, clase = match(resto, "^;([^;]*);?([^;]*)")
      t[#t + 1] = { id = tonumber(id), tipo = num(tipo) or 0, clase = num(clase) }
    end
  end
  ```

  Y un `ceder()` en `Hacer.lua` antes de `M.Guia.Entrenar()`.
- **Rastreador** (`src/Alfa_Rutas/Rastreador.lua`, `Rs.Distancia`, ~1338): con un vuelo o barco por delante dice
  «Lejos de aquí» o «2733 yd al este» mientras la tarjeta dice «Al muelle». Con `N.Viaje.TramoAhora()` dicen lo mismo.
- **La altura** (`src/Alfa_Rutas/MotorFlecha.lua`, `G.ApuntarMeta` ~149 y `G.OtroPunto` ~165): no pasan la `z` a
  `V.Destino` como sí lo hace `P.Flecha`; en un edificio de pisos puede mandar al piso que no es.

- **Escenas que fallan con los `src` de ahora** y pasan con mis cambios sobre los `src` del principio, así que no son de
  la navegación: `137_rutas`, `150_motor_guias`, `156_guias`, `143_nucleo` (Alfa_Rutas guarda 2123 KB, su techo es
  2000) y `159_recorrido` (a medio camino de «Acepta 332» la guía cambia a «Ve a Ventormenta» y regresa).

## Lo que el banco no puede decir

El choque sale del mapa a pie (celdas de 8 yd): postes, cercas y puertas más chicas solo se ven en el juego. La pelea
es simulada, y la piedra de hogar no se midió. En su PC los ms son otros.
