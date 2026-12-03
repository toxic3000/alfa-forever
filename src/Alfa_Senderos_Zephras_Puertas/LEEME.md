# Alfa_Senderos_Zephras_Puertas

El grafo de «puertas» del mapa a pie de Alfa (1.5.8) en la Isla Zephras: los pasos entre pedazos del mapa
(533 yd) y lo que cuesta ir de uno a otro sin salir de cada pedazo. Con él, la flecha y el mapa tienen la
forma de una ruta larga al instante y el camino fino se completa pedazo por pedazo (buscar por niveles:
HPA*, Botea, Müller y Schaeffer, 2004; escrito para Alfa desde su descripción). Lo arma
`python -I tools/senderos.py empacar` desde los pedazos del mapa a pie (tools/senderos_puertas.py); no se
edita a mano. Son números. La lee el buscador de `motor/Alfa/Viaje/`.

World of Warcraft es marca de Blizzard Entertainment; Alfa no está afiliado a Blizzard.
