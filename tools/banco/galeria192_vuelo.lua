-- Foto de la 1.9.2 para el cartel: la barra de vuelo con sus escalas (el viaje de prueba_192_vuelo_y_cursor.lua).
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(name, root) local e, l, b, w, h = DUMP(root) SNAPSHOTS[name] = { entries = e, l = l, b = b, w = w, h = h } end
PRUEBA_AREA("foto del vuelo 1.9.2")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local MC = NS_OF("Alfa_Comodidades")
local NODOS = { [901]={c=1,wx=0,wy=0},[902]={c=1,wx=1000,wy=0},[903]={c=1,wx=2000,wy=0},[904]={c=1,wx=4000,wy=0} }
local NOMBRES = { "Orgrimmar, Durotar", "Encrucijada, Los Baldíos", "Campamento Taurajo, Los Baldíos", "Cima del Trueno, Mulgore" }
local SEG = { ["901>902"]=40,["902>903"]=40,["903>904"]=80,["901>904"]=160 }
local aire, reloj = false, 1790000000
time = function() return reloj end
TaxiNodeName = function(i) return NOMBRES[i] end
GetNumRoutes = function() return 3 end
TaxiGetNodeSlot = function(_, i, o) return o and i or i + 1 end
GetTaxiMapID = function() return 1411 end
NumTaxiNodes = function() return 4 end
C_TaxiMap = { GetAllTaxiNodes = function() local t = {} for i = 1, 4 do t[i] = { nodeID = 900+i, slotIndex = i, name = NOMBRES[i], state = i==1 and 0 or 1 } end return t end }
N.Viaje.Nodo = function(id) return NODOS[id] end
N.Viaje.TiempoVuelo = function(a,b) return SEG[a..">"..b], true end
N.Cliente.EnVuelo = function() return aire end
N.Cliente.PosicionJugador = function() return 1, 1500, 0 end
local VR, V = MC.VueloReloj, MC.Vuelo
local f = VR.Armar()
FIRE_EVENT("TAXIMAP_OPENED")
V.AlTomar(4) VR.AlTomar(4)
aire = true
VR.Latir() NOW = NOW + 60 reloj = reloj + 60 VR.Latir()
N.Emitir("FLIGHT_STARTED", "x", 160)
V.Actualizar() TIEMPO(1) VR.Latir()
f:SetAlpha(1)
SNAP("192-vuelo", f)

PRUEBA_FIN()
