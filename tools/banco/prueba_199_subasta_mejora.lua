-- Prueba de la 1.9.9: en la subasta, lo que te mejora y te alcanza (en el panel que ya cuelga de ella).
--
-- Hasta la 1.9.8 había que abrir pieza por pieza y comparar a ojo, y nada decía si el precio se comía el oro de la montura.
--   S1  sin buscar nada: lo del último escaneo, una por ranura, con cuánto mejora, su precio y la hora; nada viejo ni que no pueda
--   S2  al buscar, primero lo que se ve en su búsqueda; hasta cinco; nada suyo, sin compra directa ni que no le alcance
--   S3  el sufijo cuenta: la misma pieza «del oso» y «del búho» no valen lo mismo, y con su enlace deja de ser aproximada
--   S3b abrir un sufijo no quita los otros de la misma pieza; si ya no queda ninguna a la venta, su renglón se va, y si la
--       respuesta aún no llega completa, no se quita nada
--   S4  no estorba: con la lista de la visita va debajo; con un objeto puesto no sale
--   S5  el oro de la montura no se toca: no recomienda, y lo dice en una línea; si ya sabe montar, sí
--   S6  el oro que junta su plan, tampoco
--   S6b salvo para la pieza que ese plan junta para comprar («Tu siguiente escalón» suma el precio de su arma): esa sí sale
--   S6c el oro de un plan se suelta: al terminarlo, al tener ya lo que se compraba con él o al gastarlo tras juntarlo; lo que
--       juntas antes de esa meta no cuenta como compra
--   S6d lo de la primera montura sigue apartado entre aprender a montar y tener el animal; la épica solo si sigues su plan
--   S7  Alfa no busca, no compra y no deja nada al cerrar; en pelea no cuenta
--   S8  datos secretos o a medias: sin error y sin renglón
PRUEBA_AREA("1.9.9 subasta: te mejora")
dofile("tools/banco/subasta198.lua")
MONTA = 75
JUGADOR({ bando = "Horda", raza = "Orco", clase = "WARRIOR", nivel = 39, oficios = {} })
do
  local antes = C_SkillInfo.GetSkillLineInfoByID
  C_SkillInfo.GetSkillLineInfoByID = function(id, ...) if id == 762 then return { rank = MONTA, maxRank = 75, isHeader = false, name = "Equitación" } end return antes(id, ...) end
end
ORO = 680000
GetMoney = function() return ORO end
PRUEBA_ENTRAR()
local viejoInfo = C_Item.GetItemInfo
dofile("tools/banco/floja172.lua")
local N, AD = AlfaNucleo, AlfaDatos
local E = N.Equipo
local Co = NS_OF("Alfa_Comercio")
local Tm, Ve = Co.TeMejora, Co.Vender
if not REVISA(Tm and type(Tm.Lista) == "function", "en la subasta, nada dice qué te mejora y te alcanza") then return PRUEBA_FIN() end

-- El sufijo, como el juego: el séptimo campo del enlace suma estadísticas (inventadas aquí: 1 «del oso», 2 «del búho»).
local SUF = { [1] = { ITEM_MOD_STRENGTH_SHORT = 40, ITEM_MOD_STAMINA_SHORT = 10 }, [2] = { ITEM_MOD_SPIRIT_SHORT = 40 } }
local function sufijo(x) return tonumber(tostring(x):match("item:%d+:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:(%d+)")) end
local st, inf = C_Item.GetItemStats, C_Item.GetItemInfo
C_Item.GetItemStats = function(x)
  local t = st(x)
  for k, v in pairs(SUF[sufijo(x) or 0] or {}) do t[k] = (t[k] or 0) + v end
  return t
end
C_Item.GetItemInfo = function(x)
  local id = tonumber(tostring(x):match("item:(%d+)")) or tonumber(x)
  if S198.OBJ[id or 0] then return S198.Info(x) end
  return inf(x)
end
GetItemInfo = C_Item.GetItemInfo
local hechas = { compra = 0, busca = 0 }
for _, f in ipairs({ "PlaceBid", "StartCommoditiesPurchase", "ConfirmCommoditiesPurchase" }) do C_AuctionHouse[f] = function() hechas.compra = hechas.compra + 1 end end
for _, f in ipairs({ "SendBrowseQuery", "SendSearchQuery", "SearchForItemKeys" }) do C_AuctionHouse[f] = function() hechas.busca = hechas.busca + 1 end end

local BUSQUEDA, SUBASTAS = {}, {}
C_AuctionHouse.GetBrowseResults = function() return BUSQUEDA end
C_AuctionHouse.GetNumItemSearchResults = function(k) return #(SUBASTAS[k.itemID] or {}) end
C_AuctionHouse.GetItemSearchResultInfo = function(k, i) return (SUBASTAS[k.itemID] or {})[i] end
local function buscar(l) BUSQUEDA = l FIRE_EVENT("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") RATO198() RATO198() end
local function r(id, precio, op)
  op = op or {}
  return { itemKey = { itemID = id, itemLevel = 0, itemSuffix = op.suf or 0, battlePetSpeciesID = 0 }, minPrice = precio, totalQuantity = 1, containsOwnerItem = op.mio or false }
end
local function texto() local p = Ve.Panel() return p and p:IsShown() and S198.Textos(p) or "" end
local function ids() local t = {} for _, x in ipairs((Tm.Lista())) do t[#t + 1] = x.id end return table.concat(t, " ") end
local function tiene(id) for _, x in ipairs((Tm.Lista())) do if x.id == id then return x end end end

F172.Vestir({ atras = 12 })
-- piezas de verdad que le mejoran, una lista por ranura, y otras que no
local porRanura, malas, altas = {}, {}, {}
AD.CadaObjeto(function(id)
  local o = AD.Objeto(id)
  if o and o.liga ~= 1 and (o.calidad == 2 or o.calidad == 3) and (o.req or 0) >= 28 and (o.req or 0) <= 45 and E.Ranuras(o.inv) then
    local x = E.QueMejora(id, { catalogo = "solo" })
    if x and x.mejora and o.req <= 39 then
      porRanura[x.ranura] = porRanura[x.ranura] or {}
      table.insert(porRanura[x.ranura], id)
    elseif x and x.luego then altas[#altas + 1] = id
    elseif x and not x.usable then malas[#malas + 1] = id end
  end
end)
local buenas = {}
for _, s in ipairs({ 1, 3, 5, 6, 7, 8, 9, 10, 15 }) do for k = 1, 2 do if porRanura[s] and porRanura[s][k] then buenas[#buenas + 1] = porRanura[s][k] end end end
print("MEDIDA buenas " .. #buenas .. ", no puede " .. #malas .. ", le falta nivel " .. #altas)

PASO("S1: lo del escaneo, sin buscar nada", function()
  REVISA(#buenas >= 8 and #malas > 0 and #altas > 0, "la prueba no halló sus piezas")
  for _, id in ipairs(buenas) do S198.Precio(id, 20000, 1) end
  S198.Precio(malas[1], 100, 1) S198.Precio(altas[1], 100, 1)
  -- una muy buena, pero con precio de hace días
  local vieja = porRanura[2] and porRanura[2][1] or porRanura[11] and porRanura[11][1]
  if vieja then Co.Reino().p[vieja] = nil Co.Anotar(vieja, 100, 1, 1, Co.Ahora() - 30 * 86400) end
  S198.Bolsas({})
  S198.Abrir() RATO198() RATO198()
  print("PANEL:\n" .. texto())
  local l = Tm.Lista()
  REVISA(#l == 5, "no salen cinco: " .. #l)
  local ran, antes = {}, math.huge
  for _, x in ipairs(l) do
    REVISA(not ran[x.ranura], "dos del escaneo para la misma ranura: " .. tostring(x.ranura))
    ran[x.ranura] = true
    REVISA(x.delta <= antes, "no va de la que más te da a la que menos")
    antes = x.delta
    REVISA(texto():find("Pieza " .. x.id, 1, true), "no dice cuál")
  end
  REVISA(not tiene(malas[1]) and not tiene(altas[1]), "sale algo que no puede llevar todavía")
  REVISA(not (vieja and tiene(vieja)), "sale un precio de hace un mes")
  local t = texto()
  REVISA(t:find("Te mejora y te alcanza", 1, true) and t:find(Co.Dinero(20000), 1, true) and t:find("hace", 1, true) and (t:find("%+%d+ %%") or t:find("mucho mejor", 1, true)), "no dice cuánto mejora, a cuánto o de cuándo es")
  REVISA(t:find("compras tú", 1, true), "no dice que comprar es suyo")
end)

PASO("S2: primero lo que se ve en su búsqueda", function()
  local a, b, c, d = porRanura[7][1], porRanura[8][1], porRanura[3][1], porRanura[1][1]
  buscar({ r(a, 15000), r(malas[1], 100), r(b, 700000), r(c, 9000, { mio = true }), r(d, nil), r(altas[1], 100), r(2589, 10) })
  local l = Tm.Lista()
  REVISA(l[1] and l[1].id == a and l[1].visto and l[1].precio == 15000, "no va primero la de su búsqueda, a su precio: " .. ids())
  REVISA(#l <= 5, "más de cinco")
  for _, x in ipairs(l) do
    REVISA(x.precio <= ORO, "sale algo que no le alcanza")
    if x.visto then REVISA(x.id == a, "de la búsqueda sale lo que no debía: " .. x.id) end
  end
  local muchas = {}
  for _, id in ipairs(buenas) do muchas[#muchas + 1] = r(id, 5000 + id) end
  buscar(muchas)
  l = Tm.Lista()
  REVISA(#l == 5 and l[5].visto, "con muchas, las cinco no son de su búsqueda")
end)

PASO("S3: el sufijo cuenta", function()
  local id = porRanura[5][1]
  buscar({ r(id, 8000, { suf = 1 }), r(id, 3000, { suf = 2 }) })
  local oso, buho
  for _, x in ipairs((Tm.Lista())) do if x.id == id and x.visto then if x.precio == 8000 then oso = x else buho = x end end end
  REVISA(oso and oso.aprox, "la «del oso» no sale, o no dice que es aproximada")
  REVISA(oso and (not buho or oso.delta > buho.delta), "los dos sufijos valen lo mismo")
  REVISA(texto():find("\226\137\136", 1, true), "lo aproximado no lleva «≈»")
  -- abre la pieza: cada subasta trae su enlace
  local enlace = "|cff1eff00|Hitem:" .. id .. "::::::1:777:|h[Pieza " .. id .. "]|h|r"
  SUBASTAS[id] = { { itemLink = enlace, buyoutAmount = 7500, quantity = 1 }, { itemLink = enlace, buyoutAmount = 9900, quantity = 1 }, { itemLink = enlace, quantity = 1, bidAmount = 5 } }
  FIRE_EVENT("ITEM_SEARCH_RESULTS_UPDATED", { itemID = id, itemLevel = 0, itemSuffix = 1, battlePetSpeciesID = 0 })
  RATO198() RATO198()
  local x, n = nil, 0
  for _, y in ipairs((Tm.Lista())) do if y.id == id and y.enlace == enlace then x, n = y, n + 1 end end
  REVISA(n == 1 and not x.aprox and x.precio == 7500, "con su enlace no quedó exacta, al precio más bajo de compra directa")
  local real = E.QueMejora(enlace)
  local pp
  for _, q in ipairs(N.PuntosPorProbar and N.PuntosPorProbar() or {}) do if q.id == "comercio.teMejora" then pp = q end end
  REVISA(pp and pp.hecho() == "si", "/alfa confirmar no ve que el sufijo cuenta")
  REVISA(x and math.abs(x.delta - real.delta) < 1e-6, "no es la cuenta de todo Alfa")
end)

PASO("S3b: cada sufijo por su lado, y lo vendido se va", function()
  local id = porRanura[5][1]
  local function clave(s) return { itemID = id, itemLevel = 0, itemSuffix = s, battlePetSpeciesID = 0 } end
  local function enlace(s) return "|cff1eff00|Hitem:" .. id .. "::::::" .. s .. ":777:|h[Pieza " .. id .. "]|h|r" end
  local function abrir(s, precio)
    SUBASTAS[id] = precio and { { itemLink = enlace(s), buyoutAmount = precio, quantity = 1 } } or {}
    FIRE_EVENT("ITEM_SEARCH_RESULTS_UPDATED", clave(s)) RATO198() RATO198()
  end
  local function sale(s) for _, x in ipairs((Tm.Lista())) do if x.enlace == enlace(s) then return x end end end
  SUF[3] = { ITEM_MOD_STRENGTH_SHORT = 30 }
  buscar({})
  abrir(1, 8000) abrir(3, 3000)
  REVISA(sale(3), "la segunda que abrió no sale")
  REVISA(sale(1), "al abrir otro sufijo desapareció la primera, que sigue a la venta")
  local completa = false
  C_AuctionHouse.HasFullItemSearchResults = function() return completa end
  abrir(1, nil)
  REVISA(sale(1), "quitó una pieza sin saber todavía si se vendió")
  completa = true
  abrir(1, nil)
  REVISA(not sale(1), "sigue diciendo una pieza que ya no está a la venta")
  REVISA(sale(3), "quitó también la otra")
  SUBASTAS[id] = { { itemLink = enlace(3), buyoutAmount = 3000, quantity = 1, containsOwnerItem = true } }
  FIRE_EVENT("ITEM_SEARCH_RESULTS_UPDATED", clave(3)) RATO198() RATO198()
  REVISA(not sale(3), "dice una que solo es suya")
  C_AuctionHouse.HasFullItemSearchResults, SUBASTAS[id] = nil, nil
  buscar({})
end)

PASO("S4: no estorba", function()
  S198.Precio(4306, 200)
  S198.Bolsas({ { 4306, 20 } })
  RATO198()
  local t = texto()
  local a, b = t:find("Paño de seda", 1, true), t:find("Te mejora y te alcanza", 1, true)
  REVISA(t:find("Qué publicar", 1, true) and a and b, "no salen las dos cosas:\n" .. t)
  local p = Ve.Panel()
  REVISA(p.Visita.filas[1].Nombre:GetTop() > p.Visita.Mejora.Titulo:GetTop(), "lo que te mejora va antes de lo que publicas")
  -- nada fuera del panel ni encimado
  local fondo = p:GetBottom()
  local antes
  for _, f in ipairs(p.Visita.Mejora.filas) do
    if f.Nombre:IsShown() then
      REVISA(f.Detalle:GetBottom() >= fondo - 0.5, "un renglón se sale del panel")
      REVISA(not antes or f.Nombre:GetTop() <= antes + 0.5, "dos renglones encimados")
      antes = f.Detalle:GetBottom()
    end
  end
  S198.Poner(4306)
  t = texto()
  REVISA(t:find("Precio sugerido", 1, true) and not t:find("Te mejora", 1, true), "tapa el precio del objeto puesto")
  S198.Poner(nil)
  REVISA(texto():find("Te mejora y te alcanza", 1, true), "al quitarlo no vuelve")
  S198.Bolsas({})
end)

PASO("S5: el oro de la montura no se toca", function()
  MONTA = 0
  FIRE_EVENT("PLAYER_MONEY") RATO198()
  local libre, apartado, porque = AlfaRuta.OroLibre()
  REVISA(libre == 0 and porque == "montura" and apartado >= ORO, "no aparta lo de la montura: " .. tostring(libre))
  local l, ap = Tm.Lista()
  REVISA(#l == 0 and ap, "recomienda gastar el oro de la montura: " .. ids())
  local t = texto()
  REVISA(t:find("apartado para la montura", 1, true) and not t:find("te alcanza", 1, true), "no dice por qué no recomienda nada:\n" .. t)
  -- con más oro que la montura, lo que sobra
  ORO = apartado + 16000
  FIRE_EVENT("PLAYER_MONEY") RATO198()
  l = Tm.Lista()
  for _, x in ipairs(l) do REVISA(x.precio <= 16000, "se come el oro de la montura: " .. x.precio) end
  ORO = 680000
  MONTA = 75
  FIRE_EVENT("PLAYER_MONEY") RATO198()
  REVISA(#(Tm.Lista()) > 0, "ya sabe montar y no recomienda nada")
end)

PASO("S6: lo que junta su plan, tampoco", function()
  local Pl = NS_OF("Alfa_Rutas").Planes
  -- (con algo pendiente después: un plan terminado ya no aparta nada, S6c)
  local pl = Pl.Nuevo("Ahorro", { { tipo = "oro", cobre = 675000 }, { tipo = "nivel", nivel = 42 } })
  Pl.Seguir(pl.id)
  local libre, _, porque = AlfaRuta.OroLibre()
  REVISA(libre == 5000 and porque == "plan", "el plan no aparta su oro: " .. tostring(libre) .. " " .. tostring(porque))
  for _, x in ipairs((Tm.Lista())) do REVISA(x.precio <= 5000, "se come el oro del plan") end
  Pl.Dejar(pl.id)
end)

PASO("S6b: la pieza de ese plan sí", function()
  local Pl = NS_OF("Alfa_Rutas").Planes
  local suya, otra = porRanura[7][1], porRanura[8][1]
  buscar({ r(suya, 90000), r(otra, 90000) })
  local pl = Pl.Nuevo("Escalón", { { tipo = "oro", cobre = 675000 }, { tipo = "objeto", item = suya, cantidad = 1,
    fuente = { tipo = "subasta", id = suya, precio = 90000 } } })
  Pl.Seguir(pl.id)
  FIRE_EVENT("PLAYER_MONEY") RATO198()
  REVISA(tiene(suya), "su plan junta para comprarla y dice que el oro está apartado")
  REVISA(not tiene(otra), "se come el oro del plan con otra pieza")
  local f = NS_OF("Alfa_Builds").Floja.Fuente(suya)
  REVISA(f, "su pieza dejó de estar a su alcance por su propio plan")
  MONTA = 0
  REVISA(not tiene(suya), "se come el oro de la montura")
  MONTA = 75
  Pl.Dejar(pl.id)
  Pl.Borrar(pl.id)
  buscar({})
end)

PASO("S6c: el oro del plan se suelta cuando ya no junta nada", function()
  local Pl = NS_OF("Alfa_Rutas").Planes
  local C = N.Cliente
  local antes, bolsa, oro0 = C.CuantosObjetos, {}, ORO
  C.CuantosObjetos = function(id, ...) if bolsa[id] ~= nil then return bolsa[id] end return antes(id, ...) end
  local function plan(oro, metas) ORO = oro local pl = Pl.Nuevo("Mío", metas) Pl.Seguir(pl.id) FIRE_EVENT("PLAYER_MONEY") RATO198() return pl end
  local function pasa(oro) ORO = oro FIRE_EVENT("PLAYER_MONEY") RATO198() end
  local function fuera(pl) Pl.Dejar() Pl.Borrar(pl.id) end
  local AL = porRanura[7][1]
  -- (100000 es lo del animal, S6d: aquí ya lo tiene)
  IsMounted = function() return true end FIRE_EVENT("PLAYER_MOUNT_DISPLAY_CHANGED") IsMounted = function() return false end

  local pl = plan(700000, { { tipo = "oro", cobre = 600000 }, { tipo = "prof", linea = 762, nivel = 75 } })
  pasa(90000)
  local libre, apartado = AlfaRuta.OroLibre()
  REVISA(libre == 90000 and apartado == 0, "terminó el plan y su oro sigue apartado: " .. libre .. " " .. apartado)
  fuera(pl)

  bolsa[4306], bolsa[2589] = 0, 0
  pl = plan(100000, { { tipo = "oro", cobre = 200000 }, { tipo = "objeto", item = 4306, cantidad = 1 }, { tipo = "objeto", item = 2589, cantidad = 1 }, { tipo = "nivel", nivel = 42 } })
  REVISA(AlfaRuta.OroLibre() == 0, "con las compras pendientes no aparta su oro")
  bolsa[4306], bolsa[2589] = 1, 1
  REVISA(AlfaRuta.OroLibre() == 100000, "ya compró lo del plan y su oro sigue apartado")
  fuera(pl)

  bolsa[2589] = 1
  pl = plan(100000, { { tipo = "objeto", item = 2589, cantidad = 1 }, { tipo = "oro", cobre = 200000 }, { tipo = "nivel", nivel = 42 } })
  REVISA(AlfaRuta.OroLibre() == 0, "suelta el oro que todavía junta porque ya tenía lo de una meta de antes")
  fuera(pl)

  pl = plan(200000, { { tipo = "oro", cobre = 150000 }, { tipo = "nivel", nivel = 42 } })
  REVISA(AlfaRuta.OroLibre() == 50000, "recién juntado ya no lo aparta: " .. AlfaRuta.OroLibre())
  pasa(60000)
  REVISA(AlfaRuta.OroLibre() == 60000, "lo gastó en lo que era y sigue apartado")
  pasa(160000)
  REVISA(AlfaRuta.OroLibre() == 160000, "al volver a tener esa cifra lo aparta otra vez")
  fuera(pl)

  -- (con algo por pagar, solo eso)
  pl = plan(200000, { { tipo = "oro", cobre = 150000 }, { tipo = "objeto", item = AL, cantidad = 1, fuente = { tipo = "vende", id = AL, precio = 40000 } }, { tipo = "nivel", nivel = 42 } })
  pasa(60000)
  REVISA(AlfaRuta.OroLibre() == 20000, "no aparta justo lo que falta por pagar: " .. AlfaRuta.OroLibre())
  fuera(pl)
  C.CuantosObjetos = antes
  pasa(oro0)
end)

PASO("S6d: la montura, hasta tenerla; la épica, con su plan", function()
  local Pl, oro0, ul = NS_OF("Alfa_Rutas").Planes, ORO, UnitLevel
  N.DatosPersonaje("rutas").conMontura = nil
  local nivel = 40
  UnitLevel = function(u) return (u == nil or u == "player") and nivel or 1 end
  ORO = 850000
  local libre, apartado, porque = AlfaRuta.OroLibre()
  REVISA(apartado == 100000 and libre == 750000 and porque == "montura", "sabe montar, no tiene montura y no aparta lo que cuesta: " .. tostring(apartado))
  IsMounted = function() return true end FIRE_EVENT("PLAYER_MOUNT_DISPLAY_CHANGED") IsMounted = function() return false end
  REVISA(select(2, AlfaRuta.OroLibre()) == 0, "ya tiene montura y sigue apartando")
  nivel, ORO = 55, 4000000
  REVISA(AlfaRuta.OroLibre() == 4000000, "aparta la épica sin que siga su plan")
  local pl = Pl.SeguirPlantilla("epica")
  libre, apartado, porque = AlfaRuta.OroLibre()
  REVISA(pl and libre == 0 and porque == "plan", "sigue el plan de la épica y su oro no se aparta: " .. tostring(libre))
  if pl then Pl.Dejar() Pl.Borrar(pl.id) end
  UnitLevel, ORO = ul, oro0
end)

PASO("S7: Alfa solo lee", function()
  REVISA(hechas.compra == 0 and hechas.busca == 0, "Alfa compró o buscó por su cuenta: " .. hechas.compra .. " y " .. hechas.busca)
  local ic, de, n = InCombatLockdown, E.QueMejora, 0
  InCombatLockdown = function() return true end
  E.QueMejora = function(...) n = n + 1 return de(...) end
  buscar({ r(buenas[1], 100) })
  InCombatLockdown, E.QueMejora = ic, de
  REVISA(n == 0, "en pelea hizo la cuenta " .. n .. " veces")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  S198.Cerrar()
  REVISA(#(Tm.Lista()) == 0 and texto() == "", "cerrada la subasta, algo quedó")
end)

PASO("S8: datos secretos o a medias", function()
  S198.Abrir() RATO198()
  local isv = issecretvalue
  local SECRETO = setmetatable({}, { __eq = function() error("se comparó un secreto") end, __lt = function() error("se comparó un secreto") end })
  issecretvalue = function(v) return rawequal(v, SECRETO) or (isv and isv(v)) or false end
  buscar({ { itemKey = { itemID = SECRETO }, minPrice = 5 }, { itemKey = { itemID = buenas[1], itemSuffix = SECRETO }, minPrice = SECRETO }, {}, { itemKey = 5 } })
  for _, x in ipairs((Tm.Lista())) do REVISA(not x.visto, "salió un renglón de datos secretos") end
  issecretvalue = isv
  C_AuctionHouse.GetBrowseResults = nil
  C_AuctionHouse.GetItemSearchResultInfo = nil
  FIRE_EVENT("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
  FIRE_EVENT("ITEM_SEARCH_RESULTS_UPDATED", { itemID = buenas[1] })
  RATO198()
  S198.Cerrar()
end)
RATON_LIMPIO("al final")
PRUEBA_FIN()
