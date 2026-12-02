-- Análisis 1.5.6 (rendimiento): saquear con las bolsas de Alfa abiertas y cerradas. Cada botín es
-- un BAG_UPDATE de su bolsa y un BAG_UPDATE_DELAYED; con 29 oyentes de BAG_UPDATE_DELAYED en Alfa.
-- Mide 30 botines seguidos (uno por segundo de juego): lo que cuesta cada uno y el peor.
-- banco: BANCO_FIEL=1
-- banco: BANCO_PERFIL=1
local clock = PERFIL_RELOJ or os.clock
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
PRUEBA_ENTRAR()
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
-- (M.Luego de Bolsas envuelve todo en una función suya: aquí cada una con su clave)
do
  local B = NS_OF("Alfa_Bolsas")
  local luego0 = B and B.Luego
  if luego0 then
    B.Luego = function(seg, fn)
      local k = "luego " .. PERFIL_CLAVE(fn)
      return luego0(seg, function(...) local m0, t0 = PERFIL_MARCA(), PERFIL_RELOJ() fn(...) PERFIL_SUMAR(k, PERFIL_RELOJ() - t0, m0) end)
    end
  end
end
local function botines(titulo)
  local peor, suma = 0, 0
  for _, t in ipairs({ PERFIL_KB, PERFIL_T, PERFIL_N }) do for k in pairs(t) do t[k] = nil end end
  collectgarbage("collect") collectgarbage("stop")
  local m0 = collectgarbage("count")
  for i = 1, 30 do
    local t0 = clock()
    FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: |cffffffff|Hitem:2589::::::::1:::::::::|h[Paño de lino]|h|r.", "", "", "", "Toxic")
    FIRE_EVENT("BAG_UPDATE", i % 5)
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    RUN_TIMERS(1) TIEMPO_CORTO(0.1)
    local dt = (clock() - t0) * 1000
    suma = suma + dt
    if dt > peor then peor = dt end
  end
  local kb = collectgarbage("count") - m0
  collectgarbage("restart")
  print(string.format("BOTIN %-18s 30 botines: %.1f ms cada uno (peor %.1f ms), %.0f KB cada uno (con lo del banco)", titulo, suma / 30, peor, kb / 30))
  local l = {}
  for k, t in pairs(PERFIL_T) do
    if k ~= "reloj N.Reloj (todo)" and not (k:find("^OnEvent ") and k:find("Base[/\\]Eventos%.lua:")) then l[#l + 1] = { k, t, PERFIL_N[k] or 0, PERFIL_KB[k] or 0 } end
  end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(6, #l) do print(string.format("   %7.1f ms  x%-4d %6.0f KB  %s", l[i][2] * 1000, l[i][3], l[i][4], l[i][1])) end
end
botines("bolsas cerradas")
-- La ventana de las bolsas (la B): /alfa bolsas abrir.
SlashCmdList.ALFA("bolsas abrir") RUN_TIMERS(3) TIEMPO_CORTO(0.3)
botines("ventana de bolsas")
SlashCmdList.ALFA("bolsas abrir") RUN_TIMERS(3)
-- La página Bolsas de la ventana de Alfa abierta mientras saqueas.
SlashCmdList.ALFA("bolsas") RUN_TIMERS(3)
botines("página Bolsas")
SlashCmdList.ALFA("bolsas") RUN_TIMERS(3)
print("errors: " .. #ERRORS)
