-- Galería de accesibilidad de la 1.5.0 (U74): la ventana de Alfa y algunas
-- páginas con lo que ayuda a ver mejor, para revisarlas a ojo:
--   * «Alto contraste» (nucleo.altoContraste)
--   * el modo para daltonismo (nucleo.daltonico)
--   * «Letra más grande» (nucleo.letraGrande)
--   * el texto al 140 % (ui.textSize = 1.4, lo más grande que deja el ajuste)
--   * y todo junto.
-- Cada captura sale en tools/banco/shot-150-acc-<modo>-<página>.png, sobre una
-- noche oscura (nunca un fondo verde liso). Datos de muestra (Lobato), nada de
-- ningún jugador real. Uso (después de tools/build.py):
--   .venv/Scripts/python -I tools/banco/run.py <dist> <módulos> galeria150_accesibilidad.lua
-- o, con todo lo de Alfa: python -I tools/escena.py galeria150_accesibilidad.lua
SNAPSHOTS = {}
local function SNAP(name, root, extra)
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[name] = { entries = entries, l = l, b = b, w = w, h = h }
end
BANCO_LETRA = 0.64
UnitName = function() return "Lobato" end
UnitLevel = function() return 34 end
GetRealZoneText = function() return "Loch Modan" end
for clase, c in pairs({ WARRIOR = { 0.78, 0.61, 0.43 }, HUNTER = { 0.67, 0.83, 0.45 }, MAGE = { 0.25, 0.78, 0.92 } }) do
  RAID_CLASS_COLORS[clase] = { r = c[1], g = c[2], b = c[3] }
end
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local antes = #ERRORS

---------------------------------------------------------------------------
-- La noche detrás de la ventana: un degradado, estrellas tenues y colinas.
---------------------------------------------------------------------------
local semilla = 11
local function azar()
  semilla = (semilla * 1103515245 + 12345) % 2147483648
  return semilla / 2147483648
end
local function capa(f, sub)
  local t = f:CreateTexture(nil, "BACKGROUND")
  t:SetDrawLayer("BACKGROUND", sub or 0)
  return t
end
local function noche(w, h)
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetFrameStrata("BACKGROUND")
  f:SetSize(w, h)
  local cielo = capa(f, -8)
  cielo:SetAllPoints(f)
  cielo:SetTexture("white")
  cielo:SetGradient("VERTICAL", CreateColor(0.035, 0.04, 0.045, 1), CreateColor(0.09, 0.11, 0.14, 1))
  for _ = 1, math.floor(w * h * 0.3 / 4000) do
    local s = capa(f, -6)
    local tam = azar() < 0.85 and 1 or 2
    s:SetSize(tam, tam)
    s:SetPoint("TOPLEFT", f, "TOPLEFT", azar() * w, -azar() * h * 0.3)
    local v = 0.55 + azar() * 0.4
    s:SetColorTexture(v, v, v * 1.05, 0.25 + azar() * 0.45)
  end
  for _, c in ipairs({ { 0.18, -0.05, 0.42, 0.32, 0.06 }, { 0.78, -0.08, 0.5, 0.36, 0.055 }, { 0.45, -0.2, 0.55, 0.34, 0.04 } }) do
    local t = capa(f, -4)
    t:SetTexture("circle")
    t:SetSize(w * c[3] * 2, h * c[4] * 2)
    t:SetPoint("CENTER", f, "BOTTOMLEFT", w * c[1], h * c[2])
    t:SetVertexColor(c[5], c[5] * 1.15, c[5] * 1.3, 1)
  end
  f:Show()
  return f
end
local function detras(m, aire)
  local f = noche(m:GetWidth() + 2 * aire, m:GetHeight() + 2 * aire)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", m:GetLeft() - aire, m:GetTop() + aire)
  return f
end

---------------------------------------------------------------------------
-- Los modos y las páginas
---------------------------------------------------------------------------
local AJUSTES = { "nucleo.altoContraste", "nucleo.daltonico", "nucleo.letraGrande", "ui.textSize" }
local MODOS = {
  { "alto-contraste", { ["nucleo.altoContraste"] = true } },
  { "daltonico", { ["nucleo.daltonico"] = true } },
  { "letra-grande", { ["nucleo.letraGrande"] = true } },
  { "texto-140", { ["ui.textSize"] = 1.4 } },
  { "todo", { ["nucleo.altoContraste"] = true, ["nucleo.daltonico"] = true, ["nucleo.letraGrande"] = true, ["ui.textSize"] = 1.4 } },
}
-- Hoy (la portada), los ajustes de estilo (donde se prenden estos modos),
-- una página con listas (Bolsas) y una con colores de estado (Combate).
local PAGINAS = { "inicio", "comodidades", "bolsas", "combate" }

local guardado = {}
for _, k in ipairs(AJUSTES) do guardado[k] = N.Ajuste(k) end
local function poner(valores)
  for _, k in ipairs(AJUSTES) do
    local v = valores[k]
    if v == nil then v = guardado[k] end
    N.PonerAjuste(k, v)
  end
  RUN_TIMERS(2)
end

for _, modo in ipairs(MODOS) do
  PASO("modo " .. modo[1], function()
    poner(modo[2])
    for _, id in ipairs(PAGINAS) do
      A.Fire("SHOW_OPTIONS", id)
      TIEMPO(1)
      local o = A.UI.Options.frame
      REVISA(o and o:IsShown(), "la ventana no abrió en " .. id)
      if o and o:IsShown() then
        local f = detras(o, 32)
        SNAP("150-acc-" .. modo[1] .. "-" .. id, f, { o })
        f:Hide()
      end
    end
    local o = A.UI.Options.frame
    if o then o:Hide() end
  end)
end
poner({})

print("errores en galeria150_accesibilidad:", #ERRORS - antes)
PRUEBA_FIN("galeria 1.5.0 accesibilidad")
