-- banco: BANCO_FIEL=1
-- Prueba de la 2.0.0 (11): el primer día de alguien nuevo, sin nada guardado: humano de nivel 1 de la Alianza.
-- Ver prueba_200_dia_completo.lua y dia200.lua. Lo que más importa aquí: nada le habla de monturas, oro ni mazmorras que no
-- tiene, y ninguna página truena sin precios, sin historia y sin guía.
PRUEBA_AREA("2.0.0 el primer día, nivel 1")
AVISOS_REPETIDOS_VIGILAR = true
dofile("tools/banco/dia200.lua")
local D = D200
D.Armar({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 1, oro = 0, misiones = {}, mapa = { 1429, 0.482, 0.42 }, comerciante = 78 })
local T = R170
T.TITULOS[783], T.TITULOS[7], T.TITULOS[33], T.TITULOS[15] = "Una amenaza interna", "Limpieza del campamento", "Lobos en la frontera", "Investigar la mina"
T.metas[7] = { { "Alimaña kóbold", 0, 8 } }
T.metas[33] = { { "Carne de lobo", 0, 8, "item" } }
local N, Ru = D.Entrar()

D.Parte("todas las páginas, sin datos", function()
  local n = 0
  for _, pg in ipairs(N.Ventana and N.Ventana.Paginas and N.Ventana.Paginas() or AlfaOptions and NS_OF("Alfa").Options.Pages() or {}) do D.Abrir(pg.key, 2) n = n + 1 end
  if n == 0 then for _, p in ipairs({ "inicio", "rutas", "planes", "comercio", "mazmorras", "builds", "bolsas", "oficios", "pesca", "mundo", "combate", "comodidades", "enciclopedia", "dia", "manada", "curacion", "recoleccion", "lya" }) do D.Abrir(p, 2) end end
  D.Cerrar()
end)
D.Parte("su primera misión", function()
  T.Tomar(783) D.Rato(30) T.Terminar(783) D.Rato(10) T.Entregar(783) D.Rato(10)
  T.Tomar(7) T.Tomar(33) D.Rato(20)
  AlfaRuta.LlevameMision(7) T.Correr() D.Rato(20)
  for i = 1, 8 do T.metas[7][1][2] = i T.metas[33][1][2] = i D.Pelea(10) D.Evento("QUEST_LOG_UPDATE") D.Rato(20) end
  T.Terminar(7) T.Terminar(33) D.Rato(20)
  D.Subir(2)
  T.Entregar(7) T.Entregar(33) D.Rato(20)
  D.Subir(3)
end)
D.Parte("una tanda", function()
  Ru.Tanda.Empezar()
  T.Cuadros(function() return Ru.Hacer._.ruta() ~= nil end, 60, 30)
  D.Rato(120)
  if Ru.Hacer._.ruta() then Ru.Hacer.Terminar(true) end
end)
D.Parte("cae, revive y vende", function()
  D.Caer() D.Rato(60)
  D.oro = 120 D.Evento("PLAYER_MONEY") D.Comerciante(78)
  D.Instructor(911, { { "Carga", "available", 100 } })
end)
D.Parte("lo que no es de su nivel no sale", function()
  D.Abrir("inicio")
  local w = rawget(_G, "AlfaOptions")
  for _, x in ipairs(w and T.Textos(w) or {}) do
    if x.fs:IsVisible() then REVISA(not x.t:find("tu montura", 1, true) and not x.t:find("Te falta 1 niveles", 1, true), "en Inicio, a un nivel 3: " .. x.t) end
  end
  D.Cerrar()
  for q = 4, 6 do D.Subir(q) D.Rato(120) end
end)
D.Parte("Villadorada y la ciudad", function()
  T.Ir(1429, 0.43, 0.65) D.Rato(60)
  T.Ir(1453, 0.60, 0.70) D.Rato(30)
  D.Buzon({}) D.Banco()
end)
D.Fin()
