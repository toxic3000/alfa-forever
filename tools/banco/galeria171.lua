-- banco: BANCO_FIEL=1
-- Galería, carteles y manual de la 1.7.1 (tools/cartel.py, tools/manual.py): solo toma fotos.
--   171-zona       la Enciclopedia con lo que más deja en los Páramos de Poniente
--   171-busquedas  la misma, con «Mis búsquedas» abierto
PRUEBA_AREA("galería 1.7.1")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local V, Cat, Bq = E.V, E.Cat, E.Busquedas
local PARAMOS = 1436
SNAPSHOTS = SNAPSHOTS or {}

-- Los nombres que el juego daría (Alfa no los trae) y precios de subasta inventados, en cobre.
local PNJ = { [117] = "Gnoll Zarpa Río", [98] = "Capataz Zarpa Río", [95] = "Contrabandista Defias", [589] = "Saqueador Defias",
  [590] = "Merodeador Defias", [504] = "Trampero Defias", [547] = "Gran Colmipúa", [157] = "Colmipúa", [454] = "Colmipúa joven",
  [456] = "Oráculo menor múrloc", [36] = "Gólem cosechador", [1109] = "Desgarracarne", [834] = "Coyote", [501] = "Herborista Zarpa Río",
  [452] = "Bandido Zarpa Río", [458] = "Cazador múrloc", [122] = "Salteador Defias", [449] = "Matón Defias", [453] = "Místico Zarpa Río",
  [124] = "Bruto Zarpa Río", [517] = "Oráculo múrloc", [115] = "Segador", [480] = "Gólem oxidado", [573] = "Segador de Enemigos 4000",
  [1216] = "Múrloc de la costa", [7053] = "Klaven", [7067] = "Dron de Ventura y Cía.", [830] = "Reptador de arena",
  [154] = "Gran Desgarracarne", [1725] = "Vigía Defias", [127] = "Cazamareas múrloc", [594] = "Secuaz Defias", [1065] = "Chamán Zarpa Río", [500] = "Explorador Zarpa Río" }
local OBJ = {}
local PRECIO = {}
for linea in ([[2589|Paño de lino|240
2592|Paño de lana|410
769|Trozo de carne de jabalí|95
2672|Carne de lobo correosa|80
774|Malaquita|900
818|Ojo de tigre|1500
1210|Gema de las Sombras|2600
1206|Ágata musgosa|5200
2406|Patrón: botas de cuero finas|3800
2453|Raíz de hierba cardenal|700
118|Poción de sanación menor|130
858|Poción de sanación inferior|420
159|Agua de manantial refrescante|5
414|Queso de Dalaran|20
2447|Flor de paz|300
765|Hojaplata|260
2452|Brezospina|850
5503|Carne de almeja|110
5523|Almeja pequeña|150
4306|Paño de seda|980
1468|Aleta de múrloc|45
729|Carne de buitre fibrosa|140
730|Ojo de múrloc|90
731|Hocico de colmipúa|160
723|Hígado de colmipúa|210
3173|Carne de oso|230
2886|Costilla de jabalí|60]]):gmatch("[^\n]+") do
  local id, nombre, p = linea:match("^(%d+)|([^|]+)|(%d+)")
  OBJ[tonumber(id)], PRECIO[tonumber(id)] = nombre, tonumber(p)
end
local n0 = C_Item.GetItemNameByID
C_Item.GetItemNameByID = function(id) return OBJ[tonumber(id)] or (n0 and n0(id)) end
C_Item.IsItemDataCachedByID = function() return true end
for id, nombre in pairs(PNJ) do E.nombresPnj[id] = nombre end
C_TooltipInfo = rawget(_G, "C_TooltipInfo") or {}
local h0 = C_TooltipInfo.GetHyperlink
C_TooltipInfo.GetHyperlink = function(enlace, ...)
  local id = tonumber(tostring(enlace):match("^unit:Creature%-0%-0%-0%-0%-(%d+)%-"))
  if id and PNJ[id] then return { lines = { { leftText = PNJ[id] } } } end
  return h0 and h0(enlace, ...) or nil
end
local C0 = rawget(_G, "AlfaComercio")
rawset(_G, "AlfaComercio", setmetatable({ Valor = function(id) return { neto = PRECIO[id] or 1, conocido = true } end }, { __index = C0 }))
N.Cliente.PosicionEnMapa = function() return PARAMOS, 50, 50 end

local function esperar()
  for _ = 1, 4000 do
    if V.Visible() and Cat.Listo(V.est.tipo) and V.est.pend == nil and #(V.est.resultados[V.est.tipo] or {}) > 0 then break end
    RUN_TIMERS(1)
  end
  TIEMPO(3)
end
local function foto(nombre, raiz)
  local entries, l, b, w, h = DUMP(raiz)
  SNAPSHOTS["171-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

PASO("las fotos", function()
  Bq.Guardar({ tipo = "objeto", texto = "", filtros = { zona = PARAMOS, calidad = "2+", orden = "probable" }, nombre = "Páramos de Poniente · Poco común o mejor" })
  V.UsarBusqueda(Bq.LISTAS[2]) esperar()
  V.ui.lf:Elegir(1) TIEMPO(3)
  foto("zona", AlfaEnciclopediaVentana)
  V.UsarBusqueda({ tipo = "objeto", texto = "", filtros = { zona = "aqui", calidad = "3+", orden = "deja" } }) esperar() -- (una sin guardar)
  V.MenuBusquedas(V.barras.objeto.controles[1]) TIEMPO(1)
  foto("busquedas", AlfaKitMenu)
  E.K.CerrarMenu()
  V.Cerrar()
  rawset(_G, "AlfaComercio", C0)
end)
PRUEBA_FIN()
