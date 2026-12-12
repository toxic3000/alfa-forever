-- banco: BANCO_FIEL=1
-- Análisis (1.7.2, 1): lo que tarda abrir la guía de cada oficio con un clic, la primera vez y otra vez, y el peor cuadro
-- de lo que sigue. Con ALFA_DIST, el antes y el después. Cada oficio con los datos ya cargados (los carga el primero).
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.7.2 guías de oficio")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
RELOJ_FIEL()
CUADROS_JUEGO(5, 60)
local ms = debugprofilestop
local AD, Ru = AlfaDatos, NS_OF("Alfa_Rutas")
local Of = Ru.OficiosGuia
local a = ms()
AD.Cargar() AD.CargarObjetos()
print(string.format("DATOS %.1f ms", ms() - a))
CUADROS_JUEGO(2, 60)
local orden = {}
for w in (os.getenv("ALFA_OFICIOS") or "185,333,182,356,186,164,171,197,165,202,129,393"):gmatch("%d+") do orden[#orden + 1] = tonumber(w) end
for _, linea in ipairs(orden) do
  local r = {}
  for v = 1, 2 do
    local t0 = ms()
    AlfaRuta.GuiaOficio(linea) -- (el clic de verdad)
    local clic = ms() - t0
    local peor, cuando, total, abierta = 0, 0, 0, nil
    for i = 1, 120 do
      local b = ms()
      CUADROS_JUEGO(1 / 60, 60)
      local d = ms() - b
      if d > peor then peor, cuando = d, i end
      local g = Ru.Guia.Actual()
      local id = g and g.id
      if not abierta and id == Of.Id(linea) then abierta = i end
    end
    r[#r + 1] = string.format("clic %6.1f ms, peor cuadro %5.1f (el %d), abierta en el %s", clic, peor, cuando, tostring(abierta))
  end
  print(string.format("OFICIO %d %-18s 1a: %s | 2a: %s", linea, Of.Nombre(linea), r[1], r[2]))
end
PRUEBA_FIN()
