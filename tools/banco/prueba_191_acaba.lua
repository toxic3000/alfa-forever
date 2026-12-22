-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (mejora 13): ningún camino acaba más lejos de tu destino que donde empezaste.
-- En las caminatas al azar (1.8.6, semilla 7) una salía mal: de Menethil a Forjaz, el camino acababa lejos del destino. No
-- era el camino: el plan era caminar 60 yd al maestro de vuelo y volar, y el banco lo comparaba con el destino final. Buscando
-- otras se halló una que sí está mal: en Forjaz (8507 -> 16995), sin camino a pie, el plan decía «vuela de Forjaz a Forjaz».
-- Se revisa, en 60 viajes al azar y en los que daban lata:
--   a) cada camino a pie acaba donde acaba su tramo (el maestro de vuelo, el muelle o tu destino);
--   b) los tramos van pegados y el último acaba en tu destino;
--   c) ningún tramo sale y llega al mismo lugar, y nunca hay dos caminatas seguidas.
-- Falla con la 1.9.0.
PRUEBA_AREA("1.9.1 acaba")
local format, floor, sqrt = string.format, math.floor, math.sqrt
JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -4596, wy = -958, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local V = AlfaNucleo.Viaje
local Se = V._p.Senderos
AlfaDatos.Cargar()
local L = { [0] = {}, [1] = {} }
for _, id in ipairs(AlfaDatos.Ids("pnj")) do
  local w = AlfaDatos.Mundo(id)[1]
  if w and L[w.c] and w.wx then local l = L[w.c] l[#l + 1] = id end
end
local est = tonumber(os.getenv("BANCO_AZAR")) or 7
local function azar(n) est = (est * 1664525 + 1013904223) % 4294967296 return floor(est / 4294967296 * n) + 1 end
local function yd(ax, ay, bx, by) return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
local cuenta = { n = 0, camino = 0, tramos = 0, vuela = 0, mal = 0 }
local function viaje(ida, idb)
  local a, b = AlfaDatos.Mundo(ida)[1], AlfaDatos.Mundo(idb)[1]
  if a.c ~= b.c or yd(a.wx, a.wy, b.wx, b.wy) < 60 then return end
  local que = format("%d -> %d", ida, idb)
  local function mal(t) cuenta.mal = cuenta.mal + 1 REVISA(false, que .. ": " .. t) end
  Se.Olvidar(true)
  cam:Poner(a.c, a.wx, a.wy, true)
  cam:Destino({ c = b.c, wx = b.wx, wy = b.wy, nombre = que })
  -- (hasta que el plan se asiente: tiene su camino o ya dijo que no lo hay)
  cam:Andar(4, "quieto")
  cuenta.n = cuenta.n + 1
  local tr = V.Tramos() or {}
  local g = V.CaminoFlecha()
  if g and g.fuente == "senderos" and g.pts and tr[1] then
    cuenta.camino = cuenta.camino + 1
    local x, y = g.pts[#g.pts - 1], g.pts[#g.pts]
    local d = yd(x, y, tr[1].hasta.wx, tr[1].hasta.wy)
    if d > 25 then mal(format("el camino acaba a %.0f yd de donde acaba su tramo", d)) end
    if #tr == 1 and yd(x, y, b.wx, b.wy) > 25 then mal("el camino acaba lejos del destino") end
  end
  for k, t in ipairs(tr) do
    cuenta.tramos = cuenta.tramos + 1
    if t.tipo == "vuelo" then
      cuenta.vuela = cuenta.vuela + 1
      if t.nodos[1] == t.nodos[#t.nodos] then mal("un vuelo que sale y llega al mismo maestro (" .. tostring(t.segundos) .. " s)") end
    end
    local s = tr[k + 1]
    if s and t.tipo == "pie" and s.tipo == "pie" then mal("dos caminatas seguidas") end
    if s and s.desde.c == t.hasta.c and yd(t.hasta.wx, t.hasta.wy, s.desde.wx, s.desde.wy) > 5 then mal("los tramos no van pegados") end
  end
  local u = tr[#tr]
  if u and yd(u.hasta.wx, u.hasta.wy, b.wx, b.wy) > 5 then mal("el plan no acaba en el destino") end
end
PASO("los que daban lata", function()
  for _, q in ipairs({ { 8507, 16995 }, { 2911, 15186 }, { 1558, 13096 }, { 13096, 16995 }, { 13096, 5144 }, { 5144, 13096 }, { 13546, 16995 },
    { 772, 5224 }, { 5401, 5144 }, { 190, 7370 }, { 1851, 13546 }, { 7370, 190 } }) do viaje(q[1], q[2]) end
end)
PASO("60 al azar", function()
  for i = 1, 60 do local l = L[i % 2] viaje(l[azar(#l)], l[azar(#l)]) end
end)
PASO("junto a un maestro de vuelo, sin camino a pie: no se vuela en redondo", function()
  local vuelos, mal = 0, 0
  for _, q in ipairs({ { 0, -4800, -1130, -5000, -1230 }, { 0, -8850, 480, -8700, 700 }, { 0, -3800, -800, -3600, -950 }, { 0, -10620, 1030, -10450, 1200 } }) do
    V.AnotarCaminata(q[1], q[2], q[3], q[4], q[5], 9000, "sinCamino")
    local tr = V.Ruta({ c = q[1], wx = q[2], wy = q[3] }, { c = q[1], wx = q[4], wy = q[5] }) or {}
    for _, t in ipairs(tr) do
      if t.tipo == "vuelo" then
        vuelos = vuelos + 1
        if t.nodos[1] == t.nodos[#t.nodos] then mal = mal + 1 end
      end
    end
  end
  print(format("MEDIDA REDONDO %d vuelos, %d que vuelven al mismo maestro", vuelos, mal))
  REVISA(mal == 0, mal .. " vuelos en redondo")
end)
print(format("MEDIDA ACABA %d viajes, %d con camino a pie, %d tramos (%d vuelos), %d mal", cuenta.n, cuenta.camino, cuenta.tramos, cuenta.vuela, cuenta.mal))
PRUEBA_FIN("1.9.1 acaba")
