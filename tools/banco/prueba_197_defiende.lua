-- Prueba de la 1.9.7: la rotación también defiende (punto 4).
--
-- Con dos o tres enemigos encima la rotación seguía mandando a pegar. Ahora, si te pegan a ti (lo dice la amenaza de cada
-- placa), la defensa lista sale primero, con su marca. Se revisa: Furia y Armas con lo que de verdad tienen, «Voy de tanque»,
-- lo que asusta nunca en grupo, no gastar dos juntas, otra clase, y que con la amenaza en secreto no truene ni invente.
PRUEBA_AREA("1.9.7 la rotación defiende")

---------------------------------------------------------------------------
-- El juego simulado: un guerrero de nivel 39 con ira. Lo que pide otra actitud, el juego dice «no se puede».
---------------------------------------------------------------------------
local NOMBRES = {
  [23881] = "Sed de sangre", [78] = "Golpe heroico", [1680] = "Torbellino", [5308] = "Ejecutar", [6552] = "Zurrar", [72] = "Azote de escudo",
  [20230] = "Represalias", [5246] = "Grito intimidador", [1160] = "Grito desmoralizador", [6343] = "Atronar", [871] = "Muro de escudo",
  [20252] = "Interceptar", [2457] = "Actitud de batalla", [71] = "Actitud defensiva", [2458] = "Actitud rabiosa", [12295] = "Maestría táctica",
  [12975] = "Última carga", [5277] = "Evasión", [122] = "Nova de Escarcha", [498] = "Protección divina", [11196] = "Vendado recientemente",
  [116] = "Descarga de Escarcha", [1752] = "Golpe siniestro",
}
local DE_ACTITUD = { [20230] = { [1] = true }, [6343] = { [1] = true, [2] = true }, [871] = { [2] = true }, [72] = { [1] = true, [2] = true },
  [6552] = { [3] = true }, [20252] = { [3] = true }, [1680] = { [3] = true }, [5308] = { [1] = true, [3] = true } }
local COSTO = { [6552] = 10, [20252] = 10, [5246] = 25, [1160] = 10, [6343] = 20, [23881] = 30, [1680] = 25, [78] = 15, [5308] = 15 }
local POR_NOMBRE = {}
for id, n in pairs(NOMBRES) do POR_NOMBRE[n] = id end
local J = { clase = "WARRIOR", forma = 3, ira = 60, sabe = {}, cd = {}, placas = {}, vida = 90, combate = false, grupo = false,
  escudo = false, cast = nil, rango = {}, barra = true }
local function sabe(...) for _, id in ipairs({ ... }) do J.sabe[id] = true end end
sabe(23881, 78, 6552, 20230, 5246, 1160, 6343, 871, 20252, 2457, 71, 2458, 72)

IsPlayerSpell = function(id) return J.sabe[id] == true end
C_SpellBook = C_SpellBook or {}
C_SpellBook.IsSpellKnown = function(id) return J.sabe[id] == true end
C_Spell.GetSpellName = function(id) return NOMBRES[id] or ("Hechizo" .. tostring(id)) end
C_Spell.GetSpellInfo = function(x)
  local id = type(x) == "number" and x or POR_NOMBRE[x]
  return id and { spellID = id, name = NOMBRES[id], iconID = 130000 + id } or nil
end
C_Spell.GetSpellTexture = function(id) return 130000 + (tonumber(id) or 0) end
C_Spell.IsSpellUsable = function(id)
  if not J.sabe[id] or (DE_ACTITUD[id] and not DE_ACTITUD[id][J.forma]) then return false, false end
  if id == 5308 or ((id == 72 or id == 871) and not J.escudo) then return false, false end
  if (COSTO[id] or 0) > J.ira then return false, true end
  return true, false
end
C_Spell.IsSpellInRange = function(id)
  if J.alcance == "nada" then return nil end
  if id == 20252 then return J.lejos == true end
  return not J.lejos
end
C_Spell.GetSpellPowerCost = function(id) return COSTO[id] and { { type = 1, cost = COSTO[id] } } or {} end
local LISTO = { startTime = 0, duration = 0, isEnabled = true, isActive = false, modRate = 1, isOnGCD = false }
C_Spell.GetSpellCooldown = function(id)
  local t = J.cd[id]
  if not t or t <= NOW then return LISTO end
  return { startTime = NOW - 1, duration = t - NOW + 1, isEnabled = true, isActive = true, modRate = 1, isOnGCD = false }
end
C_Spell.GetSpellCooldownDuration = function() return nil end
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetAuraDataBySpellName = function(_, n) return J.aura and J.aura[n] and { name = n, spellId = POR_NOMBRE[n] } or nil end
UnitLevel = function() return 39 end
UnitPowerType = function() return 1, "RAGE" end
UnitPower = function() if J.iraSecreta then return SECRETO(J.ira) end return J.ira end
UnitPowerMax = function() return 100 end
IsInGroup = function() return J.grupo end
IsInRaid = function() return false end
UnitClass = function(u) return J.clase, J.clase, 1 end
UnitExists = function(u) return u == "player" or u == "target" or J.placas[u] ~= nil end
UnitCanAttack = function(_, u) return u == "target" or J.placas[u] ~= nil end
UnitIsDeadOrGhost = function() return false end
UnitIsUnit = function(a, b) return a == b end
UnitHealth = function(u) if J.vidaSecreta then return SECRETO(J.vida) end return u == "player" and J.vida or 90 end
UnitHealthMax = function(u) if J.vidaSecreta then return SECRETO(100) end return 100 end
UnitCastingInfo = function(u)
  if u ~= "target" or not J.cast then return nil end
  if J.castSecreto then return SECRETO("X"), "", 136197, SECRETO(1), SECRETO(2), SECRETO(false), "c", SECRETO(false), SECRETO(686) end
  return "Descarga de sombras", "", 136197, NOW * 1000, J.cast * 1000, false, "c", J.inmune == true, 686
end
UnitChannelInfo = function() return nil end
UnitThreatSituation = function(_, u)
  local s = J.placas[u]
  if s == nil then return nil end
  if J.amenazaSecreta then return SECRETO(s) end
  return s
end
InCombatLockdown = function() return J.combate end
UnitAffectingCombat = function(u) if u == "player" then return J.combate end return J.placas[u] ~= nil end
C_NamePlate = C_NamePlate or {}
C_NamePlate.GetNamePlates = function()
  local t = {}
  for u in pairs(J.placas) do t[#t + 1] = { namePlateUnitToken = u } end
  return t
end
C_ActionBar = C_ActionBar or {}
C_ActionBar.GetBonusBarOffset = function() if not J.barra then return nil end return J.forma end
GetShapeshiftFormID = function() return J.barra and ({ 17, 18, 19 })[J.forma] or nil end
local iid0 = GetInventoryItemID
GetInventoryItemID = function(u, s) if s == 17 then return J.escudo and 1169 or nil end return iid0 and iid0(u, s) end
local instant0 = C_Item and C_Item.GetItemInfoInstant
C_Item = C_Item or {}
C_Item.GetItemInfoInstant = function(id, ...)
  if id == 1169 then return 1169, "Armadura", "Escudo", "INVTYPE_SHIELD", 1, 4, 6 end
  if instant0 then return instant0(id, ...) end
end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Cb = NS_OF("Alfa_Combate")
local R, P = Cb.Rotacion, Cb.Prioridad
Cb.TextoPuede = function() return true end -- (la línea sale pocas veces: aquí se lee siempre)
FIRE_EVENT("SPELLS_CHANGED")
RUN_TIMERS(3)

local function texto(fs) return fs and (rawget(fs, "_text") or (fs.GetText and fs:GetText())) or nil end
local function pelear(si)
  if si == J.combate then return end
  J.combate = si
  FIRE_EVENT(si and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
end
local function encima(n, de)
  J.placas = {}
  for i = 1, n do J.placas["nameplate" .. i] = de or 3 end
end
-- Pasa medio segundo y pico de pelea y dice qué se ve: { id grande, id de al lado, placa, línea }
local function ve(seg)
  NOW = NOW + (seg or 0.6)
  FIRE_EVENT("SPELL_UPDATE_COOLDOWN")
  R.Actualizar()
  local f = AlfaCombateRotacion
  if not f or not f:IsShown() then return {} end
  local s = f.Siguientes[1]
  local tex = f.Principal:IsShown() and f.Principal.Icono:GetTexture()
  return { id = type(tex) == "number" and tex - 130000 or nil, lado = s:IsShown() and s.alfaId or nil, placa = f.Varios:IsShown() and texto(f.Varios.Texto) or nil,
    linea = f.Porque:IsShown() and texto(f.Porque.Texto) or f.Nombre:IsShown() and texto(f.Nombre.Texto) or nil }
end
-- Una pelea nueva desde cero.
local function pelea(o)
  pelear(false)
  J.forma, J.ira, J.cd, J.placas, J.grupo, J.escudo, J.cast, J.lejos, J.vida = 3, 60, {}, {}, false, false, nil, false, 90
  J.amenazaSecreta, J.iraSecreta, J.castSecreto, J.vidaSecreta, J.inmune, J.barra, J.alcance = nil, nil, nil, nil, nil, true, nil
  for k, v in pairs(o or {}) do J[k] = v end
  NOW = NOW + 60
  P.Olvidar()
  pelear(true)
  R.Ver()
  NOW = NOW + 5
end
local function lanza(id) FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "c", id) end

PASO("con uno encima, a pegar", function()
  pelea()
  encima(1)
  local v = ve()
  REVISA(v.id == 23881, "con uno encima la rotación no manda pegar: " .. tostring(v.id))
  REVISA(v.placa == nil, "con uno encima sale la marca «" .. tostring(v.placa) .. "»")
end)

PASO("Furia con dos encima: el grito que los hace pegar menos, marcado como defensa; y luego a pegar", function()
  pelea()
  encima(2)
  local v = ve()
  REVISA(v.id == 1160, "con dos encima no sale Grito desmoralizador: " .. tostring(v.id))
  REVISA(v.placa == "Defensa", "la defensa no se distingue: la marca dice " .. tostring(v.placa))
  REVISA(v.linea and v.linea:find("te pegan 2 a la vez", 1, true), "la línea no dice cuántos te pegan: " .. tostring(v.linea))
  REVISA(v.lado == 23881, "al lado no sigue tu golpe: " .. tostring(v.lado))
  lanza(1160)
  v = ve()
  REVISA(v.id == 23881, "después del grito no vuelve a tu daño: " .. tostring(v.id))
  REVISA(v.placa ~= "Defensa", "la marca de defensa se quedó puesta")
end)

PASO("Furia con tres encima, a solas: Grito intimidador; en grupo, nunca lo que asusta", function()
  pelea()
  encima(3)
  J.cd[20230], J.cd[871] = NOW + 600, NOW + 600
  local v = ve()
  REVISA(v.id == 5246, "a solas con tres encima no sale Grito intimidador: " .. tostring(v.id))
  pelea({ grupo = true })
  encima(3)
  for _ = 1, 6 do
    v = ve(1)
    REVISA(v.id ~= 5246 and v.lado ~= 5246, "en grupo sugirió asustar a los enemigos (traen a otros)")
  end
end)

PASO("Armas en batalla con tres encima: Represalias; en recarga no estorba ni sale en gris", function()
  pelea({ forma = 1 })
  encima(3)
  local v = ve()
  REVISA(v.id == 20230, "en batalla con tres encima no sale Represalias: " .. tostring(v.id))
  lanza(20230)
  J.cd[20230] = NOW + 900
  v = ve()
  REVISA(v.id ~= 20230 and v.id ~= 5246, "recién usada Represalias, sugiere otra defensa grande o la misma: " .. tostring(v.id))
  J.cd[1160], J.cd[6343] = NOW + 60, NOW + 60
  v = ve()
  REVISA(v.id == 23881 and v.placa ~= "Defensa", "sin defensa lista no manda pegar: " .. tostring(v.id))
end)

PASO("Protección con tres encima y sin grupo: Muro de escudo con escudo puesto", function()
  pelea({ forma = 2, escudo = true })
  encima(3)
  local v = ve()
  REVISA(v.id == 871, "en defensiva con escudo no sale Muro de escudo: " .. tostring(v.id))
end)

PASO("«Voy de tanque» en grupo: solo lo que baja el golpe de todos, no las grandes", function()
  local Mz = rawget(_G, "AlfaMazmorras")
  REVISA(type(Mz) == "table", "no está AlfaMazmorras")
  CON(Mz, { Papel = function() return "tanque" end }, function()
    pelea({ forma = 1, grupo = true })
    encima(4)
    local v = ve()
    REVISA(v.id == 1160, "de tanque con cuatro no sale Grito desmoralizador: " .. tostring(v.id))
    lanza(1160)
    for _ = 1, 4 do
      v = ve(1)
      REVISA(v.id ~= 20230 and v.id ~= 5246 and v.id ~= 871, "de tanque sugiere " .. tostring(v.id))
    end
  end)
end)

PASO("los que pelean con otro no cuentan; con la amenaza en secreto no se inventa nada", function()
  pelea({ grupo = true })
  encima(3, 0)
  local v = ve()
  REVISA(v.placa ~= "Defensa", "tres enemigos que van por otro contaron como encima: " .. tostring(v.id))
  pelea({ amenazaSecreta = true })
  encima(3)
  v = ve()
  REVISA(v.id ~= nil and v.placa ~= "Defensa", "con la amenaza en secreto sale una defensa: " .. tostring(v.id))
  REVISA(P.Encima() == nil, "con la amenaza en secreto dice cuántos te pegan: " .. tostring(P.Encima()))
end)

PASO("otra clase: el pícaro con dos encima, Evasión; el mago, Nova de Escarcha", function()
  sabe(5277, 1752, 122, 116)
  J.clase = "ROGUE"
  FIRE_EVENT("SPELLS_CHANGED")
  RUN_TIMERS(2)
  pelea()
  encima(2)
  local v = ve()
  REVISA(v.id == 5277 and v.placa == "Defensa", "el pícaro con dos encima: " .. tostring(v.id))
  J.clase = "MAGE"
  FIRE_EVENT("SPELLS_CHANGED")
  RUN_TIMERS(2)
  pelea()
  encima(2)
  v = ve()
  REVISA(v.id == 122 and v.placa == "Defensa", "el mago con dos encima: " .. tostring(v.id))
  J.clase = "WARRIOR"
  FIRE_EVENT("SPELLS_CHANGED")
  RUN_TIMERS(2)
end)

PASO("salió y la usaste: queda anotado para /alfa confirmar", function()
  local a = N.DatosPersonaje("combate").a197
  REVISA(type(a) == "table" and (a.sale.defensa or 0) > 0 and (a.usa.defensa or 0) > 0, "no quedó anotado que la defensa salió y se usó")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() pelear(false) TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
