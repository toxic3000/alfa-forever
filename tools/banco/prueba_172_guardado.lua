-- banco: BANCO_FIEL=1
-- banco: BANCO_RECARGA=2
-- 1.7.2 (9): el archivo guardado del Núcleo pesaba 850 KB. La copia de lo valioso repetía el texto entero de las
-- historias de Lya (170 KB), el recetario gastaba una tabla por receta (79 KB) y la rejilla de /alfa mapas, que en el
-- juego nadie lee, se quedaba para siempre (36 KB). Se entra dos veces: lo de antes se conserva, y pesa menos.
PRUEBA_AREA("1.7.2 guardado")
local N = AlfaNucleo
local fmt = string.format
-- Lo que pesa algo como lo escribe el juego (una línea por valor).
local function peso(v)
  local t = type(v)
  if t == "string" then return #v + 2 elseif t ~= "table" then return #tostring(v) end
  local n = 4
  for k, x in pairs(v) do n = n + (type(k) == "number" and #tostring(k) or #tostring(k) + 2) + 7 + peso(x) end
  return n
end
local LINEA, ID = 164, 2660
if BANCO_FASE_RECARGA == 1 then
  -- Lo que dejó la 1.7.1
  AlfaNucleoDB = AlfaNucleoDB or {}
  local c = {}
  for i = 1, 300 do c[ID + i] = { o = 3000 + i, q = 1, r = { 2835, i, 2840, 2 }, g = 60 + i, yLo = 20, gHi = i, t = 1796946203 } end
  c[ID] = { o = 3470, q = 1.5, r = { 2835, 2 }, t = 1796946203, g = 45, yLo = 1 }
  N.Datos("comercio").catalogo = { [LINEA] = c }
  local q = {}
  for i = 1, 120 do q[500 + i] = { t = "Misión " .. i, d = ("Los ogros han construido un túmulo en las montañas, cerca de la ciudad. %d "):format(i):rep(12), c = 1795249055 } end
  N.Datos("lya").historias = { v = 2, q = q }
  N.Datos("lya").recuerdo = "el primer día"
  local filas = {}
  for i = 1, 400 do filas[i] = "0*400" end
  AlfaNucleoDB.mapas = { cuando = time() - 12 * 86400, lado = 400, marcos = { [1436] = { c = 0, top = 1, left = 2, bottom = 3, right = 4 } }, rejilla = { [1414] = filas } }
end
local Co
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(3, 30)
Co = AlfaComercio

PASO("las recetas, iguales que antes de salir (vuelta " .. BANCO_FASE_RECARGA .. ")", function()
  local l = Co.CatalogoRecetas(LINEA)
  REVISA(#l == 301, "hay " .. #l .. " recetas y eran 301")
  local una
  for _, r in ipairs(l) do if r.spell == ID then una = r end end
  REVISA(una and una.item == 3470 and una.q == 1.5 and una.grey == 45, "la receta cambió")
  REVISA(una and #una.reagents == 1 and una.reagents[1].item == 2835 and una.reagents[1].count == 2, "sus materiales cambiaron")
end)
PASO("la rejilla de los mapas ya no se guarda; los marcos, sí", function()
  REVISA(AlfaNucleoDB.mapas.rejilla == nil, "sigue la rejilla de hace 12 días")
  REVISA(AlfaNucleoDB.mapas.marcos[1436] ~= nil, "se fueron los marcos")
  if N.Mapas.Podar then
    AlfaNucleoDB.mapas.rejilla, AlfaNucleoDB.mapas.cuando = { [1414] = { "0*400" } }, time() - 86400
    REVISA(N.Mapas.Podar() == false and AlfaNucleoDB.mapas.rejilla, "quitó una rejilla recién medida (tools/mapas.py aún no la lee)")
    AlfaNucleoDB.mapas.rejilla, AlfaNucleoDB.mapas.cuando = nil, time() - 12 * 86400
  end
end)
PASO("al salir, sin la copia doble de las historias", function()
  FIRE_EVENT("PLAYER_LEAVING_WORLD") FIRE_EVENT("PLAYER_LOGOUT")
  local h = N.Datos("lya").historias
  local n = 0 for _ in pairs(h.q) do n = n + 1 end
  -- (1.7.9, 76: el tope bajó a 60 000 letras: se van las más viejas, pero nunca más de las que hacen falta)
  local letras = 0
  for _, r in pairs(h.q) do letras = letras + #(r.t or "") + #(r.d or "") end
  REVISA(n < 120 and letras <= 60000 and letras > 50000, "Lya se pasa del tope o perdió de más: quedan " .. n .. " con " .. letras .. " letras")
  local r = N.RespaldoDeDatos()
  REVISA(r and r.datos and r.datos.lya and r.datos.lya.recuerdo == "el primer día", "la copia de lo valioso no trae lo de Lya")
  REVISA(r and r.datos and r.datos.lya and not r.datos.lya.historias, "la copia repite las historias")
  local c, res = peso(AlfaNucleoDB.comercio.catalogo), peso(AlfaRespaldosDB.datos or {})
  print(fmt("GUARDADO: 301 recetas %.0f KB, copia de lo valioso %.0f KB (las historias, %.0f KB)", c / 1024, res / 1024, peso(h) / 1024))
  REVISA(c / 301 < 75, fmt("cada receta guardada pesa %.0f letras", c / 301))
  REVISA(res < peso(h) / 2, "la copia de lo valioso sigue pesando como las historias")
end)
PRUEBA_FIN()
