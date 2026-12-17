-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.1: «Misiones para ti» de Llévame a… ya no calcula lo suyo (regla «nada repetido»).
--
-- Toxic (17/12): «que no se repita data ni se duplique información en varias pestañas, porque eso haría que no sea
-- del todo responsivo». Hasta la 1.8.0, «Misiones para ti» (CercaMisiones.lua) armaba su propio mapa de quién da
-- cada misión (AlfaDatos.ConRol) y revisaba cada una: una segunda cuenta de lo mismo que ahora calcula «Para ti».
--   C1  abrir «Misiones para ti» no arma un mapa propio: lee la lista de «Para ti»
--   C2  abrir las dos es una sola cuenta (KPI 2 -> 1), y lo de «Misiones para ti» está en «Para ti»
--   C3  sigue igual por fuera: cerca de ti, las más cercanas primero, nada de tu registro, «Llévame» pone la flecha
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.8.1 para ti y llévame a")
local N = R170.Entrar()
local Ru = R170.Ru
local CM, Pt = Ru.CercaMisiones, Ru.ParaTi
local AD = AlfaDatos
local fmt = string.format

local mapas = 0
do
  local cr = AD.ConRol
  AD.ConRol = function(...) mapas = mapas + 1 return cr(...) end
end

local l, por
PASO("C1: «Misiones para ti» no arma su propio mapa", function()
  CM.Olvidar()
  if Pt and Pt.Olvidar then Pt.Olvidar() end
  l, por = CM.Lista()
  for _ = 1, 40 do
    if l then break end
    R170.Correr()
    l, por = CM.Lista()
  end
  REVISA(l, "la lista no llegó: " .. tostring(por))
  REVISA(mapas == 0, fmt("armó su propio mapa de quién da misiones (%d veces)", mapas))
  REVISA(Pt and Pt.Medidas, "no hay una cuenta de «Para ti» que leer")
end)

PASO("C2: una sola cuenta para las dos", function()
  if not (Pt and Pt.Medidas) then return REVISA(false, "sin «Para ti»") end
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr(function() return Pt.Estado() == "listo" end)
  R170.Correr()
  local c = Pt.Medidas().calculos
  print(fmt("MEDIDA CALCULOS %d (Llévame a… y luego Para ti)", c))
  REVISA(c == 1, fmt("abrir las dos calculó %d veces", c))
  local hay = {}
  for _, x in ipairs(Pt.Candidatos() or {}) do hay[x.qid] = x end
  for _, e in ipairs(l or {}) do REVISA(hay[e.qid], "«Misiones para ti» trae una que «Para ti» no tiene: " .. e.qid) end
end)

PASO("C3: por fuera, igual que antes", function()
  local aqui = Ru.Aqui()
  REVISA(l and #l > 0 and #l <= CM.TOPE, "no hay misiones cerca en el Refugio de la Zaga: " .. tostring(l and #l))
  local antes = -1
  for _, e in ipairs(l or {}) do
    local yd = Ru.Yardas(aqui, e.lugar)
    REVISA(yd and yd <= CM.RADIO, "una misión de lejos: " .. e.qid)
    REVISA(yd and yd >= antes - 0.01, "no van de la más cercana a la más lejana")
    antes = yd or antes
    REVISA(R170.log[e.qid] == nil, "una misión que ya llevas: " .. e.qid)
    REVISA(e.titulo and e.zona and e.segundos, "le falta título, zona o minutos: " .. e.qid)
  end
  local e = l and l[1]
  local V = N.Viaje
  local puesto
  local d0, e0 = V.Destino, V.Empezar
  V.Destino = function(m, x, y, nombre) puesto = { m, x, y } return { map = m } end
  V.Empezar = function() end
  local ok = pcall(CM.Ir, e)
  V.Destino, V.Empezar = d0, e0
  REVISA(ok and puesto and e and puesto[1] == e.lugar.map, "«Llévame» no puso la flecha en quien la da")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
