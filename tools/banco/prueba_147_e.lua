-- Prueba de la 1.4.7, paquete E: la Red, La Jauría, Bolsas y Comercio.
--   R32/C66  un mensaje de la Red nunca pasa de 255 con sus marcas (|^2|~H)
--   R33      el error de quien atiende un mensaje va a /alfa errores; lo que
--            no se entiende sigue en «malos»
--   R34      mensajes basura de cada tipo (vacíos, largos, nan, secretos,
--            otra facción, versión 9): ningún error de Alfa
--   U61      «Prenderlo» en «Con quién cazaste» apagado (aunque ya recordaras a
--            alguien) y anota a tu grupo de ahora
--   U63      tu banco sin foto: con el banco abierto o en una mazmorra no se
--            ofrece «Llévame al banco»
--   O50      Forjas.lua solo oye los hechizos del jugador
PRUEBA_AREA("1.4.7 e")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local MN = NS_OF("Alfa_Manada")
local MB = NS_OF("Alfa_Bolsas")
local MCo = NS_OF("Alfa_Comercio")
local R = MN.Red

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e) end
end
local function llega(texto, canal, quien)
  FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", texto, canal, quien, "", "", 0, "")
end
local F = N.FaccionLetra and N.FaccionLetra() or "H"
local OTRA = F == "H" and "A" or "H"

PASO("R32/C66: un mensaje largo sale cortado, con sus marcas y en 255", function()
  local salidos = {}
  con(_G, { IsInGuild = function() return true end }, function()
    con(C_ChatInfo, { SendAddonMessage = function(_, t) salidos[#salidos + 1] = t end }, function()
      R.EnviarHermandad("p147:a", "1Z|" .. ("x"):rep(249))           -- antes: sin versión y con la facción, 256
      R.EnviarHermandad("p147:b", "1Z|" .. ("x"):rep(240) .. "|12345678") -- un número al borde
      R.EnviarHermandad("p147:c", "1Z|" .. ("ñ"):rep(125))             -- letras de dos bytes
      for _ = 1, 40 do FIRE(R.motor, "OnUpdate", 0.2) end
    end)
  end)
  REVISA(#salidos == 3, "no salieron los tres: " .. #salidos)
  for i, t in ipairs(salidos) do
    REVISA(#t <= 255, "el mensaje " .. i .. " pasa de 255: " .. #t)
    REVISA(t:find("|^2|~" .. F, 1, true), "el mensaje " .. i .. " no lleva sus marcas")
  end
  REVISA(salidos[2] and not salidos[2]:find("|1234|^", 1, true) and not salidos[2]:find("%d|%^2"), "partió un número a la mitad: " .. tostring(salidos[2] and salidos[2]:sub(-20)))
  local c = salidos[3] and salidos[3]:match("^1Z|(.*)|%^2")
  REVISA(c and not c:find("[\192-\255]$"), "partió una letra a la mitad")
end)

PASO("R33: el error de quien atiende va a /alfa errores; lo raro sigue siendo «malo»", function()
  R.Escuchar()
  local malos, errores = R.diag.malos, R.diag.errores or 0
  local errAntes = #N.Errores()
  con(R.Oyentes, { Z = function() error("Interface\\AddOns\\Alfa_Manada\\Prueba.lua:1: oyente roto", 0) end }, function()
    con(R.Libres, { Z = true }, function()
      llega("1Z|a|^2|~" .. F, "GUILD", "Ana-Reino")
      llega("1Z|a|^9|~" .. F, "GUILD", "Beto-Reino") -- de una Red más nueva: no se entiende
    end)
  end)
  REVISA((R.diag.errores or 0) == errores + 1, "el error del oyente no se contó aparte")
  REVISA(R.diag.malos == malos + 1, "lo de la Red más nueva no se contó como malo")
  local hay = false
  for _, e in ipairs(N.Errores()) do if tostring(e.msg):find("oyente roto", 1, true) then hay = true end end
  REVISA(hay and #N.Errores() >= errAntes, "el error del oyente no llegó a /alfa errores")
end)

PASO("R34: basura de cada tipo, por la hermandad y por susurro: nada truena", function()
  R.Escuchar()
  N.Set("manada", "compartir", true)
  local tipos = { "H", "P", "X", "J", "K" }
  for t in pairs(R.Oyentes) do tipos[#tipos + 1] = t end
  table.sort(tipos)
  local cuerpos = { "", "|", "|||||||", "|" .. ("x"):rep(230), "|nan|inf|-inf|1e300|0x10|-0",
    "|-1|-99999999999|99999999999|0|", "|?|?|?", "|s|p|l|q|x|g|m|r|a|b", "|\0|\1|\255", "|1|2|3|4|5|6|7|8|9|10|11|12" }
  local errores = R.diag.errores or 0
  local errLua = #ERRORS
  local recibidos = R.diag.recibidos
  local enviados = 0
  con(_G, { IsInGuild = function() return true end }, function()
    con(C_ChatInfo, { SendAddonMessage = function() enviados = enviados + 1 end }, function()
      for _, t in ipairs(tipos) do
        for i, c in ipairs(cuerpos) do
          local quien = "Basura" .. i .. "-Reino"
          llega("1" .. t .. c .. "|^2|~" .. F, "GUILD", quien)
          llega("1" .. t .. c .. "|^2|~" .. F, "WHISPER", quien)
          llega("1" .. t .. c .. "|^9|~" .. F, "GUILD", quien)    -- versión 9
          llega("1" .. t .. c .. "|^2|~" .. OTRA, "GUILD", quien) -- la otra facción
          llega("1" .. t .. c, "GUILD", quien)                     -- un Alfa viejo
        end
        llega(SECRETO("1" .. t .. "|a|^2|~" .. F), "GUILD", "Secreto-Reino")
        llega("1" .. t .. "|a|^2|~" .. F, "GUILD", SECRETO("Secreto-Reino"))
      end
      RUN_TIMERS(5)
      for _ = 1, 20 do FIRE(R.motor, "OnUpdate", 0.2) end
    end)
  end)
  N.Set("manada", "compartir", false)
  REVISA((R.diag.errores or 0) == errores, "un oyente de la Red tronó con basura: " .. tostring(R.diag.ultimoError))
  REVISA(#ERRORS == errLua, "la basura dio un error de Lua")
  REVISA(R.diag.recibidos - recibidos >= #tipos * #cuerpos * 2, "la basura ni llegó a los oyentes (prueba mal armada): " .. (R.diag.recibidos - recibidos))
end)

PASO("U61: «Prenderlo» sale apagado aunque ya recordaras a alguien, y anota tu grupo", function()
  local Cp = MN.Companeros
  local d = N.Datos("manada")
  d.companeros = { ["ana-reino"] = { nombre = "Ana-Reino", t = time(), veces = 1, clase = "MAGE" } }
  N.Set("manada", "companeros", false)
  Cp.Abrir()
  TIEMPO_CORTO(0.3)
  local vacio = Cp.ui and Cp.ui.vacio
  REVISA(vacio and vacio:IsShown() and vacio.alfaDatos and vacio.alfaDatos.accion and vacio.alfaDatos.accion.texto == "Prenderlo",
    "apagado y con alguien en la lista, no se ve «Prenderlo»")
  con(_G, {
    IsInGroup = function() return true end, GetNumGroupMembers = function() return 2 end,
    UnitExists = function(u) return u == "party1" end, UnitIsPlayer = function(u) return u == "party1" end,
    UnitIsUnit = function() return false end, UnitName = function(u) if u == "party1" then return "Beto", nil end return "Yo" end,
    UnitClass = function() return "Guerrero", "WARRIOR" end, UnitLevel = function() return 20 end,
  }, function()
    if vacio and vacio.alfaDatos and vacio.alfaDatos.accion then vacio.alfaDatos.accion.alClic() end
  end)
  TIEMPO_CORTO(0.3)
  REVISA(N.Get("manada", "companeros") ~= false, "«Prenderlo» no lo prendió")
  REVISA(Cp.De("Beto"), "«Prenderlo» no anotó a tu grupo de ahora")
  REVISA(not (vacio and vacio:IsShown()), "prendido y con gente, sigue el vacío")
  local f = rawget(_G, "AlfaManadaCompaneros")
  if f then f:Hide() end
  d.companeros = {}
end)

PASO("U63: tu banco sin foto, con el banco abierto o en una mazmorra, sin «Llévame al banco»", function()
  local V, D = MB.Ventana, MB.Datos
  local r = D.Actual and D.Actual()
  if r then r.banco, r.bancoVisto = nil, nil end
  local function accion()
    V.MostrarBanco(nil)
    local f = V.Ventana("banco")
    -- (como cuando el juego avisa que cambió el banco: se vuelve a acomodar)
    if f then f.reacomodar, f.forzar = true, true end
    TIEMPO_CORTO(0.5)
    local a = f and f.Vacio and f.Vacio:IsShown() and f.Vacio.alfaDatos and f.Vacio.alfaDatos.accion
    local titulo = f and f.Vacio and f.Vacio.alfaDatos and f.Vacio.alfaDatos.titulo
    if V.CerrarBanco then V.CerrarBanco() end
    return a and a.texto, titulo
  end
  local t = accion()
  REVISA(t == "Llévame al banco", "lejos del banco, ya no ofrece «Llévame al banco»: " .. tostring(t))
  local t2
  con(D, { BancoAbierto = function() return true end }, function() t2 = accion() end)
  REVISA(not t2, "frente al banquero ofrece «Llévame al banco»")
  local t3
  con(N, { EnInstancia = function() return true end }, function() t3 = accion() end)
  REVISA(not t3, "en una mazmorra ofrece «Llévame al banco»")
end)

PASO("O50: Forjas solo oye los hechizos del jugador", function()
  local llamadas = 0
  debug.sethook(function()
    local i = debug.getinfo(2, "S")
    if i and i.source and i.source:find("Forjas.lua", 1, true) then llamadas = llamadas + 1 end
  end, "c")
  FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "party1", "Cast-1", 2575)
  FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "raid7", "Cast-2", 2575)
  debug.sethook()
  REVISA(llamadas == 0, "Forjas.lua corrió por un hechizo de otro: " .. llamadas)
  local Fo = MCo.Forjas
  REVISA(Fo and Fo.AlLanzar, "Forjas no tiene su oyente")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
