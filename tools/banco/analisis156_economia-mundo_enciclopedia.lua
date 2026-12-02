-- Análisis 1.5.6 (economia-mundo, Enciclopedia): cuántos cuadros tarda en estar lista, cuánto
-- cuesta cada búsqueda y qué encuentra con acentos, a medias, en inglés o con errores de dedo.
-- Solo mide (no falla). Correr con:
--   BANCO_PERFIL=1 BANCO_FIEL=1 ALFA_DIST=dist156-economia-mundo python -I tools/escena.py analisis156_economia-mundo_enciclopedia.lua
PRUEBA_AREA("analisis 1.5.6 enciclopedia")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local Cat = E.Cat
local clock = PERFIL_RELOJ or os.clock

local function listos()
  local t = {}
  for _, ti in ipairs(E.TIPOS or {}) do t[#t + 1] = ti.clave .. "=" .. tostring(Cat.Listo(ti.clave) and 1 or 0) end
  return table.concat(t, " ")
end

PASO("abrir y esperar a que esté lista", function()
  local t0 = clock()
  SlashCmdList.ALFA("enciclopedia")
  local cuadros, listoObj, todo = 0, nil, nil
  for i = 1, 3000 do
    RUN_TIMERS(1)
    RATON_ADELANTAR(0.05, 0.05, true)
    cuadros = i
    if not listoObj and Cat.Listo("objeto") then listoObj = i end
    local base = E.Base or E
    local quedan = 0
    if E.tareas then for _ in pairs(E.tareas) do quedan = quedan + 1 end end
    if listoObj and quedan == 0 then todo = i break end
  end
  print(string.format("LISTA: objetos a los %s cuadros; todo (sin tareas) a los %s cuadros; %.0f ms de CPU del banco", tostring(listoObj), tostring(todo), (clock() - t0) * 1000))
  print("   catálogos: " .. listos())
  print("   tareas que quedan: " .. (function() local l = {} for k in pairs(E.tareas or {}) do l[#l + 1] = tostring(k) end return table.concat(l, ", ") end)())
end)

local BUSCAR = {
  "paño de lino", "pano de lino", "PAÑO DE LINO", "paño", "pañ", "lino", "lino paño", "linen cloth", "linen", "#2589",
  "pano de lnio", "mineral de cobre", "cobre", "espada", "hogger", "Hogger", "thrall", "sanadora", "posadero", "lobo",
}
PASO("buscar", function()
  for _, q in ipairs(BUSCAR) do
    local fila = {}
    for _, tipo in ipairs({ "objeto", "pnj", "mision", "zona", "montura" }) do
      if Cat.Listo(tipo) then
        local t0 = clock()
        local res = Cat.Buscar(tipo, q, {}, {})
        local ms = (clock() - t0) * 1000
        local primero = ""
        if res[1] then
          local c = Cat.Col(tipo)
          local AD = rawget(_G, "AlfaDatos")
          local id = c.id[res[1]]
          local nom = AD and AD.Nombre and AD.Nombre(tipo == "objeto" and "objeto" or tipo, id) or nil
          primero = string.format("«%s» #%s", tostring(nom), tostring(id))
        end
        local parec = 0
        if #res == 0 and Cat.Parecidos then
          local ok, _, n = pcall(Cat.Parecidos, tipo, q, nil, {})
          parec = ok and n or 0
        end
        fila[#fila + 1] = string.format("%s %d (%.1f ms)%s%s", tipo, #res, ms, primero ~= "" and (" 1.º " .. primero) or "", parec > 0 and (" parecidos " .. parec) or "")
      end
    end
    print(string.format("BUSCAR %-16s %s", "«" .. q .. "»", table.concat(fila, " | ")))
  end
end)

PASO("buscar en todo Alfa (ventana de Alfa)", function()
  local API = rawget(_G, "AlfaEnciclopedia")
  for _, q in ipairs({ "paño de lino", "hogger", "mineral de cobre" }) do
    local l = {}
    for _, tipo in ipairs({ "objeto", "pnj", "mision", "raro" }) do
      local r = API.Resultados(tipo, q, 5)
      l[#l + 1] = tipo .. "=" .. (r and #r or "nil")
    end
    print("RESULTADOS API «" .. q .. "»: " .. table.concat(l, " "))
  end
end)

PASO("abrir la segunda vez", function()
  local API = rawget(_G, "AlfaEnciclopedia")
  API.Cerrar()
  collectgarbage("collect")
  local m0, t0 = collectgarbage("count"), clock()
  API.Buscar("paño de lino")
  RUN_TIMERS(2)
  print(string.format("ABRIR 2a con búsqueda: %.1f ms, %.0f KB", (clock() - t0) * 1000, collectgarbage("count") - m0))
end)
PRUEBA_FIN()
PASO("tamaño de los catálogos y nombres sabidos", function()
  for _, ti in ipairs(E.TIPOS or {}) do
    local c = Cat.Col(ti.clave)
    if c then
      local con = 0
      for i = 1, c.n do if (c.nom[i] or "") ~= "" then con = con + 1 end end
      local av, tot = nil, nil
      if E.Nombres and E.Nombres.Avance then av, tot = E.Nombres.Avance(ti.clave) end
      print(string.format("CATALOGO %-8s %6d filas, %6d con nombre; Nombres.Avance %s/%s", ti.clave, c.n, con, tostring(av), tostring(tot)))
    end
  end
  print(string.format("   a %d objetos/s y %d PNJ/s (solo con la ventana abierta)", E.Nombres.POR_SEGUNDO, E.Nombres.PNJ_POR_SEGUNDO))
end)
PRUEBA_FIN()
