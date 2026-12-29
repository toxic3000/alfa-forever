-- Prueba de la 2.0.0: con uno, en singular («Te falta 1 nivel», no «Te faltan 1 nivel»).
-- Se miran la tarjeta de tu montura (la que se compra y la de clase), su renglón de la portada y el plan «Listo para el 40»,
-- con 1 y con 3 niveles por delante. Con el código de antes, los de 1 fallan.
PRUEBA_AREA("2.0.0 plurales")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mo = NS_OF("Alfa_Inicio").Montura
local Ru = NS_OF("Alfa_Rutas")

local function mal(t)
  t = tostring(t)
  return t:find("altan 1 ") or t:find("altan 1%.") or t:find("%f[%d]1 niveles") or t:find("%f[%d]1 piezas") or t:find("%f[%d]1 misiones") or t:find("%f[%d]1 puntos")
end
local function casos(n)
  local out = {}
  for _, clase in ipairs({ false, true }) do
    for _, epica in ipairs({ false, true }) do
      for _, oro in ipairs({ 0, 620000 }) do
        local e = { nivel = 40 - n, oro = 0, faltanNiveles = n, faltaOro = oro, listo = false, meta = { nivel = epica and 60 or 40, oro = 900000, clase = clase, epica = epica } }
        out[#out + 1] = Mo.Texto(e)
        out[#out + 1] = Mo.Corto(e)
      end
    end
  end
  for _, falta in ipairs({ 0, 620000 }) do
    out[#out + 1] = Ru.Planes.TextoListo40({ falta = falta, total = 900000, montura = 900000, instructor = 0, venta = 0 }, n)
  end
  return out
end
PASO("con un nivel, en singular", function()
  local l = casos(1)
  REVISA(#l == 18, "se miraron " .. #l .. " textos y eran 18")
  for _, t in ipairs(l) do
    print("   " .. t)
    REVISA(not mal(t), "«" .. t .. "»")
  end
end)
PASO("con tres, en plural", function()
  for _, t in ipairs(casos(3)) do
    REVISA(not t:find("alta 3"), "«" .. t .. "»")
    if t:find("3 niveles", 1, true) then REVISA(t:find("altan 3 niveles", 1, true), "«" .. t .. "»") end
  end
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
