-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.5 (encontrar 6): «Para ti» pone arriba lo de la zona donde estás.
-- Antes salía por experiencia por minuto, sin mirar dónde estabas: lo que se hace aquí mismo quedaba abajo de lo
-- que está en otro continente. Ahora lo de tu zona primero, y el resto igual que antes.
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.8.5 para ti, tu zona arriba")
local N = R170.Entrar()
local Ru = R170.Ru
local Pt = Ru.ParaTi
local function listo() return Pt and Pt.Estado() == "listo" end
local function calcular()
  Pt.Olvidar()
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Cuadros(listo, 120, 30)
  R170.Correr(listo)
  return listo()
end

PASO("lo de tu zona va arriba y el resto conserva su orden", function()
  REVISA(calcular(), "la cuenta no terminó: " .. tostring(Pt.Estado()))
  local base = Pt.Lista("nivel") or {}
  REVISA(#base >= 3, "no hay renglones para probar (" .. #base .. ")")
  -- una zona que no es la de arriba, con renglones: vamos a ella
  local destino
  for i = #base, 2, -1 do
    if base[i].mapa and base[i].mapa ~= base[1].mapa then destino = base[i].mapa break end
  end
  if not REVISA(destino, "todos los renglones son de la misma zona: no se puede probar") then return end
  R170.Ir(destino, 0.5, 0.5)
  REVISA(calcular(), "la cuenta no terminó en la otra zona")
  local l = Pt.Lista("nivel") or {}
  local hay = false
  for _, f in ipairs(l) do if f.mapa == destino then hay = true end end
  if not REVISA(hay, "en su zona ya no hay renglones para probar") then return end
  REVISA(l[1] and l[1].mapa == destino, "en la zona " .. tostring(destino) .. " lo primero es de la zona " .. tostring(l[1] and l[1].mapa))
  -- primero todos los de la zona y luego los demás (nunca mezclados)
  local visto = false
  for _, f in ipairs(l) do
    if f.mapa ~= destino then visto = true
    elseif visto then REVISA(false, "un renglón de tu zona quedó después de uno de otra") break end
  end
  local mej = Pt.Mejores(1)
  REVISA(mej[1] and mej[1].mapa == destino, "«Mejores» (los renglones de Mis misiones) no empieza por tu zona")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
