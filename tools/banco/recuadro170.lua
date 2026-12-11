-- 1.7.0: lo que comparten las pruebas del recuadro (prueba_170_recuadro.lua, prueba_170_plan.lua): leerlo como lo ve el
-- jugador. Se carga después de R170.Entrar(). Todo queda en R170C:
--   pintar() ; vista(compacta)          repinta ; cambia entre la vista compacta y la amplia
--   letras(fs) ; caja(marco)            lo que ocupa en la pantalla -> izq, abajo, der, arriba
--   cuerpo() ; lineas() ; dice(trozo)   los textos del recuadro sin los de su cabecera, de arriba abajo
--   arribaDe(marco) ; cuelga(r, padre) ; boton(b)
--   sano(donde[, sinFila])              «Ahora» primero, todo dentro, nada cortado ni encimado -> bien
--   quieto(donde[, sinPie])             al pasar el ratón, lo que ya se veía no se mueve -> bien
local T = R170
local N, Rs = AlfaNucleo, T.Ru.Rastreador
local F = T.Recuadro()

local function pintar() Rs.Pintar() RUN_TIMERS(2) end
local function vista(compacta)
  N.PonerAjuste("rutas.seguimientoCompleto", not compacta)
  N.PonerAjuste("ui.compact", compacta)
  RUN_TIMERS(1) pintar()
  REVISA(Rs.Compacto() == compacta, "la escena no cambió de vista")
end
-- Lo que ocupa un texto en la pantalla (sus letras, no su caja) -> izq, abajo, der, arriba
local function letras(fs)
  local l, b, w, h = RECT_PANTALLA(fs)
  local e = ESCALA_EFECTIVA(fs)
  local sw = math.min(w, fs:GetStringWidth() * e)
  local j = fs:GetJustifyH()
  if j == "RIGHT" then l = l + w - sw elseif j == "CENTER" then l = l + (w - sw) / 2 end
  return l, b, l + sw, b + h
end
local function caja(f) local l, b, w, h = RECT_PANTALLA(f) return l, b, l + w, b + h end
local function cuelga(r, padre) -- ¿la región cuelga de ese marco?
  local p = r:GetParent()
  while p and p ~= UIParent do if p == padre then return true end p = p:GetParent() end
  return false
end
-- Los textos del recuadro sin los de su cabecera (ni los puntos del menú del paso), de arriba abajo: { { t, fs, arriba }, ... }
local function cuerpo()
  local cab, out = Rs.Piezas().cab, {}
  for _, x in ipairs(T.Textos(F)) do
    if not cuelga(x.fs, cab) and x.t ~= "···" then x.arriba = select(4, letras(x.fs)) out[#out + 1] = x end
  end
  table.sort(out, function(a, b) return a.arriba > b.arriba end)
  return out
end
local function dice(trozo) return T.Dice(F, trozo) ~= nil end
local function lineas() local l = {} for i, x in ipairs(cuerpo()) do l[i] = x.t end return table.concat(l, " | ") end
local function arribaDe(f) return select(4, caja(f)) end

-- Lo de siempre, en cualquier estado: «Ahora» va primero, todo dentro y nada encimado
local function sano(donde, sinFila)
  local p, bien = Rs.Piezas(), true
  local function mal(que) bien = false NOTE("recuadro", donde .. ": " .. que) end
  local l = cuerpo()
  if not sinFila then
    if not (p.ahora:IsVisible() and l[1] and l[1].fs == p.ahora) then mal("lo primero no es «Ahora», es «" .. tostring(l[1] and l[1].t) .. "»") end
  end
  if p.aviso:IsShown() and not sinFila and arribaDe(p.aviso) > select(2, letras(p.ahora)) then mal("hay una tarjeta encima de lo de ahora") end
  local L_, B_, R_, T_ = caja(F)
  for i, x in ipairs(l) do
    local a, b, c, d = letras(x.fs)
    if a < L_ - 0.6 or b < B_ - 0.6 or c > R_ + 0.6 or d > T_ + 0.6 then mal("«" .. x.t .. "» se sale del recuadro") end
    if x.fs:IsTruncated() then mal("«" .. x.t .. "» sale cortado") end
    for j = i + 1, #l do
      local a2, b2, c2, d2 = letras(l[j].fs)
      if math.min(c, c2) - math.max(a, a2) > 1 and math.min(d, d2) - math.max(b, b2) > 2 then mal("«" .. x.t .. "» se encima con «" .. l[j].t .. "»") end
    end
  end
  return bien
end
-- Pasar el ratón: lo que ya se veía se queda donde estaba. (Si entre una foto y otra la flecha terminó de medir el
-- camino, su cifra cambia de verdad, con ratón o sin él: se toma otra vez.)
local function quieto(donde, sinPie)
  local antes
  for _ = 1, 6 do
    Rs.Encima(false) pintar()
    antes = {}
    for _, x in ipairs(cuerpo()) do local a, _, _, d = letras(x.fs) antes[x.fs] = { x.t, a, d } end
    Rs.Encima(true) pintar()
    local igual = true
    for fs, v in pairs(antes) do if fs:IsVisible() and fs:GetText() ~= v[1] then igual = false end end
    if igual then break end
  end
  sano(donde .. ", con el ratón")
  local p, bien = Rs.Piezas(), true
  for fs, v in pairs(antes) do
    local a, _, _, d = letras(fs)
    if not (fs:IsVisible() and fs:GetText() == v[1] and math.abs(a - v[2]) < 0.6 and math.abs(d - v[3]) < 0.6) then
      bien = false
      NOTE("recuadro", donde .. ": al pasar el ratón se movió «" .. v[1] .. "»")
    end
  end
  REVISA(sinPie or p.pieLinea:IsVisible(), donde .. ": con el ratón no sale el pie")
  Rs.Encima(false) pintar()
  return bien
end
local function boton(b) REVISA(b and b:IsVisible(), "no está ese botón") if b then b.alClic(b, "LeftButton") end RUN_TIMERS(2) end

R170C = { pintar = pintar, vista = vista, letras = letras, caja = caja, cuelga = cuelga, cuerpo = cuerpo, dice = dice, lineas = lineas,
  arribaDe = arribaDe, sano = sano, quieto = quieto, boton = boton }
