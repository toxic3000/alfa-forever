-- Prueba de la 1.9.1 (mejora 47): lo de comercio y comodidades que ninguna escena nombraba.
--   ListaCuenta (lo que ya tienen tus otros personajes), RecetasVerde (la receta que pasa a verde) y Peticiones
--   (invocaciones, resurrecciones, grupos, hermandades y duelos).
PRUEBA_AREA("1.9.1 comercio y peticiones")
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Co = NS_OF("Alfa_Comercio")
local pelea = false
InCombatLockdown = function() return pelea end

PASO("ListaCuenta: quién lo tiene, de más a menos, y con el ajuste apagado nada", function()
  local lista = { { nombre = "Alt", bolsas = 2 }, { nombre = "Lobato", bolsas = 1, banco = 2, equipo = 1 }, { nombre = "Vacío", bolsas = 0 },
    { nombre = "Beta", bolsas = "2" }, { banco = 1 } }
  CON(_G, { AlfaBolsas = { QuienTiene = function(id) return id == 7 and lista or nil end } }, function()
    REVISA(Co.TienesOtros(7) == 9, "suma mal: " .. tostring(Co.TienesOtros(7)))
    local t = Co.TextoOtros(7)
    REVISA(t == "Lobato: 4 · Alt: 2 · 2 más", "texto: " .. tostring(t))
    REVISA(Co.TextoOtros(7, 9):find("Beta: 2 · ?: 1", 1, true), "con lugar para todos: " .. tostring(Co.TextoOtros(7, 9)))
    REVISA(Co.TextoTienes({ id = 7, tienes = 5, necesita = 12 }):find("^Tienes 5 de 12 · Lobato: 4"), "lo tuyo y lo de los demás")
    REVISA(Co.TextoTienes({ id = 8 }) == "Tienes 0 de 0", "sin nadie: " .. Co.TextoTienes({ id = 8 }))
    REVISA(Co.TienesOtros(nil) == 0 and Co.TienesOtros("7") == 0 and Co.TextoOtros(8) == nil, "un id raro")
    N.PonerAjuste("comercio.listaCuenta", false)
    REVISA(Co.TienesOtros(7) == 0 and Co.TextoOtros(7) == nil, "apagado y sigue contando")
    N.PonerAjuste("comercio.listaCuenta", nil)
  end)
  CON(_G, { AlfaBolsas = { QuienTiene = function() error("roto") end } }, function() REVISA(Co.TienesOtros(7) == 0, "Bolsas truena y se lo pasa a la lista") end)
  CON(_G, { AlfaBolsas = CON_NADA }, function() REVISA(Co.TienesOtros(7) == 0 and Co.TextoOtros(7) == nil, "sin Bolsas") end)
end)

PASO("RecetasVerde: avisa una vez, y dice cuál sigue", function()
  local avisos, rango = {}, 100
  local catalogo = { [164] = { [501] = { n = "Espada", o = 9001 }, [502] = { n = "Yelmo", o = 9002 } } }
  local baratas = { { o = 9001, color = 1, chance = 1 }, { o = 9003, color = 2, chance = 0.9 }, { o = 9004, color = 1, chance = 0.2 }, { o = 9005, color = "guia", chance = 0.8 } }
  CON(K, { Aviso = function(o) avisos[#avisos + 1] = o end }, function()
    CON(Co, { Catalogo = function() return catalogo end, Colores = function() return 100, 140 end, NombreObjeto = function(id) return "obj" .. id end,
      Oficios = { MasBarata = function() return baratas end, Habilidad = function(l) return l == 164 and rango or nil end } }, function()
      Co.OlvidarVerdes()
      REVISA(Co.RecetaSiguiente(164, 100, 9001).o == 9005, "la que sigue no es la más barata con puntos seguros")
      baratas = nil
      REVISA(Co.RecetaSiguiente(164, 100) == nil, "sin lista inventó una")
      baratas = { { o = 9005, chance = 1 } }
      -- (con la ventana abierta: solo la que fabricaste hace poco)
      Co.AlCambiarColores(164, { [501] = 1 }, { [501] = { d = 2, n = "Espada", s = 120, o = 9001 } })
      REVISA(#avisos == 0, "avisó de una que no estás haciendo")
      Co.AnotarFabricada(501) Co.AnotarFabricada(nil) Co.AnotarFabricada(SECRETO(502)) Co.AnotarFabricada(12345)
      Co.AlCambiarColores(164, { [501] = 1, [502] = 1 }, { [501] = { d = 1 }, [502] = { d = 2 } })
      REVISA(#avisos == 0, "avisó sin que cambiara a verde, o de un hechizo secreto")
      Co.AlCambiarColores(164, { [501] = 1 }, { [501] = { d = 2, n = "Espada", s = 120, o = 9001 } })
      REVISA(#avisos == 1 and avisos[1].texto:find("Espada", 1, true) and avisos[1].texto:find("obj9005", 1, true), "el aviso: " .. tostring(avisos[1] and avisos[1].texto))
      Co.AlCambiarColores(164, { [501] = 1 }, { [501] = { d = 2, n = "Espada", s = 121, o = 9001 } })
      REVISA(#avisos == 1, "lo repitió")
      Co.AlCambiarColores(164, nil, nil)
      -- (con la ventana cerrada: tu habilidad cruza el verde, que empieza en 120)
      Co.OlvidarVerdes()
      rango = 119 Co.RevisarVerdes()
      FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 502)
      pelea = true rango = 120 Co.RevisarVerdes()
      REVISA(#avisos == 1, "avisó en plena pelea")
      pelea = false Co.RevisarVerdes()
      REVISA(#avisos == 2 and avisos[2].id == "comercio.verde.502", "con la ventana cerrada no avisó: " .. #avisos)
      -- (lo de hace más de diez minutos ya no importa)
      Co.OlvidarVerdes()
      rango = 119 Co.RevisarVerdes() Co.AnotarFabricada(502)
      NOW = NOW + 700
      rango = 125 Co.RevisarVerdes()
      REVISA(#avisos == 2, "avisó de una receta que ya dejaste")
      N.PonerAjuste("comercio.avisoVerde", false)
      REVISA(Co.AvisarVerde(164, 501, "Espada", 120) == false and #avisos == 2, "apagado y avisó")
      N.PonerAjuste("comercio.avisoVerde", nil)
      REVISA(Co.AvisarVerde(164, nil) == false, "avisó sin receta")
      Co.OlvidarVerdes()
    end)
  end)
end)

local Cm = NS_OF("Alfa_Comodidades")
local Pe, Ca = Cm.Peticiones, Cm.Calidad
local hecho = {}
local function anota(que, r) return function() hecho[#hecho + 1] = que return r end end
local function hizo(que) local n = 0 for _, x in ipairs(hecho) do if x == que then n = n + 1 end end hecho = {} return n end
local mayus, combate, amigos = false, {}, {}
Ca.Mayus = function() return mayus end
UnitAffectingCombat = function(u) return combate[u] or false end
C_FriendList = { IsFriend = function(g) return g == "Player-1-A" end, GetFriendInfo = function(n) return amigos[n] and {} or nil end }
C_BattleNet = { GetGameAccountInfoByGUID = function(g) return g == "Player-1-B" and {} or nil end }
IsGuildMember = function(g) return g == "Player-1-H" end
C_GuildInfo = { MemberExistsByName = function(n) return n == "Hermano" end }
StaticPopup_Hide = function(cual) hecho[#hecho + 1] = "cierra " .. cual end
local function prende(clave, si) N.PonerAjuste("qol." .. clave, si) TIEMPO(1) hecho = {} end

PASO("Peticiones: quién es amigo", function()
  amigos = { Ana = true }
  REVISA(Pe.EsAmigo("Zeta", "Player-1-A") and Pe.EsAmigo(nil, "Player-1-B") and Pe.EsAmigo("Zeta", "Player-1-H"), "por su identificador")
  REVISA(Pe.EsAmigo("Ana") and Pe.EsAmigo("Ana-Reino") and Pe.EsAmigo("Hermano-Reino"), "por su nombre, con o sin reino")
  REVISA(not Pe.EsAmigo("Zeta", "Player-1-Z") and not Pe.EsAmigo(nil) and not Pe.EsAmigo("") and not Pe.EsAmigo(SECRETO("Ana")), "un desconocido o un nombre secreto pasó por amigo")
end)
PASO("Peticiones: la invocación", function()
  C_SummonInfo = { ConfirmSummon = anota("invocado"), GetSummonConfirmSummoner = function() return "Ana" end, GetSummonConfirmAreaName = function() return "Orgrimmar" end }
  local puede = true
  PlayerCanTeleport = function() return puede end
  prende("acceptSummon", false)
  FIRE_EVENT("CONFIRM_SUMMON") TIEMPO(1)
  REVISA(hizo("invocado") == 0 and not Ca.Escuchando("CONFIRM_SUMMON"), "apagada y escucha")
  prende("acceptSummon", true)
  FIRE_EVENT("CONFIRM_SUMMON") TIEMPO(1)
  REVISA(hecho[1] == "invocado" and hecho[2] == "cierra CONFIRM_SUMMON", "no la tomó o dejó el cuadro: " .. table.concat(hecho, ","))
  hecho = {}
  combate.player = true FIRE_EVENT("CONFIRM_SUMMON") combate.player = nil
  mayus = true FIRE_EVENT("CONFIRM_SUMMON") mayus = false
  puede = false FIRE_EVENT("CONFIRM_SUMMON") puede = true
  REVISA(hizo("invocado") == 0, "la tomó en pelea, con Mayús o sin poder moverte")
  C_SummonInfo.ConfirmSummon = function() error("no") end
  FIRE_EVENT("CONFIRM_SUMMON") TIEMPO(1)
  REVISA(#hecho == 0, "cerró el cuadro sin haberla tomado")
  prende("acceptSummon", nil)
end)
PASO("Peticiones: la resurrección espera al cuerpo y no toma la de otro", function()
  local ofrece, espera, duro = "Ana", 0, false
  AcceptResurrect = anota("revivido")
  ResurrectGetOfferer = function() return ofrece end
  GetCorpseRecoveryDelay = function() return espera end
  C_GameRules = { IsHardcoreActive = function() return duro end }
  prende("acceptResurrect", true)
  Pe.AlResucitar(nil, "Ana")
  REVISA(hizo("revivido") == 1, "sin espera no la tomó")
  combate.Ana = true Pe.AlResucitar(nil, "Ana") combate.Ana = nil
  duro = true Pe.AlResucitar(nil, "Ana") duro = false
  mayus = true Pe.AlResucitar(nil, "Ana") mayus = false
  Pe.AlResucitar(nil, SECRETO("Ana")) Pe.AlResucitar(nil, nil)
  REVISA(hizo("revivido") == 0, "la tomó con quien revive en pelea, en Hardcore, con Mayús o sin saber quién")
  espera = 5 Pe.AlResucitar(nil, "Ana")
  REVISA(hizo("revivido") == 0, "no esperó al cuerpo")
  espera, ofrece = 0, "Beto" TIEMPO(7)
  REVISA(hizo("revivido") == 0, "tomó la de otro con lo que decidió antes")
  espera, ofrece = 5, "Ana" Pe.AlResucitar(nil, "Ana") espera = 0 FIRE_EVENT("PLAYER_ALIVE") TIEMPO(7)
  REVISA(hizo("revivido") == 0, "ya vivías y la tomó")
  espera = 5 Pe.AlResucitar(nil, "Ana") espera = 0 TIEMPO(7)
  REVISA(hizo("revivido") == 1, "pasada la espera no la tomó")
  prende("acceptResurrect", nil)
end)
PASO("Peticiones: el grupo, la hermandad y el duelo", function()
  AcceptGroup, DeclineGroup, DeclineGuild, CancelDuel = anota("entra"), anota("rechaza"), anota("sinHermandad"), anota("sinDuelo")
  local cola = false
  WillAcceptInviteRemoveQueues = function() return cola end
  local cuadro = {}
  StaticPopup_FindVisible = function() return cuadro end
  prende("acceptPartyFriends", true) prende("declinePartyStrangers", false)
  FIRE_EVENT("PARTY_INVITE_REQUEST", "Ana", false, false, false, false, false, "Player-1-Z") TIEMPO(1)
  REVISA(hecho[1] == "entra" and hecho[2] == "cierra PARTY_INVITE" and cuadro.inviteAccepted == 1, "la amiga: " .. table.concat(hecho, ","))
  hecho = {}
  FIRE_EVENT("PARTY_INVITE_REQUEST", "Zeta", false, false, false, false, false, "Player-1-Z")
  REVISA(#hecho == 0, "contestó a un desconocido sin que lo pidieras")
  REVISA(Pe.RespuestaGrupo("Ana", nil, true) == nil, "aceptó una revisión de rol")
  cola = true REVISA(Pe.RespuestaGrupo("Ana") == nil, "te sacó de una cola") cola = false
  mayus = true REVISA(Pe.RespuestaGrupo("Ana") == nil, "con Mayús no preguntó") mayus = false
  prende("declinePartyStrangers", true)
  FIRE_EVENT("PARTY_INVITE_REQUEST", "Zeta", false, false, false, false, false, "Player-1-Z")
  REVISA(hizo("rechaza") == 1, "no rechazó al desconocido")
  prende("acceptPartyFriends", false)
  REVISA(Pe.RespuestaGrupo("Ana") == nil, "rechazó a una amiga")
  prende("declinePartyStrangers", nil) prende("acceptPartyFriends", nil)
  prende("declineGuildInvites", true) prende("declineDuels", true)
  GuildInviteFrame = CreateFrame("Frame", nil, UIParent) GuildInviteFrame:SetSize(5, 5) GuildInviteFrame:Show()
  FIRE_EVENT("GUILD_INVITE_REQUEST", "Ana", "Los Lobos")
  REVISA(hizo("sinHermandad") == 0, "rechazó la hermandad de una amiga")
  FIRE_EVENT("GUILD_INVITE_REQUEST", "Zeta", "Los Otros") TIEMPO(1)
  REVISA(hizo("sinHermandad") == 1 and not GuildInviteFrame:IsShown(), "la hermandad de un desconocido")
  FIRE_EVENT("DUEL_REQUESTED", "Hermano")
  REVISA(hizo("sinDuelo") == 0, "rechazó el duelo de un hermano")
  FIRE_EVENT("DUEL_REQUESTED", "Zeta") TIEMPO(1)
  REVISA(hecho[1] == "sinDuelo" and hecho[2] == "cierra DUEL_REQUESTED", "el duelo de un desconocido: " .. table.concat(hecho, ","))
  prende("declineGuildInvites", nil) prende("declineDuels", nil)
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
