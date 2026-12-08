-- banco: BANCO_FIEL=1
-- docs/notas-1.5.9/retro-bugs.md, número 2: misiones de la guía que piden algo que solo fabrica un oficio (solo mide)
PRUEBA_AREA("retro fabrica")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N, G, AD = AlfaNucleo, AlfaGuia, AlfaDatos
RUN_TIMERS(10)
AD.CargarObjetos()
local vistas = {}
for _, f in ipairs(G.Lista()) do
  if f.categoria == "nivel" then
    G.Abrir(f.id)
    RUN_TIMERS(2)
    local a = G.Actual()
    local malas = {}
    if a and a.id == f.id then
      for i, p in ipairs(a.pasos) do
        for j, o in ipairs(p.objetivos) do
          if o.tipo == "hacer" and o.mision and not o.opcional then
            local m = AD.Mision(o.mision)
            local ob = m and m.objetivos or {}
            for k = 1, #ob - 1, 3 do
              if ob[k] == 2 then
                local it = ob[k + 1]
                local fu = AD.FuentesTodas(it)
                local da = false
                for _, x in ipairs(m.entregaObj or {}) do if x == it then da = true end end
                if fu and not da then
                  local buenos = #fu.obj + #fu.vende + #fu.mision + #fu.elegir
                  local pnj = 0
                  for _, q in ipairs(fu.pnj) do if (q.pct or 0) >= 5 then pnj = pnj + 1 end end
                  if buenos == 0 and pnj == 0 and #fu.fabrica > 0 then
                    malas[#malas + 1] = i .. ":" .. o.mision .. ":" .. it
                    vistas[o.mision] = vistas[o.mision] or {}
                    vistas[o.mision][it] = true
                  end
                end
              end
            end
          end
        end
      end
      print("RETRO", f.id, f.desde, f.hasta, #a.pasos, "#", #malas, table.concat(malas, " "))
    else
      print("RETRO no abrió", f.id)
    end
    local ps = G.Pestanas()
    for _ = 1, #ps do G.CerrarPestana(1) end
  end
end
local n = 0
for q, t in pairs(vistas) do n = n + 1 local l = {} for it in pairs(t) do l[#l + 1] = it end local m = AD.Mision(q) print("RETRO mision", q, "nivel", m.nivel, "pide", table.concat(l, ",")) end
print("RETRO misiones distintas", n)
PRUEBA_FIN()
