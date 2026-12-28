-- banco: BANCO_FIEL=1
-- Foto de la 1.9.3 para el cartel: los tramos cortos en el detalle de una guía.
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(name, root) local e, l, b, w, h = DUMP(root) SNAPSHOTS[name] = { entries = e, l = l, b = b, w = w, h = h } end
dofile("tools/banco/ruta170.lua")
R170.nivel = 32
PRUEBA_AREA("foto de los tramos 1.9.3")
local N, Ru = R170.Entrar(), R170.Ru
local lista
Ru.Tramos.Pedir("a/humano/4", function(l) lista = l end)
R170.Correr()
local K = N.Kit
local caja = CreateFrame("Frame", nil, UIParent)
caja:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 60, -60)
local y = 14
for i, t in ipairs(lista or {}) do
  if i > 3 then break end
  local b = K.Barra(caja)
  b:Set({ icono = "ic-ruta", tono = i == 1 and "acento" or "neutro", titulo = Ru.Biblioteca.TituloTramo(t), texto = Ru.Biblioteca.TextoTramo(t), elegida = i == 1,
    accion = i > 1 and Ru.Tramos.Puede(t) and { texto = "Empezar aquí", tipo = "secundario", alClic = function() end } or nil })
  b:SetPoint("TOPLEFT", caja, "TOPLEFT", 14, -y)
  y = y + b:Acomodar(620) + 10
end
caja:SetSize(648, y + 4)
K.Caja(caja, { corte = K.CORTE.tarjeta, rol = "panel" }):Estilo({ fondo = "panel", borde = "linea" })
SNAP("193-tramos", caja)
PRUEBA_FIN()
