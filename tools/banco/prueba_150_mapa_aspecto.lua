-- Prueba de la 1.5.0 (pedido de Toxic: «mejora el mapa, se ve bastante mal»): el aspecto
-- del mapa de Alfa de cerca, con «Más detalle al acercar el mapa».
--   1. Las piezas de exploración de una zona con máscara se recortan con su territorio
--      (antes eran rectángulos encimados sobre las vecinas).
--   2. De cerca no se ve el arte del mundo ni del continente estirado y borroso (las letras
--      gigantes «REINOS DEL ESTE»): donde ninguna zona dibuja, el agua de Alfa.
--   3. Al acercar sobre zonas que todavía no llegan, se sigue viendo el continente (nunca
--      un hueco oscuro): la tapa sube cuando ya llegó lo de la vista.
--   4. Las zonas vecinas de la vista se arman antes (al mover el mapa ya traen su arte).
--   5. «Ir a» una zona llega a su detalle aunque el juego no diga la zona del punto.
--   6. Los pines menores no se enciman (de lejos era una pila de puntos y números).
-- Los Reinos del Este del banco van con los rectángulos de verdad (tools/mapas.json, lo que
-- midió /alfa mapas): las zonas se tocan como en el juego y se ve si queda una costura o
-- una orilla en escalones con las máscaras de tools/territorios.py.
-- Con BANCO_FOTOS_MAPA=sufijo deja tools/banco/shot-150-mapa-<vista>-<sufijo>.png.
PRUEBA_AREA("1.5.0 mapa: aspecto")

-- Los Reinos del Este con sus zonas donde están en el juego (0..1 del continente; de
-- tools/mapas.json). El continente del banco ocupa su rectángulo de siempre.
local REINOS = {
  [1416] = { 0.4323, 0.5118, 0.2543, 0.3338 }, [1417] = { 0.4792, 0.5814, 0.3239, 0.4261 }, [1418] = { 0.5136, 0.5843, 0.5692, 0.6398 },
  [1419] = { 0.4898, 0.5850, 0.7685, 0.8636 }, [1420] = { 0.3684, 0.4967, 0.1546, 0.2830 }, [1421] = { 0.3565, 0.4759, 0.2472, 0.3665 },
  [1422] = { 0.4427, 0.5649, 0.1747, 0.2969 }, [1423] = { 0.5186, 0.6409, 0.1609, 0.2830 }, [1424] = { 0.4242, 0.5152, 0.3011, 0.3920 },
  [1425] = { 0.4993, 0.6087, 0.2557, 0.3651 }, [1426] = { 0.4034, 0.5433, 0.4834, 0.6233 }, [1427] = { 0.4637, 0.5271, 0.5781, 0.6415 },
  [1428] = { 0.4621, 0.5453, 0.6178, 0.7010 }, [1429] = { 0.4109, 0.5095, 0.6565, 0.7551 }, [1430] = { 0.4782, 0.5492, 0.7386, 0.8097 },
  [1431] = { 0.4309, 0.5076, 0.7322, 0.8089 }, [1432] = { 0.5112, 0.5895, 0.5094, 0.5878 }, [1433] = { 0.5023, 0.5640, 0.6836, 0.7453 },
  [1434] = { 0.3915, 0.5727, 0.7941, 0.9754 }, [1435] = { 0.5177, 0.5829, 0.7282, 0.7933 }, [1436] = { 0.3688, 0.4683, 0.7187, 0.8182 },
  [1437] = { 0.4656, 0.5831, 0.4097, 0.5272 }, [1453] = { 0.4056, 0.4550, 0.6589, 0.7083 }, [1455] = { 0.4748, 0.4973, 0.5129, 0.5354 },
  [1458] = { 0.4297, 0.4570, 0.2382, 0.2654 },
}
do
  local c = BANCO_MAPA[1415].r
  for id, r in pairs(REINOS) do
    local m = BANCO_MAPA[id]
    if m then
      local w, h = c[2] - c[1], c[4] - c[3]
      m.r = { c[1] + r[1] * w, c[1] + r[2] * w, c[3] + r[3] * h, c[3] + r[4] * h }
    end
  end
end

-- Las capitales son ciudades (como dice el juego con C_Map.IsCityMap).
C_Map.IsCityMap = function(id) return id == 1453 or id == 1454 or id == 1455 or id == 1456 or id == 1457 or id == 1458 end

PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Lz = Mu.Lienzo
local Mc = Mu.Marcas
local foto = os.getenv("BANCO_FOTOS_MAPA")
if foto then BANCO_ESCALA = true end -- las capturas, con la escala de verdad del lienzo
SNAPSHOTS = SNAPSHOTS or {}

local function snap(nombre, raiz)
  if not foto or not raiz then return end
  local entries, l, b, w, h = DUMP(raiz)
  SNAPSHOTS["150-mapa-" .. nombre .. "-" .. foto] = { entries = entries, l = l, b = b, w = w, h = h }
end

-- Coloca la vista (como lo deja la rueda del ratón) y deja correr la carga.
local function colocar(cu, cv, veces, z, cuadros)
  local a = Lz.Ahora()
  local k = (K0 or a.k) * veces
  for _ = 1, cuadros or 6 do
    Lz.Colocar(cu, cv, k, a.vw, a.vh, z)
    TIEMPO_CORTO(0.3)
  end
  if Mc.Colocar then Mc.Colocar(cu, cv, k, a.vw, a.vh, z) end
  return k
end

local function acercar(zona, veces, z, dx, dy)
  local l, t, w, h = Lz.RectZona(zona)
  if not (l and Lz.Ahora().vw) then return false end
  local cu, cv = l + w * (0.5 + (dx or 0)), t + h * (0.5 + (dy or 0))
  return true, cu, cv, colocar(cu, cv, veces, z)
end

-- El arte del mundo o de los continentes a la vista (mapa -> piezas).
local function arteGrande()
  local vistos, n = {}, 0
  for _, f in ipairs(ALL_FRAMES()) do
    if f._kind == "Texture" and f:IsVisible() then
      local id = tonumber(f:GetTexture())
      local mapa = id and id >= 100000 and id < 200000 and math.floor((id - 100000) / 16)
      if mapa == 947 or mapa == 1414 or mapa == 1415 then
        local p = f:GetParent()
        local a = (f:GetAlpha() or 1) * (p and p.GetEffectiveAlpha and p:GetEffectiveAlpha() or 1)
        if a > 0.05 then
          if not vistos[mapa] then n = n + 1 end
          vistos[mapa] = (vistos[mapa] or 0) + 1
        end
      end
    end
  end
  return vistos, n
end

-- Exploración simulada: cada zona con cuatro piezas que se salen un poco de su tierra
-- (como las del juego, que traen un trozo de las vecinas).
local function piezasDe(z)
  local l = {}
  for i, o in ipairs({ { 0, 0 }, { 420, 0 }, { 0, 300 }, { 420, 300 } }) do
    local ids = {}
    for f = 1, 6 do ids[f] = 100000 + z * 16 + ((i + f) % 12) + 1 end
    l[i] = { textureWidth = 600, textureHeight = 400, offsetX = o[1], offsetY = o[2], fileDataIDs = ids }
  end
  return l
end
C_MapExplorationInfo = { GetExploredMapTextures = function(z) return piezasDe(z) end }
N.PonerAjuste("mundo.detalle", true)
-- (1.5.0: esta prueba es del estilo clásico, el arte de las zonas con sus máscaras; el terreno,
-- el de fábrica desde que volvió, tiene la suya: prueba_150_terreno.lua)
N.PonerAjuste("mundo.estiloMapa", "clasico")
N.PonerAjuste("maps.reveal", "on")
N.Datos("mundo").atajosVistos = true -- (la tarjeta «Así se usa» no tapa las capturas)
Mu.Ventana.Abrir()
TIEMPO(3)
local W = rawget(_G, "AlfaMundoMapa")
Mu.Ventana.IrAZona(1429)
TIEMPO(3)
for _, z in ipairs(Lz.Zonas()) do Mu.Exploracion.Aprender(z.id) end
Lz.Rehacer()
-- La escala de base: Elwynn llena una cuarta parte del ancho de la vista (igual con
-- cualquier versión: las capturas de antes y de después salen al mismo zoom).
do
  local _, _, w = Lz.RectZona(1429)
  local Wl = Lz.Tamano()
  K0 = (w and w > 0) and Lz.Ahora().vw / (w * Wl * 4) or Lz.Ahora().k
end

PASO("las piezas de exploración se recortan con su territorio", function()
  REVISA(W and W:IsShown(), "no se abrió el mapa de Alfa")
  REVISA(acercar(1429, 2, 5), "no sé dónde está Elwynn en el mapa de Alfa")
  local piezas, sin = 0, 0
  for _, z in ipairs(Lz.Zonas()) do
    if z.visible and (z.mkMarco ~= nil or z.base) then
      for i = 1, z.usadas or 0 do
        local t = z.tex[i]
        if t and t:IsShown() then
          piezas = piezas + 1
          if (t.GetNumMaskTextures and t:GetNumMaskTextures() or 0) == 0 then sin = sin + 1 end
        end
      end
    end
  end
  REVISA(piezas > 0, "ninguna zona con máscara puso piezas de exploración (el banco no las dio)")
  REVISA(sin == 0, sin .. " de " .. piezas .. " piezas de exploración salen como rectángulos sin recortar (sin la máscara de su territorio)")
end)

PASO("de cerca no se ve el mundo ni el continente estirados", function()
  TIEMPO_CORTO(1.5) -- lo de la vista aparece y el arte de las zonas tapa al continente
  local vistos, n = arteGrande()
  local que = {}
  for m, c in pairs(vistos) do que[#que + 1] = m .. " (" .. c .. " piezas)" end
  REVISA(n == 0, "con el detalle de las zonas sigue a la vista el arte estirado de: " .. table.concat(que, ", "))
  snap("cerca", W)
  -- La costa de Páramos de Poniente: el mar con el agua de Alfa.
  acercar(1436, 2, 5, -0.35, 0)
  TIEMPO_CORTO(1.5)
  snap("costa", W)
end)

PASO("al acercar sobre zonas que no han llegado se ve el continente, no un hueco", function()
  -- Lejos, en el continente entero, y de golpe de cerca sobre Tirisfal (nada armado ahí).
  local l, t, w, h = Lz.RectZona(1420)
  REVISA(l, "no sé dónde está Tirisfal")
  if not l then return end
  colocar(l + w / 2, t + h / 2, 0.6, 1.4, 4)
  local a = Lz.Ahora()
  Lz.Colocar(l + w / 2, t + h / 2, K0 * 2, a.vw, a.vh, 5)
  local _, n = arteGrande()
  -- (o el agua de Alfa, si el continente ya se vería estirado de más: tercera ronda)
  local agua = Lz.Agua and Lz.Agua() or 0
  REVISA(n > 0 or agua > 0.99, "en el primer cuadro, sin el arte de las zonas todavía, no se ve ni el continente ni el agua de Alfa: un hueco oscuro")
  if Lz.Tapa then
    local vista, meta = Lz.Tapa()
    REVISA(vista < meta, "la tapa ya subió sin que llegara lo de la vista")
  end
  snap("llegando", W)
  colocar(l + w / 2, t + h / 2, 2, 5, 8)
  local _, n2 = arteGrande()
  REVISA(n2 == 0, "ya cargadas las zonas, el continente estirado sigue a la vista")
end)

PASO("las vecinas de la vista se arman antes", function()
  local _, cu, cv, k = acercar(1429, 2, 5)
  local a = Lz.Ahora()
  for _ = 1, 20 do
    if not Lz.Pendiente() then break end
    Lz.Colocar(cu, cv, k, a.vw, a.vh, 5)
    TIEMPO_CORTO(0.1)
  end
  local Wl, Hl = Lz.Tamano()
  -- una vista más a cada lado
  local mx, my = a.vw / (2 * k) * 3, a.vh / (2 * k) * 3
  local x0, x1, y0, y1 = cu * Wl - mx, cu * Wl + mx, cv * Hl - my, cv * Hl + my
  local faltan = {}
  for _, z in ipairs(Lz.Zonas()) do
    if z.l < x1 and z.l + z.w > x0 and z.t < y1 and z.t + z.h > y0 and not z.armada then faltan[#faltan + 1] = z.id end
  end
  REVISA(#faltan == 0, "zonas junto a la vista sin armar (al mover el mapa asomaría el fondo): " .. table.concat(faltan, ", "))
end)

PASO("«ir a» una zona llega a su detalle aunque el juego no diga la zona del punto", function()
  -- (en el banco fiel, y en el juego junto a una costa, C_Map.GetMapInfoAtPosition puede no
  -- contestar: el zoom se quedaba en el del continente, a 1,8, y nunca entraba el arte de la zona)
  local Geo = Mu.Geo
  local cadena = Geo.Cadena
  Geo.Cadena = function() return nil end
  local ok, e = pcall(function()
    Mu.Ventana.IrAZona(1429)
    TIEMPO(3)
  end)
  Geo.Cadena = cadena
  if not ok then error(e, 0) end
  local z = Lz.Ahora().z
  REVISA(z >= 3.6, ("«ir a» Elwynn se quedó en el zoom %.1f (el del continente): no entra el arte de la zona"):format(z))
  local t = Lz.Tapa and Lz.Tapa()
  REVISA(t == 1, "de cerca sobre Elwynn, el arte de las zonas no tapó al continente (tapa " .. tostring(t) .. ")")
end)

PASO("los pines menores no se enciman", function()
  local Pn = N.Pines
  local pines = {}
  -- 80 misiones en un puño de Elwynn, al centro (x, y en 0-100, como los del juego).
  for i = 1, 80 do
    pines[i] = { map = 1429, x = 48 + (i % 9) * 0.4, y = 48 + (i % 7) * 0.4, icon = "map:quest", priority = 1, badge = tostring(i % 4 + 1), alfaPrueba = true }
  end
  Pn.Capa("quests.available", pines)
  local _, cu, cv, k = acercar(1429, 1.3, 4)
  if Mc.Colocar and cu then Mc.Colocar(cu, cv, k, Lz.Ahora().vw, Lz.Ahora().vh, 4) end
  TIEMPO_CORTO(0.3)
  local puestos = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if f.amPin and f.amPin.alfaPrueba and f:IsShown() then
      local x, y = f:GetCenter()
      local w = f:GetWidth() or 12
      if x then puestos[#puestos + 1] = { x, y, w } end
    end
  end
  local encimados = 0
  for i = 1, #puestos do
    for j = i + 1, #puestos do
      local a, b = puestos[i], puestos[j]
      local dx, dy = a[1] - b[1], a[2] - b[2]
      if dx * dx + dy * dy < (a[3] * 0.5) ^ 2 then encimados = encimados + 1 end
    end
  end
  REVISA(#puestos > 0, "no salió ningún pin de la capa de prueba")
  REVISA(encimados == 0, encimados .. " pares de pines menores casi uno encima del otro (" .. #puestos .. " puestos de 80)")
  snap("pines", W)
  Pn.Limpiar("quests.available")
end)

if Mu.Ventana.Cerrar then Mu.Ventana.Cerrar() elseif W then W:Hide() end
N.PonerAjuste("mundo.detalle", nil)
N.PonerAjuste("maps.reveal", nil)
N.PonerAjuste("mundo.estiloMapa", nil)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
