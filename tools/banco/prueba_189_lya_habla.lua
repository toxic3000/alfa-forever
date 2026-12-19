-- Prueba de la 1.8.9 (mejoras 3 y 4): Lya no habla de más.
--
--   3. Con gente en tu grupo habla la mitad de seguido (lo suelto); los consejos de la mazmorra y lo importante, igual.
--   4. «¿Te hablo mucho?»: lo útil de su página (el modo) en su globo. A los 8 globos sueltos que no respondes, ella lo
--      pregunta UNA vez por cuenta: «Solo lo importante» cambia su modo, «Así está bien» no vuelve a preguntar.
-- KPI: el hueco entre dos globos sueltos en grupo 1x -> 2x; la pregunta de su modo 0 -> 1 (y no más).
PRUEBA_AREA("1.8.9 Lya no habla de más")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Ly = NS_OF("Alfa_Lya")
local Ce, UI, Hb = Ly.Cerebro, Ly.UI, Ly.Hablo
N.Set("lya", "frecuencia", "muchos")
Ce.EmpezoSesion(-1e6) -- (un personaje con horas: sin calma de novato)

local enGrupo = false
IsInGroup = function() return enGrupo end
GetNumGroupMembers = function() return enGrupo and 3 or 0 end
local activa, visible = Ce.Activa, UI.Visible
Ce.Activa = function() return true end
UI.Visible = function() return true end
local contador = 0
local function suelto() contador = contador + 1 return Ce.Decir({ texto = "Un dato suelto número " .. contador .. ", distinto cada vez." }) end

PASO("3a. Sola, el intervalo es el de siempre; en grupo es el doble", function()
  REVISA(Ce.IntervaloDe ~= nil and Ce.EnGrupo ~= nil, "no existe Ce.IntervaloDe / Ce.EnGrupo")
  local base = Ce.Intervalo()
  REVISA(Ce.IntervaloDe({}) == base, "sola, el intervalo cambió")
  enGrupo = true
  REVISA(Ce.EnGrupo() == true, "no se dio cuenta de que estás en grupo")
  REVISA(Ce.IntervaloDe({}) == base * 2, "en grupo el intervalo no es el doble: " .. tostring(Ce.IntervaloDe({})) .. " contra " .. base)
  REVISA(Ce.IntervaloDe({ enMazmorra = true }) == base, "el consejo de la mazmorra también se espació")
  enGrupo = false
end)

PASO("3b. En grupo, a 1,5 intervalos todavía no dice otro dato; sola, sí", function()
  TIEMPO(2000) RUN_TIMERS(1)
  local r = suelto()
  REVISA(r == true, "no dijo el primero: " .. tostring(r))
  RUN_TIMERS(1)
  TIEMPO(Ce.Intervalo() * 1.5) RUN_TIMERS(1)
  enGrupo = true
  local r2, por = suelto()
  REVISA(r2 == false and por == "pronto", "en grupo a 1,5 intervalos dijo otro dato suelto: " .. tostring(r2) .. " " .. tostring(por))
  enGrupo = false
  local r3 = suelto()
  REVISA(r3 == true, "sola, a 1,5 intervalos no dijo el siguiente: " .. tostring(r3))
end)

PASO("3c. Lo importante y lo que pides salen igual en grupo", function()
  enGrupo = true
  TIEMPO(5) RUN_TIMERS(1)
  local r = Ce.Decir({ texto = "Algo importante de verdad.", importante = true })
  REVISA(r ~= false, "en grupo no dijo lo importante: " .. tostring(r))
  RUN_TIMERS(1) TIEMPO(40) RUN_TIMERS(1)
  local p = Ce.Decir({ texto = "Lo que le pediste con un clic.", pedido = true })
  REVISA(p == true, "en grupo no contestó lo que le pediste: " .. tostring(p))
  enGrupo = false
  RUN_TIMERS(1)
end)

PASO("4a. Ocho globos sueltos sin que hagas nada: pregunta una vez", function()
  TIEMPO(3000) RUN_TIMERS(1)
  REVISA(Hb ~= nil and Hb.Cuenta and Hb.Preguntar, "no existe Alfa_Lya/Hablo.lua")
  Hb.Actuo()
  local preguntas = {}
  local decir = Ce.Decir
  Ce.Decir = function(c)
    if type(c) == "table" and c.hablo == false and c.acciones then preguntas[#preguntas + 1] = c end
    return decir(c)
  end
  for i = 1, Hb.HABLO_VECES do
    TIEMPO(Ce.Intervalo() + 10) RUN_TIMERS(1)
    local r = suelto()
    REVISA(r == true, "el globo suelto " .. i .. " no salió: " .. tostring(r))
    RUN_TIMERS(1)
  end
  TIEMPO(30) RUN_TIMERS(2)
  Ce.Decir = decir
  REVISA(#preguntas == 1, "debía preguntar «¿Te hablo mucho?» una vez y preguntó " .. #preguntas)
  local c = preguntas[1]
  local solo, igual
  for _, a in ipairs(c and c.acciones or {}) do
    if a.texto == "Solo lo importante" then solo = a.fn elseif a.texto == "Así está bien" then igual = a.fn end
  end
  REVISA(solo and igual, "la pregunta no trae «Solo lo importante» y «Así está bien»")
  REVISA(N.Letras == nil or N.Letras(c.texto) <= 200, "el texto pasa de 200 letras")
  REVISA(Hb.Preguntado(), "no anotó que ya preguntó")
  _G.BANCO_SOLO, _G.BANCO_IGUAL = solo, igual
end)

PASO("4b. «Solo lo importante» cambia su modo (y se devuelve en su página)", function()
  _G.BANCO_SOLO()
  REVISA(Ce.Frecuencia() == "importantes", "no pasó a «Lo importante»: " .. tostring(Ce.Frecuencia()))
end)

PASO("4c. No vuelve a preguntar (ni con otros ocho globos, ni con «Así está bien»)", function()
  N.Set("lya", "frecuencia", "muchos")
  local n = 0
  local decir = Ce.Decir
  Ce.Decir = function(c) if type(c) == "table" and c.hablo == false and c.acciones then n = n + 1 end return decir(c) end
  Hb.Actuo()
  for _ = 1, Hb.HABLO_VECES + 2 do
    TIEMPO(Ce.Intervalo() + 10) RUN_TIMERS(1)
    suelto() RUN_TIMERS(1)
  end
  TIEMPO(30) RUN_TIMERS(2)
  Ce.Decir = decir
  REVISA(n == 0, "volvió a preguntar " .. n .. " veces")
end)

PASO("4d. Si haces algo con sus globos, la cuenta vuelve a cero", function()
  N.Datos("lya").preguntoMucho = nil
  Hb.Actuo()
  for _ = 1, 5 do Hb.Dijo({ texto = "x" }) end
  REVISA(Hb.Cuenta() == 5, "no contó los sueltos: " .. Hb.Cuenta())
  Ly.AlActuarGlobo({ texto = "x" })
  REVISA(Hb.Cuenta() == 0, "un clic en un botón suyo no puso la cuenta en cero: " .. Hb.Cuenta())
  Hb.Dijo({ texto = "y", importante = true }) Hb.Dijo({ texto = "z", pedido = true })
  REVISA(Hb.Cuenta() == 0, "contó lo importante o lo pedido")
end)

Ce.Activa, UI.Visible = activa, visible
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
