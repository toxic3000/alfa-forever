-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.1 (Toxic, tras jugarla): «el mapa y las bolsas, cuando estás en combate, como que se buguean:
-- si abres cualquiera de los dos cuando estás en combate, están bugueadas».
--
--   1. El mapa abierto por primera vez en plena pelea se quedaba con el teclado: ni caminar, ni habilidades, ni M
--      para cerrarlo (SetPropagateKeyboardInput no se puede llamar en pelea). Lo mismo cualquier ventana de Alfa.
--   2. En pelea el mapa no pedía su terreno: de cerca quedaba la pintura del continente, borrosa, con parches.
--   3. La tecla B abría las bolsas del juego (o «Lo hago en cuanto termine la pelea.») porque Alfa daba por
--      protegidas las casillas; en el juego no lo son (ContainerFrame.xml): las de Alfa abren, cierran y se acomodan.
-- Con BANCO_BOLSAS_PROTEGIDAS=1 (prueba_150_bolsas_pelea) se revisa el otro caso: si el juego las protegiera.
PRUEBA_AREA("1.7.1 mapa y bolsas en pelea")
local teclaB = ToggleAllBags -- (la del juego, con Alfa siguiéndola; mancha.lua pone otra)
assert(loadfile("tools/banco/mancha.lua"))() -- (las bolsas del juego y lo que su clic deja pasar)
JUGADOR_TOXIC()

local enPelea = false
local ALENTRAR, ANTES
local function HECHAS() -- casillas en vivo ya creadas
  local n, V = 0, NS_OF("Alfa_Bolsas").Ventana
  for _, fila in pairs(V.Ventana("bolsas").vivos or {}) do for _ in pairs(fila) do n = n + 1 end end
  return n
end
InCombatLockdown = function() return enPelea end
local uac = UnitAffectingCombat
UnitAffectingCombat = function(u, ...) if u == "player" then return enPelea end return uac(u, ...) end
local function pelea(si)
  if si then
    FIRE_EVENT("PLAYER_REGEN_DISABLED")
    enPelea = true
    ANTES = ANTES or HECHAS()
  else enPelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") end
end

local TAM = { [0] = 16, [1] = 10 }
local bolsas = { [0] = {}, [1] = {} }
local function cosa(id, n) return { itemID = id, stackCount = n or 1, quality = 1, hyperlink = "|cffffffff|Hitem:" .. id .. "::::::::|h[Objeto " .. id .. "]|h|r", isLocked = false, iconFileID = 134400 } end
bolsas[0] = { [1] = cosa(6948), [2] = cosa(2589, 5), [3] = cosa(118, 3), [4] = cosa(2592, 2) }
bolsas[1] = { [2] = cosa(774, 1) }
C_Container.GetContainerNumSlots = function(b) return TAM[b] or 0 end
C_Container.GetContainerNumFreeSlots = function(b)
  local n, libres = TAM[b] or 0, 0
  for s = 1, n do if not (bolsas[b] and bolsas[b][s]) then libres = libres + 1 end end
  return libres, 0
end
C_Container.GetContainerItemInfo = function(b, s) return bolsas[b] and bolsas[b][s] or nil end
C_Container.GetContainerItemLink = function(b, s) local i = bolsas[b] and bolsas[b][s] return i and i.hyperlink or nil end
C_Container.GetContainerItemID = function(b, s) local i = bolsas[b] and bolsas[b][s] return i and i.itemID or nil end
C_Container.GetContainerItemQuestInfo = function() return { isQuestItem = false } end

-- (1.7.3: lo de la entrada se cuenta al entrar, antes de que corra ningún temporizador; a los segundos ya se van haciendo, de a pocas)
local correr = RUN_TIMERS
RUN_TIMERS = function(...) ALENTRAR = ALENTRAR or HECHAS() return correr(...) end
PRUEBA_ENTRAR()
RUN_TIMERS = correr
local N = AlfaNucleo
local B = NS_OF("Alfa_Bolsas")
local V = B.Ventana
local Mu = NS_OF("Alfa_Mundo")
local Lz = Mu.Lienzo
TIEMPO(8)

local function trabado(donde)
  local l = TECLAS_ATRAPADAS()
  REVISA(#l == 0, donde .. ": se queda con todas tus teclas (ni caminar ni pelear): " .. table.concat(l, ", "))
end
local function bloqueos(antes, donde)
  REVISA(#BLOQUEOS_BANCO == antes, donde .. ": el juego bloquearía a Alfa: " .. tostring(BLOQUEOS_BANCO[antes + 1]))
end
local function casillas(w)
  local n, llenas = 0, 0
  for _, fila in pairs(w and w.vivos or {}) do
    for _, b in pairs(fila) do
      if b and b:IsVisible() then
        n = n + 1
        local e = w.puestos[b]
        if e and e.rec then llenas = llenas + 1 end
      end
    end
  end
  return n, llenas
end

PASO("el mapa, abierto por primera vez en plena pelea", function()
  local antes = #BLOQUEOS_BANCO
  pelea(true)
  AlfaMundo.Alternar()
  REVISA(AlfaMundo.Visible and AlfaMundo.Visible() or Mu.Ventana.Visible(), "en pelea el mapa no abrió")
  trabado("el mapa abierto en pelea")
  TIEMPO(4)
  bloqueos(antes, "abrir el mapa en pelea")
  -- De cerca (como lo abre el juego, en tu zona): el terreno llega y tapa la pintura estirada.
  local vista, meta = Lz.FundidoTerreno()
  REVISA(meta > 0.9, "la vista de tu zona ya no pide el terreno (la prueba no mide nada): " .. tostring(meta))
  REVISA(vista > 0.9, "en pelea el terreno no aparece: " .. tostring(vista))
  local t, tm = Lz.Tapa()
  REVISA(tm > 0.9 and t > 0.9, ("en pelea el mapa se queda con la pintura borrosa: %.2f de %.2f"):format(t, tm))
  REVISA(Lz.PicoMosaicos() > 0, "en pelea no se pidió ni un pedazo de terreno")
  AlfaMundo.Alternar()
  REVISA(not Mu.Ventana.Visible(), "la tecla M no cierra el mapa en pelea")
  bloqueos(antes, "cerrar el mapa en pelea")
end)

PASO("cualquier ventana de Alfa abierta en plena pelea deja pasar tus teclas", function()
  local antes = #BLOQUEOS_BANCO
  N.Abrir("rutas")
  TIEMPO(1)
  trabado("la ventana de Alfa abierta en pelea")
  bloqueos(antes, "abrir la ventana de Alfa en pelea")
  pelea(false)
  TIEMPO(1)
  trabado("la ventana de Alfa al terminar la pelea")
  -- y sin pelea, el teclado de siempre (Tab, Enter en el botón) vuelve a servir
  local w = AlfaOptions
  REVISA(w:IsShown(), "la ventana de Alfa no abrió en pelea")
  REVISA(w:IsKeyboardEnabled(), "al terminar la pelea la ventana ya no atiende el teclado (Tab y Enter)")
  -- La pelea llega justo después de una tecla que la ventana se quedó (Tab): tus teclas vuelven.
  w:SetPropagateKeyboardInput(false)
  pelea(true)
  trabado("la pelea llegó con una tecla a medias")
  pelea(false)
  w:Hide()
end)

local win
PASO("las bolsas, abiertas por primera vez en plena pelea", function()
  local antes = #BLOQUEOS_BANCO
  pelea(true)
  teclaB()
  TIEMPO(1)
  -- 1.9.0: la primera apertura de las bolsas se arma por cuadros
  CUADROS_JUEGO(1, 60)
  win = V.Ventana("bolsas")
  REVISA(V.BolsasVisibles(), "en pelea la tecla B no abrió las bolsas de Alfa")
  REVISA(not B.Reemplazo.DelJuegoEnPelea(), "en pelea salen las bolsas del juego en vez de las de Alfa")
  bloqueos(antes, "abrir las bolsas en pelea")
  local n, llenas = casillas(win)
  REVISA(llenas == 5, "las bolsas abiertas en pelea no enseñan tus 5 objetos: " .. llenas .. " de " .. n .. " casillas")
  trabado("las bolsas abiertas en pelea")
  REVISA(not MANCHA.ContainerFrame:IsVisible(), "además de las de Alfa se ven las bolsas del juego")
  -- El clic derecho en la poción (casilla 3 de la mochila) la usa en plena pelea.
  local b = win.vivos[0] and win.vivos[0][3]
  REVISA(b and MANCHA.ClicDerecho(b) == "usado", "en pelea el clic derecho no usa la poción")
end)

PASO("saquear con las bolsas abiertas: lo nuevo aparece al momento", function()
  local antes = #BLOQUEOS_BANCO
  bolsas[0][5] = cosa(929, 1)
  bolsas[1][3] = cosa(4306, 4)
  FIRE_EVENT("BAG_UPDATE", 0) FIRE_EVENT("BAG_UPDATE", 1) FIRE_EVENT("BAG_UPDATE_DELAYED")
  TIEMPO(1)
  bloqueos(antes, "saquear en pelea con las bolsas abiertas")
  local _, llenas = casillas(win)
  REVISA(llenas == 7, "lo que sueltan en pelea no sale en las bolsas: " .. llenas .. " de 7 objetos")
end)

PASO("las casillas ya estaban hechas antes de esa pelea, sin cargar la entrada", function()
  REVISA(ALENTRAR == 0, "al entrar se crearon " .. tostring(ALENTRAR) .. " casillas que nadie pidió")
  REVISA(ANTES == 26, "la pelea empezó con " .. tostring(ANTES) .. " casillas de 26")
end)

PASO("cerrar y volver a abrir en la misma pelea", function()
  local antes = #BLOQUEOS_BANCO
  TIEMPO(0.5)
  teclaB()
  TIEMPO(1)
  REVISA(not V.BolsasVisibles(), "en pelea la tecla B no cierra las bolsas")
  teclaB()
  TIEMPO(1)
  REVISA(V.BolsasVisibles(), "en pelea la tecla B no vuelve a abrir las bolsas")
  FIRE(win.Cerrar, "OnClick", "LeftButton")
  TIEMPO(1)
  REVISA(not V.BolsasVisibles(), "en pelea la X no cierra las bolsas")
  bloqueos(antes, "abrir y cerrar las bolsas en pelea")
  teclaB()
  TIEMPO(1)
  pelea(false)
  TIEMPO(2)
  REVISA(V.BolsasVisibles(), "al terminar la pelea las bolsas no quedaron como estaban")
  REVISA((N.PendientesDeCombate and N.PendientesDeCombate() or 0) == 0, "quedaron cosas esperando la pelea")
  V.MostrarBolsas(false)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
