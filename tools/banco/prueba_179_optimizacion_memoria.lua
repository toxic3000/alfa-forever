-- Prueba de la 1.7.9 (mejoras 17 y 26): medir la memoria y la carga sin que medir cueste.
--
-- 17: contar la memoria por addon (UpdateAddOnMemoryUsage) costó 22-30 ms en el juego; la muestra de cada 10 min nunca
--     corría (solo si contar salía barato) y una sesión de una hora tenía 2 puntos. Ahora, por addon, solo bajo una
--     pantalla de carga (la de la entrada también) y al salir; jugando, el total barato de todos los addons cada 5 min.
-- 26: la carga de Alfa al entrar varió de 542 a 10 099 ms y solo se guardaba el total. Ahora cada addon de Alfa guarda
--     lo que tardó (motor/Alfa/Base/Ciclo.lua) y /alfa rendimiento dice los tres más lentos, con los /reload aparte.
PRUEBA_AREA("1.7.9 optimizacion, memoria y carga")
local N = AlfaNucleo
local B = AlfaBase
local Me = N.Medidas
local fmt = string.format

-- Cada vez que se le pide al juego contar la memoria por addon (lo caro), cuándo.
local cuentas = {}
UpdateAddOnMemoryUsage = function() cuentas[#cuentas + 1] = { t = NOW, pelea = InCombatLockdown and InCombatLockdown() or false } end
local peso = { Alfa = 8000, Alfa_Nucleo = 12000, Alfa_Rutas = 5000, Alfa_Mundo = 2500, Alfa_Datos = 2700 }
GetAddOnMemoryUsage = function(n) return peso[n] or 100 end

ENTRAR_FIEL()
local desde = ENTRADA_EN or NOW

PASO("17: al entrar, la memoria por addon se cuenta bajo la pantalla de carga", function()
  local l = Me.Entradas()
  local e = l[#l]
  REVISA(e and e.mem and type(e.memA) == "table" and e.memA.Nucleo == 12000, "al entrar no se contó la memoria por addon (bajo la pantalla de carga)")
  REVISA(#cuentas >= 1 and cuentas[1].t - desde < 1, "la cuenta cara no fue bajo la pantalla de carga de la entrada")
end)

PASO("17: una hora jugando: ninguna cuenta cara y 12 puntos baratos o más", function()
  local n0 = #cuentas
  for _ = 1, 61 do TIEMPO(60) end
  local caras = #cuentas - n0
  local l = Me.Entradas()
  local e = l[#l]
  local s = Me.SerieL and Me.SerieL(e) or {}
  print(fmt("MEDIDA 17: %d cuentas caras jugando; %d puntos baratos y %d por addon en %d min", caras, #s, #Me.Serie(e), math.floor((NOW - desde) / 60)))
  REVISA(caras == 0, fmt("contó la memoria por addon %d veces jugando (22-30 ms cada una)", caras))
  REVISA(#s >= 12, fmt("una hora de juego solo tiene %d puntos de memoria (se esperaban 12 o más)", #s))
  REVISA(#s <= 20, "anotó la memoria barata demasiadas veces: " .. #s)
end)

PASO("17: en pelea no se anota; en una pantalla de carga sí se cuenta por addon", function()
  local l = Me.Entradas()
  local e = l[#l]
  local antes = #Me.SerieL(e)
  CON(_G, { InCombatLockdown = function() return true end }, function() Me.MuestraSiToca(false) end)
  REVISA(#Me.SerieL(e) == antes, "anotó la memoria en plena pelea")
  local n0 = #cuentas
  PANTALLA_DE_CARGA()
  -- 1.8.4: la primera recogida de basura va por partes (Medidas.RecogerPorPartes); la cuenta por addon sale cuando acaba
  for _ = 1, 600 do CUADROS_JUEGO(1 / 60, 60) if #cuentas > n0 then break end end
  REVISA(#cuentas > n0, "en una pantalla de carga no se contó la memoria por addon")
end)

PASO("17: /alfa rendimiento enseña la memoria de todos los addons; lo guardado no crece", function()
  Me.Salir()
  local texto = table.concat(Me.Texto(1), "\n")
  print("MEDIDA texto: " .. texto:gsub("\n", " | "))
  REVISA(texto:find("todos tus addons", 1, true) ~= nil, "/alfa rendimiento no enseña la memoria de todos los addons de la sesión")
  for _ = 1, 6 do Me.Entrar() Me.MuestraLigera() Me.MuestraLigera() end
  local con = 0
  for _, x in ipairs(Me.Entradas()) do if x.serieL then con = con + 1 end end
  REVISA(con <= 4, fmt("%d entradas guardan su memoria barata (tope 4)", con))
end)

PASO("26: cada addon de Alfa guarda lo que tardó en cargar", function()
  local cargas = B.medidas and B.medidas.cargas
  if not REVISA(type(cargas) == "table", "no se guarda lo que tardó cada addon en cargar (B.medidas.cargas)") then return end
  -- (el banco también dispara ADDON_LOADED por addon: Ciclo ya los anotó al entrar, Alfa_Idioma incluido)
  local vistos = {}
  for _, x in ipairs(cargas) do vistos[x[1]] = true end
  print(fmt("MEDIDA 26: %d addons de Alfa con su tiempo de carga al entrar", #cargas))
  REVISA(#cargas >= 15 and vistos.Alfa and vistos.Alfa_Nucleo and vistos.Alfa_Idioma, "Ciclo no anotó la carga de cada addon de Alfa: " .. #cargas)
  -- (lo que el juego anotó al cargar: aquí, unos cuantos con sus ms)
  for i = #cargas, 1, -1 do cargas[i] = nil end
  for _, x in ipairs({ { "Alfa_Idioma", 1.2 }, { "Alfa", 240.4 }, { "Alfa_Nucleo", 610 }, { "Alfa_Rutas", 1180.6 }, { "Alfa_Mundo", 90 },
    { "Alfa_Guias", 2400 }, { "Alfa_Lya", 33 } }) do cargas[#cargas + 1] = x end
  Me.Entrar()
  local l = Me.Entradas()
  local e = l[#l]
  REVISA(type(e.cargaA) == "table" and e.cargaA.Rutas == 1180.6 and e.cargaA.Idioma == 1.2 and e.cargaA.Alfa == 240.4,
    "la entrada no guardó lo que tardó cada addon")
  local lentos = Me.LentosCarga(e, 3)
  REVISA(#lentos == 3 and lentos[1][1] == "Guias" and lentos[2][1] == "Rutas" and lentos[3][1] == "Nucleo", "los tres más lentos no salen en orden")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true)
  REVISA(e.recarga == true, "un /reload no queda apartado (recarga)")
  local texto = table.concat(Me.Texto(1), "\n")
  print("MEDIDA 26: " .. texto:gsub("\n", " | "))
  REVISA(texto:find("Guias 2400 ms", 1, true) and texto:find("/reload", 1, true), "/alfa rendimiento no dice los tres que más tardaron en cargar")
end)

PASO("26: en el banco, Ciclo midió los addons que cargaron antes de entrar", function()
  -- (el banco carga los archivos sin ADDON_LOADED de cada uno: aquí se dispara a mano para ver que Ciclo los cuenta)
  local cargas = B.medidas.cargas
  for i = #cargas, 1, -1 do cargas[i] = nil end
  REVISA(B.Conectado(), "el banco no entró")
  -- después de entrar ya no se cuenta (lo que carga a pedido va en N.Tarea: cargas)
  FIRE_EVENT("ADDON_LOADED", "Alfa_Datos_Botin")
  REVISA(#cargas == 0, "un paquete a pedido después de entrar se contó como carga de la entrada")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
