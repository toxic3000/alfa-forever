-- banco: BANCO_FIEL=1
-- Análisis (1.7.2, tanda 2, puntos 14 y 15): las misiones clásicas cuyo objetivo no tiene lugar («Sin datos»), por causa.
-- ALFA_BANDO=Alianza|Horda; ALFA_DETALLE=1: una línea por objetivo sin lugar (DET misión nivel tipo id causa).
-- Como las vería alguien que ya la lleva en su registro, sin terminar (es donde se lee «Sin datos»).
local BANDO = os.getenv("ALFA_BANDO") or "Alianza"
if BANDO == "Horda" then JUGADOR({ bando = "Horda", raza = "Orco", clase = "WARRIOR", nivel = 60 })
else JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 60 }) end
PRUEBA_AREA("1.7.2 misiones sin lugar")
PRUEBA_ENTRAR()
local N, Ru = AlfaNucleo, NS_OF("Alfa_Rutas")
local AD, I, BD = AlfaDatos, Ru.Indice, Ru.BD
AD.Cargar() AD.CargarObjetos()
local mio = BANDO == "Horda" and "H" or "A"
local todas = {}
N.Cliente.EnMision = function(q) return todas[q] == true end
I.EtiquetaMazmorra = I.EtiquetaMazmorra or function() return false end
local detalle = os.getenv("ALFA_DETALLE")
local tot = { misiones = 0, sinEntrega = 0, sinLugar = 0, dentro = 0, conSalida = 0 }
local causas, porTramo = {}, {}
-- (con la 1.7.2: qué se dice de cada una: cómo se consigue, a quién preguntarle, la zona o nada)
local salida, Sl = { manera = 0, persona = 0, zona = 0, nada = 0, campo = 0 }, Ru.SinLugar
local function anotarSalida(id, pm)
  if not Sl then return nil end
  local s, _, seSabe = Sl.Que(id, pm)
  local c = seSabe and "manera" or s == Ru.L["Tu registro dice a dónde ir"] and "nada" or pm and "persona" or "zona"
  salida[c] = salida[c] + 1
  return s, c
end
local ids = {}
for _, id in ipairs(AD.Ids("misiones")) do if id < 30000 then ids[#ids + 1] = id end end
table.sort(ids)
for _, id in ipairs(ids) do
  local q = BD.Mision(id)
  local lado = AD.Lado(id)
  if q and (q.level or 0) > 0 and (lado == nil or lado == mio) then
    tot.misiones = tot.misiones + 1
    todas[id] = true
    local pm = I.PasosMision(q, nil)
    todas[id] = nil
    if not pm then
      tot.sinEntrega = tot.sinEntrega + 1
      if detalle then print(("ENT %d %d %s"):format(id, q.level, tostring(Sl and Sl.Que(id, nil)))) end
    elseif pm.dentro then
      tot.dentro = tot.dentro + 1
      if pm.campo then salida.campo = salida.campo + 1 end
    elseif pm.sinCargar then
      tot.sinLugar = tot.sinLugar + 1
      local s, cs = anotarSalida(id, pm)
      if detalle and s then print(("QUE %d %d %s | %s"):format(id, q.level, cs, s)) end
      local vistas = {}
      for _, g in ipairs(pm.objetivos) do
        if not g.map and not g.dentroDe then
          local o = q.objectives[g.oi or 0] or {}
          local c = o.type or g.t
          if o.type == "item" then
            local m = AD.Mision(id)
            local f = AD.FuentesDe and AD.FuentesDe(o.id)
            local dado = false
            for _, e in ipairs(m.entrega or m.entregaObj or {}) do if e == o.id then dado = true end end
            if dado then c = "item:te lo dan"
            elseif not f then c = "item:sin fuente"
            elseif #(f.vende or {}) > 0 then c = "item:vende"
            elseif #(f.pnj or {}) > 0 then c = "item:suelta sin lugar"
            elseif #(f.obj or {}) > 0 then c = "item:objeto sin lugar"
            elseif #(f.pesca or {}) > 0 then c = "item:pesca"
            elseif #(f.contenedor or {}) > 0 then c = "item:contenedor"
            elseif #(f.recetas or {}) > 0 then c = "item:receta"
            else c = "item:otra fuente" end
          end
          if detalle then print(("DET %d %d %s %d %s"):format(id, q.level, tostring(o.type), o.id or 0, c)) end
          if not vistas[c] then vistas[c] = true causas[c] = (causas[c] or 0) + 1 end
        end
      end
      local t = math.min(5, math.floor(((q.level or 1) - 1) / 10))
      porTramo[t] = (porTramo[t] or 0) + 1
    end
  end
end
print(("BASE %s: %d misiones clásicas; sin entrega %d; de mazmorra %d; SIN LUGAR %d"):format(BANDO, tot.misiones, tot.sinEntrega, tot.dentro, tot.sinLugar))
if Sl then
  print(("  de esas, %d dicen cómo se consigue; SIN SABER %d (a quién preguntarle %d, la zona %d, solo «tu registro» %d); aparte, %d en un campo de batalla"):format(
    salida.manera, tot.sinLugar - salida.manera, salida.persona, salida.zona, salida.nada, salida.campo))
end
local l = {}
for k, v in pairs(causas) do l[#l + 1] = { k, v } end
table.sort(l, function(a, b) return a[2] > b[2] end)
for _, x in ipairs(l) do print(("  %4d  %s"):format(x[2], x[1])) end
for t = 0, 5 do print(("  nivel %d-%d: %d"):format(t * 10 + 1, t * 10 + 10, porTramo[t] or 0)) end
PRUEBA_FIN()
