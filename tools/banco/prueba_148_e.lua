-- Prueba de la 1.4.8, paquete E: las comodidades propias y las mejoras de La
-- Jauría, Lya, Comodidades, Combate y Curación.
--   qol      las comodidades del motor hechas por Alfa (Calidad.lua y lo suyo),
--            con los mismos ajustes y lo guardado de siempre; sin cesión del
--            puente, Alfa no hace nada (nunca dos veces)
--   R35      sin oír a nadie en 10 min, la posición sale cada minuto
--   R36      el costo de la Red por tipo
--   O52      la guarida recién confirmada no vuelve a leer GUID
--   R51      un clic de Curación que se quedó sin hechizo avisa con «Elegir otro»
--   R57      con las bolsas llenas no toma una misión que da un objeto; dice el tiempo
--   O35      SPELL_UPDATE_COOLDOWN solo con recargas largas corriendo
--   O39      la barra de información solo se acomoda si algo cambió
--   C52      «dondeVoy» salta los tramos sin lugar
--   U26      en combate queda en espera y se abre al terminar
--   U32/U38  el subtítulo de Lya y sus lecciones nuevas; «Lo nuevo» de la 1.4.8
PRUEBA_AREA("1.4.8 e")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local MC = NS_OF("Alfa_Comodidades")
local MN = NS_OF("Alfa_Manada")
local ML = NS_OF("Alfa_Lya")
local MCb = NS_OF("Alfa_Combate")
local MCu = NS_OF("Alfa_Curacion")
local Ca = MC.Calidad

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e) end
end

local impreso = {}
local imprimirReal = N.Imprimir
N.Imprimir = function(...) impreso[#impreso + 1] = table.concat({ ... }, " ") return imprimirReal(...) end
local function dijo(trozo)
  for _, t in ipairs(impreso) do if tostring(t):find(trozo, 1, true) then return true end end
  return false
end

-- Las bolsas del banco de pruebas: bolsa 0 con lo que diga `casillas`.
local casillas, usadas = {}, {}
local function bolsas(t)
  casillas, usadas = t, {}
  rawset(_G, "C_Container", {
    GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end,
    GetContainerNumFreeSlots = function(b)
      if b ~= 0 then return 0, 0 end
      local n = 16
      for i = 1, 16 do if casillas[i] then n = n - 1 end end
      return n, 0
    end,
    GetContainerItemInfo = function(b, s)
      local c = b == 0 and casillas[s]
      if not c then return nil end
      return { itemID = c.id, quality = c.q, stackCount = c.n or 1, isLocked = c.bloqueado or false, hasNoValue = c.sinValor or false }
    end,
    GetContainerItemQuestInfo = function(b, s)
      local c = b == 0 and casillas[s]
      return { isQuestItem = c and c.mision or false, questID = nil, isActive = false }
    end,
    UseContainerItem = function(b, s) usadas[#usadas + 1] = { b, s, casillas[s] and casillas[s].id } casillas[s] = nil end,
  })
end
local PRECIO = { [101] = 30, [102] = 50, [103] = 40, [104] = 20, [105] = 10, [106] = 0, [107] = 60, [108] = 25 }
rawset(_G, "C_Item", setmetatable({ GetItemInfo = function(id) return "Cosa " .. id, nil, 0, 1, 1, "x", "x", 20, "", 1, PRECIO[id] or 0 end }, { __index = C_Item }))

-- El puente cede (lo que hará Base/Puente.lua): el motor deja de hacerlas.
local QE = A.QoL
local onMotor = QE and QE.On
local function ceder(si)
  AlfaBase.ComodidadesCedidas = si or nil
  if QE then
    QE.On = si and function(k) if AlfaComodidades.PROPIAS[k] then return false end return onMotor(k) end or onMotor
  end
  N.Emitir("SETTING_CHANGED", "qol")
end

PASO("qol: los ajustes de siempre, con sus valores de fábrica", function()
  REVISA(type(AlfaComodidades) == "table" and AlfaComodidades.On and AlfaComodidades.Libres, "falta AlfaComodidades")
  for k, v in pairs(Ca.FABRICA) do
    REVISA(N.AjusteDeFabrica("qol." .. k) == v, "qol." .. k .. " no vale de fábrica lo de siempre: " .. tostring(N.AjusteDeFabrica("qol." .. k)))
  end
  REVISA(AlfaComodidades.On("sellJunk") == true and AlfaComodidades.On("repairGuild") == false, "AlfaComodidades.On no lee el ajuste")
end)

if CON_MOTOR() then
PASO("qol: sin cesión del puente, Alfa no vende ni repara (lo hace el motor)", function()
  ceder(false)
  REVISA(not Ca.Escuchando("MERCHANT_SHOW"), "Alfa escucha al comerciante sin que el puente se lo ceda")
  REVISA(not Ca.Manda("sellJunk"), "Alfa dice que vende sin cesión")
  bolsas({ [1] = { id = 101, q = 0 } })
  local antes = #impreso
  FIRE_EVENT("MERCHANT_SHOW")
  TIEMPO(2)
  FIRE_EVENT("MERCHANT_CLOSED")
  REVISA((MC.Mercader.Visita().vendidas or 0) == 0, "Alfa vendió sin cesión")
  for i = antes + 1, #impreso do REVISA(not impreso[i]:find("que no te serv", 1, true), "Alfa dijo que vendió sin cesión") end
end)
else
  RETIRADO("sin cesión del puente, la venta del motor (Alfa ya hace todo, sin motor que ceda)", "prueba_148_e.lua: «con la cesión, vende lo gris…» y prueba_150_comodidades.lua")
end

PASO("qol: con la cesión, vende lo gris y lo marcado como basura, nunca lo demás", function()
  ceder(true)
  REVISA(Ca.Escuchando("MERCHANT_SHOW"), "con la cesión Alfa no escucha al comerciante")
  local Q = Ca.Estado()
  Q.marks = { [102] = "junk", [103] = "keep" }
  AlfaComodidades.Proteger("prueba148", function(id) return id == 107 and "guia" or nil end)
  bolsas({
    [1] = { id = 101, q = 0, n = 2 },          -- gris con precio: se vende (2 × 30)
    [2] = { id = 102, q = 1 },                 -- blanco marcado como basura: se vende (50)
    [3] = { id = 103, q = 0 },                 -- gris marcado para guardar: no
    [4] = { id = 104, q = 0, mision = true },  -- gris de misión: no
    [5] = { id = 105, q = 0, bloqueado = true }, -- bloqueado: no
    [6] = { id = 106, q = 0 },                 -- sin precio: no
    [7] = { id = 107, q = 0 },                 -- lo protege la guía: no
    [8] = { id = 108, q = 1 },                 -- blanco sin marca: no
  })
  local repara = {}
  con(_G, {
    CanMerchantRepair = function() return true end, GetRepairAllCost = function() return 500, true end,
    RepairAllItems = function(g) repara[#repara + 1] = g and true or false end, GetMoney = function() return 100000 end,
    CanGuildBankRepair = function() return true end,
  }, function()
    FIRE_EVENT("MERCHANT_SHOW")
    TIEMPO(2)
  end)
  local vendidas = {}
  for _, u in ipairs(usadas) do vendidas[u[3]] = true end
  REVISA(vendidas[101] and vendidas[102], "no vendió lo gris o lo marcado como basura")
  for _, id in ipairs({ 103, 104, 105, 106, 107, 108 }) do REVISA(not vendidas[id], "vendió el objeto " .. id .. ", que no se vende") end
  REVISA(#usadas == 2, "vendió " .. #usadas .. " cosas, no 2 (¿también el motor?)")
  local v = MC.Mercader.Visita()
  REVISA(v.vendidas == 3 and v.ganado == 110, "la cuenta de lo vendido no es 3 por 110: " .. tostring(v.vendidas) .. " / " .. tostring(v.ganado))
  REVISA(#repara == 1 and repara[1] == false, "no reparó una vez con su dinero (sin el banco de la hermandad de fábrica)")
  REVISA(dijo("Reparé tu equipo"), "no dijo que reparó")
  FIRE_EVENT("MERCHANT_CLOSED")
  AlfaComodidades.Proteger("prueba148", nil)
end)

PASO("qol: reparar con la hermandad, sin dinero, y con Mayús nada", function()
  local repara = {}
  N.Set("qol", "repairGuild", true)
  bolsas({})
  local juego = {
    CanMerchantRepair = function() return true end, GetRepairAllCost = function() return 500, true end,
    RepairAllItems = function(g) repara[#repara + 1] = g and true or false end, GetMoney = function() return 10 end,
    CanGuildBankRepair = function() return true end,
  }
  con(_G, juego, function() FIRE_EVENT("MERCHANT_SHOW") TIEMPO(1) FIRE_EVENT("MERCHANT_CLOSED") end)
  REVISA(#repara == 1 and repara[1] == true, "con «primero la hermandad» no usó el banco de la hermandad")
  N.Set("qol", "repairGuild", false)
  repara = {}
  impreso = {}
  con(_G, juego, function() FIRE_EVENT("MERCHANT_SHOW") TIEMPO(1) FIRE_EVENT("MERCHANT_CLOSED") end)
  REVISA(#repara == 0 and dijo("No te alcanza"), "sin dinero reparó o no lo dijo")
  bolsas({ [1] = { id = 101, q = 0 } })
  juego.GetMoney = function() return 100000 end
  juego.IsShiftKeyDown = function() return true end
  local Cl = N.Cliente
  con(Cl, { Mayus = function() return true end }, function()
    con(_G, juego, function() FIRE_EVENT("MERCHANT_SHOW") TIEMPO(1) FIRE_EVENT("MERCHANT_CLOSED") end)
  end)
  REVISA(#usadas == 0 and #repara == 0, "con Mayús vendió o reparó")
end)

PASO("qol: Ctrl+Alt+clic marca basura, guardar y nada (en lo guardado de siempre)", function()
  local Mc = MC.Marcas
  local avisos = 0
  local h = N.Escuchar("ITEM_MARKS", function() avisos = avisos + 1 end)
  con(_G, { IsControlKeyDown = function() return true end, IsAltKeyDown = function() return true end, IsShiftKeyDown = function() return false end }, function()
    Mc.AlClic("|cff9d9d9d|Hitem:4242|h[Trapo]|h|r", 4242)
    REVISA(AlfaCharDB.qol.marks[4242] == "junk", "el primer clic no lo marcó como basura")
    Mc.AlClic(nil, 4242)
    REVISA(AlfaCharDB.qol.marks[4242] == "keep", "el segundo clic no lo marcó para guardar")
    Mc.AlClic(nil, 4242)
    REVISA(AlfaCharDB.qol.marks[4242] == nil, "el tercer clic no quitó la marca")
  end)
  REVISA(avisos == 3, "ITEM_MARKS no avisó cada cambio (" .. avisos .. ")")
  if h and N.Soltar then N.Soltar("ITEM_MARKS", h) end
  -- Sin Ctrl+Alt no hace nada.
  Mc.AlClic(nil, 4242)
  REVISA(AlfaCharDB.qol.marks[4242] == nil, "marcó sin Ctrl+Alt")
  -- El globo dice la marca.
  AlfaComodidades.PonerMarca(4242, "junk")
  local linea
  con(N, { AgregarLinea = function(_, izq, der) linea = der end }, function() Mc.Linea({}, nil, 4242) end)
  REVISA(linea == "Marcado como basura", "el globo no dice «Marcado como basura»: " .. tostring(linea))
  AlfaComodidades.PonerMarca(4242, nil)
end)

PASO("qol: duelos, grupos, hermandad, invocaciones y resurrecciones", function()
  for _, k in ipairs({ "declineDuels", "declinePartyStrangers", "acceptPartyFriends", "declineGuildInvites", "acceptSummon", "acceptResurrect" }) do
    N.Set("qol", k, true)
  end
  REVISA(Ca.Escuchando("DUEL_REQUESTED") and Ca.Escuchando("PARTY_INVITE_REQUEST"), "prendidos, no escucha los duelos o los grupos")
  local hecho = {}
  local function anota(n) return function() hecho[n] = (hecho[n] or 0) + 1 end end
  con(_G, {
    CancelDuel = anota("duelo"), AcceptGroup = anota("aceptar"), DeclineGroup = anota("rechazar"), DeclineGuild = anota("hermandad"),
    AcceptResurrect = anota("revivir"), GetCorpseRecoveryDelay = function() return 0 end,
    ResurrectGetOfferer = function() return "Sanadora" end, UnitAffectingCombat = function() return false end,
    PlayerCanTeleport = function() return true end,
    C_FriendList = { IsFriend = function() return false end, GetFriendInfo = function(n) return n == "Amiga" and {} or nil end },
    C_SummonInfo = { ConfirmSummon = anota("invocar"), GetSummonConfirmSummoner = function() return "Brujo" end, GetSummonConfirmAreaName = function() return "Orgrimmar" end },
  }, function()
    FIRE_EVENT("DUEL_REQUESTED", "Extraño")
    FIRE_EVENT("DUEL_REQUESTED", "Amiga")
    FIRE_EVENT("PARTY_INVITE_REQUEST", "Amiga")
    FIRE_EVENT("PARTY_INVITE_REQUEST", "Extraño")
    FIRE_EVENT("GUILD_INVITE_REQUEST", "Extraño", "Los Otros")
    FIRE_EVENT("CONFIRM_SUMMON")
    FIRE_EVENT("RESURRECT_REQUEST", "Sanadora")
    RUN_TIMERS(2)
  end)
  REVISA(hecho.duelo == 1, "no rechazó solo el duelo del extraño (" .. tostring(hecho.duelo) .. ")")
  REVISA(hecho.aceptar == 1 and hecho.rechazar == 1, "no entró al grupo de la amiga y rechazó el del extraño")
  REVISA(hecho.hermandad == 1, "no rechazó la invitación a la hermandad")
  REVISA(hecho.invocar == 1, "no tomó la invocación")
  REVISA(hecho.revivir == 1, "no tomó la resurrección")
  REVISA(dijo("Rechacé el duelo de Extraño") and dijo("Entré al grupo de Amiga"), "no lo dijo en el chat")
  for _, k in ipairs({ "declineDuels", "declinePartyStrangers", "acceptPartyFriends", "declineGuildInvites", "acceptSummon", "acceptResurrect" }) do
    N.Set("qol", k, false)
  end
  REVISA(not Ca.Escuchando("DUEL_REQUESTED"), "apagados, sigue escuchando los duelos")
end)

PASO("qol: texto instantáneo, botín rápido y errores del combate", function()
  local cvars = { instantQuestText = "0", autoLootDefault = "1" }
  local tomadas = {}
  local tipos = {}
  con(_G, {
    C_CVar = { GetCVar = function(n) return cvars[n] end, SetCVar = function(n, v) cvars[n] = v end },
    GetNumLootItems = function() return 3 end, LootSlot = function(i) tomadas[#tomadas + 1] = i end,
    LE_GAME_ERR_OUT_OF_RANGE = 51, LE_GAME_ERR_OUT_OF_RAGE = 52,
    UIErrorsFrame = { SetMessageTypeEnabled = function(_, t, si) tipos[t] = si end },
  }, function()
    Ca.Estado().instantPrev = nil
    MC.Juego.AplicarTexto()
    REVISA(cvars.instantQuestText == "1" and Ca.Estado().instantPrev == "0", "el texto instantáneo no se puso o no guardó el tuyo")
    N.Set("qol", "instantQuestText", false)
    REVISA(cvars.instantQuestText == "0" and Ca.Estado().instantPrev == nil, "al apagarlo no volvió el tuyo")
    N.Set("qol", "instantQuestText", true)
    FIRE_EVENT("LOOT_READY", true)
    REVISA(#tomadas == 3, "el botín rápido no tomó todo (" .. #tomadas .. ")")
    N.Set("qol", "hideErrors", true)
    REVISA(tipos[51] == false and tipos[52] == false, "no calló los avisos rojos")
    N.Set("qol", "hideErrors", false)
    REVISA(tipos[51] == true and tipos[52] == true, "al apagarlo no volvieron los avisos")
  end)
end)

PASO("qol: tu libro de hechizos lo lee Alfa (el rango más alto)", function()
  local libro = { { id = 1, n = "Golpe", r = "Rango 1" }, { id = 2, n = "Golpe", r = "Rango 3" }, { id = 3, n = "Grito", r = "Rango 2" } }
  con(_G, {
    C_SpellBook = { GetNumSpellBookSkillLines = function() return 1 end,
      GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #libro } end,
      GetSpellBookItemInfo = function(k) return { spellID = libro[k].id, itemType = Enum.SpellBookItemType.Spell } end },
    C_Spell = { GetSpellName = function(id) for _, x in ipairs(libro) do if x.id == id then return x.n end end end,
      GetSpellSubtext = function(id) for _, x in ipairs(libro) do if x.id == id then return x.r end end end },
  }, function()
    local t = MC.LibroDeHechizos()
    REVISA(t.Golpe and t.Golpe.id == 2 and t.Grito and t.Grito.id == 3, "no dio el rango más alto de cada hechizo")
  end)
end)

PASO("R57: con las bolsas llenas no toma una misión que te da un objeto; y dice el tiempo", function()
  N.Set("comodidades", "misiones", true)
  local soloRuta = N.Ajuste("ruta.soloRuta")
  N.Set("ruta", "soloRuta", false)
  local aceptadas = 0
  local llenas = {}
  for i = 1, 16 do llenas[i] = { id = 900 + i, q = 1 } end
  bolsas(llenas)
  local datos = { [5001] = { entregaObj = { 7777 }, limite = 0 }, [5002] = { entregaObj = {}, limite = 900 } }
  local q = 5001
  con(_G, {
    GetQuestID = function() return q end, QuestGetAutoAccept = function() return false end,
    AcceptQuest = function() aceptadas = aceptadas + 1 end, QuestFlagsPVP = function() return false end,
    QuestIsDaily = function() return false end, QuestIsWeekly = function() return false end,
    GetTitleText = function() return "La del objeto" end,
    AlfaDatos = setmetatable({ Mision = function(x) return datos[x] end, Listo = function() return true end }, { __index = AlfaDatos }),
  }, function()
    MC.Misiones.Detalle()
    REVISA(aceptadas == 0, "con las bolsas llenas tomó una misión que da un objeto")
    REVISA(dijo("tus bolsas están llenas"), "no dijo por qué no la tomó")
    bolsas({})
    MC.Misiones.Dejadas[q] = nil
    MC.Misiones.Detalle()
    REVISA(aceptadas == 1, "con espacio no la tomó")
    -- La que lleva tiempo: lo dice al entrar a la bitácora.
    q = 5002
    impreso = {}
    MC.Misiones.Detalle()
    con(C_QuestLog, { GetTimeAllowed = function() return 900, 0 end }, function() FIRE_EVENT("QUEST_ACCEPTED", 5002) end)
    REVISA(dijo("lleva tiempo") and dijo("15 min"), "no dijo el tiempo de la misión: " .. tostring(impreso[#impreso]))
  end)
  N.Set("comodidades", "misiones", false)
  N.Set("ruta", "soloRuta", soloRuta)
end)

PASO("R35/R36: la posición se espacia sin nadie que la oiga; el costo por tipo", function()
  local R = MN.Red
  REVISA(R.Ritmo() == R.ENVIO, "al entrar la posición no sale cada " .. R.ENVIO .. " s")
  NOW = NOW + R.SOLO_TRAS + 1
  REVISA(R.Ritmo() == R.SOLO_ENVIO, "sin oír a nadie en 10 min la posición no se espació")
  R.OirLobo()
  REVISA(R.Ritmo() == R.ENVIO, "al oír a alguien no volvió a " .. R.ENVIO .. " s")
  R.OlvidarCosto()
  local F = N.FaccionLetra and N.FaccionLetra() or "H"
  N.Set("manada", "compartir", true)
  FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", "1P|1453|40.00|50.00|20|WARRIOR|^2|~" .. F, "GUILD", "Ana-Reino", "", "", 0, "")
  FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", "1P|1453|41.00|50.00|20|WARRIOR|^2|~" .. F, "GUILD", "Ana-Reino", "", "", 0, "")
  local c = R.Costo()
  local p
  for _, x in ipairs(c.llegan) do if x.tipo == "P" then p = x end end
  REVISA(p and p.n == 2 and p.bytes > 20, "el costo de lo que llega no cuenta las 2 posiciones")
end)

PASO("O52: con la guarida recién confirmada no se lee otro GUID", function()
  local Gu = MN.Guaridas
  local leidos = 0
  con(_G, { UnitExists = function() return true end, UnitIsPlayer = function() return false end,
    UnitGUID = function() leidos = leidos + 1 return "Creature-0-1-2-77-3000-0001" end }, function()
    local U = MN.U
    con(U, { MiPosicion = function() return 1453, 40, 40 end, EnInstancia = function() return false end }, function()
      Gu.Ver(77)
      Gu.Ver(77)
      leidos = 0
      for _ = 1, 5 do Gu.LeerUnidad("mouseover") end
      REVISA(leidos == 0, "con la guarida recién confirmada leyó " .. leidos .. " GUID")
      NOW = NOW + 11
      Gu.LeerUnidad("mouseover")
      REVISA(leidos == 1, "pasados 10 s no volvió a mirar")
    end)
  end)
end)

PASO("C52: un tramo sin lugar se salta", function()
  local v = { tramo = 1, origen = { c = 1, wx = 0, wy = 0 }, paradas = {
    { nombre = "Sin lugar" },                       -- tramo 1: sin posición
    { nombre = "B", c = 1, wx = 100, wy = 0 },     -- tramo 2: de «Sin lugar» a B, sin lugar
    { nombre = "C", c = 1, wx = 200, wy = 0 },     -- tramo 3: de B a C
  } }
  local k, f = MC.VueloDondeVoy(v, { c = 1, wx = 150, wy = 2 })
  REVISA(k == 3 and f and f > 0.4 and f < 0.6, "no supo que vas en el tramo 3 (dio " .. tostring(k) .. ")")
  REVISA(MC.VueloDondeVoy({ tramo = 1, origen = {}, paradas = { { nombre = "X" } } }, { c = 1, wx = 0, wy = 0 }) == nil, "sin ningún tramo con lugar no dio nil")
end)

PASO("O35: SPELL_UPDATE_COOLDOWN solo con recargas largas corriendo", function()
  local Rg = MCb.Recargas
  Rg.Pintar()
  REVISA(not Rg.Oyendo(), "sin recargas largas escucha SPELL_UPDATE_COOLDOWN")
  N.Set("combate", "recargas", true)
  con(MCb, { NombreHechizo = function() return "Grito" end }, function()
    con(_G, { C_Spell = setmetatable({ GetSpellCooldown = function() return { startTime = NOW, duration = 120, isActive = true } end }, { __index = C_Spell }) }, function()
      Rg.Revisar(12345)
      REVISA(Rg.Oyendo(), "con una recarga larga no escucha SPELL_UPDATE_COOLDOWN")
    end)
  end)
  NOW = NOW + 200
  Rg.Pintar()
  REVISA(not Rg.Oyendo(), "al volver la recarga sigue escuchando")
end)

PASO("O39: la barra de información solo se acomoda si algo cambió", function()
  local I = MC.Info
  N.Set("comodidades", "info", true)
  RUN_TIMERS(1)
  local antes = I.acomodos
  I.Actualizar()
  I.Actualizar()
  REVISA(I.acomodos == antes, "sin cambios se volvió a acomodar (" .. (I.acomodos - antes) .. ")")
  I.Actualizar(true)
  REVISA(I.acomodos == antes + 1, "al forzarlo no se acomodó")
  N.Set("comodidades", "info", false)
end)

PASO("R51: un clic de Curación sin hechizo avisa con «Elegir otro»", function()
  local d = MCu.Datos()
  local mapaAntes = d.mapa
  d.mapa = { ["2"] = { t = "spell", id = 2050 } }
  local sabe = true
  local avisos = {}
  con(MCu, { SabeEntrada = function(e) if type(e) == "table" and e.t == "spell" then return sabe end end,
    NombreHechizo = function() return "Sanar" end }, function()
    con(K, { Aviso = function(o) avisos[#avisos + 1] = o end }, function()
      MCu.OlvidarSabidas()
      MCu.RevisarPerdidos()
      REVISA(#avisos == 0, "avisó la primera vez (sin saber lo de antes)")
      sabe = false
      MCu.RevisarPerdidos()
    end)
  end)
  local a = avisos[1]
  REVISA(a and tostring(a.texto):find("Sanar", 1, true) and a.acciones and a.acciones[1], "no avisó del clic derecho sin hechizo con su botón")
  d.mapa = mapaAntes
end)

PASO("U26: en combate queda en espera y se abre al terminar", function()
  local Li = MCu.Listos
  local mostrado = 0
  con(Li, { Mostrar = function() if InCombatLockdown() then return false end mostrado = mostrado + 1 return true end }, function()
    local combate = InCombatLockdown
    InCombatLockdown = function() return true end
    impreso = {}
    MCu.MostrarListosLuego()
    REVISA(mostrado == 0 and dijo("Lo abro en cuanto termine la pelea"), "en combate no lo dejó en espera ni lo dijo")
    InCombatLockdown = combate
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
    RUN_TIMERS(2)
    REVISA(mostrado == 1, "al terminar la pelea no lo abrió")
  end)
end)

PASO("U32/U38: el subtítulo de Lya, sus lecciones nuevas y «Lo nuevo» de la 1.4.8", function()
  local sub = ML.L["Tu loba compañera: consejos, ánimo y siempre a tu lado."]
  REVISA(#sub <= 60 + 4 and sub:sub(-1) == ".", "el subtítulo de Lya pasa de 60 letras o no cierra con punto")
  for _, id in ipairs({ "conseguir", "mapaDentro", "podio", "nivel", "pantallas", "acomodar", "modo", "perfiles", "calma" }) do
    REVISA(ML.Guia.Pregunta(id), "Lya no enseña «" .. id .. "»")
  end
  local Ly = rawget(_G, "AlfaLya")
  local de148 = Ly and Ly.LoNuevoTodos and Ly.LoNuevoTodos("1.4.8") or {}
  REVISA(#de148 >= 3, "«Lo nuevo» de la 1.4.8 trae " .. #de148 .. " puntos")
end)

ceder(false)
N.Imprimir = imprimirReal

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
