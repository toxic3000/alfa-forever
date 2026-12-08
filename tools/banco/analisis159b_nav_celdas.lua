-- banco: BANCO_FIEL=1
-- (1.5.9b) dibuja las celdas del mapa a pie alrededor de un punto y el camino: CEL_C CEL_X CEL_Y CEL_X2 CEL_Y2 CEL_RAD CEL_Z
local c, x, y = tonumber(os.getenv("CEL_C")), tonumber(os.getenv("CEL_X")), tonumber(os.getenv("CEL_Y"))
local x2, y2 = tonumber(os.getenv("CEL_X2")), tonumber(os.getenv("CEL_Y2"))
local RAD = tonumber(os.getenv("CEL_RAD") or "10")
JUGADOR({ bando = os.getenv("CEL_BANDO") or "Alianza", nivel = 60, vuelos = {} })
local cam = CAMINANTE({ c = c, wx = x, wy = y, fps = 20 })
ENTRAR_FIEL({ asentado = true })
local V = AlfaNucleo.Viaje
local P = V._p
local Se = P.Senderos
P.sincrono = true
local r = V.PedirCamino(c, x, y, x2, y2, { z2 = tonumber(os.getenv("CEL_Z") or "") })
print("estado", r.estado, r.motivo, r.yardas, r.fuente)
local R0, C0 = Se.Celda(x, y)
local enc = {}
if r.pts then
  local l = {}
  for k = 1, #r.pts, 2 do l[#l + 1] = string.format("(%.0f,%.0f)", r.pts[k], r.pts[k + 1]) end
  print(table.concat(l, " "))
  for k = 1, #r.pts - 3, 2 do
    local n = 200
    for i = 0, n do
      local R, C = Se.Celda(r.pts[k] + (r.pts[k + 2] - r.pts[k]) * i / n, r.pts[k + 1] + (r.pts[k + 3] - r.pts[k + 1]) * i / n)
      enc[R * 4096 + C] = true
    end
  end
end
local RF, CF = Se.Celda(x2, y2)
for R = R0 - RAD, R0 + RAD do
  local l1, l2 = {}, {}
  for C = C0 - RAD, C0 + RAD do
    local capas = {}
    local n = Se.CapasDe(c, R, C, capas)
    local fl = Se.Bandera(c, R, C, 0)
    local ch = n == 0 and " . " or (n == 1 and (fl and Se.Bit(fl, 1) and " o " or " x ") or string.format(" %d ", n))
    if n == 1 and fl then local cl = Se.ClaseDe(fl) if cl == 2 then ch = " ~ " elseif cl == 3 then ch = Se.Bit(fl, 1) and " = " or " # " end end
    if enc[R * 4096 + C] then ch = "*" .. ch:sub(2, 2) .. "*" end
    if R == R0 and C == C0 then ch = "[" .. ch:sub(2, 2) .. "]" end
    if R == RF and C == CF then ch = "{" .. ch:sub(2, 2) .. "}" end
    local e, s = false, false
    for q = 1, n do
      Se.Vecinos(c, R, C, capas[q], function(R2, C2) if R2 == R and C2 == C + 1 then e = true end if R2 == R + 1 and C2 == C then s = true end end)
    end
    l1[#l1 + 1] = ch .. (e and "-" or " ")
    l2[#l2 + 1] = s and " |  " or "    "
  end
  print(table.concat(l1)) print(table.concat(l2))
end
PRUEBA_FIN("celdas")
