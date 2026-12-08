-- Serie 1.5.0, escenario 1: una cuenta vieja (1.4.x, con lo que guardaba el motor) entra a la 1.5.0.
--
-- tools/serie150.py corre esta escena dos veces con la misma cuenta de verdad sin nombres
-- (tools/banco/cuentas/cuenta_migracion5.lua: misiones omitidas, raros vistos, tiempos de
-- vuelo, ajustes de cada página), como variables guardadas (BANCO_GUARDADAS):
--   fase 1: el jugador que actualiza: las migraciones 6 a 9 corren, nada de lo que eligió
--           cambia, sus omitidas y fijadas están en las guías de Alfa, sus raros y sus
--           vuelos medidos siguen (migración 7) y Lya habla como antes (migración 9);
--   fase 2: como tras un /reload: ninguna migración vuelve a correr y todo sigue igual.
-- En las dos: ningún error ni «Alfa se ha bloqueado».
-- Con HEAD (1.5.0, oleadas 1-2) no se corre solo: necesita la cuenta y las dos fases de tools/serie150.py.
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local S = SERIE
local FASE = os.getenv("BANCO_FASE") or "suelta"
S.Escenario(1, "cuenta vieja a la 1.5.0, fase " .. FASE)

-- Lo que la cuenta trae (antes de que Alfa la toque al entrar).
local VUELO_CLAVE, VUELO_SEG = "12>4", 95   -- un vuelo medido con la clave de verdad (los de la cuenta van sin nombres)
local FIJADA = 783                           -- una misión fijada (la cuenta no fijó ninguna)
local LYA_ELEGIDA = "pocos"                  -- quien ya había elegido cuánto habla Lya
local antes = {}
if FASE == "1" then
  REVISA(type(AlfaDB) == "table" and type(AlfaDB.settings) == "table", "la cuenta vieja no llegó (BANCO_GUARDADAS)")
  REVISA(type(AlfaCharDB) == "table" and type(AlfaCharDB.skippedQuests) == "table", "la cuenta no trae misiones omitidas del motor")
  -- (la prueba agrega lo que esta cuenta no tenía, como lo habría guardado el motor)
  AlfaCharDB.pinnedQuests = AlfaCharDB.pinnedQuests or {}
  AlfaCharDB.pinnedQuests[FIJADA] = true
  AlfaCharDB.flightTimes = AlfaCharDB.flightTimes or {}
  AlfaCharDB.flightTimes[VUELO_CLAVE] = VUELO_SEG
  AlfaDB.settings.lya = AlfaDB.settings.lya or {}
  AlfaDB.settings.lya.frecuencia = LYA_ELEGIDA
  for n = 6, 9 do
    REVISA(not (type(AlfaDB.alfaMigraciones) == "table" and AlfaDB.alfaMigraciones[n]), "la cuenta vieja ya traía la migración " .. n)
  end
end
antes.ajustes = S.Hojas(S.Copia(AlfaDB and AlfaDB.settings or {}))
antes.omitidas = {}
for q, si in pairs(type(AlfaCharDB) == "table" and AlfaCharDB.skippedQuests or {}) do if si then antes.omitidas[#antes.omitidas + 1] = tonumber(q) end end
antes.raros, antes.rarosTodos = 0, {}
local reinoCuenta, masRaros = nil, -1
for r, h in pairs(type(AlfaDB) == "table" and type(AlfaDB.rares) == "table" and AlfaDB.rares.history or {}) do
  local n = 0
  for k in pairs(h) do n = n + 1 antes.rarosTodos[r .. "/" .. k] = true end
  if n > masRaros then reinoCuenta, masRaros = r, n end
end
antes.raros = math.max(0, masRaros)
antes.esquema = type(AlfaDB) == "table" and tonumber(AlfaDB.alfaSchema) or 0
antes.migradas = type(AlfaDB) == "table" and S.Copia(AlfaDB.alfaMigraciones) or {}
-- El reino de la cuenta (sus raros van por reino: los de la cuenta, sin nombres)
if reinoCuenta then GetRealmName = function() return reinoCuenta end GetNormalizedRealmName = GetRealmName end

S.Escuchar()
local errAntes = #ERRORS
PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")

PASO("entra sin errores ni bloqueos", function()
  REVISA(#ERRORS == errAntes, (#ERRORS - errAntes) .. " errores al entrar con la cuenta vieja")
  REVISA(#S.bloqueos == 0, "«Alfa se ha bloqueado»: " .. table.concat(S.bloqueos, "; "))
  REVISA(S.Dicho("se ha bloqueado") == 0, "salió un aviso de bloqueo")
end)

PASO("las migraciones 6 a 9: hechas, una sola vez", function()
  local h = AlfaDB.alfaMigraciones or {}
  for n = 6, 9 do REVISA(h[n] == true, "la migración " .. n .. " no quedó hecha") end
  REVISA(N.Esquema() >= 9, "el esquema quedó en " .. tostring(N.Esquema()))
  REVISA(#N.MigracionesSaltadas() == 0, "se saltó una migración: " .. table.concat(N.MigracionesSaltadas(), ","))
  REVISA((N.CorrerMigraciones() or 0) == 0, "las migraciones volvieron a correr en la misma sesión")
  if FASE == "2" then
    for n = 6, 9 do REVISA(antes.migradas[n] == true, "en la fase 2 la migración " .. n .. " no venía hecha de la fase 1") end
    REVISA(N.Esquema() == antes.esquema, "tras /reload el esquema cambió: " .. antes.esquema .. " -> " .. N.Esquema())
  end
end)

-- 1.5.9 («menos es más», pedido de Toxic): la migración 14 deja a todos en «Tranquilo», una sola vez; lo que
-- tenían queda guardado y «Déjalo como estaba» lo regresa exacto (prueba_159_calma_mensajes).
local RUIDO = { ["nucleo.tope"] = true, ["anuncios.subzona"] = true, ["anuncios.zonaSoloNueva"] = true, ["manada.rezagados"] = true, ["lya.frecuencia"] = true }
PASO("cada ajuste que eligió el jugador sigue igual", function()
  local despues = S.Hojas(AlfaDB.settings or {})
  local cambiados = {}
  for ruta in pairs(RUIDO) do antes.ajustes[ruta] = nil end
  for ruta, v in pairs(antes.ajustes) do
    if despues[ruta] ~= v then cambiados[#cambiados + 1] = ruta .. ": " .. tostring(v) .. " -> " .. tostring(despues[ruta]) end
  end
  table.sort(cambiados)
  REVISA(#cambiados == 0, #cambiados .. " ajustes cambiaron al entrar: " .. table.concat(cambiados, "; ", 1, math.min(#cambiados, 15)))
  -- y Alfa los usa: lo que se lee al jugar es lo guardado
  local leidos = 0
  for ruta, v in pairs(antes.ajustes) do
    local m, k = ruta:match("^([%w_]+)%.([%w_]+)$")
    if m and type(v) ~= "table" and N.Ajuste then
      leidos = leidos + 1
      local x = N.Ajuste(m .. "." .. k)
      REVISA(x == v, "Alfa lee " .. ruta .. " = " .. tostring(x) .. " (guardado: " .. tostring(v) .. ")")
    end
  end
  REVISA(leidos >= 20, "solo " .. leidos .. " ajustes sencillos en la cuenta (¿llegó la cuenta?)")
end)

PASO("las misiones omitidas y fijadas del motor están en las guías de Alfa", function()
  REVISA(type(G) == "table", "no hay AlfaGuia")
  if not G then return end
  REVISA(#antes.omitidas > 0, "la cuenta no trae omitidas")
  for _, q in ipairs(antes.omitidas) do REVISA(G.MisionOmitida(q), "la misión omitida " .. q .. " no sigue omitida") end
  REVISA(G.Fijada(FIJADA), "la misión fijada " .. FIJADA .. " no sigue fijada")
  local enLista = false
  for _, x in ipairs(G.Fijadas() or {}) do if (type(x) == "table" and (x.mision or x.id or x[1]) or x) == FIJADA then enLista = true end end
  REVISA(enLista, "la fijada no sale en la lista de fijadas")
end)

PASO("los raros vistos y los vuelos medidos siguen (migración 7)", function()
  local R = rawget(_G, "AlfaRaros")
  REVISA(R and R.Historial, "no hay AlfaRaros")
  if R and R.Historial then
    local n = 0
    for _ in pairs(R.Historial() or {}) do n = n + 1 end
    REVISA(antes.raros > 0, "la cuenta no trae raros")
    REVISA(n >= antes.raros, ("el historial de raros tiene %d (la cuenta traía %d en su reino)"):format(n, antes.raros))
    local mios, faltan = N.Datos("raros").historial or {}, {}
    for rk in pairs(antes.rarosTodos) do
      local r, k = rk:match("^(.-)/(.*)$")
      if not (type(mios[r]) == "table" and mios[r][k]) then faltan[#faltan + 1] = rk end
    end
    REVISA(#faltan == 0, #faltan .. " raros de otros reinos no se mudaron: " .. table.concat(faltan, ", ", 1, math.min(5, #faltan)))
  end
  local VR = NS_OF("Alfa_Comodidades").VueloReloj
  REVISA(VR and VR.Duracion, "no hay el reloj de vuelo")
  if VR and VR.Duracion then
    local s = VR.Duracion(12, 4)
    REVISA(s == VUELO_SEG, "el vuelo medido 12>4 dura " .. tostring(s) .. " (medido: " .. VUELO_SEG .. ")")
  end
  local v = N.DatosPersonaje("vuelos")
  REVISA(type(v.tiempos) == "table" and v.tiempos[VUELO_CLAVE] == VUELO_SEG, "el vuelo medido no se mudó a lo de Alfa")
end)

PASO("Lya habla lo que el jugador eligió", function()
  local Ce = NS_OF("Alfa_Lya").Cerebro
  REVISA(Ce and Ce.Frecuencia, "no hay el cerebro de Lya")
  -- (1.5.9: callada por la migración 14, y con «Déjalo como estaba» lo que eligió)
  if not (Ce and Ce.Frecuencia) then return end
  REVISA(Ce.Frecuencia() == "importantes", "tras la 1.5.9 Lya no quedó en «importantes»: " .. tostring(Ce.Frecuencia()))
  local r = N.RuidoAntes and N.RuidoAntes()
  REVISA(r and r.antes["lya.frecuencia"] == LYA_ELEGIDA, "lo que eligió de Lya no quedó guardado")
  if FASE ~= "2" then return end
  REVISA(N.DejarComoEstaba() == true, "«Déjalo como estaba» no hizo nada")
  REVISA(Ce.Frecuencia() == LYA_ELEGIDA, "con «Déjalo como estaba», Lya quedó en «" .. tostring(Ce.Frecuencia()) .. "» (elegido: " .. LYA_ELEGIDA .. ")")
end)

PASO("nada se bloqueó en toda la entrada", function()
  TIEMPO(5)
  REVISA(#S.bloqueos == 0, "bloqueos: " .. table.concat(S.bloqueos, "; "))
end)

-- Como al salir del juego (run.py escribe lo guardado al terminar).
FIRE_EVENT("PLAYER_LOGOUT")
S.Fin()
