-- Prueba de la 1.7.7 (talentos, 21): la habilidad nueva, a tu barra.
--
-- Lo que pasa en el juego: aprendes Golpe mortal con «Aplicar» (o Sed de sangre, o un golpe con tu
-- instructor) y el juego no lo pone en ninguna barra: queda en el libro y nunca lo usas. Aquí se revisa:
--   - un golpe activo nuevo que no está en tus barras: un aviso con «Ponerla en mi barra»;
--   - el botón lo pone en una casilla VACÍA de tu barra a la vista (nunca encima de otra cosa) y, en el
--     guerrero, también en la barra de cada actitud que ya usas;
--   - si el juego ya lo empujó (SPELL_PUSHED_TO_ACTIONBAR), si es pasivo o si ya está en tus barras
--     (con cualquier rango), no hay aviso;
--   - en pelea no toca la barra: lo pone al terminar;
--   - «Aplicar» de talentos le pasa a la barra lo que compró.
PRUEBA_AREA("1.7.7 talentos: la habilidad nueva, a tu barra")
JUGADOR({ clase = "WARRIOR", nivel = 30 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Builds")
local Hc = M.Hechizos

local MORTAL, SED, FURIA_PASIVA, HEROICO, HEROICO2 = 12294, 23881, 12321, 78, 284
local NOMBRE = { [MORTAL] = "Golpe mortal", [SED] = "Sed de sangre", [FURIA_PASIVA] = "Furia mejorada",
  [HEROICO] = "Golpe heroico", [HEROICO2] = "Golpe heroico" }
local PASIVO = { [FURIA_PASIVA] = true }

local barras, cursor, desplazo, pelea = {}, nil, 0, false
local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local function ultimo() return avisos[#avisos] end
local function limpiar() for k in pairs(avisos) do avisos[k] = nil end end

-- (soloCA: como en Forever, la actitud solo la dice C_ActionBar.GetBonusBarOffset; el global no existe)
local function conBarras(fn, soloCA)
  CON(_G, {
    C_Spell = setmetatable({ GetSpellName = function(id) return NOMBRE[id] end, GetSpellSubtext = function() return nil end,
      IsSpellPassive = function(id) return PASIVO[id] == true end, PickupSpell = function(id) cursor = id end },
      { __index = C_Spell }),
    HasAction = function(c) return barras[c] ~= nil end,
    C_ActionBar = { HasAction = function(c) return barras[c] ~= nil end,
      GetBonusBarOffset = soloCA and function() return desplazo end or nil },
    GetActionInfo = function(c) if barras[c] then return "spell", barras[c] end end,
    PlaceAction = function(c) if pelea then error("PlaceAction en pelea") end barras[c], cursor = cursor, barras[c] end,
    ClearCursor = function() cursor = nil end, GetCursorInfo = function() return cursor and "spell" or nil end,
    GetBonusBarOffset = (not soloCA) and function() return desplazo end or CON_NADA,
    InCombatLockdown = function() return pelea end,
  }, fn)
end

local function clic(o)
  local a = o and o.accion
  REVISA(a and a.alClic, "el aviso no trae su botón") if not (a and a.alClic) then return end
  a.alClic()
end

PASO("un golpe nuevo sin casilla: aviso y, con el botón, a una casilla vacía de tu barra", function()
  REVISA(Hc and Hc.Aprendidos and Hc.SinBarra, "falta Hc.Aprendidos / Hc.SinBarra (Hechizos.lua)") if not (Hc and Hc.Aprendidos) then return end
  conBarras(function()
    barras = { [1] = 6603, [2] = HEROICO, [4] = 100 } -- atacar, golpe heroico, cargar; la 3 está vacía
    limpiar()
    Hc.Aprendidos({ MORTAL })
    TIEMPO(4)
    local o = ultimo()
    REVISA(o and (o.titulo or ""):find("Golpe mortal", 1, true), "no avisó que Golpe mortal no está en tus barras")
    REVISA(o and o.accion and o.accion.texto == "Ponerla en mi barra", "el botón no dice «Ponerla en mi barra»")
    clic(o)
    REVISA(barras[3] == MORTAL, "no lo puso en la casilla vacía 3")
    REVISA(barras[1] == 6603 and barras[2] == HEROICO and barras[4] == 100, "pisó otra casilla")
    REVISA(cursor == nil, "dejó algo en el cursor")
  end)
end)

PASO("guerrero: también en la barra de cada actitud que usas", function()
  conBarras(function()
    desplazo = 1 -- en Actitud de batalla: la barra 73-84
    barras = { [73] = HEROICO, [74] = 100, [85] = 355, [97] = 6603, [1] = 6603 }
    limpiar()
    Hc.Aprendidos({ SED })
    TIEMPO(4)
    clic(ultimo())
    REVISA(barras[75] == SED, "no lo puso en la barra de la actitud de batalla (la que se ve)")
    REVISA(barras[86] == SED, "no lo puso en la barra de la actitud defensiva (la usas)")
    REVISA(barras[98] == SED, "no lo puso en la barra de la actitud rabiosa (la usas)")
    REVISA(barras[2] == nil, "lo puso en la barra 1, que no se ve en una actitud")
    desplazo = 0
  end)
end)

PASO("Forever: la actitud la dice C_ActionBar (sin el global), y nada en la barra 1 que no se ve", function()
  conBarras(function()
    desplazo = 2 -- en Actitud defensiva: la barra 85-96
    barras = { [85] = 355, [86] = 100, [1] = 6603 }
    limpiar()
    Hc.Aprendidos({ MORTAL })
    TIEMPO(4)
    clic(ultimo())
    REVISA(barras[87] == MORTAL, "no lo puso en la barra de la actitud que se ve (C_ActionBar.GetBonusBarOffset)")
    REVISA(barras[2] == nil, "lo puso en la barra 1, que no se ve en una actitud")
    desplazo = 0
  end, true)
end)

PASO("barra llena: a la siguiente barra que se ve, nunca a una barra escondida", function()
  conBarras(function()
    barras = {}
    for c = 1, 12 do barras[c] = 6603 end
    limpiar()
    CON(_G, { MultiBarBottomLeft = { IsShown = function() return false end },
      MultiBarBottomRight = { IsShown = function() return true end } }, function()
      Hc.Aprendidos({ MORTAL })
      TIEMPO(4)
      clic(ultimo())
    end)
    REVISA(barras[61] == nil, "lo puso en la barra de abajo a la izquierda, que está escondida")
    REVISA(barras[49] == MORTAL, "no lo puso en la barra de abajo a la derecha, que se ve")
  end)
end)

PASO("con tu instructor de clase (LEARNED_SPELL_IN_SKILL_LINE, el evento de Forever)", function()
  conBarras(function()
    barras = { [1] = 6603 }
    limpiar()
    CON(_G, { IsTradeskillTrainer = function() return false end }, function()
      FIRE_EVENT("TRAINER_SHOW")
      FIRE_EVENT("LEARNED_SPELL_IN_SKILL_LINE", SED, 1, false)
      TIEMPO(4)
      FIRE_EVENT("TRAINER_CLOSED")
    end)
    local o = ultimo()
    REVISA(o and (o.titulo or ""):find("Sed de sangre", 1, true), "lo aprendido con el instructor no avisó (Forever no tiene LEARNED_SPELL_IN_TAB)")
  end)
end)

PASO("si el juego ya lo puso, si es pasivo o si ya está con otro rango: nada", function()
  conBarras(function()
    barras = { [1] = 6603, [2] = HEROICO }
    limpiar()
    FIRE_EVENT("SPELL_PUSHED_TO_ACTIONBAR", MORTAL, 5, 0)
    Hc.Aprendidos({ MORTAL })
    Hc.Aprendidos({ FURIA_PASIVA })
    Hc.Aprendidos({ HEROICO2 }) -- otro rango de Golpe heroico, que ya está en la 2
    TIEMPO(4)
    local hay = false
    for _, o in ipairs(avisos) do if o.accion and (o.accion.texto or ""):find("barra", 1, true) then hay = true end end
    REVISA(not hay, "avisó de algo que no hacía falta (empujado, pasivo u otro rango)")
  end)
end)

PASO("en pelea no toca la barra: lo pone al terminar", function()
  conBarras(function()
    barras = { [1] = 6603 }
    limpiar()
    Hc.Aprendidos({ SED })
    TIEMPO(4)
    local o = ultimo()
    pelea = true
    clic(o)
    REVISA(barras[2] == nil, "tocó la barra en plena pelea")
    pelea = false
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
    TIEMPO(1)
    REVISA(barras[2] == SED, "al terminar la pelea no lo puso")
  end)
end)

PASO("«Aplicar» de talentos le pasa a la barra lo que compró", function()
  local pedidos
  local antes = Hc.Aprendidos
  Hc.Aprendidos = function(ids) pedidos = ids end
  local T = M.Arbol
  local vivoReal = T.Actual
  T.Actual = function() return { nodos = { [501] = { spell = MORTAL } } } end
  local fin = M.AlTerminarAplicar
  REVISA(fin, "falta M.AlTerminarAplicar")
  if fin then pcall(fin, true, { compradas = 1, fallos = {}, reservados = {}, nodos = { 501 } }) end
  T.Actual, Hc.Aprendidos = vivoReal, antes
  REVISA(pedidos and pedidos[1] == MORTAL, "«Aplicar» no le dijo a la barra qué golpe compró")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

K.Aviso = avisoReal
PRUEBA_FIN()
