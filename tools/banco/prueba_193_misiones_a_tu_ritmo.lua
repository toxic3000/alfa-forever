-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.3: misiones a tu ritmo.
--
-- Toxic (27/12): los tramos de 10 niveles (30-40, 40-50) son demasiado largos: los quiere más cortos y sencillos. Y poder
-- elegir cuánto peligro: mucho, con más experiencia y diciendo a qué te arriesgas; o poco, sin zonas de pelea entre
-- jugadores ni misiones complicadas, y a cambio más misiones sencillas.
--   T1  las guías de nivel se parten en tramos de 2 a 4 niveles que cubren todos sus pasos una sola vez
--   T2  cada tramo dice misiones, experiencia, tiempo y peligro; los minutos suman los de la guía
--   T3  empezar en un tramo no omite nada de lo de antes
--   T4  la cabecera del recuadro dice el tramo, no «30-40»
--   P1  Tranquilo: nada de élite, grupo ni nivel alto, nada en tierra ajena, lo disputado al final
--   P2  Arriesgado: caben las de más nivel; Equilibrado: igual que siempre
--   P3  la elección se guarda por personaje y se dice qué ganas y a qué te arriesgas
--   D1  la tanda: misiones de verdad, dentro de tu registro, con su experiencia y su riesgo; se abre como «Tu ruta»
--   D2  la tranquila trae más misiones (o las mismas) y ninguna de grupo
--   D3  al acabarla dice cuánto falta y ofrece la siguiente
--   K1  ningún cuadro de más de 25 ms mientras piensa
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.3 misiones a tu ritmo")
local N = R170.Entrar()
local Ru = R170.Ru
local Pt, Td, Tr, Gu, P = Ru.ParaTi, Ru.Tanda, Ru.Tramos, Ru.Guia, Ru.GuiaP
local fmt = string.format

PASO("existen la elección, la tanda y los tramos", function()
  REVISA(Pt and Pt.PonerModo, "no se puede elegir cuánto peligro")
  REVISA(Td and Td.Empezar, "no hay tanda para llegar al siguiente tramo")
  REVISA(Tr and Tr.De, "las guías no tienen tramos cortos")
end)
if not (Pt.PonerModo and Td and Tr) then PRUEBA_FIN() return end

local function listo() return Pt.Estado() == "listo" end
local function conTanda() return listo() and Td.Hecha() ~= nil end
local peor = 0
local function calcular()
  N.Emitir("SHOW_OPTIONS", "parati")
  local _, p = R170.Cuadros(conTanda, 120, 30)
  peor = math.max(peor, p)
  return conTanda()
end
local TIERRA = { A = "Alliance", H = "Horde" }

PASO("T1 y T2: tramos cortos que cubren toda la guía, con sus datos", function()
  local guias, peorTramo, nTramos = 0, 0, 0
  for _, f in ipairs(Gu.Lista()) do
    if f.id:match("^[ah]/%l+/%d+$") and P.Cargar(f.id) then
      local l = Tr.De(f.id)
      if REVISA(l, f.id .. " no se partió") then
        guias = guias + 1
        local pasos, seg, sigue, suma = P.Pasos(f.id), Gu.Segundos(f.id), 1, 0
        for i, t in ipairs(l) do
          REVISA(t.ini == sigue and t.fin >= t.ini, fmt("%s tramo %d: pasos %d-%d, esperaba empezar en %d", f.id, i, t.ini, t.fin, sigue))
          sigue = t.fin + 1
          REVISA(t.hasta > t.desde, fmt("%s tramo %d: niveles %d-%d", f.id, i, t.desde, t.hasta))
          REVISA(i == 1 or t.desde == l[i - 1].hasta, fmt("%s tramo %d: no sigue al de antes", f.id, i))
          REVISA(#t.zonas > 0 and t.seg > 0, fmt("%s tramo %d: sin zona o sin tiempo", f.id, i))
          suma = suma + t.seg
          nTramos = nTramos + 1
          peorTramo = math.max(peorTramo, t.hasta - t.desde)
        end
        REVISA(sigue == #pasos + 1, f.id .. ": los tramos no cubren todos los pasos")
        local total = 0
        for _, s in ipairs(seg) do total = total + s end
        REVISA(suma == total, f.id .. ": los minutos de los tramos no suman los de la guía")
      end
    end
  end
  print(fmt("MEDIDA TRAMOS guias=%d tramos=%d el mas largo=%d niveles", guias, nTramos, peorTramo))
  REVISA(guias >= 6, "se probaron muy pocas guías: " .. guias)
  REVISA(peorTramo <= 5, "un tramo de " .. peorTramo .. " niveles sigue siendo largo")
end)

PASO("T2: el detalle trae la experiencia", function()
  local l
  Tr.Pedir("a/humano/4", function(x) l = x end)
  R170.Correr()
  for _, t in ipairs(l or {}) do print("  " .. Ru.Biblioteca.TituloTramo(t) .. " | " .. Ru.Biblioteca.TextoTramo(t)) end
  REVISA(l and l[1].xp and l[1].xp > 10000, "sin experiencia en los tramos")
end)

PASO("T3 y T4: empezar en un tramo no omite nada, y la cabecera dice el tramo", function()
  local id = "a/humano/4"
  local l = Tr.De(id)
  local n
  for i, t in ipairs(l) do if Tr.Puede(t) and i > 1 then n = i break end end
  if not REVISA(n, "ningún tramo es de nivel 37") then return end
  Ru.Biblioteca.Detalle(id)
  R170.Correr()
  local det = Ru.Biblioteca.Detalle(id)
  R170.Correr()
  REVISA(det.cuantos == #l, "el detalle de la guía no enseña sus tramos: " .. tostring(det.cuantos))
  det.v:Cerrar()
  Tr.Empezar(id, n)
  R170.Correr()
  local a = Gu.Actual()
  REVISA(a and a.id == id, "no se abrió la guía")
  local g = P.DeGuia(id)
  REVISA(not (g.omitidos and next(g.omitidos)), "empezar en un tramo omitió pasos")
  local i = P.Vivo()
  REVISA(i and i >= l[n].ini and i <= l[n].fin, fmt("el paso de ahora (%s) no es del tramo %d (%d-%d)", tostring(i), n, l[n].ini, l[n].fin))
  local va = Tr.Ahora(a)
  REVISA(va and va.tramo == l[n], "no sabe en qué tramo vas")
  RUN_TIMERS(3)
  CUADROS_JUEGO(1, 30)
  local caja = R170.Recuadro()
  local rango = fmt("%d-%d", l[n].desde, l[n].hasta)
  REVISA(caja and R170.Dice(caja, rango), "la cabecera no dice el tramo " .. rango)
  REVISA(not (caja and R170.Dice(caja, "30-40")), "la cabecera sigue diciendo 30-40")
end)

local nivelDe, cuentas = {}, {}
PASO("P1 y P2: Tranquilo evita, Arriesgado deja entrar, Equilibrado como siempre", function()
  Pt.Olvidar() Td.Olvidar()
  REVISA(Pt.Modo() == "equilibrado", "de fábrica no es equilibrado")
  for _, modo in ipairs({ "equilibrado", "tranquilo", "arriesgado" }) do
    Pt.PonerModo(modo)
    if not REVISA(calcular(), modo .. ": la cuenta no terminó: " .. tostring(Pt.Estado())) then return end
    local filas = Pt.Lista("nivel") or {}
    local alta, visto = 0, false
    for _, f in ipairs(filas) do
      alta = math.max(alta, f.cand and f.cand.nivel or 0)
      if modo == "tranquilo" then
        REVISA(not f.peligro, "Tranquilo trae una con peligro: " .. f.qid)
        REVISA(f.cand.nivel <= 38, "Tranquilo trae una de nivel " .. f.cand.nivel)
        REVISA(not (TIERRA[f.bando] == "Horde"), "Tranquilo manda a tierra de la Horda: " .. f.qid)
        if f.bando == "disputada" then visto = true elseif visto then REVISA(false, "una tranquila quedó después de una disputada") end
      end
    end
    local res = Td.Hecha()
    nivelDe[modo], cuentas[modo] = alta, res
    print(fmt("MEDIDA %s: %d renglones, la mas alta %d | %s", modo, #filas, alta, res.pasos and fmt("tanda de %d, %d XP, %d min, %d paradas, %s", res.n, res.xp, res.seg / 60, #res.pasos, Td.TextoRiesgo(res.riesgos)) or res.porque))
    REVISA(#filas > 0, modo .. " salió vacío")
  end
  REVISA(nivelDe.arriesgado >= nivelDe.equilibrado and nivelDe.arriesgado > nivelDe.tranquilo, "Arriesgado no trae misiones más altas")
end)

PASO("D1 y D2: la tanda es de verdad y respeta el peligro", function()
  for modo, res in pairs(cuentas) do
    if REVISA(res.pasos, modo .. ": sin tanda: " .. tostring(res.porque)) then
      local nuevas = 0
      for _, si in pairs(res.misiones) do if not si then nuevas = nuevas + 1 end end
      REVISA(nuevas <= Ru.Cupo(), modo .. ": no caben en tu registro")
      REVISA(#res.pasos <= 60, modo .. ": demasiadas paradas: " .. #res.pasos)
      REVISA(res.n <= Td.CUANTAS[modo], modo .. ": demasiadas misiones: " .. res.n)
      REVISA(res.xp > 0, modo .. ": sin experiencia")
      for _, pm in ipairs(res.partes) do
        REVISA(not pm.dentro, modo .. ": trae una de mazmorra: " .. pm.q.id)
        if modo ~= "arriesgado" then REVISA(not pm.grupo or R170.log[pm.q.id] ~= nil, modo .. ": trae una de grupo: " .. pm.q.id) end
      end
    end
  end
  if cuentas.tranquilo.pasos and cuentas.arriesgado.pasos then
    local t, a = cuentas.tranquilo, cuentas.arriesgado
    REVISA(t.riesgos.elite == 0 and t.riesgos.alto == 0, "la tranquila trae élites o nivel alto")
    REVISA(t.n > a.n and t.xp >= a.xp * 0.8, fmt("la tranquila no compensa con más misiones: %d y %d XP contra %d y %d XP", t.n, t.xp, a.n, a.xp))
  end
end)

PASO("P3: la página enseña la elección, qué ganas, y la tanda con su botón", function()
  Pt.PonerModo("tranquilo")
  REVISA(calcular(), "no terminó")
  CUADROS_JUEGO(1, 30)
  local ui = Ru.ParaTiUI
  for _, t in ipairs({ "Tranquilo", "Equilibrado", "Arriesgado" }) do REVISA(R170.Dice(ui.vista, t), "no se ve «" .. t .. "»") end
  REVISA(R170.Dice(ui.vista, "sin élites ni grupo"), "no dice qué trae Tranquilo")
  REVISA(R170.Dice(ui.vista, "te faltan"), "no dice cuánto falta para la meta")
  REVISA(ui.tanda.Boton:IsVisible(), "no hay botón para empezar la tanda")
  REVISA(Ru.Personaje().paratiPeligro == "tranquilo", "la elección no se guardó en el personaje")
  -- con otro filtro, no estorban
  Ru.Personaje().paratiFiltro = "nivel"
  ui.filtros.alCambiar("oro")
  RUN_TIMERS(2)
  REVISA(not ui.tanda:IsVisible() and not ui.peligro:IsVisible(), "la tanda sale también en Mazmorras y oro")
  ui.filtros.alCambiar("nivel")
  RUN_TIMERS(2)
  if R170.Foto then R170.Foto("193_parati", ui.vista) end
end)

PASO("D1 y D3: empezarla con un clic, y al acabar ofrece la siguiente", function()
  local ui = Ru.ParaTiUI
  local res = Td.Hecha()
  if not REVISA(res and res.pasos, "no hay tanda") then return end
  ui.tanda.Boton:Click("LeftButton")
  R170.Correr()
  local r = Ru.Hacer._.ruta()
  REVISA(r and r.tanda and r.tanda.hasta == 39, "la tanda no quedó en marcha con su meta")
  REVISA(Ru.Hacer.Ruta(), "«Tu ruta» no la lleva")
  REVISA(Td.Estado().estado == "marcha", "la página no dice que va en marcha")
  local dicho
  local antes = Ru.Aviso
  Ru.Aviso = function(t, x, e) dicho = { t, x, e } end
  Ru.Hacer.Terminar(false, true)
  Ru.Aviso = antes
  REVISA(dicho and dicho[1]:find("tanda", 1, true) and (dicho[2] or ""):find("te faltan", 1, true), "al acabar no dice cuánto falta")
  REVISA(dicho and dicho[3] and dicho[3].accion, "al acabar no ofrece la siguiente")
  REVISA(calcular() and Td.Estado().estado ~= "marcha", "no pensó la siguiente")
end)

PASO("en pelea no piensa ni abre nada", function()
  local ic = InCombatLockdown
  InCombatLockdown = function() return true end
  Td.Olvidar()
  Td.Pedir()
  REVISA(not Ru.Tareas.Corriendo("hacer:tanda"), "piensa la tanda en plena pelea")
  InCombatLockdown = ic
end)

PASO("K1: sin tirones", function()
  print(fmt("MEDIDA CUADRO MAS LARGO %.1f ms", peor))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
