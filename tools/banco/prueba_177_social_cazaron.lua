-- Prueba de la 1.7.7 (mejora 14): «Cazaron juntos» al pasar el ratón (src/Alfa_Manada/Companeros.lua).
--
-- Alfa ya recordaba con quién cazaste (/alfa companeros), pero solo lo decía al invitarte. Ahora, al pasar el
-- ratón sobre esa persona en el mundo, una línea en su cuadro: «Cazaron juntos hace 3 días (2 veces)», con tus
-- estrellas y tu nota.
--   1. alguien con quien cazaste: la línea, con cuándo, cuántas veces, estrellas y nota
--   2. alguien que no conoces: nada
--   3. tu grupo de ahora, tus amigos y tu hermandad: nada (ya los conoces)
--   4. en pelea, dentro de una instancia o con el nombre secreto: nada
--   5. con el ajuste apagado: nada
PRUEBA_AREA("1.7.7 social cazaron")
PRUEBA_ENTRAR()
local N, B = AlfaNucleo, AlfaBase
local MN = NS_OF("Alfa_Manada")
local Cp = MN.Companeros

-- Ana: cazaron juntos hace 3 días, dos veces; le pusiste 4 estrellas y una nota.
local d = N.Datos("manada")
d.companeros = d.companeros or {}
d.companeros[MN.U.Clave("Ana")] = { nombre = "Ana", clase = "ROGUE", nivel = 20, zona = "Bosque del Ocaso", t = time() - 3 * 86400 - 60, veces = 2, estrellas = 4, nota = "buen tanque" }

-- El cuadro del juego, con sus renglones a la vista.
local tip, filas = GameTooltip, {}
tip.GetName = function() return "GameTooltip" end
tip.AddLine = function(_, t) filas[#filas + 1] = t == nil and "" or tostring(t) end
tip.AddDoubleLine = function(_, a) filas[#filas + 1] = tostring(a) end
tip.NumLines = function() return #filas end
tip.ClearLines = function(self) filas = {} FIRE(self, "OnTooltipCleared") end
for i = 1, 30 do _G["GameTooltipTextLeft" .. i] = { GetText = function() return filas[i] end } end
TooltipUtil = false
local quien, secreta = "Ana", false
tip.GetUnit = function() return quien, "mouseover" end
local esAmigo, deHermandad, enMiGrupo, pelea, adentro = false, false, false, false, false
local un, ug, uip, uiu = UnitName, UnitGUID, UnitIsPlayer, UnitIsUnit
UnitName = function(u) if u == "mouseover" then return secreta and SECRETO(quien) or quien end return un(u) end
UnitGUID = function(u) if u == "mouseover" then return "Player-1-0000" .. #quien end return ug(u) end
UnitIsPlayer = function(u) if u == "mouseover" then return true end return uip and uip(u) end
UnitIsUnit = function(a, b) if a == "mouseover" or b == "mouseover" then return false end return uiu and uiu(a, b) end
UnitInParty = function(u) return u == "mouseover" and enMiGrupo end
UnitInRaid = function() return nil end
C_FriendList = C_FriendList or {}
C_FriendList.IsFriend = function() return esAmigo end
IsGuildMember = function() return deHermandad end
local pelea0 = InCombatLockdown
InCombatLockdown = function() return pelea or pelea0() end
IsInInstance = function() if adentro then return true, "party" end return false, "none" end

local function cuadro()
  tip:SetOwner(UIParent, "ANCHOR_NONE") tip:Show()
  tip:ClearLines()
  tip:AddLine(quien)
  B.AlGloboUnidad(tip, {})
  TIEMPO(0.1)
  local t = table.concat(filas, " || ")
  tip:Hide()
  return t
end

PASO("1. alguien con quien cazaste: la línea", function()
  local t = cuadro()
  REVISA(t:find("Cazaron juntos hace 3 días", 1, true), "su cuadro no dice que cazaron juntos: " .. t)
  REVISA(t:find("(2 veces)", 1, true), "no dice cuántas veces: " .. t)
  REVISA(t:find("buen tanque", 1, true), "no trae tu nota: " .. t)
  REVISA(t:find("icon-rare", 1, true), "no trae tus estrellas: " .. t)
  local n = 0
  for s in t:gmatch("Cazaron juntos") do n = n + 1 end
  REVISA(n == 1, "salió " .. n .. " veces")
end)

PASO("2. alguien que no conoces: nada", function()
  quien = "Leo"
  REVISA(not cuadro():find("Cazaron juntos", 1, true), "dice que cazaron juntos con alguien que no conoces")
  quien = "Ana"
end)

PASO("3. tu grupo, tus amigos y tu hermandad: nada", function()
  for _, caso in ipairs({ { "grupo", function(v) enMiGrupo = v end }, { "amigo", function(v) esAmigo = v end }, { "hermandad", function(v) deHermandad = v end } }) do
    caso[2](true)
    REVISA(not cuadro():find("Cazaron juntos", 1, true), "sale con alguien de tu " .. caso[1])
    caso[2](false)
  end
end)

PASO("4. en pelea, en una instancia o con el nombre secreto: nada", function()
  pelea = true
  REVISA(not cuadro():find("Cazaron juntos", 1, true), "sale en plena pelea")
  pelea = false
  adentro = true
  REVISA(not cuadro():find("Cazaron juntos", 1, true), "sale dentro de una instancia")
  adentro = false
  secreta = true
  REVISA(not cuadro():find("Cazaron juntos", 1, true), "leyó un nombre secreto")
  secreta = false
end)

PASO("5. con el ajuste apagado: nada", function()
  N.PonerAjuste("manada.companeros", false)
  REVISA(not cuadro():find("Cazaron juntos", 1, true), "sale con «Con quién cazaste» apagado")
  N.PonerAjuste("manada.companeros", true)
  REVISA(cuadro():find("Cazaron juntos", 1, true), "al prenderlo otra vez ya no sale")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
