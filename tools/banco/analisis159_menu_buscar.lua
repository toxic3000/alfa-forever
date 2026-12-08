-- banco: BANCO_FIEL=1
-- Análisis (no es prueba), retrospectiva «menos es más»: ¿qué encuentra el buscador de Alfa si el jugador escribe lo
-- que quiere hacer? Y «misiones cerca» (Circuito y Recoger) con el personaje de Toxic en varios lugares.
PRUEBA_AREA("analisis 159 menu buscar")
JUGADOR_TOXIC()
local ZONA = "Los Humedales"
local grz = GetRealZoneText
GetRealZoneText = function(id, ...) if id ~= nil then return grz(id, ...) end return ZONA end
GetZoneText = function() return ZONA end
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
N.PonerAjuste("bienvenida.modo", "completo")
FIEL_POSICION_MAPA(1437, 0.10, 0.58)
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()
N.Emitir("SHOW_OPTIONS", "inicio")
RUN_TIMERS(3)
local O = N.Ventana
local function limpio(t) return (tostring(t):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]*:", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("\n", " / ")) end
for _, q in ipairs({ "entregar", "entregar misiones", "oro", "hacer oro", "farmear", "cocina", "subir cocina", "instructor", "entrenador", "vender", "mapa", "mazmorra", "candado", "quitar candado", "guia", "lya callar", "menos avisos" }) do
  O.SetQuery(q)
  RUN_TIMERS(4)
  local g, n = O.Search(q)
  local todo = O.BuscarTodo(q)
  print(("BUS «%s»: %d ajustes"):format(q, n or 0))
  local k = 0
  for _, x in ipairs(g) do for _, c in ipairs(x.controls) do k = k + 1 if k <= 5 then print("BUS     ajuste: " .. limpio(x.title) .. " > " .. limpio(type(c.label) == "function" and c.label() or c.label)) end end end
  for _, x in ipairs(todo) do local l = {} for i, f in ipairs(x.filas) do if i <= 4 then l[#l + 1] = limpio(f.nombre or f.titulo or f.name or f.id) end end print("BUS     " .. limpio(x.titulo) .. ": " .. table.concat(l, ", ")) end
  for _, c in ipairs(O.PreguntasLya and O.PreguntasLya(q) or {}) do print("BUS     Lya: " .. limpio(c.label)) end
  for _, p in ipairs(O.SearchPages and O.SearchPages() or {}) do print("BUS     página: " .. limpio(O.PageLabel(p))) end
end
SNAPSHOTS = {}
BANCO_LETRA = 0.64
O.SetQuery("entregar")
RUN_TIMERS(4)
do local e, l, b, w, h = DUMP(O.frame) SNAPSHOTS["159-menu-buscar-entregar"] = { entries = e, l = l, b = b, w = w, h = h } end
O.SetQuery("")
O.frame:Hide()

local Ru = NS_OF("Alfa_Rutas")
local marco
local function correr(hasta)
  local quieto = 0
  for _ = 1, 6000 do
    RUN_TIMERS(1)
    if hasta and hasta() then break end
    if not Ru.Tareas.Alguna() then quieto = quieto + 1 if quieto > (hasta and 60 or 3) then break end else quieto = 0 end
    if not marco then
      for _, f in ipairs(ALL_FRAMES()) do
        local fn = rawget(f, "_scripts") and f._scripts.OnUpdate
        if fn and (debug.getinfo(fn, "S").source or ""):find("Tareas.lua", 1, true) then marco = f break end
      end
    end
    if marco then FIRE(marco, "OnUpdate", 0.016) end
  end
end
local function pasos(nom, def, motivo, n)
  print(("CER %s: %s motivo=%s n=%s pasos=%s"):format(nom, tostring(def and def.title), tostring(motivo), tostring(n), tostring(def and #(def.steps or {}))))
  for i, s in ipairs(def and def.steps or {}) do
    if i <= 14 then
      local l = {}
      for _, g in ipairs(s.goals or {}) do
        local m = g.quest and AlfaDatos.Mision(g.quest)
        l[#l + 1] = ("%s %s%s%s"):format(tostring(g.t), tostring(g.quest or ""), m and m.nivel and (" nv" .. m.nivel) or "", g.map and (" " .. tostring(Ru.Zona(g.map))) or "")
      end
      print("CER     " .. i .. ": " .. table.concat(l, " | "))
    end
  end
end
for _, x in ipairs({ { "Menethil", 1437, 0.10, 0.58, "Los Humedales" }, { "Bahía del Botín", 1434, 0.27, 0.77, "Vega de Tuercespina" }, { "Costasur", 1424, 0.50, 0.57, "Laderas de Trabalomas" } }) do
  FIEL_POSICION_MAPA(x[2], x[3], x[4])
  ZONA = x[5]
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  RUN_TIMERS(2)
  local listo
  Ru.Circuito.Armar(function(def, motivo, n) listo = true pasos("circuito en " .. x[1], def, motivo, n) end)
  correr(function() return listo end)
  listo = false
  Ru.Recoger.Armar(function(def, motivo, n) listo = true pasos("recoger en " .. x[1], def, motivo, n) end)
  correr(function() return listo end)
end
PRUEBA_FIN()
