-- Prueba de la 2.0.0 (punto 6): /alfa rendimiento dice de qué está hecha la memoria del Núcleo.
--
-- Pasó de 8,4 a 21,5 MB en una sesión y solo se sabía el total. Aquí: el inventario suma lo que hay de verdad (el texto
-- de los datos, contado aparte por la prueba), crece al cargar el catálogo y no guarda nada nuevo. Falla con la 1.9.9.
PRUEBA_AREA("2.0.0 inventario del Núcleo")
local textos, vistos = 0, {}
PRUEBA_ENTRAR()
local N, AD = AlfaNucleo, AlfaDatos
GetAddOnMemoryUsage = function(n) return n == "Alfa_Nucleo" and 21.5 * 1024 or 100 end
local function linea()
  for _, l in ipairs(N.Medidas.Texto(1)) do if l:find("hecho el Núcleo", 1, true) then return l end end
end

PASO("cuenta el texto de los datos, y sube con el catálogo", function()
  if not REVISA(N.Medidas.Inventario, "no hay inventario") then return end
  AD.Cargar()
  local antes = AD.Pesos().texto
  local agregar = AD.Agregar
  AD.Agregar = function(tipo, texto, ...)
    if type(texto) == "string" and #texto > 100 then textos = textos + #texto end
    return agregar(tipo, texto, ...)
  end
  AD.CargarObjetos()
  AD.Agregar = agregar
  local subio = AD.Pesos().texto - antes
  print(("MEDIDA inventario: texto %.0f KB, y el catálogo suma %.0f KB (contado aparte: %.0f KB)"):format(antes, subio, textos / 1024))
  REVISA(antes > 500, "el texto de los datos sale en " .. antes .. " KB")
  REVISA(textos == 0 or math.abs(subio - textos / 1024) < 20, "el catálogo suma otra cosa")
end)

PASO("las fichas leídas suben y tienen tope; lo pedido dos veces no suma", function()
  AD.OlvidarCache()
  local a = AD.Pesos()
  local l = AD.Ids("pnj")
  for i = 1, 400 do AD.Pnj(l[i * 5]) end
  local b = AD.Pesos()
  REVISA(b.registros > a.registros and b.registros <= 2048, "fichas: " .. a.registros .. " -> " .. b.registros .. " KB")
  REVISA(b.indices > a.indices, "los índices no subieron")
  AD.Pesos()
  REVISA(AD.Pesos().texto == b.texto, "preguntar cambió la cuenta")
end)

PASO("se lee en una línea, dice que es estimado y qué es lo demás", function()
  local l = linea()
  if not REVISA(l, "/alfa rendimiento no lo dice") then return end
  print("MEDIDA " .. l)
  REVISA(l:find("estimado", 1, true) and l:find("lo demás", 1, true), "la línea: " .. l)
  GetAddOnMemoryUsage = nil
  l = linea()
  REVISA(l and not l:find("lo demás", 1, true), "sin la cuenta del juego inventó «lo demás»")
end)
PRUEBA_FIN()
