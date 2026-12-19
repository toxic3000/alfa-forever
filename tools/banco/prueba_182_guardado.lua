-- Prueba de la 1.8.2 (mejora 34): lo guardado, más liviano.
--
-- Lo que pesaba en los archivos de Toxic (tools/leer_juego.py, 19/12/2026): 777 KB, de ellos 182 KB la copia de la
-- limpieza (AlfaRespaldosDB.limpieza) y 74 KB las historias de Lya.
--   A. la copia se borra sola a los 14 días (desde la 1.5.6), pero sin decir nada: ahora avisa UNA vez en sus últimos
--      3 días, mientras «/alfa limpieza volver» aún la regresa; y solo si guarda algo que «volver» regresa;
--   B. las historias de Lya guardan solo las de los últimos 30 días (la última vez que viste la misión), también si
--      no tomas misiones nuevas.
-- Falla con la 1.8.1: no hay aviso antes y la historia de hace 40 días se queda.
PRUEBA_AREA("1.8.2 guardado")
local format = string.format
local N = AlfaNucleo
local DIA = 86400
local ahora = time() -- (la copia cuenta con time(); Lya con GetServerTime(), que en el banco es otro día)
local ahoraLya = (GetServerTime and GetServerTime()) or ahora

-- Antes de entrar: la copia de la limpieza con lo de la cuenta (vence en 2 días) y dos historias de Lya.
local db = N.ArchivoRespaldos and N.ArchivoRespaldos() or AlfaRespaldosDB
REVISA(type(db) == "table", "no encontré el archivo de los respaldos")
db.limpieza = { t = ahora - 12 * DIA, hasta = ahora + 2 * DIA, v = "1.5.6", cuenta = { names = { [1] = "x" } }, pj = {} }
local lya = N.Datos("lya")
lya.historias = { v = 2, l = "esMX", zonas = {}, q = {
  [90001] = { t = "Una de hace 40 días", u = ahoraLya - 40 * DIA, a = ahoraLya - 41 * DIA },
  [90002] = { t = "Una de hace 5 días", u = ahoraLya - 5 * DIA, a = ahoraLya - 6 * DIA },
} }

-- Los avisos que salen (por su id)
local avisos = {}
local K = N.Kit
local aviso = K.Aviso
K.Aviso = function(o, ...)
  if type(o) == "table" and o.id then avisos[o.id] = (avisos[o.id] or 0) + 1 avisos.ultimo = o end
  return aviso(o, ...)
end

PRUEBA_ENTRAR()
TIEMPO(3)

local Li = NS_OF("Alfa_Comodidades").Limpieza
PASO("A. la copia de la limpieza avisa una vez antes de irse", function()
  print(format("GUARDADO A: avisos de la copia al entrar: %d", avisos["comodidades.limpieza"] or 0))
  REVISA((avisos["comodidades.limpieza"] or 0) == 1, "la copia de la limpieza se va sin avisar antes")
  local o = avisos.ultimo
  if (avisos["comodidades.limpieza"] or 0) > 0 and o then
    REVISA(type(o.texto) == "string" and o.texto:find("/alfa limpieza volver", 1, true), "el aviso no dice cómo regresarla")
    REVISA(o.texto:find(date("%d/%m/%Y", ahora + 2 * DIA), 1, true), "el aviso no dice el día: " .. tostring(o.texto))
  end
  REVISA(Li and Li.Respaldo(), "la copia se borró antes de su día")
  -- (otra entrada: ya avisó)
  if Li and Li.AvisarAntes then
    REVISA(Li.AvisarAntes() == false, "volvió a avisar en la siguiente entrada")
  end
  -- hasta ese día la regresa su botón (y «/alfa limpieza volver»)
  local base = N.BaseAjustes and N.BaseAjustes()
  if type(base) == "table" then base.names = nil end
  local boton = o and o.acciones and o.acciones[1]
  REVISA(boton and type(boton.alClic) == "function", "el aviso no trae el botón para regresarlos")
  if boton and boton.alClic then boton.alClic() end
  REVISA(type(base) == "table" and base.names ~= nil, "el botón del aviso no regresó lo de la copia")
end)

PASO("A. una copia con solo lo de Lya o la manada (que «volver» no regresa) se va callada", function()
  if not (Li and Li.AvisarAntes) then REVISA(false, "falta Li.AvisarAntes") return end
  db.limpieza = { t = ahora - 12 * DIA, hasta = ahora + 1 * DIA, v = "1.7.7", cuenta = {}, pj = {},
    nucleo = { ["lya.historias"] = { q = {} } } }
  REVISA(Li.AvisarAntes() == false, "avisó de una copia que «volver» no regresa")
  -- (y a su día, se va: como desde la 1.5.6)
  db.limpieza.hasta = ahora - 60
  REVISA(Li.Caducar() == true and db.limpieza == nil, "la copia vencida no se borró")
end)

PASO("B. las historias de Lya: solo los últimos 30 días", function()
  local q = N.Datos("lya").historias.q
  print(format("GUARDADO B: la de hace 40 días: %s; la de hace 5: %s", tostring(q[90001] ~= nil), tostring(q[90002] ~= nil)))
  REVISA(q[90001] == nil, "la historia de hace 40 días se quedó en tus archivos")
  REVISA(q[90002] ~= nil, "se fue la historia de hace 5 días")
end)

K.Aviso = aviso
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
