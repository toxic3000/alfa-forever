-- Prueba de la 1.4.8, lo de la Bienvenida (paquete B):
--   U2  «Para leer mejor» también en la bienvenida corta;
--   U4  la portada con todo lo de tu versión arriba y las versiones viejas plegadas;
--   U12 «Tus atajos» por módulo, con buscador y el filtro «Sin tecla»;
--   U26 «Acomodar» pedido en combate se abre al terminar la pelea;
--   U75 la franja de la primera vez llama a Lya con un botón (antes: «Escribe /alfa ayuda»);
--   U31 /alfa rendimiento medir | normal prende y apaga la medida del procesador
--       (antes pedía escribir «/console scriptProfile 1» y «/reload»).
PRUEBA_AREA("1.4.8 bienvenida")
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Bv = NS_OF("Alfa_Bienvenida")
local B = rawget(_G, "AlfaBienvenida")

local function textosDe(f)
  local t = {}
  local function ver(x, d)
    if d > 40 or not x:IsShown() then return end
    if x._kind == "FontString" and type(x._text) == "string" then t[#t + 1] = x._text end
    for _, h in ipairs(rawget(x, "_children") or {}) do ver(h, d + 1) end
  end
  if f then ver(f, 0) end
  return table.concat(t, "\n")
end

-- Una cuenta nueva: la configuración queda pendiente (la bienvenida corta).
FIRE_EVENT("PLAYER_LOGIN")
FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
RUN_TIMERS(4)
print("errores al entrar:", #ERRORS)

PASO("U2: «Para leer mejor» en la bienvenida corta", function()
  REVISA(B and B.Pendiente and B.Pendiente(), "la configuración no quedó pendiente en una cuenta nueva")
  Bv.AbrirVentana("asistente")
  RUN_TIMERS(1)
  local v = rawget(_G, "AlfaBienvenidaVentana")
  local c = v and v.alfaCorto
  REVISA(c and c:IsShown(), "no se ve la bienvenida corta")
  if not c then return end
  c:Ir(2) RUN_TIMERS(1)
  local t = textosDe(v)
  REVISA(t:find("Para leer mejor", 1, true) ~= nil, "la pantalla «Tu estilo» de la corta no trae «Para leer mejor»")
  for _, x in ipairs({ "Letra más grande", "Alto contraste", "Colores para daltonismo" }) do
    REVISA(t:find(x, 1, true) ~= nil, "falta «" .. x .. "» en la bienvenida corta")
  end
  -- Y cambia de verdad el ajuste.
  local antes = N.Ajuste("nucleo.letraGrande")
  N.PonerAjuste("nucleo.letraGrande", not antes)
  RUN_TIMERS(1)
  REVISA(N.Ajuste("nucleo.letraGrande") == not antes, "«Letra más grande» no cambió")
  N.PonerAjuste("nucleo.letraGrande", antes)
  v:Cerrar()
end)

PASO("U4: la portada trae todo lo de tu versión y pliega las de antes", function()
  local version = Bv.VersionAlfa and Bv.VersionAlfa() or "1.4.8"
  -- Un punto de otro módulo con la etiqueta de otra clase: en la portada sale igual.
  local Ly = rawget(_G, "AlfaLya")
  REVISA(Ly and Ly.LoNuevoAgregar, "falta AlfaLya.LoNuevoAgregar")
  local vio = 0
  Ly.LoNuevoAgregar("prueba148", function(v)
    if v ~= version then return {} end
    return { { icono = "ic-pesca", texto = "Un punto nuevo de esta versión.", traducido = true, clases = { "CLASE_QUE_NO_ERES" } },
             { icono = "ic-mapa", texto = "Otro punto, con su «Ver».", traducido = true, ver = function() vio = vio + 1 end } }
  end)
  Bv.AbrirVentana("portada")
  RUN_TIMERS(1)
  local v = rawget(_G, "AlfaBienvenidaVentana")
  local t = textosDe(v)
  REVISA(t:find("Lo nuevo en Alfa " .. version, 1, true) ~= nil, "la portada no dice «Lo nuevo en Alfa " .. version .. "»")
  REVISA(t:find("Un punto nuevo de esta versión.", 1, true) ~= nil, "la portada no trae lo de los demás módulos (o filtró por clase)")
  REVISA(t:find("Versiones anteriores", 1, true) ~= nil, "no está «Versiones anteriores»")
  REVISA(t:find("La manada en calma", 1, true) == nil, "las versiones de antes no salen plegadas")
  REVISA(t:find("Lo nuevo en Alfa 1.0", 1, true) == nil, "lo de la 1.0 no sale plegado")
  REVISA(Bv.ViejasPlegadas(), "la portada no empieza con las de antes plegadas")
  -- Un clic las abre.
  Bv.PlegarViejas(false) RUN_TIMERS(1)
  t = textosDe(v)
  REVISA(t:find("La manada en calma", 1, true) ~= nil, "al desplegar no salen las versiones de antes")
  REVISA(t:find("Lo nuevo en Alfa 1.0", 1, true) ~= nil, "al desplegar no sale lo de la 1.0")
  -- Volver a abrirla: plegadas otra vez.
  v:Cerrar()
  Bv.AbrirVentana("portada") RUN_TIMERS(1)
  REVISA(Bv.ViejasPlegadas(), "al volver a abrir la portada las de antes siguen abiertas")
  -- El «Ver» del punto.
  local nota = Bv.LoNuevoPortada(version)
  local conVer
  for _, p in ipairs(nota.puntos) do if p.ver then conVer = p end end
  REVISA(conVer ~= nil, "el punto con «Ver» lo perdió")
  if conVer then conVer.ver() REVISA(vio == 1, "el «Ver» del punto no hace nada") end
  Ly.LoNuevoAgregar("prueba148", function() return {} end)
  v:Cerrar()
end)

PASO("U12: tus atajos por módulo, con buscador y «Sin tecla»", function()
  local Tc = Bv.Teclas
  local teclas = { ALFA_OPTIONS = "CTRL-A" }
  local orig = GetBindingKey
  GetBindingKey = function(a) return teclas[a] end
  Tc.Abrir() RUN_TIMERS(1)
  local grupos = Tc.GruposVistos()
  REVISA(#grupos >= 2, "los atajos no salen por módulo: " .. #grupos .. " grupo(s)")
  -- (1.7.9, mejora 29: arriba van los «Botones del paso»; luego «Para toda Alfa»)
  REVISA(grupos[1] and grupos[1].id == "paso", "el primer grupo no es «Botones del paso»")
  REVISA(grupos[2] and grupos[2].id == "general", "el segundo grupo no es «Para toda Alfa»")
  local modulos = {}
  for _, g in ipairs(grupos) do modulos[g.id] = true end
  REVISA(modulos.rutas and modulos.lya, "faltan los grupos de Ruta y de Lya")
  REVISA(Tc.ModuloDe("CLICK AlfaPescaBoton:LeftButton") == "pesca" or not N.ModuloPorId("pesca"), "el botón de pesca no va con Pesca")
  local total = #Tc.Filas()
  -- «Sin tecla»: el que tiene tecla se esconde.
  local n = Tc.Filtrar(nil, true)
  REVISA(n == total - 1, "«Sin tecla» no escondió solo el que tiene tecla: " .. n .. " de " .. total)
  for _, f in ipairs(Tc.Filas()) do
    if f.alfaAccion == "ALFA_OPTIONS" then REVISA(not f:IsShown(), "«Sin tecla» dejó a la vista uno con tecla") end
  end
  -- Buscar por la tecla y por el nombre (sin acentos).
  n = Tc.Filtrar("ctrl-a", false)
  REVISA(n == 1, "buscar por la tecla no lo encontró: " .. n)
  local uno = Tc.Filas()[2]
  local nombre = uno and uno.alfaNombre or ""
  n = Tc.Filtrar(Tc.Plano(nombre):sub(1, 6), false)
  REVISA(n >= 1, "buscar por el nombre no lo encontró: «" .. nombre .. "»")
  -- Nada: el vacío lo dice.
  n = Tc.Filtrar("zzzzqqq", false)
  REVISA(n == 0, "una búsqueda sin nada dio resultados")
  REVISA(textosDe(rawget(_G, "AlfaTeclas")):find("Ningún atajo con ese nombre", 1, true) ~= nil, "sin resultados no dice nada")
  -- Al cerrar y abrir, sigue la búsqueda (las filas no se arman otra vez).
  local filas = Tc.Filas()
  rawget(_G, "AlfaTeclas"):Hide()
  Tc.Abrir() RUN_TIMERS(1)
  REVISA(Tc.Filas() == filas, "abrir otra vez armó todas las filas de nuevo")
  Tc.Filtrar("", false)
  REVISA(Tc.Filtrar() == total, "al borrar la búsqueda no volvieron todos")
  rawget(_G, "AlfaTeclas"):Hide()
  GetBindingKey = orig
end)

PASO("U26: «Acomodar» pedido en combate se abre al terminar la pelea", function()
  local Ac = Bv.Acomodar
  local real = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(not Ac.Abrir(), "se abrió en combate")
  InCombatLockdown = real
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(1)
  REVISA(Ac.Activo(), "pedido en combate, no se abrió al terminar la pelea")
  Ac.Cerrar()
  -- Abierto a mano antes de que acabe, la espera se suelta (no se abre dos veces).
  InCombatLockdown = function() return true end
  Ac.Abrir()
  InCombatLockdown = real
  Ac.Abrir() Ac.Cerrar()
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(1)
  REVISA(not Ac.Activo(), "la espera de combate lo volvió a abrir después de cerrarlo")
end)

PASO("U75: la franja de la primera vez llama a Lya con un botón", function()
  local pendiente = Bv.Pendiente
  Bv.Pendiente = function() return false end
  local Pv = Bv.PrimeraVez
  local Ly = rawget(_G, "AlfaLya")
  local guia = Ly.Guia
  local pedida
  Ly.Guia = function(p, tema) pedida = tema or "?" end
  N.Ventana.Abrir("pesca") RUN_TIMERS(1)
  local win = N.Ventana.Marco()
  REVISA(Pv.Ensenar("pesca"), "la franja no salió en Pesca: " .. tostring(Pv.PorQueNo("pesca")))
  if win and win.psLyaHelp then win.psLyaHelp:Hide() end
  Pv.Siguiente() Pv.Siguiente()
  REVISA(Pv.Paso() == 3, "la franja no llegó al paso 3")
  local b = Pv.BotonLya()
  REVISA(b and b:IsShown(), "sin el «?» de la página no está el botón para Lya")
  local t = textosDe(win)
  REVISA(t:find("Escribe /alfa ayuda", 1, true) == nil, "la franja todavía pide escribir /alfa ayuda")
  if b then b:Click() end
  REVISA(pedida == "pesca", "el botón no le pidió a Lya esta página: " .. tostring(pedida))
  Ly.Guia = guia
  Bv.Pendiente = pendiente
  N.Ventana.Cerrar()
end)

PASO("U31: /alfa rendimiento medir y normal, sin escribir comandos del juego", function()
  local cv = { scriptProfile = "0" }
  local recargas = 0
  local C0, set0, get0, rel0 = rawget(_G, "C_CVar"), SetCVar, GetCVar, ReloadUI
  C_CVar = { SetCVar = function(k, v) cv[k] = tostring(v) end, GetCVar = function(k) return cv[k] end }
  ReloadUI = function() recargas = recargas + 1 end
  SlashCmdList.ALFA("rendimiento medir")
  REVISA(cv.scriptProfile == "1" and recargas == 1, "«medir» no prendió la medida y recargó")
  SlashCmdList.ALFA("rendimiento normal")
  REVISA(cv.scriptProfile == "0" and recargas == 2, "«normal» no apagó la medida y recargó")
  SlashCmdList.ALFA("rendimiento normal")
  REVISA(recargas == 2, "«normal» con la medida apagada recargó de más")
  -- Un cliente que no deja: lo dice y no recarga.
  C_CVar = { SetCVar = function() end, GetCVar = function() return "0" end }
  SlashCmdList.ALFA("rendimiento medir")
  REVISA(recargas == 2, "sin poder cambiar la medida, recargó igual")
  C_CVar, SetCVar, GetCVar, ReloadUI = C0, set0, get0, rel0
  local vb = rawget(_G, "AlfaRendimiento")
  if vb and vb.Hide then vb:Hide() end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
