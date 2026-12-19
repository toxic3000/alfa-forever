-- Prueba de la 1.8.9 (paginas): Combate con menos botones.
--
-- Datos de su juego: Combate 8 botones que nunca tocó.
--   C1 «Tu última caída» no sale si nunca caíste;
--   C2 «Al caer», «Aviso si viene uno más» y «¿Puedo con esto?» van plegados (grupo «Más avisos»);
--   C3 «Cuántos en el top» y «Cuántos se anuncian» van plegados con el medidor.
-- Nada se pierde: «Más ajustes» los muestra y el buscador los despliega.
-- KPI: botones a la vista de 25 a 19 o menos.
PRUEBA_AREA("1.8.9 combate")
PRUEBA_ENTRAR()
dofile("tools/banco/paginas189.lua")
local A, N = Alfa, AlfaNucleo
local MC = NS_OF("Alfa_Combate")
local O = N.Ventana

local function tiene(lista, txt)
  for _, x in ipairs(lista) do if tostring(x):find(txt, 1, true) then return true end end
  return false
end

PASO("los botones a la vista bajan", function()
  MC.SetOpt("paginaCompleta", false)
  local v = P189.Abrir("combate")
  REVISA(v, "no abrió Combate")
  local e = P189.Etiquetas(v)
  print("botones a la vista: " .. #e)
  REVISA(#e <= 19, "Combate tiene " .. #e .. " botones a la vista (19 o menos)")
end)

PASO("C1: sin caídas, no hay tarjeta «Tu última caída»", function()
  local e = P189.Textos(N.Ventana.view)
  REVISA(not tiene(e, "Tu última caída"), "la tarjeta «Tu última caída» sale sin ninguna caída")
end)

PASO("C2/C3: lo raro está plegado", function()
  local f = P189.Filas(N.Ventana.view)
  for _, t in ipairs({ "Al caer, lo que te tumbó", "Aviso si viene uno más", "¿Puedo con esto?", "Cuántos en el top", "Cuántos se anuncian" }) do
    REVISA(not tiene(f, t), "«" .. t .. "» se ve sin pedir «Más ajustes»")
  end
end)

PASO("«Más ajustes» los muestra", function()
  MC.SetOpt("paginaCompleta", true)
  N.RehacerPagina(N.Ventana.view)
  TIEMPO(3)
  local f = P189.Filas(N.Ventana.view)
  for _, t in ipairs({ "Al caer, lo que te tumbó", "Aviso si viene uno más", "¿Puedo con esto?", "Cuántos en el top", "Cuántos se anuncian" }) do
    REVISA(tiene(f, t), "con «Más ajustes», falta «" .. t .. "»")
  end
  MC.SetOpt("paginaCompleta", false)
end)

PASO("el buscador encuentra «Aviso si viene uno más»", function()
  local g = O.Buscar("viene uno")
  local hallado = false
  for _, x in ipairs(g or {}) do
    for _, c in ipairs(x.controls or {}) do
      if tostring(c.label):find("viene uno", 1, true) and c.key == "combate.vieneUno" then hallado = true end
    end
  end
  REVISA(hallado, "el buscador no encuentra «Aviso si viene uno más»")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
