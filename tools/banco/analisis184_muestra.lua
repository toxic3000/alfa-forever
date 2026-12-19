-- banco: BANCO_FIEL=1
-- Análisis (1.8.4): muestrea el cuadro largo de una acción de la Enciclopedia. ALFA_ACCION = "botin:1429" | "abrir:objeto:4625" | "abrir:pnj:11520"
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.8.4 muestra")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local ms = debugprofilestop
AlfaEnciclopedia.Abrir("pnj") for _ = 1, 500 do CUADROS_JUEGO(1 / 60, 60) end
local a, b, c = (os.getenv("ALFA_ACCION") or "botin:1429"):match("^(%w+):?(%w*):?(%w*)$")
local dentro, solo, total = {}, {}, 0
local function gancho()
  total = total + 1
  local visto = {}
  for nivel = 2, 70 do
    local i = debug.getinfo(nivel, "Sl")
    if not i then break end
    if i.what ~= "C" then
      local k = (i.short_src:match("([%w_]+[/\\][%w_]+%.lua)") or i.short_src) .. ":" .. tostring(i.linedefined)
      if nivel == 2 then solo[k] = (solo[k] or 0) + 1 end
      if not visto[k] then visto[k] = true dentro[k] = (dentro[k] or 0) + 1 end
    end
  end
end
local N_CUADROS = tonumber(os.getenv("ALFA_CUADROS") or "4")
local function informe(titulo)
  print("== " .. titulo .. " (" .. total .. " muestras)")
  for _, par in ipairs({ { "DENTRO", dentro, 22 }, { "SOLO", solo, 8 } }) do
    local l = {}
    for k, v in pairs(par[2]) do l[#l + 1] = { k, v } end
    table.sort(l, function(x, y) return x[2] > y[2] end)
    for j = 1, math.min(par[3], #l) do
      local k = l[j][1]
      if not (k:find("drive.lua") or k:find("tail call") or k:find("comun.lua") or k:find("api.lua") or k:find("fiel.lua") or k:find("Reloj.lua") or k:find("Base\\Base") or k:find("Tiempos")) then
        print(string.format("  %s %5.1f %%  %s", par[1], l[j][2] * 100 / math.max(1, total), k))
      end
    end
  end
end
local function reset() total, dentro, solo = 0, {}, {} end
reset()
debug.sethook(gancho, "", 300)
if a == "botin" then AlfaEnciclopedia.BotinZona(tonumber(b) or b)
elseif a == "abrir" then AlfaEnciclopedia.Abrir(b, tonumber(c)) end
debug.sethook()
informe("sincrono")
for i = 1, N_CUADROS do
  reset()
  debug.sethook(gancho, "", 300)
  local t0 = ms()
  CUADROS_JUEGO(1 / 60, 60)
  debug.sethook()
  informe(string.format("cuadro %d (%.0f ms con muestreo)", i, ms() - t0))
end
PRUEBA_FIN()
