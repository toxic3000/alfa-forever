-- Prueba de la 1.8.3 (45): talentos desde la tarjeta de nivel.
--
-- Datos de Toxic: abrió Talentos 14 veces y tocó «Aplicar» 2; la tarjeta «¡Nivel N!» no decía qué talento sigue. Ahora dice
-- «2 puntos de talento (sigue Golpe Mortal)» y su botón es «Aplicar» (el mismo diálogo de Talentos).
PRUEBA_AREA("1.8.3 talento en la tarjeta de nivel")
BANCO_MOMENTOS = true
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local nivel = 23
UnitLevel = function() return nivel end
local aplicados = 0
AlfaBuilds = { SiguienteTalento = function() return { nombre = "Golpe Mortal", libres = 2, ahora = true } end,
  Aplicar = function() aplicados = aplicados + 1 end, Abrir = function() end }
local partes
N.FestejoNivel = function(lv, items) partes = items return true end
N.Ajuste = N.Ajuste

PASO("subes de nivel con puntos de talento", function()
  nivel = 24
  FIRE_EVENT("PLAYER_LEVEL_UP", 24)
  TIEMPO(20)
  REVISA(type(partes) == "table", "el resumen de nivel no armó sus partes")
  local t
  for _, p in ipairs(partes or {}) do if p.clave == "talento" then t = p end end
  REVISA(t, "el resumen no trae la parte de talento")
  if not t then return end
  print("texto: " .. tostring(t.texto) .. " / botón: " .. tostring(t.boton and t.boton.texto))
  REVISA(tostring(t.texto):find("Golpe Mortal", 1, true), "no dice qué talento sigue")
  REVISA(t.boton and t.boton.texto == "Aplicar", "el botón no es «Aplicar»")
  if t.boton then t.boton.alClic() end
  REVISA(aplicados == 1, "«Aplicar» no llegó a Talentos")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
