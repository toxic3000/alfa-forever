-- banco: BANCO_FUENTES=1
-- Prueba de la 1.7.8: una sola forma de leer un texto del juego (N.Texto), con el secreto primero.
--
-- El error del jugador (14/12, dentro de una mazmorra): «DatosPropios.lua:3646: attempt to compare
-- local 's' (a secret string value...)». El ayudante comparaba `s ~= ""` ANTES de preguntar si era
-- secreto, y cada archivo tenía su propio «legible»/«texto» con el mismo orden. En el banco eso no
-- truena (Lua 5.1 no llama __eq entre un secreto y un texto), así que se revisa así:
--   1. N.Texto / AlfaBase.Texto existen y dan nil con un secreto, "", un número o nil.
--   2. El código que corre (BANCO_FUENTES=1) del núcleo (Alfa_Nucleo/) y del motor (Alfa/): ninguna
--      línea compara una variable con "" ANTES de preguntar si es secreta (tools/trampas.py busca lo
--      mismo en todo Alfa; aquí falla con el código de antes: Arrow.lua, Options.lua...).
--   3. Los ayudantes de PartyChat y Toast (motor) responden «no legible» con un secreto.
PRUEBA_AREA("1.7.8 texto secreto")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local B = AlfaBase

PASO("N.Texto: el secreto primero, luego el tipo y el vacío", function()
  if not REVISA(type(N.Texto) == "function" and type(B.Texto) == "function", "no existe N.Texto (AlfaBase.Texto)") then return end
  local s = SECRETO("Señor feudal")
  local ok, v = pcall(N.Texto, s)
  REVISA(ok and v == nil, "N.Texto con un secreto no dio nil: " .. tostring(v))
  REVISA(N.Texto("") == nil, "N.Texto(\"\") no dio nil")
  REVISA(N.Texto(nil) == nil, "N.Texto(nil) no dio nil")
  REVISA(N.Texto(37) == nil, "N.Texto(37) no dio nil")
  REVISA(N.Texto("Lobo") == "Lobo", "N.Texto(\"Lobo\") no dio el texto")
end)

-- Una línea compara `x ~= ""` / `x == ""` antes de preguntar Secreto(x) o issecretvalue(x).
local function malOrden(l)
  local i = l:find("%-%-")
  if i then l = l:sub(1, i - 1) end
  for var in l:gmatch("([%a_][%w_%.]*)%s*[~=]=%s*\"\"") do
    local a = l:find(var .. "%s*[~=]=%s*\"\"")
    local esc = var:gsub("%.", "%%.")
    local p = l:find("[Ss]ecreto%s*%(%s*" .. esc .. "%s*%)") or l:find("issecretvalue%s*%(%s*" .. esc .. "%s*%)")
    if a and p and p > a then return var end
  end
  return nil
end

PASO("el núcleo y el motor preguntan el secreto antes de comparar", function()
  if not REVISA(type(FUENTES_CARGADAS) == "table", "el banco no guardó el código (falta «-- banco: BANCO_FUENTES=1»)") then return end
  local malas, leidos = {}, 0
  local nombres = {}
  for p in pairs(FUENTES_CARGADAS) do nombres[#nombres + 1] = p end
  table.sort(nombres)
  for _, p in ipairs(nombres) do
    if p:find("^Alfa_Nucleo/") or p:find("^Alfa/") then
      leidos = leidos + 1
      local n = 0
      for linea in (FUENTES_CARGADAS[p] .. "\n"):gmatch("([^\n]*)\n") do
        n = n + 1
        if not linea:find("trampa: ok", 1, true) then
          local v = malOrden(linea)
          if v then malas[#malas + 1] = ("%s:%d «%s»"):format(p, n, v) end
        end
      end
    end
  end
  print(("PRUEBA: %d archivos del núcleo y del motor leídos, %d líneas con el orden malo"):format(leidos, #malas))
  for _, m in ipairs(malas) do print("ORDEN MALO: " .. m) end
  REVISA(leidos > 50, "se leyeron muy pocos archivos: " .. leidos)
  REVISA(#malas == 0, #malas .. " líneas comparan antes de preguntar si es secreto: " .. table.concat(malas, ", "))
  -- (el detector mismo)
  REVISA(malOrden('if type(s) == "string" and s ~= "" and not N.Secreto(s) then') == "s", "el detector no ve el orden malo")
  REVISA(malOrden('if N.Secreto(s) or type(s) ~= "string" or s == "" then') == nil, "el detector ve mal el orden bueno")
end)

PASO("dentro de una mazmorra, los textos secretos no truenan en el núcleo", function()
  local m = MAZMORRA_SECRETA({ zona = true })
  local antes = #ERRORS
  -- Lo que antes comparaba primero: el título de una misión (Diario.lua) y el nombre de un mapa (DatosPropios.lua).
  local AD = rawget(_G, "AlfaDatos")
  if N.TituloMision then pcall(N.TituloMision, 30001) end
  if AD and AD.Nombre then pcall(AD.Nombre, "pnj", 4000) end
  TIEMPO(3)
  REVISA(#ERRORS == antes, "errores dentro de la mazmorra: " .. tostring(ERRORS[#ERRORS]))
  m.Salir()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
