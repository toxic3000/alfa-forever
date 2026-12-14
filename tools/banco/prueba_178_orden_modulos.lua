-- banco: BANCO_FUENTES=1
-- Prueba de la 1.7.8 (mejora 21): en los módulos, el secreto se pregunta ANTES de usar el valor.
--
-- El error real (guerrero 37, solo, en una mazmorra de Forever) fue «attempt to compare local 's'
-- (a secret string value...)» en `type(s) == "string" and s ~= "" and not N.Secreto(s)`: el juego
-- truena en la comparación, antes de llegar a la pregunta. En los módulos había 33 lugares con la
-- misma forma (Rutas, Mundo, Inicio, Bolsas, Comodidades). En el banco `secreto ~= ""` no truena
-- (Lua 5.1 no compara tipos distintos), así que:
--   1. se lee el código que corre (BANCO_FUENTES=1) de cada módulo que no es el núcleo ni la base
--      (ésos los revisa prueba_178_secretos.lua) y ninguna línea usa un valor antes de preguntar;
--      tools/trampas.py --secretos lo busca en toda la función;
--   2. se les da un secreto a los que se pueden llamar: lo que sí truena en el banco (`#secreto`,
--      `secreto:find`) truena aquí, y ninguno devuelve un secreto.
PRUEBA_AREA("1.7.8 orden del secreto (módulos)")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")

---------------------------------------------------------------------------
-- 1. Leer el código que corre
---------------------------------------------------------------------------
local function modulo(p)
  if p:find("^Alfa_Nucleo/") or p:find("^Alfa/") then return false end
  return p:find("^Alfa_") ~= nil
end
local function escapar(s) return (s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")) end
local PREGUNTAS = { "N%.Secreto", "U%.Secreto", "M%.Secreto", "Cl%.Secreto", "C%.Secreto", "issecretvalue", "esSecreto",
  "secreto", "N%.Leer", "N%.LeerNumero", "U%.Leer" }
local function sinComentario(l)
  local i = l:find("%-%-")
  if i then l = l:sub(1, i - 1) end
  return l
end
-- ¿`var` se usa en `pre` de un modo que truena con un secreto?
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
local hallazgos = {}
local function revisarArchivo(p, texto)
  local n = 0
  for crudo in (texto .. "\n"):gmatch("([^\n]*)\n") do
    n = n + 1
    local l = sinComentario(crudo:gsub("\r$", ""))
    if not crudo:find("trampa: ok", 1, true) then
      for _, q in ipairs(PREGUNTAS) do
        local desde, listo = 1, false
        while not listo do
          local a, b, var = l:find("%f[%w_%.]" .. q .. "%s*%(%s*([%a_][%w_%.]*)%s*[,%)]", desde)
          if not a then break end
          desde = b + 1
          local que = usa(l:sub(1, a - 1), var)
          if que then
            hallazgos[#hallazgos + 1] = ("%s:%d: «%s» (%s)  |  %s"):format(p, n, var, que, (l:gsub("^%s+", "")):sub(1, 120))
            listo = true
          end
        end
      end
      -- `Leer(x) or x` / `Legible(x) or x`: con un secreto la lectura calla y el «or» lo devuelve
      for _, f in ipairs({ "Leer", "LeerNumero", "Legible" }) do
        local _, _, x, y = l:find("%f[%w]" .. f .. "%s*%(%s*([%a_][%w_%.]*)%s*%)%s*or%s+([%a_][%w_%.]*)%f[^%w_%.]")
        if x and x == y and not l:find("Leer[%w]*%s*%([^()]*Le[eg]") then
          hallazgos[#hallazgos + 1] = ("%s:%d: «%s(%s) or %s» devuelve el secreto"):format(p, n, f, x, x)
          break
        end
      end
    end
  end
end

PASO("el código de los módulos pregunta el secreto primero", function()
  if not REVISA(type(FUENTES_CARGADAS) == "table", "el banco no guardó el código (falta «-- banco: BANCO_FUENTES=1»)") then return end
  local nombres = {}
  for p in pairs(FUENTES_CARGADAS) do if modulo(p) then nombres[#nombres + 1] = p end end
  table.sort(nombres)
  REVISA(#nombres > 200, "el banco guardó muy pocos archivos de módulos: " .. #nombres)
  for _, p in ipairs(nombres) do revisarArchivo(p, FUENTES_CARGADAS[p]) end
  print(("PRUEBA: %d archivos de módulos leídos, %d usos antes de preguntar"):format(#nombres, #hallazgos))
  for _, h in ipairs(hallazgos) do print("SECRETO " .. h) end
  REVISA(#hallazgos == 0, #hallazgos .. " usos antes de preguntar si es secreto (el primero: " .. tostring(hallazgos[1]) .. ")")
end)

PASO("el detector distingue el orden", function()
  local antes = #hallazgos
  revisarArchivo("Alfa_Falso/Falso.lua", table.concat({
    'local function a(n) if type(n) == "string" and n ~= "" and not N.Secreto(n) then return n end end',
    'local function b(n) if type(n) == "string" and not N.Secreto(n) and n ~= "" then return n end end',
    'local function c(t) if type(t) ~= "string" or #t > 255 or secreto(t) then return end end',
    'local function d(i) local q = Cp.Legible and Cp.Legible(i) or i end',
    'local function e(i) local q = N.LeerNumero(i) end',
  }, "\n"))
  local nuevos = #hallazgos - antes
  REVISA(nuevos == 3, "el detector halló " .. nuevos .. " de 3 (a, c, d)")
  for i = #hallazgos, antes + 1, -1 do hallazgos[i] = nil end
end)

---------------------------------------------------------------------------
-- 2. Con un secreto en la mano
---------------------------------------------------------------------------
local function sinSecreto(nombre, fn, ...)
  local ok, r = pcall(fn, ...)
  REVISA(ok, nombre .. " truena con un secreto: " .. tostring(r))
  REVISA(not issecretvalue(r), nombre .. " devolvió un secreto")
  return r
end

PASO("Rutas: un mensaje del grupo en secreto", function()
  local RG = Ru and Ru.RutaGrupo
  if not REVISA(type(RG) == "table" and type(RG.AlMensaje) == "function", "no existe RutaGrupo.AlMensaje") then return end
  local r = sinSecreto("RutaGrupo.AlMensaje", RG.AlMensaje, SECRETO("3S|1|2"), "Compañero-Reino")
  REVISA(r == false, "un mensaje en secreto debía ignorarse (false), no " .. tostring(r))
end)

PASO("Rutas: nombres del juego en secreto", function()
  local Pl, Vj, H, Of = Ru.Planes, Ru.Viaje, Ru.Hora, Ru.OficiosGuia
  if Pl and Pl.NombreRango then
    local viejo = rawget(_G, "FACTION_STANDING_LABEL4")
    rawset(_G, "FACTION_STANDING_LABEL4", SECRETO("Neutral"))
    local r = sinSecreto("Planes.NombreRango", Pl.NombreRango, 4)
    REVISA(type(r) == "string" and r ~= "", "Planes.NombreRango debía caer al nombre de Alfa, no " .. tostring(r))
    rawset(_G, "FACTION_STANDING_LABEL4", viejo)
  else REVISA(false, "no existe Planes.NombreRango") end
  if Vj and Vj.TextoTramo then
    local r = sinSecreto("Viaje.TextoTramo", Vj.TextoTramo, { kind = "walk", label = SECRETO("Camina al muelle") })
    REVISA(type(r) == "string", "Viaje.TextoTramo debía dar un texto de Alfa")
  else REVISA(false, "no existe Viaje.TextoTramo") end
  if H and H.MisionEnZona then
    sinSecreto("Hora.MisionEnZona", H.MisionEnZona, 783, SECRETO("Elwynn"), {})
  end
  if Of and Of.Nombre then
    local Cl = N.Cliente
    local viejo = Cl.NombreOficio
    Cl.NombreOficio = function() return SECRETO("Herrería") end
    local r = sinSecreto("OficiosGuia.Nombre", Of.Nombre, 164)
    REVISA(type(r) == "string" and r ~= "", "OficiosGuia.Nombre debía dar el nombre de Alfa")
    Cl.NombreOficio = viejo
  end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
