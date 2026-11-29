-- Mide ~20 entregas de misiones con los datos de Alfa (AlfaDatos) y su viaje
-- (N.Viaje.Estimar), para tools/banco/referencia/entregas.json (1.5.0, C72).
-- Uso: python -I tools/escena.py medir_entregas.lua  (imprime una línea
-- «ENTREGA {json}» por misión; tools/banco/prueba_150_entregas.lua las vuelve a
-- medir y las compara). Todo lo medido aquí está «por confirmar en el juego».
local N = AlfaNucleo

-- Misiones de los primeros pueblos de cada raza (y unas de más adelante):
-- quien la da, quien la recibe y cuánto se tarda de uno al otro.
MISIONES_ENTREGAS = {
  783, 7, 33, 18, 15, 21, 54, 47,        -- Villanorte, Elwynn
  4641, 788, 789, 792, 794, 805,         -- Valle de los Retos, Durotar
  747, 750, 3376,                        -- Campamento Narache, Mulgore
  456, 457, 3116,                        -- Cañada Umbría, Teldrassil
  179, 3361,                             -- Valle de Crestanevada, Dun Morogh
  364, 376,                              -- Camposanto, Claros de Tirisfal
}

function MEDIR_ENTREGA(q)
  local AD, V = AlfaDatos, N.Viaje
  local m = AD.Mision(q)
  if type(m) ~= "table" then return nil end
  -- inicio y fin: listas de quien la da y quien la recibe (PNJ > 0, objeto < 0); el primero.
  local ini = type(m.inicio) == "table" and m.inicio[1] or m.inicio
  local fin = type(m.fin) == "table" and m.fin[1] or m.fin
  if type(ini) ~= "number" or type(fin) ~= "number" then return nil end
  local lfin = AD.Lugares(fin)
  local mi, mf = AD.Mundo(ini), AD.Mundo(fin)
  local a, b = mi and mi[1], mf and mf[1]
  local l = lfin and lfin[1]
  if not (a and b) then return nil end
  local yardas
  if a.c == b.c then yardas = math.floor(math.sqrt((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2) + 0.5) end
  local seg = V and V.Estimar and V.Estimar({ c = a.c, wx = a.wx, wy = a.wy }, { c = b.c, wx = b.wx, wy = b.wy }, { piedra = false })
  -- El lugar de la entrega en el mundo (y en su mapa, si el juego lo proyecta).
  return { qid = q, inicio = ini, fin = fin, c = b.c, wx = math.floor(b.wx + 0.5), wy = math.floor(b.wy + 0.5),
    mapa = l and l.map or nil, x = l and math.floor(l.x * 10 + 0.5) / 10 or nil, y = l and math.floor(l.y * 10 + 0.5) / 10 or nil,
    yardas = yardas, segundos = seg and math.floor(seg + 0.5) or nil }
end

if not rawget(_G, "MEDIR_SOLO_FUNCIONES") then
  PRUEBA_AREA("medir entregas")
  PRUEBA_ENTRAR()
  PASO("medir", function()
    local AD, V = AlfaDatos, N.Viaje
    REVISA(AD and AD.Cargar and AD.Cargar(), "no se cargó Alfa_Datos")
    if V and V.Cargar then V.Cargar() end
    RUN_TIMERS(5)
    for _, q in ipairs(MISIONES_ENTREGAS) do
      local e = MEDIR_ENTREGA(q)
      if e then
        local partes = {}
        for _, k in ipairs({ "qid", "inicio", "fin", "c", "wx", "wy", "mapa", "x", "y", "yardas", "segundos" }) do
          if e[k] ~= nil then partes[#partes + 1] = string.format("%q: %s", k, tostring(e[k])) end
        end
        print("ENTREGA {" .. table.concat(partes, ", ") .. ", \"confirmar\": \"por confirmar en el juego\"}")
      else
        print("SIN DATOS " .. q)
      end
    end
  end)
  PRUEBA_FIN()
end
