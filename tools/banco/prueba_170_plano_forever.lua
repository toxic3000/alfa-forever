-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0 (mazmorras, M5): las mazmorras de Forever y los jefes sin lugar.
--
--   - Los jefes que no están puestos desde el principio (Sneed, Gahz'rilla, Mutanus…) ya tienen su
--     lugar en el plano: lo dicen los guiones de las bases libres (JefesInvocados.lua).
--   - Una mazmorra de Forever sin plano lo dice claro (y cuántos jefes lleva aprendidos).
--   - Lo que Alfa aprende al pelear va con «aprox.», y una posición secreta no se lee (ni truena).
PRUEBA_AREA("1.7.0 plano de Forever")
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
-- (1.7.8, tercera vuelta: el Salón trae los lugares que Toxic marcó, LugaresForever.lua; esta
-- prueba mide una de Forever de la que Alfa aún no sabe nada: se le quitan mientras corre)
local SEMILLA_SALON = Mz.LUGARES_FOREVER and Mz.LUGARES_FOREVER[3065]
if SEMILLA_SALON then Mz.LUGARES_FOREVER[3065] = nil end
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
-- Tu posición dentro: { wx, wy, z, inst } cuando el juego la da.
local pos = nil
local UP0 = UnitPosition
UnitPosition = function(u)
  if adentro then
    if u == "player" and pos then return pos[1], pos[2], pos[3], pos[4] end
    return nil
  end
  return UP0 and UP0(u)
end

SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  if not root then return end
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["170-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end


N.Set(D.ID, "historia", false)
local function entrar(mapa, nombre)
  instancia, nombreInst, adentro = mapa, nombre, true
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(3)
end
local function textos(marco, out, prof)
  out = out or {}
  prof = prof or 0
  if not marco or prof > 12 then return out end
  for _, r in ipairs(marco.GetRegions and { marco:GetRegions() } or {}) do
    if r.GetText and r:IsVisible() then
      local x = r:GetText()
      if type(x) == "string" and x ~= "" then out[#out + 1] = x end
    end
  end
  for _, h in ipairs(marco.GetChildren and { marco:GetChildren() } or {}) do if h:IsVisible() then textos(h, out, prof + 1) end end
  return out
end
local function dice(marco, trozo)
  for _, x in ipairs(textos(marco)) do if x:find(trozo, 1, true) then return x end end
  return nil
end
local CLASICAS = { 33, 34, 36, 43, 47, 48, 70, 90, 109, 129, 189, 209, 229, 230, 249, 289, 309, 329, 349, 389, 409, 429, 469, 509, 531, 533 }

---------------------------------------------------------------------------
PASO("los jefes invocados ya tienen su lugar (y los que faltan se cuentan)", function()
  local deMapa = {}
  for _, m in ipairs(CLASICAS) do deMapa[m] = true end
  local con, total, guion = 0, 0, 0
  local sin = {}
  for _, d in ipairs(D.Lista()) do
    local mapa = D.MapaDe(d.key)
    if deMapa[mapa] then
      local pp = Md.PlanoPropio(d.key)
      for _, j in ipairs(D.Jefes(d.key) or {}) do
        if not j.rol then
          total = total + 1
          local q = pp and pp.jefes[j.id]
          if q then con = con + 1 else sin[#sin + 1] = d.key .. ":" .. tostring(j.npc) end
          if q and q.de == "invocado" then guion = guion + 1 end
        end
      end
    end
  end
  print(string.format("KPI M5: %d de %d jefes clásicos con lugar (antes 200 de 226), %d de ellos por guion", con, total, guion))
  print("  sin lugar todavía: " .. table.concat(sin, ", "))
  REVISA(con >= 220, "pocos jefes con lugar: " .. con .. " de " .. total)
  REVISA(guion >= 20, "los jefes invocados no salen de JefesInvocados.lua: " .. guion)
end)

PASO("en las Minas, Sneed sale en el plano y su globo dice que aparece ahí", function()
  entrar(36, "Las Minas de la Muerte")
  Md.Abrir()
  local pl = Md.Plano()
  local sneed
  for _, v in ipairs(Md.Leer().propio.vistas) do
    Md.Abrir(v.mapa)
    for _, m in ipairs(pl.jefes) do if m:IsShown() and m.pin.jefe and m.pin.jefe.npc == 643 and not m.pin.tenue then sneed = m end end
    if sneed then break end
  end
  REVISA(sneed ~= nil, "Sneed (643) no sale en el plano")
  if not sneed then return end
  local _, globo = Md.InfoPin(pl, sneed.pin)
  REVISA(globo and globo:find("aparece aquí", 1, true), "el globo de un jefe invocado no lo dice: " .. tostring(globo))
  Md.Ventana():Cerrar()
end)

PASO("M10: en el plano de Alfa, la entrada y la sala de un jefe (se aprende al pelear)", function()
  entrar(36, "Las Minas de la Muerte")
  local Bj = Mz.Brujula
  local s = Md.Leer()
  local _, _, de = Bj.Entrada(s.mapa)
  REVISA(de == "datos", "el plano de las Minas no trae su entrada: " .. tostring(de))
  -- Rhahk'Zor (encuentro de los datos): su sala queda en su pin.
  local pin, enMapa
  for _, pz in ipairs(s.pisos) do
    for _, q in ipairs(Bj.Pines(pz.mapa, s.key)) do
      if not pin and q.jefe and type(q.jefe.encuentro) == "number" and not q.tenue then pin, enMapa = q, pz.mapa end
    end
  end
  REVISA(pin ~= nil, "ningún jefe de las Minas trae su encuentro")
  if not pin then return end
  local ST0 = GetSubZoneText
  GetSubZoneText = function() return "La Fundición" end
  REVISA(Bj.LugarSala(enMapa, "La Fundición") == nil, "ya sabía dónde queda la sala")
  FIRE_EVENT("ENCOUNTER_START", pin.jefe.encuentro, pin.nombre, 1, 5)
  local x, y = Bj.LugarSala(enMapa, "La Fundición")
  REVISA(x and math.abs(x - pin.x) < 0.01 and math.abs(y - pin.y) < 0.01, "al pelear no aprendió la sala del jefe: " .. tostring(x))
  -- Una sala secreta no se lee.
  GetSubZoneText = function() return SECRETO("Otra sala") end
  REVISA(pcall(FIRE_EVENT, "ENCOUNTER_START", pin.jefe.encuentro, pin.nombre, 1, 5), "una sala secreta truena")
  GetSubZoneText = ST0
  FIRE_EVENT("ENCOUNTER_END", pin.jefe.encuentro, pin.nombre, 1, 5, 0)
end)

PASO("una de Forever sin plano lo dice claro y cuenta lo aprendido", function()
  entrar(3065, "El Salón de los Señores")
  REVISA(D.MazmorraActual() == "the-hall-of-thanes", "no reconoce el Salón: " .. tostring(D.MazmorraActual()))
  -- (1.7.8, segunda vuelta: sin plano propio de Alfa, el plano real del juego, sin prometer lugares)
  REVISA(Md.PlanoPropio("the-hall-of-thanes") == nil, "dice tener un plano propio que no tiene")
  REVISA(Md.HayPlano("the-hall-of-thanes"), "sin plano propio no ofrece el plano real del juego")
  local sabe, total = Md.Cobertura("the-hall-of-thanes")
  REVISA(sabe == 0 and total > 0, "la cuenta de lo aprendido no empieza en 0: " .. sabe .. "/" .. total)
  Md.Abrir()
  TIEMPO(1)
  local v = Md.Ventana()
  REVISA(Md.Leer().juego and not Md.Plano().Vacio:IsShown(), "sin plano propio no enseña el plano real del juego")
  REVISA(not dice(v, "esquema"), "sigue hablando del esquema")
  REVISA(not dice(v, "Ya aprendió el lugar"), "dice que ya aprendió sin haber peleado")
  v:Cerrar()
end)

PASO("una posición secreta no se lee ni truena", function()
  pos = { SECRETO(100), SECRETO(200), SECRETO(10), SECRETO(3065) }
  local ok, e = pcall(FIRE_EVENT, "ENCOUNTER_START", 3493, "Señor 1", 1, 5)
  TIEMPO(1)
  FIRE_EVENT("ENCOUNTER_END", 3493, "Señor 1", 1, 5, 0)
  REVISA(ok, "pelear con la posición secreta truena: " .. tostring(e))
  REVISA(Md.Cobertura("the-hall-of-thanes") == 0, "aprendió un lugar secreto")
end)

PASO("al pelear aprende el lugar, y va con «aprox.»", function()
  local jefes = D.Jefes("the-hall-of-thanes")
  REVISA(#jefes >= 3, "el Salón sin sus jefes: " .. #jefes)
  if #jefes < 3 then return end
  local J0 = D.Jefes
  D.Jefes = function(k, ...)
    local l = J0(k, ...)
    if k == "the-hall-of-thanes" then for i, j in ipairs(l or {}) do j.nombre = j.nombre or ("Señor " .. i) end end
    return l
  end
  Md.OlvidarPropios()
  pos = { 100, 200, 10, 3065 }
  Mz.Brujula.Sonda("entrada")
  local lugares = { { 160, 120, 12 }, { 240, 60, 40 }, { 280, 30, 40 } }
  for i = 1, 3 do
    pos = { lugares[i][1], lugares[i][2], lugares[i][3], 3065 }
    FIRE_EVENT("ENCOUNTER_START", jefes[i].encuentro, "Señor " .. i, 1, 5)
    FIRE_EVENT("ENCOUNTER_END", jefes[i].encuentro, "Señor " .. i, 1, 5, 1)
    TIEMPO(1)
  end
  pos = nil
  local sabe, total = Md.Cobertura("the-hall-of-thanes")
  REVISA(sabe == 3, "no aprendió los tres: " .. sabe .. " de " .. total)
  REVISA(Md.HayPlano("the-hall-of-thanes"), "con tres lugares aprendidos no arma el plano")
  Md.Abrir()
  TIEMPO(1)
  local v = Md.Ventana()
  local pl = Md.Plano()
  local aprox = 0
  for _, m in ipairs(pl.jefes) do if m:IsShown() and (m.Nombre:GetText() or ""):find("aprox", 1, true) then aprox = aprox + 1 end end
  REVISA(aprox >= 1, "los pines aprendidos no dicen «aprox.»")
  -- (1.7.8, segunda vuelta: en el plano real, los que faltan van en la tira de abajo con su nombre)
  if total > 3 then
    local tira = Md.UI().jefes
    local enTira = 0
    for i, c in ipairs(tira.celdas or {}) do if c:IsShown() and tira.lista and tira.lista[i] then enTira = enTira + 1 end end
    REVISA(enTira == total, "la tira de abajo no tiene a todos sus jefes: " .. enTira .. " de " .. total)
  end
  SNAPSHOTS = SNAPSHOTS or {}
  local entries, l, b, w, h = DUMP(v)
  SNAPSHOTS["170-plano-forever"] = { entries = entries, l = l, b = b, w = w, h = h }
  v:Cerrar()
  D.Jefes = J0
end)

PASO("el ratón sigue siendo del jugador", function()
  adentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  TIEMPO(5)
  RATON_LIMPIO("al final")
end)

if SEMILLA_SALON then Mz.LUGARES_FOREVER[3065] = SEMILLA_SALON end
PRUEBA_FIN()
