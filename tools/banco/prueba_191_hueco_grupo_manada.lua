-- Prueba de la 1.9.1 (huecos): que te vean en el mapa, y seguir a un lobo con la flecha.
--   La pregunta: desde el botón de la página; «Ahora no» no comparte y «Sí, que me vean» sí.
--   Seguir: por comando; la flecha va a su punto y se mueve con él; otro destino, «parar» y perderle el rastro la sueltan.
--   /alfa manada estado: dice lo que de verdad pasa.
PRUEBA_AREA("1.9.1 hueco: seguir y compartir")
PRUEBA_ENTRAR()
dofile("tools/banco/manada170.lua")
local N, K = AlfaNucleo, AlfaNucleo.Kit
local T = M170
local MN = T.MN
local S = MN.Seguir
local function Nav() return N.Viaje end
local function dijo(t) for i = #T.dichos, 1, -1 do if T.dichos[i]:find(t, 1, true) then return T.dichos[i] end end end
local function correr(c) T.dichos = {} SlashCmdList.ALFA(c) RUN_TIMERS(2) end
local function boton(que)
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() and f.GetScript and f:GetScript("OnClick") and type(rawget(f, "Texto")) == "table" and f.Texto.GetText and f.Texto:GetText() == que then return f end
  end
end
local function clic(que)
  local b = boton(que)
  REVISA(b, "no se ve el botón «" .. que .. "»")
  if b then CLIC(b) TIEMPO(1) end
end

PASO("la pregunta: «Ahora no» no comparte; «Sí, que me vean» sí, y ya no la ofrece", function()
  N.PonerAjuste("manada.compartir", false)
  N.Abrir("manada") TIEMPO(2)
  clic("Que me vean en el mapa")
  REVISA(K.DialogoAbierto() and boton("Ahora no"), "no preguntó antes de compartir")
  REVISA(N.Get("manada", "compartir") ~= true, "compartió antes de que contestaras")
  clic("Ahora no")
  REVISA(not K.DialogoAbierto() and N.Get("manada", "compartir") == false, "«Ahora no» compartió o dejó la pregunta abierta")
  clic("Que me vean en el mapa")
  clic("Sí, que me vean")
  REVISA(N.Get("manada", "compartir") == true, "«Sí, que me vean» no compartió")
  TIEMPO(2)
  REVISA(not boton("Que me vean en el mapa"), "ya compartes y lo sigue ofreciendo")
  N.CerrarVentana()
end)

local function punto()
  local t = Nav().DestinoActual()
  return t and t.map, t and t.x, t and t.y
end
local function aAna() local t = Nav().DestinoActual() return t ~= nil and t.label == "Ana" end
local function casi(a, b) return type(a) == "number" and math.abs(a - b) < 0.5 end

PASO("seguir por su nombre: la flecha va a su punto y se mueve con él", function()
  T.Compartir(true)
  T.lobo("Ana", 0.50, 0.60)
  correr("manada seguir ana")
  REVISA(aAna() and S.Actual() and S.Actual().nombre == "Ana" and dijo("Siguiendo el rastro de Ana"), "no la sigue: " .. tostring(T.dichos[#T.dichos]))
  local m, x, y = punto()
  REVISA(m == 1429 and casi(x, 50) and casi(y, 60), ("la flecha no va a su punto: %s %s %s"):format(tostring(m), tostring(x), tostring(y)))
  T.lobo("Ana", 0.55, 0.62)
  TIEMPO(4)
  m, x, y = punto()
  REVISA(casi(x, 55) and casi(y, 62), ("caminó y la flecha se quedó: %s %s"):format(tostring(x), tostring(y)))
  REVISA(S.Actual(), "al moverse la dejó de seguir")
end)

PASO("«estado» dice a quién sigues, si te ven y cuántos hay a la vista", function()
  local lineas = {}
  CON(N, { LineaChat = function(t) lineas[#lineas + 1] = tostring(t) end }, function() correr("manada estado") end)
  local todo = table.concat(lineas, "\n")
  REVISA(todo:find("La manada te ve en el mapa: sí", 1, true), "no dice que te ven")
  REVISA(todo:find("Siguiendo a Ana.", 1, true), "no dice a quién sigues")
  REVISA(todo:find("A la vista: 1 de la manada", 1, true), "la cuenta de lobos no es 1:\n" .. todo)
  REVISA(todo:find("recibidos: 2", 1, true) and todo:find("Lo que llega, por tipo: P ×2", 1, true), "no cuenta los dos mensajes que llegaron:\n" .. todo)
end)

PASO("«parar» la suelta (la flecha vuelve a la guía); sin seguir a nadie, lo dice", function()
  correr("manada parar")
  REVISA(S.Actual() == nil and not aAna(), "la flecha sigue puesta en Ana")
  correr("manada parar")
  REVISA(dijo("No estás siguiendo a nadie."), "no dijo que no sigues a nadie")
  correr("manada seguir zutano")
  REVISA(S.Actual() == nil and dijo("No encontramos a \"zutano\""), "no dijo que no está")
end)

PASO("si pones otro destino, deja de seguir y lo dice una vez, sin quitarte el nuevo", function()
  T.lobo("Ana", 0.50, 0.60)
  correr("manada seguir ana")
  local mio = Nav().Destino(1429, 30, 30, "Mi punto")
  TIEMPO(8)
  REVISA(S.Actual() == nil and dijo("dejaste de seguir a Ana"), "no avisó que la flecha tomó otro destino")
  local _, x = punto()
  REVISA(Nav().DestinoActual() == mio and casi(x, 30), "perdió el destino que pusiste")
  Nav().Soltar()
end)

PASO("si deja de compartir, a su tiempo se pierde el rastro y la flecha se suelta", function()
  T.lobo("Ana", 0.50, 0.60)
  correr("manada seguir ana")
  REVISA(S.Actual(), "no la sigue")
  local n = 0
  while S.Actual() and n < 60 do TIEMPO(10) n = n + 1 end
  print("KPI rastro perdido a los " .. n * 10 .. " s (caduca a los " .. tostring(MN.Gente.CADUCA) .. ")")
  REVISA(dijo("Perdimos el rastro de Ana"), "no avisó que perdió el rastro")
  REVISA(not aAna(), "la flecha se quedó en el último punto")
end)
PRUEBA_FIN()
