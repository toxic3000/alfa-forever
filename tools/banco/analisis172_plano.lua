-- banco: BANCO_FIEL=1
-- Análisis de la 1.7.2 (punto 33): cuántos nombres del plano de mazmorra no caben, por idioma y acercamiento.
--
-- PLANO_NOMBRES=<archivo.lua> trae los nombres de los jefes por idioma ({ [npc] = { esMX = ..., deDE = ... } }; se
-- sacan de las bases libres a una carpeta temporal y NUNCA van al proyecto). Sin él, nombres inventados.
-- El idioma de Alfa, con AlfaIdiomaDB en BANCO_GUARDADAS (como serie150_idiomas.lua). PLANO_FOTOS="clave:piso,...":
-- deja esas capturas (shot-172-plano-<idioma>-<clave>-<piso>.png).
PRUEBA_AREA("análisis 1.7.2: nombres del plano")
local adentro, instancia, nombreInst = false, 36, "Mazmorra"
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return nombreInst, "party", 1, "Normal", 5, 0, false, instancia, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mz = NS_OF("Alfa_Mazmorras")
local D, Md = Mz.D, Mz.MapaDentro
local AD = AlfaDatos
AD.Cargar() AD.CargarBotin()
local CM = C_Map
CM.GetBestMapForUnit = function() return nil end
CM.GetPlayerMapPosition = function() return nil end
CM.GetMapGroupID = function() return nil end
GetSubZoneText = function() return "" end
local LOC = AlfaIdioma()
local ruta = os.getenv("PLANO_NOMBRES")
local NOMBRES = ruta and dofile(ruta) or {}
local jefesDe = D.Jefes
D.Jefes = function(key, ...)
  local l = jefesDe(key, ...)
  for i, j in ipairs(l or {}) do
    local n = NOMBRES[tonumber(j.npc) or 0]
    j.nombre = n and (n[LOC] or n.esES or n.enUS) or j.nombre or ("Jefe sin nombre " .. i)
  end
  return l
end
N.Set(D.ID, "historia", false)
local claveAhora
local actualDe = D.MazmorraActual
D.MazmorraActual = function(...) if adentro and claveAhora then return claveAhora end return actualDe(...) end
local fotos = {}
for k, p in (os.getenv("PLANO_FOTOS") or ""):gmatch("([%w%-]+):(%d+)") do fotos[k .. ":" .. p] = true end
SNAPSHOTS = SNAPSHOTS or {}
BANCO_LINEAS = true
local SUELTO

local function rect(f) local l, b, w, h = f:GetRect() if l then return { l, b, l + w, b + h } end end
local function choca(a, b, z) return a[1] < b[3] - z and a[3] > b[1] + z and a[2] < b[4] - z and a[4] > b[2] + z end
PASO("medir", function()
  local total, peor = {}, {}
  for _, z in ipairs({ 1, 1.25, 1.5625, 2, 4, 8 }) do total[z] = { v = 0, e = 0, et = 0, enc = 0, guias = 0, chicos = 0 } end
  local ids = AD.Ids("planos")
  table.sort(ids)
  local minAlto, vistas = 9999, 0
  for _, id in ipairs(ids) do
    local p = AD.PlanoMazmorra(id)
    if p and p.key then
      instancia, nombreInst, adentro, claveAhora = id, p.key, true, p.key
      FIRE_EVENT("PLAYER_LEAVING_WORLD") FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
      TIEMPO(2)
      Md.Abrir()
      for i, v in ipairs(Md.Leer().propio.vistas) do
        Md.Abrir(v.mapa)
        local pl = Md.Plano()
        local tam = os.getenv("PLANO_TAM") -- "360x280": un plano suelto de ese tamaño (como el panel del Escritorio)
        if tam then
          if not SUELTO then
            SUELTO = CreateFrame("Frame", nil, UIParent) SUELTO:SetPoint("CENTER") SUELTO:SetSize(tonumber(tam:match("^%d+")), tonumber(tam:match("%d+$")))
            SUELTO.pl = AlfaMazmorras.CrearPlano(SUELTO) SUELTO.pl:SetAllPoints(SUELTO)
          end
          pl = SUELTO.pl
          pl:Ver(Md.Leer(v.mapa))
        end
        vistas = vistas + 1
        minAlto = math.min(minAlto, pl:GetHeight())
        for z, t in pairs(total) do
          pl:VerTodo()
          if z > 1 then pl:Zoom(z, 0, 0) end
          local t0 = os.clock()
          for _ = 1, 5 do pl:Colocar() end
          local ms = (os.clock() - t0) * 200
          t.ms, t.msMax = (t.ms or 0) + ms / 59, math.max(t.msMax or 0, ms)
          local ns, ic = {}, {}
          local esc = 0
          for _, m in ipairs(pl.jefes) do
            if m:IsShown() then
              ic[#ic + 1] = { m, rect(m) }
              if m.Nombre:IsShown() then
                t.v = t.v + 1
                ns[#ns + 1] = { m, rect(m.Nombre) }
                if m.Nombre:IsTruncated() then t.cort = (t.cort or 0) + 1 end
                if m.alfaItem and m.alfaItem.gx then t.guias = t.guias + 1 end
              elseif m.pin.tenue then t.et = t.et + 1 esc = esc + 1 else t.e = t.e + 1 esc = esc + 1 end
            end
          end
          for a, x in ipairs(ns) do
            for b = a + 1, #ns do if choca(x[2], ns[b][2], 1) then t.enc = t.enc + 1 print('encima', p.key, i, z, x[1].Nombre:GetText(), ns[b][1].Nombre:GetText()) end end
            for _, y in ipairs(ic) do if y[1] ~= x[1] and choca(x[2], y[2], 1) then t.enc = t.enc + 1 print('sobre calavera', p.key, i, z, x[1].Nombre:GetText(), y[1].Nombre:GetText(), x[1].alfaLugar) end end
          end
          if z == 1 and esc > 0 then peor[#peor + 1] = { esc, p.key .. " piso " .. i .. " (" .. #ic .. " jefes, plano " .. math.floor(pl:GetWidth()) .. "x" .. math.floor(pl:GetHeight()) .. "): " .. esc } end
        end
        pl:VerTodo()
        if fotos[p.key .. ":" .. i] then
          local z = tonumber(os.getenv("PLANO_ZOOM") or "") if z then pl:Zoom(z, 0, 0) end
          local e, l, b, w, h = DUMP(SUELTO or Md.Ventana())
          SNAPSHOTS["172-plano-" .. LOC .. "-" .. p.key .. "-" .. i] = { entries = e, l = l, b = b, w = w, h = h }
        end
      end
    end
  end
  print("IDIOMA " .. LOC .. ": " .. vistas .. " vistas, plano más bajo " .. math.floor(minAlto))
  for _, z in ipairs({ 1, 1.25, 1.5625, 2, 4, 8 }) do
    local t = total[z]
    print(("  x%-6s %3d a la vista, %3d escondidos (+%d tenues), %d encimados, %d cortados, %d con guía; %.1f ms en promedio, %.1f el peor"):format(z, t.v, t.e, t.et, t.enc, t.cort or 0, t.guias, t.ms, t.msMax))
  end
  table.sort(peor, function(a, b) return a[1] > b[1] end)
  for i = 1, math.min(12, #peor) do print("   " .. peor[i][2]) end
end)
PRUEBA_FIN()
