-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L2): lo que tarda «Buscar cerca» la primera vez que se pide cada tipo (un clic: de un jalón) y lo que
-- encuentra. Con ALFA_DIST de la 1.7.0 y de la 1.7.1, la lista de CERCA tiene que salir igual.
PRUEBA_AREA("1.7.1 cerca")
dofile("tools/banco/ruta170.lua")
local T = R170
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
local N = T.Entrar()
RELOJ_FIEL()
local ms, Cb = debugprofilestop, T.Ru.CercaBuscar
CUADROS_JUEGO(5, 60)
local orden = {}
for w in (os.getenv("ALFA_TIPOS") or "repair,vendor,bank,flight,innkeeper,auction,stable,class,mailbox,food,general,arrows,bullets,ranged,reagents"):gmatch("%a+") do orden[#orden + 1] = w end
local tarda = {}
for _, donde in ipairs({ { 1417, 0.506, 0.450 }, { 1453, 0.6, 0.6 }, { 1411, 0.5, 0.5 } }) do
  T.Ir(donde[1], donde[2], donde[3])
  for _, tipo in ipairs(orden) do
    local a = ms()
    local p, seg = Cb.Find(tipo)
    local d = ms() - a
    tarda[#tarda + 1] = string.format("TARDA %-10s %7.1f ms  (%d)", tipo, d, donde[1])
    print(string.format("CERCA %d %-10s %s %s %s", donde[1], tipo, p and tostring(p.kind) .. ":" .. tostring(p.id) or "-", p and string.format("%d %.1f %.1f", p.map, p.x, p.y) or "-", type(seg) == "number" and string.format("%.0f", seg) or tostring(seg)))
  end
end
for _, l in ipairs(tarda) do print(l) end
PRUEBA_FIN()
