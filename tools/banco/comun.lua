-- Ayudantes comunes de las pruebas del banco (1.4.1). Lo carga run.py en todas
-- las escenas, después del juego simulado (mock.lua, api.lua) y del barrido
-- del ratón (raton.lua). Una prueba nueva ya no copia su step/check/T:
--
--   PRUEBA_ENTRAR()            entra al juego: PLAYER_LOGIN, PLAYER_ENTERING_WORLD,
--                              relojes; sin intro, sin bienvenida pendiente, Lya a la vista
--   PASO(nombre, fn, ...)      corre un paso; un error de Lua o una REVISA fallida
--                              sale como «FALLA EN: <nombre>» con sus detalles
--   REVISA(cond, mensaje)      anota un fallo si cond es falso
--   TIEMPO(seg)                pasa el tiempo (reloj del juego, OnUpdate, relojes)
--   RATON_LIMPIO(momento)      REVISA que nada de Alfa tape el ratón sin verse
--   PRUEBA_FIN(nombre)         la línea final que lee tools/prueba.py
--
-- Plantilla: tools/banco/plantilla_prueba.lua (tools/nueva_version.py la copia).

local pasos = 0
local area = "prueba"

function PRUEBA_AREA(nombre) area = tostring(nombre or "prueba") end

function REVISA(cond, msg)
  if not cond then NOTE(area, tostring(msg)) end
  return cond and true or false
end

function PASO(nombre, fn, ...)
  pasos = pasos + 1
  local antes = #ERRORS
  local ok, e = xpcall(fn, debug.traceback, ...)
  if not ok then NOTE("paso " .. nombre, e) end
  if #ERRORS > antes then
    print("FALLA EN: " .. nombre)
    for i = antes + 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 900)) end
  end
  return #ERRORS == antes
end

function TIEMPO(seg) RATON_ADELANTAR(seg or 1) end
-- Solo el reloj del juego y los OnUpdate, sin correr los temporizadores (que el
-- banco corre todos al instante): para mirar algo que se va solo a su tiempo.
function TIEMPO_CORTO(seg) RATON_ADELANTAR(seg or 0.3, nil, true) end

function PRUEBA_ENTRAR()
  -- 1.5.0 (sin Polestar): sin el motor no hay Alfa.Hidden que tapar; lo oculto es de la base.
  if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
  FIRE_EVENT("PLAYER_LOGIN")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  RUN_TIMERS(10)
  local intro = rawget(_G, "AlfaIntro")
  if intro and intro:IsShown() then intro:Hide() end
  local B = rawget(_G, "AlfaBienvenida")
  if type(B) == "table" and B.Pendiente then B.Pendiente = function() return false end end
  local bv = rawget(_G, "AlfaBienvenidaVentana")
  if bv and bv.Hide then bv:Hide() end
  local Ly = NS_OF("Alfa_Lya")
  if Ly and Ly.UI and Ly.UI.Aplicar then Ly.UI.Aplicar() end
  RUN_TIMERS(5)
  print("errores al entrar:", #ERRORS)
  for i = 1, #ERRORS do print("   " .. tostring(ERRORS[i]):sub(1, 400)) end
end

function RATON_LIMPIO(momento)
  local p = RATON_BARRIDO(momento or "ahora")
  return REVISA(#p == 0, #p .. " problemas del ratón: " .. table.concat(p, " | ", 1, math.min(#p, 30)))
end

-- (n: los pasos de una escena vieja que los cuenta con su propio step(); sin él,
-- la línea decía «0 pasos» aunque la escena sí corría)
function PRUEBA_FIN(nombre, n)
  -- 1.5.6 (C4): con BANCO_PELEA=azar (api.lua), cuántas veces entró y salió de pelea.
  if rawget(_G, "PELEA_AZAR") then
    if PELEA_AZAR_FIN then PELEA_AZAR_FIN() end
    print(("PRUEBA: pelea al azar, %d entradas y salidas, %d avisos, %d bloqueos"):format(PELEA_CAMBIOS or 0,
      PELEA_AVISOS or 0, #(rawget(_G, "BLOQUEOS_BANCO") or {})))
  end
  print(("PRUEBA: %s, %d pasos, %d errores"):format(tostring(nombre or area), tonumber(n) or pasos, #ERRORS))
  print("errors: " .. #ERRORS)
end
-- 1.4.3 (calidad, tools/lenguas.py): el string.format del juego acepta huecos
-- con su posición («%2$d»), que usan las traducciones del motor en coreano y
-- chino; el Lua 5.1 del banco no. Solo con BANCO_FORMATO_POSICIONAL=1 (lo pone
-- tools/lenguas.py): las demás escenas siguen igual.
if os and os.getenv and os.getenv("BANCO_FORMATO_POSICIONAL") then
  local fmt = string.format
  local function posicional(f, ...)
    if type(f) ~= "string" or not f:find("%%%d+%$") then return fmt(f, ...) end
    local args = { ... }
    local out = f:gsub("%%(%d+)%$([-+ #0]*%d*%.?%d*[%a])", function(n, spec) return fmt("%" .. spec, args[tonumber(n)]) end)
    return out
  end
  string.format = posicional
  format = posicional
end

-- 1.5.0 (puente): el motor de guías propio simulado, para las pruebas que
-- antes simulaban el del motor (A.Engine). Lo que leen Hoy, Lya, La Jauría y
-- la Bienvenida por N.Guia (src/Alfa_Nucleo/Guia.lua):
--   local G = GUIA_FALSA({ id, titulo, pasos = { paso, ... }, vivo = i | nil,
--     indice = i, hechos = n, total = n, quiere = { [qid] = true }, lista = { ficha, ... } })
--   CON(_G, { AlfaGuia = G }, function() ... end)
-- paso = { texto, tipo, estado, metas = { { tipo, texto, estado, plegada } }, actual }
function GUIA_FALSA(o)
  o = o or {}
  local G = {}
  function G.Actual()
    if not o.id then return nil end
    return { id = o.id, titulo = o.titulo or o.id, total = o.total or #(o.pasos or {}) }
  end
  -- (como el de verdad, MotorPasos.lua: cada paso sabe su número, index)
  local function paso(i)
    local p = (o.pasos or {})[i]
    if type(p) == "table" and p.index == nil then p.index = i end
    return p
  end
  function G.PasoVivo()
    if not (o.id and o.vivo) then return nil end
    return o.vivo, paso(o.vivo)
  end
  function G.Vista(i) return paso(i) end
  function G.Indice() return o.indice or o.vivo end
  function G.Total() return o.total or #(o.pasos or {}) end
  function G.Avance()
    if not o.id then return 0, 0 end
    return o.hechos or 0, o.total or #(o.pasos or {})
  end
  function G.QuiereMision(q) return (o.quiere or {})[q] == true end
  function G.Lista() return o.lista or {} end
  G.datos = o
  return G
end

-- Cambia campos de una tabla mientras corre fn y los devuelve después
-- (CON_NADA quita el campo).
CON_NADA = {}
function CON(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do
    antes[k] = { v = rawget(t, k) }
    if v == CON_NADA then rawset(t, k, nil) else rawset(t, k, v) end
  end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e, 0) end
end

-- 1.5.0 (oleada 3, puente): los raros del motor si sigue cargado; si no, los
-- de Alfa con los nombres de antes (la tarjeta es AlfaBase.Tarjeta y el olfato,
-- AlfaRaros). Las pruebas viejas que leían ns.Rares usan esto.
function RAROS_MOTOR()
  local ns = NS_OF("Alfa")
  if type(ns.Rares) == "table" and ns.Rares.Toast then return ns.Rares end
  local B, R = rawget(_G, "AlfaBase"), rawget(_G, "AlfaRaros")
  local Tj = type(B) == "table" and B.Tarjeta or nil
  local t = {}
  if type(R) == "table" then t.FOUNDER, t.IsFounder, t.Nearby = R.FUNDADOR, R.EsFundador, R.Cerca end
  if Tj then
    t.Toast = setmetatable({ Show = Tj.Mostrar, Hide = Tj.Ocultar, Facts = Tj.Datos, Distance = Tj.Distancia,
      TargetMacro = Tj.Macro, Current = Tj.Actual }, { __index = function(_, k)
        if k == "frame" then return Tj.marco elseif k == "secure" then return Tj.seguro end
      end })
  end
  return t
end

-- 1.5.0 (oleada 3, D): una parte de una prueba vieja que probaba algo del motor que ya
-- no existe a propósito (Alfa sin Polestar). Se dice en la salida, con lo que lo cubre ahora
-- (docs/notas-1.5.0/oleada3-D.md, «Escenas retiradas»). Nunca para tapar un error de Alfa.
function CON_MOTOR() return PY_ADDON_EXISTS("Alfa_Codex") ~= "" end
function RETIRADO(que, cubre)
  print(("RETIRADO 1.5.0: %s%s"):format(tostring(que), cubre and (" (lo cubre: " .. tostring(cubre) .. ")") or ""))
end

-- 1.5.6 (R8): la posición del jugador una vez por cuadro (motor/Alfa/Base/Cliente.lua,
-- N.MiPosicion) y UnitPosition afuera de instancias. En el banco las escenas mueven al
-- jugador sin mover NOW, así que está apagado salvo BANCO_POSICION_CUADRO (global o
-- variable de entorno). Quien lo prenda avanza NOW en cada cuadro.
if os and os.getenv and os.getenv("BANCO_POSICION_CUADRO") then BANCO_POSICION_CUADRO = true end
