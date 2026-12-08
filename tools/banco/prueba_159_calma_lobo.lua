-- Prueba de la 1.5.9 (calma): el lobo te recibe en cada entrada, aúlla, y Lya llega cuando ya la puedes ver.
--
-- Toxic: «el lobo ya no anuncia su llegada». Desde la 1.4.7 el aullido estaba mudo (un archivo pedido a PlaySound, que no
-- avisa) y desde la 1.4.9 el lobo salía una vez al día; en las demás entradas Lya corría detrás de la pantalla de carga.
-- Aquí: la SEGUNDA entrada del mismo día, con la pantalla de carga puesta 10 s, y lo que oye y ve el jugador.
BANCO_ENTRADA = true
BANCO_MOMENTOS = true
PRUEBA_AREA("1.5.9 calma lobo")
local N = AlfaNucleo
local K = N.Kit
local Ly, Bv = NS_OF("Alfa_Lya"), NS_OF("Alfa_Bienvenida")
JUGADOR_TOXIC()
local d = N.Datos("bienvenida")
d.respondio, d.visto = 2, 2
local V = Bv.VersionAlfa and Bv.VersionAlfa()
d.versionVista, d.introVersion = V, V
d.introDia = date("%Y-%m-%d") -- hoy ya entraste una vez
N.DatosPersonaje("lya").presentada = true
if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end

-- Lo que hace Lya
local corrio, dijo = nil, {}
local llegar, hablar = Ly.UI.Llegar, Ly.UI.Hablar
Ly.UI.Llegar = function(...)
  local r = llegar(...)
  if r then
    corrio = GetTime()
    -- (el banco no mueve animaciones: la carrera termina a los 2,5 s, como en el juego)
    local f = rawget(_G, "AlfaLyaLoba")
    if f and f.alLlegar then
      C_Timer.After(2.5, function() local fn = f.alLlegar f.alLlegar = nil if fn then fn() end end)
    end
  end
  return r
end
Ly.UI.Hablar = function(c, ...)
  dijo[#dijo + 1] = { t = GetTime(), texto = type(c) == "table" and c.texto or tostring(c), pedido = type(c) == "table" and c.pedido }
  return hablar(c, ...)
end
local intros = 0
local intro = Bv.Intro
Bv.Intro = function(...) intros = intros + 1 return intro(...) end
local avisos = {}
local aviso = K.Aviso
K.Aviso = function(o, ...)
  local r = aviso(o, ...)
  if type(r) == "table" then avisos[#avisos + 1] = tostring(o.titulo) .. ". " .. tostring(o.texto) end
  return r
end

local LOBO = { [564211] = true, [564217] = true, [569109] = true }
-- ¿Se oyó al lobo desde `desde`? -> n, mudos (lo que se pidió y el juego no toca)
local function oido(desde)
  local n, mudos = 0, 0
  for i = (desde or 0) + 1, #SONIDOS do
    local s = SONIDOS[i]
    if s.suena and LOBO[s.id] then n = n + 1 end
    if not s.suena then mudos = mudos + 1 end
  end
  return n, mudos
end
local function seVe() local f = rawget(_G, "AlfaIntro") return f and f:IsShown() or false end

RELOJ_FIEL()
local t0, quitada

PASO("con la pantalla de carga puesta no pasa nada que te pierdas", function()
  FIRE_EVENT("LOADING_SCREEN_ENABLED")
  FIRE_EVENT("PLAYER_LOGIN")
  t0 = GetTime()
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  -- algo que se guarda mientras entras
  K.Aviso({ id = "prueba.guardado", titulo = "Cosa guardada", texto = "Esto te espera en Hoy." })
  local tapado = false
  for _ = 1, 100 do
    CUADRO_JUEGO(0.1)
    if seVe() then tapado = true end
  end
  REVISA(not tapado, "el lobo salió detrás de la pantalla de carga")
  REVISA(not corrio, "Lya corrió detrás de la pantalla de carga")
end)

PASO("al quitarse la pantalla te recibe el lobo, aunque hoy ya hayas entrado", function()
  FIRE_EVENT("LOADING_SCREEN_DISABLED")
  quitada = GetTime()
  local salio
  for _ = 1, 40 do
    CUADRO_JUEGO(0.1)
    if seVe() and not salio then salio = GetTime() - quitada end
  end
  REVISA(salio, "el lobo no te recibió en la segunda entrada del día")
  REVISA(not corrio, "Lya corrió sin esperar a que terminara el lobo")
end)

PASO("y aúlla", function()
  for _ = 1, 10 do CUADRO_JUEGO(0.1) end
  local n, mudos = oido(0)
  REVISA(n >= 1, "el lobo de la entrada no se oye")
  REVISA(mudos == 0, "Alfa le pidió al juego " .. mudos .. " sonidos que no suenan")
end)

PASO("un clic lo salta, y entonces llega Lya y te saluda ahí mismo", function()
  local f = rawget(_G, "AlfaIntro")
  if f and f:IsShown() then
    local clic = f:GetScript("OnClick") or f:GetScript("OnMouseDown")
    REVISA(type(clic) == "function", "el clic no salta la intro")
    if clic then clic(f, "LeftButton") end
  end
  local saltada = GetTime()
  local antes = #dijo
  for _ = 1, 80 do CUADRO_JUEGO(0.1) end
  REVISA(not seVe(), "el lobo siguió en pantalla después del clic")
  REVISA(corrio and corrio >= quitada, "Lya no llegó corriendo")
  REVISA(N.Entrando(), "(la prueba ya no está en la entrada: no revisa el saludo)")
  REVISA(dijo[antes + 1] ~= nil, "Lya llegó y no te saludó (se lo guardó)")
  REVISA(#dijo - antes <= 1, "Lya dijo más que su saludo al llegar")
  local _ = saltada
end)

PASO("lo guardado al entrar no lo suelta sola", function()
  N.PonerAjuste("lya.frecuencia", "llamada")
  REVISA(#N.AlEntrar() >= 1, "lo de la entrada no se guardó")
  local antes = #dijo
  for _ = 1, 12 do RUN_TIMERS(60) end -- 12 minutos jugando
  local sola = {}
  for i = antes + 1, #dijo do sola[#sola + 1] = dijo[i].texto end
  REVISA(#sola == 0, "con «Cuando la llame», Lya dijo sola: " .. table.concat(sola, " / "):sub(1, 200))
  REVISA(#N.AlEntrar() >= 1, "lo guardado se perdió")
  N.PonerAjuste("lya.frecuencia", nil)
  for _ = 1, 12 do RUN_TIMERS(60) end
  for i = antes + 1, #dijo do
    REVISA(not dijo[i].texto:find("Cosa guardada", 1, true), "Lya soltó sola lo que guardó al entrar")
  end
  -- con un clic en ella, sí
  local m = #dijo
  Ly.Cerebro.Pedir()
  REVISA(#dijo > m, "al darle clic, Lya no contó lo que guardó")
end)

PASO("abrir Alfa, entregar una misión y «Escuchar» también se oyen", function()
  N.DatosPersonaje("bienvenida").aulloSesion = nil
  N.PonerAjuste("bienvenida.aullido", true)
  local m = #SONIDOS
  N.Abrir("inicio")
  RUN_TIMERS(2)
  REVISA((oido(m)) >= 1, "el aullido al abrir Alfa no se oye")

  N.PonerAjuste("lya.aullidoMision", true)
  RUN_TIMERS(40)
  m = #SONIDOS
  FIRE_EVENT("QUEST_TURNED_IN", 1, 100, 100)
  RUN_TIMERS(1)
  REVISA((oido(m)) >= 1, "el aullido al entregar una misión no se oye")

  -- «Escuchar», en Estilo y sonido
  N.Abrir("bienvenida")
  RUN_TIMERS(2)
  local boton
  local function buscar(f, hondo)
    if boton or hondo > 14 then return end
    for _, h in ipairs({ f:GetChildren() }) do
      local t = h.Texto or h.Text or h.text
      local s = type(t) == "table" and t.GetText and t:GetText() or nil
      if s == "Escuchar" and h:GetScript("OnClick") then boton = h return end
      buscar(h, hondo + 1)
    end
  end
  local O = N.Ventana and N.Ventana.frame
  if O then buscar(O, 1) end
  REVISA(boton, "no está el botón «Escuchar»")
  m = #SONIDOS
  if boton then boton:GetScript("OnClick")(boton, "LeftButton") end
  REVISA((oido(m)) >= 1, "el botón «Escuchar» no se oye")
end)

PASO("y la campana del barco, la bocina del zepelín y el tranvía", function()
  local m = #SONIDOS
  for _, id in pairs({ 566652, 566719, 566056 }) do N.Sonido(id, "Master") end
  N.Sonido(875, "SFX") -- (un sonido de la interfaz, como siempre)
  local _, mudos = oido(m)
  REVISA(#SONIDOS - m == 4 and mudos == 0, "el aviso del barco quedó mudo")
end)

PASO("al recargar no sale el lobo", function()
  local O = N.Ventana and N.Ventana.frame
  if O and O:IsShown() then O:Hide() end
  local n = intros
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true)
  RUN_TIMERS(20)
  REVISA(intros == n and not seVe(), "el lobo salió con un /reload")
end)

PRUEBA_FIN()
