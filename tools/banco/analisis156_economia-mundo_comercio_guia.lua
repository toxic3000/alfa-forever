-- Análisis 1.5.6 (economía y mundo): lo que cuesta «lo que la guía te pide más adelante»
-- (Alfa_Comodidades/ParaDespues.lua) cada vez que se rehace. Solo mide.
--   ALFA_DIST=dist156-economia-mundo BANCO_FIEL=1 python -I tools/escena.py analisis156_economia-mundo_comercio_guia.lua
PRUEBA_AREA("análisis 1.5.6 lo que pide la guía")
local clock = os.clock
PRUEBA_ENTRAR()
TIEMPO(3)
local Cm = NS_OF("Alfa_Comodidades")
local PD = Cm and Cm.ParaDespues
local G = rawget(_G, "AlfaGuia")
local a = G and G.Actual and G.Actual()
print("guía:", a and (a.id or a.titulo or "?") or "ninguna", "pasos:", a and a.pasos and #a.pasos or 0, "desde:", G and G.Indice and G.Indice() or "?")
local aceptar = 0
for _, p in ipairs(a and a.pasos or {}) do
  for _, o in ipairs(type(p) == "table" and p.objetivos or {}) do if o.tipo == "aceptar" then aceptar = aceptar + 1 end end
end
print("metas «aceptar» en la guía:", aceptar)

local function medir(nombre, fn, veces)
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), clock()
  for _ = 1, veces or 1 do fn() end
  local ms, kb = (clock() - t0) * 1000 / (veces or 1), (collectgarbage("count") - m0) / (veces or 1)
  collectgarbage("restart")
  print(("%-52s %7.1f ms  %7.0f KB"):format(nombre, ms, kb))
end

if PD then
  medir("rehacer la lista (PD.Olvidar + PD.Paso)", function() PD.Olvidar() PD.Paso(2589) end, 3)
  medir("con la lista hecha (PD.Paso)", function() PD.Paso(2589) end, 100)
  -- Lo que la invalida: cada QUEST_LOG_UPDATE.
  medir("QUEST_LOG_UPDATE + alguien pregunta (protegido)", function()
    FIRE_EVENT("QUEST_LOG_UPDATE")
    local C = rawget(_G, "AlfaComodidades")
    if C and C.Protegido then C.Protegido(2589) end
  end, 3)
end

-- El caso del juego: bolsas casi llenas (2 libres) y saqueas un objeto de misión.
do
  local TAM = { [0] = 16, [1] = 16 }
  local B = { [0] = {}, [1] = {} }
  for b = 0, 1 do for s = 1, 16 do if not (b == 1 and s >= 15) then B[b][s] = { itemID = 2589 + s, stackCount = 1, quality = (s % 4 == 0) and 0 or 1 } end end end
  C_Container.GetContainerNumSlots = function(b) return TAM[b] or 0 end
  C_Container.GetContainerItemInfo = function(b, s) local t = B[b] return t and t[s] or nil end
  C_Container.GetContainerNumFreeSlots = function(b)
    local t = B[b] if not t then return 0, 0 end
    local n = 0 for s = 1, TAM[b] or 0 do if not t[s] then n = n + 1 end end return n, 0
  end
  RUN_TIMERS(2)
  if PD then PD.Paso(1) end
  medir("saquear con 2 libres (QUEST_LOG_UPDATE + BAG_UPDATE_DELAYED)", function()
    FIRE_EVENT("QUEST_LOG_UPDATE")
    FIRE_EVENT("BAG_UPDATE", 0)
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    RUN_TIMERS(1)
  end, 3)
end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
