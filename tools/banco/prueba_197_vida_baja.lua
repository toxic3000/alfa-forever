-- Prueba de la 1.9.7: con la vida baja, con qué salvarte (punto 6).
--
-- Con la vida en rojo había que acordarse de la poción. Ahora sale junto al ícono de la rotación lo mejor que tienes listo:
-- en pelea poción, piedra de salud o una defensa; fuera, la venda. Se revisa con la vida legible y con la vida en secreto
-- (ahí el color lo pone el juego: arriba del límite, negro, que sumado no se ve), sin sonido y sin tomar el ratón.
PRUEBA_AREA("1.9.7 vida baja")
local BOLSA = { [929] = true, [3530] = true }
local CDO, OBJ_SECRETO = {}, false
C_Container = C_Container or {}
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerItemInfo = function(b, s)
  if b ~= 0 then return nil end
  local i = 0
  for _, id in ipairs({ 929, 3530, 5512 }) do
    if BOLSA[id] then i = i + 1 if i == s then return { itemID = id, stackCount = 3, hyperlink = "|Hitem:" .. id .. "|h[x]|h", iconFileID = 1000 + id } end end
  end
end
C_Container.GetItemCooldown = function(id)
  if OBJ_SECRETO then return SECRETO(0), SECRETO(0), SECRETO(1) end
  if CDO[id] then return NOW - 1, 60, 1 end
  return 0, 0, 1
end
C_Item = C_Item or {}
C_Item.GetItemIconByID = function(id) return 1000 + id end
C_Item.GetItemCooldown = nil
-- La curva del juego: con la vida de verdad da el color de su escalón, en secreto.
Enum = Enum or {}
Enum.LuaCurveType = Enum.LuaCurveType or { Step = 1 }
C_CurveUtil = { CreateColorCurve = function()
  local c = { p = {} }
  function c:SetType() end
  function c:AddPoint(x, col) self.p[#self.p + 1] = { x, col } end
  return c
end }

---------------------------------------------------------------------------
-- El juego simulado: un guerrero de nivel 39 con ira. Lo que pide otra actitud, el juego dice «no se puede».
---------------------------------------------------------------------------
local NOMBRES = {
  [23881] = "Sed de sangre", [78] = "Golpe heroico", [1680] = "Torbellino", [5308] = "Ejecutar", [6552] = "Zurrar", [72] = "Azote de escudo",
  [20230] = "Represalias", [5246] = "Grito intimidador", [1160] = "Grito desmoralizador", [6343] = "Atronar", [871] = "Muro de escudo",
  [20252] = "Interceptar", [2457] = "Actitud de batalla", [71] = "Actitud defensiva", [2458] = "Actitud rabiosa", [12295] = "Maestría táctica",
  [12975] = "Última carga", [5277] = "Evasión", [122] = "Nova de Escarcha", [498] = "Protección divina", [11196] = "Vendado recientemente",
  [116] = "Descarga de Escarcha", [1752] = "Golpe siniestro",
  [17] = "Palabra de poder: escudo", [6788] = "Alma debilitada", [8122] = "Alarido psíquico", [633] = "Imposición de manos",
  [642] = "Escudo divino", [25771] = "Contención",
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

UnitHealthPercent = function(_, _, curva)
  local v = J.vida / 100
  if not curva then return SECRETO(v) end
  local col = curva.p[1][2]
  for _, p in ipairs(curva.p) do if v >= p[1] then col = p[2] end end
  return CreateColor(SECRETO(col.r), SECRETO(col.g), SECRETO(col.b), 1)
end
local function bolsas(...)
  for k in pairs(BOLSA) do BOLSA[k] = nil end
  for _, id in ipairs({ ... }) do BOLSA[id] = true end
  FIRE_EVENT("BAG_UPDATE")
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  NOW = NOW + 2
end
-- Qué enseña el cuadro: id del ícono, si es el de luz sumada, y si de verdad se ve.
local function cuadro()
  ve(1.2)
  local Vb = Cb.VidaBaja
  local c = Vb and Vb.Marco()
  if not c then return nil end
  if c.Lleno:IsShown() then return rawget(c.Lleno.Icono, "_tex") or c.Lleno.Icono:GetTexture(), false, true end
  if c.Suma:IsShown() then
    local r = c.Suma.Icono._vc and c.Suma.Icono._vc[1]
    if issecretvalue(r) then r = SECRETO_VALOR(r) end
    return rawget(c.Suma.Icono, "_tex") or c.Suma.Icono:GetTexture(), true, (r or 0) > 0
  end
  return nil
end
local suena = 0
do local s0 = N.Sonido N.Sonido = function(...) suena = suena + 1 return s0(...) end end
local MURO = 130000 + 871

PASO("en pelea bajo el 35 %: la poción, y arriba nada; sin sonido", function()
  bolsas(929, 3530)
  pelea({ vida = 80 }) encima(1)
  REVISA(cuadro() == nil, "con la vida bien ya sale con qué curarte")
  local s = suena
  J.vida = 30
  REVISA(cuadro() == 1929, "con 30 % de vida no sale la poción: " .. tostring(cuadro()))
  REVISA(suena == s, "sonó algo al bajar la vida")
  J.vida = 60
  REVISA(cuadro() == nil, "ya curado, sigue saliendo")
end)

PASO("poción en recarga: la piedra; sin nada, una defensa tuya; sin nada listo, nada", function()
  bolsas(929, 3530, 5512)
  pelea({ vida = 20, forma = 2, escudo = true }) encima(1)
  CDO[929] = true
  REVISA(cuadro() == 6512, "con la poción en recarga no sale la piedra de salud: " .. tostring(cuadro()))
  CDO[5512] = true
  REVISA(cuadro() == MURO, "sin objetos listos no sale Muro de escudo: " .. tostring(cuadro()))
  J.cd[871], J.cd[5246], J.cd[20230] = NOW + 500, NOW + 500, NOW + 500
  REVISA(cuadro() == nil, "sin nada listo enseña " .. tostring(cuadro()))
  CDO[929], CDO[5512] = nil, nil
end)

PASO("lo que un efecto tuyo impide repetir no sale: Alma debilitada, Contención", function()
  bolsas()
  local Vb = Cb.VidaBaja
  local function da() local o = Vb.Opcion(true) return o and o.hechizo or nil end
  sabe(17, 8122, 642, 498)
  pelea({ vida = 20, clase = "PRIEST" }) encima(1)
  REVISA(da() == 17, "sacerdote sin efectos: no sale el escudo: " .. tostring(da()))
  J.aura = { ["Alma debilitada"] = true }
  REVISA(da() == 8122, "con Alma debilitada sale " .. tostring(da()))
  J.aura = nil
  pelea({ vida = 20, clase = "PALADIN" }) encima(1)
  REVISA(da() == 642, "paladín sin efectos: no sale Escudo divino: " .. tostring(da()))
  J.aura = { ["Contención"] = true }
  REVISA(da() == nil, "con Contención sale " .. tostring(da()))
  J.aura = nil
  for _, id in ipairs({ 17, 8122, 642, 498 }) do J.sabe[id] = nil end
  pelea({ clase = "WARRIOR" })
end)

PASO("fuera de pelea con un enemigo elegido: la venda, no la poción; recién vendado, nada", function()
  bolsas(929, 3530)
  pelea({ vida = 20 })
  pelear(false)
  R.Ver()
  REVISA(cuadro() == 4530, "fuera de pelea no sale la venda: " .. tostring(cuadro()))
  J.aura = { ["Vendado recientemente"] = true }
  REVISA(cuadro() == nil, "recién vendado vuelve a sugerir la venda")
  J.aura = nil
end)

PASO("vida en secreto: el juego pone la luz; arriba del 35 % es negro y no se ve", function()
  bolsas(929)
  pelea({ vida = 20, vidaSecreta = true }) encima(1)
  local id, suma, seVe = cuadro()
  REVISA(id == 1929 and suma and seVe, ("vida secreta y baja: %s, luz %s, se ve %s"):format(tostring(id), tostring(suma), tostring(seVe)))
  J.vida = 80
  id, suma, seVe = cuadro()
  REVISA(suma and not seVe, "vida secreta y alta: se ve la poción")
  local c = Cb.VidaBaja.Marco()
  REVISA(not c.Lleno:IsShown(), "con la vida en secreto queda el cuadro con fondo, que no se puede esconder")
end)

PASO("sin curvas del juego, o con la recarga del objeto en secreto: no sale y no truena", function()
  local cu = C_CurveUtil
  C_CurveUtil = nil
  pelea({ vida = 20, vidaSecreta = true }) encima(1)
  REVISA(cuadro() == nil, "sin curvas sale algo con la vida en secreto")
  C_CurveUtil = cu
  local f = UnitHealthPercent
  UnitHealthPercent = nil
  pelea({ vida = 20, vidaSecreta = true }) encima(1)
  REVISA(cuadro() == nil, "sin UnitHealthPercent sale algo con la vida en secreto")
  UnitHealthPercent = f
  OBJ_SECRETO = true
  pelea({ vida = 20 }) encima(1)
  REVISA(cuadro() ~= 1929, "da por lista una poción cuya recarga no se puede leer")
  OBJ_SECRETO = false
end)

PASO("no toma el ratón, no es botón y queda anotado que salió", function()
  bolsas(929)
  pelea({ vida = 20 }) encima(1)
  cuadro()
  local c = Cb.VidaBaja.Marco()
  REVISA(c:GetObjectType() == "Frame" and not c:IsMouseEnabled(), "el cuadro toma el ratón o es un botón")
  local a = N.DatosPersonaje("combate").a197
  REVISA(type(a) == "table" and (a.sale.vida or 0) > 0, "no quedó anotado que salió")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() pelear(false) TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
