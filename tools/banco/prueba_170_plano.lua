-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0 (mazmorras, M2 y M4): el plano de Alfa se lee a cualquier zoom
-- y enseña los enemigos.
--
--   M2  el zoom llega a ×8, un doble clic acerca donde está el ratón, «Ver todo» regresa,
--       y los nombres de los jefes nunca se enciman (ni con otro nombre ni con otra calavera),
--       en TODOS los planos (las 26 mazmorras con plano) y a cada zoom.
--   M4  los grupos de enemigos (Alfa_Datos_Botin, Grupos.lua) como puntos rojos, con su
--       interruptor; un clic dice lo que sueltan juntos.
PRUEBA_AREA("1.7.0 plano")
local adentro, instancia, nombreInst = false, 36, "Las Minas de la Muerte"
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return nombreInst, "party", 1, "Normal", 5, 0, false, instancia, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md, Pj = Mz.D, Mz.MapaDentro, Mz.PinJefe
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end
if AD and AD.CargarBotin then AD.CargarBotin() end

-- Lo que da Forever: ningún mapa de instancia ni diario, ni tu posición dentro.
local CM = C_Map
local real = {}
for _, k in ipairs({ "GetBestMapForUnit", "GetPlayerMapPosition" }) do real[k] = CM[k] end
CM.GetBestMapForUnit = function(u) if adentro then return nil end return real.GetBestMapForUnit(u) end
CM.GetPlayerMapPosition = function(m, u) if adentro then return nil end return real.GetPlayerMapPosition(m, u) end
CM.GetMapGroupID = function() return nil end
CM.GetMapGroupMembersInfo = function() return nil end
C_EncounterJournal = C_EncounterJournal or {}
C_EncounterJournal.GetEncountersOnMap = function() return {} end
EJ_GetEncounterInfo = function() return nil end
GetSubZoneText = function() return "" end

SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  if not root then return end
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["170-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

-- Nombres de un largo como los de verdad (el juego los da; aquí se inventan por orden).
local LARGOS = { "Rhahk'Zor", "Maestro de minas Gilnid", "Sneed", "Señor Serpentis", "Capitán Verdepiel",
  "Edwin VanCleef", "Archivista Galford", "Gran Cruzado Dathrohan", "Mutanus el Devorador",
  "Señora Anacondra", "Verdan el Eterno", "Comandante Pielesana", "Baron Rivendare", "Faerlina" }
-- (en las Minas, los suyos: es la foto que se enseña)
local MINAS = { [639] = "Edwin VanCleef", [642] = "Triturador de Sneed", [643] = "Sneed", [644] = "Rhahk'Zor", [645] = "Cocinitas",
  [646] = "Señor Smite", [647] = "Capitán Verdepiel", [1763] = "Gilnid" }
local jefesDe = D.Jefes
D.Jefes = function(key, ...)
  local l = jefesDe(key, ...)
  for i, j in ipairs(l or {}) do if type(j) == "table" then j.nombre = MINAS[j.npc] or LARGOS[(i - 1) % #LARGOS + 1] .. (i > #LARGOS and " II" or "") end end
  return l
end
N.Set(D.ID, "historia", false)

-- Entrar a una mazmorra por su clave (las alas comparten mapa de instancia: aquí se elige el ala).
local claveAhora = nil
local actualDe = D.MazmorraActual
D.MazmorraActual = function(...) if adentro and claveAhora then return claveAhora end return actualDe(...) end
local function entrar(mapa, key, nombre)
  instancia, nombreInst, adentro, claveAhora = mapa, nombre or key, true, key
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(2)
end

-- Los planos: 26 mapas de instancia con plano propio de Alfa (y la clave de cada uno).
local PLANOS = {}
for _, id in ipairs(AD and AD.Ids and AD.Ids("planos") or {}) do
  local p = AD.PlanoMazmorra(id)
  if p and p.key then PLANOS[#PLANOS + 1] = { mapa = id, key = p.key } end
end
table.sort(PLANOS, function(a, b) return a.mapa < b.mapa end)

local function rect(f)
  local l, b, w, h = f:GetRect()
  if not l then return nil end
  return { l, b, l + w, b + h }
end
local function choca(a, b, holgura)
  holgura = holgura or 0.5
  return a[1] < b[3] - holgura and a[3] > b[1] + holgura and a[2] < b[4] - holgura and a[4] > b[2] + holgura
end
-- Los nombres a la vista que se enciman (con otro nombre o con la calavera de otro jefe).
local function encimados(pl)
  local malos = {}
  local nombres, iconos = {}, {}
  for _, m in ipairs(pl.jefes or {}) do
    if m:IsShown() then
      local r = rect(m)
      if r then iconos[#iconos + 1] = { m = m, r = r } end
      if m.Nombre:IsShown() and (m.Nombre:GetText() or "") ~= "" then
        local rn = rect(m.Nombre)
        if rn then nombres[#nombres + 1] = { m = m, r = rn } end
      end
    end
  end
  for i, a in ipairs(nombres) do
    for j = i + 1, #nombres do
      if choca(a.r, nombres[j].r, 1) then malos[#malos + 1] = a.m.Nombre:GetText() .. " / " .. nombres[j].m.Nombre:GetText() end
    end
    for _, b in ipairs(iconos) do
      if b.m ~= a.m and choca(a.r, b.r, 1) then malos[#malos + 1] = a.m.Nombre:GetText() .. " sobre la calavera de " .. (b.m.Nombre:GetText() or "?") end
    end
  end
  return malos, #nombres
end

---------------------------------------------------------------------------
PASO("M2: el zoom llega a ×8, el doble clic acerca donde está el ratón y «Ver todo» regresa", function()
  entrar(36, "deadmines", "Las Minas de la Muerte")
  Md.Abrir()
  local pl = Md.Plano()
  local ui = Md.UI()
  REVISA(pl and pl.arte and pl.propio, "no abrió el plano de Alfa")
  if not (pl and pl.arte) then return end
  REVISA(Md.ZOOM_MAX == 8, "el zoom máximo no es ×8: " .. tostring(Md.ZOOM_MAX))
  pl:Zoom(99)
  REVISA(math.abs(pl.zoom - 8) < 0.01, "con la rueda no llega a ×8: " .. tostring(pl.zoom))
  REVISA(ui.todo and ui.todo:IsShown(), "no hay «Ver todo»")
  if ui.todo then
    FIRE(ui.todo, "OnClick", "LeftButton")
    REVISA(pl.zoom == 1 and pl.ox == 0 and pl.oy == 0, "«Ver todo» no enseña el plano entero")
  end
  -- El doble clic: el punto bajo el ratón se queda bajo el ratón.
  local l, b, w, h = pl:GetRect()
  local s = pl:GetEffectiveScale()
  local cur = GetCursorPosition
  GetCursorPosition = function() return (l + w * 0.75) * s, (b + h * 0.25) * s end
  for _ = 1, 2 do
    FIRE(pl, "OnMouseDown", "LeftButton")
    FIRE(pl, "OnMouseUp", "LeftButton")
  end
  GetCursorPosition = cur
  REVISA(math.abs(pl.zoom - 2) < 0.01, "el doble clic no acercó a ×2: " .. tostring(pl.zoom))
  -- El cuarto inferior derecho, al doble: el desplazamiento compensa (ox = cx - cx*2 = -cx).
  REVISA(pl.ox < 0 and pl.oy > 0, "el doble clic no acercó donde está el ratón: " .. tostring(pl.ox) .. ", " .. tostring(pl.oy))
  -- Un clic solo no acerca.
  pl:VerTodo()
  FIRE(pl, "OnMouseDown", "LeftButton")
  FIRE(pl, "OnMouseUp", "LeftButton")
  TIEMPO(1)
  FIRE(pl, "OnMouseDown", "LeftButton")
  FIRE(pl, "OnMouseUp", "LeftButton")
  REVISA(pl.zoom == 1, "dos clics separados acercaron como un doble clic")
end)

PASO("M2: los 26 planos, a ×1, ×2, ×4 y ×8: ningún nombre encimado", function()
  REVISA(#PLANOS >= 26, "faltan planos: " .. #PLANOS)
  local vistos, nombres, escondidos, malos = 0, 0, 0, {}
  local porZoom = { [1] = { 0, 0 }, [2] = { 0, 0 }, [4] = { 0, 0 }, [8] = { 0, 0 } }
  for _, p in ipairs(PLANOS) do
    entrar(p.mapa, p.key)
    Md.Abrir()
    local s = Md.Leer()
    REVISA(s.propio ~= nil, "sin plano de Alfa: " .. p.key)
    for _, v in ipairs(s.propio and s.propio.vistas or {}) do
      Md.Abrir(v.mapa)
      local pl = Md.Plano()
      for _, z in ipairs({ 1, 2, 4, 8 }) do
        pl:VerTodo()
        -- Cada zoom mirando a un jefe distinto (el nombre en cualquier parte del recuadro).
        if z > 1 then pl:Zoom(z, pl:GetWidth() * 0.2, -pl:GetHeight() * 0.1) end
        vistos = vistos + 1
        local m, n = encimados(pl)
        nombres = nombres + n
        escondidos = escondidos + (pl.nombresEscondidos or 0)
        porZoom[z][1], porZoom[z][2] = porZoom[z][1] + n, porZoom[z][2] + (pl.nombresEscondidos or 0)
        for _, x in ipairs(m) do malos[#malos + 1] = p.key .. " ×" .. z .. ": " .. x end
      end
    end
  end
  print(string.format("KPI M2: %d planos, %d vistas a 4 zooms, %d nombres a la vista, %d escondidos por falta de lugar, %d encimados",
    #PLANOS, vistos, nombres, escondidos, #malos))
  for _, z in ipairs({ 1, 2, 4, 8 }) do print(string.format("  ×%d: %d a la vista, %d escondidos", z, porZoom[z][1], porZoom[z][2])) end
  for i = 1, math.min(8, #malos) do print("  encimado: " .. malos[i]) end
  REVISA(#malos == 0, "nombres encimados: " .. #malos)
  -- Casi todo se ve: esconder es la excepción (lo que se esconde se lee en su globo), y al acercar aparece.
  REVISA(escondidos <= (nombres + escondidos) * 0.2, "se esconden demasiados nombres: " .. escondidos .. " de " .. (nombres + escondidos))
  REVISA(porZoom[8][2] <= (porZoom[8][1] + porZoom[8][2]) * 0.05, "a ×8 todavía se esconden nombres: " .. porZoom[8][2])
end)

PASO("M4: los enemigos en los 26 planos, por su nivel, y su interruptor", function()
  REVISA(AD and type(AD.GruposMazmorra) == "function", "no hay grupos de enemigos (AlfaDatos.GruposMazmorra)")
  if not (AD and AD.GruposMazmorra) then return end
  local con, puntos = 0, 0
  for _, p in ipairs(PLANOS) do
    entrar(p.mapa, p.key)
    Md.Abrir()
    local s = Md.Leer()
    local suyos = 0
    for _, v in ipairs(s.propio and s.propio.vistas or {}) do
      Md.Abrir(v.mapa)
      local pl = Md.Plano()
      for _, m in ipairs(pl.enemigos or {}) do if m:IsShown() then suyos = suyos + 1 end end
    end
    if suyos > 0 then con = con + 1 end
    puntos = puntos + suyos
  end
  print(string.format("KPI M4: %d de %d planos con enemigos, %d grupos dibujados (antes 0)", con, #PLANOS, puntos))
  REVISA(con == #PLANOS, "hay planos sin ningún enemigo: " .. (#PLANOS - con))
  -- El interruptor los quita y los vuelve a poner.
  entrar(36, "deadmines", "Las Minas de la Muerte")
  Md.Abrir()
  local pl, ui = Md.Plano(), Md.UI()
  local function aLaVista() local n = 0 for _, m in ipairs(pl.enemigos or {}) do if m:IsShown() then n = n + 1 end end return n end
  local antes = aLaVista()
  REVISA(antes > 0, "las Minas sin enemigos")
  REVISA(ui.enemigos and ui.enemigos:IsShown(), "no hay interruptor de enemigos")
  if ui.enemigos then
    FIRE(ui.enemigos, "OnClick", "LeftButton")
    REVISA(aLaVista() == 0 and N.Get(D.ID, "planoEnemigos") == false, "el interruptor no los quita: " .. aLaVista())
    FIRE(ui.enemigos, "OnClick", "LeftButton")
    REVISA(aLaVista() == antes and N.Get(D.ID, "planoEnemigos") == true, "el interruptor no los regresa")
  end
  SNAP("plano-enemigos", Md.Ventana())
end)

PASO("M4: un clic en un grupo: quiénes van y lo que sueltan juntos", function()
  local pl = Md.Plano()
  local mejor
  for _, m in ipairs(pl.enemigos or {}) do
    if m:IsShown() and (not mejor or (m.grupo.total or 0) > (mejor.grupo.total or 0)) then mejor = m end
  end
  REVISA(mejor ~= nil, "no hay ningún grupo")
  if not mejor then return end
  local titulo, texto = Md.InfoGrupo(mejor.grupo)
  REVISA(titulo and titulo:find("enemigos", 1, true), "el globo no dice cuántos enemigos: " .. tostring(titulo))
  REVISA(texto and texto:find("Clic: lo que sueltan", 1, true), "el globo no dice que con un clic se ve su botín")
  FIRE(mejor, "OnMouseDown", "LeftButton")
  FIRE(mejor, "OnMouseUp", "LeftButton")
  REVISA(Pj.Visible(), "el clic en un grupo no abrió lo que suelta")
  local p = Pj.Panel()
  REVISA(p and p.Lista:IsShown() and p.vistos > 0, "el grupo no enseña su botín: " .. tostring(p and p.Nota:GetText()))
  REVISA(p and p.Nombre:GetText():find("enemigo", 1, true), "la ventanita no dice que es un grupo: " .. tostring(p and p.Nombre:GetText()))
  SNAP("grupo-botin", p)
  Pj.Cerrar()
end)

PASO("el ratón sigue siendo del jugador", function()
  adentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
