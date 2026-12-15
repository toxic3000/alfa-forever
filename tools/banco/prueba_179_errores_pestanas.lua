-- Prueba de la 1.7.9 (errores, mejoras 9 y 10): tus planes (pestañas de guías) vuelven como estaban.
--
--   9: «Quitar los demás» y luego «Deshacer»: EnCurso.lua anotaba el lugar de cada guía después de cerrar la
--      anterior; con 3 o más, todas quedaban anotadas en el mismo lugar y volvían revueltas.
--  10: dos guías pedidas en plena pelea (sus pasos aún sin cargar) esperaban el fin de la pelea con la misma
--      clave («rutas.guia.abrir»): la segunda borraba a la primera y ésta no se abría, sin aviso.
PRUEBA_AREA("1.7.9 errores: pestañas de guías")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local G = AlfaGuia
local EC = Ru.EnCurso
local pelea = false
local enCombateReal = InCombatLockdown
InCombatLockdown = function() return pelea end

local MISIONES = { 783, 7, 5261, 33, 15, 18, 3903, 3904 }
local function def(i)
  return { id = "prueba179/" .. i, categoria = "nivel", faccion = "A", niveles = { i, i + 2 }, zona = 1429,
    pasos = { { objetivos = { { tipo = "aceptar", mision = MISIONES[i] } } }, { objetivos = { { tipo = "entregar", mision = MISIONES[i] } } } } }
end
local function abiertas()
  local t = {}
  for i, x in ipairs((G.Pestanas()) or {}) do t[i] = x.guideId or x.id end
  return t
end
local function enTexto(t) return table.concat(t, " ") end

PASO("9: quitar 3 planes y deshacer: vuelven en su orden", function()
  -- cierra lo que haya y abre cuatro
  for i = #abiertas(), 1, -1 do G.CerrarPestana(i, true) end
  for i = 1, 4 do G.Registrar(def(i)) G.AbrirPestana("prueba179/" .. i, i == 4) end
  RUN_TIMERS(2)
  local antes = abiertas()
  print("PRUEBA: antes: " .. enTexto(antes))
  REVISA(#antes == 4, "la escena no abrió cuatro guías: " .. enTexto(antes))
  local n = EC.QuitarOtras(true)
  RUN_TIMERS(2)
  REVISA(n == 3 and #abiertas() == 1, "no quitó las otras tres")
  REVISA(EC.Deshacer(), "no deshizo")
  RUN_TIMERS(2)
  local despues = abiertas()
  print("PRUEBA: después de deshacer: " .. enTexto(despues))
  REVISA(enTexto(despues) == enTexto(antes), "«Deshacer» las regresó en otro orden: " .. enTexto(despues) .. " (era " .. enTexto(antes) .. ")")
  local a = G.Actual()
  REVISA(a and a.id == "prueba179/4", "tras deshacer cambió la que seguías")
end)

PASO("10: dos guías pedidas en pelea se abren las dos al terminarla", function()
  for i = #abiertas(), 1, -1 do G.CerrarPestana(i, true) end
  RUN_TIMERS(2)
  -- dos guías del catálogo cuyos pasos todavía no se cargan (su paquete llega al terminar la pelea)
  G.Catalogo(1, { { "prueba179/5", "Alfa_Prueba179", "A", nil, nil, 5, 7, 1429, "nivel" },
    { "prueba179/6", "Alfa_Prueba179", "A", nil, nil, 6, 8, 1429, "nivel" } })
  RUN_TIMERS(1)
  pelea = true
  local i1, m1 = G.Abrir("prueba179/5")
  local i2, m2 = G.Abrir("prueba179/6")
  REVISA(m1 == "combate" and m2 == "combate", "en pelea no esperaron: " .. tostring(m1) .. " " .. tostring(m2))
  -- se cargan sus pasos (lo que haría su paquete) y acaba la pelea
  G.Registrar(def(5)) G.Registrar(def(6))
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(3)
  local t = enTexto(abiertas())
  print("PRUEBA: al terminar la pelea: " .. t)
  REVISA(t:find("prueba179/5", 1, true), "la primera guía pedida en pelea no se abrió: " .. t)
  REVISA(t:find("prueba179/6", 1, true), "la segunda guía pedida en pelea no se abrió: " .. t)
end)

InCombatLockdown = enCombateReal
PRUEBA_FIN()
