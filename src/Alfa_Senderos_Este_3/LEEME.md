# Alfa_Senderos_Este_3

El mapa a pie de Alfa (1.5.0) en los Reinos del Este, parte 3 de 4: por dónde se camina. Lo arma
`python -I tools/senderos.py extraer|unir|empacar` desde el **terreno del juego instalado**
(alturas, huecos, agua y lava, y la forma con la que chocan edificios y objetos); no se edita
a mano. Nada viene de otros addons ni de sitios web: son números (qué celdas de 8,33 yd se
pisan y con cuáles se unen). Los elevadores se unen con la lista de Alfa_Viajes (VMaNGOS,
GPL-2.0 o posterior). La lee `motor/Alfa/Viaje/Senderos.lua`.

1.5.7: el mapa va en 4 franjas de filas, una por paquete; esta trae las filas 42 a 48 y el juego la
carga solo cuando hace falta (índice: `motor/Alfa/Viaje/SenderosPartes.lua`).

World of Warcraft es marca de Blizzard Entertainment; Alfa no está afiliado a Blizzard.
