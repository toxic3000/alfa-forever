-- Galería de la 1.5.0 (UX, pedido de Toxic tras jugarla): para revisar a ojo,
-- antes y después del cambio.
--   * Los avisos de Alfa («el cuadro se medio pierde con la interfaz
--     original») sobre fondos del juego: pasto a pleno sol, una mazmorra
--     oscura, las barras de acción con el chat y un aviso del juego, y en su
--     lugar de fábrica junto a los marcos de arriba del juego (tu retrato, el
--     de tu blanco con sus efectos, el texto de misión del centro, los
--     beneficios y el minimapa).
--   * Tu ficha (/alfa ficha): tu personaje con todo, «Tus personajes», un
--     personaje recién hecho (lo que aún no se sabe) y la portada de Hoy con
--     el lobo que la abre.
-- Los marcos del juego son dibujos de muestra (el banco no tiene su arte).
-- Datos de muestra (Lobato y su manada), nada de ningún jugador real.
-- Uso (después de tools/build.py; con ALFA_DIST, otra carpeta de build):
--   BANCO_SUFIJO=antes|despues python -I tools/escena.py galeria150_ux.lua
-- Deja tools/banco/shot-150-avisos-<fondo>-<sufijo>.png y shot-150-ficha-*-<sufijo>.png.
SNAPSHOTS = {}
local function SNAP(name, root, extra)
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[name] = { entries = entries, l = l, b = b, w = w, h = h }
end
-- (la letra media del banco, la de fábrica: con 0.64 un título de una línea
-- se medía de dos y la captura salía con un hueco que el juego no tiene)
BANCO_LETRA = nil
local SUF = (os and os.getenv and os.getenv("BANCO_SUFIJO")) or "despues"
if SUF == "" then SUF = "despues" end

GetMoney = function() return 1530676 end
UnitName = function() return "Lobato" end
UnitClass = function() return "Guerrero", "WARRIOR" end
UnitRace = function() return "Humano", "Human" end
UnitLevel = function() return 34 end
UnitXP = function() return 31000 end
UnitXPMax = function() return 52000 end
GetXPExhaustion = function() return 12000 end
GetGuildInfo = function() return "La Jauría" end
GetRealZoneText = function() return "Loch Modan" end
GetInventoryItemDurability = function(r) if r <= 10 then return 92, 100 end return nil end
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 22 end
C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and 3 or 4, 0 end
C_SkillInfo = C_SkillInfo or {}
local OFICIOS = { { skillID = 164, skillName = "Herrería", rank = 255, maxRank = 300 }, { skillID = 186, skillName = "Minería", rank = 300, maxRank = 300 },
  { skillID = 185, skillName = "Cocina", rank = 180, maxRank = 225 }, { skillID = 356, skillName = "Pesca", rank = 159, maxRank = 225 } }
local oficios = OFICIOS
C_SkillInfo.GetNumSkillLines = function() return #oficios end
C_SkillInfo.GetSkillLineInfo = function(i) return oficios[i] end
for clase, c in pairs({ WARRIOR = { 0.78, 0.61, 0.43 }, HUNTER = { 0.67, 0.83, 0.45 }, MAGE = { 0.25, 0.78, 0.92 } }) do
  RAID_CLASS_COLORS[clase] = { r = c[1], g = c[2], b = c[3] }
end
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
for _, n in ipairs({ "AlfaLyaLoba", "AlfaInicioAviso", "AlfaRastreador", "AlfaNavArrow" }) do
  local f = rawget(_G, n)
  if type(f) == "table" and f.Hide then f:Hide() end
end
local antes = #ERRORS

---------------------------------------------------------------------------
-- Pinceles
---------------------------------------------------------------------------
local semilla = 23
local function azar()
  semilla = (semilla * 1103515245 + 12345) % 2147483648
  return semilla / 2147483648
end
local function lienzo(w, h)
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetFrameStrata("BACKGROUND")
  f:SetSize(w, h)
  f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
  return f
end
-- Un rectángulo liso (x, y desde arriba a la izquierda de f).
local function liso(f, x, y, w, h, c, sub)
  local t = f:CreateTexture(nil, "BACKGROUND", nil, sub or -6)
  t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
  t:SetSize(w, h)
  t:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
  return t
end
-- Un degradado vertical: abajo c1, arriba c2.
local function degradado(f, x, y, w, h, c1, c2, sub)
  local t = f:CreateTexture(nil, "BACKGROUND", nil, sub or -8)
  t:SetTexture("white")
  t:SetGradient("VERTICAL", CreateColor(c1[1], c1[2], c1[3], c1[4] or 1), CreateColor(c2[1], c2[2], c2[3], c2[4] or 1))
  t:SetSize(w, h)
  t:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
  return t
end
local function disco(f, cx, cy, rx, ry, c, sub)
  local t = f:CreateTexture(nil, "BACKGROUND", nil, sub or -5)
  t:SetTexture("circle")
  t:SetSize(rx * 2, ry * 2)
  t:SetPoint("CENTER", f, "TOPLEFT", cx, -cy)
  t:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
  return t
end
-- Un texto «del juego» (el banco no tiene su letra: sale con la de Alfa).
local function letrero(f, x, y, texto, rol, color, w, centro)
  local fs = K.Texto(f, rol or "nota", "texto")
  fs:SetDrawLayer("ARTWORK")
  fs:SetText(texto)
  if color then fs:SetTextColor(color[1], color[2], color[3], color[4] or 1) end
  fs:SetPoint(centro and "TOP" or "TOPLEFT", f, "TOPLEFT", x, -y)
  if w then fs:SetWidth(w) fs:SetJustifyH(centro and "CENTER" or "LEFT") end
  return fs
end
-- Un ícono del juego de muestra: un cuadro con borde y su color.
local function icono(f, x, y, tam, borde)
  liso(f, x, y, tam, tam, borde or { 0.32, 0.28, 0.2 }, -3)
  local h = azar()
  local r, g, b = 0.25 + 0.4 * azar(), 0.2 + 0.35 * azar(), 0.15 + 0.3 * azar()
  if h < 0.33 then r = r + 0.2 elseif h < 0.66 then g = g + 0.15 else b = b + 0.25 end
  liso(f, x + 2, y + 2, tam - 4, tam - 4, { r, g, b }, -2)
  liso(f, x + 2, y + 2, tam - 4, math.floor((tam - 4) / 3), { 1, 1, 1, 0.12 }, -1)
end

---------------------------------------------------------------------------
-- Los fondos
---------------------------------------------------------------------------
local W, H = 600, 430
local FONDOS = {}

-- Pasto a pleno sol, con cielo arriba (lo más claro que hay en el juego).
function FONDOS.pasto()
  local f = lienzo(W, H)
  degradado(f, 0, 0, W, H * 0.38, { 0.8, 0.88, 0.95 }, { 0.5, 0.7, 0.92 }, -8)
  disco(f, W * 0.25, H * 0.42, W * 0.45, H * 0.12, { 0.5, 0.64, 0.42 }, -7)
  disco(f, W * 0.8, H * 0.43, W * 0.4, H * 0.1, { 0.46, 0.6, 0.38 }, -7)
  degradado(f, 0, H * 0.38, W, H * 0.62, { 0.27, 0.43, 0.14 }, { 0.47, 0.65, 0.27 }, -6)
  for _ = 1, 1400 do
    local x, y = azar() * W, H * 0.4 + azar() * H * 0.6
    local v = azar()
    local c = v < 0.7 and { 0.33 + 0.25 * azar(), 0.52 + 0.25 * azar(), 0.14 + 0.15 * azar(), 0.8 }
      or (v < 0.93 and { 0.2, 0.34, 0.1, 0.8 } or { 0.92, 0.86, 0.4, 0.9 })
    liso(f, x, y, 1.5, 3 + azar() * 5, c, -4)
  end
  for _ = 1, 12 do
    local x, y = azar() * W, azar() * H * 0.3
    disco(f, x, y, 26 + azar() * 30, 8 + azar() * 6, { 1, 1, 1, 0.5 }, -7)
  end
  return f
end

-- Una mazmorra oscura: piedra, una antorcha lejos.
function FONDOS.mazmorra()
  local f = lienzo(W, H)
  liso(f, 0, 0, W, H, { 0.03, 0.03, 0.036 }, -8)
  local fila = 0
  for y = 0, H, 22 do
    local d = (fila % 2) * 24
    for x = -d, W, 48 do
      local v = 0.055 + azar() * 0.05
      liso(f, x + 1, y + 1, 46, 20, { v, v * 0.95, v * 0.88 }, -7)
    end
    fila = fila + 1
  end
  disco(f, W * 0.86, H * 0.3, 170, 170, { 1, 0.5, 0.18, 0.08 }, -5)
  disco(f, W * 0.86, H * 0.3, 70, 70, { 1, 0.62, 0.25, 0.16 }, -5)
  disco(f, W * 0.86, H * 0.3, 8, 14, { 1, 0.85, 0.5, 0.9 }, -4)
  degradado(f, 0, 0, W, H, { 0, 0, 0, 0.55 }, { 0, 0, 0, 0 }, -3)
  return f
end

-- Las barras de acción del juego con el chat, la experiencia y un aviso del juego.
function FONDOS.barras()
  local f = lienzo(W, H)
  degradado(f, 0, 0, W, H, { 0.15, 0.16, 0.12 }, { 0.32, 0.35, 0.27 }, -8)
  for _ = 1, 500 do
    local v = 0.12 + azar() * 0.18
    liso(f, azar() * W, azar() * H, 2 + azar() * 6, 1 + azar() * 3, { v, v * 1.08, v * 0.85, 0.5 }, -7)
  end
  -- El chat (negro translúcido) con sus líneas.
  liso(f, 8, H - 210, 330, 128, { 0, 0, 0, 0.38 }, -5)
  local lineas = {
    { "[General] Ragnar: ¿alguien para las Minas de la Muerte?", { 1, 0.75, 0.75 } },
    { "Recibes botín: [Cuero ligero] x2", { 0.15, 0.8, 0.15 } },
    { "[Hermandad] Lyara: ya llegué al 60 :D", { 0.25, 1, 0.25 } },
    { "Tu habilidad en Desuello sube a 151.", { 0.33, 0.33, 1 } },
    { "Bruma te susurra: ¿vamos de pesca?", { 1, 0.5, 1 } },
  }
  for i, l in ipairs(lineas) do letrero(f, 14, H - 206 + (i - 1) * 18, l[1], "nota", l[2], 320) end
  -- La experiencia (morada, con lo descansado) y la barra de acción.
  liso(f, 0, H - 72, W, 10, { 0.05, 0.04, 0.06 }, -5)
  liso(f, 0, H - 71, W * 0.62, 8, { 0.58, 0.0, 0.55 }, -4)
  liso(f, W * 0.62, H - 71, W * 0.14, 8, { 0.0, 0.39, 0.88, 0.7 }, -4)
  liso(f, 0, H - 62, W, 62, { 0.1, 0.09, 0.075 }, -5)
  liso(f, 0, H - 62, W, 2, { 0.48, 0.38, 0.2 }, -4)
  for i = 0, 13 do icono(f, 12 + i * 41, H - 50, 38) end
  -- Un aviso del juego (como los de logros y recetas), arriba de las barras.
  local tx, ty = W - 290, H - 160
  liso(f, tx, ty, 270, 64, { 0.78, 0.62, 0.25 }, -4)
  liso(f, tx + 2, ty + 2, 266, 60, { 0.05, 0.045, 0.035, 0.97 }, -3)
  icono(f, tx + 10, ty + 12, 40, { 0.78, 0.62, 0.25 })
  letrero(f, tx + 60, ty + 12, "Receta aprendida", "encabezado", { 1, 0.82, 0 })
  letrero(f, tx + 60, ty + 32, "Tónico de maná menor", "nota", { 1, 1, 1 })
  return f
end

-- Arriba de la pantalla, con los marcos del juego (el lugar de fábrica de los avisos).
function FONDOS.marcos()
  local PW, PH = math.floor(UIParent:GetWidth() + 0.5), 600
  local f = lienzo(PW, PH)
  degradado(f, 0, 0, PW, PH, { 0.2, 0.24, 0.16 }, { 0.42, 0.52, 0.6 }, -8)
  for _ = 1, 900 do
    local v = 0.18 + azar() * 0.25
    liso(f, azar() * PW, PH * 0.35 + azar() * PH * 0.65, 2 + azar() * 8, 1 + azar() * 4, { v, v * 1.15, v * 0.8, 0.45 }, -7)
  end
  -- Un marco de unidad del juego: retrato, nombre, vida y maná.
  local function unidad(x, y, nombre, cNombre)
    liso(f, x, y, 232, 92, { 0.62, 0.5, 0.25 }, -5)
    liso(f, x + 2, y + 2, 228, 88, { 0.06, 0.055, 0.05, 0.92 }, -4)
    disco(f, x + 46, y + 46, 34, 34, { 0.62, 0.5, 0.25 }, -3)
    disco(f, x + 46, y + 46, 31, 31, { 0.42, 0.33, 0.27 }, -2)
    liso(f, x + 90, y + 22, 128, 18, cNombre, -3)
    letrero(f, x + 94, y + 24, nombre, "pequeno", { 1, 0.82, 0 })
    liso(f, x + 90, y + 44, 128, 13, { 0.1, 0.8, 0.1 }, -3)
    liso(f, x + 90, y + 60, 128, 11, { 0.15, 0.3, 0.95 }, -3)
  end
  unidad(19, 4, "Lobato", { 0.1, 0.1, 0.1, 0.6 })
  unidad(250, 4, "Jabalí de la Cresta", { 0.8, 0.1, 0.05, 0.85 })
  -- Los efectos del blanco (dos filas) y el blanco de tu blanco.
  for i = 0, 7 do icono(f, 254 + i * 23, 100, 21) end
  for i = 0, 4 do icono(f, 254 + i * 23, 124, 21) end
  liso(f, 432, 98, 96, 40, { 0.62, 0.5, 0.25 }, -5)
  liso(f, 434, 100, 92, 36, { 0.06, 0.055, 0.05, 0.92 }, -4)
  liso(f, 466, 110, 54, 8, { 0.1, 0.8, 0.1 }, -3)
  disco(f, 450, 118, 13, 13, { 0.42, 0.33, 0.27 }, -3)
  -- El texto de misión del juego (arriba al centro) y un aviso del juego.
  letrero(f, PW / 2, 124, "Jabalí de la Cresta muerto: 3/8", "encabezado", { 1, 0.82, 0 }, 512, true)
  letrero(f, PW / 2, 146, "Jabalí de la Cresta muerto: 4/8", "encabezado", { 1, 0.82, 0 }, 512, true)
  -- Los beneficios (arriba a la derecha) y el minimapa.
  for i = 0, 7 do icono(f, PW - 205 - 32 - i * 34, 13, 30) end
  disco(f, PW - 92, 92, 74, 74, { 0.62, 0.5, 0.25 }, -4)
  disco(f, PW - 92, 92, 68, 68, { 0.3, 0.38, 0.24 }, -3)
  letrero(f, PW - 92, 172, "Loch Modan", "nota", { 1, 0.82, 0 }, 160, true)
  return f
end

---------------------------------------------------------------------------
-- Los avisos (los mismos tres en cada fondo, para comparar)
---------------------------------------------------------------------------
local function cerrarTodos()
  for _, a in ipairs(K.Avisos and K.Avisos() or {}) do if a.alfaVivo and a.Cerrar then a:Cerrar() end end
end
local function avisosDePrueba()
  cerrarTodos()
  local a1 = K.Aviso({ pedido = true, lya = false, modulo = "ruta", titulo = "3 misiones listas para entregar",
    texto = "Mariscal Dughan, Guardia Thomas y William Pestle te esperan en Villadorada.",
    accion = { texto = "Llévame", alClic = function() end }, acciones = { { texto = "Luego", alClic = function() end } }, duracion = 600 })
  local a2 = K.Aviso({ pedido = true, lya = false, modulo = "bolsas", titulo = "Tus bolsas casi llenas", texto = "Te quedan 2 espacios. Vende lo gris con un clic.",
    accion = { texto = "Vender lo gris", alClic = function() end }, duracion = 600 })
  local a3 = K.Aviso({ pedido = true, lya = false, modulo = "mazmorras", titulo = "Un jefe raro anda cerca", texto = "Lúgubre el Carroñero, a 80 m al norte.", duracion = 600 })
  local lista = {}
  for _, a in ipairs({ a1, a2, a3 }) do
    if type(a) == "table" then
      if not a:IsShown() then a:Show() end
      a:SetAlpha(1)
      lista[#lista + 1] = a
    end
  end
  if K.RecolocarAvisos then K.RecolocarAvisos() end
  return lista
end
local function volverAncla()
  if K.MovibleVolver then pcall(K.MovibleVolver, "avisos") end
end

for _, nombre in ipairs({ "pasto", "mazmorra", "barras" }) do
  PASO("avisos sobre " .. nombre, function()
    local f = FONDOS[nombre]()
    local ancla = K.AnclaAvisos()
    ancla:ClearAllPoints()
    -- Sobre las barras, la pila baja hasta pisar el chat y el aviso del juego.
    local y = nombre == "barras" and 70 or 46
    ancla:SetPoint("TOPLEFT", f, "TOPLEFT", nombre == "barras" and 150 or 120, -y)
    local lista = avisosDePrueba()
    REVISA(#lista == 3, "no salieron los tres avisos sobre " .. nombre)
    SNAP("150-avisos-" .. nombre .. "-" .. SUF, f, lista)
    f:Hide()
    cerrarTodos()
    volverAncla()
  end)
end

PASO("avisos en su lugar de fábrica, con los marcos del juego", function()
  local f = FONDOS.marcos()
  volverAncla()
  local lista = avisosDePrueba()
  REVISA(#lista == 3, "no salieron los avisos en su lugar")
  SNAP("150-avisos-lugar-" .. SUF, f, lista)
  f:Hide()
  cerrarTodos()
end)

---------------------------------------------------------------------------
-- Tu ficha
---------------------------------------------------------------------------
local In = NS_OF("Alfa_Inicio")
local Fi = In and In.Ficha
if In and In.Jugado then In.Jugado.Datos = function() return { total = 810000 } end end
local db = N.Datos("inicio")
db.ficha = db.ficha or {}
db.ficha["Lyara-Reino"] = { nombre = "Lyara", clase = "HUNTER", claseNombre = "Cazadora", nivel = 60, oro = 4210050,
  oficios = { { linea = 393, nombre = "Desuello", r = 300, m = 300 }, { linea = 165, nombre = "Peletería", r = 285, m = 300 } }, descansada = 0.5, visto = time() - 7200 }
db.ficha["Brasa-Reino"] = { nombre = "Brasa", clase = "MAGE", claseNombre = "Maga", nivel = 22, oro = 85300,
  oficios = { { linea = 197, nombre = "Sastrería", r = 110, m = 150 }, { linea = 333, nombre = "Encantamiento", r = 95, m = 150 } }, descansada = 1.2, visto = time() - 3 * 86400 }

PASO("la portada de Hoy con el lobo de tu ficha", function()
  local dur = N.Duracion
  N.Duracion = function() return "1 h 48 min" end
  A.Fire("SHOW_OPTIONS", "inicio")
  TIEMPO(1)
  local o = A.UI and A.UI.Options and A.UI.Options.frame
  REVISA(o and o:IsShown(), "no abrió Hoy")
  if o then SNAP("150-ficha-portada-" .. SUF, o) o:Hide() end
  N.Duracion = dur
end)

PASO("tu ficha con todo y tus personajes", function()
  REVISA(Fi, "no está la ficha")
  if not Fi then return end
  local v = Fi.Abrir("yo")
  TIEMPO(1)
  SNAP("150-ficha-yo-" .. SUF, v)
  Fi.Abrir("todos")
  TIEMPO(1)
  SNAP("150-ficha-todos-" .. SUF, v)
  v:Cerrar()
end)

PASO("la portada de Hoy después de abrir tu ficha", function()
  local dur = N.Duracion
  N.Duracion = function() return "1 h 48 min" end
  A.Fire("SHOW_OPTIONS", "inicio")
  TIEMPO(1)
  local o = A.UI and A.UI.Options and A.UI.Options.frame
  if o then SNAP("150-ficha-portada-vista-" .. SUF, o) o:Hide() end
  N.Duracion = dur
end)

PASO("un personaje recién hecho: lo que aún no se sabe", function()
  if not Fi then return end
  UnitName = function() return "Cachorro" end
  UnitLevel = function() return 1 end
  UnitXP = function() return 0 end
  UnitXPMax = function() return 400 end
  GetXPExhaustion = function() return nil end
  GetGuildInfo = function() return nil end
  GetRealZoneText = function() return "Valle de Northshire" end
  GetMoney = function() return 0 end
  oficios = {}
  if In and In.Jugado then In.Jugado.Datos = function() return nil end end
  db.ficha = {}
  local v = Fi.Abrir("yo")
  TIEMPO(1)
  SNAP("150-ficha-nuevo-" .. SUF, v)
  Fi.Abrir("todos")
  TIEMPO(1)
  SNAP("150-ficha-nuevo-todos-" .. SUF, v)
  v:Cerrar()
end)

print(("GALERIA 150 UX (%s): %d capturas, %d errores nuevos"):format(SUF, (function() local n = 0 for _ in pairs(SNAPSHOTS) do n = n + 1 end return n end)(), #ERRORS - antes))
PRUEBA_FIN("galeria150_ux")
