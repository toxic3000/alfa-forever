-- banco: BANCO_FIEL=1
-- Análisis (no es prueba): cómo avanza la guía «Cocina 1-300» mientras subes de 225 a 300.
-- Alianza, nivel 35, Cocina con tope 300 (Artesano ya aprendido). Solo mide e imprime.
PRUEBA_AREA("analisis planes avance")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Of = Ru.OficiosGuia
local G, P = Ru.Guia, Ru.GuiaP
local Rs = Ru.Rastreador
local Cl = N.Cliente

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitRace = function() return "Humano", "Human", 1 end
UnitLevel = function() return 35 end

local HAB = { [185] = { 225, 300 }, [356] = { 150, 225 } }
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetSkillLineInfoByID = function(id)
  local h = HAB[id]
  if not h then return nil end
  return { rank = h[1], maxRank = h[2], isHeader = false, name = "L" .. id }
end
-- Lo que tienes: bolsas y banco a mano.
local BOLSAS, BANCO = {}, {}
C_Item = C_Item or {}
local cuentaReal = C_Item.GetItemCount
C_Item.GetItemCount = function(id, conBanco)
  local n = BOLSAS[id] or 0
  if conBanco then n = n + (BANCO[id] or 0) end
  return n
end
GetItemCount = C_Item.GetItemCount
local AB = rawget(_G, "AlfaBolsas")
if AB then AB.Cuantos = function(id) local b, k = BOLSAS[id] or 0, BANCO[id] or 0 return b + k, b, k, b + k end end
if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(1453, 0.75, 0.58) end

local function estado(etq)
  P.Pedir(true)
  local a = G.Actual()
  local h, t = G.Avance()
  local i, v = G.PasoVivo()
  local m = v and v.actual and v.objetivos[v.actual]
  local mapa, x, y, e = G.Destino()
  local ests = {}
  for k = 14, #(a and a.pasos or {}) do ests[#ests + 1] = k .. "=" .. tostring(G.EstadoPaso(k)) end
  print(("AP %s | avance %s/%s | vivo %s «%s» meta de ahora «%s» | flecha: %s (%s) | %s"):format(etq, tostring(h), tostring(t), tostring(i),
    tostring(v and v.texto), tostring(m and m.texto), tostring(e), tostring(mapa), table.concat(ests, " ")))
  if Rs and Rs.AvanceTexto then print("AP   rastreador: " .. tostring(Rs.AvanceTexto(h, t))) end
end

PASO("la misión de Artesano y su receta", function()
  REVISA(AD.Cargar() and AD.CargarObjetos(), "datos")
  local m = AD.Mision(6610)
  if m then
    local ob = {}
    for k = 1, #(m.objetivos or {}) - 1, 3 do ob[#ob + 1] = m.objetivos[k] .. ":" .. m.objetivos[k + 1] .. "x" .. tostring(m.objetivos[k + 2]) end
    print(("AP MISION 6610 inicio=%s fin=%s min=%s objetivos=%s oficio=%s hechizo=%s"):format(table.concat(m.inicio or {}, ","), table.concat(m.fin or {}, ","),
      tostring(m.min), table.concat(ob, " "), m.oficio and table.concat(m.oficio, ":") or "-", tostring(m.hechizo)))
    for k = 1, #(m.objetivos or {}) - 1, 3 do
      if m.objetivos[k] == 2 then
        local f = AD.FuentesDe(m.objetivos[k + 1])
        local pn = {}
        for _, x in ipairs(f and f.pnj or {}) do pn[#pn + 1] = x.id .. ":" .. tostring(x.pct) end
        print(("AP   objeto %d fuentes pnj=[%s] obj=%d vende=%d"):format(m.objetivos[k + 1], table.concat(pn, " ", 1, math.min(5, #pn)), f and #f.obj or -1, f and #f.vende or -1))
      end
    end
  else
    print("AP MISION 6610 no está en los datos")
  end
end)

PASO("abrir la guía con el tope en 300", function()
  local G0 = rawget(_G, "AlfaGuia")
  while G0 and G0.Pestanas and #G0.Pestanas() > 0 do G0.CerrarPestana(1, true) end
  Ru.Personaje().ritmo = { prom = 40, n = 60 }
  REVISA(Of.Abrir(185), "no abrió")
  RUN_TIMERS(3)
  estado("225, nada en bolsas")
  do
    local v15 = G.Vista(15)
    local pc, px, py = Cl.PosicionJugador()
    for _, m in ipairs(v15 and v15.objetivos or {}) do
      if m.mapa then
        local c, wx, wy = Cl.MapaAMundo(m.mapa, m.x, m.y)
        local d = (c == pc) and math.sqrt((wx - px) ^ 2 + (wy - py) ^ 2) or -1
        print(("AP   (225) meta con lugar: %s en %s (%.1f, %.1f) a %.0f yd (dn=%.0f dw=%.0f) pnj=%s"):format(tostring(m.texto), tostring(m.mapa), m.x, m.y, d,
          (wx or 0) - (px or 0), (wy or 0) - (py or 0), tostring(m.pnj)))
      end
    end
    -- Los vendedores de agua de Ventormenta que no entraron (la lista completa de AD.Fuentes)
    local f = AD.Fuentes(159)
    local fd = AD.FuentesDe(159)
    local mejor, dm
    for _, npc in ipairs(f and f.vende or {}) do
      local i = AD.Info(npc)
      if not (i and i.lado == "H") then
        for _, w in ipairs(AD.Mundo(npc) or {}) do
          if w.c == pc then
            local d = math.sqrt((w.wx - px) ^ 2 + (w.wy - py) ^ 2)
            if not dm or d < dm then mejor, dm = npc, d end
          end
        end
      end
    end
    print(("AP   agua: AD.Fuentes vende=%d, FuentesDe vende=%d; el más cercano de verdad: pnj %s a %.0f yd"):format(#(f and f.vende or {}), #(fd and fd.vende or {}), tostring(mejor), dm or -1))
  end
  BOLSAS[159] = 4
  BANCO[4603] = 41
  estado("225, 41 serviolas en el BANCO")
  BANCO[4603] = nil
  BOLSAS[4603], BOLSAS[13760], BOLSAS[13888], BOLSAS[159] = 41, 30, 5, 5
  estado("225, todo en bolsas")
  -- Cocinas una serviola: ya tienes 40 y subes a 226.
  BOLSAS[4603] = 40
  HAB[185] = { 226, 300 }
  estado("226, cocinaste 1 serviola (40 en bolsas)")
  -- Con 236 (se rehace la guía al subir 10)
  BOLSAS[4603] = 30
  HAB[185] = { 236, 300 }
  N.Emitir("SKILL_LINES_CHANGED")
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(3)
  estado("236, 30 serviolas (se rehízo la guía)")
  local a = G.Actual()
  local v15 = G.Vista(15)
  local ts = {}
  for j, m in ipairs(v15 and v15.objetivos or {}) do ts[#ts + 1] = tostring(m.texto) .. "[" .. tostring(m.estado) .. "]" end
  print("AP   paso 15 dice: " .. table.concat(ts, " | ") .. " || nota: " .. tostring(v15 and v15.nota):gsub("\n", " / "))
  -- Pasaste a la receta de salmón: compraste y usaste la receta (ya no está en tus bolsas)
  BOLSAS[4603], BOLSAS[13760] = 0, 30
  HAB[185] = { 270, 300 }
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(3)
  estado("270, receta de salmón aprendida (no está en bolsas), 30 salmones")
  local i, v = G.PasoVivo()
  local ts2 = {}
  for j, m in ipairs(v and v.objetivos or {}) do ts2[#ts2 + 1] = tostring(m.texto) .. "[" .. tostring(m.estado) .. "]" end
  print("AP   paso vivo dice: " .. table.concat(ts2, " | "))
  -- Omitir a mano el paso de materiales atorado: ¿qué dice el de la receta de salmón?
  G.Omitir(15)
  estado("270, paso 15 omitido a mano")
  local i3, v3 = G.PasoVivo()
  local ts3 = {}
  for j, m in ipairs(v3 and v3.objetivos or {}) do ts3[#ts3 + 1] = j .. ":" .. tostring(m.texto) .. "[" .. tostring(m.estado) .. (m.mapa and ("@" .. m.mapa) or "") .. "]" end
  print("AP   paso vivo " .. tostring(i3) .. " dice: " .. table.concat(ts3, " | ") .. " actual=" .. tostring(v3 and v3.actual))
  local mapa, x, y = G.Destino()
  if mapa then
    local c, wx, wy = Cl.MapaAMundo(mapa, x, y)
    print(("AP   la flecha va a %s (%.1f, %.1f): mundo %s,%d,%d"):format(tostring(mapa), x, y, tostring(c), wx or 0, wy or 0))
  end
  -- ¿Dónde estaba el agua de la flecha del principio?
  local v15 = G.Vista(15)
  for _, m in ipairs(v15 and v15.objetivos or {}) do
    if m.mapa then
      local c, wx, wy = Cl.MapaAMundo(m.mapa, m.x, m.y)
      local pc, px, py = Cl.PosicionJugador()
      local d = (c == pc) and math.sqrt((wx - px) ^ 2 + (wy - py) ^ 2) or -1
      print(("AP   meta del paso 15 con lugar: %s en %s (%.1f, %.1f) a %.0f yd (dn=%.0f dw=%.0f) pnj=%s"):format(tostring(m.texto), tostring(m.mapa), m.x, m.y, d,
        (wx or 0) - (px or 0), (wy or 0) - (py or 0), tostring(m.pnj)))
    end
  end
end)

PRUEBA_FIN()
