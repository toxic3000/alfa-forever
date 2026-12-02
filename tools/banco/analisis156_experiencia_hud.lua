-- Análisis 1.5.6 (experiencia): el HUD de Alfa en su lugar de fábrica, todo a la
-- vez (flecha, sus placas, el rastreador, Lya y su globo, un aviso, un anuncio
-- grande y uno chico). Solo mide: el rectángulo de cada pieza, cuáles se enciman
-- entre sí y con los lugares de fábrica del juego (minimapa, retratos, barras,
-- chat, el texto de zona), en 1365x768 (1080p, escala automática) y con
-- «Letra más grande». No es prueba de tools/prueba.py.
-- Uso: ALFA_DIST=dist156-experiencia BANCO_FIEL=1 python -I tools/escena.py analisis156_experiencia_hud.lua
PRUEBA_AREA("análisis 1.5.6 HUD")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Ru = NS_OF("Alfa_Rutas")
local ML = NS_OF("Alfa_Lya")
if N.Entrando then N.Entrando = function() return false end end

local W, H = UIParent:GetWidth(), UIParent:GetHeight()
-- Los lugares de fábrica del juego (FrameXML de referencia/, aproximados a 1365x768).
local JUEGO = {
  { "minimapa", W - 200, H - 210, W, H },
  { "tu retrato y el de tu blanco", 0, H - 110, 470, H },
  { "texto de zona del juego", W / 2 - 300, H - 230, W / 2 + 300, H - 130 },
  { "barras de acción", W / 2 - 520, 0, W / 2 + 520, 130 },
  { "chat", 0, 130, 430, 330 },
  { "seguimiento de misiones del juego", W - 260, H - 560, W - 20, H - 230 },
}

local function rect(f)
  if not (f and f.IsShown and f:IsShown() and f.GetLeft and f:GetLeft()) then return nil end
  local s = f.GetEffectiveScale and f:GetEffectiveScale() / UIParent:GetEffectiveScale() or 1
  return { f:GetLeft() * s, f:GetBottom() * s, f:GetRight() * s, f:GetTop() * s }
end
local function cruce(a, b)
  local x = math.min(a[3], b[3]) - math.max(a[1], b[1])
  local y = math.min(a[4], b[4]) - math.max(a[2], b[2])
  if x <= 0 or y <= 0 then return 0 end
  return x * y
end

local function mostrarTodo()
  local Rs = Ru and Ru.Rastreador
  if Rs and Rs.Mostrar then pcall(Rs.Mostrar) pcall(Rs.Pintar) end
  local flecha = rawget(_G, "AlfaNavArrow")
  if flecha then flecha:Show() end
  if ML and ML.UI and ML.UI.Aplicar then pcall(ML.UI.Aplicar) end
  if ML and ML.UI and ML.UI.Hablar then
    pcall(ML.UI.Hablar, { texto = "Sigue la cadena. Te faltan 2 de 3 para terminar la cadena. Al final: Capa de cuero reforzado.", pedido = true, segundos = 60 })
  end
  pcall(K.Aviso, { pedido = true, lya = false, titulo = "Tus bolsas casi llenas", texto = "Te quedan 2 espacios. Vende lo gris con un clic.",
    accion = { texto = "Vender lo gris", alClic = function() end }, duracion = 60 })
  pcall(K.Anuncio, { estilo = "zona", titulo = "Los Baldíos", texto = "El Cruce · Niveles 10–25", segundos = 60, prioridad = 1 })
  TIEMPO_CORTO(1.5)
end

local function medir(etiqueta)
  mostrarTodo()
  local piezas = {}
  local function pieza(nombre, global)
    local r = rect(rawget(_G, global))
    if r then piezas[#piezas + 1] = { nombre, r } end
  end
  pieza("flecha", "AlfaNavArrow")
  pieza("placas de la flecha", "AlfaNavPlacas")
  pieza("rastreador", "AlfaRastreador")
  pieza("Lya", "AlfaLyaLoba")
  pieza("globo de Lya", "AlfaLyaGlobo")
  pieza("anuncio grande", "AlfaAnuncio")
  pieza("anuncio chico", "AlfaAnuncioChico")
  for i, a in ipairs(K.AVISOS_VIVOS and K.AVISOS_VIVOS() or {}) do local r = rect(a) if r then piezas[#piezas + 1] = { "aviso " .. i, r } end end
  -- (los avisos no tienen nombre global: los hijos a la vista del ancla)
  local ancla = rawget(_G, "AlfaAvisosAncla")
  if ancla and ancla.GetChildren then
    for _, h in ipairs({ ancla:GetChildren() }) do local r = rect(h) if r then piezas[#piezas + 1] = { "aviso", r } end end
  end
  local area = W * H
  print(("%s · pantalla %dx%d"):format(etiqueta, W, H))
  local suma = 0
  for _, p in ipairs(piezas) do
    local r = p[2]
    local a = (r[3] - r[1]) * (r[4] - r[2])
    suma = suma + a
    print(("   %-22s x %4d-%4d  y %4d-%4d  (%4.1f %% de la pantalla)"):format(p[1], r[1], r[3], r[2], r[4], 100 * a / area))
  end
  print(("   todo junto: %.1f %% de la pantalla"):format(100 * suma / area))
  for i = 1, #piezas do
    for j = i + 1, #piezas do
      local c = cruce(piezas[i][2], piezas[j][2])
      if c > 50 then print(("   SE ENCIMAN: %s y %s (%d px²)"):format(piezas[i][1], piezas[j][1], c)) end
    end
    for _, g in ipairs(JUEGO) do
      local c = cruce(piezas[i][2], { g[2], g[3], g[4], g[5] })
      if c > 50 then print(("   TAPA AL JUEGO: %s sobre %s (%d px²)"):format(piezas[i][1], g[1], c)) end
    end
  end
end

SNAPSHOTS = {}
local function foto(nombre)
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetFrameStrata("BACKGROUND")
  f:SetAllPoints(UIParent)
  local t = f:CreateTexture(nil, "BACKGROUND", nil, -8)
  t:SetAllPoints(f)
  t:SetTexture("white")
  t:SetGradient("VERTICAL", CreateColor(0.05, 0.055, 0.07, 1), CreateColor(0.12, 0.13, 0.17, 1))
  local extra = {}
  for _, g in ipairs({ "AlfaNavArrow", "AlfaNavPlacas", "AlfaRastreador", "AlfaLyaLoba", "AlfaLyaGlobo", "AlfaAnuncio", "AlfaAnuncioChico", "AlfaAvisosAncla" }) do
    local x = rawget(_G, g)
    if x and x:IsShown() then extra[#extra + 1] = x end
  end
  local entries, l, b, w, h = DUMP(f, extra)
  SNAPSHOTS[nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
PASO("HUD de fábrica", function() medir("HUD de fábrica") foto("156-hud-fabrica") end)
PASO("anuncio de rincón con la flecha", function()
  if K.QuitarAnuncio then pcall(K.QuitarAnuncio) end
  TIEMPO_CORTO(1)
  pcall(K.Anuncio, { estilo = "subzona", titulo = "Oasis Estancado", segundos = 60, prioridad = 1 })
  TIEMPO_CORTO(1.5)
  local r = rect(rawget(_G, "AlfaAnuncioChico"))
  local fl = rect(rawget(_G, "AlfaNavArrow"))
  if r and fl then print(("ANUNCIO CHICO x %d-%d y %d-%d · cruce con la flecha %d px²"):format(r[1], r[3], r[2], r[4], cruce(r, fl))) end
  foto("156-hud-subzona")
end)
PASO("HUD con letra grande", function()
  N.PonerAjuste("nucleo.letraGrande", true)
  TIEMPO(1)
  medir("HUD con «Letra más grande»")
  N.PonerAjuste("nucleo.letraGrande", nil)
end)
PRUEBA_FIN()
