-- Prueba de la 1.8.1 (equipo Lya): sus dos poses nuevas, bostezo y rascarse.
--
-- Toxic las aprobó en la hoja (docs/notas-1.8.1/lya-poses/hoja.png y lya.md). Se revisa:
--   1. las hojas del juego traen los 8 cuadros nuevos al final de ORDEN (61 de 64 celdas), enteros y con
--      la orilla limpia, y las 53 de antes siguen donde estaban;
--   2. cada pose pasa todos sus cuadros (solo los suyos), una vez, a su ritmo, y vuelve a lo de antes;
--   3. el freno: cada una sale como mucho una vez cada 10 minutos;
--   4. entre globos, rascarse es de las del momento (con su freno, y nunca con «Menos movimiento»);
--   5. bosteza si llevas 2 minutos sin moverte, fuera de combate, vivo, y ella sin hablar ni dormida;
--   6. su voz: *bosteza* bosteza y *se rasca la oreja* se rasca; con el freno puesto, la de antes
--      (estirarse y sentada);
--   7. el ratón sigue siendo del jugador.
PRUEBA_AREA("1.8.1 poses de Lya")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Ly = NS_OF("Alfa_Lya")
local UI, Ce = Ly.UI, Ly.Cerebro
local dist = os.getenv("ALFA_DIST") or "dist"
local floor = math.floor

local NUEVAS = { "bostezo1", "bostezo2", "bostezo3", "bostezo4", "rascarse1", "rascarse2", "rascarse3", "rascarse4" }
local CW, CH, PASO_T, COLS = 120, 108, 128, 8
-- El reloj del juego (GetTime) sin correr nada: para el freno de 10 minutos.
local function pasar(s) NOW = NOW + s end

-- Una TGA sin comprimir de 32 bits: { w, h, alfa(x, y) } con (0, 0) arriba a la izquierda; nil si no está.
local function tga(ruta)
  local fh = io.open(ruta, "rb")
  if not fh then return nil end
  local d = fh:read("*a")
  fh:close()
  local w, h = d:byte(13) + d:byte(14) * 256, d:byte(15) + d:byte(16) * 256
  local arriba = floor((d:byte(18) or 0) / 32) % 2 == 1
  local base = 19 + d:byte(1)
  return {
    w = w, h = h,
    alfa = function(x, y)
      local fila = arriba and y or (h - 1 - y)
      return d:byte(base + (fila * w + x) * 4 + 3) or 0
    end,
  }
end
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

-- ORDEN de Lya.lua (el armado).
local ORDEN = {}
do
  local fh = io.open(dist .. "/Alfa_Lya/Lya.lua", "rb")
  local t = fh and fh:read("*a") or ""
  if fh then fh:close() end
  local cuerpo = t:match("local ORDEN = {(.-)\n}") or ""
  for n in cuerpo:gmatch('"([^"]+)"') do ORDEN[#ORDEN + 1] = n end
end

PASO("1. los 8 cuadros nuevos, al final de la hoja, enteros y con la orilla limpia", function()
  REVISA(#ORDEN >= 53, "no se leyó ORDEN de Lya.lua")
  REVISA(ORDEN[53] == "olfatear3", "las 53 de antes no siguen en su lugar (la 53 es " .. tostring(ORDEN[53]) .. ")")
  local mal = {}
  for i, n in ipairs(NUEVAS) do if ORDEN[53 + i] ~= n then mal[#mal + 1] = n end end
  REVISA(#mal == 0, "no están en ORDEN, después de olfatear3: " .. table.concat(mal, ", "))
  REVISA(#ORDEN <= 64, "ORDEN pide " .. #ORDEN .. " celdas y la hoja tiene 64")
  local MEDIA = dist .. "/Alfa_Lya/Media/"
  local pelo, borde = tga(MEDIA .. "lya-cuerpo.tga"), tga(MEDIA .. "lya-cuerpo-borde.tga")
  REVISA(pelo and borde and pelo.w == 1024 and pelo.h == 1024 and borde.w == 1024 and borde.h == 1024,
    "las hojas de Lya no son de 1024 x 1024 (siguen en 8 MiB)")
  if not (pelo and borde and pelo.h == 1024) then return end
  local vacios, sucios = {}, {}
  for i = 54, math.min(#ORDEN, 64) do
    local x0, y0 = ((i - 1) % COLS) * PASO_T, floor((i - 1) / COLS) * PASO_T
    if visible(pelo, x0, y0, x0 + CW, y0 + CH, 3) < 200 or visible(borde, x0, y0, x0 + CW, y0 + CH, 3) < 20 then
      vacios[#vacios + 1] = ORDEN[i]
    end
    if orilla(pelo, x0, y0, x0 + CW, y0 + CH) + orilla(borde, x0, y0, x0 + CW, y0 + CH) > 0 then sucios[#sucios + 1] = ORDEN[i] end
  end
  REVISA(#vacios == 0, "cuadros nuevos vacíos en la hoja (no se regeneró con tools/lya_hd.py --juego): " .. table.concat(vacios, ", "))
  REVISA(#sucios == 0, "cuadros nuevos que tocan su orilla: " .. table.concat(sucios, ", "))
  print("PRUEBA: " .. #ORDEN .. " cuadros en la hoja de 64 (antes 53)")
end)

-- Lya a la vista y con su latido (Ce.Aplicar lo arranca al aparecer).
Ce.Activa = function() return true end
local f = UI.Frame()
if f then f:Hide() end
Ce.Aplicar()
f = UI.Frame()

-- Un reloj de animación de mentira que avisa con OnLoop cuando se le pide (como en prueba_180_lya_aspecto).
local alLoop, duracion
local grupo = {
  CreateAnimation = function() return { SetDuration = function(_, d) duracion = d end } end,
  SetLooping = function() end,
  SetScript = function(_, s, fn) if s == "OnLoop" then alLoop = fn end end,
  Play = function() end, Stop = function() end,
  IsPlaying = function() return true end,
}
-- El cuadro que pinta ahora (su nombre en ORDEN), por las coordenadas de la textura.
local function cuadroAhora()
  local tc = f and rawget(f.Pelo, "_tc4")
  if not tc then return nil end
  local x0, y0 = math.min(tc[1], tc[2]) * 1024, tc[3] * 1024
  return ORDEN[floor(y0 / PASO_T + 0.5) * COLS + floor(x0 / PASO_T + 0.5) + 1]
end

PASO("2. cada pose pasa todos sus cuadros, una vez, y vuelve", function()
  REVISA(f and f:IsShown(), "Lya no está a la vista")
  if not f then return end
  CON(f, { CreateAnimationGroup = function() return grupo end }, function()
    for _, caso in ipairs({
      { pose = "bostezo", cuadros = 14, cada = 0.22, suyos = { "bostezo1", "bostezo2", "bostezo3", "bostezo4" } },
      { pose = "rascarse", cuadros = 22, cada = 0.1, suyos = { "rascarse1", "rascarse2", "rascarse3", "rascarse4" } },
    }) do
      UI.Callar(true)
      UI.Pose("quieta")
      UI.OlvidarReloj()
      alLoop, duracion = nil, nil
      pasar(601)
      local ok = UI.Pose(caso.pose)
      local cada = duracion -- (al volver, el reloj toma el ritmo de la pose de después)
      REVISA(ok and UI.PoseAhora() == caso.pose, caso.pose .. ": no se pudo poner (" .. tostring(UI.PoseAhora()) .. ")")
      local vistos, ajenos, pasos = {}, {}, 0
      local function anotar()
        local n = cuadroAhora()
        if n and n:find("^" .. caso.pose) then vistos[n] = true elseif n then ajenos[n] = true end
      end
      anotar()
      while alLoop and UI.PoseAhora() == caso.pose and pasos < 60 do
        alLoop()
        pasos = pasos + 1
        if UI.PoseAhora() == caso.pose then anotar() end
      end
      local faltan, otros = {}, {}
      for _, n in ipairs(caso.suyos) do if not vistos[n] then faltan[#faltan + 1] = n end end
      for n in pairs(ajenos) do otros[#otros + 1] = n end
      REVISA(#faltan == 0, caso.pose .. ": no pintó " .. table.concat(faltan, ", "))
      REVISA(#otros == 0, caso.pose .. ": pintó cuadros de otra pose: " .. table.concat(otros, ", "))
      REVISA(pasos == caso.cuadros, ("%s: volvió tras %d cuadros (son %d)"):format(caso.pose, pasos, caso.cuadros))
      REVISA(UI.PoseAhora() ~= caso.pose, caso.pose .. ": no terminó (se queda en la pose)")
      REVISA(cada and math.abs(cada - caso.cada) < 1e-6, ("%s: cada cuadro dura %s s (son %s)"):format(caso.pose, tostring(cada), caso.cada))
      print(("PRUEBA: %s, %d cuadros en %.1f s"):format(caso.pose, pasos, pasos * (cada or 0)))
    end
  end)
  UI.OlvidarReloj()
  UI.Pose("quieta")
end)

PASO("3. cada una sale como mucho una vez cada 10 minutos", function()
  if not f then return end
  REVISA(type(UI.Toca) == "function", "no hay UI.Toca (el freno de las poses)")
  for _, pose in ipairs({ "bostezo", "rascarse" }) do
    UI.Pose("quieta")
    pasar(601)
    REVISA(UI.Pose(pose), pose .. ": no sale aunque pasaron 10 minutos")
    UI.Pose("quieta")
    pasar(30)
    REVISA(not UI.Pose(pose), pose .. ": salió otra vez a los 30 s")
    pasar(540)
    REVISA(not UI.Pose(pose), pose .. ": salió otra vez a los 9 min y medio")
    pasar(31)
    REVISA(UI.Pose(pose), pose .. ": no vuelve a salir pasados los 10 minutos")
    UI.Pose("quieta")
  end
  -- Las de siempre no tienen freno.
  REVISA(UI.Pose("sentada", 1) and UI.Pose("sentada", 1), "a la pose sentada le salió freno")
  UI.Pose("quieta")
end)

PASO("4. entre globos se rasca de vez en cuando, con su freno", function()
  if not f then return end
  UI.Callar(true)
  local sinAnimo = { Pose = function() return nil end }
  CON(Ly.Animo or {}, sinAnimo, function()
    CON(Ly.HoraReal or {}, sinAnimo, function()
      -- Con el freno libre cada vez: entre 80 del momento, alguna es rascarse.
      local cuenta, sin = {}, 0
      for _ = 1, 80 do
        UI.Pose("quieta")
        pasar(601)
        if UI.Pose() then
          local p = UI.PoseAhora()
          cuenta[p] = (cuenta[p] or 0) + 1
        else
          sin = sin + 1
        end
      end
      REVISA((cuenta.rascarse or 0) > 0, "entre 80 poses del momento, ni una vez se rascó")
      REVISA(sin == 0, sin .. " veces no hizo nada sin razón")
      -- Ya rascada: los 10 minutos siguientes no vuelve a salir al azar.
      UI.Pose("quieta")
      pasar(601)
      UI.Pose("rascarse")
      local otra = 0
      for _ = 1, 60 do
        UI.Pose("quieta")
        pasar(9)
        UI.Pose()
        if UI.PoseAhora() == "rascarse" then otra = otra + 1 end
      end
      REVISA(otra == 0, "al azar se rascó " .. otra .. " veces en menos de 10 minutos")
      -- Con «Menos movimiento», nunca (es rápida).
      local menos = 0
      CON(K, { MenosMovimiento = function() return true end }, function()
        for _ = 1, 60 do
          UI.Pose("quieta")
          pasar(601)
          UI.Pose()
          if UI.PoseAhora() == "rascarse" then menos = menos + 1 end
        end
      end)
      REVISA(menos == 0, "con «Menos movimiento» se rascó " .. menos .. " veces")
    end)
  end)
  UI.Pose("quieta")
end)

PASO("5. bosteza si llevas 2 minutos sin moverte (fuera de combate, vivo, ella callada y despierta)", function()
  if not f then return end
  REVISA(N.HayTarea("lya.latido"), "el latido de Lya no corre")
  local pos = { 1429, 41.25, 62.5 }
  local poses = {}
  local pose = UI.Pose
  UI.Pose = function(n, ...)
    local ok = pose(n, ...)
    if n == "bostezo" then poses[#poses + 1] = ok and "bostezo" or "no" end
    return ok
  end
  local function bostezos()
    local n = 0
    for _, p in ipairs(poses) do if p == "bostezo" then n = n + 1 end end
    return n
  end
  -- Un latido (cada 60 s en el juego): el banco lo corre una vez por vuelta del reloj.
  local function latido(s) pasar(s - 1) RUN_TIMERS(1) end
  local hablando = false
  -- (callada de su plática suelta: una frase con *bosteza* contaría como bostezo)
  CON(Ce, { Frecuencia = function() return "llamada" end }, function()
  CON(N, { MiPosicion = function() return pos[1], pos[2], pos[3] end }, function()
  CON(_G, { IsResting = function() return false end, UnitIsAFK = function() return false end }, function()
  CON(UI, { Hablando = function() return hablando end }, function()
    UI.Callar(true)
    UI.Pose("quieta")
    pasar(601)
    -- Caminando: nunca.
    for _ = 1, 4 do pos[2] = pos[2] + 0.5 latido(60) end
    REVISA(bostezos() == 0, "bostezó mientras caminabas")
    -- Quieto 1 minuto: todavía no.
    latido(60)
    REVISA(bostezos() == 0, "bostezó al minuto de pararte")
    -- Quieto 2 minutos, pero en pelea, muerto, hablando o dormida: no.
    CON(_G, { InCombatLockdown = function() return true end }, function() latido(61) end)
    REVISA(bostezos() == 0, "bostezó en plena pelea")
    CON(_G, { UnitIsDeadOrGhost = function() return true end }, function() latido(60) end)
    REVISA(bostezos() == 0, "bostezó contigo muerto")
    hablando = true
    latido(60)
    REVISA(bostezos() == 0, "bostezó a media plática")
    hablando = false
    CON(_G, { UnitIsAFK = function() return true end }, function() latido(60) end)
    REVISA(bostezos() == 0 and UI.Dormida(), "ausente no se durmió, o se durmió y bostezó")
    UI.Dormir(false)
    -- Quieto, ya sin nada de eso: bosteza.
    latido(60)
    REVISA(bostezos() == 1, "llevas más de 2 minutos sin moverte y no bostezó")
    -- Y no otra vez hasta pasados 10 minutos, aunque sigas quieto.
    for _ = 1, 8 do latido(60) end
    REVISA(bostezos() == 1, "bostezó " .. bostezos() .. " veces en 9 minutos")
    for _ = 1, 3 do latido(60) end
    REVISA(bostezos() == 2, "pasados los 10 minutos quieto, no volvió a bostezar")
    -- Sin posición (una pantalla de carga, una mazmorra sin mapa) no cuenta como quieto.
    pasar(601)
    pos[1] = nil
    for _ = 1, 4 do latido(60) end
    REVISA(bostezos() == 2, "sin saber dónde estás, bostezó")
  end)
  end)
  end)
  end)
  UI.Pose = pose
  UI.Pose("quieta")
end)

PASO("6. su voz: *bosteza* y *se rasca la oreja* hacen las poses nuevas", function()
  if not f then return end
  local F, L = Ly.FRASES or {}, Ly.L
  local function frase(accion)
    for cat, lista in pairs(F) do
      if type(lista) == "table" then
        for i, s in ipairs(lista) do
          if type(s) == "string" and s:find("*" .. accion .. "*", 1, true) then return cat .. i, s end
        end
      end
    end
  end
  pasar(601)
  for _, caso in ipairs({
    { accion = "bosteza", pose = "bostezo", antes = "estirarse" },
    { accion = "se rasca la oreja", pose = "rascarse", antes = "sentada" },
    { accion = "se estira y bosteza", pose = "estirarse" },
  }) do
    local id, s = frase(caso.accion)
    if REVISA(id, "no hay frase con *" .. caso.accion .. "*") then
      UI.Callar(true)
      UI.Pose("quieta")
      Ce.Decir({ id = id, texto = L[s], pedido = true })
      REVISA(UI.PoseAhora() == caso.pose, "*" .. caso.accion .. "*: la pose es " .. tostring(UI.PoseAhora()) .. ", no " .. caso.pose)
      if caso.antes then
        -- La misma frase al minuto: con el freno puesto hace la de antes, no se queda tiesa.
        UI.Callar(true)
        UI.Pose("quieta")
        pasar(60)
        Ce.Decir({ id = id, texto = L[s], pedido = true })
        REVISA(UI.PoseAhora() == caso.antes, "*" .. caso.accion .. "* con el freno puesto: la pose es " .. tostring(UI.PoseAhora()) .. ", no " .. caso.antes)
      end
    end
  end
  -- Con «Menos movimiento», ninguna pose (lo dice entre paréntesis, como en la 1.8.0).
  pasar(601)
  CON(K, { MenosMovimiento = function() return true end }, function()
    local id, s = frase("bosteza")
    UI.Callar(true)
    UI.Pose("quieta")
    if id then Ce.Decir({ id = id, texto = L[s], pedido = true }) end
    REVISA(UI.PoseAhora() ~= "bostezo", "con «Menos movimiento» bostezó con todo y pose")
  end)
  UI.Callar(true)
  UI.Pose("quieta")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("7. el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
