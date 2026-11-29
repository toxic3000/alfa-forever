-- Prueba de la 1.5.0, paquete social (6): La Jauría, Lya, Bienvenida, Hoy y el Núcleo sin el motor.
--   Sin motor  N.Guia (la guía del motor propio), N.Reemplazar propio, N.Mazmorras,
--              N.PorAprender (tu instructor), N.Bloqueos, el historial de raros,
--              los rangos de zona y la muestra del barco, propios
--   U7   Lya en 3 niveles, «Lo importante» de fábrica y la migración 9
--   R11  N.MigracionDatos por módulo (AlfaNucleoDB[id]._v)
--   R65  el perfil de cada personaje, ofrecido con un clic
--   U43  los lugares de «Buscar cerca» en Hoy, elegibles
--   U58 U59 U60  lo que compartes con la manada, «Dejar de compartir todo» y cómo va la Red
--   O51  un solo oído de placas, ratón y objetivo (N.AlVerUnidad)
--   O66  eventos pesados solo mientras sirven (N.Pesado)
--   O68  los cuadros de Lya con una animación del juego (y el reloj de respaldo)
--   O69 O70  Hoy: la firma del paso sin tablas y las alertas solo si cambió algo
PRUEBA_AREA("1.5.0 social")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local MN = NS_OF("Alfa_Manada")
local ML = NS_OF("Alfa_Lya")
local MB = NS_OF("Alfa_Bienvenida")
local MI = NS_OF("Alfa_Inicio")

---------------------------------------------------------------------------
-- Sin el motor
---------------------------------------------------------------------------
PASO("N.Guia lee la guía del motor propio (AlfaGuia), y sin él no truena", function()
  local G = N.Guia
  REVISA(G and G.Actual and G.Vista and G.Avance and G.QuiereMision and G.Lista, "falta N.Guia (Alfa_Nucleo/Guia.lua)")
  if not G then return end
  local guiaReal = rawget(_G, "AlfaGuia")
  local propia = GUIA_FALSA({ id = "a/humano/01", titulo = "Elwynn", vivo = 2, total = 5, hechos = 1, quiere = { [33] = true },
    pasos = { { texto = "Uno" }, { texto = "Habla con Marshal", tipo = "aceptar", metas = { { tipo = "aceptar", texto = "Acepta", estado = "abierta" } }, actual = 1 } },
    lista = { { id = "a/humano/01", titulo = "Elwynn", desde = 1, hasta = 10, categoria = "nivel" }, { id = "of/mineria", desde = 1, hasta = 60, categoria = "oficio" } } })
  CON(_G, { AlfaGuia = propia }, function()
    local g = G.Actual()
    REVISA(g and g.id == "a/humano/01" and g.titulo == "Elwynn", "N.Guia.Actual no da la guía")
    local i, p = G.PasoVivo()
    REVISA(i == 2 and p and p.texto == "Habla con Marshal", "N.Guia.PasoVivo no da el paso vivo")
    local h, t = G.Avance()
    REVISA(h == 1 and t == 5, "N.Guia.Avance no da hechos y total")
    REVISA(G.QuiereMision(33) and not G.QuiereMision(34), "N.Guia.QuiereMision no pregunta al motor propio")
    local l = G.Lista()
    REVISA(#l == 1 and l[1].min == 1 and l[1].max == 10, "N.Guia.Lista no deja solo las de subir de nivel con desde/hasta")
    REVISA(N.VistaPaso(2) and N.VistaPaso(2).texto == "Habla con Marshal", "N.VistaPaso no lee del motor propio")
    -- Hoy: el paso de la guía propia
    local paso = AlfaInicio and AlfaInicio.Paso and AlfaInicio.Paso()
    REVISA(paso and paso.guia == "Elwynn" and paso.num == 2 and paso.verbo == "aceptar", "Hoy no lee el paso de la guía propia: " .. tostring(paso and paso.verbo))
  end)
  CON(_G, { AlfaGuia = CON_NADA }, function()
    REVISA(G.Actual() == nil and select(2, G.Avance()) == 0 and not G.QuiereMision(33) and #G.Lista() == 0, "sin AlfaGuia, N.Guia no da vacío")
    REVISA(N.VistaPaso(2) == nil, "sin AlfaGuia, N.VistaPaso dio algo")
  end)
  AlfaGuia = guiaReal
end)

PASO("N.Reemplazar es de Alfa: los mensajes que abren ventanas se desvían aquí", function()
  local llamado
  local B = N.Base
  CON(B, { Reemplazar = CON_NADA }, function()
    REVISA(N.Reemplazar("SHOW_RARES", function(p) llamado = p end, function() return true end), "N.Reemplazar no aceptó la clave")
    N.Emitir("SHOW_RARES", "rare", 61)
    REVISA(llamado and llamado.tipo == "rare" and llamado.id == 61, "el mensaje SHOW_RARES no llegó al reemplazo propio")
    REVISA(N.Reemplazo("SHOW_RARES") ~= nil and N.ReemplazoVisible("SHOW_RARES") == true, "N.Reemplazo / N.ReemplazoVisible no saben del reemplazo")
    N.Reemplazar("SHOW_RARES", nil)
    REVISA(N.Reemplazo("SHOW_RARES") == nil, "quitar el reemplazo no lo quitó")
  end)
end)

PASO("La lista de mazmorras es de Alfa (N.Mazmorras), con las capitales de cada bando", function()
  REVISA(N.Mazmorras and N.MazmorraEnemiga, "falta N.Mazmorras (Alfa_Nucleo/Lecturas.lua)")
  if not N.Mazmorras then return end
  local d = N.Datos("mazmorras")
  local antes = d.entradas
  d.entradas = { ["ragefire-chasm"] = { nombre = "Sima Ígnea", m = 1454, min = 13, max = 18, tipo = "dungeon", jefes = { 1, 2, 3 } },
    ["molten-core"] = { nombre = "Núcleo de Magma", m = 1415, min = 60, max = 60, tipo = "raid" } }
  CON(_G, { AlfaMazmorras = CON_NADA }, function()
    local l = N.Mazmorras()
    REVISA(#l == 2 and l[1].key == "ragefire-chasm" and l[1].jefes == 3 and l[1].zona == 1454, "sin Alfa_Mazmorras no leyó lo guardado")
    REVISA(N.MazmorraEnemiga("ragefire-chasm", "A") and not N.MazmorraEnemiga("ragefire-chasm", "H"), "la Sima Ígnea no es de la Horda")
  end)
  CON(_G, { AlfaMazmorras = { Lista = function() return { { key = "wc", nombre = "Cuevas", min = 17, max = 24, tipo = "dungeon" } } end } }, function()
    local l = N.Mazmorras()
    REVISA(#l == 1 and l[1].key == "wc" and N.MazmorrasDe() == "mazmorras", "no tomó la lista de Alfa_Mazmorras")
  end)
  d.entradas = antes
end)

PASO("Lo que tu instructor te enseña sale de lo que Alfa leyó en él (sin el motor)", function()
  REVISA(N.PorAprender, "falta N.PorAprender (Alfa_Inicio/Nivel.lua)")
  if not N.PorAprender then return end
  local d = N.Datos("inicio")
  local _, clase = UnitClass("player")
  local antes = d.instructor
  d.instructor = { [clase] = { idioma = GetLocale(), hechizos = {
    ["Golpe|Rango 2"] = { n = "Golpe", r = "Rango 2", l = 8, c = 100 },
    ["Golpe|Rango 1"] = { n = "Golpe", r = "Rango 1", l = 1, s = true },
    ["Rugido|"] = { n = "Rugido", l = 10, c = 300 },
    ["Tajo|"] = { n = "Tajo", l = 30, c = 5000 } } } }
  local n, costo, conocido = N.PorAprender(12)
  REVISA(conocido and n == 2 and costo == 400, "lo por aprender a nivel 12 no cuadra: " .. tostring(n) .. " / " .. tostring(costo))
  d.instructor = {}
  local _, _, c2 = N.PorAprender(12)
  REVISA(c2 == false, "sin conocer a tu instructor dijo que sí lo conoce")
  d.instructor = antes
end)

PASO("Lo que el juego le bloqueó a Alfa: la lista propia (N.Bloqueos)", function()
  REVISA(N.Bloqueos and N.AnotarBloqueo, "falta N.Bloqueos (Errores.lua)")
  if not N.Bloqueos then return end
  local n0 = #N.Bloqueos()
  FIRE_EVENT("ADDON_ACTION_BLOCKED", "Alfa_Manada", "SetRaidTarget()")
  FIRE_EVENT("ADDON_ACTION_BLOCKED", "Alfa_Manada", "SetRaidTarget()")
  FIRE_EVENT("ADDON_ACTION_BLOCKED", "OtroAddon", "CastSpellByName()")
  local l = N.Bloqueos()
  local u = l[#l]
  REVISA(u and u.addon == "Alfa_Manada" and u.count >= 2, "no juntó dos bloqueos iguales de Alfa")
  REVISA(#l <= math.max(n0, 0) + 1, "anotó el bloqueo de otro addon")
end)

PASO("La Jauría: el historial de raros guardado y el fundador, sin el motor", function()
  local U = MN.U
  REVISA(U.HistorialRaros and U.FUNDADOR == "Toxic Darunia", "falta U.HistorialRaros o U.FUNDADOR")
  local antes = AlfaDB.rares
  local r = GetRealmName and GetRealmName()
  if type(r) ~= "string" or r == "" then r = "?" end
  AlfaDB.rares = { history = { [r] = { ["rare:1"] = { kind = "rare" }, ["rare:2"] = { kind = "rare" }, ["treasure:1"] = { kind = "treasure" } } } }
  -- puente 1.5.0 (oleada 3): sin Polestar el historial es el de AlfaRaros; lo del motor
  -- llega por la migración 7 (copia, nunca borra). Aquí se corre esa copia.
  local Ra = rawget(_G, "AlfaRaros")
  local d = AlfaNucleo.Datos("raros")
  local guardado = d.historial
  d.historial = {}
  if Ra and Ra.TraerDelMotor then Ra.TraerDelMotor(AlfaDB) end
  local h = U.HistorialRaros()
  REVISA(h and h["rare:2"], "no leyó el historial de raros de este reino")
  REVISA(AlfaDB.rares and AlfaDB.rares.history[r]["rare:2"], "la migración 7 borró lo del motor")
  d.historial = {}
  AlfaDB.rares = nil
  REVISA(U.HistorialRaros() == nil and AlfaDB.rares == nil, "leer el historial creó datos")
  d.historial = guardado
  AlfaDB.rares = antes
end)

PASO("Los rangos de zona: los de siempre primero, lo que mide Alfa en las nuevas de Forever", function()
  local Z = N.Zonas
  local AM = rawget(_G, "AlfaMundo") or {}
  local antes, real = rawget(_G, "AlfaMundo"), AM.NivelesZona
  AM.NivelesZona = function(id) if id == 2521 then return 40, 50 end if id == 1412 then return 3, 27 end return nil end
  AlfaMundo = AM
  local lo, hi = Z.Niveles(1412)
  REVISA(lo == 1 and hi == 10, "Mulgore no quedó en su rango de siempre")
  lo, hi = Z.Niveles(2521)
  REVISA(lo == 40 and hi == 50, "la Isla Zephras no tomó lo que mide Alfa")
  AM.NivelesZona = real
  AlfaMundo = antes
  REVISA(Z.ProbarTransporte and Z.TRANSPORTE.zepelin, "falta la muestra propia del aviso de transporte")
end)

---------------------------------------------------------------------------
-- U7: Lya en 3 niveles
---------------------------------------------------------------------------
PASO("U7: Lya en tres niveles, «Lo importante» de fábrica, y la migración 9", function()
  local Ce = ML.Cerebro
  REVISA(N.AjusteDeFabrica("lya.frecuencia") == "importantes", "de fábrica Lya no viene en «Lo importante»")
  REVISA(Ce.NIVELES and Ce.NIVELES.llamada and Ce.SoloSiLaLlamas, "falta el nivel «Cuando la llame»")
  local antes = N.Ajuste("lya.frecuencia")
  N.PonerAjuste("lya.frecuencia", "llamada")
  REVISA(Ce.Frecuencia() == "llamada" and Ce.SoloSiLaLlamas(), "«Cuando la llame» no se queda")
  local ok, por = Ce.Decir({ texto = "Un consejo suelto" })
  REVISA(not ok and por == "modo", "con «Cuando la llame» Lya habló sola: " .. tostring(por))
  local ok2, por2 = Ce.Decir({ texto = "Algo importante", importante = true })
  REVISA(not ok2 and por2 == "modo", "con «Cuando la llame» dijo lo importante sola (sale como aviso)")
  local ok3 = Ce.Decir({ texto = "Me lo pediste", pedido = true })
  REVISA(ok3, "con «Cuando la llame» no contestó lo que le pediste")
  N.PonerAjuste("lya.frecuencia", "nada-raro")
  REVISA(Ce.Frecuencia() == "importantes", "un valor raro no cae en el de fábrica")
  -- Las opciones: tres en Sencillo, cuatro en Completo («A ratos»).
  local P = ML.Pagina
  REVISA(ML.ModosLya, "falta la lista de niveles de Lya")
  if ML.ModosLya then
    CON(N, { Modo = function() return "sencillo" end }, function()
      N.PonerAjuste("lya.frecuencia", "importantes")
      REVISA(#ML.ModosLya() == 3, "en Sencillo no son tres niveles: " .. #ML.ModosLya())
    end)
    CON(N, { Modo = function() return "completo" end }, function()
      REVISA(#ML.ModosLya() == 4, "en Completo falta «A ratos»")
    end)
  end
  -- La migración 9: quien ya tenía Alfa y nunca eligió sigue platicando; lo elegido no se toca.
  local db = { settings = { lya = {} } }
  Ce.Migracion150(db, { vieja = true })
  REVISA(db.settings.lya.frecuencia == "muchos", "la migración 9 no dejó platicar a quien ya tenía Alfa")
  db = { settings = { lya = { frecuencia = "pocos" } } }
  Ce.Migracion150(db, { vieja = true })
  REVISA(db.settings.lya.frecuencia == "pocos", "la migración 9 pisó lo que ya elegiste")
  CON(N, { CuentaNueva = function() return true end }, function()
    db = { settings = {} }
    Ce.Migracion150(db)
    REVISA(db.settings.lya == nil or db.settings.lya.frecuencia == nil, "en una cuenta nueva la migración 9 cambió el de fábrica")
  end)
  N.PonerAjuste("lya.frecuencia", antes)
  -- «Tranquilo» deja a Lya «Cuando la llame».
  local Pf = MB.Perfiles
  REVISA(Pf.RUIDO.tranquilo["lya.frecuencia"] == "llamada", "«Tranquilo» no deja a Lya hablar solo cuando la llamas")
end)

---------------------------------------------------------------------------
-- R11
---------------------------------------------------------------------------
PASO("R11: las migraciones de los datos de un módulo, una sola vez y en orden", function()
  REVISA(N.MigracionDatos and N.VersionDatos and N.CorrerMigracionesDatos, "falta N.MigracionDatos (Nucleo.lua)")
  if not N.MigracionDatos then return end
  AlfaNucleoDB["prueba150"] = { viejo = "a,b,c" }
  local orden = {}
  N.MigracionDatos("prueba150", 2, function(d) orden[#orden + 1] = 2 d.lista = {} for x in d.viejo:gmatch("[^,]+") do d.lista[#d.lista + 1] = x end end)
  N.MigracionDatos("prueba150", 1, function(d) orden[#orden + 1] = 1 d.viejo = d.viejo:upper() end)
  N.CorrerMigracionesDatos("prueba150")
  local d = AlfaNucleoDB["prueba150"]
  REVISA(table.concat(orden, ",") == "1,2" and d._v == 2 and d.lista and d.lista[3] == "C", "no corrieron en orden: " .. table.concat(orden, ","))
  N.CorrerMigracionesDatos("prueba150")
  REVISA(#orden == 2, "una migración de datos corrió dos veces")
  -- Datos nuevos (vacíos): nada que mudar, quedan en la última.
  AlfaNucleoDB["prueba150b"] = nil
  local corrio = false
  N.MigracionDatos("prueba150b", 1, function() corrio = true end)
  N.CorrerMigracionesDatos("prueba150b")
  REVISA(not corrio and N.VersionDatos("prueba150b") == 1, "con datos vacíos corrió la migración")
  -- Una que falla: se reintenta y a la tercera se salta.
  AlfaNucleoDB["prueba150c"] = { x = 1 }
  local veces, despues = 0, false
  N.MigracionDatos("prueba150c", 1, function() veces = veces + 1 error("rota") end)
  N.MigracionDatos("prueba150c", 2, function() despues = true end)
  N.CorrerMigracionesDatos("prueba150c")
  REVISA(N.VersionDatos("prueba150c") == 0 and not despues, "tras fallar una vez no se detuvo")
  N.CorrerMigracionesDatos("prueba150c")
  N.CorrerMigracionesDatos("prueba150c")
  REVISA(veces == 3 and despues and N.VersionDatos("prueba150c") == 2, "a la tercera no se saltó la rota")
  AlfaNucleoDB["prueba150"], AlfaNucleoDB["prueba150b"], AlfaNucleoDB["prueba150c"] = nil, nil, nil
end)

---------------------------------------------------------------------------
-- R65
---------------------------------------------------------------------------
PASO("R65: el perfil de este personaje, ofrecido con un clic", function()
  local Pf = MB.Perfiles
  REVISA(Pf.DelPersonaje and Pf.OfrecerAlEntrar and Pf.Difiere, "falta el perfil por personaje (Perfiles.lua)")
  if not Pf.OfrecerAlEntrar then return end
  local avisos = {}
  local nombre = Pf.NombreSugerido()
  local dp = N.DatosPersonaje(MB.ID)
  dp.perfil, dp.perfilAuto, dp.perfilNoPreguntar, dp.perfilOfrecido = nil, nil, nil, nil
  Pf.Borrar(nombre)
  CON(K, { Aviso = function(o) avisos[#avisos + 1] = o return true end }, function()
    -- Sin perfiles: nada.
    Pf.OlvidarOfrecido()
    for _, n in ipairs(Pf.Lista()) do Pf.Borrar(n) end
    REVISA(Pf.OfrecerAlEntrar() == nil, "sin perfiles ofreció algo")
    -- Con el perfil de otro personaje: ofrece guardar el suyo.
    Pf.Guardar("Otro (Mago)")
    Pf.OlvidarOfrecido()
    REVISA(Pf.OfrecerAlEntrar() == "guardar", "no ofreció guardar el perfil de este personaje")
    local a = avisos[#avisos]
    REVISA(a and a.acciones and a.acciones[1].texto == "Guardar su perfil", "el aviso no trae «Guardar su perfil»")
    if a and a.acciones then a.acciones[1].alClic() end
    REVISA(Pf.DelPersonaje() == nombre, "«Guardar su perfil» no lo dejó como el de este personaje")
    -- Otro personaje cambió los ajustes: al entrar, «Ponerlo».
    local antes = N.Ajuste("lya.tamano")
    N.PonerAjuste("lya.tamano", 90)
    Pf.OlvidarOfrecido()
    REVISA(Pf.Difiere(nombre), "no notó que los ajustes cambiaron")
    REVISA(Pf.OfrecerAlEntrar() == "ofrecido", "no ofreció poner su perfil")
    a = avisos[#avisos]
    REVISA(a and a.acciones and a.acciones[1].texto == "Ponerlo" and a.acciones[2].texto == "Siempre con este personaje", "el aviso no trae «Ponerlo» y «Siempre con este personaje»")
    if a and a.acciones then a.acciones[2].alClic() end
    REVISA(N.Ajuste("lya.tamano") == antes and Pf.Automatico(), "«Siempre con este personaje» no puso su perfil")
    -- Ya automático: lo pone solo.
    N.PonerAjuste("lya.tamano", 80)
    Pf.OlvidarOfrecido()
    REVISA(Pf.OfrecerAlEntrar() == "puesto" and N.Ajuste("lya.tamano") == antes, "automático, no lo puso solo al entrar")
    Pf.OlvidarOfrecido()
    REVISA(Pf.OfrecerAlEntrar() == nil, "con los ajustes iguales volvió a ofrecer")
  end)
  Pf.Borrar(nombre)
  Pf.Borrar("Otro (Mago)")
  dp.perfil, dp.perfilAuto, dp.perfilOfrecido = nil, nil, nil
end)

---------------------------------------------------------------------------
-- U43
---------------------------------------------------------------------------
PASO("U43: los lugares de «Buscar cerca» en Hoy los eliges tú", function()
  local P = MI.Pagina
  REVISA(P.RapidosElegidos and P.ElegirRapido and P.MenuRapidos, "faltan los lugares elegibles (Inicio.lua)")
  if not P.ElegirRapido then return end
  local antes = N.Get("inicio", "cercaRapidos")
  REVISA(N.AjusteDeFabrica("inicio.cercaRapidos") == "flight,innkeeper,repair,bank,mailbox,class", "los de fábrica no son los de siempre")
  REVISA(P.ElegirRapido("auction") == true, "no puso la subasta")
  local l = P.RapidosElegidos()
  REVISA(l[#l] == "auction" and #l == 7, "la subasta no quedó al final")
  REVISA(P.ElegirRapido("flight") == false, "no quitó el vuelo")
  l = P.RapidosElegidos()
  REVISA(l[1] == "innkeeper" and #l == 6, "quitar el vuelo no lo quitó")
  for _, t in ipairs({ "vendor", "food", "stable" }) do P.ElegirRapido(t) end
  REVISA(P.ElegirRapido("arrows") == false and #P.RapidosElegidos() == 8, "pasó de 8 lugares")
  N.Set("inicio", "cercaRapidos", "bank")
  REVISA(P.ElegirRapido("bank") == true and P.RapidosElegidos()[1] == "bank", "dejó la fila vacía")
  N.Set("inicio", "cercaRapidos", antes)
end)

---------------------------------------------------------------------------
-- U58 U59 U60
---------------------------------------------------------------------------
PASO("U58-U60: lo que compartes, «Dejar de compartir todo» y cómo va la Red", function()
  local Lq = MN.LoQueCompartes
  REVISA(Lq and Lq.Prendidas and Lq.DejarTodo and Lq.TextoRed, "falta LoQueCompartes.lua")
  if not Lq then return end
  local antes = {}
  for _, e in ipairs(Lq.LISTA) do antes[e.ruta] = N.Ajuste(e.ruta) end
  N.PonerAjuste("manada.compartir", true)
  N.PonerAjuste("manada.censo", true)
  N.PonerAjuste("manada.ficha", true)
  N.PonerAjuste("manada.notasCompartir", true)
  local t = Lq.Texto()
  REVISA(t:find("Tu hermandad", 1, true) and t:find("versión de Alfa", 1, true) and t:find("tu ficha", 1, true), "la tarjeta no dice que el censo y la ficha comparten: " .. t)
  REVISA(t:find("dónde anda tu personaje", 1, true), "la tarjeta no dice que compartes dónde andas")
  local avisos = {}
  CON(K, { Aviso = function(o) avisos[#avisos + 1] = o return true end }, function()
    local n = Lq.DejarTodo()
    REVISA(n >= 4, "«Dejar de compartir todo» no apagó todo: " .. tostring(n))
    REVISA(#Lq.Prendidas() == 0 and N.Ajuste("manada.compartir") == false and N.Ajuste("manada.censo") == false, "quedó algo compartiendo")
    local a = avisos[#avisos]
    REVISA(a and a.accion and a.accion.texto == "Deshacer", "sin «Deshacer»")
    if a and a.accion then a.accion.alClic() end
    REVISA(N.Ajuste("manada.censo") == true and N.Ajuste("manada.compartir") == true, "«Deshacer» no volvió a compartir")
  end)
  REVISA(Lq.Texto ~= nil and #Lq.Prendidas() > 0, "tras deshacer no comparte nada")
  -- La Red: vía y últimos mensajes.
  local R = MN.Red
  local d = R.diag
  local u, r = d.ultimoEn, d.recibidoEn
  d.ultimoEn, d.por = GetTime() - 125, "GUILD"
  d.recibidoEn, d.recibidoPor = nil, nil
  local tr = Lq.TextoRed()
  REVISA(tr:find("hace 2 min", 1, true) and tr:find("(hermandad)", 1, true), "la tarjeta de la Red no dice el último que salió: " .. tr)
  REVISA(tr:find("Todavía no llega nada", 1, true), "la tarjeta de la Red no dice que nada llegó")
  d.ultimoEn, d.recibidoEn = u, r
  -- La página la muestra.
  N.Abrir("manada")
  RUN_TIMERS(3)
  local ui = MN.Pagina and MN.Pagina.ui
  REVISA(ui and ui.filaLoQue and ui.filaRed and ui.botonDejar, "la página no trae las tarjetas nuevas")
  N.CerrarVentana()
  for ruta, v in pairs(antes) do N.PonerAjuste(ruta, v) end
  -- U59: el asistente lo dice.
  local nota = MB.NotaComparte and MB.NotaComparte() or ""
  REVISA(nota:find("Lobos con Alfa", 1, true) and nota:find("ficha", 1, true), "el asistente no dice que el censo y la ficha comparten")
end)

---------------------------------------------------------------------------
-- O51 O66
---------------------------------------------------------------------------
PASO("O51: un solo oído de placas, ratón y objetivo", function()
  REVISA(N.AlVerUnidad and N.UnidadesVistas, "falta N.AlVerUnidad (Unidades.lua)")
  if not N.AlVerUnidad then return end
  local vistas = {}
  N.AlVerUnidad("prueba150", function(u, fuente, guid) vistas[#vistas + 1] = { u, fuente, guid } end, { raton = false })
  FIRE_EVENT("NAME_PLATE_UNIT_ADDED", "nameplate3")
  FIRE_EVENT("UPDATE_MOUSEOVER_UNIT")
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  FIRE_EVENT("NAME_PLATE_UNIT_ADDED", SECRETO("nameplate4"))
  REVISA(#vistas == 2 and vistas[1][1] == "nameplate3" and vistas[1][2] == "placa" and vistas[2][2] == "objetivo",
    "no repartió solo placas y objetivo (sin ratón, sin secretos): " .. #vistas)
  local v = N.UnidadesVistas()
  REVISA((v["manada.cerca"] or 0) > 0 and (v["manada.guaridas"] or 0) > 0 and (v["nucleo.aprende"] or 0) > 0, "La Jauría o Aprende no van por el oído común")
  N.AlVerUnidad("prueba150", nil)
  FIRE_EVENT("PLAYER_TARGET_CHANGED")
  REVISA(#vistas == 2, "quitar el oyente no lo quitó")
end)

PASO("O66: UNIT_LEVEL solo mientras estás en grupo y Lya aúlla por ellos", function()
  REVISA(N.Pesado and N.PesadoOyendo, "falta N.Pesado (Eventos.lua)")
  if not N.Pesado then return end
  CON(_G, { IsInGroup = function() return false end }, function()
    N.RevisarPesados()
    REVISA(not N.PesadoOyendo("lya.nivelGrupo"), "sin grupo, Lya escucha UNIT_LEVEL")
  end)
  CON(_G, { IsInGroup = function() return true end }, function()
    N.RevisarPesados()
    REVISA(N.PesadoOyendo("lya.nivelGrupo"), "en grupo, Lya no escucha UNIT_LEVEL")
    local antes = N.Get("lya", "aullarGrupo")
    N.Set("lya", "aullarGrupo", false)
    N.RevisarPesados()
    REVISA(not N.PesadoOyendo("lya.nivelGrupo"), "con «aullar por tu grupo» apagado sigue escuchando")
    N.Set("lya", "aullarGrupo", antes)
  end)
  N.RevisarPesados()
end)

---------------------------------------------------------------------------
-- O68
---------------------------------------------------------------------------
PASO("O68: los cuadros de Lya con una animación del juego; sin ella, el reloj", function()
  local UI = ML.UI
  REVISA(UI.ComoAnda and UI.OlvidarReloj, "falta UI.ComoAnda")
  if not UI.ComoAnda then return end
  local f = UI.Frame()
  if not (f and f:IsVisible()) then print("AVISO: Lya no está a la vista en el banco") return end
  -- El banco no corre animaciones: la de Lya cae al reloj.
  UI.OlvidarReloj()
  UI.Pose("cola", 2)
  REVISA(UI.ComoAnda() == "reloj", "sin animaciones del juego, Lya no usó el reloj: " .. tostring(UI.ComoAnda()))
  -- Un juego que sí las corre (simulado): se usa la animación y el reloj no corre.
  local loop
  local grupo = { CreateAnimation = function() return { SetDuration = function(self, d) self.d = d end } end,
    SetLooping = function() end, SetScript = function(_, s, fn) if s == "OnLoop" then loop = fn end end,
    Play = function(self) self.p = true end, Stop = function(self) self.p = false end, IsPlaying = function(self) return self.p == true end }
  local cag = f.CreateAnimationGroup
  f.CreateAnimationGroup = function() return grupo end
  UI.OlvidarReloj()
  UI.Pose("correr", 2)
  REVISA(UI.ComoAnda() == "animacion" and loop, "con animaciones del juego Lya no las usó")
  if loop then loop() loop() end
  f.CreateAnimationGroup = cag
  UI.OlvidarReloj()
  UI.Pose("quieta")
end)

---------------------------------------------------------------------------
-- O69 O70
---------------------------------------------------------------------------
PASO("O69/O70: la firma del paso no arma tablas y las alertas se arman solo si algo cambió", function()
  local P = MI.Pagina
  REVISA(P.FirmaPaso and P.OlvidarAlertas, "faltan P.FirmaPaso / P.OlvidarAlertas")
  if not P.FirmaPaso then return end
  local d = { titulo = "Ve a Rasganorte", texto = "120 yd", sobre = "Tu siguiente paso", insignias = { { "a" }, { "b" } } }
  local f1 = P.FirmaPaso(d)
  REVISA(P.FirmaPaso(d) == f1, "la misma tarjeta cambió de firma")
  d.texto = "90 yd"
  REVISA(P.FirmaPaso(d) ~= f1, "un cambio de la distancia no cambió la firma")
  -- Sin tablas nuevas: muchas firmas no hacen basura de tablas.
  collectgarbage("collect")
  local antes = collectgarbage("count")
  for _ = 1, 2000 do P.FirmaPaso(d) end
  local crece = collectgarbage("count") - antes
  REVISA(crece < 30, "2000 firmas iguales dejaron " .. string.format("%.1f", crece) .. " KB de basura")
  -- Las alertas: sin cambios, la misma lista; con un cambio, otra.
  P.OlvidarAlertas()
  local a1 = AlfaInicio.Alertas()
  local n1 = P.alertasArmadas
  local a2 = AlfaInicio.Alertas()
  REVISA(a1 == a2 and P.alertasArmadas == n1, "sin cambios las alertas se armaron otra vez")
  local antes2 = N.Get("inicio", "durAviso")
  N.Set("inicio", "durAviso", (tonumber(antes2) or 30) + 5)
  AlfaInicio.Alertas()
  REVISA(P.alertasArmadas == n1 + 1, "un ajuste que cambia las alertas no las rehízo")
  N.Set("inicio", "durAviso", antes2)
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
