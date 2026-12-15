-- Prueba de la 1.7.9 (mejora 49): la entrada de la mazmorra dice tus misiones de ahí.
--
-- Antes el globo de la entrada decía niveles y jefes; tus misiones de adentro solo las contaba la
-- brújula ya dentro. Ahora: «Tienes 2 misiones aquí» (con Mayús, cuáles). Con 0, nada. Y el globo
-- nunca carga los datos de Alfa (si no están, no dice nada).
PRUEBA_AREA("1.7.9 mapa entrada con misiones")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D = Mz and Mz.D
local Capa = Mz and Mz.Capa

local function cuadro()
  local t = { lineas = {} }
  function t:SetText(s) self.lineas = { s } end
  function t:AddLine(s) self.lineas[#self.lineas + 1] = tostring(s) end
  function t:AddDoubleLine(a) self.lineas[#self.lineas + 1] = tostring(a) end
  return t
end

local key, qids
PASO("una mazmorra con misiones en los datos", function()
  local AD = AlfaDatos
  if not REVISA(AD and AD.Cargar and D and Capa, "faltan los datos o la capa de mazmorras") then return end
  AD.Cargar()
  for mapa, k in pairs(D.CLAVES or {}) do
    local m = AD.Mazmorra(mapa)
    if m and #m.misiones >= 3 and (not key or k < key) then key, qids = k, m.misiones end
  end
  REVISA(key, "ninguna mazmorra tiene misiones en los datos")
end)

local function globo(enMision, mayus)
  local pin
  for _, p in ipairs(Capa.Pines()) do if p.dungeonKey == key then pin = p break end end
  if not pin then
    -- (la entrada aún no se guardó en la cuenta de prueba: el globo es el mismo)
    pin = { tooltip = nil }
  end
  local t = cuadro()
  local mi = {}
  for _, q in ipairs(enMision) do mi[q] = true end
  local sh = IsShiftKeyDown
  IsShiftKeyDown = function() return mayus and true or false end
  -- (el banco no sabe los títulos de las misiones; el juego sí, de tu registro)
  CON(AlfaDatos, { Nombre = function(tipo, id) return tipo == "mision" and ("Misión " .. id) or nil end }, function()
    CON(N.Cliente, { EnMision = function(id) return mi[id] == true end }, function()
      if pin.tooltip then pin.tooltip(t) else t:SetText("?") Capa.LineaMisiones(t, key) end
    end)
  end)
  IsShiftKeyDown = sh
  return t.lineas
end

PASO("con dos misiones tuyas, el globo lo dice", function()
  if not (key and Capa) then return end
  local l = globo({ qids[1], qids[2] })
  local s = table.concat(l, " | ")
  REVISA(s:find("Tienes 2 misiones aquí", 1, true), "el globo de la entrada no dice tus misiones: " .. s)
  local l2 = globo({ qids[1], qids[2] }, true)
  REVISA(#l2 == #l + 1, "con Mayús no dice cuáles (una línea más): " .. table.concat(l2, " | "))
  local l1 = globo({ qids[1] })
  REVISA(table.concat(l1, " | "):find("Tienes 1 misión aquí", 1, true), "con una no dice «1 misión»")
  local l3 = globo({ qids[1], qids[2], qids[3] }, true)
  REVISA(table.concat(l3, " | "):find("y 1 más", 1, true), "con tres y Mayús no resume: " .. table.concat(l3, " | "))
end)

PASO("sin misiones tuyas, nada", function()
  if not (key and Capa) then return end
  local s = table.concat(globo({}), " | ")
  REVISA(not s:find("Tienes", 1, true), "sin misiones dice algo: " .. s)
end)

PASO("en pelea no se cuenta nada", function()
  if not (key and Capa) then return end
  local lock = InCombatLockdown
  InCombatLockdown = function() return true end
  local s = table.concat(globo({ qids[1] }), " | ")
  InCombatLockdown = lock
  REVISA(not s:find("Tienes", 1, true), "en pelea contó misiones: " .. s)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
