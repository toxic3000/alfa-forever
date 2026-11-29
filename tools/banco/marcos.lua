-- Banco 1.5.0 (oleada 3, B): los marcos de los mapas («e») para N.Cliente.
--
-- En el juego, Cl.MarcoDeMapa (motor/Alfa/Base/Cliente.lua) los saca de lo
-- medido con /alfa mapas o de C_Map.GetWorldPosFromMapPos. El banco no tiene
-- mundo, así que aquí se le dan:
--   * de tools/mapas.json, si existe (lo que se midió en el juego: run.py lo
--     pasa en BANCO_MAPAS_MARCOS);
--   * si no, un juego de marcos INVENTADOS PARA EL BANCO (BANCO_MARCOS_SINTETICOS):
--     rectángulos de números redondos alrededor de los puntos que usan las
--     pruebas (Durotar, Orgrimmar, Mulgore, Los Baldíos, Elwynn, Ventormenta,
--     Tirisfal). No son los del juego ni de ningún addon: solo sirven para
--     que las pruebas pasen un punto de un mapa al mundo y de vuelta.
-- Nunca los marcos del motor (MapFrames de Polestar).

BANCO_MARCOS_SINTETICOS = {
  [1411] = { c = 1, top = 1000, bottom = -1500, left = -3500, right = -5500 },  -- Durotar (inventado)
  [1454] = { c = 1, top = 2200, bottom = 1100, left = -3800, right = -5000 },   -- Orgrimmar (inventado)
  [1412] = { c = 1, top = 1000, bottom = -2500, left = 1000, right = -2000 },   -- Mulgore (inventado)
  [1413] = { c = 1, top = 1500, bottom = -4500, left = -1000, right = -3500 },  -- Los Baldíos (inventado)
  [1429] = { c = 0, top = -8000, bottom = -10500, left = 1500, right = -1500 }, -- Bosque de Elwynn (inventado)
  [1453] = { c = 0, top = -8200, bottom = -9200, left = 1600, right = 200 },    -- Ventormenta (inventado)
  [1420] = { c = 0, top = 3500, bottom = 1000, left = 2000, right = -1500 },    -- Claros de Tirisfal (inventado)
}

local Cl = rawget(_G, "AlfaBase") and AlfaBase.Cliente
if type(Cl) == "table" and type(Cl.MARCOS_ERA) == "table" then
  local fuente = BANCO_MAPAS_MARCOS
  local usados = type(fuente) == "table" and next(fuente) ~= nil and fuente or BANCO_MARCOS_SINTETICOS
  BANCO_MARCOS_FUENTE = usados == BANCO_MARCOS_SINTETICOS and "sinteticos" or "mapas.json"
  for id, m in pairs(usados) do
    if rawget(Cl.MARCOS_ERA, id) == nil then
      rawset(Cl.MARCOS_ERA, id, { c = m.c, top = m.top, bottom = m.bottom, left = m.left, right = m.right })
    end
  end
end
