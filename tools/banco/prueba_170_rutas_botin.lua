-- Prueba de la 1.7.0 (M9 de docs/PLAN-1.7.0.md): «dónde conseguirlo» elige con TODAS las criaturas
-- que sueltan un objeto.
--
-- Hasta la 1.6.x el catálogo (Alfa_Datos_Objetos, «fuentes») guardaba las 15 criaturas de más % de cada
-- objeto: si la más cercana a ti era la 16.ª, Maneras, Conseguir y «Guíame» te mandaban lejos. Ahora el
-- paquete del botín trae, de los objetos que sueltan más de 15, hasta 100 (Quien.lua, tools/botin.py) y
-- AD.FuentesTodas las junta cuando está cargado. Se mide cuántos objetos cambian de mejor lugar desde
-- cuatro pueblos (con y sin la lista completa) y se imprimen 20 para revisarlos a mano.
PRUEBA_AREA("1.7.0 rutas con todo el botín")
PRUEBA_ENTRAR()
local AD = rawget(_G, "AlfaDatos")
local reloj = PERFIL_RELOJ or os.clock

local hay = AD and type(AD.QuienSuelta) == "function"
PASO("el botín sabe quién suelta cada objeto (AD.QuienSuelta)", function()
  REVISA(hay, "AlfaDatos no trae AD.QuienSuelta: las rutas eligen entre las 15 criaturas de más %")
end)
if not hay then PRUEBA_FIN() return end

-- (Los objetos de misión ya traían todas sus criaturas en Alfa_Datos, «objetos», sin tope: la seda,
-- 4306, es de misión. El tope de 15 era del catálogo: lo que no pide ninguna misión. El diente de oso
-- astillado, 3169, lo sueltan más de 15 y ninguna misión lo pide.)
local OBJ = 3169
PASO("sin el paquete del botín no se carga nada ni cambia nada", function()
  REVISA(not C_AddOns.IsAddOnLoaded("Alfa_Datos_Botin"), "el botín se cargó solo al entrar")
  REVISA(AD.QuienSuelta(OBJ) == nil, "AD.QuienSuelta respondió sin el paquete cargado")
  AD.CargarObjetos()
  REVISA(AD.Fuentes(OBJ) == nil, "el objeto " .. OBJ .. " es de misión: la prueba necesita uno del catálogo")
  local f = AD.FuentesTodas(OBJ)
  REVISA(f and #f.pnj == 15 and not f.todas, "sin el botín, el objeto " .. OBJ .. " no trae las 15 de antes (" .. tostring(f and #f.pnj) .. ")")
  REVISA(not C_AddOns.IsAddOnLoaded("Alfa_Datos_Botin"), "AD.FuentesTodas cargó el botín por su cuenta")
end)

PASO("con el botín: todas las criaturas, de más % a menos", function()
  REVISA(AD.CargarBotin(), "no cargó el botín")
  local q = AD.QuienSuelta(OBJ)
  REVISA(q and #q > 15, "el objeto " .. OBJ .. " no trae más de 15 criaturas en Quien.lua")
  for i = 2, #(q or {}) do REVISA(q[i - 1].pct >= q[i].pct, "Quien.lua no va de más % a menos") end
  local f = AD.FuentesTodas(OBJ)
  REVISA(f and #f.pnj > 15 and f.todas, "AD.FuentesTodas sigue con " .. tostring(f and #f.pnj) .. " criaturas para el objeto " .. OBJ)
  -- Sin repetidos y en orden.
  local ya, rep = {}, 0
  for i, p in ipairs(f and f.pnj or {}) do
    if ya[p.id] then rep = rep + 1 end
    ya[p.id] = true
    if i > 1 then REVISA((f.pnj[i - 1].pct or 0) >= (p.pct or 0), "las fuentes juntas no van de más % a menos") break end
  end
  REVISA(rep == 0, rep .. " criaturas repetidas al juntar las fuentes")
  -- Lo de todo el mundo sigue igual (no se le pega una lista de criaturas).
  local mundo
  for _, item in ipairs(AD.Ids("quien")) do
    local fc = AD.FuentesDe(item)
    if fc and fc.mundo then mundo = item break end
  end
  if mundo then REVISA(not AD.FuentesTodas(mundo).todas, "a un objeto de todo el mundo (" .. mundo .. ") se le pegó la lista completa") end
end)

-- desde = { c, wx, wy } (yardas del mundo); lado y sin nivel (así no influye el del personaje del banco).
local PUEBLOS = {
  { "Villadorada", { c = 0, wx = -9464, wy = 62 }, "A" },
  { "Forjaz", { c = 0, wx = -4981, wy = -881 }, "A" },
  { "El Cruce", { c = 1, wx = -452, wy = -2650 }, "H" },
  { "Orgrimmar", { c = 1, wx = 1630, wy = -4373 }, "H" },
}
local function mejor(item, p)
  local r = AD.MejorFuente(item, p[2], { lado = p[3], nivel = false })
  if not r then return nil end
  return r
end
local function distancia(r, p)
  if not (r and r.lugar and r.lugar.wx and r.lugar.c == p[2].c) then return nil end
  return math.sqrt((r.lugar.wx - p[2].wx) ^ 2 + (r.lugar.wy - p[2].wy) ^ 2)
end

PASO("la 16.ª criatura, si es la que tienes al lado, gana", function()
  -- Un objeto cuyo dueño más allá del 15.º tiene un lugar en un continente: parado junto a él, la ruta
  -- debe mandarte ahí (antes mandaba a una de las 15, lejos).
  local caso
  for _, item in ipairs(AD.Ids("quien")) do
    local fc = AD.FuentesDe(item)
    local q = AD.QuienSuelta(item)
    if fc and not fc.mundo and #fc.pnj >= 15 and q and #fc.obj == 0 and #fc.vende == 0 and not AD.Fuentes(item) then
      local top = {}
      for _, p in ipairs(fc.pnj) do top[p.id] = true end
      for i = 16, #q do
        local w = AD.Mundo(q[i].id)
        if not top[q[i].id] and q[i].pct >= 5 and w[1] and (w[1].c == 0 or w[1].c == 1) then
          local d = AD.Info(q[i].id)
          if not (d and d.lado) then caso = { item = item, npc = q[i].id, lugar = w[1], pct = q[i].pct } break end
        end
      end
    end
    if caso then break end
  end
  REVISA(caso ~= nil, "no hay ningún objeto con una criatura más allá de la 15.ª con lugar")
  if not caso then return end
  local desde = { c = caso.lugar.c, wx = caso.lugar.wx + 20, wy = caso.lugar.wy }
  local function ir()
    local r = AD.MejorFuente(caso.item, desde, { lado = "A", nivel = false })
    local d = r and r.lugar and r.lugar.c == desde.c and math.sqrt((r.lugar.wx - desde.wx) ^ 2 + (r.lugar.wy - desde.wy) ^ 2)
    return r, d or nil
  end
  local real = AD.QuienSuelta
  AD.QuienSuelta = function() return nil end
  local r0, d0 = ir()
  AD.QuienSuelta = real
  local r, d = ir()
  print(string.format("MEDIDA M9: objeto %d, la criatura %d (%.1f %%, más allá de la 15.ª): antes %s a %s yd; ahora %s a %s yd",
    caso.item, caso.npc, caso.pct, tostring(r0 and r0.tipo .. " " .. r0.id), d0 and string.format("%.0f", d0) or "?",
    tostring(r and r.tipo .. " " .. r.id), d and string.format("%.0f", d) or "?"))
  REVISA(r and r.tipo == "pnj" and d and d < 200, "parado junto a la criatura " .. caso.npc .. " la ruta manda a "
    .. (d and string.format("%.0f yd", d) or "otro continente"))
  REVISA(not d0 or d0 > 200, "la prueba no sirve: con las 15 de antes también quedaba cerca")
end)

PASO("medida: cuántos objetos cambian de mejor lugar (con todas contra las 15 de antes)", function()
  local real = AD.QuienSuelta
  local mision, cat = {}, {}
  for _, item in ipairs(AD.Ids("quien")) do
    if AD.Fuentes(item) then mision[#mision + 1] = item else cat[#cat + 1] = item end
  end
  local function medir(lista, etiqueta)
    local cambian, total, cerca, lejos, ejemplos, t0 = 0, 0, 0, 0, {}, reloj()
    local peor = 0 -- (casos en los que la ruta nueva tarda más, contando el viaje y lo que tarda en caer)
    for _, item in ipairs(lista) do
      for _, p in ipairs(PUEBLOS) do
        AD.QuienSuelta = function() return nil end
        local antes = mejor(item, p)
        AD.QuienSuelta = real
        local ahora = mejor(item, p)
        if antes or ahora then
          total = total + 1
          local a, b = antes and (antes.tipo .. antes.id), ahora and (ahora.tipo .. ahora.id)
          if a ~= b then
            cambian = cambian + 1
            local da, db = distancia(antes, p), distancia(ahora, p)
            -- (más cerca: en tu continente y menos yardas, o antes no había nada; más lejos: al revés)
            if db and (not da or db < da) or (ahora and not antes) then cerca = cerca + 1 end
            if da and (not db or db > da + 50) then lejos = lejos + 1 end
            if antes and (not ahora or (ahora.total or math.huge) > (antes.total or math.huge) + 1) then peor = peor + 1 end
            if #ejemplos < (etiqueta == "misión" and 40 or 20) then
              ejemplos[#ejemplos + 1] = string.format("  %s: objeto %d desde %s: %s (%s yd, %.1f %%) -> %s (%s yd, %.1f %%)",
                etiqueta, item, p[1], tostring(a), da and string.format("%.0f", da) or "?", antes and antes.pct or 0,
                tostring(b), db and string.format("%.0f", db) or "?", ahora and ahora.pct or 0)
            end
          end
        end
      end
    end
    AD.QuienSuelta = real
    print(string.format("MEDIDA M9 (%s): %d objetos x %d pueblos = %d casos; cambian de mejor lugar %d (%d más cerca, %d más lejos, %d más tardados); %.0f ms",
      etiqueta, #lista, #PUEBLOS, total, cambian, cerca, lejos, peor, (reloj() - t0) * 1000))
    for _, e in ipairs(ejemplos) do print(e) end
    return cambian, cerca, lejos, peor
  end
  local cm, km, lm, pm = medir(mision, "misión")
  local cc, kc, lc, pc = medir(cat, "catálogo")
  REVISA(cc > 0, "ningún objeto del catálogo cambió de mejor lugar con todas las criaturas")
  -- Con más criaturas donde elegir, nunca se tarda más (viaje + lo que tarda en caer); casi siempre,
  -- además, queda más cerca (a veces gana una con muchas sueltas sobre una solitaria de al lado).
  REVISA(pm + pc == 0, string.format("%d cambios tardan más que antes", pm + pc))
  REVISA(kc + km >= (cc + cm) * 0.6, string.format("de %d cambios, solo %d quedan más cerca", cc + cm, kc + km))
  REVISA(lc + lm <= (cc + cm) * 0.1, string.format("%d cambios mandan más lejos (de %d)", lc + lm, cc + cm))
end)

PASO("no te manda a un raro de un solo lugar si hay de dónde juntarlo de verdad", function()
  -- Con todas las criaturas entran raros y jefecillos: uno solo, que tarda en volver. Solo si no hay más.
  local solos, total, ej = 0, 0, {}
  for _, item in ipairs(AD.Ids("quien")) do
    local f = AD.FuentesTodas(item)
    local muchos = false
    for _, q in ipairs(f and f.pnj or {}) do
      local w = AD.Mundo(q.id)
      if q.pct >= 10 and #w >= 8 and (w[1].c == 0 or w[1].c == 1) then muchos = true break end
    end
    if muchos then
      for _, p in ipairs(PUEBLOS) do
        local r = mejor(item, p)
        if r and r.tipo == "pnj" then
          total = total + 1
          if #AD.Mundo(r.id) <= 2 and (r.pct or 0) < 60 then
            solos = solos + 1
            if #ej < 6 then ej[#ej + 1] = string.format("%d<-%d (%.0f %%, %d lugares) desde %s", item, r.id, r.pct, #AD.Mundo(r.id), p[1]) end
          end
        end
      end
    end
  end
  print(string.format("KPI M9: de %d rutas, %d mandan a una criatura de uno o dos lugares habiendo otras con muchos", total, solos))
  for _, e in ipairs(ej) do print("   " .. e) end
  REVISA(solos <= total * 0.02, "manda a raros solitarios: " .. solos .. " de " .. total)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
