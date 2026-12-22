-- Prueba de la 1.9.1 (mejora 21, memoria): buscar tu equipo no aparta decenas de MB.
--
-- El juego de Toxic anotó 77,9 MB apartados en una sesión por «temporizador Builds/Equipo.lua:366», la búsqueda de equipo: armaba el
-- registro completo de cada objeto del catálogo, y sus fuentes, para quedarse con unos cientos. Esa basura es la que sube la
-- memoria que se ve. Aquí se cuenta todo lo que aparta una búsqueda (con el recolector parado), con su tope, y que lo que sale
-- sea lo mejor de verdad: se compara con una cuenta aparte, objeto por objeto, sin ningún atajo.
PRUEBA_AREA("1.9.1 equipo sin basura")
PRUEBA_ENTRAR()
local M = NS_OF("Alfa_Builds")
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
local E = M.Equipo
local TOPE_MB = 16 -- (hoy 11,9; antes, 55,6)

local function buscar(b, op)
  local res, acabo
  local ok, razon = E.Buscar(b, function(r) res, acabo = r, true end, nil, op)
  REVISA(ok, "no empezó a buscar: " .. tostring(razon))
  for _ = 1, 3000 do if acabo then break end RUN_TIMERS(1) end
  REVISA(acabo, "la búsqueda no acabó")
  return res
end
local function resumen(res)
  local o = {}
  for _, g in ipairs(res and res.grupos or {}) do
    o[#o + 1] = g.clave .. ":"
    for _, it in ipairs(g.items) do o[#o + 1] = ("%d=%.2f/%s"):format(it.id, it.puntos, tostring(it.fuente)) end
  end
  return table.concat(o, " ")
end

local b = M.Builds()[1]
AD.CargarObjetos()
AD.Cargar(true)
buscar(b) -- (la primera carga lo suyo)
PASO("una búsqueda aparta poco", function()
  for _, x in ipairs({ { "la honesta (tu página)" }, { "por pesos", { pesos = M.Pesos.Pesos(b), porGrupo = 30 } } }) do
    collectgarbage("collect") collectgarbage("collect") collectgarbage("stop")
    local antes = collectgarbage("count")
    local res = buscar(b, x[2])
    local mb = (collectgarbage("count") - antes) / 1024
    collectgarbage("restart")
    print(("PRUEBA: %s aparta %.1f MB"):format(x[1], mb))
    print("PRUEBA: sale " .. resumen(res):sub(1, 6000))
    REVISA(res and #res.grupos > 0, x[1] .. ": no salió equipo")
    REVISA(mb <= TOPE_MB, ("%s apartó %.1f MB (tope %d)"):format(x[1], mb, TOPE_MB))
  end
end)

PASO("lo que sale es lo mejor: comparado objeto por objeto", function()
  local pesos = M.Pesos.Pesos(b)
  local res = buscar(b, { pesos = pesos, porGrupo = 4 })
  local vistos, todos = 0, buscar(b, { pesos = pesos, porGrupo = 100000 })
  local porClave = {}
  for _, g in ipairs(todos and todos.grupos or {}) do porClave[g.clave] = g.items end
  for _, g in ipairs(res and res.grupos or {}) do
    local t = porClave[g.clave] or {}
    for k, it in ipairs(g.items) do
      vistos = vistos + 1
      REVISA(t[k] and t[k].id == it.id, ("%s: el %d.º es %s y sin tope de lista es %s"):format(g.clave, k, tostring(it.id), tostring(t[k] and t[k].id)))
      REVISA(AD.FuentesDe(it.id) ~= nil, "salió uno sin fuente: " .. it.id)
    end
  end
  REVISA(vistos > 0, "no hubo qué comparar")
end)
PRUEBA_FIN()
