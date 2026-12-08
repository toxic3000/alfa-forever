# 1.5.9 — Equipo 5 (banco): pruebas de navegación firmes que miden lo correcto

Solo toqué el banco y herramientas; **nada del juego**. Los dos arreglos que encontré son de `motor/Alfa/Viaje/Seguidor.lua`
(equipo 2): van exactos abajo, probados en `dist159-banco-f5g` (el árbol de ahora con ese archivo cambiado).

## Lo más importante (para la versión «más estable de todas»)

1. **La flecha de la 1.5.8 se atora en escaleras y edificios** (arreglo G). Si el camino va y vuelve sobre el mismo lugar,
   la flecha apunta a donde ya estás y no avanza nunca. Salió al jugar la guía caminando:
   - humano en Ventormenta, entregar la misión 332: 66 s dando vueltas a 20 yd, no llega → con G, 24 s;
   - orco en el fuerte de Tiragarde, entregar la 784: 198 s sin moverse de ahí, no llega → con G, 106 s.
   Se ve sin alturas ni muros: es geometría del seguidor. **No sé si es lo que hizo a Toxic volver a la 1.4.6**; es lo
   más parecido que encontré a «me manda por un lugar que no era, da vueltas».
2. **`prueba_158_desvio` a) no fallaba por azar: es un caso real del seguidor** (arreglo F5), mucho menos grave.
3. Nadie jugaba una guía caminando con la flecha. Ahora sí: `prueba_159_recorrido.lua`.

## Para el coordinador

**Mete G (necesario) y F5 en `Seguidor.lua`.** Sin ellos fallan SIEMPRE, a propósito: `prueba_159_recorrido` (sin G) y
`prueba_158_desvio` a2 (sin F5). Con los dos, pasan. El archivo entero ya armado:
`dist159-banco-f5g/Alfa/Viaje/Seguidor.lua` (el de HEAD + esto; el equipo 2 no lo ha tocado).

### G: llegaste a la mira, avanza (`Sg.Paso`, rama de la mira deslizante)

```lua
local LLEGA_MIRA = 3         -- yd: (1.5.9) así de cerca de la mira, ya llegaste a ella
...
	else
		mx, my, mu = mirar(st, x, y)
		-- (1.5.9: la mira quedó encima de ti con camino por delante —un camino que va y vuelve: una escalera, un
		-- zigzag—: ya llegaste a ella, tu proyección avanza hasta ahí. Antes la flecha se quedaba en ese punto.)
		if mu > st.s + 1 and mu < st.total and dist(x, y, mx, my) < LLEGA_MIRA then
			local _, _, k = puntoEn(st, mu, st.k)
			st.k, st.s, st.qx, st.qy, st.d = k, mu, mx, my, dist(x, y, mx, my)
			d = st.d
			mx, my, mu = mirar(st, x, y)
		end
		st.sigue = min(st.n, st.k + 1)
	end
```

Por qué se atora: el camino de Tiragarde empieza (-238,-5119) (-221,-5129) (-229,-5129) (-221,-5129) (-229,-5129)
(-229,-5112). En (-229,-5129) la mira es el 5.º punto, que está **en el mismo lugar**; la proyección no pasa al tramo
siguiente porque no está 4 yd más cerca (`HISTERESIS`) y nunca va atrás. Distancia 0, para siempre.

### F5: una vista corta no guía (`Sg.Paso`)

```lua
local VISTA_GANA = 10       -- yd: (1.5.9) la vista guía solo si llega así de más adelante que la mira deslizante
...	local conVista, porMira = false, false
...	(al hallar la vista, tras vh.x, vh.y, ... = cx, cy, ...)
				local _, _, mu0 = mirar(st, x, y)
				vh.corta = d <= FUERA_MIRA and cu < mu0 + VISTA_GANA
...	(en vez de «if conVista then mx, my, mu = vh.x, vh.y, vh.u end»)
		if conVista and vh.corta and d <= FUERA_MIRA then
			porMira = true
		elseif conVista then
			mx, my, mu = vh.x, vh.y, vh.u
		end
...	if conVista and not porMira then   -- (antes: if conVista then)
		st.sigue = min(st.n, (st.vista.k or st.k) + 1)
```

`conVista` se queda como estaba **a propósito**: mi primera versión (F2) lo apagaba y, a más de 25 yd, la flecha se ponía
a pedir otro camino: `prueba_158_seguidor` pasó de 0 a 5 fallas de 5 y su p90 de 55° a 76°. No usen F2.

### Lo demás que hay que decidir o mirar

- **Alfa te cambia la guía sin preguntar.** `Rastreador.lua` (~2029, «Sin preguntar») llama a `Recoger.Desbloquear` cuando
  la misión del paso todavía no se puede tomar, y abre «Desbloquear» encima de tu guía. Con un humano a un nivel de
  poder tomar la 18 en Villanorte, la flecha se fue a media caminata a la 179, en la zona de los **enanos**, a 2 700 yd.
  Salió porque al principio mi jugador no ganaba experiencia; en el juego pasa si llegas con un nivel de menos. Ya
  existía en la 1.4.6, así que por sí solo no explica que Toxic volviera. No lo toqué: es decisión suya (sugerencia:
  preguntar, o no salir de la zona).
- **Cueva de arañas de los no-muertos (misión 380): entras por 379 yd y la flecha te saca por 1 966** (Camposanto
  (1849, 1580) ↔ (2037, 1850); el buscador solo, sin caminante). Es de los datos o del buscador; sin alturas no sé si en
  el juego es así. Otro a revisar: orco, (340, -4686), 511 yd en recta y la flecha dice 1 795.
- **Dos rodeos que quedan aun con G y F5**, al alargar el recorrido a 90 metas (no entran en la prueba, que hace 40): elfo de
  la noche, misión 2561 desde (9780, 1520), dijo 40 yd y anduve 106; no-muerto, misión 357 desde (2288, 411), dijo 625
  y anduve 1 166. Llegan. No los investigué.
- **`prueba_145_opt.lua` no es mío y lo toqué.** Medía 58 o 62 KB (tope 60) según la memoria: con `comun.lua` de HEAD más
  cinco funciones vacías ya fallaba, o sea que cualquiera que tocara el banco la tumbaba. Juntaba caminar (~22 KB) con
  rehacer el plan (28-38 KB, cada 30 s y 50 yd), y en ese minuto caía un solo plan (en el siguiente, dos). Ahora: caminar
  ≤ 30 KB, cada plan ≤ 45 KB, ≤ 2 planes por minuto. Sumados (75) son más que 60: si prefieres el tope viejo, lo que
  hay que bajar es la basura de rehacer el plan (equipo 2).

## 1. `prueba_158_desvio` a): la causa

No es la prueba, ni el caminante, ni el reloj. El reloj solo decide **en qué cuadro** llega el camino rehecho desde ti, y con
eso dónde caen las miradas de la vista recta:
1. A 30 yd del camino, a los ~1,8 s la flecha pide otro desde ti; llega entre 1,9 y 2,6 s según la PC.
2. El seguidor empieza de cero sus miradas, una cada 12 yd (`VISTA_SOSTEN`).
3. Si una cae en (-450, -2642), por dentro de una curva, solo ve un punto a 23 yd, hacia la esquina que ya pasó (a lo
   lejos el mapa a pie no deja ir derecho; los pedazos estaban leídos, lo revisé).
4. Lo sostiene 12 yd mientras te alejas: de 82° a 92° de la ruta. Son las «3 de 450».

| Casos a 30 yd con la flecha a 90° o más (03/12) | Seguidor 1.5.8 |
|---|---|
| 50 vueltas, 1 a la vez (otros equipos trabajando al principio: ahí cayeron casi todas) | 20 de 50 |
| 50 vueltas, 8 a la vez | 30 de 50 |
| Reloj contado, seis ritmos, 12 corridas (03/12) y 8 con el buscador de hoy | siempre los mismos: 3 ritmos, hoy 2 |

A 15 y 40 yd, nunca. La «1 de ~12» de la integración era con la PC libre.

**Sin azar (paso a2):** `RELOJ_CONTADO` fija cuántos nodos busca la flecha por cuadro; a seis ritmos, el camino llega en
cuadros distintos a propósito. Con la 1.5.8 falla siempre (12 de 12 corridas); a) sigue con el reloj fiel.
Si el buscador cambia, los ritmos caen en otros cuadros: `analisis159_desvio.lua` con `D_CONTADO` dice cuáles.

## 2. El minimapa: el comparador ya entiende el tramo de ti a la mira

Las líneas dibujan de ti **recto** al punto que sigue la flecha (`V.CaminoFlecha().sigue`) y de ahí el camino; la 1.5.8 lo
contaba como «otra». Ahora `COMPARAR_MINIMAPA` mide contra eso (`CAMINO_DIBUJADO`), con los mismos topes, y admite el
punto de hace 0,3 s **del mismo camino** (el minimapa se redibuja al moverte 1 yd); un camino nuevo no tiene holgura.
`prueba_158_desvio` revisa línea y minimapa (98 %) en a, a2, b y c; antes, ninguno.

| Minimapa «otra» | 1.5.8 | Ahora |
|---|---|---|
| a 30 yd | 27 de 90 | 0 |
| a 40 yd | 11 de 90 | 0 |
| desvío de 80 yd | 12 de 40 | 0 |

**Falla primero: `prueba_159_banco.lua`**, con el `comun.lua` de HEAD (27 de 90). Otro camino, una recta a otro lado o el
tramo solo siguen saliendo «otra».

## 3. Jugar la guía caminando: `prueba_159_recorrido.lua`

`prueba_150_jugador` juega las guías pero **teletransporta** al jugador; las `prueba_158_*` caminan, pero a un destino. Esta
abre la guía de la raza y hace 40 metas caminando detrás de la flecha (aceptar, hacer, entregar, con experiencia). De
fábrica humano y orco (~10 s); `RECORRIDO_RAZAS=Dwarf` para otra (de una en una: con seis en la misma corrida se le pega algo
de la anterior y el enano se corta a 16 metas), `RECORRIDO_DETALLE=1` cada meta.
Cubre de tu lista: cambiar de paso, varios destinos seguidos, edificios y cuevas, y «Completa» con varios lugares (ningún
brinco entre lugares en 240 metas). **No cubre:** seguir de largo tras llegar, omitir un paso a media caminata, alturas y muros.

**Falla con HEAD** (`falla_antes.py`): humano y orco no llegan. Con G y F5: **6 razas, 240 metas, 0 sin llegar.**

## 4. Estabilidad

07/12, con G y F5 puestos, en la PC compartida con los otros equipos:

| Corrida | Bien | Lo que falló |
|---|---|---|
| 12 escenas (las SOLAS de `prueba.py` y las nuevas), 3 veces, 1 a la vez | 34 de 36 | `150_carga_entrada` 2 de 3: 844 ms al entrar (tope 734) |
| Las 31 escenas de navegación, 2 veces, 4 a la vez | 62 de 62 | nada |
| `prueba_158_*`, `159_banco`, `159_recorrido`, `145_opt` con el árbol de las 13:26, 1 vez, 3 a la vez | 17 de 17 | nada |
| `prueba.py` completo, 8 a la vez (19 min) | toda la navegación | ver abajo |

Son pocas vueltas por escena: descarta una falla frecuente, no una de 1 en 50. Lo que sí quedó sin azar es el caso que
fallaba (a2 da lo mismo en cualquier PC). **Aún pueden fallar por la PC, porque miden milisegundos:** a 8 a la vez, el 03/12,
`149_viaje` 2 de 6, `150_carga_entrada` 2 de 6 y `158_buscador` 1 de 6; una a la vez, ninguna de 5. No aflojé sus topes: si
salen en rojo, córrelas solas con `escena.py --veces 5` antes de creerles.

**`prueba.py` dio «con problemas»; nada de navegación:**
- `145_ux`, `156_ruido` y NOTAS DE VERSIÓN: la 1.5.9 no tiene notas todavía (Novedades.lua y LoNuevo.lua, del coordinador).
  También dice `docs/MAPA.md` atrasado.
- `149_g`, `159_candado`, `159_memoria`: mi `dist` era de las 12:53 y el árbol cambió después. Rearmado a las 13:26, pasan.
- Serie 1.5.0, escenario 8 (alemán): rearmé el `dist` a media corrida. Repetido con el `dist` quieto, los 10 idiomas pasan.
- `157_integracion` (un cuadro de 45 ms): al repetirla, pasa.
- `156_datos` R2 (la lista de objetos, tope 45 cuadros): **falla a ratos y ya pasaba en la 1.5.8**: 2 de 8 con la 1.5.8 y
  2 de 13 con el árbol de ahora, una a la vez. No es de navegación y no la toqué; el que la arregle, que mire el reloj.

## Contrato nuevo (banco → todos)

| Ayudante | Qué hace |
|---|---|
| `RELOJ_CONTADO(ms)` → `volver()` | El reloj del buscador suma `ms` por mirada: el mismo trabajo por cuadro en cualquier PC. Solo para lo que no mide segundos. |
| `CAMINO_DIBUJADO(fc, x, y)` | El camino de la flecha como lo dibujan las líneas. |
| `COMPARAR_MINIMAPA(..., recientes)` | Contra eso; el caminante pasa `recientes` solo. |
| `python -I tools/escena.py --veces N [--hilos K] escena.lua` | ¿Falla por azar? N veces (K a la vez): «M de N mal» y por qué. |
| `tools/banco/analisis159_desvio.lua` | El caso a) con perillas (`D_CONTADO`, `D_ESCALA`, `D_LADOS`, `D_SEGUIDOR` = otro Seguidor.lua encima). |

## Qué revisar en el juego

1. **Ventormenta, adentro de edificios con escalera**, siguiendo la flecha: nunca se queda señalando donde estás parado.
2. Con una misión del paso que pida un nivel más del tuyo: si Alfa te cambia de guía solo y a dónde te manda.
3. Los Baldíos, a 30 yd del camino de la Encrucijada a Trinquete: la flecha no apunta hacia la curva que dejaste atrás.

## CHANGELOG (si entran G y F5)

- ES: La flecha ya no se queda atorada en escaleras, edificios y caminos que dan la vuelta: sigue hasta tu destino.
- EN: The arrow no longer gets stuck on stairs, inside buildings or on paths that double back: it keeps going to your destination.
- ES: Caminando junto a un camino, la flecha ya no señala hacia la curva que dejaste atrás.
- EN: Walking alongside a path, the arrow no longer points back at the bend you already passed.
- ES (calidad): las pruebas de Alfa ya juegan las guías caminando detrás de la flecha, como tú.
- EN (quality): Alfa's tests now play the guides by walking behind the arrow, like you do.
