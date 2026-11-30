-- Paridad con la 1.4.6: lo que cuesta entrar y abrir por primera vez (tools/paridad.py --carga).
-- La 1.4.6 cargaba sus datos (Codex, ItemDB, QuestDB) al entrar y la 1.5.0 los carga al abrir lo
-- que los usa (la Enciclopedia, Planes): comparar solo la apertura no es justo. Aquí, para cada
-- versión, en el mismo banco y con el juego fiel:
--   archivos   lo que ocupan los archivos ya leídos al empezar la escena (KB vivos) y su tiempo de
--              lectura (con BANCO_PERFIL)
--   entrar     PLAYER_LOGIN / PLAYER_ENTERING_WORLD hasta que no queda nada pendiente: ms y KB
--              asignados, y KB vivos después (tras recoger la basura)
--   <ventana>  abrirla por primera vez hasta que no queda nada pendiente (los índices que arma en
--              segundo plano incluidos): ms, KB asignados y KB vivos después
-- Una línea «CARGA\t<json>».
local clock = os.clock
local function vivos() collectgarbage("collect") collectgarbage("collect") return collectgarbage("count") end
local function hastaQuieto()
  for _ = 1, 40 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
end
local r = {}
local lectura = 0
for _, x in ipairs(rawget(_G, "PERFIL_CARGA") or {}) do lectura = lectura + (x[2] or 0) end
r.archivos = { kbVivos = vivos(), msLectura = lectura * 1000 }

local function medir(nombre, fn)
  local antes = vivos()
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), clock()
  local ok, e = pcall(fn)
  hastaQuieto()
  local ms, kb = (clock() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  r[nombre] = { ms = ms, kbAsignados = kb, kbVivos = vivos(), kbQuedan = vivos() - antes, error = (not ok) and (tostring(e):sub(1, 200):gsub("[%c\"\]", " ")) or nil }
end

if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
-- (el mapa del mundo empieza cerrado, como en el juego y en paridad.lua: el del banco nace abierto)
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
local N = AlfaNucleo
medir("entrar", function()
  FIRE_EVENT("PLAYER_LOGIN")
  local B = rawget(_G, "AlfaBienvenida")
  N.Datos("bienvenida").respondio = B and B.VERSION or 99
  N.Datos("bienvenida").versionVista = B and B.VersionAlfa and B.VersionAlfa() or "9.9.9"
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  if B then B.Pendiente = function() return false end end
  if N.Entrando then N.Entrando = function() return false end end
end)
-- (BANCO_CARGA_QUE_LUA: lo mismo desde otra escena, como prueba_150_carga_entrada.lua, que lee
-- CARGA_RESULTADO: así la prueba mide exactamente lo que mide tools/paridad.py --carga)
local que = rawget(_G, "BANCO_CARGA_QUE_LUA") or (os.getenv and os.getenv("BANCO_CARGA_QUE")) or "enciclopedia,planes"
for x in que:gmatch("[^,]+") do
  medir(x, function()
    if x == "enciclopedia" then SlashCmdList.ALFA("enciclopedia")
    else Alfa.Fire("SHOW_OPTIONS", x) end
  end)
  local w = rawget(_G, "AlfaEnciclopediaVentana")
  if w and w.Hide then w:Hide() end
  local o = Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame
  if o and o.Hide then o:Hide() end
end
-- JSON mínimo
local function js(v)
  if type(v) == "table" then
    local p = {}
    for k, x in pairs(v) do p[#p + 1] = string.format("%q:%s", tostring(k), js(x)) end
    return "{" .. table.concat(p, ",") .. "}"
  elseif type(v) == "number" then return string.format("%.1f", v)
  elseif type(v) == "string" then return string.format("%q", v)
  end
  return "null"
end
CARGA_RESULTADO = r
print("CARGA\t" .. js(r))
print("errors: " .. #ERRORS)
