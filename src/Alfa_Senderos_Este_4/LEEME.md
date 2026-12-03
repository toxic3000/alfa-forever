# Alfa_Senderos_Este_4

El mapa a pie de Alfa (1.5.0) en los Reinos del Este, parte 4 de 4: por dónde se camina. Lo arma
`python -I tools/senderos.py extraer|unir|empacar` desde el **terreno del juego instalado**
(alturas, huecos, agua y lava, y la forma con la que chocan edificios y objetos); no se edita
a mano. Nada viene de otros addons ni de sitios web: son números (qué celdas de 8,33 yd se
pisan y con cuáles se unen). Los elevadores se unen con la lista de Alfa_Viajes (VMaNGOS,
GPL-2.0 o posterior). La lee `motor/Alfa/Viaje/Senderos.lua`.

1.5.7: el mapa va en 4 franjas de filas, una por paquete; esta trae las filas 50 a 61 y el juego la
carga solo cuando hace falta (índice: `motor/Alfa/Viaje/SenderosPartes.lua`).

1.5.8: lo que no se pisa en el juego (el suelo escondido bajo las ciudades, cuartos cerrados) no va: se
reconoce porque ahí no hay PNJ ni objetos de VMaNGOS (GPL-2.0 o posterior) ni de CMaNGOS
(GPL-3.0): solo sus posiciones, para decidir; no viaja ninguna. Cada nodo lleva su pendiente sostenida, salvo cerca de los caminos de
los bots de CMaNGOS (Alfa_Viajes), si es de adentro y su área del juego (números).

World of Warcraft es marca de Blizzard Entertainment; Alfa no está afiliado a Blizzard.
