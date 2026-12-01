-- Prueba de la 1.5.4 (equipo B): la caza de Desuello, de verdad y en el mapa.
--
-- Pendientes de la 1.5.3 (docs/notas-1.5.3/desuello.md):
--   1. Las bestias de Forever que solo viste contaban como desollables. Ahora solo
--      cuenta lo que de verdad se desolló (tú o dos lobos); una bestia vista va
--      aparte, «por confirmar», y pesa la mitad (su zona no desaparece de golpe).
--      Lo mismo en el paquete: campo 10 = 2 (tools/datos.py).
--   2. La vuelta de caza no salía en el mapa: ahora los cotos van numerados, el de
--      ahora resaltado, con la línea entre ellos, en el mapa de Alfa, el del juego
--      y (los pines) el minimapa; clic en un coto = la flecha va ahí; se quita al parar.
--   3. La ayuda de «Avisar al poder recolectar algo nuevo» no nombraba Desuello.
-- Con el código de antes falla en los pasos 1, 2 y 3.
PRUEBA_AREA("1.5.4 caza")
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = AlfaDatos
local Ap = N.Aprende
local Pn = N.Pines
local Rc = NS_OF("Alfa_Recoleccion")
local R, De = Rc.R, Rc.Desuello
local CAPA = "recoleccion.vuelta"

local function alfaDatos()
  if not AD then return false end
  if AD.Listo() then return true end
  return AD.Cargar() and true or false
end
REVISA(alfaDatos(), "no se cargaron los datos de Alfa")

-- Una criatura de Forever delante, en Dun Morogh (donde está el lobo 1131).
local LUG = (AD and AD.Mundo(1131) or {})[1] or { c = 0, wx = -5600, wy = -500 }
local NPC, NOMBRE, TIPO, NIVEL = nil, nil, nil, nil
local mundo = {
  UnitGUID = function(u) if u == "target" or u == "mouseover" or u == "npc" then return NPC end return "Player-1-00000001" end,
  UnitName = function() return NOMBRE end,
  UnitIsPlayer = function() return false end,
  CheckInteractDistance = function() return true end,
  InCombatLockdown = function() return false end,
  UnitAffectingCombat = function() return false end,
  IsInInstance = function() return false end,
  UnitCreatureType = function() if TIPO == nil then return nil end return "Bicho", TIPO end,
  UnitLevel = function() return NIVEL end,
  UnitClassification = function() return "normal" end,
}
local mapaJuego = {
  GetBestMapForUnit = function() return 1426 end,
  GetPlayerMapPosition = function() return { x = 0.5, y = 0.5, GetXY = function() return 0.5, 0.5 end } end,
  GetWorldPosFromMapPos = function() return LUG.c, { x = LUG.wx, y = LUG.wy, GetXY = function(v) return v.x, v.y end } end,
}
local function enElMundo(fn) CON(_G, mundo, function() CON(C_Map, mapaJuego, fn) end) end
local function guid(id) return "Creature-0-1-2-3-" .. id .. "-00AA" end
local function desollar(id)
  FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-" .. id, 8613)
  CON(_G, { GetNumLootItems = function() return 1 end, GetLootSlotLink = function() return "|Hitem:2318::::|h" end,
    GetLootSourceInfo = function() return guid(id), 1 end }, function() FIRE_EVENT("LOOT_OPENED") end)
end
local function ids(lista) local t = {} for _, c in ipairs(lista or {}) do t[c.id] = c end return t end

PASO("1: solo cuenta lo que de verdad se desolló; una bestia vista va aparte y pesa menos", function()
  if not (Ap and De) then REVISA(false, "falta Alfa aprende o Subir Desuello") return end
  enElMundo(function()
    NPC, NOMBRE, TIPO, NIVEL = guid(210877), "Lobo de la escarcha", 1, 15
    Ap.AlVerUnidad("target")
    NPC, NOMBRE, TIPO, NIVEL = guid(210879), "Huargo de Forever", 7, 15
    Ap.AlVerUnidad("target")
    desollar(210879)
  end)
  local si = ids(AD.Desollables())
  REVISA(si[210879] ~= nil, "lo que desollaste no cuenta como desollable")
  REVISA(si[210877] == nil, "una bestia que solo viste cuenta como desollable (nadie la ha desollado)")
  REVISA(si[1131] ~= nil, "se perdieron las desollables de las bases")
  REVISA(type(AD.DesollablesPorConfirmar) == "function", "no hay lista de bestias por confirmar (AD.DesollablesPorConfirmar)")
  local quizas = ids(AD.DesollablesPorConfirmar and AD.DesollablesPorConfirmar() or {})
  REVISA(quizas[210877] and quizas[210877].porConfirmar, "la bestia vista no sale por confirmar")
  REVISA(quizas[210879] == nil and quizas[1131] == nil, "lo ya desollable sale también por confirmar")
  local i = AD.Info(210877)
  REVISA(i and i.desollable == false and i.porConfirmar == true, "AlfaDatos.Info dice que la bestia vista se desuella")
  -- Subir Desuello aún la cuenta (su zona no desaparece), con menos peso.
  local fuertes = De.Criaturas(60, 16)
  local c = ids(fuertes)[210877]
  REVISA(c and c.porConfirmar, "Subir Desuello ya no cuenta la bestia vista (su zona desaparecería de golpe)")
  REVISA(type(De.PESO_SIN_CONFIRMAR) == "number" and De.PESO_SIN_CONFIRMAR > 0 and De.PESO_SIN_CONFIRMAR < 1, "no hay peso para lo que está por confirmar")
  if c and De.PESO_SIN_CONFIRMAR then
    local z = De.Zonas({ fuertes = { c }, flojas = {}, nivel = 16, faccion = "A", sinLugar = true })[1]
    REVISA(z and math.abs(z.efectivo - z.puntos * De.PESO_SIN_CONFIRMAR) < 0.01, "la bestia por confirmar pesa como una confirmada: "
      .. tostring(z and z.efectivo) .. " de " .. tostring(z and z.puntos))
    if z then
      local texto = De.Texto(z, { fuertes = { c }, flojas = {}, habilidad = 60 })
      REVISA(texto:find("nadie las ha desollado", 1, true), "el aviso no dice que algunas están por confirmar: " .. texto)
    end
  end
  -- La desuellas: ya es desollable de verdad.
  enElMundo(function() desollar(210877) end)
  REVISA(ids(AD.Desollables())[210877] ~= nil, "al desollarla no pasó a desollable")
  REVISA(ids(AD.DesollablesPorConfirmar and AD.DesollablesPorConfirmar() or {})[210877] == nil, "desollada y sigue por confirmar")
  -- En el paquete (tools/datos.py): campo 10 = 2, por confirmar.
  AD.Agregar("pnj_info", "\n299001\t0;20;22;;;;;;1;2\n")
  if AD.OlvidarDerivados then AD.OlvidarDerivados() end
  REVISA(ids(AD.Desollables())[299001] == nil, "una bestia del paquete por confirmar cuenta como desollable")
  REVISA(ids(AD.DesollablesPorConfirmar and AD.DesollablesPorConfirmar() or {})[299001], "una bestia del paquete por confirmar no sale aparte")
  local i2 = AD.Info(299001)
  REVISA(i2 and i2.porConfirmar and not i2.desollable, "AlfaDatos.Info no lee el «por confirmar» del paquete")
end)

-- La flecha de mentiras.
local actual = nil
local viaje = {
  Destino = function(m, x, y, e) actual = { m = m, x = x, y = y, e = e } return actual end,
  DestinoActual = function() return actual end,
  Soltar = function() actual = nil end,
}
local pos = {}
local function conCazador(fn)
  CON(R, { LeerOficio = function(o) return o == 393 and 1 or nil end, HabilidadesListas = function() return true end }, function()
    CON(N.Cliente, { Jugador = function() return { level = 6, faction = "Alliance" } end,
      PosicionJugador = function() return pos.c, pos.x, pos.y end }, function()
      CON(N.Viaje, viaje, fn)
    end)
  end)
end

PASO("2: la vuelta de caza sale en el mapa: cotos numerados, el de ahora resaltado y la línea", function()
  if not (De and Pn) then REVISA(false, "falta Subir Desuello o N.Pines") return end
  conCazador(function()
    REVISA(De.Llevar() == true, "Subir Desuello no salió bien")
    local v = De.Vuelta()
    if not (v and #v.cotos >= 3) then REVISA(false, "la vuelta no tiene varios cotos") return end
    local l = Pn.Lista(CAPA)
    REVISA(l and #l == #v.cotos, "los cotos de la vuelta no salen en el mapa: " .. tostring(l and #l))
    if not l then return end
    REVISA(l[1].text == "1" and l[#l].text == tostring(#l), "los cotos no van numerados")
    REVISA(l[1].state == "focus" and l[1].glow and l[2].state ~= "focus", "el coto de ahora no está resaltado")
    REVISA(Pn.Enlaces and Pn.Enlaces(CAPA) == "vuelta", "los cotos no llevan la línea de la vuelta")
    REVISA(Pn.EnMinimapa(CAPA) == true, "los cotos no salen en el minimapa")
    -- Nada por cuadro: vigilar sin cambios no vuelve a publicar la capa.
    local antes = Pn.Version(CAPA)
    for _ = 1, 5 do De.Vigilar() end
    REVISA(Pn.Version(CAPA) == antes, "la vuelta se vuelve a publicar en el mapa sin cambiar nada")
    -- Al pasar al siguiente coto, el resaltado se mueve.
    De.Siguiente("clic")
    l = Pn.Lista(CAPA)
    REVISA(l and l[2].state == "focus" and l[1].state ~= "focus", "al pasar al coto 2 el mapa no lo resalta")
    -- Clic en un coto del mapa: la flecha va ahí.
    if l and l[3] and l[3].onClick then
      l[3].onClick("LeftButton")
      REVISA(v.siguiente == 3 and actual and actual.e:find("Coto 3 de", 1, true), "clic en el coto 3 no lleva la flecha ahí")
    else
      REVISA(false, "un coto del mapa no tiene clic")
    end

    -- El mapa del juego dibuja la línea (en el mapa de la zona).
    local lienzo = CreateFrame("Frame", nil, UIParent)
    lienzo:SetSize(1000, 600)
    local mapa = CreateFrame("Frame", nil, UIParent)
    mapa.GetMapID = function() return v.mapa end
    mapa.GetCanvas = function() return lienzo end
    mapa.GetCanvasScale = function() return 1 end
    mapa.GetGlobalPinScale = function() return 1 end
    mapa.GetGlobalAlpha = function() return 1 end
    mapa.GetPinFrameLevelsManager = function() return { GetValidFrameLevel = function() return 50 end } end
    if Pn._MapaDePrueba then Pn._MapaDePrueba(mapa) end
    TIEMPO(1)
    local W = Pn._Mundo()
    REVISA(W and W.enlaces == #v.cotos, "el mapa del juego no dibuja la línea de la vuelta: " .. tostring(W and W.enlaces))

    -- El mapa de Alfa también.
    local Mu = NS_OF("Alfa_Mundo")
    local V, Mc = Mu and Mu.Ventana, Mu and Mu.Marcas
    if V and Mc then
      N.Datos("mundo").atajosVistos = true
      V.Abrir()
      TIEMPO(1)
      V.IrAZona(v.mapa)
      TIEMPO(2)
      -- La vista sobre el primer coto, de cerca (como la deja la ventana: prueba_151_mapa).
      local Geo, Lz = Mu.Geo, Mu.Lienzo
      local cu, cv = Geo.DePin(Pn.Lista(CAPA)[1])
      local a = Lz.Ahora()
      local Wm, Hm = Lz.Tamano()
      if cu and a then
        local k = math.min(a.vw / Wm, a.vh / Hm) * 6
        Lz.Colocar(cu, cv, k, a.vw, a.vh, 6)
        Mc.Colocar(cu, cv, k, a.vw, a.vh, 6)
      end
      REVISA(Mc.Enlaces and Mc.Enlaces() >= 2, "el mapa de Alfa no dibuja la línea de la vuelta: " .. tostring(Mc.Enlaces and Mc.Enlaces()))
      -- Y sus pines (los cotos) se ven.
      local set, vistos, encima = {}, 0, Mc.Crear()
      for _, p in ipairs(Pn.Lista(CAPA) or {}) do set[p] = true end
      for _, fr in ipairs(ALL_FRAMES()) do if fr.amPin and set[fr.amPin] and fr:GetParent() == encima and fr:IsShown() then vistos = vistos + 1 end end
      REVISA(vistos >= 2, "el mapa de Alfa no dibuja los cotos: " .. vistos)
    end

    -- Al parar, todo se va.
    De.Parar()
    REVISA(not Pn.Lista(CAPA), "al parar la vuelta los cotos se quedan en el mapa")
    TIEMPO(1)
    REVISA(Pn._Mundo().enlaces == 0, "al parar la vuelta la línea se queda en el mapa del juego")
    if V and Mc then
      local o = Mu.Lienzo.Ahora()
      if o then Mc.Colocar(o.cu, o.cv, o.k, o.vw, o.vh, o.z or 6) end
      REVISA(Mc.Enlaces() == 0, "al parar la vuelta la línea se queda en el mapa de Alfa")
      if V.Cerrar then V.Cerrar() end
    end
    -- Si la flecha pasa a otra cosa, también.
    De.Llevar({ silencio = true })
    REVISA(Pn.Lista(CAPA) ~= nil, "la vuelta nueva no sale en el mapa")
    actual = { m = 1, x = 1, y = 1, e = "otra cosa" }
    De.Vigilar()
    REVISA(not Pn.Lista(CAPA), "con la flecha en otra cosa los cotos se quedan en el mapa")
    mapa:Hide()
    lienzo:Hide()
  end)
end)

PASO("3: la ayuda del aviso al subir nombra también Desuello", function()
  -- (los archivos que cargó el banco, no los de src/: así falla con el código de antes)
  local t = tostring(PY_ADDON_FILES and PY_ADDON_FILES("Alfa_Recoleccion") or "")
  local ayuda = t:match('titulo = L%["Avisar al poder recolectar algo nuevo"%].-texto = L%["(.-)"%]')
  REVISA(ayuda and ayuda:find("Desuello", 1, true), "la ayuda de «Avisar al poder recolectar algo nuevo» no nombra Desuello: " .. tostring(ayuda))
end)

if De and De.Parar then De.Parar(true) end
-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
