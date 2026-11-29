-- Prueba de la 1.5.0, paquete 3 (datos): Builds sin el motor.
--
--   O74     al entrar solo se arma la tabla de builds de tu clase.
--   Equipo  la búsqueda del equipo meta recorre el catálogo de Alfa
--           (Alfa_Datos_Objetos), sin el Codex ni el ItemDB del motor; los
--           nombres, del juego (y «Objeto n.º 1234» solo mientras llega).
--   Avisos  el instructor de tu clase más cercano sale de los datos de Alfa (sin
--           Engine.TrainingAdvice) y el premio de una misión de clase, del juego
--           (sin UI.ClassCard); «Cómo conseguirlo» es el «Guíame» de la Enciclopedia.
PRUEBA_AREA("1.5.0 datos: builds sin el motor")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local M = NS_OF("Alfa_Builds")
local AD = rawget(_G, "AlfaDatos")
local E = M.Equipo

-- (las bases del motor que Builds usaba; lo demás del motor lo sigue usando el
-- propio motor en el banco: tools/sin_polestar.py cuenta que Builds no lo use)
local motor = {}
for _, k in ipairs({ "Codex", "ItemDB", "Lookup" }) do motor[k] = Alfa[k] Alfa[k] = nil end

PASO("O74: al entrar solo se arma tu clase", function()
  local si, no = M.ClasesArmadas()
  REVISA(#si == 1 and si[1] == "WARRIOR", "se armaron otras clases al entrar: " .. table.concat(si, ","))
  REVISA(#no == 8, "las otras clases no quedaron sin armar: " .. #no)
  REVISA(#M.Builds() > 0 and M.DatosClase().clase == "WARRIOR", "los builds del guerrero no están")
  REVISA(M.DatosClase("MAGE") and M.DatosClase("MAGE").clase == "MAGE", "la de otra clase no se arma al pedirla")
end)

PASO("el equipo meta sale del catálogo de Alfa", function()
  local b = M.Builds()[1]
  local res
  local ok, razon = E.Buscar(b, function(r) res = r end)
  REVISA(ok, "no empezó a buscar: " .. tostring(razon))
  for _ = 1, 200 do
    if res then break end
    RUN_TIMERS(1)
  end
  REVISA(res and #res.grupos > 0, "no encontró equipo para ninguna ranura")
  local bien, total = true, 0
  for _, g in ipairs(res and res.grupos or {}) do
    for _, it in ipairs(g.items) do
      total = total + 1
      local r = AD.Objeto(it.id)
      if not (r and r.calidad >= 2 and r.calidad <= 4 and AD.FuentesDe(it.id)) then bien = false end
    end
  end
  REVISA(bien and total > 0, "salió algo que no es del catálogo, sin fuente o de otra calidad")
end)

PASO("los nombres del juego, y uno provisional solo mientras llega", function()
  local nombre, pedido = C_Item.GetItemNameByID, C_Item.RequestLoadItemDataByID
  local pedidos = 0
  C_Item.GetItemNameByID = function() return nil end
  C_Item.RequestLoadItemDataByID = function() pedidos = pedidos + 1 end
  REVISA(E.Nombre(10399) == "Objeto n.º 10399", "sin nombre del juego no dice «Objeto n.º»: " .. tostring(E.Nombre(10399)))
  REVISA(pedidos >= 1, "no le pidió el nombre al juego")
  C_Item.GetItemNameByID = function(id) if id == 10399 then return "Armadura de los Defias" end end
  REVISA(E.Nombre(10399) == "Armadura de los Defias", "no usa el nombre del juego")
  C_Item.GetItemNameByID, C_Item.RequestLoadItemDataByID = nombre, pedido
end)

PASO("«Cómo conseguirlo» es el «Guíame» de la Enciclopedia", function()
  local Ec = AlfaEnciclopedia
  local guiar = Ec.Guiar
  local pedido
  Ec.Guiar = function(tipo, id) pedido = { tipo, id } return true end
  REVISA(E.Guiar(10399) == true and pedido and pedido[1] == "item" and pedido[2] == 10399, "no le pidió el «Guíame» a la Enciclopedia")
  Ec.Guiar = guiar
end)

PASO("el instructor de tu clase, de los datos de Alfa", function()
  local Cl = N.Cliente
  local reales = { pos = Cl.PosicionEnMapa, mundo = Cl.MapaAMundo, enMapa = C_Map.GetMapPosFromWorldPos }
  local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
  Cl.PosicionEnMapa = function() return 1454, 50, 50 end
  Cl.MapaAMundo = function() return 1, 1650, -4400 end
  C_Map.GetMapPosFromWorldPos = function(c, p) if c == 1 then return 1454, V2(0.5, 0.5) end return nil end
  if AD.OlvidarCache then AD.OlvidarCache() end
  local t = M.InstructorCerca()
  local info = t and AD.Info(t.npc)
  REVISA(info and info.entrenador and info.entrenador.tipo == 0 and info.entrenador.clase == 1, "no encontró un instructor de guerreros")
  REVISA(info and info.lado ~= "A", "te manda con un instructor de la Alianza")
  REVISA(t and t.map == 1454, "el instructor no trae su lugar")
  Cl.PosicionEnMapa, Cl.MapaAMundo, C_Map.GetMapPosFromWorldPos = reales.pos, reales.mundo, reales.enMapa
  if AD.OlvidarCache then AD.OlvidarCache() end
end)

PASO("el premio de una misión de clase, con los nombres del juego", function()
  local S = C_Spell
  local nombreH = S.GetSpellName
  S.GetSpellName = function(id) if id == 5784 then return "Corcel vil" end end
  local n, ensena = M.NombrePremio({ spell = 5784, kind = "ability" })
  REVISA(n == "Corcel vil" and ensena == true, "el hechizo que enseña no sale con su nombre del juego")
  local Cl = N.Cliente
  local obj = Cl.NombreObjeto
  Cl.NombreObjeto = function(id) if id == 1 then return "Espada" elseif id == 2 then return "Hacha" end end
  n = M.NombrePremio({ items = { 1, 2 }, choice = true })
  REVISA(n == "Espada o Hacha", "las recompensas a elegir no salen como «A o B»: " .. tostring(n))
  S.GetSpellName, Cl.NombreObjeto = nombreH, obj
end)

for k, v in pairs(motor) do Alfa[k] = v end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
