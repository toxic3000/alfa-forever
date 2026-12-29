-- banco: BANCO_FIEL=1
-- Prueba de la 2.0.0: el editor de planes le pide al juego los nombres que faltan, sin abrir la Enciclopedia.
--
-- Antes, con la Enciclopedia cerrada nadie los pedía: el editor decía «Búscalo en la Enciclopedia y saldrá aquí» y ahí se
-- quedaba. Ahora sale solo, al mismo ritmo de la Enciclopedia; al cerrar el editor o borrar lo escrito, deja de pedir.
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
PRUEBA_AREA("2.0.0 nombres desde el editor")
FIEL_NOMBRES = { [2840] = "Barra de cobre", [2841] = "Barra de bronce" }
local N = R170.Entrar()
local Ru = R170.Ru
local Pl, VP, L = Ru.Planes, Ru.VistaPlanes, Ru.L
AlfaDatos.CargarObjetos()

local function dentro(f, raiz)
  while f do if f == raiz then return true end f = f:GetParent() end
  return false
end
local function V() return rawget(_G, "AlfaPlanEditor") end
local function boton(texto, raiz)
  for _, f in ipairs(ALL_FRAMES()) do
    local t = rawget(f, "Texto")
    if rawget(f, "_kind") == "Button" and not rawget(f, "alfaTarjeta") and type(t) == "table" and t.GetText and t:GetText() == texto
      and f:IsVisible() and dentro(f, raiz or V()) then return f end
  end
end
local function toca(texto, raiz)
  local b = boton(texto, raiz)
  if not REVISA(b, "no está a la vista «" .. texto .. "»") then return end
  FIRE(b, "OnClick", "LeftButton")
  RUN_TIMERS(2)
end
local function seVe(trozo)
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and type(rawget(f, "_text")) == "string" and f._text:find(trozo, 1, true)
      and f:IsVisible() and dentro(f, V()) then return f._text end
  end
end
local function campo(i)
  local n = 0
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "EditBox" and f:IsVisible() and dentro(f, V()) then n = n + 1 if n == i then return f end end
  end
end
local function resultado(titulo)
  for _, x in ipairs(ALL_FRAMES()) do
    local d = rawget(x, "alfaDato")
    if type(d) == "table" and d.titulo == titulo and x:IsVisible() and dentro(x, V()) then return x end
  end
end
local function tarjeta(titulo)
  for _, f in ipairs(ALL_FRAMES()) do
    local d = rawget(f, "alfaTarjeta") and rawget(f, "alfaDatos")
    if d and d.titulo == titulo and f:IsVisible() and dentro(f, V()) then return f end
  end
end
-- Un plan con esa meta; abre su renglón -> la meta de ahora
local function abre(meta)
  local p = Pl.Nuevo("Prueba", { meta })
  VP.Abrir(p.id)
  RUN_TIMERS(2)
  FIRE(VP._filas[1], "OnClick", "LeftButton")
  RUN_TIMERS(2)
  return function() return Pl.De(p.id).metas[1] end
end
local E = AlfaEnciclopedia
local pide, E0 = 0, E.Resultados
E.Resultados = function(...) pide = pide + 1 return E0(...) end

PASO("sale solo, con la Enciclopedia cerrada", function()
  VP.Nuevo() RUN_TIMERS(2)
  FIRE(tarjeta(Pl.NOMBRE.objeto), "OnClick", "LeftButton") RUN_TIMERS(2)
  campo(1):SetText("barra de bronce")
  R170.Cuadros(function() return seVe("Aún no lo encuentro") end, 40)
  REVISA(not (seVe("Aún no lo encuentro") or ""):find("Búscalo en la Enciclopedia", 1, true), "sigue mandando a la Enciclopedia")
  local antes = FIEL_OBJETOS_PEDIDOS
  local s = R170.Cuadros(function() return resultado("Barra de bronce") end, 400, 10)
  REVISA(resultado("Barra de bronce"), "el nombre no llegó al editor en " .. math.floor(s) .. " s")
  REVISA(not NS_OF("Alfa_Enciclopedia").V.Visible(), "se abrió la Enciclopedia")
  print(("KPI salió a los %d s, %d objetos pedidos (%.0f por segundo)"):format(s, FIEL_OBJETOS_PEDIDOS - antes, (FIEL_OBJETOS_PEDIDOS - antes) / math.max(1, s)))
end)
PASO("al cerrar el editor deja de pedir", function()
  campo(1):SetText("zzqx")
  R170.Cuadros(nil, 20)
  local a = FIEL_OBJETOS_PEDIDOS
  R170.Cuadros(nil, 10)
  REVISA(FIEL_OBJETOS_PEDIDOS > a, "con el editor abierto no pedía: el paso no prueba nada")
  V():Cerrar()
  R170.Cuadros(nil, 5)
  local b = FIEL_OBJETOS_PEDIDOS
  R170.Cuadros(nil, 60)
  REVISA(FIEL_OBJETOS_PEDIDOS - b < 5, "cerrado, siguió pidiendo " .. (FIEL_OBJETOS_PEDIDOS - b))
end)
PASO("al ratón no le estorba nada", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
