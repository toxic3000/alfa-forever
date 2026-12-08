-- banco: BANCO_FIEL=1
-- 1.5.9 (bugs, del nº 3): tres ajustes que se veían y no hacían nada desde la 1.5.0: «Saltar las misiones
-- grises», «Al terminar una guía: seguir solo» y «Mientras estás aquí». Con las guías de verdad.
PRUEBA_AREA("ajustes revividos")
JUGADOR_TOXIC()
local nivel, activas, hechas = 35, {}, {}
UnitLevel = function() return nivel end
UnitEffectiveLevel = UnitLevel
C_QuestLog.IsOnQuest = function(q) return activas[q] == true end
C_QuestLog.IsQuestFlaggedCompleted = function(q) return hechas[q] == true end
C_QuestLog.GetAllCompletedQuestIDs = function() local t = {} for q in pairs(hechas) do t[#t + 1] = q end return t end
FIEL_POSICION(0, -3809, -829) -- Puerto de Menethil
ENTRAR_FIEL({ asentado = true })
local N, G, AD = AlfaNucleo, AlfaGuia, AlfaDatos
local P = G._p
AD.Cargar()

local function abrir(id)
  for _ = 1, #G.Pestanas() do G.CerrarPestana(1) end
  G.Abrir(id)
  -- (1.5.9b: una guía de nivel sigue al jugador y deja atrás lo gris sola; estos ajustes se miran en su orden)
  local Ad = NS_OF("Alfa_Rutas").AlDia
  if Ad.PuedeDeshacer() then Ad.Deshacer() end
  CUADROS_JUEGO(2, 10)
  local a = G.Actual()
  return a and a.id == id and a or nil
end
-- Las misiones de la guía: { [q] = lo que pasa con sus metas ("na" | "si") }
local function misiones(a)
  P.Pedir(true)
  local t = {}
  for i, p in ipairs(a.pasos) do
    for j, o in ipairs(p.objetivos) do
      if o.mision then
        local e, _, _, por = P.EstadoObjetivo(o, P.DeGuia(a.id), p, j)
        if por ~= "raza" and por ~= "clase" and por ~= "oficio" and por ~= "tras" and por ~= "camino" then
          t[o.mision] = (e == "na") and "na" or t[o.mision] or "si"
        end
      end
    end
  end
  return t
end
local function saltadas(a)
  local n = 0
  for _, e in pairs(misiones(a)) do if e == "na" then n = n + 1 end end
  return n
end

PASO("saltar las grises: apagado, ninguna se salta", function()
  nivel = 42 -- la guía es 30-40: a tu nivel, las de 33 o menos ya son grises
  local a = abrir("a/humano/4")
  if not REVISA(a, "no abrió a/humano/4") then return end
  REVISA(saltadas(a) == 0, "apagado y se saltó " .. saltadas(a))
end)

PASO("prendido: se saltan las grises y solo ellas, menos la que otra pide", function()
  local a = G.Actual()
  N.PonerAjuste("behavior.skipGrey", true)
  CUADROS_JUEGO(1, 10)
  local t, tope = misiones(a), AD.NivelGris(nivel)
  local sal, mal = 0, {}
  for q, e in pairs(t) do
    local m = AD.Mision(q)
    local gris = m and m.nivel and m.nivel <= tope
    if e == "na" then
      sal = sal + 1
      if not gris then mal[#mal + 1] = q end
    elseif not gris then
      -- lo que esta pide antes tiene que seguir en la guía
      for _, x in ipairs(m and m.antes or {}) do if t[x] == "na" then mal[#mal + 1] = x end end
    end
  end
  REVISA(sal > 0, "prendido, no se saltó ninguna gris")
  REVISA(#mal == 0, "se saltó lo que no debía: " .. table.concat(mal, ", "))
  local vivo = G.PasoVivo()
  for _, o in ipairs(vivo and a.pasos[vivo].objetivos or {}) do
    REVISA(not (o.mision and t[o.mision] == "na"), "el paso de ahora es de una gris")
  end
end)

PASO("la gris que ya llevas sigue; y al apagarlo vuelven todas", function()
  local a = G.Actual()
  local q
  for k, e in pairs(misiones(a)) do if e == "na" then q = k break end end
  if not REVISA(q, "no hay gris que probar") then return end
  activas[q] = true
  P.Olvidar()
  REVISA(misiones(a)[q] == "si", "llevas la " .. q .. " y la guía la esconde")
  activas = {}
  N.PonerAjuste("behavior.skipGrey", false)
  CUADROS_JUEGO(1, 10)
  REVISA(saltadas(a) == 0, "apagado, siguen saltadas " .. saltadas(a))
  nivel = 35
end)

-- Terminar la guía como un jugador: ya en su último paso, lo saltas.
local function terminar(id)
  local a = abrir(id)
  if not REVISA(a, "no abrió " .. id) then return end
  G.SaltarHasta(a.total)
  CUADROS_JUEGO(1, 10)
  REVISA(G.PasoVivo() ~= nil, "la guía ya estaba terminada: no prueba nada")
  for _ = 1, 5 do if G.Actual().id == id and G.PasoVivo() then G.Omitir(G.PasoVivo()) end end
  CUADROS_JUEGO(4, 10)
end
local function unaSola() -- una guía de nivel con una sola que le siga
  for _, f in ipairs(G.Lista()) do
    if f.categoria == "nivel" and f.id:find("^a/humano") and #G.Siguientes(f.id) == 1 then return f.id, G.Siguientes(f.id)[1] end
  end
end

PASO("al terminar una guía: «Preguntarme» pregunta; «Seguir solo» abre la que sigue", function()
  local id, sig = unaSola()
  if not REVISA(id, "no hay guía con una sola que siga") then return end
  N.PonerAjuste("behavior.guideEnd", "ask") -- (1.5.9b: de fábrica sigue solo)
  terminar(id)
  REVISA(G.Actual().id == id, "sin pedirlo, te cambió de guía")
  N.PonerAjuste("behavior.guideEnd", "continue")
  for k, g in pairs(P.estado.guias) do if k == id then g.omitidos, g.fin = {}, nil end end
  terminar(id)
  -- (1.5.9b: la que ya pasaste de nivel se brinca)
  local nivel = UnitLevel("player")
  while (tonumber(G.Ficha(sig).hasta) or 99) <= nivel and #G.Siguientes(sig) == 1 do sig = G.Siguientes(sig)[1] end
  REVISA(G.Actual() and G.Actual().id == sig, "«Seguir solo» no abrió la que sigue (" .. tostring(G.Actual() and G.Actual().id) .. ")")
  local n = 0
  for _, t in ipairs(G.Pestanas()) do if t.id == id then n = n + 1 end end
  REVISA(n == 0, "la que terminaste se quedó abierta en otra pestaña")
end)

PASO("la tarjeta de «Final de…» se va al cambiar de guía", function()
  local id = unaSola()
  N.PonerAjuste("behavior.guideEnd", "ask")
  for _, g in pairs(P.estado.guias) do g.omitidos, g.fin = {}, nil end
  terminar(id)
  local Rs = NS_OF("Alfa_Rutas").Rastreador
  REVISA(Rs.Fin() ~= nil, "al terminar no salió la tarjeta: no prueba nada")
  REVISA(abrir("a/humano/4"), "no abrió a/humano/4")
  REVISA(Rs.Fin() == nil, "con otra guía abierta sigue la tarjeta «Final de…» de la de antes")
  N.PonerAjuste("behavior.guideEnd", "continue")
end)

PASO("«Seguir solo» no te saca de una guía que abriste ya terminada", function()
  local id = unaSola()
  REVISA(abrir(id), "no abrió " .. tostring(id))
  CUADROS_JUEGO(4, 10)
  REVISA(G.Actual().id == id, "abriste una guía hecha y Alfa te cambió a " .. tostring(G.Actual().id))
  N.PonerAjuste("behavior.guideEnd", "ask")
end)

local function textos(f, out)
  out = out or {}
  if not f:IsVisible() then return out end
  for _, r in ipairs({ f:GetRegions() }) do
    if r.GetText and r:IsVisible() then out[#out + 1] = tostring(r:GetText() or "") end
  end
  for _, h in ipairs({ f:GetChildren() }) do textos(h, out) end
  return out
end
PASO("«Mientras estás aquí»: con su interruptor apagado, no sale", function()
  for _, g in pairs(P.estado.guias) do g.omitidos = {} end
  local a = abrir("a/humano/4")
  local vivo = G.PasoVivo()
  -- donde da una misión de más adelante
  for i = vivo + 1, vivo + 30 do
    local p = a.pasos[i]
    for j, o in ipairs(p and p.objetivos or {}) do
      if o.tipo == "aceptar" and P.EstadoObjetivo(o, P.DeGuia(a.id), p, j) == "abierta" then
        local l = P.Lugar(o, 0, -3809, -829)
        if l and l.c == 0 and #G.Cerca() == 0 then FIEL_POSICION(0, l.x or l.wx, l.y or l.wy) CUADROS_JUEGO(5, 10) end
      end
    end
  end
  if not REVISA(#G.Cerca() > 0, "no hay nada cerca: no prueba nada") then return end
  local Rs = NS_OF("Alfa_Rutas").Rastreador
  N.PonerAjuste("rutas.rastreadorEsencial", false) -- (en «solo lo esencial» sale con el ratón encima)
  local function sale()
    Rs.Pintar()
    for _, t in ipairs(textos(AlfaRastreador)) do
      if t:upper():find("MIENTRAS EST", 1, true) then return true end
    end
    return false
  end
  REVISA(sale(), "prendido, no sale en el rastreador")
  N.PonerAjuste("behavior.whileHere", false)
  REVISA(not sale(), "apagado, sigue saliendo")
  N.PonerAjuste("behavior.whileHere", true)
  REVISA(sale(), "prendido otra vez, no regresó")
end)

PRUEBA_FIN()
