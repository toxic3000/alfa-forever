-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- Prueba de la 1.7.8: /alfa errores sin el ruido de versiones viejas.
--
-- En el juego de Toxic seguían 6 errores de la 1.3.7 y la 1.3.9 (24/11), ya arreglados, encima de lo de
-- ahora: el informe de Lobo Malo los mandaba y lo nuevo se perdía entre lo viejo. Ahora, al entrar, lo de
-- más de N.VERSIONES_VIVAS parches atrás sale de las listas y queda como una cuenta
-- (AlfaNucleoDB.errores.viejos = { cuenta, desde }) y una línea en el texto para copiar.
-- La cuenta de esta escena es la del respaldo más nuevo (tools/banco/cuentas/cuenta_actual.lua, sin
-- nombres), que trae errores de la 1.3.7.
PRUEBA_AREA("1.7.8 errores viejos")
PRUEBA_ENTRAR()
local N = AlfaNucleo

local function num(v)
  local a, b, c = tostring(v):match("^(%d+)%.(%d+)%.(%d+)")
  if not a then return nil end
  return tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c)
end

PASO("la lista trae solo lo de las últimas versiones", function()
  local ahora = num(N.version)
  if not REVISA(ahora ~= nil, "sin versión de Alfa: " .. tostring(N.version)) then return end
  local viejos, vivos = 0, 0
  for _, campo in ipairs({ "lista", "silencio", "bloqueos" }) do
    for _, e in ipairs(N.Datos("errores")[campo] or {}) do
      local v = num(e.v)
      if v and ahora - v > 2 then viejos = viejos + 1 else vivos = vivos + 1 end
    end
  end
  print(("PRUEBA: errores de versiones viejas a la vista %d, de ahora %d"):format(viejos, vivos))
  REVISA(viejos == 0, viejos .. " errores de versiones viejas siguen en /alfa errores")
  if not REVISA(type(N.ErroresViejos) == "function", "no existe N.ErroresViejos") then return end
  local n, desde = N.ErroresViejos()
  REVISA(n > 0, "la cuenta de lo viejo quedó en 0 (la cuenta de prueba trae errores de la 1.3.7)")
  REVISA(desde == "1.3.7" or (num(desde) or 0) <= num("1.3.7"), "«desde» no es la versión más vieja: " .. tostring(desde))
end)

PASO("el texto para copiar dice la cuenta en una línea", function()
  N.AnotarError("Interface/AddOns/Alfa_Nucleo/Prueba.lua:1: un error de ahora")
  local t = N.ErroresTexto()
  REVISA(t:find("un error de ahora", 1, true) ~= nil, "el error de ahora no está en el texto")
  REVISA(t:find("de versiones viejas", 1, true) ~= nil, "el texto no dice cuántos hay de versiones viejas")
  REVISA(not t:find("%[1%.3%.7%]"), "el texto todavía trae errores de la 1.3.7")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
