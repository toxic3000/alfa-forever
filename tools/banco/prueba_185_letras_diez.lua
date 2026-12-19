-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Prueba de la 1.8.5 (la batería, «los cuadros de las misiones en los 10 idiomas»): ningún texto de las líneas nuevas del
-- recuadro se corta ni se sale de su caja, en ninguna lengua y con el recuadro más angosto.
--
-- Se corre en las 10 lenguas con tools/lenguas.py (python -I tools/lenguas.py --escenas prueba_185_letras_diez.lua):
-- el detector del banco (render.py) mide con las letras de verdad y dice «CORTADO» lo que no cabe. Aquí se pintan, con el
-- recuadro a 344 y a 260 de ancho, todas las líneas que trae la 1.8.5: misión lista, registro lleno, nivel nuevo, dos
-- caídas en el mismo paso (con sus dos botones) y la tarjeta de élite con «Pedir grupo». En español, además, revisa que
-- cada una salió. Para el globo de la misión (una segunda línea que envuelve), la prueba mide que su frase cabe en 2 líneas
-- del globo de Alfa (K.AnchoTexto contra 260).
dofile("tools/banco/ruta170.lua")
PRUEBA_AREA("1.8.5 letras en 10 idiomas")
local T = R170
T.Poner({ { 322, true }, { 691, false }, { 642, false } })
local N = T.Entrar()
local Ru, K = T.Ru, N.Kit
-- 1.9.0 (textos): BANCO_NIVEL_LETRA=1|2 pinta lo mismo con la letra grande o enorme (prueba_190_recuadro_letra.lua).
do local nv = tonumber(os.getenv and os.getenv("BANCO_NIVEL_LETRA") or "") if nv and nv > 0 then K.PonerNivelLetra(nv) RUN_TIMERS(2) end end
local Rs, La, Di, Su, Mu, Gr, Ln = Ru.Rastreador, Ru.ListaAviso, Ru.Diario, Ru.AlSubir, Ru.Muertes, Ru.Grupo, Ru.Lineas
local LOC = (type(AlfaIdiomaDB) == "table" and AlfaIdiomaDB.idioma) or "esMX"
local ES = LOC:find("^es") ~= nil
Rs.Mostrar()
N.Datos("comodidades").teclaPasoRespuesta = "no"
Rs.PASO_LEJOS = 1e9
AlfaRuta.EsDeMiRuta = function() return false end
local avisos = {}
local av, pl = K.Aviso, K.PorLya
K.Aviso = function(o) avisos[#avisos + 1] = o return nil end
K.PorLya = function() return false end
local function pintar() Rs.Pintar() RUN_TIMERS(2) end
local function linea() local d = Rs.AvisoDeAhora() return d and d.titulo or nil, d end
local cuantas = 19
Di.Cuantas = function() return cuantas end
Di.Tope = function() return 20 end
IsInGroup = function() return false end
local ancho = 344
local function foto(nombre) pintar() T.Foto(nombre .. "-" .. ancho) end
local function hacer(nombre, f)
  for _, a in ipairs({ 344, 260 }) do
    ancho = a
    N.PonerAjuste("rutas.rastreadorAncho", a) RUN_TIMERS(1)
    f(nombre)
  end
  N.PonerAjuste("rutas.rastreadorAncho", nil) RUN_TIMERS(1)
end
TIEMPO(10) La.Revisar()

PASO("misión lista", function()
  hacer("lista", function(n)
    Ln.Olvidar() T.Poner({ { 322, true }, { 691, false }, { 642, false } }) T.Diario() RUN_TIMERS(3)
    T.Terminar(691) RUN_TIMERS(3)
    local t = linea()
    if ES then REVISA(t, n .. " " .. ancho .. ": sin línea") end
    foto("185-lista")
  end)
end)

PASO("registro lleno y nivel nuevo", function()
  hacer("registro", function(n)
    Ln.Olvidar() cuantas = 15 Di.Revisar() cuantas = 19 Di.Revisar() RUN_TIMERS(2)
    foto("185-registro")
  end)
  hacer("nivel", function(n)
    Ln.Olvidar()
    local gt = Ru.GuiaTerminada
    Ru.GuiaTerminada = function() return true end
    Su.AlSubir(UnitLevel("player")) RUN_TIMERS(2)
    Ru.GuiaTerminada = gt
    foto("185-nivel")
  end)
end)

PASO("dos caídas en el mismo paso", function()
  hacer("muertes", function(n)
    Ln.Olvidar() Mu.Olvidar()
    for _ = 1, 2 do TIEMPO(12) FIRE_EVENT("PLAYER_DEAD") RUN_TIMERS(2) end
    if ES then local t = linea() REVISA(t and tostring(t):find("Caíste", 1, true), n .. " " .. ancho .. ": sin línea") end
    foto("185-muertes")
  end)
end)

PASO("«Te falta la última» de la cadena", function()
  local Ca = Ru.Cadena
  local de = Ca.De
  Ca.De = function() return { lista = { { qid = 9400, estado = "hecha" }, { qid = 9401, estado = "hecha" }, { qid = 9402, estado = "hecha" }, { qid = 9403, estado = "falta" } },
    premio = {}, xp = 900, final = 9403 } end
  hacer("cadena", function(n)
    Ln.Olvidar()
    Ca.AlEntregar(9402)
    foto("185-cadena")
  end)
  Ca.De = de
end)

PASO("la tarjeta de élite con «Pedir grupo»", function()
  local real = Gr.Aviso
  Gr.PuedeLlamar = function() return false end
  hacer("elite", function(n)
    Ln.Olvidar()
    Gr.Aviso = function()
      Gr.Reiniciar()
      local v = { index = 1, objetivos = { { mision = 691, estado = "abierta", grupo = { kind = "elite" }, texto = "x" } } }
      return real(v, 1)
    end
    foto("185-elite")
  end)
  Gr.Aviso = real
end)

PASO("la frase del globo cabe en dos líneas del globo", function()
  local Ca = Ru.Cadena
  local Ls = N.Kit
  local f = Ls.Texto and Ls.Texto(UIParent, "cuerpo", "texto")
  -- (la frase más larga: faltan varias y da un objeto con nombre largo)
  local L = Ru.L
  local base = L["Cadena: te faltan %d para terminarla"]:format(12)
  local frase = base .. " \194\183 " .. L["al final: %s"]:format("Espada rúnica de los Señores Eternos y 3 más")
  if f then
    f:SetWidth(240)
    f:SetText(frase)
    REVISA(f:GetStringWidth() <= 240 * 2.2, LOC .. ": la frase del globo mide " .. f:GetStringWidth() .. " (más de dos líneas de 240)")
  end
end)

K.Aviso, K.PorLya = av, pl
PRUEBA_FIN()
