-- Prueba de la 1.5.0 (arreglos finales, tras la oleada 3):
--
--   1. Kit/Movible.lua: un paquete de datos o de textos de Alfa que carga a pedido
--      (Alfa_Datos al buscar, Alfa_Viajes al viajar, Alfa_Textos_<idioma>) no deja una
--      tarea «kit.movibles.cargo» agarrada a toda la lista de marcos movibles (era lo
--      que subía el Núcleo de 2124 a 3604 KB en prueba_143_nucleo); un módulo con
--      ventanas sí la busca.
--   2. N.Viaje (Viaje/Aprende.lua): las muestras de posición van en el reloj de Alfa con
--      su clave («viaje.muestras»), nunca en un C_Timer.NewTicker suelto.
--   3. Alfa_Mundo/PinesViaje.lua: los pines de viaje se rehacen con N.UnaSiNo y su clave
--      («mundo.pinesViaje»), sin temporizadores sueltos.
--   4. «Llévame a…» sin lugares todavía (la red de viaje no cargó): el vacío lo dice y
--      trae «Probar otra vez» (antes no tenía salida: prueba_botones).
--   5. Pesca (Temporada.lua): al entrar con el concurso ya andando no sale «¡Empezó el
--      concurso de pesca!» (prueba_133_hoy fallaba los domingos a la hora del concurso).
--   6. Curación (Tamanos.lua): «Restablecer» también pone de fábrica las medidas de ahora
--      (antes se quedaban las de solo y volvían al pasar a grupo: prueba_140_revision, 8).
-- Falla con HEAD: el paquete de datos armaba la tarea, las muestras eran un NewTicker,
-- no había PinesViaje, el vacío de «Llévame a…» no traía botón y el concurso
-- se anunciaba como recién empezado a cualquier hora.
PRUEBA_AREA("1.5.0 final")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit

PASO("1. un paquete de datos que carga no deja la tarea de los movibles", function()
  REVISA(type(K.Movible) == "function", "no hay K.Movible")
  -- Un marco movible que aún no existe (se arma la primera vez que sale).
  K.Movible("AlfaBancoMovibleQueAunNoExiste", "banco.final", {})
  RUN_TIMERS(40) -- (el reloj que lo busca un rato se va solo)
  N.Quitar("kit.movibles.cargo")
  for _, nombre in ipairs({ "Alfa_Datos", "Alfa_Datos_Objetos", "Alfa_Viajes", "Alfa_Textos_deDE", "Alfa_Guias_Alianza_1" }) do
    FIRE_EVENT("ADDON_LOADED", nombre)
    REVISA(not N.HayTarea("kit.movibles.cargo"), "cargar " .. nombre .. " (solo datos) armó la búsqueda de marcos movibles")
    N.Quitar("kit.movibles.cargo")
  end
  FIRE_EVENT("ADDON_LOADED", "Alfa_Comercio")
  REVISA(N.HayTarea("kit.movibles.cargo"), "un módulo con ventanas que carga ya no busca sus marcos movibles")
  RUN_TIMERS(2)
end)

PASO("2. las muestras de N.Viaje van en el reloj de Alfa", function()
  local sueltos = 0
  local nt = C_Timer.NewTicker
  C_Timer.NewTicker = function(s, fn, ...)
    local i = debug.getinfo(2, "S")
    local j = debug.getinfo(3, "S")
    local src = tostring(i and i.source) .. tostring(j and j.source)
    if src:find("Viaje", 1, true) then sueltos = sueltos + 1 end
    return nt(s, fn, ...)
  end
  local V = N.Viaje
  REVISA(V and type(V.LugaresDeViaje) == "function", "no hay N.Viaje.LugaresDeViaje")
  local ok = V and pcall(V.LugaresDeViaje)
  RUN_TIMERS(3)
  C_Timer.NewTicker = nt
  REVISA(ok, "N.Viaje no armó su red")
  REVISA(N.HayTarea("viaje.muestras"), "las muestras de N.Viaje no están en el reloj de Alfa (viaje.muestras)")
  REVISA(sueltos == 0, "N.Viaje armó " .. sueltos .. " temporizadores sueltos")
end)

PASO("3. los pines de viaje se rehacen con su clave en el reloj", function()
  local Mu = NS_OF("Alfa_Mundo")
  local Pv = Mu and Mu.PinesViaje
  REVISA(Pv and type(Pv._Pronto) == "function", "no hay Alfa_Mundo/PinesViaje.lua")
  if not (Pv and Pv._Pronto) then return end
  N.Quitar("mundo.pinesViaje")
  Pv._Pronto()
  REVISA(N.HayTarea("mundo.pinesViaje"), "los pines de viaje no se piden con N.UnaSiNo («mundo.pinesViaje»)")
  RUN_TIMERS(1)
  REVISA(not N.HayTarea("mundo.pinesViaje"), "la tarea de los pines de viaje no corrió")
end)

PASO("4. «Llévame a…» sin lugares todavía: el vacío trae «Probar otra vez»", function()
  local Ru = NS_OF("Alfa_Rutas")
  local Vj = Ru and Ru.Viaje
  REVISA(Vj and Vj.Abrir, "no hay «Llévame a…»")
  if not (Vj and Vj.Abrir) then return end
  local veces = 0
  CON(N.Viaje, { LugaresDeViaje = function() veces = veces + 1 return nil end, Portales = function() return {} end }, function()
    REVISA(Vj.Abrir(), "no abrió «Llévame a…»")
    local v = rawget(_G, "AlfaRutasLlevame")
    local vacio = v and v.Lista and v.Lista.Vacio
    REVISA(vacio and vacio:IsVisible(), "sin lugares no salió el vacío")
    local b = vacio and rawget(vacio, "Accion")
    REVISA(b and b:IsShown(), "el vacío de «Llévame a…» no trae salida")
    if b and b.alClic then
      local antes = veces
      b.alClic(b)
      REVISA(veces > antes, "«Probar otra vez» no volvió a pedir los lugares")
    end
    if v then v:Hide() end
  end)
end)

PASO("5. el concurso de pesca: «¡Empezó!» solo cuando de veras acaba de empezar", function()
  local Pe = NS_OF("Alfa_Pesca")
  local Tm = Pe and Pe.Temporada
  REVISA(Tm and Tm.Revisar and Tm.EVENTOS and Tm.EVENTOS[1], "no hay la temporada de Pesca")
  if not (Tm and Tm.Revisar and Tm.EVENTOS and Tm.EVENTOS[1]) then return end
  local ev = Tm.EVENTOS[1]
  local dormido, cuando, aviso = Pe.dormido, ev.cuando, K.Aviso
  local dichos = {}
  Pe.dormido = false
  K.Aviso = function(o) dichos[#dichos + 1] = o return {} end
  local ahora = 2000000000
  -- Entras a la hora y media del concurso (empezó hace 90 min): no es noticia.
  ev.cuando = function() return true, ahora - 90 * 60 end
  Tm.Revisar(ahora)
  REVISA(#dichos == 0, "al entrar con el concurso ya andando dijo: " .. tostring(dichos[1] and dichos[1].titulo))
  -- El siguiente (dentro de una semana) sí: empezó hace 1 min.
  dichos = {}
  ev.cuando = function() return true, ahora + 7 * 86400 - 60 end
  Tm.Revisar(ahora + 7 * 86400)
  REVISA(#dichos == 1 and tostring(dichos[1].titulo):find("concurso", 1, true), "el concurso que acaba de empezar no se avisó")
  ev.cuando, K.Aviso, Pe.dormido = cuando, aviso, dormido
end)

PASO("6. Curación: Restablecer deja las medidas de ahora como venían", function()
  local M = NS_OF("Alfa_Curacion")
  local Tm = M and M.Tamanos
  REVISA(Tm and Tm.Restablecer, "falta Tamanos.Restablecer")
  if not (Tm and Tm.Restablecer) then return end
  local fabrica = N.AjusteDeFabrica and N.AjusteDeFabrica("curacion.ancho") or Alfa.GetDefault("curacion.ancho")
  N.Set("curacion", "ancho", 140)
  M.Datos().tamanos = { solo = { ancho = 140, alto = 44, porColumna = 5, crecer = "abajo" } }
  Tm.Restablecer()
  REVISA(N.Get("curacion", "ancho") == fabrica, "tras Restablecer el ancho sigue en " .. tostring(N.Get("curacion", "ancho")) .. " (de fábrica: " .. tostring(fabrica) .. ")")
  local t = M.Datos().tamanos
  REVISA(not (t.solo and t.solo.ancho == 140), "Restablecer guardó las medidas viejas como las de solo")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
