-- Prueba de la 1.5.0 (oleada 3, B5): el núcleo de la flecha, escrito de cero.
--
-- Toxic: «Alfa independiente: sin Polestar». Las piezas del disco, los
-- estilos, el giro suavizado, los modos, la muestra del mundo y el arrastre de
-- motor/Alfa/Nav/Arrow.lua ya no vienen del Arrow.lua de Polestar. Se revisa
-- que la flecha se vea y se mueva igual:
--   1. el giro (Arrow.Acercar): un muelle con tope de giro, por el camino corto;
--   2. la hoja 3D: el cuadro de cada rumbo y sus coordenadas;
--   3. cada estilo enseña solo sus piezas de camino y gira solo esas;
--   4. los modos: llegar (aro, huella del lobo, aro de las pieles), otro
--      continente y sin posición (sin disco, el ratón en los renglones), un tramo;
--   5. girar la cámara mueve la flecha en el acto; un rumbo nuevo, con calma;
--   6. arrastrar guarda el lugar; con ui.lockHud no se mueve; un clic sin
--      arrastre va al siguiente lugar;
--   7. el reloj de arena: quieto y luego media vuelta suave; apaga lo demás;
--   8. trescientos cuadros girando no dejan basura;
--   9. el archivo ya no lee nada del motor (ns.*) ni trae los textos de Polestar.
PRUEBA_AREA("1.5.0 núcleo de la flecha")
PRUEBA_ENTRAR()
local B, N = AlfaBase, AlfaNucleo
local V = N.Viaje
local Arrow = V and V.Flecha and V.Flecha()
local pi, TAU = math.pi, 2 * math.pi
local function cerca(a, b, tol) return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (tol or 1e-6) end

PASO("0. el núcleo propio está", function()
  REVISA(Arrow ~= nil, "no hay flecha (N.Viaje.Flecha)")
  REVISA(Arrow and type(Arrow.Acercar) == "function", "falta el giro propio (Arrow.Acercar)")
  REVISA(Arrow and type(Arrow.GIRO) == "table" and Arrow.GIRO.rigidez == 12 and Arrow.GIRO.tope == 3.5,
    "el muelle del giro no es el de siempre (Arrow.GIRO: rigidez 12, tope 3.5)")
end)
if not (Arrow and Arrow.Acercar and Arrow.GIRO) then
  PRUEBA_FIN("150_o3b_flecha")
  return
end

-- Las rotaciones quedan anotadas (el banco no las guarda).
local METODOS = (function()
  local mt = getmetatable(Arrow.wolf)
  local i = 1
  while true do
    local n, v = debug.getupvalue(mt.__index, i)
    if not n then return {} end
    if n == "Frame" then return v end
    i = i + 1
  end
end)()
METODOS.SetRotation = function(self, a) self._rot = a end

PASO("1. el giro: muelle con tope, por el camino corto", function()
  local Ac = Arrow.Acercar
  -- Lejos: manda el tope (3.5 rad/s).
  REVISA(cerca(Ac(0, 1, 0.016), 3.5 * 0.016), "lejos, el giro no lo limita el tope: " .. tostring(Ac(0, 1, 0.016)))
  -- Cerca: el muelle (lo que falta por 1 - e^(-12 dt)).
  local esperado = 0.01 * (1 - math.exp(-12 * 0.016))
  REVISA(cerca(Ac(0, 0.01, 0.016), esperado), "cerca, el muelle no cierra lo de siempre: " .. tostring(Ac(0, 0.01, 0.016)))
  -- Nada que girar: el mismo.
  REVISA(Ac(0.5, 0.5, 0.016) == 0.5, "sin nada que girar, el rumbo cambió")
  -- De 3 a -3 se va por el corto (cruzando pi), no da la vuelta entera.
  local r = Ac(3, -3, 0.016)
  REVISA(r > 3 or r < -3, "de 3 a -3 dio la vuelta larga: " .. tostring(r))
  -- Siempre en (-pi, pi].
  for _, x in ipairs({ Ac(3.1, -3.1, 0.5), Ac(-3.1, 3.1, 0.5), Ac(0, 6, 1) }) do
    REVISA(x > -pi - 1e-9 and x <= pi + 1e-9, "el rumbo salió de (-pi, pi]: " .. tostring(x))
  end
end)

PASO("2. la hoja 3D", function()
  REVISA(Arrow.Hoja(0) == 0 and Arrow.Hoja(TAU - 0.001) == 0, "el rumbo 0 no es el cuadro 0")
  REVISA(Arrow.Hoja(pi) == 50, "media vuelta no es el cuadro 50: " .. tostring(Arrow.Hoja(pi)))
  REVISA(Arrow.Hoja(-pi / 2) == 75, "-90° no es el cuadro 75: " .. tostring(Arrow.Hoja(-pi / 2)))
  REVISA(Arrow.Hoja(TAU / 100 * 0.49) == 0 and Arrow.Hoja(TAU / 100 * 0.51) == 1, "el cuadro no se redondea al más cercano")
  local l, r, t, b = Arrow.HojaCoords(0)
  REVISA(l == 0 and t == 0 and cerca(r, 102 / 1024) and cerca(b, 102 / 1024), "el cuadro 0 no está arriba a la izquierda")
  l, r, t, b = Arrow.HojaCoords(99)
  REVISA(cerca(l, 9 * 102 / 1024) and cerca(t, 9 * 102 / 1024) and cerca(r, 10 * 102 / 1024), "el cuadro 99 no está abajo a la derecha")
  l, r, t, b = Arrow.HojaCoords(23)
  REVISA(cerca(l, 3 * 102 / 1024) and cerca(t, 2 * 102 / 1024), "el cuadro 23 no es la columna 3, fila 2")
end)

-- El mundo, a mano: un destino, la muestra y tu orientación.
local estado, dist, angulo, cara = "travel", 600, 0.5, 0
local destino = { map = 1411, x = 50, y = 50, label = "Habla con Gornek", kind = "goto" }
local otros = 0
CON(V, {
  Muestra = function() return estado, dist, angulo, 0, 0, false end,
  EstadoOculto = function() return false end,
  DestinoActual = function() return destino end,
  Seguimiento = function() return nil end,
  Piso = function() return nil end,
  OtroPunto = function() otros = otros + 1 return true end,
}, function()
  CON(B.Cliente, { Orientacion = function() return cara end }, function()
    B.PonerAjuste("nav.arrow", true)
    local fr = Arrow.frame
    local function cuadros(n, dt) for _ = 1, n do FIRE(fr, "OnUpdate", dt or 0.016) end end
    local function entrar(est)
      B.PonerAjuste("nav.arrowStyle", est)
      estado, dist, angulo, cara = "travel", 600, 0.5, 0
      Arrow:OnTarget(destino)
      Arrow:Refresh()
      cuadros(3)
    end
    local PIEZAS = { "wolf", "wolfEdge", "body", "facet", "glow", "sheet", "sheetSpec", "dart", "dartEdge" }
    local SUYAS = {
      lobo = { wolf = true, wolfEdge = true }, flat = { body = true, facet = true, glow = true },
      ["3d"] = { sheet = true, sheetSpec = true }, halo = { dart = true, dartEdge = true }, hearth = { dart = true, dartEdge = true },
    }

    PASO("3. cada estilo, sus piezas", function()
      for est, suyas in pairs(SUYAS) do
        entrar(est)
        REVISA(Arrow.GetStyle() == est and Arrow.GetMode() == "travel", est .. ": no quedó de camino con su estilo")
        for _, k in ipairs(PIEZAS) do
          REVISA(Arrow[k]:IsShown() == (suyas[k] == true), est .. ": la pieza " .. k .. (suyas[k] and " no se ve" or " se ve de más"))
        end
        if est == "3d" then
          REVISA(Arrow.GetFrame() == Arrow.Hoja(0.5), "3d: el cuadro de la hoja no es el del rumbo")
          REVISA(Arrow.sheet._tc4 and cerca(Arrow.sheet._tc4[1], select(1, Arrow.HojaCoords(Arrow.Hoja(0.5)))), "3d: la hoja no tomó las coordenadas del cuadro")
        else
          REVISA(Arrow.GetFrame() == nil, est .. ": dice un cuadro de hoja sin ser 3d")
          for k in pairs(suyas) do REVISA(cerca(Arrow[k]._rot, 0.5, 1e-3), est .. ": " .. k .. " no giró al rumbo") end
        end
      end
      -- Los dardos de piel toman el color de llegada a 40 m (el de Hearth lejos es su oro).
      entrar("hearth")
      REVISA(tostring(Arrow.dart._tex):find("dart%-gold") ~= nil, "hearth lejos: el dardo no es el de oro")
      dist = 30
      cuadros(4, 0.05)
      REVISA(tostring(Arrow.dart._tex):find("dart%-gold") == nil, "hearth a 30 yd: el dardo sigue de oro")
      REVISA(Arrow.StyleFor("raro") == "3d" and Arrow.StyleFor("halo") == "halo", "StyleFor no da el estilo de siempre")
    end)

    PASO("4. los modos", function()
      entrar("lobo")
      estado = "arrived"
      cuadros(4, 0.05)
      REVISA(Arrow.GetMode() == "arrived", "no llegó")
      REVISA(not Arrow.wolf:IsShown() and Arrow.dial:IsShown(), "al llegar el lobo sigue o el disco se fue")
      entrar("halo")
      estado = "search"
      cuadros(4, 0.05)
      REVISA(Arrow.GetMode() == "search" and not Arrow.dart:IsShown(), "halo: buscando, el dardo sigue a la vista")
      REVISA(not Arrow.wolfPaw:IsShown(), "halo: la huella del lobo salió con otra piel")
      for _, m in ipairs({ "far", "nopos" }) do
        estado = m
        cuadros(4, 0.05)
        REVISA(Arrow.GetMode() == m, "no entró al modo " .. m)
        REVISA(not Arrow.dial:IsShown(), m .. ": el disco se quedó")
      end
      REVISA(Arrow.distText:GetText() == V._p.T("Aquí no hay posición"), "sin posición no lo dice: " .. tostring(Arrow.distText:GetText()))
      estado = "travel"
      cuadros(4, 0.05)
      REVISA(Arrow.GetMode() == "travel" and Arrow.dart:IsShown(), "de vuelta de camino, el dardo no volvió")
    end)

    PASO("5. la cámara en el acto, el rumbo con calma", function()
      entrar("lobo")
      cara = 1
      cuadros(1)
      REVISA(cerca(Arrow.GetAngle(), 0.5 - 1, 1e-3), "girar la cámara no movió la flecha en el acto: " .. tostring(Arrow.GetAngle()))
      cara = 0
      cuadros(2)
      angulo = 2.8
      cuadros(4, 0.05) -- la muestra toma el rumbo nuevo
      local antes = Arrow.GetAngle()
      cuadros(1, 0.016)
      local paso = Arrow.GetAngle() - antes
      REVISA(paso > 0 and paso <= 3.5 * 0.016 + 1e-6, "un rumbo nuevo no se acerca con calma: " .. tostring(paso))
      cuadros(200, 0.016)
      REVISA(cerca(Arrow.GetAngle(), 2.8, 1e-3), "el giro no llegó al rumbo: " .. tostring(Arrow.GetAngle()))
    end)

    PASO("6. arrastrar, bloquear y el clic", function()
      B.PonerAjuste("ui.lockHud", false)
      FIRE(fr, "OnMouseDown", "LeftButton")
      FIRE(fr, "OnDragStart")
      fr:ClearAllPoints()
      fr:SetPoint("CENTER", UIParent, "CENTER", 33, -44)
      FIRE(fr, "OnDragStop")
      local p = B.Ajuste("nav.arrowPos")
      REVISA(type(p) == "table" and p.point == "CENTER" and p.x == 33 and p.y == -44, "arrastrar no guardó el lugar")
      local n = otros
      FIRE(fr, "OnMouseUp", "LeftButton")
      REVISA(otros == n, "soltar un arrastre contó como clic")
      FIRE(fr, "OnMouseDown", "LeftButton")
      FIRE(fr, "OnMouseUp", "LeftButton")
      REVISA(otros == n + 1, "un clic sin arrastre no fue al siguiente lugar")
      B.PonerAjuste("ui.lockHud", true)
      B.PonerAjuste("nav.arrowPos", nil)
      FIRE(fr, "OnDragStart")
      FIRE(fr, "OnDragStop")
      REVISA(B.Ajuste("nav.arrowPos") == nil, "con ui.lockHud y sin Mayús, la flecha se movió")
      B.PonerAjuste("ui.lockHud", false)
      local pt, rel, rp, x, y = fr:GetPoint(1)
      REVISA(pt == "TOP" and rp == "TOP" and y == -140, "sin lugar guardado, la flecha no volvió arriba al centro")
    end)

    PASO("7. el reloj de arena", function()
      Arrow.SetBusy(true)
      REVISA(Arrow.IsBusy() and Arrow.dial:GetAlpha() == 0 and Arrow.distText:GetAlpha() == 0, "con el reloj, el disco o la distancia siguen")
      FIRE(Arrow.glass, "OnUpdate", 0.3)
      REVISA((Arrow.glassBody._rot or 0) == 0, "el reloj giró antes de tiempo")
      FIRE(Arrow.glass, "OnUpdate", 0.35) -- 0.65 s: la mitad del volteo
      REVISA(cerca(Arrow.glassBody._rot, pi / 2, 1e-6) and cerca(Arrow.glassSand._rot, pi / 2, 1e-6), "a la mitad del volteo no va en media vuelta: " .. tostring(Arrow.glassBody._rot))
      FIRE(Arrow.glass, "OnUpdate", 0.199)
      REVISA(Arrow.glassBody._rot > pi * 0.99, "al final del volteo no llegó a la vuelta")
      Arrow.SetBusy(false)
      REVISA(not Arrow.IsBusy() and Arrow.dial:GetAlpha() == 1, "sin el reloj, el disco no volvió")
    end)

    PASO("8. girar no deja basura", function()
      -- El giro y la hoja mismos: nada.
      collectgarbage("collect") collectgarbage("stop")
      local antes = collectgarbage("count")
      local r = 0
      for i = 1, 5000 do r = Arrow.Acercar(r, math.sin(i), 0.016) + Arrow.Hoja(r) * 0 end
      local kb = collectgarbage("count") - antes
      collectgarbage("restart")
      REVISA(kb < 0.5, ("5000 giros dejaron %.1f KB"):format(kb))
      -- 300 cuadros girando la cámara contra 300 quietos (lo que deja el banco
      -- mismo es igual en los dos): girar no suma.
      entrar("lobo")
      local function medir(mover)
        collectgarbage("collect") collectgarbage("stop")
        local a = collectgarbage("count")
        for i = 1, 300 do
          if mover then cara = math.sin(i / 20) end
          FIRE(fr, "OnUpdate", 0.016)
        end
        local d = collectgarbage("count") - a
        collectgarbage("restart")
        return d
      end
      local quieta, girando = medir(false), medir(true)
      REVISA(girando - quieta < 2, ("girar 300 cuadros dejó %.1f KB más que quieta"):format(girando - quieta))
    end)
  end)
end)

PASO("9. sin el motor ni los textos de Polestar", function()
  local f = io and io.open and io.open("motor/Alfa/Nav/Arrow.lua", "rb")
  if not f then return end -- (el banco corre desde otra carpeta: no hay archivo que leer)
  local src = f:read("*a")
  f:close()
  REVISA(not src:find("[^%w_]ns%."), "Arrow.lua todavía lee el motor (ns.)")
  for _, viejo in ipairs({ "Colour comes from Theme", "Sprite sheet layout", "rotation stiffness", "Only the dial takes the mouse" }) do
    REVISA(not src:find(viejo, 1, true), "Arrow.lua todavía trae un comentario de Polestar: " .. viejo)
  end
end)

PRUEBA_FIN("150_o3b_flecha")
