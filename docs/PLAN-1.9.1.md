# Alfa 1.9.1: 50 mejoras comprobables

Toxic dio su visto bueno a las 50 el 21/12/2026. Cada una se cuenta como «hoy → meta» y lleva su escena del banco que falla con el código de antes.
Los datos de «hoy» salen de `tools/leer_juego.py --detalle` (juego guardado el 21/12 20:17, 1.9.0) y de `docs/notas-1.9.0/bateria.md`.

Reglas: antes de hacer una, buscar en el código que no exista ya (si existe, se dice y se propone otra). Nada nuevo en el menú. Nada pesado en pelea.
No subir un tope de una prueba para que pase. Lo que no se pueda medir en el banco se dice así.

## Sobrevivir
1. Qué te tumbó: 0 de 5 caídas → 5 de 5.
2. «Llévame por otro lado»: la flecha rodea una zona peligrosa; 0 de 100 rutas la cruzan si hay rodeo.
3. La flecha rodea un lugar con 2 caídas o más.
4. A la tercera caída en una zona, ofrecer otra.
5. «Viene uno más» distingue uno, dos y tres o más.
6. «¿Puedo con esto?» sale (hoy 0 líneas de 40 intentos, todos «sin placa»).
7. Los minutos que costó cada caída.
## Rutas y flecha
8. Búsquedas repetidas por camino 3,9 → 1. 9. El mismo destino otra vez 13 → 0. 10. Espera del mapa a pie 1,6 s → menos de 0,5.
11. Búsqueda más larga 1,3 s → menos de 0,5. 12. Destinos sin camino 10 de 1 000 → 0 (Piedramar). 13. Caminos que acaban más lejos del destino → 0.
14. Tiempo prometido contra real: error menor al 20 %.
## Fluidez
15. Seguir una misión (Rutas/Seguida.lua:161) 53 ms → menos de 16. 16. PLAYER_ENTERING_WORLD 59 → 25. 17. Recoger basura (Nucleo/Medidas.lua:687) 44 → 10.
18. Tocar la ventana 35 → 16. 19. Fondo «desbloquear» (Rutas/Tareas.lua) 12,3 → 8. 20. Cuadro al entrar 118 → 60. 21. Memoria 72 → 60 MB.
22. Carga 1,1 → 0,8 s. 23. Guardado 788 → 500 KB. 24. PC lenta: 3 fallas → 0. 25. Talentos 66 e Inicio 44 → 40 ms (PC x2).
26. Ficha de personaje 36 y de objeto 31 → 16 ms. 27. Tirones sin causa 2 → 0.
## Avance, oro y equipo
28. Ritmo bajo 20 min: proponer algo mejor. 29. Línea de la sesión contra tu promedio. 30. «Ya no lo quiero» pregunta por qué y no repite parecidos.
31. «Plan quitado» deja de ser aviso: «Deshacer» ahí mismo. 32. Meta diaria de oro para la montura. 33. Ofrecer la vuelta de oro donde más rinde.
34. Pieza descartada: dónde está la mejora de esa ranura. 35. «Por abrir»: marca en el objeto, sin aviso.
## Menos ruido
36. Avisos 66 → 35. 37. Los que dice Lya 40 → 20. 38. 8 avisos importantes sin botón → 0.
39 a 43: cambian lo que se ve; primero el boceto para Toxic (menú «Más», Cómo voy, Estilo y sonido, Mi manada, mapa).
## Pruebas
44. Reporte de antes y después entre versiones. 45. Cobertura 41 → 55 %. 46. motor/Rares 8 y motor/Quests 27 → 40 %. 47. Archivos sin escena 37 → 15.
48. Sesión de 4 horas: la memoria crece menos de 5 %. 49. Batería completa 23 → 12 min. 50. 126 textos SALE del mapa en alemán y ruso: 0 reales.
