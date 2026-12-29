-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.6 (4 y 5): «Prepárame» con la cadena completa, y las recompensas de misión como mejora segura.
--
-- El plan de una mazmorra decía «la recoges ahora» de una misión que pide otras dos antes (y solo tomaba la primera de su
-- cadena). Y «qué me mejora aquí» contaba el botín de los jefes, que es por suerte, sin la recompensa que la misión te da.
--   P1  Biblioteca del Monasterio, nivel 39, Alianza: 1050 se recoge hoy; 1053 pide otras antes y dice cuántos pasos
--   P2  el botón «Prepárame» solo manda por la de hoy; la de cadena arma su plan con «Hacer lo que falta» (Rutas/Previas)
--   P3  hecha la cadena, 1053 pasa a «La recoges ahora»
--   P4  una recompensa que te mejora cuenta como segura, junto a los jefes; de las que se eligen cuenta una sola
--   P5  las de una misión que no puedes hacer (gris, de otro nivel, cerrada) no cuentan; entregada, la cuenta se rehace
--   P6  la pestaña Misiones y el Botín de la página lo dicen
--   P7  una pieza que sueltan varios jefes cuenta una vez, en la cuenta y en el aviso al entrar
dofile("tools/banco/ruta170.lua")
R170.nivel = 39
PRUEBA_AREA("1.9.6 prepárame con la cadena")
local T = R170
T.Poner({ { 691, false } })
local N = T.Entrar()
local MM = NS_OF("Alfa_Mazmorras")
local D, P, V, Pm = MM.D, MM.P, MM.V, MM.ParaMi
local SM = "scarlet-monastery" -- (con el código de antes era una sola)
for _, d in ipairs(D.Lista()) do if d.key == "scarlet-monastery-library" then SM = d.key end end -- (la Biblioteca: las dos se hacen ahí)
local function fila(id) for _, f in ipairs(P.Estado(SM).lista) do if f.q.id == id then return f end end end
local function visibles()
  local t = {}
  local function mira(f, prof)
    if prof > 16 then return end
    for _, r in ipairs({ f:GetRegions() }) do if r.GetText and r:IsShown() then t[#t + 1] = tostring(r:GetText()) end end
    for _, h in ipairs({ f:GetChildren() }) do if h:IsShown() then mira(h, prof + 1) end end
  end
  mira(UIParent, 0)
  return table.concat(t, "\n")
end

PASO("P1: las de hoy, aparte de las que piden otras antes", function()
  P.Olvidar()
  local hoy, cadena = fila(1050), fila(1053)
  REVISA(hoy and hoy.grupo == "recoger", "la 1050 debía recogerse hoy: " .. tostring(hoy and hoy.grupo))
  REVISA(cadena and cadena.grupo == "cadena", "la 1053 pide otras antes y dice «" .. tostring(cadena and cadena.estado) .. "»")
  if not (cadena and cadena.pasos) then return end
  REVISA(cadena.pasos == #cadena.q.chain, "le faltan " .. #cadena.q.chain .. " y dice " .. cadena.pasos)
  REVISA(cadena.estado:find(tostring(cadena.pasos), 1, true) and cadena.texto:find("Antes", 1, true), "no dice cuántos pasos ni cuáles: " .. cadena.estado .. " / " .. cadena.texto)
  local e = P.Estado(SM)
  for _, t in ipairs(e.recoger) do REVISA(t.quest.id ~= 1053, "sigue entre las que recoge hoy") end
  local frase = P.Frase(e)
  print("   " .. frase)
  REVISA(frase:find("pide 2 pasos antes", 1, true), "la frase del plan no lo dice")
end)

PASO("P2: el botón arma lo que se puede; la cadena, su plan", function()
  if not REVISA(P.Cadena, "no se puede armar la cadena") then return end
  local Ru = AlfaRuta
  local des
  local d0 = Ru.Desbloquear
  Ru.Desbloquear = function(q, ...) des = q return d0(q, ...) end
  AlfaMazmorras.Abrir(SM)
  V.Pestana("misiones")
  T.Cuadros(nil, 3, 30)
  -- el botón «Hacer lo que falta» de la página, con un clic de verdad
  local boton
  local function busca(f, prof)
    if prof > 16 or boton then return end
    if f.Click and f:IsShown() then
      local tx = f.Texto and f.Texto.GetText and f.Texto:GetText() or f.GetText and f:GetText()
      if tx == "Hacer lo que falta" then boton = f return end
    end
    for _, h in ipairs({ f:GetChildren() }) do if h:IsShown() then busca(h, prof + 1) end end
  end
  busca(UIParent, 0)
  if REVISA(boton, "la página no ofrece «Hacer lo que falta»") then boton:Click("LeftButton") end
  T.Cuadros(nil, 3, 30)
  Ru.Desbloquear = d0
  REVISA(des == 1053, "no pidió la cadena de la 1053: " .. tostring(des))
  local plan
  for _, pl in ipairs(NS_OF("Alfa_Rutas").Planes.Lista()) do if pl.mision == 1053 then plan = pl end end
  REVISA(plan ~= nil, "no armó el plan de la cadena")
  -- y «Prepárame» no la cuenta: toma solo lo de hoy
  local toma, rec0 = {}, AlfaPlanes.Recibir
  AlfaPlanes.Recibir = function(nombre, metas, ...)
    for _, m in ipairs(metas) do if m.quest then toma[m.quest] = true end end
    return rec0(nombre, metas, ...)
  end
  P.Preparar(SM)
  AlfaPlanes.Recibir = rec0
  REVISA(toma[1050] and not toma[1053], "«Prepárame» debía mandar solo por la 1050")
end)

PASO("P3: hecha la cadena, se recoge hoy", function()
  local q = fila(1053).q
  for _, id in ipairs(q.chain) do T.hechas[id] = true end
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
  P.Olvidar()
  local f = fila(1053)
  REVISA(f and f.grupo == "recoger", "con todo lo de antes hecho sigue en " .. tostring(f and f.grupo))
  for _, id in ipairs(q.chain) do T.hechas[id] = nil end
  P.Olvidar()
end)

-- El juicio de «me mejora» es el de siempre (N.Equipo por D.Mejora): aquí, uno conocido para comprobar la cuenta.
local MEJORA = {}
local mejora0, tengo0 = D.Mejora, D.Tengo

PASO("P4: seguras por misión y por suerte de jefes, en una sola cuenta", function()
  if not REVISA(Pm.Contar and Pm.Premios, "las recompensas de misión no cuentan") then return end
  AlfaDatos.CargarObjetos() if AlfaDatos.CargarBotin then AlfaDatos.CargarBotin() end
  local b = fila(1053).q
  D.Mejora = function(id) if MEJORA[id] then return true, MEJORA[id] end return false end
  D.Tengo = function() return false end
  local gi = C_Item.GetItemInfo
  C_Item.GetItemInfo = function(x, ...) local r = { gi(x, ...) } if r[1] ~= nil then return unpack(r) end return "Cosa " .. tostring(x), "item:1", 2, 1, 1, "Tipo", "x", 1, "", 134400 end
  local n0, _, s0 = Pm.Contar(SM)
  REVISA(n0 == 0 and s0 == 0, "sin nada que mejore cuenta " .. n0)
  -- 1053 da a elegir cuatro: aunque le mejoren tres, te llevas una
  local op = b.rewards.choice
  MEJORA[op[1].id], MEJORA[op[2].id], MEJORA[op[3].id] = 5, 22, 9
  local n, _, s = Pm.Contar(SM)
  REVISA(n == 1 and s == 1, "de tres que puede elegir cuenta " .. n .. " (seguras " .. s .. ")")
  local p = Pm.PremiosDe(b)[1]
  REVISA(p and p.id == op[2].id and p.elegir, "no elige la que más mejora")
  -- y una de un jefe, por suerte
  for id = 7709, 7760 do if id ~= 7746 then MEJORA[id] = MEJORA[id] or 10 end end -- (la 7746 la da la 1050) -- (piezas de los jefes del Monasterio)
  n, _, s = Pm.Contar(SM)
  REVISA(s == 1 and n > 1, "no suma las de jefes aparte de la segura: " .. n .. ", " .. s)
  local g, gs = Pm.CuentaGuardada(SM)
  REVISA(g == n and gs == 1, "no guardó la cuenta con las seguras")
  local r = Pm.Resumen(SM)
  print("   " .. tostring(r))
  REVISA(tostring(r):find("Segura por misión", 1, true), "el resumen no dice la segura")
end)

PASO("P5: solo las que puedes hacer", function()
  if not Pm.Contar then return end
  T.nivel = 20
  P.Olvidar()
  REVISA(#Pm.Premios(SM) == 0, "a nivel 20 promete la recompensa de una misión de nivel 34")
  T.nivel = 39
  P.Olvidar()
  REVISA(Pm.CuentaGuardada(SM) ~= nil, "se perdió la cuenta")
  T.hechas[1053] = true
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
  P.Olvidar()
  REVISA(Pm.CuentaGuardada(SM) == nil, "entregada la misión, sigue contando su recompensa")
  T.hechas[1053] = nil
  P.Olvidar()
  Pm.Contar(SM)
end)

PASO("P7: lo que sueltan varios jefes, una vez", function()
  if not Pm.Contar then return end
  local antes = MEJORA
  for _, x in ipairs({ { "dire-maul-north", 18459 }, { D.Clave(109), 10797 } }) do
    MEJORA = { [x[2]] = 10 }
    local jefes = 0
    for _, j in ipairs(Pm.Lista(x[1], true)) do for _, o in ipairs(j.objetos) do if o.id == x[2] then jefes = jefes + 1 end end end
    REVISA(jefes > 1, x[1] .. ": la pieza ya no la sueltan varios jefes (" .. jefes .. "): la prueba no prueba nada")
    local n, _, s = Pm.Contar(x[1])
    REVISA(n == 1 and s == 0, ("%s: una sola mejora, que sueltan %d jefes, cuenta %d"):format(x[1], jefes, n))
    REVISA((Pm.CuentaGuardada(x[1])) == 1, "guardó otra cuenta")
    local r = tostring(Pm.Resumen(x[1]))
    REVISA(r:find("^1 mejora "), "el aviso al entrar dice: " .. r)
  end
  MEJORA = antes
end)

PASO("P6: la página lo dice", function()
  if not Pm.Contar then return end
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
  AlfaMazmorras.Abrir(SM)
  V.Pestana("resumen") T.Cuadros(nil, 3, 30)
  local t = visibles()
  REVISA(t:find("Mejoras para ti", 1, true) and t:find("1 segura por misión", 1, true) and t:find("por suerte", 1, true), "el resumen no separa lo seguro de la suerte")
  V.Pestana("misiones") T.Cuadros(nil, 3, 30)
  t = visibles()
  REVISA(t:upper():find("PIDEN OTRAS ANTES", 1, true) and t:upper():find("2 PASOS ANTES", 1, true), "Misiones no separa las que piden otras antes")
  REVISA(t:find("mejora +22 % para ti", 1, true), "la tarjeta de la misión no dice que su recompensa te mejora")
  V.Pestana("botin") T.Cuadros(nil, 3, 30)
  t = visibles()
  REVISA(t:find("Recompensas de sus misiones", 1, true) and t:find("Segura, por", 1, true), "Botín no trae lo que dan sus misiones")
  D.Mejora, D.Tengo = mejora0, tengo0
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
