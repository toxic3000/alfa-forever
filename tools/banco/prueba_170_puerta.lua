-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0 (E6): la portada de «Mis oficios», tres preguntas.
--
-- Antes, para saber qué hacer con lo que llevas había que salir de «Mis oficios», abrir «Vender y
-- subastar» y bajar a «Lo que llevas» (unos 3 clics); las ofertas, en tres lugares. Aquí:
--   1. La página abre con tres tarjetas: ¿Qué vendo?, ¿Qué compro? y ¿Dónde hago oro?, cada una
--      con su cifra y un botón que hace algo.
--   2. Las cifras son las de la cuenta única: lo que traes vale lo mismo que en «Vender y subastar».
--   3. Con las bolsas vacías y sin ofertas, lo dice (nunca un cero ni una tarjeta vacía).
--   4. «Una vuelta de oro»: el menú de 30 o 60 min; con un clic, la vuelta queda armada.
--   5. El KPI: 0 clics para saber qué hacer con lo que llevas (la portada ya lo dice) y 1 para verlo;
--      cada botón cuenta en N.Uso.
PRUEBA_AREA("1.7.0 portada de oficios")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
AlfaDatos.Cargar()
AlfaDatos.CargarBotin()
local Ru = NS_OF("Alfa_Rutas")
local CoM = NS_OF("Alfa_Comercio")
local Pu = CoM.Puerta
if not REVISA(Pu and type(Pu.Tarjetas) == "function", "«Mis oficios» no abre con las tres tarjetas (no hay Puerta)") then return PRUEBA_FIN() end
local format = string.format
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, raiz)
  local entries, l, b, w, h = DUMP(raiz)
  SNAPSHOTS[nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

-- Lo que llevas: 40 sedas (en la subasta), 3 garras (al comerciante) y una espada ligada.
local OBJ = {
  [4306] = { "Paño de seda", 150, 7, 20 },
  [3182] = { "Seda de araña", 163, 7, 10 },
  [5637] = { "Colmillo grande", 75, 7, 5 },
  [2319] = { "Cuero medio", 50, 7, 20 },
}
local function info(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)") or tostring(x):match("^(%d+)$"))
  if not id then return nil end
  local o = OBJ[id] or { "Objeto " .. id, 60, 7, 20 }
  return o[1], "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. o[1] .. "]|h|r", 1, 30, 1, "Varios", "Varios", o[4], "", 134400, o[2], o[3], 0, 0
end
C_Item.GetItemInfo, GetItemInfo = info, info
N.Cliente.NombreObjeto = function(id) return (info(id)) end
local bolsa = {}
local function poner(s, id, n) bolsa[s] = { itemID = id, stackCount = n, quality = 1, hyperlink = select(2, info(id)), isBound = false, hasNoValue = false } end
for k, v in pairs({
  GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end,
  GetContainerNumFreeSlots = function(b) if b ~= 0 then return 0, 0 end local n = 0 for s = 1, 16 do if not bolsa[s] then n = n + 1 end end return n, 0 end,
  GetContainerItemInfo = function(b, s) return b == 0 and bolsa[s] or nil end,
  GetContainerItemQuestInfo = function() return { isQuestItem = false } end,
  GetContainerItemLink = function(b, s) return b == 0 and bolsa[s] and bolsa[s].hyperlink or nil end,
  GetContainerItemID = function(b, s) return b == 0 and bolsa[s] and bolsa[s].itemID or nil end,
}) do C_Container[k] = v end

local r = CoM.Reino()
local function precio(id, cobre)
  r.p[id], r.h[id] = nil, nil
  if cobre then CoM.Anotar(id, cobre, 30, 1) end
end
local marco
local function correr()
  local quieto = 0
  for _ = 1, 4000 do
    RUN_TIMERS(1)
    if Ru.Tareas.Alguna() then quieto = 0 else quieto = quieto + 1 end
    if quieto > 5 then break end
    if not marco then
      for _, f in ipairs(ALL_FRAMES()) do
        local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
        if fn and (debug.getinfo(fn, "S").source or ""):find("Tareas.lua", 1, true) then marco = f break end
      end
    end
    if marco then FIRE(marco, "OnUpdate", 0.016) end
  end
end
FIEL_POSICION_MAPA(1437, 0.10, 0.58)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
RUN_TIMERS(2)

local function tarjetas()
  local t = Pu.Tarjetas()
  return t, t[1] or {}, t[2] or {}, t[3] or {}
end

PASO("con las bolsas vacías lo dice, sin ceros", function()
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(2)
  local t, v, c = tarjetas()
  REVISA(#t == 3, "salen " .. #t .. " tarjetas")
  REVISA(v.titulo == "Nada que vender ahora", "con las bolsas vacías dice: " .. tostring(v.titulo))
  REVISA(c.titulo == "Nada que comprar ahora", "sin ofertas dice: " .. tostring(c.titulo))
  REVISA(v.accion and c.accion, "una tarjeta se quedó sin botón")
end)

PASO("lo que traes, lo que compras y dónde hacer oro, con cifras", function()
  precio(4306, 900)
  poner(1, 4306, 20) poner(2, 4306, 20) poner(3, 5637, 3)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(2)
  -- Un comerciante que vende barato, hace un momento.
  CoM.Comprar.AnotarComerciante("npc-1", { { i = 1, id = 3182, nombre = "Seda de araña", precio = 500, vale = 3000, gana = 2500, cuantos = 10 } })
  Ru.Hacer.Oro()
  correr()
  local _, v, c, o = tarjetas()
  local _, tot = CoM.AnalizarBolsas()
  print("PRUEBA: ¿Qué vendo? " .. tostring(v.titulo) .. " | " .. tostring(v.texto))
  print("PRUEBA: ¿Qué compro? " .. tostring(c.titulo) .. " | " .. tostring(c.texto))
  print("PRUEBA: ¿Dónde hago oro? " .. tostring(o.titulo) .. " | " .. tostring(o.texto))
  REVISA(tot.consejo > 0 and tostring(v.titulo):find(CoM.Dinero(tot.consejo), 1, true), "lo que traes no vale lo mismo que en «Vender y subastar»: " .. tostring(v.titulo) .. " / " .. CoM.Dinero(tot.consejo))
  REVISA(tostring(v.texto):find("subasta", 1, true), "no dice qué va a la subasta: " .. tostring(v.texto))
  REVISA(c.titulo == "1 oferta para ti", "la oferta del comerciante no cuenta: " .. tostring(c.titulo))
  REVISA(tostring(o.texto):find(" min", 1, true) and tostring(o.titulo):find("^Unas %d+ de oro por hora"), "¿Dónde hago oro? no dice a cuánto ni cuánto deja: " .. tostring(o.titulo))
  REVISA(o.accion and o.accion.texto == "Llévame" and o.secundaria, "a ¿Dónde hago oro? le falta Llévame o la vuelta")
end)

PASO("la página se ve, y cada botón hace algo", function()
  if N.Uso and N.Uso.Olvidar then N.Uso.Olvidar("oficios") end
  N.Emitir("SHOW_OPTIONS", "oficios")
  RUN_TIMERS(3)
  correr()
  local raiz = N.Ventana and N.Ventana.frame
  if not REVISA(raiz and raiz:IsShown(), "no abrió la ventana") then return end
  SNAP("170-puerta", raiz)
  local function boton(texto)
    for _, f in ipairs(ALL_FRAMES()) do
      if f.alClic and f.IsVisible and f:IsVisible() and f.Texto and f.Texto.GetText and f.Texto:GetText() == texto then return f end
    end
  end
  local abierta
  local antes = N.Abrir
  N.Abrir = function(id) abierta = id end
  for _, t in ipairs({ "Ver qué vender", "Ver ofertas" }) do
    abierta = nil
    local b = boton(t)
    if REVISA(b, "no está el botón «" .. t .. "»") then
      b:GetScript("OnClick")(b, "LeftButton")
      REVISA(abierta == "comercio", "«" .. t .. "» no abre «Vender y subastar»")
    end
  end
  N.Abrir = antes
  local ido
  CON(AlfaRuta, { Llevame = function(d) ido = d return true end }, function()
    local b = boton("Llévame")
    if REVISA(b, "no está «Llévame»") then b:GetScript("OnClick")(b, "LeftButton") end
  end)
  REVISA(type(ido) == "table" and ido.map, "«Llévame» no lleva")
  REVISA(boton("Una vuelta de oro"), "no está «Una vuelta de oro»")
end)

PASO("la cifra empieza con mayúscula, también en ruso", function()
  REVISA(Pu.Mayuscula("unas 5") == "Unas 5" and Pu.Mayuscula("около 5") == "Около 5" and Pu.Mayuscula("примерно") == "Примерно" and Pu.Mayuscula("시간당") == "시간당", "Mayuscula falla")
  REVISA(Pu.Mayuscula("рядом") == "Рядом", "Mayuscula falla con р-я")
end)

PASO("una vuelta de oro, con un clic del menú", function()
  local ops, elegir
  CON(K, { Menu = function(_, o, _, f) ops, elegir = o, f end }, function() Pu.MenuVuelta(nil) end)
  REVISA(ops and #ops == 2 and ops[1].valor == 30 and ops[2].valor == 60, "el menú no es de 30 y 60 min")
  if elegir then elegir(30) correr() end
  REVISA(Ru.Hacer.Ruta() and Ru.Hacer.Ruta().oro, "elegir 30 min no armó la vuelta")
  Ru.Hacer.Terminar(true)
end)

PRUEBA_FIN()
