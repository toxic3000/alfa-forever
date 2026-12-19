-- Prueba de la 1.5.0 (carga contra la 1.4.6, tools/paridad.py --carga): lo que cuesta ENTRAR.
-- banco: BANCO_FIEL=1
--
-- El barrido midió la entrada de la 1.5.0 en 894 ms y 110 MB asignados contra 459 ms y 56 MB de
-- la 1.4.6 (mediana de 3, mismo banco, juego fiel). Lo que pesaba: la guía que Alfa elige al entrar
-- cargaba los datos de Alfa y en cuanto llegaban se armaban los índices al revés (~30 MB), el
-- rastreador pedía AD.Siguientes (otro índice entero, ~32 MB) para un «por qué», Peligros y
-- Servicios armaban los suyos para un mapa cerrado, el minimapa de Recolección cargaba los nodos
-- sin que recolectaras y la red de viajes se cargaba para los vuelos por aprender del mapa.
-- La medida es LA MISMA de tools/paridad.py --carga: esta escena corre tools/banco/paridad_carga.lua
-- (solo «entrar»: PLAYER_LOGIN, PLAYER_ENTERING_WORLD y hasta que no queda nada pendiente, con el
-- mapa del mundo cerrado como en el juego y la guía que Alfa elige al entrar) y lee su resultado:
--   1. la memoria asignada al entrar no pasa de la de la 1.4.6 (TOPE_KB);
--   2. el tiempo, con holgura (prueba.py corre 8 escenas a la vez: TOPE_MS = la 1.4.6 x 1,6; la
--      comparación justa, 1.4.6 contra 1.5.0 en la misma corrida, es paridad.py --carga);
--   3. al entrar no se cargan los nodos de Recolección ni se arman los índices al revés.
-- Falla con HEAD: al entrar no se elige la guía y se cargan los nodos de Recolección.
PRUEBA_AREA("1.5.0 carga al entrar")
local REF_MS, REF_KB = 459, 56360 -- la 1.4.6 (paridad.py --carga, mediana de 3)
local TOPE_KB = REF_KB
local TOPE_MS = REF_MS * 1.6
local pidio = {}
do
  local CA = C_AddOns
  local carga = CA.LoadAddOn
  CA.LoadAddOn = function(n, ...) pidio[#pidio + 1] = tostring(n) return carga(n, ...) end
end
BANCO_CARGA_QUE_LUA = "" -- (solo «entrar»)
-- 1.7.3: las casillas de las bolsas (2 MB) se crean de 4 en 4 desde los 6 s de haber entrado; antes, todas en el cuadro en que
-- empezaba la primera pelea. El banco corre los temporizadores al instante y las contaba como «entrar»: van aparte.
local kbCasillas, msCasillas = 0, 0
do
  local Mb = NS_OF("Alfa_Bolsas")
  local Vt = Mb and Mb.Ventana
  local pre = Vt and Vt.Preparar
  if pre then
    Vt.Preparar = function(...)
      local k, t0 = collectgarbage("count"), os.clock()
      local r = pre(...)
      msCasillas = msCasillas + (os.clock() - t0) * 1000
      kbCasillas = kbCasillas + math.max(0, collectgarbage("count") - k)
      return r
    end
  end
end
-- 1.8.2 (14): «Zona peligrosa» mira lo que tienes por delante cada 2 s (Peligro.lua, Pg.MirarAdelante). En el juego, al
-- entrar corre 1 o 2 veces; el banco corre los temporizadores al instante y la contaba cientos de veces como «entrar»: va aparte.
local kbAdelante, nAdelante = 0, 0
local kbHora, nHora = 0, 0 -- (1.8.2 (7): «Su hora» anota un rato cada 15 s: Sh.Tic; igual, sale de «entrar»)
do
  local Pg = NS_OF("Alfa_Rutas") and NS_OF("Alfa_Rutas").Peligro
  local mira = Pg and Pg.MirarAdelante
  if mira then
    Pg.MirarAdelante = function(...)
      local k = collectgarbage("count")
      local r = mira(...)
      nAdelante = nAdelante + 1
      kbAdelante = kbAdelante + math.max(0, collectgarbage("count") - k)
      return r
    end
  end
end
do
  local Sh = AlfaNucleo and AlfaNucleo.SuHora
  local tic = Sh and Sh.Tic
  if tic then
    Sh.Tic = function(...)
      local k = collectgarbage("count")
      local r = tic(...)
      nHora = nHora + 1
      kbHora = kbHora + math.max(0, collectgarbage("count") - k)
      return r
    end
  end
end
-- 1.8.1: el bostezo de Lya mira dónde estás en cada latido (cada 60 s: en el juego no corre al entrar). El banco corre
-- unos 200 latidos seguidos al entrar y cada uno leía tu posición (unos 790 KB): va aparte, como las casillas.
local kbLatido, nLatido = 0, 0
do
  local Ce = NS_OF("Alfa_Lya") and NS_OF("Alfa_Lya").Cerebro
  local rev = Ce and Ce.RevisarQuieta
  if rev then
    Ce.RevisarQuieta = function(...)
      local k = collectgarbage("count")
      local r = rev(...)
      nLatido = nLatido + 1
      kbLatido = kbLatido + math.max(0, collectgarbage("count") - k)
      return r
    end
  end
end
local f = assert(io.open("tools/banco/paridad_carga.lua", "rb"))
local codigo = f:read("*a")
f:close()
assert(loadstring(codigo, "@paridad_carga.lua"))()
local e = CARGA_RESULTADO and CARGA_RESULTADO.entrar or {}
local ms, kb = (e.ms or 1e9) - msCasillas, (e.kbAsignados or 1e9) - kbCasillas - kbLatido - kbAdelante - kbHora
print(string.format("CARGA «Zona peligrosa» mirando adelante, cada 2 s en el juego: %d, %.0f KB", nAdelante, kbAdelante))
print(string.format("CARGA «Su hora», cada 15 s en el juego: %d, %.0f KB", nHora, kbHora))
print(string.format("CARGA latidos de Lya (el bostezo), cada 60 s en el juego: %d, %.0f KB", nLatido, kbLatido))
print(string.format("CARGA casillas de las bolsas, después de entrar: %.0f ms, %.0f KB", msCasillas, kbCasillas))
print(string.format("CARGA entrar: %.0f ms, %.0f KB asignados (la 1.4.6: %d ms, %d KB)", ms, kb, REF_MS, REF_KB))
print("CARGA paquetes: " .. table.concat(pidio, ", "))
-- 1.5.7 (integración): la caminata de la flecha al primer paso de la guía elegida al entrar.
-- Con las guías por caminos de verdad (equipo 9) la de un orco de 20 en Durotar (h/orco/3) sigue
-- donde terminó h/orco/2: «Completa una misión aquí» en la Sierra Espolón (5 527 yd en recta; antes,
-- Orgrimmar a 1 575 yd). Es correcto (h/orco/2 acaba aceptando esa misión ahí) y esa búsqueda es
-- trabajo repartido de la flecha (Senderos, unos ms por cuadro tras entrar), no «entrar»: subía la
-- medida de 518-540 ms (la 1.5.6) a 731-775 ms. El tiempo de entrar se mide sin lo que la flecha
-- pasa buscando (SenderosMedidas().ms, el mismo reloj del banco fiel) y aparte se revisa que ningún
-- pedazo de esa búsqueda pase del presupuesto por cuadro (PASO 2b). La memoria (PASO 1) sigue
-- contando todo, con la búsqueda.
local senderosMs, peorPedazo = 0, 0
do
  local V = AlfaNucleo and AlfaNucleo.Viaje
  local m = V and V.SenderosMedidas and V.SenderosMedidas()
  if m then
    senderosMs, peorPedazo = m.ms or 0, m.peorPedazo or 0
    print(string.format("SENDEROS: cargar %.0f ms, %d búsquedas, %d halladas, %d nodos, %.0f ms buscando, %d pedazos, el más largo %.1f ms", m.cargar or 0, m.buscadas, m.halladas, m.nodos, m.ms, m.pedazos, peorPedazo))
  end
  local u = m and m.ultima
  if u then print(string.format("SENDEROS última: mapa %d (%.0f, %.0f) -> (%.0f, %.0f), %.0f yd en línea recta, %s", u.mapa, u.x1, u.y1, u.x2, u.y2, math.sqrt((u.x2 - u.x1) ^ 2 + (u.y2 - u.y1) ^ 2), tostring(u.motivo or (u.yardas and string.format("%.0f yd", u.yardas))))) end
end
local msSinFlecha = ms - senderosMs
print(string.format("CARGA entrar sin la búsqueda de la flecha: %.0f ms (tope %.0f)", msSinFlecha, TOPE_MS))
-- El pedazo más largo de una búsqueda de Senderos: la flecha toma hasta 3 ms por cuadro (Senderos.lua,
-- MS) y cede antes de leer un pedazo del mapa si ya gastó la mitad; el tope es el cuadro entero de
-- trabajo de fondo de Alfa (N.Tarea.TOPE = 8 ms; medido sola: 4,0 ms). Esta escena corre sola
-- (SOLAS de prueba.py).
local TOPE_PEDAZO = 8

PASO("0. entrar elige la guía (como el juego) sin errores", function()
  REVISA(e.error == nil and #ERRORS == 0, "errores al entrar: " .. tostring(e.error or ERRORS[1]))
  REVISA(AlfaGuia and AlfaGuia.Actual() ~= nil, "al entrar no se eligió la guía (la medida no sería la del juego)")
end)

PASO("1. la memoria asignada al entrar no pasa de la de la 1.4.6", function()
  REVISA(kb <= TOPE_KB, string.format("entrar asignó %.0f KB (tope %d, la 1.4.6)", kb, TOPE_KB))
end)

PASO("2. el tiempo de entrar, con la holgura del banco", function()
  REVISA(msSinFlecha <= TOPE_MS, string.format("entrar tardó %.0f ms sin la búsqueda de la flecha (%.0f con ella; tope %.0f = la 1.4.6 x 1,6)", msSinFlecha, ms, TOPE_MS))
end)

PASO("2b. la búsqueda de la flecha al entrar va repartida: ningún pedazo pasa del presupuesto", function()
  REVISA(peorPedazo <= TOPE_PEDAZO, string.format("un pedazo de la búsqueda de la flecha tardó %.1f ms en un cuadro (tope %d)", peorPedazo, TOPE_PEDAZO))
end)

PASO("3. al entrar, ni los nodos de Recolección ni los índices al revés", function()
  local nodos = false
  for _, n in ipairs(pidio) do if n == "Alfa_Recoleccion_Nodos" then nodos = true end end
  REVISA(not nodos, "al entrar se cargaron los nodos de Recolección sin que nadie los pidiera")
  local AD = rawget(_G, "AlfaDatos")
  -- (1.5.6, R1: los índices vienen hechos en el paquete y están listos sin costar nada; lo que no
  -- debe pasar es armarlos en el juego: AD.IndicesArmados cuenta las misiones indexadas aquí)
  local armados = AD and (AD.IndicesArmados and AD.IndicesArmados() or (AD.IndicesListos and AD.IndicesListos() and 1)) or 0
  REVISA(armados == 0, "al entrar se armaron los índices al revés de los datos de Alfa (" .. tostring(armados) .. " misiones)")
end)

PRUEBA_FIN()
