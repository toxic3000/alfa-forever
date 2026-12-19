-- Prueba de la 1.9.0 (textos, mejora 8): lo nuevo de la 1.8.x que usaba un color escrito a mano sigue «Colores para daltonismo».
--
-- El modo daltónico (nucleo.daltonico) cambia los colores del Kit (bien, aviso, peligro: azul, amarillo y bermellón de Okabe e Ito).
-- Dos cosas de la 1.8.x no lo seguían, porque llevaban su rojo o su naranja escritos en el código:
--   * el punto de «tramo cerrado» del mapa (Cerrados.lua, 1.8.6): un naranja fijo {1, 0.62, 0.2};
--   * el borde rojo que late cuando se te acaba el aire (Aire.lua): un {0.85, 0.1, 0.1} fijo.
-- Ahora toman K.Color("warning") y K.Color("peligroRelleno"), y cambiar el ajuste los repinta. Además, el punto lleva su ícono de
-- «alto» y el borde late y suena: el color no es lo único que avisa. tools/colores_solos.py cuenta los que quedan (0 sin respaldo).
PRUEBA_AREA("1.9.0 daltónico")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Mu, Co = NS_OF("Alfa_Mundo"), NS_OF("Alfa_Comodidades")
local Ce, Ai = Mu and Mu.Cerrados, Co and Co.Aire
REVISA(Ce and Ai, "faltan Cerrados.lua o Aire.lua")
if not (Ce and Ai) then return PRUEBA_FIN("1.9.0 daltónico") end
local V = N.Viaje
local Se = V and V._p and V._p.Senderos
REVISA(Se, "falta Senderos")
if not Se then return PRUEBA_FIN("1.9.0 daltónico") end
Se.OlvidarCierres()

local function cerca(a, b) return math.abs((a or -9) - b) < 0.02 end
local function esColor(c, r, g, b, que)
  REVISA(type(c) == "table" and cerca(c[1], r) and cerca(c[2], g) and cerca(c[3], b),
    que .. ": salió " .. (type(c) == "table" and string.format("%.2f %.2f %.2f", c[1] or -1, c[2] or -1, c[3] or -1) or tostring(c))
    .. " y se esperaba " .. string.format("%.2f %.2f %.2f", r, g, b))
end

local function cerrar()
  local lista = {}
  for i = 0, 5 do lista[#lista + 1] = 1000 + i % 3 lista[#lista + 1] = 1000 + math.floor(i / 3) end
  Se.Cerrar(0, lista, 1800)
  Ce.Olvidar()
  RUN_TIMERS(6)
end

for _, daltonico in ipairs({ false, true }) do
  PASO("daltónico " .. tostring(daltonico) .. ": el punto de tramo cerrado y el borde del aire", function()
    N.PonerAjuste("nucleo.daltonico", daltonico)
    RUN_TIMERS(3)
    REVISA(K.Daltonico() == daltonico, "el ajuste no se aplicó")
    cerrar()
    local l = Ce.Capa() or {}
    REVISA(#l >= 1, "no hay punto de tramo cerrado")
    if l[1] then
      local r, g, b = K.Color("warning")
      esColor(l[1].color, r, g, b, "el punto de tramo cerrado")
      REVISA(l[1].icon == "map:stop", "el punto perdió su ícono de alto (el color no puede ser lo único)")
      if daltonico then esColor(l[1].color, 0.94, 0.89, 0.26, "el punto con daltonismo es el amarillo de Okabe e Ito") end
    end
    local b = Ai.Armar()
    Ai.Pintar()
    local pr, pg, pb = K.Color("peligroRelleno")
    for i, t in ipairs(b.lados or {}) do esColor(t._vc, pr, pg, pb, "el lado " .. i .. " del borde del aire") end
    REVISA(#(b.lados or {}) == 4, "el borde del aire no tiene sus 4 lados")
    if daltonico then esColor((b.lados[1] or {})._vc, 0.84, 0.37, 0, "el borde con daltonismo es el bermellón de Okabe e Ito") end
  end)
end
N.PonerAjuste("nucleo.daltonico", false)
PRUEBA_FIN()
