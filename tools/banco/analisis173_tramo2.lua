-- banco: BANCO_FIEL=1
-- Análisis (1.7.3): lo que «Tu ruta» cuenta de una parada a otra, contra el camino fino de la flecha. Tres cuentas por par de
-- misiones (nivel 20 a 45): lo supuesto antes de medir (V.Caminata), lo medido en el fondo (V.CostoCaminar) y el camino fino.
PRUEBA_AREA("1.7.3 tramo fino")
local fmt, sqrt = string.format, math.sqrt
JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -1511, wy = -2170, fps = 20 })
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 30)
local V = AlfaNucleo.Viaje
local P = V._p
P.Anclas(true)
local CASOS = { { 0, -1511, -2170, -2087, -2029 } }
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
math.randomseed(tonumber(os.getenv("SEMILLA") or "") or 173)
for c = 0, 1 do
  local n, i = #lug[c], 0
  while n > 10 and i < 60 do
    local a, b = lug[c][math.random(n)], lug[c][math.random(n)]
    local d = sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
    if d > 300 and d < 2500 then i = i + 1 CASOS[#CASOS + 1] = { c, a[1], a[2], b[1], b[2] } end
  end
end
local filas = {}
P.sincrono = true
for i, k in ipairs(CASOS) do
  local f = { i = i, k = k, recta = sqrt((k[2] - k[4]) ^ 2 + (k[3] - k[5]) ^ 2) }
  f.supone = (V.Caminata({ c = k[1], wx = k[2], wy = k[3] }, { c = k[1], wx = k[4], wy = k[5] }))
  V.MedirCaminatas(k[1], k[4], k[5], { { k[2], k[3] }, finos = true })
  local y, como = V.CostoCaminar(k[1], k[2], k[3], k[4], k[5])
  f.mide, f.como = y, como
  filas[#filas + 1] = f
end
for _, f in ipairs(filas) do
  local k = f.k
  local pts = CAMINO_BUENO({ c = k[1], wx = k[2], wy = k[3] }, { c = k[1], wx = k[4], wy = k[5] })
  f.fino = pts and LARGO(pts) or nil
end
P.sincrono = nil
local function tabla(campo, contra)
  local corto25, corto50, largo25, n, e = 0, 0, 0, 0, {}
  for _, f in ipairs(filas) do
    local a, b = f[campo], f[contra]
    if a and b and (campo ~= "mide" or f.como == true) and (contra ~= "mide" or f.como == true) then
      n = n + 1
      e[#e + 1] = math.abs(a / b - 1)
      if a < b * 0.75 then corto25 = corto25 + 1 end
      if a < b * 0.5 then corto50 = corto50 + 1 end
      if a > b * 1.25 then largo25 = largo25 + 1 end
    end
  end
  table.sort(e)
  print(fmt("%-7s contra %-6s: %3d pares; corto >25 %%: %2d, >50 %%: %2d; largo >25 %%: %2d; error mediana %.0f %%, 9 de 10 %.0f %%", campo, contra, n,
    corto25, corto50, largo25, (e[math.ceil(#e / 2)] or 0) * 100, (e[math.ceil(#e * 0.9)] or 0) * 100))
end
tabla("supone", "mide") tabla("supone", "fino") tabla("mide", "fino")
for _, f in ipairs(filas) do
  if f.i == 1 or (f.fino and f.mide and (f.mide < f.fino * 0.75 or f.mide > f.fino * 1.25)) or not f.fino or f.como ~= true then
    print(fmt("  #%d c%d %.0f,%.0f > %.0f,%.0f recta %.0f supone %.0f mide %s(%s) fino %s", f.i, f.k[1], f.k[2], f.k[3], f.k[4], f.k[5], f.recta, f.supone or -1,
      f.mide and fmt("%.0f", f.mide) or "-", tostring(f.como), f.fino and fmt("%.0f", f.fino) or "-"))
  end
end
PRUEBA_FIN("tramo fino")
