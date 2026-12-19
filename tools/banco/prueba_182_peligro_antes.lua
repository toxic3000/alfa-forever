-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2 (mejora 14): «Zona peligrosa», antes y con salida.
--
-- Es el aviso que más le tocó a Toxic (2 de cada 5), pero salía al entrar a la zona («Cuidado: aquí los enemigos son
-- nivel…»), ya adentro. Ahora Alfa mira lo que tienes por delante (el camino de la flecha o, sin flecha, hacia donde
-- vas) y avisa unos 300 yd antes de cruzar, con salida: «Una misión de tu nivel» (la más cercana de tu registro que no
-- está en esa zona) o, sin ella, «Llévame a una zona de tu nivel». Al entrar ya no lo repite. Se cuenta cuántos avisos
-- llegaron antes de entrar y cuántos ya adentro (el KPI).
-- Con el código de antes solo avisa al entrar: falla.
PRUEBA_AREA("1.8.2 peligro antes")
JUGADOR({ bando = "Alianza", raza = "Enano", clase = "WARRIOR", nivel = 14 })
-- Lago Lago (Loch Modan, 10-19), al sur de Los Humedales (20-30): la orilla está en x ≈ -4790.
FIEL_POSICION(0, -5378, -2973)
ENTRAR_FIEL({ asentado = true })
FIEL_POSICION(0, -5378, -2973)
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Ru = NS_OF("Alfa_Rutas")
local Pg = Ru.Peligro
local V = N.Viaje
local HUMEDALES, LAGO = 1437, 1432
-- El camino de la flecha, a mano (sin él: «hacia donde vas»).
local caminoFalso
local cf, cv = V.CaminoFlecha, V.CaminoVersion
V.CaminoFlecha = function() return caminoFalso end
V.CaminoVersion = function() return caminoFalso and caminoFalso.version or 0 end

local avisos = {}
local aviso = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return aviso(o) end
local function dePeligro()
  local out = {}
  for _, o in ipairs(avisos) do
    local t = (o.titulo or "") .. " " .. (o.texto or "")
    if t:find("nivel", 1, true) and (t:find("Humedales", 1, true) or t:find("Cuidado", 1, true)) then out[#out + 1] = o end
  end
  return out
end
local function zona() return C_Map.GetBestMapForUnit("player") end
local function andar(x, y)
  FIEL_POSICION(0, x, y)
  CUADROS_JUEGO(2.2, 10)
end
local function limpio()
  if V.Soltar then V.Soltar() end
  Pg.Reiniciar()
  if Pg.ReiniciarCamino then Pg.ReiniciarCamino() end
  -- (lo que el aviso anotó para el anuncio de la zona, también)
  if N.OlvidarSuceso and N.Zonas and N.Zonas.SucesoAdelante then N.OlvidarSuceso(N.Zonas.SucesoAdelante("Los Humedales")) end
  avisos = {}
end

PASO("sin flecha, caminando hacia Los Humedales: avisa antes de entrar", function()
  limpio()
  andar(-5200, -2973)
  andar(-5150, -2973)
  REVISA(#dePeligro() == 0, "avisó lejos de la orilla (a 360 yd)")
  andar(-5100, -2973)
  andar(-5050, -2973)
  REVISA(zona() == LAGO, "la escena ya está en Los Humedales")
  local a = dePeligro()[1]
  if not REVISA(a, "no avisó antes de cruzar a Los Humedales (nivel 20, y eres 14)") then return end
  print("   " .. tostring(a.titulo) .. ": " .. tostring(a.texto))
  REVISA(a.texto and a.texto:find("20", 1, true), "no dice el nivel de la zona: " .. tostring(a.texto))
  -- ya adentro: no se repite
  andar(-4700, -2973)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  CUADROS_JUEGO(5, 10) RUN_TIMERS(3)
  REVISA(zona() == HUMEDALES, "la escena no entró a Los Humedales")
  REVISA(#dePeligro() == 1, "al entrar lo dijo otra vez (" .. #dePeligro() .. " avisos)")
  -- (el anuncio grande de la zona, al entrar ya avisado, sale con su nombre y no en rojo: eso solo se ve en el
  -- juego, el banco no lo arma aquí)
end)

PASO("el KPI: avisos antes de entrar y ya adentro", function()
  local k = Ru.Personaje().peligroAvisos
  REVISA(type(k) == "table" and k.antes == 1 and (k.dentro or 0) == 0, "no se contó: " .. tostring(k and k.antes) .. " antes, " .. tostring(k and k.dentro) .. " adentro")
  -- una entrada sin aviso previo (de la piedra de hogar, por ejemplo) cuenta adentro
  limpio()
  FIEL_POSICION(0, -4600, -2973)
  CUADROS_JUEGO(0.5, 10)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  CUADROS_JUEGO(5, 10) RUN_TIMERS(3)
  k = Ru.Personaje().peligroAvisos
  REVISA(k and k.dentro == 1, "la entrada sin aviso previo no se contó adentro: " .. tostring(k and k.dentro))
end)

PASO("con flecha: mira el camino, aunque estés quieto", function()
  limpio()
  caminoFalso = { version = 77, c = 0, pts = { -5300, -2973, -5000, -2990, -4500, -2990 }, sigue = 2, fuente = "senderos", estado = "camino" }
  andar(-5300, -2973)
  andar(-5300, -2973)
  REVISA(#dePeligro() == 0, "avisó con la orilla a 500 yd")
  andar(-5080, -2985)
  andar(-5080, -2985)
  REVISA(#dePeligro() == 1, "no avisó con el camino de la flecha a 290 yd de la orilla")
  caminoFalso = nil
end)

PASO("la salida: la misión más cercana de tu nivel que no está en esa zona", function()
  limpio()
  local Ir = Ru.IrMision
  local cercanas, ir = Ir.Cercanas, Ir.Ir
  local Cl = N.Cliente
  local nivelDe, titulo = Cl.NivelMision, Cl.TituloMision
  Ir.Cercanas = function()
    return { { qid = 9001, p = { map = HUMEDALES, x = 40, y = 70 }, que = "objetivo", seg = 40 },
      { qid = 9002, p = { map = LAGO, x = 35, y = 40 }, que = "objetivo", seg = 90 },
      { qid = 9003, p = { map = LAGO, x = 36, y = 41 }, que = "objetivo", seg = 30 } }
  end
  Cl.NivelMision = function(q) if q == 9003 then return 22 end return 14 end
  Cl.TituloMision = function(q) return ({ [9001] = "Murlocs del pantano", [9002] = "Las ratas del túnel", [9003] = "Demasiado alta" })[q] end
  local llevado
  Ir.Ir = function(q) llevado = q return true end
  andar(-5100, -2973)
  andar(-5050, -2973)
  local a = dePeligro()[1]
  Ir.Cercanas, Cl.NivelMision, Cl.TituloMision = cercanas, nivelDe, titulo
  if not REVISA(a, "no avisó") then Ir.Ir = ir return end
  REVISA(a.texto:find("Las ratas del túnel", 1, true), "no ofrece la misión de tu nivel fuera de la zona: " .. tostring(a.texto))
  local b
  for _, x in ipairs(a.acciones or {}) do if x.texto == "Una misión de tu nivel" then b = x end end
  if REVISA(b, "no trae «Una misión de tu nivel»") then b.alClic() RUN_TIMERS(1) end
  REVISA(llevado == 9002, "no te llevó a la misión: " .. tostring(llevado))
  Ir.Ir = ir
  -- sin misiones: «Llévame a una zona de tu nivel»
  limpio()
  Ir.Cercanas = function() return {} end
  andar(-5100, -2973)
  andar(-5050, -2973)
  Ir.Cercanas = cercanas
  a = dePeligro()[1]
  local otra
  for _, x in ipairs(a and a.acciones or {}) do if x.texto == "Llévame a una zona de tu nivel" then otra = x end end
  REVISA(otra, "sin misiones no ofrece ir a una zona de tu nivel")
end)

PASO("lo de tu nivel, en combate, apagado o muerto: nada", function()
  limpio()
  local nivel = UnitLevel
  UnitLevel = function(u) if u == "player" then return 20 end return nivel(u) end
  andar(-5100, -2973)
  andar(-5050, -2973)
  UnitLevel = nivel
  REVISA(#dePeligro() == 0, "avisó de Los Humedales a un nivel 20")
  limpio()
  N.PonerAjuste("rutas.zonaPeligrosa", false)
  andar(-5100, -2973)
  andar(-5050, -2973)
  N.PonerAjuste("rutas.zonaPeligrosa", true)
  REVISA(#dePeligro() == 0, "avisó con el ajuste apagado")
  limpio()
  local fant = UnitIsGhost
  UnitIsGhost = function(u) return u == "player" end
  andar(-5100, -2973)
  andar(-5050, -2973)
  UnitIsGhost = fant
  REVISA(#dePeligro() == 0, "avisó corriendo a tu cuerpo")
end)

V.CaminoFlecha, V.CaminoVersion = cf, cv
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
