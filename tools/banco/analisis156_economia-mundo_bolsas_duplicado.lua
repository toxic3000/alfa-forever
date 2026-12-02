-- Análisis 1.5.6 (economía y mundo): el mismo personaje dos veces en «Tus personajes».
-- Dato del juego real (WTF de Toxic, 02/12/2026): AlfaNucleoDB.bolsas.personajes trae dos
-- registros del mismo guerrero de la Alianza: «Nombre-Reino» (nivel 35, visto hoy) y
-- «Nombre-» (nivel 32, sin reino, visto hace 8 días), y comercio.recetas trae «Nombre-?».
-- Forever da el reino vacío: N.Reino lo SUPONE (seguro = false), D.Clave no junta nada con
-- un reino supuesto y D.JuntarDuplicados se salta al personaje de ahora. Solo mide.
--   ALFA_DIST=dist156-economia-mundo python -I tools/escena.py analisis156_economia-mundo_bolsas_duplicado.lua
PRUEBA_AREA("análisis 1.5.6 personaje duplicado")
GetRealmName = function() return "" end
GetNormalizedRealmName = function() return "" end
UnitClass = function(u) return "Guerrero", "WARRIOR", 1 end
UnitFactionGroup = function(u) return "Alliance", "Alianza" end
UnitLevel = function(u) return 35 end
if N_REINO_OLVIDAR then N_REINO_OLVIDAR() end
if AlfaNucleo.ReinoOlvidar then AlfaNucleo.ReinoOlvidar() end
local raiz = AlfaNucleo.Datos("bolsas")
raiz.personajes = {
  ["Lobato-ReinodeForever"] = { nombre = "Lobato", reino = "Reino de Forever", clase = "WARRIOR", faccion = "Alliance", nivel = 35, visto = 1796183598, v = 10,
    bolsas = { [0] = { n = 16, [1] = { i = 2589, c = 7, q = 1 } } } },
  ["Lobato-"] = { nombre = "Lobato", reino = "", clase = "WARRIOR", faccion = "Alliance", nivel = 32, visto = 1795459893, v = 5,
    bolsas = { [0] = { n = 16, [1] = { i = 2589, c = 5, q = 1 } } } },
}
PRUEBA_ENTRAR()
TIEMPO(5)
local B = NS_OF("Alfa_Bolsas")
local D = B.Datos
print("clave de ahora:", D.Clave())
local l = D.Lista()
print("«Tus personajes»: " .. #l .. " registros")
for _, p in ipairs(l) do print("   ", p.clave, "nivel", p.r.nivel) end
print("cuadro del objeto 2589: " .. tostring(D.LineaCuadro and D.LineaCuadro(2589)):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
REVISA(#l == 1, "el mismo personaje sale " .. #l .. " veces en «Tus personajes»")
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
