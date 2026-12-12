-- Prueba de la 1.7.2 (36 y 37): «Lo que me perdí» guarda solo lo que todavía sirve, y tu dinero va primero.
--
-- El 11/12 el juego de Toxic tenía 6 cosas ahí y servía una (11 subastas vendidas, en quinto lugar). De 31 guardadas en
-- 17 sesiones, casi todas ya no decían nada útil: «Estás descansando», «Guardé tu guía», «Lo que te tumbó» de hace dos horas.
PRUEBA_AREA("1.7.2 lo que me perdí")
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local HORA = 1760000000
GetServerTime = function() return HORA end
local function pasan(seg) HORA = HORA + seg TIEMPO_CORTO(6) end
local function lista()
  local t = {}
  for _, e in ipairs(N.Avisos()) do if not e.visto then t[#t + 1] = e.titulo end end
  return t
end
local function esta(titulo)
  for i, x in ipairs(lista()) do if x:find(titulo, 1, true) then return i end end
  return nil
end
N.Calma("sesion") -- (nada sale: todo queda en la lista, como con «No molestar»)
REVISA(N.EnCalma(), "la calma no se puso: la prueba no vale")

PASO("Lo que solo servía en su momento no se guarda", function()
  local Rs = NS_OF("Alfa_Rutas").Rastreador
  N.OlvidarAvisos()
  Rs.OcultarConAviso()
  REVISA(not esta("Guardé tu guía"), "guardó «Guardé tu guía»")
  Rs.Mostrar()
  local quieto = IsResting
  IsResting = function() return false end FIRE_EVENT("PLAYER_UPDATE_RESTING") TIEMPO(2)
  IsResting = function() return true end
  FIRE_EVENT("PLAYER_UPDATE_RESTING") TIEMPO(3)
  IsResting = quieto
  REVISA(not esta("Estás descansando"), "guardó «Estás descansando»")
end)

PASO("Lo que se va con el tiempo: un raro, la caída y lo demás", function()
  N.OlvidarAvisos()
  K.AnuncioPerdido({ estilo = "raro", titulo = "Lord Malathrom", texto = "Nivel 31 Raro" })
  N.Perdido({ titulo = "Lo que te tumbó", texto = "Atacar: 2,561", sirve = 600 })
  N.Perdido({ titulo = "Algo sin fecha", texto = "dura una hora" })
  REVISA(#lista() == 3, "no quedaron los tres: " .. #lista())
  pasan(300)
  REVISA(esta("Lord Malathrom") and esta("Lo que te tumbó"), "a los 5 minutos ya se había ido")
  pasan(400)
  REVISA(not esta("Lord Malathrom") and not esta("Lo que te tumbó"), "a los 11 minutos el raro o la caída siguen ahí")
  REVISA(esta("Algo sin fecha") and N.AvisosSinVer() == 1, "se fue lo que aún servía, o la campanita cuenta mal: " .. N.AvisosSinVer())
  pasan(3000)
  REVISA(#lista() == 0 and N.AvisosSinVer() == 0, "después de una hora sigue ahí")
end)

PASO("Lo que sigue pasando se queda; al arreglarlo, se va solo", function()
  N.OlvidarAvisos()
  local Bo = NS_OF("Alfa_Bolsas")
  local libres, listas = 0, { [101] = true, [102] = true }
  local R = NS_OF("Alfa_Inicio").Rec
  local bolsasAntes = R.Bolsas
  R.Bolsas = function() return libres, 64 end
  CON(N.Cliente, { EnMision = function(id) return listas[id] ~= nil end, ListaParaEntregar = function(id) return listas[id] == true end }, function()
    K.Aviso({ titulo = "Tus bolsas están llenas", texto = "Ya no te queda ninguna casilla libre.", sirve = "bolsas" })
    N.Perdido({ titulo = "¡Lista para entregar!", texto = "“Devuelve el peine”: se entrega con Lady Eva.", sirve = "rutas.listas", dato = { 101 } })
    N.Perdido({ titulo = "¡Lista para entregar!", texto = "“La Guardia Nocturna”", sirve = "rutas.listas", dato = { 102 } })
    N.Perdido({ titulo = "Nivel 37: misiones nuevas", texto = "Se abren 4 cerca de ti.", sirve = "nivel", dato = UnitLevel("player") })
    pasan(90000) -- (otro día)
    REVISA(#lista() == 4, "al otro día faltan cosas que siguen pendientes: " .. table.concat(lista(), " · "))
    N.Perdido({ titulo = "¡Lista para entregar!", texto = "“Devuelve el peine”: ya tiene todo lo que pide.", sirve = "rutas.listas", dato = { 101 } })
    REVISA(#lista() == 4, "la misma misión salió dos veces")
    listas[101] = nil
    libres = 20
    pasan(10)
    REVISA(not esta("Tus bolsas"), "con 20 casillas libres sigue diciendo que están llenas")
    REVISA(#lista() == 2 and esta("¡Lista para entregar!"), "al entregar una, no quedó la otra: " .. table.concat(lista(), " · "))
  end)
  R.Bolsas = bolsasAntes
end)

PASO("El mismo aviso visto cinco veces es un renglón", function()
  N.OlvidarAvisos()
  for i = 1, 5 do N.AvisoReciente({ titulo = "Tus bolsas están llenas", texto = "Puedes vender " .. i .. " cosas.", icono = "ic-bolsas" }, "lya") end
  N.AvisoReciente({ titulo = "Llévame", texto = "Vamos con Lady Eva.", icono = "ic-flecha" }, "lya")
  REVISA(#N.Avisos() == 2, "quedaron " .. #N.Avisos() .. " renglones")
  REVISA(N.Avisos()[2].texto:find("5", 1, true), "no quedó el último")
end)

PASO("Lo vendido va primero, con todo lo que te espera en el buzón", function()
  N.OlvidarAvisos()
  local mias = {}
  C_AuctionHouse = C_AuctionHouse or {}
  C_AuctionHouse.QueryOwnedAuctions = function() end
  C_AuctionHouse.GetOwnedAuctions = function() return mias end
  C_AuctionHouse.GetItemKeyInfo = function(k) return { itemID = k and k.itemID, isCommodity = false } end
  local function vende(de, a, cobre)
    for i = de, a do mias[#mias + 1] = { auctionID = i, itemKey = { itemID = 2772 }, status = 1, quantity = 1, buyoutAmount = cobre } end
    FIRE_EVENT("AUCTION_HOUSE_SHOW") TIEMPO(1)
    FIRE_EVENT("OWNED_AUCTIONS_UPDATED") TIEMPO(1)
    FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  end
  vende(1, 3, 10000)
  N.Perdido({ titulo = "Algo más nuevo", texto = "x" })
  REVISA(esta("Se vendieron 3") == 1, "lo vendido no salió primero: " .. table.concat(lista(), " · "))
  vende(4, 8, 20000)
  N.Perdido({ titulo = "Algo todavía más nuevo", texto = "x" })
  REVISA(esta("Se vendieron 8") == 1, "no juntó las dos visitas: " .. table.concat(lista(), " · "))
  REVISA(not esta("Se vendieron 3"), "quedó el renglón viejo de 3")
  local e = N.Avisos()[1]
  REVISA(e.texto:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):find("13", 1, true), "el total no es de 13 de oro: " .. e.texto)
  REVISA((N.LineasSinVer(1) or ""):find("Se vendieron 8", 1, true), "la campanita no lo dice primero")
  pasan(90000)
  REVISA(esta("Se vendieron 8") == 1, "al otro día se olvidó de tu dinero")
  FIRE_EVENT("MAIL_SHOW") TIEMPO(1)
  REVISA(not esta("Se vendieron"), "ya abriste el buzón y sigue ahí")
  vende(9, 9, 5000)
  REVISA(esta("¡Se vendió 1"), "la venta de después del buzón no cuenta desde cero: " .. table.concat(lista(), " · "))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
