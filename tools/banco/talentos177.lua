-- Banco 1.7.7 (talentos): un árbol de talentos vivo simulado, como el de prueba_150_talentos_forever.lua,
-- pero para cualquier clase y build: cada talento del build (y los `extra`) en su lugar de las posiciones
-- de la clase (M.DatosClase(clase).posiciones[spell] = { rama, fila, col, max }).
--
--   local A = ARBOL177(M, "WARRIOR", build, { libres = 0, activos = { [spell] = rangos }, extra = { spell... }, nombres = {...},
--                                             pos = { [spell] = { rama, fila, col, max } } })
--   Sin posiciones en los datos de la clase (el guerrero se revisó contra Forever y no las trae), cada talento del build
--   va en la fila que abren los puntos que lleva su rama antes que él; los de `extra`, en `pos`.
--   A.porSpell[spell] -> nodo { id, spell, g, fila, max, activo } ; A.compradas ; A.devolver()
function ARBOL177(M, clase, b, o)
  o = o or {}
  local N = AlfaNucleo
  local T = M.Arbol
  local def = M.DatosClase(clase)
  local ESPECS, k = {}, 0
  for clave, sp in pairs(def.especialidades or {}) do ESPECS[clave] = sp.indice or 9 end
  local nodos, orden, porSpell = {}, {}, {}
  local siguiente = 100
  local function nodo(spell, rama, fila, col, max)
    siguiente = siguiente + 1
    local g = ESPECS[rama] or 1
    local n = { id = siguiente, spell = spell, g = g, fila = fila, max = max, activo = 0,
      x = (g - 1) * 4000 + 1000 + (col - 1) * 600, y = 1000 + (fila - 1) * 600 }
    nodos[n.id], porSpell[spell] = n, n
    orden[#orden + 1] = n.id
    return n
  end
  local pos = {}
  for s, p in pairs(def.posiciones or {}) do pos[s] = p end
  local enRamaAntes, maxDe, col = 0, {}, 0
  for _, t in ipairs(b.talentos) do maxDe[t[1]] = math.max(maxDe[t[1]] or 0, t[2]) end
  for _, t in ipairs(b.talentos) do
    if not pos[t[1]] then
      col = col + 1
      pos[t[1]] = { b.spec, math.min(7, math.floor(enRamaAntes / 5) + 1), (col - 1) % 4 + 1, maxDe[t[1]] }
    end
    enRamaAntes = enRamaAntes + 1
  end
  for s, p in pairs(o.pos or {}) do pos[s] = p end
  local usados = {}
  for _, t in ipairs(b.talentos) do usados[t[1]] = true end
  for _, s in ipairs(o.extra or {}) do usados[s] = true end
  local spells = {}
  for s in pairs(usados) do spells[#spells + 1] = s end
  table.sort(spells)
  for _, s in ipairs(spells) do
    local p = pos[s]
    if p then nodo(s, p[1], p[2], p[3], p[4]) end
  end
  for s, r in pairs(o.activos or {}) do if porSpell[s] then porSpell[s].activo = r end end
  local function enRama(g)
    local s = 0
    for _, n in pairs(nodos) do if n.g == g then s = s + n.activo end end
    return s
  end
  local estado = { compradas = {}, libres = o.libres or 0, porSpell = porSpell, nodos = nodos }
  local viejo = { C_Traits = C_Traits, C_ClassTalents = C_ClassTalents, nombre = C_Spell.GetSpellName }
  if o.nombres then
    local antes = C_Spell.GetSpellName
    C_Spell.GetSpellName = function(id) return o.nombres[id] or antes(id) end
  end
  local grupos = {}
  for clave, g in pairs(ESPECS) do grupos[#grupos + 1] = { groupID = g, displayName = clave, orderIndex = g } end
  C_ClassTalents = { GetActiveConfigID = function() return 1 end, CanEditTalents = function() return true end,
    CommitConfig = function() return true end }
  C_Traits = {
    GetConfigInfo = function() return { treeIDs = { 10 } } end,
    GetTreeNodes = function() return orden end,
    GetNodeInfo = function(_, id)
      local n = nodos[id]
      if not n then return nil end
      local libre = enRama(n.g) >= 5 * (n.fila - 1)
      return { ID = id, isVisible = true, activeEntry = { entryID = id }, maxRanks = n.max, activeRank = n.activo,
        currentRank = n.activo, canPurchaseRank = libre and n.activo < n.max and estado.libres > 0,
        isAvailable = libre, meetsEdgeRequirements = true, posX = n.x, posY = n.y, groupIDs = { n.g }, visibleEdges = {} }
    end,
    GetEntryInfo = function(_, e) return { definitionID = e } end,
    GetDefinitionInfo = function(d) return { spellID = nodos[d] and nodos[d].spell } end,
    GetGroupDisplayInfoByTreeID = function() return grupos end,
    GetGroupCurrencyInfo = function() return {} end,
    GetTreeCurrencyInfo = function() return { { quantity = estado.libres, spent = 0 } } end,
    ConfigHasStagedChanges = function() return false end,
    PurchaseRank = function(_, id)
      local n = nodos[id]
      if n and n.activo < n.max and estado.libres > 0 then
        n.activo, estado.libres = n.activo + 1, estado.libres - 1
        estado.compradas[#estado.compradas + 1] = n.spell
        return true
      end
      return false
    end,
    CommitConfig = function() return true end, RollbackConfig = function() end,
  }
  local d = N.Datos(M.ID)
  local fotos = d.arboles
  d.arboles = nil
  T.Invalidar()
  estado.devolver = function()
    C_Traits, C_ClassTalents, C_Spell.GetSpellName = viejo.C_Traits, viejo.C_ClassTalents, viejo.nombre
    d.arboles = fotos
    T.Invalidar()
  end
  return estado
end
