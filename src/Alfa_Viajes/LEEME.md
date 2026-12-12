# Alfa_Viajes

La red de viaje propia de Alfa (1.4.9, «navegación propia»). La arma
`python -I tools/viajes.py` desde dos bases libres de servidores; no se edita a mano.
La lee `motor/Alfa/Viaje/Datos.lua` (AlfaViaje) la primera vez que algo pide una ruta.

- VMaNGOS (https://github.com/vmangos/core), GPL-2.0 o posterior: LICENSE-VMaNGOS.txt
- CMaNGOS Classic-DB (https://github.com/cmangos/classic-db), GPL-3.0: LICENSE-CMaNGOS.md y COPYRIGHT-CMaNGOS.md

Solo números, lugares y relaciones (ids, coordenadas del mundo en yardas, qué vuelo sale
de dónde, cada cuánto pasa un barco, a dónde lleva un portal). Ningún texto de Blizzard:
los nombres los da el juego. Los barcos y naves nuevos de WoW Forever (la Isla Zephras,
Ventormenta-Auberdine, Menethil-Costasur-Auberdine, Tanaris-el puerto del este) y, desde la
1.5.8, los maestros de vuelo y los vuelos (dónde está cada maestro de vuelo, los de Forever y
las yardas de cada vuelo) salen del juego instalado (TaxiNodes, TaxiPath y TaxiPathNode, con
tools/casc.py); desde la 1.7.2, también cada cuánto sale el tranvía de Forjaz y lo que tarda
(TransportAnimation). Lo demás que el juego no trae en sus datos (horarios, lo que dura cada vuelo)
lo aprende Alfa al jugar. Andar.lua (1.5.8, `python -I tools/andar.py`) es lo que se camina
entre los lugares de esta red, medido en el mapa a pie de Alfa (del terreno del juego instalado).
World of Warcraft es marca de Blizzard Entertainment; ni Alfa ni estas bases están
afiliadas a Blizzard.
