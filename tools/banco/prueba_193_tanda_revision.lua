-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.3: lo que encontró la revisión de la tanda, el peligro y los tramos (27/12).
--   R1  con todo ya aceptado, la tanda se arma con lo que traes
--   R2  registro lleno: lo dice, no «no hay misiones de tu nivel»
--   R3  la pediste en pelea y subiste de nivel: al acabar se piensa y se abre sola
--   R4  abierta la página en pelea: al acabar se piensa sola
--   R5  te alejaste: se piensa otra vez
--   R6  «Ver la siguiente» abre «Subir de nivel», aunque estuvieras en otro filtro
--   R7  en el nivel más alto aún se puede cambiar el peligro
--   R8  recién elegido Tranquilo, en pelea, no se enseña lo peligroso de la lista de antes
--   R9  «Empezar aquí» también sirve con «Seguirla en su orden»
--   R10 pintar la cabecera no pide los datos de las misiones; el detalle sí trae la experiencia
--   R11 el nombre de la tanda sigue al acomodarla
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.3 tanda, revisión")
local N = R170.Entrar()
local Ru = R170.Ru
local Pt, Td, Tr, Gu, P = Ru.ParaTi, Ru.Tanda, Ru.Tramos, Ru.Guia, Ru.GuiaP
if not (Td and Tr and Pt.PonerModo) then PASO("existe", function() REVISA(false, "no hay tanda") end) PRUEBA_FIN() return end
local ic = InCombatLockdown
local function pelea(si) InCombatLockdown = si and function() return true end or ic if not si then FIRE_EVENT("PLAYER_REGEN_ENABLED") end end
local function lista() return Pt.Estado() == "listo" and Td.Hecha() ~= nil end
local function calcular() N.Emitir("SHOW_OPTIONS", "parati") R170.Cuadros(lista, 120, 30) return lista() end

PASO("R1: con todo aceptado, se arma con lo que traes", function()
  REVISA(calcular(), "no terminó")
  local libre = Pt.Libre
  Pt.Libre = function() return false end -- (no queda ninguna por tomar)
  Td.Olvidar()
  REVISA(calcular(), "no terminó sin candidatas")
  Pt.Libre = libre
  local res = Td.Hecha()
  if REVISA(res and res.pasos, "ignora lo que ya traes: " .. tostring(res and res.porque)) then
    print("MEDIDA lo que traes:", res.n, res.xp)
    for _, si in pairs(res.misiones) do REVISA(si, "trae una que no llevas") end
  end
end)

PASO("R2: con el registro lleno, lo dice", function()
  local cupo, antes = Ru.Cupo, R170.orden
  local log = R170.log
  R170.Poner({}) Ru.Cupo = function() return 0 end
  Td.Olvidar()
  REVISA(calcular(), "no terminó")
  local e = Td.Estado()
  REVISA(e.estado == "nada" and e.texto:find("lleno", 1, true), "no dice que está lleno: " .. tostring(e.texto))
  Ru.Cupo, R170.orden, R170.log = cupo, antes, log
  Td.Olvidar()
end)

PASO("R12: lleno, y con objetivos sin lugar, sale lo que traes", function()
  local cupo, revisar = Ru.Cupo, Ru.Cerrar.RevisarAhora
  Ru.Cupo = function() return 0 end
  local sin = {}
  Ru.Cerrar.RevisarAhora = function(...)
    local l = revisar(...)
    for _, it in ipairs(l) do
      if it.enLog and it.pm and not it.listo and it.pm.fin and it.pm.fin.map and #it.pm.objetivos > 0 then
        it.pm.objetivos = { { t = "complete", quest = it.id } }
        sin[it.id] = true
      end
    end
    return l
  end
  Td.Olvidar()
  REVISA(calcular(), "no terminó")
  local res, n = Td.Hecha(), 0
  for q in pairs(res and res.misiones or {}) do if sin[q] then n = n + 1 end end
  REVISA(res and res.pasos, "lleno: no ofrece lo que traes: " .. tostring(res and res.porque))
  REVISA(next(sin) and n > 0, "deja fuera las que no dicen dónde se hacen")
  Ru.Cupo, Ru.Cerrar.RevisarAhora = cupo, revisar
  Td.Olvidar()
end)

PASO("R5: si te alejas, se piensa otra vez", function()
  REVISA(calcular(), "no terminó")
  local aqui = Ru.Aqui
  Ru.Aqui = function() return { map = 1417, x = 0.80, y = 0.70 } end
  REVISA(Td.Hecha() == nil, "sigue valiendo la de donde estabas")
  Ru.Aqui = aqui
  REVISA(Td.Hecha() ~= nil, "aquí mismo sí vale")
end)

PASO("R4: abierta en pelea, se piensa al acabar", function()
  Td.Olvidar()
  pelea(true)
  N.RehacerPagina(Ru.ParaTiUI.vista)
  Td.Pedir()
  REVISA(Td.Hecha() == nil, "la pensó en plena pelea")
  pelea(false)
  R170.Cuadros(lista, 60, 30)
  REVISA(Td.Hecha() ~= nil, "al acabar la pelea nadie la pidió")
end)

PASO("R3: pedida en pelea y subiste de nivel: se abre sola", function()
  pelea(true)
  Td.Empezar()
  R170.nivel = 38
  FIRE_EVENT("PLAYER_LEVEL_UP", 38)
  pelea(false)
  R170.Cuadros(function() return Ru.Hacer._.ruta() ~= nil end, 120, 30)
  local r = Ru.Hacer._.ruta()
  REVISA(r and r.tanda, "se perdió lo que pediste en la pelea")
end)

PASO("R11 y R6: su nombre sigue, y «Ver la siguiente» la enseña", function()
  REVISA(Ru.Hacer._.nombre() == "Tu tanda", "al acomodarla cambia de nombre")
  local dicho
  local antes = Ru.Aviso
  Ru.Aviso = function(t, x, e) dicho = e end
  Ru.Hacer.Terminar(false, true)
  Ru.Aviso = antes
  REVISA(Ru.Hacer._.nombre() == "Tu ruta", "una ruta normal se llama tanda")
  Ru.ParaTiUI.filtros.alCambiar("oro")
  RUN_TIMERS(2)
  if REVISA(dicho and dicho.accion, "sin botón") then dicho.accion.alClic() end
  RUN_TIMERS(2)
  REVISA(Ru.ParaTiUI.tanda:IsVisible(), "«Ver la siguiente» no enseña la tanda")
end)

PASO("R8: recién elegido Tranquilo en pelea, nada peligroso", function()
  Pt.PonerModo("arriesgado")
  REVISA(calcular(), "no terminó")
  local peligrosas = 0
  for _, f in ipairs(Pt.Lista("nivel")) do if f.peligro then peligrosas = peligrosas + 1 end end
  REVISA(peligrosas > 0, "la prueba necesita alguna peligrosa")
  pelea(true)
  Pt.PonerModo("tranquilo")
  for _, f in ipairs(Pt.Lista("nivel")) do REVISA(not f.peligro and f.cand.nivel <= 39, "enseña una peligrosa: " .. f.qid) end
  pelea(false)
  Pt.PonerModo("equilibrado")
end)

PASO("R9 y R10: empezar en un tramo con «en su orden», y sin datos en la cabecera", function()
  local id = "a/humano/4"
  P.Cargar(id)
  local leidas, mision = 0, AlfaDatos.Mision
  AlfaDatos.Mision = function(...) leidas = leidas + 1 return mision(...) end
  local l = Tr.De(id)
  AlfaDatos.Mision = mision
  REVISA(leidas == 0, "partir la guía leyó " .. leidas .. " misiones")
  local trae
  Tr.Pedir(id, function(x) trae = x end)
  R170.Correr()
  REVISA(trae and trae[1].xp and trae[1].xp > 0, "el detalle no trae la experiencia")
  Ru.Biblioteca.Seguir(id)
  R170.Correr()
  P.DeGuia(id, true).alDiaNo = true
  P.Evaluar()
  local n
  for i, t in ipairs(l) do if Tr.Puede(t) and not (P.Vivo() >= t.ini and P.Vivo() <= t.fin) then n = i end end
  if REVISA(n, "sin tramo que probar") then
    Tr.Empezar(id, n)
    R170.Correr()
    local i = P.Vivo()
    REVISA(i >= l[n].ini and i <= l[n].fin, "no se movió: paso " .. i)
    REVISA(not next(P.DeGuia(id).omitidos or {}), "omitió pasos")
  end
end)

PASO("R7: en el nivel más alto se puede cambiar el peligro", function()
  R170.nivel = Ru.XP.Max()
  FIRE_EVENT("PLAYER_LEVEL_UP", R170.nivel)
  Pt.AbrirNivel()
  R170.Cuadros(function() return Pt.Estado() == "listo" end, 90, 30)
  RUN_TIMERS(2)
  REVISA(Ru.ParaTiUI.peligro:IsVisible(), "el selector se escondió con el peligro puesto")
  REVISA(not Ru.ParaTiUI.tanda:IsVisible(), "ofrece una tanda sin nivel que subir")
end)
PRUEBA_FIN()
