-- 1.7.0 (frente R, C0): lo escondido o tenue se queda asi al repintar. En el juego la opacidad de una textura y la de
-- su color son una sola: pintarla otra vez (cambio de tema, color de clase al entrar) la dejaba solida. Asi salio la
-- banda clara sobre la meta del rastreador (captura del 10/12).
--   1. Cada pagina de Alfa y sus ventanas: un cambio de tema de ida y vuelta deja cada opacidad como estaba.
--   2. Nadie pinta un color encima de una opacidad puesta a mano (OPACIDAD_PERDIDA de mock.lua), salvo lo que se
--      vuelve a poner en el mismo momento.
PRUEBA_AREA("1.7.0 la opacidad al repintar")
OPACIDAD_PERDIDA = {}
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K, A = N.Kit, Alfa
local B = AlfaBienvenida
if N.Entrando then N.Entrando = function() return false end end
if B then B.Pendiente = function() return false end end
if AlfaLya and AlfaLya.Callar then pcall(AlfaLya.Callar, true) end

local function quien(t)
  local f, ruta = t, {}
  for _ = 1, 4 do
    local p = rawget(f, "_parent")
    if not p then break end
    local n = rawget(f, "_name")
    if not n then
      for k, v in pairs(p) do if v == f and type(k) == "string" and k:sub(1, 1) ~= "_" then n = k break end end
    end
    ruta[#ruta + 1] = n or f._kind
    f = p
  end
  return table.concat(ruta, " < ")
end
-- Las regiones a la vista con su opacidad (la propia, no la heredada).
local function opacidades()
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if (f._kind == "Texture" or f._kind == "FontString") and OPACIDAD_A_MANO(f) then out[f] = f._alpha end
  end
  return out
end
local malas, cuantas = {}, 0
local function comparar(donde)
  local antes = opacidades()
  local tema = N.Ajuste("ui.skin")
  N.PonerAjuste("ui.skin", tema == "nocturno" and "fogata" or "nocturno")
  RUN_TIMERS(2)
  N.PonerAjuste("ui.skin", tema)
  RUN_TIMERS(2)
  for t, a in pairs(antes) do
    if math.abs((tonumber(t._alpha) or 1) - (tonumber(a) or 1)) > 0.02 then
      local q = quien(t)
      if not malas[q] then malas[q] = true cuantas = cuantas + 1 print(("MAL  [%s] %s: %.2f -> %.2f"):format(donde, q, a, t._alpha)) end
    end
  end
end
PASO("cada pagina, repintada", function()
  for _, spec in ipairs(N.modulos or {}) do
    A.Fire("SHOW_OPTIONS", spec.id)
    RUN_TIMERS(3)
    comparar(spec.id)
  end
end)
PASO("el rastreador", function()
  local Ru = NS_OF("Alfa_Rutas")
  Ru.Rastreador.Pintar() RUN_TIMERS(3)
  comparar("rastreador")
end)
PASO("las piezas del Kit", function()
  local f = CreateFrame("Frame", nil, UIParent) f:SetSize(50, 50)
  local function igual(que, r, a) REVISA(math.abs(r:GetAlpha() - a) < 0.01, ("%s: se queda en %.2f (esta en %.2f)"):format(que, a, r:GetAlpha())) end
  local pl, ic, tx = K.Plano(f, "acento"), K.Icono(f, "ic-flecha", 12, "acento"), K.Texto(f, "cuerpo", "texto")
  pl:SetAlpha(0) ic:SetAlpha(0.35) tx:SetAlpha(0.5)
  K.ColorPlano(pl, "peligro") igual("K.ColorPlano", pl, 0)
  K.SetIcono(ic, "ic-exito", "exito") igual("K.SetIcono", ic, 0.35)
  K.ColorTexto(tx, "acento") igual("K.ColorTexto", tx, 0.5)
  K.Repintar() igual("plano repintado", pl, 0) igual("icono repintado", ic, 0.35) igual("texto repintado", tx, 0.5)
  pl:SetAlpha(1) K.Repintar() igual("plano de vuelta", pl, 1)
  -- El de un color que ya trae su opacidad la sigue tomando de su color
  local velado = K.Plano(f, { 1, 1, 1, 0.4 }) igual("color con su opacidad", velado, 0.4)
  K.Repintar() igual("color con su opacidad, repintado", velado, 0.4)
  K.ColorPlano(velado, { 1, 1, 1, 0.7 }) igual("otro color con su opacidad", velado, 0.7)
end)
PASO("lo encontrado", function()
  REVISA(cuantas == 0, "opacidades que se pierden al repintar: " .. cuantas)
  local l = {}
  for s, n in pairs(OPACIDAD_PERDIDA) do l[#l + 1] = { s, n } end
  table.sort(l, function(a, b) return a[2] > b[2] end)
  for _, x in ipairs(l) do
    -- (lo que pasa por el Kit le devuelve su opacidad en el mismo momento; lo demas, no)
    REVISA(x[1]:find("Tokens.lua", 1, true), "pinta un color encima de una opacidad puesta a mano: " .. x[1])
  end
end)
PRUEBA_FIN()
