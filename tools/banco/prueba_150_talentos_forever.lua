-- Prueba de la 1.5.0, oleada 3 (F): un build en un árbol de Forever que no es el clásico.
--
-- Los builds de Alfa usan los talentos clásicos (tools/talentos.py), pero el árbol
-- de Forever tiene talentos propios y cambia otros. Con un árbol vivo simulado
-- (el mago, «Escarcha para subir») donde un talento cambió de hechizo y de nombre,
-- otro cambió solo de hechizo, otro bajó de fila y otro no existe, se revisa:
--   - el de otro hechizo con el mismo nombre se encuentra por el nombre del juego;
--   - el de otro hechizo y otro nombre se encuentra por su lugar (rama, fila, rangos);
--   - «Aplicar» nunca compra fuera de orden: el que bajó de fila espera a que su fila
--     se abra y el juego no rechaza ninguna compra;
--   - el que no existe se salta y su punto se queda libre, con una sola línea clara:
--     «Este talento no existe en Forever; lo dejé para que lo elijas tú: X»;
--   - si gastas ese punto en otro lado, el plan no vuelve a guardarlo (no se atora);
--   - sin lectura guardada, el árbol se aprende al abrir la ventana de talentos
--     del juego, y en combate espera a que termine la pelea.
PRUEBA_AREA("1.5.0 o3f: talentos en el árbol de Forever")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Builds")
local T = M.Arbol

local def = M.DatosClase("MAGE")
local b = M.Build("frost-solo-equilibrado")
REVISA(def and b and def.posiciones, "no está el build de escarcha del mago o sus posiciones")

-- Los nombres que daría un cliente en español (C_Spell.GetSpellName).
local NOMBRES = {
  [11070] = "Descarga de Escarcha mejorada", [11207] = "Esquirlas de hielo", [11151] = "Hielo perforador",
  [11165] = "Nova de Escarcha mejorada", [12472] = "Gélido", [11170] = "Hacerse añicos",
  [11958] = "Bloque de hielo", [11160] = "Canalización de Escarcha", [11175] = "Permafrost",
  [16757] = "Alcance ártico", [11426] = "Barrera de hielo", [11185] = "Ventisca mejorada",
  [29438] = "Precisión elemental", [11190] = "Cono de frío mejorado", [11071] = "Mordedura de Escarcha",
  [11180] = "Frío invernal", [11189] = "Resguardo de Escarcha", [11210] = "Sutileza Arcana",
  [11213] = "Concentración arcana",
  [1400001] = "Escarcha profunda", -- el que cambió de hechizo y de nombre (Forever)
  [1400002] = "Hacerse añicos",   -- el que cambió de hechizo, con el mismo nombre
}
local RENOMBRADO, MISMO_NOMBRE, MOVIDO, FALTA, FUERA = 11070, 11170, 11207, 11151, 11213

local function arbolForever(libres)
  local ESPECS = { arcane = 1, fire = 2, frost = 3 }
  local nodos, orden, porSpell = {}, {}, {}
  local siguiente = 100
  local function nodo(spell, rama, fila, col, max)
    siguiente = siguiente + 1
    local n = { id = siguiente, spell = spell, g = ESPECS[rama], fila = fila, max = max, activo = 0,
      x = (ESPECS[rama] - 1) * 4000 + 1000 + (col - 1) * 600, y = 1000 + (fila - 1) * 600 }
    nodos[n.id], porSpell[spell] = n, n
    orden[#orden + 1] = n.id
    return n
  end
  local usados = {}
  for _, t in ipairs(b.talentos) do usados[t[1]] = true end
  usados[FUERA] = true
  local spells = {}
  for s in pairs(usados) do spells[#spells + 1] = s end
  table.sort(spells)
  for _, s in ipairs(spells) do
    local p = def.posiciones[s]
    if s == FALTA then
      -- no existe en Forever
    elseif s == RENOMBRADO then
      nodo(1400001, p[1], p[2], p[3], p[4])
    elseif s == MISMO_NOMBRE then
      nodo(1400002, p[1], p[2], p[3], p[4])
    elseif s == MOVIDO then
      nodo(s, p[1], 3, 4, p[4]) -- de la fila 2 a la 3
    else
      nodo(s, p[1], p[2], p[3], p[4])
    end
  end
  -- La flecha: Nova de Escarcha mejorada -> Hacerse añicos; Bloque de hielo -> Barrera de hielo.
  porSpell[11165].a = porSpell[1400002].id
  porSpell[11958].a = porSpell[11426].id
  local function enRama(g)
    local s = 0
    for _, n in pairs(nodos) do if n.g == g then s = s + n.activo end end
    return s
  end
  local function abierto(n)
    if enRama(n.g) < 5 * (n.fila - 1) then return false end
    for _, o in pairs(nodos) do
      if o.a == n.id and o.activo < o.max then return false, "flecha" end
    end
    return true
  end
  local estado = { compradas = {}, rechazadas = {}, libres = libres }
  local viejo = { C_Traits = C_Traits, C_ClassTalents = C_ClassTalents, nombre = C_Spell.GetSpellName }
  C_Spell.GetSpellName = function(id) return NOMBRES[id] end
  C_ClassTalents = { GetActiveConfigID = function() return 1 end, CanEditTalents = function() return true end,
    CommitConfig = function() return true end }
  C_Traits = {
    GetConfigInfo = function() return { treeIDs = { 10 } } end,
    GetTreeNodes = function() return orden end,
    GetNodeInfo = function(_, id)
      local n = nodos[id]
      if not n then return nil end
      local edges = n.a and { { targetNode = n.a } } or {}
      local ok, porFlecha = abierto(n)
      return { ID = id, isVisible = true, activeEntry = { entryID = id }, maxRanks = n.max, activeRank = n.activo,
        currentRank = n.activo, canPurchaseRank = ok and n.activo < n.max and estado.libres > 0,
        isAvailable = enRama(n.g) >= 5 * (n.fila - 1), meetsEdgeRequirements = porFlecha ~= "flecha",
        posX = n.x, posY = n.y, groupIDs = { n.g }, visibleEdges = edges }
    end,
    GetEntryInfo = function(_, e) return { definitionID = e } end,
    GetDefinitionInfo = function(d) return { spellID = nodos[d] and nodos[d].spell } end,
    GetGroupDisplayInfoByTreeID = function()
      return { { groupID = 1, displayName = "Arcano", orderIndex = 1 }, { groupID = 2, displayName = "Fuego", orderIndex = 2 },
        { groupID = 3, displayName = "Escarcha", orderIndex = 3 } }
    end,
    GetGroupCurrencyInfo = function() return {} end,
    GetTreeCurrencyInfo = function() return { { quantity = estado.libres, spent = 0 } } end,
    ConfigHasStagedChanges = function() return false end,
    PurchaseRank = function(_, id)
      local n = nodos[id]
      if n and n.activo < n.max and estado.libres > 0 and abierto(n) then
        n.activo = n.activo + 1
        estado.libres = estado.libres - 1
        estado.compradas[#estado.compradas + 1] = n.spell
        return true
      end
      estado.rechazadas[#estado.rechazadas + 1] = n and n.spell or id
      return false
    end,
    CommitConfig = function() return true end, RollbackConfig = function() end,
  }
  local d = N.Datos(M.ID)
  local fotos = d.arboles
  d.arboles = nil
  T.Invalidar()
  estado.nodos, estado.porSpell = nodos, porSpell
  estado.devolver = function()
    C_Traits, C_ClassTalents, C_Spell.GetSpellName = viejo.C_Traits, viejo.C_ClassTalents, viejo.nombre
    d.arboles = fotos
    T.Invalidar()
  end
  return estado
end

PASO("cada talento se encuentra por su hechizo, su nombre o su lugar", function()
  local est = arbolForever(21)
  local vivo = T.Leer()
  REVISA(vivo, "no leyó el árbol vivo")
  local res = vivo and T.Resolver(b, vivo) or { nodo = {}, faltan = {}, porLugar = {} }
  REVISA(res.nodo[MISMO_NOMBRE] == est.porSpell[1400002].id, "el talento con otro hechizo y el mismo nombre no se encontró por su nombre")
  REVISA(not (res.porLugar or {})[MISMO_NOMBRE], "el del mismo nombre se encontró por su lugar y no por su nombre")
  REVISA(res.nodo[RENOMBRADO] == est.porSpell[1400001].id, "el talento con otro hechizo y otro nombre no se encontró por su lugar en el árbol")
  REVISA(res.nodo[MOVIDO] == est.porSpell[MOVIDO].id, "el talento que cambió de fila no se encontró por su hechizo")
  REVISA(res.nodo[FALTA] == nil, "el talento que no existe quedó puesto en otro nodo")
  REVISA(#res.faltan == 1, "se esperaba un solo talento sin nodo, hay " .. #res.faltan)
  est.devolver()
end)

PASO("«Aplicar» compra en orden, espera la fila y deja libre el que no existe", function()
  local est = arbolForever(21)
  local vivo = T.Leer()
  local res = T.Resolver(b, vivo)
  local plan = T.PlanCompra(b, vivo, res)
  local reservados = T.NombresReservados(plan)
  REVISA(#reservados == 1 and reservados[1] == "Hielo perforador", "el que no existe no se dejó libre: " .. table.concat(reservados, ", "))
  REVISA(#plan.compras + #plan.reservados == 21, "no cuadran los puntos: " .. #plan.compras .. " compras y " .. #plan.reservados .. " libres de 21")
  local devolverFalta = M.FaltaPorAplicar
  M.FaltaPorAplicar = function() return 0 end
  local avisos = {}
  local aviso = K.Aviso
  K.Aviso = function(o) avisos[#avisos + 1] = o return aviso(o) end
  local ok, razon, _, resumen = T.Aplicar(plan, M.AlTerminarAplicar)
  REVISA(ok, "«Aplicar» no aplicó: " .. tostring(razon))
  REVISA(#est.rechazadas == 0, "el juego rechazó compras fuera de orden: " .. table.concat(est.rechazadas, ", "))
  REVISA(resumen and #resumen.fallos == 0, "quedaron compras fallidas")
  -- Esquirlas de hielo (ahora en la fila 3) entra en cuanto la rama tiene 10 puntos.
  local primeraEsquirla
  for i, s in ipairs(est.compradas) do if s == MOVIDO then primeraEsquirla = primeraEsquirla or i end end
  REVISA(primeraEsquirla and primeraEsquirla > 10, "Esquirlas de hielo se compró antes de abrir su fila (compra " .. tostring(primeraEsquirla) .. ")")
  REVISA(est.porSpell[MOVIDO].activo == 5, "Esquirlas de hielo no se completó")
  TIEMPO(7)
  local texto = avisos[#avisos] and avisos[#avisos].texto or ""
  REVISA(texto:find("Este talento no existe en Forever; lo dejé para que lo elijas tú: Hielo perforador", 1, true),
    "el aviso final no dice qué talento se dejó libre: " .. texto)
  K.Aviso, M.FaltaPorAplicar = aviso, devolverFalta
  est.devolver()
end)

PASO("si gastas el punto libre en otro lado, el plan no lo vuelve a guardar", function()
  -- Ya tienes los 10 primeros puntos del plan, los 3 puntos del que no existe los
  -- pusiste en Concentración arcana, y subiste un nivel más.
  local est = arbolForever(1)
  est.porSpell[1400001].activo = 5
  est.porSpell[MOVIDO].activo = 5
  est.porSpell[FUERA].activo = 3 -- sus 3 puntos (Hielo perforador tenía 3 rangos)
  T.Invalidar()
  local vivo = T.Leer()
  local res = T.Resolver(b, vivo)
  local plan = T.PlanCompra(b, vivo, res)
  REVISA(#plan.reservados == 0, "volvió a guardar un punto para el talento que no existe: el plan se atora")
  REVISA(#plan.compras == 1 and plan.compras[1].pick.spell == 11165,
    "con 1 punto libre no compra el siguiente talento del plan (Nova de Escarcha mejorada)")
  est.devolver()
end)

PASO("sin lectura guardada, el árbol se aprende al abrir la ventana de talentos", function()
  local est = arbolForever(0)
  REVISA(T.Foto() == nil, "ya había lectura guardada")
  local f = rawget(_G, "PlayerSpellsFrame") or CreateFrame("Frame", "PlayerSpellsFrame", UIParent)
  f:Hide()
  M.EngancharVentanasTalentos()
  local combate = InCombatLockdown
  InCombatLockdown = function() return true end
  f:Show()
  REVISA(T.Foto() == nil, "leyó el árbol en combate")
  f:Hide()
  InCombatLockdown = combate
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(1)
  REVISA(T.Foto() ~= nil, "al terminar la pelea no aprendió el árbol")
  local d = N.Datos(M.ID)
  d.arboles = nil
  f:Show()
  REVISA(T.Foto() ~= nil, "al abrir la ventana de talentos fuera de combate no aprendió el árbol")
  f:Hide()
  est.devolver()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
