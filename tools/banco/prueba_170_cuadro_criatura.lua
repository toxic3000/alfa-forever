-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0 (mazmorras, M8, C6 y C7): el cuadro de una criatura dice lo que suelta.
--
--   Antes decía un solo objeto, y la línea solo salía si la Enciclopedia ya había cargado los datos
--   (C7). Ahora, hasta tres objetos con su % y lo que deja matarla, en dos líneas como mucho
--   («Suelta: Colmillo 76 %, Carne 18 % · ~45 p por muerte»); el primer globo pide los datos en
--   segundo plano, nunca en el globo ni en combate. C6 (de dónde sale un objeto) ya venía así desde
--   la 1.5.6: aquí se vigila.
PRUEBA_AREA("1.7.0 cuadro de la criatura")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local Bl = E.Blanco
local AD = rawget(_G, "AlfaDatos")
local function cargado(p) return C_AddOns.IsAddOnLoaded(p) and true or false end

-- El juego ya conoce los objetos (los nombres y los precios son suyos).
local CI = C_Item
CI.IsItemDataCachedByID = function() return true end
CI.GetItemNameByID = function(id) return "Pieza " .. tostring(id) end
local C0 = rawget(_G, "AlfaComercio")
rawset(_G, "AlfaComercio", setmetatable({ Valor = function(id) return { neto = 20, conocido = true } end }, { __index = C0 }))

local blanco = 113 -- Jabalí colmillo de piedra
local secreta = false
local GUID0, JUG0, COMB0 = UnitGUID, UnitIsPlayer, InCombatLockdown
UnitGUID = function(u)
  if u == "mouseover" or u == "target" then
    local g = "Creature-0-1-0-0-" .. blanco .. "-0000000001"
    return secreta and SECRETO(g) or g
  end
  return GUID0(u)
end
UnitIsPlayer = function(u) if u == "mouseover" or u == "target" then return false end return JUG0(u) end
local function globo()
  local g = { lineas = {} }
  g.AddLine = function(self, t) self.lineas[#self.lineas + 1] = tostring(t) end
  g.AddDoubleLine = function(self, a, b) self.lineas[#self.lineas + 1] = tostring(a) .. " | " .. tostring(b) end
  return g
end
local function ver() local g = globo() Bl.AlGlobo(g, "mouseover") return g.lineas end

---------------------------------------------------------------------------
PASO("en combate el globo no pide ni carga nada", function()
  InCombatLockdown = function() return true end
  REVISA(#ver() == 0, "en combate el globo dijo algo")
  TIEMPO(3)
  REVISA(not cargado("Alfa_Datos_Botin"), "en combate cargó el botín")
  InCombatLockdown = COMB0
end)

PASO("C7: el primer globo pide los datos en segundo plano; el siguiente ya lo dice", function()
  ver()
  REVISA(not cargado("Alfa_Datos_Botin"), "el paquete se cargó dentro del globo (un tirón al pasar el ratón)")
  TIEMPO(4)
  REVISA(cargado("Alfa_Datos_Botin"), "después del primer globo los datos siguen sin llegar")
end)

PASO("M8: hasta tres objetos con su % y lo que deja, en dos líneas como mucho", function()
  local l = ver()
  REVISA(#l >= 1 and #l <= 2, "el globo no tiene una o dos líneas: " .. #l)
  local todo = table.concat(l, "\n")
  REVISA(todo:find("Suelta: ", 1, true), "no dice lo que suelta: " .. todo)
  local _, n = todo:gsub(" %%", "")
  if n == 0 then _, n = todo:gsub("%%", "") end
  REVISA(n >= 2 and n <= 3, "no dice dos o tres objetos con su %: " .. n .. " en " .. todo)
  REVISA(todo:find("por muerte", 1, true), "no dice lo que deja matarla: " .. todo)
  print("  " .. todo:gsub("\n", "  //  "))
  -- Lo de misión no estorba si no llevas la misión.
  local s = Bl.Suelta(blanco, 3)
  REVISA(#s >= 2 and s[1].pct >= s[2].pct, "no van de más probable a menos")
end)

PASO("M8: muchas criaturas, ninguna pasa de dos líneas ni de un renglón enorme", function()
  local con, mas3, largas, dos = 0, 0, 0, 0
  local ids = AD.Ids and AD.Ids("suelta") or {}
  local paso = math.max(1, math.floor(#ids / 600))
  local vistas = 0
  for k = 1, #ids, paso do
    vistas = vistas + 1
    local l = Bl.Lineas(ids[k])
    if l and #l > 0 then
      con = con + 1
      if #l > 2 then mas3 = mas3 + 1 end
      for _, x in ipairs(l) do
        local limpio = x:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        if (strlenutf8 and strlenutf8(limpio) or #limpio) > 90 then largas = largas + 1 end
      end
      local _, n = table.concat(l, " "):gsub("%d %%", "")
      if n >= 2 then dos = dos + 1 end
    end
  end
  print(string.format("KPI M8: de %d criaturas, %d con cuadro y %d con dos o tres objetos (antes 1)", vistas, con, dos))
  REVISA(mas3 == 0, "hay cuadros de más de dos líneas: " .. mas3)
  REVISA(largas == 0, "hay líneas enormes: " .. largas)
  REVISA(dos > con * 0.4, "casi ninguna dice más de un objeto: " .. dos .. " de " .. con)
end)

PASO("lo que te pide una misión que llevas va primero; si no la llevas, no sale", function()
  -- (una criatura con un objeto de misión que los datos saben quién pide)
  local npc, item, qid
  for _, id in ipairs(AD.Ids("suelta")) do
    local r = AD.SueltaDe(id)
    for _, o in ipairs(r and r.objetos or {}) do
      local q = o.mision and AD.PideObjeto(o.id)
      if q and q[1] and #r.objetos >= 3 then npc, item, qid = id, o.id, q[1] break end
    end
    if npc then break end
  end
  REVISA(npc ~= nil, "ninguna criatura suelta un objeto de misión con su misión")
  if not npc then return end
  local EM, IL = N.Cliente.EnMision, AD.IndicesListos
  N.Cliente.EnMision = function() return false end
  for _, o in ipairs(Bl.Suelta(npc, 3)) do REVISA(o.id ~= item, "dice el objeto de una misión que no llevas") end
  N.Cliente.EnMision = function(q) return q == qid end
  local s = Bl.Suelta(npc, 3)
  REVISA(s[1] and s[1].id == item, "lo de tu misión no va primero: " .. tostring(s[1] and s[1].id) .. " y no " .. item)
  -- Recién cargados los datos, sin saber aún quién lo pide: no se da por sabido.
  AD.IndicesListos = function() return false end
  local _, falta = Bl.Suelta(npc, 3)
  REVISA(falta, "sin los índices guardó el cuadro sin lo de tu misión")
  N.Cliente.EnMision, AD.IndicesListos = EM, IL
end)

PASO("un GUID secreto (mazmorras, combate): nada y sin error", function()
  secreta = true
  local ok, l = pcall(ver)
  REVISA(ok and #l == 0, "con un GUID secreto dijo algo o tronó: " .. tostring(l))
  secreta = false
end)

PASO("apagado en Ajustes: ni línea ni carga", function()
  N.PonerAjuste(E.ID .. ".fichaBlanco", false)
  REVISA(#ver() == 0, "con el ajuste apagado sigue hablando")
  N.PonerAjuste(E.ID .. ".fichaBlanco", true)
end)

PASO("C6: el globo de un objeto pide su origen sin abrir la Enciclopedia (desde la 1.5.6)", function()
  local Go = E.GloboOrigen
  REVISA(type(Go.PedirDatos) == "function", "el globo de los objetos ya no pide sus datos")
  Go.LineasObjeto(769)
  TIEMPO(5)
  REVISA(AD.ObjetosListos and AD.ObjetosListos(), "el origen del objeto sigue sin cargar tras el primer globo")
end)

PASO("el ratón sigue siendo del jugador", function()
  UnitGUID, UnitIsPlayer = GUID0, JUG0
  rawset(_G, "AlfaComercio", C0)
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
