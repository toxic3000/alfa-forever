-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.4: las tandas quedan contadas en la versión con la que se jugaron (punto 8), empezadas y acabadas por
-- el jugador con sus botones; y /alfa confirmar marca sola «Una tanda completa» (la 1.9.3 no tiene ninguna partida).
-- Con el código de antes no se guarda ninguna (falla).
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.4 tandas contadas")
local N = R170.Entrar()
local Ru = R170.Ru
local Pt, Td = Ru.ParaTi, Ru.Tanda
local Mv = N.MedidaVersion
if not REVISA(type(Mv) == "table", "no existe la medida por versión") then return PRUEBA_FIN() end

PASO("empezar una tanda con su botón y acabarla suma en esta versión", function()
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Cuadros(function() return Pt.Estado() == "listo" and Td.Hecha() ~= nil end, 120, 30)
  local res = Td.Hecha()
  if not REVISA(res and res.pasos, "no hay tanda") then return end
  REVISA(not Mv.Ficha().te, "ya había una tanda contada")
  REVISA(Td.Empezar(), "no empezó")
  R170.Correr()
  REVISA(Td.Estado().estado == "marcha", "la tanda no quedó en marcha")
  REVISA(Mv.Ficha().te == 1 and not Mv.Ficha().ta, "empezada: " .. tostring(Mv.Ficha().te) .. "; acabada antes de tiempo: " .. tostring(Mv.Ficha().ta))
  N.RevisarPorProbar()
  REVISA(N.FaltaProbar("nucleo.tanda193"), "se marcó sin acabarla")
  Ru.Hacer.Terminar(false, true)
  REVISA(Mv.Ficha().ta == 1, "acabada no se contó: " .. tostring(Mv.Ficha().ta))
  N.RevisarPorProbar()
  REVISA(not N.FaltaProbar("nucleo.tanda193"), "/alfa confirmar no la marcó")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
