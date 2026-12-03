-- Prueba de la 1.4.8: tu sesión con el descanso aparte (C35) y el ritmo medido
-- cerca de tu nivel, con «≈» (C36).
--
-- Antes la XP de la sesión mezclaba lo que daba tu descanso, y «Para subir de
-- nivel» contaba el descanso dos veces (el ritmo ya lo traía). El ritmo era el
-- del motor o el promedio de toda la sesión: tras subir dos niveles de golpe
-- seguía midiendo lo de abajo.
PRUEBA_AREA("1.4.8 sesión")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local In = NS_OF("Alfa_Inicio")
local S, Sb = In.Sesion, In.Subir

-- El juego, a mano: el reloj, el nivel, la XP y el descanso.
local T = time()
local lv, xp, xpMax, desc = 21, 1000, 20000, 0
local orig = { time = time, UnitLevel = UnitLevel, UnitXP = UnitXP, UnitXPMax = UnitXPMax, GetXPExhaustion = GetXPExhaustion }
time = function(t) if t then return orig.time(t) end return T end
UnitLevel = function() return lv end
UnitXP = function() return xp end
UnitXPMax = function() return xpMax end
GetXPExhaustion = function() return desc end
-- Sin el contador del motor: lo que se prueba es lo de Alfa.
local X = type(A.QoL) == "table" and A.QoL.XP
local statsOrig = X and X.GetStats
if X then X.GetStats = function() return nil end end

local function ganar(n, bajaDescanso)
  xp = xp + n
  if bajaDescanso then desc = math.max(0, desc - bajaDescanso) end
  FIRE_EVENT("PLAYER_XP_UPDATE", "player")
end
-- 1.5.7 (P2): el ritmo lo mide N.Experiencia (la única cuenta de Alfa) con el reloj
-- del juego: el tiempo pasa para los dos relojes.
local function pasar(seg) T = T + seg NOW = NOW + seg S.AnotarMuestra() end
local function cerca(a, b, tol) return type(a) == "number" and math.abs(a - b) <= (tol or 0.1) * b end

PASO("la sesión empieza limpia", function()
  REVISA(S.Empezada(), "la sesión no empezó al entrar")
  -- Alfa lee el juego de nuevo (con los números de esta prueba) y se empieza de cero.
  FIRE_EVENT("PLAYER_XP_UPDATE", "player")
  local a = S.Actual()
  a.inicio, a.xp, a.bono, a.parado, a.pausa = T, 0, 0, 0, 0
  desc = 3000
  FIRE_EVENT("UPDATE_EXHAUSTION")
  S.OlvidarMedida()
  if N.Experiencia then N.Experiencia.Reiniciar() end
  S.AnotarMuestra()
end)

PASO("C35: lo que dio tu descanso queda aparte", function()
  -- Un enemigo con descanso: 200 XP, la mitad del descanso (el descanso baja 100).
  ganar(200, 100)
  REVISA(S.Actual().bono == 100, "el bono de descanso no se apartó: " .. tostring(S.Actual().bono))
  -- El juego baja el descanso un poco después de la XP (UPDATE_EXHAUSTION).
  ganar(200)
  desc = desc - 100
  FIRE_EVENT("UPDATE_EXHAUSTION")
  REVISA(S.Actual().bono == 200, "el descanso que bajó tarde no se contó: " .. tostring(S.Actual().bono))
  -- Una misión: no usa descanso.
  ganar(1000)
  REVISA(S.Actual().bono == 200, "una misión contó como descanso")
  -- En una posada el descanso sube: no es XP.
  desc = desc + 500
  FIRE_EVENT("UPDATE_EXHAUSTION")
  REVISA(S.Actual().bono == 200, "llenar el descanso en la posada contó como bono")
  local e = S.Estado()
  REVISA(e.xp == 1400 and e.descansoXP == 200, "Estado no da la XP y el descanso aparte: " .. tostring(e.xp) .. ", " .. tostring(e.descansoXP))
  local txt = S.Texto(e)
  REVISA(txt:find("200", 1, true) ~= nil and txt:find("1,400", 1, true) ~= nil, "el resumen no dice cuánto fue del descanso: " .. txt)
end)

PASO("C35: el bono no pasa de la mitad de lo ganado", function()
  local antes = S.Actual().bono
  ganar(100, 800) -- el descanso bajó de más (otra cosa): solo cuenta la mitad de lo ganado
  REVISA(S.Actual().bono - antes == 50, "el bono pasó de la mitad de lo ganado: " .. tostring(S.Actual().bono - antes))
end)

PASO("C36: el ritmo se mide cerca de tu nivel", function()
  -- Nivel 21: 1,000 XP cada 30 s durante 5 min (120,000 por hora).
  for _ = 1, 10 do pasar(30) ganar(1000) end
  -- Dos niveles de golpe (una cadena de misiones): ahora 23.
  lv, xp, xpMax = 23, 500, 400000
  ganar(0)
  FIRE_EVENT("PLAYER_LEVEL_UP", 23)
  -- Nivel 23: 100 XP cada 30 s durante 5 min (12,000 por hora).
  for _ = 1, 10 do pasar(30) ganar(100) end
  local e = S.Estado()
  REVISA(e.medido == true, "el ritmo no dice que es una medida")
  REVISA(cerca(e.ritmo, 12000, 0.15), "el ritmo mezcló lo de dos niveles abajo: " .. tostring(e.ritmo and math.floor(e.ritmo)))
end)

PASO("C36: ausente no baja el ritmo", function()
  local antes = S.Estado().ritmo
  -- (1.5.7: ausente de verdad, para el reloj del juego también)
  local afk = UnitIsAFK
  UnitIsAFK = function() return true end
  T = T + 600
  NOW = NOW + 600
  local a = S.Actual()
  a.parado = (a.parado or 0) + 600
  S.AnotarMuestra()
  UnitIsAFK = afk
  REVISA(cerca(S.Estado().ritmo, antes, 0.02), "10 minutos ausente cambiaron el ritmo")
end)

PASO("C36: con más de 15 minutos solo cuenta lo último", function()
  for _ = 1, 40 do pasar(30) ganar(300) end -- 20 min a 36,000 por hora
  REVISA(cerca(S.Estado().ritmo, 36000, 0.1), "el ritmo no es el de los últimos 15 minutos: " .. tostring(math.floor(S.Estado().ritmo or 0)))
end)

PASO("C35: «Para subir» cuenta con el ritmo sin el descanso", function()
  -- 20 min cazando con descanso: la mitad de cada enemigo fue del descanso.
  desc = 50000
  FIRE_EVENT("UPDATE_EXHAUSTION")
  for _ = 1, 40 do pasar(30) ganar(400, 200) end
  local e = S.Estado()
  REVISA(cerca(e.ritmo, 48000, 0.1), "el ritmo con descanso no es el que ves: " .. tostring(math.floor(e.ritmo or 0)))
  REVISA(cerca(e.ritmoBase, 24000, 0.1), "el ritmo sin el descanso no salió: " .. tostring(e.ritmoBase and math.floor(e.ritmoBase)))
  local d = Sb.Datos()
  -- Lo que falta, con el descanso que queda (cuenta doble), a 24,000 por hora.
  local falta = xpMax - xp
  local cazar = desc * 2 >= falta and falta / 2 or falta - desc
  REVISA(d and cerca(d.segundos, cazar / 24000 * 3600, 0.12), "el tiempo para subir contó el descanso dos veces: " .. tostring(d and d.segundos) .. " (debía ser " .. math.floor(cazar / 24000 * 3600) .. ")")
end)

PASO("C36: lo medido sale con «≈»", function()
  local t = Sb.Texto()
  REVISA(type(t) == "string" and t:find("\226\137\136", 1, true) ~= nil, "«Nivel N en …» no lleva «≈»: " .. tostring(t))
  REVISA(S.Aprox("5") == "\226\137\136 5", "S.Aprox no pone «≈»")
end)

PASO("el diario y el aviso de vuelta dicen cuánto fue del descanso", function()
  REVISA(S.Logros({ xp = 900, bono = 300 }):find("300", 1, true) ~= nil, "los logros no dicen cuánto fue del descanso")
  REVISA(S.Logros({ xp = 900 }):find("(", 1, true) == nil, "sin descanso los logros hablan de descanso")
  REVISA(S.Logros({ xp = 0, bono = 0, misiones = 1 }) ~= nil, "una sesión sin XP perdió sus logros")
end)

time, UnitLevel, UnitXP, UnitXPMax, GetXPExhaustion = orig.time, orig.UnitLevel, orig.UnitXP, orig.UnitXPMax, orig.GetXPExhaustion
if X then X.GetStats = statsOrig end

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
