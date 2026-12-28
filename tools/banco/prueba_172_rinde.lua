-- banco: BANCO_FIEL=1
-- 1.7.2 (12 y 13): «Tu ruta» dice cuanta experiencia da, y la que da poco por lo que tarda no entra sola: se ofrece.
-- El caso: nivel 23 en Astranaar. La 1010 da 780 por unos 6 minutos; las otras que hay por ahi, de 680 a 2,000 y casi todas mas rapido.
PRUEBA_AREA("1.7.2 lo que rinde")
dofile("tools/banco/ruta170.lua")
R170.nivel = 23
R170.Poner({})
C_QuestLog.GetQuestDifficultyLevel = function() return 22 end
for q, t in pairs({ [1010] = "Cabello de Bathran", [991] = "Raene", [1008] = "Zoram" }) do R170.TITULOS[q] = t end
local N = R170.Entrar()
local T, Ru = R170, R170.Ru
N.Viaje._p.sincrono = true
local H, G = AlfaRuta.Hacer, Ru.Guia
local POBRE, MIA = 1010, "mis-rutas/hacer"
local function correr() T.Correr() RUN_TIMERS(4) T.Correr() end
local function enRuta()
  local out = {}
  local g = G.Actual()
  for _, p in ipairs(g and g.pasos or {}) do for _, o in ipairs(p.objetivos) do if o.mision then out[o.mision] = true end end end
  return out
end
local function cuantas(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
local function resumen() H.Opciones() correr() H.Resumen() correr() return H.Resumen() end
local function ir(mapa, x, y) H.Olvidar() T.Ir(mapa, x, y) correr() end

local r
PASO("tu ruta dice cuanta experiencia da", function()
  ir(1440, 0.35, 0.49)
  r = resumen()
  print("PRUEBA: " .. tostring(r and r.titulo) .. " | " .. tostring(r and r.texto))
  if not REVISA(r and r.estado == "lista", "no armo la ruta") then return end
  REVISA(r.titulo:find("min", 1, true), "no dice cuanto tarda: " .. r.titulo)
  REVISA(r.texto:find("^unos [%d,]+ de experiencia"), "no dice cuanta experiencia da: " .. r.texto)
end)

PASO("la que da poco por lo que tarda no entra sola", function()
  REVISA(H.Empezar() == true, "no empezo")
  correr()
  local q = enRuta()
  REVISA(not q[POBRE], "metio la " .. POBRE .. ", que da poco por lo que tarda")
  REVISA(q[1008] and q[991] and cuantas(q) == 4, "faltan las que si valen: van " .. cuantas(q))
  -- lo que dice es lo que de verdad dan las que van (1.9.4: entregarlas y lo que matas para hacerlas)
  local xp, solo = 0, 0
  for m in pairs(q) do
    xp = xp + Ru.Rinde.Completa(m, Ru.Indice.PasosMision(Ru.BD.Mision(m), Ru.Aqui())).total
    solo = solo + (Ru.XPMision(m) or 0)
  end
  REVISA(xp > solo and solo == 5580, "no suma lo que matas: " .. xp .. " contra " .. solo)
  REVISA(r.texto:find(Ru.Miles(xp) .. " de experiencia", 1, true), "dice «" .. r.texto .. "» y dan " .. xp)
end)

PASO("se ofrece con sus minutos y lo que da, y con un toque entra", function()
  local o = H.Oferta and H.Oferta()
  if not REVISA(o, "no la ofrece") then return end
  print("PRUEBA: oferta " .. o.texto)
  REVISA(o.texto:find("Bathran", 1, true) and o.texto:find("min", 1, true) and o.texto:find("+780 XP", 1, true), "la oferta no dice que, cuanto suma y cuanto da: " .. o.texto)
  -- acomodar la ruta no la pierde
  H.Ajustar() correr()
  REVISA(H.Oferta() and H.Oferta().texto:find("780", 1, true), "al acomodar la ruta se perdio la oferta")
  o = H.Oferta()
  o.alSi() correr()
  REVISA(enRuta()[POBRE], "tocaste Sumar y no entro")
  REVISA(H.Oferta() == nil, "la sigue ofreciendo despues de sumarla")
end)

PASO("si dices que no, no insiste; si la tomas tu, es tuya", function()
  H.Terminar(true) correr()
  ir(1440, 0.35, 0.49)
  resumen() H.Empezar() correr()
  local o = H.Oferta()
  if not REVISA(o, "en otra ruta ya no la ofrece") then return end
  o.alNo() correr() H.Ajustar() correr()
  REVISA(H.Oferta() == nil, "dijiste que no y la vuelve a ofrecer")
  REVISA(not enRuta()[POBRE], "dijiste que no y la metio")
  T.Tomar(POBRE) correr()
  REVISA(enRuta()[POBRE] or H.Oferta(), "la tomaste por tu cuenta y no cuenta")
end)

PASO("las que ya llevas no se tocan, den lo que den", function()
  H.Terminar(true) correr()
  T.log, T.orden = {}, {}
  T.Poner({ POBRE })
  T.Diario()
  ir(1440, 0.35, 0.49)
  resumen() H.Empezar() correr()
  REVISA(enRuta()[POBRE], "saco una mision que ya llevabas")
end)

PASO("si todas dan poco, va la mejor", function()
  local R = Ru.Rinde
  local cu = { [1] = { qid = 1, seg = 900, porHora = 1000 }, [2] = { qid = 2, seg = 900, porHora = 2000 }, [3] = { qid = 3, seg = 100, porHora = 10 } }
  local function si() return true end
  local p = R.Pobres(cu, si, 2)
  REVISA(#p == 1 and p[1].qid == 1, "debia salir solo la peor")
  p = R.Pobres(cu, si, 3)
  REVISA(#p == 2 and p[2].qid == 2, "la ultima (la que se ofrece) debe ser la que mas rinde")
  REVISA(#R.Pobres(cu, function(q) return q ~= 1 end, 3) == 1, "saco una que no se podia")
end)

PASO("en el nivel mas alto no se dice ni se compara", function()
  H.Terminar(true) correr()
  T.log, T.orden = {}, {}
  T.nivel = 60
  ir(1440, 0.35, 0.49)
  REVISA(not Ru.Rinde.Subes() and Ru.Rinde.XP({ { q = { id = POBRE } } }) == nil, "al 60 sigue contando experiencia")
  T.nivel = 23
end)
PRUEBA_FIN("1.7.2 rinde")
