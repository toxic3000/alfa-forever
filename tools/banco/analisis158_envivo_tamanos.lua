-- Análisis 1.5.8 (envivo): cuánto pesa cada búsqueda de Senderos (nodos y ms de CPU de una vez) en viajes
-- reales de los dos continentes, y lo que eso tarda en llegar a la flecha a 60 y a 30 cuadros por segundo con
-- el tope de hoy (POR_CUADRO = 400 nodos y MS = 3 ms por cuadro). Solo mide.
-- banco: BANCO_FIEL=1
PRUEBA_AREA("análisis 1.5.8 envivo: tamaños")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local V = N.Viaje
local VP = V._p
local Se = VP.Senderos
local format, sqrt, floor, max, ceil = string.format, math.sqrt, math.floor, math.max, math.ceil
local reloj = os.clock
UnitFactionGroup = function() return "Alliance", "Alianza" end
IsIndoors = function() return false end
NOW = NOW + 120

local P = {
  orgrimmar = { 1, 1677.6, -4315.7 }, encrucijada = { 1, -441.8, -2596.1 }, cimaTrueno = { 1, -1197.2, 29.7 },
  mojache = { 1, -4419.9, 199.3 }, astranaar = { 1, 2827.3, -289.2 }, splintertree = { 1, 2302.4, -2524.6 },
  gadgetzan = { 1, -7048.9, -3780.4 }, vientoLibre = { 1, -5407.7, -2414.3 }, brackenwall = { 1, -3147.4, -2842.2 },
  trinquete = { 1, -956.0, -3754.0 }, theramore = { 1, -3825.4, -4516.6 }, dirge = { 1, -7167.6, -3848.15 },
  ventormenta = { 0, -8840.6, 489.7 }, mercaderes = { 0, -8830, 640 }, abadia = { 0, -8902, -113 },
  centinela = { 0, -10628.9, 1036.7 }, forjaz = { 0, -4821.8, -1155.4 }, menethil = { 0, -3792.3, -783.3 },
  entranas = { 0, 1568.6, 268 }, sepulcro = { 0, 478.9, 1536.6 }, villaOscura = { 0, -10515.5, -1261.7 },
  lagoSombrio = { 0, -9429.1, -2231.4 }, thelsamar = { 0, -5421.9, -2930 }, villadorada = { 0, -9465, 16.8 },
}
local VIAJES = {
  { "mercaderes", "abadia" }, { "villadorada", "abadia" }, { "orgrimmar", "encrucijada" }, { "encrucijada", "trinquete" },
  { "encrucijada", "cimaTrueno" }, { "cimaTrueno", "mojache" }, { "astranaar", "splintertree" }, { "gadgetzan", "vientoLibre" },
  { "encrucijada", "brackenwall" }, { "theramore", "dirge" }, { "ventormenta", "centinela" }, { "forjaz", "menethil" },
  { "entranas", "sepulcro" }, { "villaOscura", "lagoSombrio" }, { "forjaz", "thelsamar" },
}

PASO("tamaños", function()
  VP.sincrono = true
  print("MIDE viaje | recta yd | camino yd | nodos | ms CPU | cuadros (400/cuadro) | s a 60 fps | s a 30 fps | yd para reiniciar a pie / montado")
  for _, v in ipairs(VIAJES) do
    local a, b = P[v[1]], P[v[2]]
    Se.Olvidar(true)
    NOW = NOW + 200
    local m0 = V.SenderosMedidas()
    local n0 = m0.nodos or 0
    local t0 = reloj()
    local pts, info = V.Sendero(a[1], a[2], a[3], b[2], b[3])
    local ms = (reloj() - t0) * 1000
    local nodos = (V.SenderosMedidas().nodos or 0) - n0
    local recta = sqrt((a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
    -- (cuadros: lo que diga el más lento de los dos topes: 400 nodos o 3 ms)
    local cuadros = max(ceil(nodos / 400), ceil(ms / 3))
    print(format("MIDE %s → %s | %.0f | %s | %d | %.0f | %d | %.1f | %.1f | %.0f / %.0f", v[1], v[2], recta,
      pts and format("%.0f", info) or ("sin: " .. tostring(info)), nodos, ms, cuadros, cuadros / 60, cuadros / 30,
      7 * cuadros / 30, 11.2 * cuadros / 30))
  end
  VP.sincrono = nil
end)
PRUEBA_FIN()
