-- Prueba de la 1.8.9 (mejoras 2 y 9): lo que el guardado dice trae su botón.
--
-- revisar.py avisaba: «Alfa tiene N cosas que el juego no puede guardar ... Escribe /alfa errores para copiarlas»
-- mandaba a escribir un comando en el chat; y «Alfa no vio 12 min de juego ... se cayó, se cerró a la fuerza...» era
-- una línea de chat con palabras técnicas y sin salida. Ahora cada uno es un aviso con su botón:
--   «Ver las fallas» abre /alfa errores (N.VerErrores) y «Ver qué pasó» abre el punto «¿Se guardó tu última salida?».
-- KPI: avisos del guardado sin botón 2 -> 0.
PRUEBA_AREA("1.8.9 guardado con botón")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local G = N.Guardado

local avisos = {}
local avisoAntes = K.Aviso
K.Aviso = function(o)
  if type(o) == "table" and tostring(o.id or ""):find("^nucleo%.guardado") then avisos[#avisos + 1] = o end
  return avisoAntes(o)
end
local chat = {}
local imprimir = N.Imprimir
N.Imprimir = function(t, ...) chat[#chat + 1] = tostring(t) return imprimir(t, ...) end

local function accion(o, texto)
  for _, a in ipairs(o and o.acciones or {}) do if a.texto == texto then return a end end
  return nil
end

PASO("1. Con cosas que no se pueden guardar: un aviso con «Ver las fallas»", function()
  local revisar = N.RevisarGuardado
  N.RevisarGuardado = function() return { problemas = { { tipo = "función", ruta = "AlfaDB.x" }, { tipo = "marco", ruta = "AlfaDB.y" } }, valores = 10, total = 2048 } end
  local abierto
  local ver = N.VerErrores
  N.VerErrores = function(como) abierto = como or true end
  G.Contar()
  N.RevisarGuardado = revisar
  local o = avisos[#avisos]
  REVISA(o and o.id == "nucleo.guardadoProblemas", "no salió el aviso de lo que no se puede guardar")
  local a = accion(o, "Ver las fallas")
  REVISA(a ~= nil, "el aviso no trae «Ver las fallas»")
  if a then a.alClic() end
  REVISA(abierto ~= nil, "«Ver las fallas» no abrió la lista de fallas")
  REVISA(not (o and o.texto or ""):find("/alfa errores", 1, true), "el aviso sigue mandando a escribir /alfa errores")
  for _, c in ipairs(chat) do REVISA(not c:find("/alfa errores", 1, true), "el chat sigue mandando a escribir /alfa errores: " .. c) end
  N.VerErrores = ver
end)

PASO("2. Si se perdió lo jugado: un aviso con «Ver qué pasó», no una línea de chat", function()
  local antes = #chat
  G.AvisarPerdido()
  local o = avisos[#avisos]
  REVISA(o and o.id == "nucleo.guardadoPerdido", "no salió el aviso de lo perdido")
  REVISA(#chat == antes, "además salió una línea de chat con lo mismo")
  local a = accion(o, "Ver qué pasó")
  REVISA(a ~= nil, "el aviso no trae «Ver qué pasó»")
  local pedido
  AlfaConfirmar = type(AlfaConfirmar) == "table" and AlfaConfirmar or {}
  local abrir = AlfaConfirmar.Abrir
  AlfaConfirmar.Abrir = function(id) pedido = id end
  if a then a.alClic() end
  AlfaConfirmar.Abrir = abrir
  REVISA(pedido == "guardado", "«Ver qué pasó» no abrió el punto del guardado: " .. tostring(pedido))
  for _, x in ipairs({ o and o.titulo, o and o.texto }) do
    REVISA(N.Letras == nil or N.Letras(x) <= 200, "un texto pasa de 200 letras")
    REVISA(not x:find("/reload", 1, true) and not x:find("Lua", 1, true), "el texto tiene palabras técnicas: " .. x)
  end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
