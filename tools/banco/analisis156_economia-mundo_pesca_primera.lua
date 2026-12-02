-- Análisis 1.5.6 (economía y mundo): la primera vez que pescas con Alfa.
--
-- Un pescador con su caña puesta y unas lombrices en la bolsa abre el modo pesca: ¿cuántas ventanas de Alfa
-- le salen a la vez, cuántos toques hasta lanzar y qué le dice la Guía de pesca sobre dónde subir?
-- (Mocks copiados de prueba_138_pesca.lua.)
SNAPSHOTS = {}
BANCO_LETRA = 0.64 -- (como prueba.lua y las galerías: el banco mide las letras a ojo)
local function SNAP(name, root, extra)
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[name] = { entries = entries, l = l, b = b, w = w, h = h }
end
local pasos = 0
local function step(nombre, fn, ...)
  pasos = pasos + 1
  local antes = #ERRORS
  local ok, e = xpcall(fn, debug.traceback, ...)
  if not ok then NOTE("paso " .. nombre, e) end
  if #ERRORS > antes then
    print("FALLA EN: " .. nombre)
    for i = antes + 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 700)) end
  end
end
local function check(cond, msg) if not cond then NOTE("1.3.8 pesca", msg) end end
local function T(n) RUN_TIMERS(n or 3) end

---------------------------------------------------------------------------
-- El juego simulado: cañas, armas, un cebo, bolsas
---------------------------------------------------------------------------
local CANA, CANA2, ESPADA, ESPADA2, ESCUDO, MANDOBLE, VARITA, GORRO, CEBO = 6256, 6365, 25, 2131, 2129, 2132, 5069, 1000, 6530
local NOMBRES = { [CANA] = "Caña de pescar", [CANA2] = "Caña robusta", [ESPADA] = "Espada corta", [ESPADA2] = "Espada nueva",
  [ESCUDO] = "Escudo", [MANDOBLE] = "Mandoble", [VARITA] = "Varita chispeante", [GORRO] = "Gorro", [CEBO] = "Lombrices",
  [6289] = "Pargo de barro crudo", [6292] = "Pargo de barro de 10 libras", [6351] = "Cofre del agua", [6358] = "Boca negra aceitosa" }
local function enlace(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. (NOMBRES[id] or ("#" .. id)) .. "]|h|r" end
local INFO = {
  [CANA] = { "INVTYPE_2HWEAPON", 2, 20 }, [CANA2] = { "INVTYPE_2HWEAPON", 2, 20 }, [ESPADA] = { "INVTYPE_WEAPON", 2, 7 },
  [ESPADA2] = { "INVTYPE_WEAPON", 2, 7 }, [ESCUDO] = { "INVTYPE_SHIELD", 4, 6 }, [MANDOBLE] = { "INVTYPE_2HWEAPON", 2, 8 },
  [VARITA] = { "INVTYPE_RANGEDRIGHT", 2, 19 }, [GORRO] = { "INVTYPE_HEAD", 4, 1 }, [CEBO] = { "", 0, 8 },
  [6289] = { "", 0, 0 }, [6292] = { "", 0, 0 }, [6351] = { "", 15, 0 }, [6358] = { "", 7, 8 },
}
Enum.ItemClass = { Weapon = 2, Armor = 4, Consumable = 0 }
Enum.ItemWeaponSubclass = { Fishingpole = 20 }
C_Item.GetItemInfoInstant = function(x)
  local id = tonumber(x) or tonumber(tostring(x):match("item:(%d+)"))
  local i = id and INFO[id]
  if not i then return nil end
  return id, "", "", i[1], 134400 + id % 50, i[2], i[3]
end
C_Item.GetItemNameByID = function(id) return NOMBRES[id] end
local puesto = { [16] = enlace(CANA) }
GetInventoryItemLink = function(_, r) return puesto[r] end
GetInventoryItemID = function(_, r) local l = puesto[r] return l and tonumber(l:match("item:(%d+)")) end
local bolsa = {}   -- ranura -> { id, n, bono }
local function enBolsa(id, n, bono)
  for s = 1, 16 do if not bolsa[s] then bolsa[s] = { id = id, n = n or 1, bono = bono } return s end end
end
local function sacarDeBolsa(id)
  for s = 1, 16 do if bolsa[s] and bolsa[s].id == id then bolsa[s] = nil return true end end
end
C_Container = C_Container or {}
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerItemLink = function(b, s) local i = b == 0 and bolsa[s] return i and enlace(i.id) or nil end
C_Item.GetItemCount = function(id)
  local n = 0
  for s = 1, 16 do if bolsa[s] and bolsa[s].id == id then n = n + bolsa[s].n end end
  return n
end
-- La bonificación de pesca sale de la descripción (Equipo.lua).
C_TooltipInfo = C_TooltipInfo or {}
C_TooltipInfo.GetBagItem = function(b, s)
  local i = b == 0 and bolsa[s]
  if i and i.bono then return { lines = { { leftText = "Equipado: Pesca aumentada en +" .. i.bono .. "." } } } end
  return { lines = {} }
end
C_TooltipInfo.GetInventoryItem = function() return { lines = {} } end
local equipados = {}
local combate = false
InCombatLockdown = function() return combate end
C_Item.EquipItemByName = function(l, r)
  equipados[#equipados + 1] = { l, r }
  if combate and r ~= 16 and r ~= 17 and r ~= 18 then NOTE("1.3.8 pesca", "se pidió armadura en combate: ranura " .. tostring(r)) end
  local id = tonumber(tostring(l):match("item:(%d+)"))
  if id then sacarDeBolsa(id) end
  if puesto[r] then local viejo = tonumber(puesto[r]:match("item:(%d+)")) if viejo then enBolsa(viejo) end end
  puesto[r] = l
end
local teclaPelear = nil
GetBindingKey = function(a) if a == "CLICK AlfaPescaPelear:LeftButton" then return teclaPelear end return nil end

FIRE_EVENT("PLAYER_LOGIN")
do
  local B = rawget(_G, "AlfaBienvenida")
  AlfaNucleo.Datos("bienvenida").respondio = B and B.VERSION or 99
  AlfaNucleo.Datos("bienvenida").versionVista = B and B.VersionAlfa and B.VersionAlfa() or "9.9.9"
  AlfaNucleo.Datos("bienvenida").recorrido = true
end
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
T(10)
if AlfaBienvenida then AlfaBienvenida.Pendiente = function() return false end end

local P = NS_OF("Alfa_Pesca")
local N = AlfaNucleo
local Eq, Pe, E, Pv, Pz, J = P.Eq, P.Pelear, P.E, P.Previa, P.Pez, P.Jauria
check(Eq and Pe and E and Pv and Pz and J, "faltan piezas de la pesca 1.3.8 (Previa, Pescador, Jauría)")
if not (Eq and Pe and E and Pv and Pz and J) then print(string.format("PRUEBA: 1.3.8 pesca, %d pasos, %d errores", pasos, #ERRORS)) return end

local avisos = {}
local aviso = N.Kit.Aviso
N.Kit.Aviso = function(o) avisos[#avisos + 1] = o return aviso(o) end
local function ultimoAviso(id)
  for i = #avisos, 1, -1 do if avisos[i].id == id then return avisos[i] end end
  return nil
end
local boton = rawget(_G, "AlfaPescaPelear")
local enCombateAttr = {}
local setAttr = boton.SetAttribute
boton.SetAttribute = function(self, k, v)
  if InCombatLockdown() then enCombateAttr[#enCombateAttr + 1] = k end
  return setAttr(self, k, v)
end
local function previaVisible() local v = rawget(_G, "AlfaPescaPrevia") return v ~= nil and v:IsShown() end
local function cerrarTodo()
  if P.Modo() then P.CerrarModo() end
  Pv.Cerrar()
  T(5)
end

local function visible(nombre) local v = rawget(_G, nombre) return v ~= nil and v.IsShown and v:IsShown() end
local function contarVentanas()
  local l = {}
  for _, n in ipairs({ "AlfaPescaPrevia", "AlfaPescaBarra", "AlfaPescaMetas", "AlfaPescaVentana" }) do
    if visible(n) then l[#l + 1] = n end
  end
  local mt = P.Metas and P.Metas.Visible and P.Metas.Visible()
  if mt then l[#l + 1] = "metas" end
  local br = P.Barra and P.Barra.Barra and P.Barra.Barra()
  if br and br:IsShown() then l[#l + 1] = "barra" end
  for _, v in ipairs(N.Kit.VENTANAS or {}) do
    if v.IsShown and v:IsShown() then l[#l + 1] = tostring(v:GetName() or v._origen or "ventana Kit") end
  end
  return l
end

step("primera vez: abrir el modo con caña puesta y lombrices", function()
  enBolsa(CEBO, 12)
  P.Habilidad = function() return 120, 150 end -- Pesca 120 de 150
  Eq.Marcar()
  local n0 = #avisos
  P.AbrirModo()
  T(5)
  local l = contarVentanas()
  print("MEDIDA al abrir el modo pesca se ven: " .. #l .. " -> " .. table.concat(l, ", "))
  print("MEDIDA avisos al abrir: " .. (#avisos - n0))
  print("MEDIDA meta del día: " .. tostring(P.MetaDia and P.MetaDia.Fila and P.MetaDia.Fila() ~= nil))
  -- Toques de tu tecla hasta lanzar (cada toque hace un paso del plan).
  local pasos = {}
  for i = 1, 4 do
    local p = Eq.Plan()
    pasos[#pasos + 1] = p.fase
    if p.fase == "lanzar" then break end
    if p.fase == "cebo" then Eq.CeboActivo = function() return true end end
    if p.fase == "equipo" then for _, c in ipairs(p.equipar) do puesto[c.ranura] = enlace(c.id or CANA) end Eq.Marcar() end
  end
  print("MEDIDA toques de la tecla hasta lanzar: " .. #pasos .. " (" .. table.concat(pasos, " > ") .. ")")
  cerrarTodo()
end)

step("la Guía de la pesca: «Sigue subiendo»", function()
  local G = P.Guia
  local d = G and G.SiguientePaso and G.SiguientePaso()
  print("MEDIDA Guia.SiguientePaso expuesta: " .. tostring(d ~= nil))
end)

print(string.format("PRUEBA: 1.5.6 análisis pesca, %d pasos, %d errores", pasos, #ERRORS))
