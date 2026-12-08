-- banco: BANCO_FIEL=1
-- Retrospectiva 1.5.9 (calma): en las guías de los 12 oficios, para un nivel 35 de la Alianza con el oficio en 225 y
-- tope 300 (o en 150/225): a cuántos materiales lo mandan con criaturas de más arriba (nivel + 3 o más, o élites). Y
-- lo mismo con AD.MejorFuente (el «Guíame» de la Enciclopedia, la lista de compras y la cocina de Pesca). Solo mide.
PRUEBA_AREA("calma oficios")
JUGADOR_TOXIC()
local NIVEL = 35
local RANGO, TOPE = tonumber(os.getenv("CALMA_RANGO")) or 225, tonumber(os.getenv("CALMA_TOPE")) or 300
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetSkillLineInfoByID = function(id) return { rank = RANGO, maxRank = TOPE, isHeader = false, name = "L" .. id } end
if FIEL_POSICION then FIEL_POSICION(0, -3795, -836) end
ENTRAR_FIEL({ asentado = true })
if FIEL_POSICION then FIEL_POSICION(0, -3795, -836) end
local N, AD = AlfaNucleo, AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Of, P = Ru.OficiosGuia, Ru.GuiaP
AD.Cargar() AD.CargarObjetos()
local NOM = { [185] = "Cocina", [129] = "Primeros auxilios", [164] = "Herrería", [165] = "Peletería", [171] = "Alquimia", [197] = "Sastrería", [202] = "Ingeniería", [333] = "Encantamiento", [186] = "Minería", [182] = "Herboristería", [393] = "Desuello", [356] = "Pesca" }
local function bajo(item) -- la criatura común de menor nivel que lo suelta (10 %+) y si se compra o se pesca
  local f = AD.FuentesTodas(item) or {}
  local lo
  for _, p in ipairs(f.pnj or {}) do local i = AD.Info(p.id) if i and (i.rango or 0) == 0 and (p.pct or 0) >= 10 and (i.nivelMin or 0) > 0 and i.lado ~= "A" and AD.Mundo(p.id)[1] then if not lo or i.nivelMin < lo then lo = i.nivelMin end end end
  local compra = false
  for _, v in ipairs(f.vende or {}) do local i = AD.Info(v) if i and i.lado ~= "H" and AD.Mundo(v)[1] then compra = true end end
  return lo, compra, #(f.pesca or {}) > 0, #(f.obj or {}) > 0
end
for _, linea in ipairs({ 185, 129, 164, 165, 171, 197, 202, 333 }) do
  local def, ctx = Of.Armar(linea)
  local n, altos, conOpcion, lista = 0, 0, 0, {}
  local mn, melite, malto, mop = 0, 0, 0, 0
  local vistos = {}
  for _, s in ipairs(def and def.steps or {}) do
    for _, g in ipairs(s.goals or {}) do
      if g.t == "collect" and g.item and not vistos[g.item] then
        vistos[g.item] = true
        n = n + 1
        local pts = P.PuntosFuentes(AD, g.item, false)
        local lo, hay
        for _, q in ipairs(pts or {}) do hay = true if q.pnj and not q.vende then local i = AD.Info(q.pnj) if i and (not lo or i.nivelMin < lo) then lo = i.nivelMin end elseif not q.pnj then lo = lo or 1 else lo = 1 end end
        local b, c, pe, ob = bajo(g.item)
        if lo and lo >= NIVEL + 3 then altos = altos + 1 lista[#lista + 1] = g.item .. "(n" .. lo .. ")" end
        local m = AD.MejorFuente(g.item, nil, { viaje = false })
        if m and m.tipo == "pnj" then
          local i = AD.Info(m.id) or {}
          if (i.rango or 0) ~= 0 then melite = melite + 1 end
          if (i.nivelMin or 0) >= NIVEL + 3 or (i.rango or 0) ~= 0 then malto = malto + 1 if c or pe or ob or (b and b <= NIVEL + 2) then mop = mop + 1 end end
        end
      end
    end
  end
  print(("%-18s pasos %d · materiales de juntar %d · la guía solo conoce criaturas de 38+ en %d [%s] · «Guíame» (MejorFuente) manda a 38+ o élite en %d (élite %d; en %d había otra opción)"):format(NOM[linea], def and #def.steps or 0, n, altos, table.concat(lista, " "), malto, melite, mop))
end
-- todos los materiales de todas las recetas de estos oficios que se aprenden hasta 225
local ya, tot, alto, elite, op = {}, 0, 0, 0, 0
local ej = {}
for _, linea in ipairs({ 185, 129, 164, 165, 171, 197, 202, 333 }) do
  for _, sid in ipairs(AD.RecetasDe(linea) or {}) do
    local ok, r = pcall(AD.Receta, sid)
    if ok and type(r) == "table" and (r.amarillo or 0) <= 265 and (r.gris or 0) > 150 then
      for _, x in ipairs(r.reactivos or {}) do
        if not ya[x.id] then
          ya[x.id] = true
          local m = AD.MejorFuente(x.id, nil, { viaje = false })
          if m then
            tot = tot + 1
            if m.tipo == "pnj" then
              local i = AD.Info(m.id) or {}
              if (i.nivelMin or 0) >= NIVEL + 3 or (i.rango or 0) ~= 0 then
                alto = alto + 1
                if (i.rango or 0) ~= 0 then elite = elite + 1 end
                local b, c, pe, ob = bajo(x.id)
                if c or pe or ob or (b and b <= NIVEL + 2) then op = op + 1 if #ej < 14 then ej[#ej + 1] = ("%d->%d n%s r%s (bajo=%s compra=%s pesca=%s mundo=%s)"):format(x.id, m.id, tostring(i.nivelMin), tostring(i.rango), tostring(b), tostring(c), tostring(pe), tostring(ob)) end end
              end
            end
          end
        end
      end
    end
  end
end
print(("MATERIALES de recetas 150-265 con fuente: %d · «Guíame» manda a criatura 38+ o élite: %d (élites %d) · de esas, con otra opción a su nivel: %d"):format(tot, alto, elite, op))
for _, e in ipairs(ej) do print("   " .. e) end
PRUEBA_FIN()
