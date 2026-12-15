-- Prueba de la 1.7.9 (errores, mejora 6): textos cortados a media letra.
--
-- Lya/Aprende.lua (el nombre de lo que aprendió), Curacion/Perfiles.lua (el nombre de un mapa de clics) y
-- Comercio/Semana.lua (lo que vendiste) cortaban por bytes (s:sub(1, n)): con acentos, cirílico o chino, el último
-- pedazo quedaba partido y salía un cuadrito roto. Ahora los tres usan N.Cortar (por letras).
PRUEBA_AREA("1.7.9 errores: cortes por letras")
PRUEBA_ENTRAR()
local N = AlfaNucleo

-- ¿Cada letra completa? (ningún byte de continuación suelto ni una letra a medias al final)
local function sano(s)
  if type(s) ~= "string" then return false end
  local i, n = 1, #s
  while i <= n do
    local b = s:byte(i)
    local largo = b < 0x80 and 1 or (b >= 0xF0 and b <= 0xF4) and 4 or b >= 0xE0 and 3 or b >= 0xC2 and 2 or 0
    if largo == 0 then return false end
    for j = 1, largo - 1 do
      local c = s:byte(i + j)
      if not c or c < 0x80 or c > 0xBF then return false end
    end
    i = i + largo
  end
  return true
end
local function letras(s) local k = 0 for _ in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do k = k + 1 end return k end

local CHINO = "我的盟友在暮色森林里猎杀了很多狼和熊然后回到城里卖掉了所有的皮毛和肉还买了新的武器和盔甲"
local RUSO = "Карта лечения для подземелий и рейдов с друзьями"

PASO("el cortador: por letras y con «…» si se pide", function()
  REVISA(type(N.Cortar) == "function", "falta N.Cortar") if not N.Cortar then return end
  REVISA(N.Cortar("Ñandú feliz", 3, true) == "Ñan\226\128\166", "N.Cortar no corta por letras: " .. tostring(N.Cortar("Ñandú feliz", 3, true)))
  REVISA(N.Cortar("hola", 10, true) == "hola", "N.Cortar cambió un texto que cabía")
  local c = N.Cortar(CHINO, 20)
  REVISA(sano(c) and letras(c) == 20, "N.Cortar partió una letra china")
end)

PASO("Lya: el nombre de lo que aprendió no queda con una letra partida", function()
  local Ap = NS_OF("Alfa_Lya").Aprende
  local n = Ap and Ap.Nombre("prueba179", CHINO)
  print("PRUEBA: Lya: " .. tostring(n))
  REVISA(n and sano(n), "el nombre en chino sale con una letra partida")
end)

PASO("Curación: el nombre de un mapa de clics no queda con una letra partida", function()
  local C = NS_OF("Alfa_Curacion")
  local id = C.GuardarMapa("prueba")
  REVISA(id ~= nil, "no se pudo guardar un mapa de clics") if not id then return end
  C.RenombrarMapa(id, RUSO)
  local x = C.MapaGuardado(id)
  print("PRUEBA: Curación: " .. tostring(x and x.nombre))
  REVISA(x and sano(x.nombre), "el nombre en ruso sale con una letra partida")
  REVISA(x and letras(x.nombre) <= 40, "el nombre pasa de 40 letras")
  C.BorrarMapa(id)
end)

PASO("Comercio: lo que vendiste no queda con una letra partida", function()
  local Co = NS_OF("Alfa_Comercio")
  REVISA(Co.AnotarMovimiento("v", CHINO, 1, 100, 1234), "no se anotó la venta")
  local l = N.DatosPersonaje(Co.ID).semana
  local e = type(l) == "table" and l[#l]
  print("PRUEBA: Comercio: " .. tostring(e and e.n))
  REVISA(e and sano(e.n), "el nombre en chino sale con una letra partida")
end)

PRUEBA_FIN()
