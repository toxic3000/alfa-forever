-- Prueba de la 1.9.7: cambiar de actitud solo cuando se gana algo (punto 5).
--
-- Lo que pide otra actitud nunca salía: el juego contesta «no se puede» y ya. Ahora sale la actitud con la habilidad al lado,
-- en tres casos que se pueden saber: cortar, alcanzar a quien huye y defenderse. Se revisa la ira (con talento, sin él, en
-- secreto), que no parpadee, que no salga cuando no se gana nada y que lo que no contesta el juego lo apague sin error.
PRUEBA_AREA("1.9.7 cambio de actitud")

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

PASO("los puntos de Maestría táctica salen de tu árbol; sin árbol, no se sabe", function()
  local T = NS_OF("Alfa_Builds").Arbol
  CON(T, { Actual = function() return { porSpell = { [12295] = 7 }, porNombre = {}, nodos = { [7] = { activo = 4 } } } end }, function()
    REVISA(AlfaBuilds.RangoTalento(12295) == 4, "no lee los puntos del talento")
    local g, sabe = Cb.Actitud.Guarda()
    REVISA(g == 12 and sabe, "con 4 puntos cuenta que guardas " .. tostring(g))
  end)
  CON(T, { Actual = function() return nil end }, function()
    local g, sabe = Cb.Actitud.Guarda()
    REVISA(g == 0 and not sabe, "sin árbol da por sabida la ira que guardas")
  end)
end)

-- Los puntos de Maestría táctica que dice el árbol.
local puntos = 5
AlfaBuilds.RangoTalento = function(id) if id == 12295 then return puntos end end

PASO("el enemigo lanza y en batalla no tienes con qué: rabiosa, luego Zurrar, con la ira que pierdes", function()
  pelea({ forma = 1, ira = 40 })
  encima(1)
  local v = ve()
  REVISA(v.id == 23881, "sin nada que ganar sugiere otra cosa: " .. tostring(v.id))
  J.cast = NOW + 3
  v = ve()
  REVISA(v.id == 2458 and v.lado == 6552, ("no sale la actitud con su habilidad: %s y %s"):format(tostring(v.id), tostring(v.lado)))
  REVISA(v.placa == "Actitud", "la marca dice " .. tostring(v.placa))
  REVISA(v.linea and v.linea:find("pierdes unos 25 de ira", 1, true), "la línea no dice la ira que pierdes: " .. tostring(v.linea))
  J.forma = 3
  FIRE_EVENT("UPDATE_SHAPESHIFT_FORM")
  v = ve(0.2)
  REVISA(v.id == 6552, "ya en rabiosa no sale Zurrar: " .. tostring(v.id))
end)

PASO("no se cambia por un hechizo que no se corta, que ya casi acaba, o si tu actitud ya tiene con qué", function()
  pelea({ forma = 1 }) encima(1)
  J.cast, J.inmune = NOW + 3, true
  REVISA(ve().id ~= 2458, "sugiere cambiar por un hechizo que no se puede cortar")
  pelea({ forma = 1 }) encima(1)
  J.cast = NOW + 1
  REVISA(ve().id ~= 2458, "sugiere cambiar cuando ya no llegas")
  pelea({ forma = 1, escudo = true }) encima(1)
  J.cast = NOW + 3
  REVISA(ve().id ~= 2458, "sugiere cambiar cuando ya puedes cortar con el escudo")
end)

PASO("sin el talento la ira no alcanza y no sale; si no se sabe el talento, tampoco", function()
  puntos = 0
  pelea({ forma = 1 }) encima(1)
  J.cast = NOW + 3
  REVISA(ve().id ~= 2458, "sugiere cambiar cuando te quedas sin ira para cortar")
  puntos = nil
  pelea({ forma = 1 }) encima(1)
  J.cast = NOW + 3
  REVISA(ve().id ~= 2458, "sin saber tus talentos promete que alcanza la ira")
  puntos = 5
end)

PASO("el que huye: solo si ya lo tuviste a tu alcance", function()
  pelea({ forma = 1, lejos = true }) encima(1)
  for _ = 1, 3 do REVISA(ve().id ~= 2458, "un enemigo que apenas viene cuenta como que huye") end
  J.lejos = false
  ve()
  J.lejos = true
  ve(0.2)
  local v = ve()
  REVISA(v.id == 2458 and v.lado == 20252, ("no sale rabiosa y luego Interceptar: %s y %s"):format(tostring(v.id), tostring(v.lado)))
  -- En rabiosa, directo.
  pelea({ forma = 3 }) encima(1)
  ve()
  J.lejos = true
  ve(0.2)
  v = ve()
  REVISA(v.id == 20252, "en rabiosa no sale Interceptar: " .. tostring(v.id))
end)

PASO("tres encima en rabiosa: batalla y Represalias; no sale si ya la usaste ni de tanque", function()
  pelea() encima(3)
  J.cd[5246], J.cd[1160], J.cd[871] = NOW + 100, NOW + 100, NOW + 100
  local v = ve()
  REVISA(v.id == 2457 and v.lado == 20230, ("no sale batalla y luego Represalias: %s y %s"):format(tostring(v.id), tostring(v.lado)))
  J.cd[20230] = NOW + 600
  REVISA(ve().id ~= 2457, "sugiere cambiar por una habilidad en recarga")
  -- Con escudo: defensiva y Muro de escudo. Sin escudo, no.
  J.cd[871] = nil
  REVISA(ve().id ~= 71, "sin escudo sugiere Muro de escudo")
  J.escudo = true
  v = ve()
  REVISA(v.id == 71 and v.lado == 871, ("con escudo no sale defensiva y Muro de escudo: %s y %s"):format(tostring(v.id), tostring(v.lado)))
  CON(AlfaMazmorras, { Papel = function() return "tanque" end }, function()
    pelea({ forma = 2, grupo = true }) encima(4)
    J.cd[1160], J.cd[6343] = NOW + 100, NOW + 100
    for _ = 1, 4 do REVISA(ve(1).id ~= 2457, "de tanque sugiere salir de la defensiva") end
  end)
end)

PASO("no se queda pegada: a los 4 s se quita y descansa", function()
  pelea() encima(3)
  J.cd[5246], J.cd[1160], J.cd[871] = NOW + 100, NOW + 100, NOW + 100
  local a = ve().id
  for _ = 1, 10 do ve(0.5) end
  local b = ve().id
  for _ = 1, 10 do ve(1) end
  local c = ve().id
  REVISA(a == 2457 and b ~= 2457 and c == 2457, ("sale %s, a los 6 s %s y al rato %s"):format(tostring(a), tostring(b), tostring(c)))
end)

PASO("lo que el juego no contesta la apaga, sin error", function()
  local casos = {
    { "la actitud", { barra = false } }, { "la ira", { iraSecreta = true } }, { "el hechizo", { castSecreto = true } },
  }
  for _, c in ipairs(casos) do
    pelea({ forma = 1 }) encima(1)
    for k, x in pairs(c[2]) do J[k] = x end
    J.cast = NOW + 3
    REVISA(ve().id ~= 2458, "sin poder leer " .. c[1] .. " sugiere cambiar")
  end
  pelea() encima(3)
  J.amenazaSecreta = true
  J.cd[5246] = NOW + 100
  REVISA(ve().id ~= 2457, "con la amenaza en secreto sugiere cambiar")
  -- La ira en secreto no estorba si la habilidad no cuesta: sale, y sin número.
  pelea({ iraSecreta = true }) encima(3)
  J.cd[5246], J.cd[1160] = NOW + 100, NOW + 100
  local v = ve()
  REVISA(v.id == 2457 and v.linea and not v.linea:find("%d"), "con la ira en secreto, Represalias: " .. tostring(v.id) .. " / " .. tostring(v.linea))
  -- Sin saber tus talentos, igual: no se inventa cuánta ira pierdes.
  puntos = nil
  pelea() encima(3)
  J.cd[5246], J.cd[1160] = NOW + 100, NOW + 100
  v = ve()
  REVISA(v.id == 2457 and v.linea and not v.linea:find("%d"), "sin saber los talentos dice un número: " .. tostring(v.linea))
  puntos = 5
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() pelear(false) TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
