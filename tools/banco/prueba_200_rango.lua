-- banco: BANCO_FIEL=1
-- Prueba de la 2.0.0 (carril jugador, 5): la flecha dice «5 a 8 min» solo cuando tus viajes varían.
--
-- Prometía un número aunque unas veces tardaras el doble que otras. La dispersión ya la calculaba Cumple.lua; ahora se ve.
--   * con viajes que varían: un rango que contiene lo que decía antes y la mitad de lo que de veras tardaste
--   * con viajes parecidos, sin viajes, en un trayecto de menos de 3 min o de más de una hora: un solo número, como siempre
--   * a pie y montado, cada uno con lo suyo
-- Falla con la 1.9.9 (siempre un número).
PRUEBA_AREA("2.0.0 rango")
JUGADOR_TOXIC()
local cam = CAMINANTE({ c = 1, wx = -441, wy = -2596, fps = 10, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local V = AlfaNucleo.Viaje
local P = V._p
local Arrow = Alfa.Nav.arrow
RELOJ_CONTADO(0.01)

local function viajes(modo, t)
  local l = {}
  for _, r in ipairs(t) do l[#l + 1] = string.format("%s,100,100,%d", modo, r) end
  P.Personaje().cumple = l
end
local VARIAN, IGUALES = { 105, 109, 110, 116, 140, 158, 260, 276, 300 }, { 118, 120, 121, 120, 119, 122, 120 }

-- Lo que se lee bajo la flecha, parado, con un destino lejos
local function leida()
  cam:Poner(1, -441, -2596, true)
  cam:Destino({ c = 1, wx = -960, wy = -2700, nombre = "Un lugar" })
  cam:Andar(3, "quieto")
  local function busca(f)
    for _, r in ipairs({ f:GetRegions() }) do
      local t = r.GetText and r:IsShown() and r:GetText()
      if type(t) == "string" and t:find("a pie", 1, true) then return t end
    end
    for _, h in ipairs({ f:GetChildren() }) do local t = busca(h) if t then return t end end
  end
  for _, n in ipairs({ "AlfaNavArrow", "AlfaArrow", "AlfaFlecha" }) do if _G[n] then local t = busca(_G[n]) if t then return t end end end
  local g = Arrow.marco or Arrow.frame
  return g and busca(g) or nil
end

PASO("viajes que varían: un rango bajo la flecha", function()
  viajes("pie", VARIAN)
  -- (la caminata se alarga a paso lento para que pase de 3 min: lo que se mira es cómo se escribe)
  local s = V.Segundos(2500, { estado = "pie" })
  local a, b
  if V.RangoViaje then a, b = V.RangoViaje(s, "pie") end
  print("MIDE [rango] " .. tostring(math.floor(s / 60 + 0.5)) .. " min -> " .. tostring(a) .. " a " .. tostring(b))
  REVISA(a and b and a < b, "no hay rango con viajes que varían")
  REVISA(a and a <= s / 60 + 0.5 and b >= s / 60 - 0.5, "lo que decía antes queda fuera del rango")
  -- la mitad de sus viajes, dentro
  local base, dentro = s / P.Cumple.Factor("pie") / 60, 0
  for _, r in ipairs(VARIAN) do if a and base * r / 100 >= a - 0.5 and base * r / 100 <= b + 0.5 then dentro = dentro + 1 end end
  REVISA(dentro * 2 >= #VARIAN, "solo " .. dentro .. " de " .. #VARIAN .. " viajes caen en el rango")
  local seg = V.Segundos
  V.Segundos = function(yd, op) local x = seg(yd, op) return x and x * 5 end
  local t = leida()
  V.Segundos = seg
  print("MIDE [rango] la flecha dice: " .. tostring(t))
  REVISA(t and t:find("%d+ a %d+ min a pie"), "la flecha no dice el rango: " .. tostring(t))
end)

PASO("viajes parecidos o sin viajes: un solo número", function()
  for _, x in ipairs({ { "pie", IGUALES }, { "pie", {} }, { "pie", { 100, 300 } }, { "montado", VARIAN } }) do
    viajes(x[1], x[2])
    REVISA(not (V.RangoViaje and V.RangoViaje(600, "pie")), "dice un rango con " .. #x[2] .. " viajes de " .. x[1])
  end
  viajes("pie", IGUALES)
  local seg = V.Segundos
  V.Segundos = function(yd, op) local y = seg(yd, op) return y and y * 5 end
  local t = leida()
  V.Segundos = seg
  REVISA(t and not t:find("%d+ a %d+ min"), "con viajes parecidos la flecha dice: " .. tostring(t))
end)

PASO("cerca, o a más de una hora, un solo número", function()
  if not V.RangoViaje then return end
  viajes("pie", VARIAN)
  REVISA(not V.RangoViaje(100, "pie"), "a menos de 3 min dice un rango")
  REVISA(not V.RangoViaje(5000, "pie"), "a más de una hora dice un rango")
  REVISA(not V.RangoViaje(nil, "pie"), "sin dato dice un rango")
  P.Personaje().cumple = nil
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN("2.0.0 rango")
