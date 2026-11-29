-- Escenas de la 1.4.3 para la galería de CurseForge (python -I tools/escena.py galeria143.lua):
-- el mapa y la brújula de la mazmorra, «Un plan para conseguir…» (un material
-- y «100 de oro») y el banco con «Banco del juego». Sobre una noche oscura como
-- las de la 1.4.2 (nada de fondo verde liso). Datos de muestra, nada de ningún
-- jugador real; la mazmorra y sus jefes son inventados.
SNAPSHOTS = {}
local function SNAP(name, root, extra)
  local entries, l, b, w, h = DUMP(root, extra)
  SNAPSHOTS[name] = { entries = entries, l = l, b = b, w = w, h = h }
end
BANCO_LETRA = 0.64
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
for _, n in ipairs({ "AlfaLyaLoba", "AlfaInicioAviso", "AlfaRastreador", "AlfaNavArrow" }) do
  local f = rawget(_G, n)
  if type(f) == "table" and f.Hide then f:Hide() end
end

---------------------------------------------------------------------------
-- El cielo de noche detrás de las vistas (como galeria142.lua)
---------------------------------------------------------------------------
local semilla = 11
local function azar()
  semilla = (semilla * 1103515245 + 12345) % 2147483648
  return semilla / 2147483648
end
local function capa(f, nivel, sub)
  local t = f:CreateTexture(nil, nivel or "BACKGROUND")
  if sub then t:SetDrawLayer(nivel or "BACKGROUND", sub) end
  return t
end
local function degradado(t, orient, a, b)
  t:SetTexture("white")
  t:SetGradient(orient, CreateColor(a[1], a[2], a[3], a[4] or 1), CreateColor(b[1], b[2], b[3], b[4] or 1))
end
local function escenario(w, h, estrellas)
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetFrameStrata("BACKGROUND")
  f:SetSize(w, h)
  local cielo = capa(f, "BACKGROUND", -8)
  cielo:SetAllPoints(f)
  degradado(cielo, "VERTICAL", { 0.035, 0.04, 0.045 }, { 0.09, 0.11, 0.14 })
  for _ = 1, math.floor(w * h * (estrellas or 0.35) / 4000) do
    local s = capa(f, "BACKGROUND", -6)
    local tam = azar() < 0.85 and 1 or 2
    s:SetSize(tam, tam)
    s:SetPoint("TOPLEFT", f, "TOPLEFT", azar() * w, -azar() * h * (estrellas or 0.35))
    local v = 0.55 + azar() * 0.4
    s:SetColorTexture(v, v, v * 1.05, 0.25 + azar() * 0.45)
  end
  local function colina(cx, cy, rx, ry, c)
    local t = capa(f, "BACKGROUND", -4)
    t:SetTexture("circle")
    t:SetSize(rx * 2, ry * 2)
    t:SetPoint("CENTER", f, "BOTTOMLEFT", cx, cy)
    t:SetVertexColor(c[1], c[2], c[3], 1)
  end
  colina(w * 0.18, -h * 0.05, w * 0.42, h * 0.32, { 0.06, 0.07, 0.08 })
  colina(w * 0.78, -h * 0.08, w * 0.5, h * 0.36, { 0.055, 0.065, 0.075 })
  colina(w * 0.45, -h * 0.2, w * 0.55, h * 0.34, { 0.04, 0.045, 0.05 })
  f:Show()
  return f
end
local function snapEn(nombre, marcos, aire)
  local lista = {}
  for _, m in ipairs(marcos) do if m and m:IsShown() then lista[#lista + 1] = m end end
  if #lista == 0 then NOTE("galeria143", "nada que capturar en " .. nombre) return end
  local l, r, t, b = math.huge, -math.huge, -math.huge, math.huge
  for _, m in ipairs(lista) do
    if m:GetLeft() then
      l = math.min(l, m:GetLeft()) r = math.max(r, m:GetRight())
      t = math.max(t, m:GetTop()) b = math.min(b, m:GetBottom())
    end
  end
  aire = aire or 40
  l, r, t, b = l - aire, r + aire, t + aire, b - aire
  local esc = escenario(r - l, t - b)
  esc:ClearAllPoints()
  esc:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
  SNAP(nombre, esc, lista)
  esc:Hide()
end

-- El banco no dibuja los íconos de las monedas dentro del texto: el dinero va
-- con sus letras, la otra forma en que Alfa lo escribe.
local dineroConIconos = N.Dinero
N.Dinero = N.DineroTexto or N.Dinero
-- 1.4.5 (26): nada de nombres inventados. Las zonas propias de Forever que el
-- banco no conoce (fuera de BANCO_ZONAS: su C_Map les da «Zona 2521») no
-- entran a la captura: el plan solo ofrece zonas con su nombre real del juego.
local function zonaConocida(mapa)
  return type(BANCO_ZONAS) == "table" and BANCO_ZONAS[mapa] ~= nil
end

---------------------------------------------------------------------------
-- 1. El mapa y la brújula de la mazmorra
---------------------------------------------------------------------------
PASO("mapa de la mazmorra", function()
  local Mz = NS_OF("Alfa_Mazmorras")
  local D, Md, Bj = Mz.D, Mz.MapaDentro, Mz.Brujula
  if not (Md and Bj) then NOTE("galeria143", "sin mapa o brújula de mazmorra") return end
  local KEY = "galeria-cueva"
  local NOMBRE = "La Cueva del Colmillo"
  local JEFES = {
    { id = "j1", orden = 1, indice = 1, nombre = "Garra Vieja", encuentro = 101 },
    { id = "j2", orden = 2, indice = 2, nombre = "La Sombra del Pozo", encuentro = 102 },
    { id = "j3", orden = 3, indice = 3, nombre = "Tejedora de Ceniza", encuentro = 103 },
    { id = "j4", orden = 4, indice = 4, nombre = "Rey de los Huesos", encuentro = 104 },
  }
  local real = { Jefes = D.Jefes, Actual = D.MazmorraActual, Nombre = D.Nombre }
  D.Jefes = function(k) if k == KEY then return JEFES end return real.Jefes(k) end
  D.MazmorraActual = function() return KEY end
  D.Nombre = function(k) if k == KEY then return NOMBRE end return real.Nombre(k) end
  local CM = C_Map
  CM.GetBestMapForUnit = function() return 9101 end
  local info = CM.GetMapInfo
  CM.GetMapInfo = function(id) if id == 9101 then return { mapID = id, name = NOMBRE, mapType = 4, parentMapID = 1413 } end return info(id) end
  CM.GetMapGroupID = function() return nil end
  CM.GetMapArtLayers = function(id) if id == 9101 then return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end return nil end
  CM.GetMapArtLayerTextures = function() local t = {} for i = 1, 12 do t[i] = 136000 + i end return t end
  CM.GetPlayerMapPosition = function() return nil end
  IsInInstance = function() return true, "party" end
  C_EncounterJournal = C_EncounterJournal or {}
  C_EncounterJournal.GetEncountersOnMap = function(mapa)
    if mapa ~= 9101 then return {} end
    return { { encounterID = 104, mapX = 0.82, mapY = 0.22 }, { encounterID = 101, mapX = 0.10, mapY = 0.86 },
      { encounterID = 102, mapX = 0.44, mapY = 0.40 }, { encounterID = 103, mapX = 0.62, mapY = 0.70 } }
  end
  EJ_GetEncounterInfo = function(id) return ({ [101] = "Garra Vieja", [102] = "La Sombra del Pozo", [103] = "Tejedora de Ceniza", [104] = "Rey de los Huesos" })[id] end
  GetSubZoneText = function() return "La Galería de las Arañas" end
  GetPlayerFacing = function() return nil end
  -- Ya cayó el primero: «vas por aquí» entre él y el siguiente.
  D.MarcarJefe(KEY, "j1")
  Md.Abrir()
  TIEMPO(1)
  Md.Pintar()
  Bj.Pintar()
  TIEMPO(1)
  local w, b = Md.Ventana(), Bj.Placa()
  if not (w and w:IsShown()) then NOTE("galeria143", "no abrió el mapa de la mazmorra") return end
  snapEn("143-mapa", { w }, 28)
  -- La brújula aparte (es chica: la galería la agranda).
  if b and b:IsShown() then
    w:Hide()
    snapEn("143-brujula", { b }, 22)
    w:Show()
  else
    NOTE("galeria143", "no salió la brújula")
  end
  w:Cerrar()
  IsInInstance = function() return false end
  Bj.Pintar()
  D.Jefes, D.MazmorraActual, D.Nombre = real.Jefes, real.Actual, real.Nombre
end)

---------------------------------------------------------------------------
-- 2 y 3. «Un plan para conseguir…»: 20 barras de bronce y «100 de oro»
---------------------------------------------------------------------------
PASO("conseguir", function()
  local Ru = NS_OF("Alfa_Rutas")
  local Rc = NS_OF("Alfa_Recoleccion")
  local Cs, VC = Ru.Conseguir, Ru.VistaConseguir
  if not (Cs and VC) then NOTE("galeria143", "sin Conseguir") return end
  local Ll = Rc and Rc.Llevar
  if Ll and Ll.Puntos then
    local puntos = Ll.Puntos
    Ll.Puntos = function(clave)
      local out = {}
      for mapa, n in pairs(puntos(clave) or {}) do
        if zonaConocida(mapa) then out[mapa] = n end
      end
      return out
    end
  end
  local Cm = A.Compat
  local mw = Cm.MapToWorld
  Cm.MapToWorld = function(m, x, y) return mw(m, x, y, "e") end
  Cm.GetPlayerMapPosition = function() return 1411, 52, 48 end
  Cm.GetUnitZone = function() return 1411 end
  local COBRE, ESTANO, B_COBRE, BRONCE = 2770, 2771, 2840, 2841
  local bolsas, banco = { [B_COBRE] = 4 }, { [ESTANO] = 3 }
  Cm.GetItemCount = function(id, conBanco) return (bolsas[id] or 0) + (conBanco and (banco[id] or 0) or 0) end
  local B = AlfaBolsas
  B.Cuantos = function(id) local x, k = bolsas[id] or 0, banco[id] or 0 return x + k, x, k, x + k end
  B.QuienTiene = function() return {} end
  VC.Abrir(BRONCE, 20)
  TIEMPO_CORTO(0.5)
  local v = VC.Ventana()
  if not (v and v:IsShown()) then NOTE("galeria143", "no abrió «Un plan para conseguir…»") return end
  snapEn("143-conseguir", { v }, 36)
  -- «100 de oro»: con el cobre a buen precio, juntar y vender sí conviene.
  B.Venta = function() return 6, 25000, "basura" end
  if Rc and Rc.R then Rc.R.Habilidad = function(t) return ({ mineria = 80 })[t] end end
  local Co = AlfaComercio
  if Co then Co.PrecioSubasta = function(id) if id == COBRE then return 5000 end if id == ESTANO then return 4500 end end end
  VC.Abrir("100 de oro")
  TIEMPO_CORTO(0.5)
  snapEn("143-oro", { v }, 36)
  v:Cerrar()
end)

---------------------------------------------------------------------------
-- 4. El banco de Alfa con «Banco del juego»
---------------------------------------------------------------------------
PASO("banco", function()
  local MB = NS_OF("Alfa_Bolsas")
  local V, D = MB.Ventana, MB.Datos
  local r = D and D.Actual and D.Actual()
  if not r then NOTE("galeria143", "sin datos de bolsas") return end
  -- Una foto del banco de hoy, con cosas de oficio y de misión.
  local cosas = { { 2770, 20 }, { 2771, 12 }, { 2840, 18 }, { 2841, 10 }, { 2589, 20 }, { 2592, 14 }, { 4306, 9 }, { 2318, 16 },
    { 2447, 8 }, { 765, 11 }, { 785, 6 }, { 2453, 4 }, { 858, 5 }, { 929, 3 }, { 1179, 20 }, { 4605, 12 },
    { 6948, 1 }, { 5571, 1 }, { 2901, 1 }, { 7005, 1 }, { 6256, 1 }, { 2835, 20 }, { 2836, 15 }, { 818, 2 } }
  local b = { n = 28 }
  for i, c in ipairs(cosas) do b[i] = { i = c[1], c = c[2], q = 1 } end
  r.banco = { [(D.BANCO and D.BANCO[1]) or 6] = b }
  r.bancoVisto = time()
  V.MostrarBanco(nil)
  TIEMPO_CORTO(0.5)
  local f = V.Ventana("banco")
  if not (f and f:IsShown()) then NOTE("galeria143", "no abrió el banco") return end
  if not (f.BancoJuego and f.BancoJuego:IsShown()) then NOTE("galeria143", "no se ve «Banco del juego»") end
  snapEn("143-banco", { f }, 36)
  V.CerrarBanco()
end)

N.Dinero = dineroConIconos
PRUEBA_FIN("galería 1.4.3")
