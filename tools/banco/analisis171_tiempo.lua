-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L1): de que tocas «Empezar» a que la ruta está puesta, en segundos de juego a 60 cuadros por segundo
-- (meta < 1 s), y el cuadro más largo de trabajo de fondo mientras tanto. Corre con la 1.7.0 y con la 1.7.1.
PRUEBA_AREA("1.7.1 tiempo")
dofile("tools/banco/ruta170.lua")
local T = R170
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
local N = T.Entrar()
RELOJ_FIEL()
local Ru = T.Ru
local Ta, H = Ru.Tareas, AlfaRuta.Hacer
local function quieto() for _ = 1, 60 do CUADROS_JUEGO(0.5, 60) if not Ta.Alguna() then CUADROS_JUEGO(1, 60) if not Ta.Alguna() then return end end end end
local LARGO = { { 322, true }, 1275, 204, 1199, 303, { 657, true }, { 691, true }, { 642, true }, { 651, true }, 681, 663, 665, 647, 684, 685, 8155, 8260, 8261 }
local CASOS = {
  { "entregar (su registro)", T.REGISTRO, { "entregar" } },
  { "entregar y cerca", T.REGISTRO, { "entregar", "cerca" } },
  { "entregar, cerca y mandados", T.REGISTRO, { "entregar", "cerca", "mandados" } },
  { "entregar y cerca, 18 misiones", LARGO, { "entregar", "cerca" } },
}
for _, c in ipairs(CASOS) do
  for vez = 1, 2 do
    H.Terminar(true)
    T.Poner(c[2]) T.Ir(1417, 0.506, 0.450) T.Diario()
    for _, k in ipairs({ "entregar", "cerca", "oro", "mandados" }) do H.Elegir(k, false) end
    quieto()
    collectgarbage() collectgarbage("stop")
    for _, k in ipairs(c[3]) do H.Elegir(k, true) end
    -- (ALFA_VENTANA=1: con la ventana abierta, como el jugador: ve las cuentas y luego toca Empezar)
    if os.getenv("ALFA_VENTANA") and H.Mirar then H.Mirar() quieto() end
    N.Tarea.Reiniciar()
    local abre = false
    local abrir = Ru.Guias.Abrir
    Ru.Guias.Abrir = function(...) abre = true return abrir(...) end
    H.Empezar()
    local seg = T.Cuadros(function() return abre end, 20, 60)
    Ru.Guias.Abrir = abrir
    CUADROS_JUEGO(0.2, 60)
    collectgarbage("restart")
    print(string.format("TIEMPO %-32s vez %d: %.2f s; cuadro de fondo más largo %.1f ms%s", c[1], vez, abre and seg or -1, N.Tarea.Medidas().max,
      N.Tarea.Medidas().quien and (" (" .. N.Tarea.Medidas().quien .. ")") or ""))
  end
end
PRUEBA_FIN()
