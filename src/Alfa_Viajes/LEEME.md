# Alfa_Viajes

La red de viaje propia de Alfa (1.4.9, «navegación propia»). La arma
`python -I tools/viajes.py` desde dos bases libres de servidores; no se edita a mano.
La lee `motor/Alfa/Viaje/Datos.lua` (AlfaViaje) la primera vez que algo pide una ruta.

- VMaNGOS (https://github.com/vmangos/core), GPL-2.0 o posterior: LICENSE-VMaNGOS.txt
- CMaNGOS Classic-DB (https://github.com/cmangos/classic-db), GPL-3.0: LICENSE-CMaNGOS.md y COPYRIGHT-CMaNGOS.md

Solo números, lugares y relaciones (ids, coordenadas del mundo en yardas, qué vuelo sale
de dónde, cada cuánto pasa un barco, a dónde lleva un portal). Ningún texto de Blizzard:
los nombres los da el juego. Los barcos y naves nuevos de WoW Forever (la Isla Zephras,
Ventormenta-Auberdine, Menethil-Costasur-Auberdine, Tanaris-el puerto del este) salen del
juego instalado (sus paradas, de TaxiPathNode, con tools/casc.py). Lo demás que solo
tiene Forever y el juego no trae en sus datos (vuelos nuevos, horarios) lo aprende Alfa al jugar.
World of Warcraft es marca de Blizzard Entertainment; ni Alfa ni estas bases están
afiliadas a Blizzard.
