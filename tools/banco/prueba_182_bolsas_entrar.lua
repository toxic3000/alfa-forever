-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2 (mejora 3): el primer cuadro al entrar, sin el análisis de las bolsas de un jalón.
--
-- Lo que midió el juego de Toxic (tools/leer_juego.py, 18-19/12/2026), con las bolsas casi llenas:
--   * al entrar, un cuadro de 118 ms; «tarea comodidades.bolsas» se llevaba 66 (el botón de hacer lugar repasa lo que
--     llevas: el análisis entero de Bolsas, el consejo de Comercio de cada objeto, de un jalón);
--   * jugando, cada cambio en las bolsas daba un cuadro de 29-35 ms a nombre de «temporizador Bolsas/Bolsas.lua:437»
--     (el aviso de bolsas llenas hace el mismo análisis; esa línea era la espera genérica de Bolsas y escondía quién).
-- El reloj de esta escena no es el de la máquina: cada pregunta al juego por un objeto de tus bolsas cuesta lo mismo,
-- y el análisis entero de estas bolsas cuesta lo que midió el juego (66 ms). Revisa:
--   1. al entrar, ningún cuadro gasta más de 16 ms en tus bolsas (antes, 66 en uno);
--   2. tras un cambio en las bolsas, igual (antes, 66 en uno: el aviso y el botón);
--   3. el botón y el aviso nombran lo mismo que antes (lo que menos vale) y quedan al día;
--   4. una espera de Bolsas que tarda dice quién la pidió (no «Bolsas.lua:437»).
-- Falla con la 1.8.1 (todo en un cuadro, y la espera a nombre de Bolsas.lua:437).
PRUEBA_AREA("1.8.2 bolsas al entrar")
local format = string.format
local TOPE = 16          -- ms por cuadro (la meta de la mejora 3 para la espera de Bolsas)
local ANALISIS_MS = 66   -- lo que el juego midió para el análisis entero
local gasto = 0
debugprofilestop = function() return gasto end
-- (como en el juego: la pila de verdad, sin la cabecera «stack traceback:», n renglones)
debugstack = function(ini, n)
  local l = {}
  for linea in debug.traceback("", (tonumber(ini) or 1) + 1):gmatch("[^\n]+") do
    if not linea:find("^stack traceback") then l[#l + 1] = (linea:gsub("^%s+", "")) end
  end
  n = tonumber(n)
  if n and n > 0 then for i = #l, n + 1, -1 do l[i] = nil end end
  return table.concat(l, "\n")
end

dofile("tools/banco/equipo177.lua")
-- Cinco bolsas de 16, con 2 libres: equipo verde, materiales, armas y gris.
local MIOS = {}
for b = 0, 4 do
  BANCO_TAM[b] = 16
  BANCO_BOLSAS[b] = {}
  for s = 1, (b == 4 and 14 or 16) do
    local id = 3000 + b * 16 + s
    local tipo = s % 4
    if tipo == 0 then Q177.Objeto(id, "INVTYPE_CHEST", 4, 2, 20, { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_STAMINA_SHORT = 6 })
    elseif tipo == 1 then Q177.Objeto(id, "", 7, 5, 1, {})
    elseif tipo == 2 then Q177.Objeto(id, "INVTYPE_WEAPON", 2, 7, 22, { ITEM_MOD_STRENGTH_SHORT = 4 }, 2600)
    else Q177.Objeto(id, "", 15, 0, 1, {}) end
    BANCO_BOLSAS[b][s] = { itemID = id, stackCount = (tipo == 1) and 10 or 1, quality = (tipo == 3) and 0 or (tipo == 1 and 1 or 2),
      isLocked = false, isBound = false, iconFileID = 134400, hyperlink = Q177.Enlace(id) }
    MIOS[id] = true
  end
end
-- (el gris se vende barato; lo demás, a 1 de plata)
do
  local gi = C_Item.GetItemInfo
  C_Item.GetItemInfo = function(x, ...)
    local id = tonumber(tostring(x):match("item:(%d+)")) or tonumber(x)
    if id and MIOS[id] then
      local a = { gi(x, ...) }
      if a[1] then a[11] = (id % 4 == 3) and 5 or 100 end
      return unpack(a, 1, 15)
    end
    return gi(x, ...)
  end
end

-- Lo que cuesta preguntar por un objeto de tus bolsas: se mide cuántas preguntas hace un análisis entero y se reparte.
local costo, preguntas, contando, analisis = 0, 0, false, 0
for _, nombre in ipairs({ "GetItemInfo", "GetItemInfoInstant", "GetItemStats" }) do
  local f = C_Item[nombre]
  C_Item[nombre] = function(x, ...)
    local id = tonumber(tostring(x):match("item:(%d+)")) or tonumber(x)
    if id and MIOS[id] then
      if contando then preguntas = preguntas + 1 end
      gasto = gasto + costo
      -- (lo que es del análisis de tus bolsas: el de Bolsas y el del botón de Comodidades)
      if costo > 0 then
        local pila = debug.traceback("", 2)
        if pila:find("Sugerencias.lua", 1, true) or pila:find("EspacioBolsas.lua", 1, true) then analisis = analisis + costo end
      end
    end
    return f(x, ...)
  end
end

-- Lo que se gasta en el análisis de tus bolsas en cada cuadro (y todo lo que pregunta por ellas, para ver).
local peorEntrar, peorCambio, cuadrosConBolsas, peorTodo = 0, 0, 0, 0
local function cuadros(seg, cual)
  local n = math.floor(seg * 60 + 0.5)
  for _ = 1, n do
    local a0, g0 = analisis, gasto
    CUADRO_JUEGO(1 / 60)
    local d = analisis - a0
    peorTodo = math.max(peorTodo, gasto - g0)
    if d > 0 then cuadrosConBolsas = cuadrosConBolsas + 1 end
    if cual == "entrar" then peorEntrar = math.max(peorEntrar, d) else peorCambio = math.max(peorCambio, d) end
  end
end

JUGADOR_TOXIC()
if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
RELOJ_FIEL()
-- Lo que cuesta un análisis entero: el de antes de entrar (contando, sin costo) da cuántas preguntas hace.
contando = true
local antes = AlfaBolsas and AlfaBolsas.LoPrimero and AlfaBolsas.LoPrimero(true)
contando = false
costo = preguntas > 0 and ANALISIS_MS / preguntas or 0
print(format("BOLSAS un análisis entero: %d preguntas al juego, %.2f ms cada una (%d ms en total, como en el juego)",
  preguntas, costo, ANALISIS_MS))

local B = AlfaNucleo.Base
local lentos = {}
local function oirLentos()
  local alLento = B.AlLento
  B.AlLento = function(nombre, donde, ms, ...)
    lentos[#lentos + 1] = { nombre = tostring(nombre), donde = tostring(donde), ms = ms }
    if alLento then return alLento(nombre, donde, ms, ...) end
  end
end

PASO("1. al entrar, ningún cuadro gasta más de " .. TOPE .. " ms en tus bolsas", function()
  REVISA(preguntas > 0 and antes ~= nil, "las bolsas de la escena no dieron nada que soltar")
  FIRE_EVENT("PLAYER_LOGIN")
  ENTRADA_EN = NOW
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  FIRE_EVENT("BAG_UPDATE_DELAYED") -- (el juego lo manda al entrar: las bolsas, por leer)
  oirLentos() -- (después de entrar: así nadie lo pisa)
  cuadros(8, "entrar")
  print(format("BOLSAS al entrar: el cuadro que más gastó analizando tus bolsas, %.1f ms (tope %d); %d cuadros con algo"
    .. " del análisis; con todo lo que pregunta por ellas, %.1f ms", peorEntrar, TOPE, cuadrosConBolsas, peorTodo))
  REVISA(peorEntrar > 0, "al entrar no se miraron las bolsas")
  REVISA(peorEntrar <= TOPE, format("al entrar, un cuadro gastó %.1f ms en tus bolsas (tope %d)", peorEntrar, TOPE))
end)

PASO("2. tras un cambio en las bolsas, igual", function()
  cuadrosConBolsas, peorTodo = 0, 0
  BANCO_BOLSAS[4][15] = { itemID = 3001, stackCount = 2, quality = 1, isLocked = false, isBound = false, iconFileID = 134400,
    hyperlink = Q177.Enlace(3001) }
  FIRE_EVENT("BAG_UPDATE", 4)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  cuadros(5, "cambio")
  print(format("BOLSAS tras un cambio: el cuadro que más gastó analizando tus bolsas, %.1f ms (tope %d); %d cuadros con"
    .. " algo del análisis", peorCambio, TOPE, cuadrosConBolsas))
  REVISA(peorCambio > 0, "tras el cambio no se miraron las bolsas")
  REVISA(peorCambio <= TOPE, format("tras un cambio, un cuadro gastó %.1f ms en tus bolsas (tope %d)", peorCambio, TOPE))
end)

PASO("3. el botón y el aviso nombran lo de siempre, al día", function()
  local g = AlfaBolsas.LoPrimero()
  local j = AlfaComodidades.LoQueMenosVale and AlfaComodidades.LoQueMenosVale()
  print(format("BOLSAS lo primero: %s; el botón: %s", tostring(g and g.id), tostring(j and j.id)))
  REVISA(g and antes and g.id == antes.id, "lo primero que soltar cambió: " .. tostring(g and g.id) .. " en vez de " .. tostring(antes and antes.id))
  REVISA(j and g and j.id == g.id, "el botón y el aviso no nombran lo mismo")
end)

PASO("4. una espera de Bolsas que tarda dice quién la pidió", function()
  local de437 = 0
  for _, x in ipairs(lentos) do
    if x.donde:find("Bolsas[/\\]Bolsas%.lua:43%d") then de437 = de437 + 1 end
  end
  -- Una espera lenta de Bolsas, pedida desde aquí: el tirón debe decir esta escena, no Bolsas.lua.
  local M = NS_OF("Alfa_Bolsas")
  REVISA(type(M) == "table" and type(M.Luego) == "function", "no encontré M.Luego de Bolsas")
  if not (M and M.Luego) then return end
  -- (lo que el temporizador anota como quien lo pidió: B.Medido, Tiempos.lua; el banco no mide su tiempo con este reloj)
  local donde
  local medido = B.Medido
  B.Medido = function(fn, nombre, d, ...)
    if nombre == "temporizador" and donde == nil then donde = tostring(d) end
    return medido(fn, nombre, d, ...)
  end
  M.Luego(0, function() end)
  B.Medido = medido
  print("BOLSAS una espera de Bolsas sale a nombre de: " .. tostring(donde))
  REVISA(donde ~= nil, "la espera de Bolsas no anotó quién la pidió")
  -- (la escena se llama «drive.lua» en el banco; lo que importa es que no sea la espera genérica de Bolsas)
  REVISA(donde and not donde:find("Bolsas[/\\]Bolsas%.lua") and (donde:find("drive.lua", 1, true) or donde:find("prueba_182", 1, true)),
    "la espera de Bolsas no dice quién la pidió: " .. tostring(donde))
  REVISA(de437 == 0, de437 .. " esperas lentas al entrar salieron a nombre de Bolsas.lua:437")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
