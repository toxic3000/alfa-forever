-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.4 (datos, mejoras 4, 5 y 6): /alfa rendimiento dice la memoria de Alfa POR PARTE y cuánta era basura.
--
-- Lo que pidió Toxic (19/12): «/alfa rendimiento debe decir la parte de Alfa por módulo, no solo el total», y al salir de una
-- sesión había 21,3 MB de basura sin recoger. Antes: las 6 partes que más pesaban, sin decir cuánto crecieron, y «Listo» sin
-- decir cuánta memoria se soltó. Ahora (4) cada parte que pesa algo (hasta 12) con lo que creció desde que entraste, (5) cuánta
-- era basura sin recoger y cuánto usa Alfa ya limpia, y (6) de cada paquete que Alfa cargó jugando, quién lo pidió.
PRUEBA_AREA("1.8.4 memoria")
debugstack = function(ini) return debug.traceback("", (tonumber(ini) or 1) + 1) end
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local N = AlfaNucleo
local format = string.format

local salida
local function capturar(fn)
  salida = {}
  local imprimir, linea = N.Imprimir, N.LineaChat
  N.Imprimir = function(t) salida[#salida + 1] = tostring(t) end
  N.LineaChat = function(t) salida[#salida + 1] = tostring(t) end
  local ok, e = pcall(fn)
  N.Imprimir, N.LineaChat = imprimir, linea
  if not ok then error(e, 0) end
  return table.concat(salida, "\n")
end

PASO("rendimiento: cada parte que pesa, con lo que creció desde que entraste", function()
  local Pf = NS_OF("Alfa_Bienvenida").Perfiles or NS_OF("Alfa_Bienvenida").Pf
  if not REVISA(type(N.Medidas) == "table" and type(N.Medidas.PorAddon) == "function", "no existe N.Medidas.PorAddon") then return end
  local _, entrada = N.Medidas.PorAddon()
  if not REVISA(type(entrada) == "table" and next(entrada) ~= nil, "Medidas no guardó la memoria de la entrada por parte") then return end
  -- (la entrada: todas pesaban lo mismo; ahora, el Núcleo creció y Rutas también)
  local peso = setmetatable({}, { __index = function() return 1000 end })
  peso.Alfa_Nucleo, peso.Alfa_Rutas, peso.Alfa_Lya = 16000, 5000, 1100
  local gc = collectgarbage
  local basura = 6144 -- (6 MB que solo se van al recoger)
  local antesGM, antesUp, antesCG = GetAddOnMemoryUsage, UpdateAddOnMemoryUsage, collectgarbage
  GetAddOnMemoryUsage = function(n) return peso[n] + (n == "Alfa_Nucleo" and basura or 0) end
  UpdateAddOnMemoryUsage = function() end
  collectgarbage = function(...) if (...) == "collect" then basura = 0 end return gc(...) end
  local texto = capturar(function() NS_OF("Alfa_Bienvenida").Perfiles.Rendimiento() end)
  GetAddOnMemoryUsage, UpdateAddOnMemoryUsage, collectgarbage = antesGM, antesUp, antesCG
  local partes = 0
  for l in texto:gmatch("[^\n]+") do if l:find("^%s+Alfa[%w_]*: [%d%.]+ MB") then partes = partes + 1 end end
  print("PRUEBA: partes listadas: " .. partes)
  print(texto)
  REVISA(partes >= 10, "listó " .. partes .. " partes de Alfa (se esperaban ≥ 10: todas las que pesan ~1 MB, hasta 12)")
  REVISA(texto:find("Alfa_Nucleo: [%d%.]+ MB %(%+[%d%.]+ MB"), "el Núcleo no dice cuánto creció desde que entraste")
  REVISA(texto:find("Alfa_Rutas: [%d%.]+ MB %(%+3%.9 MB"), "Rutas (de 1 MB a 5 MB) no dice «+3.9 MB desde que entraste»")
  REVISA(not texto:find("Alfa_Lya: [%d%.]+ MB %("), "Lya apenas cambió y salió con su diferencia")
end)

PASO("rendimiento: dice cuánta era basura sin recoger", function()
  local peso = setmetatable({}, { __index = function() return 800 end })
  local basura = 21 * 1024 + 300 -- (como los 21,3 MB de su sesión)
  local gc = collectgarbage
  local antesGM, antesUp, antesCG = GetAddOnMemoryUsage, UpdateAddOnMemoryUsage, collectgarbage
  GetAddOnMemoryUsage = function(n) return peso[n] + (n == "Alfa_Nucleo" and basura or 0) end
  UpdateAddOnMemoryUsage = function() end
  collectgarbage = function(...) if (...) == "collect" then basura = 0 end return gc(...) end
  local texto = capturar(function() NS_OF("Alfa_Bienvenida").Perfiles.Rendimiento() end)
  GetAddOnMemoryUsage, UpdateAddOnMemoryUsage, collectgarbage = antesGM, antesUp, antesCG
  REVISA(texto:find("soltó 21%.3 MB"), "no dijo que soltó 21,3 MB de basura: " .. (texto:match("Listo[^\n]*") or "sin «Listo»"))
  REVISA(texto:find("Ahora usa [%d%.]+ MB"), "no dijo cuánto usa Alfa ya limpia")
  -- (sin basura que valga: lo de siempre)
  basura = 0
  GetAddOnMemoryUsage = function(n) return peso[n] end
  UpdateAddOnMemoryUsage = function() end
  texto = capturar(function() NS_OF("Alfa_Bienvenida").Perfiles.Rendimiento() end)
  GetAddOnMemoryUsage, UpdateAddOnMemoryUsage = antesGM, antesUp
  REVISA(texto:find("Listo: Alfa soltó la memoria que ya no ocupaba%."), "sin basura, debía decir lo de siempre")
end)

PASO("un paquete que carga jugando dice quién lo pidió", function()
  local B = N.Base
  if not REVISA(type(B.medidas) == "table" and type(B.medidas.pidio) == "table", "no existe B.medidas.pidio") then return end
  local AD = rawget(_G, "AlfaDatos")
  B.medidas.pidio["Alfa_Datos_Botin"] = nil
  -- (quien lo pide de verdad: la Enciclopedia, «Botín de una zona»)
  pcall(AlfaEnciclopedia.BotinZona, 1429)
  for _ = 1, 200 do CUADRO_JUEGO(1 / 60) end
  local p = B.medidas.pidio["Alfa_Datos_Botin"]
  print("PRUEBA: Alfa_Datos_Botin lo pidió: " .. tostring(p))
  if AD.BotinListo and not AD.BotinListo() then pcall(AD.CargarBotin) end
  REVISA(type(p) == "string" and p:find("^Alfa[%w_]*/[%w_]+%.lua:%d+"), "no anotó quién pidió el paquete: " .. tostring(p))
  REVISA(type(p) ~= "string" or not p:find("^Alfa/Base/Ciclo"), "dice que lo pidió la carga misma: " .. tostring(p))
  -- (y se guarda al salir, sin «Alfa_»)
  local Me = N.Medidas
  Me.Salir()
  local l = Me.Entradas()
  local e = l[#l]
  local q = e and e.cargasQuien
  REVISA(type(q) == "table" and next(q) ~= nil, "la sesión guardada no dice quién pidió los paquetes (cargasQuien)")
  for k, v in pairs(type(q) == "table" and q or {}) do
    REVISA(not tostring(k):find("^Alfa_") and not tostring(v):find("^Alfa_"), "cargasQuien lleva «Alfa_»: " .. tostring(k) .. " = " .. tostring(v))
  end
  local texto = table.concat(Me.Texto(3) or {}, "\n")
  REVISA(texto:find("lo pidió") or not (e and e.cargas), "el resumen de la sesión no dice quién pidió los paquetes: " .. texto:sub(1, 200))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
