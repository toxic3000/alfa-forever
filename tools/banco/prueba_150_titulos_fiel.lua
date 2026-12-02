-- Prueba de la 1.5.0 (lo que vio el coordinador en las capturas del mapa): la flecha y la ruta
-- decían «Acepta "la misión 884"». En el juego, el título de una misión que aún no has visto
-- no llega al momento (C_QuestLog.GetTitleForQuestID da nil hasta que el servidor contesta a
-- RequestLoadQuestByID con QUEST_DATA_LOAD_RESULT), así que eso iba a salir a cada rato.
-- banco: BANCO_FIEL=1
--   1. Mientras el título no llega, nada a la vista dice «misión 884» / «quest 884» / «la misión
--      884»: ni la flecha, ni el rastreador, ni la lista de pasos, ni Hoy, ni el mapa. Va con quién
--      hablar («Habla con …») o «Acepta una misión aquí», y se le pidió el título al juego.
--   2. Al llegar el título, la flecha (V.Renombrar), el rastreador, la lista de pasos y Hoy lo dicen
--      solos, y siguen sin ningún número de misión.
-- Falla con HEAD: «la misión %d» a la vista.
PRUEBA_AREA("1.5.0 títulos de misión (fiel)")

-- Los títulos llegan tarde, como en el juego: nil hasta que el servidor contesta (aquí:
-- hasta `contestar()`), y entonces QUEST_DATA_LOAD_RESULT.
local conocidas, pedidas = {}, {}
local QL = C_QuestLog
QL.GetTitleForQuestID = function(q) return conocidas[q] end
QL.RequestLoadQuestByID = function(q) if type(q) == "number" and not conocidas[q] then pedidas[q] = true end end
local function contestar()
  for q in pairs(pedidas) do
    conocidas[q] = "Título " .. q
    pedidas[q] = nil
    FIRE_EVENT("QUEST_DATA_LOAD_RESULT", q, true)
  end
end
-- Los PNJ sí tienen nombre (el globo del juego).
-- 1.5.6 (integración): el nombre de mentira lleva el id en LETRAS («Grosk BAIIA» por 10880): con
-- la guía nueva el primer paso ya nombra al PNJ («Habla con Grosk …») y un id con cifras se
-- confundía con el número de una misión en la revisión de la flecha (`%d%d%d`). Un PNJ del
-- juego nunca trae cifras en su nombre; la revisión sigue igual de estricta.
local function enLetras(id) return (tostring(id):gsub("%d", function(d) return string.char(65 + tonumber(d)) end)) end
C_TooltipInfo = {
  GetHyperlink = function(link)
    local id = tonumber(tostring(link):match("^unit:Creature%-0%-0%-0%-0%-(%d+)%-"))
    return id and { lines = { { leftText = "Grosk " .. enLetras(id) } } } or nil
  end,
}

PRUEBA_ENTRAR() -- un orco de nivel 23 en Durotar: Alfa le elige su guía (como el juego)
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local V = N.Viaje
local format = string.format
for _ = 1, 6 do TIEMPO(1) end
-- (si no la eligió sola, se abre la sugerida: esta escena mira los títulos, no la elección)
if G and not G.Actual() and G.Sugerencias then
  local s = G.Sugerencias(1)[1]
  if s then G.Abrir(s.id) end
  for _ = 1, 4 do TIEMPO(1) end
end

local function limpio(s)
  s = tostring(s or "")
  return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""))
end
-- (letra por letra: «ó» son dos bytes y no cabe en un [oó] de Lua)
local PATRONES = { "[Mm]isión %d+", "[Mm]ision %d+", "MISIÓN %d+", "[Qq]uest %d+" }
-- Todo lo que se ve con un número de misión (las cadenas de texto a la vista).
local function conNumero()
  local malos = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and f:IsVisible() then
      local t = limpio(rawget(f, "_text"))
      for _, p in ipairs(PATRONES) do
        if t:find(p) then malos[#malos + 1] = t break end
      end
    end
  end
  return malos
end
local function abrirTodo()
  if AlfaRuta and AlfaRuta.MostrarGuia then pcall(AlfaRuta.MostrarGuia) end
  RUN_TIMERS(2)
  if AlfaRuta and AlfaRuta.VerPasos then pcall(AlfaRuta.VerPasos) end
  RUN_TIMERS(2)
  local A = rawget(_G, "Alfa") or N.A
  if A and A.Fire then pcall(A.Fire, "SHOW_OPTIONS", "inicio") end
  RUN_TIMERS(2)
  TIEMPO(1)
end

-- (guardia: con una guía elegida al entrar no hubo errores ni recursión, como el desborde de
-- pila que vio el agente del mapa en Rastreador.lua/Motor.lua con un arreglo a medias)
local erroresAlEntrar = #ERRORS
PASO("0. entrar con la guía elegida: ningún error ni recursión; cerrar la última tampoco", function()
  REVISA(erroresAlEntrar == 0, erroresAlEntrar .. " errores al entrar con la guía elegida: " .. tostring(ERRORS[1]))
  REVISA(G and G.Actual() ~= nil, "no hay guía al entrar")
  local n = #ERRORS
  local id = G.Actual() and G.Actual().id
  while #G.Pestanas() > 0 do G.CerrarPestana(1, true) end
  for _ = 1, 3 do RUN_TIMERS(2) TIEMPO(1) end
  if AlfaRuta and AlfaRuta.MostrarGuia then pcall(AlfaRuta.MostrarGuia) end
  RUN_TIMERS(2)
  local desborde = false
  for i = n + 1, #ERRORS do if tostring(ERRORS[i]):find("stack overflow", 1, true) then desborde = true end end
  REVISA(#ERRORS == n and not desborde, "sin guía (cerrada la última) hubo errores: " .. tostring(ERRORS[n + 1]))
  if id then G.Abrir(id) end
  for _ = 1, 4 do TIEMPO(1) end
end)

local paso0
PASO("1. sin el título todavía: nada dice el número de la misión", function()
  local a = G and G.Actual()
  REVISA(a ~= nil, "no hay guía al entrar")
  local t = V.DestinoActual()
  REVISA(t and G.EsMiDestino(t), "no hay flecha al paso de la guía")
  paso0 = G.PasoVivo()
  abrirTodo()
  local malos = conNumero()
  for k = 1, math.min(#malos, 8) do print("  a la vista: " .. malos[k]) end
  REVISA(#malos == 0, #malos .. " textos a la vista con el número de una misión (arriba)")
  REVISA(t and not (t.label or ""):find("%d%d%d"), "la flecha dice un número: " .. tostring(t and t.label))
  REVISA(next(pedidas) ~= nil, "no se le pidió al juego el título de ninguna misión")
  print("  la flecha dice: " .. tostring(t and t.label))
  -- (lo que vio el coordinador: el título del paso y su única meta decían los dos
  -- «Acepta una misión aquí», uno encima del otro)
  local R = rawget(_G, "AlfaRastreador")
  local function dentro(f)
    local p = f.GetParent and f:GetParent()
    for _ = 1, 12 do
      if not p then return false end
      if p == R then return true end
      p = p.GetParent and p:GetParent()
    end
    return false
  end
  local vistos, repetidos = {}, {}
  for _, f in ipairs(ALL_FRAMES()) do
    if R and rawget(f, "_kind") == "FontString" and f:IsVisible() and dentro(f) then
      local s = limpio(rawget(f, "_text"))
      if s:find("%a") and #s > 6 then
        if vistos[s] then repetidos[#repetidos + 1] = s end
        vistos[s] = true
      end
    end
  end
  REVISA(R ~= nil and R:IsVisible(), "el rastreador no está a la vista")
  REVISA(#repetidos == 0, "el rastreador dice lo mismo dos veces: " .. tostring(repetidos[1]))
end)

-- Cada página de Alfa y cada ventana que abre un comando de /alfa (salvo los que borran,
-- envían o cambian algo), todavía sin los títulos: ningún texto a la vista con «misión N».
local PELIGROSO = { "restablecer", "borrar", "olvidar", "reiniciar", "desinstalar", "eliminar", "quitar", "abandonar",
  "salir", "recargar", "reload", "reset", "desactivar", "vender", "destruir", "tirar", "report", "enviar", "comprar",
  "publicar", "invitar", "expulsar", "pantallas", "importar", "debug", "rl", "error", "zen", "escritorio", "calma" }
-- (y los que mueven la guía o la flecha: no abren ventanas y el paso 2 necesita la flecha de la guía)
local MUEVEN = { skip = true, skipleg = true, next = true, prev = true, way = true, llevame = true, ir = true,
  mision = true, spot = true, volver = true, arrow = true, seguro = true, reopen = true }
local function peligroso(c)
  for _, p in ipairs(PELIGROSO) do if c:find(p, 1, true) then return true end end
  return false
end
local function cerrarNuevas(base)
  for _, f in ipairs(ALL_FRAMES()) do
    if not base[f] and f.IsShown and f:IsShown() and f.Hide then
      local p = f.GetParent and f:GetParent()
      if p == nil or p == UIParent or base[p] then pcall(f.Hide, f) end
    end
  end
  local A = rawget(_G, "Alfa") or N.A
  local o = A and A.UI and A.UI.Options and A.UI.Options.frame
  if o and o.Hide then pcall(o.Hide, o) end
  if UIParent and not UIParent:IsShown() then UIParent:Show() end
  RUN_TIMERS(1)
end
PASO("1b. cada página y cada ventana de Alfa, sin los títulos: ningún «misión N» a la vista", function()
  local A = rawget(_G, "Alfa") or N.A
  local base = {}
  for _, f in ipairs(ALL_FRAMES()) do if f.IsShown and f:IsShown() then base[f] = true end end
  local malos, vistos = {}, 0
  local function mirar(donde)
    for _, t in ipairs(conNumero()) do malos[#malos + 1] = donde .. ": " .. t end
  end
  for _, spec in ipairs(N.modulos or {}) do
    if A and A.Fire then pcall(A.Fire, "SHOW_OPTIONS", spec.id) end
    RUN_TIMERS(2)
    vistos = vistos + 1
    mirar("página " .. tostring(spec.id))
    cerrarNuevas(base)
  end
  local cmds = {}
  if N.Comandos and N.Comandos.Lista then for _, c in ipairs(N.Comandos.Lista()) do cmds[#cmds + 1] = c.nombre end end
  for _, c in ipairs(cmds) do
    if type(c) == "string" and not peligroso(c) and not MUEVEN[c] then
      pcall(SlashCmdList.ALFA, c)
      RUN_TIMERS(2)
      vistos = vistos + 1
      mirar("/alfa " .. c)
      cerrarNuevas(base)
    end
  end
  print(format("  %d páginas y comandos revisados", vistos))
  REVISA(vistos > 40, "se revisaron muy pocas páginas y ventanas: " .. vistos)
  for k = 1, math.min(#malos, 12) do print("  a la vista: " .. malos[k]) end
  REVISA(#malos == 0, #malos .. " textos con el número de una misión en páginas o ventanas de Alfa (arriba)")
  -- (la guía, otra vez a la vista para el paso que sigue; lo que un comando puso a mano, fuera)
  if V.DestinoActual() and not G.EsMiDestino(V.DestinoActual()) then V.Soltar() end
  for _ = 1, 3 do RUN_TIMERS(2) TIEMPO(1) end
  abrirTodo()
end)

PASO("1c. el ayudante de todo Alfa (N.TituloMision) y los de cada módulo: nunca el número", function()
  REVISA(type(N.TituloMision) == "function", "falta N.TituloMision (Alfa_Nucleo/Diario.lua)")
  if not N.TituloMision then return end
  local t, sabido = N.TituloMision(424242)
  REVISA(not sabido and type(t) == "string" and not t:find("424242", 1, true), "N.TituloMision sin título dijo: " .. tostring(t))
  REVISA(pedidas[424242], "N.TituloMision no le pidió el título al juego")
  local Ru = NS_OF("Alfa_Rutas")
  local t2 = Ru and Ru.TituloMision and Ru.TituloMision(424243)
  REVISA(type(t2) == "string" and not t2:find("424243", 1, true), "Rutas (M.TituloMision) dijo: " .. tostring(t2))
  local t3 = Ru and Ru.Plan and Ru.Plan.Titulo and Ru.Plan.Titulo(424244)
  REVISA(t3 == nil or (type(t3) == "string" and not t3:find("424244", 1, true)), "Rutas/Plan dijo: " .. tostring(t3))
  -- al llegar, avisa una vez (quien lo pintó se rehace)
  local avisos = 0
  N.Escuchar("ALFA_TITULO_MISION", function(q) if q == 424242 then avisos = avisos + 1 end end)
  conocidas[424242] = "Título 424242"
  pedidas[424242] = nil
  FIRE_EVENT("QUEST_DATA_LOAD_RESULT", 424242, true)
  REVISA(avisos == 1, "al llegar el título no se avisó ALFA_TITULO_MISION una vez: " .. avisos)
  REVISA(N.TituloMision(424242) == "Título 424242", "ya llegado, N.TituloMision no da el título")
  pedidas[424243], pedidas[424244] = nil, nil
end)

PASO("2. al llegar el título, la flecha, el rastreador, los pasos y Hoy lo dicen solos", function()
  local esperadas = {}
  for q in pairs(pedidas) do esperadas[#esperadas + 1] = q end
  contestar()
  for _ = 1, 3 do RUN_TIMERS(2) TIEMPO(1) end
  local t = V.DestinoActual()
  local _, v = G.PasoVivo()
  local q = v and v.objetivos and v.objetivos[v.actual or 1] and v.objetivos[v.actual or 1].mision
  REVISA(q and conocidas[q], "la misión del paso vivo no recibió su título: " .. tostring(q))
  local titulo = q and conocidas[q]
  REVISA(t and titulo and (t.label or ""):find(titulo, 1, true),
    format("la flecha no cambió al título: %s (esperaba %s)", tostring(t and t.label), tostring(titulo)))
  local _, _, label = AlfaRuta.Distancia()
  REVISA(t and label == t.label, "el rastreador no dice lo mismo que la flecha: " .. tostring(label))
  abrirTodo()
  local visto = false
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and f:IsVisible() and titulo and limpio(rawget(f, "_text")):find(titulo, 1, true) then visto = true break end
  end
  REVISA(visto, "el título no se ve en ninguna parte (rastreador, pasos u Hoy)")
  local malos = conNumero()
  for k = 1, math.min(#malos, 8) do print("  a la vista: " .. malos[k]) end
  REVISA(#malos == 0, #malos .. " textos a la vista con el número de una misión (arriba)")
end)

PRUEBA_FIN()
