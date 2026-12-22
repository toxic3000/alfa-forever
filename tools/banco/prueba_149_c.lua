-- banco: BANCO_COMPLETAS=1
-- Prueba de la 1.4.9, paquete C: La Jauría, Lya, Bienvenida, Hoy y Comercio.
--   Red v   los vuelos y barcos que Alfa aprende salen a tu hermandad (solo
--           lo que mediste tú, solo por GUILD) y lo de otros vale cuando dos
--           lobos dicen lo mismo (Alfa_Manada/Viajes.lua)
--   R37     tras un /reload la manada sigue en el mapa, tenue hasta confirmar
--   O54     Juntos.lua solo relee el diario si cambió qué misiones llevas
--   U62     La Jauría: lo esencial primero, «Más de la manada» plegado
--   O67     lya.historias: tope 150 000 y sin campos repetidos
--   Lo nuevo para ti: al menos 3 puntos de la 1.4.9
--   U5 U6 U11 U15 R63   Equilibrado y la hermandad, «¿Cuánto ruido?», la intro
--                       una vez al día, Acomodar con Ctrl+Z y «Cancelar», «Aligerar»
--   C37 C38 C39 R26 U42 el festejo tras /reload, el filtro del instructor, los
--                       niveles saltados, «Te quedan N misiones aquí», «Tus avisos»
--   O47 O48 C58 R43 U65 U26  precios en cadena, recetario sin nombres, costo de
--                       N, el comerciante más cercano, «Ver lo que vendí» y
--                       «Recomprar», vender grises en combate queda en espera
PRUEBA_AREA("1.4.9 c")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local MN = NS_OF("Alfa_Manada")
local ML = NS_OF("Alfa_Lya")
local MB = NS_OF("Alfa_Bienvenida")
local MI = NS_OF("Alfa_Inicio")
local Co = NS_OF("Alfa_Comercio")
local R = MN.Red

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e, 0) end
end
local F = N.FaccionLetra and N.FaccionLetra() or "H"
local function msg(t) return t .. "|^2|~" .. F end
local function llega(texto, quien, canal)
  FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", msg(texto), canal or "GUILD", quien, "", "", 0, "")
end
local enHermandad = { IsInGuild = function() return true end }

---------------------------------------------------------------------------
-- La Jauría
---------------------------------------------------------------------------
PASO("Red v: lo de otros vale cuando dos lobos dicen lo mismo; lo tuyo sale a tu hermandad", function()
  local Vj = MN.Viajes
  local V = N.Viaje
  REVISA(Vj and Vj.AlMensaje and R.Oyentes.v == Vj.AlMensaje, "La Jauría no escucha los viajes (tipo v)")
  REVISA(V and V.Aprendido and V.Anotar, "N.Viaje no tiene Aprendido/Anotar")
  if not (Vj and V and V.Aprendido) then return end
  AlfaDB.alfaViaje = nil
  N.Datos("manada").viajes = nil
  Vj.Olvidar()
  con(_G, enHermandad, function()
    R.Escuchar()
    -- Un solo lobo: espera.
    llega("1v|f|303|404|120", "Ana-Reino")
    REVISA(V.Aprendido().vuelos["303:404"] == nil, "con un solo lobo ya entró su tiempo de vuelo")
    -- El mismo otra vez no cuenta como dos.
    llega("1v|f|303|404|121", "Ana-Reino")
    REVISA(V.Aprendido().vuelos["303:404"] == nil, "el mismo lobo dos veces contó como dos")
    -- Un segundo lobo que dice casi lo mismo: entra el promedio.
    llega("1v|f|303|404|126", "Beto-Reino")
    local s = V.Aprendido().vuelos["303:404"]
    REVISA(s and s >= 120 and s <= 126, "con dos lobos de acuerdo no entró el vuelo: " .. tostring(s))
    -- Dos que no están de acuerdo: nada.
    llega("1v|f|505|606|100", "Ana-Reino")
    llega("1v|f|505|606|300", "Beto-Reino")
    REVISA(V.Aprendido().vuelos["505:606"] == nil, "dos lobos que no coinciden metieron un vuelo")
    -- Por susurro, nada; basura, a «malos» y sin error.
    local malos = Vj.diag.malos
    llega("1v|f|707|808|90", "Caro-Reino", "WHISPER")
    llega("1v|f|707|808|90", "Dani-Reino", "WHISPER")
    REVISA(V.Aprendido().vuelos["707:808"] == nil, "lo que llegó por susurro contó")
    for _, t in ipairs({ "1v|f|nan|1|50", "1v|f|1|1|50", "1v|f|1|2|99999", "1v|b|9|c|1|1", "1v|x|1|2", "1v|b|0x10|a||60" }) do llega(t, "Eli-Reino") end
    REVISA(Vj.diag.malos >= malos + 6, "lo raro no se contó como malo: " .. (Vj.diag.malos - malos))
    -- Un barco: la misma salida (dentro de 25 s) y el mismo viaje.
    llega("1v|b|9|a|1700000000|60", "Ana-Reino")
    llega("1v|b|9|a|1700000012|64", "Beto-Reino")
    local b = V.Aprendido().barcos[9]
    REVISA(b and b.a and b.a.salida and b.a.viaje, "con dos lobos de acuerdo no entró la salida del barco")
    -- Lo tuyo manda: lo que ya mediste no se pisa.
    V.Anotar("vuelo", { a = 101, b = 202, segundos = 95 })
    llega("1v|f|101|202|300", "Ana-Reino")
    llega("1v|f|101|202|300", "Beto-Reino")
    REVISA(V.Aprendido().vuelos["101:202"] == 95, "lo de otros pisó tu vuelo medido")
    -- Lo que sale: solo lo tuyo, nunca lo que te enseñaron.
    local props = Vj.Propios()
    local tuyo, deOtro = false, false
    for _, p in ipairs(props) do
      if p[1] == "f:101:202" then tuyo = true end
      if p[1] == "f:303:404" or p[1] == "b:9:a" then deOtro = true end
    end
    REVISA(tuyo and not deOtro, "lo que sale no es solo lo tuyo (tuyo " .. tostring(tuyo) .. ", de otro " .. tostring(deOtro) .. ")")
    local salidos = {}
    con(C_ChatInfo, { SendAddonMessage = function(_, t, canal) salidos[#salidos + 1] = { t = t, canal = canal } end }, function()
      Vj.Revisar()
      for _ = 1, 6 do RUN_TIMERS(1) for _ = 1, 20 do FIRE(R.motor, "OnUpdate", 0.2) end end
    end)
    local vuelo
    for _, x in ipairs(salidos) do if x.t:find("^1v|f|101|202|95") then vuelo = x end end
    REVISA(vuelo and vuelo.canal == "GUILD", "tu vuelo medido no salió a la hermandad")
    for _, x in ipairs(salidos) do REVISA(not x.t:find("303|404", 1, true), "se reenvió un vuelo que te enseñó otro lobo") end
    -- Apagado: nada entra.
    N.Set("manada", "aprendeCompartir", false)
    llega("1v|f|909|910|100", "Ana-Reino")
    llega("1v|f|909|910|100", "Beto-Reino")
    REVISA(V.Aprendido().vuelos["909:910"] == nil, "con «Compartir lo que Alfa aprende» apagado entró un vuelo")
    N.Set("manada", "aprendeCompartir", nil)
  end)
  local res = Vj.Resumen()
  REVISA(type(res) == "string" and res ~= "", "/alfa aprende no cuenta los viajes")
end)

PASO("R37: tras un /reload la manada sigue en el mapa, tenue hasta que vuelve a hablar", function()
  local G = MN.Gente
  REVISA(G.Recordar and G.Restaurar, "La Jauría no recuerda la manada al recargar")
  if not (G.Recordar and G.Restaurar) then return end
  N.Set("manada", "compartir", true)
  G.OlvidarTodo()
  G.Oido("ana-reino", "Ana-Reino", "canal", { map = 1411, x = 40, y = 60, nivel = 12, clase = "HUNTER" })
  REVISA(G.Recordar() == 1, "no anotó a la manada al salir")
  G.OlvidarTodo() -- el /reload
  REVISA(G.Restaurar() == 1, "al volver no restauró a la manada")
  local fila
  for _, p in ipairs(G.ParaElMapa()) do if p.fila.clave == "ana-reino" then fila = p.fila end end
  REVISA(fila and fila.recordado and fila.map == 1411, "el lobo de antes del /reload no volvió al mapa, o no viene tenue")
  REVISA(N.DatosPersonaje("manada").rastros == nil, "lo recordado no se borró al usarlo")
  G.Oido("ana-reino", "Ana-Reino", "canal", { map = 1411, x = 41, y = 60 })
  fila = nil
  for _, p in ipairs(G.ParaElMapa()) do if p.fila.clave == "ana-reino" then fila = p.fila end end
  REVISA(fila and not fila.recordado, "al volver a hablar sigue tenue")
  -- Lo que ya caducó no vuelve.
  G.Recordar()
  N.DatosPersonaje("manada").rastros.t = (N.DatosPersonaje("manada").rastros.t or 0) - 3600
  G.OlvidarTodo()
  REVISA(G.Restaurar() == 0, "volvió una posición de hace una hora")
  G.OlvidarTodo()
  N.Set("manada", "compartir", nil)
end)

PASO("O54: Juntos solo relee el diario si cambió qué misiones llevas", function()
  local J = MN.Juntos
  REVISA(J.AlCambiarDiario and J.lecturas, "Juntos no usa el oído del diario (N.AlDiario)")
  if not J.AlCambiarDiario then return end
  local l0 = J.lecturas
  J.AlCambiarDiario(1, "900:0:1,901:0:0")
  REVISA(J.lecturas == l0 + 1, "no leyó el diario con misiones nuevas")
  J.AlCambiarDiario(2, "900:0:2,901:0:0")
  J.AlCambiarDiario(3, "900:1:3,901:0:0")
  REVISA(J.lecturas == l0 + 1, "releyó el diario solo por el avance de un objetivo")
  J.AlCambiarDiario(4, "900:1:3")
  REVISA(J.lecturas == l0 + 2, "no releyó al quitar una misión")
end)

PASO("U62: La Jauría enseña lo esencial y pliega «Más de la manada»", function()
  local P = MN.Pagina
  REVISA(P.PlegarMas and P.MasAbierto, "La Jauría no tiene «Más de la manada» plegable")
  if not P.PlegarMas then return end
  N.Datos("manada").masAbierto = nil
  P.Abrir()
  TIEMPO(1)
  local ui = P.ui
  REVISA(ui and ui.secMas, "no está la sección «Más de la manada»")
  if not (ui and ui.secMas) then return end
  REVISA(ui.clan:IsShown(), "el clan no se ve (es de lo esencial)")
  REVISA(not ui.notas:IsShown() and not ui.semana:IsShown(), "plegado de fábrica, igual se ven las notas o la semana")
  P.PlegarMas(true)
  TIEMPO(1)
  REVISA(ui.notas:IsShown() and ui.semana:IsShown(), "al abrir «Más de la manada» no salen las notas ni la semana")
  P.PlegarMas(false)
  TIEMPO(1)
  REVISA(not ui.notas:IsShown(), "al plegar otra vez se quedan a la vista")
  N.Datos("manada").masAbierto = nil
  if N.CerrarVentana then N.CerrarVentana() end
end)

---------------------------------------------------------------------------
-- Lya
---------------------------------------------------------------------------
PASO("O67: las historias sin campos repetidos y con tope de 150 000 letras", function()
  local H = ML.Historias
  REVISA(H.Compactar and H.ZonaDe and H.Entrega, "las historias no se compactan")
  if not H.Compactar then return end
  local d = N.Datos("lya")
  local antes = d.historias
  d.historias = { q = {
    [99001] = { t = "La loba", d = "Texto largo", p = "Texto largo", r = "El final", g = "Ana", e = "Ana", z = 1411, zn = "Durotar", l = "esMX", u = 1, a = 1 },
    [99002] = { t = "Otra", d = "Otra historia", p = "Mientras", g = "Beto", e = "Caro", z = 1411, zn = "Durotar", l = "esMX", u = 2, a = 2 },
  } }
  local h = H.Compactar()
  local r1, r2 = h.q[99001], h.q[99002]
  REVISA(r1.zn == nil and r2.zn == nil and h.zonas[1411] == "Durotar", "el nombre de la zona sigue en cada historia")
  REVISA(H.ZonaDe(r1) == "Durotar", "la zona compactada no se lee")
  REVISA(r1.p == nil and r2.p == "Mientras", "lo que dice mientras la haces se guardó dos veces (o se perdió el distinto)")
  REVISA(r1.e == true and H.Entrega(r1) == "Ana" and H.Entrega(r2) == "Caro", "quien la recibe, si es el mismo, sigue repetido")
  REVISA(r1.l == nil and h.l == "esMX", "el idioma sigue en cada historia")
  -- La ventana con «e = true»: sin errores.
  local errores = #ERRORS
  if AlfaLya and AlfaLya.Historias then pcall(AlfaLya.Historias, 99001) end
  TIEMPO(1)
  REVISA(#ERRORS == errores, "la ventana de historias tronó con lo compactado")
  local v = rawget(_G, "AlfaLyaHistorias")
  if v and v.Hide then v:Hide() end
  -- Tope y «Aligerar».
  for i = 1, 260 do d.historias.q[98000 + i] = { t = "H" .. i, d = ("x"):rep(1000), u = 100 + i, a = 1 } end
  local quitadas = H.Aligerar()
  local total = 0
  for _, r in pairs(d.historias.q) do total = total + #(r.d or "") + #(r.t or "") end
  REVISA(quitadas > 0 and total <= 100000, "«Aligerar» no dejó las historias en dos tercios del tope: " .. total)
  REVISA(d.historias.q[98260] ~= nil, "«Aligerar» quitó lo más nuevo")
  d.historias = antes
end)

PASO("Lo nuevo para ti: al menos 3 puntos de la 1.4.9", function()
  local Ly = AlfaLya
  local todos = Ly and Ly.LoNuevoTodos and Ly.LoNuevoTodos("1.4.9") or {}
  REVISA(#todos >= 3, "la 1.4.9 trae " .. #todos .. " puntos en «Lo nuevo para ti»")
  local viajes = false
  for _, p in ipairs(todos) do if type(p.texto) == "string" and p.texto:find("piedra de hogar", 1, true) then viajes = true end end
  REVISA(viajes, "«Lo nuevo» no cuenta los caminos propios de Alfa")
end)

---------------------------------------------------------------------------
-- Bienvenida
---------------------------------------------------------------------------
PASO("U5: «Equilibrado» dice que repara con el dinero de la hermandad", function()
  local eq
  for _, p in ipairs(MB.PERFILES or {}) do if p.valor == "equilibrio" then eq = p end end
  REVISA(eq and eq.filas.repararHermandad and eq.texto:find("hermandad", 1, true), "«Equilibrado» repara con la hermandad y no lo dice")
end)

PASO("U6: «¿Cuánto ruido?» Tranquilo, Normal y Todo, con Deshacer", function()
  local Pf = MB.Perfiles
  REVISA(Pf.Ruido and Pf.RuidoActual, "no está «¿Cuánto ruido?»")
  if not Pf.Ruido then return end
  -- (1.5.9: de fábrica es «Tranquilo», y «Normal» habla como la 1.5.8)
  REVISA(Pf.RuidoActual() == "tranquilo", "de fábrica no es «Tranquilo»: " .. tostring(Pf.RuidoActual()))
  local ok, n = Pf.Ruido("normal")
  REVISA(ok and n > 0 and N.Ajuste("nucleo.tope") == 0 and N.Ajuste("anuncios.subzona") == true, "«Normal» no quitó el tope de avisos")
  REVISA(Pf.RuidoActual() == "normal", "no reconoce «Normal» puesto")
  REVISA(N.PuedeDeshacer and N.PuedeDeshacer(), "«Normal» no se puede deshacer")
  if N.Deshacer then N.Deshacer() end
  REVISA(N.Ajuste("nucleo.tope") == 10 and Pf.RuidoActual() == "tranquilo", "Deshacer no volvió a «Tranquilo»")
  Pf.Ruido("todo")
  REVISA(N.Ajuste("bienvenida.alEntrar") == "avisos" and Pf.RuidoActual() == "todo", "«Todo» no prendió los avisos al entrar")
  Pf.Ruido("normal")
  REVISA(Pf.RuidoActual() == "normal" and N.Ajuste("bienvenida.alEntrar") == "silencio", "«Normal» no quitó los avisos al entrar")
  Pf.Ruido("tranquilo")
end)

PASO("U11: la intro del lobo una vez al día (y lo que la espera no se queda esperando)", function()
  REVISA(MB.IntroToca and MB.HoyDia, "la intro no sabe de «una vez al día»")
  if not MB.IntroToca then return end
  -- (1.5.9: de fábrica, en cada entrada)
  REVISA(N.Ajuste("bienvenida.introCada") == "siempre", "de fábrica no es en cada entrada")
  N.Set("bienvenida", "introCada", "dia")
  local d = N.Datos("bienvenida")
  local antes = d.introDia
  d.introDia = nil
  REVISA(MB.IntroToca(), "la primera entrada del día no trae la intro")
  d.introDia = MB.HoyDia()
  REVISA(not MB.IntroToca(), "ya salió hoy y vuelve a tocar")
  N.Set("bienvenida", "introCada", "siempre")
  REVISA(MB.IntroToca(), "con «Cada vez que entras» no toca")
  N.Set("bienvenida", "introCada", "dia")
  N.Set("bienvenida", "introSiempre", false)
  d.introDia = nil
  REVISA(not MB.IntroToca(), "apagada, igual toca")
  N.Set("bienvenida", "introSiempre", nil)
  -- Hoy ya salió: al entrar se avisa el fin al momento. (1.5.6, EXP-H1: salvo el
  -- día que llega una versión con notas sin ver, que sí trae la intro con
  -- «Alfa X ya está aquí»: aquí la versión ya está vista; prueba_156_ruido.lua.)
  d.introDia = MB.HoyDia()
  local vistaAntes = d.versionVista
  d.versionVista = MB.VersionAlfa and MB.VersionAlfa() or d.versionVista
  local fin
  local h = N.Escuchar("ALFA_INTRO_FIN", function(motivo) fin = motivo end)
  con(MB, { Pendiente = function() return false end }, function()
    FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
    RUN_TIMERS(3)
  end)
  if N.Soltar and h then N.Soltar(h) end
  REVISA(fin == "hoy", "sin intro hoy, lo que espera a la intro no se enteró: " .. tostring(fin))
  d.introDia = antes
  d.versionVista = vistaAntes
  N.Set("bienvenida", "introCada", nil)
end)

PASO("U15: Acomodar con Ctrl+Z y «Cancelar»", function()
  local Ac = MB.Acomodar
  REVISA(Ac.Deshacer and Ac.Cancelar, "Acomodar no deshace")
  if not Ac.Deshacer then return end
  local f = CreateFrame("Frame", "BancoMovible149", UIParent)
  f:SetSize(200, 50)
  f:SetPoint("TOP", UIParent, "TOP", 0, -150)
  f:Show()
  K.Movible(f, "banco149", { nombre = "Banco 149" })
  local l0, b0 = K.MovibleRect("banco149")
  REVISA(Ac.Abrir(), "el modo no abrió")
  Ac.Soltar("banco149", 100, 300)
  Ac.Soltar("banco149", 600, 500)
  local l, b = K.MovibleRect("banco149")
  REVISA(math.abs(l - 600) < 13 and math.abs(b - 500) < 13, "no se movió")
  REVISA(Ac.Historia() == 2, "no anotó los dos cambios: " .. tostring(Ac.Historia()))
  -- Ctrl+Z (la tecla del panel)
  local panel = rawget(_G, "AlfaAcomodarPanel")
  con(_G, { IsControlKeyDown = function() return true end }, function()
    local fn = panel and panel:GetScript("OnKeyDown")
    if fn then fn(panel, "Z") end
  end)
  l, b = K.MovibleRect("banco149")
  REVISA(math.abs(l - 100) < 13 and math.abs(b - 300) < 13, "Ctrl+Z no lo devolvió al lugar de antes: " .. tostring(l) .. "," .. tostring(b))
  Ac.Cancelar()
  l, b = K.MovibleRect("banco149")
  REVISA(math.abs(l - l0) < 1 and math.abs(b - b0) < 1, "«Cancelar» no lo dejó como estaba al entrar")
  REVISA(K.MovibleGuardado("banco149") == nil, "«Cancelar» dejó un lugar guardado")
  REVISA(not Ac.Activo(), "«Cancelar» no salió del modo")
  f:Hide()
end)

PASO("R63: «Aligerar» en lo que más pesa", function()
  local Dg = MB.Diagnostico
  REVISA(type(N.Podador) == "function" and Dg.Aligerar, "no hay N.Podador ni «Aligerar»")
  if not Dg.Aligerar then return end
  local d = N.Datos("lya")
  local antes = d.historias
  d.historias = { q = {} }
  for i = 1, 400 do d.historias.q[97000 + i] = { t = "H" .. i, d = ("y"):rep(600), u = i, a = 1 } end
  local dato
  for _, x in ipairs(Dg.Revisar()) do if x.id == "datos" then dato = x end end
  REVISA(dato and dato.arreglo and dato.aligerar, "«Tus datos guardados» no ofrece «Aligerar»")
  local ok, kb = Dg.Aligerar("lya")
  REVISA(ok and kb > 0, "«Aligerar» no aligeró las historias: " .. tostring(kb))
  d.historias = antes
end)

---------------------------------------------------------------------------
-- Hoy
---------------------------------------------------------------------------
local LISTA = {
  { "Golpe heroico", "Rango 3", 20 }, { "Grito de batalla", "Rango 2", 22 }, { "Hendir", "Rango 1", 22 },
  { "Rajar", "Rango 3", 24 }, { "Ejecutar", "Rango 2", 26 },
}
local function instructor(lista)
  return {
    GetNumTrainerServices = function() return #lista end,
    GetTrainerServiceInfo = function(i) local s = lista[i] return s[1], s[2], "unavailable" end,
    GetTrainerServiceLevelReq = function(i) return lista[i][3] end,
    IsTradeskillTrainer = function() return false end,
    UnitClass = function() return "Guerrero", "WARRIOR", 1 end,
    GetTrainerServiceTypeFilter = function(t) if t == "unavailable" then return nil end return 1 end,
  }
end

PASO("C38: la lista del instructor con TRAINER_UPDATE y la pista del filtro", function()
  local Nv = MI.Nivel
  local avisos = {}
  local aviso = K.Aviso
  local lista = {}
  for i, s in ipairs(LISTA) do lista[i] = s end
  con(_G, instructor(lista), function()
    con(K, { Aviso = function(o) avisos[#avisos + 1] = o and o.id return aviso(o) end }, function()
      FIRE_EVENT("TRAINER_SHOW")
      TIEMPO(1)
      lista[#lista + 1] = { "Torbellino", "Rango 1", 30 }
      FIRE_EVENT("TRAINER_UPDATE")
      TIEMPO(1)
      FIRE_EVENT("TRAINER_CLOSED")
    end)
    local n30 = Nv.Instructor(30)
    REVISA(n30 and #n30 == 1, "lo que llegó con TRAINER_UPDATE no se aprendió")
  end)
  local pista = false
  for _, id in ipairs(avisos) do if id == "inicio.instructorFiltro" then pista = true end end
  REVISA(pista, "con «No disponible» escondido no salió la pista del filtro")
end)

PASO("C39: si te saltaste un nivel, lo nuevo del instructor es de todos", function()
  local Nv = MI.Nivel
  con(_G, instructor(LISTA), function()
    N.DatosPersonaje("inicio").nivelVisto = 21
    Nv.AlSubir(24, 30, 20, 1)
    local f = Nv.Festejo(24)
    REVISA(f and f.desdeNivel == 22, "no supo que te saltaste el 22 y el 23: " .. tostring(f and f.desdeNivel))
    local niveles = {}
    for _, s in ipairs(f and f.instructor or {}) do niveles[s.l] = (niveles[s.l] or 0) + 1 end
    REVISA(niveles[22] == 2 and niveles[24] == 1 and not niveles[20], "lo nuevo no es de los niveles 22 a 24")
    REVISA(N.DatosPersonaje("inicio").nivelVisto == 24, "no anotó el nivel que vio")
  end)
  RUN_TIMERS(2)
end)

PASO("C37: el último festejo sigue tras un /reload (una hora)", function()
  local Nv = MI.Nivel
  REVISA(Nv.Guardar and Nv.Recuperar, "el festejo no se guarda")
  if not Nv.Guardar then return end
  REVISA(Nv.Guardar(), "no guardó el último festejo")
  local g = N.DatosPersonaje("inicio").ultimoFestejo
  REVISA(type(g) == "table" and g.nivel == 24 and type(g.instructor) == "table", "lo guardado no trae el nivel o el instructor")
  -- Como si fuera otra sesión: el 25 no está en la memoria.
  g.nivel = 25
  REVISA(Nv.Recuperar() and Nv.Festejo(25), "tras el /reload no volvió el festejo")
  REVISA(Nv.Abrir(25), "/alfa nivel no abre el festejo recuperado")
  local v = Nv.Ventana()
  if v then v:Hide() end
  -- De hace más de una hora, no.
  Nv.Guardar()
  g = N.DatosPersonaje("inicio").ultimoFestejo
  g.nivel, g.t = 26, g.t - 4000
  REVISA(not Nv.Recuperar() and N.DatosPersonaje("inicio").ultimoFestejo == nil, "volvió un festejo de hace más de una hora")
end)

PASO("R26: «Te quedan N misiones aquí» y «Aquí todo es gris»", function()
  local Pt = MI.ParaTi
  REVISA(Pt.Aqui, "«Para ti ahora» no mira lo que te queda aquí")
  if not Pt.Aqui then return end
  local niveles = { 10, 3, 10 }
  local Q = {
    GetNumQuestLogEntries = function() return 5 end,
    GetInfo = function(i)
      if i == 1 then return { isHeader = true, title = "Durotar" } end
      if i == 2 then return { questID = 1, level = niveles[1] } end
      if i == 3 then return { questID = 2, level = niveles[2] } end
      if i == 4 then return { isHeader = true, title = "Otra zona" } end
      return { questID = 3, level = niveles[3] }
    end,
    IsComplete = function() return false end,
  }
  con(C_QuestLog, Q, function()
    con(_G, { UnitLevel = function() return 12 end }, function()
      Pt.OlvidarAqui()
      local x = Pt.Aqui()
      REVISA(x and x.zona == "Durotar" and x.verdes == 1 and x.grises == 1, "no contó bien las de esta zona")
      local hay
      for _, t in ipairs(Pt.Tarjetas()) do if t.clave == "aqui" then hay = t end end
      REVISA(hay and hay.titulo and hay.titulo:find("1", 1, true), "no salió «Te queda 1 misión aquí»")
      niveles[1] = 4
      Pt.OlvidarAqui()
      x = Pt.Aqui()
      REVISA(x and x.verdes == 0 and x.grises == 2, "todo gris no se notó")
      hay = nil
      for _, t in ipairs(Pt.Tarjetas()) do if t.clave == "aqui" then hay = t end end
      REVISA(hay and hay.tono == "aviso", "no salió «Aquí todo es gris»")
    end)
  end)
  Pt.OlvidarAqui()
end)

PASO("U42: «Tus avisos» de Hoy es un enlace", function()
  N.Set("inicio", "verAjustes", nil)
  N.Abrir("dia") -- (1.5.9: lo de Hoy vive en «Cómo voy»)
  TIEMPO(1)
  local P = MI.Pagina
  local b = P and P.ajustes
  REVISA(b and b.Enlace, "«Tus avisos» no tiene su enlace")
  if not (b and b.Enlace) then return end
  REVISA(b.Enlace:IsShown() and not b.Seccion:IsShown() and not b.Nota:IsShown(), "plegado, «Tus avisos» sigue con su título y su párrafo")
  N.Set("inicio", "verAjustes", true)
  TIEMPO(1)
  REVISA(not b.Enlace:IsShown() and b.Seccion:IsShown(), "abierto, el enlace no se fue")
  N.Set("inicio", "verAjustes", nil)
  if N.CerrarVentana then N.CerrarVentana() end
end)

---------------------------------------------------------------------------
-- Comercio
---------------------------------------------------------------------------
PASO("O47: los precios en cadena (lo de antes se lee igual) y poda de 30 días", function()
  REVISA(Co.LeerPrecio and Co.EscribirPrecio, "los precios no son cadenas")
  if not Co.LeerPrecio then return end
  local r = Co.Reino()
  Co.Anotar(5001, 100, 3, 2)
  REVISA(type(r.p[5001]) == "string", "un precio nuevo se guardó como tabla")
  REVISA(Co.PrecioSubasta(5001) == 100, "el precio en cadena no se lee")
  r.p[5002] = { 50, Co.Ahora(), 2, 1 }
  local p, _, _, fuente = Co.PrecioSubasta(5002)
  REVISA(p == 50 and fuente == "alfa", "el precio de antes (tabla) ya no se lee")
  r.p[5003] = Co.EscribirPrecio(70, Co.Ahora() - 31 * 86400, 1, 2)
  Co.Podar()
  REVISA(type(r.p[5002]) == "string", "la poda no pasó lo de antes a cadena")
  REVISA(r.p[5003] == nil, "un precio de hace 31 días sigue")
end)

PASO("C58: el costo de N con las 10 subastas más baratas", function()
  REVISA(Co.AnotarEscalera and Co.CostoDeN, "no hay costo de N")
  if not Co.CostoDeN then return end
  Co.Anotar(6001, 90, 17, 2)
  Co.AnotarEscalera(6001, { { 100, 5 }, { 120, 10 }, { 90, 2 } })
  local e = Co.Escalera(6001)
  REVISA(#e == 3 and e[1][1] == 90, "la escalera no quedó ordenada")
  REVISA(Co.CostoDeN(6001, 10) == 2 * 90 + 5 * 100 + 3 * 120, "el costo de 10 no sube la escalera: " .. tostring(Co.CostoDeN(6001, 10)))
  Co.Datos().comprar[6001] = 110
  REVISA(Co.CostoDeN(6001, 10) == 2 * 90 + 5 * 100 + 3 * 110, "con el comerciante más barato que la subasta no lo usó")
  Co.Datos().comprar[6001] = nil
end)

PASO("O48: el recetario sin nombres (los da el juego)", function()
  REVISA(Co.CompactarCatalogo and Co.NombreReceta, "el recetario sigue guardando nombres")
  if not Co.CompactarCatalogo then return end
  local d = N.Datos("comercio")
  d.catalogo = d.catalogo or {}
  d.catalogo[164] = { [33001] = { n = "Hacha de prueba", o = 44001, q = 1, r = { 2840, 4 }, g = 100 } }
  REVISA(Co.CompactarCatalogo() >= 1 and d.catalogo[164][33001].n == nil, "no quitó el nombre guardado")
  con(_G, { GetSpellInfo = function(id) if id == 33001 then return "Hacha del juego" end end }, function()
    local lista = Co.CatalogoDe(164)
    REVISA(lista[1] and lista[1].n == "Hacha del juego", "el nombre no viene del juego: " .. tostring(lista[1] and lista[1].n))
  end)
  d.catalogo[164] = nil
end)

PASO("R43: el comerciante más cercano que vende lo tuyo, con «Llévame»", function()
  local Rp = Co.Reponer
  REVISA(Rp.MasCerca and Rp.AnotarDonde and Rp.Llevar, "«Siempre a la mano» no sabe quién vende lo tuyo")
  if not Rp.MasCerca then return end
  local pd = Co.Datos()
  local antesC, antesP = pd.comerciantes, pd.comerciantesPos
  pd.comerciantes = { "Lejana (Durotar)", "Cercana (Durotar)" }
  pd.comerciantesPos = { { 1411, 10, 10 }, { 1411, 50, 52 } }
  pd.comprarDe[7001] = 2
  Rp.Poner(7001, 20)
  con(_G, { GetMerchantNumItems = function() return 1 end, GetMerchantItemID = function() return 7001 end }, function()
    Rp.AnotarDonde()
  end)
  N.DatosPersonaje("comercio").reponerDonde[7001] = { 2, 1 }
  con(N.Viaje, { Estimar = function(_, h) return (h and h.x == 50) and 40 or 400 end }, function()
    local c = Rp.MasCerca(7001)
    REVISA(c and c.nombre == "Cercana (Durotar)" and c.seg == 40, "no eligió la más cercana: " .. tostring(c and c.nombre))
    local e, c2 = Rp.MasCercaDeLoQueFalta()
    REVISA(e and e.id == 7001 and c2, "no dice dónde reponer lo que falta")
    REVISA(Rp.Llevar(c), "«Llévame» no puso la flecha")
    local t = N.Viaje.DestinoActual()
    REVISA(t and math.abs((t.x or 0) - 50) < 0.5, "la flecha no va a la comerciante")
  end)
  if N.Viaje.Soltar then N.Viaje.Soltar() end
  Rp.Quitar(7001)
  pd.comerciantes, pd.comerciantesPos, pd.comprarDe[7001] = antesC, antesP, nil
end)

PASO("U65 y U26: vender los grises en combate espera; luego «Ver lo que vendí» y «Recomprar»", function()
  local Gr = Co.Grises
  REVISA(Gr.Vendido and Gr.Recomprar and Gr.VerVendido, "tras vender no se puede ver ni recomprar")
  if not Gr.Recomprar then return end
  local vendidos, recomprados, avisos = {}, {}, {}
  local combate = true
  local aviso = K.Aviso
  local CA = rawget(_G, "AlfaComodidades")
  local stubs = {
    MerchantFrame = { IsShown = function() return true end },
    InCombatLockdown = function() return combate end,
    GetNumBuybackItems = function() return 1 end,
    GetBuybackItemLink = function() return "|cff9d9d9d|Hitem:2589::::::::|h[Lino]|h|r" end,
    GetBuybackItemInfo = function() return "Lino", 1, 15, 3 end,
    BuybackItem = function(i) recomprados[#recomprados + 1] = i end,
    GetMoney = function() return 100000 end,
  }
  con(_G, stubs, function()
    con(C_Container, {
      GetContainerNumSlots = function(b) return b == 0 and 1 or 0 end,
      UseContainerItem = function(b, s) vendidos[#vendidos + 1] = b .. ":" .. s end,
    }, function()
      con(CA or {}, { BasuraEn = function(b, s) if b == 0 and s == 1 and #vendidos == 0 then return 2589, 3, 5 end return nil end }, function()
        con(K, { Aviso = function(o) avisos[#avisos + 1] = o return aviso(o) end }, function()
          REVISA(Gr.Hacer(false) == false and #vendidos == 0, "en combate vendió (o no esperó)")
          combate = false
          FIRE_EVENT("PLAYER_REGEN_ENABLED")
          TIEMPO(2)
          REVISA(#vendidos == 1, "al terminar la pelea no vendió lo que quedó en espera")
          -- 1.5.6 (L1/N10): la venta es la única de Alfa: su línea del chat trae «[Ver lo que vendí]»
          -- (un clic: lo vendido con «Recomprar»).
          local e0 = Gr.ultimo
          local linea = CA and CA.LineaVenta and e0 and CA.LineaVenta(e0) or ""
          REVISA(linea:find("addon:alfavendido:", 1, true) ~= nil, "el resumen de la venta no trae «Ver lo que vendí» y «Recomprar»")
          Gr.VerVendido(e0) -- la ventana: sin errores
          local d = rawget(_G, "AlfaKitVelo")
          if d and d.Hide then d:Hide() end
          local e = Gr.ultimo
          REVISA(e and #e.lista == 1 and Gr.Vendido(e):find("×3", 1, true), "lo vendido no se anotó con su cantidad")
          REVISA(Gr.Recomprar(e) == 1 and #recomprados == 1, "«Recomprar» no lo recompró")
        end)
      end)
    end)
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(20) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
