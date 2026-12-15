-- Prueba de la 1.7.9 (mejora 53): filtro «Zona» en las misiones de la Enciclopedia.
--
-- Objetos y PNJ tenían filtro de zona con «Donde estoy», pero Misiones solo Nivel y «Para mí», aunque el índice de
-- misiones por zona ya existía (Indices.lua, I.PorZona). Ver las misiones que te quedan donde estás pedía 4 clics o
-- más (y no salía: había que ir mirando la lista entera). Ahora: el mismo filtro «Zona» en Misiones (sus zonas, sin
-- cargar el botín; en una cueva, la zona que la contiene), con «Para mí» da lo que aún puedes hacer ahí, y una
-- búsqueda ya hecha en «Mis búsquedas»: dos clics.
PRUEBA_AREA("1.7.9 filtrados: zona en las misiones")
PRUEBA_ENTRAR()
local M = NS_OF("Alfa_Enciclopedia")
local Cat, V, I, Bq = M.Cat, M.V, M.Indices, M.Busquedas
local est = V.est

local DUROTAR = 1411

local function esperar(fn)
  for _ = 1, 400 do
    if fn() then return true end
    RUN_TIMERS(1)
  end
  return false
end
local function quieta() return esperar(function() return not (V.Buscando and V.Buscando()) and est.pend == nil end) end
local function control(clave)
  local bar = V.barras.mision
  for _, c in ipairs(bar and bar.controles or {}) do if c.alfaFiltro == clave then return c end end
end
local function elegir(clave, valor)
  local c = control(clave)
  if not c then return nil end
  FIRE(c, "OnClick", "LeftButton")
  local esta
  for _, o in ipairs(c.opciones or {}) do if o.valor == valor then esta = o end end
  M.K.CerrarMenu()
  c:SetValor(valor)
  c.alCambiar(valor)
  quieta()
  return esta
end
local function filas() return est.resultados.mision or {} end
local function idDe(i) return Cat.Col("mision").id[i] end
local function deLaZona(zona)
  local t = {}
  for _, id in ipairs(I.PorZona(zona)) do t[id] = true end
  return t
end

PASO("la Enciclopedia en Misiones, con el índice de zonas listo", function()
  SlashCmdList.ALFA("enciclopedia")
  esperar(function() return Cat.Listo("mision") end)
  I.PrepararMisiones()
  esperar(function() return I.MisionesListas() end)
  V.SetTipo("mision")
  quieta()
  REVISA(I.MisionesListas(), "el índice de misiones no terminó")
  REVISA(#I.PorZona(DUROTAR) > 0, "Durotar no tiene misiones en los datos del banco")
end)

PASO("Misiones trae el filtro «Zona», con «Donde estoy» y sus zonas", function()
  local c = control("zona")
  if not REVISA(c, "en Misiones no hay filtro «Zona» (solo Nivel y «Para mí»)") then return end
  FIRE(c, "OnClick", "LeftButton")
  local aqui, durotar, sinMisiones = false, false, {}
  for _, o in ipairs(c.opciones or {}) do
    if o.valor == "aqui" then aqui = true end
    if o.valor == DUROTAR then durotar = true end
    if type(o.valor) == "number" and #I.PorZona(o.valor) == 0 then sinMisiones[#sinMisiones + 1] = tostring(o.valor) end
  end
  M.K.CerrarMenu()
  REVISA(aqui, "falta «Donde estoy»")
  REVISA(durotar, "Durotar no está en la lista de zonas")
  REVISA(#sinMisiones == 0, "salen zonas sin misiones: " .. table.concat(sinMisiones, ", "))
  -- (sus zonas no cargan el paquete del botín: eso es de Objetos y PNJ)
  local D = AlfaDatos
  REVISA(not (D.BotinListo and D.BotinListo()), "abrir las zonas de las misiones cargó el botín")
end)

PASO("una zona: solo sus misiones, por nivel", function()
  local todas = #filas()
  if not REVISA(elegir("zona", DUROTAR), "no se pudo elegir Durotar") then return end
  local zona = deLaZona(DUROTAR)
  local fuera = 0
  for _, i in ipairs(filas()) do if not zona[idDe(i)] then fuera = fuera + 1 end end
  REVISA(#filas() > 0 and #filas() < todas, "Durotar dio " .. #filas() .. " de " .. todas)
  REVISA(fuera == 0, fuera .. " misiones de otra zona")
  local nivel, desorden = 0, 0
  for _, i in ipairs(filas()) do
    local lv = I.NivelFila(i) or 0
    if lv < nivel then desorden = desorden + 1 end
    nivel = lv
  end
  REVISA(desorden == 0, "no van por nivel")
  print("PRUEBA: Durotar, " .. #filas() .. " misiones")
end)

PASO("«Donde estoy» con «Para mí»: lo que aún puedes hacer aquí", function()
  elegir("zona", "aqui")
  local aqui = #filas()
  REVISA(aqui > 0, "«Donde estoy» (en Durotar) no dio nada")
  local c = control("paraMi")
  if not REVISA(c, "no está «Para mí»") then return end
  c.alClic()
  quieta()
  local mias = filas()
  REVISA(#mias > 0 and #mias <= aqui, "«Para mí» en Durotar dio " .. #mias .. " de " .. aqui)
  local zona, mal = deLaZona(DUROTAR), 0
  for _, i in ipairs(mias) do if not (zona[idDe(i)] and I.ParaMiFila(i)) then mal = mal + 1 end end
  REVISA(mal == 0, mal .. " que no son de aquí o que no puedes tomar")
  -- (y se guarda como «Donde estoy», no como Durotar)
  local nombre = V.NombreBusqueda()
  REVISA(nombre:find("Donde estoy", 1, true) and nombre:find("Para mí", 1, true), "su nombre no dice lo que busca: " .. nombre)
  local ok = Bq.Guardar({ tipo = "mision", texto = "", filtros = est.filtros.mision, nombre = nombre })
  REVISA(ok and Bq.Igual("mision", "", { zona = "aqui", paraMi = true }), "no se pudo guardar en Mis búsquedas")
  print("PRUEBA: donde estoy " .. aqui .. ", para mí " .. #mias)
end)

PASO("en una cueva, la zona que la contiene", function()
  local mapa0, info0 = C_Map.GetBestMapForUnit, BANCO_MAPA[99901]
  BANCO_MAPA[99901] = { padre = DUROTAR, tipo = 5 }
  C_Map.GetBestMapForUnit = function() return 99901 end
  REVISA(Cat.ZonaMision("aqui") == DUROTAR, "en una cueva de Durotar, «Donde estoy» es " .. tostring(Cat.ZonaMision("aqui")))
  -- dentro de una mazmorra el juego no da mapa: lo dice
  C_Map.GetBestMapForUnit = function() return nil end
  REVISA(Cat.ZonaMision("aqui") == nil, "sin mapa, «Donde estoy» no debía ser una zona")
  local o = V.VacioSin("mision")
  REVISA(o.texto and o.texto:find("No sé en qué zona", 1, true), "sin saber dónde estás, la lista vacía no lo dice: " .. tostring(o.texto))
  C_Map.GetBestMapForUnit, BANCO_MAPA[99901] = mapa0, info0
  -- (una zona sin lo que buscas: dice que lo nuevo de Forever puede faltar)
  o = V.VacioSin("mision")
  REVISA(o.texto and o.texto:find("Forever", 1, true), "la lista vacía con zona no dice que lo nuevo de Forever puede faltar")
end)

PASO("dos clics: «Mis búsquedas» y «Misiones que me quedan aquí»", function()
  V.QuitarFiltrosDe("mision")
  V.SetTipo("objeto")
  quieta()
  local lista
  for _, b in ipairs(Bq.LISTAS) do if b.tipo == "mision" then lista = b end end
  if not REVISA(lista and lista.filtros.zona == "aqui" and lista.filtros.paraMi, "no hay una búsqueda ya hecha de misiones de aquí") then return end
  local clics = 0
  local boton = V.barras.objeto.controles[1]
  clics = clics + 1
  V.MenuBusquedas(boton)
  local elegida
  for _, o in ipairs(AlfaKitMenu.lista.datos or {}) do if o.valor == lista then elegida = o end end
  if not REVISA(elegida, "«Mis búsquedas» no la trae") then M.K.CerrarMenu() return end
  local fn = AlfaKitMenu.alElegir
  M.K.CerrarMenu()
  clics = clics + 1
  fn(elegida.valor, elegida)
  quieta()
  REVISA(est.tipo == "mision" and est.filtros.mision.zona == "aqui" and est.filtros.mision.paraMi, "no quedó en Misiones con «Donde estoy» y «Para mí»")
  REVISA(#filas() > 0, "no salió ninguna")
  REVISA(clics == 2, clics .. " clics")
end)

PASO("el ratón sigue siendo del jugador", function() V.Cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
