-- Prueba de la 1.8.0 (frente 3, el aspecto): la Lya nueva, su globo con colita y la flecha en dardo.
--
-- Toxic eligió el 16/12 (docs/notas-1.8.0/opciones/B.png y aspecto.md): Lya en ilustración lisa (B),
-- el globo con una colita hacia ella y la flecha de fábrica en «dardo con huella». Se revisa:
--   1. las hojas que carga el juego: 1024 x 1024, TGA de 32 bits (antes 1024 x 256, pixel art de 60 x 54);
--   2. cada cuadro de ORDEN (Lya.lua) cae dentro de la hoja, no está vacío y su orilla queda limpia
--      (el filtro lineal no toma pixeles del vecino); están las poses nuevas (feliz, triste, comer,
--      olfatear) y cada pose, al andar, solo pinta cuadros enteros de 120 x 108 dentro de la hoja;
--   3. el tamaño en pantalla es el de antes a 48, 64, 96 y 128, y con filtro LINEAR: ningún tamaño del
--      deslizador (48 a 96 de 4 en 4) da pixeles disparejos (con NEAREST, 12 de 13);
--   4. el globo lleva colita del lado de Lya y se voltea con ella; en Clásico WoW no;
--   5. la flecha de fábrica es el dardo con huella (teñido de lejos y de llegada, la huella fija) y la
--      cabeza de lobo se puede elegir;
--   6. el ratón sigue siendo del jugador.
PRUEBA_AREA("1.8.0 aspecto de Lya y la flecha")
PRUEBA_ENTRAR()
local B, N = AlfaBase, AlfaNucleo
local K = N.Kit
local Ly = NS_OF("Alfa_Lya")
local UI, Ce, ID = Ly.UI, Ly.Cerebro, Ly.ID
local dist = os.getenv("ALFA_DIST") or "dist"
local floor, abs = math.floor, math.abs

-- Una TGA sin comprimir de 32 bits: { w, h, alfa(x, y) } con (0, 0) arriba a la izquierda; nil si no está.
local function tga(ruta)
  local f = io.open(ruta, "rb")
  if not f then return nil end
  local d = f:read("*a")
  f:close()
  local tipo, bits = d:byte(3), d:byte(17)
  local w, h = d:byte(13) + d:byte(14) * 256, d:byte(15) + d:byte(16) * 256
  local arriba = floor((d:byte(18) or 0) / 32) % 2 == 1
  local base = 19 + d:byte(1)
  return {
    w = w, h = h, tipo = tipo, bits = bits,
    alfa = function(x, y)
      local fila = arriba and y or (h - 1 - y)
      return d:byte(base + (fila * w + x) * 4 + 3) or 0
    end,
  }
end
local MEDIA = dist .. "/Alfa_Lya/Media/"
local pelo, borde = tga(MEDIA .. "lya-cuerpo.tga"), tga(MEDIA .. "lya-cuerpo-borde.tga")

-- Lo visible de un rectángulo de texeles [x0, x1) x [y0, y1) y lo visible en su orilla (un texel).
local function visible(im, x0, y0, x1, y1, paso)
  local n = 0
  for y = y0, y1 - 1, paso or 1 do
    for x = x0, x1 - 1, paso or 1 do if im.alfa(x, y) > 0 then n = n + 1 end end
  end
  return n
end
local function orilla(im, x0, y0, x1, y1)
  local n = 0
  for x = x0, x1 - 1 do
    if im.alfa(x, y0) > 0 then n = n + 1 end
    if im.alfa(x, y1 - 1) > 0 then n = n + 1 end
  end
  for y = y0 + 1, y1 - 2 do
    if im.alfa(x0, y) > 0 then n = n + 1 end
    if im.alfa(x1 - 1, y) > 0 then n = n + 1 end
  end
  return n
end

PASO("1. las hojas que carga el juego", function()
  REVISA(pelo and borde, "no están las hojas de Lya en " .. MEDIA)
  if not (pelo and borde) then return end
  for nombre, im in pairs({ ["lya-cuerpo"] = pelo, ["lya-cuerpo-borde"] = borde }) do
    REVISA(im.w == 1024 and im.h == 1024, nombre .. ": la hoja es de " .. im.w .. " x " .. im.h .. " (la nueva, 1024 x 1024)")
    REVISA(im.tipo == 2 and im.bits == 32, nombre .. ": no es TGA sin comprimir de 32 bits")
  end
  for _, n in ipairs({ "lya-colita", "lya-colita-borde" }) do
    local c = tga(MEDIA .. n .. ".tga")
    REVISA(c and c.w == 64 and c.h == 32, n .. ": falta la textura de la colita (64 x 32)")
  end
  print(("PRUEBA: memoria de las hojas de Lya: %.1f MiB"):format(pelo.w * pelo.h * 4 * 2 / 1048576))
end)

-- ORDEN de Lya.lua (el armado): las celdas, en el orden de tools/lya_hd.py.
local ORDEN = {}
do
  local f = io.open(dist .. "/Alfa_Lya/Lya.lua", "rb")
  local t = f and f:read("*a") or ""
  if f then f:close() end
  local cuerpo = t:match("local ORDEN = {(.-)\n}") or ""
  for n in cuerpo:gmatch('"([^"]+)"') do ORDEN[#ORDEN + 1] = n end
end
local NUEVAS = { "feliz1", "feliz2", "feliz3", "triste1", "triste2", "triste1-parpadeo", "triste2-parpadeo",
  "comer1", "comer2", "comer3", "comer4", "olfatear1", "olfatear2", "olfatear3" }
-- La hoja nueva: cuadros de 120 x 108 que empiezan cada 128 texeles, 8 por fila.
local CW, CH, PASO_T, COLS = 120, 108, 128, 8

PASO("2. cada cuadro cae dentro de la hoja, entero y con la orilla limpia", function()
  REVISA(#ORDEN >= 39, "no se leyó ORDEN de Lya.lua")
  local hay = {}
  for _, n in ipairs(ORDEN) do hay[n] = true end
  local faltan = {}
  for _, n in ipairs(NUEVAS) do if not hay[n] then faltan[#faltan + 1] = n end end
  REVISA(#faltan == 0, "faltan las poses nuevas en ORDEN: " .. table.concat(faltan, ", "))
  if not (pelo and borde) or pelo.h < 1024 then return end
  local vacios, sucios, fuera = {}, {}, {}
  for i, n in ipairs(ORDEN) do
    local x0, y0 = ((i - 1) % COLS) * PASO_T, floor((i - 1) / COLS) * PASO_T
    if x0 + CW > pelo.w or y0 + CH > pelo.h then
      fuera[#fuera + 1] = n
    else
      if visible(pelo, x0, y0, x0 + CW, y0 + CH, 3) < 200 then vacios[#vacios + 1] = n end
      if orilla(pelo, x0, y0, x0 + CW, y0 + CH) + orilla(borde, x0, y0, x0 + CW, y0 + CH) > 0 then sucios[#sucios + 1] = n end
    end
  end
  REVISA(#fuera == 0, "cuadros fuera de la hoja: " .. table.concat(fuera, ", "))
  REVISA(#vacios == 0, "cuadros vacíos: " .. table.concat(vacios, ", "))
  REVISA(#sucios == 0, "cuadros que tocan su orilla (el filtro tomaría al vecino): " .. table.concat(sucios, ", "))
  -- Lo que no es de ningún cuadro (el margen entre ellos) queda vacío.
  local margen = 0
  for i = 0, #ORDEN - 1 do
    local x0, y0 = (i % COLS) * PASO_T, floor(i / COLS) * PASO_T
    margen = margen + visible(pelo, x0 + CW, y0, x0 + PASO_T, y0 + PASO_T, 2) + visible(pelo, x0, y0 + CH, x0 + CW, y0 + PASO_T, 2)
  end
  REVISA(margen == 0, "hay dibujo en el margen entre cuadros: " .. margen)
  print("PRUEBA: " .. #ORDEN .. " cuadros en la hoja (antes 39)")
end)

-- Lya a la vista, y sus cuadros a mano: un reloj de animación de mentira que avisa con OnLoop cuando se
-- le pide (así cada cuadro de cada pose sale, sin que los temporizadores del banco terminen la pose).
Ce.Activa = function() return true end
UI.Aplicar()
local f = UI.Frame()
local alLoop
local grupo = {
  CreateAnimation = function() return { SetDuration = function() end } end,
  SetLooping = function() end,
  SetScript = function(_, s, fn) if s == "OnLoop" then alLoop = fn end end,
  Play = function() end, Stop = function() end,
  IsPlaying = function() return true end,
}

PASO("2b. cada pose, al andar, pinta cuadros enteros dentro de la hoja", function()
  REVISA(f and f:IsShown(), "Lya no está a la vista")
  if not f then return end
  REVISA(f.Pelo._filtro ~= "NEAREST" and f.Borde._filtro ~= "NEAREST",
    "Lya se dibuja con NEAREST: a casi todos los tamaños, pixeles disparejos")
  local tamCelda = true
  CON(f, { CreateAnimationGroup = function() return grupo end }, function()
    if UI.OlvidarReloj then UI.OlvidarReloj() end
    local malas, vistas, sinPose = {}, {}, {}
    for _, pose in ipairs({ "quieta", "atenta", "sentada", "pedir", "correr", "cola", "dormir", "aullar", "saltar",
      "estirarse", "feliz", "triste", "comer", "olfatear" }) do
      local ok = UI.Pose(pose, 60)
      if not ok or (pose ~= "quieta" and UI.PoseAhora() ~= pose) then sinPose[#sinPose + 1] = pose end
      for _ = 1, 12 do
        local tc = rawget(f.Pelo, "_tc4")
        if tc then
          local l, r, t, b = tc[1], tc[2], tc[3], tc[4]
          local x0, x1 = math.min(l, r) * 1024, math.max(l, r) * 1024
          local y0, y1 = t * (pelo and pelo.h or 1024), b * (pelo and pelo.h or 1024)
          local clave = floor(x0 + 0.5) .. "," .. floor(y0 + 0.5)
          if not vistas[clave] then
            vistas[clave] = pose
            if l < 0 or r < 0 or t < 0 or b < 0 or l > 1 or r > 1 or t > 1 or b > 1 then
              malas[#malas + 1] = pose .. " (fuera de la hoja)"
            elseif abs(x0 - floor(x0 + 0.5)) > 1e-6 or abs(y0 - floor(y0 + 0.5)) > 1e-6 then
              malas[#malas + 1] = pose .. " (entre texeles)"
            elseif pelo and visible(pelo, floor(x0 + 0.5), floor(y0 + 0.5), floor(x1 + 0.5), floor(y1 + 0.5), 3) < 200 then
              malas[#malas + 1] = pose .. " (vacío)"
            end
            if floor(x1 - x0 + 0.5) ~= CW or floor(y1 - y0 + 0.5) ~= CH then tamCelda = false end
          end
        end
        if alLoop then alLoop() end
      end
    end
    UI.Pose("quieta")
    local n = 0
    for _ in pairs(vistas) do n = n + 1 end
    print("PRUEBA: " .. n .. " cuadros distintos al andar las 14 poses")
    REVISA(#sinPose == 0, "poses que no se pueden poner: " .. table.concat(sinPose, ", "))
    REVISA(#malas == 0, "cuadros mal tomados: " .. table.concat(malas, ", "))
    REVISA(alLoop ~= nil, "los cuadros no los pasó la animación")
  end)
  REVISA(tamCelda, "los cuadros no son de 120 x 108 texeles (el doble de detalle)")
  if UI.OlvidarReloj then UI.OlvidarReloj() end
end)

PASO("3. el tamaño en pantalla es el de antes, sin pixeles disparejos", function()
  if not f then return end
  for _, t in ipairs({ 48, 64, 96, 128 }) do
    N.Set(ID, "tamano", t)
    UI.Aplicar()
    local w, h = f:GetSize()
    local ew, eh = floor(60 * t / 64 + 0.5), floor(54 * t / 64 + 0.5)
    REVISA(w == ew and h == eh, ("a tamaño %d Lya mide %s x %s (antes %d x %d)"):format(t, tostring(w), tostring(h), ew, eh))
  end
  -- Pixeles disparejos: con NEAREST, cada tamaño del deslizador cuyo pixel del dibujo no es un número
  -- entero de pixeles de la pantalla; con LINEAR, ninguno.
  local disparejos = 0
  for t = 48, 96, 4 do
    N.Set(ID, "tamano", t)
    UI.Aplicar()
    if f.Pelo._filtro == "NEAREST" and (t % 64) ~= 0 then disparejos = disparejos + 1 end
  end
  print("PRUEBA: tamaños con pixeles disparejos: " .. disparejos .. " de 13")
  REVISA(disparejos == 0, disparejos .. " de 13 tamaños con pixeles disparejos")
  N.Set(ID, "tamano", 64)
  UI.Aplicar()
end)

PASO("4. el globo lleva colita del lado de Lya y se voltea con ella", function()
  if not f then return end
  REVISA(type(UI.Colita) == "function", "no hay UI.Colita (el globo sin colita)")
  local function hablar() UI.Callar(true) UI.Hablar({ texto = "Prueba de la colita.", pedido = true }) end
  local function lado(pos)
    N.Set(ID, "pos", pos)
    UI.Aplicar()
    hablar()
    return UI.Colita and UI.Colita()
  end
  -- A la izquierda de la pantalla mira a la derecha: el globo a su derecha, la colita a la izquierda.
  local a = lado({ "BOTTOMLEFT", 200, 150 })
  local g = UI.Globo()
  REVISA(a == "izquierda", "con Lya a la izquierda, la colita no sale a la izquierda: " .. tostring(a))
  if a and g and g.Colita then
    local p, rel, rp = g.Colita:GetPoint(1)
    REVISA(p == "TOPLEFT" and rel == g and rp == "BOTTOMLEFT", "la colita no cuelga del borde de abajo, a la izquierda")
    local tc = rawget(g.Colita, "_tc4")
    REVISA(tc and tc[1] == 0 and tc[2] == 1, "a la izquierda la colita salió volteada")
    local gl = g:GetLeft()
    REVISA(gl and f:GetLeft() and gl >= f:GetLeft() + f:GetWidth() / 2, "el globo no quedó del lado al que mira")
  end
  -- A la derecha mira a la izquierda: todo al espejo.
  local b = lado({ "BOTTOMRIGHT", -330, 150 })
  REVISA(b == "derecha", "con Lya a la derecha, la colita no se volteó: " .. tostring(b))
  if b and g and g.Colita then
    local p, rel, rp = g.Colita:GetPoint(1)
    REVISA(p == "TOPRIGHT" and rel == g and rp == "BOTTOMRIGHT", "volteada, la colita no cuelga del borde de abajo, a la derecha")
    local tc = rawget(g.Colita, "_tc4")
    REVISA(tc and tc[1] == 1 and tc[2] == 0, "a la derecha la colita no se volteó")
    REVISA(g.ColitaBorde:IsShown() and g.Colita:IsShown(), "la colita o su orilla no se ven")
  end
  -- En Clásico WoW el globo es el marco del juego: sin colita.
  CON(K, { Clasico = function() return true end }, function()
    UI.Acomodar()
    REVISA(UI.Colita and UI.Colita() == nil, "en Clásico WoW salió la colita")
  end)
  UI.Acomodar()
  -- La colita no toma el ratón (son texturas del globo, que solo «ve» el ratón).
  REVISA(g and not (g.IsMouseClickEnabled and g:IsMouseClickEnabled()), "el globo se quedó con el clic")
  UI.Callar(true)
  N.Set(ID, "pos", nil)
  UI.Aplicar()
end)

PASO("4b. lo que hace con el cuerpo usa las poses nuevas", function()
  if not f then return end
  local F, L = Ly.FRASES or {}, Ly.L
  -- La frase (categoría y número de Frases.lua) que lleva esa acción entre asteriscos.
  local function frase(accion)
    for cat, lista in pairs(F) do
      if type(lista) == "table" then
        for i, s in ipairs(lista) do
          if type(s) == "string" and s:find("*" .. accion .. "*", 1, true) then return cat .. i, s end
        end
      end
    end
  end
  local saltos = 0
  local saltar = UI.Saltar
  UI.Saltar = function(...) saltos = saltos + 1 return saltar(...) end
  for accion, pose in pairs({ ["la devora en un segundo"] = "comer", ["olfatea el suelo"] = "olfatear",
    ["mueve la cola a toda velocidad"] = "feliz", ["mueve la cola"] = "feliz" }) do
    local id, s = frase(accion)
    if REVISA(id, "no hay frase con *" .. accion .. "*") then
      UI.Callar(true)
      saltos = 0
      -- (como DarSalchicha en Momentos.lua: con su salto)
      Ce.Decir({ id = id, texto = L[s], pedido = true, salto = pose == "comer" or nil })
      REVISA(UI.PoseAhora() == pose, "*" .. accion .. "*: la pose es " .. tostring(UI.PoseAhora()) .. ", no " .. pose)
      if pose == "comer" then REVISA(saltos == 0, "comiéndose la salchicha, brincó") end
    end
  end
  UI.Saltar = saltar
  UI.Callar(true)
end)

PASO("5. la flecha de fábrica es el dardo con huella; la cabeza de lobo, a elegir", function()
  local V = N.Viaje
  local Arrow = V and V.Flecha and V.Flecha()
  REVISA(Arrow ~= nil, "no hay flecha")
  if not Arrow then return end
  REVISA(Arrow.StyleFor("skin") == "dardo", "la flecha de fábrica no es el dardo: " .. tostring(Arrow.StyleFor("skin")))
  REVISA(Arrow.StyleFor("lobo") == "lobo" and Arrow.StyleFor("dardo") == "dardo", "lobo o dardo no son estilos")
  CON(K, { ClavePiel = function() return "classic" end }, function()
    REVISA(Arrow.StyleFor("skin") == "dardo", "en Clásico WoW la de fábrica no es el dardo")
  end)
  -- En Ajustes > Aspecto > Flecha se elige: «Dardo con huella» y «Cabeza de lobo».
  local O = rawget(_G, "Alfa") and Alfa.Options
  local opciones = {}
  for _, pag in ipairs(O and O.paginas or (B.Paginas and B.Paginas()) or {}) do
    for _, c in ipairs(pag.controls or {}) do
      if c.key == "nav.arrowStyle" then for _, ch in ipairs(c.choices or {}) do opciones[ch.value] = ch.label end end
    end
  end
  if next(opciones) == nil then
    -- (las páginas registradas, por el archivo armado: el desplegable tal cual)
    local fh = io.open(dist .. "/Alfa/UI/Options.lua", "rb")
    local t = fh and fh:read("*a") or ""
    if fh then fh:close() end
    local linea = t:match('key = "nav.arrowStyle".-} } }') or ""
    for v, l in linea:gmatch('value = "([^"]+)", label = T%("([^"]+)"%)') do opciones[v] = l end
  end
  REVISA(opciones.dardo == "Dardo con huella", "el desplegable no ofrece «Dardo con huella»")
  REVISA(opciones.lobo == "Cabeza de lobo", "la cabeza de lobo no se puede elegir con su nombre: " .. tostring(opciones.lobo))
  REVISA(opciones.skin ~= nil, "se perdió «La del aspecto»")

  -- De camino: solo las dos piezas del dardo, giradas; teñido de lejos con el color de la flecha y, al
  -- acercarse, con el de llegada; la huella (lo fijo) sin teñir.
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
  local rotar = METODOS.SetRotation
  METODOS.SetRotation = function(self, a) self._rot = a end
  local estado, lejos = "travel", 600
  local destino = { map = 1411, x = 50, y = 50, label = "Habla con Gornek", kind = "goto" }
  CON(V, {
    Muestra = function() return estado, lejos, 0.5, 0, 0, false end,
    EstadoOculto = function() return false end,
    DestinoActual = function() return destino end,
    Seguimiento = function() return nil end,
    Piso = function() return nil end,
  }, function()
    CON(B.Cliente, { Orientacion = function() return 0 end }, function()
      B.PonerAjuste("nav.arrow", true)
      B.PonerAjuste("nav.arrowStyle", "skin")
      local fr = Arrow.frame
      local function cuadros(n, dt) for _ = 1, n do FIRE(fr, "OnUpdate", dt or 0.016) end end
      Arrow:OnTarget(destino)
      Arrow:Refresh()
      cuadros(3)
      local d, h = Arrow.lyaDart, Arrow.lyaDartPaw
      REVISA(Arrow.GetStyle() == "dardo", "de fábrica la flecha no quedó en dardo: " .. tostring(Arrow.GetStyle()))
      REVISA(d and h and d:IsShown() and h:IsShown(), "el dardo o su huella no se ven")
      REVISA(not Arrow.wolf:IsShown() and not Arrow.wolfEdge:IsShown() and not Arrow.body:IsShown(), "se ven piezas de otro estilo")
      if d and h then
        REVISA(tostring(d._tex):find("dardo%-lya$") and tostring(h._tex):find("dardo%-lya%-huella$"), "el dardo no usa sus texturas")
        REVISA(d._rot and abs(d._rot - 0.5) < 1e-3 and h._rot and abs(h._rot - 0.5) < 1e-3, "el dardo no giró al rumbo")
        local ar, ag, ab = Arrow.RGB("arrow")
        local v = rawget(d, "_vt") or rawget(d, "_vc")
        REVISA(v and abs(v[1] - ar) < 0.02 and abs(v[2] - ag) < 0.02, "de lejos el dardo no lleva el color de la flecha")
        local hv = rawget(h, "_vt") or rawget(h, "_vc")
        REVISA(hv == nil or (hv[1] == 1 and hv[2] == 1 and hv[3] == 1), "la huella se tiñó (va negra, fija)")
        lejos = 5
        cuadros(6, 0.05)
        local cr, cg = Arrow.RGB("arrowNear")
        v = rawget(d, "_vt") or rawget(d, "_vc")
        REVISA(v and abs(v[1] - cr) < 0.03 and abs(v[2] - cg) < 0.03, "de cerca el dardo no toma el color de llegada")
        -- Al llegar el dardo se va (la placa de llegada de Alfa toma su lugar).
        estado = "arrived"
        cuadros(4, 0.05)
        REVISA(Arrow.GetMode() == "arrived" and not d:IsShown() and not h:IsShown(), "al llegar, el dardo sigue a la vista")
      end
      -- La cabeza de lobo sigue siendo elegible.
      estado, lejos = "travel", 600
      B.PonerAjuste("nav.arrowStyle", "lobo")
      Arrow:OnTarget(destino)
      Arrow:Refresh()
      cuadros(3)
      REVISA(Arrow.GetStyle() == "lobo" and Arrow.wolf:IsShown() and not (d and d:IsShown()), "elegir la cabeza de lobo no la pone")
      B.PonerAjuste("nav.arrowStyle", nil)
    end)
  end)
  METODOS.SetRotation = rotar
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("6. el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
