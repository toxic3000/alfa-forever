-- Prueba de la 1.8.9 (paginas): Enciclopedia, «Búsquedas a un clic» más corta.
--
-- Datos de su juego: Enciclopedia 15 botones sin tocar; seis tarjetas decían «Ya hecha».
--   E1 tres a la vista y «Ver todas / N más»; las tuyas, primero; «Ver todas» las muestra todas.
PRUEBA_AREA("1.8.9 enciclopedia")
PRUEBA_ENTRAR()
dofile("tools/banco/paginas189.lua")
local A, N = Alfa, AlfaNucleo
local ME = NS_OF("Alfa_Enciclopedia")

local function cuenta(lista, txt)
  local n = 0
  for _, x in ipairs(lista) do if tostring(x):find(txt, 1, true) then n = n + 1 end end
  return n
end

PASO("E1: tres búsquedas hechas y «Ver todas»", function()
  ME.masBusquedas = nil
  local v = P189.Abrir("enciclopedia")
  REVISA(v, "no abrió la Enciclopedia")
  local e = P189.Etiquetas(v)
  local hechas = cuenta(e, "Ya hecha")
  print("búsquedas hechas a la vista: " .. hechas)
  REVISA(hechas <= 3, "salen " .. hechas .. " búsquedas «Ya hecha» (3 o menos)")
  REVISA(cuenta(e, "Ver todas") == 1, "falta «Ver todas»")
  REVISA(#e <= 16, "la página trae " .. #e .. " botones (16 o menos)")
end)

PASO("E1: «Ver todas» las muestra y «Ver menos» las vuelve a plegar", function()
  ME.masBusquedas = true
  N.RehacerPagina(N.Ventana.view)
  TIEMPO(3)
  local e = P189.Etiquetas(N.Ventana.view)
  REVISA(cuenta(e, "Ya hecha") == #ME.Busquedas.LISTAS, "con «Ver todas» salen " .. cuenta(e, "Ya hecha") .. " de " .. #ME.Busquedas.LISTAS)
  REVISA(cuenta(e, "Ver menos") == 1, "falta «Ver menos»")
  ME.masBusquedas = nil
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
