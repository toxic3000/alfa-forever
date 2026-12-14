-- Prueba de la 1.7.7: una sola decisión de con qué rama se compara (mejora 31).
--
-- Una rama elegida en Ajustes (gear.spec.WARRIOR = "fury") ganaba sin verse a tu plan activo: E.Pesos usaba fury y la
-- página decía «Activo» mirando solo M.Pesos.Activa(). Ahora activar tu plan deja ese ajuste en automático (sin
-- migración), y M.Pesos.Fuente()/Manda() dicen de dónde sale la rama para que la página lo muestre.
PRUEBA_AREA("1.7.7 con qué rama se compara")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local M = NS_OF("Alfa_Builds")
local E = N.Equipo

PASO("un ajuste viejo no le gana a tu plan al activarlo", function()
  N.PonerAjuste("gear.spec.WARRIOR", "fury")
  E.Invalidar()
  local b = M.BuildElegido()
  REVISA(b ~= nil, "no hay un plan elegido")
  if not b then return end
  local ok = M.Pesos.Activar(b)
  REVISA(ok == true, "no se activó el plan")
  local clave, _, fuente = E.Rama()
  local base = (b.pesos and b.pesos.base) or b.spec
  REVISA(fuente == "build", "tras activar tu plan la rama sigue saliendo del ajuste viejo (" .. tostring(clave) .. ", " .. tostring(fuente) .. ")")
  REVISA(E.Pesos() == (E.PesosDe("build")), "las flechas no usan los pesos de tu plan activo")
  REVISA(N.Ajuste("gear.spec.WARRIOR") == "auto", "el ajuste viejo de rama no quedó en automático")
  REVISA(clave == base, "la rama no es la de tu plan (" .. tostring(clave) .. " / " .. tostring(base) .. ")")
  local f = M.Pesos.Fuente and M.Pesos.Fuente()
  REVISA(f == "build", "la fuente de la rama no se puede leer para la página (" .. tostring(f) .. ")")
  REVISA(M.Pesos.Manda and M.Pesos.Manda(b) == true, "la página no puede saber que tu plan es el que manda")
end)

PASO("si el ajuste se pone después, se dice y «Usar mi plan» lo arregla", function()
  local b = M.BuildElegido()
  if not (b and M.Pesos.Manda) then return REVISA(false, "sin M.Pesos.Manda") end
  N.PonerAjuste("gear.spec.WARRIOR", "fury")
  E.Invalidar()
  local f, _, clave, texto = M.Pesos.Fuente()
  REVISA(f == "ajuste" and clave == "fury", "no dice que manda la rama de Ajustes (" .. tostring(f) .. ")")
  REVISA(type(texto) == "string" and texto ~= "", "no hay texto que diga de dónde sale la rama")
  REVISA(M.Pesos.Manda(b) == false, "dice «Activo» aunque un ajuste le gana a tu plan")
  REVISA(M.Pesos.UsarMiPlan() == true, "«Usar mi plan» no hizo nada")
  E.Invalidar()
  REVISA((M.Pesos.Fuente()) == "build" and M.Pesos.Manda(b), "tras «Usar mi plan» sigue mandando el ajuste")
  M.Pesos.Desactivar()
end)

PASO("quien nunca activa un plan conserva su ajuste", function()
  N.PonerAjuste("gear.spec.WARRIOR", "fury")
  E.Invalidar()
  local clave, _, fuente = E.Rama()
  REVISA(clave == "fury" and fuente == "ajuste", "se perdió la rama elegida de quien no usa planes")
  N.PonerAjuste("gear.spec.WARRIOR", "auto")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
