-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.5 (1): Mis misiones dice lo que da cada una completa, lo que tarda con todo y viaje, y cuál rinde más.
--
-- Hasta la 1.9.4 cada renglón decía solo los minutos de camino, y para saber cuál convenía había que hacer cuentas.
--   R1  abrir la página no hace la cuenta (se llena después, por tareas) y ningún cuadro pasa de 16 ms
--   R2  cada una por terminar dice su experiencia completa y «unos N min» con el viaje, lo que falta y la entrega
--   R3  la marca va en una sola, la de más experiencia por minuto; de grupo y de mazmorra no compiten a solas
--   R4  «Lo que más rinde»: todas juntas, de la que más a la que menos
--   R5  avanzas en una con la página abierta: nada brinca y la marca no se mueve; al volver a abrir, se ordena otra vez
--   R6  en el nivel más alto no se habla de experiencia
--   R7  una de solo entregar que el juego no da por lista no deja sin orden ni marca a las demás
--   R8  de mazmorra, o con algo que no se sabe dónde se hace: su experiencia sí, un tiempo total inventado no
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.5 Mis misiones rinde")
local N = R170.Entrar()
local Ru = R170.Ru
local Ri, H, Zm = Ru.Rinde, Ru.Hacer, Ru.MisionesZonas
local ui
local function filas()
  local out = {}
  for _, e in ipairs(ui and ui.faltan.elementos or {}) do if e:IsShown() and e.alfaDatos then out[#out + 1] = e.alfaDatos end end
  return out
end
local function orden() local t = {} for i, d in ipairs(filas()) do t[i] = tostring(d.qid) end return table.concat(t, " ") end
local function marcadas() local t = {} for _, d in ipairs(filas()) do if tostring(d.texto):find("La que más rinde", 1, true) then t[#t + 1] = d.qid end end return t end
local function limpio(t) return (tostring(t):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

PASO("R1: abrir no hace la cuenta", function()
  local de, cuantas = Ri.DeUna, 0
  if de then Ri.DeUna = function(...)
    if debug.traceback():find("Pagina.lua", 1, true) then cuantas = cuantas + 1 end
    return de(...)
  end end
  N.Emitir("SHOW_OPTIONS", "rutas")
  local _, peor = R170.Cuadros(function() ui = Ru.PaginaUI return ui and #filas() > 0 end, 10, 60)
  print(string.format("MEDIDA abrir: el cuadro más largo, %.1f ms; %d misiones", peor, #filas()))
  REVISA(cuantas == 0, "abrir la página hizo la cuenta de " .. cuantas)
  REVISA(peor < 16, "un cuadro de " .. peor .. " ms")
  if de then Ri.DeUna = de end
  R170.Cuadros(function() return #marcadas() > 0 end, 60, 30)
end)

PASO("R2: experiencia completa y minutos totales", function()
  local con = 0
  local mi = H.Mirada()
  for _, d in ipairs(filas()) do
    local t = limpio(d.texto)
    local m = mi and mi.de[d.qid]
    if m and m.total then
      con = con + 1
      local x = Ri.Completa(d.qid)
      REVISA(d.valor == "unos " .. Ru.Minutos(m.total), "«" .. d.titulo .. "» dice " .. tostring(d.valor))
      REVISA(m.total >= x.seg + (m.seg or 0), "«" .. d.titulo .. "»: " .. m.total .. " s no alcanza para ir (" .. tostring(m.seg) .. ") y hacerla (" .. x.seg .. ")")
      if x.total > 0 then REVISA(m.xp and t:find("unos " .. Ru.Miles(m.xp) .. " XP", 1, true), "no dice su experiencia: " .. t) end
      REVISA(d.ayuda:find("estimado", 1, true), "no dice que el tiempo es un estimado")
    end
  end
  if filas()[1] then print("   " .. filas()[1].titulo .. " | " .. limpio(filas()[1].texto) .. " | " .. tostring(filas()[1].valor)) end
  REVISA(con >= 2, "solo " .. con .. " con su tiempo completo")
end)

PASO("R3: una sola marca, la que de verdad rinde más", function()
  local l = marcadas()
  if not REVISA(#l == 1, "marcadas: " .. #l) then return end
  local mi, mejor, por = H.Mirada(), nil, 0
  for q, m in pairs(mi.de) do if m.porHora and m.porHora > por then mejor, por = q, m.porHora end end
  REVISA(l[1] == mejor, "marca la " .. l[1] .. " y rinde más la " .. tostring(mejor))
  for q, m in pairs(mi.de) do if m.despues or m.lista then REVISA(not m.porHora, "compite la " .. q .. ": " .. tostring(m.despues)) end end
  -- la misma, de grupo: a solas no compite; en grupo, sí
  local it = { id = mejor, enLog = true, grupo = true, pm = Ru.Indice.PasosMision(Ru.BD.Mision(mejor), Ru.Aqui()) }
  REVISA(not Ri.DeUna(it, Ru.Aqui()).porHora, "una de grupo compite a solas")
  local g = IsInGroup
  IsInGroup = function() return true end
  REVISA(Ri.DeUna(it, Ru.Aqui()).porHora, "en grupo, una de grupo no compite")
  IsInGroup = g
end)

PASO("R4: el orden «Lo que más rinde»", function()
  local seg = ui.modo
  if not REVISA(seg and #seg.botones == 4, "no está «Lo que más rinde» en el selector") then return end
  FIRE(seg.botones[4], "OnClick", "LeftButton")
  RUN_TIMERS(3) R170.Cuadros(nil, 2, 30)
  REVISA(Zm.Modo() == "rinde" and #ui.grupos == 1, "no salen todas juntas")
  local mi, antes = H.Mirada(), math.huge
  for _, d in ipairs(filas()) do
    local p = mi.de[d.qid] and mi.de[d.qid].porHora or 0
    REVISA(p <= antes, "«" .. d.titulo .. "» va después de una que rinde menos")
    antes = p
  end
  REVISA(marcadas()[1] == filas()[1].qid, "la marcada no va primero")
end)

PASO("R5: el orden no brinca", function()
  local mal = Zm.Modo() ~= "rinde" or #filas() < 2
  if not REVISA(not mal, "sin orden que cuidar") then return end
  local antes, marca = orden(), marcadas()[1]
  -- la última del orden se queda casi hecha: ahora rinde más que todas, pero la lista no se mueve
  local ultima
  for _, d in ipairs(filas()) do if H.Mirada().de[d.qid].porHora then ultima = d.qid end end
  local real = Ri.DeUna
  Ri.DeUna = function(it, desde) local x = real(it, desde) if x and it.id == ultima then x.porHora = 9e9 end return x end
  H.Olvidar()
  FIRE_EVENT("QUEST_LOG_UPDATE")
  N.Emitir("ALFA_HACER")
  R170.Cuadros(function() local m = H.Mirada() return m and m.de[ultima] and m.de[ultima].porHora == 9e9 end, 60, 30)
  R170.Cuadros(nil, 3, 30)
  REVISA(H.Mirada() and H.Mirada().de[ultima].porHora == 9e9, "no se volvió a medir (el caso no vale)")
  REVISA(orden() == antes, "con la página abierta brincó: " .. antes .. " -> " .. orden())
  REVISA(marcadas()[1] == marca, "la marca se movió sola")
  N.Kit.CerrarMenu()
  local o = N.Ventana and N.Ventana.Marco and N.Ventana.Marco()
  if REVISA(o, "sin ventana que cerrar") then o:Hide() FIRE(ui.vista, "OnHide") end -- (en el juego lo oculto por dentro también avisa; el banco solo avisa al marco)
  RUN_TIMERS(1)
  N.Emitir("SHOW_OPTIONS", "rutas")
  R170.Cuadros(function() return filas()[1] and filas()[1].qid == ultima end, 60, 30)
  REVISA(filas()[1] and filas()[1].qid == ultima, "al volver a abrir no se ordenó otra vez: " .. orden())
  Ri.DeUna = real
end)

PASO("R7: con una de solo entregar, igual ordena y marca", function()
  R170.Poner({ 655, 691, 642, 651, 657, 303 })
  -- (como la dice el juego: sin objetivos y sin marca de lista)
  local objs = C_QuestLog.GetQuestObjectives
  C_QuestLog.GetQuestObjectives = function(q) if q == 655 then return nil end return objs(q) end
  H.Olvidar() FIRE_EVENT("QUEST_LOG_UPDATE")
  local o = N.Ventana.Marco()
  o:Hide() FIRE(ui.vista, "OnHide")
  RUN_TIMERS(1)
  N.Emitir("SHOW_OPTIONS", "rutas")
  R170.Cuadros(function() return H.MiradaAlDia() and #marcadas() > 0 end, 60, 30)
  local it = Ru.Cerrar.RevisarUna(655, Ru.Aqui())
  REVISA(it.listo and not N.Cliente.ListaParaEntregar(655), "la 655 ya no es el caso")
  REVISA(H.MiradaAlDia(), "la mirada no quedó al día")
  REVISA(Zm.Modo() == "rinde", "la prueba quiere el orden por lo que rinden")
  REVISA(#marcadas() == 1, "marcadas: " .. #marcadas())
  local mi, antes = H.Mirada(), math.huge
  for _, d in ipairs(filas()) do
    local p = mi.de[d.qid] and mi.de[d.qid].porHora or 0
    REVISA(p <= antes, "«" .. d.titulo .. "» va después de una que rinde menos: " .. orden())
    antes = p
  end
  print("   orden: " .. orden())
  C_QuestLog.GetQuestObjectives = objs
end)

PASO("R8: sin inventar el tiempo", function()
  local desde = Ru.Aqui()
  local function de(q)
    R170.Poner({ q })
    local it = Ru.Cerrar.RevisarUna(q, desde)
    return it, Ri.DeUna(it, desde)
  end
  -- dentro del Monasterio Escarlata
  local it, x = de(1053)
  if REVISA(it.dentro and x, "la 1053 ya no es de mazmorra") then
    REVISA(x.xp and x.xp > 0, "la de mazmorra ya no dice su experiencia")
    REVISA(x.seg == nil and x.porHora == nil, "la de mazmorra dice " .. tostring(x.seg) .. " s, sin contar la mazmorra")
  end
  -- algo que tu registro pide y los datos no dicen dónde
  for _, q in ipairs({ 200, 215 }) do
    it, x = de(q)
    local sin = false
    for _, g in ipairs(it.pm and it.pm.objetivos or {}) do sin = sin or not g.map end
    if REVISA(sin and x, "la " .. q .. " ya trae lugar") then
      REVISA(x.xp, "la " .. q .. " ya no dice su experiencia")
      REVISA(x.seg == nil and x.porHora == nil, "la " .. q .. " dice " .. tostring(x.seg) .. " s sin saber dónde se hace")
    end
  end
  -- ya lista, el tiempo es ir a entregarla: ese sí se sabe
  R170.Poner({ { 200, true } })
  local l = Ri.DeUna(Ru.Cerrar.RevisarUna(200, desde), desde)
  REVISA(l and l.seg, "lista para entregar, ya no dice cuánto toma")
  -- y en la página: su experiencia, sin «unos N min» ni la ayuda que habla de entregarla
  R170.Poner({ 1053, 691, 642 })
  H.Olvidar() FIRE_EVENT("QUEST_LOG_UPDATE") N.Emitir("ALFA_HACER")
  R170.Cuadros(function() local m = H.Mirada() return m and m.de[1053] end, 60, 30) R170.Cuadros(nil, 3, 30)
  local vista
  for _, d in ipairs(filas()) do if d.qid == 1053 then vista = d end end
  if REVISA(vista, "la 1053 no salió en la página") then
    print("   " .. vista.titulo .. " | " .. limpio(vista.texto) .. " | " .. tostring(vista.valor))
    REVISA(limpio(vista.texto):find("XP", 1, true), "no dice su experiencia: " .. limpio(vista.texto))
    REVISA(not tostring(vista.valor):find("unos", 1, true) and not vista.ayuda:find("estimado", 1, true), "da un tiempo total de una de mazmorra: " .. tostring(vista.valor))
    REVISA(vista.ayuda:find("solo el de llegar", 1, true), "no dice que esos minutos son solo el camino")
  end
end)

PASO("R6: en el nivel más alto no habla de experiencia", function()
  R170.nivel = Ru.XP.Max()
  H.Olvidar() FIRE_EVENT("QUEST_LOG_UPDATE")
  N.Emitir("SHOW_OPTIONS", "rutas")
  R170.Cuadros(function() return H.Mirada() ~= nil end, 60, 30) R170.Cuadros(nil, 3, 30)
  for _, d in ipairs(filas()) do REVISA(not tostring(d.texto):find("unos [%d,]+ XP"), "en el nivel más alto dice " .. limpio(d.texto)) end
  REVISA(#filas() > 0, "sin renglones")
  R170.nivel = 37
  N.PonerAjuste("rutas.agrupar", "zona")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
