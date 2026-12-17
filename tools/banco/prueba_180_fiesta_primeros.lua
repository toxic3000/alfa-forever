-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.0 (plan, punto 18): los primeros 10 minutos de alguien nuevo, en plena fiesta.
--
-- El 16/12/2026 empezó la Fiesta de Invierno y prueba_172_primeros (con BANCO_FECHA=real) contó 4 mensajes sin
-- pedirlos en los primeros 10 minutos de un personaje nuevo: a los 20 s salía «Llegó Fiesta de Invierno · ¿Le pongo a
-- Alfa un adorno de temporada?». La meta de la 1.7.2 es 3. Aquí se juega la misma escena con la fiesta encendida
-- (K.fechaPrueba) y debe seguir en 3.
AlfaNucleo.Kit.fechaPrueba = { 12, 16 }
local f = io.open("tools/banco/prueba_172_primeros.lua", "rb")
assert(loadstring(f:read("*a"), "@prueba_172_primeros.lua"))()
f:close()
