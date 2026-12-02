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
local f = assert(io.open("tools/banco/paridad_carga.lua", "rb"))
local codigo = f:read("*a")
f:close()
assert(loadstring(codigo, "@paridad_carga.lua"))()
local e = CARGA_RESULTADO and CARGA_RESULTADO.entrar or {}
local ms, kb = e.ms or 1e9, e.kbAsignados or 1e9
print(string.format("CARGA entrar: %.0f ms, %.0f KB asignados (la 1.4.6: %d ms, %d KB)", ms, kb, REF_MS, REF_KB))
print("CARGA paquetes: " .. table.concat(pidio, ", "))
do
  local V = AlfaNucleo and AlfaNucleo.Viaje
  local m = V and V.SenderosMedidas and V.SenderosMedidas()
  if m then print(string.format("SENDEROS: cargar %.0f ms, %d búsquedas, %d halladas, %d nodos, %.0f ms buscando, %d pedazos", m.cargar or 0, m.buscadas, m.halladas, m.nodos, m.ms, m.pedazos)) end
  local u = m and m.ultima
  if u then print(string.format("SENDEROS última: mapa %d (%.0f, %.0f) -> (%.0f, %.0f), %.0f yd en línea recta, %s", u.mapa, u.x1, u.y1, u.x2, u.y2, math.sqrt((u.x2 - u.x1) ^ 2 + (u.y2 - u.y1) ^ 2), tostring(u.motivo or (u.yardas and string.format("%.0f yd", u.yardas))))) end
end

PASO("0. entrar elige la guía (como el juego) sin errores", function()
  REVISA(e.error == nil and #ERRORS == 0, "errores al entrar: " .. tostring(e.error or ERRORS[1]))
  REVISA(AlfaGuia and AlfaGuia.Actual() ~= nil, "al entrar no se eligió la guía (la medida no sería la del juego)")
end)

PASO("1. la memoria asignada al entrar no pasa de la de la 1.4.6", function()
  REVISA(kb <= TOPE_KB, string.format("entrar asignó %.0f KB (tope %d, la 1.4.6)", kb, TOPE_KB))
end)

PASO("2. el tiempo de entrar, con la holgura del banco", function()
  REVISA(ms <= TOPE_MS, string.format("entrar tardó %.0f ms (tope %.0f = la 1.4.6 x 1,6)", ms, TOPE_MS))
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
