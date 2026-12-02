-- banco: BANCO_FIEL=1
-- Análisis 1.5.6 (área «errores»): lo que falla y nadie ve en «un día de juego».
--
-- Corre prueba_140_dia.lua tal cual (entrar, guía, misiones, «Cerrar mis
-- misiones», barco, recolectar, combate, mazmorra, morir, bolsas, pesca, dos
-- pantallas, /reload, 7 días de relojes) con dos espías puestos antes:
--   * pcall: cada error que un pcall de Alfa se traga (no llega a ERRORS, ni a
--     /alfa errores, ni al cuadro del juego). Solo ve los archivos que usan el
--     pcall global (los que lo guardan en un local al cargar no pasan por aquí):
--     es un piso, no el total.
--   * error: cada error de valor secreto que lanza el banco (api.lua), llegue
--     o no a ERRORS.
-- Al final: los sitios, las tareas del reloj que se apagaron, lo que tendría
-- /alfa errores y lo que el juego habría bloqueado (BLOQUEOS_BANCO).
-- Solo mide: no cambia nada de Alfa.
local pcall0, error0, unpack0, select0 = pcall, error, unpack, select
local tragados, ordenT, nTragados = {}, {}, 0
local secretos, nSecretos = {}, 0

local function sitio(nivel)
  for n = nivel, nivel + 30 do
    local i = debug.getinfo(n, "Sl")
    if not i then break end
    local s = i.source or ""
    if s:find("^@Alfa") then return s:sub(2) .. ":" .. tostring(i.currentline) end
  end
  return nil
end

local function empacar(...) return select0("#", ...), { ... } end
pcall = function(f, ...)
  local n, r = empacar(pcall0(f, ...))
  if not r[1] then
    local s = sitio(2)
    if s then
      local msg = tostring(r[2]):gsub("^[^:]*AddOns[/\\]", ""):sub(1, 140)
      nTragados = nTragados + 1
      if not tragados[s] then tragados[s] = { n = 0, msg = msg } ordenT[#ordenT + 1] = s end
      tragados[s].n = tragados[s].n + 1
    end
  end
  return unpack0(r, 1, n)
end
error = function(msg, nivel, ...)
  if type(msg) == "string" and msg:find("secret value (banco)", 1, true) then
    nSecretos = nSecretos + 1
    local s = sitio(3) or "?"
    secretos[s] = (secretos[s] or 0) + 1
  end
  return error0(msg, (nivel or 1) + 1, ...)
end

-- Control: un pcall «de Alfa» que falla debe contarse (el espía funciona).
local control = assert(loadstring("return function() local ok = pcall(function() local x = nil return x.y end) return ok end", "@Alfa_Control/control.lua"))()
control()
print("CONTROL del espía (debe ser 1): " .. nTragados)
nTragados, tragados, ordenT = 0, {}, {}
local f = assert(io.open("tools/banco/prueba_140_dia.lua", "rb"))
local src = f:read("*a")
f:close()
local chunk = assert(loadstring(src, "@drive.lua"))
local okDia, errDia = pcall0(chunk)
if not okDia then print("EL DIA SE CORTÓ: " .. tostring(errDia):sub(1, 400)) end

pcall, error = pcall0, error0
print("== TRAGADOS por un pcall de Alfa (piso: solo archivos con el pcall global): " .. nTragados .. " en " .. #ordenT .. " sitios")
table.sort(ordenT, function(a, b) return tragados[a].n > tragados[b].n end)
for i, s in ipairs(ordenT) do
  if i > 40 then break end
  print(("   %5dx  %s  %s"):format(tragados[s].n, s, tragados[s].msg))
end
print("== SECRETOS lanzados (tragados o no): " .. nSecretos)
for s, n in pairs(secretos) do print(("   %5dx  %s"):format(n, s)) end
local N = AlfaNucleo
local apagadas = N.TareasApagadas and N.TareasApagadas() or {}
print("== TAREAS APAGADAS por fallar 5 veces: " .. #apagadas)
for _, t in ipairs(apagadas) do print("   " .. tostring(t.clave) .. ": " .. tostring(t.err):sub(1, 160)) end
local errs = N.Errores and N.Errores() or {}
print("== /alfa errores tendría: " .. #errs)
for _, e in ipairs(errs) do print("   " .. tostring(e.n) .. "x " .. tostring(e.msg):sub(1, 180)) end
local b = rawget(_G, "BLOQUEOS_BANCO") or {}
print("== BLOQUEOS que el juego habría hecho: " .. #b)
for i = 1, math.min(#b, 20) do print("   " .. tostring(b[i]):sub(1, 200)) end
local bl = N.Bloqueos and N.Bloqueos() or {}
print("== N.Bloqueos (lo que Alfa guarda de la sesión, máx. 5): " .. #bl)
