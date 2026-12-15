-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.1 (L4): la entrada, repartida.
--
-- La primera entrada con la 1.7.0 llegó a 214 ms en un cuadro (las de antes, 158 como mucho). En el banco, entrando con
-- la cuenta de la 1.6.2, la mitad de ese cuadro era el rastreador: leía la guía, se armaba y se pintaba en el mismo
-- cuadro en que arranca todo Alfa. Y a los 6 s, los datos, las ~170 misiones de la guía y el mapa, de un jalón.
-- Se revisa qué va en cada cuadro, no los ms (esta prueba corre junto a otras siete).
PRUEBA_AREA("1.7.1 primera entrada")
JUGADOR_TOXIC()
local format = string.format
local Ru = NS_OF("Alfa_Rutas")
local P, N, AD = Ru.GuiaP, AlfaNucleo, AlfaDatos
local GUIA = "a/humano/4"
AlfaCharDB = AlfaCharDB or {}
AlfaCharDB.guia = { v = 1, pestanas = { GUIA }, activa = 1, cerradas = {}, guias = {}, omitidas = {}, fijadas = {}, heredado = 1 }

-- Lo que pasa, con el cuadro en que pasa (NOW).
local cargaEn, leidas, deFondo, sueltas = nil, 0, 0, {}
do
  local cargar, mision = AD.Cargar, AD.Mision
  AD.Cargar = function(...)
    local antes = AD.Listo()
    local r = cargar(...)
    if not antes and AD.Listo() then cargaEn = NOW end
    return r
  end
  AD.Mision = function(...)
    leidas = leidas + 1
    local Ta = Ru.Tareas
    if Ta.Actual and Ta.Actual() then deFondo = deFondo + 1 else sueltas[NOW] = (sueltas[NOW] or 0) + 1 end
    return mision(...)
  end
end
local function rastreador() local f = rawget(_G, "AlfaRastreador") return type(f) == "table" and f or nil end
local function seVe() local f = rastreador() return f ~= nil and f:IsShown() and true or false end

PASO("en el cuadro en que entras, el rastreador ni se arma ni lee tu guía", function()
  if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
  RELOJ_FIEL()
  BANCO_POSICION_CUADRO = true
  FIRE_EVENT("PLAYER_LOGIN")
  ENTRADA_EN = NOW
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  REVISA(not rastreador(), "el rastreador se armó en el cuadro de la entrada")
  REVISA(P.ev.id == nil, "la guía se evaluó en el cuadro de la entrada")
end)

PASO("sale en los cuadros que siguen, cada cosa en el suyo, y ya pintado", function()
  local leyo, armo, pinto
  for i = 1, 30 do
    CUADRO_JUEGO(1 / 60)
    if P.ev.id and not leyo then leyo = i end
    if rastreador() and not armo then armo = i end
    if seVe() and not pinto then pinto = i break end
  end
  print(format("KPI entrada: guía en el cuadro %s, rastreador armado en el %s, a la vista en el %s", tostring(leyo), tostring(armo), tostring(pinto)))
  REVISA(pinto and pinto <= 4, "el rastreador tarda en salir: cuadro " .. tostring(pinto))
  REVISA(leyo and armo and pinto and leyo < armo and armo < pinto, "leer la guía, armar y pintar no van en cuadros distintos")
  REVISA(AlfaGuia.Actual() and AlfaGuia.Actual().id == GUIA, "la guía abierta no es la que traías: " .. tostring(AlfaGuia.Actual() and AlfaGuia.Actual().id))
  local f, alto = rastreador(), 0
  if f then alto = f:GetHeight() end
  REVISA(alto > 60, "el rastreador salió sin pintar: alto " .. tostring(alto))
  CUADROS_JUEGO(1.5, 60)
  REVISA(seVe(), "un segundo después ya no se ve")
end)

PASO("los datos, las misiones de la guía y el mapa: cada uno en su cuadro, y la flecha sale igual", function()
  -- (las misiones en el mapa, prendidas como en la cuenta de Toxic: son las que piden los datos a los 6 s)
  for _, k in ipairs({ "questDB", "mapObjectives", "turnInMarkers", "availableQuests" }) do N.PonerAjuste("qol." .. k, true) end
  for _ = 1, 60 * 12 do
    CUADRO_JUEGO(1 / 60)
    if cargaEn and NOW - cargaEn > 2 then break end
  end
  REVISA(cargaEn, "los datos de Alfa no cargaron al entrar") if not cargaEn then return end
  local enCarga = sueltas[cargaEn] or 0
  print(format("KPI datos: cargan a los %.1f s; misiones leídas ahí mismo, %d; en el fondo, %d", cargaEn - ENTRADA_EN, enCarga, deFondo))
  REVISA(enCarga < 20, format("%d misiones leídas en el cuadro en que cargan los datos", enCarga))
  REVISA(deFondo > 100, "las misiones de la guía no se leyeron en el fondo: " .. deFondo)
  local i, paso = AlfaGuia.PasoVivo()
  REVISA(i and paso and paso.texto, "la guía se quedó sin paso vivo")
  print("MEDIDA paso vivo: " .. tostring(i) .. " «" .. tostring(paso and paso.texto) .. "»; con lugar: " .. tostring(paso and paso.mapa))
  REVISA(paso and paso.mapa, "con los datos, el paso vivo no tiene lugar")
  local MM = NS_OF("Alfa_Mundo").MisionesMapa
  -- 1.7.9 (mejora 40): las disponibles salen del índice de MisionesColor, que se arma por partes en
  -- los ratos libres: se le dan hasta 20 s de juego (y se mide cuánto tardó).
  local Mc2 = NS_OF("Alfa_Mundo").MisionesColor
  local t0 = NOW
  for _ = 1, 60 * 20 do
    if MM and MM.Estado and next(MM.Estado().disponibles) then break end
    CUADRO_JUEGO(1 / 60)
  end
  print(("MEDIDA disponibles en el mapa a los %.1f s (índice listo: %s)"):format(NOW - t0, tostring(Mc2 and Mc2.Listo())))
  REVISA(MM and MM.Estado and next(MM.Estado().disponibles), "el mapa se quedó sin las misiones disponibles")
end)

PASO("una pantalla de carga (barco, mazmorra) no lo quita ni lo vuelve a armar", function()
  local f = rastreador()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  REVISA(seVe() and rastreador() == f, "se quitó al cambiar de zona")
  CUADROS_JUEGO(0.5, 60)
  REVISA(seVe() and rastreador() == f, "se quitó poco después")
  N.PonerAjuste("ui.shown", false)
  REVISA(not seVe(), "con «ui.shown» apagado se sigue viendo")
  N.PonerAjuste("ui.shown", true)
  REVISA(seVe(), "no vuelve al prenderlo")
end)

PRUEBA_FIN()
