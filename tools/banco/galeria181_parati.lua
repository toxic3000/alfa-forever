-- banco: BANCO_FIEL=1
-- Fotos de la 1.8.1: la pestaña «Para ti» de Misiones, con el guerrero de Toxic (Alianza, nivel 37) en el Refugio
-- de la Zaga (Tierras Altas de Arathi) y su registro del 10/12 (ruta170.lua). Solo toma fotos, con el estilo de fábrica
-- y nombres de misiones y objetos inventados.
--   BANCO_FOTO_ESCALA=2 python -I tools/escena.py galeria181_parati.lua  ->  tools/banco/shot-181-parati-*.png
--   181-parati-nivel     «Subir de nivel»: las que más experiencia dan por minuto, con su zona, niveles, minutos y peligro
--   181-parati-objetos   «Objetos para ti»: lo que te sirve, con su calidad, «mejora» o las casillas de la bolsa
--   181-parati-cadenas   «Cadenas»: las que acaban en un premio
--   181-parati-oro       «Mazmorras y oro»: la mazmorra de tu nivel y la vuelta de oro
PRUEBA_AREA("fotos de Para ti 1.8.1")
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
local T = R170
-- (nombres inventados: ni textos ni nombres del juego en las fotos)
local MISIONES = { [660] = "La escolta del vigía", [661] = "El sello del refugio", [693] = "Huesos en la colina", [665] = "Tormenta en la cresta",
  [631] = "Cartas para Menethil", [653] = "Raíces de piedra", [647] = "El pozo seco", [684] = "El ogro del paso", [682] = "La reina de las arpías",
  [662] = "El vigía perdido", [504] = "Ecos de Trabalomas", [1457] = "El taller del maestro", [704] = "Polvo de la mina", [331] = "La lanza del cazador",
  [622] = "Mapas de la selva", [715] = "La forja roja", [470] = "Pieles para el puerto", [58] = "Sombras en el ocaso", [1003] = "Redes de la costa",
  [151] = "La granja vacía", [1792] = "El yunque del rey", [600] = "La deuda del pirata", [666] = "El broche de plata", [231] = "La cripta olvidada",
  [1012] = "Los lobos de Vallefresno", [1559] = "El horno apagado" }
for q, t in pairs(MISIONES) do T.TITULOS[q] = t end
local N = T.Entrar({ ajustes = false })
local Ru, AD = T.Ru, AlfaDatos
local Pt = Ru.ParaTi
local OBJETOS = { [15456] = "Botas del vigía", [4744] = "Brazales de cresta", [4741] = "Capa de pluma gris", [4511] = "Hoja del vigía",
  [3763] = "Escudo de roble", [6792] = "Guantes del artesano", [4980] = "Anillo de la mina", [4123] = "Lanza de caza", [4124] = "Yelmo de la selva",
  [3352] = "Bolsa de cuero curtido", [1729] = "Bolsa de tela gris", [2082] = "Saco de pescador", [1537] = "Morral viejo", [6976] = "Martillo del rey",
  [4128] = "Peto del pirata", [4548] = "Broche de plata", [2000] = "Vara de la cripta",
  [5813] = "Colmillo de plata", [4624] = "Fuelle de forja", [6672] = "Martillo de hierro negro" }
local nombre = AD.Nombre
AD.Nombre = function(tipo, id, ...)
  if tipo == "objeto" and OBJETOS[id] then return OBJETOS[id] end
  if tipo == "mision" and MISIONES[id] then return MISIONES[id] end
  return nombre(tipo, id, ...)
end
-- (el banco pinta toda calidad de gris: aquí, los colores del juego)
local COLOR = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 }, { 1, 0.5, 0 } }
C_Item.GetItemQualityColor = function(q)
  local c = COLOR[q] or COLOR[1]
  return c[1], c[2], c[3], ("ff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255)
end
-- Sus bolsas: la de la mochila y cuatro de 8 (una bolsa de 10 casillas sí le sirve)
do
  local C = C_Container
  local n0 = C.GetContainerNumSlots
  C.GetContainerNumSlots = function(b, ...) if b >= 1 and b <= 4 then return 8 end return n0(b, ...) end
end
UnitName = function() return "Toxic" end
SNAPSHOTS = SNAPSHOTS or {}

local function listo() return Pt.Estado() == "listo" end
local function limpio(s) return ((s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function foto(filtro)
  N.Emitir("SHOW_OPTIONS", "parati")
  RUN_TIMERS(2)
  T.Correr()
  local ui = Ru.ParaTiUI
  -- (el clic en el filtro, como el jugador)
  local seg = ui and ui.filtros
  for i, o in ipairs(seg and seg.opciones or {}) do
    if o.valor == filtro and seg.botones and seg.botones[i] then FIRE(seg.botones[i], "OnClick", "LeftButton") end
  end
  RUN_TIMERS(2)
  T.Correr()
  if filtro == "oro" then for _ = 1, 3 do Pt.Lista("oro") T.Correr() RUN_TIMERS(3) end end
  N.RehacerPagina(ui and ui.vista or nil)
  CUADROS_JUEGO(1, 30)
  RUN_TIMERS(2)
  local l = {}
  for _, f in ipairs(Pt.Lista(filtro) or {}) do l[#l + 1] = limpio((Ru.LineaParaTi(f))) end
  print("FOTO " .. filtro .. ": " .. table.concat(l, " | "))
  local marco = N.Ventana.frame
  if not (marco and marco:IsShown()) then NOTE("foto", "no salió «Para ti»") return end
  local entries, x, y, w, h = DUMP(marco)
  SNAPSHOTS["181-parati-" .. filtro] = { entries = entries, l = x, b = y, w = w, h = h }
end

N.Emitir("SHOW_OPTIONS", "parati")
T.Correr(listo)
T.Correr()
for _, filtro in ipairs({ "nivel", "objetos", "cadenas", "oro" }) do foto(filtro) end
PRUEBA_FIN("fotos de Para ti 1.8.1")
