-- banco: BANCO_FIEL=1
-- 1.5.9 (bugs, para calma): para conseguir algo, la guía manda con criaturas de tu nivel o hasta 2
-- arriba y sin élites; si no hay, a comprarlo; y si nadie lo vende, con la más baja que haya. Antes
-- aceptaba hasta 8 niveles arriba y, si no había, cualquiera (a un 35, élites de 60).
PRUEBA_AREA("a quién te manda la guía")
JUGADOR_TOXIC() -- nivel 35, Alianza
PRUEBA_ENTRAR()
local N, G, AD = AlfaNucleo, AlfaGuia, AlfaDatos
RUN_TIMERS(10)
local P = G._p
AD.Cargar() AD.CargarObjetos()

-- Los objetos que piden las misiones de las guías de la Alianza.
local items, n = {}, 0
for _, f in ipairs(G.Lista()) do
  if f.categoria == "nivel" and f.id:find("^a/") then
    for _ = 1, #G.Pestanas() do G.CerrarPestana(1) end
    G.Abrir(f.id)
    RUN_TIMERS(1)
    local a = G.Actual()
    for _, p in ipairs(a and a.id == f.id and a.pasos or {}) do
      for _, o in ipairs(p.objetivos) do
        local m = o.mision and AD.Mision(o.mision)
        for _, it in ipairs(m and m.objetivos or {}) do
          if it > 0 and not items[it] then items[it] = true n = n + 1 end
        end
      end
    end
  end
end

PASO("nunca con élites ni con los de 3 niveles arriba, si hay otra forma", function()
  P.Pedir(true)
  REVISA(n > 100, "solo hay " .. n .. " objetos que mirar")
  local malos, mirados, arriba = {}, 0, {}
  for it in pairs(items) do
    for _, deMision in ipairs({ true, false }) do
      local l = P.PuntosFuentes(AD, it, deMision)
      local peor, quien, otra, bajo = nil, nil, false, nil
      for _, p in ipairs(l) do
        if p.vende then otra = true end
        local i = p.pnj and not p.vende and AD.Info(p.pnj)
        if i then
          mirados = mirados + 1
          local mal = (i.rango or 0) ~= 0 or (i.nivelMin or 0) > 37
          if mal and (not peor or i.nivelMin > peor) then peor, quien = i.nivelMin, p.pnj end
          if not mal then otra = true end
        end
      end
      if peor and otra then malos[#malos + 1] = it .. " (PNJ " .. quien .. ", nivel " .. peor .. ")" end
      -- sin otra forma: el más bajo de los que lo sueltan (los élites, al final)
      if peor and not otra then
        local f = AD.FuentesTodas(it)
        for _, s in ipairs(f and f.pnj or {}) do
          local i = AD.Info(s.id)
          if i and (s.pct or 0) >= 2 and i.lado ~= "A" and (i.rango or 0) == 0 and i.nivelMin < peor and #AD.Mundo(s.id) > 0 then bajo = s.id end
        end
        if bajo then arriba[#arriba + 1] = it .. " (" .. quien .. ", habiendo " .. bajo .. ")" end
      end
    end
  end
  REVISA(mirados > 200, "solo se miraron " .. mirados .. " criaturas")
  REVISA(#malos == 0, #malos .. " objetos te mandan con quien no debes: " .. table.concat(malos, ", ", 1, math.min(6, #malos)))
  REVISA(#arriba == 0, #arriba .. " no van con el más bajo: " .. table.concat(arriba, ", ", 1, math.min(6, #arriba)))
end)

PRUEBA_FIN()
