-- Prueba de la 1.9.0 (batería, mejora 4): /alfa confirmar con lo de la 1.8.2 a la 1.8.9 que solo se ve en el juego.
--   1. Los ocho puntos están: cinco con pregunta de ojo («Sí» / «No») y tres que se marcan jugando (`solo`).
--   2. De esos ocho solo cinco cuentan entre los cinco a la vista (los otros tres no le quitan lugar a nadie).
--   3. Cada uno trae título y paso con texto (nada de «L[...]» sin traducir ni más de 200 letras).
--   4. Contestar «Sí» a uno lo marca; «No» también; y N.FaltaProbar lo sabe.
-- Con el código de antes no existe N.Confirmar190 (falla).
PRUEBA_AREA("1.9.0 /alfa confirmar con lo de la 1.8.x")
PRUEBA_ENTRAR()
local N = AlfaNucleo
if not REVISA(N.Confirmar190 and N.Confirmar190.CINCO, "no existe N.Confirmar190 (src/Alfa_Nucleo/Confirmar190.lua)") then return PRUEBA_FIN() end
local C = N.Confirmar190

local function punto(id)
  for _, p in ipairs(N.PuntosPorProbar()) do if p.id == id then return p end end
end

PASO("los ocho puntos están: cinco con ojo, tres que se marcan jugando", function()
  REVISA(#C.CINCO == 5 and #C.POR_JUGAR == 3, "debían ser 5 y 3, son " .. #C.CINCO .. " y " .. #C.POR_JUGAR)
  for _, p in ipairs(C.CINCO) do
    local x = punto(p.id)
    REVISA(x, "falta el punto " .. p.id)
    if x then
      REVISA(x.ojo and x.ojo.pregunta and x.ojo.pregunta ~= "", p.id .. " no trae su pregunta de ojo")
      REVISA(not x.solo and not x.callado, p.id .. " debía estar a la vista")
    end
  end
  for _, p in ipairs(C.POR_JUGAR) do
    local x = punto(p.id)
    REVISA(x and x.solo, p.id .. " debía ser de «se marca jugando»")
  end
end)

PASO("solo cinco cuentan entre los cinco a la vista", function()
  local mios = {}
  for _, p in ipairs(C.CINCO) do mios[p.id] = true end
  for _, p in ipairs(C.POR_JUGAR) do mios[p.id] = true end
  local aLaVista = 0
  for _, x in ipairs(N.PuntosPorProbar()) do
    if mios[x.id] and not x.solo and not x.callado then aLaVista = aLaVista + 1 end
  end
  REVISA(aLaVista == N.POR_PROBAR_TOPE, "a la vista van " .. aLaVista .. " de lo mío, el tope es " .. N.POR_PROBAR_TOPE)
end)

PASO("los textos están armados y caben", function()
  for _, lista in ipairs({ C.CINCO, C.POR_JUGAR }) do
    for _, p in ipairs(lista) do
      for _, campo in ipairs({ "titulo", "paso", "pregunta" }) do
        local s = p[campo]
        if s ~= nil then
          REVISA(type(s) == "string" and s ~= "" and not s:find("%%d") and #s <= 220, p.id .. "." .. campo .. " mal: " .. tostring(s))
        end
      end
    end
  end
end)

PASO("contestar «Sí» o «No» lo marca", function()
  local id = C.CINCO[1].id
  N.Probado(id, nil)
  REVISA(N.FaltaProbar(id), "ya venía marcado")
  N.Probado(id, "si", nil, true)
  REVISA(not N.FaltaProbar(id) and punto(id).estado == "si", "el «Sí» no lo marcó")
  N.Probado(id, "no", nil, true)
  REVISA(punto(id).estado == "no", "el «No» no lo marcó")
  N.Probado(id, nil)
  REVISA(N.FaltaProbar(id), "no se pudo borrar la marca")
end)
PRUEBA_FIN()
