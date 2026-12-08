-- banco: BANCO_FIEL=1
-- Análisis (1.5.9b, planes): qué dice cada meta de Mis planes y a dónde va su flecha, contra los datos de Alfa.
-- Solo mide e imprime (líneas «PL»). PL_QUIEN=toxic|horda  PL_DONDE=costasur|ventormenta|encrucijada
PRUEBA_AREA("1.5.9b planes")
local quien = os.getenv("PL_QUIEN") or "toxic"
local donde = os.getenv("PL_DONDE") or (quien == "toxic" and "costasur" or "encrucijada")
if quien == "toxic" then JUGADOR_TOXIC() else
  JUGADOR({ bando = "Horda", raza = "Orco", clase = "HUNTER", nivel = 22, vuelos = { 22, 23, 25 },
    oficios = { [393] = { 110, 150 }, [165] = { 90, 150 }, [185] = { 40, 75 }, [129] = { 80, 150 }, [356] = { 30, 75 } } })
end
PRUEBA_ENTRAR()
local N, AD = AlfaNucleo, AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Pl, Cs = Ru.Planes, Ru.Conseguir
local LUGAR = { costasur = { 1424, 0.50, 0.57 }, ventormenta = { 1453, 0.62, 0.72 }, encrucijada = { 1413, 0.52, 0.30 } }
local p = LUGAR[donde]
if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(p[1], p[2], p[3]) end
FIRE_EVENT("ZONE_CHANGED_NEW_AREA") RUN_TIMERS(3)
local BOLSAS, BANCO = {}, {}
C_Item = C_Item or {}
C_Item.GetItemCount = function(id, banco) return (BOLSAS[id] or 0) + (banco and BANCO[id] or 0) end
GetItemCount = C_Item.GetItemCount
GetMoney = function() return 240000 end
AD.Cargar() AD.CargarObjetos()
local V = N.Viaje
local function s(x) return tostring(x) end
local function zona(m) return m and (Ru.Zona(m) or ("#" .. m)) or "nil" end
local function dest()
  local t = V.DestinoActual and V.DestinoActual()
  local out = t and (s(t.label) .. " @" .. zona(t.map) .. ("(%.1f,%.1f)"):format(t.x or 0, t.y or 0)) or "sin flecha"
  local i, v = AlfaGuia.PasoVivo()
  if i and v then
    local j = v.flecha or v.actual
    local o = j and v.objetivos[j]
    if o then out = out .. " | guia: " .. s(o.texto) .. " -> " .. (o.mundo and ("%s %d,%d"):format(s(o.mundo.c), o.mundo.wx, o.mundo.wy) or "sin lugar") .. " " .. s(o.donde or "") end
  end
  return out
end
local function limpiar()
  while #AlfaGuia.Pestanas() > 0 do AlfaGuia.CerrarPestana(1, true) end
  if V.Soltar then V.Soltar() end
  RUN_TIMERS(2)
end
local function pensar()
  for _ = 1, 30 do RUN_TIMERS(1) for _, f in ipairs(CON_ONUPDATE or {}) do if f:IsVisible() then FIRE(f, "OnUpdate", 0.05) end end end
end
local function fuentes(id)
  local f = AD.FuentesTodas(id)
  if not f then print("PL   fuentes: NINGUNA") return end
  local l = {}
  for i = 1, math.min(4, #f.pnj) do local x = f.pnj[i] local inf = AD.Info(x.id) or {} l[#l+1] = ("pnj %d %.1f%% niv %s-%s r%s"):format(x.id, x.pct or 0, s(inf.nivelMin), s(inf.nivelMax), s(inf.rango)) end
  for i = 1, math.min(3, #f.obj) do local x = f.obj[i] l[#l+1] = ("obj %d %.1f%%"):format(x.id, x.pct or 0) end
  print(("PL   fuentes: %d pnj, %d obj, %d vende, %d pesca, %d fabrica, %d mision, %d elegir, %d dentro, mundo=%s | %s"):format(#f.pnj, #f.obj, #f.vende, #f.pesca, #(f.fabrica or {}), #(f.mision or {}), #(f.elegir or {}), #(f.dentro or {}), s(f.mundo), table.concat(l, "; ")))
  local ok, m = pcall(AD.MejorFuente, id, nil, { pesca = true })
  if ok and m then print(("PL   mejor: %s %s %s%% en %s, viaje %s s, espera %s s, alto %s"):format(s(m.tipo), s(m.id), s(m.pct), zona(m.lugar and m.lugar.map), s(m.segundos and math.floor(m.segundos)), s(m.espera and math.floor(m.espera)), s(m.alto))) else print("PL   mejor: nada", ok, m) end
end
local function objeto(id, n)
  limpiar()
  local o = AD.Objeto(id)
  print(("PL OBJETO %d x%d  (objeto: nivel %s, pide %s)"):format(id, n, s(o and o.nivel), s(o and o.pide and "si")))
  fuentes(id)
  local plan = Cs.Armar(id, n)
  for i, q in ipairs(plan and plan.pasos or {}) do
    print(("PL   paso %d %s %s falta %s como %s :: %s"):format(i, s(q.tipo), s(q.item or (q.linea .. " a " .. q.nivel)), s(q.falta), s(q.como), s(Cs.TextoPaso(q)):gsub("\n", " / ")))
  end
  -- como meta suelta («Agregar a Mis planes»)
  local m = Pl.NuevaMeta({ tipo = "objeto", item = id, cantidad = n })
  local _, a, t, txt = Pl.Estado(m)
  print(("PL   meta suelta: %s :: %s :: [%s]"):format(Pl.Titulo(m), s(txt), s(Pl.TextoIr(m))))
  local ok, r = pcall(Pl.Ir, m)
  pensar()
  print("PL   flecha suelta: " .. (ok and "" or ("ERROR " .. s(r))) .. dest())
  -- como plan de Conseguir
  for i, x in ipairs(plan and Cs.Metas(plan) or {}) do
    limpiar()
    local mm = Pl.NuevaMeta(x)
    local _, _, _, tx = Pl.Estado(mm)
    local ok2, r2 = pcall(Pl.Ir, mm)
    pensar()
    print(("PL   meta %d: %s :: %s :: [%s] -> %s%s"):format(i, Pl.Titulo(mm), s(tx), s(Pl.TextoIr(mm)), ok2 and "" or ("ERROR " .. s(r2)), dest()))
  end
end
local function meta(x)
  limpiar()
  local m = Pl.NuevaMeta(x)
  if not m then print("PL META nula " .. s(x.tipo)) return end
  local _, a, t, txt = Pl.Estado(m)
  print(("PL META %s :: %s (%s/%s) :: [%s]"):format(Pl.Titulo(m), s(txt), s(a), s(t), s(Pl.TextoIr(m))))
  local ok, r = pcall(Pl.Ir, m)
  pensar()
  print("PL   -> " .. (ok and s(r) or ("ERROR " .. s(r))) .. " " .. dest())
end
print("PL QUIEN " .. quien .. " EN " .. donde)
local OBJ = quien == "toxic" and { { 8590, 1 }, { 2840, 40 }, { 2841, 20 }, { 3576, 10 }, { 3575, 20 }, { 2592, 20 }, { 4306, 20 }, { 2771, 20 }, { 2319, 20 }, { 1710, 10 }, { 3860, 10 }, { 6256, 1 }, { 159, 20 }, { 4603, 20 }, { 3685, 10 }, { 12037, 10 }, { 3371, 5 }, { 929, 5 }, { 4234, 20 }, { 765, 20 }, { 2449, 10 }, { 19019, 1 } }
  or { { 2840, 20 }, { 2589, 40 }, { 2592, 20 }, { 2318, 20 }, { 2319, 20 }, { 765, 20 }, { 2447, 10 }, { 3173, 10 }, { 118, 5 }, { 6256, 1 }, { 858, 5 }, { 1015, 10 }, { 2771, 20 } }
local solo = os.getenv("PL_SOLO")
PASO("objetos", function() if not solo or solo == "obj" then for _, x in ipairs(OBJ) do objeto(x[1], x[2]) end end end)
PASO("metas", function() if not solo or solo == "meta" then
  meta({ tipo = "oro", cobre = 1000000 })
  for _, l in ipairs({ 185, 356, 129, 186, 164, 182, 762 }) do meta({ tipo = "prof", linea = l, nivel = l == 762 and 1 or 300 }) meta({ tipo = "prof", linea = l, nivel = 1 }) end
  meta({ tipo = "nivel", nivel = 40 })
  meta({ tipo = "mision", quest = 303, verbo = "turnin" })
  meta({ tipo = "mision", quest = 204, verbo = "complete" })
  meta({ tipo = "rep", faccion = 47, rango = 8 })
  meta({ tipo = "rep", faccion = 21, rango = 6 })
  for _, sv in ipairs({ "vendor", "repair", "food", "bank", "auction", "innkeeper", "mailbox", "flight", "class" }) do meta({ tipo = "lugar", modo = "servicio", servicio = sv }) end
  meta({ tipo = "lugar", modo = "punto", mapa = 1446, x = 52, y = 28, nombre = "Gadgetzan" })
end end)
PASO("plantillas", function() if not solo or solo == "pl" then
  for _, x in ipairs(Pl.Plantillas()) do
    print("PL PLANTILLA " .. x.clave .. ": " .. x.nombre .. " :: " .. x.texto)
    for i, mx in ipairs(x.metas) do
      local m = Pl.NuevaMeta(mx)
      local h, _, _, tx = Pl.Estado(m)
      print(("PL    %d %s :: %s hecha=%s"):format(i, Pl.Titulo(m), s(tx), s(h)))
    end
  end
end end)
PASO("oro", function() if not solo or solo == "oro" then
  for _, g in ipairs({ 30, 100 }) do
    local r = Cs.Oro(g * 10000)
    print(("PL ORO %d falta=%s lentas=%s"):format(g, s(r.falta), s(r.lentas)))
    for i, o in ipairs(r.opciones) do print(("PL   %d [%s] %s :: %s :: %s min %s/h"):format(i, o.clave, o.titulo, o.texto, s(o.minutos), s(o.porHora))) end
  end
  local ok, lg = pcall(Ru.Oro.Mejor)
  print("PL   Oro.Mejor", ok, lg and (zona(lg.map) .. " " .. Ru.Oro.Nombre(lg) .. " " .. s(lg.porHora) .. " seg " .. s(lg.segundos) .. " niv " .. s(lg.desde) .. "-" .. s(lg.hasta)) or lg)
end end)
PRUEBA_FIN()
