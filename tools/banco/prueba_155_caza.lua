-- Prueba de la 1.5.5 (equipo A): la caza sin pendientes.
--
-- Pendientes de la 1.5.3 y la 1.5.4 (docs/notas-1.5.4/caza.md):
--   1. La línea de la vuelta de caza no salía en el minimapa (solo los cotos): ahora sí,
--      recortada a su orilla y sin rehacerse por cada pasito (solo si te moviste un píxel).
--   2. En el mapa del juego, la línea solo salía si sus dos cotos caían dentro del mapa:
--      en el de una zona vecina (o el continente) ahora sale recortada a la orilla.
--   3. No se aprendía «no se desuella»: una bestia de Forever que no se deja quedaba «por
--      confirmar» para siempre. Ahora el error del juego (en dos cuerpos distintos, o dos
--      lobos) la marca y sale de la caza; «tu habilidad es muy baja» no cuenta.
--   4. Sin nombres (el juego aún no los sabe), el aviso no decía qué había en la zona: ahora
--      «bestias de nivel X a Y», se le piden los nombres al juego y el cuadro de cada coto
--      del mapa los dice en cuanto llegan.
--   5. El aviso al cambiar de color no salía si nadie había cargado los datos de Alfa: ahora
--      los carga él (fuera de combate, nunca mientras entras).
--   6. La ficha del trayecto usa la opacidad de tarjeta del Kit (K.OPACIDAD.tarjeta).
-- Con el código de antes falla en los pasos 1, 2, 3, 4 y 5.
PRUEBA_AREA("1.5.5 caza")
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local AD = AlfaDatos
local Ap = N.Aprende
local Pn = N.Pines
local Cl = N.Cliente
local Rc = NS_OF("Alfa_Recoleccion")
local R, Ll, De = Rc.R, Rc.Llevar, Rc.Desuello
local MN = NS_OF("Alfa_Manada")
local Ma = MN and MN.Aprende
local CAPA = "recoleccion.vuelta"

local function alfaDatos()
  if not AD then return false end
  if AD.Listo() then return true end
  return AD.Cargar() and true or false
end
REVISA(alfaDatos(), "no se cargaron los datos de Alfa")

-- La flecha de mentiras y tu lugar.
local actual = nil
local viaje = {
  Destino = function(m, x, y, e) actual = { m = m, x = x, y = y, e = e } return actual end,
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

-- Un mapa del juego de mentiras (como prueba_154_caza / prueba_151_mapa).
local function mapaJuego(id)
  local lienzo = CreateFrame("Frame", nil, UIParent)
  lienzo:SetSize(1000, 600)
  local mapa = CreateFrame("Frame", nil, UIParent)
  mapa.GetMapID = function() return id end
  mapa.GetCanvas = function() return lienzo end
  mapa.GetCanvasScale = function() return 1 end
  mapa.GetGlobalPinScale = function() return 1 end
  mapa.GetGlobalAlpha = function() return 1 end
  mapa.GetPinFrameLevelsManager = function() return { GetValidFrameLevel = function() return 50 end } end
  if Pn._MapaDePrueba then Pn._MapaDePrueba(mapa) end
  TIEMPO(1)
  return mapa, lienzo
end

PASO("1: la línea de la vuelta sale en el minimapa, recortada a su orilla y barata", function()
  if not (De and Pn) then REVISA(false, "falta Subir Desuello o N.Pines") return end
  conCazador(1, 6, function()
    REVISA(De.Llevar({ silencio = true }) == true, "Subir Desuello no salió bien")
    local v = De.Vuelta()
    if not (v and #v.cotos >= 3 and v.cotos[1].wx) then REVISA(false, "la vuelta no tiene varios cotos con su lugar") return end
    local co = v.cotos[1]
    pos.c, pos.x, pos.y = co.c, co.wx + 10, co.wy
    Pn._DibujarMini(true)
    local MM = Pn._Mini()
    local T = MM.trazo
    REVISA(T and T.n >= 1, "la línea de la vuelta no sale en el minimapa: " .. tostring(T and T.n))
    if not (T and T.n >= 1) then return end
    local mm = Minimap
    local mitad = (mm:GetWidth() or 140) / 2
    local _, _, cuadrado = Pn.VistaMinimapa()
    local function largo(x, y) if cuadrado then return math.max(math.abs(x), math.abs(y)) end return math.sqrt(x * x + y * y) end
    for k = 1, T.n do
      local x1, y1, x2, y2 = T[k][1], T[k][2], T[k][3], T[k][4]
      REVISA(largo(x1, y1) <= mitad + 0.01 and largo(x2, y2) <= mitad + 0.01,
        ("un tramo de la línea se sale del minimapa: %.1f,%.1f a %.1f,%.1f (orilla %.1f)"):format(x1, y1, x2, y2, mitad))
    end
    -- Con el minimapa redondo, recortada al círculo.
    CON(_G, { GetMinimapShape = function() return "ROUND" end }, function()
      Pn._DibujarMini(true)
      for k = 1, T.n do
        local x1, y1, x2, y2 = T[k][1], T[k][2], T[k][3], T[k][4]
        REVISA(math.sqrt(x1 * x1 + y1 * y1) <= mitad + 0.01 and math.sqrt(x2 * x2 + y2 * y2) <= mitad + 0.01,
          ("un tramo de la línea se sale del minimapa redondo: %.1f,%.1f a %.1f,%.1f"):format(x1, y1, x2, y2))
      end
      REVISA(T.n >= 1, "en el minimapa redondo no sale la línea")
    end)
    Pn._DibujarMini(true)
    -- Barata: un pasito de menos de un píxel no la rehace; uno largo sí.
    local antes = T.trazos
    pos.x = pos.x + 0.3
    Pn._DibujarMini(false)
    REVISA(T.trazos == antes, "la línea del minimapa se rehace con un pasito de menos de un píxel")
    pos.x = pos.x + 60
    Pn._DibujarMini(false)
    REVISA(T.trazos == antes + 1, "la línea del minimapa no se rehizo al moverte 60 yardas")
    -- Sin moverte, nada.
    Pn._DibujarMini(false)
    REVISA(T.trazos == antes + 1, "la línea del minimapa se rehace sin moverte")
    -- Dos cotos lejos del minimapa (del mismo lado): su tramo no sale.
    Pn.Capa("prueba.155.lejos", { { c = pos.c, wx = pos.x + 3000, wy = pos.y }, { c = pos.c, wx = pos.x + 3500, wy = pos.y + 100 } },
      { mundo = false, minimapa = true, enlaces = "camino" })
    local n0 = T.n
    Pn._DibujarMini(true)
    REVISA(T.n == n0, "un tramo lejos del minimapa se dibuja igual")
    Pn.Limpiar("prueba.155.lejos")
    -- Al parar la vuelta, la línea se va.
    De.Parar(true)
    Pn._DibujarMini(true)
    REVISA(T.n == 0, "al parar la vuelta la línea se queda en el minimapa")
  end)
end)

PASO("2: la línea en el mapa del continente y en el de una zona vecina", function()
  if not Pn then REVISA(false, "falta N.Pines") return end
  local marcos = Cl and Cl.MARCOS_ERA
  local m = marcos and rawget(marcos, 1429)
  if not m then REVISA(false, "el banco no tiene el marco de Elwynn") return end
  -- Dos cotos fuera del mapa de Elwynn, uno a cada lado: su línea lo cruza.
  local medio = (m.top + m.bottom) / 2
  local ancho = m.left - m.right
  Pn.Capa("prueba.155.vecina", {
    { c = m.c, wx = medio, wy = m.left + ancho * 0.2, text = "1" },
    { c = m.c, wx = medio, wy = m.right - ancho * 0.2, text = "2" },
  }, { mundo = true, minimapa = false, enlaces = "camino" })
  local mapa, lienzo = mapaJuego(1429)
  local W = Pn._Mundo()
  REVISA(W.enlaces == 1, "en el mapa de una zona vecina la línea de la vuelta no sale (recortada): " .. tostring(W.enlaces))
  local pines, set = 0, {}
  for _, p in ipairs(Pn.Lista("prueba.155.vecina") or {}) do set[p] = true end
  for k = 1, W.n do if set[W.lista[k].p] then pines = pines + 1 end end
  REVISA(pines == 0, "salen pines que caen fuera del mapa")
  Pn.Limpiar("prueba.155.vecina")
  TIEMPO(1)
  REVISA(Pn._Mundo().enlaces == 0, "la línea se queda al quitar la capa")
  mapa:Hide()
  lienzo:Hide()
  -- En el continente: la vuelta de verdad (cotos y línea).
  if rawget(marcos, 1415) then
    conCazador(1, 6, function()
      De.Llevar({ silencio = true })
      local v = De.Vuelta()
      local mapa2, lienzo2 = mapaJuego(1415)
      local W2 = Pn._Mundo()
      REVISA(v and W2.enlaces == #v.cotos, "en el mapa del continente no sale la línea de la vuelta: " .. tostring(W2.enlaces))
      local cotos = 0
      local set = {}
      for _, p in ipairs(Pn.Lista(CAPA) or {}) do set[p] = true end
      for k = 1, W2.n do if set[W2.lista[k].p] then cotos = cotos + 1 end end
      REVISA(v and cotos == #v.cotos, "en el mapa del continente no salen los cotos: " .. cotos)
      De.Parar(true)
      mapa2:Hide()
      lienzo2:Hide()
    end)
  end
end)

-- Una criatura delante (blanco y ratón), muerta.
local LUG = (AD and AD.Mundo(1131) or {})[1] or { c = 0, wx = -5600, wy = -500 }
local NPC, NOMBRE, TIPO, NIVEL, MUERTA = nil, nil, nil, nil, false
local COMBATE = false
local ERROR_NO = "Esa criatura no se puede desollar (banco)"
local ERROR_BAJA = "Tu habilidad es muy baja (banco)"
local mundo = {
  UnitGUID = function(u) if u == "target" or u == "mouseover" or u == "npc" then return NPC end return "Player-1-00000001" end,
  UnitName = function() return NOMBRE end,
  UnitIsPlayer = function() return false end,
  UnitIsDead = function(u) return (u == "target" or u == "mouseover") and MUERTA end,
  CheckInteractDistance = function() return true end,
  InCombatLockdown = function() return COMBATE end,
  UnitAffectingCombat = function() return COMBATE end,
  IsInInstance = function() return false end,
  UnitCreatureType = function() if TIPO == nil then return nil end return "Bicho", TIPO end,
  UnitLevel = function() return NIVEL end,
  UnitClassification = function() return "normal" end,
  SPELL_FAILED_TARGET_UNSKINNABLE = ERROR_NO,
  SPELL_FAILED_LOW_CASTLEVEL = ERROR_BAJA,
  GetGameMessageInfo = function() return nil end,
}
local cmapa = {
  GetBestMapForUnit = function() return 1426 end,
  GetPlayerMapPosition = function() return { x = 0.5, y = 0.5, GetXY = function() return 0.5, 0.5 end } end,
  GetWorldPosFromMapPos = function() return LUG.c, { x = LUG.wx, y = LUG.wy, GetXY = function(v) return v.x, v.y end } end,
}
local function enElMundo(fn) CON(_G, mundo, function() CON(C_Map, cmapa, fn) end) end
local cuerpos = 0
local function guid(id, otro) return ("Creature-0-1-2-3-%d-%08X"):format(id, otro or 0) end
local function ver(id, tipo, nivel)
  NPC, NOMBRE, TIPO, NIVEL, MUERTA = guid(id), nil, tipo, nivel, false
  Ap.AlVerUnidad("target")
end
-- Intentas desollar un cuerpo nuevo de esa criatura y el juego dice «mensaje».
local function intentar(id, mensaje, mismo)
  if not mismo then cuerpos = cuerpos + 1 end
  NPC, MUERTA = guid(id, cuerpos), true
  FIRE_EVENT("UI_ERROR_MESSAGE", 50, mensaje)
  MUERTA = false
end
local function desollar(id)
  FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-" .. id, 8613)
  CON(_G, { GetNumLootItems = function() return 1 end, GetLootSlotLink = function() return "|Hitem:2318::::|h" end,
    GetLootSourceInfo = function() return guid(id, 999), 1 end }, function() FIRE_EVENT("LOOT_OPENED") end)
end
local function ids(lista) local t = {} for _, c in ipairs(lista or {}) do t[c.id] = c end return t end

PASO("3: Alfa aprende las bestias que no se dejan desollar (y no las confunde con «habilidad muy baja»)", function()
  if not (Ap and De) then REVISA(false, "falta Alfa aprende o Subir Desuello") return end
  REVISA(type(Ap.AlError) == "function", "Alfa no oye el error del juego al desollar (Ap.AlError)")
  local ID = 210951
  enElMundo(function()
    ver(ID, 1, 20)
    REVISA(Ap.EsDesollable(ID) == "quizas", "la bestia vista no quedó por confirmar")
    -- «Tu habilidad es muy baja»: esa sí se desuella.
    intentar(ID, ERROR_BAJA)
    intentar(ID, ERROR_BAJA)
    REVISA(Ap.EsDesollable(ID) == "quizas", "«habilidad muy baja» la marcó como que no se desuella")
    -- Un cuerpo que no se deja: todavía no basta (podría estar ya desollado por otro).
    intentar(ID, ERROR_NO)
    intentar(ID, ERROR_NO, true) -- (el mismo cuerpo otra vez no cuenta)
    REVISA(Ap.EsDesollable(ID) == "quizas", "un solo cuerpo bastó para decir que no se desuella")
    -- En combate, nada.
    COMBATE = true
    intentar(ID, ERROR_NO)
    COMBATE = false
    REVISA(Ap.EsDesollable(ID) == "quizas", "aprendió en combate")
    -- Otro cuerpo distinto: ahora sí.
    intentar(ID, ERROR_NO)
  end)
  REVISA(Ap.EsDesollable(ID) == "no", "dos cuerpos que no se dejan y sigue sin marcarse: " .. tostring(Ap.EsDesollable(ID)))
  REVISA(ids(AD.DesollablesPorConfirmar())[ID] == nil, "la bestia que no se deja sigue por confirmar")
  REVISA(ids(AD.Desollables())[ID] == nil, "la bestia que no se deja cuenta como desollable")
  local i = AD.Info(ID)
  REVISA(i and i.desollable == false and i.porConfirmar == false and i.noSeDesuella == true, "AlfaDatos.Info no dice que no se desuella")
  REVISA(ids(De.Criaturas(100, 22))[ID] == nil, "Subir Desuello aún la cuenta")
  -- Con el nombre del error del juego (GetGameMessageInfo), igual.
  local ID2 = 210952
  enElMundo(function()
    ver(ID2, 1, 20)
    CON(_G, { GetGameMessageInfo = function() return "SPELL_FAILED_TARGET_UNSKINNABLE" end }, function()
      intentar(ID2, "otro texto")
      intentar(ID2, "otro texto")
    end)
  end)
  REVISA(Ap.EsDesollable(ID2) == "no", "no reconoce el error por su nombre (GetGameMessageInfo)")
  -- Lo desollado manda: si al final alguien la desuella, es desollable.
  enElMundo(function() desollar(ID) end)
  REVISA(Ap.EsDesollable(ID) == "si" and ids(AD.Desollables())[ID] ~= nil, "al desollarla no pasó a desollable")
  -- Una criatura de las bases: no se toca.
  enElMundo(function()
    intentar(1131, ERROR_NO)
    intentar(1131, ERROR_NO)
  end)
  REVISA(Ap.EsDesollable(1131) ~= "no", "marcó una criatura de las bases")
  -- El paquete (campo 10 = 2) por confirmar + el juego dice que no: sale de la caza.
  AD.Agregar("pnj_info", "\n299051\t0;20;22;;;;;;1;2\n")
  if AD.OlvidarDerivados then AD.OlvidarDerivados() end
  enElMundo(function()
    intentar(299051, ERROR_NO)
    intentar(299051, ERROR_NO)
  end)
  REVISA(ids(AD.DesollablesPorConfirmar())[299051] == nil, "la del paquete por confirmar sigue en la caza aunque no se deja")
  local i3 = AD.Info(299051)
  REVISA(i3 and not i3.porConfirmar and i3.noSeDesuella, "AlfaDatos.Info de la del paquete no dice que no se desuella")

  -- La manada: sale con «0» y vale con dos lobos.
  if not Ma then REVISA(false, "falta La Jauría (Alfa_Manada/Aprende.lua)") return end
  local msg = Ma.Mensaje("c", ID2, Ap.Criatura(ID2))
  REVISA(msg and msg:sub(-2) == "|0", "el mensaje de la manada no lleva el «no se desuella»: " .. tostring(msg))
  local ID3 = 210953
  local campos = { "c", tostring(ID3), "1", "18", "19", "0", "0" }
  local r1 = Ma.AlMensaje("Ana-Reino", nil, nil, campos, "GUILD")
  REVISA(r1 == "espera" and Ap.EsDesollable(ID3) ~= "no", "un solo lobo bastó para decir que no se desuella")
  local r2 = Ma.AlMensaje("Beto-Reino", nil, nil, campos, "GUILD")
  REVISA(r2 == "nuevo" and Ap.EsDesollable(ID3) == "no", "dos lobos no bastaron para decir que no se desuella: " .. tostring(r2))
  -- Lo que tú desollaste no lo cambia la manada.
  local campos2 = { "c", tostring(ID), "1", "20", "20", "0", "0" }
  Ma.AlMensaje("Caro-Reino", nil, nil, campos2, "GUILD")
  Ma.AlMensaje("Dani-Reino", nil, nil, campos2, "GUILD")
  REVISA(Ap.EsDesollable(ID) == "si", "la manada borró lo que tú desollaste")
end)

PASO("4: el aviso dice qué hay en la zona aunque el juego no sepa los nombres", function()
  if not De then REVISA(false, "falta Subir Desuello") return end
  REVISA(type(De.QueHay) == "function", "no hay De.QueHay")
  if not De.QueHay then return end
  local z = { criaturas = { { id = 1, nivelMin = 12, nivelMax = 14, tipo = 1 }, { id = 2, nivelMin = 15, nivelMax = 18, tipo = 1 } } }
  REVISA(De.QueHay(z) == "Aquí hay bestias de nivel 12 a 18.", "rango mal dicho: " .. tostring(De.QueHay(z)))
  REVISA(De.QueHay({ criaturas = { { id = 1, nivelMin = 12, nivelMax = 12, tipo = 1 } } }) == "Aquí hay bestias de nivel 12.", "un solo nivel mal dicho")
  REVISA(De.QueHay({ criaturas = { { id = 1, nivelMin = 5, nivelMax = 6, tipo = 1 }, { id = 2, nivelMin = 7, nivelMax = 8, tipo = 7 } } })
    == "Aquí hay criaturas de nivel 5 a 8.", "con humanoides dice «bestias»")
  -- En el aviso de verdad: sin nombres, qué son y su nivel; y se le piden los nombres al juego.
  local pedidos = {}
  conCazador(1, 6, function()
    CON(AD, { Nombre = function() return nil end, PedirNombre = function(t, id) pedidos[#pedidos + 1] = id return false end }, function()
      De.Llevar({ silencio = true })
      local t = De.ultima and De.ultima.texto or ""
      REVISA(t:find("de nivel", 1, true) and not t:find("Aquí: ", 1, true), "sin nombres, el aviso no dice qué hay: " .. t)
      REVISA(#pedidos >= 1, "no se le pidieron los nombres al juego")
      -- El cuadro de un coto del mapa: en cuanto el juego sabe un nombre, lo dice.
      local p = (Pn.Lista(CAPA) or {})[1]
      local lineas = {}
      local tip = { SetText = function(_, s) lineas[#lineas + 1] = s end, AddLine = function(_, s) lineas[#lineas + 1] = s end }
      if p and type(p.tooltip) == "function" then p.tooltip(tip) end
      REVISA(table.concat(lineas, "\n"):find("de nivel", 1, true), "el cuadro del coto no dice qué hay: " .. table.concat(lineas, " / "))
    end)
    CON(AD, { Nombre = function() return "Lobo de prueba" end }, function()
      local p = (Pn.Lista(CAPA) or {})[1]
      local lineas = {}
      local tip = { SetText = function(_, s) lineas[#lineas + 1] = s end, AddLine = function(_, s) lineas[#lineas + 1] = s end }
      if p and type(p.tooltip) == "function" then p.tooltip(tip) end
      REVISA(table.concat(lineas, "\n"):find("Aquí: Lobo de prueba", 1, true), "el cuadro del coto no dice los nombres que el juego ya sabe")
    end)
    De.Parar(true)
  end)
end)

PASO("5: el aviso al cambiar de color carga los datos de Alfa si hace falta (fuera de combate y no al entrar)", function()
  if not De then REVISA(false, "falta Subir Desuello") return end
  local cargado, pedido, avisos = false, nil, {}
  local falso = {
    DatosListos = function() return cargado and AD or nil end,
    PrepararDatos = function(sinIndices) pedido = sinIndices == true and "sinIndices" or "con" cargado = true return true end,
  }
  conCazador(150, 32, function()
    CON(Ll, falso, function()
      CON(K, { Aviso = function(o) avisos[#avisos + 1] = o return {} end }, function()
        CON(R, { PosicionJugador = function() return 1426 end }, function()
          N.Set("recoleccion", "avisoNuevo", true)
          -- Al entrar (sin habilidad de antes): nada se carga.
          De.Visto(nil)
          De.AlSubir()
          REVISA(not cargado, "cargó los datos de Alfa al entrar al juego")
          -- Mientras entras al juego: tampoco (se espera).
          CON(N, { Entrando = function() return true end }, function()
            De.Visto(60)
            De.AlSubir()
          end)
          REVISA(not cargado and #avisos == 0, "cargó los datos de Alfa mientras entrabas")
          -- Ya en el juego: los carga (sin los índices) y avisa.
          De.Visto(60)
          De.AlSubir()
        end)
      end)
    end)
  end)
  REVISA(cargado and pedido == "sinIndices", "no cargó los datos de Alfa para el aviso: " .. tostring(pedido))
  REVISA(avisos[1] and avisos[1].titulo and avisos[1].titulo:find("150", 1, true), "sin los datos cargados no salió el aviso de color")
end)

PASO("6: la ficha del trayecto usa la opacidad de tarjeta del Kit", function()
  local t = tostring(PY_ADDON_FILES and PY_ADDON_FILES("Alfa_Mundo") or "")
  REVISA(t:find("alfaFondo = K.OPACIDAD.tarjeta", 1, true), "la ficha del trayecto no usa K.OPACIDAD.tarjeta")
end)

if De and De.Parar then De.Parar(true) end
-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
