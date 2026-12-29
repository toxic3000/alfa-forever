-- banco: BANCO_FIEL=1
-- Foto de la 2.0.0 para el cartel: «Cómo voy», «Ver qué sigue» al 60 (accesos, tu pieza más floja y el oro de la épica).
-- Lo que falta, cuántas misiones son, qué pieza sigue y de dónde sale lo calcula Alfa. El banco no trae los nombres del juego:
-- aquí van los de verdad, en español, de lo que sale en la foto.
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(name, root) local e, l, b, w, h = DUMP(root) SNAPSHOTS[name] = { entries = e, l = l, b = b, w = w, h = h } end
PRUEBA_AREA("foto de lo que sigue 2.0.0")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 60, oficios = { [762] = { 75, 75 } } })
GetMoney = function() return 640 * 10000 end
PRUEBA_ENTRAR()
dofile("tools/banco/floja172.lua")
local N, AD, CI = AlfaNucleo, AlfaDatos, C_Item
local C, P = N.Cliente, NS_OF("Alfa_Inicio").Pagina
local Fl = NS_OF("Alfa_Builds").Floja
local OBJETO = { [12344] = "Lacre de Ascensión", [13704] = "Llave esqueleto", [11919] = "Grebas de placas de risco" }
local MUNDO = { instancia = { [229] = "Cumbre de Roca Negra", [289] = "Scholomance" }, mision = { [4501] = "Cuidado con los pterrordáctilos" } }
local info, corto, nombre = CI.GetItemInfo, CI.GetItemNameByID, AD.Nombre
local function id(x) return tonumber(tostring(x):match("item:(%d+)")) or tonumber(x) end
CI.GetItemInfo = function(x) local r = { info(x) } if r[1] and OBJETO[id(x)] then r[1] = OBJETO[id(x)] end return unpack(r, 1, 14) end
CI.GetItemNameByID = function(x) return OBJETO[id(x)] or corto(x) end
AD.Nombre = function(tipo, i) return MUNDO[tipo] and MUNDO[tipo][i] or nombre(tipo, i) end
C.RangoOficio = function(i) return i == 762 and 75 or 0 end
-- ya tiene el amuleto de Onyxia, la llave de Stratholme y la de La Masacre, y ya hizo la sintonización del Núcleo
local hecha = C.MisionHecha
C.MisionHecha = function(q) return q == 7848 or hecha(q) end
F172.BOLSAS = { [16309] = 1, [12382] = 1, [18249] = 1 }
-- todo verde de su nivel, con las botas diez niveles más abajo
F172.Vestir({ floja = 8 })
F172.Poner(13, 11815) F172.Poner(14, 13965)
N.Equipo.Invalidar()
Fl.Olvidar()
P.AbrirCamino()
for _ = 1, 160 do TIEMPO(0.05) end
local v = P.Camino.v
v:SetTamano(920, 508)
TIEMPO(1)
for _, e in ipairs(P.Camino.rejSigue.elementos) do print("   " .. e.Titulo:GetText() .. " = " .. e.Texto:GetText()) end
REVISA(#P.Camino.rejSigue.elementos == 4, "no salen las cuatro tarjetas de la foto")
SNAP("200-sigue", v)
PRUEBA_FIN()
