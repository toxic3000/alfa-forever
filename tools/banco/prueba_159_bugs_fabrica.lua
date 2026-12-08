-- banco: BANCO_FIEL=1
-- 1.5.9 (bugs, nº 2): una misión que pide algo que solo fabrica un oficio que no tienes no detiene tu
-- guía. La 30–40 de los humanos empezaba por una capa de peletería (misión 565). Al final, el guardián:
-- si alguna guía de nivel trae otra así, hay que agregarla a SOLO_FABRICA (Alfa_Rutas/MotorPasos.lua).
PRUEBA_AREA("misiones de fabricar")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N, G, AD = AlfaNucleo, AlfaGuia, AlfaDatos
RUN_TIMERS(10)
local P = G._p

local function abrir(id)
  for _ = 1, #G.Pestanas() do G.CerrarPestana(1) end
  G.Abrir(id)
  RUN_TIMERS(3)
  local a = G.Actual()
  return a and a.id == id and a or nil
end
local function estados(a, q)
  local t, n = {}, 0
  P.Pedir(true)
  for i, p in ipairs(a.pasos) do
    for j, o in ipairs(p.objetivos) do
      if o.mision == q then
        local e = P.EstadoObjetivo(o, P.DeGuia(a.id), p, j)
        t[e] = (t[e] or 0) + 1
        n = n + 1
      end
    end
  end
  return t, n
end

local tengo = {}
local cuantos = AlfaBolsas.Cuantos
AlfaBolsas.Cuantos = function(it) if tengo[it] then return tengo[it], tengo[it], 0 end return cuantos(it) end

PASO("guerrero sin peletería: la capa no sale en su guía", function()
  local a = abrir("a/humano/4")
  if not REVISA(a, "no abrió a/humano/4") then return end
  local t, n = estados(a, 565)
  REVISA(n > 0, "la guía ya no trae la misión 565: esta prueba sobra")
  REVISA(t.na == n, ("de sus %d metas, solo %d dejan pasar"):format(n, t.na or 0))
  -- saltando lo de antes, el paso vivo no se queda en ella
  local g = P.DeGuia(a.id, true)
  for i = 1, 2 do g.omitidos[a.pasos[i].clave] = true end
  P.Olvidar(a.id) P.Pedir(true)
  local vivo = G.PasoVivo()
  local suya = false
  for _, o in ipairs(a.pasos[vivo].objetivos) do if o.mision ~= 565 then suya = true end end
  REVISA(suya, "el paso de ahora (" .. vivo .. ") es el de la capa")
  REVISA(not G.TomaMision(565), "Alfa la tomaría sola")
end)

PASO("si ya traes la capa, sí sale", function()
  local a = G.Actual()
  tengo[3719] = 1
  P.Olvidar(a.id)
  local t = estados(a, 565)
  REVISA(not t.na, "con la capa en tus bolsas la misión sigue escondida")
  tengo[3719] = nil
end)

PASO("guardián: ninguna guía de nivel pide algo que solo se fabrica, sin estar apuntada", function()
  AD.CargarObjetos()
  local guias, malas = 0, {}
  for _, f in ipairs(G.Lista()) do
    if f.categoria == "nivel" then
      local a = abrir(f.id)
      if a then
        guias = guias + 1
        for _, p in ipairs(a.pasos) do
          for _, o in ipairs(p.objetivos) do
            local q = o.tipo == "hacer" and not o.opcional and o.mision
            local m = q and not P.SOLO_FABRICA[q] and AD.Mision(q)
            local ob = m and m.objetivos or {}
            for k = 1, #ob - 1, 3 do
              local it = ob[k] == 2 and ob[k + 1]
              local fu = it and AD.FuentesTodas(it)
              local da = false
              for _, x in ipairs(m.entregaObj or {}) do if x == it then da = true end end
              if fu and not da and #fu.fabrica > 0 and #fu.obj + #fu.vende + #fu.mision + #fu.elegir == 0 then
                local suelta = false
                for _, c in ipairs(fu.pnj) do if (c.pct or 0) >= 5 then suelta = true end end
                if not suelta then malas[q .. " (objeto " .. it .. ")"] = true end
              end
            end
          end
        end
      end
    end
  end
  local l = {}
  for k in pairs(malas) do l[#l + 1] = k end
  print("PRUEBA: guías de nivel revisadas", guias)
  REVISA(guias >= 30, "solo abrieron " .. guias .. " guías")
  REVISA(#l == 0, "misiones que solo se fabrican, sin apuntar: " .. table.concat(l, ", "))
end)

PASO("y las que siguen de una apuntada, también", function()
  -- (si no, la guía se quedaría esperando «la de antes», que nunca harás)
  local en = {}
  AD.Cada("misiones", function(q)
    local m = AD.Mision(q)
    for _, antes in ipairs(m.antes or {}) do
      if P.SOLO_FABRICA[antes] and not P.SOLO_FABRICA[q] then en[#en + 1] = q .. " sigue de " .. antes end
    end
  end)
  REVISA(#en == 0, table.concat(en, ", "))
end)

PRUEBA_FIN()
