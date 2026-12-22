-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (mejora 2): «Llévame por otro lado», de punta a punta.
-- Nivel 14 en el sureste de Páramos de Poniente con la flecha a Villa del Lago (Crestagrana): el camino corto cruza el Bosque
-- del Ocaso (nivel 18 a 30). El aviso trae el botón; al tocarlo, el camino nuevo casi no pisa el bosque; al cambiar de destino
-- se olvida. Con el código de antes no hay botón: falla.
PRUEBA_AREA("1.9.1 por otro lado")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 14, vuelos = {} })
FIEL_POSICION(0, -10900, 1000)
ENTRAR_FIEL({ asentado = true })
FIEL_POSICION(0, -10900, 1000)
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Pg = NS_OF("Alfa_Rutas").Peligro
local V = N.Viaje
local OCASO, CRESTA = 1431, 1433
local cont = N.Cliente.Continente(CRESTA)
local avisos = {}
local av = K.Aviso
K.Aviso = function(o) if o.id == "rutas.peligroAdelante" or o.id == "rutas.peligro" then avisos[#avisos + 1] = o end return av(o) end
local function boton(o) for _, b in ipairs(o and o.acciones or {}) do if b.texto == "Llévame por otro lado" then return b end end end
local function adentro()
  local g = V.CaminoFlecha()
  local p, n, largo = g and g.pts, 0, 0
  if not p then return nil end
  for i = 3, #p - 1, 2 do
    local dx, dy = p[i] - p[i - 2], p[i + 1] - p[i - 1]
    local d = math.sqrt(dx * dx + dy * dy)
    largo = largo + d
    for k = 1, d, 20 do
      local z = Pg.ZonaEn(0, p[i - 2] + dx * k / d, p[i - 1] + dy * k / d, cont)
      local _, _, zz = Pg.Niveles(z)
      if zz == OCASO then n = n + 20 end
    end
  end
  return n, largo, g.estado
end
local antes, l1
PASO("el camino corto cruza el Bosque del Ocaso", function()
  V.Destino(CRESTA, 27, 47, "Villa del Lago")
  CUADROS_JUEGO(12, 10)
  antes, l1 = adentro()
  print(("   adentro: %s yd de %s"):format(tostring(antes), tostring(l1)))
  REVISA(antes and antes > 300, "la escena no cruza el bosque")
end)
PASO("el botón: por otro lado, y la flecha rodea", function()
  Pg.Reiniciar()
  if #avisos == 0 then Pg.MirarAdelante() end
  local o = avisos[#avisos]
  local b = boton(o)
  if not REVISA(b, "sin el botón (" .. #avisos .. " avisos)") then return end
  REVISA(#o.acciones == 2, "la tarjeta lleva " .. #o.acciones .. " botones")
  b.alClic()
  TIEMPO(10) CUADROS_JUEGO(15, 10)
  REVISA(Pg.Rodeando() == OCASO, "no quedó rodeando")
  local n, l2 = adentro()
  print(("   adentro: %s yd de %s"):format(tostring(n), tostring(l2)))
  REVISA(n and n < antes * 0.25, "sigue cruzando el bosque: " .. tostring(n) .. " yd")
end)
PASO("en la orilla, sin aviso al salir: el mismo botón", function()
  Pg.OlvidarRodeo()
  Pg.Reiniciar() Pg.ReiniciarCamino()
  local r = { zona = OCASO, nombre = "Bosque del Ocaso", rango = "18–30", como = "camino", yd = 240 }
  local ade = Pg.Adelante
  Pg.Adelante = function() return r end
  local n = #avisos
  Pg.MirarAdelante()
  Pg.Adelante = ade
  local b = boton(avisos[#avisos])
  if REVISA(#avisos == n + 1 and b, "en la orilla no trae el botón") then b.alClic() TIEMPO(5) end
  REVISA(Pg.Rodeando() == OCASO, "el botón de la orilla no rodea")
end)
PASO("con otro destino se olvida", function()
  V.Destino(1436, 56, 47, "Colina del Centinela")
  CUADROS_JUEGO(6, 10)
  REVISA(Pg.Rodeando() == nil, "siguió rodeando con otro destino")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
