-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (mejoras 2 y 3): la flecha rodea una zona peligrosa y los lugares donde caes seguido.
-- Rutas de verdad sobre el mapa a pie del Este. Un bloque del camino se marca como zona a evitar: si hay rodeo razonable, el
-- camino nuevo no lo pisa; si no lo hay, el camino sigue existiendo. Con el código de antes no hay RodearZona: falla.
PRUEBA_AREA("1.9.1 rodear")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 38, vuelos = {},
  piedra = { c = 0, wx = -3809, wy = -829, nombre = "Mesón Aguahonda" } })
FIEL_POSICION(0, -9460, 60)
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local function camino(x1, y1, x2, y2)
  local listo, pts
  local r = V.PedirCamino(0, x1, y1, x2, y2, {})
  for _ = 1, 400 do
    if r and (r.estado == "listo" or r.estado == "fallo" or r.estado == "sinCamino") then break end
    TIEMPO(0.1)
  end
  pts = r and r.estado == "listo" and r.pts
  return pts, r and r.estado
end
local function largo(p) local s = 0 for i = 3, #p - 1, 2 do s = s + math.sqrt((p[i] - p[i - 2]) ^ 2 + (p[i + 1] - p[i - 1]) ^ 2) end return s end
-- Las yardas del camino que caen adentro; rozar la orilla (menos de 12 yd, celda y media) no es cruzar.
local function pisa(p, bloques)
  local n = 0
  for i = 3, #p - 1, 2 do
    local dx, dy = p[i] - p[i - 2], p[i + 1] - p[i - 1]
    local d = math.sqrt(dx * dx + dy * dy)
    for k = 1, d, 2 do if bloques[V.BloqueDe(p[i - 2] + dx * k / d, p[i - 1] + dy * k / d)] then n = n + 2 end end
  end
  return n >= 12, n
end
PASO("hay cómo pedirlo", function() REVISA(V.RodearZona and V.RodearLugares and V.BloqueDe, "falta RodearZona") end)
if not V.RodearZona then PRUEBA_FIN() return end
math.randomseed(tonumber(os.getenv("BANCO_AZAR")) or 191)
local Se = V._p.Senderos
local con, cruza, sin, mas, forzadas = 0, 0, 0, 0, 0
PASO("rutas al azar por Elwynn y los Páramos con una zona en medio", function()
  for _ = 1, (tonumber(os.getenv("BANCO_RUTAS")) or 24) do
    local x1, y1 = -9460 + math.random(-500, 500), 60 + math.random(-500, 500)
    local x2, y2 = -10400 + math.random(-400, 400), 1000 + math.random(-400, 400)
    V.RodearZona(0, nil)
    local p = camino(x1, y1, x2, y2)
    if p and #p >= 6 then
      local m = 2 * math.floor(#p / 4) + 1
      local b = { [V.BloqueDe(p[m], p[m + 1])] = true }
      if not b[V.BloqueDe(x1, y1)] and not b[V.BloqueDe(x2, y2)] then
        V.RodearZona(0, b)
        local q, est = camino(x1, y1, x2, y2)
        con = con + 1
        if not q then sin = sin + 1 print("   sin camino: " .. tostring(est))
        elseif pisa(q, b) then
          -- ¿había rodeo? el mismo camino con la zona casi como muro
          local antes = Se.EVITA_VECES
          Se.EVITA_VECES = 400
          V.RodearZona(0, b)
          local w = camino(x1, y1, x2, y2)
          Se.EVITA_VECES = antes
          local hay = w and not pisa(w, b)
          local _, dentro = pisa(q, b)
          print(("   cruza: %d yd adentro; con muro: %s, %d yd más"):format(dentro, hay and "rodea" or "cruza igual", w and largo(w) - largo(p) or -1))
          if hay and largo(w) - largo(p) <= 15 * 133 then cruza = cruza + 1 else forzadas = forzadas + 1 end
        else mas = mas + largo(q) / largo(p) end
      end
    end
  end
  V.RodearZona(0, nil)
  print(("   %d rutas: %d cruzan, %d sin camino, el rodeo mide %.2f veces"):format(con, cruza, sin, con > cruza + sin + forzadas and mas / (con - cruza - sin - forzadas) or 0))
  print("   sin rodeo razonable: " .. forzadas)
  REVISA(con >= 10, "muy pocas rutas: " .. con)
  REVISA(sin == 0, "una zona a evitar dejó sin camino " .. sin)
  REVISA(cruza == 0, cruza .. " cruzan la zona")
end)
PASO("dos caídas en el camino: la flecha pasa por otro lado, y a la semana se olvida", function()
  local Ra = NS_OF("Alfa_Mundo").Rastro
  local p = camino(-9460, 60, -10400, 1000)
  if not REVISA(p and #p >= 6, "sin camino base") then return end
  local m = 2 * math.floor(#p / 4) + 1
  local x, y = (p[m] + p[m + 2]) / 2, (p[m + 1] + p[m + 3]) / 2
  local d = N.DatosPersonaje("mundo")
  d.caidasSemana = nil
  for _ = 1, 2 do FIEL_POSICION(0, x, y) TIEMPO(0.2) FIRE_EVENT("PLAYER_DEAD") TIEMPO(0.2) FIRE_EVENT("PLAYER_UNGHOST") end
  REVISA(#Ra.LugaresDeCaida() == 1, "no juntó las dos caídas")
  local q = camino(-9460, 60, -10400, 1000)
  if not REVISA(q, "sin camino tras caer") then return end
  local cerca = 1e9
  for i = 3, #q - 1, 2 do
    for k = 0, 40 do
      local a, b = q[i - 2] + (q[i] - q[i - 2]) * k / 40, q[i - 1] + (q[i + 1] - q[i - 1]) * k / 40
      cerca = math.min(cerca, math.sqrt((a - x) ^ 2 + (b - y) ^ 2))
    end
  end
  print(("   pasa a %.0f yd de donde caíste"):format(cerca))
  REVISA(cerca >= 25, "sigue pasando por donde caíste: " .. cerca)
end)
PRUEBA_FIN()
