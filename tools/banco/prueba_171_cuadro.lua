-- Prueba de la 1.7.1 (U2, equipo «ruido»): el cuadro de un objeto y de una criatura, como mucho 2 líneas de Alfa.
--
--   Toxic: «hay demasiados mensajes». Con el ratón sobre un paño, una mena o un lobo de la manada, Alfa
--   metía hasta siete líneas en el cuadro del juego (el consejo, cuántos tienes, de dónde sale, el candado,
--   quién es...). Ahora un solo lugar decide (motor/Alfa/Base/Ganchos.lua): de fábrica, las dos más útiles
--   y una pista tenue «Mayús: más» en la misma línea si quedó algo escondido; con Mayús, todas, y al
--   presionarla o soltarla el cuadro se rehace (nunca en combate).
--   1. Cada caso típico (mena, tela, arma verde, objeto de misión, jabalí, jefe, jugador de la manada):
--      sin Mayús, 2 líneas como mucho, la más útil primero; con Mayús, todas las de antes.
--   2. La pista sale solo si se escondió algo; con Mayús no sale.
--   3. Mayús con el cuadro abierto lo rehace; soltarla lo regresa; en combate no se toca.
--   4. El ajuste «Ver siempre todas las líneas de Alfa» las deja todas sin Mayús.
--   5. Una parte que escribe directo en el cuadro no pasa el tope.
PRUEBA_AREA("1.7.1 el cuadro, dos líneas")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = AlfaBase
local AD = AlfaDatos
local format = string.format
if N.Entrando then N.Entrando = function() return false end end
AD.Cargar() AD.CargarObjetos() AD.CargarBotin()
TIEMPO(2)
local Bo, Co, En, Cm, Ma = NS_OF("Alfa_Bolsas"), NS_OF("Alfa_Comercio"), NS_OF("Alfa_Enciclopedia"), NS_OF("Alfa_Comodidades"), NS_OF("Alfa_Manada")
TooltipUtil = false -- (el enlace sale de GetItem, como en el cliente sin TooltipUtil)

---------------------------------------------------------------------------
-- El cuadro del juego, con líneas de verdad.
---------------------------------------------------------------------------
local tip = GameTooltip
local filas, refrescos, directas, rearmar = {}, 0, 0, nil
local function limpio(t) return (tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")) end
tip.AddLine = function(self, t) filas[#filas + 1] = { limpio(t) } end
tip.AddDoubleLine = function(self, a, b) filas[#filas + 1] = { limpio(a), limpio(b) } end
tip.NumLines = function() return #filas end
tip.ClearLines = function(self) filas = {} FIRE(self, "OnTooltipCleared") end
tip.RefreshData = function(self) refrescos = refrescos + 1 if rearmar then rearmar() end end
local unidad, enlace = "mouseover", nil
tip.GetItem = function() return enlace and enlace:match("%[(.-)%]") or nil, enlace end
tip.GetUnit = function() return "Alguien", unidad end
local mayus, combate = false, false
IsShiftKeyDown = function() return mayus end
InCombatLockdown = function() return combate end

local JUEGO = 3 -- las líneas que pone el juego
local function soloAlfa()
  local l = {}
  for i = JUEGO + 1, #filas do l[#l + 1] = filas[i][2] and (filas[i][1] .. " | " .. filas[i][2]) or filas[i][1] end
  return l
end
local function arma(fn)
  rearmar = function()
    tip:ClearLines()
    for k = 1, JUEGO do filas[#filas + 1] = { "juego " .. k } end
    fn()
  end
  rearmar()
end
local function sobreObjeto(id, nombre)
  enlace = format("|cffffffff|Hitem:%d::::::::35:::::::|h[%s]|h|r", id, nombre)
  tip:SetOwner(UIParent, "ANCHOR_NONE")
  tip:Show()
  arma(function() B.AlGloboObjeto(tip, { id = id }) end)
  return soloAlfa()
end
local guid = ""
local function sobreUnidad()
  tip:SetOwner(UIParent, "ANCHOR_NONE")
  tip:Show()
  arma(function() B.AlGloboUnidad(tip, { guid = nil }) end)
  return soloAlfa()
end

---------------------------------------------------------------------------
-- Las condiciones de cada caso (lo que en el juego ya es así).
---------------------------------------------------------------------------
local INFO = {
  [2770] = { "Mena de cobre", 1, 7, 7, 5, 20 }, [2589] = { "Paño de lino", 1, 7, 5, 13, 20 },
  [7230] = { "Martillo poderoso de Smite", 2, 2, 4, 2500, 1 }, [772] = { "Vela grande", 1, 12, 0, 0, 20 },
}
local GI0 = C_Item.GetItemInfo
local function info(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)"))
  local i = id and INFO[id]
  if not i then return GI0(x) end
  -- nombre, enlace, calidad, nivel, requerido, tipo, subtipo, pila, ranura, icono, venta, clase, subclase, ligado
  return i[1], format("|cffffffff|Hitem:%d::::::::|h[%s]|h|r", id, i[1]), i[2], 20, 15, "x", "x", i[6], i[3] == 2 and "INVTYPE_2HWEAPON" or "", 134400, i[5], i[3], i[4], 0
end
C_Item.GetItemInfo, GetItemInfo = info, info
local CN0, CC0 = C_Item.GetItemNameByID, C_Item.IsItemDataCachedByID
C_Item.IsItemDataCachedByID = function() return true end
C_Item.GetItemNameByID = function(id) return INFO[id] and INFO[id][1] or ("Objeto " .. tostring(id)) end
Co.Reino()
Co.Anotar(2770, 60, 40, 2) Co.Anotar(2589, 45, 60, 3) Co.Anotar(7230, 9000, 2, 1)
Bo.Datos.LineaCuadro = function(id) return "Tienes 12 (Toxic: 10 en bolsas y 2 en banco)" end
local comparar, mejora = Bo.Comparar.Linea, Cm.Mejoras.Linea
local quests = { [772] = { { titulo = "Velas para Elwynn", tipo = "juntar", texto = "Vela grande", lleva = 3, pide = 8, q = 60 } } }
Cm.MisionesDatos.DeObjeto = function(item) return quests[item] end
local bichos = { [113] = { { titulo = "Jabalíes de más", tipo = "matar", texto = "Jabalí colmillo de piedra", lleva = 4, pide = 10, id = 113, q = 86 } } }
Cm.MisionesDatos.DePnj = function(npc) return bichos[npc] end
Cm.MisionesDatos.DeNombre = function() return nil end

local jugador = false
local U0 = { UnitGUID = UnitGUID, UnitIsPlayer = UnitIsPlayer, UnitExists = UnitExists, UnitIsUnit = UnitIsUnit, UnitName = UnitName, GetGuildInfo = GetGuildInfo, UnitClass = UnitClass }
local mio = function(u) return u == "mouseover" or u == "mouseovertarget" end
UnitGUID = function(u) if u == "mouseover" then return guid end return U0.UnitGUID(u) end
UnitIsPlayer = function(u) if mio(u) then return jugador end return U0.UnitIsPlayer(u) end
UnitExists = function(u) if mio(u) then return u == "mouseover" or jugador or guid:find("-639-", 1, true) ~= nil end return U0.UnitExists(u) end
UnitIsUnit = function(a, b) if a == "mouseovertarget" and b == "player" then return true end if mio(a) then return false end return U0.UnitIsUnit(a, b) end
UnitName = function(u) if u == "mouseover" then return jugador and "Lobita" or "Jabalí colmillo de piedra" end if u == "mouseovertarget" then return "Toxic" end return U0.UnitName(u) end
UnitClass = function(u) if mio(u) then return "Guerrera", "WARRIOR", 1 end return U0.UnitClass(u) end
GetGuildInfo = function(u) if u == "player" or jugador then return "La Jauría", "Lobo", 2 end return nil end
C_FriendList = { IsFriend = function() return jugador end, GetFriendInfo = function() return { notes = "tanque" } end }
Ma.Insignias.DeUnidad = function(u) return jugador and "jauria" or nil end
Ma.Guaridas.DeLobo = function() return jugador and { capa = 3, at = 0 } or nil end
En.GloboOrigen.Montura = function() return jugador and { nombre = "Lobo gris veloz", id = 1, hechizo = 1 } or nil end
local secreto = N.Cliente.NombreCompleto
N.Cliente.NombreCompleto = function(u) if u == "mouseover" then return "Lobita-Reino" end return secreto(u) end

local CASOS = {
  { "una mena", function() return sobreObjeto(2770, "Mena de cobre") end, primera = "Súbelo" },
  { "una tela", function() return sobreObjeto(2589, "Paño de lino") end },
  { "un arma verde", function() return sobreObjeto(7230, "Martillo poderoso de Smite") end,
    antes = function()
      Bo.Comparar.Linea = function() return "Mejor que lo que llevas: +4 Fuerza \194\183 +3 Aguante" end
      Cm.Mejoras.Linea = function() return "Mejora", "+12 %", 0, 1, 0 end
    end, despues = function() Bo.Comparar.Linea, Cm.Mejoras.Linea = comparar, mejora end },
  { "un objeto de misión", function() return sobreObjeto(772, "Vela grande") end, primera = "Velas para Elwynn", segunda = "Lo suelta" },
  { "un jabalí", function() guid = "Creature-0-1-0-0-113-0000000001" return sobreUnidad() end, primera = "Jabalíes de más" },
  { "un jefe de mazmorra", function() guid = "Creature-0-1-36-0-639-0000000001" return sobreUnidad() end },
  { "un jugador de la manada", function() guid = "Player-1-00000001" jugador = true return sobreUnidad() end,
    despues = function() jugador = false end },
}

local KPI = {}
PASO("cada caso típico: 2 líneas como mucho, la más útil primero, y todas con Mayús", function()
  for _, c in ipairs(CASOS) do
    if c.antes then c.antes() end
    mayus = false
    local cortas = c[2]()
    mayus = true
    local todas = c[2]()
    mayus = false
    if c.despues then c.despues() end
    -- Sin tope y sin Mayús (el ajuste): lo que Alfa diría siempre. Lo que falte en las cortas, se escondió.
    if c.antes then c.antes() end
    N.PonerAjuste("comodidades.cuadroTodo", true)
    local sinTope = c[2]()
    N.PonerAjuste("comodidades.cuadroTodo", false)
    if c.despues then c.despues() end
    local pista = 0
    for _, t in ipairs(cortas) do if t:find("Mayús: más", 1, true) then pista = pista + 1 end end
    KPI[#KPI + 1] = format("%s %d/%d", c[1], #cortas, #todas)
    print(format("KPI U2: %s: %d líneas de Alfa sin Mayús (sin tope serían %d), %d con Mayús", c[1], #cortas, #sinTope, #todas))
    for _, t in ipairs(cortas) do print("      " .. t) end
    REVISA(#todas >= 1, c[1] .. ": Alfa no dijo nada (la prueba no prueba nada)")
    REVISA(#cortas <= 2, format("%s: %d líneas de Alfa en el cuadro (deben ser 2 como mucho)", c[1], #cortas))
    REVISA(#todas >= #sinTope, format("%s: con Mayús salen %d líneas y faltan %d", c[1], #todas, #sinTope - #todas))
    if c.primera then REVISA(cortas[1] and cortas[1]:find(c.primera, 1, true), c[1] .. ": la primera línea no es la más útil: " .. tostring(cortas[1])) end
    if c.segunda then REVISA(cortas[2] and cortas[2]:find(c.segunda, 1, true), c[1] .. ": la segunda línea no es la que toca: " .. tostring(cortas[2])) end
    if #sinTope > #cortas then
      REVISA(pista == 1, c[1] .. ": se escondió algo y no lo dice (Mayús: más)")
    else
      REVISA(pista == 0, c[1] .. ": dice «Mayús: más» sin esconder nada")
    end
    for _, t in ipairs(todas) do REVISA(not t:find("Mayús: más", 1, true), c[1] .. ": con Mayús sigue diciendo «Mayús: más»") end
    for _, t in ipairs(cortas) do
      -- (la de Comercio se dice de otro modo con Mayús: sus dos líneas con todo el detalle)
      local sinPista = t:find("^Alfa  ") and "" or t:gsub("%s*|?%s*Mayús: más", "")
      local esta = false
      for _, x in ipairs(todas) do if x:find(sinPista, 1, true) or sinPista:find(x, 1, true) then esta = true end end
      REVISA(esta, c[1] .. ": sin Mayús dice algo que con Mayús no está: " .. t)
    end
  end
  print("KPI U2 (sin Mayús/con Mayús): " .. table.concat(KPI, ", "))
end)

PASO("Mayús con el cuadro abierto lo rehace; soltarla lo regresa; en combate no se toca", function()
  mayus = false
  local cortas = sobreObjeto(2589, "Paño de lino")
  refrescos = 0
  mayus = true
  FIRE_EVENT("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
  local todas = soloAlfa()
  REVISA(refrescos == 1, "al presionar Mayús el cuadro se rehizo " .. refrescos .. " veces (debe ser una)")
  REVISA(#todas > #cortas, format("con Mayús salen %d líneas y sin ella %d: no se ve lo escondido", #todas, #cortas))
  refrescos = 0
  mayus = false
  FIRE_EVENT("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
  REVISA(refrescos == 1 and #soloAlfa() <= 2, format("al soltar Mayús el cuadro se rehizo %d veces y quedó con %d líneas de Alfa", refrescos, #soloAlfa()))
  -- En combate, ni un repintado.
  combate, refrescos, mayus = true, 0, true
  FIRE_EVENT("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
  REVISA(refrescos == 0, "en combate Alfa rehizo el cuadro " .. refrescos .. " veces")
  combate, mayus = false, false
  tip:Hide()
end)

PASO("el ajuste «Ver siempre todas las líneas de Alfa»", function()
  local con = {}
  mayus = true
  for _, t in ipairs(sobreObjeto(2589, "Paño de lino")) do con[#con + 1] = t end
  mayus = false
  N.PonerAjuste("comodidades.cuadroTodo", true)
  local siempre = sobreObjeto(2589, "Paño de lino")
  N.PonerAjuste("comodidades.cuadroTodo", false)
  REVISA(#siempre > 2 and not table.concat(siempre, "|"):find("Mayús: más", 1, true), format("con el ajuste salen %d líneas (con Mayús, %d)", #siempre, #con))
  REVISA(#sobreObjeto(2589, "Paño de lino") <= 2, "sin el ajuste no volvió a dos líneas")
end)

PASO("lo que pediste con su ajuste («Ver el ID siempre») no se esconde entre las demás", function()
  mayus = false
  N.PonerAjuste("comodidades.cuadroIDSiempre", true)
  local l = sobreObjeto(2589, "Paño de lino")
  N.PonerAjuste("comodidades.cuadroIDSiempre", false)
  REVISA(#l == 3 and l[3]:find("2589", 1, true), format("con «Ver el ID siempre» salen %d líneas y la última es %s", #l, tostring(l[#l])))
end)

PASO("quien escribe directo en el cuadro tampoco pasa el tope", function()
  N.LineasObjeto("prueba171", function(g) g:AddLine("Alfa directa 1") end)
  N.LineasObjeto("prueba171b", function(g) g:AddLine("Alfa directa 2") end)
  local l = sobreObjeto(2589, "Paño de lino")
  N.LineasObjeto("prueba171", nil) N.LineasObjeto("prueba171b", nil)
  REVISA(#l <= 2, "con dos líneas puestas a mano salen " .. #l)
  -- Y un error en una parte no le quita las suyas a las demás.
  N.LineasObjeto("prueba171c", function(g) N.AgregarLinea(g, "una línea") error("error a propósito en el cuadro") end)
  local errores = 0
  local viejo = geterrorhandler and geterrorhandler()
  if seterrorhandler then seterrorhandler(function() errores = errores + 1 end) end
  local ok, l2 = pcall(sobreObjeto, 2589, "Paño de lino")
  if seterrorhandler then seterrorhandler(viejo) end
  N.LineasObjeto("prueba171c", nil)
  REVISA(ok and #l2 >= 1 and #l2 <= 2, "con un error en una parte, el cuadro quedó mal: " .. tostring(ok and #l2 or l2))
end)

PASO("nada de Alfa escribe en el cuadro por su cuenta", function()
  -- (todas las partes pasan por la base: si una escribe directo, no se puede ordenar ni esconder)
  local sueltas = {}
  local add, doble = tip.AddLine, tip.AddDoubleLine
  tip.AddLine = function(self, ...)
    if B.JuntandoGlobo and B.JuntandoGlobo() then
      local info = debug.getinfo(2, "S")
      sueltas[#sueltas + 1] = info and info.source or "?"
    end
    return add(self, ...)
  end
  tip.AddDoubleLine = function(self, ...)
    if B.JuntandoGlobo and B.JuntandoGlobo() then
      local info = debug.getinfo(2, "S")
      sueltas[#sueltas + 1] = info and info.source or "?"
    end
    return doble(self, ...)
  end
  mayus = true
  for _, c in ipairs(CASOS) do
    if c.antes then c.antes() end
    c[2]()
    if c.despues then c.despues() end
  end
  mayus = false
  tip.AddLine, tip.AddDoubleLine = add, doble
  REVISA(B.JuntandoGlobo ~= nil, "la base no junta las líneas de los globos (B.JuntandoGlobo)")
  REVISA(#sueltas == 0, "escriben directo en el cuadro: " .. table.concat(sueltas, ", "))
end)

PASO("el ratón sigue siendo del jugador", function()
  C_Item.GetItemInfo, GetItemInfo = GI0, GI0
  C_Item.GetItemNameByID, C_Item.IsItemDataCachedByID = CN0, CC0
  for k, v in pairs(U0) do _G[k] = v end
  tip:Hide()
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
