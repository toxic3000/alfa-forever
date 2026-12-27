-- Foto de la 1.9.2 para el cartel: los ajustes del círculo del cursor (Ajustes › Ayudas automáticas › Cursor).
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(name, root) local e, l, b, w, h = DUMP(root) SNAPSHOTS[name] = { entries = e, l = l, b = b, w = w, h = h } end
PRUEBA_AREA("foto del cursor 1.9.2")
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local MC = NS_OF("Alfa_Comodidades")
local grupo
local de = K.GrupoAjustes
K.GrupoAjustes = function(p, o)
  local g = de(p, o)
  if o and o.titulo == "Cursor" then grupo = g end
  return g
end
N.Set("comodidades", "cursor", true)
MC.AbrirGrupo("cursor")
N.Abrir("comodidades")
TIEMPO(2)
K.GrupoAjustes = de
if grupo then
  -- (en la página queda más abajo de lo que se ve: su panel, solo, a la vista)
  grupo:SetParent(UIParent)
  grupo:ClearAllPoints()
  grupo:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 100, -100)
  grupo:SetWidth(560)
  grupo:SetHeight(grupo:Acomodar(560) or 400)
  SNAP("192-cursor", grupo.Panel)
else NOTE("foto", "no salió el grupo Cursor") end
N.Set("comodidades", "cursor", false)
PRUEBA_FIN()
