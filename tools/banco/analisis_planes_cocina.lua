-- banco: BANCO_FIEL=1
-- Análisis (no es prueba): la precisión de la guía «Cocina 1-300» como la vio Toxic.
-- Alianza, nivel 35, Cocina 225/225, en Casco Antiguo de Ventormenta. Solo mide e imprime.
PRUEBA_AREA("analisis planes cocina")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local AD = AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Of, D, Cr = Ru.OficiosGuia, Ru.OficiosDatos, Ru.OficiosCrear
local G, P = Ru.Guia, Ru.GuiaP
local Rs, H = Ru.Rastreador, Ru.Hora
local Cl = N.Cliente

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitRace = function() return "Humano", "Human", 1 end
UnitLevel = function() return tonumber(os.getenv("AP_NIVEL") or "35") end
UnitEffectiveLevel = UnitLevel

local HAB = {}
local LINEA = tonumber(os.getenv("AP_LINEA") or "185")
local RANK = tonumber(os.getenv("AP_RANK") or "225")
local TOPE = tonumber(os.getenv("AP_TOPE") or "225")
HAB[LINEA] = { RANK, TOPE }
HAB[356] = { 150, 225 } -- Pesca
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetSkillLineInfoByID = function(id)
  local h = HAB[id]
  if not h then return nil end
  return { rank = h[1], maxRank = h[2], isHeader = false, name = "L" .. id }
end
local MAPA = tonumber(os.getenv("AP_MAPA") or "1453")
local MX, MY = tonumber(os.getenv("AP_X") or "0.75"), tonumber(os.getenv("AP_Y") or "0.58")
if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(MAPA, MX, MY) end

local function corto(s, n) s = tostring(s or "") s = s:gsub("\n", " / ") if #s > (n or 400) then s = s:sub(1, n or 400) .. "…" end return s end
local function nombre(id)
  local n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
  return tostring(n or ("#" .. tostring(id)))
end

PASO("datos", function()
  REVISA(AD.Cargar() and AD.CargarObjetos(), "no cargaron los datos")
  local c, wx, wy = Cl.PosicionJugador()
  print(("AP POS c=%s wx=%s wy=%s mapa=%s"):format(tostring(c), tostring(wx), tostring(wy), tostring(MAPA)))
end)

local def, ctx
PASO("armar la guía", function()
  def, ctx = Of.Armar(LINEA)
  REVISA(def ~= nil, "no se armó: " .. tostring(ctx))
  if not def then return end
  print(("AP GUIA %s pasos=%d datosOk=%s modo=%s"):format(def.title, #def.steps, tostring(ctx.datosOk), tostring(ctx.costoModo)))
  for r = 1, 4 do
    local t = ctx.trenes[r]
    print(("AP TREN %d %s"):format(r, t and (t.t .. " npc=" .. tostring(t.npc) .. " item=" .. tostring(t.item) .. " quest=" .. tostring(t.quest) .. " libro=" .. tostring(t.libro) .. " mision=" .. tostring(t.mision)) or "nada"))
  end
  for i, s in ipairs(def.steps) do
    local w = s.when and s.when[1]
    print(("AP PASO %d [tramo %s] %s (hasta %s)"):format(i, tostring(s.section), tostring(s.title), tostring(w and w.n)))
    for _, g in ipairs(s.goals or {}) do
      print(("AP   meta t=%s item=%s(%s) count=%s npc=%s rank=%s level=%s until=%s spell=%s quest=%s cand=%s"):format(
        tostring(g.t), tostring(g.item), g.item and nombre(g.item) or "", tostring(g.count), tostring(g.npc), tostring(g.rank), tostring(g.level),
        tostring(g.untilSkill), tostring(g.spell), tostring(g.quest), tostring(type(g.candidates) == "table" and #g.candidates or nil)))
    end
    print("AP   nota: " .. corto(s.note, 900))
  end
end)

PASO("de dónde sale cada material del último tramo", function()
  if not ctx then return end
  local vistos = {}
  for n = 1, 4 do
    for _, g in ipairs(ctx.crafts[n] or {}) do
      for _, r in ipairs(g.reagents or {}) do
        if not vistos[r.item] then
          vistos[r.item] = true
          local f = AD.Fuentes(r.item)
          local fd = AD.FuentesDe(r.item)
          local pn = {}
          for _, x in ipairs(f and f.pnj or {}) do pn[#pn + 1] = x.id .. ":" .. tostring(x.pct) end
          local pnd = {}
          for _, x in ipairs(fd and fd.pnj or {}) do pnd[#pnd + 1] = x.id .. ":" .. tostring(x.pct) end
          local pe = {}
          for _, x in ipairs(fd and fd.pesca or {}) do
            local pz = AD.Pesca(x.area)
            pe[#pe + 1] = x.area .. ":" .. tostring(x.pct) .. "%(pesca " .. tostring(pz and pz.nivel) .. ")"
          end
          print(("AP MAT tramo%d %d %s | Fuentes.pnj=%d [%s] obj=%d vende=%d | FuentesDe.pnj=%d [%s] vende=%d pesca=[%s] | compras=%s recoger=%s peso=%s"):format(
            n, r.item, nombre(r.item), f and #f.pnj or -1, table.concat(pn, " ", 1, math.min(#pn, 6)), f and #f.obj or -1, f and #f.vende or -1,
            fd and #fd.pnj or -1, table.concat(pnd, " ", 1, math.min(#pnd, 6)), fd and #fd.vende or -1, table.concat(pe, " ", 1, math.min(#pe, 8)),
            tostring(ctx.compras[r.item] ~= nil), tostring(ctx.recoger[r.item] ~= nil), tostring(ctx.peso[r.item])))
        end
      end
    end
  end
end)

PASO("abrirla, evaluarla y ver qué dice el rastreador y la flecha", function()
  if not def then return end
  local G0 = rawget(_G, "AlfaGuia")
  while G0 and G0.Pestanas and #G0.Pestanas() > 0 do G0.CerrarPestana(1, true) end
  local ok = Of.Abrir(LINEA)
  REVISA(ok, "no abrió la guía")
  RUN_TIMERS(3)
  P.Pedir(true)
  local a = G.Actual()
  print("AP ACTUAL " .. tostring(a and a.id) .. " pasos=" .. tostring(a and #a.pasos))
  for i = 1, #(a and a.pasos or {}) do
    local e = G.EstadoPaso(i)
    local p = a.pasos[i]
    print(("AP EST %d %s hastaOficio=%s %s"):format(i, tostring(e), p.hastaOficio and table.concat(p.hastaOficio, ":") or "-", tostring(p.titulo)))
  end
  local h, t = G.Avance()
  print(("AP AVANCE %s de %s"):format(tostring(h), tostring(t)))
  local i, v = G.PasoVivo()
  print(("AP VIVO %s %s actual=%s"):format(tostring(i), tostring(v and v.texto), tostring(v and v.actual)))
  for j, m in ipairs(v and v.objetivos or {}) do
    print(("AP   obj %d [%s] %s mapa=%s x=%s y=%s mundo=%s"):format(j, tostring(m.estado), tostring(m.texto), tostring(m.mapa),
      tostring(m.x and math.floor(m.x * 10) / 10), tostring(m.y and math.floor(m.y * 10) / 10),
      m.mundo and (tostring(m.mundo.c) .. "," .. math.floor(m.mundo.wx or 0) .. "," .. math.floor(m.mundo.wy or 0)) or "-"))
  end
  local mapa, x, y, etq = G.Destino()
  print(("AP DESTINO mapa=%s x=%s y=%s etiqueta=%s"):format(tostring(mapa), tostring(x), tostring(y), tostring(etq)))
  if mapa then
    local c, wx, wy = Cl.MapaAMundo(mapa, x, y)
    local pc, px, py = Cl.PosicionJugador()
    if c and pc == c then
      local d = math.sqrt((wx - px) ^ 2 + (wy - py) ^ 2)
      print(("AP DIST al destino %.0f yd (dn=%.0f dw=%.0f)"):format(d, wx - px, wy - py))
    end
  end
  -- Lo que dice la línea del rastreador con un ritmo de guía de nivel (40 s por paso).
  local per = Ru.Personaje()
  per.ritmo = { prom = 40, n = 60 }
  local largo = Rs.AvanceTexto(h, t)
  print("AP RASTREADOR " .. tostring(largo))
  -- Recorrer todas las vistas para ver los textos de cada meta.
  for k = 1, #(a and a.pasos or {}) do
    local vk = G.Vista(k)
    local ts = {}
    for j, m in ipairs(vk and vk.objetivos or {}) do ts[#ts + 1] = j .. ":" .. tostring(m.texto) .. "[" .. tostring(m.estado) .. (m.mapa and ("@" .. m.mapa) or "") .. "]" end
    print(("AP VISTA %d %s :: %s"):format(k, tostring(vk and vk.texto), table.concat(ts, " | ")))
  end
end)

PRUEBA_FIN()
