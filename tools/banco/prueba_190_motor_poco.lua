-- Prueba de la 1.9.0 (batería, un hueco del tablero): lo del motor que casi ninguna escena nombraba.
--
-- El tablero (tools/cobertura.py) decía «poco probado» de motor/Core, motor/Quests y motor/Rares: cada una es un solo archivo
-- (Reemplazos.lua, PartyChat.lua, Toast.lua), pero por ahí pasa el cambio de ventanas del motor a las de Alfa, la línea de
-- misiones en tu chat y la tarjeta de un raro. Aquí se juegan sus caminos malos:
--   Reemplazos: una clave que no existe, una función que no es función, una ventana que truena (el error se anota y nada se
--               queda sin abrir), las activas en orden y quitar un reemplazo;
--   PartyChat:  los objetivos que no caben se cortan en «…» (nunca pasan de 255 letras), sin objetivos no hay línea, el título
--               de una misión en secreto no truena y nadie «tiene Alfa» sin grupo;
--   Toast:      la tarjeta de un raro con nombre normal, con nombre en secreto y con un tesoro, sin errores; la macro de
--               «Seleccionarlo» no sale con un nombre secreto o con letras de control y cabe en 255.
PRUEBA_AREA("1.9.0 lo del motor que nadie nombraba")
PRUEBA_ENTRAR()
local B = AlfaBase
local N = AlfaNucleo
local Rz, Cg, Tr = B.Reemplazos, B.ChatGrupo, B.Tarjeta

-- (Alfa ya toma casi todas las ventanas del motor: la prueba usa SHOW_IMPORT, que nadie toma, y lo deja como estaba)
local CLAVE = "SHOW_IMPORT"

PASO("Reemplazos: lo que sale mal", function()
  REVISA(type(Rz) == "table", "no existe AlfaBase.Reemplazos")
  REVISA(Rz.Reemplazo(CLAVE) == nil, "la escena supone que nadie toma " .. CLAVE)
  local ok, por = Rz.Reemplazar("NO_EXISTE", function() end)
  REVISA(ok == false and type(por) == "string" and por:find("NO_EXISTE", 1, true), "una clave que no existe debía decir cuál: " .. tostring(por))
  ok = Rz.Reemplazar(CLAVE, "no soy una función")
  REVISA(ok == false, "una «función» que no es función se aceptó")
  ok = Rz.Reemplazar(CLAVE, function() end, "tampoco")
  REVISA(ok == false, "un «visible» que no es función se aceptó")
  REVISA(Rz.Reemplazo(CLAVE) == nil, "los intentos malos dejaron algo tomado")
end)

PASO("Reemplazos: una ventana que truena se anota y no se queda sin abrir", function()
  local llamadas = 0
  local ok = Rz.Reemplazar(CLAVE, function() llamadas = llamadas + 1 error("la ventana de prueba truena") end, function() return true end)
  REVISA(ok == true, "no dejó reemplazar " .. CLAVE)
  REVISA(Rz.Visible(CLAVE) == true, "Visible no dice lo que dice su función")
  local antes = #ERRORS
  REVISA(Rz.Llamar(CLAVE, {}) == false and llamadas == 1, "la que truena debía devolver false (para que salga la del motor)")
  -- (la falla se anota a propósito: el banco la cuenta como error; se quita para no ensuciar la escena)
  for i = #ERRORS, antes + 1, -1 do
    REVISA(tostring(ERRORS[i]):find("la ventana de prueba truena", 1, true), "otro error al llamar: " .. tostring(ERRORS[i]))
    table.remove(ERRORS, i)
  end
  REVISA(Rz.Llamar("CLAVE_SIN_TOMAR", {}) == false, "llamar a una clave sin tomar debía ser false")
  local act, ordenada, esta = Rz.Activas(), true, false
  for i = 1, #act do
    if act[i] == CLAVE then esta = true end
    if i > 1 and act[i - 1] > act[i] then ordenada = false end
  end
  REVISA(esta and ordenada, "Activas debe traer la tomada y en orden")
  Rz.Reemplazar(CLAVE, function() end)
  REVISA(Rz.Visible(CLAVE) == false, "sin función de «visible» debía decir false")
  Rz.Reemplazar(CLAVE, nil)
  REVISA(Rz.Reemplazo(CLAVE) == nil and Rz.Visible(CLAVE) == nil, "quitar el reemplazo no lo soltó")
end)

PASO("Reemplazos: qué tarjeta atiende cada aviso del motor", function()
  REVISA(Rz.TipoDeAviso({ update = true }) == "UPDATE_CARD", "update")
  REVISA(Rz.TipoDeAviso({ dungeon = true }) == "DUNGEON_TOAST", "dungeon")
  REVISA(Rz.TipoDeAviso({ kind = "levelUp" }) == "SPELL_CARDS" and Rz.TipoDeAviso({ kind = "oldRanks" }) == "SPELL_CARDS", "hechizos")
  REVISA(Rz.TipoDeAviso({ kind = "class" }) == "CLASS_TOAST", "clase")
  REVISA(Rz.Aviso(nil) == false and Rz.Aviso("texto") == false, "un aviso que no es tabla debía devolver false")
end)

PASO("PartyChat: los objetivos que no caben se cortan, nunca pasan de 255", function()
  REVISA(type(Cg) == "table", "no existe AlfaBase.ChatGrupo")
  REVISA(Cg.LineaObjetivos("[Misión]", {}) == nil, "sin objetivos no debía haber línea")
  local corto = Cg.LineaObjetivos("[Misión]", { "Pieles 5/5", "Lobos 8/8" })
  REVISA(corto and corto:find("Pieles 5/5", 1, true) and corto:find("Lobos 8/8", 1, true), "con espacio debían ir los dos: " .. tostring(corto))
  local muchos = {}
  for i = 1, 40 do muchos[i] = "Objetivo muy largo número " .. i .. " " .. i .. "/" .. i end
  local largo = Cg.LineaObjetivos("[Una misión con un título largo]", muchos)
  REVISA(largo and #largo <= 255, "la línea larga mide " .. tostring(largo and #largo))
  REVISA(largo and largo:find("…", 1, true) or largo and largo:find("...", 1, true), "debía acabar en puntos cuando no caben todos: " .. tostring(largo and largo:sub(-30)))
  local un = Cg.LineaObjetivos("[M]", { string.rep("x", 400) })
  REVISA(un and #un <= 255, "un solo objetivo enorme debía recortarse: " .. tostring(un and #un))
  REVISA(Cg.LineaObjetivos(string.rep("T", 300), { "a" }) == nil, "con el título más largo que la línea no debía haber nada")
end)

PASO("PartyChat: el título secreto no truena y sin grupo nadie «tiene Alfa»", function()
  local antes = #ERRORS
  local ok, e = pcall(function()
    local t = Cg.Enlace(12345)
    REVISA(t == nil or type(t) == "string", "el enlace de una misión sin título debía ser texto o nada")
  end)
  REVISA(ok, "Enlace truena: " .. tostring(e))
  local oke, ee = pcall(function() CON(N.Cliente, { TituloMision = function() return SECRETO("Título secreto") end }, function()
    local r = Cg.Enlace(12346)
    REVISA(r == nil or not (N.Secreto and N.Secreto(r)), "un título secreto no puede salir como texto")
  end) end)
  REVISA(oke, "con un título secreto truena: " .. tostring(ee))
  REVISA(Cg.TodosConAlfa() == false, "sin grupo, «todos tienen Alfa» debía ser false")
  REVISA(#ERRORS == antes, "errores nuevos de Lua en PartyChat")
end)

PASO("Toast: la tarjeta de un raro con nombre normal, secreto y de tesoro", function()
  REVISA(type(Tr) == "table" and type(Tr.Mostrar) == "function", "no existe AlfaBase.Tarjeta")
  local normal = { kind = "elite", name = "Mordedor", level = 12, levelMax = 14, zone = "Elwynn", yards = 85, elite = true, guid = "Creature-0-0-0-0-1234-0" }
  REVISA(Tr.Datos(normal):find("Nivel 12", 1, true) or Tr.Datos(normal):find("12", 1, true), "los datos no dicen el nivel: " .. Tr.Datos(normal))
  REVISA(Tr.Distancia(normal) ~= nil, "con yardas debía decir la distancia")
  REVISA(Tr.Distancia({ kind = "elite" }) == nil, "sin distancia ni vista debía devolver nil")
  REVISA(Tr.Distancia({ kind = "elite", inSight = true }) ~= nil, "a la vista debía decirlo")
  local m = Tr.Macro(normal)
  REVISA(m == nil or #m <= 255, "la macro pasa de 255 letras: " .. tostring(m and #m))
  local secreto = { kind = "elite", name = SECRETO("Nombre secreto"), level = 12, zone = "Elwynn", guid = "Creature-0-0-0-0-1235-0" }
  REVISA(Tr.Macro(secreto) == nil, "con el nombre en secreto no debía armar una macro de «Seleccionarlo»")
  local raro = { kind = "elite", name = "Mal\nNombre", level = 12, zone = "Elwynn", guid = "Creature-0-0-0-0-1236-0" }
  REVISA(Tr.Macro(raro) == nil, "con letras de control en el nombre no debía armar la macro")
  local antes = #ERRORS
  for _, a in ipairs({ normal, secreto, { kind = "treasure", name = "Cofre viejo", zone = "Elwynn", spawnYards = 120 } }) do
    local ok, e = pcall(Tr.Mostrar, a)
    REVISA(ok, "Mostrar truena: " .. tostring(e))
    TIEMPO(1)
    Tr.Ocultar()
    TIEMPO(1)
  end
  REVISA(#ERRORS == antes, (#ERRORS - antes) .. " errores de Lua al mostrar las tarjetas")
end)

PASO("Toast: en pelea la tarjeta sale y se va sin armar nada protegido", function()
  local enPelea = true
  local ic, ua = rawget(_G, "InCombatLockdown"), rawget(_G, "UnitAffectingCombat")
  InCombatLockdown = function() return enPelea end
  UnitAffectingCombat = function(u) return u == "player" and enPelea end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  local antes = #ERRORS
  local ok, e = pcall(Tr.Mostrar, { kind = "elite", name = "Mordedor", level = 12, zone = "Elwynn", guid = "Creature-0-0-0-0-1237-0" })
  REVISA(ok, "Mostrar en pelea truena: " .. tostring(e))
  TIEMPO(2)
  Tr.Ocultar()
  enPelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  InCombatLockdown, UnitAffectingCombat = ic, ua
  TIEMPO(2)
  REVISA(#ERRORS == antes, "errores de Lua con la tarjeta en pelea")
  local b = rawget(_G, "BLOQUEOS_BANCO") or {}
  REVISA(#b == 0, #b .. " acciones que el juego bloquearía con la tarjeta de un raro en pelea")
  RATON_LIMPIO("al final")
end)
PRUEBA_FIN()
