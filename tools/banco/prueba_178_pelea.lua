-- Prueba de la 1.7.8: en pelea, nada nuevo y todo se cierra.
--
-- Toxic (foto en el juego, peleando en una mazmorra): el aviso «BOLSAS · Tus bolsas se están
-- llenando» (con «Tu siguiente bolsa» y «Hacer lugar») salió en plena pelea en medio de la
-- pantalla y NO se podía cerrar. «Lo mejor es que te deje cerrar cualquier cosa mientras peleas;
-- buscamos no obstruir la visibilidad en los momentos más importantes, que es en duelos y batallas.»
-- Por qué no se cerraba: en pelea los avisos apagaban el ratón de todo, también de su X (1.3.7), y
-- su tiempo esperaba a que acabara la pelea: se quedaba toda la pelea sin poder quitarlo.
-- Se revisa:
--   1. En pelea (también un duelo o tu grupo peleando en una mazmorra) no sale ningún aviso nuevo:
--      bolsas llenas, por abrir, la ruta, errores de Alfa, el comerciante, lo urgente, uno con
--      botón seguro, un anuncio grande o el ícono chico. Solo lo que pides con un clic o lo de la
--      pelea misma («Te atacan con la caña en la mano»).
--   2. Al terminar salen los que siguen sirviendo; los que ya no, no.
--   3. Uno que ya estaba al empezar la pelea se atenúa; en pelea su X sí toma el clic y lo cierra;
--      Esc también; el cuerpo y sus botones no atrapan clics; se va a su tiempo (a la campanita).
--   4. Fuera de pelea Esc sigue siendo del juego (no cierra avisos).
--   5. Uno con algo protegido adentro (un botón seguro) se cierra en pelea sin bloqueo: invisible
--      y sin tomar el clic; se esconde al terminar.
--   6. Tres cierres con la X en pelea no sacan «¿Callo estos?».
BANCO_MOMENTOS = true
PRUEBA_AREA("1.7.8 pelea")
PRUEBA_ENTRAR()
RELOJ_FIEL()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
if N.PonerAjuste then N.PonerAjuste("nucleo.tope", 0) end

-- La pelea, el grupo y la instancia.
local pelea, grupo, dentro = false, false, false
local ICL, UAC, II = InCombatLockdown, UnitAffectingCombat, IsInInstance
InCombatLockdown = function() return pelea end
UnitAffectingCombat = function(u)
  if u == "player" then return pelea end
  if u == "party1" then return grupo end
  return false
end
IsInInstance = function() if dentro then return true, "party" end return false, "none" end
local function empieza() FIRE_EVENT("PLAYER_REGEN_DISABLED") pelea = true TIEMPO_CORTO(0.3) end
local function acaba() pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO_CORTO(0.3) end

-- Esc como lo hace el juego (CloseSpecialWindows): esconde lo que está a la vista de UISpecialFrames.
local function esc()
  local algo = false
  for _, n in ipairs(UISpecialFrames) do
    local f = rawget(_G, n)
    if type(f) == "table" and f.IsShown and f:IsShown() then f:Hide() algo = true end
  end
  TIEMPO_CORTO(0.3)
  return algo
end

local vistos = {}
N.Escuchar("ALFA_AVISO", function(o) if type(o) == "table" and type(o.titulo) == "string" then vistos[o.titulo] = (vistos[o.titulo] or 0) + 1 end end)
local function vivos()
  local n = 0
  for _, a in ipairs(K.Avisos()) do if a.alfaVivo and a:IsShown() then n = n + 1 end end
  return n
end
local function avisoDe(titulo)
  for _, a in ipairs(K.Avisos()) do
    if a.alfaVivo and a.alfaO and a.alfaO.titulo == titulo then return a end
  end
  return nil
end
local function limpio()
  for _, a in ipairs(K.Avisos()) do if a.alfaVivo then a:Cerrar() end end
  if K.OlvidarTopeMinuto then K.OlvidarTopeMinuto() end
  TIEMPO(2)
end

-- ¿Quién se queda con el clic en el centro de un marco?
local function centro(f)
  local l, b, w, h = f:GetRect()
  return l + w / 2, b + h / 2
end
local function quienClica(f)
  local x, y = centro(f)
  return RATON_ARRIBA(x, y)
end

-- Lo que sirve tras la pelea (como N.SirveSi("bolsas") de Inicio/Recordatorios.lua).
local sigueLleno = true
N.SirveSi("prueba.pelea", function() return sigueLleno end)

-- Los avisos de Alfa más vistos, con la forma con la que los arma su módulo.
local seguroB = CreateFrame("Button", "PruebaPeleaMicro", UIParent)
local n = 0
local function lista()
  n = n + 1
  local s = " " .. n
  return {
    { id = "bolsasLlenas", titulo = "Tus bolsas se están llenando" .. s, texto = "Te quedan 2 casillas.", icono = "ic-bolsas", tono = "aviso",
      duracion = 10, sirve = "prueba.pelea", accion = { texto = "Hacer lugar", alClic = function() end },
      acciones = { { texto = "Tu siguiente bolsa", alClic = function() end } } },
    { id = "bolsas.porAbrir.abrir", titulo = "Tienes algo por abrir" .. s, texto = "3 cosas.", icono = "ic-bolsas",
      accion = { texto = "Abrir", alClic = function() end } },
    { id = "ruta.paso", titulo = "Tu ruta cambió" .. s, texto = "Ahora: entrega la misión.", firma = "ruta",
      accion = { texto = "Ver", alClic = function() end } },
    { titulo = "Algo de Alfa falló" .. s, texto = "Quedó anotado en /alfa errores.", firma = "errores", importante = true, donde = true },
    { id = "comercio.alVender", titulo = "Puedes vender" .. s, texto = "4 cosas grises.", prioridad = "importante",
      accion = { texto = "Vender", alClic = function() end } },
    { titulo = "Tus ajustes de Alfa llegaron vacíos" .. s, texto = "Los puedes recuperar.", importante = "siempre", lya = false,
      accion = { texto = "Recuperar", alClic = function() end } },
    { titulo = "Abre tus talentos" .. s, texto = "Tienes un punto.", prioridad = 1,
      accion = { texto = "Talentos", alClic = function() end, seguro = { type = "click", clickbutton = seguroB } } },
  }
end

PASO("entrar", function()
  TIEMPO(10)
  REVISA(not N.Ocupado("aviso", 3), "recién entrando, sin pelea, Alfa sigue ocupado: " .. tostring(select(2, N.Ocupado("aviso", 3))))
end)

PASO("1. en pelea no sale ningún aviso nuevo", function()
  limpio()
  empieza()
  for _, o in ipairs(lista()) do o.lya = false K.Aviso(o) end
  local anuncio = K.Anuncio and K.Anuncio({ sobre = "Llega el barco", titulo = "Barco a Auberdine", estilo = "barco", prioridad = 1, clave = "viaje", segundos = 6 })
  local chico = K.AnuncioChico and K.AnuncioChico({ titulo = "Un raro cerca", lobo = "atento", segundos = 6 })
  TIEMPO(4)
  REVISA(vivos() == 0, "en plena pelea salieron " .. vivos() .. " avisos nuevos")
  local an = rawget(_G, "AlfaAnuncio")
  REVISA(not (an and an:IsShown()), "en plena pelea salió un anuncio grande")
  REVISA(chico ~= true and not (K.AnuncioChicoVisible and K.AnuncioChicoVisible()), "en plena pelea salió el ícono chico")
  -- lo que pediste con un clic y lo de la pelea misma, sí
  local pedido = K.Aviso({ titulo = "Lo pediste tú", texto = "Con un clic.", pedido = true, lya = false })
  local atacan = K.Aviso({ id = "pesca.atacan", titulo = "Te atacan con la caña en la mano", texto = "Pulsa 1.", prioridad = 1, importante = "siempre",
    repetir = true, caduca = 8, lya = false, donde = true })
  REVISA(type(pedido) == "table", "en pelea no salió lo que pediste con un clic")
  REVISA(type(atacan) == "table", "en pelea no salió «Te atacan con la caña en la mano»")
  if type(pedido) == "table" then REVISA(pedido:GetAlpha() > 0.9, "lo que pediste en pelea salió atenuado") end
end)

PASO("2. al terminar salen los que siguen sirviendo", function()
  sigueLleno = false -- (vaciaste las bolsas peleando: el de bolsas ya no sirve)
  acaba()
  TIEMPO(15)
  REVISA(not vistos["Tus bolsas se están llenando 1"], "tras la pelea salió el aviso de bolsas que ya no servía")
  REVISA(vistos["Tu ruta cambió 1"] == 1, "tras la pelea no salió el aviso de la ruta que esperaba")
  REVISA(vistos["Tus ajustes de Alfa llegaron vacíos 1"] == 1, "tras la pelea no salió lo urgente que esperaba")
  REVISA(K.TRAS_PELEA and K.TRAS_PELEA.yaNoServian >= 1, "nada contó como «ya no servía» tras la pelea")
  limpio()
  sigueLleno = true
end)

PASO("1b. en un duelo tampoco", function()
  limpio()
  FIRE_EVENT("DUEL_REQUESTED", "Rival")
  TIEMPO_CORTO(0.3)
  K.Aviso({ titulo = "Útil en duelo", texto = "Espera.", lya = false })
  TIEMPO(3)
  REVISA(not vistos["Útil en duelo"], "en un duelo salió un aviso nuevo")
  FIRE_EVENT("DUEL_FINISHED")
  TIEMPO(6)
  REVISA(vistos["Útil en duelo"] == 1, "al acabar el duelo no salió lo que esperaba")
  limpio()
end)

PASO("1c. tu grupo peleando en una mazmorra", function()
  limpio()
  dentro = true
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(8)
  grupo = true
  K.Aviso({ titulo = "Útil con el grupo peleando", texto = "Espera.", lya = false, importante = true, donde = true })
  TIEMPO(3)
  REVISA(not vistos["Útil con el grupo peleando"], "con tu grupo peleando salió un aviso nuevo (tú saqueando)")
  grupo = false
  TIEMPO(4)
  REVISA(vistos["Útil con el grupo peleando"] == 1, "al acabar la pelea del grupo no salió lo que esperaba")
  dentro = false
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(8)
  limpio()
end)

PASO("3. el que ya estaba se atenúa y se cierra con la X en pelea", function()
  limpio()
  local o = lista()[1]
  o.lya, o.duracion = false, 12
  local a = K.Aviso(o)
  REVISA(type(a) == "table", "fuera de pelea no salió el aviso de bolsas")
  if type(a) ~= "table" then return end
  empieza()
  REVISA(a:GetAlpha() < 0.5, "al empezar la pelea el aviso que ya estaba no se atenuó (alfa " .. tostring(a:GetAlpha()) .. ")")
  REVISA(a.BotonCerrar:IsMouseEnabled(), "en pelea la X del aviso no toma el clic: no se puede cerrar")
  REVISA(quienClica(a.BotonCerrar) == a.BotonCerrar, "en pelea el clic sobre la X no le llega a la X")
  local cuerpo = quienClica(a.Titulo)
  REVISA(cuerpo ~= a, "en pelea el cuerpo del aviso atrapa el clic")
  if a.Boton then REVISA(not a.Boton:IsMouseEnabled(), "en pelea «Hacer lugar» atrapa el clic") end
  if a.Boton2 then REVISA(not a.Boton2:IsMouseEnabled(), "en pelea «Tu siguiente bolsa» atrapa el clic") end
  a.BotonCerrar:Click()
  TIEMPO_CORTO(0.3)
  REVISA(not a.alfaVivo and not a:IsShown(), "en pelea la X no cerró el aviso")
  REVISA(quienClica(a.BotonCerrar) ~= a.BotonCerrar and quienClica(a.BotonCerrar) ~= a, "el aviso cerrado sigue tomando el clic")
  acaba()
  limpio()
end)

PASO("3b. Esc lo cierra en pelea, de uno en uno", function()
  limpio()
  local a1 = K.Aviso({ titulo = "Primero para Esc", texto = "Uno.", lya = false, duracion = 15, agrupar = false })
  TIEMPO(1.5)
  if K.OlvidarTopeMinuto then K.OlvidarTopeMinuto() end
  local a2 = K.Aviso({ titulo = "Segundo para Esc", texto = "Dos.", lya = false, duracion = 15, agrupar = false })
  REVISA(type(a1) == "table" and type(a2) == "table", "fuera de pelea no salieron los dos avisos")
  if type(a1) ~= "table" or type(a2) ~= "table" then return end
  REVISA(not esc() or (a1.alfaVivo and a2.alfaVivo), "fuera de pelea Esc cerró un aviso (Esc es del juego)")
  empieza()
  REVISA(esc(), "en pelea Esc no encontró nada que cerrar")
  REVISA(not a2.alfaVivo and a1.alfaVivo, "en pelea Esc no cerró el más nuevo (y solo ese)")
  REVISA(esc(), "en pelea el segundo Esc no encontró nada que cerrar")
  REVISA(not a1.alfaVivo, "en pelea el segundo Esc no cerró el que quedaba")
  REVISA(not esc(), "sin avisos, Esc en pelea se quedó con la tecla (no le llega al juego)")
  acaba()
  limpio()
end)

PASO("3c. en pelea se va a su tiempo y queda en la campanita", function()
  limpio()
  local a = K.Aviso({ titulo = "Se va a su tiempo", texto = "Para después.", lya = false, duracion = 5, accion = { texto = "Ver", alClic = function() end } })
  REVISA(type(a) == "table", "no salió el aviso")
  if type(a) ~= "table" then return end
  empieza()
  TIEMPO(8)
  REVISA(not a.alfaVivo, "en pelea el aviso se quedó pasado su tiempo (tapa toda la pelea)")
  local guardado = false
  for _, e in ipairs(N.Perdidos and N.Perdidos() or {}) do if type(e) == "table" and e.titulo == "Se va a su tiempo" then guardado = true end end
  REVISA(guardado or not N.Perdidos, "el aviso que se fue en pelea no quedó en «Lo que me perdí»")
  acaba()
  limpio()
end)

PASO("6. cerrar con la X en pelea no pregunta «¿Callo estos?»", function()
  limpio()
  for i = 1, 3 do
    if K.OlvidarTopeMinuto then K.OlvidarTopeMinuto() end
    local a = K.Aviso({ titulo = "Ruta " .. i, texto = "Algo " .. i, lya = false, firma = "ruta", duracion = 20, agrupar = false })
    TIEMPO(1.2)
    if type(a) == "table" then
      empieza()
      a.BotonCerrar:Click()
      TIEMPO_CORTO(0.3)
      REVISA(not vistos["¿Callo estos?"], "en pelea salió «¿Callo estos?» al cerrar con la X")
      acaba()
    end
  end
  limpio()
end)

PASO("5. con algo protegido adentro se cierra sin bloqueo", function()
  limpio()
  local a = K.Aviso({ titulo = "Con algo protegido", texto = "Un botón seguro adentro.", lya = false, duracion = 20 })
  REVISA(type(a) == "table", "no salió el aviso")
  if type(a) ~= "table" then return end
  CreateFrame("Button", nil, a, "SecureActionButtonTemplate")
  local antes = #BLOQUEOS_BANCO
  empieza()
  a.BotonCerrar:Click()
  TIEMPO_CORTO(0.3)
  REVISA(#BLOQUEOS_BANCO == antes, "cerrar en pelea un aviso con algo protegido fue bloqueado: " .. tostring(BLOQUEOS_BANCO[#BLOQUEOS_BANCO]))
  REVISA(not a.alfaVivo, "en pelea la X no cerró el aviso con algo protegido")
  REVISA(a:GetEffectiveAlpha() < 0.05, "el aviso cerrado (protegido) se sigue viendo en pelea")
  REVISA(not a.BotonCerrar:IsMouseEnabled(), "la X del aviso cerrado (protegido) sigue tomando el clic")
  acaba()
  REVISA(not a:IsShown(), "al terminar la pelea el aviso cerrado (protegido) no se escondió")
  REVISA(#BLOQUEOS_BANCO == antes, "esconderlo al terminar fue bloqueado")
end)

InCombatLockdown, UnitAffectingCombat, IsInInstance = ICL, UAC, II
BANCO_MOMENTOS = nil
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
