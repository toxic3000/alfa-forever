-- Prueba de la 1.5.0 (barrido de paridad con la 1.4.6, con el juego fiel): los valores de
-- los deslizadores de Ajustes salían cortados («Solo si falta», «4 espacios», «5 % de nivel»
-- en los recordatorios de Hoy). La fila medía el valor más largo al acomodarse, pero al
-- refrescarse la piel (P.PielDeslizador) lo volvía a 56 de ancho; y solo medía los extremos.
-- Falla con HEAD: después de Refresh el valor mide 56 y su texto no cabe.
PRUEBA_AREA("1.5.0 deslizador")
PRUEBA_ENTRAR()
local P = AlfaNucleo.Kit.Piezas
local padre = CreateFrame("Frame", nil, UIParent)
padre:SetSize(600, 400)
padre:SetPoint("CENTER")

local function cabe(fila)
  local v = fila.Value
  local w = v:GetWidth()
  local pide = v:GetUnboundedStringWidth()
  return pide <= w + 0.5, ("«%s» pide %.0f y tiene %.0f"):format(tostring(v:GetText()), pide, w)
end

PASO("el valor de en medio cabe tras refrescar", function()
  local fmt = function(v) return v <= 0 and "Solo si falta" or (v .. " s") end
  local fila = P.Deslizador(padre, "Recordar el buff", "prueba.buff", 0, 60, 5, fmt, nil, nil,
    { get = function() return 0 end, set = function() end })
  P.AcomodarFila(fila, 560)
  fila:Refresh()
  local ok, m = cabe(fila)
  REVISA(ok, "con 0: " .. m)
end)

PASO("un valor intermedio más largo que los extremos cabe", function()
  local fmt = function(v) return v == 25 and "Un cuarto de la barra" or (v .. " %") end
  local fila = P.Deslizador(padre, "Prueba", "prueba.cuarto", 0, 100, 25, fmt, nil, nil,
    { get = function() return 25 end, set = function() end })
  P.AcomodarFila(fila, 560)
  fila:Refresh()
  local ok, m = cabe(fila)
  REVISA(ok, "con 25: " .. m)
end)

-- El otro deslizador del Kit (K.Deslizador, el de los recordatorios de Hoy): su cifra medía 52.
PASO("K.Deslizador: la cifra cabe con su valor más largo", function()
  local K = AlfaNucleo.Kit
  for _, caso in ipairs({
    { 0, 60, 5, function(v) return v <= 0 and "Solo si falta" or (v .. " s") end, 0 },
    { 1, 20, 1, function(v) return v == 1 and "1 espacio" or (v .. " espacios") end, 4 },
    { 0, 25, 5, function(v) return v <= 0 and "Solo al acabarse" or (v .. " % de nivel") end, 5 },
  }) do
    local d = K.Deslizador(padre, { min = caso[1], max = caso[2], paso = caso[3], formato = caso[4], valor = caso[5] })
    d:Acomodar(300)
    d:SetValor(caso[5])
    local w, pide = d.Cifra:GetWidth(), d.Cifra:GetUnboundedStringWidth()
    REVISA(pide <= w + 0.5, ("«%s» pide %.0f y tiene %.0f"):format(tostring(d.Cifra:GetText()), pide, w))
  end
end)

PRUEBA_FIN()
