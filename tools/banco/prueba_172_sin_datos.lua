-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.2 (tanda 2, puntos 14 y 15): ninguna misión dice «Sin datos» a secas.
--
--   1. De las ~4 100 misiones clásicas de tu bando, no se sabe dónde ni cómo se hace lo que piden en 50 o menos (antes,
--      ~500), y todas tienen una salida: cómo se consigue, a quién preguntarle o en qué zona.
--   2. Lo que te dan al tomarla no se busca. Lo que nadie suelta, pero el juego marca en el mapa, lleva la flecha ahí.
--   3. «Mis misiones»: la línea de una sin lugar es una sola y corta, y se completa cuando el juego da el nombre.
--      La que se fabrica o la da otra misión no entra sola a «Terminar mis misiones» (antes: «Entregar», sin nada que dar).
--   4. «Llévame»: si no se sabe dónde, te lleva a preguntarle a quien la recibe; si se sabe cómo se consigue, lo dice.
-- Falla con HEAD: ~500 «Sin datos».
dofile("tools/banco/ruta170.lua")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 60 })
PRUEBA_AREA("1.7.2 sin datos")
R170.Entrar()
local T = R170
local N, Ru = AlfaNucleo, NS_OF("Alfa_Rutas")
local AD, I, BD, Cr, Sl = AlfaDatos, Ru.Indice, Ru.BD, Ru.Cerrar, Ru.SinLugar
local L = Ru.L
AD.Cargar() AD.CargarObjetos()
for _, q in ipairs(T.orden) do T.log[q] = nil end
T.orden = {}
local function letras(s) local n = 0 for _ in tostring(s):gmatch("[^\128-\191]") do n = n + 1 end return n end
local function poner(q, lista) T.log[q] = lista or false T.orden[#T.orden + 1] = q end

PASO("de las misiones clásicas, las que no se sabe ni dónde ni cómo son 50 o menos, y todas dicen a quién preguntar", function()
  local todas, total, noSabe, sinSalida, largas = {}, 0, 0, {}, {}
  local deVerdad = N.Cliente.EnMision
  N.Cliente.EnMision = function(q) return todas[q] == true end
  for _, id in ipairs(AD.Ids("misiones")) do
    local lado = AD.Lado(id)
    local q = id < 30000 and (lado == nil or lado == "A") and BD.Mision(id)
    if q and (q.level or 0) > 0 then
      total = total + 1
      todas[id] = true
      local pm = I.PasosMision(q, nil)
      todas[id] = nil
      if pm and pm.sinCargar and not pm.dentro then
        local s, _, seSabe
        if Sl then s, _, seSabe = Sl.Que(id, pm) end
        if not seSabe then noSabe = noSabe + 1 end
        if not s or s == L["Sin datos"] or s == L["Tu registro dice a dónde ir"] then sinSalida[#sinSalida + 1] = id
        elseif letras(s) > 70 then largas[#largas + 1] = id end
      end
    end
  end
  N.Cliente.EnMision = deVerdad
  REVISA(total > 3500, "solo miró " .. total .. " misiones: no prueba nada")
  REVISA(noSabe <= 50, "no se sabe dónde ni cómo en " .. noSabe .. " misiones")
  REVISA(#sinSalida == 0, #sinSalida .. " sin ninguna salida (la primera, " .. tostring(sinSalida[1]) .. ")")
  REVISA(#largas == 0, "la línea no cabe: " .. table.concat(largas, " "))
end)

-- (a mano: lo de la 8196 se hace en un altar de Tuercespina, la 30 pide algo que se arma con partes de Costa Oscura, la 5051
-- con partes de las Tierras de la Peste del Oeste: la muestra, en docs/notas-1.7.2/tanda-2-datos.md)
PASO("lo que nadie suelta pero el juego marca en el mapa, lleva la flecha ahí", function()
  if not REVISA(AD.Meta ~= nil, "Alfa no sabe dónde se hacen") then return end
  for _, x in ipairs({ { 8196, 1434 }, { 30, 1439 }, { 5051, 1422 } }) do
    poner(x[1])
    local pm = I.PasosMision(BD.Mision(x[1]), nil)
    local con
    for _, g in ipairs(pm and pm.objetivos or {}) do if g.map == x[2] then con = g end end
    REVISA(con ~= nil, "la " .. x[1] .. " no lleva a la zona " .. x[2])
    REVISA(pm and not pm.sinCargar, "la " .. x[1] .. " sigue «sin datos»")
    T.log[x[1]] = nil
  end
end)

PASO("lo que te dan al tomarla no se busca, solo se entrega", function()
  local vistas, mal = 0, {}
  for _, id in ipairs(AD.Ids("misiones")) do
    local m = AD.Mision(id)
    local dado = m.entregaObj and m.entregaObj[1]
    if dado and #m.objetivos == 3 and m.objetivos[1] == 2 and m.objetivos[2] == dado and id < 30000 then
      vistas = vistas + 1
      T.log[id] = false
      local pm = I.PasosMision(BD.Mision(id), nil)
      T.log[id] = nil
      local busca = pm and pm.sinCargar
      for _, g in ipairs(pm and pm.objetivos or {}) do if g.t == "collect" then busca = true end end
      if busca then mal[#mal + 1] = id end
    end
  end
  REVISA(vistas > 200, "solo encontró " .. vistas)
  REVISA(#mal == 0, #mal .. " te mandan a buscar lo que ya traes (la primera, " .. tostring(mal[1]) .. ")")
end)

-- 4107 se desencanta (los datos lo dicen); 4005 no se sabe; 2398 se entrega dentro de Uldaman; 338 lo dan otras misiones.
PASO("«Mis misiones» nunca dice «Sin datos» a secas", function()
  for _, q in ipairs({ 4107, 4005, 2398, 338 }) do poner(q) end
  local de = {}
  Cr.Revisar(function(l) for _, it in ipairs(l or {}) do de[it.id] = it end end)
  T.Correr(function() return de[338] ~= nil end)
  for _, q in ipairs({ 4107, 4005, 2398, 338 }) do
    local it = de[q]
    if REVISA(it ~= nil, "la " .. q .. " no salió en la revisión") then
      local dice = table.concat(it.razones or {}, " · ")
      REVISA(not dice:find(L["Sin datos"], 1, true) and not dice:find(L["No sé dónde se entrega"], 1, true), "la " .. q .. " dice: " .. dice)
      REVISA(it.que and it.despues and letras(it.despues) < 80, "la " .. q .. " no dice qué hacer: " .. tostring(it.despues))
    end
  end
  REVISA(de[4107] and de[4107].que == L["Sale al desencantar objetos"], "4107: " .. tostring(de[4107] and de[4107].que))
  REVISA(de[2398] and tostring(de[2398].que):find("Uldaman", 1, true), "2398: " .. tostring(de[2398] and de[2398].que))
  REVISA(de[4005] and tostring(de[4005].que):find("Un'Goro", 1, true), "4005 no dice en qué zona está quien la recibe: " .. tostring(de[4005] and de[4005].que))
end)

-- 8196 sí tiene lugar. 4107 se desencanta y 338 la dan otras misiones: la ruta solo podía decir «Entregar» sin nada que dar.
-- 4005 de verdad no se sabe: entra, y te lleva con quien la recibe (como las nuevas de Forever: prueba_humedales.lua).
PASO("«Terminar mis misiones» no te manda a entregar la que se consigue de otra forma, salvo que la metas tú", function()
  local nivel = UnitLevel
  UnitLevel = function() return 36 end -- (las del banco son de nivel 35: a nivel 60 serían grises y no entraría ninguna)
  poner(8196)
  local de = {}
  Cr.Revisar(function(l) for _, it in ipairs(l or {}) do de[it.id] = it end end)
  T.Correr(function() return de[8196] ~= nil end)
  REVISA(de[8196] and Cr.Entra(de[8196], "todas"), "la 8196, que sí tiene lugar, quedó fuera")
  REVISA(de[4005] and Cr.Entra(de[4005], "todas"), "la 4005, que no se sabe, ya no te lleva con quien la recibe")
  for _, q in ipairs({ 4107, 338 }) do
    REVISA(de[q] and not Cr.Entra(de[q], "todas"), "la " .. q .. " entra a la ruta solo para entregarla, sin haberla hecho")
  end
  T.log[4107] = true
  local lista
  Cr.Revisar(function(l) for _, it in ipairs(l or {}) do if it.id == 4107 then lista = it end end end)
  T.Correr(function() return lista ~= nil end)
  REVISA(lista and lista.listo and Cr.Entra(lista, "todas"), "ya hecha, no entra a entregarla")
  T.log[4107] = false
  REVISA(Cr.Agregar(4107), "no deja meterla a mano")
  local amano
  Cr.Revisar(function(l) for _, it in ipairs(l or {}) do if it.id == 4107 then amano = it end end end)
  T.Correr(function() return amano ~= nil end)
  REVISA(amano and Cr.Entra(amano, "todas"), "la que metes tú no entra")
  UnitLevel = nivel
end)

PASO("cuando el juego da el nombre, la línea lo dice («Pregúntale a ...»)", function()
  if not REVISA(Sl ~= nil, "no hay SinLugar.lua") then return end
  local pm = I.PasosMision(BD.Mision(4005), nil)
  REVISA(pm and pm.fin, "la 4005 no tiene quien la reciba: no prueba nada")
  if not (pm and pm.fin) then return end
  local s, falta = Sl.Que(4005, pm)
  REVISA(falta, "con el nombre por llegar no lo dice")
  pm.fin.name = "Aquementas"
  s, falta = Sl.Que(4005, pm)
  REVISA(s:find("Aquementas", 1, true) and not falta, "ya con el nombre dice: " .. s)
end)

PASO("«Llévame»: a preguntarle a quien la recibe, o dice cómo se consigue", function()
  local Ir = Ru.IrMision
  local p, que = Ir.Punto(4005)
  REVISA(p and que == "pregunta" and p.map, "la 4005 no te lleva a preguntar: " .. tostring(que))
  local p2, motivo, porque = Ir.Punto(4107)
  REVISA(not p2 and motivo == "sinLugar" and porque == L["Sale al desencantar objetos"], "la 4107 dice: " .. tostring(porque or motivo))
end)
PRUEBA_FIN()
