-- Prueba de la 1.5.0 (U73): el primer día de quien empieza, con un tope de
-- avisos en sus primeros 10 minutos.
--   Una cuenta nueva y un personaje de nivel 1 juega 10 minutos: toma
--   misiones, saquea, sube dos niveles, cambia de zona y se le llenan las
--   bolsas. Se cuenta todo lo que le sale encima: avisos de Alfa, lo que dice
--   Lya sola y los anuncios grandes. Quien empieza no debe ahogarse: como mucho
--   TOPE cosas en 10 minutos, y Lya, de fábrica en «Lo importante», nunca
--   platica sola en ellos (U7).
PRUEBA_AREA("1.5.0 primer día")
local TOPE = 12           -- todo lo que sale encima en 10 minutos
local TOPE_LYA_SOLA = 0   -- lo que Lya dice sola (sin que se lo pidas y sin ser importante)
BANCO_MOMENTOS = true -- los momentos de verdad: lo que espera al juego espera
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local ML = NS_OF("Alfa_Lya")
local Ce = ML and ML.Cerebro

local cuenta = { avisos = 0, lya = 0, lyaSola = 0, anuncios = 0 }
local vistos = {}

-- Contar lo que de verdad sale (lo que el juego le pondría encima al jugador).
local aviso0, anuncio0 = K.Aviso, K.Anuncio
K.Aviso = function(o, ...)
  local r = aviso0(o, ...)
  if r and not (type(o) == "table" and o.pedido) then
    cuenta.avisos = cuenta.avisos + 1
    vistos[#vistos + 1] = "aviso: " .. tostring(type(o) == "table" and (o.titulo or o.id) or o)
  end
  return r
end
if anuncio0 then
  K.Anuncio = function(o, ...)
    local r = anuncio0(o, ...)
    if r then
      cuenta.anuncios = cuenta.anuncios + 1
      vistos[#vistos + 1] = "anuncio: " .. tostring(type(o) == "table" and (o.titulo or o.estilo) or o)
    end
    return r
  end
end
local decir0 = Ce and Ce.Decir
if decir0 then
  Ce.Decir = function(c, ...)
    local ok, por = decir0(c, ...)
    if ok == true and not (type(c) == "table" and c.pedido) then
      cuenta.lya = cuenta.lya + 1
      if not c.importante then cuenta.lyaSola = cuenta.lyaSola + 1 end
      vistos[#vistos + 1] = "Lya: " .. tostring(type(c) == "table" and (c.id or c.texto) or c):sub(1, 60)
    end
    return ok, por
  end
end

local nivel = 1
UnitLevel = function(u) if u == "player" then return nivel end return 1 end

PASO("10 minutos de juego de alguien que empieza", function()
  local q = 900
  for minuto = 1, 10 do
    -- Cada minuto, algo: una misión, un botín, el registro que cambia.
    q = q + 1
    FIRE_EVENT("QUEST_ACCEPTED", q)
    FIRE_EVENT("QUEST_LOG_UPDATE")
    FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: [Piel de jabalí].")
    FIRE_EVENT("BAG_UPDATE_DELAYED")
    if minuto == 3 or minuto == 8 then
      nivel = nivel + 1
      FIRE_EVENT("PLAYER_LEVEL_UP", nivel, 15, 0, 1, 0, 1, 1, 0, 0)
    end
    if minuto == 5 then
      FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
      FIRE_EVENT("ZONE_CHANGED")
    end
    if minuto % 4 == 0 then FIRE_EVENT("QUEST_TURNED_IN", q - 2, 100, 0) end
    for _ = 1, 6 do TIEMPO(10) end
  end
  print(("PRIMER DÍA: %d avisos, %d de Lya (%d sola), %d anuncios"):format(cuenta.avisos, cuenta.lya, cuenta.lyaSola, cuenta.anuncios))
  for _, v in ipairs(vistos) do print("   " .. v) end
  local total = cuenta.avisos + cuenta.lya + cuenta.anuncios
  REVISA(total <= TOPE, ("en 10 minutos le salieron %d cosas encima (tope %d)"):format(total, TOPE))
  REVISA(cuenta.lyaSola <= TOPE_LYA_SOLA, ("Lya platicó sola %d veces en los primeros 10 minutos"):format(cuenta.lyaSola))
end)

K.Aviso, K.Anuncio = aviso0, anuncio0
if decir0 then Ce.Decir = decir0 end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
BANCO_MOMENTOS = nil
PRUEBA_FIN()
