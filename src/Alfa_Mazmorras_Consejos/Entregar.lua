-- Alfa - Consejos de mazmorras: se los da a Alfa_Mazmorras al cargar (1.5.0, O57). toxic3000 / La Jauría. GPL-3.0.
-- Va al final del .toc: para entonces cada archivo de Consejos/ ya puso lo suyo en M.Consejos.
local _, M = ...
local Mz = rawget(_G, "AlfaMazmorras")
if type(Mz) == "table" and type(Mz.RecibirConsejos) == "function" and type(M.Consejos) == "table" then
	Mz.RecibirConsejos(M.Consejos)
end
