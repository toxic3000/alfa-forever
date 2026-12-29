-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.6 (1 y 6): ¿mazmorra o misiones? Un renglón en Mis misiones con la mazmorra que de verdad te conviene.
--
-- Mis misiones no decía nada de mazmorras salvo una tarjeta fija con la de tu nivel; ni qué ganabas ahí, ni si te convenía
-- más que tus misiones, ni que sus misiones estaban por quedarse grises.
--   C1  con mejoras contadas y una misión suya en el registro: UN renglón que dice las dos cosas; sin vueltas medidas no da
--       experiencia y dice que falta medir
--   C2  esa mazmorra no se repite en «Más para tus misiones» ni en los renglones de «Para ti»
--   C3  un clic abre su página
--   C4  con vueltas y misiones medidas, las dos experiencias por hora; si tus misiones rinden más y no hay nada tuyo, no sale
--   C5  las misiones por quedarse grises, en el mismo renglón y en la página de la mazmorra
--   C7  una misión terminada que se entrega afuera, y su recompensa, no son motivo para ir
--   C6  en combate no se piensa y en «Tranquilo» no sale
--   C8  medida la mazmorra y no tus misiones, lo dice; al nivel más alto ya no se habla de experiencia ni de medirla
dofile("tools/banco/ruta170.lua")
R170.nivel = 39
PRUEBA_AREA("1.9.6 la mazmorra que conviene")
local T = R170
T.Poner({ { 691, false }, { 1053, false } })
local N = T.Entrar()
local Ru, MM = T.Ru, NS_OF("Alfa_Mazmorras")
local D, P, V, Pm = MM.D, MM.P, MM.V, MM.ParaMi
local SM = "scarlet-monastery-armory" -- (la Armería, de tu nivel; la 1053 se hace ahí)
if Pm.Anotar then for _, d in ipairs(D.Lista()) do Pm.Anotar(d.key, d.key == SM and 5 or 0, d.key == SM and 1 or 0) end end

local function renglon()
  local ui = Ru.PaginaUI
  if not (ui and ui.dentro and ui.dentro:IsShown()) then return nil, 0 end
  local de, n = nil, 0
  for _, e in ipairs(ui.dentro.elementos) do
    if e:IsShown() and tostring(e.Titulo:GetText()):find("Te conviene", 1, true) then de, n = e, n + 1 end
  end
  return de, n
end
local function texto() local r = renglon() return r and tostring(r.Texto:GetText()) or "" end
local function abrir()
  V.memoRecomendada = nil
  N.Emitir("SHOW_OPTIONS", "rutas")
  N.Emitir("ALFA_MAZMORRAS_CUENTAS")
  local _, peor = T.Cuadros(nil, 4, 60)
  return tonumber(peor) or 0
end

PASO("C1: un renglón con lo que ganas ahí", function()
  local peor = abrir()
  print(string.format("MEDIDA Mis misiones con la mazmorra que conviene: el cuadro más largo, %.1f ms", peor))
  local r, n = renglon()
  if not REVISA(r and n == 1, "Mis misiones no dice qué mazmorra conviene (" .. n .. ")") then return end
  print("   " .. tostring(r.Titulo:GetText()) .. " | " .. texto())
  REVISA(tostring(r.Titulo:GetText()):find("Monasterio", 1, true), "no es la que le da mejoras y ya tiene misión: " .. tostring(r.Titulo:GetText()))
  REVISA(texto():find("5 mejoras para ti", 1, true) and texto():find("1 segura por misión", 1, true), "no dice las mejoras y las seguras: " .. texto())
  REVISA(texto():find("llevas 1 misión de ahí", 1, true), "no dice la misión que ya lleva: " .. texto())
  REVISA(not texto():find("XP", 1, true), "sin vueltas medidas da una experiencia: " .. texto())
  local c = AlfaMazmorras.Conviene()
  REVISA(c.ayuda:find("Falta medir", 1, true), "no dice que falta medir: " .. c.ayuda)
end)

PASO("C2: no se repite", function()
  if not renglon() then return end
  for _, o in ipairs(Ru.OpcionesPagina()) do
    REVISA(not tostring(o.titulo):find("Monasterio", 1, true), "otra vez en «Más para tus misiones»: " .. tostring(o.titulo))
  end
  local Pt = Ru.ParaTi
  local mejores = Pt.Mejores
  Pt.Mejores = function(k) return { { key = SM, clase = "mazmorra", titulo = "Monasterio" } } end
  local ok = pcall(function() N.Emitir("ALFA_MAZMORRAS_CUENTAS") T.Cuadros(nil, 3, 30) end)
  REVISA(ok, "la página dio error")
  REVISA(not Ru.PaginaUI.paraTi:IsShown(), "la misma mazmorra sale también en los renglones de «Para ti»")
  Pt.Mejores = mejores
end)

PASO("C3: un clic abre esa mazmorra", function()
  local r = renglon()
  if not REVISA(r, "no hay renglón") then return end
  local a = AlfaMazmorras.Abrir
  local fue
  AlfaMazmorras.Abrir = function(k, ...) fue = k return a(k, ...) end
  r:Click("LeftButton")
  T.Cuadros(nil, 2, 30)
  AlfaMazmorras.Abrir = a
  REVISA(fue == SM, "el clic abrió " .. tostring(fue))
end)

PASO("C4: medido contra medido", function()
  if not REVISA(AlfaMazmorras.Conviene, "no existe la cuenta de cuál conviene") then return end
  local de, ritmo = MM.Rendir.De, N.SuHora.Ritmo
  local mazmorra, misiones = 9000, 7000
  local function rinde() return { n = 1, nXP = 1, seg = 1800, xpHora = mazmorra, enemigosHora = mazmorra, misionesHora = 0, oroHora = 0, valorHora = 0, caidas = 0, completas = 0 } end
  MM.Rendir.De = function(k) return k == SM and rinde() or nil end
  N.SuHora.Ritmo = function(a, z) if a == "misiones" and not z then return { medido = true, xpHora = misiones } end return ritmo(a, z) end
  local c = AlfaMazmorras.Conviene()
  REVISA(c and c.texto:find(N.Numero(9000), 1, true) and c.texto:find(N.Numero(7000), 1, true), "no compara las dos: " .. tostring(c and c.texto))
  REVISA(c and not c.ayuda:find("Falta medir", 1, true), "ya medida, dice que falta medir")
  -- tus misiones rinden más, y ahí no hay mejoras ni misiones tuyas: no hay nada que recomendar
  mazmorra = 3000
  T.Poner({ { 691, false } })
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
  for _, d in ipairs(D.Lista()) do Pm.Anotar(d.key, 0, 0) end
  MM.Rendir.De = function() return rinde() end
  V.memoRecomendada = nil
  c = AlfaMazmorras.Conviene()
  REVISA(c == nil, "la recomienda aunque sus misiones rinden más: " .. tostring(c and c.texto))
  mazmorra = 9000
  V.memoRecomendada = nil
  REVISA(AlfaMazmorras.Conviene() ~= nil, "si rinde más que sus misiones, debía decirlo")
  MM.Rendir.De, N.SuHora.Ritmo = de, ritmo
  T.Poner({ { 691, false }, { 1053, false } })
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
end)

PASO("C5: antes de que se queden grises", function()
  if not REVISA(P.PorGris, "no sabe cuáles se quedan grises") then return end
  -- el nivel en que a una de sus misiones le falta un nivel para quedarse gris
  local nivel, key, g, nv
  for l = 20, 58 do
    T.nivel = l
    P.Olvidar()
    for _, d in ipairs(D.Lista()) do
      if d.kind == "dungeon" and not key then
        local a, b = P.PorGris(d.key)
        if a and #P.Estado(d.key).recoger > 0 then nivel, key, g, nv = l, d.key, a, b end
      end
    end
    if key then break end
  end
  if not REVISA(key, "ninguna mazmorra tiene misiones por quedarse grises en ningún nivel") then return end
  T.nivel = nivel
  P.Olvidar()
  print(string.format("   nivel %d: %s, %d al llegar al %d", nivel, key, g, nv))
  REVISA(nv > nivel and nv <= nivel + 2, "avisa de muy lejos: nivel " .. nv)
  local reco = V.Recomendada
  V.Recomendada = function() return D.Dato and D.Dato(key) or (function() for _, d in ipairs(D.Lista()) do if d.key == key then return d end end end)(), "nivel" end
  local c = AlfaMazmorras.Conviene()
  REVISA(c and c.texto:find("al nivel " .. nv, 1, true) and c.texto:find("gris", 1, true), "el renglón no lo dice: " .. tostring(c and c.texto))
  V.Recomendada = reco
  AlfaMazmorras.Abrir(key)
  T.Cuadros(nil, 3, 30)
  local visto
  local function mira(f, prof)
    if prof > 14 or visto then return end
    for _, r in ipairs({ f:GetRegions() }) do
      if r.GetText and tostring(r:GetText()):find("al llegar al nivel " .. nv, 1, true) then visto = tostring(r:GetText()) end
    end
    for _, h in ipairs({ f:GetChildren() }) do if h:IsShown() then mira(h, prof + 1) end end
  end
  mira(UIParent, 0)
  REVISA(visto, "la página de la mazmorra no avisa de las que se quedan grises")
  T.nivel = 39
  P.Olvidar()
end)

PASO("C7: lo que ya solo falta entregar afuera no es motivo para ir", function()
  if not AlfaMazmorras.Conviene then return end
  T.nivel = 39
  T.Poner({ { 691, false }, { 1053, true } })
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
  P.Olvidar()
  REVISA(P.Estado(SM).listas == 1, "la 1053 no quedó lista para entregar: la prueba no prueba nada")
  Pm.Anotar(SM, 1, 1, { 1053 })
  local reco = V.Recomendada
  V.Recomendada = function() return D.Info(SM), "nivel" end
  local c = AlfaMazmorras.Conviene()
  local t = tostring(c and c.texto)
  REVISA(not t:find("llevas 1", 1, true) and not t:find("mejora", 1, true), "manda a la mazmorra por una misión ya terminada: " .. t)
  V.Recomendada = reco
  T.Poner({ { 691, false }, { 1053, false } })
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(2)
  P.Olvidar()
end)

PASO("C6: ni en combate ni en «Tranquilo»", function()
  if not AlfaMazmorras.Conviene then return end
  Pm.Anotar(SM, 5, 1)
  V.memoRecomendada = nil
  REVISA(AlfaMazmorras.Conviene() ~= nil, "debía salir")
  local icl = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(AlfaMazmorras.Conviene() == nil, "en combate se pone a pensar")
  InCombatLockdown = icl
  Ru.ParaTi.PonerModo("tranquilo")
  abrir()
  REVISA(not renglon(), "en «Tranquilo» recomienda algo de grupo")
  Ru.ParaTi.PonerModo("equilibrado")
end)

PASO("C8: qué falta medir, y al nivel más alto", function()
  if not AlfaMazmorras.Conviene then return end
  T.nivel = 39
  Pm.Anotar(SM, 5, 1)
  local reco, de, ritmo = V.Recomendada, MM.Rendir.De, N.SuHora.Ritmo
  V.Recomendada = function() return D.Info(SM), "nivel" end
  local xp = 9000
  MM.Rendir.De = function() return { n = 1, nXP = 1, seg = 1500, xpHora = xp, enemigosHora = xp, misionesHora = 0, oroHora = 60000, valorHora = 0, caidas = 0, completas = 1 } end
  N.SuHora.Ritmo = function() return nil end
  local c = AlfaMazmorras.Conviene()
  REVISA(c and c.ayuda:find("Falta medir tus misiones", 1, true) and not c.ayuda:find("termina una vuelta", 1, true), "ya mediste la mazmorra y no dice qué falta: " .. tostring(c and c.ayuda))
  local g1, g2 = GetMaxPlayerLevel, GetMaxLevelForPlayerExpansion
  GetMaxPlayerLevel = function() return 60 end
  GetMaxLevelForPlayerExpansion = nil
  T.nivel = 60
  Pm.Anotar(SM, 5, 1)
  local function limpio(como)
    c = AlfaMazmorras.Conviene()
    REVISA(c and not c.ayuda:find("Falta medir", 1, true) and not c.ayuda:find("XP", 1, true), como .. ": " .. tostring(c and c.ayuda))
  end
  xp = 0
  limpio("al 60, con una vuelta medida, pide medir")
  xp = 5000 -- (una vuelta de cuando eras 58)
  N.SuHora.Ritmo = function() return { medido = true, xpHora = 7000 } end
  limpio("al 60 compara experiencia")
  MM.Rendir.De = function() return nil end
  limpio("al 60, sin vueltas, promete comparar con tus misiones")
  GetMaxPlayerLevel, GetMaxLevelForPlayerExpansion = g1, g2
  V.Recomendada, MM.Rendir.De, N.SuHora.Ritmo = reco, de, ritmo
  T.nivel = 39
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
