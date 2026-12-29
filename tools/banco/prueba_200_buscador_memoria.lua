-- banco: BANCO_FIEL=1
-- Prueba de la 2.0.0 (punto 6): la flecha busca caminos sin dejar basura.
--
-- En las sesiones de Toxic el buscador de caminos (Buscador.lua) apartó unos 300 MB, y los tirones más largos (64, 62 y
-- 55 ms) fueron el juego recogiendo basura. Aquí se camina siempre por la misma comarca (como quien caza y recoge
-- ahí): con el mapa ya leído, lo que aparta cada búsqueda es suyo y no del mapa. Se revisa que
--   1. cada búsqueda aparte menos de la cuarta parte que en la 1.9.9 (lo de antes: Se.PRESTADAS_MAX = 0),
--   2. los caminos salgan idénticos, punto por punto, con tablas prestadas y sin ellas (y con dos a medias a la vez),
--   3. lo guardado tenga tope y vuelva vacío, y una búsqueda enorme no se quede guardada.
-- Con el código de la 1.9.9 falla: no hay tablas prestadas.
PRUEBA_AREA("2.0.0 memoria del buscador")
local floor, sqrt, format = math.floor, math.sqrt, string.format
JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 1, wx = -441, wy = -2596, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local V = AlfaNucleo.Viaje
local P = V._p
local Se = P.Senderos
AlfaDatos.Cargar()
local est = 11
local function azar(n) est = (est * 1664525 + 1013904223) % 4294967296 return floor(est / 4294967296 * n) + 1 end
local function sinc(fn, ...)
  P.sincrono = true
  local a, b = fn(...)
  P.sincrono = nil
  return a, b
end
sinc(function()
  for c = 0, 1 do
    for k = 1, #Se.Partes(c) do Se.Cargar(c, k) end
    P.Puertas.Cargar(c)
  end
end)
-- Los PNJ de cada continente (para salir y llegar a lugares de verdad)
local L = { [0] = {}, [1] = {} }
for _, id in ipairs(AlfaDatos.Ids("pnj")) do
  local w = AlfaDatos.Mundo(id)[1]
  if w and L[w.c] and w.wx then local l = L[w.c] l[#l + 1] = { w.wx, w.wy, w.alt or w.z } end
end
local function dist(a, b) return sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) end
-- n parejas de a `lo` yd o más; todas a menos de `radio` yd de `centro` (nil: por todo el continente)
local function parejas(n, c, centro, radio, lo)
  local l = {}
  for _, q in ipairs(L[c]) do if not centro or dist(q, centro) < radio then l[#l + 1] = q end end
  local out = {}
  for _ = 1, 20000 do
    if #out >= n then break end
    local a, b = l[azar(#l)], l[azar(#l)]
    local d = dist(a, b)
    if d > lo and d < math.max(lo * 3, 2 * (radio or 0)) then out[#out + 1] = { c, a, b } end
  end
  return out
end
local function pedir(p) return V.PedirCamino(p[1], p[2][1], p[2][2], p[3][1], p[3][2], { z2 = p[3][3] }) end
local function firma(r)
  local t = { r.estado, tostring(r.motivo), format("%.3f", r.yardas or 0), tostring(r.fino) }
  for k, v in ipairs(r.pts or {}) do t[k + 4] = format("%.3f", v) end
  return table.concat(t, " ")
end
local cuenta = function() return collectgarbage("count") end

PASO("en la misma comarca, cada búsqueda aparta poco", function()
  if not REVISA(type(Se.Prestar) == "function" and type(Se.SoltarBusqueda) == "function", "las búsquedas no reusan sus tablas") then return end
  local pares = parejas(40, 1, { -441, -2596 }, 1400, 300)
  if not REVISA(#pares == 40, "no hay parejas cerca del Cruce: " .. #pares) then return end
  local function vuelta()
    local total = 0
    for _, p in ipairs(pares) do
      V.SoltarTodos()
      collectgarbage("collect")
      collectgarbage("stop")
      local m = cuenta()
      sinc(pedir, p)
      total = total + cuenta() - m
      collectgarbage("restart")
    end
    return total / #pares
  end
  vuelta() -- (lee el mapa)
  local max = Se.PRESTADAS_MAX
  Se.PRESTADAS_MAX = 0
  Se.OlvidarPrestables()
  local antes = vuelta()
  Se.PRESTADAS_MAX = max
  vuelta()
  local ahora = vuelta()
  print(format("MEDIDA cada búsqueda aparta %.0f KB (sin prestar tablas, %.0f KB)", ahora, antes))
  REVISA(ahora < antes / 4, format("cada búsqueda aparta %.0f KB; sin prestar, %.0f", ahora, antes))
end)

PASO("los caminos salen idénticos", function()
  if not Se.Prestar then return end
  local pares = {}
  for c = 0, 1 do
    for _, lo in ipairs({ 100, 500, 1500, 3000 }) do
      for _, p in ipairs(parejas(20, c, nil, nil, lo)) do pares[#pares + 1] = p end
    end
  end
  local max, con, sin, largas = Se.PRESTADAS_MAX, {}, {}, 0
  local function todas(out)
    for i, p in ipairs(pares) do
      V.SoltarTodos()
      local r = sinc(pedir, p)
      out[i] = firma(r)
      if r.estado == "listo" then largas = largas + 1 end
    end
  end
  Se.PRESTADAS_MAX = 0
  Se.OlvidarPrestables()
  todas(sin)
  Se.PRESTADAS_MAX = max
  todas(con)
  local mal, suma = 0, 7
  for i = 1, #pares do
    if con[i] ~= sin[i] then mal = mal + 1 end
    for k = 1, #con[i] do suma = (suma * 31 + con[i]:byte(k)) % 1000000007 end
  end
  print(format("MEDIDA %d parejas, %d caminos listos; suma %d", #pares, largas / 2, suma))
  REVISA(largas / 2 > #pares * 0.7, "casi ninguna tuvo camino: la comparación no dice nada")
  REVISA(mal == 0, mal .. " caminos cambiaron al prestar tablas")
end)

PASO("dos búsquedas a medias a la vez no se pisan", function()
  if not Se.Prestar then return end
  local pares = parejas(12, 1, nil, nil, 1500)
  local function todas()
    local out, juntas = {}, 0
    for i = 1, #pares, 2 do
      V.SoltarTodos()
      cam:Poner(1, pares[i][2][1], pares[i][2][2], true)
      cam:Andar(1, "quieto")
      V.SoltarTodos()
      local a, b = pedir(pares[i]), pedir(pares[i + 1])
      local t0, cuadros = NOW, 0
      while (a.trabajo or b.trabajo) and NOW - t0 < 40 do
        if a.trabajo and b.trabajo then cuadros = cuadros + 1 end
        cam:Andar(1 / 60, "quieto")
      end
      if cuadros > 2 then juntas = juntas + 1 end
      out[i], out[i + 1] = firma(a), firma(b)
      -- (y una que se suelta a medias tampoco ensucia a las que siguen)
      V.SoltarCamino(pedir(pares[i % #pares + 1]))
    end
    return out, juntas
  end
  local max = Se.PRESTADAS_MAX
  Se.PRESTADAS_MAX = 0
  Se.OlvidarPrestables()
  local sin = todas()
  Se.PRESTADAS_MAX = max
  local con, juntas = todas()
  for i = 1, #pares do REVISA(con[i] == sin[i], "con dos a la vez cambió el camino " .. i) end
  print(format("MEDIDA %d de %d pares corrieron a medias a la vez", juntas, #pares / 2))
  REVISA(juntas >= #pares / 4, "casi nunca corrieron dos a la vez: " .. juntas)
end)

PASO("lo guardado tiene tope y vuelve vacío", function()
  if not Se.Prestar then return end
  Se.OlvidarPrestables()
  for _ = 1, 3 * Se.PRESTADAS_MAX do
    local t = {}
    for k = 1, 50 do t[k * 1000] = k end
    Se.Devolver(t, 50)
  end
  REVISA(Se.Prestables() == Se.PRESTADAS_MAX, "guarda " .. Se.Prestables() .. " tablas")
  for _ = 1, Se.PRESTADAS_MAX do REVISA(next(Se.Prestar()) == nil, "prestó una tabla con cosas adentro") end
  REVISA(Se.Prestables() == 0, "sobran tablas")
  Se.Devolver({}, Se.PRESTADA_TOPE + 1)
  REVISA(Se.Prestables() == 0, "guardó una tabla enorme")
  -- (la más grande que se guarda se vacía sin que se note)
  local t = {}
  for k = 1, Se.PRESTADA_TOPE do t[k * 37] = k end
  local t0 = os.clock()
  Se.Devolver(t, Se.PRESTADA_TOPE)
  print(format("MEDIDA vaciar la más grande: %.2f ms", (os.clock() - t0) * 1000))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
