-- Prueba de la 1.4.3, área «manada»: La Jauría y lo social de Comodidades.
--
-- Del plan (docs/PLAN-1.4.3.md), una prueba por mejora; con el código de la
-- 1.4.2 todas fallan (nada de esto existía, o el molde roto no se anotaba):
--    2. ERR_FRIEND_ONLINE_SS roto o ausente: la línea del juego tal cual y una nota en /alfa errores.
--   16. Nada de lo social en una banda ni en un combate grande (conexiones, vigilar, la Red).
--   17. Un solo oído para CHAT_MSG_SYSTEM (N.AlSistema): un oyente roto no corta a los demás.
--   61. El calendario: citas de cada semana, «Recuérdamela», el recordatorio espera al fin de la pelea.
--   62. Buscar grupo con papel y nivel: la tarjeta solo si es para ti; «me apunto» con tu papel.
--   63. Encargos: «¿quién me hace esto?» y quien tiene la receta contesta.
--   64. Hazañas de la manada (no son las insignias de personas).
--   65. Mentor: «Busco mentor» y «Quiero ser mentor».
--   66. Ignorados de la manada: solo nombres, solo pedidos, nunca nada solo.
--   67. Con quién cazaste: tu nota y tus estrellas.
--   68. Nadie se queda atrás: cayó lejos / se quedó atrás.
--   69. El aniversario: tu primera caza con alguien y el cumpleaños de tu personaje.
--   70. La manada esta semana: raros, jefes y niveles.
PRUEBA_AREA("1.4.3 manada")

ERR_FRIEND_ONLINE_SS = "|Hplayer:%s|h[%s]|h se ha conectado."
local ANA = { connected = true, name = "Ana", className = "Guerrera", level = 42, area = "Durotar", notes = "", guid = "Player-1-A" }
local IGNORADOS, AGREGADOS = { "Molesto", "Spammer-Reino" }, {}
C_FriendList = {
  GetFriendInfo = function(n) if n == "Ana" then return ANA end end,
  IsFriend = function(g) return g == "Player-1-A" end,
  GetNumFriends = function() return 1 end,
  GetFriendInfoByIndex = function(i) if i == 1 then return ANA end end,
  GetNumIgnores = function() return #IGNORADOS end,
  GetIgnoreName = function(i) return IGNORADOS[i] end,
  IsIgnored = function(n) for _, x in ipairs(IGNORADOS) do if x == n then return true end end return false end,
  AddIgnore = function(n) AGREGADOS[#AGREGADOS + 1] = n IGNORADOS[#IGNORADOS + 1] = n return true end,
}
function IsInGuild() return true end
function GetNumGuildMembers() return 0 end

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
local CO = NS_OF("Alfa_Comodidades")
local MN = NS_OF("Alfa_Manada")
local R, U = MN.Red, MN.U

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e) end
end

-- La Red: lo que sale y los avisos (como prueba_130).
local salidos, avisos = {}, {}
local function conRed(fn)
  R.Escuchar()
  local via, envio, av = R.Via, C_ChatInfo.SendAddonMessage, K.Aviso
  R.Via = function() return "hermandad" end
  C_ChatInfo.SendAddonMessage = function(_, t, c, d) salidos[#salidos + 1] = { (t:gsub("|~[HA]$", ""):gsub("|%^%d+$", "")), c, d } end
  K.Aviso = function(o) avisos[#avisos + 1] = o return {} end
  local ok, e = pcall(fn)
  R.Via, C_ChatInfo.SendAddonMessage, K.Aviso = via, envio, av
  if not ok then error(e) end
end
local function vaciarCola() for _ = 1, 60 do FIRE(R.motor, "OnUpdate", 0.2) end end
local function llega(texto, quien, canal) FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", texto .. "|~H", canal or "GUILD", quien) end
local function salio(patron, canal)
  for _, m in ipairs(salidos) do if m[1]:find(patron) and (not canal or m[2] == canal) then return m end end
  return nil
end
local function aviso(trozo)
  for i = #avisos, 1, -1 do
    local o = avisos[i]
    if tostring(o.titulo or ""):find(trozo, 1, true) or tostring(o.texto or ""):find(trozo, 1, true) then return o end
  end
  return nil
end
local function limpiar() salidos, avisos = {}, {} end
-- Los avisos de La Jauría no se repiten en 2 min: cada paso empieza sin memoria.
local function sinMemoria() local d = U.AvisosDados and U.AvisosDados() if d then for k in pairs(d) do d[k] = nil end end end

PASO("2. «Quién se conecta» con el texto del juego roto o ausente", function()
  local Co, Vi = CO.Conexiones, MN.Vigilar
  REVISA(N.MoldeSistema, "no existe N.MoldeSistema (Núcleo, Sistema.lua)")
  local linea = "|Hplayer:Ana|h[Ana]|h se ha conectado."
  -- Con el texto bueno, como siempre.
  local _, bien = Co.Filtro(nil, "CHAT_MSG_SYSTEM", linea)
  REVISA(type(bien) == "string" and bien:find("Guerrera 42", 1, true), "con el texto del juego bueno ya no dice clase y nivel: " .. tostring(bien))
  if N.BorrarErrores then N.BorrarErrores() end
  -- El juego cambió el texto y ya no trae el nombre.
  ERR_FRIEND_ONLINE_SS = "Un amigo se ha conectado."
  local ok, sigue, nuevo = pcall(Co.Filtro, nil, "CHAT_MSG_SYSTEM", linea)
  REVISA(ok and sigue == false and nuevo == nil, "con el texto cambiado, la línea no salió tal cual: " .. tostring(nuevo))
  REVISA(Vi.Nombre(linea) == nil, "«Avisarme» leyó un nombre con el molde roto")
  local hay = false
  for _, e in ipairs(N.Errores and N.Errores() or {}) do if tostring(e.msg):find("ERR_FRIEND_ONLINE_SS", 1, true) then hay = true end end
  REVISA(hay, "el texto cambiado no se anotó en /alfa errores")
  -- No existe en este cliente.
  ERR_FRIEND_ONLINE_SS = nil
  local ok2, sigue2, nuevo2 = pcall(Co.Filtro, nil, "CHAT_MSG_SYSTEM", linea)
  REVISA(ok2 and sigue2 == false and nuevo2 == nil, "sin el texto del juego, la línea no salió tal cual")
  local n = 0
  for _, e in ipairs(N.Errores and N.Errores() or {}) do if tostring(e.msg):find("ERR_FRIEND_ONLINE_SS", 1, true) then n = n + 1 end end
  REVISA(n == 2, "lo raro no se anotó una vez por caso (" .. n .. ")")
  ERR_FRIEND_ONLINE_SS = "|Hplayer:%s|h[%s]|h se ha conectado."
  local _, otra = Co.Filtro(nil, "CHAT_MSG_SYSTEM", linea)
  REVISA(type(otra) == "string" and otra:find("Guerrera 42", 1, true), "al volver el texto bueno no se recuperó")
end)

PASO("17. un solo oído para las líneas del sistema", function()
  REVISA(type(N.AlSistema) == "function" and type(N.QuitarSistema) == "function", "no existe N.AlSistema / N.QuitarSistema")
  if MN.Red.Silenciar then MN.Red.Silenciar("Nadie", 1) end -- (la Red se apunta al primer susurro oculto)
  local oyen = {}
  for _, c in ipairs(N.SistemaOyentes and N.SistemaOyentes() or {}) do oyen[c] = true end
  for _, c in ipairs({ "manada.vigilar", "manada.red", "manada.bienvenida" }) do
    REVISA(oyen[c], c .. " no escucha por el oído único")
  end
  -- Un oyente roto no corta a los demás.
  local oido
  N.AlSistema("prueba.rota", function() error("me rompí") end)
  N.AlSistema("prueba.buena", function(msg) oido = msg end)
  local antes = #ERRORS
  FIRE_EVENT("CHAT_MSG_SYSTEM", "Has descubierto Durotar.")
  REVISA(oido == "Has descubierto Durotar.", "un oyente roto cortó a los demás")
  for i = #ERRORS, antes + 1, -1 do if tostring(ERRORS[i]):find("me rompí", 1, true) then table.remove(ERRORS, i) end end
  N.QuitarSistema("prueba.rota") N.QuitarSistema("prueba.buena")
  oido = nil
  FIRE_EVENT("CHAT_MSG_SYSTEM", "otra")
  REVISA(oido == nil, "N.QuitarSistema no lo quitó")
  -- «Avisarme cuando se conecte» llega por el oído único.
  sinMemoria()
  conRed(function()
    limpiar()
    MN.Vigilar.Poner("Ana", true)
    FIRE_EVENT("CHAT_MSG_SYSTEM", "|Hplayer:Ana|h[Ana]|h se ha conectado.")
    REVISA(aviso("Ana se conectó"), "«Avisarme» no avisó por el oído único")
  end)
end)

PASO("16. nada social en una banda ni en un combate grande", function()
  local Co, Vi = CO.Conexiones, MN.Vigilar
  REVISA(N.SocialEnPausa, "no existe N.SocialEnPausa")
  con(_G, { IsInRaid = function() return true end }, function()
    REVISA(N.SocialEnPausa() == true, "en una banda no está en pausa")
    local _, linea = Co.Filtro(nil, "CHAT_MSG_SYSTEM", "|Hplayer:Ana|h[Ana]|h se ha conectado.")
    REVISA(linea == nil, "en una banda, «Quién se conecta» siguió leyendo la lista")
  end)
  con(_G, { InCombatLockdown = function() return true end, IsInGroup = function() return true end }, function()
    REVISA(N.SocialEnPausa() == true, "en combate con tu grupo no está en pausa")
  end)
  con(_G, { InCombatLockdown = function() return true end, IsInGroup = function() return false end, IsInInstance = function() return false end }, function()
    REVISA(not N.SocialEnPausa(), "peleando solo, en el mundo, se puso en pausa")
  end)
  -- Vigilar: en la pausa se guarda y sale con calma.
  sinMemoria()
  conRed(function()
    limpiar()
    Vi.Poner("Beto", true)
    con(_G, { IsInRaid = function() return true end }, function()
      Vi.AlSistema("|Hplayer:Beto|h[Beto]|h se ha conectado.")
      REVISA(not aviso("se conectó"), "en una banda salió el aviso de «Avisarme»")
      REVISA(Vi.DecirEsperando() == 0, "en la banda dijo lo que esperaba")
    end)
    REVISA(Vi.DecirEsperando() == 1 and aviso("mientras peleabas"), "con calma no dijo quién se conectó en la pausa")
    -- La Red: la cola espera en la banda y sale después.
    limpiar()
    con(_G, { IsInRaid = function() return true end }, function()
      R.EnviarHermandad("prueba", "1b|?")
      vaciarCola()
      REVISA(not salio("^1b|%?"), "en una banda salió un mensaje de la Red")
    end)
    TIEMPO(3)
    vaciarCola()
    REVISA(salio("^1b|%?"), "con calma, lo que esperaba en la cola no salió")
  end)
end)

PASO("61. el calendario: cada semana, «Recuérdamela» y la pelea", function()
  local Ci = MN.Cita
  sinMemoria()
  conRed(function()
    limpiar()
    local t = U.Reloj()
    local ok = Ci.Proponer("Minas de la Muerte", t + 3600, true)
    REVISA(ok, "no se pudo proponer una cita de cada semana")
    local mia
    for _, c in ipairs(Ci.Lista()) do if c.mia and c.que == "Minas de la Muerte" then mia = c end end
    REVISA(mia and mia.semanal, "la cita no quedó como «cada semana»")
    if mia then
      mia.cuando = t - 2 * 3600 -- ya pasó
      vaciarCola() limpiar()
      local vuelta
      for _, c in ipairs(Ci.Lista()) do if c.mia and c.que == "Minas de la Muerte" then vuelta = c end end
      REVISA(vuelta and vuelta.cuando > t and vuelta.cuando - (t - 2 * 3600) == 7 * 86400, "la cita de cada semana no volvió sola a la semana siguiente")
      vaciarCola()
      REVISA(salio("^1C|%d+|%d+|Minas de la Muerte$", "GUILD"), "la cita de la semana que viene no se le avisó a la manada")
      Ci.Quitar(vuelta and vuelta.llave or "")
    end
    local que, cuando, semanal = Ci.Leer("semanal mañana 21:30 Minas")
    REVISA(que == "Minas" and cuando and semanal == true, "/alfa cita semanal ... no se entiende")
    -- La de otro lobo: «Recuérdamela».
    limpiar()
    llega(("1C|5|%d|Raid de la noche"):format(t + 600), "Beto Ruiz")
    local a = aviso("propone una cita")
    REVISA(a and a.acciones and a.acciones[1] and a.acciones[1].texto == "Recuérdamela", "la cita de otro lobo no trae «Recuérdamela»")
    if a and a.acciones and a.acciones[1] then a.acciones[1].alClic() end
    con(_G, { InCombatLockdown = function() return true end }, function()
      REVISA(Ci.Recordar() == 0, "peleando, el recordatorio no esperó")
    end)
    REVISA(Ci.Recordar() == 1 and aviso("Tu cita con la manada"), "«Recuérdamela» no recordó la cita de otro lobo")
  end)
end)

PASO("62. buscar grupo con papel y nivel", function()
  local Tb = MN.Tablon
  sinMemoria()
  MN.Ficha.DeMiHermandad = function() return true end
  conRed(function()
    limpiar()
    A.Set("manada.papel", "s")
    REVISA(Tb.MiPapel() == "s", "el papel elegido no manda")
    A.Set("manada.papel", "")
    REVISA(Tb.MiPapel() == "td", "un guerrero no sale como tanque o daño según su clase")
    A.Set("manada.papel", "s")
    -- Llegan anuncios (tú: nivel 23, sanador).
    llega("1b|m|22|0|Minas, falta tanque|t|18-26", "Ana Smith")
    REVISA(not aviso("Ana Smith busca grupo"), "salió la tarjeta de un anuncio que busca tanque (eres sanador)")
    llega("1b|m|22|0|Minas, falta sanador|s|18-26", "Beto Ruiz")
    REVISA(aviso("Beto Ruiz busca grupo"), "no salió la tarjeta de un anuncio que busca sanador")
    llega("1b|m|45|0|Ulduman|s|41-49", "Caro Vega")
    REVISA(not aviso("Caro Vega busca grupo"), "salió la tarjeta de un anuncio fuera de tu nivel")
    llega("1b|m|22|0|De un Alfa viejo", "Dani Paz")
    REVISA(aviso("Dani Paz busca grupo"), "un anuncio de un Alfa viejo (sin papel) dejó de salir")
    local beto
    for _, x in ipairs(Tb.Lista()) do if x.nombre == "Beto Ruiz" then beto = x end end
    REVISA(beto and beto.min == 18 and beto.max == 26 and Tb.Dato(beto):find("Busca: sanador", 1, true), "la página no dice a quién busca ni los niveles: " .. tostring(beto and Tb.Dato(beto)))
    limpiar()
    Tb.MeApunto(beto)
    vaciarCola()
    REVISA(salio("^1b|s|s|23$", "WHISPER"), "«Me apunto» no llevó tu papel y tu nivel")
    -- Tu anuncio.
    limpiar()
    local ok = Tb.Poner("m", "Minas, falta sanador", { busca = "s" })
    vaciarCola()
    REVISA(ok and salio("^1b|m|23|%d+|Minas, falta sanador|s|19%-27$", "GUILD"), "tu anuncio no lleva a quién buscas y los niveles")
    llega("1b|s|t|24", "Eli Gil", "WHISPER")
    local a = aviso("Eli Gil se apunta")
    REVISA(a and a.titulo:find("tanque", 1, true) and a.titulo:find("nivel 24", 1, true), "quien se apunta no llega con su papel y nivel: " .. tostring(a and a.titulo))
    Tb.Quitar()
    A.Set("manada.papel", "")
  end)
end)

PASO("63. encargos: «¿quién me hace esto?»", function()
  local En = MN.Encargos
  REVISA(En, "no existe Encargos.lua")
  if not En then return end
  sinMemoria()
  local com = N.Datos("comercio")
  com.recetas = { ["Lobato-Forever"] = { nombre = "Lobato", rk = "Forever", r = { [3915] = { o = 2580, n = "Capa de lino" } } } }
  conRed(function()
    limpiar()
    llega("1e|?|7|capa", "Ana Smith")
    vaciarCola()
    REVISA(salio("^1e|s|7|2580|Capa de lino|Lobato$", "WHISPER"), "quien tiene la receta no contestó")
    REVISA(aviso("Ana Smith busca quién le haga"), "a quien sabe hacerlo no le salió la tarjeta del encargo")
    limpiar()
    llega("1e|?|8|botas", "Beto Ruiz")
    vaciarCola()
    REVISA(not salio("^1e|s|8"), "contestó sin tener la receta")
    REVISA(#En.Pedidos() == 2, "los encargos de la manada no se ven en la página")
    -- Tú preguntas.
    limpiar()
    REVISA(En.Preguntar("botas de cuero"), "no se pudo preguntar")
    vaciarCola()
    local m = salio("^1e|%?|%d+|botas de cuero$", "GUILD")
    REVISA(m, "tu encargo no salió por la hermandad")
    local cid = m and m[1]:match("^1e|%?|(%d+)|")
    llega(("1e|s|%s|2307|Botas de cuero fino|Beto"):format(cid or "0"), "Beto Ruiz", "WHISPER")
    local r = En.Respuestas()[1]
    REVISA(r and r.nombre == "Beto Ruiz" and r.receta == "Botas de cuero fino", "no se vio quién sabe hacerlo")
    REVISA(aviso("Beto Ruiz sabe hacerlo"), "no avisó quién sabe hacerlo")
    -- Con el enlace del objeto.
    limpiar()
    TIEMPO(20)
    REVISA(En.Preguntar("|cffffffff|Hitem:2580::::::::|h[Capa de lino]|h|r"), "no se pudo preguntar con un enlace")
    vaciarCola()
    REVISA(salio("^1e|%?|%d+|i:2580:Capa de lino$", "GUILD"), "el enlace no viajó como id del objeto")
  end)
end)

PASO("64. hazañas de la manada (no son las insignias de personas)", function()
  local Hz = MN.Hazanas
  REVISA(Hz, "no existe Hazanas.lua")
  if not Hz then return end
  sinMemoria()
  conRed(function()
    limpiar()
    con(_G, { IsInGroup = function() return true end, UnitExists = function(u) return u == "party1" or u == "player" end,
      UnitIsInMyGuild = function(u) return u == "party1" end }, function()
      FIRE_EVENT("ENCOUNTER_END", 1443, "Jefe Malo", 1, 5, 1)
      for _ = 1, 100 do FIRE_EVENT("QUEST_TURNED_IN", 1, 0, 0) end
    end)
    local hechas = {}
    for _, h in ipairs(Hz.Lista()) do if h.hecha then hechas[h.clave] = true end end
    REVISA(hechas.jefe, "el primer jefe con tu hermandad no ganó su hazaña")
    REVISA(hechas.misiones, "cien misiones en grupo no ganaron su hazaña")
    REVISA(aviso("Hazaña de la manada"), "la hazaña no se festejó")
    -- Una vez: no se festeja otra vez.
    limpiar()
    con(_G, { IsInGroup = function() return true end, UnitExists = function(u) return u == "party1" end, UnitIsInMyGuild = function() return true end }, function()
      FIRE_EVENT("ENCOUNTER_END", 1444, "Otro jefe", 1, 5, 1)
    end)
    REVISA(not aviso("Primer jefe juntos"), "la hazaña se festejó dos veces")
    -- Las insignias de personas siguen siendo otra cosa: nadie gana una por jugar.
    REVISA(MN.Insignias.De("Lobato") == nil, "una hazaña dio una insignia de persona")
  end)
end)

PASO("65. mentor: «Busco mentor» y «Quiero ser mentor»", function()
  local Me = MN.Mentor
  sinMemoria()
  conRed(function()
    -- Quien empieza.
    limpiar()
    con(_G, { UnitLevel = function() return 12 end }, function()
      REVISA(Me.BuscarMentor(), "no se pudo pedir mentor")
      vaciarCola()
      REVISA(salio("^1a|q|12$", "GUILD"), "«Busco mentor» no salió por la hermandad")
      llega("1a|v|60", "Viejo Lobo", "WHISPER")
      REVISA(#Me.Voluntarios() == 1 and aviso("Viejo Lobo quiere echarte la mano"), "no se vio quién quiere ser tu mentor")
    end)
    -- Quien ayuda (nivel 60, con «Quiero ser mentor»).
    limpiar()
    con(_G, { UnitLevel = function() return 60 end }, function()
      llega("1a|q|14", "Nuevo Lobo")
      REVISA(not aviso("Nuevo Lobo busca mentor"), "sin «Quiero ser mentor» te avisó")
      A.Set("manada.mentorAyudo", true)
      llega("1a|q|15", "Otro Nuevo")
      local a = aviso("Otro Nuevo busca mentor")
      REVISA(a and a.accion and a.accion.texto == "Adoptar", "con «Quiero ser mentor» no salió «Adoptar»")
      RUN_TIMERS(10)
      vaciarCola()
      REVISA(salio("^1a|v|60$", "WHISPER"), "no le contestaste que quieres ayudarle")
      local c = Me.Candidatos()[1]
      REVISA(c and c.pidio and c.nombre == "Otro Nuevo", "quien pidió mentor no sale primero en los candidatos")
      limpiar()
      if a and a.accion then a.accion.alClic() end
      vaciarCola()
      REVISA(salio("^1a|p|60$", "WHISPER"), "«Adoptar» no le propuso ser su mentor")
      A.Set("manada.mentorAyudo", false)
    end)
  end)
end)

PASO("66. ignorados de la manada: solo nombres y tú decides", function()
  local Ig = MN.Ignorados
  REVISA(Ig, "no existe Ignorados.lua")
  if not Ig then return end
  REVISA(A.Get("manada.ignoradosCompartir") == false, "compartir tus ignorados no viene apagado de fábrica")
  conRed(function()
    limpiar()
    llega("1z|?", "Ana Smith")
    RUN_TIMERS(10) vaciarCola()
    REVISA(not salio("^1z|l"), "sin permiso, compartió tu lista de ignorados")
    A.Set("manada.ignoradosCompartir", true)
    llega("1z|?", "Beto Ruiz")
    RUN_TIMERS(10) vaciarCola()
    REVISA(salio("^1z|l|Molesto,Spammer%-Reino$", "WHISPER"), "con permiso, no le pasó los nombres a quien pidió")
    A.Set("manada.ignoradosCompartir", false)
    -- Tú pides.
    limpiar()
    REVISA(Ig.Pedir(), "no se pudo pedir la lista")
    vaciarCola()
    REVISA(salio("^1z|%?$", "GUILD"), "el pedido no salió por la hermandad")
    llega("1z|l|Troll,Pesado,mal|nombre", "Beto Ruiz", "WHISPER")
    llega("1z|l|Troll", "Caro Vega", "WHISPER")
    local l = Ig.Lista()
    REVISA(l[1] and l[1].nombre == "Troll" and l[1].veces == 2, "no se juntó a quién ignora la manada")
    REVISA(#AGREGADOS == 0, "Alfa ignoró a alguien solo")
    REVISA(Ig.Ignorar("Troll") and AGREGADOS[1] == "Troll", "«Ignorar» no lo agregó a tu lista del juego")
    REVISA(Ig.Abrir() and Ig.Visible(), "la ventana «Ignorados de la manada» no abrió")
    Ig.Ventana():Hide()
  end)
end)

PASO("67. con quién cazaste: tu nota y tus estrellas", function()
  local Cp = MN.Companeros
  REVISA(Cp.Nota("Ana", "buen tanque, paciente") and Cp.Estrellas("Ana", 4), "no se guardó la nota o las estrellas")
  local x = Cp.De("Ana")
  REVISA(x and x.nota == "buen tanque, paciente" and x.estrellas == 4, "la nota o las estrellas no quedaron")
  local t
  for _, c in ipairs(Cp.Tarjetas()) do if c.texto and c.texto:find("buen tanque", 1, true) then t = c end end
  REVISA(t and t.titulo:find("icon%-rare"), "la tarjeta no muestra tu nota y tus estrellas")
  -- Con nota no se olvida con los días.
  x.t = (time() or 0) - 100 * 86400
  Cp.Podar()
  REVISA(Cp.De("Ana") ~= nil, "a quien le pusiste nota se le olvidó con los días")
  REVISA(Cp.Abrir(), "la ventana no abrió")
  Cp.Elegir("Ana")
  REVISA(Cp.Elegido() == "Ana", "clic en la tarjeta no eligió a la persona")
  Cp.Ventana():Hide()
end)

PASO("68. nadie se queda atrás", function()
  local Rz = MN.Rezagados
  REVISA(Rz, "no existe Rezagados.lua")
  if not Rz then return end
  sinMemoria()
  Rz.Olvidar()
  AlfaNucleo.PonerAjuste("manada.rezagados", true) -- (1.5.9: de fábrica, apagado)
  conRed(function()
    limpiar()
    local antes = { U.PosUnidad, U.Distancia, U.MiPosicion, U.EnInstancia }
    U.PosUnidad = function() return 1411, 40, 40 end
    U.Distancia = function() return 250 end
    U.MiPosicion = function() return 1411, 50, 50 end
    U.EnInstancia = function() return false end
    local muerto = true
    local ok, e = pcall(function()
      con(_G, { IsInGroup = function() return true end, IsInRaid = function() return false end,
        UnitExists = function(u) return u == "party1" end, UnitName = function(u) if u == "party1" then return "Ana" end return "Lobato" end,
        UnitIsDeadOrGhost = function() return muerto end, UnitIsConnected = function() return true end }, function()
        con(_G, { InCombatLockdown = function() return true end }, function()
          REVISA(Rz.Revisar() == 0, "avisó en plena pelea")
        end)
        REVISA(Rz.Revisar() == 1 and aviso("Ana cayó lejos"), "no avisó que Ana cayó lejos")
        local a = aviso("Ana cayó lejos")
        REVISA(a and a.accion and a.accion.texto == "Llévame", "el aviso no trae «Llévame»")
        REVISA(Rz.Revisar() == 0, "avisó dos veces seguidas")
        muerto = false
        Rz.Revisar()
        TIEMPO(Rz.ATRAS_SEG + 1)
        Rz.Revisar()
        REVISA(aviso("Ana se quedó atrás"), "no avisó que Ana se quedó atrás")
      end)
      con(_G, { IsInGroup = function() return true end, IsInRaid = function() return true end }, function()
        REVISA(Rz.Revisar() == 0, "en una banda avisó")
      end)
    end)
    U.PosUnidad, U.Distancia, U.MiPosicion, U.EnInstancia = antes[1], antes[2], antes[3], antes[4]
    if not ok then error(e) end
  end)
end)

PASO("69. el aniversario: tu primera caza y el cumpleaños de tu personaje", function()
  local Cp, Lo = MN.Companeros, MN.Logros
  sinMemoria()
  local hoy = os.date("*t", time())
  local hace = time({ year = hoy.year - 1, month = hoy.month, day = hoy.day, hour = 12 })
  N.Datos("manada").primeraCaza = nil
  N.Datos("manada").aniversarioDicho = nil
  REVISA(Cp.AnotarPrimera("caro vega", "Caro Vega", hace), "no se anotó la primera caza")
  local l = Cp.Aniversarios()
  REVISA(l[1] and l[1].nombre == "Caro Vega" and l[1].anios == 1, "no se encontró el aniversario de hoy")
  conRed(function()
    limpiar()
    REVISA(Cp.DecirAniversarios(), "no se dijo el aniversario")
    REVISA(aviso("Hoy hace un año que cazaste por primera vez con Caro Vega"), "el aviso del aniversario no dice con quién")
    REVISA(Cp.DecirAniversarios() == nil, "el aniversario se dijo dos veces el mismo día")
    -- Tu personaje cumple años con Alfa: a tu hermandad (con permiso).
    N.DatosPersonaje("lya").nacio = "2026-11-28"
    N.DatosPersonaje("manada").cumpleDicho = nil
    REVISA(Lo.Cumple("2027-11-28") == 1 and Lo.Cumple("2027-11-29") == nil, "no se calcula el cumpleaños")
    A.Set("manada.logrosCompartir", true)
    limpiar()
    REVISA(Lo.DecirCumple("2027-11-28"), "no se compartió el cumpleaños")
    vaciarCola()
    REVISA(salio("^1E|c|1$", "GUILD"), "el cumpleaños no salió por la hermandad")
    REVISA(not Lo.DecirCumple("2027-11-28"), "el cumpleaños se compartió dos veces el mismo año")
    A.Set("manada.logrosCompartir", false)
    llega("1E|c|2", "Ana Smith")
    REVISA(aviso("Hoy Ana Smith cumple 2 años con Alfa"), "el cumpleaños de un lobo no se festejó")
  end)
end)

PASO("70. la manada esta semana", function()
  local Se = MN.Semana
  REVISA(Se, "no existe Semana.lua")
  if not Se then return end
  sinMemoria()
  conRed(function()
    llega("1E|r|Gorila Plateado", "Ana Smith")
    llega("1E|j|Rey Mago", "Beto Ruiz")
    llega("1E|v|30", "Caro Vega")
    llega("1E|v|33", "Dani Paz") -- no es redondo: no cuenta
  end)
  local g = {}
  for _, x in ipairs(Se.Grupos()) do g[x.clave] = x.filas end
  REVISA(g.raros and g.raros[1] and g.raros[1].texto == "Ana Smith cazó a Gorila Plateado", "el raro de la manada no quedó en la semana")
  local jefe = false
  for _, f in ipairs(g.jefes or {}) do if f.texto == "Beto Ruiz venció a Rey Mago" then jefe = true end end
  REVISA(jefe, "el jefe de la manada no quedó en la semana")
  REVISA(g.niveles and #g.niveles == 1 and g.niveles[1].texto == "Caro Vega llegó al nivel 30", "los niveles de la semana no son los redondos")
  local hz = false
  for _, f in ipairs(g.otros or {}) do if f.texto:find("Ganaste la hazaña", 1, true) then hz = true end end
  REVISA(hz, "tus hazañas no quedaron en la semana")
  -- Tu jefe: a la semana y a tu hermandad (al salir de la mazmorra, si no se pudo).
  A.Set("manada.logrosCompartir", true)
  conRed(function()
    limpiar()
    MN.Logros.Jefe("Edwin VanCleef", 639)
    vaciarCola()
    REVISA(salio("^1E|j|Edwin VanCleef$", "GUILD"), "tu jefe vencido no salió a tu hermandad")
  end)
  A.Set("manada.logrosCompartir", false)
  local tuyo = false
  for _, x in ipairs(Se.Lista()) do if x.tipo == "j" and x.tuyo then tuyo = true end end
  REVISA(tuyo, "tu jefe no quedó en la semana")
  REVISA(Se.Abrir() and Se.Visible(), "la ventana «La manada esta semana» no abrió")
  Se.Ventana():Hide()
end)

PASO("la página de La Jauría con todo lo nuevo", function()
  N.Abrir("manada")
  TIEMPO(1)
  local P = MN.Pagina
  REVISA(P and P.ui and P.ui.encargos and P.ui.mas, "la página no tiene los encargos o «Más de la manada»")
  if P and P.ui and P.ui.encargos then P.ui.encargos:Llenar() P.ui.mas:Llenar() P.ui.mentor:Llenar() P.ui.tablon:Llenar() P.ui.citas:Llenar() end
  if N.CerrarVentana then N.CerrarVentana() end
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
