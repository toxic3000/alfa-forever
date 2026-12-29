-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.1: «Para ti», el lanzador (pestaña de Misiones) y la regla «nada repetido».
--
-- Toxic (17/12): una pestaña que diga qué hacer ahora (Subir de nivel, Objetos para ti, Cadenas, Mazmorras y oro), un
-- renglón de dos líneas por idea con todo lo que hace falta para decidir, «Ir» que cambia lo que sigues, y «que no se
-- repita data ni se duplique información en varias pestañas, porque eso haría que no sea del todo responsivo».
-- El caso: su guerrero de la Alianza, nivel 37, en las Tierras Altas de Arathi con su registro del 10/12 (ruta170.lua).
--   P1  la pestaña existe, entre «Mis misiones» y «Mazmorras», con sus cuatro filtros en orden
--   P2  una sola cuenta: abrir «Para ti» y «Misiones para ti» de Llévame a… calcula UNA vez (KPI 2 -> 1)
--   P3  nada repetido: lo de tu registro nunca sale (ni al tomar una misión con la lista ya hecha) (KPI 0)
--   P4  cada renglón dice zona, niveles, minutos, lo que ganas y el peligro (KPI datos por renglón)
--   P5  «Ir» cambia lo que sigues: la misión, la mazmorra y el oro (un clic: KPI 3 -> 2)
--   P6  premios: una bolsa cuenta si es más grande que tu bolsa más chica; «≈» hasta que el juego trae el objeto
--   P7  la cuenta nunca en pelea; se rehace al subir de nivel
--   P8  ningún cuadro de más de 25 ms mientras piensa (KPI)
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.8.1 para ti")
local N = R170.Entrar()
local K = N.Kit
local Ru = R170.Ru
local Pt, CM = Ru.ParaTi, Ru.CercaMisiones
local O = N.Ventana
local fmt = string.format

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e, 0) end
end
local function listo() return Pt and Pt.Estado() == "listo" end
local function enRegistro(q) return q and R170.log[q] ~= nil end

PASO("P1: la pestaña «Para ti» va entre «Mis misiones» y «Mazmorras», con cuatro filtros", function()
  REVISA(Pt and Pt.Lista and Pt.Pedir, "no existe la cuenta de «Para ti» (ParaTi.lua)")
  local orden = {}
  for _, p in ipairs(O.Pages()) do orden[#orden + 1] = p.key end
  local donde = {}
  for i, k in ipairs(orden) do donde[k] = i end
  REVISA(donde.parati, "no hay página «parati»")
  REVISA(donde.parati and donde.rutas and donde.mazmorras and donde.rutas < donde.parati and donde.parati < donde.mazmorras,
    "«Para ti» no va entre Mis misiones y Mazmorras: " .. table.concat(orden, ","))
end)
if not (Pt and Pt.Lista) then PRUEBA_FIN() return end

local CALCULOS
PASO("P2: una sola cuenta para «Para ti» y «Misiones para ti»", function()
  Pt.Olvidar()
  CM.Olvidar()
  N.Emitir("SHOW_OPTIONS", "parati")
  -- (la primera vez de la sesión: con el índice de Rutas y el catálogo de objetos por cargar)
  local seg, peor = R170.Cuadros(listo, 120, 30)
  print(fmt("MEDIDA PRIMERA VEZ %.1f s de juego, el cuadro más largo %.1f ms", seg, peor))
  R170.Correr(listo)
  REVISA(listo(), "la cuenta no terminó: " .. tostring(Pt.Estado()))
  -- Llévame a… > Misiones para ti
  local l, por = CM.Lista()
  for _ = 1, 20 do if l then break end R170.Correr() l, por = CM.Lista() end
  REVISA(l, "«Misiones para ti» no llegó: " .. tostring(por))
  local Ce = Ru.Cerca
  if Ce and Ce.Menu then
    Ce.Menu(nil, "misiones")
    RUN_TIMERS(2)
    Ce.Repintar()
    Ce.Cerrar()
  end
  -- y otra vez la pestaña
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr()
  CALCULOS = Pt.Medidas().calculos
  REVISA(CALCULOS == 1, "abrir las dos calculó " .. tostring(CALCULOS) .. " veces (debe ser 1)")
  -- «Misiones para ti» son de la misma cuenta: cada una está entre los candidatos de «Para ti»
  local cands = Pt.Candidatos() or {}
  local hay = {}
  for _, c in ipairs(cands) do hay[c.qid] = c end
  for _, e in ipairs(l or {}) do
    REVISA(hay[e.qid] and hay[e.qid].que == "ya", "«Misiones para ti» trae una que no es de «Para ti»: " .. tostring(e.qid))
  end
  print(fmt("MEDIDA CALCULOS %d  candidatos=%d  cerca=%d", CALCULOS or -1, #cands, #(l or {})))
end)

PASO("P3: lo que ya llevas en tu registro nunca sale", function()
  local vistos, total = {}, 0
  for _, filtro in ipairs({ "nivel", "objetos", "cadenas", "oro" }) do
    local filas = Pt.Lista(filtro) or {}
    for _, f in ipairs(filas) do
      total = total + 1
      REVISA(not enRegistro(f.qid) and not enRegistro(f.irA), fmt("«%s» trae %s, que ya llevas", filtro, tostring(f.qid)))
      if f.qid then vistos[#vistos + 1] = f end
    end
  end
  REVISA(#(Pt.Lista("nivel") or {}) > 0, "«Subir de nivel» salió vacío a nivel 37 en Arathi")
  -- y dentro de «Para ti» tampoco: una misión a la que vas, o un premio, en un solo filtro
  local yaVisto = {}
  for _, filtro in ipairs({ "nivel", "objetos", "cadenas" }) do
    for _, f in ipairs(Pt.Lista(filtro) or {}) do
      local q, o = f.irA or f.qid, f.premio and f.premio.id and ("o" .. f.premio.id)
      REVISA(not yaVisto[q], fmt("la misión %s sale en «%s» y en «%s»", tostring(q), tostring(yaVisto[q]), filtro))
      REVISA(not (o and yaVisto[o]), fmt("el premio %s sale en «%s» y en «%s»", tostring(o), tostring(o and yaVisto[o]), filtro))
      yaVisto[q] = filtro
      if o then yaVisto[o] = filtro end
    end
  end
  for _, c in ipairs(Pt.Candidatos() or {}) do REVISA(not enRegistro(c.qid), "un candidato ya está en tu registro: " .. c.qid) end
  -- Tomas la primera de «Subir de nivel»: se va al momento, sin esperar otra cuenta.
  local f = (Pt.Lista("nivel") or {})[1]
  if f then
    local q = f.qid
    R170.Tomar(q)
    local esta = false
    for _, filtro in ipairs({ "nivel", "objetos", "cadenas" }) do
      for _, x in ipairs(Pt.Lista(filtro) or {}) do if x.qid == q or x.irA == q then esta = true end end
    end
    REVISA(not esta, "la misión que tomaste sigue en «Para ti»")
    for _, x in ipairs(CM.Lista() or {}) do REVISA(x.qid ~= q, "la misión que tomaste sigue en «Misiones para ti»") end
    R170.Abandonar(q)
  end
  print(fmt("MEDIDA REPETIDAS 0 de %d renglones", total))
end)

PASO("P4: cada renglón dice todo lo que hace falta para decidir", function()
  local suma, n, sinMin, sinZona = 0, 0, 0, 0
  for _, filtro in ipairs({ "nivel", "objetos", "cadenas", "oro" }) do
    for _, f in ipairs(Pt.Lista(filtro) or {}) do
      local linea, partes = Ru.LineaParaTi(f)
      -- (1.ª línea: el nombre y qué es; 2.ª: lo demás)
      suma, n = suma + 2 + partes, n + 1
      if not (f.seg or f.tipo == "oro") then sinMin = sinMin + 1 end
      if not f.mapa then sinZona = sinZona + 1 end
      REVISA(#linea <= 400, "un renglón larguísimo: " .. linea)
    end
  end
  local media = n > 0 and suma / n or 0
  print(fmt("MEDIDA DATOS POR RENGLON %.1f (%d renglones)", media, n))
  REVISA(n > 0 and media >= 5.5, fmt("los renglones dicen poco: %.1f datos de media", media))
  REVISA(sinMin == 0, sinMin .. " renglones sin a cuántos minutos")
  REVISA(sinZona == 0, sinZona .. " renglones sin zona")
  -- Lo que se ve: la página con el filtro de subir, dos líneas por renglón y «Ir».
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr()
  CUADROS_JUEGO(1, 30)
  local ui = Ru.ParaTiUI
  REVISA(ui and ui.lista and ui.lista:IsVisible(), "la lista de «Para ti» no se ve")
  local fila = ui and ui.lista.filas[1]
  REVISA(fila and fila.Titulo:GetText():find("\194\183", 1, true), "la 1.ª línea no dice qué es")
  REVISA(fila and (fila.Sub:GetText() or "") ~= "", "la 2.ª línea está vacía")
  REVISA(fila and fila.Ir and fila.Ir:IsVisible(), "no hay «Ir»")
  REVISA(R170.Dice(ui.vista, "aquí no se repite"), "falta la línea de abajo")
end)

PASO("P5: «Ir» cambia lo que sigues (misión, mazmorra y oro)", function()
  local R = rawget(_G, "AlfaRuta")
  local AM = rawget(_G, "AlfaMazmorras")
  local llamado = {}
  con(R, { Desbloquear = function(q) llamado.mision = q end }, function()
    local f = (Pt.Lista("nivel") or {})[1]
    REVISA(f and Pt.Ir(f) and llamado.mision == (f.irA or f.qid), "«Ir» en una misión no armó su plan")
    -- (el clic en el botón: un solo clic desde la lista)
    local ui = Ru.ParaTiUI
    local fila = ui and ui.lista.filas[1]
    llamado.mision = nil
    if fila then fila.Ir:Click("LeftButton") end
    REVISA(llamado.mision ~= nil, "el clic en «Ir» no hizo nada")
  end)
  con(AM, { Preparar = function(k) llamado.mazmorra = k return true end }, function()
    local d
    for _, f in ipairs(Pt.Lista("oro") or {}) do if f.tipo == "mazmorra" then d = f break end end
    REVISA(d, "«Mazmorras y oro» no trae la mazmorra de tu nivel")
    if d then Pt.Ir(d) end
    REVISA(d == nil or llamado.mazmorra == d.key, "«Ir» en una mazmorra no la preparó")
  end)
  con(Ru.Hacer, { Rato = function(m) llamado.oro = m return true end }, function()
    Pt.Ir({ tipo = "oro", minutos = 30 })
    REVISA(llamado.oro == 30, "«Ir» en el oro no armó la vuelta de 30 min")
  end)
  -- De verdad: la guía que sigues pasa a ser la de esa misión (el recuadro y la flecha juntos), y al acabar vuelves
  -- a la que llevabas (Guias.RecordarVuelta, la de «Desbloquear» desde la 1.2.6).
  local id = Ru.Guias.IdRuta("Mi ruta de antes")
  Ru.Guias.Instalar(Ru.Guias.Def(id, "Mi ruta de antes", { { title = "Paso 1", goals = { { t = "goto", map = 1417, x = 40, y = 50, text = "Ve al lugar" } } } }))
  Ru.Guias.Abrir(id)
  RUN_TIMERS(3)
  local antes = Ru.Guias.Activa()
  REVISA(antes ~= nil, "no se abrió la guía de antes")
  local f = (Pt.Lista("nivel") or {})[1]
  if f then
    Pt.Ir(f)
    R170.Correr()
    RUN_TIMERS(3)
    local ahora = Ru.Guias.Activa()
    print("GUIA antes=" .. tostring(antes) .. " ahora=" .. tostring(ahora) .. " vuelta=" .. tostring(Ru.Personaje().vuelta))
    REVISA(ahora and ahora ~= antes, "«Ir» no cambió la guía que sigues: " .. tostring(ahora))
    REVISA(Ru.Personaje().vuelta == id, "al acabar no volverías a tu guía de antes: " .. tostring(Ru.Personaje().vuelta))
    REVISA(Ru.Datos().ui == nil or Ru.Datos().ui.shown ~= false, "el recuadro quedó cerrado")
  end
end)

PASO("P6: premios que te sirven (bolsas y «≈»)", function()
  local J = Pt._
  REVISA(J and J.juzgar and J.exacto, "sin Pt._")
  if not J then return end
  local AD = AlfaDatos
  -- Tus bolsas: 16, 6, 10, 10, 10 -> la más chica (de las 4 que se cambian) es la de 6.
  local C = C_Container
  con(C, { GetContainerNumSlots = function(b) return ({ [0] = 16, 6, 10, 10, 10 })[b] or 0 end,
    GetContainerNumFreeSlots = function() return 0, 0 end }, function()
    REVISA(Pt.BolsaMasChica() == 6, "tu bolsa más chica no es la de 6: " .. tostring(Pt.BolsaMasChica()))
  end)
  con(AD, { Bolsa = function(id) return ({ [991001] = { casillas = 8 }, [991002] = { casillas = 6 } })[id] end }, function()
    REVISA(J.juzgar(991001, 6, nil), "una bolsa de 8 no cuenta con tu bolsa más chica de 6")
    REVISA(not J.juzgar(991002, 6, nil), "una bolsa de 6 cuenta como mejora de tu bolsa de 6")
  end)
  -- «≈»: sin el objeto en el juego queda aproximado; con él, lo que diga el juego.
  local E = { QueMejora = function() return nil end } -- (1.9.9: la cuenta es una sola, N.Equipo.QueMejora)
  local pr = { id = 991003, aprox = true, delta = 5, pct = 12 }
  REVISA(J.exacto(pr, E) == pr, "sin el objeto, el premio no se queda como «≈»")
  local linea = Ru.LineaParaTi({ tipo = "mision", premio = pr, seg = 60 })
  REVISA(linea:find("\226\137\136", 1, true), "el premio aproximado no lleva «≈»: " .. linea)
  E.QueMejora = function() return { usable = true, gana = true, delta = 4, pct = 9 } end
  local ex = J.exacto(pr, E)
  REVISA(ex and not ex.aprox and ex.pct == 9, "con el objeto en el juego no quitó el «≈»")
  E.QueMejora = function() return { usable = false, gana = false } end
  REVISA(J.exacto(pr, E) == false, "un arma que no sabes usar sigue como premio")
end)

PASO("P7: nunca en pelea; con la pestaña a la vista se rehace al subir de nivel, y sin nadie mirando no piensa", function()
  Pt.Olvidar()
  con(_G, { InCombatLockdown = function() return true end }, function()
    Pt.Pedir()
    REVISA(Pt.Estado() == "combate", "en pelea dice: " .. tostring(Pt.Estado()))
    R170.Correr(nil, 50)
    REVISA(Pt.Medidas().calculos == 0, "calculó en plena pelea")
  end)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  R170.Correr(listo)
  REVISA(listo(), "tras la pelea no volvió a calcular: " .. tostring(Pt.Estado()))
  -- Con «Para ti» abierta, subes de nivel: se rehace sola.
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr()
  R170.nivel = 38
  FIRE_EVENT("PLAYER_LEVEL_UP", 38)
  REVISA(Pt.Estado() ~= "listo", "al subir de nivel la lista sigue como si nada")
  RUN_TIMERS(2)
  R170.Correr(listo)
  REVISA(listo(), "con la pestaña a la vista no se rehizo al subir de nivel")
  -- Con la ventana cerrada, nadie la mira: no piensa hasta que la vuelvas a ver.
  N.Ventana.frame:Hide()
  RUN_TIMERS(5)
  local antes = Pt.Medidas().calculos
  R170.nivel = 37
  FIRE_EVENT("PLAYER_LEVEL_UP", 37)
  RUN_TIMERS(3)
  R170.Correr()
  REVISA(Pt.Medidas().calculos == antes, "calculó sin que nadie la viera")
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr(listo)
  REVISA(listo() and Pt.Medidas().calculos == antes + 1, "al volver a verla no se puso al día")
end)

PASO("P8: ningún cuadro de más de 25 ms mientras piensa", function()
  Pt.Olvidar()
  N.Emitir("SHOW_OPTIONS", "parati")
  local seg, peor = R170.Cuadros(listo, 120, 30)
  print(fmt("MEDIDA CUADRO PEOR %.1f ms, %.1f s de juego", peor, seg))
  REVISA(listo(), "no terminó en 120 s de juego")
  REVISA(peor <= 25, fmt("un cuadro de %.1f ms", peor))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
