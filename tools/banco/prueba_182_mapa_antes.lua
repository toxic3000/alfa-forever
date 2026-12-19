-- banco: BANCO_FIEL=1
-- Prueba 1.8.2 (navegación, mejora 32): el mapa a pie, listo antes.
-- En el juego de Toxic (1.8.1) la flecha esperó el mapa a pie 1,6 s el peor camino (2,7 s sumando todos): lo cargaba al
-- pedir el camino. En el banco, tras el barco a Theramore esperaba 1,60 s (prueba_181_flecha_tiempo, A). Ahora quien
-- sabe el plan (Seguir.lua, preverMapa) le dice a Senderos.lua (Se.Prever) qué pedirá la flecha, y se carga en el fondo:
--   a. en el muelle de Menethil, con el barco por delante, se carga lo de Kalimdor que pedirá la flecha (solo esas
--      franjas y su grafo de puertas, no el continente) y tras el barco ya no espera el mapa a pie (0,5 s o menos);
--   b. nunca en pelea: un destino puesto en plena pelea carga lo suyo al acabar la pelea, no antes.
-- La memoria: lo cargado antes es lo mismo que la flecha cargaría después (se dice con números: MEDIDA PREVIA).
-- Falla con la 1.8.1 (tools/falla_antes.py prueba_182_mapa_antes.lua).
PRUEBA_AREA("1.8.2 mapa antes")
local format = string.format
JUGADOR_TOXIC()
local N = AlfaNucleo
local V = N.Viaje
local VP = V._p
local Se = VP.Senderos

local MENETHIL_MUELLE = { c = 0, wx = -3898.3, wy = -597.7 }
local THERAMORE_MUELLE = { c = 1, wx = -4007, wy = -4730.3 }
local DIRGE = { c = 1, wx = -7168.27, wy = -3850.27, nombre = "Dirge Hojágil", pnj = 8125 }
local AUBERDINE = { mapa = 1439, x = 37.4, y = 44.1, nombre = "Auberdine" }
local cam = CAMINANTE({ c = MENETHIL_MUELLE.c, wx = MENETHIL_MUELLE.wx, wy = MENETHIL_MUELLE.wy, fps = 30, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })

local function med() return type(V.MedidasFlecha) == "function" and V.MedidasFlecha() or {} end
local function copia() local t = {} for k, v in pairs(med()) do t[k] = v end return t end
local function n(x) return tonumber(x) or 0 end
local function hasta(seg, fn) for _ = 1, seg * 4 do if fn() then return true end cam:Andar(0.25, "quieto") end return fn() end
-- Las franjas de Kalimdor (mapa 1) ya cargadas -> cuántas, de cuántas
local function kalimdor()
  local ps = Se.Partes and Se.Partes(1)
  local k = 0
  for i = 1, ps and #ps or 0 do if Se.FranjaLista(1, i) then k = k + 1 end end
  return k, ps and #ps or 0
end
local function puertas() return VP.Puertas and VP.Puertas.Cargado(1) or false end
local function memoria() collectgarbage("collect") return collectgarbage("count") / 1024 end

PASO("a. en el muelle, lo de Kalimdor se carga antes; tras el barco la flecha no espera el mapa a pie", function()
  local k0, de = kalimdor()
  REVISA(de > 1 and k0 == 0, format("Kalimdor ya tenía %d de %d franjas antes del destino: la prueba no mide nada", k0, de))
  local mem0 = memoria()
  cam:Destino(DIRGE)
  cam:Andar(5, "quieto")
  local k1 = kalimdor()
  local mem1 = memoria()
  print(format("MEDIDA PREVIA en el muelle de Menethil: %d de %d franjas de Kalimdor%s; memoria %+.1f MB (%.1f MB)", k1, de,
    puertas() and " y su grafo de puertas" or "", mem1 - mem0, mem1))
  REVISA(k1 > 0 and puertas(), "con el barco por delante, el mapa a pie de Kalimdor no se cargó antes de subir")
  REVISA(k1 <= 2, format("se cargaron %d franjas de Kalimdor: más de lo que pide la flecha (la salida y la llegada)", k1))
  local m0 = copia()
  PANTALLA_DE_CARGA(THERAMORE_MUELLE.c, THERAMORE_MUELLE.wx, THERAMORE_MUELLE.wy)
  local hallo = hasta(30, function() return n(med().hallados) > n(m0.hallados) end)
  REVISA(hallo, "la flecha no halló el camino tras el barco en 30 s")
  local m = med()
  local total = n(m.tiempoSuma) - n(m0.tiempoSuma)
  local datos, pelea, busca = n(m.datosSuma) - n(m0.datosSuma), n(m.peleaSuma) - n(m0.peleaSuma), n(m.buscaSuma) - n(m0.buscaSuma)
  print(format("MEDIDA TRAS_BARCO total=%.2f datos=%.2f pelea=%.2f busca=%.2f; franjas de Kalimdor %d de %d; memoria %.1f MB",
    total, datos, pelea, busca, kalimdor(), de, memoria()))
  REVISA(datos <= 0.5, format("tras el barco la flecha esperó %.2f s el mapa a pie (de 0,5 s o menos)", datos))
  REVISA(total <= 4, format("tras el barco la flecha tardó %.2f s en hallar el camino (de 4 s o menos)", total))
end)

PASO("b. nunca en pelea: lo del destino puesto peleando se carga al acabar", function()
  OLVIDAR_CAMINOS()
  AUBERDINE.c, AUBERDINE.wx, AUBERDINE.wy = A_MUNDO(AUBERDINE.mapa, AUBERDINE.x, AUBERDINE.y)
  local f = AUBERDINE.wx and Se.FranjaDe(1, AUBERDINE.wx)
  REVISA(f and not Se.FranjaLista(1, f), "la franja de Auberdine ya estaba: la prueba no mide nada")
  if not f then return end
  local enPelea
  CON(_G, { InCombatLockdown = function() return true end, UnitAffectingCombat = function(u) return u == "player" end }, function()
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    cam:Destino(AUBERDINE)
    cam:Andar(6, "quieto")
    enPelea = Se.FranjaLista(1, f)
  end)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(not enPelea, "se cargó el mapa a pie en plena pelea")
  local t0 = NOW
  local listo = hasta(10, function() return Se.FranjaLista(1, f) end)
  print(format("MEDIDA EN_PELEA la franja de Auberdine: en pelea %s; al acabar, %s",
    enPelea and "cargada" or "sin cargar", listo and format("cargada a los %.1f s", NOW - t0) or "sin cargar en 10 s"))
  REVISA(listo, "al acabar la pelea la franja del destino no se cargó en 10 s")
end)

PRUEBA_FIN()
