-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.2 (punto 47): la cuenta de qué botones usas no se llena con nombres.
--
-- En el archivo de Toxic (2 días de juego), «Mis misiones» ya guardaba 23 «botones» que eran los títulos de sus misiones,
-- y «Mi manada» los nombres de sus lobos. Con 60 por página como mucho, en una semana los botones de verdad caían en
-- «otros» y el informe no servía. Aquí: 80 misiones en tu registro a lo largo de los días y 70 lobos son tres botones.
PRUEBA_AREA("1.7.2 uso")
JUGADOR_TOXIC()
local tanda, POR_DIA = 0, 8
local function titulo(q) return "Misión de prueba " .. ("abcdefghij"):sub(q % 10 + 1, q % 10 + 1) .. ("klmnopqrst"):sub(math.floor(q / 10) % 10 + 1, math.floor(q / 10) % 10 + 1) end
local QL = C_QuestLog
QL.GetNumQuestLogEntries = function() return POR_DIA, POR_DIA end
QL.GetInfo = function(i) local q = 90000 + tanda * POR_DIA + i return i <= POR_DIA and { questID = q, title = titulo(q), isHeader = false, isHidden = false, level = 20 } or nil end
QL.GetTitleForQuestID = titulo
QL.IsOnQuest = function(q) return q > 90000 + tanda * POR_DIA and q <= 90000 + (tanda + 1) * POR_DIA end
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Us = N.Uso
local format = string.format

local function abrir(clave) N.Emitir("SHOW_OPTIONS", clave) RUN_TIMERS(3) end
local function tarjetas(vista, si)
  local out = {}
  local function rec(f, nivel)
    if nivel > 14 then return end
    for _, h in ipairs({ f:GetChildren() }) do
      if h:IsShown() then
        if Us.EsBoton(h) and si(h) then out[#out + 1] = h end
        rec(h, nivel + 1)
      end
    end
  end
  rec(vista, 1)
  return out
end
local function cuenta(p)
  local n, nombres = 0, {}
  for k in pairs(Us.Pagina(p).b) do n = n + 1 nombres[#nombres + 1] = k end
  table.sort(nombres)
  return n, nombres
end

PASO("diez días de misiones distintas son un solo botón", function()
  Us.Olvidar()
  local vistas, clics = 0, 0
  for dia = 1, 10 do
    tanda = dia - 1
    FIRE_EVENT("QUEST_LOG_UPDATE")
    abrir("inicio") abrir("rutas")
    local l = tarjetas(N.Ventana.Vista(), function(h) return rawget(h, "alfaTarjeta") and (h.Titulo:GetText() or ""):find("Misión de prueba", 1, true) end)
    vistas = vistas + #l
    if l[1] then
      local f = l[1].alfaDatos.alClic
      l[1].alfaDatos.alClic = function() end
      FIRE(l[1], "OnClick", "LeftButton")
      l[1].alfaDatos.alClic = f
      clics = clics + 1
    end
  end
  REVISA(vistas >= 40 and clics == 10, format("la página no enseñó las misiones (%d tarjetas, %d clics): la prueba no mide nada", vistas, clics))
  local n, nombres = cuenta("rutas")
  local con = 0
  for _, k in ipairs(nombres) do if k:find("Misión de prueba", 1, true) then con = con + 1 end end
  print(format("   Mis misiones: %d botones guardados, %d son títulos de misiones", n, con))
  REVISA(con == 0, format("%d botones guardados son títulos de misiones: en una semana llenan los %d de la página", con, Us.TOPE))
  local e = Us.Pagina("rutas").b[NS_OF("Alfa_Rutas").L["Tus misiones"]]
  REVISA(type(e) == "table" and e.n == 10, "los 10 clics en tus misiones no quedaron juntos: " .. tostring(type(e) == "table" and e.n))
end)

PASO("el nombre de un lobo no es un botón", function()
  local c = K.Tarjeta(UIParent, { variante = "accion" })
  UIParent.alfaPagina = "manada"
  Us.Olvidar()
  local L = NS_OF("Alfa_Manada").L
  for i = 1, 70 do
    local quien = "Lobo" .. ("abcdefghij"):sub(i % 10 + 1, i % 10 + 1) .. ("klmnopqrst"):sub(math.floor(i / 10) % 10 + 1, math.floor(i / 10) % 10 + 1)
    c:Set({ titulo = quien, accion = { texto = format(L["Seguir a %s"], quien), uso = L["Seguir"], alClic = function() end } })
    FIRE(c.Accion, "OnClick", "LeftButton")
  end
  local n, nombres = cuenta("manada")
  UIParent.alfaPagina = nil
  REVISA(n == 1 and nombres[1] == L["Seguir"], format("seguir a 70 lobos guardó %d botones (%s…)", n, tostring(nombres[1])))
  -- y la página de verdad los pide así (en la tarjeta de arriba y en la de cada lobo)
  c:Set({ titulo = "x", accion = { texto = "Otro", alClic = function() end } })
  REVISA(c.Accion.alfaUso == nil, "un botón sin clave propia se quedó con la del anterior")
end)

PRUEBA_FIN()
