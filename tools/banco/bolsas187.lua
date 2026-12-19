-- Ayuda de las pruebas prueba_187_*.lua (1.8.7, frente «bolsas»): bolsas y banco llenos de objetos de mentira.
--   B187.Llenar({ libres = 2, sinPrecio = 0 })   las cinco bolsas (0-4, de 16) llenas menos `libres` casillas
--   B187.Banco(n, pestanas)                      n objetos repartidos en las pestañas del banco (98 casillas cada una)
--   B187.PorSalir(id)                            el juego aún no da el precio de ese objeto (GetItemInfo vacío)
-- Tipos (id % 4): 0 pieza verde, 1 material, 2 arma, 3 gris (se vende a 5; lo demás, a 100).
-- Va después de dofile("tools/banco/equipo177.lua") y antes de PRUEBA_ENTRAR.
B187 = { SIN = {}, IDS = {} }
local CI = C_Item
local gi = CI.GetItemInfo
CI.GetItemInfo = function(x, ...)
  local id = tonumber(tostring(x):match("item:(%d+)")) or tonumber(x)
  if id and B187.SIN[id] then return nil end
  if id and B187.IDS[id] then
    local a = { gi(x, ...) }
    if a[1] then a[11] = (id % 4 == 3) and 5 or 100 end
    return unpack(a, 1, 15)
  end
  return gi(x, ...)
end
function B187.PorSalir(id) B187.SIN[id] = true end
function B187.Registrar(id)
  local tipo = id % 4
  if tipo == 0 then Q177.Objeto(id, "INVTYPE_CHEST", 4, 2, 20, { ITEM_MOD_STRENGTH_SHORT = 5, ITEM_MOD_STAMINA_SHORT = 6 })
  elseif tipo == 1 then Q177.Objeto(id, "", 7, 5, 1, {})
  elseif tipo == 2 then Q177.Objeto(id, "INVTYPE_WEAPON", 2, 7, 22, { ITEM_MOD_STRENGTH_SHORT = 4 }, 2600)
  else Q177.Objeto(id, "", 15, 0, 1, {}) end
  B187.IDS[id] = true
end
function B187.Casilla(id)
  local tipo = id % 4
  return { itemID = id, stackCount = (tipo == 1) and 10 or 1, quality = (tipo == 3) and 0 or (tipo == 1 and 1 or 2),
    isLocked = false, isBound = false, iconFileID = 134400, hyperlink = Q177.Enlace(id) }
end
function B187.Llenar(op)
  op = op or {}
  local libres = op.libres or 2
  local total = 5 * 16
  local ponidos = 0
  for b = 0, 4 do
    BANCO_TAM[b] = 16
    BANCO_BOLSAS[b] = {}
    for s = 1, 16 do
      if ponidos < total - libres then
        local id = 3000 + b * 16 + s
        B187.Registrar(id)
        BANCO_BOLSAS[b][s] = B187.Casilla(id)
        ponidos = ponidos + 1
        if op.sinPrecio and ponidos <= op.sinPrecio then B187.PorSalir(id) end
      end
    end
  end
end
function B187.Banco(n, pestanas)
  pestanas = pestanas or 3
  local puesto = 0
  for p = 1, pestanas do
    local b = 5 + p
    BANCO_TAM[b] = 98
    BANCO_BOLSAS[b] = {}
    for s = 1, 98 do
      if puesto < n then
        local id = 8000 + puesto
        B187.Registrar(id)
        BANCO_BOLSAS[b][s] = B187.Casilla(id)
        puesto = puesto + 1
      end
    end
  end
  C_Bank = C_Bank or {}
  C_Bank.FetchNumPurchasedBankTabs = function() return pestanas end
  C_Bank.FetchMaxNumBankTabs = function() return 6 end
  return puesto
end
