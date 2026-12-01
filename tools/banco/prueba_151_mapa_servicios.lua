-- Prueba de la 1.5.1 (equipo A, mapa): la capa «Servicios» (maps.servicePins) no tenía quién
-- publicara sus pines: el interruptor no hacía nada. Ahora: los buzones, el banco, la casa de
-- subastas y los establos de tu zona, de los datos de Alfa (Servicios.lua). Con el juego fiel
-- (los lugares de los datos se pasan al mapa). Falla con el código de la 1.5.0.
-- banco: BANCO_FIEL=1
PRUEBA_AREA("1.5.1 mapa: servicios")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Pn, V = N.Pines, Mu.Ventana
N.Datos("mundo").atajosVistos = true
V.Abrir()
TIEMPO(1)

-- Los relojes del banco, con el reloj fino quieto: cada índice se arma de un tirón (como en
-- prueba_150_indices_basura: su tope por cuadro no depende de lo ocupada que esté la máquina).
local function correr(n)
  CON(_G, { debugprofilestop = function() return 0 end }, function()
    for _ = 1, n do RUN_TIMERS(1) end
  end)
end

PASO("1a. «Servicios»: buzón, banco, subasta y establos de tu zona", function()
  local AD = rawget(_G, "AlfaDatos")
  if AD and AD.Cargar then AD.Cargar() end
  N.PonerAjuste("maps.servicePins", true)
  N.PonerAjuste("maps.serviceMinimap", false)
  correr(30)
  local l = Pn.Lista("maps.services")
  REVISA(type(l) == "table" and #l > 0, "con «Servicios» encendido no hay ningún pin de servicios")
  local Sv = Mu.Servicios
  local que = {}
  for _, e in ipairs(Sv and Sv.Servicios and Sv.Servicios(1411) or {}) do
    for k in pairs(e.que or {}) do que[k] = true end
  end
  REVISA(que.buzon, "«Servicios» no marca los buzones de tu zona")
  REVISA(Pn.EnMinimapa and Pn.EnMinimapa("maps.services") == false, "«Servicios» sale en el minimapa sin pedirlo")
  N.PonerAjuste("maps.serviceMinimap", true)
  correr(5)
  REVISA(Pn.EnMinimapa and Pn.EnMinimapa("maps.services") == true, "«Servicios en el minimapa» no los pone en el minimapa")
  N.PonerAjuste("maps.servicePins", false)
  correr(5)
  REVISA(not Pn.Lista("maps.services"), "con «Servicios» apagado quedaron pines")
  N.PonerAjuste("maps.serviceMinimap", false)
end)

PASO("1c. armar el índice no recorre de golpe los objetos del mundo", function()
  local Sv, AD = Mu.Servicios, rawget(_G, "AlfaDatos")
  if not (Sv and AD and AD.Campos) then REVISA(false, "faltan Servicios o AlfaDatos") return end
  local n = 0
  local orig = AD.Campos
  Sv.Olvidar()
  CON(AD, { Campos = function(tipo, ...) if tipo == "obj_info" then n = n + 1 end return orig(tipo, ...) end }, function()
    Sv.Indexar()
  end)
  REVISA(n == 0, ("al pedir el índice se miraron %d objetos del mundo de una vez (fuera del presupuesto por cuadro)"):format(n))
  correr(30)
  REVISA(Sv.Listo(), "el índice no terminó de armarse")
  local hay = false
  for _, e in ipairs(Sv.Servicios(1411)) do if e.que.buzon then hay = true end end
  REVISA(hay, "armado poco a poco, el índice perdió los buzones")
end)

PASO("el ratón sigue siendo del jugador", function() V.Cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
