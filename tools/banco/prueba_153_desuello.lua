-- Prueba de la 1.5.3 (equipo A): la caza completa de Desuello.
--
-- Pendientes de la 1.5.2 (docs/notas-1.5.2/desuello.md):
--   1. «Subir Desuello» mandaba la flecha a un solo coto. Ahora arma una vuelta
--      de caza por varios cotos de la zona, en un orden corto, y la flecha pasa
--      de uno a otro (al desollar unas cuantas, si el coto está vacío o con un
--      clic en la flecha). Se puede parar.
--   2. Las bestias propias de Forever (PNJ >= 200000) no estaban en las bases:
--      «Alfa aprende Forever» ahora guarda su tipo, su nivel, su rango y si las
--      desollaste (el botín que abres justo después de tu hechizo de Desuello),
--      la manada lo comparte, y Subir Desuello las suma a sus zonas.
--   3. Al subir Desuello, un aviso si la zona donde cazas ya casi no te da
--      puntos o si hay otra mejor (como el de Minería), con «Llévame».
-- Con el código de antes falla en los pasos 1, 2, 3 y 4.
PRUEBA_AREA("1.5.3 desuello")
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local AD = AlfaDatos
local Ap = N.Aprende
local Rc = NS_OF("Alfa_Recoleccion")
local R, Ll, De = Rc.R, Rc.Llevar, Rc.Desuello
local MN = NS_OF("Alfa_Manada")
local Ma = MN and MN.Aprende

local function alfaDatos()
  if not AD then return false end
  if AD.Listo() then return true end
  return AD.Cargar() and true or false
end
REVISA(alfaDatos(), "no se cargaron los datos de Alfa")

-- La flecha de mentiras: lo que se le pide y a dónde apunta ahora.
local actual, destinos = nil, {}
local viaje = {
  Destino = function(m, x, y, e) actual = { m = m, x = x, y = y, e = e } destinos[#destinos + 1] = actual return actual end,
  DestinoActual = function() return actual end,
  Soltar = function() actual = nil end,
}
local pos = {}
local function conCazador(hab, nivel, fn)
  CON(R, { LeerOficio = function(o) return o == 393 and hab or nil end, HabilidadesListas = function() return true end }, function()
    CON(N.Cliente, { Jugador = function() return { level = nivel, faction = "Alliance" } end,
      PosicionJugador = function() return pos.c, pos.x, pos.y end }, function()
      CON(N.Viaje, viaje, fn)
    end)
  end)
end
local function en(co) pos.c, pos.x, pos.y = co.c, co.wx, co.wy end

PASO("1: Subir Desuello arma una vuelta por varios cotos y la flecha los sigue", function()
  REVISA(De and type(De.Vuelta) == "function" and type(De.Cotos) == "function", "no hay vuelta de caza (De.Vuelta / De.Cotos)")
  if not (De and De.Vuelta and De.Cotos) then return end
  conCazador(1, 6, function()
    local ok = De.Llevar()
    REVISA(ok == true, "Subir Desuello no salió bien")
    local v = De.Vuelta()
    REVISA(v and v.guiando and #v.cotos >= 3, "la vuelta no tiene varios cotos: " .. tostring(v and #v.cotos))
    if not (v and #v.cotos >= 2) then return end
    -- Separados, en la misma zona y con criaturas.
    for i, a in ipairs(v.cotos) do
      REVISA(a.n >= 1 and a.x > 0 and a.x < 100, "un coto sin criaturas o fuera del mapa")
      for j = i + 1, #v.cotos do
        local b = v.cotos[j]
        if a.wx and b.wx and a.c == b.c then
          local d = math.sqrt((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2)
          REVISA(d >= De.VUELTA_SEPARA - 1, ("dos cotos casi en el mismo lugar (%d yd)"):format(d))
        end
      end
    end
    REVISA(actual and actual.m == v.mapa and actual.e:find("Coto 1 de", 1, true), "la flecha no va al primer coto: " .. tostring(actual and actual.e))
    REVISA(De.ultima and De.ultima.texto:find("vuelta por", 1, true), "el aviso no explica la vuelta: " .. tostring(De.ultima and De.ultima.texto))
    -- Llegas al primero y desuellas (con tu hechizo de verdad: Alfa aprende lo oye).
    en(v.cotos[1])
    De.Vigilar()
    REVISA(v.llegada ~= nil, "al llegar al coto no se dio cuenta")
    for i = 1, De.PIELES do FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-" .. i, 8613) end
    REVISA(v.pieles == De.PIELES, "no contó las pieles del coto: " .. tostring(v.pieles))
    local antes = actual
    De.Vigilar()
    REVISA(v.siguiente == 2 and actual ~= antes and actual.e:find("Coto 2 de", 1, true), "tras desollar no pasó al siguiente coto")
    -- Clic en la flecha: salta al siguiente.
    REVISA(N.Viaje.OtroLugar == De.Gancho and De.Gancho.disponible(), "el clic en la flecha no salta de coto")
    De.Gancho.ir()
    REVISA(v.siguiente == 3, "el clic en la flecha no pasó al coto 3")
    -- Un coto vacío: llegas, nadie que desollar ni pelear en un buen rato.
    en(v.cotos[3])
    De.Vigilar()
    v.ultimaPiel = GetTime() - De.SIN_PIELES - 1
    De.Vigilar()
    REVISA(v.siguiente == (3 % #v.cotos) + 1, "un coto vacío no pasó al siguiente")
    -- La flecha pasa a otra cosa: la vuelta se suelta sola.
    actual = { m = 1, x = 1, y = 1, e = "otra cosa" }
    De.Vigilar()
    REVISA(not v.guiando, "con la flecha en otra cosa la vuelta sigue guiando")
    REVISA(N.Viaje.OtroLugar ~= De.Gancho, "la vuelta no soltó el clic de la flecha")
    -- Y se puede parar: /alfa recoleccion parar
    De.Llevar({ silencio = true })
    REVISA(De.Vuelta().guiando, "no volvió a empezar")
    SlashCmdList.ALFA("recoleccion parar")
    REVISA(not De.Vuelta().guiando and actual == nil, "/alfa recoleccion parar no paró la vuelta ni soltó la flecha")
  end)
end)

-- Una criatura de Forever delante, en Dun Morogh (donde está el lobo 1131).
local LUG = (AD and AD.Mundo(1131) or {})[1] or { c = 0, wx = -5600, wy = -500 }
local NPC, NOMBRE, TIPO, NIVEL, CLASE = nil, nil, nil, nil, "normal"
local mundo = {
  UnitGUID = function(u) if u == "target" or u == "mouseover" or u == "npc" then return NPC end return "Player-1-00000001" end,
  UnitName = function() return NOMBRE end,
  UnitIsPlayer = function() return false end,
  CheckInteractDistance = function() return true end,
  InCombatLockdown = function() return false end,
  UnitAffectingCombat = function() return false end,
  IsInInstance = function() return false end,
  UnitCreatureType = function() if TIPO == nil then return nil end return type(TIPO) == "number" and "Bicho" or TIPO, TIPO end,
  UnitLevel = function() return NIVEL end,
  UnitClassification = function() return CLASE end,
}
local mapa = {
  GetBestMapForUnit = function() return 1426 end,
  GetPlayerMapPosition = function() return { x = 0.5, y = 0.5, GetXY = function() return 0.5, 0.5 end } end,
  GetWorldPosFromMapPos = function() return LUG.c, { x = LUG.wx, y = LUG.wy, GetXY = function(v) return v.x, v.y end } end,
}
local function enElMundo(fn) CON(_G, mundo, function() CON(C_Map, mapa, fn) end) end
local function guid(id, extra) return "Creature-0-1-2-3-" .. id .. "-" .. (extra or "00AA") end

PASO("2: Alfa aprende las bestias de Forever: tipo, nivel, rango y si se desuellan", function()
  REVISA(Ap and type(Ap.Desollables) == "function" and type(Ap.Criatura) == "function", "Alfa aprende no sabe de criaturas (Ap.Desollables)")
  if not (Ap and Ap.Desollables) then return end
  enElMundo(function()
    NPC, NOMBRE, TIPO, NIVEL = guid(210777), "Lobo de la escarcha", 1, 14
    Ap.AlVerUnidad("target")
    NPC, NIVEL = guid(210777, "00AB"), 16
    Ap.AlVerUnidad("target")
    -- Un humanoide de Forever (no es bestia) que sí desuellas, y otro que no.
    NPC, NOMBRE, TIPO, NIVEL = guid(210779), "Huargo de Forever", 7, 15
    Ap.AlVerUnidad("target")
    NPC, NOMBRE = guid(210780), "Bandido de Forever"
    Ap.AlVerUnidad("target")
    -- Secretos: nada truena y nada se guarda de más.
    NPC, NOMBRE, TIPO, NIVEL = guid(210778), "Oculto", SECRETO(1), SECRETO(20)
    CON(_G, { UnitClassification = function() return SECRETO("normal") end }, function() Ap.AlVerUnidad("target") end)
    -- Desuellas al huargo: tu hechizo y luego su botín.
    FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-9", 8613)
    CON(_G, { GetNumLootItems = function() return 1 end, GetLootSlotLink = function() return "|Hitem:2318::::|h" end,
      GetLootSourceInfo = function() return guid(210779), 1 end }, function() FIRE_EVENT("LOOT_OPENED") end)
    -- Al bandido solo le quitas el botín (sin Desuello).
    CON(_G, { GetNumLootItems = function() return 1 end, GetLootSlotLink = function() return "|Hitem:2589::::|h" end,
      GetLootSourceInfo = function() return guid(210780), 1 end }, function() FIRE_EVENT("LOOT_OPENED") end)
  end)
  local d = Ap.Datos().p
  local lobo = d[210777]
  REVISA(lobo and lobo.ct == 1 and lobo.l1 == 14 and lobo.l2 == 16 and lobo.rk == 0, "no aprendió que el lobo es bestia de nivel 14-16")
  REVISA(d[210779] and d[210779].ds == 1, "desollar al huargo no lo anotó como desollable")
  REVISA(d[210780] and d[210780].ds == nil, "un botín sin Desuello anotó al bandido como desollable")
  REVISA(not (d[210778] and (d[210778].ct or d[210778].l1)), "se guardó algo secreto")
  local i = AD.Info(210777)
  -- (1.5.4: una bestia que solo viste ya no es «desollable»: va por confirmar, prueba_154_caza.lua)
  REVISA(i and i.tipoCriatura == 1 and (i.desollable or i.porConfirmar) and i.fuente == "aprendido", "AlfaDatos.Info no da la bestia aprendida")
  local hay = {}
  for _, c in ipairs(AD.Desollables()) do hay[c.id] = c end
  for _, c in ipairs(AD.DesollablesPorConfirmar and AD.DesollablesPorConfirmar() or {}) do hay[c.id] = hay[c.id] or c end
  REVISA(hay[210777] and hay[210779] and not hay[210780], "AlfaDatos.Desollables no suma las aprendidas (o suma al bandido)")
  REVISA(hay[1131] ~= nil, "AlfaDatos.Desollables perdió las de las bases")
  -- Subir Desuello las cuenta: con 60, nivel 16 te da puntos, y su zona sale.
  if De then
    local fuertes = De.Criaturas(60, 16)
    local esta = false
    for _, c in ipairs(fuertes) do if c.id == 210777 then esta = true end end
    REVISA(esta, "Subir Desuello no cuenta la bestia aprendida")
    local zonas = De.Zonas({ fuertes = { hay[210777] or { id = 210777, nivelMin = 14, nivelMax = 16 } }, flojas = {}, nivel = 16, faccion = "A", sinLugar = true })
    REVISA(zonas[1] and zonas[1].mapa == 1426, "la bestia aprendida no aparece en su zona: " .. tostring(zonas[1] and zonas[1].mapa))
  end
end)

PASO("3: la manada comparte las criaturas (vale con dos lobos)", function()
  REVISA(Ma and Ma.Mensaje, "La Jauría no comparte lo aprendido")
  if not Ma then return end
  local m = Ma.Mensaje("c", 210781, { ct = 1, l1 = 20, l2 = 22, rk = 0, ds = 1 })
  REVISA(m == "1g|c|210781|1|20|22|0|1", "el mensaje de una criatura no es el esperado: " .. tostring(m))
  if not (Ap and Ap.Criatura) then return end
  local campos = { "c", "210781", "1", "20", "22", "0", "1" }
  local r1 = Ma.AlMensaje("Ana-Reino", nil, nil, campos, "GUILD")
  REVISA(r1 == "espera" and not (Ap.Datos().p[210781] and Ap.Datos().p[210781].ct), "un solo lobo bastó para aprender una criatura")
  local r2 = Ma.AlMensaje("Beto-Reino", nil, nil, campos, "GUILD")
  local c = Ap.Criatura(210781)
  REVISA(r2 == "nuevo" and c and c.ct == 1 and c.ds == 1 and c.l2 == 22, "dos lobos no bastaron para aprender la criatura")
  local antes = Ma.diag.malos
  Ma.AlMensaje("Caro-Reino", nil, nil, { "c", "210782", "99", "1", "1", "0", "0" }, "GUILD")
  Ma.AlMensaje("Caro-Reino", nil, nil, { "c", "210782", "1", "30", "20", "0", "0" }, "GUILD")
  REVISA(Ma.diag.malos == antes + 2, "aceptó una criatura con datos sin sentido")
  -- Lo que aprendes tú sale a la hermandad (sin esperar, no es un lugar).
  REVISA(Ma.Mensaje("c", 210777, Ap.Criatura(210777)) ~= nil, "lo aprendido de una criatura no se puede compartir")
end)

PASO("4: al subir Desuello, un aviso si tu zona ya casi no da puntos o hay otra mejor", function()
  REVISA(De and type(De.Cambio) == "function", "no hay aviso al cambiar de color (De.Cambio)")
  if not (De and De.Cambio) then return end
  conCazador(150, 32, function()
    -- Cazabas en Dun Morogh con 60; con 150 ya casi nada te da puntos ahí.
    local info = De.Cambio(60, 150, 1426, 32, "A")
    REVISA(info and info.tipo == "gris" and info.zona.mapa ~= 1426, "no avisa que tu zona ya casi no da puntos: " .. tostring(info and info.tipo))
    -- Sin cambio de nada, nada.
    REVISA(De.Cambio(150, 151, info and info.zona.mapa or 1426, 32, "A") == nil, "avisa sin que nada cambie")
    -- Con el ajuste, el juego lo dice una vez con «Llévame».
    local avisos = {}
    CON(K, { Aviso = function(o) avisos[#avisos + 1] = o return {} end }, function()
      CON(R, { PosicionJugador = function() return 1426 end }, function()
        N.Set("recoleccion", "avisoNuevo", true)
        De.Visto(60)
        De.AlSubir()
      end)
    end)
    local a = avisos[1]
    REVISA(a and a.titulo:find("150", 1, true) and a.acciones and a.acciones[1].texto == "Llévame", "no salió el aviso con «Llévame»")
    if a then
      local llevo
      CON(De, { Llevar = function(op) llevo = op return true end }, function() a.acciones[1].alClic() end)
      REVISA(llevo and llevo.zona == info.zona.mapa, "«Llévame» no lleva a la zona del aviso")
    end
    -- Apagado, nada.
    avisos = {}
    CON(K, { Aviso = function(o) avisos[#avisos + 1] = o return {} end }, function()
      N.Set("recoleccion", "avisoNuevo", false)
      De.Visto(60)
      De.AlSubir()
      N.Set("recoleccion", "avisoNuevo", true)
    end)
    REVISA(#avisos == 0, "con el aviso apagado igual avisó")
  end)
end)

if De and De.Parar then De.Parar(true) end
-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
