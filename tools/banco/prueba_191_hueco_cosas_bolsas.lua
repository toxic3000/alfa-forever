-- Prueba de la 1.9.1 (huecos): lo que se hace con el ratón en tus bolsas y tu banco, con otro personaje guardado.
--   La barra de tus bolsas (globo, resaltar, fijar, cambiar una), «Tus personajes», la foto de otro (cantidad y globo),
--   el «+» del banco, el consejo de bolsas llenas («Marcar como chatarra») y la página de Bolsas.
PRUEBA_AREA("1.9.1 bolsas con el ratón")
-- id -> { nombre, calidad, montón, precio, clase, subclase, ranura }
local OBJ = {
  [6948] = { "Piedra de hogar", 1, 1, 0, 15, 0, "" }, [2589] = { "Lino", 1, 20, 2, 7, 5, "" }, [4865] = { "Garra rota", 0, 5, 5, 15, 0, "" },
  [9301] = { "Hueso viejo", 1, 5, 120, 15, 0, "" }, [4496] = { "Bolsa marrón", 1, 1, 100, 1, 0, "INVTYPE_BAG" },
  [118] = { "Poción menor", 1, 5, 1, 0, 1, "" },
}
local function enlace(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. OBJ[id][1] .. "]|h|r" end
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
C_Item.GetItemInfo = function(x)
  local id = idDe(x) local o = id and OBJ[id]
  if o then return o[1], enlace(id), o[2], 5, 1, "Tipo", "Subtipo", o[3], o[7], 134400, o[4], o[5], o[6] end
end
GetItemInfo = C_Item.GetItemInfo
C_Item.GetItemInfoInstant = function(x)
  local id = idDe(x) local o = id and OBJ[id]
  if o then return id, "Tipo", "Subtipo", o[7], 134400, o[5], o[6] end
end
local function cosa(id, n) return { itemID = id, stackCount = n or 1, quality = OBJ[id][2], hyperlink = enlace(id), isLocked = false, iconFileID = 134400 } end
-- Mochila de 8 (llena) y una bolsa marrón de 6 con una libre; el banco base, de 4.
local cont = {
  [0] = { n = 8, cosa(6948), cosa(2589, 7), cosa(4865, 3), cosa(9301, 2), cosa(118, 3), cosa(2589, 20), cosa(118, 5), cosa(2589, 20) },
  [1] = { n = 6, cosa(2589, 20), cosa(118, 5), cosa(118, 5), cosa(2589, 20), cosa(2589, 20) },
  [6] = { n = 4, cosa(2589, 11) },
}
local CC = C_Container
CC.GetContainerNumSlots = function(b) return cont[b] and cont[b].n or 0 end
CC.GetContainerNumFreeSlots = function(b)
  local c, n = cont[b], 0
  if c then for s = 1, c.n do if not c[s] then n = n + 1 end end end
  return n, 0
end
CC.GetContainerItemInfo = function(b, s) return cont[b] and cont[b][s] or nil end
CC.GetContainerItemLink = function(b, s) local i = cont[b] and cont[b][s] return i and i.hyperlink end
CC.GetContainerItemID = function(b, s) local i = cont[b] and cont[b][s] return i and i.itemID end
CC.GetContainerItemQuestInfo = function() return { isQuestItem = false } end
CC.GetContainerItemCooldown = function() return 0, 0, 0 end
CC.ContainerIDToInventoryID = function(b) return b >= 1 and b <= 4 and 30 + b or nil end
CC.GetBagName = function(b) return b == 0 and "Mochila" or b == 1 and "Bolsa marrón" or nil end
GetInventoryItemID = function(_, r) return r == 31 and 4496 or nil end
GetInventoryItemLink = function(_, r) return r == 31 and enlace(4496) or nil end
GetInventoryItemTexture = function(_, r) return r == 31 and 134400 or nil end
local compra = { tabCost = 1000, canAfford = false }
C_Bank = { FetchMaxNumBankTabs = function() return 7 end, FetchNumPurchasedBankTabs = function() return 1 end,
  FetchNextPurchasableBankTabData = function() return compra end, HasMaxBankTabs = function() return false end, CanPurchaseBankTab = function() return true end }
local pelea, enCursor, puestas, tomadas = false, false, {}, {}
InCombatLockdown = function() return pelea end
CursorHasItem = function() return enCursor end
PutItemInBag = function(inv) puestas[#puestas + 1] = inv enCursor = false end
PickupBagFromSlot = function(inv) tomadas[#tomadas + 1] = inv end
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local B = NS_OF("Alfa_Bolsas")
local V, D, S, Bt = B.Ventana, B.Datos, B.Sugerencias, B.Botones
local dicho = {}
N.Imprimir = function(t) dicho[#dicho + 1] = tostring(t) end
local function dijo(t) for _, x in ipairs(dicho) do if x:find(t, 1, true) then return true end end return false end
-- Un personaje más, de la misma facción, con su foto.
local yo = D.Actual()
D.Raiz().personajes["Garra-Reino"] = { nombre = "Garra", clase = "WARRIOR", reino = yo.reino, faccion = yo.faccion, visto = time(), v = 1, dinero = 500,
  bolsas = { [0] = { n = 6, { i = 2589, c = 13, q = 1 }, { i = 4865, c = 1, q = 0 } } }, banco = {}, equipo = {} }

-- El globo del juego, línea por línea.
local lineas = {}
local function limpio(o) lineas = {} GameTooltip._owner = o end
GameTooltip.SetOwner = function(_, o) limpio(o) end
GameTooltip.IsOwned = function(_, o) return GameTooltip._owner == o end
GameTooltip.SetText = function(_, t) lineas = { tostring(t) } end
GameTooltip.AddLine = function(_, t) lineas[#lineas + 1] = tostring(t) end
GameTooltip.SetHyperlink = function(_, h) lineas[#lineas + 1] = "enlace " .. tostring(h) end
GameTooltip.SetInventoryItem = function(_, _, r) lineas[#lineas + 1] = "ranura " .. tostring(r) return true end
local function globo() return table.concat(lineas, "\n") end
local function T(n) TIEMPO(n or 1) TIEMPO(1) end
local function dentro(f, texto)
  local function va(x)
    if x:IsShown() and x.Texto and x.Click and type(x.Texto) == "table" and x.Texto.GetText and x.Texto:GetText() == texto then return x end
    for _, h in ipairs({ x:GetChildren() }) do local r = h:IsShown() and va(h) if r then return r end end
  end
  return va(f)
end
local function elige(texto)
  local m = rawget(_G, "AlfaKitMenu")
  REVISA(m and m:IsShown(), "no se abrió el menú para «" .. texto .. "»")
  for _, o in ipairs(m and m.lista.datos or {}) do
    if tostring(o.texto):find(texto, 1, true) then local fn = m.alElegir K.CerrarMenu() fn(o.valor, o) T() return true end
  end
  REVISA(false, "el menú no trae «" .. texto .. "»")
end

local f
PASO("la barra de tus bolsas: el globo, y resalta lo que lleva", function()
  V.MostrarBolsas(true) T(2)
  f = V.Ventana("bolsas")
  local b = f.Barra.casillas[2]
  REVISA(b and b.dato and b.dato.bolsa == 1 and b.Cuenta:GetText() == "6", "la bolsa marrón no está en la barra")
  FIRE(b, "OnEnter")
  REVISA(globo():find("ranura 31", 1, true) and globo():find("5 de 6 casillas ocupadas", 1, true) and globo():find("Arrastra otra bolsa aquí", 1, true), "el globo: " .. globo())
  REVISA(f.resaltada == 1, "no resalta lo que lleva")
  local si, no = 0, 0
  for x, ent in pairs(f.puestos) do
    if x:IsShown() then
      local a = Bt.Partes[x] and Bt.Partes[x].icono and Bt.Partes[x].icono:GetAlpha() or x:GetAlpha()
      if ent.bolsa == 1 then si = math.max(si, x:GetAlpha() * a) elseif ent.rec then no = math.max(no, x:GetAlpha() * a) end
    end
  end
  REVISA(si > no, ("lo de esa bolsa se ve igual que lo demás: %s y %s"):format(si, no))
  FIRE(b, "OnLeave")
  REVISA(f.resaltada == nil, "al quitar el ratón sigue resaltada")
  b:Click()
  FIRE(b, "OnEnter") FIRE(b, "OnLeave")
  REVISA(f.fijada == 1 and f.resaltada == 1, "el clic no la dejó fija")
  b:Click()
  REVISA(f.fijada == nil and f.resaltada == nil, "otro clic no la suelta")
  local vacia = f.Barra.casillas[3]
  FIRE(vacia, "OnEnter")
  REVISA(globo():find("Arrastra una bolsa aquí para ponerla", 1, true), "la casilla vacía: " .. globo())
  FIRE(vacia, "OnLeave")
end)

PASO("cambiar una bolsa: con otra en el cursor o arrastrando; en combate no", function()
  local b = f.Barra.casillas[2]
  enCursor = true
  b:Click()
  REVISA(puestas[1] == 31 and f.fijada == nil, "el clic con una bolsa en el cursor no la puso")
  FIRE(f.Barra.casillas[3], "OnReceiveDrag")
  REVISA(puestas[2] == 32, "soltarla encima no la puso")
  FIRE(b, "OnDragStart")
  REVISA(tomadas[1] == 31, "arrastrarla no la tomó")
  FIRE(f.Barra.casillas[1], "OnDragStart")
  REVISA(#tomadas == 1, "la mochila se dejó arrastrar")
  pelea, dicho = true, {}
  FIRE(b, "OnDragStart") FIRE(b, "OnReceiveDrag")
  REVISA(#tomadas == 1 and #puestas == 2 and dijo("No se pueden cambiar bolsas en combate"), "en combate la cambió o no lo dijo")
  pelea = false
end)

PASO("«Tus personajes»: ver las bolsas de otro, su globo y volver a las tuyas", function()
  f.Personajes:Click()
  elige("Garra")
  REVISA(f.clave == "Garra-Reino" and f.Titulo:GetText():find("Garra", 1, true), "no enseña las de Garra: " .. tostring(f.Titulo:GetText()))
  local foto
  for _, x in ipairs(f.fotos) do local p = Bt.Partes[x] if x:IsVisible() and p.ent and p.ent.rec and p.ent.rec.i == 2589 then foto = x end end
  REVISA(foto, "no se ve el lino de Garra")
  FIRE(foto, "OnEnter")
  REVISA(globo():find("item:2589", 1, true) and globo():find("Cantidad: 13", 1, true), "el globo de la foto: " .. globo())
  FIRE(foto, "OnLeave")
  FIRE(f.Barra.casillas[1], "OnEnter")
  REVISA(globo():find("Mochila", 1, true) and globo():find("2 de 6 casillas ocupadas", 1, true) and not globo():find("Arrastra", 1, true), "la mochila de Garra: " .. globo())
  FIRE(f.Barra.casillas[1], "OnLeave")
  f.Personajes:Click()
  elige("(tú)")
  REVISA(f.clave == nil and f.esVivo, "no volvió a las tuyas")
end)

PASO("bolsas llenas: «Ver», lo que se marca y «Marcar como chatarra»", function()
  local c = f.Consejo
  REVISA(c:IsShown() and c.Titulo:GetText():find("Garra rota ×3", 1, true), "no avisa: " .. tostring(c.Titulo:GetText()))
  c.Ver:Click() T()
  local est = S.Estado()
  REVISA(c.Marcar:IsVisible() and c.Marcar.Texto:GetText() == "Marcar como chatarra (1)", "el botón: " .. tostring(c.Marcar.Texto:GetText()) .. " de " .. est.sinMarcar)
  local t, x
  CON(K, { MostrarInfo = function(_, a, b) t, x = a, type(b) == "table" and table.concat(b, "\n") or tostring(b) end }, function() FIRE(c.Marcar, "OnEnter") end)
  REVISA(t == "Se marcan como chatarra" and x:find("Hueso viejo ×2", 1, true) and not x:find("Garra rota", 1, true), "lo que dice que marca: " .. tostring(x))
  CON(K, { MostrarInfo = function(_, a, b) t, x = a, type(b) == "table" and table.concat(b, "\n") or tostring(b) end }, function() FIRE(c, "OnEnter") end)
  REVISA(x:find("Para vender", 1, true) and x:find("Garra rota ×3", 1, true) and x:find("Hueso viejo ×2", 1, true), "lo que sugiere: " .. tostring(x))
  dicho = {}
  c.Marcar:Click() T()
  REVISA(AlfaComodidades.Marca(9301) == "junk" and dijo("Marcaste como chatarra: Hueso viejo ×2"), "no lo marcó: " .. table.concat(dicho, " / "))
  REVISA(S.Estado().sinMarcar == 0 and not c.Marcar:IsShown(), "sigue pidiendo marcarlo")
  AlfaComodidades.PonerMarca(9301, nil)
end)

PASO("la página: bolsas llenas con su botón, y el banco sin foto", function()
  S.Invalidar()
  N.Abrir("bolsas") T(2)
  local w = UIParent
  local b = dentro(w, "Marcar como chatarra (1)")
  REVISA(b, "la página no ofrece marcar la chatarra")
  if b then b:Click() T() end
  REVISA(AlfaComodidades.Marca(9301) == "junk", "el botón de la página no lo marcó")
  local pedido = {}
  CON(AlfaCerca, { Ir = function(q) pedido[#pedido + 1] = q return true end }, function()
    local l = dentro(w, "Llévame al comerciante")
    if l then l:Click() end
    local k = dentro(w, "Llévame al banco")
    if k then k:Click() end
  end)
  REVISA(pedido[1] == "vendor" and pedido[2] == "bank", "las flechas de la página: " .. table.concat(pedido, ","))
  V.MostrarBanco(nil) T()
  local bk = V.Ventana("banco")
  REVISA(bk.Vacio:IsShown() and dentro(bk, "Llévame al banco"), "tu banco sin foto no ofrece llevarte")
  V.CerrarBanco() T()
end)

PASO("en el banco: el «+» dice cuánto cuesta y si te alcanza; lejos, que hables con un banquero", function()
  FIRE_EVENT("BANKFRAME_OPENED") T(2)
  local bk = V.Ventana("banco")
  if not bk:IsShown() then V.MostrarBanco(nil) T() end
  local function mas() for _, x in ipairs(bk.Barra.casillas) do if x:IsShown() and x.dato and x.dato.compra then return x end end end
  REVISA(mas(), "no está el «+»")
  FIRE(mas(), "OnEnter")
  REVISA(globo():find("Comprar otra casilla del banco", 1, true) and globo():find("Tienes 1 de 7", 1, true) and globo():find("Todavía no te alcanza", 1, true), "el globo del «+»: " .. globo())
  FIRE(mas(), "OnLeave")
  dicho = {}
  mas():Click()
  REVISA(dijo("no te alcanza todavía"), "el clic sin dinero: " .. table.concat(dicho, " / "))
  FIRE_EVENT("BANKFRAME_CLOSED") T(2)
  V.MostrarBanco(nil) T()
  REVISA(mas(), "con la foto ya no enseña el «+»")
  FIRE(mas(), "OnEnter")
  REVISA(globo():find("Habla con un banquero para comprarla", 1, true), "lejos del banco: " .. globo())
  FIRE(mas(), "OnLeave")
  dicho = {}
  mas():Click()
  REVISA(dijo("Para comprar espacio, habla con un banquero"), "el clic lejos del banco")
  V.CerrarBanco() T()
end)

PASO("/alfa bolsas abrir y conjunto", function()
  V.MostrarBolsas(false) T()
  SlashCmdList.ALFA("bolsas abrir") T()
  REVISA(V.BolsasVisibles(), "«abrir» no las abrió")
  SlashCmdList.ALFA("bolsas abrir") T()
  REVISA(not V.BolsasVisibles(), "otra vez no las cerró")
  dicho = {}
  SlashCmdList.ALFA("bolsas conjunto")
  REVISA(dijo("Aún no guardas ningún conjunto"), "sin conjuntos: " .. table.concat(dicho, " / "))
  CON(_G, { GetInventoryItemLink = function(_, r) return r == 16 and enlace(9301) or nil end, GetInventoryItemID = function(_, r) return r == 16 and 9301 or nil end },
    function() SlashCmdList.ALFA("bolsas guardar Pelea") T() end)
  dicho = {}
  SlashCmdList.ALFA("bolsas conjunto")
  REVISA(dijo("Tus conjuntos: Pelea"), "la lista: " .. table.concat(dicho, " / "))
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(3) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
