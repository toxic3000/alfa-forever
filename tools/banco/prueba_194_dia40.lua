-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.4 (5): el día del 40 en un solo viaje.
--
-- Un guerrero humano sin montura, en las Tierras Altas de Arathi. Con un clic en Planes, la ruta lleva por el buzón, el banco,
-- la subasta, su instructor, el maestro de equitación y quien vende la montura de su raza, y cada parada se marca sola.
--   D1 al 39 y sin oro: ofrece lo que sí se puede (buzón, banco, subasta) y dice cuánto falta; nada de equitación
--   D2 al 40 con el oro: el viaje entero, en orden (primero aprender, luego la montura) y con los de tu raza
--   D3 las paradas se marcan al terminar en cada una; hablar con el maestro sin aprender, o ver la montura sin comprar, no
--   D4 a medio viaje de juntar ya te alcanza: el recuadro ofrece ir por ella; sin nada que hacer, no se ofrece
--   D5 el precio de verdad se lee en el maestro y manda en Planes y en la portada
--   D6 con el banco abierto, una línea del recuadro saca lo que vale, con un clic
--   D8 a quien ya monta, Lya no le ofrece el viaje; y a un celeste también se le lee el precio de su maestro
--   D7 si la ruta se acomoda a medio camino, el orden se respeta
-- Con el código de antes no hay viaje: falla.
PRUEBA_AREA("1.9.4 dia del 40")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 39 })
dofile("tools/banco/ruta170.lua")
local oro, monto, quien, carta = 680000, 0, nil, false
GetMoney = function() return oro end
HasNewMail = function() return carta end
R170.nivel = 39
R170.Poner({})
UnitGUID = function(u) if u == "npc" then return quien and ("Creature-0-1-0-0-" .. quien .. "-0000000001") or nil end return "Player-1-1" end
local N = R170.Entrar()
local K = N.Kit
local Ru, In = NS_OF("Alfa_Rutas"), NS_OF("Alfa_Inicio")
local D4 = Ru.Dia40
if not REVISA(D4 and AlfaRuta.Dia40, "no hay «El día del 40»") then return PRUEBA_FIN("1.9.4 dia del 40") end
AlfaDatos.PrepararIndices() RUN_TIMERS(5)
local rango = N.Cliente.RangoOficio
N.Cliente.RangoOficio = function(l, ...) if l == 762 then return monto, monto > 0 and 75 or 0 end return rango(l, ...) end
local banco, venta = nil, 0
AlfaBolsas.OroDelBanco = function() return banco end
AlfaBolsas.Venta = function() return venta > 0 and 1 or 0, venta end
local sacado = 0
AlfaBolsas.SacarOro = function() sacado = sacado + 1 return true end
local BANCO = { bajo = 60000, alto = 90000, montones = 4, lista = { { nombre = "Mena de hierro", cuantos = 40 }, { nombre = "Paño de seda", cuantos = 20 } } }
local aprende = { 3, 20000, true }
N.PorAprender = function() return unpack(aprende) end

local H, Pl = Ru.Hacer, Ru.Planes
local function pasos()
  local a, out = H._.laMia(), {}
  for i, s in ipairs(a and a.pasos or {}) do out[i] = (tostring(s.objetivos[1].mandado):gsub("^d40:", "")) end
  return out, a
end
local function lista() return table.concat((pasos()), " ") end
local function donde(que) for i, c in ipairs((pasos())) do if c == que then return i end end end
local function marcada(que) local i = donde(que) return i and (Ru.Guia.EstadoPaso(i) ~= "vivo" and Ru.Guia.EstadoPaso(i) ~= "pendiente") or false end
local function limpio(t) return (tostring(t):gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function nivel(n) R170.nivel = n FIRE_EVENT("PLAYER_LEVEL_UP", n) RUN_TIMERS(3) end
local function plan()
  local p = Pl.DesdePlantilla("montura")
  Pl.Seguir(p.id)
  return Pl.Tarjeta()
end
local function empezar(boton) boton() R170.Correr(function() return H._.laMia() ~= nil and not Ru.Tareas.Alguna() end) end

PASO("D1: al 39, lo que sí se puede", function()
  carta, banco, venta = true, BANCO, 5000
  local t = plan()
  REVISA(t.texto:find("el buzón, el banco, la subasta", 1, true), "no dice las paradas: " .. t.texto)
  REVISA(t.texto:find("1 nivel y ", 1, true), "no dice qué falta: " .. t.texto)
  print("  " .. limpio(t.texto))
  local tarjeta = In.Montura.Tarjeta()
  REVISA(tarjeta.accion.texto == "Hacerlo en un viaje" and tarjeta.texto:find("En un solo viaje", 1, true), "la tarjeta de la montura no lo ofrece")
  if not REVISA(t.ir and t.ir[1] == "Hacerlo en un viaje", "el plan no trae el botón") then return end
  empezar(t.ir[2])
  print("  " .. lista())
  local l = pasos()
  REVISA(#l == 3 and l[3] == "subasta", "la subasta va después del buzón y del banco: " .. lista())
  REVISA(H._.nombre() == "Junta para tu montura", "se llama " .. tostring(H._.nombre()))
end)

PASO("D4: a medio viaje te alcanza", function()
  if not H._.laMia() then return end
  local Ln = Ru.Lineas
  FIRE_EVENT("MAIL_CLOSED") RUN_TIMERS(3)
  REVISA(marcada("buzon") and not marcada("banco"), "cerrar el buzón no marcó su parada (y solo esa)")
  REVISA(not Ln.Hay("dia40"), "al 39 ofreció ir por la montura")
  oro = 1300000
  nivel(40)
  FIRE_EVENT("BANKFRAME_CLOSED") RUN_TIMERS(3)
  if not REVISA(Ln.Hay("dia40"), "ya le alcanza y no ofrece ir por ella") then return end
  local d = Ln.Siguiente()
  REVISA(d and d.uno and d.uno[1] == "Ir por ella", "la línea no trae su botón")
  carta = false
  d.uno[2]()
  R170.Correr(function() return donde("equitacion") ~= nil and not Ru.Tareas.Alguna() end)
  REVISA(donde("equitacion") and donde("montura") and not Ln.Hay("dia40"), "el botón no armó el viaje entero: " .. lista())
  -- sin nada que hacer, no se ofrece
  oro, banco, venta = 680000, nil, 0
  nivel(39)
  REVISA(D4.Ofrece() == nil, "sin ventas, sin banco y sin oro lo ofreció")
  monto = 75
  oro = 5000000
  nivel(40)
  REVISA(D4.Ofrece() == nil, "ya sabe montar y lo ofreció")
  monto = 0
end)

PASO("D2: al 40, el viaje entero", function()
  H.Terminar(true)
  carta, banco, oro = true, BANCO, 1300000
  nivel(40)
  local t = plan()
  if not REVISA(t.ir and t.ir[1] == "Hacerlo en un viaje", "el plan no trae el botón") then return end
  empezar(t.ir[2])
  print("  " .. lista())
  local _, a = pasos()
  local e, m = donde("equitacion"), donde("montura")
  REVISA(e and m and e < m, "primero se aprende y luego se compra: " .. lista())
  REVISA(donde("clase") and donde("buzon"), "faltan tu instructor o el buzón: " .. lista())
  REVISA(not donde("banco") and not donde("subasta"), "con el oro completo no hace falta vender: " .. lista())
  local o = a and e and a.pasos[e].objetivos[1]
  REVISA(o and o.mapa == 1429, "el maestro de los humanos está en Elwynn: " .. tostring(o and o.mapa))
  local v = a and m and a.pasos[m].objetivos[1]
  REVISA(v and v.mapa == 1429, "la montura, con quien la vende junto a él: " .. tostring(v and v.mapa))
  REVISA(H._.nombre() == "Tu día del 40", "se llama " .. tostring(H._.nombre()))
end)

PASO("D7: si se acomoda, el orden se respeta", function()
  if not H._.laMia() then return end
  -- quien vende la montura, en los Humedales: queda de paso a Elwynn y por cercanía iría primero
  local raza = D4.DE_RAZA.Human
  local venden = raza.venden
  raza.venden = { 1460 }
  H.Terminar(true)
  empezar(D4.Empezar)
  local _, a = pasos()
  local v = donde("montura") and a.pasos[donde("montura")].objetivos[1]
  REVISA(v and v.mapa == 1437, "la prueba quería la montura en los Humedales: " .. tostring(v and v.mapa))
  REVISA(donde("equitacion") < donde("montura"), "al armarla puso la montura antes: " .. lista())
  R170.Ir(1437, 0.12, 0.50)
  local corrio = 0
  local lanzar = Ru.Tareas.Lanzar
  Ru.Tareas.Lanzar = function(n, ...) if n == "hacer:ajustar" then corrio = corrio + 1 end return lanzar(n, ...) end
  H.Ajustar()
  RUN_TIMERS(5)
  R170.Correr()
  Ru.Tareas.Lanzar = lanzar
  print("  " .. lista() .. " (acomodada " .. corrio .. ")")
  REVISA(corrio > 0, "la ruta no se volvió a pensar")
  REVISA(donde("equitacion") < donde("montura"), "al acomodarse puso la montura antes que equitación: " .. lista())
  raza.venden = venden
  H.Terminar(true)
  R170.Ir(1417, 0.506, 0.450)
  empezar(D4.Empezar)
end)

local servicios = {}
GetNumTrainerServices = function() return #servicios end
GetTrainerServiceInfo = function(i) return servicios[i][1], "", servicios[i][2] end
GetTrainerServiceCost = function(i) return servicios[i][3] end

PASO("D5: el precio de verdad", function()
  oro = 850000
  REVISA(AlfaRuta.CostoMontura() == nil, "sin haber hablado con él ya tenía precio")
  local _, antes = Pl.Equitacion()
  quien, servicios = 5116, { { "Golpe heroico", "available", 9000 } } -- (otro entrenador: no es equitación)
  FIRE_EVENT("TRAINER_SHOW") RUN_TIMERS(2) FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(2)
  REVISA(AlfaRuta.CostoMontura() == nil, "leyó el precio de otro entrenador")
  quien, servicios = 4732, { { "Equitación", "header", 0 }, { "Aprendiz", "available", 700000 }, { "Oficial", "unavailable", 6000000 } }
  FIRE_EVENT("TRAINER_SHOW") RUN_TIMERS(2)
  local _, luego = Pl.Equitacion()
  REVISA(luego == 800000 and antes ~= luego, "el plan no usa lo leído: " .. tostring(antes) .. " y luego " .. tostring(luego))
  local e = In.Montura.Estado()
  REVISA(e.meta.oro == 800000 and e.faltaOro == 0, "la portada no usa lo leído: " .. tostring(e.meta.oro))
  local av = AlfaComodidades and AlfaComodidades.Montar and AlfaComodidades.Montar()
  REVISA(av and av.costo == 700000, "el aviso del 40 no dice lo que cobra tu maestro: " .. tostring(av and av.costo))
  FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(3)
  REVISA(not marcada("equitacion"), "hablar con él sin aprender marcó la parada")
end)

PASO("D3: cada parada, al terminar en ella", function()
  if not donde("equitacion") then return end
  FIRE_EVENT("MAIL_CLOSED") RUN_TIMERS(2)
  REVISA(marcada("buzon"), "el buzón no se marcó")
  local clase = Ru.CercaBuscar.Find("class")
  quien, servicios = clase and clase.id, {}
  FIRE_EVENT("TRAINER_SHOW") RUN_TIMERS(2) FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(2)
  REVISA(marcada("clase"), "tu instructor no se marcó")
  quien = 4732
  FIRE_EVENT("TRAINER_SHOW") RUN_TIMERS(2)
  monto, oro = 1, oro - 700000
  FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(2)
  REVISA(marcada("equitacion") and not marcada("montura"), "aprender equitación no marcó su parada")
  quien = 384
  FIRE_EVENT("MERCHANT_SHOW") FIRE_EVENT("MERCHANT_CLOSED") RUN_TIMERS(2)
  REVISA(H._.laMia() and not marcada("montura"), "ver la montura sin comprarla la marcó")
  FIRE_EVENT("MERCHANT_SHOW") oro = oro - 100000 FIRE_EVENT("MERCHANT_CLOSED") RUN_TIMERS(5)
  R170.Correr()
  REVISA(not H._.ruta(), "con todo hecho, el viaje no terminó")
  local si = {}
  N.RevisarPorProbar()
  for _, x in ipairs(N.PuntosPorProbar()) do si[x.id] = x.estado end
  REVISA(si["rutas.dia40"] == "si" and si["rutas.equitacion"] == "si", "no quedó para revisarlo")
end)

PASO("D6: el banco, desde el recuadro", function()
  monto, oro, banco = 0, 200000, BANCO
  local Ln = Ru.Lineas
  FIRE_EVENT("BANKFRAME_OPENED") RUN_TIMERS(3)
  if REVISA(Ln.Hay("dia40banco"), "con el banco abierto no lo ofrece") then
    local d = Ln.Siguiente()
    print("  " .. limpio(d.titulo) .. " [" .. d.uno[1] .. "]")
    REVISA(sacado == 0, "sacó sin tu clic")
    d.uno[2]()
    REVISA(sacado == 1 and not Ln.Hay("dia40banco"), "el clic no lo sacó")
  end
  FIRE_EVENT("BANKFRAME_OPENED") RUN_TIMERS(3)
  FIRE_EVENT("BANKFRAME_CLOSED") RUN_TIMERS(3)
  REVISA(not Ln.Hay("dia40banco"), "cerrado el banco, la línea sigue")
  oro = 5000000
  FIRE_EVENT("BANKFRAME_OPENED") RUN_TIMERS(3)
  REVISA(not Ln.Hay("dia40banco"), "con el oro completo lo ofreció")
  FIRE_EVENT("BANKFRAME_CLOSED") RUN_TIMERS(2)
end)

PASO("D8: quien ya monta, y los celestes", function()
  local function ofrece()
    for _, p in ipairs(AlfaLya.LoNuevoParaTi(AlfaLya.LoNuevoTodos("1.9.4"), 20)) do if p.texto:find("Vas por tu montura", 1, true) then return true end end
    return false
  end
  nivel(40)
  monto = 0
  REVISA(ofrece(), "sin montura, Lya no dice lo del viaje")
  monto = 75
  REVISA(AlfaInicio.Montura().tiene, "la prueba quería un personaje que ya monta")
  REVISA(not ofrece(), "ya monta y Lya le dice «Vas por tu montura»")
  monto = 0
  local raza, jug = UnitRace, N.Cliente.Jugador
  UnitRace = function() return "Celeste", "Skyborne", 12 end
  N.Cliente.Jugador = function(...) local i = {} for k, v in pairs(jug(...)) do i[k] = v end i.race = "Skyborne" return i end
  Ru.Personaje().equitacion = nil
  -- su viaje lleva las dos paradas, las dos con él (antes de conocerlo: en el lugar que ya sabe Planes)
  H.Terminar(true)
  oro, carta, banco = 1300000, false, nil
  empezar(D4.Empezar)
  local _, a = pasos()
  print("  " .. lista())
  REVISA(donde("equitacion") and donde("montura"), "el viaje de un celeste no lleva equitación y montura: " .. lista())
  local v = donde("montura") and a.pasos[donde("montura")].objetivos[1]
  REVISA(v and v.mapa == 2521, "su montura no está donde su maestro: " .. tostring(v and v.mapa))
  quien, servicios = 265756, { { "Aprendiz", "available", 640000 } }
  FIRE_EVENT("TRAINER_SHOW") RUN_TIMERS(2) FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(2)
  REVISA(AlfaRuta.CostoMontura() == 740000, "a un celeste no se le lee el precio: " .. tostring(AlfaRuta.CostoMontura()))
  UnitRace, N.Cliente.Jugador = raza, jug
end)
PRUEBA_FIN("1.9.4 dia del 40")
