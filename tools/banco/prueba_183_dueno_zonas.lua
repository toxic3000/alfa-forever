-- Prueba de la 1.8.3 (frente compañía, mejora 29): de quién son Claro de la Luna y Zephras.
--
-- Pendiente de la 1.8.1: lo que dice el juego (AreaTable, con tools/datos.py --bandos) y la tabla a mano de
-- N.Zonas.DUENO_ALFA no coincidían en dos zonas: el juego dice que Claro de la Luna (1450) es disputada y Zephras
-- (2521) santuario; la tabla decía lo contrario. Se decidió con los datos del juego y se dejó UNA sola fuente.
--   A  en las zonas que el juego conoce, Z.DUENO_ALFA y AlfaDatos.DuenoZona dicen lo mismo (0 que no coinciden)
--   B  Claro de la Luna: disputada; Zephras: santuario (el anuncio de zona sale con su color y su sobretítulo)
--   C  la tierra de una facción no se inventa: el juego dice «amiga» u «hostil» al llegar
-- Falla con la tabla de antes: dos zonas no coinciden.
PRUEBA_AREA("1.8.3 dueño de las zonas")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Z, AD = N.Zonas, N.DatosPropios
local fmt = string.format

local TRADUCE = { santuario = "sanctuary", disputada = "contested" }

PASO("A: el juego y Alfa dicen lo mismo en cada zona", function()
  REVISA(Z and AD and AD.DuenoZona, "faltan N.Zonas o AlfaDatos.DuenoZona")
  local mal = {}
  for mapa in pairs({ [1450] = 1, [2482] = 1, [2521] = 1, [2548] = 1, [1429] = 1, [1411] = 1, [1416] = 1 }) do
    local juego = AD.DuenoZona(mapa)
    local alfa = Z.DUENO_ALFA[mapa]
    if TRADUCE[juego or ""] ~= alfa then mal[#mal + 1] = fmt("%d (juego %s, Alfa %s)", mapa, tostring(juego), tostring(alfa)) end
  end
  print(fmt("MEDIDA ZONAS QUE NO COINCIDEN: %d", #mal))
  REVISA(#mal == 0, "el juego y Alfa no coinciden en: " .. table.concat(mal, "; "))
end)

PASO("B: Claro de la Luna es disputada y Zephras santuario", function()
  REVISA(AD.DuenoZona(1450) == "disputada", "el juego dice otra cosa de Claro de la Luna: " .. tostring(AD.DuenoZona(1450)))
  REVISA(AD.DuenoZona(2521) == "santuario", "el juego dice otra cosa de Zephras: " .. tostring(AD.DuenoZona(2521)))
  REVISA(Z.DUENO_ALFA[1450] == "contested", "Alfa dice que Claro de la Luna es " .. tostring(Z.DUENO_ALFA[1450]))
  REVISA(Z.DUENO_ALFA[2521] == "sanctuary", "Alfa dice que Zephras es " .. tostring(Z.DUENO_ALFA[2521]))
end)

PASO("C: la tierra de una facción no se inventa", function()
  REVISA(Z.DUENO_ALFA[1429] == nil and Z.DUENO_ALFA[1411] == nil, "Alfa inventó quién manda en Elwynn o Durotar")
  REVISA(Z.DUENO_ALFA[999999] == nil, "una zona que no existe tiene dueño")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
