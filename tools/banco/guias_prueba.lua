-- Un paquete de guías hecho a mano, solo para el banco (1.5.0): Villanorte 1-6
-- con misiones de verdad de Alfa_Datos (Deputy Willem 823, Marshal McBride 197,
-- Eagan Peltskinner 196), en el formato de docs/notas-1.5.0/formato-guias.md.
-- No viaja en el zip: lo carga prueba_150_motor_guias.lua con loadfile.
local G = AlfaGuia
if not (G and G.Registrar) then return false end

G.Catalogo(1, {
	{ "prueba/villanorte", nil, "A", "Human", nil, 1, 6, 1429, "prueba", "prueba/elwynn" },
	{ "prueba/elwynn", nil, "A", "Human,Dwarf", nil, 6, 10, 1429, "prueba" },
	-- una que vive en un paquete a pedido que no existe (se pide y falla bien)
	{ "prueba/paquete", "Alfa_Guias_Prueba", "A", nil, nil, 10, 12, 1436, "prueba" },
	-- una de la Horda: no es para un humano
	{ "prueba/horda", nil, "H", "Orc", nil, 1, 6, 1411, "prueba" },
})

G.Registrar({ id = "prueba/villanorte", esquema = 1, faccion = "A", razas = "Human", niveles = { 1, 6 }, zona = 1429,
	categoria = "prueba", siguiente = "prueba/elwynn",
	pasos = [[
-- Villanorte
Z1429
A783@823
E783@197 A7@197
A5261@823
E5261@196 A33@196
H33 H7
E33@196 E7@197 A15@197 A18@823
I=0,-8900,-150,20
H15 H18
E15@197 E18@823
C159x5?
P1@6774
S6
]] })

G.Registrar({ id = "prueba/elwynn", esquema = 1, faccion = "A", niveles = { 6, 10 }, zona = 1429, categoria = "prueba",
	pasos = {
		{ seccion = 1429, objetivos = { { tipo = "aceptar", mision = 54, pnj = 197 } } },
		{ objetivos = { { tipo = "entregar", mision = 54, pnj = 240 }, { tipo = "aceptar", mision = 62, pnj = 240 } } },
		{ objetivos = { { tipo = "subir", nivel = 10 } } },
	} })

return true
