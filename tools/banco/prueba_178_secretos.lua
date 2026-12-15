-- banco: BANCO_FUENTES=1
-- Prueba de la 1.7.8: los secretos de las mazmorras.
--
-- Qué reportó el jugador (guerrero 37, solo, dentro de una mazmorra de Forever):
--   «Interface/AddOns/Alfa_Nucleo/DatosPropios.lua:3646: attempt to compare local 's' (a secret
--   string value, while execution tainted by 'Alfa_Nucleo')», pila 3646 (texto) <- 3659 (el globo de
--   un PNJ, C_TooltipInfo.GetHyperlink) <- 3675 (delJuego "pnj") <- 3745 (la cola de nombres).
-- Dentro de una mazmorra el juego da en secreto el nombre de las criaturas y las líneas de sus
-- cuadros. El ayudante texto(s) comparaba `s ~= ""` ANTES de preguntar N.Secreto(s).
--
-- Tres partes:
--   1. El código que corre (BANCO_FUENTES=1: el de este build): ningún «usar antes de preguntar si
--      es secreto» en una misma línea. Lua 5.1 no truena con `s ~= ""` si s es un secreto del banco
--      (tipos distintos), así que se lee el código; tools/trampas.py lo busca en toda la función.
--      Los archivos del núcleo y de la base fallan; los de otras áreas salen como AVISO.
--   2. Dentro de una mazmorra como la del juego (MAZMORRA_SECRETA de comun.lua): pedir el nombre
--      de un PNJ no truena, nunca da un secreto, no repregunta al servidor en cada vuelta y lo
--      vuelve a intentar al salir de la mazmorra.
--   3. Un rato dentro con los nombres en secreto: blanco, ratón, placas, jefe, gritos, /alfa datos.
PRUEBA_AREA("1.7.8 secretos")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local AD = rawget(_G, "AlfaDatos")

---------------------------------------------------------------------------
-- 1. Leer el código que corre
---------------------------------------------------------------------------
local MIOS = { "^Alfa_Nucleo/", "^Alfa/Base/" }
local function mio(p) for _, m in ipairs(MIOS) do if p:find(m) then return true end end return false end
local function escapar(s) return (s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")) end
-- Las preguntas por el secreto (como en tools/trampas.py).
local PREGUNTAS = { "N%.Secreto", "U%.Secreto", "M%.Secreto", "Cl%.Secreto", "C%.Secreto", "issecretvalue", "esSecreto",
  "secreto", "N%.Leer", "N%.LeerNumero", "U%.Leer" }
local function sinComentario(l)
  local i = l:find("%-%-")
  if i then l = l:sub(1, i - 1) end
  return l
end
-- ¿`var` se usa en `pre` de un modo que truena con un secreto? (compararlo con algo que no es nil,
-- medirlo, llamarle un método, usarlo de llave)
local function usa(pre, var)
  local v = escapar(var)
  local desde = 1
  while true do
    local a, b = pre:find(v, desde)
    if not a then return nil end
    desde = b + 1
    local antes = a > 1 and pre:sub(a - 1, a - 1) or " "
    local despues = pre:sub(b + 1, b + 1)
    if not antes:match("[%w_%.:]") and not despues:match("[%w_]") then
      local resto = pre:sub(b + 1)
      local izq = pre:sub(1, a - 1)
      if resto:match("^%s*[~=<>]=?") and not resto:match("^%s*[~=]=%s*nil%f[^%w_]") and not resto:match("^%s*=[^=]") then return "compara" end
      if izq:match("[~=<>]=?%s*$") and not izq:match("nil%s*[~=]=%s*$") and not izq:match("[^~=<>]=%s*$") then return "compara" end
      if izq:match("#%s*$") then return "mide" end
      if resto:match("^%s*:%s*[%w_]+%s*%(") then return "método" end
      if izq:match("%[%s*$") and resto:match("^%s*%]") then return "llave" end
    end
  end
end
local hallazgos, avisos = {}, {}
local function revisarArchivo(p, texto)
  local n = 0
  for crudo in (texto .. "\n"):gmatch("([^\n]*)\n") do
    n = n + 1
    local l = sinComentario(crudo:gsub("\r$", ""))
    if not crudo:find("trampa: ok", 1, true) then
      for _, q in ipairs(PREGUNTAS) do
        local desde = 1
        while true do
          local a, b, var = l:find("%f[%w_%.]" .. q .. "%s*%(%s*([%a_][%w_%.]*)%s*[,%)]", desde)
          if not a then break end
          desde = b + 1
          local que = usa(l:sub(1, a - 1), var)
          if que then
            local linea = ("%s:%d: «%s» (%s) antes de preguntar si es secreto  |  %s"):format(p, n, var, que, (l:gsub("^%s+", "")):sub(1, 140))
            if mio(p) then hallazgos[#hallazgos + 1] = linea else avisos[#avisos + 1] = linea end
            break
          end
        end
      end
    end
  end
end

PASO("el código que corre pregunta el secreto primero", function()
  if not REVISA(type(FUENTES_CARGADAS) == "table", "el banco no guardó el código (falta «-- banco: BANCO_FUENTES=1»)") then return end
  local nombres = {}
  for p in pairs(FUENTES_CARGADAS) do nombres[#nombres + 1] = p end
  table.sort(nombres)
  REVISA(#nombres > 100, "el banco guardó muy pocos archivos: " .. #nombres)
  REVISA(FUENTES_CARGADAS["Alfa_Nucleo/DatosPropios.lua"] ~= nil, "no está Alfa_Nucleo/DatosPropios.lua entre lo cargado")
  for _, p in ipairs(nombres) do revisarArchivo(p, FUENTES_CARGADAS[p]) end
  print(("PRUEBA: %d archivos leídos, %d del núcleo y la base mal, %d avisos de otras áreas"):format(#nombres, #hallazgos, #avisos))
  for _, l in ipairs(avisos) do print("AVISO secreto: " .. l) end
  REVISA(#hallazgos == 0, #hallazgos .. " usos antes de preguntar si es secreto: " .. table.concat(hallazgos, " || "))
  -- (el error real, en concreto)
  local dp = FUENTES_CARGADAS["Alfa_Nucleo/DatosPropios.lua"] or ""
  REVISA(not dp:find('type%(s%) == "string" and s ~= "" and not N%.Secreto%(s%)'),
    "DatosPropios.lua: texto(s) compara s ~= \"\" antes de N.Secreto(s) (el error de la mazmorra)")
end)

-- El detector mismo: lo malo sale y lo bueno no.
PASO("el detector distingue el orden", function()
  local antes = #hallazgos
  revisarArchivo("Alfa_Nucleo/Falso.lua", table.concat({
    'local function a(s) if type(s) == "string" and s ~= "" and not N.Secreto(s) then return s end end',
    'local function b(s) if N.Secreto(s) or type(s) ~= "string" or s == "" then return nil end return s end',
    'local function c(v) if v == nil or issecretvalue(v) then return nil end return v end',
    'local function d(t) if #t > 3 and not secreto(t) then return t end end',
    'local function e(x) return x:lower() .. (N.Leer(x) or "") end',
  }, "\n"))
  local nuevos = #hallazgos - antes
  REVISA(nuevos == 3, "el detector halló " .. nuevos .. " de 3 (a, d, e)")
  for i = #hallazgos, antes + 1, -1 do hallazgos[i] = nil end
end)

---------------------------------------------------------------------------
-- 2. El nombre de un PNJ dentro de una mazmorra
---------------------------------------------------------------------------
local m
local oidos = {}
PASO("entrar a la mazmorra", function()
  if not REVISA(type(AD) == "table" and type(AD.Nombre) == "function", "no existe AlfaDatos.Nombre") then return end
  AD.AlNombre(function(tipo, id, nombre) oidos[#oidos + 1] = { tipo, id, nombre } end)
  m = MAZMORRA_SECRETA({ nombre = "El Salón de Señores Feudales", enemigo = "Señor feudal" })
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(1)
end)

PASO("el nombre de un PNJ en secreto no truena ni sale secreto", function()
  if not m then return end
  local ok, s = pcall(AD.Nombre, "pnj", 4400001)
  REVISA(ok, "AlfaDatos.Nombre truena dentro de la mazmorra: " .. tostring(s))
  REVISA(ok and s == nil, "dentro de la mazmorra el nombre debía ser nil (el juego lo da en secreto), no " .. tostring(s))
  REVISA(not issecretvalue(s), "AlfaDatos.Nombre devolvió un secreto")
end)

PASO("la cola de nombres no truena y no repregunta", function()
  if not m then return end
  local antes = #m.lineas
  local ok, e = pcall(AD.PedirNombre, "pnj", 4400002)
  REVISA(ok, "PedirNombre truena: " .. tostring(e))
  TIEMPO(1) TIEMPO(1) TIEMPO(1) TIEMPO(1) TIEMPO(1)
  local pedidos = 0
  for i = antes + 1, #m.lineas do
    if m.lineas[i][1] == "GetHyperlink" and tostring(m.lineas[i][2]):find("%-4400002%-") then pedidos = pedidos + 1 end
  end
  -- (1.7.9: dentro de una mazmorra que ya dio un globo en secreto, ni esa vez: espera a la pantalla de carga)
  REVISA(pedidos <= 1, "el globo del PNJ 4400002 se pidió " .. pedidos .. " veces dentro (una basta: la respuesta es otro secreto)")
  -- (y pedir su nombre otra vez dentro tampoco vuelve a mirar el globo)
  local antes2 = #m.lineas
  AD.Nombre("pnj", 4400002)
  REVISA(#m.lineas == antes2, "AlfaDatos.Nombre volvió a mirar el globo de un PNJ que ya llegó en secreto")
  REVISA(AD.NombrePendiente("pnj", 4400002), "el PNJ que llegó en secreto debía seguir pendiente (para cuando salgas)")
  for _, o in ipairs(oidos) do REVISA(not issecretvalue(o[3]), "AlNombre avisó un nombre secreto") end
end)

PASO("al salir de la mazmorra lo vuelve a intentar", function()
  if not m then return end
  m.Salir()
  -- (afuera el juego ya da el nombre)
  local T = rawget(_G, "C_TooltipInfo") or {}
  rawset(_G, "C_TooltipInfo", T)
  local viejo = T.GetHyperlink
  T.GetHyperlink = function(enlace)
    local id = tostring(enlace):match("%-(%d+)%-%d+$")
    return { lines = { { leftText = "Señor feudal " .. tostring(id) } } }
  end
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  -- (la cola va de AD.PNJ_POR_SEGUNDO en AD.PNJ_POR_SEGUNDO: al entrar, otros módulos también piden nombres)
  for _ = 1, 30 do TIEMPO(1) if AD.PnjEnCola() == 0 then break end end
  local oyo = false
  for _, o in ipairs(oidos) do if o[1] == "pnj" and o[2] == 4400002 and o[3] == "Señor feudal 4400002" then oyo = true end end
  REVISA(oyo, "al salir de la mazmorra el nombre del PNJ 4400002 no llegó")
  REVISA(type(AD.PnjAparcados) ~= "function" or #AD.PnjAparcados() == 0, "quedaron PNJ esperando al salir")
  REVISA(AD.Nombre("pnj", 4400001) == "Señor feudal 4400001", "afuera AlfaDatos.Nombre debía leer el globo")
  T.GetHyperlink = viejo
end)

-- (revisión) Afuera de una instancia un globo secreto suelto no espera a la siguiente pantalla de
-- carga: se vuelve a intentar como un globo vacío y el nombre llega sin recargar.
PASO("afuera, un secreto suelto se vuelve a intentar", function()
  local T = rawget(_G, "C_TooltipInfo") or {}
  rawset(_G, "C_TooltipInfo", T)
  local viejo = T.GetHyperlink
  local veces = 0
  T.GetHyperlink = function(enlace)
    local id = tostring(enlace):match("%-(%d+)%-%d+$")
    if id == "4400009" then
      veces = veces + 1
      if veces == 1 then return { lines = { { leftText = SECRETO("Lobo gris") } } } end
    end
    return { lines = { { leftText = "Lobo gris " .. tostring(id) } } }
  end
  REVISA(AD.Nombre("pnj", 4400009) == nil, "el primer globo era secreto: el nombre debía ser nil")
  AD.PedirNombre("pnj", 4400009)
  for _ = 1, 10 do TIEMPO(1) if AD.PnjEnCola() == 0 then break end end
  local oyo = false
  for _, o in ipairs(oidos) do if o[1] == "pnj" and o[2] == 4400009 and o[3] == "Lobo gris 4400009" then oyo = true end end
  REVISA(oyo, "afuera de una instancia el PNJ con un globo secreto se quedó esperando una pantalla de carga")
  REVISA(type(AD.PnjAparcados) ~= "function" or #AD.PnjAparcados() == 0, "afuera de una instancia no se debía apartar a nadie")
  T.GetHyperlink = viejo
end)

---------------------------------------------------------------------------
-- 3. Un rato dentro con los nombres en secreto
---------------------------------------------------------------------------
PASO("un rato dentro: blanco, ratón, placas, jefe y gritos en secreto", function()
  local m2 = MAZMORRA_SECRETA({ nombre = "El Reposo de Yunquemar", enemigo = "Guardián de Yunquemar", zona = true, guid = true })
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(1)
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  FIRE_EVENT("UPDATE_MOUSEOVER_UNIT")
  FIRE_EVENT("NAME_PLATE_UNIT_ADDED", "nameplate1")
  FIRE_EVENT("UNIT_TARGET", "player")
  FIRE_EVENT("ZONE_CHANGED")
  FIRE_EVENT("ZONE_CHANGED_INDOORS")
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  FIRE_EVENT("ENCOUNTER_START", SECRETO(3001), SECRETO("Guardián de Yunquemar"), 1, 5)
  FIRE_EVENT("CHAT_MSG_MONSTER_YELL", SECRETO("¡Nadie pasa!"), SECRETO("Guardián de Yunquemar"))
  FIRE_EVENT("CHAT_MSG_MONSTER_SAY", SECRETO("Fuera de aquí."), SECRETO("Guardián de Yunquemar"))
  FIRE_EVENT("CHAT_MSG_MONSTER_EMOTE", SECRETO("%s se enfurece."), SECRETO("Guardián de Yunquemar"))
  TIEMPO(2)
  FIRE_EVENT("ENCOUNTER_END", SECRETO(3001), SECRETO("Guardián de Yunquemar"), 1, 5, SECRETO(1))
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(2)
  if AD and AD.RevisarBlanco then
    local ok, e = pcall(AD.RevisarBlanco)
    REVISA(ok, "/alfa datos truena con el blanco en secreto: " .. tostring(e))
  end
  -- (los comandos que leen la zona, el blanco y los raros, con todo en secreto)
  local fn = SlashCmdList and (SlashCmdList.ALFA or SlashCmdList["ALFA"])
  if REVISA(type(fn) == "function", "no existe /alfa") then
    for _, c in ipairs({ "where", "datos", "errores", "rendimiento" }) do
      local ok, e = pcall(fn, c)
      REVISA(ok, "/alfa " .. c .. " truena dentro de la mazmorra: " .. tostring(e))
    end
  end
  for _, id in ipairs({ 4400003, 4400004, 4400005 }) do AD.PedirNombre("pnj", id) end
  TIEMPO(3)
  m2.Salir()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(2)
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
