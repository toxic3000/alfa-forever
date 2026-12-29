-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.8 (4): una sola parada en la ciudad.
--
-- «Mandados» solo pasaba por el comerciante (siempre, aunque no trajeras nada) y por tu instructor, y «Al final, a la
-- ciudad» era otra ruta que hacía lo mismo con su propia cuenta. Ahora es una: buzón, banco, subasta, comerciante e
-- instructores, en ese orden y solo lo que tienes pendiente.
--   C1 sin nada pendiente la casilla se apaga y dice por qué     C2 con todo, la ruta lleva las seis paradas en su orden
--   C3 cada parada se marca al cerrar su ventana, y reordenar no cambia el orden
--   C4 sin dinero o sin el nivel, ningún instructor; de un oficio, el que enseña TU rango, y si saliste sin pagar, espera
--   C5 al entrar a la ciudad con dos cosas o más, una línea, una vez; con una, nada; en la del otro bando, nada
--   C6 «Al final, a la ciudad» es la misma ruta; sin nada pendiente no hace nada
--   C7 lo que dice de «esta ciudad» se arma en esta ciudad, aunque el instructor de tu clase esté en otra
--   C8 el rango aprendido con otro instructor también marca la parada     C9 el de montar o el de armas no es el de tu clase
--   C10 si llegas con una ruta en marcha o el recuadro plegado, la línea sale cuando ya se puede, una vez
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.9.8 una parada en la ciudad")
local T = R170
T.Poner({})
local oro, carta, quien, deOficio = 680000, false, nil, false
GetMoney = function() return oro end
HasNewMail = function() return carta end
IsTradeskillTrainer = function() return deOficio end
UnitGUID = function(u) if u == "npc" then return quien and ("Creature-0-1-0-0-" .. quien .. "-0000000001") or nil end return "Player-1-1" end
local N = T.Entrar()
local Ru, Co = T.Ru, NS_OF("Alfa_Comercio")
local H, Ln, Of = Ru.Hacer, Ru.Lineas, Ru.OficiosGuia
AlfaDatos.CargarObjetos() AlfaDatos.PrepararIndices() RUN_TIMERS(5)

-- Lo que tienes pendiente
local cobrar, banco, venta, desgaste, porSubastar, aprende, mina = 0, nil, 0, 100, 0, { 0, 0, true }, 122
AlfaComercio.PorCobrar = function() return cobrar end
AlfaBolsas.OroDelBanco = function() return banco end
AlfaBolsas.Venta = function() return venta > 0 and 3 or 0, venta end
AlfaInicio.Bolsas = function() return 12, 4 end
AlfaInicio.Desgaste = function() return desgaste, 35, 15 end
Co.AnalizarBolsas = function()
  return porSubastar > 0 and { { id = 4306, cantidad = 20, cat = "subastar", total = porSubastar, c = { info = { nombre = "Paño de seda" } } } } or {}, { consejo = 0 }, 0
end
Co.NoVender = function() return false end
N.PorAprender = function() return unpack(aprende) end
local habilidad = Of.Habilidad
Of.Habilidad = function(l) if l == 186 then return mina, 150 end if l == 164 or l == 185 or l == 356 or l == 129 then return nil end return habilidad(l) end
local function todo() cobrar, banco, venta, desgaste, porSubastar, aprende, mina, oro = 2, { bajo = 60000, alto = 90000, lista = { { nombre = "Mena de hierro" } } }, 5000, 30, 40000, { 3, 20000, true }, 150, 680000 end
local function nada() cobrar, banco, venta, desgaste, porSubastar, aprende, mina, carta = 0, nil, 0, 100, 0, { 0, 0, true }, 122, false end

local function pasos()
  local a, out = H._.laMia(), {}
  for i, s in ipairs(a and a.pasos or {}) do out[i] = (tostring(s.objetivos[1].mandado):gsub("^cd:", "")) end
  return out, a
end
local function lista() return table.concat((pasos()), " ") end
local function paso(que) local l, a = pasos() for i, c in ipairs(l) do if c == que then return i, a.pasos[i].objetivos[1] end end end
local function hecho(que) local i = paso(que) local e = i and Ru.Guia.EstadoPaso(i) return i ~= nil and e ~= "vivo" and e ~= "pendiente" end
local function casilla()
  H.Olvidar()
  H.Opciones()
  T.Correr()
  for _, o in ipairs(H.Opciones()) do if o.clave == "mandados" then return o end end
end
local function empezar()
  for _, k in ipairs({ "entregar", "cerca", "oro", "mandados" }) do H.Elegir(k, k == "mandados") end
  H.Olvidar()
  H.Opciones()
  T.Correr()
  local ok, por = H.Empezar()
  T.Correr()
  return ok, por
end
T.Ir(1455, 0.50, 0.60) -- Forjaz
T.Correr()

PASO("C1: sin nada pendiente no hay a qué ir", function()
  nada()
  local o = casilla()
  print("PRUEBA: " .. tostring(o.texto) .. " | " .. tostring(o.porque))
  REVISA(o.puede == false and type(o.porque) == "string", "la casilla se puede marcar sin nada que hacer")
  venta = 40 -- (una baratija de 40 de cobre no es motivo)
  REVISA(casilla().puede == false, "manda a vender por 40 de cobre")
end)

PASO("C2: con todo, una sola ruta en su orden", function()
  todo()
  local o = casilla()
  print("PRUEBA: " .. tostring(o.texto))
  REVISA(o.puede and o.texto:find("buzón, banco, subasta", 1, true), "la casilla no dice qué tienes pendiente: " .. tostring(o.texto))
  REVISA(not o.texto:find("puede haber", 1, true), "ya sabe que se vendió y dice «puede haber»")
  cobrar, carta = 0, true
  REVISA(casilla().texto:find("puede haber", 1, true), "con una carta que no ha visto no dice «puede haber»")
  empezar()
  print("PRUEBA: " .. lista())
  REVISA(lista() == "buzon banco subasta vender clase oficio:186", "no van las seis en su orden: " .. lista())
  local _, m = paso("oficio:186")
  local da = false
  for _, x in ipairs(AlfaDatos.Oficio(186).rangos[3]) do da = da or m and x == m.pnj end
  REVISA(da, "ese instructor de Minería no enseña tu rango: " .. tostring(m and m.pnj))
  local _, a = pasos()
  for i, s in ipairs(a and a.pasos or {}) do
    local g = s.objetivos[1]
    REVISA(g.mapa == 1455, "la parada " .. i .. " te saca de Forjaz: " .. tostring(g.mapa))
    REVISA(not g.pnj or AlfaDatos.Info(g.pnj).lado ~= "H", "la parada " .. i .. " es de la otra facción")
  end
end)

PASO("C3: cada parada se marca al terminar en ella, y el orden aguanta", function()
  if not H._.laMia() then REVISA(false, "no hay ruta") return end
  FIRE_EVENT("MAIL_CLOSED") RUN_TIMERS(2)
  REVISA(hecho("buzon") and not hecho("banco"), "cerrar el buzón no marcó su parada, y solo esa")
  T.Ir(1455, 0.70, 0.85) -- (la otra punta: por cercanía iría primero otra)
  H.Ajustar() RUN_TIMERS(5) T.Correr()
  print("PRUEBA: acomodada: " .. lista())
  local l = lista()
  REVISA(l:find("banco subasta vender clase oficio:186", 1, true), "al acomodarse cambió el orden: " .. l)
  FIRE_EVENT("BANKFRAME_CLOSED") RUN_TIMERS(1) REVISA(hecho("banco"), "el banco no se marcó")
  FIRE_EVENT("AUCTION_HOUSE_CLOSED") RUN_TIMERS(1) REVISA(hecho("subasta"), "la subasta no se marcó")
  CanMerchantRepair = function() return true end
  FIRE_EVENT("MERCHANT_SHOW") FIRE_EVENT("MERCHANT_CLOSED") RUN_TIMERS(1) REVISA(hecho("vender"), "el comerciante no se marcó")
  quien, deOficio = 5113, false
  FIRE_EVENT("TRAINER_SHOW") FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(1)
  REVISA(hecho("clase") and not hecho("oficio:186"), "tu instructor no se marcó, o marcó también el del oficio")
  local _, m = paso("oficio:186")
  quien, deOficio, mina = m and m.pnj, true, 150
  FIRE_EVENT("TRAINER_SHOW") FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(3)
  REVISA(H._.laMia() == nil or hecho("oficio:186"), "el del oficio no se marcó")
  H.Terminar(true)
end)

PASO("C4: ni sin dinero, ni sin nivel, ni al que no le quisiste pagar", function()
  todo()
  aprende = { 3, 900000, true }
  empezar()
  print("PRUEBA: " .. lista())
  REVISA(not paso("clase"), "manda con un instructor que no puede pagar")
  REVISA(not paso("oficio:186"), "saliste sin aprender Minería y te vuelve a mandar con el mismo dinero")
  H.Terminar(true)
  oro, aprende = 860000, { 3, 20000, false } -- (y a uno que Alfa nunca ha visto, tampoco)
  empezar()
  REVISA(paso("oficio:186"), "ya traes más dinero y no vuelve a salir")
  REVISA(not paso("clase"), "manda con un instructor del que no sabe nada")
  H.Terminar(true)
  T.nivel = 19
  empezar()
  REVISA(not paso("oficio:186"), "manda a aprender un rango que pide nivel 20")
  H.Terminar(true)
  T.nivel = 36
end)

PASO("C5: al entrar a la ciudad, una línea, una vez", function()
  Ru.Rastreador.Mostrar()
  local function entrar(mapa, x, y) T.Ir(1417, 0.506, 0.450) T.Correr() RUN_TIMERS(8) Ln.Olvidar() T.Ir(mapa, x, y) RUN_TIMERS(8) T.Correr() return Ln.Hay("ciudad") end
  nada()
  venta = 5000
  REVISA(not entrar(1455, 0.50, 0.60), "con una sola cosa pendiente sale la línea")
  todo()
  if not REVISA(entrar(1455, 0.50, 0.60), "con seis cosas pendientes no sale nada") then return end
  local d = Ln.Siguiente()
  print("PRUEBA: " .. d.titulo .. " [" .. d.uno[1] .. "]")
  REVISA(d.titulo:find("buzón", 1, true) and d.titulo:find("subasta", 1, true), "no dice qué hay pendiente")
  Ln.Poner("dia40banco", { titulo = "Sacar lo del banco" }) -- (con el banco abierto)
  REVISA(Ln.Siguiente().titulo == "Sacar lo del banco", "la línea de la ciudad tapa la de sacar lo del banco, con el banco abierto")
  Ln.Quitar("dia40banco")
  REVISA(Ln.Hay("ciudad"), "al cerrar el banco se perdió la línea de la ciudad")
  Ln.Olvidar()
  T.Ir(1455, 0.30, 0.60) RUN_TIMERS(8) T.Correr()
  REVISA(not Ln.Hay("ciudad"), "en la misma visita salió dos veces")
  REVISA(not entrar(1454, 0.50, 0.70), "sale en la ciudad de la otra facción")
  REVISA(entrar(1455, 0.50, 0.60), "en otra visita ya no sale")
  Ln.Siguiente().uno[2]()
  T.Correr()
  REVISA(lista():find("^buzon banco subasta vender"), "el botón no arma la ruta: " .. lista())
  REVISA(not Ln.Hay("ciudad"), "la línea sigue con la ruta ya en marcha")
  H.Terminar(true)
end)

PASO("C6: «Al final, a la ciudad» es la misma", function()
  nada()
  N.PonerAjuste("rutas.cerrarCiudad", true)
  local function cerrar()
    Ru.Personaje().cerrarCuenta = { inicio = time() - 300, xp = 0, n = 2, dentro = {}, hechas = {}, ciudad = true }
    Ru.CerrarTodo.Festejar(Ru.Personaje().cerrarCuenta)
    RUN_TIMERS(12) T.Correr()
  end
  cerrar()
  REVISA(H._.laMia() == nil and Ru.Personaje().ciudad == nil, "sin nada pendiente manda a la ciudad")
  venta, porSubastar = 5000, 40000
  cerrar()
  print("PRUEBA: " .. lista())
  REVISA(lista() == "subasta vender", "al cerrar tus misiones no armó la ruta de lo pendiente: " .. lista())
  H.Terminar(true)
end)

-- (el instructor: el de otra clase)
local function deClase(token, id, que)
  local uc, jug = UnitClass, N.Cliente.Jugador
  UnitClass = function(u, ...) if u == "player" then return token, token, id end return uc(u, ...) end
  N.Cliente.Jugador = function(...) local p = jug(...) if type(p) ~= "table" then return p end local q = {} for k, v in pairs(p) do q[k] = v end q.class = token return q end
  Ln.Olvidar()
  que()
  UnitClass, N.Cliente.Jugador = uc, jug
end
local function llegar(mapa, x, y) T.Ir(1417, 0.506, 0.450) T.Correr() RUN_TIMERS(8) Ln.Olvidar() T.Ir(mapa, x, y) RUN_TIMERS(8) T.Correr() return Ln.Hay("ciudad") end

PASO("C7: lo de «esta ciudad» se hace en esta ciudad, aunque tu instructor esté en otra", function()
  for _, c in ipairs({ { "WARLOCK", 9, 1457, 0.50, 0.50 }, { "DRUID", 11, 1455, 0.50, 0.60 } }) do
    deClase(c[1], c[2], function()
      nada()
      cobrar, venta, aprende, oro = 2, 5000, { 3, 20000, true }, 680000
      if not REVISA(llegar(c[3], c[4], c[5]), c[1] .. ": no sale la línea") then return end
      local d = Ln.Siguiente()
      print("PRUEBA: " .. c[1] .. " " .. d.titulo)
      REVISA(not d.titulo:find("instructor", 1, true), c[1] .. ": dice que su instructor está en esta ciudad")
      d.uno[2]()
      T.Correr()
      local l, a = pasos()
      print("PRUEBA: " .. table.concat(l, " "))
      REVISA(table.concat(l, " ") == "buzon vender", c[1] .. ": armó «" .. table.concat(l, " ") .. "»")
      for _, s in ipairs(a and a.pasos or {}) do REVISA(s.objetivos[1].mapa == c[3], c[1] .. ": te manda a " .. tostring(s.objetivos[1].mapa)) end
      H.Terminar(true)
      -- la casilla de Inicio, igual; y si solo falta el instructor, sí te lleva a donde está
      empezar()
      REVISA(lista() == "buzon vender", c[1] .. ": «Mandados» arma «" .. lista() .. "»")
      H.Terminar(true)
      cobrar, venta = 0, 0
      empezar()
      local _, m = paso("clase")
      REVISA(m and m.mapa ~= c[3], c[1] .. ": con solo aprender pendiente no lleva a otra ciudad")
      H.Terminar(true)
    end)
  end
end)

PASO("C8: con otro instructor que enseña el mismo rango, la parada queda hecha", function()
  T.Ir(1455, 0.50, 0.60) T.Correr()
  local tope = 150
  local mia = Of.Habilidad
  Of.Habilidad = function(l) if l == 186 then return mina, tope end return mia(l) end
  nada()
  mina, oro, cobrar = 150, 990000, 2
  empezar()
  local _, m = paso("oficio:186")
  if not REVISA(m, "no hay parada de Minería: " .. lista()) then return end
  local otro
  for _, x in ipairs(AlfaDatos.Oficio(186).rangos[3]) do if x ~= m.pnj then otro = x end end
  quien, deOficio = 999999, true
  FIRE_EVENT("TRAINER_SHOW") FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(3)
  REVISA(not hecho("oficio:186"), "hablar con otro sin aprender la marcó")
  quien = otro
  FIRE_EVENT("TRAINER_SHOW")
  tope = 225
  FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(3)
  REVISA(hecho("oficio:186"), "aprendiste con " .. tostring(otro) .. " (no con " .. tostring(m.pnj) .. ") y sigue pendiente")
  H.Terminar(true)
  tope = 150
  empezar()
  tope = 225
  FIRE_EVENT("SKILL_LINES_CHANGED") RUN_TIMERS(3) -- (el juego lo dice después de cerrar)
  REVISA(hecho("oficio:186"), "tu oficio ya subió de rango y la parada sigue")
  H.Terminar(true)
  Of.Habilidad = mia
end)

PASO("C9: el de montar o el de armas no es tu instructor de clase", function()
  local function con(id) quien, deOficio = id, false FIRE_EVENT("TRAINER_SHOW") FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(1) end
  nada()
  cobrar, aprende = 2, { 3, 20000, true }
  empezar()
  if not REVISA(paso("clase"), "no hay parada de clase: " .. lista()) then return end
  con(4732) REVISA(not hecho("clase"), "el maestro de equitación la marcó")
  con(13084) REVISA(not hecho("clase"), "el maestro de armas la marcó")
  local _, m = paso("clase")
  local otro
  for _, x in ipairs(AlfaDatos.Instructores(0, 1)) do if x ~= m.pnj then otro = x end end
  con(otro) REVISA(hecho("clase"), "otro instructor de tu clase (" .. tostring(otro) .. ") no la marcó")
  H.Terminar(true)
  empezar()
  con(nil) REVISA(hecho("clase"), "sin saber con quién hablaste, la parada ya no se marca")
  H.Terminar(true)
  empezar()
  aprende = { 0, 0, true }
  con(4732) REVISA(hecho("clase"), "ya no te falta nada por aprender y sigue pendiente")
  H.Terminar(true)
end)

PASO("C10: si llegas con una ruta en marcha, la línea sale al terminarla", function()
  nada()
  cobrar, venta, porSubastar = 2, 5000, 40000
  T.Ir(1417, 0.506, 0.450) T.Correr() RUN_TIMERS(8)
  empezar()
  if not REVISA(H._.laMia(), "no hay ruta en marcha") then return end
  REVISA(not llegar(1455, 0.50, 0.60), "sale la línea con la ruta en marcha")
  H.Terminar(true)
  RUN_TIMERS(30) T.Correr() RUN_TIMERS(10)
  REVISA(Ln.Hay("ciudad"), "acabó la ruta en la ciudad y no dice lo pendiente")
  Ln.Quitar("ciudad")
  RUN_TIMERS(60) T.Correr()
  REVISA(not Ln.Hay("ciudad"), "en la misma visita salió dos veces")
  -- con el recuadro plegado al entrar
  local a_la_vista = Ln.ALaVista
  Ln.ALaVista = function() return false end
  REVISA(not llegar(1455, 0.50, 0.60), "sale con el recuadro plegado")
  Ln.ALaVista = a_la_vista
  RUN_TIMERS(30) T.Correr()
  REVISA(Ln.Hay("ciudad"), "abres el recuadro y no dice lo pendiente")
end)

PASO("al final", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
