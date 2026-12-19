-- banco: BANCO_FIEL=1
-- Prueba 1.8.1 (navegación, punto 15): el tiempo de la flecha en hallar su camino, por partes.
-- En el juego de Toxic (1.8.0) la flecha anotó «7,0 s el peor» al hallar un camino, pero esa cuenta va de pedirlo a
-- tenerlo y junta lo que espera (el paquete del mapa a pie de otro continente, el rato tras una pantalla de carga, la
-- pelea) con lo que de veras busca (Seguir.lua → Atorado.lua, At.Hallado). Ahora se mide en tres partes:
--   A. bajas del barco en Theramore (otro continente: su mapa a pie aún no está): casi todo es «esperando el mapa a pie»;
--   B. pides otro destino en plena pelea: la espera cuenta como «en pelea»;
-- y las partes suman el total, se guardan con la sesión (Medidas.lua, M.FLECHA) y /alfa rendimiento dice el peor.
-- Falla con la 1.8.0 (tools/falla_antes.py prueba_181_flecha_tiempo.lua).
PRUEBA_AREA("1.8.1 flecha tiempo")
local format = string.format
JUGADOR_TOXIC()
local N = AlfaNucleo
local V = N.Viaje
local Me = N.Medidas

local MENETHIL_MUELLE = { c = 0, wx = -3898.3, wy = -597.7 }
local THERAMORE_MUELLE = { c = 1, wx = -4007, wy = -4730.3 }
local DIRGE = { c = 1, wx = -7168.27, wy = -3850.27, nombre = "Dirge Hojágil", pnj = 8125 }
local cam = CAMINANTE({ c = MENETHIL_MUELLE.c, wx = MENETHIL_MUELLE.wx, wy = MENETHIL_MUELLE.wy, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })

local function med() return type(V.MedidasFlecha) == "function" and V.MedidasFlecha() or {} end
local function copia() local t = {} for k, v in pairs(med()) do t[k] = v end return t end
local function n(x) return tonumber(x) or 0 end
local function hasta(seg, fn) for _ = 1, seg * 4 do if fn() then return true end cam:Andar(0.25, "quieto") end return fn() end

-- (1.8.2, mejora 32: desde ahí el mapa a pie de Kalimdor se carga antes, en el muelle, y tras el barco ya no se espera;
-- eso lo mide prueba_182_mapa_antes. Aquí se apaga lo de antes, Se.Prever, para medir lo que sigue pasando cuando no hubo
-- rato de cargarlo antes: que la espera se cuente como espera.)
local Se = AlfaNucleo.Viaje._p.Senderos
PASO("A. del barco a otro continente: esperando el mapa a pie", function()
  local m0, m
  CON(Se, { Prever = function() end }, function()
    cam:Destino(DIRGE)
    cam:Andar(5, "quieto")
    m0 = copia()
    PANTALLA_DE_CARGA(THERAMORE_MUELLE.c, THERAMORE_MUELLE.wx, THERAMORE_MUELLE.wy)
    local hallo = hasta(30, function() return n(med().hallados) > n(m0.hallados) end)
    REVISA(hallo, "la flecha no halló el camino tras el barco en 30 s")
    m = med()
  end)
  local total = n(m.tiempoSuma) - n(m0.tiempoSuma)
  local datos, pelea, busca = n(m.datosSuma) - n(m0.datosSuma), n(m.peleaSuma) - n(m0.peleaSuma), n(m.buscaSuma) - n(m0.buscaSuma)
  print(format("MEDIDA TRAS_BARCO total=%.2f datos=%.2f pelea=%.2f busca=%.2f peor=%.2f (datos %.2f, pelea %.2f, busca %.2f)", total,
    datos, pelea, busca, n(m.tiempoMax), n(m.peorDatos), n(m.peorPelea), n(m.peorBusca)))
  REVISA(m.datosSuma ~= nil and m.buscaSuma ~= nil and m.peleaSuma ~= nil, "las medidas de la flecha no traen el tiempo por partes")
  REVISA(total > 0 and math.abs(datos + pelea + busca - total) < 0.15,
    format("las partes (%.2f + %.2f + %.2f) no suman el total (%.2f)", datos, pelea, busca, total))
  REVISA(datos > 0, "tras el barco la flecha esperó el mapa a pie de Kalimdor y no se contó como espera")
  REVISA(pelea == 0, format("sin pelea se contaron %.2f s en pelea", pelea))
end)

PASO("B. otro destino en plena pelea: la espera cuenta como pelea", function()
  local m0 = copia()
  local META = { c = 1, wx = THERAMORE_MUELLE.wx - 600, wy = THERAMORE_MUELLE.wy + 900, nombre = "Junto a Theramore" }
  CON(_G, { InCombatLockdown = function() return true end, UnitAffectingCombat = function() return true end }, function()
    cam:Destino(META)
    cam:Andar(3, "quieto")
  end)
  local hallo = hasta(30, function() return n(med().hallados) > n(m0.hallados) end)
  REVISA(hallo, "la flecha no halló el camino tras la pelea en 30 s")
  local m = med()
  local total = n(m.tiempoSuma) - n(m0.tiempoSuma)
  local datos, pelea, busca = n(m.datosSuma) - n(m0.datosSuma), n(m.peleaSuma) - n(m0.peleaSuma), n(m.buscaSuma) - n(m0.buscaSuma)
  print(format("MEDIDA EN_PELEA total=%.2f datos=%.2f pelea=%.2f busca=%.2f", total, datos, pelea, busca))
  REVISA(pelea > 0, "lo que la flecha esperó en pelea no se contó como pelea")
  REVISA(total > 0 and math.abs(datos + pelea + busca - total) < 0.15,
    format("las partes (%.2f + %.2f + %.2f) no suman el total (%.2f)", datos, pelea, busca, total))
end)

PASO("C. se guarda con la sesión y /alfa rendimiento lo dice", function()
  REVISA(Me and Me.Salir and Me.Texto and Me.FLECHA, "falta N.Medidas")
  if not (Me and Me.Salir and Me.Texto and Me.FLECHA) then return end
  local guarda = {}
  for _, k in ipairs(Me.FLECHA) do guarda[k] = true end
  for _, k in ipairs({ "datosSuma", "peleaSuma", "buscaSuma", "buscaMax", "peorDatos", "peorPelea", "peorBusca" }) do
    REVISA(guarda[k], "la sesión no guarda " .. k .. " de la flecha (Medidas.lua, M.FLECHA)")
  end
  Me.Salir()
  local texto = table.concat(Me.Texto(1), "\n")
  local linea = texto:match("[^\n]*la flecha halló[^\n]*")
  print("MEDIDA rendimiento: " .. tostring(linea))
  REVISA(linea and linea:find("esperando el mapa a pie", 1, true) and linea:find("buscando", 1, true),
    "/alfa rendimiento no dice en qué se fue el tiempo de la flecha")
end)

PRUEBA_FIN("1.8.1 flecha tiempo")
