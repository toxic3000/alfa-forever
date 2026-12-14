-- banco: BANCO_COMPARA_SECRETOS=1
-- Prueba de la 1.7.8 (guardianes, ficha 3): los globos del juego (C_TooltipInfo) en el banco.
--
-- Qué pasó: «DatosPropios.lua:3646: attempt to compare local 's' (a secret string value...)» dentro de
-- una mazmorra de Forever (guerrero 37, solo). El nombre de un PNJ sale de su globo
-- (C_TooltipInfo.GetHyperlink) y dentro de una mazmorra su leftText llega en secreto. Hasta la 1.7.7 el
-- banco ponía C_TooltipInfo = nil: ese camino y otros cuatro lectores de globos NUNCA corrían.
-- Aquí corren los cinco, con globo normal (dan lo que dice el globo) y con globo secreto (como en la
-- mazmorra: solo el texto en secreto, la tabla no): nada truena y nada se inventa.
-- Con BANCO_COMPARA_SECRETOS=1 (tools/banco/compara.py) comparar un secreto truena como en el juego:
-- con el código de la 1.7.7 el globo secreto truena en DatosPropios.lua:3646.
PRUEBA_AREA("1.7.8 globos")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
local Bo = NS_OF("Alfa_Bolsas")
local Co = NS_OF("Alfa_Combate")
local Pe = NS_OF("Alfa_Pesca")

-- Los textos del juego que leen los lectores (en el juego vienen de GlobalStrings).
ITEM_SPELL_KNOWN = "Ya lo conoces"
CONTAINER_SLOTS = "%d Casillas %s"

GLOBOS_PRENDER({ secretos = false })

local function pidio(que, clave)
  for _, p in ipairs(GLOBOS_PEDIDOS) do
    if p.que == que and (not clave or tostring(p.clave):find(clave, 1, true)) then return true end
  end
  return false
end

-- Cada lector: con el globo normal y con el secreto. -> lo que dio
local LECTORES = {
  { nombre = "nombre de un PNJ (DatosPropios, pnjDelGlobo)", que = "GetHyperlink", clave = "pnj:",
    poner = function(id) GLOBOS_BANCO["pnj:" .. id] = { { leftText = "Lobo de la prueba " .. id, type = 2 } } end,
    leer = function(id) return AD.Nombre("pnj", id) end,
    normal = function(v, id) return v == "Lobo de la prueba " .. id end },
  { nombre = "receta que ya conoces (Bolsas, Abrir)", que = "GetBagItem",
    poner = function() GLOBOS_BANCO["item:6948"] = { { leftText = "Receta: Lobo" }, { leftText = "Ya lo conoces" } } end,
    leer = function() return Bo.Abrir.SePuedeAprender(0, 1) end,
    normal = function(v) return v == false end },
  { nombre = "casillas de una bolsa nueva (Bolsas, BolsaNueva)", que = "GetBagItem",
    poner = function() GLOBOS_BANCO["item:6948"] = { { leftText = "Bolsa de lobo" }, { leftText = "14 Casillas Bolsa" } } end,
    leer = function() return Bo.BolsaNueva.CasillasDe(0, 1) end,
    normal = function(v) return v == 14 end },
  { nombre = "marca de misión (Combate, MarcaMision)", que = "GetUnit",
    poner = function()
      -- (un enemigo vivo que no es jugador ni jefe de misión: lo dice su globo)
      local up, ud, uq = UnitIsPlayer, UnitIsDead, rawget(_G, "UnitIsQuestBoss")
      UnitIsPlayer = function(u) if u == "target" then return false end return up(u) end
      UnitIsDead = function(u) if u == "target" then return false end return ud and ud(u) end
      UnitIsQuestBoss = function() return false end
      GLOBOS_BANCO["unit:target"] = { { type = 17, leftText = "Lobos de la prueba" },
      { type = 8, leftText = "Lobos: 2/8", completed = false } } end,
    leer = function() return Co.MarcaMision.Falta("target") end,
    normal = function(v) return v == true end },
  { nombre = "bono de pesca (Pesca, Equipo)", que = "GetHyperlink", clave = "item:",
    poner = function(id) GLOBOS_BANCO["item:" .. id] = { { leftText = "Sombrero de pesca" }, { leftText = "Equipar: Pesca aumentada en 5." } } end,
    leer = function(id) return Pe.Eq.InfoEnlace("|cffffffff|Hitem:" .. id .. "::::::::|h[Sombrero]|h|r") end,
    normal = function(v) return type(v) == "table" and v.bono == 5 end },
}

PASO("los cinco lectores tienen de dónde leer", function()
  REVISA(type(AD) == "table" and AD.Nombre, "no hay AlfaDatos.Nombre")
  REVISA(Bo and Bo.Abrir and Bo.Abrir.SePuedeAprender, "no hay Bolsas Abrir.SePuedeAprender")
  REVISA(Bo and Bo.BolsaNueva and Bo.BolsaNueva.CasillasDe, "no hay Bolsas BolsaNueva.CasillasDe")
  REVISA(Co and Co.MarcaMision and Co.MarcaMision.Falta, "no hay Combate MarcaMision.Falta")
  REVISA(Pe and Pe.Eq and Pe.Eq.InfoEnlace, "no hay Pesca Eq.InfoEnlace")
  REVISA(type(rawget(_G, "C_TooltipInfo")) == "table", "GLOBOS_PRENDER no puso C_TooltipInfo")
end)

local corrieron = 0
for i, l in ipairs(LECTORES) do
  PASO("globo normal: " .. l.nombre, function()
    local id = 999900 + i
    l.poner(id)
    local antes = #GLOBOS_PEDIDOS
    local v = l.leer(id)
    REVISA(#GLOBOS_PEDIDOS > antes and pidio(l.que, l.clave), l.nombre .. ": no le pidió su globo al juego (" .. l.que .. ")")
    if #GLOBOS_PEDIDOS > antes then corrieron = corrieron + 1 end
    REVISA(l.normal(v, id), l.nombre .. ": con el globo normal no da lo que dice el globo: " .. tostring(type(v) == "table" and v.bono or v))
  end)
end

PASO("globo secreto (como en una mazmorra de Forever): nada truena ni se inventa", function()
  GLOBOS_SECRETOS = true
  for i, l in ipairs(LECTORES) do
    local id = 999950 + i
    l.poner(id)
    local ok, v = pcall(l.leer, id)
    REVISA(ok, l.nombre .. ": con el globo en secreto truena: " .. tostring(v))
    if ok then
      REVISA(not issecretvalue(v), l.nombre .. ": devuelve el secreto")
      if i == 1 then REVISA(v == nil, l.nombre .. ": con el globo en secreto inventa un nombre: " .. tostring(v)) end
      if i == 3 then REVISA(v == nil, l.nombre .. ": con el globo en secreto inventa casillas: " .. tostring(v)) end
      if i == 5 then REVISA(type(v) == "table" and v.bono == 0, l.nombre .. ": con el globo en secreto inventa un bono") end
    end
  end
  GLOBOS_SECRETOS = false
end)

PASO("los cinco lectores corrieron en el banco (antes 0 de 5)", function()
  print(("PRUEBA: lectores de globo que corren en el banco: %d de %d"):format(corrieron, #LECTORES))
  REVISA(corrieron == #LECTORES, "solo corrieron " .. corrieron .. " de " .. #LECTORES .. " lectores de globo")
end)

PASO("sin GLOBOS_PRENDER, todo como antes (sin C_TooltipInfo)", function()
  GLOBOS_APAGAR()
  REVISA(rawget(_G, "C_TooltipInfo") == nil, "GLOBOS_APAGAR deja C_TooltipInfo")
  REVISA(AD.Nombre("pnj", 999999) == nil, "sin globos, un PNJ que nadie conoce tiene nombre")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
