-- banco: BANCO_FIEL=1
-- Análisis (1.7.3, el «antes»): de un punto cualquiera a otro del mismo continente, ¿cuánto dice el plan de viaje (lo que usa
-- «Tu ruta» para comparar caminar con volar) y cuánto es por el camino de verdad? Solo mide.
PRUEBA_AREA("1.7.3 primer tramo")
local fmt = string.format
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 30)
local V = AlfaNucleo.Viaje
local CASOS = {}
for _, c in ipairs({ { 0, -1511, -2170, -2087, -2029 } }) do CASOS[#CASOS + 1] = c end
-- pares al azar entre lugares de misiones (del 20 al 45) del Este y Kalimdor, de 300 a 2500 yd en recta
AlfaDatos.Cargar()
local lug = { [0] = {}, [1] = {} }
AlfaDatos.Cada("misiones", function(id)
  local ok, m = pcall(AlfaDatos.Mision, id)
  local nivel = ok and m and (m.nivel or m.level)
  if nivel and nivel >= 20 and nivel <= 45 then
    for _, r in ipairs(m.inicio or {}) do
      local l = AlfaDatos.Lugares(r)
      local p = l and l[1]
      if p then
        local c, x, y = p.c or p.mapa or p[1], p.wx or p.x or p[2], p.wy or p.y or p[3]
        if lug[c] and type(x) == "number" then lug[c][#lug[c] + 1] = { x, y } end
      end
    end
  end
end)
print("LUGARES", #lug[0], #lug[1])
math.randomseed(173)
for c = 0, 1 do
  local n, i = #lug[c], 0
  while n > 10 and i < 60 do
    local a, b = lug[c][math.random(n)], lug[c][math.random(n)]
    local d = math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
    if d > 300 and d < 2500 then i = i + 1 CASOS[#CASOS + 1] = { c, a[1], a[2], b[1], b[2] } end
  end
end
local faltan = 0
-- (lo que dice el plan antes de medir nada: su tabla de lugares medidos o la recta)
local dice = {}
for i, k in ipairs(CASOS) do dice[i] = (V.Caminata({ c = k[1], wx = k[2], wy = k[3] }, { c = k[1], wx = k[4], wy = k[5] })) end
for _, k in ipairs(CASOS) do
  faltan = faltan + 1
  if not V.MedirCaminatas(k[1], k[4], k[5], { { k[2], k[3] } }, function() faltan = faltan - 1 end) then faltan = faltan - 1 end
end
for _ = 1, 400 do if faltan <= 0 then break end CUADROS_JUEGO(1, 30) end
print("SIN MEDIR", faltan)
local corto25, corto50, medidos, rec = 0, 0, 0, {}
for i, k in ipairs(CASOS) do
  local d = math.sqrt((k[2] - k[4]) ^ 2 + (k[3] - k[5]) ^ 2)
  local yd, como = V.CostoCaminar(k[1], k[2], k[3], k[4], k[5])
  if como == true and yd and dice[i] then
    medidos = medidos + 1
    local supuesto = dice[i]
    rec[#rec + 1] = yd / supuesto
    if supuesto < yd * 0.75 then corto25 = corto25 + 1 end
    if supuesto < yd * 0.5 then corto50 = corto50 + 1 end
    if i == 1 then print(fmt("CASO DE LA NOTA: recta %.0f, el plan dice %.0f, camino %.0f yd", d, supuesto, yd)) end
  end
end
table.sort(rec)
print(fmt("PARES medidos %d de %d: el plan se queda corto más de 25 %% en %d y más de la mitad en %d; camino entre lo que dice: mediana %.2f, 9 de 10 %.2f",
  medidos, #CASOS, corto25, corto50, rec[math.ceil(#rec / 2)] or 0, rec[math.ceil(#rec * 0.9)] or 0))
PRUEBA_FIN("tramo")
