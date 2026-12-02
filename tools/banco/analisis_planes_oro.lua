-- banco: BANCO_FIEL=1
-- Análisis (no es prueba): «Quiero 100 de oro» y «Un plan para conseguir…» con un herborista
-- de 300 y precios de subasta de ejemplo. Solo mide e imprime.
PRUEBA_AREA("analisis planes oro")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Cs = Ru.Conseguir

UnitFactionGroup = function() return "Alliance", "Alianza" end
UnitRace = function() return "Humano", "Human", 1 end
UnitLevel = function() return 60 end
local HAB = { [182] = { 300, 300 }, [186] = { 300, 300 }, [185] = { 225, 300 } }
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetSkillLineInfoByID = function(id)
  local h = HAB[id]
  if not h then return nil end
  return { rank = h[1], maxRank = h[2], isHeader = false, name = "L" .. id }
end
GetMoney = function() return 0 end
if FIEL_POSICION_MAPA then FIEL_POSICION_MAPA(1453, 0.62, 0.62) end
-- Precios de ejemplo (cobre), como los de una subasta de nivel 60.
local PRECIO = { [13468] = 400000, [13467] = 15000, [13466] = 8000, [8846] = 6000, [13464] = 5000, [13465] = 9000,
  [8836] = 3000, [765] = 10, [2447] = 20, [12364] = 300000, [12800] = 400000, [7911] = 4000, [10620] = 2000,
  [12363] = 250000, [2770] = 200, [11370] = 1500, [4603] = 2500, [13760] = 3000, [13888] = 5000 }
local Co = rawget(_G, "AlfaComercio") or {}
AlfaComercio = Co
Co.PrecioSubasta = function(id) return PRECIO[id] end

PASO("100 de oro", function()
  REVISA(AD.Cargar() and AD.CargarObjetos(), "datos")
  C_SkillInfo.GetNumSkillLines = function() return 3 end
  local Rc = NS_OF("Alfa_Recoleccion")
  if Rc and Rc.R and Rc.R.LeerHabilidades then Rc.R.LeerHabilidades() end
  FIRE_EVENT("SKILL_LINES_CHANGED")
  RUN_TIMERS(3)
  local R0 = rawget(_G, "AlfaRecoleccion")
  for _, tipo in ipairs({ "hierbas", "mineria" }) do
    local l = R0 and R0.LoQueJuntas and R0.LoQueJuntas(tipo) or {}
    local ids = {}
    for _, x in ipairs(l) do ids[#ids + 1] = x.item end
    print(("AP JUNTAS %s hab=%s: %s"):format(tipo, tostring(R0 and R0.Habilidad and R0.Habilidad(tipo)), table.concat(ids, ",")))
  end
  local r = Cs.Oro(100 * 10000)
  print(("AP ORO falta=%s opciones=%d lentas=%s"):format(tostring(r.falta), #r.opciones, tostring(r.lentas)))
  for i, o in ipairs(r.opciones) do
    print(("AP   %d [%s] %s :: %s :: %s min, %s/h"):format(i, o.clave, tostring(o.titulo), tostring(o.texto), tostring(o.minutos), tostring(o.porHora)))
  end
  local R = rawget(_G, "AlfaRecoleccion")
  for _, tipo in ipairs({ "hierbas", "mineria" }) do
    local seg, por, tuyo = Cs.Ritmo(tipo)
    print(("AP RITMO %s seg/nodo=%s objetos/nodo=%s tuyo=%s"):format(tipo, tostring(seg), tostring(por), tostring(tuyo)))
  end
end)

PASO("conseguir 41 serviolas, 20 lotos negros y 40 barras de torio", function()
  for _, x in ipairs({ { 4603, 41 }, { 13468, 20 }, { 12359, 40 }, { 12360, 5 }, { 14047, 200 } }) do
    local plan = Cs.Armar(x[1], x[2])
    print(("AP PLAN %d x%d pasos=%d costo=%s"):format(x[1], x[2], #(plan and plan.pasos or {}), tostring(plan and plan.costo)))
    for _, p in ipairs(plan and plan.pasos or {}) do
      print(("AP   %s %d x%s como=%s :: %s"):format(tostring(p.tipo), p.item, tostring(p.falta), tostring(p.como), tostring(Cs.TextoPaso(p)):gsub("\n", " / ")))
    end
    local tipo, como = Cs.Como(x[1])
    local pasos, motivo = Ru.Guias.PasosObjeto(x[1], x[2])
    print(("AP   Como=%s/%s  Guíame=%s"):format(tostring(tipo), tostring(como), pasos and ("pasos " .. #pasos) or ("nada: " .. tostring(motivo))))
  end
end)

PRUEBA_FIN()
