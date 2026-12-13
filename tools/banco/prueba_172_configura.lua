-- Prueba de la 1.7.2 (pedido de Toxic, 12/12/2026): la configuración inicial vuelve sola UNA vez.
--
-- Una pelea esconde la configuración (a pantalla completa taparía el juego) y al terminar volvía sola. A quien no la
-- toca le volvía tras cada pelea: 13 veces en sus primeros 10 minutos (prueba_172_primeros con PRIMEROS=nada). Ahora
-- vuelve una vez; si otra pelea la esconde, queda guardada donde iba, lo dice en un renglón y espera a que abras Alfa.
PRUEBA_AREA("1.7.2 configuración inicial")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Bv = NS_OF("Alfa_Bienvenida")
local Al = rawget(_G, "AlfaBienvenida")

local chat = {}
local add = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(self, m, ...) chat[#chat + 1] = tostring(m) return add(self, m, ...) end
local function dijo(que)
  local n = 0
  for _, m in ipairs(chat) do if m:find(que, 1, true) then n = n + 1 end end
  return n
end
local GUARDADA = "Tu configuración quedó donde ibas"
local cerrada = 0
N.Escuchar("WELCOME_CLOSED", function() cerrada = cerrada + 1 end)

local function ventana() return rawget(_G, "AlfaBienvenidaVentana") end
local function seVe() local v = ventana() return v ~= nil and v:IsShown() and true or false end
local function pelea()
  local antes = InCombatLockdown
  InCombatLockdown = function() return true end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  TIEMPO(2)
  local tapaba = seVe()
  InCombatLockdown = antes
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(3)
  return tapaba
end
-- (la intro del lobo ya salió: aquí se mira la configuración)
Bv.Intro = function(fn) fn() end
N.Datos("bienvenida").respondio = nil

PASO("tras la primera pelea vuelve sola, donde ibas", function()
  REVISA(Bv.Pendiente(), "la configuración no quedó pendiente")
  Bv.Abrir("login", "asistente")
  TIEMPO(1)
  REVISA(seVe(), "no salió la configuración")
  Bv.AbrirVentana("asistente")
  ventana().alfaCorto:Ir(2)
  chat, cerrada = {}, 0
  REVISA(not pelea(), "siguió tapando el juego en plena pelea")
  REVISA(seVe(), "no volvió tras la primera pelea")
  REVISA(ventana().alfaCorto:Paso() == 2, "volvió en otro paso: " .. tostring(ventana().alfaCorto:Paso()))
  REVISA(dijo(GUARDADA) == 0 and cerrada == 0, "contó como cerrada en la primera pelea")
end)

PASO("a la segunda ya no vuelve, y dice cómo seguirla", function()
  REVISA(not pelea(), "siguió tapando el juego en plena pelea")
  REVISA(not seVe(), "volvió sola otra vez")
  REVISA(not Bv.EsperaCombate(), "quedó esperando otra pelea para volver")
  REVISA(dijo(GUARDADA) == 1, "no dijo una sola vez que quedó guardada: " .. dijo(GUARDADA))
  REVISA(cerrada == 1, "lo que esperaba a que se cerrara sigue esperando: " .. cerrada)
  for _ = 1, 4 do pelea() end
  REVISA(not seVe(), "volvió sola en una pelea de después")
  REVISA(dijo(GUARDADA) == 1, "repitió el renglón en cada pelea")
  REVISA(Bv.Pendiente(), "la dio por terminada")
end)

PASO("al abrir Alfa sale donde ibas, y la cuenta empieza otra vez", function()
  Al.Exigir()
  TIEMPO(1)
  REVISA(seVe(), "abrir Alfa no trajo la configuración")
  REVISA(ventana().alfaCorto:Paso() == 2, "no la abrió donde ibas: " .. tostring(ventana().alfaCorto:Paso()))
  pelea()
  REVISA(seVe(), "la que abriste tú no volvió tras la pelea")
  pelea()
  REVISA(not seVe(), "la que abriste tú volvió dos veces")
end)

PASO("si la cierras tú, no vuelve", function()
  Al.Exigir()
  TIEMPO(1)
  ventana():Cerrar()
  pelea()
  REVISA(not seVe(), "volvió una que cerraste")
end)

PASO("ya terminada, repasarla no deja renglones", function()
  N.Datos("bienvenida").respondio = Bv.VERSION
  chat = {}
  Bv.Abrir("pedido", "asistente")
  TIEMPO(1)
  pelea()
  REVISA(seVe(), "no volvió tras la pelea")
  pelea()
  REVISA(not seVe() and dijo(GUARDADA) == 0, "habló de terminar una configuración ya terminada")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
