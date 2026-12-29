-- Prueba de la 2.0.0 (punto 2): los primeros niveles, de la mano.
--
-- Antes: a quien empezaba, Lya le ofrecía cuatro globos seguidos, y luego cada aviso decía solo su dato. Ahora cada cosa se
-- explica en el aviso que ya salía, la primera vez que pasa: entregar, entrenador, posada, vuelo y primera caída. Una vez cada
-- una; con un personaje de nivel 20 o más en la cuenta, ninguna. Con el código de antes: falla.
PRUEBA_AREA("2.0.0 lecciones")
local nivel = 4
UnitLevel = function(u) return u == "player" and nivel or 4 end
PRUEBA_ENTRAR()
local N, K, A = AlfaNucleo, AlfaNucleo.Kit, Alfa
local In, Mu, Co = NS_OF("Alfa_Inicio"), NS_OF("Alfa_Mundo"), NS_OF("Alfa_Combate")
local Cg = AlfaBase.ChatGrupo

-- Lo que se ve: los avisos del Kit y los de Hoy, con «Tranquilo» puesto (como viene Alfa).
local dichos = {}
K.PorLya = function(o) dichos[#dichos + 1] = o return true end
local aviso = K.Aviso
K.Aviso = function(o)
  if N.TopeCalla(o, 3) then return nil end
  dichos[#dichos + 1] = o
  return nil
end
local tope = N.Tope
local function limpio()
  dichos = {}
  AlfaNucleoDB.lecciones = nil
  AlfaNucleoDB.inicio = AlfaNucleoDB.inicio or {}
  AlfaNucleoDB.inicio.ficha = nil
  nivel = 4
end
local function dijo(t)
  local n = 0
  for _, o in ipairs(dichos) do if tostring(o.texto):find(t, 1, true) then n = n + 1 end end
  return n
end
local chat = {}
local alChat = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(s, t, ...) chat[#chat + 1] = tostring(t) return alChat(s, t, ...) end
local function enChat(t)
  local n = 0
  for _, x in ipairs(chat) do if x:find(t, 1, true) then n = n + 1 end end
  return n
end

local function posada()
  IsResting = function() return false end FIRE_EVENT("PLAYER_UPDATE_RESTING") TIEMPO(601)
  IsResting = function() return true end FIRE_EVENT("PLAYER_UPDATE_RESTING") TIEMPO(3)
end
local function lista(id)
  if type(AlfaCharDB) == "table" then AlfaCharDB.listaDicha = nil end
  chat = {}
  Cg.Lista("[Lobos a la vista]", id)
  Cg.SoltarListas()
  TIEMPO(3)
end
local function vuelo(id)
  local Ds, C = Mu.Descubrir, N.Cliente
  CON(Ds, { Zona = function() return 1413 end,
    Vuelos = function() return { { nodo = { id = id, c = 1, wx = 1000, wy = 2000, name = "Puesto del Cruce, Los Baldíos" }, x = 0.5, y = 0.3 } } end }, function()
    CON(C, { PosicionJugador = function() return 1, 1120, 2000 end }, function()
      Mu.VueloCerca.Olvidar()
      TIEMPO(1)
      Mu.VueloCerca.Revisar()
    end)
  end)
end
local function caer()
  local Ca = Co.Caida
  CON(_G, { UnitIsDead = function(u) return u == "player" end, UnitIsGhost = function() return false end }, function()
    CON(AlfaComodidades, { CuerpoOAngel = function() return { nota = "Tu cuerpo está cerca.", choice = "corpse" } end }, function()
      CON(Ca, { Ultima = function() return { final = { nombre = "Mordisco", quien = "Lobo" }, cuando = time(), golpes = {} } end }, function() Ca.Ver() end)
    end)
  end)
end

PASO("la primera misión lista dice qué hacer; la segunda, lo de siempre", function()
  limpio()
  lista(101)
  REVISA(enChat("amarillo sobre la cabeza") == 1, "la primera lista no enseña a entregar: " .. table.concat(chat, " | "))
  lista(102)
  REVISA(enChat("amarillo sobre la cabeza") == 0 and enChat("está lista para entregar") == 1, "la segunda no es la de siempre: " .. table.concat(chat, " | "))
end)

PASO("la posada: su aviso enseña la piedra de hogar, en Tranquilo y con Lya, una vez", function()
  limpio()
  N.Tope = function() return 600 end
  posada()
  REVISA(dijo("piedra de hogar") == 1, "no enseñó la piedra de hogar (" .. #dichos .. " avisos)")
  local o = dichos[#dichos]
  REVISA(o and o.lyaVozNo, "Lya diría solo el dato y se perdería la lección")
  posada()
  REVISA(dijo("piedra de hogar") == 1, "la repitió")
  N.Tope = tope
end)

PASO("el vuelo y la primera caída, una vez cada una y en su mismo aviso", function()
  limpio()
  vuelo(901)
  REVISA(#dichos == 1 and dijo("Háblale una vez y lo aprendes") == 1, "el vuelo no enseñó para qué sirve (" .. #dichos .. ")")
  vuelo(902)
  REVISA(#dichos == 2 and dijo("Háblale una vez y lo aprendes") == 1 and dijo("luego te ahorra el camino") == 1, "el segundo vuelo no dice lo de siempre")
  dichos = {}
  caer()
  REVISA(#dichos == 1 and dijo("Caer no te quita experiencia") == 1, "la caída no dice qué pasa: " .. tostring(dichos[1] and dichos[1].texto))
  REVISA(dichos[1] and Co.Caida.Renglones(dichos[1].texto) <= Co.Caida.RENGLONES, "la tarjeta de la caída no cabe")
  caer()
  REVISA(#dichos == 2 and dijo("Caer no te quita experiencia") == 1, "la lección de la caída salió dos veces")
end)

PASO("el entrenador: el aviso de habilidades nuevas dice qué es un entrenador, una vez", function()
  limpio()
  REVISA(N.Leccion, "no hay lecciones")
  if not N.Leccion then return end
  local R = In.Rec
  if not REVISA(R.AvisarEntrenar, "no se puede pedir el aviso") then return end
  N.Olvidar = N.Olvidar or function() end
  local dicho = N.YaDicho
  N.YaDicho = function() return false end
  R.AvisarEntrenar(true)
  REVISA(#dichos == 1 and dijo("no llegan solas") == 1 and dichos[1].lyaVozNo, "no explica al entrenador: " .. tostring(dichos[1] and dichos[1].texto))
  R.AvisarEntrenar(true)
  REVISA(#dichos == 2 and dijo("no llegan solas") == 1, "lo explicó dos veces")
  N.YaDicho = dicho
end)

PASO("dos misiones listas a la vez: la primera línea también enseña a entregar", function()
  limpio()
  AlfaCharDB.listaDicha = nil
  chat = {}
  Cg.Lista("[Lobos a la vista]", 111) Cg.Lista("[Colas de lobo]", 112)
  Cg.SoltarListas()
  TIEMPO(3)
  local t = table.concat(chat, " | ")
  REVISA(enChat("amarillo sobre la cabeza") == 1, "con dos listas no enseña a entregar: " .. t)
  REVISA(t:find("Lobos a la vista", 1, true) and t:find("Colas de lobo", 1, true), "no nombra las dos: " .. t)
  AlfaCharDB.listaDicha = nil
  chat = {}
  Cg.Lista("[Lobos a la vista]", 113) Cg.Lista("[Colas de lobo]", 114)
  Cg.SoltarListas()
  REVISA(enChat("amarillo sobre la cabeza") == 0 and enChat("2 misiones listas para entregar") == 1, "la segunda vez no es la de siempre: " .. table.concat(chat, " | "))
end)

PASO("la primera caída a nivel 4, con lo que de verdad conviene (el ángel)", function()
  limpio()
  local AC = NS_OF("Alfa_Comodidades")
  local Ft = AC.Fantasma
  local u = { final = { nombre = "Mordisco", quien = "Lobo" }, cuando = time(), golpes = {} }
  local function cae(dentro)
    dichos = {}
    CON(_G, { UnitIsDead = function(x) return x == "player" end, UnitIsGhost = function() return false end }, function()
      CON(N.Cliente, { PosicionJugador = function() return 1, 1000, 1000 end, EnInstancia = function() return dentro or false, dentro and "party" or "none" end }, function()
        CON(Ft, { AngelCerca = function() return 1, 1300, 1000, 300 end }, function()
          CON(Co.Caida, { Ultima = function() return u end }, function() Co.Caida.Ver() end)
        end)
      end)
    end)
    local t = tostring(dichos[1] and dichos[1].texto)
    print("   " .. t:gsub("\n", " / "))
    return t
  end
  local t = cae()
  REVISA(t:find("Caer no te quita experiencia", 1, true) and t:find("ángel", 1, true), "a nivel 4 la primera caída no se explica: " .. t)
  REVISA(not t:find("a tu cuerpo", 1, true), "manda al ángel y al cuerpo a la vez: " .. t)
  REVISA(Co.Caida.Renglones(t) <= Co.Caida.RENGLONES, "no cabe")
  REVISA(not cae():find("Caer no te quita", 1, true), "salió dos veces")
  -- dentro de una mazmorra: lo que dice la nota y lo que enseña son lo mismo
  limpio()
  t = cae(true)
  REVISA(t:find("Caer no te quita experiencia", 1, true) and t:find("vuelve a entrar", 1, true), "dentro no se explica: " .. t)
  REVISA(not t:find("sigue la flecha a tu cuerpo", 1, true), "la tarjeta se contradice: " .. t)
  REVISA(Co.Caida.Renglones(t) <= Co.Caida.RENGLONES, "la de adentro no cabe")
end)

PASO("con «No molestar», la lección espera entera en «Lo que me perdí»", function()
  limpio()
  local guardado = {}
  CON(N, { Ocupado = function() return true, "calma" end, Perdido = function(o) guardado[#guardado + 1] = o end }, function() posada() end)
  local t = tostring(guardado[1] and guardado[1].texto)
  REVISA(t:find("piedra de hogar", 1, true) and t:find("XP descansada", 1, true), "se guardó solo: " .. t)
end)

PASO("con un personaje de nivel 20 en la cuenta (o tú en 20), ninguna lección", function()
  limpio()
  AlfaNucleoDB.inicio.ficha = { ["Otro-Reino"] = { nombre = "Otro", nivel = 20, clase = "MAGE" } }
  lista(103) posada() vuelo(903) caer()
  REVISA(#dichos >= 2, "los avisos de siempre dejaron de salir: " .. #dichos)
  REVISA(enChat("amarillo sobre la cabeza") + dijo("piedra de hogar") + dijo("Háblale una vez") + dijo("Caer no te quita") == 0, "dio lecciones a quien ya sabe")
  limpio()
  nivel = 20
  vuelo(904) caer()
  REVISA(dijo("Háblale una vez") + dijo("Caer no te quita") == 0, "dio lecciones en nivel 20")
end)

PASO("ya no se ofrecen los globos seguidos: ni Lya ni «Para ti»; pedidos, siguen", function()
  limpio()
  nivel = 1
  local Es = NS_OF("Alfa_Lya").Esencial
  REVISA(Es.Ofrecer == nil, "Lya sigue ofreciendo los cuatro globos")
  local d = N.DatosPersonaje("lya")
  d.esencial, d.presentada = nil, true
  for _, t in ipairs(In.ParaTi.Tarjetas()) do REVISA(t.clave ~= "esencial", "«Para ti» sigue ofreciéndolos") end
  REVISA(type(Es.Empezar) == "function" and Es.Pendiente() == true, "ya no se pueden pedir")
end)
K.Aviso = aviso
DEFAULT_CHAT_FRAME.AddMessage = alChat
PRUEBA_FIN()
