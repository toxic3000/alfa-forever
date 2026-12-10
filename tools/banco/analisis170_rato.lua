-- banco: BANCO_FIEL=1
-- Medida (1.7.0, E11): el pedazo más largo entre miradas al reloj al armar la primera vuelta de oro.
PRUEBA_AREA("1.7.0 medida de la vuelta de oro")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
local AD = AlfaDatos
AD.Cargar()
AD.CargarBotin()
local Ru = NS_OF("Alfa_Rutas")
local CoM = NS_OF("Alfa_Comercio")
local H, Vt, G = AlfaRuta.Hacer, Ru.Vuelta, Ru.Guia
if not REVISA(H and type(H.Rato) == "function" and type(H.ArmarRato) == "function", "no hay «Hacer oro un rato» (AlfaRuta.Hacer.Rato)") then return PRUEBA_FIN() end
local format = string.format
local MIA = "mis-rutas/hacer"
local reloj = 1770000000
time = function() return reloj end
CanMerchantRepair = function() return true end

local function info(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)") or tostring(x):match("^(%d+)$"))
  if not id then return nil end
  return "Botín " .. id, "|cffffffff|Hitem:" .. id .. "::::::::|h[Botín " .. id .. "]|h|r", 1, 30, 1, "Varios", "Varios", 20, "", 134400, 50, 7, 0, 0
end
C_Item.GetItemInfo, GetItemInfo = info, info
local r = CoM.Reino()
local function precio(id, cobre)
  r.p[id], r.h[id] = nil, nil
  if cobre then CoM.Anotar(id, cobre, 20, 1) end
end

local function estoy(mapa, x, y)
  FIEL_POSICION_MAPA(mapa, x, y)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(2)
end
local ahora = PERFIL_RELOJ or os.clock
local Rc = NS_OF("Alfa_Recoleccion")
Rc.R.Habilidad = function(tipo) return tipo == "mineria" and 150 or nil end -- (minero: con nodos en la vuelta)
local AR = rawget(_G, "AlfaRecoleccion")
if AR and AR.ParaOro then
  local real = AR.ParaOro
  AR.ParaOro = function(...) local a = ahora() local r1, r2 = real(...) print(string.format("  ParaOro %.1f ms", (ahora() - a) * 1000)) return r1, r2 end
end
if not rawget(_G, "MIDE_SIN_BASE") then Rc.R.CargarBase(true) end -- (quien recolecta ya la trae desde que entró)
for vez = 1, 3 do
  local t0, n, peor, donde, todo = ahora(), 0, 0, "?", ahora()
  local ok, res = pcall(H.ArmarRato, 60, function()
    local d = (ahora() - t0) * 1000
    n = n + 1
    if d >= 6 then
      local i, j = debug.getinfo(2, "Sl"), debug.getinfo(3, "Sl")
      print(string.format("    %.0f ms antes de %s:%d < %s:%d", d, (i.short_src or "?"):match("[^/\\\\]+$"), i.currentline, (j and j.short_src or "?"):match("[^/\\\\]+$"), j and j.currentline or 0))
    end
    if d > peor then
      peor = d
      local i = debug.getinfo(2, "Sl")
      donde = i and ((i.short_src or "?"):match("[^/\\]+$") .. ":" .. tostring(i.currentline)) or "?"
    end
    t0 = ahora()
  end)
  local fin = (ahora() - t0) * 1000
  print(string.format("VEZ %d: %s total %.0f ms, %d miradas, pedazo más largo %.1f ms (antes de %s), último tramo %.1f ms", vez, tostring(ok and (res and "bien" or "nada")), (ahora() - todo) * 1000, n, peor, donde, fin))
end
PRUEBA_FIN()
