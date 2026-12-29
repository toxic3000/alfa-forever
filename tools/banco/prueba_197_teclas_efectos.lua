-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.7: dos detalles de la rotación y de tus efectos.
--   T1  una tecla larga («Mayús-Av Pág», «Mayús-Ratón 4») cabe en su ícono, grande o chico, con cualquier letra
--   T2  el tiempo de tus efectos no se encima con el de junto ni se sale del marco, con la letra normal, grande y enorme
-- Con el código de antes «sPAGEDOWN» se sale del ícono y «1:59» se encima con la letra enorme: falla.
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.9.7 teclas y efectos")
local TECLA = "SHIFT-PAGEDOWN"
local ENEMIGO = true
UnitExists = (function(f) return function(u) if u == "target" then return ENEMIGO end return f(u) end end)(UnitExists)
UnitCanAttack = function(_, u) return u == "target" end
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetAuraDataByIndex = function(u, i, filtro)
  if u ~= "target" or not filtro:find("HARMFUL") or i > 8 then return nil end
  return { spellId = 9000 + i, icon = 136118, expirationTime = GetTime() + 119, duration = 120, name = "Efecto " .. i, isFromPlayerOrPlayerPet = true }
end
local N = R170.Entrar()
local K, Cb = N.Kit, NS_OF("Alfa_Combate")
local LETRAS = { "normal", "grande", "enorme" }

PASO("T1: la tecla no se sale del ícono", function()
  local P, Ro = Cb.Prioridad, Cb.Rotacion
  local ranura = { [1] = 6552, [2] = 6572, [3] = 72 }
  C_ActionBar = C_ActionBar or {}
  C_ActionBar.FindSpellActionButtons = function(s) for r, id in pairs(ranura) do if id == s then return { r } end end end
  GetBindingKey = function() return TECLA end
  for r = 1, 3 do
    local b = rawget(_G, "ActionButton" .. r) or CreateFrame("Button", "ActionButton" .. r, UIParent)
    b.action = r b:SetSize(36, 36) b:SetPoint("CENTER") b:Show()
  end
  C_Spell.GetSpellName = function(id) return "Hechizo " .. id end
  P.Hay = function() return true end
  P.Calcular = function() local o = {} for r = 1, 3 do o[r] = { id = ranura[r], nombre = "H" .. r, grupo = 1, resta = 0 } end return o, false, 1 end
  if Cb.Actitud then Cb.Actitud.Sugerir = function() return nil end end
  N.PonerAjuste("combate.rotacion", true)
  for _, letra in ipairs(LETRAS) do
    N.PonerAjuste("nucleo.letra", letra)
    for _, tam in ipairs({ 32, 52, 96 }) do
      N.PonerAjuste("combate.tam", tam)
      for _, k in ipairs({ "SHIFT-PAGEDOWN", "SHIFT-BUTTON4", "CTRL-ALT-SHIFT-NUMPADDIVIDE", "BACKSPACE", "2" }) do
        TECLA = k
        Ro.OlvidarBarras() Ro.Ver() Ro.Actualizar() RUN_TIMERS(1)
        local f = rawget(_G, "AlfaCombateRotacion")
        if not REVISA(f and f:IsShown() and f.Tecla:IsShown(), "la rotación o su tecla no salen") then return end
        for i, x in ipairs({ { f.Tecla, f.Principal }, { f.Siguientes[1].Tecla, f.Siguientes[1] } }) do
          -- (2.0.0: en un ícono de menos de 28 px, la que ni en chico cabe ya no sale; antes salía cortada)
          if x[2]:GetWidth() >= 28 or x[1]:IsShown() then REVISA(x[1]:IsShown(), "sin tecla en el ícono " .. i) end
          if x[1]:IsShown() then
            REVISA(x[1]:GetWidth() <= x[2]:GetWidth() and x[1]:GetHeight() <= x[2]:GetHeight()
              and (x[2]:GetWidth() < 28 or not x[1].Texto:IsTruncated()),
              ("%s, letra %s, ícono de %d: la tecla «%s» mide %.0f"):format(k, letra, x[2]:GetWidth(), tostring(x[1].Texto:GetText()), x[1]:GetWidth()))
          end
        end
      end
    end
  end
  TECLA = "SHIFT-BUTTON4" Ro.OlvidarBarras() REVISA(Ro.Tecla(6552) == "sB4", "Mayús-Ratón 4 ya no es sB4: " .. tostring(Ro.Tecla(6552)))
  TECLA = "BACKSPACE" REVISA(Ro.Tecla(6552) ~= "BACKSPACE", "Retroceso sale entero")
  N.PonerAjuste("nucleo.letra", "normal")
end)

PASO("T2: los segundos de tus efectos", function()
  N.PonerAjuste("combate.efectos", true)
  for _, letra in ipairs(LETRAS) do
    N.PonerAjuste("nucleo.letra", letra)
    Cb.Efectos.Revisar() RUN_TIMERS(1)
    local f = rawget(_G, "AlfaCombateEfectos")
    if not REVISA(f and f:IsShown() and f.iconos[8]:IsShown(), "no salen los ocho efectos") then return end
    local ancho = K.AnchoTexto(f.iconos[1].Falta)
    local paso = f.iconos[2]:GetLeft() - f.iconos[1]:GetLeft()
    print(("  letra %s: «%s» mide %d, cada ícono a %.0f, marco de %.0f"):format(letra, f.iconos[1].Falta:GetText(), ancho, paso, f:GetHeight()))
    REVISA(ancho + 2 <= paso, ("letra %s: los tiempos se enciman (%d de ancho, cada %.0f)"):format(letra, ancho, paso))
    local abajo = 26 + 1 + K.Tamano("pequeno") + 3
    REVISA(f:GetHeight() + 0.5 >= abajo, ("letra %s: el tiempo se sale del marco (%.0f de %.0f)"):format(letra, abajo, f:GetHeight()))
    REVISA(f.iconos[8]:GetRight() <= f:GetRight() + 0.5, "el último ícono se sale del marco")
  end
  N.PonerAjuste("nucleo.letra", "normal") N.PonerAjuste("combate.efectos", false)
  TIEMPO(5) RATON_LIMPIO("al final")
end)
PRUEBA_FIN()
