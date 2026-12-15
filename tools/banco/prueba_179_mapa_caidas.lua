-- Prueba de la 1.7.9 (mejora 43): dónde caíste hoy, en el mapa.
--
-- Toxic cayó 24 veces el 13/12 y Alfa no guardaba dónde (fuera de instancias). Ahora, al caer, tu lugar se
-- anota con el rastro del día (Rastro.lua, r.caidas) y se pinta como una calavera tenue en la capa
-- «Dónde caíste hoy» (mundo.caidas, N.Pines: mapa del juego desde la zona y mapa de Alfa), con la hora
-- y qué te tumbó (lo da Combate, Caida.lua, por AlfaMundo.CaidaQue). Sin avisos.
--   * sin dato (posición secreta), en una instancia o en grifo: no se anota
--   * tope de 50; se borra con el rastro del día; apagada, la capa no sale
PRUEBA_AREA("1.7.9 mapa: dónde caíste hoy")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Mu = NS_OF("Alfa_Mundo")
local Co = NS_OF("Alfa_Combate")
local Ra, Capas = Mu.Rastro, Mu.Capas
local Pn = N.Pines
local function capa() return (Pn and Pn.Lista and Pn.Lista("mundo.caidas")) or {} end
if N.Entrando then N.Entrando = function() return false end end

local avisos = 0
local kAviso = K.Aviso
K.Aviso = function(o)
  if type(o) == "table" and o.id ~= "combate.caida" then avisos = avisos + 1 end
  return kAviso(o)
end

local cc, x, y, secreto, adentro = 0, 1000, 2000, false, false
Mu.MiMundo = function()
  if secreto then return SECRETO(cc), SECRETO(x), SECRETO(y) end
  return cc, x, y
end
local isIn = IsInInstance
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
-- Lo que lee Combate al caer (el medidor ya se prueba en prueba_143_combate).
local leer = Co.Caida.Leer
Co.Caida.Leer = function()
  return { total = 900, evitable = 0, golpes = { { nombre = "Arañazo", quien = "Garra Vieja", valor = 900 } },
    final = { nombre = "Arañazo", quien = "Garra Vieja" } }
end

local function caer()
  FIRE_EVENT("PLAYER_DEAD")
  RUN_TIMERS(5)
end

PASO("43: la capa en el control de capas, prendida de fábrica", function()
  REVISA(Capas.PorId("guia.caidas") ~= nil, "falta «Dónde caíste hoy» en el control de capas")
  REVISA(N.AjusteDeFabrica("mundo.caidas") == true, "mundo.caidas sin valor de fábrica (prendida)")
end)

PASO("43: al caer fuera de una instancia, una calavera con la hora y qué te tumbó", function()
  Ra.Olvidar()
  avisos = 0
  caer()
  local l = Ra.Caidas()
  if not REVISA(#l == 1, "no se anotó la caída: " .. #l) then return end
  REVISA(l[1][1] == 0 and l[1][2] == 1000 and l[1][3] == 2000, "la caída no quedó en tu lugar")
  local p = capa()[1]
  if not REVISA(p, "la capa mundo.caidas no tiene la calavera") then return end
  local tip = p.alfaTipTexto or (type(p.tooltip) == "string" and p.tooltip) or ""
  print("PRUEBA: " .. (tip:gsub("\n", " | ")))
  REVISA(p.icon == "map:kill" and p.color and p.color[4] < 1, "la calavera no es tenue")
  REVISA(tip:find("Caíste aquí a las", 1, true), "el globo no dice la hora")
  REVISA(tip:find("Te tumbó: Arañazo, de Garra Vieja", 1, true), "el globo no dice qué te tumbó")
  REVISA(avisos == 0, "anotar la caída sacó un aviso")
end)

PASO("43: sin dato (secreto), en una instancia o en grifo, no se anota", function()
  secreto = true
  caer()
  secreto = false
  REVISA(#Ra.Caidas() == 1, "se anotó una caída con la posición secreta")
  adentro = true
  caer()
  adentro = false
  REVISA(#Ra.Caidas() == 1, "se anotó una caída dentro de una instancia")
  -- lo que te tumbó en la mazmorra no se le pega a la calavera de afuera
  REVISA(not Ra.CaidaQue("Otro golpe") and Ra.Tumbo(Ra.Caidas()[1]) == "Arañazo, de Garra Vieja", "qué te tumbó se pegó dos veces")
end)

PASO("43: tope de 50 y pesa poco", function()
  for i = 1, 60 do
    x = 1000 + i * 30
    Ra.AnotarCaida()
    Ra.CaidaQue("Arañazo, de Garra Vieja")
  end
  local l = Ra.Caidas()
  REVISA(#l == Ra.TOPE_CAIDAS, "el tope no se respetó: " .. #l)
  REVISA(l[#l][2] == 1000 + 60 * 30, "se fue la más nueva en vez de la más vieja")
  REVISA(#capa() == #l, "la capa no tiene una calavera por caída")
  -- 24 caídas (las del 13/12) en lo guardado: menos de 1 KB
  local bytes = 0
  for i = 1, 24 do
    local p = l[i]
    bytes = bytes + #string.format("{%d,%d,%d,%d,%d},", p[1], p[2], p[3], p[4] or 0, p[5] or 0)
  end
  for _, q in ipairs(N.DatosPersonaje("mundo").rastro.tumbo or {}) do bytes = bytes + #string.format("%q,", q) end
  REVISA(Ra.Tumbo(l[#l]) == "Arañazo, de Garra Vieja", "la última no sabe qué te tumbó")
  print("PRUEBA: 24 caídas pesan ~" .. bytes .. " bytes")
  REVISA(bytes < 1024, "24 caídas pesan más de 1 KB: " .. bytes)
end)

PASO("43: apagada, la capa no sale; prendida, vuelve", function()
  N.PonerAjuste("mundo.caidas", false)
  RUN_TIMERS(1)
  REVISA(#capa() == 0, "apagada, la capa sigue en el mapa")
  N.PonerAjuste("mundo.caidas", true)
  RUN_TIMERS(1)
  REVISA(#capa() == Ra.TOPE_CAIDAS, "al prenderla no volvieron las calaveras")
end)

PASO("43: se borra con el rastro del día", function()
  local d = N.DatosPersonaje("mundo")
  d.rastro.dia = "2001-01-01"
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  REVISA(#Ra.Caidas() == 0, "entraste otro día y siguieron las caídas de ayer")
  REVISA(#capa() == 0, "entraste otro día y el mapa sigue con las calaveras de ayer")
end)

PASO("43: en el mapa de Alfa, una calavera donde caíste", function()
  if AlfaMundo.ModoLimpio and AlfaMundo.ModoLimpio() then AlfaMundo.PonerModoLimpio(false) end
  local V, Mc, Geo = Mu.Ventana, Mu.Marcas, Mu.Geo
  N.Datos("mundo").atajosVistos = true
  V.Abrir()
  RUN_TIMERS(5)
  local W = rawget(_G, "AlfaMundoMapa")
  if W then for _ = 1, 3 do FIRE(W.Vista or W, "OnUpdate", 0.3) end end
  local cu, cv = V.Vista()
  if not REVISA(W and W:IsShown() and cu, "no se abrió el mapa de Alfa") then return end
  -- El banco no trae el marco de los continentes: el continente 99 cae junto al centro de la vista
  -- (en el juego lo pasa Geo.DeYardas, como el de tu cuerpo, comodidades.fantasma).
  local deYardas = Geo.DeYardas
  Geo.DeYardas = function(c, wx, wy) if c == 99 then return cu + 0.01, cv + 0.01 end return deYardas(c, wx, wy) end
  cc, x, y = 99, 100, 100
  Ra.Olvidar()
  caer()
  REVISA(#capa() == 1, "no se publicó la caída")
  for _ = 1, 6 do FIRE(W.Vista or W, "OnUpdate", 0.3) end
  for _ = 1, 20 do RATON_ADELANTAR(0.05, 0.05, true) end
  local _, _, z = V.Vista()
  local n = Mc.Dibujados and Mc.Dibujados("mundo.caidas") or 0
  print(string.format("PRUEBA: zoom %.1f; calaveras en el mapa de Alfa: %d", z or 0, n))
  REVISA(n == 1, "el mapa de Alfa no pinta la calavera: " .. n)
  if n == 1 then SNAP("179-mapa-caidas", W) end
  N.PonerAjuste("mundo.caidas", false)
  for _ = 1, 6 do FIRE(W.Vista or W, "OnUpdate", 0.3) end
  for _ = 1, 10 do RATON_ADELANTAR(0.05, 0.05, true) end
  REVISA((Mc.Dibujados("mundo.caidas")) == 0, "apagada, la calavera sigue en el mapa de Alfa")
  N.PonerAjuste("mundo.caidas", true)
  Geo.DeYardas = deYardas
  V.Cerrar()
end)

Co.Caida.Leer = leer
IsInInstance = isIn
K.Aviso = kAviso
PRUEBA_FIN("1.7.9 mapa: dónde caíste hoy")
