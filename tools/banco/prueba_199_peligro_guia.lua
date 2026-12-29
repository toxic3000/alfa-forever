-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9 (8): el peligro que elige manda también en su guía de nivel y en Mis rutas.
--
-- «Tranquilo» y «Arriesgado» solo cambiaban «Para ti» y la tanda: la guía y las rutas propias seguían mandándolo por élites y
-- misiones de más nivel. El caso: su guerrero de la Alianza, nivel 37, con la guía a/humano/4 y una ruta propia.
--   P1  Equilibrado: la guía escoge lo mismo que siempre
--   P2  Tranquilo: mientras quede algo tranquilo, la guía no pide élites, grupo, más de un nivel arriba ni tierra ajena
--   P3  a media guía lo dice (en el recuadro y en «Para ti») y no pierde nada de lo hecho; volver a Equilibrado la deja como estaba
--   P4  si solo queda lo riesgoso, no se queda sin nada ni lo manda solo a cazar: lo ofrece y lo dice
--   P5  Mis rutas: con Tranquilo, ninguna de grupo ni alta; la que ya estaba armada no cambia sola y lo dice
--   P6  Mis rutas: si nada es tranquilo, lo menos peligroso, y lo dice; la tanda y «Para ti», igual
--   P7  Arriesgado: la guía ya no deja para después las de más nivel
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
R170.Poner({})
PRUEBA_AREA("1.9.9 peligro en la guia")
local N = R170.Entrar()
local Ru = R170.Ru
local T, Pt, Td, G, P, Ad, Ln = R170, Ru.ParaTi, Ru.Tanda, Ru.Guia, Ru.GuiaP, Ru.AlDia, Ru.Lineas
dofile("tools/banco/recuadro170.lua")
local fmt = string.format
local GUIA = "a/humano/4"
local MIO = AlfaDatos.DuenoZona

-- (sin preguntarle a Alfa) ¿ese paso es riesgoso a nivel 37?
local function riesgo(paso)
  -- (si ahí mismo entrega una, va a entregar)
  for _, o in ipairs(paso.objetivos) do if o.tipo == "entregar" and o.mision and R170.log[o.mision] == true then return nil end end
  for _, o in ipairs(paso.objetivos) do
    local q = o.mision
    if q and o.tipo ~= "entregar" and not R170.hechas[q] then
      local m = AlfaDatos.Mision(q)
      if m and (m.nivel or 0) > R170.nivel + 1 then return "nivel " .. m.nivel end
      if P.Grupo(q) then return "élite o grupo" end
    end
  end
  if paso.seccion and Pt.Bando(paso.seccion) == "H" then return "tierra de la Horda" end
end
local function modo(m) Pt.PonerModo(m) RUN_TIMERS(3) T.Correr() P.Pedir(true) P.Evaluar() RUN_TIMERS(2) end
-- hace n metas de la guía como el jugador -> los pasos por los que lo llevó
local function haz(n)
  local out, veces = {}, 0
  for _ = 1, n do
    P.Pedir(true) P.Evaluar()
    local i = P.Vivo()
    local paso = i and P.Pasos(GUIA)[i]
    if not paso then break end
    out[#out + 1] = { i = i, r = riesgo(paso) }
    local toca = false
    for _, o in ipairs(paso.objetivos) do
      if o.mision and not R170.hechas[o.mision] then
        toca = true
        if o.tipo == "aceptar" then if R170.log[o.mision] == nil then T.Tomar(o.mision) end
        elseif o.tipo == "entregar" then T.Entregar(o.mision)
        else if R170.log[o.mision] == nil then T.Tomar(o.mision) end T.Terminar(o.mision) end
      end
    end
    if not toca then P.DeGuia(GUIA, true).marcas[paso.clave] = true end
    T.Diario()
    P.Pedir(true) P.Evaluar()
    if P.Vivo() == i then P.DeGuia(GUIA, true).marcas[paso.clave] = true veces = veces + 1 T.Diario() end
  end
  if veces > 0 then print("  (pasos marcados a mano: " .. veces .. ")") end
  return out
end
local function vuelve() R170.Poner({}) for q in pairs(R170.hechas) do R170.hechas[q] = nil end N.Cliente.Entregadas = {} P.OlvidarCompletas() AlfaCharDB.guias = nil P.Olvidar() G.Abrir(GUIA) Ru.Disp.Olvidar() RUN_TIMERS(2) end
local function cuenta(l) local n = 0 for _, x in ipairs(l) do if x.r then n = n + 1 end end return n end
local function recorre(l) local t = {} for i, x in ipairs(l) do t[i] = x.i end return table.concat(t, " ") end

local base
PASO("P1: en Equilibrado la guía es la de siempre", function()
  R170.Ir(1417, 0.506, 0.450)
  REVISA(G.Abrir(GUIA), "no abrió la guía")
  base = haz(30)
  print(fmt("MEDIDA equilibrado: %d metas, %d riesgosas | %s", #base, cuenta(base), recorre(base)))
  REVISA(cuenta(base) > 0, "la prueba necesita que la guía de siempre traiga alguna riesgosa")
end)

PASO("P2: Tranquilo deja lo riesgoso para el final", function()
  vuelve() modo("tranquilo")
  local l = haz(30)
  print(fmt("MEDIDA tranquilo: %d metas, %d riesgosas | %s", #l, cuenta(l), recorre(l)))
  REVISA(#l >= 20, "se quedó sin nada que hacer")
  for _, x in ipairs(l) do REVISA(not x.r, fmt("lo mandó al paso %d (%s)", x.i, tostring(x.r))) end
end)

PASO("P3: a media guía lo dice y no se pierde nada", function()
  modo("equilibrado") vuelve()
  haz(6)
  local antes, hechos = P.Vivo(), P.ev.hechos
  modo("tranquilo")
  REVISA(P.ev.hechos == hechos, "cambió lo que llevaba hecho")
  Ln.OlvidarCerradas()
  R170C.pintar()
  local d = Ln.Elegir({ live = true })
  print("  " .. tostring(d and d.titulo))
  REVISA(R170C.dice("para el final") or d and d.titulo:find("para el final", 1, true), "la guía cambió sin decirlo: " .. R170C.lineas())
  Ru.Personaje().paratiFiltro = "nivel"
  N.Emitir("SHOW_OPTIONS", "parati") T.Correr() CUADROS_JUEGO(1, 30)
  REVISA(R170.Dice(Ru.ParaTiUI.vista, "Tu guía deja"), "«Para ti» no dice lo que cambia en la guía")
  modo("equilibrado")
  REVISA(P.Vivo() == antes, fmt("de vuelta en Equilibrado quedó en el paso %s y estaba en el %s", tostring(P.Vivo()), tostring(antes)))
  R170C.pintar()
  REVISA(not R170C.dice("para el final"), "en Equilibrado la línea sigue")
end)

PASO("P4: si solo queda lo riesgoso, lo ofrece y lo dice", function()
  vuelve() modo("tranquilo")
  for _, paso in ipairs(P.Pasos(GUIA)) do
    if not riesgo(paso) then
      for _, o in ipairs(paso.objetivos) do if o.mision then R170.hechas[o.mision] = true end end
    end
  end
  for _, paso in ipairs(P.Pasos(GUIA)) do for _, o in ipairs(paso.objetivos) do local q = o.mision
    if q then local m = AlfaDatos.Mision(q) if not P.Grupo(q) and m and (m.nivel or 0) <= 38 then R170.hechas[q] = true end end end end
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3)
  P.OlvidarCompletas() P.Olvidar() P.Pedir(true) P.Evaluar()
  local i = P.Vivo()
  local r = i and riesgo(P.Pasos(GUIA)[i])
  print("MEDIDA solo queda lo riesgoso: paso " .. tostring(i) .. ", " .. tostring(r))
  if not REVISA(i, "se quedó sin paso") then return end
  REVISA(r, "mandó a cazar o a un paso sin misión habiendo misiones")
  Ln.OlvidarCerradas()
  local d = Ln.Elegir({ live = true })
  REVISA(d and d.titulo:find("ya no queda nada tranquilo", 1, true), "no dice que es lo menos difícil: " .. tostring(d and d.titulo))
end)

local function arma(tramos, nombre)
  local r = Ru.NuevaRuta(nombre, tramos)
  local plan
  Ru.Plan.Armar(r, function(p) plan = p end)
  T.Correr(function() return plan end) T.Correr()
  return plan, r
end
local function mira(plan)
  local altas, grupo, n, notas = 0, 0, 0, ""
  for _, pt in pairs(plan.tramos) do
    for _, q in ipairs(pt.quests or {}) do
      n = n + 1
      local m = AlfaDatos.Mision(q)
      if (m.nivel or 0) > 38 then altas = altas + 1 end
      if P.Grupo(q) then grupo = grupo + 1 end
    end
    notas = notas .. table.concat(pt.notas or {}, " / ")
  end
  return altas, grupo, n, notas
end
local rutaEq
PASO("P5: Mis rutas también, y la que ya estaba no cambia sola", function()
  modo("equilibrado") vuelve()
  R170.Ir(1417, 0.506, 0.450)
  local eq
  eq, rutaEq = arma({ { rama = "xp", cantidad = 8 } }, "Equilibrada")
  if not REVISA(eq, "no armó la ruta") then return end
  local a, g, n = mira(eq)
  modo("tranquilo")
  REVISA(Ru.Plan.De(rutaEq) == eq, "la ruta ya armada cambió sola")
  local tr = arma({ { rama = "xp", cantidad = 8 } }, "Tranquila")
  local a2, g2, n2 = mira(tr)
  print(fmt("MEDIDA equilibrada: %d misiones, %d altas, %d de grupo; tranquila: %d, %d, %d", n, a, g, n2, a2, g2))
  REVISA(a > 0, "la prueba necesita que la de siempre traiga alguna alta")
  REVISA(n2 > 0 and a2 == 0 and g2 == 0, "la tranquila trae altas o de grupo, o nada")
  Ru.Personaje().editando = rutaEq.id
  Ru.VerPagina() T.Correr() CUADROS_JUEGO(1, 30)
end)

PASO("P5b: la ruta ya armada dice que se armó con otro peligro", function()
  if not rutaEq then return end
  local cont = NS_OF("Alfa_Rutas").BloqueRutas(UIParent, function() end)
  cont:SetWidth(520) cont:Show()
  T.Correr() RUN_TIMERS(3)
  cont:Llenar()
  RUN_TIMERS(3) CUADROS_JUEGO(1, 30)
  REVISA(R170.Dice(cont, "otro nivel de peligro"), "no dice con qué se armó")
end)

PASO("P6: si nada es tranquilo, lo menos peligroso, y lo dice", function()
  AlfaDatos.Cada("misiones", function(q)
    local m = AlfaDatos.Mision(q)
    if m and (m.nivel or 0) <= 38 then R170.hechas[q] = true end
  end)
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3)
  Ru.Disp.Olvidar()
  local plan = arma({ { rama = "xp", cantidad = 3 } }, "Lo que queda")
  local a, g, n, notas = mira(plan or { tramos = {} })
  print(fmt("MEDIDA %d misiones, %d altas, %d de grupo | %s", n, a, g, notas))
  REVISA(n > 0, "se quedó sin nada")
  REVISA(notas:find("lo menos peligroso", 1, true), "no lo dice")
  Pt.Olvidar() Td.Olvidar()
  N.Emitir("SHOW_OPTIONS", "parati")
  T.Cuadros(function() return Pt.Estado() == "listo" and Td.Hecha() ~= nil end, 120, 30)
  CUADROS_JUEGO(1, 30)
  local l = Pt.Lista("nivel") or {}
  print(fmt("MEDIDA «Para ti»: %d; tanda: %s", #l, tostring(Td.Estado().riesgo or Td.Estado().porque)))
  REVISA(#l > 0, "«Para ti» salió vacía")
  REVISA(R170.Dice(Ru.ParaTiUI.vista, "esto es lo menos peligroso"), "«Para ti» no lo dice")
  local r = Td.Hecha()
  REVISA(not r.pasos or (Td.Estado().riesgo or ""):find("la menos peligrosa", 1, true), "la tanda no lo dice")
end)

PASO("P7: Arriesgado ya no deja para después las de más nivel", function()
  modo("equilibrado") vuelve()
  R170.nivel = 34
  FIRE_EVENT("PLAYER_LEVEL_UP", 34) RUN_TIMERS(3)
  -- las trae en el registro, por hacer
  local van = 0
  for _, paso in ipairs(P.Pasos(GUIA)) do for _, o in ipairs(paso.objetivos) do
    local m = o.tipo == "hacer" and AlfaDatos.Mision(o.mision)
    if m and (m.nivel or 0) > 36 and m.nivel <= 38 and van < 6 and R170.log[o.mision] == nil then van = van + 1 T.Tomar(o.mision) end
  end end
  local function altas()
    P.Pedir(true) P.Evaluar()
    local n = 0
    for i, paso in ipairs(P.Pasos(GUIA)) do
      if P.ev.mano[i] == 5 then for _, o in ipairs(paso.objetivos) do local m = o.mision and AlfaDatos.Mision(o.mision) if m and o.tipo ~= "entregar" and (m.nivel or 0) > 36 then n = n + 1 break end end end
    end
    return n
  end
  local a = altas()
  modo("arriesgado")
  local b = altas()
  print(fmt("MEDIDA pasos de más nivel a la mano: equilibrado %d, arriesgado %d", a, b))
  REVISA(b > a, "Arriesgado no cambia nada en la guía")
  modo("equilibrado")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
