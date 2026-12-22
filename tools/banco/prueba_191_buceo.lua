-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (mejora 12): a donde se entra buceando, la flecha llega.
-- El Templo Sumergido (el bolsillo que en el banco salía como «de Piedramar»), Cavernas de Brazanegra y el fondo de Azshara
-- quedaban «sin camino a pie»: el mapa a pie solo conocía el agua por arriba. tools/senderos_buceo.py saca del terreno del
-- juego el paso mojado de la tierra grande a cada zona. Se revisa: hay camino de ida y de vuelta, acaba en el destino, dice
-- que se bucea, y lo que está cerrado de verdad (Dalaran, tras la Muralla de Cringris) sigue sin camino: no se inventa.
-- Falla con la 1.9.0.
PRUEBA_AREA("1.9.1 buceo")
JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -8805, wy = 515, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local V = AlfaNucleo.Viaje
local P = V._p
local Se = P.Senderos
local format, sqrt = string.format, math.sqrt
P.sincrono = true
for c = 0, 1 do for k = 1, #Se.Partes(c) do Se.Cargar(c, k) end end
P.sincrono = nil
-- (los mismos lugares que mide prueba_186_destinos_azar: posiciones de PNJ)
local CASOS = {
  { "Templo Sumergido 5401", 0, -10361, -3966, -85, -10470, -3270, 21 },
  { "Templo Sumergido 5224", 0, -10306, -3913, -93, -10470, -3270, 21 },
  { "Templo Sumergido 5400", 0, -10223, -4000, -110, -10470, -3270, 21 },
  { "terraza del lago", 0, -10384, -3933, -14, -10470, -3270, 21 },
  { "Brazanegra", 1, 4326, 922, -17, 2745, 380, 65 },
  { "Brazanegra, el otro lado", 1, 4243, 886, -8, 2745, 380, 65 },
  { "fondo de Azshara", 1, 3502, -6283, -34, 2720, -3880, 93 },
}
-- (el camino como lo pide la flecha)
local function camino(c, x, y, x2, y2, z2)
  cam:Poner(c, x, y, true)
  P.sincrono = true
  local ok, r = pcall(V.PedirCamino, c, x, y, x2, y2, { z2 = z2 })
  P.sincrono = nil
  if not ok then return nil, r end
  return r and r.estado == "listo" and r.pts or nil, r and r.motivo
end
local CERRADOS = { { "Dalaran", 0, 309, 186, 43, -10, 950, 60 }, { "tras la Muralla de Cringris", 0, -755, 1497, 17, 480, 1520, 128 } }
PASO("a donde se bucea hay camino, y dice que se bucea", function()
  local sin = 0
  for _, q in ipairs(CASOS) do
    local pts, por = camino(q[2], q[6], q[7], q[3], q[4], q[5])
    if not pts then sin = sin + 1 end
    if REVISA(pts, format("%s: sin camino (%s)", q[1], tostring(por))) then
      local n = #pts
      local d = sqrt((pts[n - 1] - q[3]) ^ 2 + (pts[n] - q[4]) ^ 2)
      REVISA(d <= 25, format("%s: el camino acaba a %.0f yd", q[1], d))
      local bucea
      for _, k in pairs(V.BajadasDe(pts) or {}) do if k == 3 then bucea = true end end
      REVISA(bucea, q[1] .. ": no avisa que se bucea")
    end
  end
  print(format("MEDIDA BUCEO %d destinos bajo el agua, %d sin camino", #CASOS, sin))
end)
PASO("y de ahí se sale", function()
  for _, q in ipairs({ CASOS[1], CASOS[5], CASOS[7] }) do
    local pts, por = camino(q[2], q[3], q[4], q[6], q[7], q[8])
    REVISA(pts, format("de vuelta de %s: sin camino (%s)", q[1], tostring(por)))
  end
end)
PASO("lo cerrado sigue cerrado", function()
  for _, q in ipairs(CERRADOS) do
    REVISA(not camino(q[2], q[6], q[7], q[3], q[4], q[5]), q[1] .. ": ahora dice que se entra")
  end
end)
PRUEBA_FIN("1.9.1 buceo")
