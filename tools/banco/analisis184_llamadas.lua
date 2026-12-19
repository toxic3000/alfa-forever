-- banco: BANCO_FIEL=1
PRUEBA_AREA("1.8.4 análisis llamadas")
BANCO_MOMENTOS = true
dofile("tools/banco/lento.lua")
dofile("tools/banco/bolsas184.lua")
BOLSAS184.Poner(3)
JUGADOR_TOXIC()
LENTO.Instalar()
local quien = {}
local nombres = { "GetRealmName", "GetServerTime", "IsQuestFlaggedCompleted", "IsOnQuest", "GetUnitSpeed", "GetCVar", "GetMapInfo" }
local function espiar(t, k)
  local f = t[k] if type(f) ~= "function" then return end
  t[k] = function(...)
    local d = debug.getinfo(2, "Sl") local c = debug.getinfo(3, "Sl") if k == "GetRealmName" then d = debug.getinfo(6, "Sl") c = debug.getinfo(7, "Sl") end
    local s = k .. " " .. (d and d.short_src:match("[%w_]+[\\/][%w_]+%.lua") or "?") .. ":" .. (d and d.currentline or 0) .. " < " .. (c and (c.short_src:match("[%w_]+[\\/][%w_]+%.lua") or "?") .. ":" .. c.currentline or "?")
    quien[s] = (quien[s] or 0) + 1
    return f(...)
  end
end
ENTRAR_FIEL({ asentado = true })
for _, k in ipairs(nombres) do if type(_G[k]) == "function" then espiar(_G, k) end end
espiar(C_Map, "GetMapInfo") espiar(C_QuestLog, "IsOnQuest") espiar(C_QuestLog, "IsQuestFlaggedCompleted")
PASO("sesion corta", function()
  Alfa.Fire("SHOW_OPTIONS", "inicio") CUADROS_JUEGO(5, 60)
  FIRE_EVENT("BAG_UPDATE", 1) FIRE_EVENT("BAG_UPDATE_DELAYED") CUADROS_JUEGO(5, 60)
  FIRE_EVENT("BANKFRAME_OPENED") CUADROS_JUEGO(5, 60)
  FIRE_EVENT("MERCHANT_SHOW") CUADROS_JUEGO(5, 60) FIRE_EVENT("MERCHANT_CLOSED") CUADROS_JUEGO(5, 60)
  PANTALLA_DE_CARGA(0, -3809, -829) CUADROS_JUEGO(5, 60)
  local l = {} for k, v in pairs(quien) do l[#l + 1] = { k, v } end table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, 16 do if l[i] then print(l[i][2], l[i][1]) end end
end)
PRUEBA_FIN()
