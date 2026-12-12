# 1.7.2, tanda 3: datos de Forever (puntos 24 a 35)

Notas de cada equipo: `tanda-3-enciclopedia.md` (28-30), `tanda-3-mapa.md` (31-32), `tanda-3-mazmorras.md` (33-35).
Aquí, los puntos 24 a 27.

## 24. El botín suma lo de tu hermandad

- **Guardar:** `Alfa_Nucleo/AprendeBotin.lua`. `d.b[ref]` sigue siendo lo tuyo; `d.bm[ref][cuenta]` es lo de cada persona
  («día;firma;k;objeto,n,...»). `Ap.BotinJunto(ref)` los suma y **todos** los lectores de «visto por ti» pasan por ahí:
  `AD.Visto`, `AD.Botin`, `AD.Fuentes`, `AD.FuentesDe`, `AD.SueltaConLoVisto`, `AD.EnemigosDeZona`, la Enciclopedia.
- **Mandar:** `Alfa_Manada/Aprende.lua`, Red `1g|b|<ref>|<k>|<cuenta>|<objeto>|<n>|...`, solo a la hermandad, 5 min
  después (no dice qué cazas ahora), desde 3 cuerpos, y otra vez solo si creció 25 % (3 cuerpos como mínimo). Al entrar,
  hasta 20 criaturas que no salen hace 7 días. Tope: 60 mensajes por sesión. Se apaga con el ajuste de siempre
  (`manada.aprendeCompartir`). Un Alfa de antes tira el mensaje sin error.
- **Que nadie lo tuerza:** la cuenta es entera (repetir o perder un mensaje no cambia nada); una persona pesa 50 cuerpos
  como mucho; sus personajes cuentan una vez (número al azar por cuenta, sin nombre); una criatura que no abriste pide dos
  personas; un objeto que dijo una sola y las bases no traen, no se enseña.
- **Peso:** con los datos reales, un compañero como tú son 47 criaturas y 3.6 KB. Lleno del todo, ~150 KB.
- **KPI:** 16 de 72 criaturas con muestra suficiente hoy, jugando solo. En el banco, con cuatro compañeros inventados con la
  misma forma de cazar, 11 → 72 de 72. **En el juego depende de cuántos de la hermandad usen la 1.7.2**: con cero, no
  cambia nada.

## 25. Lo que tu juego aprendió, en el paquete

- `tools/aprende.py` → `tools/aprendido.json`, **en git** (antes `fuentes/datos/`, fuera de git: nunca llegó a ningún
  paquete). Se suma a lo anterior. `datos.py`, `botin.py` y `guias.py` (por `alfa_datos.json`) lo leen de ahí. Correr
  `aprende.py`, `datos.py`, `botin.py` y `legal.py --huellas` antes de cada versión.
- **Hallazgo:** el plan contaba 102 personajes anotados; 65 tienen lugar y, de esos, 17 eran tótems, mascotas o compañeros de
  un jugador, 8 estaban de paso (esbirros, criaturas de un evento) y 25 ya los traen las bases. Entraron de verdad: 1 misión propia de Forever (96139; las otras 5
  no se sabe quién las da y entran cuando se sepa), 15 personajes y criaturas nuevos, 16 lugares, 1 objeto del mundo, 31 fichas de
  criatura y 10 objetos en venta. Es poco porque es lo de una sola cuenta.
- En el juego ya no se anotan tótems (tipo 11), mascotas (12), lo que controla un jugador ni el corcho de pescar; lo ya
  anotado se limpia al entrar.
- Cada misión aprendida sabe su facción (`m.fa`, «bando» en el archivo): a la otra no se le ofrece.

## 26. Las misiones de Forever, en el mapa y en «Tu ruta»

- `AD.Ids("misiones")` y `AD.Cada("misiones")` suman las aprendidas que tienen quién las da y no se repiten: de ahí leen el
  color del mapa, el índice de rutas, los planes y «Llegar a».
- Se aprende lo que un personaje **ofrece** al hablarle, aunque no la tomes; entra al mapa sin /reload.
- **Cadenas falsas:** dos misiones del mismo personaje quedaban como «una después de la otra» (la 96139, de nivel 23, «después»
  de una de 30): a quien no hubiera hecho la primera no le salía. Corregido en el juego y en los datos.
- **Hoy:** de las 6 de Forever, solo una (96139, Villa Oscura, nivel 23) tiene quién la da; las otras 5 se tomaron de un objeto o
  antes de que Alfa aprendiera. Con la oferta al hablar, la lista crecerá sola.

## 27. Criaturas de Forever en el botín por zona

- En el juego: las que abres, las que abrió tu hermandad y las que puedes pelear aunque no las hayas abierto.
- En el paquete: `botin.py` `de_forever()`, desde 10 cuerpos. **Hoy entran 0** (la única con botín tiene un cuerpo).

## Pruebas

`prueba_172_botin_manada.lua` (8 pasos) y `prueba_172_forever.lua` (9 pasos).
