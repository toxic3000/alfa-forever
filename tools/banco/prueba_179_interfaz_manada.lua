-- banco: BANCO_COMPLETAS=1
-- Prueba de la 1.7.9 (interfaz, mejora 64): «Mi manada» compacta cuando nadie más usa Alfa.
--
-- Toxic: nadie más con Alfa entre 22 conectados; en Mi manada solo tocó «Seguir», y las guaridas, el llamado y
-- el plano eran botones apagados con el mismo «Nadie con Alfa te oye ahora» repetido. Ahora, mientras nadie más
-- con Alfa responde en la sesión, se juntan en un renglón con «Ver»; se abren solos en cuanto alguien responde
-- (de cualquier zona: se decide con la sesión, no con el primer segundo) y se quedan abiertos.
PRUEBA_AREA("1.7.9 interfaz manada")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
dofile("tools/banco/manada170.lua")
local T = M170
local MN = T.MN
local R = MN.Red
T.Compartir(true)
RUN_TIMERS(3)
if R.OlvidarCerca then R.OlvidarCerca() end
R.diag.recibidoEn = nil

local function abrir()
  A.Fire("SHOW_OPTIONS", "manada")
  RUN_TIMERS(3)
  return MN.Pagina.ui
end
-- Los botones de la manada que se ven apagados en el bloque de las guaridas.
local function apagados(b)
  local n = 0
  for _, x in ipairs({ b.Abrir, b.Llamar, b.Plano }) do
    if x:IsVisible() and x:IsEnabled() == false then n = n + 1 end
  end
  return n
end

local altoAbierto
PASO("1. nadie con Alfa responde: guarida, llamado y plano en un renglón", function()
  local ui = abrir()
  local g = ui and ui.guaridas
  if not REVISA(g, "la página de la manada no se armó") then return end
  REVISA(g.alfaJunto == true, "sin nadie que responda, las guaridas salen completas")
  REVISA(not g.Llamar:IsVisible() and not g.Plano:IsVisible() and not g.Abrir:IsVisible(),
    "siguen a la vista los botones de guarida, llamado y plano")
  REVISA(apagados(g) == 0, apagados(g) .. " botones apagados a la vista en las guaridas")
  REVISA(g.Junto and g.Junto:IsVisible() and tostring(g.Junto:GetText()):find("Nadie más con Alfa", 1, true),
    "el renglón no dice por qué están juntas: " .. tostring(g.Junto and g.Junto:GetText()))
  REVISA(g.VerTodo and g.VerTodo:IsVisible() and g.VerTodo:IsEnabled() ~= false, "no hay «Ver» para abrirlas")
  -- (lo de antes sigue sabiéndose: el botón de llamar no se puede tocar y su nota dice por qué)
  REVISA(not g.Llamar:IsEnabled() and tostring(g.LlamarNota:GetText()):find("Nadie con Alfa te oye", 1, true), "se perdió por qué no se puede llamar")
  print("PRUEBA: alto de las guaridas juntas: " .. math.floor(g:GetHeight()))
end)

PASO("2. «Ver» las abre en esta sesión", function()
  local ui = MN.Pagina.ui
  local g = ui.guaridas
  local junto = g:GetHeight()
  FIRE(g.VerTodo, "OnClick", "LeftButton")
  RUN_TIMERS(2)
  REVISA(g.alfaJunto == false and g.Llamar:IsVisible() and g.Plano:IsVisible() and g.Abrir:IsVisible(), "«Ver» no abrió las guaridas")
  altoAbierto = g:GetHeight()
  REVISA(altoAbierto > junto, "abiertas miden lo mismo que juntas")
  print(string.format("PRUEBA: guaridas %d (juntas) -> %d (abiertas)", junto, altoAbierto))
  -- (vuelven a juntarse solo si se olvida el «Ver»: otra sesión)
  MN.Pagina.guaridasVer = false
  MN.Pagina.Rehacer()
  RUN_TIMERS(2)
  REVISA(g.alfaJunto == true, "sin el «Ver» no se vuelven a juntar")
end)

PASO("3. alguien con Alfa responde (de otra zona): se abren solas y se quedan", function()
  local g = MN.Pagina.ui.guaridas
  T.lobo("Beto Ruiz", 0.5, 0.5, 12, "MAGE", 1436) -- (de otra zona: no te oye, pero respondió)
  RUN_TIMERS(3)
  MN.Pagina.Revisar()
  RUN_TIMERS(2)
  REVISA(g.alfaJunto == false and g.Llamar:IsVisible(), "alguien con Alfa respondió y las guaridas siguen juntas")
  -- Diez minutos después ya nadie te oye, pero en esta sesión alguien respondió: siguen abiertas.
  TIEMPO((R.CERCA_VALE or 600) + 5)
  MN.Pagina.Rehacer()
  RUN_TIMERS(2)
  REVISA(g.alfaJunto == false, "a los 10 minutos se volvieron a juntar (se decide con la sesión)")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
