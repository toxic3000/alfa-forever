-- Prueba de la 1.5.0: lo que cuesta abrir cada página de Alfa.
--
-- Toxic, jugando la 1.5.0: «algunas cosas de lo visual y performance están
-- peor». Medido contra la 1.4.9 (tools/banco/medir_paginas.lua, con el build de
-- cada versión): la primera vez que abrías Alfa en Hoy costaba 95-130 ms y
-- 17,5 MB de basura (la 1.4.9: ~40 ms y 7,5 MB), porque la tarjeta de mazmorra
-- de Hoy (AlfaMazmorras.Recomendada) cargaba ahí mismo los datos de Alfa
-- (Alfa_Datos, un paquete de varios MB). Ahora se piden un momento después y Hoy
-- se rehace al llegar (ALFA_DATOS_LISTOS).
--   1. abrir Alfa en Hoy no carga ningún paquete a pedido y deja poca basura;
--   2. ninguna página carga un paquete a pedido al abrirse, ni pasa de su tope
--      de basura (en frío) ni de su tope de tiempo (en caliente; con holgura:
--      el banco comparte la máquina);
--   3. un momento después, los datos llegan y Hoy sigue bien.
-- Falla con HEAD (tools/falla_antes.py): Hoy cargaba Alfa_Datos al abrirse.
PRUEBA_AREA("1.5.0 rendimiento: abrir cada página")
local reloj = os.clock
-- (Entra sin guía: mide abrir cada página EN FRÍO, sin los datos de Alfa cargados, que es lo que
-- ve quien tiene «Elegir una guía por mí» apagado; con una guía elegida al entrar los datos ya
-- llegaron unos segundos después de entrar, fuera de combate. Ver prueba_150_paridad146.)
BANCO_ELEGIR_GUIA = false
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
if N.Entrando then N.Entrando = function() return false end end

-- Topes (KB de basura en frío; ms en caliente, el mejor de 3). Medido en la
-- 1.5.0 arreglada: Hoy ~6 MB, la peor (Bienvenida) ~11,5 MB, en caliente < 30 ms.
local TOPE_HOY_KB = 9000
local TOPE_FRIO_KB = 14000
local TOPE_CALIENTE_MS = 120

local function medir(fn)
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), reloj()
  local ok, e = pcall(fn)
  local ms, kb = (reloj() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  if not ok then NOTE("medir", e) end
  return ms, kb
end
local function cargados()
  local t = {}
  for n in pairs(LOADED) do t[n] = true end
  return t
end
-- Los paquetes chicos que una página sí puede pedir al abrirse (y por qué).
local LIGEROS = { Alfa_Mazmorras_Consejos = "los consejos de la mazmorra de Hoy (~50 KB)" }
local function nuevos(antes)
  local l = {}
  for n in pairs(LOADED) do if not antes[n] and not LIGEROS[n] then l[#l + 1] = n end end
  table.sort(l)
  return l
end

PASO("1. abrir Alfa en Hoy (la primera vez)", function()
  REVISA(AD and not AD.Listo(), "los datos de Alfa ya estaban cargados antes de abrir Alfa")
  local antes = cargados()
  local ms, kb = medir(function() A.Fire("SHOW_OPTIONS", "inicio") end)
  print(string.format("MEDIDA Hoy, primera vez: %.1f ms, %.0f KB", ms, kb))
  local l = nuevos(antes)
  REVISA(#l == 0, "abrir Alfa en Hoy cargó paquetes en ese mismo cuadro: " .. table.concat(l, ", "))
  REVISA(not (AD and AD.Listo()), "abrir Alfa en Hoy cargó los datos de Alfa (Alfa_Datos) en ese mismo cuadro")
  REVISA(kb <= TOPE_HOY_KB, string.format("abrir Alfa en Hoy dejó %.0f KB de basura (tope %d)", kb, TOPE_HOY_KB))
end)

PASO("2. cada página, en frío y en caliente", function()
  local ids = {}
  for _, spec in ipairs(N.modulos or {}) do ids[#ids + 1] = spec.id end
  table.sort(ids)
  REVISA(#ids >= 15, "muy pocas páginas: " .. #ids)
  for _, id in ipairs(ids) do
    local antes = cargados()
    local fms, fkb = medir(function() A.Fire("SHOW_OPTIONS", id) end)
    local l = nuevos(antes)
    REVISA(#l == 0, "abrir la página " .. id .. " cargó paquetes: " .. table.concat(l, ", "))
    REVISA(fkb <= TOPE_FRIO_KB, string.format("la página %s dejó %.0f KB de basura en frío (tope %d)", id, fkb, TOPE_FRIO_KB))
    TIEMPO(1)
    local cms = math.huge
    for _ = 1, 3 do
      A.Fire("SHOW_OPTIONS", "planes")
      RUN_TIMERS(1)
      local m = medir(function() A.Fire("SHOW_OPTIONS", id) end)
      if m < cms then cms = m end
    end
    print(string.format("MEDIDA %-14s frío %6.1f ms %7.0f KB | caliente %6.1f ms", id, fms, fkb, cms))
    REVISA(cms <= TOPE_CALIENTE_MS, string.format("la página %s tarda %.0f ms en abrir en caliente (tope %d)", id, cms, TOPE_CALIENTE_MS))
  end
end)

PASO("3. los datos llegan después y Hoy sigue bien", function()
  local antes = #ERRORS
  A.Fire("SHOW_OPTIONS", "inicio")
  TIEMPO(3)
  REVISA(AD and AD.Listo(), "los datos de Alfa no llegaron un momento después de abrir Hoy")
  REVISA(#ERRORS == antes, "errores al rehacer Hoy con los datos")
  local o = A.UI and A.UI.Options and A.UI.Options.frame
  REVISA(o and o:IsShown(), "la ventana de Alfa se cerró")
end)

-- 4-6 (listo.py, paridad con la 1.4.6 en el banco fiel): Hoy, Builds, el mapa y el rastreador.
--   4. Hoy pregunta la mazmorra recomendada dos veces al pintarse: la segunda no recalcula, y
--      el mejor nivel de cada mazmorra no carga el paquete de consejos (antes: 52 → 68 ms);
--   5. los índices del mapa (Peligros, Servicios, colores de misiones) se pausan con los dos
--      mapas cerrados y siguen al abrir uno (antes seguían detrás de Builds: 8,4 MB contra 1,6);
--   6. el rastreador abre ligero (antes 1,7 MB contra 0,48 en la 1.4.6).
local TOPE_RASTREADOR_KB = 1200
PASO("4. Hoy: la mazmorra recomendada no se recalcula en el mismo pintado", function()
  local Mz = NS_OF("Alfa_Mazmorras")
  local D = Mz and Mz.D
  REVISA(D and D.MejorNivelSinMemo, "no está D.MejorNivelSinMemo (el mejor nivel sin recordar)")
  if not (D and D.MejorNivelSinMemo) then return end
  local veces = 0
  local f = D.MejorNivelSinMemo
  D.MejorNivelSinMemo = function(...) veces = veces + 1 return f(...) end
  local antes = LOADED.Alfa_Mazmorras_Consejos
  if Mz.V then Mz.V.memoRecomendada = nil end
  local a = AlfaMazmorras.Recomendada()
  local n1 = veces
  local b = AlfaMazmorras.Recomendada()
  D.MejorNivelSinMemo = f
  REVISA(veces == n1, "la segunda pregunta recalculó el mejor nivel de " .. (veces - n1) .. " mazmorras")
  REVISA((a and a.key) == (b and b.key), "las dos preguntas no dieron la misma mazmorra")
  REVISA(antes or not LOADED.Alfa_Mazmorras_Consejos, "el mejor nivel cargó el paquete de consejos")
end)

PASO("5. los índices del mapa se pausan con los mapas cerrados", function()
  local Mu = NS_OF("Alfa_Mundo")
  local Mc = Mu and Mu.MisionesColor
  REVISA(Mc and Mc.Indexar and Mu.MapaAbierto, "faltan Mc2.Indexar o M.MapaAbierto")
  if not (Mc and Mc.Indexar and Mu.MapaAbierto) then return end
  -- un reloj que avanza 1 ms por lectura: cada paso hace poco
  local real = debugprofilestop
  local vt = 0
  debugprofilestop = function() vt = vt + 1 return vt end
  local mapaJuego = rawget(_G, "WorldMapFrame")
  if mapaJuego and mapaJuego.Show then mapaJuego:Show() end
  Mc.Olvidar()
  Mc.Indexar()
  RUN_TIMERS(1)
  if mapaJuego and mapaJuego.Hide then mapaJuego:Hide() end
  if Mu.Ventana and Mu.Ventana.Cerrar then Mu.Ventana.Cerrar() end
  REVISA(not Mu.MapaAbierto(), "algún mapa sigue abierto")
  local AD = AlfaDatos
  local leidas = 0
  local mision = AD.Mision
  AD.Mision = function(...) leidas = leidas + 1 return mision(...) end
  RUN_TIMERS(20)
  REVISA(not Mc.Listo(), "con los mapas cerrados el índice de colores se terminó de armar (no se pausó)")
  REVISA(leidas == 0, "con los mapas cerrados el índice de colores siguió leyendo misiones: " .. leidas)
  if mapaJuego and mapaJuego.Show then mapaJuego:Show() end
  Mc.Indexar()
  -- 1.5.6 (R5, equipo 2): antes de leer misiones, el índice junta sus ids POR PARTES
  -- (AD.PrepararIds; antes, todos en el cuadro de Indexar). Con este reloj de 1 ms por
  -- lectura cada paso junta 256 ids, así que «seguir» tarda más de 5 pasos en llegar a la
  -- primera misión. Lo que se prueba es lo mismo: abierto, sigue (y cerrado, arriba, no).
  for _ = 1, 200 do
    RUN_TIMERS(1)
    if leidas > 0 then break end
  end
  REVISA(leidas > 0, "al abrir un mapa el índice de colores no siguió")
  AD.Mision = mision
  if mapaJuego and mapaJuego.Hide then mapaJuego:Hide() end
  debugprofilestop = real
end)

PASO("6. el rastreador abre ligero", function()
  local R = NS_OF("Alfa_Rutas")
  local Ra = R and R.Rastreador
  REVISA(Ra and Ra.Mostrar, "no está el rastreador")
  if not (Ra and Ra.Mostrar) then return end
  if Ra.Ocultar then pcall(Ra.Ocultar) end
  RUN_TIMERS(3)
  collectgarbage("collect")
  collectgarbage("stop")
  local m0 = collectgarbage("count")
  Ra.Mostrar()
  RUN_TIMERS(3)
  local kb = collectgarbage("count") - m0
  collectgarbage("restart")
  print(string.format("MEDIDA rastreador: %.0f KB", kb))
  REVISA(kb <= TOPE_RASTREADOR_KB, string.format("abrir el rastreador dejó %.0f KB (tope %d)", kb, TOPE_RASTREADOR_KB))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
