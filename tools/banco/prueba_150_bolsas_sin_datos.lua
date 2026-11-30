-- Prueba de la 1.5.0 (barrido de paridad con la 1.4.6, docs/notas-1.5.0/paridad-146.md):
-- «Tus bolsas están llenas · Te quedan 0 de 0 espacios» en Hoy sin que lo estén.
--
-- Al entrar, el juego todavía no dice cuántas casillas tiene cada bolsa
-- (C_Container.GetContainerNumSlots da 0 hasta el primer BAG_UPDATE). Desde que la 1.5.0
-- dejó el contador del motor, Rec.Bolsas() devolvía 0 libres de 0 y Hoy ponía «Lo primero
-- ahora: Tus bolsas están llenas» (y con el módulo Bolsas apagado, el recordatorio también
-- avisaba). 0 casillas en total no es «llenas», es «aún no se sabe».
-- Falla con HEAD: Rec.Bolsas() da 0, 0 y Hoy enseña la tarjeta.
PRUEBA_AREA("1.5.0 bolsas sin datos")
local C = C_Container or {}
C_Container = C
C.GetContainerNumSlots = function() return 0 end
C.GetContainerNumFreeSlots = function() return 0, 0 end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local I = NS_OF("Alfa_Inicio")
local R = I and I.Rec

local function hay(trozo)
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and f:IsVisible() and tostring(rawget(f, "_text") or ""):find(trozo, 1, true) then return true end
  end
  return false
end

PASO("sin datos de las bolsas no están llenas", function()
  REVISA(R and R.Bolsas, "no está Rec.Bolsas")
  if not (R and R.Bolsas) then return end
  local libres, total = R.Bolsas()
  REVISA(libres == nil, ("Rec.Bolsas() dio %s libres de %s (sin datos debe dar nil)"):format(tostring(libres), tostring(total)))
end)

PASO("Hoy no dice que las bolsas están llenas", function()
  Alfa.Fire("SHOW_OPTIONS", "inicio")
  RUN_TIMERS(3)
  REVISA(not hay("Tus bolsas están llenas"), "Hoy dice «Tus bolsas están llenas» sin datos de las bolsas")
  REVISA(not hay("de 0 espacios"), "Hoy dice «Te quedan 0 de 0 espacios»")
  local o = Alfa.UI.Options.frame
  if o then o:Hide() end
end)

PASO("con datos de verdad sí avisa", function()
  C.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
  C.GetContainerNumFreeSlots = function(b) return 0, 0 end
  FIRE_EVENT("BAG_UPDATE", 0)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
  RUN_TIMERS(3)
  local libres, total = R.Bolsas()
  REVISA(libres == 0 and total == 16, ("con la mochila llena: %s de %s"):format(tostring(libres), tostring(total)))
end)

PRUEBA_FIN()
