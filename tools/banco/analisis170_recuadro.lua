-- banco: BANCO_FIEL=1
-- Analisis de la 1.7.0 (no es una prueba): el recuadro de Toxic del 10/12, tal como lo pinta esta version.
-- Que dice, cuantas tarjetas y textos a la vez, que botones flotan y si los tiempos se contradicen.
--   BANCO_CAPTURAS=<carpeta> python -I tools/escena.py analisis170_recuadro.lua     (deja las fotos ahi)
PRUEBA_AREA("1.7.0 analisis del recuadro")
dofile("tools/banco/ruta170.lua")
local T = R170
T.bolsa[3] = { id = 4056, nombre = "Nota incinerada", mision = 624 }
local N = T.Entrar()
local Ru = T.Ru
local H, Vt, G, Rs = AlfaRuta.Hacer, Ru.Vuelta, Ru.Guia, Ru.Rastreador
local function nombre(n) local b = rawget(_G, n) return b and b:IsShown() and n or nil end

local function contar(que)
  local f = T.Recuadro()
  Rs.Pintar() RUN_TIMERS(2)
  print("== " .. que .. (f and f:IsShown() and (" (%d x %d)"):format(f:GetWidth(), f:GetHeight()) or " (sin recuadro)"))
  for _, x in ipairs(T.Textos(f)) do print("   | " .. x.t) end
  local sueltos = {}
  for _, n in ipairs({ "AlfaHearthButton", "AlfaQuestItemButton", "AlfaTargetButton", "AlfaRareButton" }) do
    if nombre(n) then sueltos[#sueltos + 1] = n .. "=" .. tostring(_G[n].Etiqueta and _G[n].Etiqueta:GetText()) end
  end
  print("   flotan: " .. #sueltos .. " " .. table.concat(sueltos, ", "))
  local p = Rs.Piezas()
  print("   tarjeta encima: " .. tostring(p.aviso and p.aviso:IsShown() or false))
  for i, fila in ipairs(Rs.FilasMeta()) do
    if fila:IsShown() then
      print(("   fila %d: alto=%d destello=%.2f velo=%s"):format(i, fila:GetHeight(), fila.Destello and fila.Destello:GetAlpha() or -1, tostring(fila.Velo and fila.Velo:IsShown())))
    end
  end
end

PASO("su guia de subir", function()
  contar("la guia de subir")
  T.Foto("recuadro-guia")
end)
PASO("Tu ruta con una sola entrega (lo de la captura)", function()
  Vt.Empezar()
  T.Correr()
  print("guia: " .. tostring(G.Actual() and G.Actual().id))
  contar("Tu ruta")
  local V = N.Viaje
  local t = V.DestinoActual()
  print("   destino: " .. tostring(t and t.map) .. "  est=" .. tostring(V.Estimar(nil, t)))
  T.Foto("recuadro-ruta")
end)
PASO("un cambio de tema con el destello a medias", function()
  local fila = Rs.FilasMeta()[1]
  print("   antes: " .. tostring(fila and fila.Destello and fila.Destello:GetAlpha()))
  N.PonerAjuste("ui.skin", "nocturno") RUN_TIMERS(1)
  N.PonerAjuste("ui.skin", "fogata") RUN_TIMERS(1)
  print("   tras cambiar de tema: " .. tostring(fila and fila.Destello and fila.Destello:GetAlpha()))
  contar("Tu ruta, tras un repintado")
  T.Foto("recuadro-ruta-repintado")
end)
PRUEBA_FIN()
