-- Prueba de la 1.9.1 (huecos): Comercio por donde entra el jugador.
--   Buscar en la subasta (materia prima, equipo y la lista de resultados) enseña precios y saca las gangas; los comandos
--   reponer, receta, semana, gangas, precio y tramo; «Agregar» a tu lista de compras; la ventana de Oficios paso a paso
--   (sin la guía de Rutas); y «Guíame» pedido en plena pelea.
PRUEBA_AREA("1.9.1 comercio de la mano")
local OBJ = { [2589] = { "Paño de lino", 1, 20, 13, 7, 5, "" }, [2592] = { "Paño de lana", 1, 20, 33, 7, 5, "" }, [9301] = { "Espada del oso", 2, 1, 1200, 2, 7, "INVTYPE_WEAPON" },
  [2553] = { "Receta: elixir", 1, 1, 25, 9, 6, "" }, [1251] = { "Venda de lino", 1, 20, 10, 0, 7, "" } }
local function enlace(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. OBJ[id][1] .. "]|h|r" end
local function idDe(x)
  local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
  if id then return id end
  for k, o in pairs(OBJ) do if o[1]:lower() == tostring(x):lower() then return k end end
end
C_Item.GetItemInfo = function(x)
  local id = idDe(x) local o = id and OBJ[id]
  if o then return o[1], enlace(id), o[2], 20, 1, "Tipo", "Subtipo", o[3], o[7], 134400, o[4], o[5], o[6], 0 end
end
GetItemInfo = C_Item.GetItemInfo
C_Item.GetItemInfoInstant = function(x)
  local id = idDe(x) local o = id and OBJ[id]
  if o then return id, "Tipo", "Subtipo", o[7], 134400, o[5], o[6] end
end
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Co = NS_OF("Alfa_Comercio")
local dicho, avisos = {}, {}
N.Imprimir = function(t) dicho[#dicho + 1] = tostring(t) end
K.Aviso = function(o) avisos[#avisos + 1] = o return true end
local function dijo(t) for _, x in ipairs(dicho) do if x:find(t, 1, true) then return true end end return false end
local function chat(t) dicho = {} SlashCmdList.ALFA("comercio " .. t) TIEMPO(1) return table.concat(dicho, " / ") end
local lleva = {}
Co.EnBolsas = function(id) return lleva[id] or 0 end

local mat, eq, lista = {}, {}, {}
C_AuctionHouse = {
  GetNumCommoditySearchResults = function(id) return #(mat[id] or {}) end,
  GetCommoditySearchResultInfo = function(id, i) return mat[id][i] end,
  GetCommoditySearchResultsQuantity = function(id) local n = 0 for _, r in ipairs(mat[id] or {}) do n = n + r.quantity end return n end,
  GetNumItemSearchResults = function(k) return #(eq[k.itemID] or {}) end,
  GetItemSearchResultInfo = function(k, i) return eq[k.itemID][i] end,
  GetBrowseResults = function() return lista end,
}

PASO("buscar en la subasta: el precio por unidad de cada tipo de resultado", function()
  mat[2589] = { { unitPrice = 90, quantity = 5 }, { unitPrice = 80, quantity = 40 }, { unitPrice = 0, quantity = 3 } }
  FIRE_EVENT("COMMODITY_SEARCH_RESULTS_UPDATED", 2589) TIEMPO(1)
  local p, _, n = Co.PrecioSubasta(2589)
  REVISA(p == 80 and n == 48, "la materia prima: " .. tostring(p) .. " y " .. tostring(n))
  REVISA(Co.EsCommodityVisto(2589) == true, "no recuerda que va por unidad")
  -- (una pila: el precio entre la cantidad; una solo de puja no cuenta como precio, pero sí como existencias)
  eq[9301] = { { buyoutAmount = 30000, quantity = 2 }, { buyoutAmount = 20000, quantity = 1 }, { bidAmount = 5, quantity = 1 } }
  FIRE_EVENT("ITEM_SEARCH_RESULTS_UPDATED", { itemID = 9301 }) TIEMPO(1)
  p, _, n = Co.PrecioSubasta(9301)
  REVISA(p == 15000 and n == 4 and Co.EsCommodityVisto(9301) == false, "el equipo: " .. tostring(p) .. " y " .. tostring(n))
  -- La lista de resultados: el mismo objeto dos veces (dos sufijos), el más barato.
  lista = { { itemKey = { itemID = 2592 }, minPrice = 300, totalQuantity = 7 }, { itemKey = { itemID = 2592 }, minPrice = 250, totalQuantity = 2 }, { itemKey = { itemID = 1251 }, minPrice = 0, totalQuantity = 0 } }
  FIRE_EVENT("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") TIEMPO(1)
  p, _, n = Co.PrecioSubasta(2592)
  REVISA(p == 250 and n == 9, "la lista: " .. tostring(p) .. " y " .. tostring(n))
  REVISA(Co.PrecioSubasta(1251) == nil, "sin precio y anotó algo")
  -- Apagado, no aprende.
  N.PonerAjuste("comercio.busquedas", false)
  mat[2589] = { { unitPrice = 10, quantity = 1 } }
  FIRE_EVENT("COMMODITY_SEARCH_RESULTS_UPDATED", 2589) TIEMPO(1)
  REVISA(Co.PrecioSubasta(2589) == 80, "apagado y aprendió")
  N.PonerAjuste("comercio.busquedas", nil)
end)

PASO("/alfa comercio precio: con el nombre, y lo que no conoce", function()
  local t = chat("precio Paño de lana")
  REVISA(t:find("Paño de lana", 1, true) and t:find("2|r", 1, true), "no dice el precio: " .. t)
  REVISA(chat("precio"):find("Uso: /alfa comercio precio", 1, true), "sin objeto no explica")
end)

PASO("una ganga: cuesta bastante menos que de costumbre; el botón y el comando la dicen", function()
  Co.OlvidarGangas()
  REVISA(chat("gangas"):find("Todavía no veo gangas", 1, true), "sin gangas")
  local id, dia = 9301, 86400
  Co.Reino().p[id] = nil
  for d = 3, 1, -1 do Co.Anotar(id, 100000, 3, 2, Co.Ahora() - d * dia) end
  eq[id] = { { buyoutAmount = 40000, quantity = 1 } }
  FIRE_EVENT("ITEM_SEARCH_RESULTS_UPDATED", { itemID = id }) TIEMPO(1)
  local g = Co.GangaDe(id)
  REVISA(g and g.precio == 40000 and g.ganancia == 60000, "no la vio")
  local t = chat("gangas")
  REVISA(t:find("Espada del oso", 1, true) and t:find("cuesta 60 % menos", 1, true), "el comando: " .. t)
  local barra = CreateFrame("Frame", nil, UIParent) barra:SetSize(400, 30) barra:SetPoint("CENTER")
  barra.Abrir = K.Boton(barra, "Abrir", function() end) barra.Abrir:SetPoint("RIGHT")
  local b = Co.ArmarGangas(barra)
  REVISA(Co.PintarGangas(barra) == b and b:IsShown() and b.Texto:GetText() == "1 ganga", "el botón: " .. tostring(b.Texto:GetText()))
  local cuadro
  CON(K, { MostrarInfo = function(_, _, x) cuadro = x end }, function() FIRE(b, "OnEnter") FIRE(b, "OnLeave") end)
  REVISA(cuadro and cuadro:find("Espada del oso", 1, true) and cuadro:find("60 % menos", 1, true) and cuadro:find("La compra es tuya", 1, true), "el cuadro: " .. tostring(cuadro))
  -- Sube de precio: deja de ser ganga y el botón se va.
  eq[id] = { { buyoutAmount = 95000, quantity = 1 } }
  FIRE_EVENT("ITEM_SEARCH_RESULTS_UPDATED", { itemID = id }) TIEMPO(1)
  Co.PintarGangas(barra)
  REVISA(Co.GangaDe(id) == nil and not b:IsShown(), "ya no lo es y la sigue ofreciendo")
  barra:Hide()
end)

PASO("/alfa comercio reponer: poner, ver, quitar", function()
  REVISA(chat("reponer"):find("Aún no tienes nada", 1, true), "vacía")
  lleva[2589] = 4
  REVISA(chat("reponer Paño de lino 40"):find("reponer Paño de lino hasta 40", 1, true), "al ponerlo: " .. table.concat(dicho, " / "))
  REVISA(Co.Reponer.Cantidad(2589) == 40, "no quedó en 40")
  chat("reponer " .. enlace(2592))
  REVISA(Co.Reponer.Cantidad(2592) == 20, "con el enlace y sin cantidad no puso 20: " .. tostring(Co.Reponer.Cantidad(2592)))
  local t = chat("reponer")
  REVISA(t:find("Paño de lino: 40 (llevas 4)", 1, true) and t:find("Paño de lana: 20 (llevas 0)", 1, true), "la lista: " .. t)
  chat("reponer quitar Paño de lino")
  REVISA(Co.Reponer.Cantidad(2589) == nil and dijo("ya no está en «Siempre a la mano»"), "no lo quitó")
  REVISA(chat("reponer Cosa rara 5"):find("Aún no conozco ese objeto", 1, true), "con algo desconocido")
  chat("reponer quitar 2592")
end)

PASO("/alfa comercio receta: buscarla, verla en la subasta y dejar de buscarla", function()
  REVISA(chat("receta"):find("Aún no buscas ninguna receta", 1, true), "vacía")
  REVISA(chat("receta " .. enlace(2553)):find("te aviso cuando", 1, true) and AlfaComercio.RecetaBuscada(2553), "no la apuntó: " .. table.concat(dicho, " / "))
  REVISA(chat("receta"):find("Buscas: ", 1, true) and dijo("Receta: elixir"), "la lista: " .. table.concat(dicho, " / "))
  FIRE_EVENT("AUCTION_HOUSE_SHOW")
  avisos = {}
  eq[2553] = { { buyoutAmount = 700, quantity = 1 } }
  FIRE_EVENT("ITEM_SEARCH_RESULTS_UPDATED", { itemID = 2553 }) TIEMPO(3)
  local visto
  for _, a in ipairs(avisos) do if tostring(a.texto):find("Receta: elixir", 1, true) then visto = a end end
  REVISA(visto, "salió en la subasta y no avisó")
  FIRE_EVENT("AUCTION_HOUSE_CLOSED")
  REVISA(chat("receta quitar Receta: elixir"):find("Ya no busco", 1, true) and not AlfaComercio.RecetaBuscada(2553), "no la quitó")
end)

PASO("/alfa comercio semana: lo vendido, lo comprado y lo que queda", function()
  REVISA(chat("semana"):find("Esta semana no anoté", 1, true), "vacía: " .. table.concat(dicho, " / "))
  Co.AnotarMovimiento("v", "Paño de lana", 20, 5000)
  Co.AnotarMovimiento("c", "Paño de lino", 10, 12000)
  Co.AnotarMovimiento("x", "Espada del oso", 1, 0)
  local s = Co.Semana(7)
  REVISA(s.vendido == 5000 and s.comprado == 12000 and s.neto == -7000 and s.vencidas == 1, "las cuentas")
  chat("semana")
  REVISA(#dicho == 3 and dicho[1]:find("te quedan -", 1, true), "el resumen: " .. tostring(dicho[1]))
  REVISA(dicho[2]:find("Compraste Paño de lino ×10", 1, true) and dicho[3]:find("Vendiste Paño de lana ×20", 1, true), "los renglones: " .. tostring(dicho[2]) .. " / " .. tostring(dicho[3]))
end)

local AUX = 129 -- Primeros auxilios
PASO("Oficios sin la guía de Rutas: los pasos, y un clic lo manda a tu lista de compras", function()
  CON(N.Cliente, { RangoOficio = function(l) if l == AUX then return 60, 75 end end }, function()
    CON(AlfaRuta, { TieneGuiaOficio = function() return false end }, function()
      local rank = Co.Oficios.Habilidad(AUX)
      REVISA(rank == 60, "la habilidad de mentira: " .. tostring(rank))
      Co.VentanaOficios.Abrir(AUX) TIEMPO(1)
      local v = Co.VentanaOficios.Ventana()
      local paso, titulos, hechos = nil, {}, 0
      local pasos = Co.Oficios.Pasos(AUX, 60)
      local actual
      for _, x in ipairs(pasos) do if x.estado == "actual" then actual = x elseif x.estado == "hecho" then hechos = hechos + 1 end end
      REVISA(actual and hechos >= 1, "en 60 no hay un paso actual y uno hecho")
      local sobre = ("%d a %d"):format(actual.paso[1], actual.paso[2])
      local function va(f)
        local d = rawget(f, "alfaDatos")
        if type(d) == "table" and d.sobre == sobre and f:IsVisible() then paso = f end
        for _, h in ipairs({ f:GetChildren() }) do va(h) end
      end
      va(v)
      REVISA(paso and paso.alfaDatos.elegida, "el paso «" .. sobre .. "» no se ve o no es el elegido")
      REVISA(paso and paso.alfaDatos.titulo == Co.NombreObjeto(actual.paso.o), "el título del paso")
      Co.Lista.Vaciar()
      avisos = {}
      if paso then paso:Click() TIEMPO(1) end
      local m = Co.Lista.Metas()[1]
      REVISA(m and m.id == actual.paso.o and m.n == actual.veces, ("la meta: %s ×%s, eran %s"):format(tostring(m and m.id), tostring(m and m.n), tostring(actual.veces)))
      REVISA(avisos[1] and avisos[1].texto:find("×" .. tostring(actual.veces), 1, true), "no lo dijo")
      v:Hide()
    end)
    -- «Agregar a mi lista» de la página: lo que falta del oficio, o solo el tramo.
    Co.Lista.Vaciar()
    local b = K.Boton(UIParent, "Agregar", function() end) b:SetPoint("CENTER")
    b:SetScript("OnClick", function(self) Co.MenuAgregar(self) end)
    local function elige(t)
      b:Click()
      local m = rawget(_G, "AlfaKitMenu")
      for _, o in ipairs(m and m:IsShown() and m.lista.datos or {}) do
        if tostring(o.texto):find(t, 1, true) then local fn = m.alElegir K.CerrarMenu() fn(o.valor, o) TIEMPO(1) return true end
      end
      K.CerrarMenu()
    end
    REVISA(elige("Lo que falta para subir Primeros auxilios"), "el menú no trae el oficio")
    local m = Co.Lista.Metas()[1]
    REVISA(m and m.oficio == AUX and m.hasta == nil, "no agregó el oficio entero")
    local todo = #m.r
    REVISA(elige("solo el siguiente tramo"), "el menú no trae el tramo")
    m = Co.Lista.Metas()[1]
    REVISA(#Co.Lista.Metas() == 1 and m.sola and m.hasta > 60 and m.hasta < 300 and #m.r <= todo, "el tramo: hasta " .. tostring(m and m.hasta))
    Co.Lista.Vaciar()
    REVISA(chat("tramo primeros"):find("va hasta " .. m.hasta, 1, true) and Co.Lista.Metas()[1].sola, "/alfa comercio tramo: " .. table.concat(dicho, " / "))
    REVISA(chat("tramo"):find("Uso: /alfa comercio tramo", 1, true), "sin oficio no explica")
    Co.Lista.Vaciar()
    b:Hide()
  end)
end)

PASO("«Guíame» en plena pelea espera, y al terminar te lleva una sola vez", function()
  local pelea, llevo = false, {}
  InCombatLockdown = function() return pelea end
  CON(AlfaRecoleccion, { Llevar = function(id) llevo[#llevo + 1] = id return true end }, function()
    pelea = true FIRE_EVENT("PLAYER_REGEN_DISABLED")
    dicho = {}
    Co.Lista.Guiar(2592) Co.Lista.Guiar(2589)
    REVISA(#llevo == 0 and dijo("Te llevo en cuanto termine la pelea"), "en combate la puso o no lo dijo")
    pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO(1)
    REVISA(#llevo == 1 and llevo[1] == 2589, "al terminar: " .. table.concat(llevo, ","))
  end)
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(3) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
