-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9 (calma): lo de tu nivel primero («me manda a zonas donde me matan»).
--
-- Toxic, guerrero 35 de la Alianza con Cocina y Pesca en 225, en el Puerto de Menethil. «Guíame» (la Enciclopedia), la
-- lista de compras y la cocina de Pesca eligen primero criaturas de hasta 2 niveles arriba de él, que no sean de élite,
-- afuera de las mazmorras y en tierra de los suyos. Si no hay, la de menos nivel.
PRUEBA_AREA("1.5.9 calma nivel")
JUGADOR_TOXIC()
FIEL_POSICION(0, -3795, -836)
-- (los nombres de las áreas de pesca, los del banco)
local ZONA_DE_AREA = { [1] = 1426, [12] = 1429, [38] = 1432, [40] = 1436, [148] = 1439, [10] = 1431, [11] = 1437, [44] = 1433,
  [267] = 1424, [331] = 1440, [406] = 1442, [8] = 1435, [15] = 1445, [33] = 1434, [36] = 1416, [45] = 1417, [405] = 1443,
  [16] = 1447, [47] = 1425, [357] = 1444, [440] = 1446, [17] = 1413, [14] = 1411 }
C_Map.GetAreaInfo = function(a) local m = ZONA_DE_AREA[a] return m and BANCO_ZONAS[m] or nil end
ENTRAR_FIEL({ asentado = true })
FIEL_POSICION(0, -3795, -836)
local N, AD = AlfaNucleo, AlfaDatos
AD.Cargar() AD.CargarObjetos()
local Cm, Pe, En = NS_OF("Alfa_Comercio"), NS_OF("Alfa_Pesca"), NS_OF("Alfa_Enciclopedia")
local NIVEL = 35

-- La criatura común más baja que lo suelta afuera, con 10 % o más, de tu nivel y fuera de la tierra de la Horda.
local HORDA = { [1411] = true, [1412] = true, [1413] = true, [1420] = true, [1421] = true, [1454] = true, [1456] = true, [1458] = true }
local function hayBuena(item)
  for _, p in ipairs((AD.FuentesTodas(item) or {}).pnj or {}) do
    local i = AD.Info(p.id)
    if i and (i.rango or 0) == 0 and (i.nivelMin or 0) > 0 and i.nivelMin <= NIVEL + 2 and (p.pct or 0) >= 10 and i.lado ~= "A" then
      for _, w in ipairs(AD.Mundo(p.id)) do
        if (w.c == 0 or w.c == 1) and not HORDA[w.zona or 0] then return true end
      end
    end
  end
  return false
end
local function malo(m)
  if not m or m.tipo ~= "pnj" then return nil end
  local i = AD.Info(m.id) or {}
  if (i.nivelMin or 0) > NIVEL + 2 then return "nivel " .. i.nivelMin end
  local r = i.rango or 0
  if (r == 1 or r == 2 or r == 3) and (i.nivelMin or 0) > NIVEL - 10 then return "de élite" end
  if not (m.lugar and m.lugar.map) then return "adentro de una mazmorra" end
  if HORDA[m.lugar.map] then return "en tierra de la Horda" end
  return nil
end

PASO("los materiales de las recetas de tus oficios salen de lo de tu nivel, si hay", function()
  local ya, n, mal = {}, 0, {}
  for _, linea in ipairs({ 185, 129, 164, 165, 171, 197, 202, 333 }) do
    for _, sid in ipairs(AD.RecetasDe(linea) or {}) do
      local ok, r = pcall(AD.Receta, sid)
      if ok and type(r) == "table" and (r.amarillo or 0) <= 265 and (r.gris or 0) > 150 then
        for _, x in ipairs(r.reactivos or {}) do
          if not ya[x.id] then
            ya[x.id] = true
            if hayBuena(x.id) then
              n = n + 1
              local por = malo(AD.MejorFuente(x.id, nil, { viaje = false }))
              if por then mal[#mal + 1] = x.id .. " (" .. por .. ")" end
            end
          end
        end
      end
    end
  end
  print("   materiales con una criatura de tu nivel: " .. n .. " · mal mandados: " .. #mal)
  REVISA(n > 50, "se miraron muy pocos: " .. n)
  REVISA(#mal == 0, #mal .. " te mandan a lo alto habiendo de tu nivel: " .. table.concat(mal, ", ", 1, math.min(8, #mal)))
end)

local function destino()
  local t = N.Viaje.DestinoActual()
  return t
end
local function soltar() if N.Viaje.Soltar then N.Viaje.Soltar() end end

PASO("la Enciclopedia pone primero lo de tu nivel", function()
  -- Carne misteriosa (12037): la cercana sale en una mazmorra o de más nivel
  for _, item in ipairs({ 12037, 12205, 12202, 12203 }) do
    local l = En.Lk.Sources("item", item)
    local r = En.Lk.BestSource(l)
    local npc = r and r.type == "drop" and type(r.src) == "table" and r.src.npc
    local i = npc and AD.Info(npc) or {}
    REVISA(r and r.map, item .. ": sin lugar")
    REVISA((i.nivelMin or 0) <= NIVEL + 2 and (i.rango or 0) ~= 1, item .. ": te manda con una criatura de nivel " .. tostring(i.nivelMin) .. " (rango " .. tostring(i.rango) .. ")")
  end
end)

PASO("la lista de compras te lleva a lo de tu nivel", function()
  soltar()
  REVISA(Cm.Lista.Llevar("item", 12205), "no te llevó")
  local t = destino()
  local m = AD.MejorFuente(12205, nil, { pesca = true })
  REVISA(t and m and t.map == m.lugar.map and math.abs(t.x - m.lugar.x) < 0.5, "la flecha no va a donde dijo")
  REVISA(not malo(m), "te manda a lo alto: " .. tostring(malo(m)))
  soltar()
end)

PASO("lo que se pesca, se pesca", function()
  -- Serviola moteada (4603): antes, a Tanaris con una criatura de 42
  local m = AD.MejorFuente(4603, nil, { pesca = true })
  -- 1.8.3 (28): un lobo vio que el pescadero 6807 la vende (aprendido en Forever): vale, y es lo más cerca; lo que no vale es
  -- mandarte a cazar una criatura. Lo que se pesca, o se pesca o se compra.
  REVISA(m and (m.tipo == "pesca" or m.tipo == "vende"), "te manda con " .. tostring(m and m.tipo) .. " " .. tostring(m and m.id))
  REVISA(m and m.lugar and m.lugar.map and m.lugar.x, "sin lugar")
  REVISA(Pe.V.Guiar("item", 4603), "la cocina de Pesca no te llevó")
  local t = destino()
  REVISA(t and m and m.lugar and t.map == m.lugar.map, "la flecha va a " .. tostring(t and t.map))
  print("   Serviola moteada: " .. tostring(m and m.tipo) .. " en " .. tostring(t and t.map and BANCO_ZONAS[t.map]))
  soltar()
end)

PASO("si no hay de tu nivel, la de menos nivel y lo dice", function()
  local m = AD.MejorFuente(12208, nil, { pesca = true }) -- Carne tierna de lobo (47+)
  REVISA(m and m.tipo == "pnj" and m.alto, "no dice que te queda alta")
  local menor
  for _, p in ipairs(AD.FuentesTodas(12208).pnj or {}) do
    local i = AD.Info(p.id)
    if i and (i.rango or 0) == 0 and (p.pct or 0) >= 10 and (i.nivelMin or 0) > 0 and AD.Mundo(p.id)[1] then menor = math.min(menor or 99, i.nivelMin) end
  end
  REVISA(m and menor and m.alto <= menor + 1, "te manda con una de " .. tostring(m and m.alto) .. " habiendo de " .. tostring(menor))
  -- y el que ya es 60 no pierde nada: para él no hay altas
  local n60 = AD.MejorFuente(12208, nil, { nivel = 60 })
  REVISA(n60 and not n60.alto, "a un 60 le dice que es alta")
end)
PRUEBA_FIN()
