-- banco: BANCO_FIEL=1
-- Prueba de la 2.0.0 (11): un día completo de nivel 60, con todo prendido. Ver prueba_200_dia_completo.lua y dia200.lua.
--
-- Al 60 ya no hay experiencia: aquí se mira lo de después (Inicio, qué sigue, Planes de oro, dos misiones, el mercado, el banco,
-- caer y dos vueltas a una mazmorra) y que no salga nada de «subir de nivel».
PRUEBA_AREA("2.0.0 un día completo, nivel 60")
AVISOS_REPETIDOS_VIGILAR = true
dofile("tools/banco/dia200.lua")
local D = D200
D.Armar({ bando = "Horda", raza = "Orco", clase = "WARRIOR", nivel = 60, oro = 4000000, monto = 75, oficios = { [186] = { 300, 300 }, [164] = { 300, 300 } },
  misiones = { { 977, false }, { 3783, false }, { 5163, true } }, mapa = { 1452, 0.60, 0.38 }, comerciante = 3410 })
local T = R170
T.metas[977] = { { "Cuerno de yeti", 1, 2, "item" } }
T.metas[3783] = { { "Pelaje de yeti", 2, 10, "item" } }
local N, Ru = D.Entrar()
local H = Ru.Hacer

D.Parte("Inicio y las páginas que más usa", function()
  for _, p in ipairs({ "inicio", "dia", "rutas", "planes", "builds", "mazmorras", "comercio" }) do D.Abrir(p) end
  local u = Ru.PaginaUI
  local t = u and u.linea and u.linea.Boton:IsShown() and u.linea.Boton.Texto:GetText()
  REVISA(t ~= "Armar mi tanda" and t ~= "Empezar la tanda", "al 60 ofrece una tanda de experiencia")
  D.Cerrar()
end)
D.Parte("sigue una misión", function()
  AlfaRuta.LlevameMision(3783)
  T.Correr() D.Rato(20)
  for i = 4, 10, 2 do T.metas[3783][1][2] = i D.Pelea(10) D.Evento("QUEST_LOG_UPDATE") D.Rato(10) end
  T.Terminar(3783) D.Rato(20) T.Entregar(3783) D.Rato(20) T.Entregar(5163) D.Rato(20)
end)
D.Parte("cae y revive", function() D.Caer() D.Rato(60) end)
D.Parte("un plan de oro", function()
  local p = Ru.Planes.DesdePlantilla("epica") or Ru.Planes.DesdePlantilla("oficios")
  if p then Ru.Planes.Seguir(p.id) end
  D.Abrir("planes") D.Rato(20) D.Cerrar()
end)
D.Parte("la ciudad con mandados, el buzón, la subasta y el banco", function()
  D.carta = true
  S198.Bolsas({ { 4306, 20 }, { 2772, 20 }, { 5000, 1 }, { 1710, 5 } })
  for id, p in pairs({ [4306] = 900, [2772] = 800, [1710] = 1500 }) do S198.Precio(id, p) end
  T.Ir(1454, 0.50, 0.70) T.Correr() D.Rato(30)
  for _, k in ipairs({ "entregar", "cerca", "oro", "mandados" }) do H.Elegir(k, k == "mandados") end
  H.Olvidar() H.Opciones() T.Correr() H.Empezar() T.Correr() D.Rato(20)
  REVISA(H._.laMia(), "la vuelta por la ciudad no se armó")
  D.Buzon({ { tipo = "seller", n = "Paño de seda", puja = 20000, comision = 1000, dinero = 19000, asunto = "Venta" } })
  S198.Abrir() D.Rato(20) S198.Publicar(4306, 20, 900) D.Rato(10) S198.Cerrar()
  D.Banco() D.Comerciante(3410)
  if H._.ruta() then H.Terminar(true) end
end)
D.Parte("dos vueltas a una mazmorra", function()
  for _ = 1, 2 do D.Mazmorra(3065, 3) FIEL_MAZMORRA_SALIR() T.Ir(1452, 0.60, 0.38) D.Rato(120) end
end)
D.Fin()
