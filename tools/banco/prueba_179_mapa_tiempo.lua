-- Prueba de la 1.7.9 (mejora 48): el globo del pin dice cuánto tardas, aun en otro continente.
--
-- Antes, el globo de un pin de otro continente no decía nada (DistanciaPines.lua) aunque Alfa ya
-- sabe pensar el viaje (N.Viaje.Ruta). Ahora dice «~14 min de viaje (en barco)», y lejos en el mismo
-- continente suma el tiempo a las yardas. Se recuerda unos segundos por pin y nunca se piensa en pelea.
PRUEBA_AREA("1.7.9 mapa tiempo en el pin")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local DP = Mu and Mu.DistanciaPines
local V = N.Viaje

local yo = { 0, 1000, 1000 }

PASO("un pin lejos en el mismo continente dice yardas y tiempo", function()
  if not REVISA(DP and DP.Linea, "falta DistanciaPines") then return end
  CON(N.Cliente, { PosicionJugador = function() return yo[1], yo[2], yo[3] end }, function()
    local cerca = DP.Linea({ c = 0, wx = 1100, wy = 1000 })
    REVISA(cerca == "A 100 yd, al norte", "cerca cambió: " .. tostring(cerca))
    local lejos = DP.Linea({ c = 0, wx = 2000, wy = 1000 })
    REVISA(type(lejos) == "string" and lejos:find("A 1000 yd, al norte", 1, true) and lejos:find("~", 1, true) and lejos:find("min", 1, true),
      "un pin a 1000 yd no dice cuánto tardas: " .. tostring(lejos))
  end)
end)

PASO("un pin en otro continente dice el viaje y en qué cruzas", function()
  if not (DP and DP.Linea) then return end
  local llamadas = 0
  CON(N.Cliente, { PosicionJugador = function() return yo[1], yo[2], yo[3] end }, function()
    -- El buscador de rutas de verdad, contado: el globo usa lo que diga.
    local ruta = V.Ruta
    V.Ruta = function(desde, hasta, op)
      llamadas = llamadas + 1
      REVISA(desde == nil and type(op) == "table" and op.presupuesto, "el globo no pide la ruta con tope por cuadro")
      return {
        { tipo = "pie", segundos = 60, resto = 780 },
        { tipo = "barco", segundos = 600, resto = 180 },
        { tipo = "pie", segundos = 180, resto = 0 },
      }
    end
    local pin = { c = 1, wx = 1100, wy = 1000 }
    local l = DP.Linea(pin)
    REVISA(l == "~14 min de viaje (en barco)", "el pin de otro continente dice: " .. tostring(l))
    DP.Linea(pin)
    REVISA(llamadas == 1, "el viaje no se recordó: se pensó " .. llamadas .. " veces")
    TIEMPO((DP.RECUERDA or 10) + 1)
    DP.Linea(pin)
    REVISA(llamadas == 2, "tras unos segundos no se volvió a pensar (" .. llamadas .. ")")
    -- En pelea: nada se piensa.
    local lock = InCombatLockdown
    InCombatLockdown = function() return true end
    local otro = { c = 1, wx = 1500, wy = 1000 }
    local enPelea = DP.Linea(otro)
    InCombatLockdown = lock
    REVISA(llamadas == 2 and enPelea == nil, "en pelea se pensó un viaje")
    V.Ruta = ruta
  end)
end)

-- Revisión 1.7.9 (#5): con el buscador de rutas DE VERDAD (Alfa_Viajes cargado), de Menethil a
-- Auberdine el globo dice el viaje y en qué cruzas el mar (el jugador del banco es de la Horda:
-- zepelín); antes este paso solo miraba que no tronara
-- (y la línea salía nil sin que nadie lo notara).
PASO("con el buscador de rutas de verdad, otro continente dice el viaje y en qué cruzas", function()
  if not (DP and DP.Linea) then return end
  if not REVISA(V and V.Cargar and V.Cargar(), "no cargó Alfa_Viajes: " .. tostring(V and V.Motivo and V.Motivo())) then return end
  local P = V._p
  if P and P.Olvidar then P.Olvidar() end
  CON(N.Cliente, { PosicionJugador = function() return 0, -3790, -780 end, EnInstancia = function() return false end }, function()
    local pin = { c = 1, wx = 6410, wy = 527 }
    local ok, l = pcall(DP.Linea, pin)
    print("DATO otro continente con la ruta de verdad: " .. tostring(l))
    REVISA(ok, "el globo truena con la ruta de verdad: " .. tostring(l))
    REVISA(type(l) == "string" and l:find("^~.+ de viaje %(") ~= nil,
      "de Menethil a Auberdine el globo no dice el viaje ni en qué cruzas: " .. tostring(l))
  end)
end)

-- Revisión 1.7.9 (#5): si el buscador contesta «ocupado» (el tope de ms del cuadro), el globo no
-- recuerda ese silencio: al volver a pasar el ratón pregunta otra vez y ya dice el viaje.
PASO("un «ocupado» del buscador no deja el globo callado", function()
  if not (DP and DP.Linea) then return end
  local llamadas, ruta = 0, V.Ruta
  V.Ruta = function()
    llamadas = llamadas + 1
    if llamadas == 1 then return nil, "ocupado" end
    return { { tipo = "pie", segundos = 60, resto = 600 }, { tipo = "barco", segundos = 600, resto = 0 } }
  end
  CON(N.Cliente, { PosicionJugador = function() return yo[1], yo[2], yo[3] end }, function()
    local pin = { c = 1, wx = 3000, wy = 1000 }
    local l1 = DP.Linea(pin)
    REVISA(l1 == nil, "con el buscador ocupado el globo inventó un viaje: " .. tostring(l1))
    local l2 = DP.Linea(pin)
    REVISA(llamadas == 2 and type(l2) == "string" and l2:find("en barco", 1, true),
      "tras un «ocupado» el globo se quedó callado: " .. tostring(l2) .. " (preguntó " .. llamadas .. " veces)")
  end)
  V.Ruta = ruta
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
