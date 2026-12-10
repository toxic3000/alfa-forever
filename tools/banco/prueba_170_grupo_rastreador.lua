-- Prueba de la 1.7.0 (frente G: G4): el avance de tu grupo bajo cada objetivo del rastreador («Ana
-- 5/8 · Leo 8/8» y «A Ana le faltan 3»), de lo que ya publica el grupo de Alfa (sin un mensaje más).
-- Con el código de antes el rastreador no dice nada de tu grupo.
PRUEBA_AREA("1.7.0 grupo en el rastreador")
PRUEBA_ENTRAR()
dofile("tools/banco/manada170.lua")
local N = AlfaNucleo
local T = M170
local Ru = NS_OF("Alfa_Rutas")
local Rs = Ru.Rastreador
T.Guia()
local function fila(q)
  for _, f in ipairs(Rs.FilasMeta()) do if f:IsShown() and f.alfaMeta and f.alfaMeta.quest == q then return f end end
  return nil
end
local function sub(q) local f = fila(q) return f and f.Sub:IsShown() and f.Sub:GetText() or "" end

PASO("solo: nada de grupo", function()
  REVISA(not sub(33):find("Ana", 1, true), "salió un grupo que no tienes")
end)

PASO("en grupo: el avance de cada uno bajo el objetivo, y se pone al día solo", function()
  T.enGrupo({}, function()
    T.salidos = {}
    T.grupoDice("1R|33:5/8", "Ana")
    T.grupoDice("1R|33:8/8", "Leo")
    RUN_TIMERS(3)
    local t = sub(33)
    REVISA(t:find("Ana 5/8", 1, true) and t:find("Leo 8/8", 1, true), "no dice «Ana 5/8 · Leo 8/8»: " .. t)
    REVISA(t:find("A Ana le faltan 3", 1, true), "no dice a quién le faltan: " .. t)
    -- Sube la de Ana (un cambio del grupo): el rastreador lo dice sin que toques nada.
    T.grupoDice("1|33:7/8", "Ana")
    RUN_TIMERS(3)
    t = sub(33)
    REVISA(t:find("Ana 7/8", 1, true) and t:find("A Ana le falta 1", 1, true), "no se puso al día: " .. t)
    REVISA(T.cuantos("^1m|") == 0 and T.cuantos("^1n|") == 0, "preguntó a la manada por estar en grupo")
  end)
end)

PASO("en banda o al salir del grupo: nada", function()
  T.enGrupo({ banda = true }, function()
    T.grupoDice("1R|33:5/8", "Ana")
    RUN_TIMERS(3)
    Rs.Pintar()
    REVISA(not sub(33):find("Ana", 1, true), "en banda puso el avance de toda la banda")
  end)
  Rs.Pintar()
  RUN_TIMERS(3)
  REVISA(not sub(33):find("Ana", 1, true), "al salir del grupo se quedó: " .. sub(33))
end)

PASO("una meta con partes cuenta solo las suyas", function()
  local t
  CON(_G, { AlfaGrupo = { Progreso = function() return { { nombre = "Ana", cuentas = { { 10, 10 }, { 2, 5 } } } } end } }, function()
    T.enGrupo({}, function() t = Ru.RutaGrupo.TextoMeta({ t = "complete", quest = 101, partes = { 2 } }) end)
  end)
  REVISA(t == "Ana 2/5\nA Ana le faltan 3", "sumó lo que no es de esa meta: " .. tostring(t))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
