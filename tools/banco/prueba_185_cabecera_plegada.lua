-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Prueba de la 1.8.5 (recuadro, mejora 9): la línea de la cabecera nunca queda cortada, ni por un píxel.
--
-- prueba_170_recuadro avisaba «CORTADO shot-recuadro-plegado (ancho): 14 de 21 pasos · 75 % · ≈ 1 h 30 min más»: la
-- cuenta de Alfa decía que el texto medía 223 de 224 y el dibujo real lo cortaba. Ahora la cabecera deja 3 píxeles de
-- margen (Rs.MARGEN_CABECERA) y, si no cabe, quita primero los pasos y luego el tiempo. Con el código de antes, la foto
-- sale con «CORTADO» (tools/falla_antes.py cuenta esa línea).
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.8.5 cabecera plegada")
local T = R170
T.Poner({ { 322, true }, { 691, true }, 1275, 204 })
local N = T.Entrar()
local Ru = T.Ru
local Rs = Ru.Rastreador
T.Recuadro()
Rs.Mostrar()
dofile("tools/banco/recuadro170.lua")
local C = R170C
local pintar = C.pintar

PASO("la cabecera de Cocina, plegada y no, cabe con margen", function()
  REVISA(Ru.OficiosGuia.Abrir(185), "no abrió la guía de Cocina")
  T.Correr() pintar()
  local c = Rs.Piezas().cab
  for _, ancho in ipairs({ false, 440, 344, 310, 285, 260 }) do
    N.PonerAjuste("rutas.rastreadorAncho", ancho or nil) RUN_TIMERS(1)
    for _, pleg in ipairs({ false, true }) do
      Rs.Plegar(pleg) pintar()
      local usado = N.Kit.AnchoTexto(c.Sub)
      REVISA(usado <= c.alfaAnchoTitulo - 3, ("ancho %s%s: «%s» mide %d de %d"):format(tostring(ancho), pleg and ", plegada" or "", c.Sub:GetText(), usado, c.alfaAnchoTitulo))
    end
  end
  N.PonerAjuste("rutas.rastreadorAncho", nil) RUN_TIMERS(1)
  Rs.Plegar(true) pintar()
  T.Foto("recuadro-plegado-cocina")
  Rs.Plegar(false) pintar()
end)

PRUEBA_FIN()
