-- Ayuda de prueba_172_pieza_floja.lua y analisis172_floja.lua: viste a tu personaje con piezas de verdad del catálogo de
-- Alfa y hace que el juego simulado las conozca (nombre, nivel, estadísticas). Los nombres son inventados: «Pieza N».
--   F172.Vestir({ atras = 8, floja = 3, vacias = { 2, 13, 14 } })   todo unos `atras` niveles abajo; `floja`, 10 más abajo
--   F172.Poner(ranura, id | nil) ; F172.PUESTO[ranura] = id
--   F172.Buscar() -> r | false | nil, s de reloj, ms del pedazo más largo
F172 = { PUESTO = {} }
local N, AD = AlfaNucleo, AlfaDatos
AD.Cargar()
AD.CargarObjetos()
local LOC = { [1] = "HEAD", [2] = "NECK", [3] = "SHOULDER", [5] = "CHEST", [20] = "ROBE", [6] = "WAIST", [7] = "LEGS", [8] = "FEET", [9] = "WRIST",
  [10] = "HAND", [11] = "FINGER", [12] = "TRINKET", [13] = "WEAPON", [14] = "SHIELD", [15] = "RANGED", [16] = "CLOAK", [17] = "2HWEAPON",
  [21] = "WEAPONMAINHAND", [22] = "WEAPONOFFHAND", [23] = "HOLDABLE", [25] = "THROWN", [26] = "RANGEDRIGHT", [28] = "RELIC" }
local STAT = { str = "ITEM_MOD_STRENGTH_SHORT", agi = "ITEM_MOD_AGILITY_SHORT", sta = "ITEM_MOD_STAMINA_SHORT",
  int = "ITEM_MOD_INTELLECT_SHORT", spi = "ITEM_MOD_SPIRIT_SHORT", armor = "RESISTANCE0_NAME", dps = "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" }
local function idDe(x) return tonumber(tostring(x):match("item:(%d+)")) or tonumber(x) end
function F172.Enlace(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[Pieza " .. id .. "]|h|r" end
local CI = C_Item
CI.GetItemInfo = function(x)
  local id = idDe(x)
  local o = id and AD.Objeto(id)
  if not o then return nil end
  return "Pieza " .. id, F172.Enlace(id), o.calidad, o.ilvl, o.req, "Tipo", "x", 1, "INVTYPE_" .. (LOC[o.inv] or "NON_EQUIP"), 134400, o.venta, o.clase, o.subclase
end
CI.GetItemNameByID = function(x) local id = idDe(x) return id and AD.Objeto(id) and "Pieza " .. id or nil end
CI.GetItemInfoInstant = function(x)
  local id = idDe(x)
  local o = id and AD.Objeto(id)
  if not o then return nil end
  return id, "Tipo", "x", "INVTYPE_" .. (LOC[o.inv] or "NON_EQUIP"), 134400, o.clase, o.subclase
end
CI.GetDetailedItemLevelInfo = function(x) local o = AD.Objeto(idDe(x) or 0) return o and o.ilvl or nil end
CI.GetItemStats = function(x)
  local o, out = AD.Objeto(idDe(x) or 0), {}
  for k, v in pairs(o and o.stats or {}) do if STAT[k] then out[STAT[k]] = v end end
  return out
end
GetInventoryItemLink = function(u, r) return F172.PUESTO[r] and F172.Enlace(F172.PUESTO[r]) or nil end
GetInventoryItemID = function(u, r) return F172.PUESTO[r] end
F172.BOLSAS = {}
CI.GetItemCount = function(x) return F172.BOLSAS[idDe(x) or 0] or 0 end
-- (los nombres del mundo, también inventados)
local n0 = AD.Nombre
AD.Nombre = function(tipo, id)
  if tipo == "pnj" then return "Pnj " .. tostring(id) end
  if tipo == "mision" then return "Misión " .. tostring(id) end
  if tipo == "instancia" then return "Mazmorra " .. tostring(id) end
  if tipo == "area" or tipo == "mapa" then return "Zona " .. tostring(id) end
  return n0(tipo, id)
end
function F172.Poner(r, id) F172.PUESTO[r] = id end
local RANURA = { [1] = 1, [2] = 2, [3] = 3, [15] = 16, [5] = 5, [9] = 9, [10] = 10, [6] = 6, [7] = 7, [8] = 8, [11] = 11, [12] = 11, [13] = 12, [14] = 12, [16] = 13, [17] = 14 }
function F172.Vestir(op)
  op = op or {}
  local Eq = N.Equipo
  Eq.Invalidar()
  local yo = Eq.Jugador()
  local nivel = UnitLevel("player")
  F172.PUESTO = {}
  local vacias = {}
  for _, r in ipairs(op.vacias or {}) do vacias[r] = true end
  local quiere = {}
  for r, inv in pairs(RANURA) do
    if not vacias[r] then quiere[r] = { inv = inv, nivel = math.max(1, nivel - (op.atras or 6) - (r == op.floja and 10 or 0)) } end
  end
  AD.CadaObjeto(function(id)
    local o = AD.Objeto(id)
    if not o or o.calidad ~= 2 or (o.req or 0) < 1 or id > 25000 then return end
    for r, q in pairs(quiere) do
      if q.inv == o.inv then
        local d = math.abs(o.req - q.nivel) * 10
        if not (q.d and q.d <= d) and F172.PUESTO[r == 12 and 11 or r == 14 and 13 or 0] ~= id then
          local info = Eq.DeRegistro({ inv = o.inv, clase = o.clase, subclase = o.subclase, req = o.req, calidad = 2, stats = o.stats, allow = o.clases }, id)
          local ok, _, desde = Eq.Usable(info)
          local s = ok and (desde or 0) <= nivel and Eq.Puntuar(info, Eq.Pesos())
          if s and s > 0 then q.d, F172.PUESTO[r] = d, id end
        end
      end
    end
  end)
  Eq.Invalidar()
end

function F172.Buscar()
  local Fl = NS_OF("Alfa_Builds").Floja
  local r, listo = nil, false
  local T = N.Tarea
  if T and T.Reiniciar then T.Reiniciar() end
  local t0 = os.clock()
  Fl.Buscar(function(x) r, listo = x, true end)
  local n = 0
  while not listo and n < 3000 do TIEMPO(0.03) n = n + 1 end
  local m = T and T.Medidas and T.Medidas() or {}
  return r, os.clock() - t0, m.peor, n, listo, m.quien
end
