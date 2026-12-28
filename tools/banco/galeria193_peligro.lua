-- banco: BANCO_FIEL=1
-- Foto de la 1.9.3 para el cartel: «Para ti» con el peligro y la tanda (la lista, aparte: aquí van arriba).
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(name, root) local e, l, b, w, h = DUMP(root) SNAPSHOTS[name] = { entries = e, l = l, b = b, w = w, h = h } end
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("foto del peligro 1.9.3")
local N = R170.Entrar()
local Ru = R170.Ru
Ru.ParaTi.PonerModo("tranquilo")
N.Emitir("SHOW_OPTIONS", "parati")
R170.Cuadros(function() return Ru.ParaTi.Estado() == "listo" and Ru.Tanda.Hecha() end, 120, 30)
RUN_TIMERS(3)
N.RehacerPagina(Ru.ParaTiUI.vista)
RUN_TIMERS(3)
local ui = Ru.ParaTiUI
local caja = CreateFrame("Frame", nil, UIParent)
caja:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 60, -60)
local y = 14
for _, f in ipairs({ ui.peligro, ui.notaPeligro, ui.tanda }) do
  f:SetParent(caja)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", caja, "TOPLEFT", 14, -y)
  y = y + (f:Acomodar(700) or f:GetHeight()) + 10
end
caja:SetSize(728, y + 4)
N.Kit.Caja(caja, { corte = N.Kit.CORTE.tarjeta, rol = "panel" }):Estilo({ fondo = "panel", borde = "linea" })
SNAP("193-peligro", caja)
PRUEBA_FIN()
