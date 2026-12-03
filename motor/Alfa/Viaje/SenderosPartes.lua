-- Alfa - Viaje: las franjas del mapa a pie (1.5.7). toxic3000 / La Jauría. GPL-3.0.
--
-- Lo escribe tools/senderos.py empacar (no se edita a mano). Cada continente va en franjas de filas
-- de pedazos (533 yd de alto), una por paquete a pedido: Senderos.lua carga primero la de donde estás
-- y las demás solo cuando una búsqueda llega a ellas (antes, el continente entero en un cuadro).
--   AlfaSenderos.PARTES[mapa] = { { paquete, fila desde, fila hasta }, ... }   (fila = clave // 64)
AlfaSenderos = AlfaSenderos or {}
AlfaSenderos.PARTES = {
	[0] = { { "Alfa_Senderos_Este", 20, 30 }, { "Alfa_Senderos_Este_2", 31, 41 }, { "Alfa_Senderos_Este_3", 42, 48 }, { "Alfa_Senderos_Este_4", 49, 61 } },
	[1] = { { "Alfa_Senderos_Kalimdor", 0, 23 }, { "Alfa_Senderos_Kalimdor_2", 24, 28 }, { "Alfa_Senderos_Kalimdor_3", 29, 36 }, { "Alfa_Senderos_Kalimdor_4", 37, 42 }, { "Alfa_Senderos_Kalimdor_5", 43, 55 } },
	[2991] = { { "Alfa_Senderos_Zephras", 23, 29 } },
}
