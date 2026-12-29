-- banco: BANCO_FIEL=1
-- Prueba de la 2.0.0 (11): un día completo con todo prendido. Un guerrero orco de nivel 39, sin montura.
--
-- Cada mejora de la 1.9.4 a la 1.9.9 tiene su prueba, sola. Esta las pone juntas, en una sesión y en el orden en que se
-- juegan: Inicio, Mis misiones, la tanda, una misión con las de al lado, caer y revivir, la ciudad con sus mandados, el
-- buzón, la subasta con su lista y lo que te mejora, el banco, el plan de la montura, una mazmorra, el 40 y la montura.
-- Ver tools/banco/dia200.lua: qué vigila en cada parte.
PRUEBA_AREA("2.0.0 un día completo, nivel 39")
AVISOS_REPETIDOS_VIGILAR = true
dofile("tools/banco/dia200.lua")
local D = D200
D.Armar({ bando = "Horda", raza = "Orco", clase = "WARRIOR", nivel = 39, oro = 680000, monto = 0, oficios = { [186] = { 150, 150 } },
  misiones = { { 676, false }, { 677, false }, { 701, true }, { 691, false } }, mapa = { 1417, 0.62, 0.36 }, comerciante = 3410 })
local T = R170
T.metas[676] = { { "Machacador Sartén de Roca", 2, 10 } }
T.metas[677] = { { "Trol Secacorteza", 3, 8 } }
T.metas[691] = { { "Cinturón raído", 1, 10, "item" } }
local N, Ru = D.Entrar()
local H, Td = Ru.Hacer, Ru.Tanda

D.Parte("todo prendido, también lo que viene apagado", function() REVISA(D.TodoPrendido() > 0, "no prendió nada") end)
D.Parte("Inicio y las páginas que más usa", function()
  for _, p in ipairs({ "inicio", "rutas", "planes", "comercio", "mazmorras" }) do D.Abrir(p) end
  D.Cerrar()
end)
D.Parte("la tanda", function()
  Td.PonerRato(60)
  Td.Empezar()
  T.Cuadros(function() return H._.ruta() ~= nil end, 120, 30)
  REVISA(H._.ruta() and H._.ruta().tanda, "no se armó la tanda")
  D.Rato(120)
  H.Terminar(true)
end)
D.Parte("sigue una misión, con las de al lado", function()
  AlfaRuta.LlevameMision(677)
  T.Correr() D.Rato(20)
  REVISA(Ru.Seguida.Actual() == 677, "no sigue la misión")
  for i = 4, 8 do
    T.metas[677][1][2] = i
    D.Pelea(10)
    D.Evento("QUEST_LOG_UPDATE") D.Rato(10)
  end
  T.Terminar(677) D.Rato(20)
  T.Entregar(677) D.Rato(20)
  T.Entregar(701) D.Rato(20)
end)
D.Parte("cae y revive, dos veces en el mismo lugar", function() D.Caer() D.Rato(60) D.Caer() D.Rato(60) end)
D.Parte("la ciudad con mandados", function()
  D.carta = true
  S198.Bolsas({ { 4306, 20 }, { 2772, 20 }, { 5000, 1 }, { 1710, 5 } })
  for id, p in pairs({ [4306] = 900, [2772] = 800, [1710] = 1500, [4234] = 700 }) do S198.Precio(id, p) end
  T.Ir(1454, 0.50, 0.70) T.Correr() D.Rato(30)
  for _, k in ipairs({ "entregar", "cerca", "oro", "mandados" }) do H.Elegir(k, k == "mandados") end
  H.Olvidar() H.Opciones() T.Correr()
  H.Empezar() T.Correr() D.Rato(20)
  local a = H._.laMia()
  print("   paradas: " .. (a and #a.pasos or 0))
  REVISA(a and #a.pasos >= 2, "la vuelta por la ciudad no trae sus paradas")
end)
D.Parte("el buzón", function()
  D.Buzon({ { tipo = "seller", n = "Paño de seda", puja = 20000, comision = 1000, dinero = 19000, asunto = "Venta" },
    { tipo = "buyer", n = "Espaldares a rayas", puja = 9000, objeto = 5001, asunto = "Subasta ganada" } })
  local s = NS_OF("Alfa_Comercio").Semana(7)
  REVISA(s.ventas == 1 and s.compras == 1, "la semana quedó con " .. s.ventas .. " ventas y " .. s.compras .. " compras")
end)
D.Parte("la subasta: su lista y lo que te mejora", function()
  S198.Abrir() D.Rato(20)
  local p = NS_OF("Alfa_Comercio").Vender.Panel()
  REVISA(p and p:IsShown() and #S198.Textos(p) > 10, "el panel de la subasta no sale")
  S198.Publicar(4306, 20, 900) D.Rato(10)
  S198.Cerrar() D.Rato(5)
end)
D.Parte("el banco", D.Banco)
D.Parte("el comerciante y un instructor", function()
  D.Comerciante(3410)
  D.Instructor(3353, { { "Golpe heroico", "available", 9000 } })
  if H._.ruta() then H.Terminar(true) end
end)
D.Parte("Planes: la montura", function()
  local p = Ru.Planes.DesdePlantilla("montura")
  Ru.Planes.Seguir(p.id)
  D.Abrir("planes") D.Rato(20)
  local t = Ru.Planes.Tarjeta()
  REVISA(t and t.texto ~= "" and t.ir, "la tarjeta del plan sale sin texto o sin botón")
  D.Cerrar()
end)
D.Parte("una mazmorra, con su jefe y una caída", function()
  D.Mazmorra(3065, 3)
  D.Caer()
  FIEL_MAZMORRA_SALIR()
  T.Ir(1417, 0.62, 0.36)
  D.Rato(60)
end)
D.Parte("sube a 40 y se va por la montura", function()
  D.Subir(40)
  D.oro = 1300000 D.Evento("PLAYER_MONEY") D.Rato(20)
  Ru.Dia40.Empezar()
  T.Correr(function() return H._.laMia() ~= nil and not Ru.Tareas.Alguna() end)
  REVISA(H._.laMia() and H._.nombre() == "Tu día del 40", "no se arma el viaje: " .. tostring(H._.nombre()))
  D.Instructor(4752, { { "Aprendiz", "available", 700000 } }, function() D.monto = 75 D.oro = D.oro - 700000 end)
  D.Evento("SKILL_LINES_CHANGED") D.Rato(10)
  D.quien = 3362 D.Evento("MERCHANT_SHOW") D.oro = D.oro - 100000 D.Evento("PLAYER_MONEY") D.Evento("MERCHANT_CLOSED") D.quien = nil
  D.Rato(30)
  REVISA(AlfaInicio.Montura().tiene, "no se dio cuenta de que ya monta")
  D.Abrir("inicio") D.Abrir("planes") D.Cerrar()
end)
D.Fin()
