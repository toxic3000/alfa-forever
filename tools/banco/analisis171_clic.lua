-- banco: BANCO_FIEL=1
-- Análisis (1.7.1, L2): en qué se va un clic largo. ALFA_PAGINA = la página, ALFA_BOTON = textos de los botones, en orden,
-- separados por «;». Dice lo que tarda cada clic y las funciones que más tiempo tienen abiertas (muestreo).
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.7.1 clic")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local pagina, botones = os.getenv("ALFA_PAGINA") or "pesca", {}
for t in (os.getenv("ALFA_BOTON") or "Guía de pesca"):gmatch("[^;]+") do botones[#botones + 1] = t end
local ms = debugprofilestop
local function textoDe(f)
  local t = rawget(f, "_text")
  if type(t) == "string" and t ~= "" then return t end
  for _, c in ipairs(rawget(f, "_children") or {}) do
    if c._kind == "FontString" and type(rawget(c, "_text")) == "string" and c._text ~= "" then return c._text end
  end
end
local function medir(nombre, fn)
  local dentro, solo, total = {}, {}, 0
  local function gancho()
    total = total + 1
    local visto = {}
    for nivel = 2, 40 do
      local i = debug.getinfo(nivel, "Sl")
      if not i then break end
      if i.what ~= "C" then
        local k = (i.short_src:match("([%w_]+[/\\][%w_]+%.lua)") or i.short_src) .. ":" .. tostring(i.linedefined)
        if nivel == 2 then solo[k] = (solo[k] or 0) + 1 end
        if not visto[k] then visto[k] = true dentro[k] = (dentro[k] or 0) + 1 end
      end
    end
  end
  collectgarbage() collectgarbage("stop")
  local a = ms()
  if os.getenv("ALFA_MUESTREO") then debug.sethook(gancho, "", 2000) end
  fn()
  debug.sethook()
  local d = ms() - a
  collectgarbage("restart")
  print(string.format("CLIC %-30s %7.1f ms", nombre, d))
  for _, par in ipairs({ { "DENTRO", dentro, 45 }, { "SOLO", solo, 14 } }) do
    local l = {}
    for k, v in pairs(par[2]) do l[#l + 1] = { k, v } end
    table.sort(l, function(x, y) return x[2] > y[2] end)
    for i = 1, math.min(par[3], #l) do print(string.format("   %s %5.1f %%  %s", par[1], l[i][2] * 100 / math.max(1, total), l[i][1])) end
  end
end
medir("abrir " .. pagina, function() Alfa.Fire("SHOW_OPTIONS", pagina) end)
CUADROS_JUEGO(1, 60)
for _, t in ipairs(botones) do
  local b
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_scripts") and f._scripts.OnClick and f:IsVisible() and textoDe(f) == t then b = f end
  end
  if not b then print("NO HALLÉ «" .. t .. "»") else
    medir(t, function() FIRE(b, "OnClick", "LeftButton", false) end)
    CUADROS_JUEGO(1, 60)
    medir(t .. " (otra vez)", function() FIRE(b, "OnClick", "LeftButton", false) end)
    CUADROS_JUEGO(1, 60)
  end
end
PRUEBA_FIN()
