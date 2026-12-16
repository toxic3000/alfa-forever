-- Prueba de la 1.4.7: el núcleo del paquete G (errores, datos propios, reloj y Kit).
--
-- R1  /alfa errores: la lista, copiarla y borrarla (los textos ya lo nombraban
--     y el comando no existía).
-- R2  el error lleva su pila: 2-3 líneas de Alfa en e.pila (N.Correr).
-- R4  otro addon cambia el manejador: Alfa se vuelve a poner delante al
--     cargar otro addon, sin dar vueltas sin fin.
-- R5  una tarea apagada tras 5 fallos se anota y se puede volver a encender.
-- C2  AD.Lugares no guarda una lista vacía (el juego aún no pasa puntos a mapas).
-- C3/R13  AD.Cargar guarda el motivo de LoadAddOn, reintenta en ADDON_LOADED
--     y un paquete a medias no vale.
-- C9  ZonaEn con x = 1 o y = 1 (la orilla) da la última casilla.
-- C61 N.Numero(12.97) es «13».
-- O5  N.Ligero se lee una vez (SETTING_CHANGED lo refresca).
-- O6/O9  N.UnaSiNo / N.Antirrebote: no reinicia el plazo y corre lo más nuevo.
-- O10 N.Get arma su ruta una vez.  O13 K.Hex guardado por token.
-- O15 K.Encajar no vuelve a medir lo mismo.  O16 Raton.lua solo con Mayús, cada 0,5 s.
PRUEBA_AREA("1.4.7 nucleo")
BANCO_RELOJ_REAL = true
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local AD = AlfaDatos
local R = N.Reloj

local function tic(seg) NOW = NOW + (seg or 0) R.Tic() end
local function sinErroresDesde(antes) for i = #ERRORS, antes + 1, -1 do table.remove(ERRORS, i) end end

PASO("C61: N.Numero redondea antes", function()
  REVISA(N.Numero(12.97) == "13", "12.97 salió «" .. tostring(N.Numero(12.97)) .. "», debía ser «13»")
  REVISA(N.Numero(12.04) == "12", "12.04 salió «" .. tostring(N.Numero(12.04)) .. "»")
  REVISA(N.Numero(12.5) == "12.5", "12.5 salió «" .. tostring(N.Numero(12.5)) .. "»")
  REVISA(N.Numero(-0.01) == "0", "-0.01 salió «" .. tostring(N.Numero(-0.01)) .. "» (sin signo para el cero)")
  REVISA(N.Numero(1999.96) == "2,000", "1999.96 salió «" .. tostring(N.Numero(1999.96)) .. "»")
end)

PASO("O10: N.Get arma su ruta una vez", function()
  REVISA(type(N.RutaAjuste) == "function", "falta N.RutaAjuste")
  if N.RutaAjuste then REVISA(N.RutaAjuste("nucleo", "ligero") == "nucleo.ligero", "la ruta no es «id.clave»") end
  REVISA(N.Get("nucleo", "ligero") == N.Ajuste("nucleo.ligero"), "N.Get no lee lo mismo que N.Ajuste")
end)

PASO("O5: N.Ligero se lee una vez y SETTING_CHANGED lo refresca", function()
  local ajuste, lecturas = N.Ajuste, 0
  N.Ajuste = function(r, ...) if r == "nucleo.ligero" then lecturas = lecturas + 1 end return ajuste(r, ...) end
  N.PonerAjuste("nucleo.ligero", true)
  local a = N.Ligero()
  for _ = 1, 20 do N.Ligero() end
  REVISA(a == true, "con nucleo.ligero prendido N.Ligero dijo que no")
  REVISA(lecturas <= 1, "N.Ligero leyó el ajuste " .. lecturas .. " veces (debía guardarlo)")
  N.PonerAjuste("nucleo.ligero", nil)
  REVISA(N.Ligero() == false, "al apagarlo N.Ligero siguió prendido (no se refrescó)")
  N.Ajuste = ajuste
end)

PASO("O6/O9: N.UnaSiNo no reinicia el plazo y corre lo más nuevo", function()
  local corrio = {}
  N.UnaSiNo("prueba.antirrebote", 2, function() corrio[#corrio + 1] = "a" end)
  tic(1)
  N.UnaSiNo("prueba.antirrebote", 2, function() corrio[#corrio + 1] = "b" end)
  tic(1.1) -- a los 2,1 s de la primera: con N.Una se habría movido a los 3 s
  REVISA(#corrio == 1 and corrio[1] == "b", "N.UnaSiNo no corrió a tiempo con la función más nueva: " .. table.concat(corrio, ","))
  REVISA(not N.HayTarea("prueba.antirrebote"), "la tarea de una vez se quedó")
  REVISA(N.Antirrebote == N.UnaSiNo, "N.Antirrebote no es N.UnaSiNo")
  -- N.Una, en cambio, sí reinicia (lo de siempre).
  local n = 0
  N.Una("prueba.una", 2, function() n = n + 1 end)
  tic(1)
  N.Una("prueba.una", 2, function() n = n + 1 end)
  tic(1.1)
  REVISA(n == 0, "N.Una dejó de reiniciar su plazo")
  tic(1)
  REVISA(n == 1, "N.Una no corrió al final")
end)

PASO("R5: una tarea apagada se anota y se vuelve a encender", function()
  N.BorrarErrores()
  local antes = #ERRORS
  local veces, falla = 0, true
  N.Cada("prueba.apagada", 1, function() veces = veces + 1 if falla then error("falla a propósito") end end, { ya = true })
  for _ = 1, 6 do tic(1.1) end
  sinErroresDesde(antes)
  REVISA(not N.HayTarea("prueba.apagada"), "la tarea que falla siempre no se apagó")
  local l = N.TareasApagadas and N.TareasApagadas() or {}
  REVISA(#l == 1 and l[1].clave == "prueba.apagada", "la tarea apagada no está en N.TareasApagadas")
  local anotado = false
  for _, e in ipairs(N.Errores()) do if tostring(e.msg):find("prueba.apagada", 1, true) then anotado = true end end
  REVISA(anotado, "la tarea apagada no se anotó en /alfa errores")
  falla = false
  REVISA(N.ReencenderTarea and N.ReencenderTarea("prueba.apagada"), "no se pudo volver a encender")
  local v0 = veces
  tic(1.1)
  REVISA(veces > v0, "encendida otra vez, la tarea no corrió")
  REVISA(#(N.TareasApagadas and N.TareasApagadas() or { 1 }) == 0, "encendida, siguió en la lista de apagadas")
  N.Quitar("prueba.apagada")
end)

PASO("R2: el error lleva su pila (2-3 líneas de Alfa)", function()
  N.BorrarErrores()
  local antes = #ERRORS
  local real = debugstack
  debugstack = function()
    return 'Interface/AddOns/Alfa_Rutas/Ruta.lua:42: in function <Interface/AddOns/Alfa_Rutas/Ruta.lua:40>\n'
      .. '[C]: in function "error"\n'
      .. 'Interface/AddOns/Alfa_Rutas/Hoy.lua:7: in function <Interface/AddOns/Alfa_Rutas/Hoy.lua:1>\n'
      .. 'Interface/AddOns/Alfa_Nucleo/Reloj.lua:180: in function <Interface/AddOns/Alfa_Nucleo/Reloj.lua:170>\n'
      .. 'Interface/AddOns/Alfa_Nucleo/Reloj.lua:250: in function\n'
  end
  N.Una("prueba.pila", 0, function() error("algo falló de veras", 0) end)
  tic(0.1)
  debugstack = real
  sinErroresDesde(antes)
  local e
  for _, x in ipairs(N.Errores()) do if tostring(x.msg):find("algo falló", 1, true) then e = x end end
  REVISA(e ~= nil, "el error de la tarea no se anotó (su pila nombra a Alfa)")
  REVISA(e and type(e.pila) == "string" and e.pila:find("Alfa_Rutas/Ruta.lua:42", 1, true), "el error no lleva su pila: " .. tostring(e and e.pila))
  REVISA(e and e.pila and select(2, e.pila:gsub(" < ", "")) <= 2, "la pila corta lleva más de 3 líneas: " .. tostring(e and e.pila))
  REVISA(N.ErroresTexto():find("Alfa_Rutas/Ruta.lua:42", 1, true), "el texto para copiar no lleva la pila")
  -- N.FueraDeCombate también.
  REVISA(type(N.Correr) == "function", "falta N.Correr")
end)

PASO("R4: otro manejador encima; Alfa se vuelve a poner delante, sin vueltas", function()
  N.BorrarErrores()
  local nuestro = N.ManejadorErrores
  REVISA(geterrorhandler() == nuestro, "el manejador de Alfa no estaba puesto al entrar")
  local suyo
  local debajo = geterrorhandler()
  local vecesSuyo = 0
  suyo = function(e) vecesSuyo = vecesSuyo + 1 return debajo(e) end -- (otro addon que pasa el error al de antes: el de Alfa)
  seterrorhandler(suyo)
  FIRE_EVENT("ADDON_LOADED", "OtroAddon")
  REVISA(geterrorhandler() == nuestro, "tras cargar otro addon, Alfa no se volvió a poner delante")
  local antes = #ERRORS
  BANCO_ERROR("prueba R4", "Interface/AddOns/Alfa_Lya/Lya.lua:3: error de la R4")
  local llegaron = #ERRORS - antes
  sinErroresDesde(antes)
  REVISA(llegaron == 1, "el error llegó " .. llegaron .. " veces al del juego (debía ser una)")
  REVISA(vecesSuyo == 1, "el manejador del otro addon lo vio " .. vecesSuyo .. " veces")
  local l = N.Errores()
  REVISA(#l == 1 and l[1].n == 1, "Alfa lo anotó " .. tostring(l[1] and l[1].n) .. " veces")
  seterrorhandler(BANCO_MANEJADOR)
  FIRE_EVENT("ADDON_LOADED", "OtroAddon")
  REVISA(geterrorhandler() == nuestro, "Alfa no volvió a ponerse delante del del banco")
end)

PASO("R1: /alfa errores (ver, copiar, borrar, volver a encender)", function()
  N.BorrarErrores()
  N.AnotarError("Interface/AddOns/Alfa_Inicio/Hoy.lua:9: para la ventana", nil)
  N.CorrerComando("errores")
  local v = N.VentanaErrores and N.VentanaErrores()
  REVISA(v and v:IsShown(), "/alfa errores no abrió su ventana")
  local w = rawget(_G, "AlfaErrores")
  REVISA(w and w:IsShown(), "no hay ventana AlfaErrores a la vista")
  N.CorrerComando("errores copiar")
  REVISA(#N.Errores() == 1, "copiar cambió la lista")
  N.CorrerComando("errores borrar")
  REVISA(#N.Errores() == 0, "/alfa errores borrar no borró")
  -- Con una tarea apagada sale «Volver a encender».
  local antes = #ERRORS
  N.Cada("prueba.ventana", 1, function() error("falla a propósito") end, { ya = true })
  for _ = 1, 6 do tic(1.1) end
  sinErroresDesde(antes)
  N.CorrerComando("errores")
  local hay = false
  local function buscar(f)
    if type(f) ~= "table" or not f.GetChildren then return end
    for _, c in ipairs({ f:GetChildren() }) do
      if c.Texto and c.Texto.GetText and c.Texto:GetText() == K.L["Volver a encender"] and c:IsShown() then hay = true end
      buscar(c)
    end
  end
  buscar(w)
  REVISA(hay, "con una tarea apagada no salió «Volver a encender»")
  N.ReencenderTarea("prueba.ventana")
  N.Quitar("prueba.ventana")
  N.BorrarErrores()
  if v then v:Cerrar() end
end)

PASO("C3/R13: el motivo de LoadAddOn, reintento y paquete a medias", function()
  local CA = C_AddOns
  local carga = CA.LoadAddOn
  local datos = {}
  for _, t in ipairs(AD.TIPOS or {}) do datos[t] = "1\t1" end
  -- Apagado.
  AD.Olvidar()
  CA.LoadAddOn = function() return false, "DISABLED" end
  REVISA(AD.Cargar() == false, "apagado, AD.Cargar dijo que cargó")
  local m, texto = AD.Motivo()
  REVISA(m == "DISABLED" and type(texto) == "string", "no se guardó el motivo DISABLED: " .. tostring(m))
  -- Otro addon carga (lo encendieron): se vuelve a intentar.
  -- (1.4.8, C5: con la versión del formato, como el paquete de verdad)
  CA.LoadAddOn = function() AD.Agregar("esquema", tostring(AD.ESQUEMA or 1)) for t, s in pairs(datos) do AD.Agregar(t, s) end return true end
  REVISA(AD.Cargar() == false, "sin ADDON_LOADED volvió a intentar en cada llamada")
  FIRE_EVENT("ADDON_LOADED", "OtroAddon")
  REVISA(AD.Cargar() == true, "tras ADDON_LOADED no volvió a intentar")
  REVISA(AD.Motivo() == nil, "cargado, siguió con motivo")
  -- A medias: solo las misiones.
  AD.Olvidar()
  CA.LoadAddOn = function() AD.Agregar("misiones", "1\t1") return true end
  REVISA(AD.Cargar() == false and not AD.Listo(), "un paquete a medias contó como cargado")
  REVISA(AD.Motivo() == "INCOMPLETO", "a medias, el motivo fue " .. tostring(AD.Motivo()))
  -- Falta.
  AD.Olvidar()
  CA.LoadAddOn = function() return false, "MISSING" end
  AD.Cargar()
  REVISA(AD.Motivo() == "MISSING", "sin el paquete el motivo fue " .. tostring(AD.Motivo()))
  CA.LoadAddOn = carga
  AD.Olvidar()
end)

PASO("C2: AD.Lugares no guarda una lista vacía", function()
  local CA = C_AddOns
  local carga = CA.LoadAddOn
  AD.Olvidar()
  CA.LoadAddOn = function()
    AD.Agregar("esquema", tostring(AD.ESQUEMA or 1))
    for _, t in ipairs(AD.TIPOS or {}) do AD.Agregar(t, "1\t1") end
    AD.Agregar("pnj", "777\t0,-9000,100,5")
    return true
  end
  local CM = C_Map
  local pos = CM.GetMapPosFromWorldPos
  local responde = false
  CM.GetMapPosFromWorldPos = function() if not responde then return nil end return 1429, { x = 0.5, y = 0.25 } end
  local l1 = AD.Lugares(777)
  REVISA(#l1 == 0, "sin respuesta del juego ya dio lugares")
  responde = true
  local l2 = AD.Lugares(777)
  REVISA(#l2 == 1 and l2[1].map == 1429 and l2[1].x == 50, "la lista vacía se quedó guardada: " .. #l2 .. " lugares")
  CM.GetMapPosFromWorldPos = pos
  CA.LoadAddOn = carga
  AD.Olvidar()
end)

PASO("C9: ZonaEn en la orilla (x = 1, y = 1)", function()
  local Mp = N.Mapas
  local filas = { "5*2", "6*2" } -- lado 2: arriba todo zona 5, abajo todo 6
  REVISA(Mp.ZonaEn(filas, 2, 0.2, 0.2) == 5, "dentro no dio la zona")
  REVISA(Mp.ZonaEn(filas, 2, 1, 1) == 6, "en la esquina de abajo a la derecha (1, 1) dio " .. tostring(Mp.ZonaEn(filas, 2, 1, 1)))
  REVISA(Mp.ZonaEn(filas, 2, 1, 0) == 5, "en la orilla derecha (x = 1) dio " .. tostring(Mp.ZonaEn(filas, 2, 1, 0)))
  REVISA(Mp.ZonaEn(filas, 2, -0.1, 0.5) == 0, "fuera del mapa dio una zona")
end)

PASO("O13: K.Hex guardado por token hasta repintar", function()
  local color, n = K.Color, 0
  K.Repintar() -- (1.7.9: otro pudo pedirlo antes y ya está guardado: se empieza de cero)
  K.Color = function(...) n = n + 1 return color(...) end
  local a = K.Hex("acento")
  for _ = 1, 10 do K.Hex("acento") end
  REVISA(n == 1, "K.Hex pidió el color " .. n .. " veces (debía guardarlo)")
  -- Cambia el color (otro estilo): tras repintar, K.Hex da el nuevo.
  K.Color = function() return 1, 0, 0, 1 end
  REVISA(K.Hex("acento") == a, "sin repintar, K.Hex no usó lo guardado")
  K.Repintar()
  REVISA(K.Hex("acento") == "ffff0000", "tras repintar K.Hex siguió con el color viejo")
  K.Color = color
  K.Repintar()
  REVISA(K.Hex("acento") == a, "al volver el color, K.Hex no volvió")
end)

PASO("O15: K.Encajar no vuelve a medir lo mismo", function()
  local f = CreateFrame("Frame", nil, UIParent)
  local fs = K.Texto(f, "titulo", "texto")
  K.Escribir(fs, "Un texto que cabe")
  local mide, n = K.AnchoTexto, 0
  K.AnchoTexto = function(...) n = n + 1 return mide(...) end
  local r1, c1 = K.Encajar(fs, 400, { "titulo", "subtitulo" })
  local n1 = n
  local r2, c2 = K.Encajar(fs, 400, { "titulo", "subtitulo" })
  REVISA(n1 > 0 and n == n1, "lo mismo otra vez volvió a medir (" .. (n - n1) .. " veces)")
  REVISA(r1 == r2 and c1 == c2, "lo recordado no da lo mismo")
  K.Escribir(fs, "Otro texto")
  K.Encajar(fs, 400, { "titulo", "subtitulo" })
  REVISA(n > n1, "con otro texto no volvió a medir")
  K.AnchoTexto = mide
end)

PASO("O16: la guardia del ratón solo con Mayús, cada 0,5 s y nunca en combate", function()
  local revisar, n = K.RevisarRaton, 0
  K.RevisarRaton = function(...) n = n + 1 return revisar(...) end
  local mayus = IsShiftKeyDown
  IsShiftKeyDown = function() return false end
  FIRE_EVENT("MODIFIER_STATE_CHANGED", "LCTRL", 0)
  FIRE_EVENT("MODIFIER_STATE_CHANGED", "LALT", 0)
  tic(1)
  REVISA(n == 0, "soltar Ctrl o Alt revisó el ratón " .. n .. " veces")
  FIRE_EVENT("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
  FIRE_EVENT("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
  FIRE_EVENT("MODIFIER_STATE_CHANGED", "RSHIFT", 0)
  tic(0.6)
  REVISA(n == 1, "soltar Mayús tres veces seguidas revisó " .. n .. " veces (una cada 0,5 s)")
  local combate = InCombatLockdown
  InCombatLockdown = function() return true end
  FIRE_EVENT("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
  tic(0.6)
  InCombatLockdown = combate
  REVISA(n == 1, "en combate soltar Mayús revisó el ratón")
  IsShiftKeyDown = mayus
  K.RevisarRaton = revisar
end)

PASO("el ratón sigue siendo del jugador", function() BANCO_RELOJ_REAL = nil TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
