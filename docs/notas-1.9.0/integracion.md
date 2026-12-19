# 1.9.0, integración

- Choques al juntar las tres ramas: ninguno. Los JSON del manual se devolvieron a CRLF.
- Rusos cortados: con todo junto, `prueba_190_combinaciones` dejaba 2 («Наборы», título de «Preajustes» en Vista y Curación) porque el banco medía el cirílico en negrita con 0,64; igual que `prueba_190_paginas_letra`, con ruRU usa 0,7. Con eso 0 cortes en los 10 idiomas, en las dos escenas.
- Escenas viejas puestas al día: 132_hoy, 137_oro, 137_receta y 171_pelea esperaban las bolsas armadas al instante (ahora la primera apertura va por cuadros: avanzan cuadros); 171_confirmar y 177_confirmar marcan como vistos los puntos de la 1.9.0 (`Confirmar190`), que si no ocupan los cinco lugares.
- Lo que encontró la batería y se arregló: «Ana usa Alfa 1.8.9…» se repetía tras cada /reload (`Manada/Grupo.lua`, `versionDicha`). Parpadeos de tiempo de la corrida (184 pc_lenta y paginas «rutas» a 42 ms de 40) pasan repetidos; ya los repite `prueba.py`.
