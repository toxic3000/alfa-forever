-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0 (R8 a R10): lo que entregas desaparece al momento, «Leer mi avance» y nada ya hecho en una ruta.
--
-- Toxic, 10/12: «si entrego una misión ya no me aparezca, pero que si por alguna razón no la detecta, pues la pueda
-- restablecer o pueda hacer una lectura de la ruta hasta donde lo que tengo… si yo tengo un personaje que ya tiene
-- ciertas misiones de la ruta, pues que ya no me aparezcan si sale una ruta de leveleo o de entrega o de algo».
-- El juego avisa la entrega (QUEST_TURNED_IN) y a veces tarda en ponerla entre las completadas, o nunca la pone.
PRUEBA_AREA("1.7.0 avance")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local Ru = T.Ru
local H, Vt, G, P, Rs, Rb, L, AD = AlfaRuta.Hacer, Ru.Vuelta, Ru.Guia, Ru.GuiaP, Ru.Rastreador, Ru.Restablecer, Ru.L, AlfaDatos
local F = T.Recuadro()
Rs.Mostrar()
RELOJ_FIEL()
local REPITE = {}
C_QuestLog.IsRepeatableQuest = function(q) return REPITE[q] == true end

local function pasa(seg) CUADROS_JUEGO(seg, 30) end -- (tiempo de juego de verdad, cuadro por cuadro)
local function quieto() -- hasta que no quede nada pensando
  for _ = 1, 60 do
    pasa(0.5)
    if not Ru.Tareas.Alguna() then pasa(2.2) if not Ru.Tareas.Alguna() then return end end
  end
end
-- Lo que se oye: los avisos de Alfa
local dichos = {}
do
  local aviso = Ru.Aviso
  Ru.Aviso = function(titulo, texto, extra) dichos[#dichos + 1] = { titulo = titulo, texto = texto or "", extra = extra } return aviso(titulo, texto, extra) end
end
local function oido(trozo)
  for _, d in ipairs(dichos) do if (d.titulo .. " " .. d.texto):find(trozo, 1, true) then return d end end
end
-- Otro personaje, sin nada hecho
local function limpio()
  OLVIDAR_ENTREGADAS()
  for q in pairs(T.hechas) do T.hechas[q] = nil end
  P.OlvidarCompletas() P.Olvidar() P.Pedir(true)
end
-- Las metas de una misión en la guía abierta: las que siguen pidiendo algo
local function pendientes(q)
  local out = {}
  for i, paso in ipairs(G.Actual() and G.Actual().pasos or {}) do
    for j, o in ipairs(paso.objetivos) do
      if o.mision == q then
        local e = G.Vista(i).objetivos[j].estado
        if e ~= "hecha" and e ~= "na" and e ~= "omitida" then out[#out + 1] = i .. ":" .. o.tipo .. "=" .. e end
      end
    end
  end
  return table.concat(out, " ")
end
local function enLaGuia(q)
  for _, paso in ipairs(G.Actual() and G.Actual().pasos or {}) do
    for _, o in ipairs(paso.objetivos) do if o.mision == q then return true end end
  end
  return false
end
local function seVe(q) return T.Dice(F, T.TITULOS[q] or ("Mision " .. q)) ~= nil end
-- La entrega como la manda el juego; tarda = segundos que tarda en marcarla (0: ya; nil: nunca)
local function entregar(q, tarda)
  T.log[q] = nil
  if tarda == 0 then T.hechas[q] = true end
  FIRE_EVENT("QUEST_TURNED_IN", q, 100, 0)
  FIRE_EVENT("QUEST_REMOVED", q)
  FIRE_EVENT("QUEST_LOG_UPDATE")
  if tarda and tarda > 0 then C_Timer.After(tarda, function() T.hechas[q] = true end) end
end

---------------------------------------------------------------------------
-- R8: la entrega cuenta al momento
---------------------------------------------------------------------------
local GUIA = G.Actual().id
PASO("en tu guía: entregada, desaparece en menos de un segundo, aunque el juego tarde o nunca la marque", function()
  local probadas = 0
  for _, caso in ipairs({ { 691, 0, "al momento" }, { 657, 4, "4 s después" }, { 642, nil, "nunca" } }) do
    local q, tarda, como = caso[1], caso[2], caso[3]
    if enLaGuia(q) then
      probadas = probadas + 1
      T.log[q] = true FIRE_EVENT("QUEST_LOG_UPDATE") pasa(1.5)
      REVISA(pendientes(q) ~= "", q .. ": la escena no la tiene pendiente")
      entregar(q, tarda)
      pasa(0.9)
      REVISA(pendientes(q) == "", ("%d (%s): un segundo después la guía la sigue pidiendo: %s"):format(q, como, pendientes(q)))
      REVISA(not seVe(q), ("%d (%s): un segundo después sigue en el recuadro"):format(q, como))
      pasa(8)
      REVISA(pendientes(q) == "" and not seVe(q), ("%d (%s): regresó: %s"):format(q, como, pendientes(q)))
      FIRE_EVENT("QUEST_LOG_UPDATE") FIRE_EVENT("ZONE_CHANGED_NEW_AREA") pasa(1.5)
      REVISA(pendientes(q) == "" and not seVe(q), ("%d (%s): regresó al cambiar de zona: %s"):format(q, como, pendientes(q)))
    end
  end
  print("PRUEBA: entregas en la guía de nivel: " .. probadas)
  REVISA(probadas >= 2, "la guía no tiene las misiones de la escena")
end)

PASO("al entregar una, el juego cierra otra unos segundos después (la variante, la excluida): también se va", function()
  limpio()
  T.Poner({ { 691, true }, 1275 }) T.Diario() pasa(2)
  local otra
  for _, paso in ipairs(G.Actual().pasos) do
    for _, o in ipairs(paso.objetivos) do
      if o.mision and o.mision ~= 691 and not T.log[o.mision] and pendientes(o.mision) ~= "" then otra = otra or o.mision end
    end
  end
  REVISA(otra ~= nil, "la escena no tiene otra pendiente") if not otra then return end
  entregar(691, 0)
  pasa(3)
  T.hechas[otra] = true -- (sin avisar: así lo hace el juego)
  pasa(5)
  REVISA(pendientes(otra) == "", "la guía sigue pidiendo la " .. otra .. ", que el juego ya cerró: " .. pendientes(otra))
end)

PASO("si la vuelves a tomar, vuelve a contar", function()
  entregar(642, nil) pasa(1)
  local q = 642 -- (la que el juego nunca marcó)
  REVISA(N.Cliente.MisionHecha(q), "la escena no la tiene por entregada")
  T.Tomar(q, false) pasa(1)
  REVISA(not N.Cliente.MisionHecha(q), "la tomaste otra vez y sigue como entregada")
  if enLaGuia(q) then REVISA(pendientes(q) ~= "", "la tomaste otra vez y la guía no la pide") end
end)

PASO("una que se repite: para tu guía ya está, pero se puede volver a tomar", function()
  REPITE[1199] = true
  T.Poner({ { 1199, true }, 1275 }) T.Diario() pasa(1)
  entregar(1199) pasa(1)
  REVISA(not N.Cliente.MisionHecha(1199), "una que se repite quedó como hecha: ya no saldría en el mapa")
  REVISA(N.Cliente.Entregadas[1199] ~= nil, "no se enteró de la entrega")
  if enLaGuia(1199) then REVISA(pendientes(1199) == "", "la guía la sigue pidiendo") end
  REPITE[1199] = nil
end)

PASO("en «Tu ruta»: la parada se va al momento y la ruta sigue", function()
  limpio()
  T.Ir(1417, 0.506, 0.450)
  T.Poner({ { 642, true }, { 691, true }, { 657, true }, { 1199, true }, 1275 }) T.Diario() pasa(2)
  Vt.Empezar() quieto()
  local va = H.Ruta()
  REVISA(va and va.total >= 3, "no armó la ruta") if not va then return end
  for _, caso in ipairs({ { 0, "al momento" }, { 4, "4 s después" }, { nil, "nunca" } }) do
    local _, v = G.PasoVivo()
    local q = v.objetivos[v.actual].mision
    local antes = H.Ruta()
    entregar(q, caso[1])
    pasa(0.9)
    REVISA(not seVe(q), ("%d (%s): un segundo después sigue en el recuadro"):format(q, caso[2]))
    local ahora = H.Ruta()
    local _, v2 = G.PasoVivo()
    local q2 = v2 and v2.objetivos[v2.actual].mision
    REVISA(ahora and q2 and q2 ~= q, ("%d (%s): la flecha no pasó a la que sigue"):format(q, caso[2]))
    quieto() pasa(6)
    REVISA(not seVe(q) and pendientes(q) == "", ("%d (%s): regresó"):format(q, caso[2]))
    local fin = H.Ruta()
    REVISA(fin and fin.total - fin.i == antes.total - antes.i - 1, ("%d (%s): quedaban %d paradas y ahora %d"):format(q, caso[2], antes.total - antes.i, fin and fin.total - fin.i or -1))
  end
  -- y la última la cierra
  local _, v = G.PasoVivo()
  entregar(v.objetivos[v.actual].mision, nil)
  quieto()
  REVISA(H.Ruta() == nil and G.Actual() and G.Actual().id == GUIA, "entregaste la última y la ruta no se cerró")
end)

---------------------------------------------------------------------------
-- R9: «Leer mi avance»
---------------------------------------------------------------------------
PASO("una entrega que Alfa no oyó: «Leer mi avance», un clic y desaparece (tu guía)", function()
  limpio()
  T.Poner({ { 691, true }, 657, 1275, 204 }) T.Diario() pasa(1.5)
  REVISA(pendientes(691) ~= "", "la escena no la tiene pendiente")
  -- (sin avisos: la entregaste con Alfa apagado, o el juego no avisó)
  T.log[691] = nil T.hechas[691] = true
  dichos = {}
  Rs.Encima(true) Rs.Pintar()
  local b = Rs.Piezas().leer
  REVISA(b and b:IsVisible(), "el botón no está a la vista en el recuadro")
  b.alClic(b, "LeftButton")
  pasa(0.5)
  REVISA(pendientes(691) == "", "sigue pidiéndola: " .. pendientes(691))
  local d = oido("Leí tu avance")
  REVISA(d ~= nil, "no dice qué leyó") if not d then return end
  print("PRUEBA: dice: " .. d.texto)
  local n, hechas, llevas = d.texto:match("De las (%d+) misiones de aquí, ya entregaste (%d+) y llevas (%d+)")
  REVISA(tonumber(hechas) == 1 and tonumber(llevas) >= 1 and tonumber(n) > 3, "la cuenta no es esa: " .. d.texto)
  Rs.Encima(false) Rs.Pintar()
end)

PASO("y dice solo lo que hay: nada de «ya entregaste 0»", function()
  for hechas = 0, 2 do
    for llevas = 0, 2 do
      local t = Rb.DiceCuenta(6, hechas, llevas)
      REVISA(t:find("6 misiones", 1, true) and not t:find("%f[%d]0%f[%D]"), hechas .. " y " .. llevas .. ": " .. t)
      REVISA((t:find("entregaste " .. hechas, 1, true) ~= nil) == (hechas > 0), hechas .. " entregadas: " .. t)
      REVISA((t:find("llevas " .. llevas, 1, true) ~= nil) == (llevas > 0), llevas .. " en tu registro: " .. t)
    end
  end
  -- con un personaje que no ha entregado ninguna de estas
  limpio()
  T.Poner({ 691, 1275, 204 }) T.Diario() pasa(1.5)
  dichos = {}
  Rb.LeerAvance() pasa(0.5)
  local d = oido("Leí tu avance")
  REVISA(d and not d.texto:find("%f[%d]0%f[%D]"), "dice: " .. tostring(d and d.texto))
  print("PRUEBA: sin ninguna entregada dice: " .. tostring(d and d.texto))
end)

PASO("no olvida lo tuyo: lo que omitiste sigue omitido", function()
  local i = G.PasoVivo()
  G.Omitir(i) pasa(0.5)
  local k = G.PasoVivo()
  REVISA(k ~= i and G.Omitido(i), "la escena no lo omitió")
  Rb.LeerAvance() pasa(0.5)
  REVISA(G.Omitido(i) and G.PasoVivo() == k, "leer tu avance abrió lo que habías omitido")
  G.Desomitir(i) pasa(0.5)
end)

PASO("en «Tu ruta»: lo que ya entregaste sale; si era lo último, se cierra y lo dice una vez", function()
  limpio()
  T.Poner({ { 642, true }, { 691, true }, { 657, true }, 1275 }) T.Diario() pasa(2)
  Vt.Empezar() quieto()
  local va = H.Ruta()
  REVISA(va and va.total >= 2, "no armó la ruta") if not va then return end
  local _, v = G.PasoVivo()
  local q = v.objetivos[v.actual].mision
  T.log[q] = nil T.hechas[q] = true -- (sin avisos)
  Rb.LeerAvance() quieto()
  REVISA(not seVe(q) and H.Ruta() and H.Ruta().total - H.Ruta().i == va.total - va.i - 1, "leyó tu avance y la parada sigue ahí")
  for qq in pairs(T.log) do if T.log[qq] then T.log[qq] = nil T.hechas[qq] = true end end
  dichos = {}
  Rb.LeerAvance() quieto()
  REVISA(H.Ruta() == nil, "ya no queda nada y la ruta sigue")
  REVISA(#dichos == 1 and oido("Acabaste tu ruta") ~= nil, "al cerrarse dice " .. #dichos .. " cosas")
end)

-- Los oficios y lo que puede tener un personaje: su habilidad y el tope de su rango (el rango se aprende antes de
-- llegar al tope de ahora: Oficial desde 50, Experto desde 125, Artesano desde 200).
local OFICIOS = { 186, 182, 393, 356, 185, 129, 164, 165, 171, 197, 202, 333 }
local CASOS = { { 1, 75 }, { 40, 75 }, { 60, 150 }, { 75, 75 }, { 75, 150 }, { 122, 150 }, { 130, 225 }, { 150, 150 }, { 190, 225 },
  { 205, 300 }, { 225, 225 }, { 225, 300 }, { 280, 300 }, { 300, 300 } }
-- Lo que pide un paso de tu oficio: habilidad | nil, tope | nil (cada rango sube el tope 75)
local function pide(paso)
  local h, tope
  for _, x in ipairs(paso.objetivos or {}) do
    local n = (x.tipo == "oficio" and x.rango) or (x.tipo == "fabricar" and x.hastaRango) or nil
    if n then h = math.max(h or 0, n) end
    if x.tipo == "entrenar" and x.oficio then tope = math.max(tope or 0, 75 * (x.rango or 1)) end
  end
  return h, tope
end
PASO("en una guía de oficio te deja en lo primero que le falta a tu habilidad o a tu rango, no a tu nivel", function()
  local Of, rango = Ru.OficiosGuia, N.Cliente.RangoOficio
  local n, malos = 0, 0
  for _, linea in ipairs(OFICIOS) do
    for _, c in ipairs(CASOS) do
      CON(N.Cliente, { RangoOficio = function(l, ...) if l == linea then return c[1], c[2] end return rango(l, ...) end }, function()
        if not REVISA(Of.Abrir(linea), "no abrió la guía " .. linea) then return end
        G.Reiniciar(Of.Id(linea)) P.OlvidarCompletas() P.Pedir(true) RUN_TIMERS(1)
        local pasos = G.Actual().pasos
        local d = Rb.Detectar() or 0
        n = n + 1
        local mal
        for i = 1, d do
          local h, tope = pide(pasos[i])
          if (h and h > c[1]) or (tope and tope > c[2]) then mal = "deja atrás el paso " .. i .. " (pide " .. tostring(h or tope) .. ")" break end
        end
        for i = d + 1, #pasos do -- (y no se queda corta: lo que sigue de tu oficio te falta)
          local h, tope = pide(pasos[i])
          if h or tope then
            if not ((h and h > c[1]) or (tope and tope > c[2])) then mal = "se queda en el " .. d .. " y el " .. i .. " ya lo tienes" end
            break
          end
        end
        if mal then malos = malos + 1 NOTE("avance", ("oficio %d, habilidad %d de %d: %s"):format(linea, c[1], c[2], mal)) end
      end)
    end
  end
  print(("PRUEBA: oficios: %d casos, %d mal"):format(n, malos))
  REVISA(n == #OFICIOS * #CASOS and malos == 0, "la guía de oficio no te ubica bien")
end)

PASO("con Minería 122 y nivel 36, «Leer mi avance» sigue en el estaño, no en el mitril", function()
  local rango = N.Cliente.RangoOficio
  CON(N.Cliente, { RangoOficio = function(l, ...) if l == 186 then return 122, 150 end return rango(l, ...) end }, function()
    Ru.OficiosGuia.Abrir(186)
    G.Reiniciar(Ru.OficiosGuia.Id(186)) P.OlvidarCompletas() P.Pedir(true) pasa(1)
    Rb.LeerAvance() pasa(1)
    local i = G.PasoVivo()
    local h = pide(G.Actual().pasos[i])
    REVISA(h == 125, "con 122 te manda a subir hasta " .. tostring(h))
  end)
end)

PASO("en la pelea espera; sin guía lo dice", function()
  T.Poner({ { 691, true }, 657, 1275, 204 }) T.hechas[691] = nil OLVIDAR_ENTREGADAS() T.Diario() pasa(1.5)
  T.log[691] = nil T.hechas[691] = true
  local lock = InCombatLockdown
  FIRE_EVENT("PLAYER_REGEN_DISABLED") InCombatLockdown = function() return true end
  dichos = {}
  REVISA(Rb.LeerAvance() == false and oido("en cuanto termine la pelea"), "en la pelea no dice que espera")
  pasa(2)
  InCombatLockdown = lock FIRE_EVENT("PLAYER_REGEN_ENABLED") pasa(2)
  REVISA(pendientes(691) == "" and oido("Leí tu avance"), "al acabar la pelea no lo leyó")
  local ids = {}
  for i = #G.Pestanas(), 1, -1 do ids[#ids + 1] = G.Pestanas()[i].id G.CerrarPestana(i, true) end
  dichos = {}
  REVISA(Rb.LeerAvance() == false and oido("No sigues ninguna guía ahora."), "sin guía no lo dice")
  for _, id in ipairs(ids) do G.Abrir(id) end
  pasa(1)
end)

PASO("en una guía en orden: se adelanta a lo primero que te falta, sin saltarse lo que llevas a medias", function()
  limpio()
  T.Poner({ 691, 1275 }) T.Diario()
  G.Registrar({ id = "zz/orden/1", esquema = 1, niveles = { 30, 40 }, zona = 1417, titulo = "En orden",
    pasos = "Z1417 36\nV16\nA657@2708\nE657@2708\nV16\nA691@2708\nH691\nE691@2708\n" })
  G.Abrir("zz/orden/1")
  P.DeGuia("zz/orden/1").alDiaNo = true -- («Seguirla en su orden»)
  P.Pedir(true) pasa(1)
  REVISA(not (Ru.AlDia.DeNivel("zz/orden/1") and Ru.AlDia.Sigue(P.DeGuia("zz/orden/1"))), "la escena no es una guía en orden")
  T.hechas[657] = true -- (la entregaste antes de abrir esta guía)
  Rb.LeerAvance() pasa(1)
  local i, v = G.PasoVivo()
  REVISA(v and v.objetivos[1].tipo == "hacer" and v.objetivos[1].mision == 691, "la llevas sin terminar y te manda a: " .. tostring(v and v.texto))
  REVISA(not G.Omitido(i), "el paso de hacerla quedó omitido")
  REVISA(oido("Ahora te toca: Completa “Cabezas de ogro”.") or oido("Sigues en: Completa “Cabezas de ogro”."), "no dice qué te toca: " .. tostring(dichos[#dichos] and dichos[#dichos].texto))
  -- «Restablecer» la miraba igual
  REVISA(Rb.Restablecer(true), "no restableció") pasa(1)
  local _, w = G.PasoVivo()
  REVISA(w and w.objetivos[1].tipo == "hacer" and w.objetivos[1].mision == 691, "al restablecer te manda a: " .. tostring(w and w.texto))
  G.CerrarPestana(G.Pestanas and P.EnPestana("zz/orden/1"), true) pasa(0.5)
end)

---------------------------------------------------------------------------
-- R10: nada ya hecho, en ninguna ruta
---------------------------------------------------------------------------
local function misionesDe(pasos)
  local out, n = {}, 0
  for _, s in ipairs(pasos or {}) do
    for _, g in ipairs(s.goals or s.objetivos or {}) do
      local q = g.quest or g.mision
      if q and not out[q] then out[q] = true n = n + 1 end
    end
  end
  return out, n
end
local function espera(fn)
  local res
  fn(function(d) res = d or false end)
  for _ = 1, 400 do if res ~= nil then break end pasa(0.1) end
  return res
end
local ARMAN = {
  { "Terminar mis misiones", function(f) Ru.Cerrar.Armar({ filtro = "todas" }, f) end },
  { "Misiones cerca (recoger)", function(f) Ru.Recoger.Armar(f) end },
  { "Circuito de la zona", function(f) Ru.Circuito.Armar(f) end },
  { "Tu ruta: entregar y cerca", function(f)
    H.Elegir("entregar", true) H.Elegir("cerca", true) H.Elegir("oro", false) H.Elegir("mandados", false)
    H.Empezar() quieto()
    local g = Ru.Personaje().especiales and Ru.Personaje().especiales.hacer
    f(H.Ruta() and g and { steps = g.steps } or nil)
    if H.Ruta() then H.Terminar(true) end
  end },
}
for _, zona in ipairs({ { 1417, 0.506, 0.450, 36, "Arathi" }, { 1440, 0.36, 0.50, 24, "Vallefresno" } }) do
  PASO("ninguna ruta trae lo que ya hiciste: " .. zona[5], function()
    limpio()
    P.OlvidarCompletas()
    T.nivel = zona[4]
    FIRE_EVENT("PLAYER_LEVEL_UP", zona[4])
    T.Poner(zona[1] == 1417 and { { 691, true }, 657, 642, 651 } or { 1275 })
    T.Ir(zona[1], zona[2], zona[3]) T.Diario() pasa(3)
    local todas = 0
    for _, a in ipairs(ARMAN) do
      local def = espera(a[2])
      local q1, n1 = misionesDe(def and def.steps)
      -- la mitad de las que aún no llevas, hechas desde antes; otra, entregada hace un momento sin que el juego la marque
      local marco, k, viva = {}, 0, nil
      for q in pairs(q1) do
        if T.log[q] == nil then
          k = k + 1
          if k % 2 == 1 then
            marco[q] = true
            if viva then T.hechas[q] = true end
            viva = viva or q
          end
        end
      end
      if viva then T.Tomar(viva, true) pasa(1) entregar(viva) end
      pasa(2)
      local def2 = espera(a[2])
      local q2, n2 = misionesDe(def2 and def2.steps)
      for q in pairs(marco) do REVISA(not q2[q], ("%s, %s: trae la %d, que ya hiciste"):format(zona[5], a[1], q)) todas = todas + 1 end
      print(("PRUEBA: %s, %s: %d misiones; con %d ya hechas, %d"):format(zona[5], a[1], n1, todas, n2))
    end
    REVISA(todas >= 3, "casi ninguna ruta propuso misiones nuevas: la escena no prueba nada (" .. todas .. ")")
  end)
end

PASO("la guía de subir: con un personaje que ya hizo la mitad, nada de eso sale", function()
  limpio()
  T.nivel = 36 FIRE_EVENT("PLAYER_LEVEL_UP", 36)
  T.Poner({}) T.Ir(1417, 0.506, 0.450)
  G.Abrir(GUIA) pasa(1)
  local n, marcadas = 0, 0
  for _, paso in ipairs(G.Actual().pasos) do
    for _, o in ipairs(paso.objetivos) do
      if o.mision and not T.hechas[o.mision] and o.mision % 2 == 0 then T.hechas[o.mision] = true marcadas = marcadas + 1 end
    end
  end
  Rb.LeerAvance() pasa(1.5)
  for q in pairs(T.hechas) do if pendientes(q) ~= "" then n = n + 1 NOTE("avance", "la guía pide la " .. q .. ", ya hecha: " .. pendientes(q)) end end
  REVISA(n == 0 and marcadas > 5, "quedaron " .. n .. " de " .. marcadas)
  -- y lo que sigue («Luego») tampoco
  Rs.Pintar()
  for _, b in ipairs(Rs.Piezas().siguientes) do
    if b:IsShown() then
      local v = G.Vista(b.alfaPaso)
      for _, o in ipairs(v.objetivos) do REVISA(not (o.mision and T.hechas[o.mision] and o.estado ~= "hecha" and o.estado ~= "na"), "«Luego» trae una ya hecha") end
    end
  end
end)
PRUEBA_FIN()
