-- Prueba de la 1.4.8 (paquete C): Mundo.
--   U52  las capas de Alfa tienen su propio ícono (ic-capas), ya no el de la
--        comunidad: el botón del mapa de Alfa y el panel «Capas de Alfa».
--   U53  al elegir el color de un marcador, el elegido no se distingue solo por
--        el color (daltonismo): lleva una palomita que contrasta y su nombre
--        junto a «Color».
--   O58  la cuenta de marcadores de la cabecera del mapa sube al poner uno
--        (los botones se repintan comparando valores, sin armar textos).
PRUEBA_AREA("1.4.8 mundo")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")

local function textura(t) return t and t.GetTexture and tostring(t:GetTexture() or "") or "" end
local function clic(b) local fn = b:GetScript("OnClick") if fn then fn(b, "LeftButton") end end

-- Todos los marcos bajo uno (con él).
local function todos(raiz, out)
  out = out or {}
  out[#out + 1] = raiz
  for _, h in ipairs({ raiz:GetChildren() }) do todos(h, out) end
  return out
end
local function conIcono(raiz, nombre)
  local hay = {}
  for _, f in ipairs(todos(raiz)) do
    if f.alfaIcono == nombre then hay[#hay + 1] = f end
    for _, r in ipairs({ f:GetRegions() }) do
      if textura(r):find(nombre, 1, true) then hay[#hay + 1] = r end
    end
  end
  return hay
end

PASO("U53: el color elegido lleva palomita y nombre", function()
  Mu.Editor.Abrir({ nuevo = { mapa = 1411, x = 50, y = 50 } })
  TIEMPO(1)
  local F = rawget(_G, "AlfaMundoMarcador")
  REVISA(F and F:IsShown(), "no se abrió la ficha del marcador")
  if not (F and F.colores) then return end
  local function revisar(clave, nombre)
    local vistas, cual = 0, nil
    for _, b in ipairs(F.colores) do
      if b.Palomita and b.Palomita:IsShown() then vistas, cual = vistas + 1, b.alfaClave end
    end
    REVISA(vistas == 1 and cual == clave, ("la palomita no está solo en el color elegido (%s): %d en %s"):format(clave, vistas, tostring(cual)))
    local txt = F.NombreColor and F.NombreColor:GetText() or ""
    REVISA(txt == nombre, ("junto a «Color» no dice el nombre del elegido: «%s» (esperaba «%s»)"):format(txt, nombre))
  end
  revisar("acento", "Verde de la manada")
  for _, b in ipairs(F.colores) do if b.alfaClave == "texto" then clic(b) end end
  revisar("texto", "Blanco")
  for _, b in ipairs(F.colores) do
    if b.alfaClave == "texto" and b.Palomita then
      local r = b.Palomita:GetVertexColor()
      REVISA(r < 0.5, "la palomita sobre el blanco no contrasta (es clara)")
    end
  end
  Mu.Editor.Cerrar()
end)

PASO("U52: las capas con su propio ícono", function()
  Mu.Ventana.Abrir()
  TIEMPO(1)
  local W = rawget(_G, "AlfaMundoMapa")
  REVISA(W and W:IsShown(), "no se abrió el mapa de Alfa")
  if not W then return end
  local capas = conIcono(W, "ic-capas")
  REVISA(#capas > 0, "el botón de capas del mapa no usa ic-capas")
  REVISA(#conIcono(W, "ic-comunidad") == 0, "el mapa sigue usando el ícono de la comunidad")
  local boton = capas[1]
  if boton and boton.GetScript then clic(boton) end
  TIEMPO(1)
  local P = rawget(_G, "AlfaMundoCapas")
  REVISA(P and #conIcono(P, "ic-capas") > 0, "el panel «Capas de Alfa» no usa ic-capas")
  if P and P:IsShown() and boton then clic(boton) end
end)

PASO("O58: la cuenta de marcadores de la cabecera sigue al día", function()
  local W = rawget(_G, "AlfaMundoMapa")
  if not (W and W:IsShown()) then REVISA(false, "el mapa de Alfa no está abierto") return end
  local Mk = Mu.Marcadores
  local antes = Mk.Cuantos()
  local m = Mk.Crear({ mapa = 1411, x = 40, y = 40, nombre = "Prueba 148" })
  TIEMPO(2)
  -- 1.8.3 (23): la cuenta ya no está en la cabecera: vive en el menú de «Más» («Tus marcadores · N»)
  local vista = false
  local K = N.Kit
  local menuAntes, opciones = K.Menu, nil
  K.Menu = function(dueno, ops) opciones = ops end
  if W.BAjustes then W.BAjustes:Click() end
  K.Menu = menuAntes
  for _, o in ipairs(opciones or {}) do
    if type(o.texto) == "string" and o.texto:find("Tus marcadores", 1, true) and o.texto:find(tostring(antes + 1), 1, true) then vista = true end
  end
  REVISA(vista, "la cuenta de marcadores del menú «Más» no subió a " .. (antes + 1))
  if m and m.id then Mk.Borrar(m.id, true) end
  Mu.Ventana.Cerrar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN("148_c_mundo")
