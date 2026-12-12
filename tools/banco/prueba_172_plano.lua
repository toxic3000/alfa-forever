-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.2 (punto 33): los nombres del plano de mazmorra caben todos.
--
-- Antes, con el plano entero, uno de cada tres nombres no cabía junto a su calavera y se escondía (solo
-- quedaba el número): 1 050 de 3 900 sumando los 10 idiomas (medido con analisis172_plano.lua y los nombres
-- de las bases libres). Aquí, en los 26 planos, a cinco acercamientos y con tres clases de nombres (cortos como
-- en chino, largos como en alemán o francés, y en ruso, que son los más anchos):
--   * ningún nombre escondido, ni cortado, ni encima de otro nombre o de otra calavera;
--   * los que van al margen llevan su número y su guía, y las guías de un lado no se cruzan;
--   * «Entrada» se lee entera (en La Masacre se salía por abajo);
--   * la lista de jefes de abajo tampoco corta nombres («Alta interrogadora…» perdía su último renglón).
PRUEBA_AREA("1.7.2 nombres del plano")
local adentro, instancia, nombreInst = false, 36, "Mazmorra"
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return nombreInst, "party", 1, "Normal", 5, 0, false, instancia, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md, Bj = Mz.D, Mz.MapaDentro, Mz.Brujula
local AD = AlfaDatos
AD.Cargar()
AD.CargarBotin()
C_Map.GetBestMapForUnit = function() return nil end
C_Map.GetPlayerMapPosition = function() return nil end
C_Map.GetMapGroupID = function() return nil end
GetSubZoneText = function() return "" end
BANCO_LINEAS = true -- (las guías, en la captura)

-- Nombres inventados, del largo de los de verdad en cada idioma (el juego los da en el tuyo).
local CLASES = {
  { "cortos", { "石牙队长", "洛丹", "大法师维尔", "灰烬之王", "守夜人", "蛛后", "血骨", "执政官索恩", "影刃", "老矿工" } },
  { "largos", { "Gran interrogadora Valdemira", "Rocrudo", "Maestro de canes Grumbaldo", "Señor supremo Velomarchito", "Ana",
    "Hidromántica Serpelinda", "Sumo sacerdote Tezcalipán", "Imperator Dragomir Tausendfuß", "Grenzo", "Cantachimeneas Florestán" } },
  { "rusos", { "Верховная дознавательница Гера", "Роккан", "Повелитель големов Архимант", "Пиростраж Созерцающий Угли", "Зверюга",
    "Тёмная охотница Востраджин", "Мировой судья Бартоломей", "Император Драгомир Таурвен", "Клык", "Капитан Гримспайн" } },
}
local clase = CLASES[1]
local jefesDe = D.Jefes
D.Jefes = function(key, ...)
  local l = jefesDe(key, ...)
  for i, j in ipairs(l or {}) do if type(j) == "table" then j.nombre = clase[2][(i - 1) % 10 + 1] .. (i > 10 and " II" or "") end end
  return l
end
N.Set(D.ID, "historia", false)
local claveAhora
local actualDe = D.MazmorraActual
D.MazmorraActual = function(...) if adentro and claveAhora then return claveAhora end return actualDe(...) end
local function entrar(mapa, key)
  instancia, nombreInst, adentro, claveAhora = mapa, key, true, key
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(2)
end
local PLANOS = {}
for _, id in ipairs(AD.Ids("planos") or {}) do
  local p = AD.PlanoMazmorra(id)
  if p and p.key then PLANOS[#PLANOS + 1] = { mapa = id, key = p.key } end
end
table.sort(PLANOS, function(a, b) return a.mapa < b.mapa end)

SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["172-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
local function rect(f) local l, b, w, h = f:GetRect() if l then return { l, b, l + w, b + h } end end
local function choca(a, b, z) return a[1] < b[3] - z and a[3] > b[1] + z and a[2] < b[4] - z and a[4] > b[2] + z end
local function cruzan(a, b)
  local function s(ax, ay, bx, by, cx, cy) return (bx - ax) * (cy - ay) - (by - ay) * (cx - ax) end
  return s(a.px, a.py, a.gx, a.gy, b.px, b.py) * s(a.px, a.py, a.gx, a.gy, b.gx, b.gy) < -1
    and s(b.px, b.py, b.gx, b.gy, a.px, a.py) * s(b.px, b.py, b.gx, b.gy, a.gx, a.gy) < -1
end

-- Un plano a la vista -> a la vista, escondidos, guías y lo que salió mal.
local function revisar(pl, donde, malos)
  local nombres, iconos, guias, n, escondidos = {}, {}, {}, 0, 0
  for _, m in ipairs(pl.jefes) do
    if m:IsShown() then
      iconos[#iconos + 1] = { m = m, r = rect(m) }
      if m.Nombre:IsShown() and (m.Nombre:GetText() or "") ~= "" then
        n = n + 1
        nombres[#nombres + 1] = { m = m, r = rect(m.Nombre), t = m.Nombre:GetText() }
        if m.Nombre:IsTruncated() then malos[#malos + 1] = donde .. ": cortado «" .. m.Nombre:GetText() .. "»" end
        local it = m.alfaItem
        if it and it.gx then
          guias[#guias + 1] = it
          if not m.Nombre:GetText():find("^" .. m.Numero:GetText() .. " · ") then malos[#malos + 1] = donde .. ": al margen sin su número «" .. m.Nombre:GetText() .. "»" end
        end
      else
        escondidos = escondidos + 1
      end
    end
  end
  if pl.Entrada and pl.Entrada:IsShown() and pl.Entrada.Texto:IsShown() then nombres[#nombres + 1] = { m = pl.Entrada, r = rect(pl.Entrada.Texto), t = "Entrada" } end
  local caja = rect(pl)
  for i, a in ipairs(nombres) do
    for k = i + 1, #nombres do
      if choca(a.r, nombres[k].r, 1) then malos[#malos + 1] = donde .. ": «" .. a.t .. "» sobre «" .. nombres[k].t .. "»" end
    end
    for _, b in ipairs(iconos) do if b.m ~= a.m and choca(a.r, b.r, 1) then malos[#malos + 1] = donde .. ": «" .. a.t .. "» sobre una calavera" end end
    -- (con el plano entero, todo dentro del recuadro)
    if pl.zoom == 1 and (a.r[1] < caja[1] - 1 or a.r[3] > caja[3] + 1 or a.r[2] < caja[2] - 1 or a.r[4] > caja[4] + 1) then
      malos[#malos + 1] = donde .. ": «" .. a.t .. "» se sale del plano"
    end
  end
  for i, a in ipairs(guias) do
    for k = i + 1, #guias do
      local b = guias[k]
      if a.lugar == "margen" and b.lugar == "margen" and a.alinear == b.alinear and cruzan(a, b) then malos[#malos + 1] = donde .. ": dos guías se cruzan" end
    end
  end
  return n, escondidos, #guias
end
local function decir(malos) for i = 1, math.min(8, #malos) do print("  " .. malos[i]) end return #malos end

---------------------------------------------------------------------------
for _, c in ipairs(CLASES) do
  PASO("nombres " .. c[1] .. ": en los 26 planos y a cinco acercamientos se leen todos", function()
    clase = c
    if D.OlvidarJefes then D.OlvidarJefes() end
    REVISA(#PLANOS >= 26, "faltan planos: " .. #PLANOS)
    local malos, vistos, escondidos, guias, peorMs = {}, 0, 0, 0, 0
    for _, p in ipairs(PLANOS) do
      entrar(p.mapa, p.key)
      Bj.OlvidarPines()
      Md.Abrir()
      for i, v in ipairs(Md.Leer().propio.vistas) do
        Md.Abrir(v.mapa)
        local pl = Md.Plano()
        for _, z in ipairs({ 1, 1.25, 2, 4, 8 }) do
          pl:VerTodo()
          if z > 1 then pl:Zoom(z, pl:GetWidth() * 0.2, -pl:GetHeight() * 0.1) end
          local t0 = os.clock()
          pl:Colocar()
          peorMs = math.max(peorMs, (os.clock() - t0) * 1000)
          local a, b, g = revisar(pl, p.key .. " " .. i .. " ×" .. z, malos)
          vistos, escondidos, guias = vistos + a, escondidos + b, guias + g
        end
      end
    end
    print(string.format("KPI 33 (%s): %d nombres a la vista, %d escondidos, %d con guía, %d fallas; el plano más lento, %.1f ms", c[1], vistos, escondidos, guias, #malos, peorMs))
    decir(malos)
    REVISA(escondidos == 0, "nombres que no caben: " .. escondidos .. " de " .. (vistos + escondidos))
    REVISA(#malos == 0, "nombres mal puestos: " .. #malos)
  end)
end

PASO("la mazmorra con más jefes: su lista de abajo no corta nombres y el plano tiene lugar", function()
  clase = CLASES[2]
  entrar(230, "blackrock-depths")
  Bj.OlvidarPines()
  Md.Abrir()
  local pl, ui = Md.Plano(), Md.UI()
  local cortados = 0
  for _, c in ipairs(ui.jefes.celdas) do
    if c:IsShown() and c.Nombre:IsTruncated() then cortados = cortados + 1 print("  cortado abajo: " .. c.Nombre:GetText()) end
  end
  REVISA(#ui.jefes.lista >= 15, "Profundidades de Roca Negra trae pocos jefes: " .. #ui.jefes.lista)
  REVISA(cortados == 0, "la lista de abajo corta nombres: " .. cortados)
  REVISA(pl:GetHeight() >= 180, "al plano le queda muy poco alto: " .. math.floor(pl:GetHeight()))
  SNAP("plano-nombres", Md.Ventana())
  -- La ventana vuelve a su tamaño con una de pocos jefes.
  entrar(36, "deadmines")
  Bj.OlvidarPines()
  Md.Abrir()
  REVISA(math.abs(Md.Ventana():GetHeight() - 600) < 1, "la ventana no vuelve a su alto de siempre: " .. Md.Ventana():GetHeight())
  SNAP("plano-minas", Md.Ventana())
end)

PASO("en un panel mediano del Escritorio también caben", function()
  clase = CLASES[2]
  local caja = CreateFrame("Frame", nil, UIParent)
  caja:SetPoint("CENTER")
  caja:SetSize(520, 400)
  local pl = AlfaMazmorras.CrearPlano(caja)
  pl:SetAllPoints(caja)
  local malos, vistos, escondidos = {}, 0, 0
  for _, p in ipairs(PLANOS) do
    entrar(p.mapa, p.key)
    Bj.OlvidarPines()
    for i, v in ipairs(Md.Leer().propio.vistas) do
      pl:Ver(Md.Leer(v.mapa))
      pl:Colocar()
      local a, b = revisar(pl, p.key .. " " .. i, malos)
      vistos, escondidos = vistos + a, escondidos + b
    end
  end
  print(string.format("KPI 33 (panel 520×400): %d a la vista, %d escondidos, %d fallas", vistos, escondidos, #malos))
  decir(malos)
  REVISA(escondidos == 0 and #malos == 0, "en el panel no caben: " .. escondidos .. " escondidos, " .. #malos .. " mal puestos")
  caja:Hide()
end)

PASO("el ratón sigue siendo del jugador", function()
  adentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
