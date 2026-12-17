-- banco: BANCO_FIEL=1
-- Galería 1.8.1 (navegación, punto 1: ver lo que ve Toxic): la ruta en Puntos (nav.lineStyle = "dots", su ajuste) en los
-- tres mapas (el de Alfa, el del juego y el minimapa) a pie, en grifo y en barco, y al llegar de cada viaje.
--   tools/banco/shot-181-<momento>-alfa.png, -juego.png y -mini.png
-- Con GALERIA181_ESTILO=line, la misma galería con la línea (BANCO_LINEAS: el banco pinta las líneas solo si se pide).
-- Con GALERIA181_PREFIJO=antes- (y ALFA_DIST de otra versión) las fotos salen con otro nombre, para comparar.
-- Los viajes son los de la prueba (punteado181.lua: P181.Barco y P181.Grifo).
PRUEBA_AREA("galería 1.8.1 punteado")
dofile("tools/banco/punteado181.lua")
local P = P181
BANCO_LINEAS = true

JUGADOR_TOXIC()
local estilo = os.getenv("GALERIA181_ESTILO") == "line" and "line" or "dots"
local prefijo = os.getenv("GALERIA181_PREFIJO") or ""
local fotos = 0
local function momento(nombre, foto)
  if estilo ~= "dots" then AlfaNucleo.PonerAjuste("nav.lineStyle", estilo) end
  if foto then
    P.Contar(nombre)
    P.Foto("181-" .. prefijo .. (estilo == "line" and "linea-" or "") .. foto)
    fotos = fotos + 1
  end
end

PASO("en barco", function() P.Barco(momento) end)
PASO("en grifo", function() P.Grifo(momento) end)
REVISA(fotos >= 9, "faltan fotos: " .. fotos)
PRUEBA_FIN("galería 1.8.1 punteado")
