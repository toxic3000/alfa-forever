-- banco: BANCO_FIEL=1
-- Retrospectiva 1.5.9 (calma): a dónde manda la guía de un oficio a Toxic (humano 35), paso por paso, y de qué
-- nivel son las criaturas y la zona. Solo mide. CALMA_LINEA=185 (Cocina). CALMA_TOPE=225 (antes de Artesano) | 300.
PRUEBA_AREA("calma oficio")
JUGADOR_TOXIC()
local LINEA = tonumber(os.getenv("CALMA_LINEA")) or 185
local RANGO, TOPE = tonumber(os.getenv("CALMA_RANGO")) or 225, tonumber(os.getenv("CALMA_TOPE")) or 225
local HAB = { [185] = { 225, 225 }, [356] = { 225, 225 }, [129] = { 225, 300 }, [186] = { 122, 150 }, [164] = { 51, 75 } }
HAB[LINEA] = { RANGO, TOPE }
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetSkillLineInfoByID = function(id) local h = HAB[id] if not h then return nil end return { rank = h[1], maxRank = h[2], isHeader = false, name = "L" .. id } end
if FIEL_POSICION then FIEL_POSICION(0, -3795, -836) end
ENTRAR_FIEL({ asentado = true })
if FIEL_POSICION then FIEL_POSICION(0, -3795, -836) end
local N, AD = AlfaNucleo, AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Of, G, P = Ru.OficiosGuia, Ru.Guia, Ru.GuiaP
local Cl, Mu = N.Cliente, rawget(_G, "AlfaMundo")
AD.Cargar() AD.CargarObjetos()
local NOMBRE = {}
local function item(id) local n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) return "#" .. tostring(id) end
local function zonaDe(c, wx, wy)
  if not c then return "?" end
  local map = AD.EnMapa and select(1, AD.EnMapa(c, wx, wy))
  if not map then return "c" .. tostring(c) end
  local lo, hi = Mu and Mu.NivelesZona and Mu.NivelesZona(map)
  if Mu and Mu.NivelesZona then lo, hi = Mu.NivelesZona(map) end
  return ("mapa %s (zona %s-%s)"):format(tostring(map), tostring(lo), tostring(hi))
end
local function criatura(id) local i = AD.Info(id) if not i then return tostring(id) end return ("%d nivel %s-%s rango %s lado %s"):format(id, tostring(i.nivelMin), tostring(i.nivelMax), tostring(i.rango), tostring(i.lado)) end
local function fuentes(id)
  local f = AD.FuentesTodas(id)
  if not f then print("      fuentes: ninguna") return end
  local l = {}
  for k, p in ipairs(f.pnj or {}) do if k <= 8 then local i = AD.Info(p.id) l[#l + 1] = ("%d(%s-%s r%s %.0f%%)"):format(p.id, tostring(i and i.nivelMin), tostring(i and i.nivelMax), tostring(i and i.rango), p.pct or 0) end end
  local lo
  for _, p in ipairs(f.pnj or {}) do local i = AD.Info(p.id) if i and (p.pct or 0) >= 2 and (i.rango or 0) == 0 and (not lo or i.nivelMin < lo) then lo = i.nivelMin end end
  local pe = {}
  for _, x in ipairs(f.pesca or {}) do local z = AD.Pesca(x.area) pe[#pe + 1] = ("%d:%d%%(pide %s)"):format(x.area, x.pct or 0, tostring(z and (z.pide or z.nivel))) end
  print(("      fuentes: criaturas %d (la más baja con 2%%+: nivel %s) [%s] · objetos %d · comerciantes %d · dentro %d · pesca [%s]"):format(#(f.pnj or {}), tostring(lo), table.concat(l, " "), #(f.obj or {}), #(f.vende or {}), #(f.dentro or {}), table.concat(pe, " ", 1, math.min(8, #pe))))
  local m = AD.MejorFuente(id)
  if m then print(("      AD.MejorFuente: %s %s %s%% · %s · %.0f s"):format(m.tipo, m.tipo == "objeto" and tostring(m.id) or criatura(m.id), tostring(m.pct), m.lugar and zonaDe(m.lugar.c, m.lugar.wx, m.lugar.wy) or "?", m.total or 0)) end
end
local def, ctx = Of.Armar(LINEA)
print("DEF " .. tostring(def and def.title) .. " " .. tostring(ctx and ctx.costoModo))
for i, s in ipairs(def.steps) do
  local w = s.when and s.when[1]
  print(("PASO %d [tramo %s] %s (hasta %s)"):format(i, tostring(s.section), tostring(s.title), tostring(w and w.n)))
  for _, g in ipairs(s.goals or {}) do
    print(("   meta %s objeto=%s x%s pnj=%s rango=%s nivel=%s hasta=%s hechizo=%s mision=%s candidatos=%s"):format(tostring(g.t), tostring(g.item), tostring(g.count), tostring(g.npc), tostring(g.rank), tostring(g.level), tostring(g.untilSkill), tostring(g.spell), tostring(g.quest), tostring(type(g.candidates) == "table" and #g.candidates or nil)))
    if g.t == "collect" and g.item and not s.calma then fuentes(g.item) end
  end
  if s.note then print("   nota: " .. tostring(s.note):gsub("\n", " / "):sub(1, 700)) end
end
print("== Lo que dice y hace la guía abierta")
local Gg = rawget(_G, "AlfaGuia")
while Gg and Gg.Pestanas and #Gg.Pestanas() > 0 do Gg.CerrarPestana(1, true) end
Of.Abrir(LINEA)
RUN_TIMERS(3) P.Pedir(true) RUN_TIMERS(3)
local i, v = G.PasoVivo()
print(("VIVO %s: %s"):format(tostring(i), tostring(v and v.texto)))
for j, o in ipairs(v and v.objetivos or {}) do
  print(("   obj %d [%s] %s  -> %s"):format(j, tostring(o.estado), tostring(o.texto), o.mundo and zonaDe(o.mundo.c, o.mundo.wx, o.mundo.wy) or "sin lugar"))
end
local V = N.Viaje
local d = V.DestinoActual and V.DestinoActual()
print("FLECHA " .. tostring(d and d.label) .. " mapa " .. tostring(d and d.map))
local Pg = Ru.Peligro
local r, por = Pg.Camino()
print("PELIGRO.Camino: " .. (r and (tostring(r.nombre) .. " " .. tostring(r.rango) .. " destino=" .. tostring(r.destino)) or tostring(por)))
PRUEBA_FIN()
