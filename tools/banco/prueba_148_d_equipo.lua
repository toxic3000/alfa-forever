-- Prueba de la 1.4.8: equipo y talentos propios (paquete D, Alfa_Builds).
--
--   N.Equipo   el juicio de equipo es de Alfa: sus pesos (PesosAlfa.lua), lo que
--              cada clase puede llevar, la comparación con lo puesto, la flecha.
--              Nada del Gear del motor (se prueba con A.Gear = nil).
--   Talentos   el árbol sale del juego: filas y columnas por la posición de cada
--              nodo, la última lectura guardada para cuando el juego no lo da y la
--              API clásica (GetTalentInfo) sin C_Traits. Nada de A.Talents.
--   R61        un plan aplicado a medias avisa «Te faltan N puntos» con «Seguir».
--   U26        aplicar talentos, ver el equipo de otro y buscar equipo en combate
--              esperan a que termine la pelea.
--   U31/U75    sin «Codex» en los textos de Builds; con su botón «Revisar Alfa».
PRUEBA_AREA("1.4.8 equipo y talentos")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Builds")
local T = M.Arbol

local guardado = { Gear = A.Gear, Talents = A.Talents }
A.Gear, A.Talents = nil, nil -- si algo de Builds todavía los usa, truena o no da nada

local impresos = {}
local imprimir = N.Imprimir
N.Imprimir = function(t, ...) impresos[#impresos + 1] = tostring(t) return imprimir(t, ...) end
local function dijo(txt)
  for _, t in ipairs(impresos) do if t:find(txt, 1, true) then return true end end
  return false
end

local function enlace(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[Pieza " .. id .. "]|h|r" end

-- Objetos del juego simulados: { loc, clase, subclase, nivelMin, stats }
local OBJ = {
  [9001] = { "INVTYPE_CHEST", 4, 4, 30, { ITEM_MOD_STRENGTH_SHORT = 12, ITEM_MOD_STAMINA_SHORT = 12 } }, -- placas
  [9002] = { "INVTYPE_CHEST", 4, 2, 18, { ITEM_MOD_STRENGTH_SHORT = 8, ITEM_MOD_STAMINA_SHORT = 6 } },  -- cuero
  [9003] = { "INVTYPE_CHEST", 4, 3, 15, { ITEM_MOD_STRENGTH_SHORT = 4, ITEM_MOD_STAMINA_SHORT = 4 } },  -- malla, puesta
  [9004] = { "INVTYPE_FEET", 4, 3, 10, { ITEM_MOD_STAMINA_SHORT = 2 } },                                -- botas, ranura vacía
  [9005] = { "INVTYPE_WAND", 2, 19, 10, { ITEM_MOD_INTELLECT_SHORT = 3 } },
}
OBJ[9005][1] = "INVTYPE_RANGEDRIGHT"
local puesto = { [5] = enlace(9003) }
local CI = C_Item
local real = { info = CI.GetItemInfo, stats = CI.GetItemStats, inst = CI.GetItemInfoInstant, inv = GetInventoryItemLink }
local function idDe(x) return tonumber(tostring(x):match("item:(%d+)")) or tonumber(x) end
CI.GetItemInfo = function(x)
  local id = idDe(x)
  local o = OBJ[id]
  if not o then return real.info and real.info(x) end
  return "Pieza " .. id, enlace(id), 2, o[4] + 5, o[4], "Armadura", "x", 1, o[1], 134400, 100, o[2], o[3]
end
CI.GetItemStats = function(x) local o = OBJ[idDe(x)] return o and o[5] or {} end
CI.GetItemInfoInstant = function(x)
  local id = idDe(x)
  local o = OBJ[id]
  if not o then return real.inst and real.inst(x) end
  return id, "Armadura", "x", o[1], 134400, o[2], o[3]
end
GetInventoryItemLink = function(u, r) return puesto[r] end

PASO("N.Equipo existe y es de Alfa", function()
  local E = N.Equipo
  REVISA(type(E) == "table", "no hay N.Equipo")
  if type(E) ~= "table" then return end
  for _, f in ipairs({ "Activo", "Jugador", "Info", "Usable", "PuedeLlevar", "Puntuar", "Comparar", "EsMejora", "LlenaHueco", "Flecha", "Pesos", "Rama", "PonerPesos", "QuitarPesos", "TextoGanancia", "NombreRanura" }) do
    REVISA(type(E[f]) == "function", "a N.Equipo le falta " .. f)
  end
  local w = E.Pesos("WARRIOR", "arms", 60)
  REVISA(w and w.str == 1 and w.dps and w.dps > 0, "los pesos de un guerrero de armas no son los de Alfa")
  local w10 = E.Pesos("WARRIOR", "arms", 10)
  REVISA(w10 and w10.hit < w.hit, "subiendo de nivel el golpe pesa igual que en el 60")
  REVISA(E.Pesos("MAGE", "frost", 30).sp == 1, "el mago no tiene el poder de hechizos como base")
  REVISA(E.Pesos("DRUID", "feral", 60).dps == nil, "un druida feral valora el DPS del arma (en forma no pega con él)")
  REVISA(E.TextoGanancia(150) == M.L["mucho mejor"] and E.TextoGanancia(12.4) == "+12 %", "el texto de la ganancia no se entiende")
end)

PASO("N.Equipo: qué puedes llevar y qué te conviene", function()
  local E = N.Equipo
  if not E then return end
  E.Invalidar()
  local yo = E.Jugador()
  REVISA(yo.clase == "WARRIOR" and yo.nivel == 23, "no sabe quién eres (" .. tostring(yo.clase) .. " " .. tostring(yo.nivel) .. ")")
  local info = E.Info(enlace(9001))
  REVISA(info and info.inv == 5 and info.subclase == 4 and info.stats.str == 12, "no leyó la pieza del juego")
  local ok, razon, desde = E.Usable(info)
  REVISA(ok == true and desde == 40, "las placas del guerrero no esperan al nivel 40 (" .. tostring(desde) .. ")")
  REVISA(not E.EsMejora(enlace(9001)), "te ofrece placas que todavía no puedes ponerte")
  local r = E.Comparar(enlace(9002))
  REVISA(r and r.ranura == 5 and r.delta and r.delta > 0 and r.pct and r.pct > 0, "no comparó el cuero contra la malla puesta")
  REVISA(E.EsMejora(enlace(9002)) == true and E.Flecha(enlace(9002)) == true, "una pieza mejor no lleva flecha")
  local rp = E.Comparar(enlace(9003))
  REVISA(rp and rp.puesto, "no sabe que la malla ya la llevas puesta")
  REVISA(not E.Flecha(enlace(9003)), "lo que llevas puesto sale con flecha")
  REVISA(E.LlenaHueco(enlace(9004)) and E.Flecha(enlace(9004)), "unas botas para la ranura vacía no llevan flecha")
  local okV, razonV = E.Usable(enlace(9005))
  REVISA(okV == false and razonV == "weapon", "un guerrero puede usar varitas (" .. tostring(razonV) .. ")")
  REVISA(E.Usable({ inv = 5, class = 4, subclass = 4, req = 30, allow = 16 }) == false, "un registro de sacerdote sirve a un guerrero")
  -- Un sacerdote no lleva placas.
  local uc = UnitClass
  UnitClass = function() return "Sacerdote", "PRIEST", 5 end
  E.Invalidar()
  local okP, razonP = E.Usable(enlace(9001))
  REVISA(okP == false and razonP == "armor", "un sacerdote puede llevar placas")
  UnitClass = uc
  E.Invalidar()
  REVISA(E.Jugador().clase == "WARRIOR", "no volvió a ser guerrero")
end)

PASO("N.Equipo: avisa cuando cambia tu equipo", function()
  local E = N.Equipo
  if not E then return end
  local n = 0
  local h = N.Escuchar("ALFA_EQUIPO", function() n = n + 1 end)
  puesto[5] = enlace(9002)
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 5, true)
  RUN_TIMERS(2)
  REVISA(n >= 1, "no avisó ALFA_EQUIPO al cambiar lo puesto")
  REVISA(not E.Flecha(enlace(9002)), "sigue con flecha lo que te acabas de poner")
  N.Soltar(h)
  puesto[5] = enlace(9003)
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 5, true)
  RUN_TIMERS(2)
end)

PASO("La rama y los pesos de tu plan", function()
  local E = N.Equipo
  if not E then return end
  E.Invalidar()
  local clave, _, fuente = E.Rama()
  REVISA(clave == "arms" and fuente == "fabrica", "sin talentos la rama no es la de fábrica (" .. tostring(clave) .. ", " .. tostring(fuente) .. ")")
  N.PonerAjuste("gear.spec.WARRIOR", "fury")
  clave, _, fuente = E.Rama()
  REVISA(clave == "fury" and fuente == "ajuste", "no respetó la rama elegida en Ajustes")
  N.PonerAjuste("gear.spec.WARRIOR", "auto")
  local b = M.BuildElegido()
  REVISA(b ~= nil, "no hay un plan elegido")
  if not b then return end
  local ok, msg = M.Pesos.Activar(b)
  REVISA(ok == true, "no se pudieron activar los pesos del plan: " .. tostring(msg))
  REVISA(M.Pesos.Activa() == b.id, "el plan activo no se recuerda")
  local w = E.Pesos()
  REVISA(w and w == (E.PesosDe("build")), "N.Equipo no usa los pesos del plan")
  local _, _, f2 = E.Rama()
  REVISA(f2 == "build", "la rama no viene del plan (" .. tostring(f2) .. ")")
  M.Pesos.Desactivar()
  REVISA(M.Pesos.Activa() == nil and E.PesosDe("build") == nil, "«Volver a automático» no soltó los pesos")
end)

-- Un árbol de C_Traits simulado: dos ramas, nodos con posición.
local function arbolFalso(b, libres)
  local spells = {}
  for _, p in ipairs(b.picks) do
    if #spells < 3 and not spells[p.spell] then spells[#spells + 1] = p.spell spells[p.spell] = true end
  end
  local nodos = {
    [101] = { x = 1000, y = 1000, g = 1, s = spells[1] }, [102] = { x = 1600, y = 1600, g = 1, s = spells[2], de = 101 },
    [103] = { x = 2200, y = 1000, g = 1, s = spells[3] }, [201] = { x = 4000, y = 1000, g = 2, s = 99999 },
  }
  local viejo = { C_Traits = C_Traits, C_ClassTalents = C_ClassTalents }
  C_ClassTalents = { GetActiveConfigID = function() return 1 end, CanEditTalents = function() return true end, CommitConfig = function() return true end }
  C_Traits = {
    GetConfigInfo = function() return { treeIDs = { 10 } } end,
    GetTreeNodes = function() return { 101, 102, 103, 201 } end,
    GetNodeInfo = function(_, id)
      local n = nodos[id]
      local edges = {}
      for oid, o in pairs(nodos) do if o.de == id then edges[#edges + 1] = { targetNode = oid } end end
      return { ID = id, isVisible = true, activeEntry = { entryID = id }, maxRanks = 5, activeRank = 0, currentRank = 0,
        canPurchaseRank = true, isAvailable = true, meetsEdgeRequirements = true, posX = n.x, posY = n.y, groupIDs = { n.g }, visibleEdges = edges }
    end,
    GetEntryInfo = function(_, e) return { definitionID = e } end,
    GetDefinitionInfo = function(d) return { spellID = nodos[d] and nodos[d].s } end,
    GetGroupDisplayInfoByTreeID = function() return { { groupID = 1, displayName = "Armas", orderIndex = 1 }, { groupID = 2, displayName = "Furia", orderIndex = 2 } } end,
    GetGroupCurrencyInfo = function() return {} end,
    GetTreeCurrencyInfo = function() return { { quantity = libres, spent = 0 } } end,
    ConfigHasStagedChanges = function() return false end,
    PurchaseRank = function() return true end, CommitConfig = function() return true end, RollbackConfig = function() end,
  }
  return function() C_Traits, C_ClassTalents = viejo.C_Traits, viejo.C_ClassTalents T.Invalidar() end
end

PASO("Talentos: filas y columnas salen del juego", function()
  local b = M.BuildElegido()
  if not b then return end
  local devolver = arbolFalso(b, 3)
  T.Invalidar()
  local vivo = T.Leer()
  REVISA(vivo and vivo.nodos[102], "no leyó el árbol vivo")
  if vivo then
    local d = T.Disposicion(vivo)
    local por = {}
    for _, n in ipairs(d.nodos) do por[n.id] = n end
    REVISA(por[101] and por[101].fila == 1 and por[101].col == 1, "el primer talento no está en la fila 1, columna 1")
    REVISA(por[102] and por[102].fila == 2 and por[102].col == 2, "el talento de abajo a la derecha quedó mal ubicado")
    REVISA(por[103] and por[103].col == 3, "el tercer talento no está en la columna 3")
    REVISA(por[201] and por[201].col == 1 and por[201].spec == 2, "la otra rama no empieza en su columna 1")
    REVISA(#d.flechas == 1, "faltan las flechas del árbol (" .. #d.flechas .. ")")
    REVISA(T.Foto() and T.Foto().nodes[102] and T.Foto().nodes[102].row == 2, "no guardó la lectura del árbol")
  end
  devolver()
  -- Sin el árbol del juego (pantalla de carga): la lectura guardada.
  local ct = C_Traits
  C_Traits = nil
  T.Invalidar()
  local v2 = T.VivoDeFoto()
  REVISA(v2 and v2.foto and v2.nodos[102] and v2.nodos[102].fila == 2, "sin el árbol del juego no dibuja el plan con lo guardado")
  C_Traits = ct
  T.Invalidar()
end)

PASO("Talentos: la API clásica (GetTalentInfo) sin C_Traits", function()
  local ct, cc = C_Traits, C_ClassTalents
  local g = { tabs = GetNumTalentTabs, tab = GetTalentTabInfo, n = GetNumTalents, info = GetTalentInfo, pre = GetTalentPrereqs, pts = UnitCharacterPoints }
  C_Traits, C_ClassTalents = nil, nil
  GetNumTalentTabs = function() return 2 end
  GetTalentTabInfo = function(i) return "Rama " .. i, "", i == 1 and 3 or 0 end
  GetNumTalents = function() return 2 end
  GetTalentInfo = function(i, j) return "Talento " .. i .. j, 1, j, 1, (i == 1 and j == 1) and 3 or 0, 5 end
  GetTalentPrereqs = function(i, j) if i == 1 and j == 2 then return 1, 1, true end end
  UnitCharacterPoints = function() return 2 end
  T.Invalidar()
  local v = T.Leer()
  REVISA(v and v.clasico, "sin C_Traits no leyó los talentos con la API clásica")
  if v then
    REVISA(v.nodos[101] and v.nodos[101].activo == 3 and v.nodos[101].max == 5, "no leyó los rangos")
    REVISA(v.nodos[101] and v.nodos[101].flechas[1] == 102, "no leyó la flecha del talento")
    REVISA(v.libres == 2 and v.gastados == 3, "no leyó los puntos")
    REVISA(v.specs[1] and v.specs[1].gastado == 3, "no leyó los puntos por rama")
    local N2 = N.Equipo
    if N2 then
      N2.Invalidar("talentos")
      local clave, _, fuente = N2.Rama()
      REVISA(clave == "arms" and fuente == "talentos", "N.Equipo no sacó la rama de tus puntos (" .. tostring(clave) .. ", " .. tostring(fuente) .. ")")
    end
  end
  C_Traits, C_ClassTalents = ct, cc
  GetNumTalentTabs, GetTalentTabInfo, GetNumTalents, GetTalentInfo, GetTalentPrereqs, UnitCharacterPoints = g.tabs, g.tab, g.n, g.info, g.pre, g.pts
  T.Invalidar()
  if N.Equipo then N.Equipo.Invalidar("talentos") end
end)

PASO("R61: el plan aplicado a medias ofrece «Seguir»", function()
  local b = M.BuildElegido()
  if not b then return end
  REVISA(type(M.AlTerminarAplicar) == "function" and type(M.FaltaPorAplicar) == "function", "no hay cómo saber si quedó a medias")
  if type(M.AlTerminarAplicar) ~= "function" then return end
  local devolver = arbolFalso(b, 3)
  T.Invalidar()
  REVISA(M.FaltaPorAplicar() > 0, "con puntos libres y el plan pendiente dice que no falta nada")
  local visto
  local aviso = K.Aviso
  K.Aviso = function(o) visto = o return aviso(o) end
  M.AlTerminarAplicar(true, { compradas = 2, fallos = {} })
  K.Aviso = aviso
  REVISA(visto and tostring(visto.titulo):find("Te faltan", 1, true), "no avisó que faltan puntos: " .. tostring(visto and visto.titulo))
  REVISA(visto and visto.accion and visto.accion.texto == "Seguir", "el aviso no trae el botón «Seguir»")
  devolver()
  -- Sin puntos que falten: el «Listo» de siempre.
  local devolver2 = arbolFalso(b, 0)
  T.Invalidar()
  visto = nil
  K.Aviso = function(o) visto = o return aviso(o) end
  M.AlTerminarAplicar(true, { compradas = 3, fallos = {} })
  K.Aviso = aviso
  REVISA(visto and tostring(visto.titulo):find("Listo", 1, true), "con todo aplicado no dijo «Listo»")
  devolver2()
end)

PASO("U26: en combate, lo de Builds espera a que termine la pelea", function()
  local icl = InCombatLockdown
  local antes = N.PendientesDeCombate()
  impresos = {}
  InCombatLockdown = function() return true end
  M.PedirAplicar()
  REVISA(dijo("Lo abro en cuanto termine la pelea."), "aplicar talentos en combate no dijo que lo abre al terminar")
  local okB, razonB = M.Equipo.Buscar(M.BuildElegido())
  REVISA(okB == false and razonB == "espera" and M.Equipo.RAZONES.espera, "buscar equipo en combate no quedó en espera (" .. tostring(razonB) .. ")")
  M.Inspeccion.Ver("target")
  REVISA(N.PendientesDeCombate() >= antes + 3, "no quedaron en espera (" .. N.PendientesDeCombate() - antes .. ")")
  InCombatLockdown = icl
  local dialogo = K.Dialogo
  local abrio = false
  K.Dialogo = function(o) abrio = true end
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(3)
  K.Dialogo = dialogo
  REVISA(N.PendientesDeCombate() == antes, "siguió esperando tras la pelea")
  REVISA(not dijo("Se puede al salir de combate."), "dijo «Se puede al salir de combate» sin hacer nada")
  local _ = abrio
end)

PASO("U31: sin «Codex» en los textos de Builds", function()
  local t = M.Equipo.RAZONES.codex or ""
  REVISA(not t:find("Codex", 1, true) and not t:find("addon", 1, true), "el aviso habla de «Codex» o de addons: " .. t)
end)

A.Gear, A.Talents = guardado.Gear, guardado.Talents
CI.GetItemInfo, CI.GetItemStats, CI.GetItemInfoInstant, GetInventoryItemLink = real.info, real.stats, real.inst, real.inv
N.Imprimir = imprimir

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
