-- banco: BANCO_LENGUA=enUS
-- Prueba de la 1.9.0 (textos, mejora 5): en un cliente en inglés no queda texto de Alfa en español.
--
-- Qué pasaba: en inglés cada módulo trae solo su M.EN. «Consejos» en la página de Lya (que Mazmorras sí traduce) salía en
-- español; la franja de bolsas llenas de la 1.8.7 («Primero: …», «%d libres», «Te dan unos %s.») no traía su inglés, y «‹ Volver» del
-- menú de «Para ti» no estaba traducido en ningún idioma. Ahora N.Textos busca en los M.EN de los demás módulos antes de
-- rendirse y lo que ningún módulo traducía ya lo trae. tools/ingles_falta.py cuenta lo que queda (0).
PRUEBA_AREA("1.9.0 inglés completo")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local function ingles(mod, clave, esperado)
  local ns = NS_OF(mod)
  local L = ns and ns.L
  REVISA(L, mod .. ": no hay L")
  if not L then return end
  local v = L[clave]
  REVISA(v ~= clave and (esperado == nil or v == esperado), mod .. ": «" .. clave .. "» salió «" .. tostring(v) .. "» en inglés")
end
PASO("el cliente va en inglés", function()
  REVISA(N.ingles == true, "el banco no corrió en inglés (BANCO_LENGUA=enUS)")
end)
PASO("lo que otro módulo ya traducía (búsqueda entre módulos)", function()
  ingles("Alfa_Lya", "Consejos", "Tips")
  ingles("Alfa_Builds", "Ver")
  ingles("Alfa_Comercio", "Yunque")
  ingles("Alfa_Rutas", "Siguiente lugar")
  ingles("Alfa_Enciclopedia", "Ver todas")
end)
PASO("la franja de bolsas llenas (1.8.7)", function()
  ingles("Alfa_Bolsas", "Primero: %s · %s", "First: %s · %s")
  ingles("Alfa_Bolsas", "Primero: %s (no se vende)")
  ingles("Alfa_Bolsas", "%d libres", "%d free")
  ingles("Alfa_Bolsas", "Te dan unos %s.")
  ingles("Alfa_Bolsas", "Aún no sé el precio de %d objeto: lo estoy pidiendo.")
  ingles("Alfa_Bolsas", "Aún no sé el precio de %d objetos: los estoy pidiendo.")
end)
PASO("el menú de «Para ti»", function()
  ingles("Alfa_Comodidades", "‹ Volver", "‹ Back")
end)
PRUEBA_FIN()
