-- Prueba de la 1.5.0, oleada 3 (B2): lo que el motor todavía hacía solo, ahora de Alfa.
--
-- El cronómetro de vuelo (AlfaFlightTimer), el recordatorio de equitación,
-- las misiones de la mazmorra, el aviso del aire, el botón de las bolsas casi
-- llenas (AlfaBagButton), lo que empieza una misión en el botón del objeto,
-- la tecla del paso que habla y despoja, lo que la guía pide más adelante y,
-- en Alfa_Builds, los hechizos nuevos al subir y los rangos viejos. Mismos
-- ajustes («qol.*», «maps.flightTimer») y lo guardado de siempre. Con el motor
-- cargado callan (AlfaBase.MotorTiene); aquí se prueban como si ya no estuviera.
-- Cada paso falla con el código de antes (tools/falla_antes.py).
PRUEBA_AREA("1.5.0 o3b comodidades")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local MC = NS_OF("Alfa_Comodidades")
local MB = NS_OF("Alfa_Builds")
local Ca = MC.Calidad
local SIN_MOTOR = { MotorTiene = function() return false end, NavDelMotor = function() return nil end }

local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local function huboAviso(trozo)
  for _, o in ipairs(avisos) do
    if tostring(o.titulo):find(trozo, 1, true) or tostring(o.texto):find(trozo, 1, true) then return o end
  end
  return nil
end
local emitidos = {}
local function oir(m) N.Escuchar(m, function(...) emitidos[#emitidos + 1] = { m, ... } end) end
for _, m in ipairs({ "FLIGHT_STARTED", "FLIGHT_ENDED", "RIDING_DUE", "BAG_SPACE", "QUEST_LOOT_CHANGED" }) do oir(m) end
local function emitido(m)
  for _, e in ipairs(emitidos) do if e[1] == m then return e end end
  return nil
end

PASO("los ajustes de siempre, con sus valores de fábrica, y Alfa los hace", function()
  -- 1.5.7 (P1): qol.bagsLow se fue (el botón usa el umbral del aviso de Bolsas, bolsas.avisoLibres).
  local FAB = { questLoot = true, bagGlow = true, stepInteract = false, ridingReminder = true, breathWarning = false,
    instanceTrack = true, levelUpSpells = true, oldRanks = true, bagSpace = true }
  for k, v in pairs(FAB) do
    REVISA(Ca.FABRICA[k] == v, "Calidad.lua no trae qol." .. k .. " con su valor de siempre")
    REVISA(N.AjusteDeFabrica("qol." .. k) == v, "qol." .. k .. " no vale de fábrica lo de siempre")
  end
  REVISA(N.AjusteDeFabrica("maps.flightTimer") == true, "maps.flightTimer no viene prendido")
  for _, k in ipairs({ "questLoot", "bagSpace", "stepInteract", "ridingReminder", "breathWarning", "instanceTrack", "levelUpSpells", "oldRanks" }) do
    REVISA(AlfaComodidades.PROPIAS[k], "qol." .. k .. " no es de Alfa")
  end
  REVISA(Ca.SIN_PUERTA.bagGlow, "el brillo del paso no espera a que el motor se vaya")
  REVISA(rawget(AlfaBase, "MotorTiene") == nil or not AlfaBase.MotorTiene("Rares"), "sin Polestar el puente no se carga: MotorTiene falta o dice que no")
end)

PASO("el cronómetro de vuelo: destino, cuenta, /reload y aterrizar", function()
  local VR = MC.VueloReloj
  REVISA(VR and VR.Armar, "falta VueloReloj.lua") if not (VR and VR.Armar) then return end
  local enAire = false
  CON(AlfaBase, SIN_MOTOR, function()
  CON(_G, {
    GetTaxiMapID = function() return 1411 end,
    C_TaxiMap = { GetAllTaxiNodes = function() return { { nodeID = 25, slotIndex = 1, name = "Orgrimmar, Durotar", state = 0 },
      { nodeID = 22, slotIndex = 2, name = "Cima del Trueno, Mulgore", state = 1 } } end },
    UnitOnTaxi = function() return enAire end,
  }, function()
  CON(N.Cliente, { EnVuelo = function() return enAire end }, function()
    -- lo del motor (antes de la migración 7) se lee; lo de Alfa va en AlfaNucleoCharDB.vuelos
    AlfaCharDB.flightTimes = { ["25>22"] = 90 }
    VR.Datos().tiempos = {}
    local f = VR.Armar()
    REVISA(f and f == rawget(_G, "AlfaFlightTimer"), "la barra no se llama AlfaFlightTimer")
    REVISA(f and f.Place, "la barra no se acomoda (Acomodar usa f.Place)")
    FIRE_EVENT("TAXIMAP_OPENED")
    VR.AlTomar(2)
    enAire = true
    VR.Latir()
    REVISA(f:IsShown(), "en el aire no sale la barra")
    REVISA(f.Dest:GetText() == "Cima del Trueno", "el destino no es el nombre corto: " .. tostring(f.Dest:GetText()))
    REVISA(f.Time:GetText() == "1:30", "lo medido (90 s) no se cuenta: " .. tostring(f.Time:GetText()))
    REVISA(emitido("FLIGHT_STARTED"), "no avisa FLIGHT_STARTED")
    local g = VR.Datos().ahora
    REVISA(type(g) == "table" and g.to == 22 and g.toName == "Cima del Trueno", "el vuelo en curso no se guarda para un /reload")
    local _, falta, fuente = VR.EnCurso()
    REVISA(fuente == "medido" and falta and falta > 80, "EnCurso no dice lo que falta")
    NOW = NOW + 60
    VR.Latir()
    REVISA(f.Time:GetText() == "0:30", "la cuenta no baja: " .. tostring(f.Time:GetText()))
    enAire = false
    VR.Latir()
    REVISA(not f:IsShown(), "al aterrizar la barra se queda")
    REVISA(VR.Datos().ahora == nil, "lo del vuelo en curso se queda guardado")
    REVISA(type(VR.Datos().tiempos["25>22"]) == "number", "al aterrizar no se aprende lo que duró")
    REVISA(emitido("FLIGHT_ENDED"), "no avisa FLIGHT_ENDED")
    -- Sin nada medido ni estimado, la cuenta sube.
    AlfaCharDB.flightTimes = nil
    REVISA(VR.Duracion(nil, nil, "x", "y") == nil, "inventa un tiempo sin datos")
  end) end) end)
end)

PASO("el cronómetro con UnitOnTaxi secreto (combate, mazmorra): ni se compara ni falla", function()
  local VR = MC.VueloReloj
  if not (VR and VR.Latir) then REVISA(false, "falta VueloReloj.lua") return end
  CON(AlfaBase, SIN_MOTOR, function()
  CON(_G, { UnitOnTaxi = function() return true end }, function()
    SECRETOS_PRENDER({ "UnitOnTaxi" })
    local ok, err = pcall(function()
      CON(N.Cliente, { EnVuelo = function() return UnitOnTaxi("player") end }, function() VR.Latir() end)
      CON(N.Cliente, { EnVuelo = false }, function() VR.Latir() end)
    end)
    SECRETOS_APAGAR()
    REVISA(ok, "un UnitOnTaxi secreto rompe el cronómetro: " .. tostring(err))
  end) end)
end)

PASO("la equitación al 40: una vez, con su costo", function()
  local Mt = MC.Montar
  REVISA(Mt, "falta Montar.lua") if not Mt then return end
  REVISA(Mt.Escalon(39) == nil and Mt.Escalon(40) == 1 and Mt.Escalon(60) == 2, "los escalones no son 40 y 60")
  CON(N.Cliente, { Reputacion = function() return 6 end, RangoOficio = function() return 0, 0 end,
    Jugador = function() return { level = 40, race = "Orc", class = "WARRIOR", faction = "Horde" } end, Dinero = function() return 50 end }, function()
    REVISA(Mt.Costo(1, 76) == 900000, "Honorable con tu ciudad no da el 10 %")
    AlfaCharDB.flags = AlfaCharDB.flags or {}
    AlfaCharDB.flags.ridingReminder40, AlfaCharDB.flags.ridingArrow40 = nil, nil
    Mt.Revisar(40)
    REVISA(huboAviso("montar"), "no sale el aviso de la equitación")
    REVISA(AlfaCharDB.flags.ridingReminder40 == true, "no se anota que ya se dijo")
    local due = emitido("RIDING_DUE")
    REVISA(due and due[2] and due[2].tier == 1 and due[2].cost == 900000, "RIDING_DUE no trae escalón y costo")
    local antes = #avisos
    Mt.Revisar(40)
    REVISA(#avisos == antes, "se dice dos veces")
    REVISA(AlfaComodidades.Montar and AlfaComodidades.Montar().escalon == 1, "AlfaComodidades.Montar no dice el escalón")
  end)
end)

PASO("la equitación con el nivel, el rango y el dinero secretos: no truena, no inventa", function()
  local Mt = MC.Montar
  if not Mt then REVISA(false, "falta Montar.lua") return end
  local ok, e = pcall(function()
    REVISA(Mt.Escalon(SECRETO(45)) == nil, "con el nivel secreto dio un escalón")
    CON(N.Cliente, { RangoOficio = function() return SECRETO(75), SECRETO(150) end, Reputacion = function() return SECRETO(6) end,
      Dinero = function() return SECRETO(50) end }, function()
      Mt.Sabe(1)
      Mt.Costo(1, 76)
      Mt.Revisar(SECRETO(40))
    end)
  end)
  REVISA(ok, "un valor secreto rompió la equitación: " .. tostring(e))
end)

PASO("en una mazmorra, solo sus misiones; al salir, las de antes", function()
  local MM = MC.MisionesMazmorra
  REVISA(MM, "falta MisionesMazmorra.lua") if not MM then return end
  local seguidas = { 100, 200 }
  local QL = C_QuestLog
  local dentro = true
  CON(QL, {
    GetNumQuestWatches = function() return #seguidas end,
    GetQuestIDForQuestWatchIndex = function(i) return seguidas[i] end,
    AddQuestWatch = function(q) seguidas[#seguidas + 1] = q end,
    RemoveQuestWatch = function(q) for i, x in ipairs(seguidas) do if x == q then table.remove(seguidas, i) break end end end,
    GetNumQuestLogEntries = function() return 3, 3 end,
  }, function()
  CON(N.Cliente, { EnInstancia = function() if dentro then return true, "party" end return false end,
    MapaInstancia = function() return 389 end, EnMision = function(q) return q == 100 or q == 200 or q == 300 end }, function()
  CON(AlfaDatos, { Mazmorra = function(m) return m == 389 and { misiones = { 300, 301 } } or nil end, Listo = function() return true end }, function()
    AlfaCharDB.qol = AlfaCharDB.qol or {}
    AlfaCharDB.qol.instanceTrack = nil
    MM.Actualizar()
    REVISA(#seguidas == 1 and seguidas[1] == 300, "adentro no se queda solo la misión de la mazmorra: " .. table.concat(seguidas, ","))
    local g = AlfaCharDB.qol.instanceTrack
    REVISA(g and g.key == 389 and g.watched and #g.watched == 2, "lo de antes no se guarda (un /reload adentro)")
    dentro = false
    MM.Actualizar()
    REVISA(#seguidas == 2 and seguidas[1] == 100 and seguidas[2] == 200, "al salir no vuelve la lista de antes: " .. table.concat(seguidas, ","))
    REVISA(AlfaCharDB.qol.instanceTrack == nil, "al salir queda guardado")
  end) end) end)
end)

PASO("el aire: borde rojo a los 10 s, nada mientras se llena", function()
  local Ai = MC.Aire
  REVISA(Ai, "falta Aire.lua") if not Ai then return end
  local queda = 30000
  CON(_G, { GetMirrorTimerProgress = function() return queda end }, function()
    N.PonerAjuste("qol.breathWarning", true)
    Ai.Oir()
    FIRE_EVENT("MIRROR_TIMER_START", "BREATH", 30, 30, -1, false, "Aire")
    REVISA(not (Ai.Borde() and Ai.Borde():IsShown()), "sale el borde con aire de sobra")
    queda = 9000
    Ai.Mirar()
    REVISA(Ai.Borde() and Ai.Borde():IsShown(), "a los 9 s de aire no sale el borde")
    FIRE_EVENT("MIRROR_TIMER_STOP", "BREATH")
    REVISA(not Ai.Borde():IsShown(), "al salir del agua el borde se queda")
    N.PonerAjuste("qol.breathWarning", nil)
  end)
end)

-- Unas bolsas de mentira: bolsa 0 con 16 casillas (lo que llevas en la mano, local:
-- en el banco un global sin definir es un comodín).
local EN_MANO
local function bolsas(cosas, libres)
  return {
    GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end,
    GetContainerNumFreeSlots = function(b) return b == 0 and libres or 0, 0 end,
    GetContainerItemInfo = function(b, s) return b == 0 and cosas[s] or nil end,
    GetContainerItemQuestInfo = function(b, s) local c = b == 0 and cosas[s] return c and c.mision or {} end,
    PickupContainerItem = function(b, s) EN_MANO = cosas[s] and cosas[s].itemID or nil end,
  }
end

PASO("bolsas casi llenas: el botón con lo que menos vale y dos clics", function()
  local EB = MC.EspacioBolsas
  REVISA(EB, "falta EspacioBolsas.lua") if not EB then return end
  local cosas = {
    [1] = { itemID = 7073, quality = 0, stackCount = 2, hyperlink = "[Hueso roto]" },
    [2] = { itemID = 7074, quality = 0, stackCount = 1, hyperlink = "[Garra astillada]" },
    [3] = { itemID = 5000, quality = 0, stackCount = 1, hyperlink = "[De misión]", mision = { isQuestItem = true } },
  }
  local tirado
  EN_MANO = nil
  CON(_G, {
    C_Container = bolsas(cosas, 1),
    GetItemInfo = function(id) return "x", nil, 0, 1, 1, nil, nil, 1, nil, nil, id == 7073 and 1 or 5 end,
    CursorHasItem = function() return EN_MANO ~= nil end,
    GetCursorInfo = function() return EN_MANO and "item" or nil end,
    -- 1.5.0 (la mancha del juego): DeleteCursorItem tiene restricciones
    -- (HasRestrictions): llamada por Alfa, el juego la prohíbe («Alfa_Comodidades se
    -- ha bloqueado de una acción...»). Solo el cuadro de confirmar del juego tira.
    DeleteCursorItem = function()
      for nivel = 2, 30 do
        local i = debug.getinfo(nivel, "S")
        if not i then break end
        local a = (i.source or ""):match("^@(Alfa[^\\/]*)")
        if a then NOTE("ADDON_ACTION_FORBIDDEN", a .. " se ha bloqueado de una acción disponible solo para la interfaz de Blizzard: DeleteCursorItem()") return end
      end
      tirado = EN_MANO EN_MANO = nil
    end,
    ClearCursor = function() EN_MANO = nil end,
    NUM_BAG_SLOTS = 0,
  }, function()
    EB.Repasar()
    local j = EB.MasBarato()
    REVISA(j and j.id == 7073, "lo que menos vale no es el hueso (2 c): " .. tostring(j and j.id))
    local b = rawget(_G, "AlfaBagButton")
    REVISA(b and b:IsShown(), "con 1 casilla libre no sale AlfaBagButton")
    REVISA(b and b.Cuenta:GetText() == "1", "el botón no dice las casillas libres")
    REVISA(emitido("BAG_SPACE"), "no avisa BAG_SPACE")
    REVISA(EB.Tocar() == "listo" and not tirado, "el primer toque ya tira")
    local r2 = EB.Tocar()
    -- El segundo toque lo pone en tu cursor; tirarlo es del juego (lo sueltas fuera
    -- de las bolsas y su cuadro pide confirmar: aquí, el jugador lo acepta).
    REVISA(r2 == "cursor" and EN_MANO == 7073 and not tirado, "el segundo toque no deja el hueso en tu cursor: " .. tostring(r2) .. " " .. tostring(EN_MANO) .. " " .. tostring(tirado))
    DeleteCursorItem() -- (el OnAccept del cuadro DELETE_ITEM del juego)
    REVISA(tirado == 7073, "el cuadro del juego no tiró el hueso")
    cosas[1] = nil
    EB.Repasar()
    REVISA(EB.MasBarato() and EB.MasBarato().id == 7074, "lo de misión cuenta como basura o se pierde lo siguiente")
  end)
  CON(_G, { C_Container = bolsas(cosas, 6), NUM_BAG_SLOTS = 0 }, function()
    EB.Repasar()
    local b = rawget(_G, "AlfaBagButton")
    REVISA(not (b and b:IsShown()), "con 6 libres sale el botón")
  end)
end)

PASO("lo que empieza una misión sale en el botón del objeto", function()
  local Em = MC.Empieza
  REVISA(Em, "falta Empieza.lua") if not Em then return end
  local cosas = { [4] = { itemID = 1307, quality = 1, stackCount = 1, mision = { questID = 39999, isActive = false } } }
  CON(_G, { C_Container = bolsas(cosas, 8), NUM_BAG_SLOTS = 0 }, function()
  CON(N.Cliente, { EnMision = function() return false end, MisionHecha = function() return false end }, function()
    Em.Revisar()
    local id, q = Em.Actual()
    REVISA(id == 1307 and q == 39999, "no ve el objeto que empieza la misión 39999: " .. tostring(id) .. " " .. tostring(q))
    REVISA(emitido("QUEST_LOOT_CHANGED"), "no avisa QUEST_LOOT_CHANGED")
    Em.Usado(1307)
    REVISA(Em.Actual() == nil, "tocado en el botón, se sigue ofreciendo")
    REVISA(AlfaCharDB.qol.questLoot.used[1307], "lo tocado no se guarda en el lugar de siempre")
    local Bt = MC.Botones
    REVISA(Bt and Bt.Brillo, "el botón del objeto no sabe brillar")
  end) end)
end)

PASO("la tecla del paso acepta en la ventana de su misión", function()
  local TP = MC.TeclaPaso
  REVISA(TP, "falta TeclaPaso.lua") if not TP then return end
  local GUIA_REAL = rawget(_G, "AlfaGuia")
  local paso = { objetivos = { { tipo = "aceptar", mision = 77, pnj = 5 } } }
  rawset(_G, "AlfaGuia", { PasoVivo = function() return 1, paso end })
  N.Emitir("ALFA_GUIA_PASO")
  TIEMPO(1)
  CON(_G, { BINDING_NAME_INTERACTTARGET = "Interactuar", GetQuestID = function() return 77 end }, function()
    N.PonerAjuste("qol.stepInteract", true)
    REVISA(TP.Etapa() == nil, "sin ventana ni blanco ya hace algo")
    FIRE_EVENT("QUEST_DETAIL")
    REVISA(TP.Etapa() == "aceptar", "con la ventana de su misión no acepta: " .. tostring(TP.Etapa()))
    FIRE_EVENT("QUEST_FINISHED")
    N.PonerAjuste("qol.stepInteract", nil)
    REVISA(TP.Etapa() == nil, "apagado, la tecla sigue cambiada")
  end)
  rawset(_G, "AlfaGuia", GUIA_REAL)
  N.Emitir("ALFA_GUIA_PASO")
end)

PASO("lo que pide un paso de más adelante se cuida", function()
  local PD = MC.ParaDespues
  REVISA(PD, "falta ParaDespues.lua") if not PD then return end
  local GUIA_REAL = rawget(_G, "AlfaGuia")
  local pasos = { { objetivos = { { tipo = "ir" } } }, { objetivos = { { tipo = "usar", objeto = 4400 } } }, { objetivos = { { tipo = "comprar", objeto = 159 } } } }
  rawset(_G, "AlfaGuia", { Actual = function() return { pasos = pasos } end, Indice = function() return 1 end,
    MetaHecha = function() return false end, Omitido = function() return false end })
  PD.Olvidar()
  REVISA(PD.Paso(4400) == 2 and PD.Paso(159) == 3, "no sabe qué paso pide cada cosa")
  REVISA(PD.Paso(9999) == nil, "cuida lo que nadie pide")
  local t = PD.Linea(4400)
  REVISA(t and t:find("2", 1, true), "el globo no dice el paso")
  rawset(_G, "AlfaGuia", GUIA_REAL)
  PD.Olvidar()
end)

PASO("rangos viejos en tus barras: se ven y se cambian con un clic", function()
  local Hc = MB.Hechizos
  REVISA(Hc, "falta Alfa_Builds/Hechizos.lua") if not Hc then return end
  local barras = { [1] = 2050, [2] = 133 } -- Curar rango 1 y otra cosa
  local libro = { 2050, 2052, 133 }
  local NOMBRE = { [2050] = "Curar", [2052] = "Curar", [133] = "Bola de fuego" }
  local RANGO = { [2050] = "Rango 1", [2052] = "Rango 2", [133] = "Rango 1" }
  local cursor
  CON(_G, {
    C_Spell = { GetSpellName = function(id) return NOMBRE[id] end, GetSpellSubtext = function(id) return RANGO[id] end,
      PickupSpell = function(id) cursor = id end },
    C_SpellBook = CON_NADA, GetNumSpellTabs = function() return 1 end, GetSpellTabInfo = function() return "x", nil, 0, #libro end,
    GetSpellBookItemInfo = function(k) return "SPELL", libro[k] end,
    HasAction = function(c) return barras[c] ~= nil end, C_ActionBar = { HasAction = function(c) return barras[c] ~= nil end },
    GetActionInfo = function(c) if barras[c] then return "spell", barras[c] end end,
    PlaceAction = function(c) barras[c], cursor = cursor, barras[c] end,
    ClearCursor = function() cursor = nil end, GetCursorInfo = function() return cursor and "spell" or nil end,
  }, function()
    local l, n = Hc.Viejos()
    REVISA(#l == 1 and l[1].id == 2050 and l[1].bestId == 2052 and n == 1, "no ve Curar en rango 1 con el 2 en el libro")
    local hechas = Hc.Actualizar()
    REVISA(hechas == 1 and barras[1] == 2052, "no pone el rango 2 en la casilla")
    REVISA(#(Hc.Viejos()) == 0, "después de cambiar, sigue viejo")
    barras[1] = 2050
    Hc.Guardar(2050, true)
    REVISA(#(Hc.Viejos()) == 0, "lo que quieres en su rango se sigue diciendo")
    REVISA(AlfaCharDB.qol.keptRanks[2050], "lo guardado no va a AlfaCharDB.qol.keptRanks")
    Hc.Guardar(2050, false)
  end)
end)

PASO("hechizos nuevos al subir: lo que leyó Alfa en tu instructor", function()
  local Hc = MB.Hechizos
  REVISA(Hc and N.HechizosDeNivel, "falta N.HechizosDeNivel o Hechizos.lua") if not (Hc and N.HechizosDeNivel) then return end
  local pedido
  local fn = N.Reemplazo("SPELL_CARDS")
  N.Reemplazar("SPELL_CARDS", function(p) pedido = p end)
  CON(N, { HechizosDeNivel = function(n) return n == 12 and { { nombre = "Curar", rango = "Rango 2", costo = 600, texto = "Curar (Rango 2)" } } or {} end }, function()
    REVISA(Hc.RevisarNivel(12), "al 12 no avisa")
    REVISA(pedido and pedido.modelo and pedido.modelo.kind == "levelUp" and pedido.modelo.cost == 600, "el aviso no trae los hechizos ni el costo")
    pedido = nil
    REVISA(not Hc.RevisarNivel(13) and pedido == nil, "sin nada nuevo avisa igual")
  end)
  N.Reemplazar("SPELL_CARDS", fn)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

K.Aviso = avisoReal
PRUEBA_FIN()
