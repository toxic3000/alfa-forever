-- Prueba de la 1.4.7 (paquete B): la barra de pesca escribe menos (O65).
--
-- Mientras dura el lanzamiento, el tiempo se repasaba 10 veces por segundo con
-- el mismo «0:17», y cada repaso de la barra volvía a pintar la baldosa con el
-- mismo estilo. Ahora el texto cambia solo al cambiar el segundo que enseña y
-- la baldosa solo al cambiar el modo.
PRUEBA_AREA("1.4.7 pesca")
PRUEBA_ENTRAR()
local P = NS_OF("Alfa_Pesca")
local B = P and P.Barra

PASO("el tiempo se escribe solo al cambiar el segundo", function()
  REVISA(B and B.PonerTiempo, "la barra no tiene su escritor del tiempo (B.PonerTiempo)")
  if not (B and B.PonerTiempo) then return end
  local escritos = {}
  local f = { Tiempo = { SetText = function(_, t) escritos[#escritos + 1] = t end } }
  for _, resta in ipairs({ 17.4, 17.2, 17.0, 16.8, 16.6 }) do B.PonerTiempo(f, resta) end
  REVISA(#escritos == 1 and escritos[1] == "0:17", "5 repasos del mismo segundo escribieron " .. #escritos .. " veces")
  B.PonerTiempo(f, 16.4)
  REVISA(#escritos == 2 and escritos[2] == "0:16", "al cambiar el segundo no se escribió «0:16»")
  B.PonerTiempo(f, nil)
  REVISA(#escritos == 3 and escritos[3] == "", "sin lanzamiento el tiempo no quedó vacío")
  B.PonerTiempo(f, nil)
  REVISA(#escritos == 3, "el tiempo vacío se volvió a escribir")
end)

PASO("la baldosa se pinta una vez por modo, no en cada repaso", function()
  if not (P and P.AbrirModo and B and B.Barra) then REVISA(false, "no está el modo de pesca") return end
  P.AbrirModo()
  TIEMPO(2)
  local barra = B.Barra()
  REVISA(barra and barra:IsShown(), "no salió la barra de pesca")
  if not (barra and barra:IsShown()) then return end
  local caja = barra.Baldosa.caja
  local estilo, veces = caja.Estilo, 0
  caja.Estilo = function(...) veces = veces + 1 return estilo(...) end
  for _ = 1, 5 do B.Refrescar() end
  caja.Estilo = estilo
  REVISA(veces <= 1, "5 repasos de la barra pintaron la baldosa " .. veces .. " veces")
  if P.CerrarModo then P.CerrarModo() end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
