-- banco: BANCO_RECARGA=2
-- Prueba de la 1.7.9: un objeto cuenta una vez por derrota, aunque lo digan el historial, el aviso del juego y el
-- cuerpo, y aunque recargues la interfaz; la siguiente derrota sí cuenta otra.
PRUEBA_AREA("1.7.9 una vez por derrota")
JUGADOR_TOXIC()
PRUEBA_ENTRAR({ recarga = BANCO_FASE_RECARGA == 2 })
local J = dofile("tools/banco/jefes179.lua")
local N, ID = J.N, 241001
if not REVISA(AlfaMazmorras.BotinJefeVisto, "no se anota el botín por jefe") then PRUEBA_FIN() return end
local function cuenta(enc, id)
  local v = AlfaMazmorras.BotinJefeVisto(409, enc or 672)
  for _, o in ipairs(v and v.objetos or {}) do if o.id == (id or ID) then return o.n, v.k end end
  return nil, v and v.k
end
local AHORA = 1800000000 + (BANCO_FASE_RECARGA == 2 and 120 or 0)
local t0 = GetTime()
N.Cliente.Ahora = function() return AHORA + math.floor(GetTime() - t0) end

if BANCO_FASE_RECARGA ~= 2 then
  PASO("tres fuentes, una cuenta", function()
    J.Entrar(409)
    J.Vencer(672, { { ID, 4 } })
    FIRE_EVENT("ENCOUNTER_LOOT_RECEIVED", 672, ID, J.Enlace(ID, 4), 1, "Fulanito", "MAGE")
    TIEMPO(3)
    J.Mz.BotinEnc.DelCuerpo(AlfaMazmorras.Clave(409), 11502, { [ID] = true })
    FIRE_EVENT("LOOT_HISTORY_UPDATE_DROP", 672, 1)
    TIEMPO(3)
    local n, k = cuenta()
    REVISA(n == 1 and k == 1, "contó " .. tostring(n) .. " de " .. tostring(k) .. " en vez de 1 de 1")
  end)
else
  PASO("el historial leído otra vez tras recargar no suma", function()
    J.historial[672] = { { ID, 4, t = GetTime() - 100 } }
    J.Entrar(409)
    FIRE_EVENT("LOOT_HISTORY_UPDATE_DROP", 672, 1)
    TIEMPO(3)
    local n, k = cuenta()
    REVISA(n == 1 and k == 1, "tras recargar: " .. tostring(n) .. " de " .. tostring(k))
  end)
  PASO("la siguiente derrota sí", function()
    TIEMPO(90)
    AHORA = AHORA + 7 * 86400
    J.Vencer(672, { { ID, 4 } })
    local n, k = cuenta()
    REVISA(n == 2 and k == 2, "la segunda derrota: " .. tostring(n) .. " de " .. tostring(k))
  end)
  PASO("lo de un jefe que no viste caer se anota sin contarlo", function()
    J.historial = { [663] = { { 241010, 4, t = GetTime() - 10 } } }
    J.Entrar(409)
    local n, k = cuenta(663, 241010)
    REVISA(n == 0 and k == 0, "contó una derrota que no viste: " .. tostring(n) .. " de " .. tostring(k))
  end)
  PASO("lleno no se guarda más ni se pierde nada", function()
    local B = J.Mz.BotinEnc
    for i = 1, 200 do B.Cayo(672, 242000 + i, 4) end
    local v = AlfaMazmorras.BotinJefeVisto(409, 672)
    REVISA(#v.objetos == B.MAX_OBJ and cuenta() == 2, "el tope no aguantó: " .. #v.objetos)
    for i = 1, 200 do B.Cayo(900000 + i, 243000, 4) end
    local n = 0
    for _ in pairs(N.Datos("mazmorras").porEncuentro) do n = n + 1 end
    REVISA(n == B.MAX_ENC, "más encuentros que el tope: " .. n)
  end)
end
PRUEBA_FIN()
