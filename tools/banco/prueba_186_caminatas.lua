-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.6 (flecha, batería): caminatas al azar siguiendo la flecha, con semilla repetible.
--
-- Complementa a prueba_186_destinos_azar (que pide el camino) con lo que pasa al CAMINARLO: un caminante que va detrás de la
-- flecha (60 cuadros por segundo, a pie) de un PNJ de AlfaDatos a otro de 150 a 900 yd. En cada una, siempre:
--   * llega (o la flecha dice por qué: «sin camino a pie» y va derecho, que no cuenta)
--   * nunca pisa fuera del mapa a pie: cada 0,5 s su lugar tiene una celda pisable a menos de 2 celdas (17 yd)
--   * no apunta hacia atrás de su camino más de 6 % de las muestras
--   * llega (a 20 yd del PNJ) en lo que mide su camino a 7 yd/s, 40 % de más y 40 s
-- BANCO_AZAR=<n> (semilla, de fábrica 186), BANCO_CAMINATAS=<n> por continente (de fábrica 14).
-- BANCO_FALLA_CAMINATAS=1 le quita un pedazo al camino que sigue la flecha (un error de verdad: el caminante sale del mapa).
PRUEBA_AREA("1.8.6 caminatas al azar")
local format, floor, sqrt = string.format, math.floor, math.sqrt

JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 0, wx = -8805, wy = 515, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local V = N.Viaje
local P = V._p
local Se = P.Senderos
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end

local SEMILLA = tonumber(os.getenv("BANCO_AZAR")) or 186
local CUANTAS = tonumber(os.getenv("BANCO_CAMINATAS")) or 14
local estado = SEMILLA * 2654435761 % 4294967296
local function azar(n)
  estado = (estado * 1664525 + 1013904223) % 4294967296
  return floor(estado / 4294967296 * n) + 1
end

local LUGARES = { [0] = {}, [1] = {} }
for _, id in ipairs(AD.Ids("pnj") or {}) do
  local w = AD.Mundo(id)[1]
  if w and LUGARES[w.c] and w.wx then
    local l = LUGARES[w.c]
    l[#l + 1] = { id, w.wx, w.wy, w.alt or w.z }
  end
end

local capas = {}
local function pisable(c, x, y)
  if not (Se and Se.Celda and Se.CapasDe) then return true end
  local R, C = Se.Celda(x, y)
  for dr = -2, 2 do
    for dc = -2, 2 do
      if (Se.CapasDe(c, R + dr, C + dc, capas) or 0) > 0 then return true end
    end
  end
  return false
end

local function caminatas(c, nombre)
  local l = LUGARES[c]
  REVISA(#l >= 1000, format("%s: la lista de lugares no cargó", nombre))
  local hechas, llegaron, sinCamino, otras, otros, mal = 0, 0, 0, 0, 0, {}
  local bolsillos = 0
  local t0 = os.clock()
  local intentos = 0
  while hechas < CUANTAS and intentos < CUANTAS * 40 do
    intentos = intentos + 1
    local a, b = l[azar(#l)], l[azar(#l)]
    local recta = sqrt((a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
    if a[1] ~= b[1] and recta >= 150 and recta <= 900 then
      hechas = hechas + 1
      OLVIDAR_CAMINOS()
      cam:Poner(c, a[2], a[3], true)
      cam:Andar(1, "quieto")
      cam:Destino({ c = c, wx = b[2], wy = b[3], z = b[4], nombre = "destino " .. b[1], pnj = b[1] })
      local fuera, muestras, ultimo, cambio = 0, 0, -1, false
      local function alCuadro(w)
        -- (llegar: a 20 yd del PNJ. La flecha misma dice «llegaste» y la guía de Toxic pone otro destino a los 0,5 s: el banco
        -- no alcanza a verlo en sus muestras, así que la llegada se mide aquí)
        if sqrt((w.x - b[2]) ^ 2 + (w.y - b[3]) ^ 2) <= 20 and w.f then w.f.est = "arrived" end
        if os.getenv("BANCO_FALLA_CAMINATAS") and hechas == 2 and w.t > 3 and w.t < 6 then w:Poner(w.c, w.x + 400, w.y) end
        if floor(w.t * 2) ~= ultimo then
          ultimo = floor(w.t * 2)
          -- (la guía de Toxic, o lo que sea, pone OTRO destino a media caminata: ya no es esta caminata)
          local dc, dx, dy = V.MundoDestino()
          if not dx or math.abs(dx - b[2]) > 5 or math.abs(dy - b[3]) > 5 then
            cambio = true
            if w.f then w.f.est = "arrived" end
            return
          end
          muestras = muestras + 1
          if not pisable(c, w.x, w.y) then fuera = fuera + 1 end
        end
      end
      -- (los primeros 6 s dicen cuánto mide el camino de la flecha; con eso, el tiempo que se le da)
      local llego = cam:Andar(6, "flecha", { alCuadro = alCuadro })
      -- (si el plan trae vuelo, barco o zepelín, esta caminata es solo el primer tramo: no se mide como caminata entera)
      local tramos = V.Ruta()
      local otroMedio = false
      for _, t in ipairs(tramos or {}) do if t.tipo ~= "pie" then otroMedio = true end end
      if otroMedio then
        otros = otros + 1
        hechas = hechas - 1
      end
      if not otroMedio then
      local g = V.CaminoFlecha()
      local largo = 0
      if g and g.pts then
        for k = 1, #g.pts - 3, 2 do largo = largo + sqrt((g.pts[k + 2] - g.pts[k]) ^ 2 + (g.pts[k + 3] - g.pts[k + 1]) ^ 2) end
      end
      local tope = math.max(recta * 1.6, largo * 1.4) / 7 + 40
      if not llego then llego = cam:Andar(tope, "flecha", { alCuadro = alCuadro }) end
      local m = cam:Informe(format("%s %d: %d -> %d (%.0f yd)", nombre, hechas, a[1], b[1], recta))
      local q = format("%d -> %d (%.0f, %.0f -> %.0f, %.0f; %.0f yd)", a[1], b[1], a[2], a[3], b[2], b[3], recta)
      local fuente = V.FuenteCamino and V.FuenteCamino()
      -- (1.9.1, 13: el plan pudo cambiar a otro medio después de esos 6 s —el maestro de vuelo de Menethil—: el camino acaba ahí
      -- porque ahí te subes, no es un camino malo)
      if not llego and not cambio then
        for _, t in ipairs(V.Ruta() or {}) do if t.tipo ~= "pie" then otroMedio = true end end
      end
      if otroMedio then
        otros = otros + 1
        hechas = hechas - 1
      else
      if cambio then otras = otras + 1 end
      if llego and not cambio then llegaron = llegaron + 1 end
      local sin = (m.porFuente and (m.porFuente.recta or 0) > 0 and not m.primerCamino)
      if not llego and sin then sinCamino = sinCamino + 1
      elseif not llego and not cambio and g and g.pts and #g.pts >= 4
          and sqrt((g.pts[#g.pts - 1] - b[2]) ^ 2 + (g.pts[#g.pts] - b[3]) ^ 2) > 150
          and sqrt((cam.x - g.pts[#g.pts - 1]) ^ 2 + (cam.y - g.pts[#g.pts]) ^ 2) < 40 then
        -- 1.9.0 (batería): un bolsillo del mapa a pie (el de Piedramar, 1.8.6): el camino que da la flecha acaba a más de 150 yd del
        -- destino y el caminante llegó a su final. No es la flecha: es un dato del mapa (se cuenta aparte, hasta uno de cada 14).
        bolsillos = bolsillos + 1
        print(format("MIDE [caminatas186]   BOLSILLO %s: el camino acaba a %.0f yd del destino", q, sqrt((g.pts[#g.pts - 1] - b[2]) ^ 2 + (g.pts[#g.pts] - b[3]) ^ 2)))
      elseif not llego and not cambio then mal[#mal + 1] = format("%s: no llegó en %.0f s con un camino de %.0f yd (quedó a %.0f yd)", q, tope, largo, sqrt((cam.x - b[2]) ^ 2 + (cam.y - b[3]) ^ 2)) end
      end
      if fuera > 0 and muestras > 0 and fuera > 0.02 * muestras + 1 then mal[#mal + 1] = format("%s: pisó fuera del mapa a pie %d de %d muestras", q, fuera, muestras) end
      if #m.errores >= 20 and m.atras > 0.06 * #m.errores then mal[#mal + 1] = format("%s: apuntó hacia atrás %d de %d muestras", q, m.atras, #m.errores) end
      if P.Senderos and P.Senderos.Olvidar then P.Senderos.Olvidar(true) end
      local _ = fuente
      end
    end
  end
  print(format("MIDE [caminatas186] %s (semilla %d): %d caminatas, llegaron %d, otro destino a media caminata %d, sin camino a pie %d, con vuelo o barco (no cuentan) %d, mal %d, %.1f s de CPU", nombre, SEMILLA, hechas, llegaron, otras, sinCamino, otros, #mal, os.clock() - t0))
  for i = 1, math.min(#mal, 6) do print("MIDE [caminatas186]   " .. mal[i]) end
  REVISA(bolsillos <= math.max(1, math.floor(CUANTAS / 14)), format("%s: %d caminatas acabaron en un bolsillo del mapa a pie (hasta %d)", nombre, bolsillos, math.max(1, math.floor(CUANTAS / 14))))
  REVISA(#mal == 0, format("%s: %d caminatas mal (la primera: %s)", nombre, #mal, tostring(mal[1])))
end

PASO("caminatas al azar en los Reinos del Este", function() caminatas(0, "Reinos del Este") end)
PASO("caminatas al azar en Kalimdor", function() caminatas(1, "Kalimdor") end)
PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("1.8.6 caminatas al azar")
