-- Alfa - Viaje: las franjas del mapa a pie (1.5.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo escribe tools/senderos.py empacar (no se edita a mano). Cada continente va en franjas de filas
-- de pedazos (533 yd de alto), una por paquete a pedido: Senderos.lua carga primero la de donde estás
-- y las demás solo cuando una búsqueda llega a ellas (antes, el continente entero en un cuadro).
--   AlfaSenderos.PARTES[mapa] = { { paquete, fila desde, fila hasta }, ... }   (fila = clave // 64)
-- 1.5.8: el grafo de puertas de cada continente (buscar por niveles, un paquete a pedido), el formato de los
-- pedazos (6: con atributos) y los costos con los que se calculó el grafo: el buscador los lee de aquí
-- (costo de un nodo = COSTO[clase de suelo] * PENDIENTE[clase de pendiente]). Formato: docs/notas-1.5.8/senderos.md.
AlfaSenderos = AlfaSenderos or {}
AlfaSenderos.PARTES = {
	[0] = { { "Alfa_Senderos_Este", 20, 31 }, { "Alfa_Senderos_Este_2", 32, 41 }, { "Alfa_Senderos_Este_3", 42, 49 }, { "Alfa_Senderos_Este_4", 50, 61 } },
	[1] = { { "Alfa_Senderos_Kalimdor", 0, 23 }, { "Alfa_Senderos_Kalimdor_2", 24, 29 }, { "Alfa_Senderos_Kalimdor_3", 30, 37 }, { "Alfa_Senderos_Kalimdor_4", 38, 43 }, { "Alfa_Senderos_Kalimdor_5", 44, 55 } },
	[2991] = { { "Alfa_Senderos_Zephras", 23, 29 } },
}
AlfaSenderos.PUERTAS = { [0] = "Alfa_Senderos_Este_Puertas", [1] = "Alfa_Senderos_Kalimdor_Puertas", [2991] = "Alfa_Senderos_Zephras_Puertas" }
AlfaSenderos.FORMATO = 6
AlfaSenderos.COSTO = { [0] = 1, [1] = 1.3, [2] = 3, [3] = 0.8 }
AlfaSenderos.PENDIENTE = { [0] = 1, [1] = 1.3, [2] = 2.5, [3] = 10 }
