-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.5 (7): vender, reparar y entrenar entran a la ruta cuando de verdad hacen falta.
--
-- Un guerrero en las Tierras Altas de Arathi, junto al Refugio de la Zaga (ahi hay quien compra y repara), con misiones por
-- hacer cerca. Antes la ruta solo pasaba por un comerciante si marcabas «Mandados».
--   P1 con lugar y el equipo sano no entra nada: la ruta es la de siempre
--   P2 bolsas casi llenas: entra una sola parada para vender, antes de lo que se junta, a 4 min o menos, y lo dice
--   P3 el recuadro lo dice con «Quitar»; la quitas y no vuelve en esa ruta
--   P4 vender y reparar es una parada, no dos; al cerrar al comerciante se marca sola, y otros avisos se callan
--   P5 se llenan a medio camino: se ofrece con «Sumar», no entra sola; con el clic entra
--   P6 nada que vender, o el que hay queda lejos: no entra
--   P7 el instructor, solo si ya te ensena algo, te alcanza y queda de paso
--   P8 con «Mandados» marcado va la de siempre, sin otra igual; y la tanda tambien pasa
--   P9 si la ruta se acomoda en el camino, vender sigue antes de lo que se junta
--   P10 dos rutas seguidas, sin olvidar nada: la segunda tambien dice que la parada entro, con «Quitar»
--   P11 lo que se ofrecia en una ruta que ya acabo no sale en la que sigue, ni la parada queda dos veces
--   P12 si la oferta no llega a verse (tope lleno), el aviso de bolsas no se da por dicho; si se ve, si
PRUEBA_AREA("1.9.5 paradas")
dofile("tools/banco/ruta170.lua")
R170.Poner({ 691, 642, 651 })
R170.metas[691] = { { "Cabeza de ogro", 0, 1, "item" }, { "Cabeza de brujo ogro", 0, 1, "item" }, { "Cabeza de ogro mago", 0, 1, "item" } }
local libres, gasto, vendibles = 14, 100, 3
C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and libres or 0, 0 end
GetInventoryItemDurability = function(r) if r <= 10 then return gasto, 100 end return nil end
local quienRepara = true
CanMerchantRepair = function() return quienRepara end
local dinero = 500000
GetMoney = function() return dinero end
local N = R170.Entrar()
local T, Ru = R170, R170.Ru
N.Viaje._p.sincrono = true
dofile("tools/banco/recuadro170.lua")
local H, G, Md, Ln = Ru.Hacer, Ru.Guia, Ru.Mandados, Ru.Lineas
if not REVISA(Md and AlfaInicio.Bolsas, "la ruta no sabe pasar por un comerciante cuando hace falta") then return PRUEBA_FIN("1.9.5 paradas") end
AlfaBolsas.Venta = function() return vendibles, vendibles * 1000 end
local aprende = { 0, 0, false }
N.PorAprender = function() return unpack(aprende) end
local function nada() end
local function arma(claves) return H.Armar(claves or { cerca = true }, nada) end
local function paradas(pasos)
  local out, donde = {}, nil
  for i, s in ipairs(pasos or {}) do
    local k = s.objetivos and s.objetivos[1].mandado
    if type(k) == "string" and k:find("^md") then out[#out + 1] = s donde = donde or i end
  end
  return out, donde
end
local function primeraQueJunta(pasos)
  for i, s in ipairs(pasos or {}) do for _, g in ipairs(s.goals or {}) do if g.t == "collect" then return i end end end
end
local function enRuta(claves)
  local ok = nil
  H._.instalarLuego(arma(claves), function(si) ok = si end)
  T.Correr()
  Md.Revisar()
  return ok
end
local function vivas() local l = {} for i, e in ipairs(Md.Pendientes()) do l[i] = (e.vender and "v" or "") .. (e.reparar and "r" or "") .. (e.entrenar and "e" or "") end return table.concat(l, ",") end
local function cambia() FIRE_EVENT("BAG_UPDATE_DELAYED") FIRE_EVENT("UPDATE_INVENTORY_DURABILITY") RUN_TIMERS(4) T.Correr() RUN_TIMERS(4) T.Correr() end
local function linea()
  Ln.OlvidarCerradas()
  return Ln.Elegir({ ruta = true })
end

local antes
PASO("P1: sin que haga falta, la de siempre", function()
  antes = arma()
  REVISA(antes.pasos and #antes.pasos >= 3, "no armo la ruta: " .. tostring(antes.porque))
  REVISA(antes.md == nil and #paradas(antes.pasos) == 0, "metio una parada sin que hiciera falta")
  REVISA(primeraQueJunta(antes.pasos), "la prueba necesita algo que juntar")
end)

PASO("P2: bolsas casi llenas", function()
  libres = 3
  local r = arma()
  local l, i = paradas(r.pasos)
  print("  " .. tostring(r.titulo) .. " | " .. tostring(r.texto) .. " (sin ella: " .. tostring(antes.titulo) .. ")")
  if not REVISA(#l == 1, "con 3 lugares libres entraron " .. #l .. " paradas para vender") then return end
  local e = r.md[1]
  REVISA(e.vender and not e.reparar, "no es la de vender")
  REVISA(i < primeraQueJunta(r.pasos), "vende despues de juntar: paso " .. i)
  REVISA(e.seg <= Md.MAX + H._.MANDADO_SEG, "desvia de mas: " .. e.seg)
  REVISA(math.abs((r.seg - antes.seg) - e.seg) <= 45, "dice que suma " .. math.floor(e.seg) .. " s y la ruta crecio " .. math.floor(r.seg - antes.seg))
  REVISA(r.texto:find("Vender: +", 1, true), "el resumen no lo dice: " .. r.texto)
  -- el numero de cosas: con lugar para el aviso pero no para lo que se junta, tambien hace falta
  libres = 5
  REVISA(#paradas(arma().pasos) == 1, "con 5 libres, avisa a los 4 y hay varias cosas que juntar: se llenan a medio camino y no entro")
  libres = 12
  REVISA(#paradas(arma().pasos) == 0, "con 12 libres entro de mas")
end)

PASO("P3: el recuadro lo dice, y se quita", function()
  libres = 3
  REVISA(enRuta(), "no abrio la ruta")
  REVISA(vivas() == "v", "la ruta en marcha no la trae: " .. vivas())
  local d = linea()
  if not REVISA(d and d.uno and d.uno[1] == "Quitar", "la linea no lo dice con «Quitar»: " .. tostring(d and d.titulo)) then return end
  print("  " .. d.titulo)
  REVISA(d.titulo:find("Vender va en tu ruta: +", 1, true), "no dice cuanto suma: " .. d.titulo)
  R170C.pintar()
  REVISA(R170C.dice("va en tu ruta"), "no se ve en el recuadro: " .. R170C.lineas())
  R170C.sano("la linea de vender")
  local n = #H._.laMia().pasos
  d.uno[2]()
  RUN_TIMERS(4)
  REVISA(vivas() == "" and #H._.laMia().pasos == n - 1, "«Quitar» no la quito")
  cambia()
  REVISA(vivas() == "" and Md.Oferta() == nil, "la quitaste y la vuelve a ofrecer")
  H.Terminar(true)
end)

PASO("P4: vender y reparar, una sola parada que se marca sola", function()
  libres, gasto = 3, 20
  Md.Olvidar()
  N.dichosSesion.reparar, N.dichosSesion.bolsasLlenas = nil, nil
  REVISA(enRuta(), "no abrio la ruta")
  if not REVISA(vivas() == "vr", "deberia ir una para las dos cosas: " .. vivas()) then return end
  REVISA(N.dichosSesion.reparar and N.dichosSesion.bolsasLlenas, "los otros avisos lo van a repetir")
  -- uno que no repara: aun falta reparar
  quienRepara = false
  FIRE_EVENT("MERCHANT_SHOW") FIRE_EVENT("MERCHANT_CLOSED") RUN_TIMERS(3)
  REVISA(vivas() == "vr", "se dio por hecha con quien no repara")
  quienRepara, libres, gasto = true, 12, 100
  FIRE_EVENT("MERCHANT_SHOW") FIRE_EVENT("MERCHANT_CLOSED") RUN_TIMERS(3)
  REVISA(vivas() == "", "vendio y reparo, y la parada sigue: " .. vivas())
  H.Terminar(true)
end)

PASO("P5: se llenan a medio camino: se ofrece, no entra sola", function()
  libres, gasto = 14, 100
  Md.Olvidar()
  REVISA(enRuta(), "no abrio la ruta")
  REVISA(vivas() == "" and Md.Oferta() == nil, "ofrece sin que haga falta")
  local n = #H._.laMia().pasos
  libres = 2
  cambia()
  REVISA(vivas() == "" and #H._.laMia().pasos == n, "la metio sin preguntar")
  local d = linea()
  if not REVISA(d and d.uno and d.uno[1] == "Sumar" and d.titulo:find("Vender de paso: +", 1, true), "no la ofrece: " .. tostring(d and d.titulo)) then return end
  print("  " .. d.titulo)
  d.uno[2]()
  RUN_TIMERS(3) T.Correr() RUN_TIMERS(3)
  REVISA(vivas() == "v", "el clic no la metio: " .. vivas())
  REVISA(Md.Oferta() == nil, "ya va y la sigue ofreciendo")
  local d2 = linea()
  REVISA(not (d2 and d2.titulo:find("Vender", 1, true)), "tras sumarla lo repite: " .. tostring(d2 and d2.titulo))
  -- P9: se vuelve a pensar: sigue antes de lo que se junta
  H.Ajustar() RUN_TIMERS(4) T.Correr() RUN_TIMERS(3)
  local g = Ru.Personaje().especiales.hacer
  local _, i = paradas(g.steps)
  REVISA(i and i < primeraQueJunta(g.steps), "P9: al acomodarse, vende despues de juntar: " .. tostring(i))
  -- la necesidad se va sin pasar por un comerciante: ya no hay nada que vender
  vendibles = 0
  cambia()
  REVISA(vivas() == "", "no hay nada que vender y la parada sigue")
  vendibles = 3
  H.Terminar(true)
end)

PASO("P5b: con la X no vuelve en esa ruta", function()
  libres = 14
  Md.Olvidar()
  enRuta()
  libres = 2
  cambia()
  local d = linea()
  if not REVISA(d and d.cerrar, "no la ofrece") then return end
  d.cerrar()
  cambia() H.Ajustar() RUN_TIMERS(4) T.Correr()
  REVISA(Md.Oferta() == nil, "le dijiste que no y la vuelve a ofrecer")
  H.Terminar(true)
end)

PASO("P6: nada que vender, o queda lejos", function()
  libres, vendibles = 3, 0
  REVISA(#paradas(arma().pasos) == 0, "sin nada que vender te manda a vender")
  vendibles = 3
  local lugares = Ru.CercaBuscar.Lugares
  Ru.CercaBuscar.Lugares = function(...)
    local l = {}
    for _, p in ipairs(lugares(...) or {}) do if p.map ~= 1417 then l[#l + 1] = p end end
    return l
  end
  REVISA(#paradas(arma().pasos) == 0, "el mas cercano esta en otra zona y entro")
  Ru.CercaBuscar.Lugares = lugares
end)

PASO("P7: el instructor", function()
  libres, gasto = 14, 100
  aprende = { 3, 20000, true }
  REVISA(#paradas(arma().pasos) == 0, "en Arathi no hay instructor de guerrero a la mano y entro")
  local lugares = Ru.CercaBuscar.Lugares
  local yo = Ru.Aqui()
  Ru.CercaBuscar.Lugares = function(t, ...) if t == "class" then return { { map = yo.map, x = yo.x + 1, y = yo.y, kind = "npc", id = 5113 } } end return lugares(t, ...) end
  local r = arma()
  REVISA(#paradas(r.pasos) == 1 and r.md[1].entrenar, "tu instructor queda de paso y no entro")
  dinero = 100
  REVISA(#paradas(arma().pasos) == 0, "sin dinero para aprender te manda igual")
  dinero, aprende = 500000, { 0, 0, false }
  REVISA(#paradas(arma().pasos) == 0, "sin saber si hay algo nuevo te manda igual")
  aprende = { 3, 20000, true }
  Md.Olvidar()
  enRuta()
  REVISA(vivas() == "e", "la ruta no lo trae")
  IsTradeskillTrainer = function() return true end
  FIRE_EVENT("TRAINER_SHOW") FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(3)
  REVISA(vivas() == "e", "uno de oficio la dio por hecha")
  IsTradeskillTrainer = function() return false end
  FIRE_EVENT("TRAINER_SHOW") FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(3)
  REVISA(vivas() == "", "aprendiste y la parada sigue")
  H.Terminar(true)
  aprende = { 0, 0, false }
  Ru.CercaBuscar.Lugares = lugares
end)

PASO("P8: con «Mandados» no se duplica, y la tanda tambien pasa", function()
  libres, gasto = 3, 20
  local r = arma({ cerca = true, mandados = true })
  local n = 0
  for _, s in ipairs(r.pasos) do if s.objetivos and s.objetivos[1].mandado then n = n + 1 end end
  REVISA(n == 1 and #paradas(r.pasos) == 0, "con «Mandados» salieron " .. n .. " paradas para vender")
  Ru.ParaTi.Pedir()
  T.Cuadros(function() return Ru.ParaTi.Estado() == "listo" end, 120, 30)
  local t = Ru.Tanda.Armar(nada)
  REVISA(t.pasos, "no armo la tanda: " .. tostring(t.porque))
  local l = paradas(t.pasos)
  print("  tanda: " .. tostring(t.mdTexto))
  REVISA(#l == 1 and t.md[1].vender and t.md[1].reparar, "la tanda no pasa a vender y reparar")
  REVISA(t.n == #t.partes, "cuenta la parada como mision")
end)

PASO("P10: la segunda ruta de la sesion tambien lo dice", function()
  libres, gasto = 3, 100
  Md.Olvidar()
  REVISA(enRuta(), "no abrio la primera")
  local d = linea()
  REVISA(d and d.titulo:find("va en tu ruta", 1, true), "la primera no lo dice: " .. tostring(d and d.titulo))
  H.Terminar(true)
  TIEMPO(90)
  REVISA(enRuta(), "no abrio la segunda")
  REVISA(vivas() == "v", "la segunda no trae la parada: " .. vivas())
  d = linea()
  if REVISA(d and d.titulo:find("va en tu ruta", 1, true) and d.uno[1] == "Quitar", "la segunda ruta mete la parada sin decirlo: " .. tostring(d and d.titulo)) then
    TIEMPO(Md.DICE + 5)
    d = linea()
    REVISA(not (d and d.titulo:find("va en tu ruta", 1, true)), "pasado su minuto lo sigue diciendo")
  end
  H.Terminar(true)
end)

PASO("P11: la oferta de una ruta que ya acabo no pasa a la que sigue", function()
  libres = 14
  Md.Olvidar()
  enRuta()
  libres = 2
  cambia()
  REVISA(Md.Oferta(), "la prueba necesita una oferta")
  H.Terminar(true)
  REVISA(Md.Oferta() == nil, "acabo la ruta y su oferta sigue viva")
  REVISA(enRuta() and vivas() == "v", "la segunda no trae su parada: " .. vivas())
  linea()
  TIEMPO(Md.DICE + 10)
  local d = linea()
  REVISA(not (d and d.titulo:find("de paso", 1, true)), "ya va en la ruta y la ofrece: " .. tostring(d and d.titulo))
  if d and d.uno and d.uno[1] == "Sumar" then d.uno[2]() RUN_TIMERS(3) T.Correr() RUN_TIMERS(3) end
  REVISA(vivas() == "v", "la parada quedo repetida: " .. vivas())
  H.Terminar(true)
end)

PASO("P12: solo se da por dicho lo que se vio", function()
  libres = 14
  Md.Olvidar()
  enRuta()
  libres = 2
  N.dichosSesion.bolsasLlenas = nil
  -- (el tope de su clase, lleno: la oferta existe y no sale)
  local tope
  for _, r in ipairs(Ln.REGLA) do if r[1] == "vender" then tope = r end end
  local era = tope[3]
  tope[3] = 0
  cambia()
  REVISA(Md.Oferta(), "la prueba necesita una oferta")
  REVISA(linea() == nil, "con el tope lleno salio")
  REVISA(N.dichosSesion.bolsasLlenas == nil, "no se vio y el aviso de bolsas ya se dio por dicho")
  tope[3] = era
  local d = linea()
  REVISA(d and d.titulo:find("de paso", 1, true), "con lugar no sale: " .. tostring(d and d.titulo))
  REVISA(N.dichosSesion.bolsasLlenas, "ya se ve en el recuadro y el otro aviso lo va a repetir")
  H.Terminar(true)
end)

PRUEBA_FIN("1.9.5 paradas")
