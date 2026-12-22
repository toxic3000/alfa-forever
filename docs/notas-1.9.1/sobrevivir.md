# 1.9.1, sobrevivir (mejoras 1 a 7)

| # | Antes | Ahora | Prueba |
|---|---|---|---|
| 1 | 0 de 5 caídas con su causa (21/12): sin golpe final ni nombre de criatura se perdía | Se guarda el golpe que más te pegó (`aprox`); si fue otro jugador, solo su clase, con su consejo; si no se pudo leer, queda por qué (`sin`) | `prueba_191_caida_causa` |
| 2 | El aviso de zona peligrosa no ofrecía rodear | «Llévame por otro lado» en el aviso al salir y en la orilla: Páramos → Crestagrana pasa de 1840 yd en el Bosque del Ocaso a 0, con 110 yd más de camino | `prueba_191_otro_lado`, `prueba_191_rodear` |
| 3 | La flecha volvía a pasar por donde ya caíste | Rodea los lugares con 2 caídas o más de la semana (mismo interruptor de las caídas) | `prueba_191_rodear` |
| 4 | Tras muchas caídas en una zona no había salida | A la tercera en 2 h, la misma tarjeta trae «Otra zona» | `prueba_191_caida_causa` |
| 5 | El mismo borde para uno que para tres | Crece con el segundo y el tercero; el sonido no se repite | `prueba_191_viene_cuantos` |
| 6 | «¿Puedo con esto?» salió 0 de 40 veces | Si el juego no deja medir la placa, cuenta los hostiles a la vista y lo dice así; nunca «peligroso» sin poder medir | `prueba_191_puedo_vista` |
| 7 | No se sabía cuánto cuesta caer | Se guarda lo que tardas en volver y se dice en la tarjeta de la tercera | `prueba_191_caida_causa` |

Rodear es costo, no muro: 111 rutas al azar con cuatro semillas, ninguna cruza la zona y ninguna se queda sin camino.

Falta ver en el juego: que el medidor dé la clase del otro jugador (1) y que las placas respondan en vivo (6).

Herramientas: en un worktree sin `.venv` las escenas no corrían y `tools/escena.py` terminaba con 0. Ahora `tools/sitio.py` busca
la de la carpeta principal y un banco caído cuenta como falla.
