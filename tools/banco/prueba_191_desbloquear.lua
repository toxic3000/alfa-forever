-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Prueba de la 1.9.1 (19): armar la guía que desbloquea una misión no pasa de 8 ms en un cuadro.
--
-- En el juego de Toxic: «El trabajo de fondo más largo tardó 12,3 ms (Tareas.lua «desbloquear» al terminar)». Pensarla ya
-- iba por pedazos; lo de una sola vez era el final: guardar la guía, abrirla, evaluarla, poner la flecha y mostrar el
-- recuadro. Se mide lo mismo que mide el juego (N.Tarea.Medidas, por tarea).
PRUEBA_AREA("1.9.1 desbloquear")
dofile("tools/banco/lento.lua")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local Ru = T.Ru
Ru.Rastreador.Mostrar()
T.Correr()
local QID = 681
local TOPE = 4 * LENTO.factor -- (8 ms con la PC lenta x2, que es donde el banco da lo que midió su juego: 11 a 12 ms)
RELOJ_FIEL() LENTO.Instalar()

local peorFin, quien = 0, nil
do -- (cada pedazo que cierra una tarea, con su nombre)
  local Tr = N.Tarea
  local cerrar = Tr.Cerrar
  Tr.Cerrar = function(t0, nombre, ...)
    local d = debugprofilestop() - (tonumber(t0) or debugprofilestop())
    if type(nombre) == "string" and nombre:find("desbloquear", 1, true) and nombre:find("al terminar", 1, true) and d > peorFin then peorFin, quien = d, nombre end
    return cerrar(t0, nombre, ...)
  end
end
local function armar()
  local bien
  Ru.Recoger.Desbloquear(QID, function(ok) bien = ok end)
  for _ = 1, 1800 do CUADRO_JUEGO(1 / 60) if bien ~= nil then break end end
  return bien
end

PASO("la guía queda armada, abierta y con su flecha", function()
  local mejor
  for v = 1, 3 do
    if v > 1 then Ru.Guia.CerrarPestana(Ru.GuiaP.EnPestana(Ru.Guias.IdEspecial("desbloquear")), true) CUADROS_JUEGO(1, 60) end
    peorFin = 0
    local avisos = 0
    local av = Ru.Aviso
    Ru.Aviso = function(...) avisos = avisos + 1 return av(...) end
    local ok = armar()
    Ru.Aviso = av
    REVISA(ok == true, "no se armó: " .. tostring(ok))
    local toca = Ru.Lineas and Ru.Lineas.ALaVista() and 0 or 1 -- (36: con el recuadro a la vista, ninguno)
    REVISA(avisos == toca, "dio " .. avisos .. " avisos, no " .. toca)
    CUADROS_JUEGO(0.5, 60)
    local a = Ru.Guia.Actual()
    REVISA(a and Ru.Guias.Especial(a.id) == "desbloquear", "no quedó abierta")
    local t = N.Viaje.DestinoActual()
    REVISA(t and Ru.Guia.EsMiDestino(t), "la flecha no va con ella")
    if not mejor or peorFin < mejor then mejor = peorFin end
  end
  print(string.format("MEDIDA 19: el pedazo más largo al terminar, %.1f ms (x%d): %s", mejor, LENTO.factor, tostring(quien)))
  REVISA(mejor > 0, "no se midió ningún pedazo")
  REVISA(mejor <= TOPE, string.format("un pedazo de %.1f ms (tope %d)", mejor, TOPE))
end)
PRUEBA_FIN()
