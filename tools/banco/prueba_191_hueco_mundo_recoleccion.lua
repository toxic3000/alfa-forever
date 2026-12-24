-- Prueba de la 1.9.1 (huecos): los nodos y la ruta de recolección pintados en el mapa del juego.
--   El mapa del juego simulado con su lienzo: los pines en su lugar, los que se pisan juntos con su cantidad, el cuadro de
--   un montón, el clic que lleva la flecha, Mayús+clic que arma la ruta y la línea de esa ruta; y el instructor.
PRUEBA_AREA("1.9.1 recolección en el mapa")
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K, V, Cl = N.Kit, N.Viaje, N.Cliente
local Re = NS_OF("Alfa_Recoleccion")
local R, Ruta = Re.R, Re.Ruta

local dichos = {}
local imprimir = N.Imprimir
N.Imprimir = function(...) dichos[#dichos + 1] = table.concat({ ... }, " ") return imprimir(...) end
local function dicho(t) for _, x in ipairs(dichos) do if x:find(t, 1, true) then return true end end return false end

-- Tú, en el centro de Durotar (los mapas y el mundo, con sus medidas: serie150_comun.lua).
local yo = { 1411, 50, 50 }
Cl.PosicionJugador = function() return Cl.MapaAMundo(yo[1], yo[2], yo[3]) end
R.PosicionJugador = function() return yo[1], yo[2] / 100, yo[3] / 100, Cl.MapaAMundo(yo[1], yo[2], yo[3]) end

-- El mapa del juego: un lienzo de 1000 x 600 y las líneas que se dibujan en él.
local lienzo = CreateFrame("Frame", nil, UIParent)
lienzo:SetSize(1000, 600)
lienzo:SetPoint("TOPLEFT")
local W = WorldMapFrame
local mapa = 1411
W.GetMapID = function() return mapa end
W.GetCanvas = function() return lienzo end
W.GetCanvasScale = function() return 1 end
W.GetGlobalPinScale = function() return 1 end
W.GetGlobalAlpha = function() return 1 end
W.GetPinFrameLevelsManager = function() return { GetValidFrameLevel = function() return 50 end } end
W:Show()

local cobre
for g, gr in ipairs(Re.GRUPOS) do if gr.tipo == "mineria" and not gr.mapa and gr.es then cobre = g break end end
-- Cuatro lugares; en el primero, dos vetas pegadas.
local LUGARES = { { 0.201, 0.207 }, { 0.201, 0.214 }, { 0.80, 0.20 }, { 0.80, 0.80 }, { 0.20, 0.80 } }
local function pines()
  local t = {}
  for _, f in ipairs({ lienzo:GetChildren() }) do
    for _, h in ipairs({ f:GetChildren() }) do if h.psK and h:IsShown() then t[#t + 1] = h end end
  end
  return t
end
local function lineas()
  local t = {}
  for _, f in ipairs({ lienzo:GetChildren() }) do
    for _, h in ipairs({ f:GetChildren() }) do
      for _, l in ipairs(h._children) do if l._ini and l._fin and l:IsShown() then t[#t + 1] = l end end
    end
  end
  return t
end
local function lugar(f) local _, _, _, x, y = f:GetPoint(1) local s = f:GetScale() return x * s / 1000, -y * s / 600 end
local function en(x, y) for _, f in ipairs(pines()) do local a, b = lugar(f) if math.abs(a - x) < 0.02 and math.abs(b - y) < 0.02 then return f end end end
local function clic(f, teclas)
  f:GetScript("OnEnter")(f)
  CON(_G, teclas or {}, function() FIRE_EVENT("GLOBAL_MOUSE_DOWN", "LeftButton") FIRE_EVENT("GLOBAL_MOUSE_UP", "LeftButton") end)
end

PASO("los pines salen en su lugar y los que se pisan, en uno", function()
  R.BorrarDescubiertos()
  N.Set(R.ID, "base", false)
  for i, p in ipairs(LUGARES) do R.Registrar(cobre, 1411, p[1], p[2], nil) end
  FIRE_EVENT("ADDON_LOADED", "Blizzard_WorldMap")
  TIEMPO_CORTO(1)
  REVISA(#pines() == 4 and en(0.2, 0.2) and en(0.8, 0.2) and en(0.8, 0.8) and en(0.2, 0.8), "no son cuatro pines en sus lugares: " .. #pines())
  N.Set(R.ID, "agrupar", false)
  TIEMPO_CORTO(1)
  REVISA(#pines() == 5, "sin agrupar debe salir uno por nodo: " .. #pines())
  N.Set(R.ID, "agrupar", true)
  TIEMPO_CORTO(1)
  REVISA(#pines() == 4, "al agrupar otra vez sobraron pines: " .. #pines())
end)
PASO("el cuadro de un montón dice cuántos nodos son y de qué", function()
  local lineas = {}
  local f = en(0.2, 0.2)
  local linea, doble = GameTooltip.AddLine, GameTooltip.AddDoubleLine
  CON(GameTooltip, { AddLine = function(s, t, ...) lineas[#lineas + 1] = tostring(t) return linea(s, t, ...) end,
    AddDoubleLine = function(s, a, b, ...) lineas[#lineas + 1] = tostring(a) .. "=" .. tostring(b) return doble(s, a, b, ...) end }, function() f:GetScript("OnEnter")(f) end)
  local todo = table.concat(lineas, "\n")
  REVISA(lineas[1] == "2 nodos en esta zona del mapa" and lineas[2]:find(R.Nombre(cobre) .. "=×2", 1, true), "el cuadro: " .. todo)
  REVISA(todo:find("Los recolectaste 2 veces en total", 1, true) and todo:find("Mayús+clic", 1, true), "no dice cuántas veces ni qué hace el clic: " .. todo)
  f:GetScript("OnLeave")(f)
end)
PASO("el clic en un pin lleva la flecha a ese lugar", function()
  clic(en(0.8, 0.2))
  local t = V.DestinoActual()
  REVISA(V.DestinoPropio() and t.label == R.Nombre(cobre), "el clic no puso la flecha: " .. tostring(t and t.label))
  local c, wx, wy = V.MundoDestino()
  local c2, wx2, wy2 = Cl.MapaAMundo(1411, 80, 20)
  REVISA(c == c2 and math.abs(wx - wx2) < 2 and math.abs(wy - wy2) < 2, "la flecha va a otro lado: " .. wx .. " " .. wy)
  clic(en(0.2, 0.2))
  REVISA(V.DestinoActual().label == R.Nombre(cobre) .. " y 1 más", "el de un montón: " .. V.DestinoActual().label)
  -- (soltar el botón fuera del pin no es un clic)
  local f = en(0.8, 0.8)
  f:GetScript("OnEnter")(f) FIRE_EVENT("GLOBAL_MOUSE_DOWN", "LeftButton") f:GetScript("OnLeave")(f) FIRE_EVENT("GLOBAL_MOUSE_UP", "LeftButton")
  REVISA(V.DestinoActual().label:find("y 1 más", 1, true), "soltar fuera del pin contó como clic")
end)
PASO("Mayús+clic arma la ruta por todos y la dibuja cerrada", function()
  clic(en(0.8, 0.2), { IsShiftKeyDown = function() return true end })
  TIEMPO_CORTO(2)
  local r = Ruta.Actual()
  REVISA(r and r.n == 4 and r.mapa == 1411 and r.guiando, "no armó la ruta de cuatro paradas: " .. tostring(r and r.n))
  local _, ax, ay = Cl.MapaAMundo(1411, 20, 20)
  local _, bx, by = Cl.MapaAMundo(1411, 80, 80)
  local vuelta = 2 * (math.abs(ax - bx) + math.abs(ay - by))
  REVISA(math.abs(r.largo - vuelta) < vuelta * 0.02, ("la vuelta por las cuatro esquinas mide %d yd, no %d"):format(vuelta, r.largo))
  REVISA(dicho("Ruta de " .. R.Nombre(cobre)) and dicho("4 paradas"), "no dice la ruta que armó")
  REVISA(V.DestinoActual().label:find("^Ruta %d/4: "), "la flecha no sigue la ruta: " .. V.DestinoActual().label)
  -- (cada tramo son dos líneas: la de color y su borde)
  local l = lineas()
  REVISA(#l == 8, "la vuelta de cuatro paradas no son cuatro tramos con su borde: " .. #l)
  for _, t in ipairs(l) do
    local x1, y1, x2, y2 = t._ini[3], t._ini[4], t._fin[3], t._fin[4]
    REVISA(en(x1 / 1000, -y1 / 600) and en(x2 / 1000, -y2 / 600), ("un tramo no va de pin a pin: %.0f,%.0f a %.0f,%.0f"):format(x1, y1, x2, y2))
  end
  mapa = 1413
  TIEMPO_CORTO(1)
  REVISA(#lineas() == 0, "la ruta sigue dibujada en el mapa de otra zona")
  mapa = 1411
  TIEMPO_CORTO(1)
  REVISA(#lineas() == 8, "al volver a su zona no se dibujó")
  Ruta.Borrar()
  REVISA(#lineas() == 0 and Ruta.Actual() == nil, "al borrar la ruta quedaron sus líneas")
  -- (con menos de tres lugares no hay ruta: lo dice, y el clic lleva la flecha como siempre)
  R.BorrarDescubiertos()
  R.Registrar(cobre, 1411, 0.4, 0.4)
  TIEMPO_CORTO(1)
  dichos = {}
  clic(en(0.4, 0.4), { IsShiftKeyDown = function() return true end })
  REVISA(Ruta.Actual() == nil and dicho("al menos 3 lugares") and V.DestinoActual().label == R.Nombre(cobre), "con un solo nodo no lo dice o no lleva la flecha")
end)
PASO("apagado en los ajustes, y con Alfa escondida, no queda ningún pin", function()
  N.Set(R.ID, "mapa", false)
  TIEMPO_CORTO(1)
  REVISA(#pines() == 0, "con los nodos apagados siguen en el mapa")
  N.Set(R.ID, "mapa", true)
  TIEMPO_CORTO(1)
  REVISA(#pines() == 1, "al prenderlos no vuelven")
end)

PASO("sin profesión, la tarjeta te lleva con el instructor", function()
  REVISA(AlfaDatos.Listo() or AlfaDatos.Cargar(), "no se cargaron los datos de Alfa")
  yo = { 1454, 50, 70 } -- (Orgrimmar)
  CON(Cl, { Jugador = function() return { level = 5, faction = "Horde" } end }, function()
    CON(R, { LeerOficio = function() return nil end, Habilidad = function() return nil end, HabilidadesListas = function() return true end, EnInstancia = function() return false end }, function()
      N.Set(R.ID, "rutaTipo", "auto")
      local d = Re.Pagina.Tarjeta()
      REVISA(d.titulo == "Aprende Minería o Herboristería", "la tarjeta: " .. tostring(d.titulo))
      local _, px, py = Cl.PosicionJugador()
      local antes
      for texto, clicar in pairs({ ["Instructor de Minería"] = d.accion.alClic, ["Instructor de Herboristería"] = d.secundaria.alClic }) do
        clicar()
        local t = V.DestinoActual()
        local c, wx, wy = V.MundoDestino()
        REVISA(t.label == texto, "la flecha no va al " .. texto .. ": " .. tostring(t.label))
        REVISA(c == 1 and (wx - px) ^ 2 + (wy - py) ^ 2 < 800 ^ 2 and wx ~= antes, "no es el de la ciudad donde estás")
        antes = wx
      end
    end)
  end)
end)
PASO("Desuello: el botón ofrece varias zonas y la que eliges es a la que vas", function()
  local De = Re.Desuello
  CON(R, { LeerOficio = function(o) return o == 393 and 100 or nil end }, function()
    CON(N.Cliente, { Jugador = function() return { level = 22, faction = "Horde" } end }, function()
      local opciones, elegir, pedida
      CON(K, { Menu = function(_, o, _, fn) opciones, elegir = o, fn end }, function() AlfaRecoleccion.SubirDesuello(UIParent) end)
      REVISA(opciones[1].texto:find("^Cerca de ti") and opciones[1].texto:find("%d yd, unos %d+ min a pie"), "la primera no es la de cerca, con su distancia: " .. opciones[1].texto)
      REVISA(opciones and #opciones >= 2 and #opciones <= 4, "no ofrece de dos a cuatro zonas")
      local z = De.Opciones()
      CON(De, { Llevar = function(o) pedida = o.zona end }, function() elegir(2) end)
      REVISA(pedida == z[2].zona and pedida ~= z[1].zona, "eligió la segunda y te lleva a otra")
    end)
  end)
end)
PASO("el ratón sigue siendo del jugador", function() W:Hide() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
