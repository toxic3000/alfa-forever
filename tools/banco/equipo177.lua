-- Ayuda de las pruebas prueba_177_equipo_*.lua (1.7.7, mejoras de buildeo 29-40): objetos del juego simulados,
-- lo que llevas puesto, lo que hay en tus bolsas, los hechizos que sabes, tu nivel y tu poder de ataque.
--   Q177.Objeto(id, loc, clase, subclase, nivelMin, stats, velocidad)   stats con los nombres del juego (ITEM_MOD_*)
--   Q177.Enlace(id) ; Q177.Poner(ranura, id | nil) ; Q177.Bolsa({ id, ... }) ; Q177.Sabe(hechizo, si)
--   Q177.Nivel(n) ; Q177.PoderAtaque(n) ; Q177.Reiniciar()
-- Los nombres son inventados («Pieza N»). Antes de PRUEBA_ENTRAR, con dofile("tools/banco/equipo177.lua").
Q177 = { OBJ = {}, PUESTO = {}, SABE = {}, NIVEL = 23, AP = 0, VEL = {} }
local function idDe(x) return tonumber(tostring(x):match("item:(%d+)")) or tonumber(x) end
function Q177.Enlace(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[Pieza " .. id .. "]|h|r" end
function Q177.Objeto(id, loc, clase, sub, nivelMin, stats, vel)
  Q177.OBJ[id] = { loc, clase, sub, nivelMin or 1, stats or {} }
  Q177.VEL[id] = vel
end
local CI = C_Item
local real = { info = CI.GetItemInfo, stats = CI.GetItemStats, inst = CI.GetItemInfoInstant, inv = GetInventoryItemLink }
CI.GetItemInfo = function(x)
  local id = idDe(x)
  local o = id and Q177.OBJ[id]
  if not o then return real.info and real.info(x) end
  return "Pieza " .. id, Q177.Enlace(id), 2, o[4] + 5, o[4], "Tipo", "x", 1, o[1], 134400, 100, o[2], o[3]
end
CI.GetItemStats = function(x) local o = Q177.OBJ[idDe(x) or 0] if o then return o[5] end return real.stats and real.stats(x) or {} end
CI.GetItemInfoInstant = function(x)
  local id = idDe(x)
  local o = id and Q177.OBJ[id]
  if not o then return real.inst and real.inst(x) end
  return id, "Tipo", "x", o[1], 134400, o[2], o[3]
end
GetInventoryItemLink = function(u, r) local id = Q177.PUESTO[r] return id and Q177.Enlace(id) or nil end
GetInventoryItemID = function(u, r) return Q177.PUESTO[r] end
function Q177.Poner(r, id) Q177.PUESTO[r] = id end
-- Lo que hay en la mochila (bolsa 0), en orden.
function Q177.Bolsa(ids)
  if AlfaNucleo and AlfaNucleo.BolsasOlvidar then AlfaNucleo.BolsasOlvidar() end -- 1.8.4: la lectura de las bolsas se comparte; el banco cambia las bolsas sin aviso
  BANCO_BOLSAS[0] = {}
  BANCO_TAM[0] = 16
  for s, id in ipairs(ids or {}) do
    BANCO_BOLSAS[0][s] = { itemID = id, stackCount = 1, quality = 2, isLocked = false, isBound = false, iconFileID = 134400,
      hyperlink = Q177.Enlace(id) }
  end
end
-- Hechizos que sabes (IsPlayerSpell, como lo pregunta N.Cliente.ConoceHechizo sin C_SpellBook).
IsPlayerSpell = function(id) return Q177.SABE[id] == true end
function Q177.Sabe(h, si) Q177.SABE[h] = si and true or nil end
local ul = UnitLevel
UnitLevel = function(u, ...) if u == nil or u == "player" then return Q177.NIVEL end return ul(u, ...) end
function Q177.Nivel(n) Q177.NIVEL = n end
UnitAttackPower = function() return Q177.AP, 0, 0 end
function Q177.PoderAtaque(n) Q177.AP = n end
-- La velocidad del arma: de los datos de Alfa (AlfaDatos.Objeto, campo 22, en ms), como en el juego con el catálogo listo.
do
  local AD = rawget(_G, "AlfaDatos")
  if type(AD) == "table" then
    local obj, listos = AD.Objeto, AD.ObjetosListos
    AD.Objeto = function(id, ...)
      local n = tonumber(id)
      if n and Q177.OBJ[n] then return { id = n, velocidad = Q177.VEL[n] or 0, stats = {} } end
      return obj(id, ...)
    end
    AD.ObjetosListos = function(...) if next(Q177.VEL) then return true end return listos(...) end
  end
end
function Q177.Reiniciar()
  local E = AlfaNucleo.Equipo
  if E then E.Invalidar() end
end
