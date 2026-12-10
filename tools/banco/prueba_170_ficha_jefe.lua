-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0 (mazmorras, M3 y C8): la ficha completa del jefe en el plano.
--
--   Antes: 8 objetos y «y N más», sin desplazar, sin cuántos, sin valor ni oro. Ahora todo su botín en una
--   lista que se desplaza, con cuántos deja, el oro por muerte, lo que vale en tu reino
--   (AlfaComercio.Valor), «ya lo tienes», «te sirve» (N.Equipo) y los filtros Todo / Para mí / De misión.
PRUEBA_AREA("1.7.0 ficha del jefe")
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


N.Set(D.ID, "historia", false)
local function pinDe(npc)
  local pl = Md.Plano()
  for _, v in ipairs(Md.Leer().propio.vistas) do
    Md.Abrir(v.mapa)
    for _, m in ipairs(pl.jefes) do
      if m:IsShown() and m.pin.jefe and m.pin.jefe.npc == npc and not m.pin.tenue then return m, pl end
    end
  end
  return nil, pl
end
local function filas()
  local out = {}
  for _, f in ipairs(Pj.Panel() and Pj.Panel().filas or {}) do if f:IsShown() then out[#out + 1] = f end end
  return out
end
local function elegir(valor)
  local seg = Pj.Panel().Filtro
  for i, o in ipairs(seg.opciones) do if o.valor == valor then FIRE(seg.botones[i], "OnClick", "LeftButton") return end end
end

---------------------------------------------------------------------------
PASO("todo el botín de cada jefe, no solo 8", function()
  local jefes, antes, ahora, mayor, cual = 0, 0, 0, 0, nil
  for _, d in ipairs(D.Lista()) do
    for _, j in ipairs(D.Jefes(d.key) or {}) do
      if not j.rol and j.npc then
        local b = Pj.Botin({ jefe = j, npc = j.npc, nombre = j.nombre, dungeon = j.encuentro })
        if b and #b > 0 then
          jefes = jefes + 1
          antes = antes + math.min(8, #(AD.Botin(j.npc) or {}))
          ahora = ahora + #b
          if #b > mayor then mayor, cual = #b, j.npc end
        end
      end
    end
  end
  print(string.format("KPI M3: %d jefes con botín; objetos que se podían ver: %d, ahora %d (el que más: PNJ %s con %d)", jefes, antes, ahora, tostring(cual), mayor))
  REVISA(ahora > antes * 1.2, "no se ve más botín que antes: " .. antes .. " -> " .. ahora)
end)

PASO("en las Minas, la ficha de VanCleef: todo, se desplaza, con oro", function()
  -- Lo que el juego diría de cada objeto.
  local CI = C_Item
  CI.GetItemInfo = CI.GetItemInfo or function() end
  local GI = CI.GetItemInfo
  CI.GetItemInfo = function(id) local n = tonumber(tostring(id):match("%d+")) return "Objeto " .. tostring(n), nil, 2 end
  instancia, nombreInst, adentro = 36, "Las Minas de la Muerte", true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(3)
  Md.Abrir()
  local m, pl = pinDe(639)
  REVISA(m ~= nil, "VanCleef no sale en el plano")
  if not m then return end
  REVISA(Pj.Abrir(pl, m.pin), "no abrió la ficha")
  local p = Pj.Panel()
  local total = #(Pj.Botin(m.pin) or {})
  REVISA(p.vistos == total and total > 0, "no lista todo el botín: " .. tostring(p.vistos) .. " de " .. total)
  REVISA(p.Sub:IsShown() and p.Sub:GetText():find("por muerte", 1, true), "no dice el oro por muerte: " .. tostring(p.Sub:GetText()))
  -- Lo que no cabe se ve con la rueda.
  local sobra = p.Lista.alfaAltoContenido - p.Lista:GetHeight()
  REVISA(sobra > 0, "la lista entera cabe sin desplazar (o no se desplaza): " .. sobra)
  if sobra > 0 then
    local ultima = filas()[#filas()]
    REVISA(ultima:GetBottom() < p.Lista:GetBottom(), "la última fila ya se veía")
    for _ = 1, 20 do FIRE(p.Lista, "OnMouseWheel", -1) end
    REVISA(ultima:GetBottom() >= p.Lista:GetBottom() - 1, "con la rueda no se llega a la última fila")
  end
  REVISA(p:GetBottom() >= pl:GetBottom() - 0.5, "la ficha se sale del plano")
  -- Cada fila dentro del ancho; nada cortado.
  for _, f in ipairs(filas()) do REVISA(not (f.Nombre.IsTruncated and f.Nombre:IsTruncated()), "un nombre de objeto se corta") end
  CI.GetItemInfo = GI
end)

PASO("cuántos, lo que vale, «ya lo tienes» y «te sirve»", function()
  local p = Pj.Panel()
  local pin = p.pin
  local lista = Pj.Botin(pin) or {}
  local mejora, tengo = lista[1] and lista[1].id, lista[2] and lista[2].id
  local varios
  for _, o in ipairs(lista) do if (tonumber(o.max) or 1) > 1 then varios = o break end end
  local D0, T0, C0 = D.Mejora, D.Tengo, rawget(_G, "AlfaComercio")
  D.Mejora = function(id) if id == mejora then return true, 5 end return false end
  D.Tengo = function(id) return id == tengo end
  rawset(_G, "AlfaComercio", setmetatable({ Valor = function(id) return { neto = 12345 } end }, { __index = C0 }))
  Pj.Abrir(Md.Plano(), pin)
  local function sub(id) for _, f in ipairs(filas()) do if f.dato.id == id then return f.Sub:GetText() or "" end end return "" end
  REVISA(mejora and sub(mejora):find("te sirve (+5 %)", 1, true), "no dice que te sirve: " .. sub(mejora))
  REVISA(tengo and sub(tengo):find("ya lo tienes", 1, true), "no dice que ya lo tienes: " .. sub(tengo))
  REVISA(mejora and sub(mejora):find("vale ", 1, true), "no dice lo que vale en tu reino")
  if varios then REVISA(sub(varios.id):find("×", 1, true), "no dice cuántos deja: " .. sub(varios.id)) end
  -- Los filtros.
  elegir("mi")
  REVISA(#filas() == 1 and filas()[1].dato.id == mejora, "«Para mí» no deja solo lo que te sirve: " .. #filas())
  elegir("mision")
  local n = 0
  for _, o in ipairs(lista) do if o.mision then n = n + 1 end end
  REVISA(#filas() == n, "«De misión» no deja solo lo de misión: " .. #filas() .. " de " .. n)
  elegir("todo")
  REVISA(#filas() == #lista, "«Todo» no regresa todo el botín")
  D.Mejora, D.Tengo = D0, T0
  rawset(_G, "AlfaComercio", C0)
  SNAPSHOTS = SNAPSHOTS or {}
  local function SNAP(nombre, root)
    local entries, l, b, w, h = DUMP(root)
    SNAPSHOTS["170-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
  end
  Pj.Abrir(Md.Plano(), pin)
  SNAP("ficha-vancleef", p)
  SNAP("mapa-con-ficha", Md.Ventana())
end)

PASO("en combate no abre ni carga nada", function()
  local pin = Pj.Panel().pin
  Pj.Cerrar()
  local ic = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(Pj.Abrir(Md.Plano(), pin) == false and not Pj.Visible(), "en combate abrió la ficha")
  InCombatLockdown = ic
end)

PASO("el ratón sigue siendo del jugador", function()
  adentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
