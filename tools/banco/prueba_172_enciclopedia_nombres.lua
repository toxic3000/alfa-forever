-- Prueba de la 1.7.2 (punto 30): buscar por nombre en la Enciclopedia encuentra todo mucho antes.
--
-- Los nombres los da el juego y se le pedían de a 15 por segundo: conocer los 17 700 eran 25 minutos, y mientras
-- tanto una búsqueda no encontraba lo que todavía no tenía nombre. Ahora, mientras buscas, se piden más rápido, lo
-- más probable primero, y el ritmo lo ponen las respuestas: si el juego no contesta, Alfa frena solo.
--
-- El juego de aquí (lo que se supone): no sabe ningún nombre; cada pregunta tarda LATENCIA s y contesta CAUDAL por
-- segundo como mucho (en el juego de verdad se verá: por eso Alfa mide las respuestas y no confía en un número fijo).
PRUEBA_AREA("1.7.2 nombres de la Enciclopedia")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local V, Cat, Nm = E.V, E.Cat, E.Nombres

---------------------------------------------------------------------------
-- El juego: contesta tarde, con un tope, y a veces calla
---------------------------------------------------------------------------
local LATENCIA, CAUDAL, CALLA = 0.3, 400, false
local sabe, pedido, cola, cabeza, ultima = {}, {}, {}, 1, 0
local pedidas, enCombate, peorTanda, tanda, tandaDe = 0, false, 0, 0, -1
local ESPECIAL = { [2070] = "Queso de Darnassus", [4306] = "Paño de seda" }
local function nombreDe(id) return ESPECIAL[id] or ("Cosa " .. id) end
local function idDe(x) return tonumber(x) or tonumber(tostring(x):match("item:(%d+)")) end
local function pedir(x)
  local id = idDe(x)
  if not id or sabe[id] then return end
  pedidas = pedidas + 1
  if tandaDe ~= NOW then tanda, tandaDe = 0, NOW end
  tanda = tanda + 1
  peorTanda = math.max(peorTanda, tanda)
  if pedido[id] then return end
  pedido[id] = true
  ultima = ultima + 1
  cola[ultima] = { id, NOW + LATENCIA }
end
C_Item.IsItemDataCachedByID = function(x) return sabe[idDe(x)] == true end
C_Item.GetItemNameByID = function(x) local id = idDe(x) if sabe[id] then return nombreDe(id) end return nil end
C_Item.GetItemInfo = function(x) local id = idDe(x) if sabe[id] then return nombreDe(id), nil, 1 end return nil end
C_Item.RequestLoadItemDataByID = pedir
local credito = 0
local function contesta(dt)
  if CALLA then return end
  credito = math.min(CAUDAL, credito + CAUDAL * dt)
  while cola[cabeza] and cola[cabeza][2] <= NOW and credito >= 1 do
    local id = cola[cabeza][1]
    cola[cabeza], cabeza, credito = nil, cabeza + 1, credito - 1
    pedido[id] = nil
    -- (uno de cada 50 el juego no lo conoce: contesta que no)
    local si = id % 50 ~= 7 or ESPECIAL[id] ~= nil
    if si then sabe[id] = true end
    FIRE_EVENT("ITEM_DATA_LOAD_RESULT", id, si)
  end
end
-- (las misiones aquí no contestan nunca: los objetos no deben esperarlas)
local combateReal = InCombatLockdown
InCombatLockdown = function() return enCombate or combateReal() end

RELOJ_FIEL()
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end -- (las tareas por partes ceden de verdad)
local PASO_S = 0.05
local peorCuadro, cuadros, cuadrosMs = 0, 0, 0
local function jugar(seg, cada)
  for _ = 1, math.floor(seg / PASO_S + 0.5) do
    local a = PERFIL_RELOJ()
    TIEMPO_CORTO(PASO_S)
    contesta(PASO_S)
    local ms = (PERFIL_RELOJ() - a) * 1000
    peorCuadro, cuadros, cuadrosMs = math.max(peorCuadro, ms), cuadros + 1, cuadrosMs + ms
    if cada and cada() then return true end
  end
end

local function abrir()
  V.Abrir({ tipo = "objeto" })
  jugar(60, function() return Cat.Listo("objeto") and Cat.Listo("pnj") and Cat.Listo("mision") end)
end
PASO("se abre y el catálogo se arma sin nombres", function()
  abrir()
  REVISA(Cat.Listo("objeto"), "el catálogo de objetos no se armó")
  REVISA(Nm.Avance("objeto") ~= nil, "no faltan nombres: el juego de la prueba no sirve")
end)

local function porSegundo(seg)
  local a, t0 = pedidas, NOW
  jugar(seg)
  return (pedidas - a) / (NOW - t0)
end

PASO("sin buscar nada, al ritmo tranquilo de siempre", function()
  local r = porSegundo(20)
  print(string.format("de fondo: %.1f preguntas por segundo", r))
  REVISA(r <= 20, "sin buscar nada se pregunta muy rápido: " .. r)
  REVISA(r >= 5, "sin buscar nada casi no se pregunta: " .. r)
end)

PASO("buscando: lo que se consigue y es de tu nivel, primero", function()
  V.Abrir({ tipo = "objeto", texto = "queso de darnassus" })
  local orden = {}
  local viejo = C_Item.RequestLoadItemDataByID
  C_Item.RequestLoadItemDataByID = function(x) orden[#orden + 1] = idDe(x) return viejo(x) end
  jugar(12)
  C_Item.RequestLoadItemDataByID = viejo
  local c, nivel, bien = Cat.Col("objeto"), E.MiNivel(), 0
  for k = 1, #orden do
    local i = c.filaDe.item[orden[k]] or c.filaDe.recipe and c.filaDe.recipe[orden[k]]
    local st = i and select(2, Cat.Calidad(c, i))
    if i and not st and math.abs((c.req[i] or 0) - nivel) <= 5 or (i and not st and (c.req[i] or 0) <= 1) then bien = bien + 1 end
  end
  print(string.format("primeras %d preguntas al buscar: %d son de lo que se consigue y te queda", #orden, bien))
  REVISA(#orden > 200 and bien >= #orden * 0.9, "lo más probable no va primero: " .. bien .. " de " .. #orden)
end)

local t0 = NOW
peorCuadro, cuadros, cuadrosMs = 0, 0, 0
PASO("mientras buscas, todos los nombres en menos de 5 minutos, y lo que buscas sale solo", function()
  local salio, dicho
  jugar(300 - 12, function()
    if not salio then
      for _, i in ipairs(E.Cat.Buscar("objeto", "queso de darnassus", {}, {})) do if Cat.Col("objeto").id[i] == 2070 then salio = NOW - t0 + 12 end end
    end
    local s = V.ui and V.ui.lf and V.ui.lf.Cuenta:GetText() or ""
    if s:find("falta", 1, true) then dicho = s end
    return Nm.Avance("objeto") == nil
  end)
  local sab, tot = Nm.Avance("objeto")
  local c, conNombre, debia = Cat.Col("objeto"), 0, 0
  for i = 1, c.n do
    if c.nom[i] ~= "" then conNombre = conNombre + 1 end
    if c.id[i] % 50 ~= 7 or ESPECIAL[c.id[i]] then debia = debia + 1 end
  end
  print(string.format("a los %.0f s de buscar: %d de %d con nombre (el juego sabe %d); «queso» a los %s s; %s", NOW - t0 + 12, conNombre, c.n, debia,
    tostring(salio and math.floor(salio)), tostring(dicho)))
  REVISA(conNombre >= debia, "a los 5 minutos faltan nombres: " .. conNombre .. " de " .. debia .. " (" .. tostring(sab) .. " de " .. tostring(tot) .. ")")
  REVISA(dicho, "mientras busca no dice cuánto falta")
  print(string.format("peor tanda: %d preguntas en un momento; cuadros: %.2f ms en promedio, %.1f ms el peor (medido en el banco)", peorTanda, cuadrosMs / cuadros, peorCuadro))
  REVISA(peorTanda <= 40, "pregunta demasiado de un jalón: " .. peorTanda)
end)

PASO("y salió en la lista sin volver a escribir", function()
  local _, lista = pcall(function() return V.ui.lf.Lista.datos or V.ui.lf.Lista.alfaDatos end)
  local c = Cat.Col("objeto")
  local hay = false
  for _, i in ipairs(V.Resultados and V.Resultados("objeto") or lista or {}) do if c.id[i] == 2070 then hay = true end end
  REVISA(hay, "el queso de Darnassus tiene nombre pero la lista no lo enseña")
end)

-- Otra vez desde cero, con otro juego: nada sabido y todo por preguntar.
local function otroJuego(latencia, caudal)
  LATENCIA, CAUDAL, CALLA = latencia, caudal, false
  sabe, pedido, cola, cabeza, ultima, credito = {}, {}, {}, 1, 0, 0
  for _, t in ipairs({ "objeto", "montura", "mascota" }) do
    local c = Cat.Col(t)
    c.sinNombre = {}
    for i = 1, c.n do c.nom[i] = "" c.sinNombre[i] = i end
    Nm.Empezar(t)
  end
end

PASO("una búsqueda amplia: entran solas, en orden y sin repetirse", function()
  otroJuego(0.3, 400)
  jugar(3)
  V.Abrir({ tipo = "objeto", texto = "cosa 1" })
  peorCuadro, cuadros, cuadrosMs = 0, 0, 0
  jugar(60)
  local c, res = Cat.Col("objeto"), V.est.resultados.objeto or {}
  local visto, repetida, mal = {}, 0, 0
  for k, i in ipairs(res) do
    if visto[i] then repetida = repetida + 1 end
    visto[i] = true
    if not (c.nom[i]:find("cosa", 1, true) and c.nom[i]:find("1", 1, true)) then mal = mal + 1 end
  end
  -- lo mismo que buscar de nuevo: las mismas filas (las de los últimos 2 s todavía no)
  local todas = Cat.Buscar("objeto", "cosa 1", {}, {})
  print(string.format("búsqueda amplia: %d en la lista, %d al buscar de nuevo; cuadros: %.2f ms en promedio, %.1f ms el peor", #res, #todas, cuadrosMs / cuadros, peorCuadro))
  REVISA(repetida == 0 and mal == 0, "la lista trae filas repetidas (" .. repetida .. ") o que no van (" .. mal .. ")")
  REVISA(#todas > 500 and #res >= #todas * 0.9, "en la lista faltan los que ya llegaron: " .. #res .. " de " .. #todas)
end)

PASO("un juego lento (40 por segundo): Alfa se acomoda y no lo ahoga", function()
  V.Abrir({ tipo = "objeto", texto = "queso de darnassus" })
  otroJuego(1, 40)
  local peorFila = 0
  local a = NOW
  jugar(120, function() peorFila = math.max(peorFila, ultima - cabeza + 1) end)
  local n = 0
  for _ in pairs(sabe) do n = n + 1 end
  print(string.format("juego lento: %.0f nombres por segundo, %d esperando como mucho", n / (NOW - a), peorFila))
  REVISA(n / (NOW - a) >= 20, "con un juego lento casi no avanza: " .. n / (NOW - a))
  REVISA(peorFila <= 300, "con un juego lento se le amontonan preguntas: " .. peorFila)
end)

PASO("el juego deja de contestar: Alfa frena solo y no promete un tiempo", function()
  otroJuego(0.3, 400)
  jugar(15)
  local antes = porSegundo(5)
  CALLA = true
  jugar(15)
  local despues = porSegundo(20)
  print(string.format("el juego calla: de %.0f a %.1f preguntas por segundo", antes, despues))
  REVISA(antes >= 40, "contestando bien no sube: " .. antes)
  REVISA(despues <= 6, "el juego no contesta y Alfa sigue preguntando: " .. despues)
  REVISA(Nm.Falta and Nm.Falta("objeto") == nil, "el juego no contesta y aun así dice cuánto falta")
  CALLA = false
  jugar(30)
  local vuelve = porSegundo(5)
  REVISA(vuelve >= 40, "el juego volvió a contestar y Alfa no: " .. vuelve)
end)

PASO("nada en combate, nada con la ventana cerrada", function()
  jugar(3)
  enCombate = true
  jugar(2)
  REVISA(porSegundo(10) == 0, "pregunta nombres en combate")
  enCombate = false
  jugar(5)
  REVISA(porSegundo(5) > 0, "al salir del combate no sigue")
  V.Cerrar()
  jugar(2)
  REVISA(porSegundo(10) == 0, "pregunta nombres con la ventana cerrada")
end)

PASO("y ningún nombre queda en tu archivo", function()
  local visto = {}
  local function busca(t, ruta, hondo)
    if type(t) ~= "table" or visto[t] or hondo > 12 then return end
    visto[t] = true
    for k, v in pairs(t) do
      if type(v) == "string" and (v:find("Cosa %d") or v == "Queso de Darnassus") then return ruta .. "." .. tostring(k) end
      local r = busca(v, ruta .. "." .. tostring(k), hondo + 1)
      if r then return r end
    end
  end
  for _, g in ipairs({ "AlfaDB", "AlfaCharDB", "AlfaNucleoDB", "AlfaRespaldosDB" }) do
    local r = busca(rawget(_G, g), g, 0)
    REVISA(not r, "un nombre se guardó en " .. tostring(r))
  end
end)
PRUEBA_FIN()
