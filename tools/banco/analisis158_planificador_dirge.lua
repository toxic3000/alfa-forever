-- banco: BANCO_FIEL=1
-- Análisis 1.5.8 (planificador): ¿por dónde manda el plan a Toxic a Dirge Hojágil (Gadgetzan)? Las rutas que
-- arma con sus 16 vuelos desde Ventormenta, Menethil, Theramore y la captura del Marjal, y lo que tardaría cada
-- alternativa (quitando un transporte a la vez). Solo mide e imprime (no es prueba de tools/prueba.py).
-- Corre: ALFA_DIST=dist158-planificador python -I tools/escena.py analisis158_planificador_dirge.lua
PRUEBA_AREA("analisis 1.5.8 planificador: a Dirge")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local VP = V._p
local format = string.format
REVISA(V.Cargar and V.Cargar() ~= false, "no cargó Alfa_Viajes")
local red = VP.Red()
if VP.Anclas then VP.Anclas(true) end
local function p(c, x, y) return { c = c, wx = x, wy = y } end
local DIRGE = p(1, -7168.27, -3850.27)
local function describir(r)
  local l, tot = {}, 0
  for _, t in ipairs(r or {}) do
    tot = tot + (t.segundos or 0)
    local extra = t.tipo == "pie" and format(" %dyd/%s", t.yardas or -1, tostring(t.medida))
      or t.transporte and (" #" .. tostring(t.transporte)) or t.nodos and (" " .. table.concat(t.nodos, ">")) or ""
    l[#l + 1] = format("%s %ds%s", tostring(t.tipo), t.segundos or -1, extra)
  end
  return format("%4d s: %s", tot, table.concat(l, " | "))
end
local function sinTransporte(id, fn)
  local quitado
  for i, t in ipairs(red.transportes) do if t.id == id then quitado = table.remove(red.transportes, i) break end end
  if VP.Olvidar then VP.Olvidar() end
  local r = fn()
  if quitado then red.transportes[#red.transportes + 1] = quitado end
  if VP.Olvidar then VP.Olvidar() end
  return r
end
for _, caso in ipairs({
  { "Ventormenta (maestro de vuelo)", p(0, -8832.8, 478.6) },
  { "Menethil (posada)", p(0, -3809, -829) },
  { "Theramore (maestro de vuelo)", p(1, -3825.4, -4516.6) },
  { "Marjal 65,5 66,6 (la captura)", p(1, -4364.3, -4413.8) },
}) do
  local desde = caso[2]
  print("MIDE " .. caso[1] .. " > Dirge")
  print("MIDE   plan:            " .. describir(V.Ruta(desde, DIRGE, { faccion = 1, piedra = false })) .. format("  (%.1f ms)", VP.medidas.ruta or -1))
  print("MIDE   sin el 11391:    " .. describir(sinTransporte(11391, function() return V.Ruta(desde, DIRGE, { faccion = 1, piedra = false }) end)))
  print("MIDE   solo a pie:      " .. describir(V.Ruta(desde, DIRGE, { faccion = 1, soloAPie = true })))
end
