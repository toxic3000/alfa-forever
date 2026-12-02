-- Análisis 1.5.6 (rendimiento): abrir UNA página o ventana y ver qué trabajo arranca detrás.
-- banco: BANCO_FIEL=1
-- banco: BANCO_PERFIL=1
--
-- MEDIR_PAGINA=manada (un id de página de Alfa), enciclopedia / mapa / bolsas (comandos) o mapajuego (la M).
-- Imprime: la llamada misma, y en las 40 vueltas siguientes (unos 12 s de juego) cada tarea del
-- reloj de Alfa (N.Cada/N.Una, por su clave), cada temporizador y cada OnUpdate, con su llamada
-- más larga, cuántas veces y su basura. Al final, lo mismo con la página abierta una segunda vez.
local clock = os.clock
local pagina = os.getenv("MEDIR_PAGINA") or "manada"
if WorldMapFrame and WorldMapFrame.Hide then WorldMapFrame:Hide() end
PRUEBA_ENTRAR()
for _ = 1, 10 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
local MAX = {}
do
  local sumar0 = PERFIL_SUMAR
  PERFIL_SUMAR = function(clave, dt, m0)
    sumar0(clave, dt, m0)
    if dt > (MAX[clave] or 0) then MAX[clave] = dt end
  end
end
local function envolverTareas()
  local R = AlfaNucleo and AlfaNucleo.Reloj
  for clave, t in pairs(R and R.lista or {}) do
    if not t._perfil then
      local fn, k = t.fn, "tarea " .. tostring(clave) .. " (cada " .. tostring(t.cada) .. " s)"
      t.fn = function(...) local m0, t0 = PERFIL_MARCA(), PERFIL_RELOJ(); local r = { fn(...) }; PERFIL_SUMAR(k, PERFIL_RELOJ() - t0, m0); return unpack(r) end
      t._perfil = true
    end
  end
end
local function limpiar() for _, t in ipairs({ PERFIL_KB, PERFIL_T, PERFIL_N, MAX }) do for k in pairs(t) do t[k] = nil end end end
local function abrir()
  if pagina == "mapajuego" then WorldMapFrame:Show()
  elseif pagina == "enciclopedia" or pagina == "mapa" or pagina == "bolsas" or pagina == "ficha" then SlashCmdList.ALFA(pagina)
  else Alfa.Fire("SHOW_OPTIONS", pagina) end
end
local function vez(titulo)
  envolverTareas()
  limpiar()
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), clock()
  abrir()
  local clic = (clock() - t0) * 1000
  for _ = 1, 40 do envolverTareas() RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
  local ms, kb = (clock() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  print(string.format("== %s %s: clic %.0f ms; con 40 vueltas %.0f ms, %.0f KB asignados", titulo, pagina, clic, ms, kb))
  local l = {}
  for k, t in pairs(PERFIL_T) do
    if k ~= "reloj N.Reloj (todo)" and not (k:find("^OnEvent ") and k:find("Base[/\\]Eventos%.lua:")) then
      l[#l + 1] = { k, t, PERFIL_N[k] or 0, PERFIL_KB[k] or 0, MAX[k] or 0 }
    end
  end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for i = 1, math.min(14, #l) do
    print(string.format("   %7.1f ms total  x%-5d más larga %5.1f ms  %7.0f KB  %s", l[i][2] * 1000, l[i][3], l[i][5] * 1000, l[i][4], l[i][1]))
  end
end
vez("PRIMERA VEZ")
local o = Alfa and Alfa.UI and Alfa.UI.Options and Alfa.UI.Options.frame
if o and o.Hide then o:Hide() end
for _, n in ipairs({ "AlfaEnciclopediaVentana", "AlfaMundoVentana" }) do local w = rawget(_G, n) if w and w.Hide then w:Hide() end end
if pagina == "bolsas" then SlashCmdList.ALFA("bolsas") end
if pagina == "mapajuego" then WorldMapFrame:Hide() end
for _ = 1, 5 do RUN_TIMERS(5) TIEMPO_CORTO(0.3) end
vez("SEGUNDA VEZ")
print("errors: " .. #ERRORS)
