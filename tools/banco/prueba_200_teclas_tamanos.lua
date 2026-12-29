-- banco: BANCO_FIEL=1
-- Prueba de la 2.0.0: las teclas de la rotación, en TODOS los tamaños (32 a 96), con las siguientes al 50-100 %, las tres
-- letras y la tecla grande o en la esquina; y los segundos de tus efectos con de uno a ocho.
-- La de la 1.9.7 miraba tres tamaños y perdonaba el corte en los íconos chicos: ahí «c-a-s-N/» salía como «ca…».
-- Regla: la tecla cabe entera o no sale (una cortada dice otra tecla).
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("2.0.0 teclas en todos los tamaños")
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

PASO("la tecla cabe entera en su ícono", function()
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
  local miradas, escondidas, malas, cortas = 0, 0, {}, 0
  local function revisa()
    for _, k in ipairs({ "SHIFT-PAGEDOWN", "SHIFT-BUTTON4", "CTRL-ALT-SHIFT-NUMPADDIVIDE", "BACKSPACE", "F11", "2" }) do
      TECLA = k
      Ro.OlvidarBarras() Ro.Ver() Ro.Actualizar() RUN_TIMERS(1)
      local f = rawget(_G, "AlfaCombateRotacion")
      if not REVISA(f and f:IsShown() and f.Principal, "la rotación no sale") then return end
      for i, x in ipairs({ { f.Tecla, f.Principal }, { f.Siguientes[1].Tecla, f.Siguientes[1] } }) do
        miradas = miradas + 1
        if not x[1]:IsShown() then
          escondidas = escondidas + 1
          -- (la de una letra cabe siempre; la de tres, desde 20 px)
          if k == "2" or (k == "F11" and x[2]:GetWidth() >= 20) then cortas = cortas + 1 end
        else
          if x[1]:GetWidth() > x[2]:GetWidth() or x[1]:GetHeight() > x[2]:GetHeight() or x[1].Texto:IsTruncated() then
            malas[#malas + 1] = ("%s, letra %s, ícono de %d: «%s» de %.0f%s"):format(k, N.Get("nucleo", "letra") or "?", x[2]:GetWidth(), tostring(x[1].Texto:GetText()),
              x[1]:GetWidth(), x[1].Texto:IsTruncated() and " cortada" or "")
          end
        end
      end
    end
  end
  for _, letra in ipairs(LETRAS) do
    N.PonerAjuste("nucleo.letra", letra)
    for _, grande in ipairs({ true, false }) do
      N.PonerAjuste("combate.teclaGrande", grande)
      for tam = 32, 96, 4 do
        N.PonerAjuste("combate.tam", tam)
        for _, prop in ipairs({ 0.5, 0.7, 1 }) do
          N.PonerAjuste("combate.tamDespues", prop)
          revisa()
        end
      end
    end
  end
  print(("KPI %d teclas miradas, %d escondidas por no caber, %d mal"):format(miradas, escondidas, #malas))
  for i = 1, math.min(8, #malas) do print("   " .. malas[i]) end
  REVISA(#malas == 0, #malas .. " teclas cortadas o fuera de su ícono; la primera: " .. tostring(malas[1]))
  REVISA(cortas == 0, cortas .. " teclas cortas («2», «F11») no salieron")
  REVISA(escondidas < miradas * 0.1, "se esconden demasiadas: " .. escondidas)
  N.PonerAjuste("nucleo.letra", "normal")
end)
PASO("los segundos de tus efectos, en cada letra", function()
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
