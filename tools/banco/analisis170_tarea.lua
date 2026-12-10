-- Análisis de la 1.7.0: quién gasta el cuadro de fondo (N.Tarea) mientras se abre la Enciclopedia.
-- banco: BANCO_FIEL=1
--
-- prueba_156_datos (R2) sacaba la lista de objetos en el cuadro 38 con la 1.6.1 y en el 47 con la 1.6.2
-- (commit d7d93d83). Esto reparte los ms de cada pedazo de N.Tarea (T.Abrir/T.Cerrar) por el archivo que
-- lo abrió, en dos tramos: mientras la flecha busca y con la Enciclopedia abierta. Correr con
-- tools/escena.py o con tools/falla_antes.py --ref <commit> --ver para comparar.
PRUEBA_AREA("1.7.0 análisis de N.Tarea")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = rawget(_G, "AlfaDatos")
local E = NS_OF("Alfa_Enciclopedia")
local T = N.Tarea
local reloj = PERFIL_RELOJ or os.clock

local tramo, cuentas = "antes", {}
local abiertos = {}
local abrir, cerrar = T.Abrir, T.Cerrar
local function quien()
  for nivel = 3, 12 do
    local i = debug.getinfo(nivel, "Sl")
    if not i then break end
    local s = i.short_src or i.source or "?"
    if not s:find("Reloj.lua", 1, true) then return (s:match("([^/\\]+[/\\][^/\\]+)$") or s) .. ":" .. tostring(i.currentline) end
  end
  return "?"
end
T.Abrir = function(...)
  abiertos[#abiertos + 1] = { quien(), reloj() }
  return abrir(...)
end
T.Cerrar = function(t0, ...)
  local a = table.remove(abiertos)
  if a then
    local c = cuentas[tramo] or {}
    cuentas[tramo] = c
    local k = a[1]
    local v = c[k] or { 0, 0 }
    v[1], v[2] = v[1] + (reloj() - a[2]) * 1000, v[2] + 1
    c[k] = v
  end
  return cerrar(t0, ...)
end
-- (los que miran su propio reloj con T.Limite y no abren pedazo: cuántas veces lo piden)
local limite = T.Limite
T.Limite = function(...)
  local c = cuentas[tramo] or {}
  cuentas[tramo] = c
  local k = "Limite " .. quien()
  local v = c[k] or { 0, 0 }
  v[2] = v[2] + 1
  c[k] = v
  return limite(...)
end

local function informe(nombre)
  local l = {}
  for k, v in pairs(cuentas[nombre] or {}) do l[#l + 1] = { k, v[1], v[2] } end
  table.sort(l, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[3] > b[3] end)
  print("TRAMO " .. nombre .. ":")
  for i = 1, math.min(#l, 14) do print(string.format("   %7.1f ms  %5d veces  %s", l[i][2], l[i][3], l[i][1])) end
end

PASO("la flecha y la Enciclopedia, medidas por quién", function()
  if AD.CargarObjetos then AD.CargarObjetos() end
  local Vj = N.Viaje
  tramo = "flecha"
  local espera = 0
  for i = 1, 900 do
    local g = Vj and Vj.CaminoFlecha and Vj.CaminoFlecha()
    if not g or not (g.estado == "buscando" or g.estado == "forma" or g.estado == "espera") then break end
    RUN_TIMERS(1)
    RATON_ADELANTAR(0.05, 0.05, true)
    espera = i
  end
  print("FLECHA: " .. espera .. " cuadros")
  tramo = "enciclopedia"
  SlashCmdList.ALFA("enciclopedia")
  local lista
  for i = 1, 600 do
    RUN_TIMERS(1)
    RATON_ADELANTAR(0.05, 0.05, true)
    if not lista and E.Cat.Listo("objeto") then lista = i end
    if next(E.tareas) == nil and i > 5 then break end
  end
  print("LISTA: cuadro " .. tostring(lista))
  informe("antes")
  informe("flecha")
  informe("enciclopedia")
  local d = N.Destrabados and N.Destrabados() or {}
  for k, v in pairs(d) do print("DESTRABADO: " .. k .. " x" .. v) end
end)

PRUEBA_FIN()
