-- Prueba de la 1.7.7: una sola lista de mejoras, la honesta (mejora 33).
--
-- Dos respuestas a «¿qué me pongo después?»: la página «Equipo» (E.Buscar sin filtro, con los pesos del plan) traía
-- piezas del otro bando, de una misión que no puedes tomar o que caen al 1 %, y tu ficha (Floja.lua) sí filtraba. Ahora la
-- página, sin opciones, usa el mismo filtro, los mismos pesos (con tu plan activo) y el mismo orden: la pieza que dice tu
-- ficha es la primera de su ranura, y todo lo que sale dice de dónde sale.
PRUEBA_AREA("1.7.7 una sola lista de mejoras")
JUGADOR_TOXIC()
GetMoney = function() return 500000 end
PRUEBA_ENTRAR()
dofile("tools/banco/floja172.lua")
local N = AlfaNucleo
local B = NS_OF("Alfa_Builds")
local Fl = B.Floja

local function pagina(b)
  local res, listo = nil, false
  local ok, razon = B.Equipo.Buscar(b, function(r) res, listo = r, true end)
  REVISA(ok, "la página no pudo buscar: " .. tostring(razon))
  local n = 0
  while ok and not listo and n < 4000 do TIEMPO(0.03) n = n + 1 end
  REVISA(listo, "la búsqueda de la página no terminó")
  return res
end

local ficha
PASO("tu ficha elige su pieza", function()
  F172.Vestir({ floja = 3 })
  Fl.Olvidar()
  local b = B.BuildElegido()
  REVISA(b, "no hay plan elegido")
  if b then B.Pesos.Activar(b) end
  ficha = F172.Buscar()
  REVISA(type(ficha) == "table" and ficha.id, "tu ficha no encontró nada que comparar")
end)

PASO("la página dice lo mismo y solo lo que puedes ir a buscar", function()
  local b = B.BuildElegido()
  if not (b and ficha) then return end
  local res = pagina(b)
  if not res then return end
  local sinFuente, total = 0, 0
  local primera
  for _, gr in ipairs(res.grupos) do
    for _, it in ipairs(gr.items) do
      total = total + 1
      if not it.fuente then sinFuente = sinFuente + 1 end
    end
    if gr.clave == ficha.grupo then primera = gr.items[1] and gr.items[1].id end
  end
  print(("PRUEBA: ficha %s en %s; página %d piezas, primera de esa ranura %s"):format(tostring(ficha.id), tostring(ficha.grupo), total, tostring(primera)))
  REVISA(total > 0, "la página no trae nada")
  REVISA(sinFuente == 0, sinFuente .. " de " .. total .. " piezas de la página no se pueden ir a buscar (sin de dónde sale)")
  REVISA(primera == ficha.id, "la página y tu ficha no coinciden en " .. tostring(ficha.grupo) .. " (" .. tostring(primera) .. " / " .. tostring(ficha.id) .. ")")
  B.Pesos.Desactivar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
