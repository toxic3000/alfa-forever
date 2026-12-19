-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.4 (datos, mejora 1): abrir la guía de un oficio no calcula de un jalón lo vivo por zona de cada material.
--
-- El juego de Toxic midió 85-119 ms al abrir la pestaña de una guía de oficio (pendiente desde la 1.7.1; la 1.7.2 ya la
-- armaba por pedazos). En el banco, Encantamiento seguía con un trozo de 24-28 ms: el tiempo que te falta (C.Tiempo) pide
-- por cada material «cuánto tarda juntarlo» (Conseguir.RitmoObjeto) y la primera vez de cada tipo de nodo cuenta las
-- zonas de todos sus grupos (AlfaRecoleccion.Zonas) sin un solo respiro, además dentro de un pcall (que no deja ceder).
-- Ahora, antes de preguntarlo, Conseguir.CalentarRitmo lo cuenta por pedazos (Zonas recibe `ceder`).
-- Falla con la 1.8.3: Zonas se llamaba sin ceder (un trozo de ~25 ms); pasa ahora.
PRUEBA_AREA("1.8.4 oficio")
local N = AlfaNucleo
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local Ru = NS_OF("Alfa_Rutas")
local Of = Ru.OficiosGuia
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()
CUADROS_JUEGO(2, 60)

PASO("las zonas vivas de los materiales se cuentan por pedazos (con ceder)", function()
  local R = rawget(_G, "AlfaRecoleccion")
  if not REVISA(type(R) == "table" and type(R.Zonas) == "function", "no existe AlfaRecoleccion.Zonas") then return end
  AlfaRuta.GuiaOficio(185) for _ = 1, 120 do CUADROS_JUEGO(1 / 60, 60) end -- (la primera guía carga cosas de todas)
  Ru.Conseguir.OlvidarRitmos() -- (lo vivo por zona vale 5 min: que cuente otra vez)
  local con, sin = 0, 0
  local zonas = R.Zonas
  R.Zonas = function(op, ...)
    if type(op) == "table" and type(op.ceder) == "function" then con = con + 1 else sin = sin + 1 end
    return zonas(op, ...)
  end
  AlfaRuta.GuiaOficio(333)
  local abierta
  for i = 1, 200 do
    CUADROS_JUEGO(1 / 60, 60)
    local g = Ru.Guia.Actual()
    if g and g.id == Of.Id(333) then abierta = i break end
  end
  R.Zonas = zonas
  print(string.format("PRUEBA: Zonas con ceder %d, sin ceder %d; la guía de Encantamiento abrió en el cuadro %s", con, sin, tostring(abierta)))
  REVISA(abierta ~= nil, "la guía de Encantamiento no abrió")
  REVISA(con > 0, "la guía no pidió ninguna zona viva (¿cambió el modo de contar el tiempo?)")
  REVISA(sin == 0, sin .. " cuentas de zonas viven sin respiro (un trozo de ~25 ms en el banco, 85-119 en el juego)")
end)

PASO("lo que te falta se sigue calculando", function()
  local t = Of.tiempos and Of.tiempos[Of.Id(333)]
  REVISA(t and type(t.seg) == "number" and t.seg > 0, "la guía de Encantamiento quedó sin su tiempo")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
