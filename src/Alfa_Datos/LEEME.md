# Alfa_Datos

Los datos propios de Alfa (1.4.6, fase 3 de docs/PLAN-SIN-POLESTAR.md). Los arma
`python -I tools/datos.py` desde dos bases libres de servidores; no se editan a mano.

- VMaNGOS (https://github.com/vmangos/core), GPL-2.0 o posterior: LICENSE-VMaNGOS.txt
- CMaNGOS Classic-DB (https://github.com/cmangos/classic-db), GPL-3.0: LICENSE-CMaNGOS.md y COPYRIGHT-CMaNGOS.md

Solo números, lugares y relaciones (ids, coordenadas del mundo, quién da y recibe
cada misión, qué suelta qué, qué suelta cada jefe y qué encuentro cierra, qué vende
cada comerciante y a qué precio, el rango y los niveles de cada PNJ). Ningún
texto de Blizzard: los nombres los da el juego.
Historia.lua (1.5.6) sale del juego instalado, no de las bases: las líneas de historia
de Forever y las zonas de sus misiones (solo ids y coordenadas; tools/casc.py).
En Mazmorras.lua (1.5.7), «encuentros_juego» y los jefes de las mazmorras de Forever
también salen del juego instalado (DungeonEncounter: solo números de encuentro, mapa y
orden); «planos» y Contenido.lua (domar, armas, bolsas, especializaciones, reputación,
fiestas) salen de las bases. Metas.lua (1.7.2, tools/metas.py) también: dónde se hace, o cómo
se consigue, lo que pide una misión y los demás archivos no dicen.
World of Warcraft es marca de Blizzard Entertainment; ni Alfa ni estas bases están
afiliadas a Blizzard.
