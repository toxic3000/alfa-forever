-- Prueba de la 1.7.7 (mejora 20): se quita la sonda del buscador de grupos del juego (GruposJuego.lua) y su ajuste
-- party.waitForGroup, y lo que anotó se va de tus archivos con una copia antes.
--
-- Esa sonda (1.7.0) ya contestó en el juego de Toxic: Forever no deja armar grupos de misiones. Seguía preguntando en
-- /alfa confirmar y guardando números de misión en AlfaNucleoDB. Ahora:
--   1. al entrar con lo que guardó la 1.7.6, lo anotado se va (una vez) y queda una copia en la limpieza de datos
--      (AlfaRespaldosDB.limpieza, la de los datos muertos de la 1.5.6, que se borra sola a los 14 días;
--      «/alfa limpieza volver» no la regresa: no sirve a nadie)
--   2. si ya había una limpieza de antes, se suma a ella sin alargar su plazo
--   3. ni el archivo, ni su punto en /alfa confirmar, ni el ajuste party.waitForGroup siguen ahí
-- Lo que guardó la 1.7.6 (antes de cargar Alfa: como lo lee el juego).
AlfaNucleoDB = AlfaNucleoDB or {}
AlfaNucleoDB.manada = AlfaNucleoDB.manada or {}
AlfaNucleoDB.manada.gruposJuego = { puedeCrear = { ["3015"] = false, ["3016"] = false }, vistos = 3 }
AlfaNucleoDB.manada.compartir = true
PRUEBA_AREA("1.7.7 social limpieza")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local MN = NS_OF("Alfa_Manada")
RUN_TIMERS(3)

PASO("1. lo anotado se va, con su copia", function()
  local d = N.Datos("manada")
  REVISA(d.gruposJuego == nil, "lo que anotó el buscador de grupos sigue en tus archivos")
  REVISA(d.compartir == true, "se llevó lo demás de la manada")
  local r = type(AlfaRespaldosDB) == "table" and AlfaRespaldosDB.limpieza
  local copia = r and r.nucleo and r.nucleo["manada.gruposJuego"]
  REVISA(type(copia) == "table" and copia.puedeCrear and copia.puedeCrear["3015"] == false, "no dejó copia antes de quitarlo")
  REVISA(r and tonumber(r.hasta) and r.hasta > (tonumber(r.t) or 0), "la copia no dice hasta cuándo se guarda")
  -- (una vez: al volver a correr no hace nada)
  REVISA(MN.QuitarGruposJuego(d) == false, "la mudanza correría otra vez")
end)

PASO("2. con una limpieza de antes, se suma sin alargarla", function()
  local hasta = time() + 3 * 86400
  AlfaRespaldosDB.limpieza = { t = time() - 11 * 86400, hasta = hasta, v = "1.7.6", cuenta = { x = 1 }, pj = {}, nucleo = { ["otra.cosa"] = { 1 } } }
  local d = { gruposJuego = { vistos = 1 } }
  REVISA(MN.QuitarGruposJuego(d) == true and d.gruposJuego == nil, "no la quitó")
  local r = AlfaRespaldosDB.limpieza
  REVISA(r.hasta == hasta, "alargó el plazo de la limpieza de antes")
  REVISA(r.nucleo["otra.cosa"] and r.nucleo["manada.gruposJuego"], "se perdió lo de antes o no guardó lo nuevo")
  REVISA(r.cuenta.x == 1, "tocó la cuenta de la limpieza de antes")
end)

PASO("3. ni el archivo, ni su punto, ni su ajuste", function()
  REVISA(MN.GruposJuego == nil, "el buscador de grupos del juego sigue cargado")
  local hay = false
  for _, p in ipairs(N.PuntosPorProbar()) do if p.id == "manada.gruposJuego" then hay = true end end
  REVISA(not hay and not (N.FaltaProbar and N.FaltaProbar("manada.gruposJuego")), "/alfa confirmar sigue preguntando por el buscador de grupos")
  REVISA(N.Ajuste("party.waitForGroup") == nil, "el ajuste party.waitForGroup sigue de fábrica: " .. tostring(N.Ajuste("party.waitForGroup")))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
