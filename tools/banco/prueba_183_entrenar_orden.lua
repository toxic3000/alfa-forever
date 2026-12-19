-- Prueba de la 1.8.3 (mejora 43): entrenar al subir, lo primero.
--
-- Al subir, Alfa decía cuántas cosas nuevas hay en el instructor, pero no qué conviene aprender primero cuando el oro no
-- alcanza para todo. Ahora, si no alcanza, dice el orden: lo que ya tienes en tus barras primero (el nuevo rango mejora lo que
-- ya usas), luego lo más reciente y lo más barato; y lo que alcanza con tu oro va delante de lo que no.
--   O1 con oro de sobra no sale ningún orden (nada que decir)
--   O2 sin alcanzar: lo de tus barras primero, y lo que cabe en tu oro
--   O3 al subir de nivel, el anuncio lo dice (en vez de «N cosas nuevas») y la cuenta del KPI sube
-- Con el código de antes no existe Nv.Orden: falla.
PRUEBA_AREA("1.8.3 orden de entrenar")
BANCO_MOMENTOS = true
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Mi = NS_OF("Alfa_Inicio")
local Nv = Mi.Nivel

if not REVISA(Nv and type(Nv.Orden) == "function", "no existe Nv.Orden") then return PRUEBA_FIN() end

local nivel = 22
UnitLevel = function(u) if u == nil or u == "player" then return nivel end return 1 end
local SERVICIOS = {
  { "Bola de Fuego", "Rango 4", "available", 20, 8000 },
  { "Proyectil Arcano", "Rango 2", "available", 16, 3000 },
  { "Armadura de hielo", "Rango 1", "available", 20, 6000 },
  { "Nova de Escarcha", "Rango 2", "available", 22, 9000 },
  { "Polimorfia", "Rango 1", "available", 8, 100 },
}
GetNumTrainerServices = function() return #SERVICIOS end
GetTrainerServiceInfo = function(i) local s = SERVICIOS[i] return s[1], s[2], s[3] end
GetTrainerServiceLevelReq = function(i) return SERVICIOS[i][4] end
GetTrainerServiceCost = function(i) return SERVICIOS[i][5] end
IsTradeskillTrainer = function() return false end
FIRE_EVENT("TRAINER_SHOW") RUN_TIMERS(2) FIRE_EVENT("TRAINER_CLOSED")
local oro = 100000
GetMoney = function() return oro end

-- tus barras: Proyectil Arcano en la casilla 3 (y nada más)
local ID = { [101] = "Proyectil Arcano" }
GetActionInfo = function(c) if c == 3 then return "spell", 101 end return nil end
C_Spell.GetSpellName = function(id) return ID[id] end

PASO("O1: con oro de sobra no hay orden que decir", function()
  local o, por = Nv.Orden(22, 100000)
  REVISA(o == nil and por == "alcanza", "con 10 de oro para 2.6 de oro de hechizos dice orden (" .. tostring(por) .. ")")
end)

PASO("O2: sin alcanzar, lo de tus barras primero y lo que cabe en tu oro", function()
  local o = Nv.Orden(22, 7000)
  if not REVISA(o, "con 70 de plata para 26 de oro... no da orden") then return end
  local nombres = {}
  for _, x in ipairs(o.primeros) do nombres[#nombres + 1] = x.n end
  print("  primeros: " .. table.concat(nombres, ", ") .. " (de " .. o.oro .. " cobre)")
  REVISA(o.primeros[1] and o.primeros[1].n == "Proyectil Arcano", "lo de tus barras no va primero: " .. tostring(o.primeros[1] and o.primeros[1].n))
  local gasto = 0
  for _, x in ipairs(o.primeros) do gasto = gasto + x.c end
  REVISA(gasto <= o.oro, "los primeros cuestan " .. gasto .. " y tienes " .. o.oro)
  local t = Nv.TextoOrden(o)
  REVISA(t and t:find("Aprende primero", 1, true) and #t <= 200, "el texto: " .. tostring(t))
  -- lo más caro que no cabe queda para después
  local despues = false
  for _, x in ipairs(o.despues) do if x.n == "Nova de Escarcha" then despues = true end end
  REVISA(despues, "«Nova de Escarcha» (90 de plata) debía quedar para después")
  -- sin nada de oro: ninguno alcanza
  local cero = Nv.Orden(22, 0)
  REVISA(cero and #cero.primeros == 0 and Nv.TextoOrden(cero):find("Aún no te alcanza", 1, true), "sin oro no lo dice")
end)

PASO("O3: al subir, el anuncio lo dice y la cuenta sube", function()
  oro = 7000
  local textos = {}
  local K = N.Kit
  local kAnuncio, kAviso = K.Anuncio, K.Aviso
  K.Anuncio = function(o, ...) if type(o) == "table" then textos[#textos + 1] = tostring(o.texto) end return kAnuncio(o, ...) end
  K.Aviso = function(o, ...) if type(o) == "table" then textos[#textos + 1] = tostring(o.texto) end return kAviso(o, ...) end
  local antes = tonumber(N.DatosPersonaje("inicio").ordenSubidas) or 0
  nivel = 23
  FIRE_EVENT("PLAYER_LEVEL_UP", 23)
  RUN_TIMERS(4)
  TIEMPO(20)
  local despues = tonumber(N.DatosPersonaje("inicio").ordenSubidas) or 0
  print("MEDIDA ORDEN_SUBIDAS " .. antes .. " -> " .. despues)
  REVISA(despues == antes + 1, "al subir sin alcanzar no contó el orden (" .. antes .. " -> " .. despues .. ")")
  local visto = false
  for _, t in ipairs(textos) do if t:find("Aprende primero", 1, true) then visto = true print("  anuncio: " .. t:gsub("\n", " | ")) end end
  K.Anuncio, K.Aviso = kAnuncio, kAviso
  REVISA(visto, "el anuncio de nivel no dijo qué aprender primero")
end)

PRUEBA_FIN("1.8.3 orden de entrenar")
