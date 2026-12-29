-- Prueba de la 1.9.8 (1): tu visita a la subasta, en una lista.
--
-- Para saber a cuánto poner cada cosa había que meterla en la pestaña de vender, una por una: sin objeto puesto, el panel
-- de Alfa no decía nada, y «Ver qué vender» sacaba de la subasta a una página.
--   V1 al abrir la subasta sin nada puesto: qué publicar, a cuánto y cuánto queda, de lo que más deja a lo que menos;
--      nada ligado, con candado ni que no pague
--   V2 con un objeto puesto, su precio de siempre; al quitarlo, otra vez la lista
--   V3 publicar lo tacha y sigue el siguiente, resaltado en las bolsas de Alfa; si falla, no se tacha; si queda parte que
--      vale, sigue con lo que queda
--   V4 «Ver qué vender» lleva a la lista, no a la página
--   V5 tope de 8 renglones con 12 cosas, y en ninguno de esos pasos Alfa publica por su cuenta
--   V6 una sola línea con lo que te suele dejar; cerrada la subasta no queda nada; con el ajuste apagado, tampoco
--   V7 con dos copias, una ligada, la publicada se tacha     V8 un precio de hace días dice cuál es y de cuándo
PRUEBA_AREA("1.9.8 visita a la subasta")
dofile("tools/banco/subasta198.lua")
JUGADOR({ bando = "Horda", raza = "Orc", clase = "WARRIOR", nivel = 39 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Co, Bo = NS_OF("Alfa_Comercio"), NS_OF("Alfa_Bolsas")
local Vi, Ve = Co.Visita, Co.Vender
if not REVISA(Vi and type(Vi.Lista) == "function", "sin objeto puesto, el panel de la subasta no dice qué publicar") then return PRUEBA_FIN() end
local solas = 0
for _, f in ipairs({ "PostItem", "PostCommodity" }) do hooksecurefunc(C_AuctionHouse, f, function() solas = solas + 1 end) end
local dichos = {}
do local av = K.Aviso K.Aviso = function(o, ...) dichos[#dichos + 1] = o return av(o, ...) end end
local function ids() local t = {} for _, x in ipairs((Vi.Lista())) do t[#t + 1] = (x.hecho and "-" or "") .. x.id end return table.concat(t, " ") end
local function texto() local p = Ve.Panel() return p and p:IsShown() and S198.Textos(p) or "" end
-- las casillas de las bolsas de Alfa con el marco del que sigue
local function resaltados()
  local t = {}
  for b, p in pairs(Bo.Botones.Partes) do
    if b:IsShown() and p.siguiente and p.siguiente[1]:IsShown() then t[#t + 1] = tostring(p.ent and p.ent.rec and p.ent.rec.i) end
  end
  return table.concat(t, " ")
end

PASO("V1: qué publicar, a cuánto y cuánto queda", function()
  S198.Precio(4306, 200) S198.Precio(2772, 400) S198.Precio(2838, 300) S198.Precio(4234, 900) S198.Precio(2589, 40)
  AlfaComodidades.PonerMarca(4234, "keep")
  S198.Bolsas({ { 4306, 20 }, { 2772, 5 }, { 2838, 20 }, { 4306, 20 }, { 4234, 10 }, { 2589, 4 } })
  S198.Abrir()
  print("VISITA:\n" .. texto())
  REVISA(ids() == "4306 2838 2772", "la lista no va de lo que más deja a lo que menos, o trae lo que guardas o no paga: " .. ids())
  local t = texto()
  REVISA(t:find("Piedra pesada", 1, true) and t:find("×40", 1, true), "no dice qué publicar ni cuántos")
  REVISA(t:find(Co.Dinero(200), 1, true), "no dice a cuánto")
  REVISA(t:find("te quedan unos " .. Co.Dinero(190 * 40), 1, true), "no dice cuánto queda, ya sin la comisión")
  REVISA(t:find("Junta más antes de publicar: Paño de lino (hasta 20)", 1, true), "no dice que el lino pide juntar más")
  REVISA(not t:find("Cuero pesado", 1, true), "sale algo que marcaste para guardar")
end)

PASO("V2: con un objeto puesto manda su precio", function()
  S198.Poner(4306)
  local e = Ve.Estado()
  REVISA(e and e.id == 4306, "con un objeto puesto no sale su precio")
  REVISA(texto():find("Precio sugerido", 1, true) and not texto():find("Piedra pesada", 1, true), "la lista tapa el precio del objeto puesto")
  S198.Poner(nil)
  REVISA(texto():find("Piedra pesada", 1, true) and not texto():find("Precio sugerido", 1, true), "al quitarlo no vuelve la lista")
end)

PASO("V3: publicar lo tacha y sigue el siguiente", function()
  Bo.Ventana.MostrarBolsas(true)
  TIEMPO(4)
  REVISA(resaltados() == "4306 4306", "en tus bolsas no se resaltan (solo) los dos montones del que sigue: " .. resaltados())
  S198.Publicar(4306, 40, 200, true)
  REVISA(ids() == "4306 2838 2772", "se tachó algo que no se publicó: " .. ids())
  S198.Publicar(4306, 20, 200)
  REVISA(ids() == "2838 4306 2772" and Vi.Lista()[2].cantidad == 20, "publicar una parte no deja en la lista los que quedan: " .. ids())
  S198.Publicar(2838, 20, 300)
  REVISA(ids() == "-2838 4306 2772", "lo publicado no se tachó: " .. ids())
  REVISA(Ve.Panel().Visita.filas[1].Raya:IsShown() and not Ve.Panel().Visita.filas[2].Raya:IsShown(), "no se ve tachado")
  REVISA(resaltados() == "4306", "no se resalta el siguiente: " .. resaltados())
  S198.Publicar(4306, 20, 200)
  S198.Publicar(2772, 5, 400)
  REVISA(ids() == "-2838 -4306 -2772", "al terminar no quedan tachados: " .. ids())
  REVISA(texto():find("Listo: ya publicaste", 1, true), "no dice que ya acabaste")
  REVISA(resaltados() == "", "queda algo resaltado sin nada que publicar")
end)

PASO("V4: «Ver qué vender» lleva a la lista", function()
  S198.Cerrar()
  REVISA(texto() == "" and Vi.Sigue() == nil, "cerrada la subasta sigue la lista")
  S198.Bolsas({ { 2838, 20 }, { 2772, 5 } })
  NOW = NOW + 30 * 60
  dichos = {}
  S198.Abrir()
  TIEMPO(4)
  local boton
  for _, d in ipairs(dichos) do if d.id == "comercio.alVender" then boton = d.acciones and d.acciones[1] end end
  if not REVISA(boton, "no salió la tarjeta de la subasta") then return end
  local pagina
  local abrir = N.Abrir
  N.Abrir = function(id) pagina = id end
  S198.Poner(2772)
  boton.alClic()
  TIEMPO(1)
  N.Abrir = abrir
  REVISA(pagina == nil, "abre la página " .. tostring(pagina) .. " en vez de la lista")
  REVISA(texto():find("Qué publicar", 1, true), "no se ve la lista")
  S198.Poner(2838)
  REVISA(texto():find("Precio sugerido", 1, true), "al poner otro objeto la lista no deja ver su precio")
  S198.Poner(nil)
end)

PASO("V5: hasta 8 renglones", function()
  local l = {}
  for i = 1, 12 do
    S198.OBJ[990000 + i] = { "Material " .. i, 10, 7, 20, 1 }
    S198.Precio(990000 + i, 200 + i)
    l[i] = { 990000 + i, 10 }
  end
  S198.Bolsas(l)
  local v, mas = Vi.Lista()
  REVISA(#v == 8 and mas == 4 and texto():find("y 4 más", 1, true), "salen " .. #v .. " renglones y dice que faltan " .. tostring(mas))
  S198.Publicar(990012, 10, 212)
  v = Vi.Lista()
  REVISA(#v == 8 and v[1].hecho and v[8].id == 990005, "al tachar uno no entra el siguiente")
  -- (las publicaciones de esta escena: las 6 que hizo «el jugador»)
  REVISA(solas == 6, "Alfa publicó por su cuenta: " .. solas .. " llamadas")
end)

PASO("V6: lo que te suele dejar, y apagado no sale", function()
  S198.Bolsas({ { 4306, 20 } })
  REVISA(not texto():find("te suele dejar", 1, true), "sin ventas tuyas dice lo que te suele dejar")
  Co.AnotarMovimiento("v", "Paño de seda", 20, 3400, 4306)
  Co.AnotarMovimiento("v", "Paño de seda", 10, 1700, 4306)
  RATO198()
  local t = texto()
  REVISA(t:find("Paño de seda te suele dejar unos " .. Co.Dinero(170) .. " c/u (2 ventas en 30 días)", 1, true), "no dice lo que te suele dejar: " .. t)
  N.PonerAjuste("comercio.vender", false)
  TIEMPO(2)
  REVISA(texto() == "", "con la ayuda para subastar apagada sigue la lista")
  N.PonerAjuste("comercio.vender", true)
  S198.Cerrar()
end)

PASO("V7: dos copias, una ligada: la que publicas se tacha", function()
  S198.Precio(13057, 90000)
  S198.Bolsas({ { 13057, 1 }, { 13057, 1, true } })
  S198.Abrir()
  REVISA(ids() == "13057" and Vi.Lista()[1].cantidad == 1, "no sale (solo) la que no está ligada: " .. ids())
  S198.Publicar(13057, 1, 90000)
  REVISA(ids() == "-13057" and texto():find("Listo: ya publicaste", 1, true), "la publicada no se tachó: «" .. ids() .. "»")
  S198.Cerrar()
end)

PASO("V8: un precio de hace días lo dice", function()
  S198.Precio(2838, 300) S198.Precio(4306, 200)
  S198.Bolsas({ { 4306, 20 }, { 2838, 20 } })
  S198.Abrir()
  REVISA(ids() == "2838 4306" and not texto():find("precio viejo", 1, true), "con precios de hoy dice que son viejos")
  S198.Cerrar()
  local r = Co.Reino()
  r.p[2838], r.h[2838] = nil, nil
  Co.Anotar(2838, 300, 30, 1, Co.Ahora() - 12 * 86400)
  S198.Abrir()
  print("VISITA:\n" .. texto())
  REVISA(texto():find("precio viejo", 1, true) and texto():find("hace 12 d", 1, true), "no dice que ese precio es de hace 12 días")
  local l = texto():match("[^\n]*precio viejo[^\n]*") or ""
  REVISA(l:find("Piedra pesada", 1, true) and not l:find("Paño de seda", 1, true), "no dice cuál: " .. l)
  S198.Cerrar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
