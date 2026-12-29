-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9 (7): las zonas que le rinden a él cuentan al elegir a dónde ir.
--
-- «Su hora» ya sabía por zona cuánta experiencia sacaba y nadie lo leía: «Para ti» y la tanda ponían primero lo que en papel
-- da más, aunque a él esa zona le fuera mal. El caso: su guerrero de la Alianza, nivel 37, en Arathi.
--   Z1  jugando de verdad: 44 min o un solo día no bastan; con 45 min en dos días, sí. Lo del descanso no cuenta.
--   Z2  el efecto nunca pasa de 25 %, por más lejos que esté una zona de la otra; lo de hace dos niveles ya no vale
--   Z3  «Para ti»: lo de la zona que le va mal baja, lo de la que le va bien no; el renglón lo dice y el globo da las dos cifras
--   Z4  la tanda pesa igual y lo dice; sin muestra no se dice nada
--   Z5  una zona sin nada por hacer no se propone por haber rendido
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.9 zonas que rinden")
local N = R170.Entrar()
local Ru, Sh = R170.Ru, AlfaNucleo.SuHora
local Pt, Td = Ru.ParaTi, Ru.Tanda
local fmt = string.format
local function conTodo() return Pt.Estado() == "listo" and Td.Hecha() ~= nil end
local function calcular() Pt.Olvidar() Td.Olvidar() N.Emitir("SHOW_OPTIONS", "parati") R170.Cuadros(conTodo, 120, 30) return conTodo() end
-- lo guardado, como lo deja Alfa: { [zona] = { minutos por día, XP por hora, días, nivel } }
local function sembrar(z)
  Sh.Olvidar()
  local db = { v = 1, dias = {}, zonas = {} }
  for mapa, x in pairs(z) do
    local n = {}
    for i = 1, x[3] or 2 do n[tostring(20261200 + i)] = { s = x[1] * 60, x = x[2] * x[1] / 60, nv = x[4] or 37 } end
    db.zonas[tostring(mapa)] = { t = 1, misiones = { s = 1, x = 1, c = 0 }, n = n }
  end
  AlfaNucleoCharDB.suhora = db
end

local lista0, primeras, mala, buena
PASO("sin muestra, el orden de siempre y ni una palabra", function()
  sembrar({})
  if not REVISA(calcular(), "la cuenta no terminó") then return end
  lista0 = Pt.Lista("nivel") or {}
  local de = {}
  for i, f in ipairs(lista0) do
    if f.mapa and f.cand then
      if not de[f.mapa] then de[f.mapa] = i primeras = (primeras or 0) + 1 end
      mala = mala or f.mapa -- (la que hoy va primero)
      if f.mapa ~= mala then buena = buena or f.mapa end
    end
    REVISA(not Ru.LineaParaTi(f):find("rindes", 1, true), "sin muestra ya dice que rinde")
  end
  print(fmt("MEDIDA %d renglones de %d zonas; la que irá mal %s, la que irá bien %s", #lista0, primeras or 0, tostring(mala), tostring(buena)))
  REVISA(mala and buena, "la prueba necesita dos zonas")
end)
if not (mala and buena) then PRUEBA_FIN() return end
local function puesto(mapa)
  local l, p = Pt.Lista("nivel") or {}, nil
  for i, f in ipairs(l) do if f.mapa == mapa and f.cand then p = p or i end end
  return p, l
end

PASO("Z1: jugando, la muestra pide 45 minutos y dos días, sin lo del descanso", function()
  if not REVISA(Sh.Rinde, "nadie cuenta lo que rinde cada zona") then return end
  local mapa, dia, x = 1417, "20261220", 1000
  local a = { N.MiPosicion, N.MiPosicionMundo, date }
  N.MiPosicion = function() return mapa, 50, 50 end
  N.MiPosicionMundo = function() return 0, x, 2000 end
  date = function(f, ...) if f == "%Y%m%d" then return dia end return a[3](f, ...) end
  Sh.Olvidar() Sh.Tic()
  local function juega(minutos, porHora, descanso)
    for i = 1, minutos * 4 do
      NOW = NOW + Sh.CADA x = x + 15
      FIRE_EVENT("QUEST_TURNED_IN", 100 + i, 1, 0)
      N.Emitir("ALFA_XP", porHora / 240 * (descanso and 2 or 1), descanso and porHora / 240 or 0)
      Sh.Tic()
    end
  end
  local function zona(m) mapa = m juega(0) NOW = NOW + Sh.CADA Sh.Tic() end
  juega(30, 12000) zona(1424) juega(30, 24000)
  REVISA(not Sh.Rinde(1417), "con media hora ya lo dice")
  zona(1417) juega(30, 12000) zona(1424) juega(30, 24000)
  REVISA(not Sh.Rinde(1417), "con un solo día ya lo dice")
  dia = "20261221"
  zona(1417) juega(20, 12000, true)
  REVISA(Sh.Rinde(1417) == nil, "con una sola zona medida la compara con nada")
  zona(1424) juega(20, 24000)
  local r, b = Sh.Rinde(1417), Sh.Rinde(1424)
  if REVISA(r and b, "con 80 minutos en dos días no lo dice") then
    print(fmt("MEDIDA jugado: %d y %d XP por hora, factores %.2f y %.2f", r.porHora, b.porHora, r.factor, b.factor))
    REVISA(math.abs(r.porHora - 12000) < 700 and math.abs(b.porHora - 24000) < 1300, "el ritmo no es el que hizo (¿contó el descanso?)")
    REVISA(r.factor < 1 and b.factor > 1 and r.otra.mapa == 1424, "no compara una con otra")
  end
  N.MiPosicion, N.MiPosicionMundo, date = a[1], a[2], a[3]
end)

PASO("Z2: nunca más de 25 %, y lo de hace dos niveles no vale", function()
  if not Sh.Rinde then return REVISA(false, "no hay cuenta") end
  sembrar({ [mala] = { 60, 500 }, [buena] = { 60, 90000 } })
  REVISA(Sh.Rinde(mala).factor == 0.75 and Sh.Rinde(buena).factor == 1.25, "pasa de 25 %")
  sembrar({ [mala] = { 60, 500, 2, 35 }, [buena] = { 60, 90000 } })
  REVISA(not Sh.Rinde(mala) and not Sh.Rinde(buena), "cuenta lo que hacía dos niveles atrás")
end)

PASO("Z3: en «Para ti» baja la que le va mal y se dice por qué", function()
  sembrar({ [mala] = { 60, 8000 }, [buena] = { 60, 30000 } })
  REVISA(calcular(), "la cuenta no terminó")
  local p0 = {}
  for i, f in ipairs(lista0) do if f.mapa and f.cand and not p0[f.mapa] then p0[f.mapa] = i end end
  local pm, l = puesto(mala)
  local pb = puesto(buena)
  print(fmt("MEDIDA la mala del %d al %s, la buena del %d al %s", p0[mala], tostring(pm), p0[buena], tostring(pb)))
  REVISA(pb and pb <= p0[buena], "la que le rinde bajó")
  REVISA(not pm or pm >= p0[mala], "la que no le rinde subió")
  REVISA((pb or 99) < p0[buena] or (pm or 99) > p0[mala], "lo que le rinde no cambió nada")
  local dice = 0
  for _, f in ipairs(l) do
    local t = Ru.LineaParaTi(f)
    if f.mapa == buena and t:find("aquí rindes más", 1, true) or f.mapa == mala and t:find("aquí rindes menos", 1, true) then dice = dice + 1 end
    if f.mapa ~= buena and f.mapa ~= mala then REVISA(not t:find("rindes", 1, true), "lo dice de una zona sin muestra") end
  end
  REVISA(dice > 0, "no dice por qué")
  local t = Pt.TextoZona and Pt.TextoZona(buena)
  print("  " .. tostring(t))
  REVISA(t and t:find("30", 1, true) and t:find("8", 1, true) and t:find("sin contar el descanso", 1, true), "no da las dos cifras")
end)

PASO("Z4: la tanda pesa y lo dice", function()
  local r = Td.Hecha()
  local z = r and r.mapa
  if not REVISA(r and r.pasos and z, "sin tanda") then return end
  local otra = z == mala and buena or mala
  sembrar({ [z] = { 60, 30000 }, [otra] = { 60, 8000 } })
  REVISA(calcular(), "la cuenta no terminó")
  local e = Td.Estado()
  REVISA(Td.Hecha().mapa == z, "la zona que le rinde dejó de ser la elegida")
  REVISA(e.tuZona and e.tuZona:find("XP por hora", 1, true), "la tanda no lo dice: " .. tostring(e.tuZona))
  CUADROS_JUEGO(1, 30)
  REVISA(R170.Dice(Ru.ParaTiUI.vista, "sin contar el descanso"), "no se ve en la página")
  sembrar({})
  REVISA(calcular() and not Td.Estado().tuZona, "sin muestra lo dice")
end)

PASO("Z5: una zona ya hecha no vuelve por haber rendido", function()
  local antes = {}
  for q in pairs(R170.hechas) do antes[q] = true end
  AlfaDatos.Cada("misiones", function(q)
    local m = AlfaDatos.Mision(q)
    if m and m.zona == buena then R170.hechas[q] = true end
  end)
  for _, q in ipairs(AlfaDatos.MisionesDeZona(buena)) do R170.hechas[q] = true end
  FIRE_EVENT("QUEST_LOG_UPDATE") RUN_TIMERS(3)
  Ru.Disp.Olvidar()
  sembrar({ [mala] = { 60, 8000 }, [buena] = { 60, 30000 } })
  REVISA(calcular(), "la cuenta no terminó")
  local _, l = puesto(buena)
  for _, f in ipairs(l) do REVISA(not (f.cand and R170.hechas[f.qid]), "propone una ya hecha: " .. tostring(f.qid)) end
  REVISA(Td.Hecha().mapa ~= buena, "la tanda manda a la zona ya hecha")
  REVISA(Sh.Rinde and Sh.Rinde(buena), "la muestra de esa zona se perdió")
  R170.hechas = antes
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
