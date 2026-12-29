-- banco: BANCO_FIEL=1
-- Analisis de la 1.9.5 (no es una prueba): cuanto viaje se ahorra con lo que queda de camino (punto 3) y con la parada para
-- vender en el mejor lugar (punto 7), en los mismos 12 pueblos y con el mismo personaje que analisis170_orden.lua.
--   DE CAMINO: los viajes de 5 minutos o mas a un lugar de la zona y al pueblo mas cercano de la lista, con lo que hay en
--     el registro.
--     antes: ir de largo y, ya alla, hacer las que se ofrecen (en su mejor orden)     ahora: sumarlas en el viaje
--   VENDER: una ruta de «entregar y cerca» en la que las bolsas se llenan a medio camino (5 lugares libres).
--     antes: en la parada donde se llenan, ir al comerciante mas cercano y seguir      ahora: la que mete Mandados.lua
-- Solo cuenta lo que se camina (la misma pelea va en los dos). Uso: python -I tools/escena.py analisis195_camino.lua
PRUEBA_AREA("1.9.5 analisis del camino")
local CASOS = {
  -- { mapa, x, y, nivel, nombre }
  { 1429, 0.43, 0.65, 7, "Goldshire" },
  { 1436, 0.56, 0.47, 13, "Colina del Centinela" },
  { 1433, 0.28, 0.46, 18, "Villa del Lago" },
  { 1431, 0.75, 0.46, 26, "Villa Oscura" },
  { 1437, 0.10, 0.58, 25, "Menethil" },
  { 1432, 0.36, 0.48, 14, "Thelsamar" },
  { 1417, 0.46, 0.46, 36, "Refugio de la Zaga" },
  { 1434, 0.36, 0.11, 35, "Nesingwary" },
  { 1439, 0.37, 0.44, 14, "Auberdine" },
  { 1440, 0.35, 0.49, 23, "Astranaar" },
  { 1443, 0.66, 0.10, 34, "Punta de Nijel" },
  { 1446, 0.52, 0.28, 44, "Gadgetzan" },
}
local NIVEL = 35
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = NIVEL,
  vuelos = { 2, 4, 5, 6, 7, 8, 12, 14, 16, 19, 26, 27, 28, 32, 37, 39, 80 },
  piedra = { c = 0, wx = -3809, wy = -829, nombre = "Aguahonda" } })
local ulAntes = UnitLevel
UnitLevel = function(u, ...) if u == nil or u == "player" then return NIVEL end return ulAntes(u, ...) end
UnitEffectiveLevel = UnitLevel
local LOG, ORDEN = {}, {}
local QL = C_QuestLog
QL.IsOnQuest = function(q) return LOG[q] ~= nil end
QL.ReadyForTurnIn = function(q) return LOG[q] == true end
QL.IsComplete = function(q) return LOG[q] == true end
QL.IsFailed = function() return false end
QL.GetQuestObjectives = function(q)
  if LOG[q] == nil then return {} end
  return { { text = "Algo: " .. (LOG[q] and "5/5" or "1/5"), type = "monster", finished = LOG[q], numFulfilled = LOG[q] and 5 or 1, numRequired = 5 } }
end
QL.GetNumQuestLogEntries = function() return #ORDEN, #ORDEN end
QL.GetLogIndexForQuestID = function(q) for i, x in ipairs(ORDEN) do if x == q then return i end end return nil end
QL.IsQuestFlaggedCompleted = function() return false end
QL.GetTitleForQuestID = function(q) return "Mision " .. q end
QL.GetQuestDifficultyLevel = function() return NIVEL end
QL.GetInfo = function(i) local q = ORDEN[i] return q and { questID = q, title = "Mision " .. q, isHeader = false, isHidden = false, level = NIVEL } or nil end
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
RUN_TIMERS(3)
AlfaDatos.Cargar()
if N.Viaje.Cargar then N.Viaje.Cargar() end

local Ru = NS_OF("Alfa_Rutas")
local H, Cr, I, P, Dc, Md = Ru.Hacer, Ru.Cerrar, Ru.Indice, Ru.Plan, Ru.DeCamino, Ru.Mandados
local function nada() end
N.Viaje._p.sincrono = true
local libres = 14
C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and libres or 0, 0 end
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
GetInventoryItemDurability = function() return 100, 100 end
N.PorAprender = function() return 0, 0, false end
AlfaBolsas.Venta = function() return 3, 3000 end
local seed = 7
local function azar(n) seed = (seed * 16807) % 2147483647 return seed % n + 1 end

local viajes, ofrecidos, base, antes, ahora, cosas = 0, 0, 0, 0, 0, 0
local rutas, conV, vBase, vAntes, vAhora, sobra = 0, 0, 0, 0, 0, 0
local ejemplo = {}
for _, c in ipairs(CASOS) do
  NIVEL = c[4]
  for vuelta = 1, 4 do
    LOG, ORDEN = {}, {}
    FIEL_POSICION_MAPA(c[1], c[2], c[3])
    FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
    RUN_TIMERS(2)
    local pool, lugares = {}, {}
    for _, q in ipairs(AlfaDatos.MisionesDeZona(c[1])) do
      local m = AlfaDatos.Mision(q)
      if m and m.nivel and m.nivel <= NIVEL + 2 and m.nivel >= NIVEL - 6 and not m.repetible then
        local bq = Ru.BD.Mision(q)
        local pm = bq and I.PasosMision(bq, Ru.Aqui())
        if pm and pm.fin and not pm.dentro and not pm.grupo then
          pool[#pool + 1] = q
          for _, g in ipairs(pm.objetivos) do if g.map == c[1] then lugares[#lugares + 1] = { map = g.map, x = g.x, y = g.y } end end
        end
      end
    end
    table.sort(pool)
    for _ = 1, vuelta + 1 do
      if #pool > 0 then
        local q = table.remove(pool, azar(#pool))
        LOG[q] = azar(2) == 1
        ORDEN[#ORDEN + 1] = q
      end
    end
    FIRE_EVENT("QUEST_LOG_UPDATE")
    RUN_TIMERS(2)
    H.Olvidar() Dc.Olvidar()
    local desde = Ru.Aqui()
    -- De camino: a uno de los lugares de la zona que queda a 5 minutos o mas
    local lejos = {}
    for _, p in ipairs(lugares) do if I.Viaje(desde, p) >= 300 then lejos[#lejos + 1] = p end end
    -- y al pueblo de la lista que sigue mas cerca
    local pueblo
    for _, o in ipairs(CASOS) do
      local p = { map = o[1], x = o[2] * 100, y = o[3] * 100 }
      local t = o ~= c and I.Viaje(desde, p) or I.LEJOS
      if t >= 200 and t < I.LEJOS and (not pueblo or t < pueblo.t) then pueblo = { t = t, p = p, n = o[5] } end
    end
    for _, meta in ipairs({ #lejos > 0 and lejos[azar(#lejos)] or false, pueblo and pueblo.p or false }) do
    Dc.Olvidar()
    local r = meta and Dc.Pensar(nada, { meta = meta, clave = "x" })
    if r and r.base >= Dc.LARGO then
      viajes, base = viajes + 1, base + r.base
      local o = r.oferta
      if o then
        -- (ya en el destino: con el vuelo y la piedra de hogar, si desde ahi convienen)
        FIEL_POSICION_MAPA(meta.map, meta.x / 100, meta.y / 100)
        FIRE_EVENT("ZONE_CHANGED_NEW_AREA") RUN_TIMERS(2)
        local _, _, calc = Cr.EnOrden(o.partes, Ru.Aqui(), nada, { cupo = 20 })
        FIEL_POSICION_MAPA(c[1], c[2], c[3])
        FIRE_EVENT("ZONE_CHANGED_NEW_AREA") RUN_TIMERS(2)
        ofrecidos, cosas = ofrecidos + 1, cosas + #o.qids
        antes, ahora = antes + r.base + calc.camino, ahora + r.base + o.camino
        print(("MEDIDA camino %-20s v%d viaje=%4.0f s, %d cosas: despues=+%4.0f de camino=+%4.0f"):format(c[5], vuelta, r.base, #o.qids, calc.camino, o.camino))
        for i, q in ipairs(o.qids) do if LOG[q] == nil and #ejemplo < 5 then ejemplo[#ejemplo + 1] = c[5] .. " " .. q end end
      else
        antes, ahora = antes + r.base, ahora + r.base
      end
    end
    end
    -- Vender
    libres = 5
    local meter = Md.Meter
    Md.Meter = function(partes, de, ceder, ...)
      local copia = {}
      for i, pm in ipairs(partes) do copia[i] = pm end
      local con = meter(partes, de, ceder, ...)
      rutas = rutas + 1
      if con and #con.md == 1 then
        local paradas = P.Paradas(copia, Cr.FINAS)
        local _, _, calc = Cr.EnOrden(copia, de, ceder, { paradas = paradas, quieto = true, cupo = 20 })
        -- donde se llenan
        local vistas, n, k = {}, 0, nil
        for j, i in ipairs(calc.orden) do
          for _, g in ipairs(calc.paradas[i].metas or {}) do if g.t == "collect" and g.item and not vistas[g.item] then vistas[g.item] = true n = n + 1 end end
          if n >= 1 and not k then k = j end
        end
        k = k or 1
        local aqui = calc.paradas[calc.orden[k]].inP
        local sig = calc.orden[k + 1] and calc.paradas[calc.orden[k + 1]].inP
        local v = Ru.CercaBuscar.Find("vendor", nil, aqui, ceder)
        local falsas = { { inP = aqui }, { inP = v }, sig and { inP = sig } or nil }
        local costo = Cr.MedirParadas(falsas, de, ceder)
        local mas = costo(aqui, v) + (sig and costo(v, sig) - costo(aqui, sig) or 0)
        -- (lo que camina la ruta con la parada, contra la misma sin ella)
        conV = conV + 1
        local suma = con.calc.camino - calc.camino
        vBase, vAntes, vAhora = vBase + calc.camino, vAntes + calc.camino + mas, vAhora + con.calc.camino
        print(("MEDIDA vender %-20s v%d ruta=%5.0f s: el mas cercano=+%4.0f de paso=+%4.0f"):format(c[5], vuelta, calc.camino, mas, suma))
      elseif #partes > 0 then sobra = sobra + 1 end
      return con
    end
    local ok, res = pcall(H.Armar, { entregar = true, cerca = true }, nada)
    if not ok then print("ERROR ARMAR " .. tostring(res)) end
    Md.Meter = meter
    libres = 14
  end
end
local function pct(a, b) return b > 0 and (1 - a / b) * 100 or 0 end
print(("PRUEBA: DE CAMINO: %d viajes largos, en %d habia algo (%d cosas). Caminando: antes %.0f min, ahora %.0f min: %.1f %% menos"):format(viajes, ofrecidos, cosas, antes / 60, ahora / 60, pct(ahora, antes)))
print(("PRUEBA: VENDER: %d rutas, en %d entro la parada y en %d no hacia falta o quedaba lejos. Caminando: con el mas cercano %.0f min, de paso %.0f min (sin vender, %.0f): %.1f %% menos"):format(rutas, conV, sobra, vAntes / 60, vAhora / 60, vBase / 60, pct(vAhora, vAntes)))
print("PRUEBA: por tomar de paso: " .. table.concat(ejemplo, "; "))
PRUEBA_FIN("1.9.5 analisis del camino")
