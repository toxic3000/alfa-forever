-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Prueba de la 1.7.0 (R5 y R7): un solo recuadro, con lo de ahora primero y un solo tiempo.
--
-- Toxic, 10/12: «aparece un recuadro arriba… te confunde más que ayudar… si se acepta, que se ponga en todo el
-- recuadro». Aquí se revisa el recuadro como lo ve el jugador: qué va primero, que una sugerencia sea una línea
-- abajo de tu misión, que al aceptarla el recuadro entero sea esa ruta, que al pasar el ratón nada de lo que ibas a
-- tocar se mueva, que no diga dos tiempos que se contradicen y que ningún texto se salga ni se encime.
PRUEBA_AREA("1.7.0 recuadro")
dofile("tools/banco/ruta170.lua")
local T = R170
T.Poner({ { 322, true }, { 691, true }, { 642, true }, 1275, 204, 1199, 303, 657, 651 })
T.bolsa[3] = { id = 4056, nombre = "Nota incinerada", mision = 624 }
local N = T.Entrar()
local Ru = T.Ru
local H, Vt, G, P, Rs, L = AlfaRuta.Hacer, Ru.Vuelta, Ru.Guia, Ru.GuiaP, Ru.Rastreador, Ru.L
local F = T.Recuadro()
Rs.Mostrar()
-- 1.8.2 (9): la oferta de una tecla para el botón es otra sugerencia (la prueba_182_tecla_paso la vigila): aquí ya se contestó.
N.Datos("comodidades").teclaPasoRespuesta = "no"
Rs.PASO_LEJOS = 1e9 -- (y «Para ti» en el recuadro, igual: prueba_182_parati_recuadro)

dofile("tools/banco/recuadro170.lua")
local C = R170C
local pintar, vista, letras, caja, cuerpo, dice, lineas = C.pintar, C.vista, C.letras, C.caja, C.cuerpo, C.dice, C.lineas
local arribaDe, sano, quieto, boton = C.arribaDe, C.sano, C.quieto, C.boton

---------------------------------------------------------------------------
PASO("tu guía, con misiones listas: una línea abajo, no una tarjeta encima", function()
  local av = Vt.Aviso()
  REVISA(av and av.titulo == "Tienes 3 misiones listas", "no ofrece entregar lo listo: " .. tostring(av and av.titulo))
  for _, compacta in ipairs({ true, false }) do
    vista(compacta)
    local p, donde = Rs.Piezas(), compacta and "compacta" or "amplia"
    sano("la guía, " .. donde)
    REVISA(p.aviso:IsShown() and dice("Tienes 3 misiones listas"), donde .. ": no sale la sugerencia")
    REVISA(p.aviso:GetHeight() <= 40, donde .. ": la sugerencia no es una línea: " .. p.aviso:GetHeight())
    local sig = p.siguientes[1]
    REVISA(sig and sig:IsShown() and arribaDe(p.aviso) < arribaDe(sig), donde .. ": la sugerencia va antes que «Luego»")
    REVISA(not p.aviso.Texto:IsShown() and not p.aviso.Dos:IsShown(), donde .. ": trae de más")
    quieto("la guía, " .. donde)
    T.Foto("recuadro-sugerencia-" .. donde)
  end
  vista(true)
  local n = #cuerpo()
  print("PRUEBA: en reposo dice: " .. lineas())
  REVISA(n <= 9, "dice demasiadas cosas a la vez: " .. n)
end)

PASO("con la X se va, y no vuelve hasta que haya otra lista", function()
  local p = Rs.Piezas()
  boton(p.aviso.Cerrar) pintar()
  REVISA(not p.aviso:IsShown() and Vt.Aviso() == nil, "la X no la quitó")
  T.Diario() pintar()
  REVISA(not p.aviso:IsShown(), "volvió sola")
  T.Terminar(657) pintar()
  REVISA(p.aviso:IsShown() and dice("Tienes 4 misiones listas"), "con otra lista no la ofrece")
end)

PASO("al aceptarla, el recuadro entero es esa ruta", function()
  local p = Rs.Piezas()
  local guia = G.Actual().id
  boton(p.aviso.Uno)
  T.Correr() pintar()
  local va = H.Ruta()
  REVISA(va and va.total >= 2, "no empezó la ruta") if not va then return end
  REVISA(p.cab.Titulo:GetText() == "Tu ruta", "la cabecera sigue con la guía: " .. tostring(p.cab.Titulo:GetText()))
  local sub = p.cab.Sub:GetText()
  print("PRUEBA: la cabecera: " .. tostring(sub) .. " | " .. lineas())
  REVISA(tostring(sub):find(("Parada 1 de %d"):format(va.total), 1, true), "la cabecera no dice la parada: " .. tostring(sub))
  REVISA(not p.aviso:IsShown(), "quedó una tarjeta: " .. tostring(p.aviso:IsShown() and p.aviso.Titulo:GetText()))
  REVISA(not dice("misiones listas"), "sigue ofreciendo lo que ya aceptaste")
  local lu = 0
  for _, b in ipairs(p.siguientes) do if b:IsShown() then lu = lu + 1 end end
  REVISA(lu == math.min(2, va.total - 1), "no dice las paradas que siguen: " .. lu)
  for i = 1, lu do -- (y dicen qué vas a hacer, no solo un nombre)
    local s = p.siguientes[i].Texto:GetText()
    REVISA(s:find("^Luego: Entrega “.+”"), "«" .. s .. "» no dice a qué vas")
  end
  for _, compacta in ipairs({ true, false }) do
    vista(compacta)
    sano("la ruta, " .. (compacta and "compacta" or "amplia"))
    quieto("la ruta, " .. (compacta and "compacta" or "amplia"))
    T.Foto("recuadro-ruta-" .. (compacta and "compacta" or "amplia"))
  end
  vista(true)
  Rs.Encima(true) pintar()
  REVISA(p.saltar:IsVisible() and p.terminar:IsVisible() and p.leer:IsVisible() and not p.omitir:IsVisible(), "el pie de la ruta no es Saltar, Leer mi avance y Terminar")
  T.Foto("recuadro-ruta-raton")
  Rs.Encima(false) pintar()
  T.guia = guia
end)

-- «14 min», «1 h 5 min», «50 s» -> minutos
local function minutos(s)
  s = tostring(s)
  local h, m, seg = s:match("(%d+) h"), s:match("(%d+) min"), s:match("(%d+) s")
  if not (h or m or seg) then return nil end
  return (tonumber(h) or 0) * 60 + (tonumber(m) or 0) + (tonumber(seg) or 0) / 60
end

PASO("un solo tiempo: el de arriba ya cuenta el viaje", function()
  local p, vueltas = Rs.Piezas(), 0
  while H.Ruta() and vueltas < 12 do
    vueltas = vueltas + 1
    TIEMPO(6) T.Correr() pintar()
    local va = H.Ruta()
    local arriba = minutos(tostring(p.cab.Sub:GetText()):match("≈ (.-) más"))
    local flecha
    for _, x in ipairs(T.Textos(p.flecha)) do flecha = flecha or minutos(x.t) end
    print(("PRUEBA: parada %d de %d: arriba «%s», la flecha %s min"):format(va.i, va.total, tostring(p.cab.Sub:GetText()), flecha and ("%.1f"):format(flecha) or "-"))
    if arriba and flecha then REVISA(arriba + 1 >= flecha, ("arriba dice %.1f min y solo el viaje son %.1f"):format(arriba, flecha)) end
    if va.i == va.total then
      REVISA(tostring(p.cab.Sub:GetText()):find("Última parada", 1, true), "la última no dice que es la última: " .. tostring(p.cab.Sub:GetText()))
      REVISA(not arriba, "en la última entrega repite el tiempo de la flecha")
      break
    end
    REVISA(arriba, "a media ruta no dice cuánto falta")
    H.Saltar() RUN_TIMERS(3)
  end
end)

PASO("al acabar, vuelve tu guía; lo que quedó lejos se ofrece en una línea", function()
  local p = Rs.Piezas()
  Rs.Encima(true) pintar()
  boton(p.terminar)
  Rs.Encima(false) T.Correr() pintar()
  REVISA(H.Ruta() == nil and G.Actual() and G.Actual().id == T.guia, "no volvió a tu guía")
  REVISA(p.cab.Titulo:GetText() ~= "Tu ruta", "la cabecera se quedó con la ruta")
  REVISA(not p.saltar:IsVisible() and not p.terminar:IsVisible(), "el pie se quedó con la ruta")
  sano("de vuelta en la guía")
  -- una sola lista, que la ruta dejó aparte por lejana: se ofrece aunque sea una
  T.Poner({ { 322, true }, 1275, 204, 691 })
  T.Diario()
  Vt.Quedan({ [322] = 1453 })
  pintar()
  REVISA(p.aviso:IsShown() and dice("“Brazo bendito” está lista, en Ventormenta"), "la que quedó lejos se perdió: " .. lineas())
  sano("una sola, que quedó lejos")
  T.Foto("recuadro-quedo")
  boton(p.aviso.Cerrar) pintar()
  REVISA(not p.aviso:IsShown() and Vt.Aviso() == nil, "la X no la quitó")
  T.Diario() TIEMPO(5) pintar()
  REVISA(Vt.Aviso() == nil, "volvió sola")
end)

PASO("una pregunta sobre lo de ahora va entera, pegada a tu misión", function()
  local p = Rs.Piezas()
  local dijo
  CON(G, { Perdida = function() return 691, "Cabezas de ogro" end, ResponderPerdida = function(_, r) dijo = r end }, function()
    for _, compacta in ipairs({ true, false }) do
      vista(compacta)
      local donde = "la pregunta, " .. (compacta and "compacta" or "amplia")
      sano(donde)
      REVISA(p.aviso:IsShown() and p.aviso.Texto:IsShown() and p.aviso.Uno:IsShown() and p.aviso.Dos:IsShown(), donde .. ": no sale entera")
      local sig = p.siguientes[1]
      REVISA(not (sig and sig:IsShown()) or arribaDe(p.aviso) > arribaDe(sig), donde .. ": va después de «Luego»")
      quieto(donde)
      T.Foto("recuadro-pregunta-" .. (compacta and "compacta" or "amplia"))
    end
    vista(true)
    boton(p.aviso.Dos)
    REVISA(dijo == "sacar", "el botón no contesta")
  end)
  pintar()
end)

PASO("cualquier sugerencia, con textos cortos y largos, en cada ancho", function()
  local p, n = Rs.Piezas(), 0
  local LARGOS = {
    { "ic-ruta", "Vuela a Costasur", { "Llévame", function() end } },
    { "ic-misiones", "“El largo camino de regreso a las Tierras Altas” está lista, en Ventormenta", { "Entregar lo listo", function() end, "Entregar" } },
    { "ic-info", "Tu guía va atrás de tu nivel", { "Ponerme al día", function() end }, { "Quedarme en mi orden", function() end } },
    { "ic-info", "Nur noch ein Schritt: Bergbaufertigkeit auf 125 bringen", { "Was fehlt, zum Auktionshaus bringen", function() end, "Einkaufen" }, { "Später erinnern", function() end } },
    { "ic-aviso", "“El largo camino de regreso a las Tierras Altas” ya no está en tu registro", { "La tomo otra vez", function() end }, { "Sacarla", function() end } },
  }
  local ANCHOS = { 260, 300, 344, 440 }
  for _, ancho in ipairs(ANCHOS) do
    N.PonerAjuste("rutas.rastreadorAncho", ancho)
    for i, d in ipairs(LARGOS) do
      for _, equis in ipairs({ false, true }) do
        for _, ahora in ipairs({ false, true }) do
          local av = { icono = d[1], titulo = d[2], texto = "Alfa te lleva por el camino más corto desde donde estás.", uno = d[3], dos = d[4], ahora = ahora, tono = "info",
            cerrar = equis and function() end or false }
          CON(Vt, { Aviso = function() return av end }, function()
            CON(Ru.MiNivel, { Aviso = function() return nil end }, function()
              CON(Ru.Grupo, { Aviso = function() return nil end }, function()
                pintar()
                REVISA(p.aviso:IsShown() and p.aviso.Titulo:GetText() == d[2], "la escena no la puso")
                if sano(("ancho %d, sugerencia %d%s%s"):format(ancho, i, equis and ", con X" or "", ahora and ", de ahora" or "")) then n = n + 1 end
                -- sus botones: dentro, sin tapar su texto ni encimarse
                local l0, _, r0 = caja(p.aviso)
                local vis = {}
                for _, k in ipairs({ "Uno", "Dos", "Cerrar" }) do if p.aviso[k]:IsShown() then vis[#vis + 1] = p.aviso[k] end end
                for a, b in ipairs(vis) do
                  local l1, b1, r1, t1 = caja(b)
                  REVISA(l1 >= l0 - 0.6 and r1 <= r0 + 0.6, "un botón se sale, ancho " .. ancho .. ", sugerencia " .. i)
                  local tl, tb, tr, tt = letras(p.aviso.Titulo)
                  REVISA(not (math.min(r1, tr) - math.max(l1, tl) > 0.6 and math.min(t1, tt) - math.max(b1, tb) > 0.6), "un botón tapa el título, ancho " .. ancho .. ", sugerencia " .. i)
                  for c = a + 1, #vis do
                    local l2, b2, r2, t2 = caja(vis[c])
                    REVISA(not (math.min(r1, r2) - math.max(l1, l2) > 0.6 and math.min(t1, t2) - math.max(b1, b2) > 0.6), "dos botones se enciman, ancho " .. ancho .. ", sugerencia " .. i)
                  end
                end
              end)
            end)
          end)
        end
      end
    end
  end
  N.PonerAjuste("rutas.rastreadorAncho", nil) pintar()
  local todas = #ANCHOS * #LARGOS * 4
  print("PRUEBA: " .. n .. " de " .. todas .. " sugerencias bien")
  REVISA(n == todas, "alguna se corta, se sale o se encima")
end)

PASO("con nombres largos y varias cosas en una parada, nada se corta", function()
  local NOMBRES = { [691] = "Las cabezas de los ogros Puño de Roca", [642] = "La princesa atrapada bajo las piedras de la ruina del norte",
    [322] = "El brazo bendito del capitán que nunca volvió" }
  local n = 0
  CON(Ru, { TituloMision = function(q) return NOMBRES[q] or T.TITULOS[q] or "Una misión" end }, function()
    local vista0 = G.Vista
    CON(G, { Vista = function(i)
      local v = vista0(i)
      if not v then return v end
      local copia = {} for k, x in pairs(v) do copia[k] = x end
      copia.texto = "Grimand Elmore"
      copia.objetivos = {
        { indice = 1, tipo = "entregar", estado = "hecha", mision = 1275, nombre = "Grimand Elmore", texto = "Entrega “Otra” a Grimand Elmore" },
        { indice = 2, tipo = "entregar", estado = "pendiente", mision = 691, nombre = "Grimand Elmore", texto = "Entrega “" .. NOMBRES[691] .. "” a Grimand Elmore" },
        { indice = 3, tipo = "hacer", estado = "pendiente", mision = 642, texto = "Completa “" .. NOMBRES[642] .. "”" },
        { indice = 4, tipo = "hacer", estado = "pendiente", mision = 642, texto = "Completa “" .. NOMBRES[642] .. "”" },
        { indice = 5, tipo = "nota", estado = "pendiente", texto = "Una nota" },
      }
      if i == P.Vivo() then copia.objetivos = v.objetivos end
      return copia
    end }, function()
      for _, ancho in ipairs({ 260, 300, 344, 440 }) do
        N.PonerAjuste("rutas.rastreadorAncho", ancho) RUN_TIMERS(1)
        pintar()
        if sano("«Luego», ancho " .. ancho) then n = n + 1 end
        local s = Rs.Piezas().siguientes[1]
        print("PRUEBA: ancho " .. ancho .. ": " .. tostring(s and s:IsShown() and s.Texto:GetText()))
        REVISA(s and s:IsShown() and s.Texto:GetText() ~= Ru.L["Luego: %s"]:format("Grimand Elmore"), "«Luego», ancho " .. ancho .. ": solo un nombre, no dice qué hacer")
      end
    end)
  end)
  REVISA(n == 4, "algo se corta")
  N.PonerAjuste("rutas.rastreadorAncho", nil) RUN_TIMERS(1) pintar()
end)

-- «3/8 Arpía del cañón»: el texto sin sus colores
local function limpio(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function veces(trozo)
  local n = 0
  for _, x in ipairs(cuerpo()) do if limpio(x.t):find(trozo, 1, true) then n = n + 1 end end
  return n
end
-- La fila de una misión -> título, cuenta a la derecha | nil, lo que pide (sus líneas) | nil
local function filaDe(q)
  local function busca(f)
    for _, h in ipairs({ f:GetChildren() }) do
      local g = h.alfaMeta
      if g and h.Pide and h:IsVisible() and g.quest == q then return h end
      local r = busca(h)
      if r then return r end
    end
  end
  local f = busca(F)
  if not f then return nil end
  return limpio(f.Texto:GetText()), f.Cuenta:IsShown() and limpio(f.Cuenta:GetText()) or nil, f.Pide:IsShown() and limpio(f.Pide:GetText()) or nil, f
end
PASO("qué matar o juntar, con su cuenta, y cada misión una sola vez", function()
  -- junto a las arpías: pide dos clases, en la misma parada (la ruta trae una meta por cada una)
  T.TITULOS[681] = "Arpías del cañón"
  T.metas[681] = { { "Arpía del cañón asesinado", 3, 8, "monster" }, { "Arpía cortaplumas asesinado", 0, 6, "monster" } }
  T.metas[691] = { { "Cabeza de Puño de Roca", 2, 10, "item" }, { "Cabeza de bruto", 0, 4, "item" }, { "Cabeza de Kor'gresh", 0, 1, "item" } }
  T.Poner({ 681, 691 })
  local c, wx, wy
  for _, s in ipairs(AlfaDatos.Mundo(2586)) do c, wx, wy = s.c, s.wx, s.wy break end
  local _, pos = C_Map.GetMapPosFromWorldPos(c, CreateVector2D(wx - 70, wy + 30), 1417)
  T.Ir(1417, pos.x, pos.y) T.Diario()
  H.Elegir("entregar", true) H.Elegir("cerca", true) H.Empezar()
  T.Correr() pintar()
  local v = G.Vista(P.Vivo())
  REVISA(v and #v.metas == 2 and v.metas[1].mision == 681 and v.metas[2].mision == 681, "la escena no trae las dos metas de la misma misión")
  for _, compacta in ipairs({ true, false }) do
    vista(compacta)
    local donde = "las arpías, " .. (compacta and "compacta" or "amplia")
    local t, cuenta, pide = filaDe(681)
    REVISA(t == "Completa “Arpías del cañón”" and veces("Completa “Arpías del cañón”") == 1, donde .. ": la misión no sale una sola vez: " .. lineas())
    REVISA(pide == "3/8  Arpía del cañón asesinado\n0/6  Arpía cortaplumas asesinado" and not cuenta, donde .. ": no dice cuánto llevas de cada una: " .. tostring(cuenta) .. " · " .. tostring(pide))
    sano(donde) quieto(donde)
    T.Foto("recuadro-pide-" .. (compacta and "compacta" or "amplia"))
  end
  vista(true)
  -- matas cinco más: la cuenta sube; acabas las primeras: queda una, con su cuenta a la derecha
  T.metas[681][1][2] = 7 T.Diario() pintar()
  REVISA(select(3, filaDe(681)) == "7/8  Arpía del cañón asesinado\n0/6  Arpía cortaplumas asesinado", "la cuenta no sube: " .. tostring(select(3, filaDe(681))))
  T.metas[681][1][2] = 8 T.Diario() pintar()
  local _, cuenta, pide = filaDe(681)
  REVISA(cuenta == "0/6" and pide == "Arpía cortaplumas asesinado", "con una sola pendiente no es una línea y su cuenta: " .. tostring(cuenta) .. " · " .. tostring(pide))
  vista(false)
  _, cuenta, pide = filaDe(681)
  REVISA(pide == "8/8  Arpía del cañón asesinado\n0/6  Arpía cortaplumas asesinado", "la vista amplia no enseña la que ya acabaste: " .. tostring(cuenta) .. " · " .. tostring(pide))
  vista(true)
  -- su casilla marca la misión entera, no una de sus partes
  T.metas[681][1][2] = 3 T.Diario() pintar()
  local paso = P.Vivo()
  select(4, filaDe(681)).Marca:Click("LeftButton") RUN_TIMERS(2) pintar()
  REVISA(G.MetaHecha(paso, 1) and G.MetaHecha(paso, 2), "la casilla marcó solo una parte")
  for j = 1, 2 do G.MarcarMeta(paso, j, false) end
  H.Terminar(true) RUN_TIMERS(2)
  -- lo que sigue es entregarla (su parada pide antes que esté completa: eso ya lo estás haciendo)
  T.Poner({ 681 }) T.Diario()
  -- (1.7.2: con la cuenta ya vista en la ventana; con prisa, el orden del principio puede ser otro: prueba_172_cerca)
  H.Elegir("entregar", true) H.Elegir("cerca", true) H.Resumen() T.Correr() H.Resumen() T.Correr() H.Empezar()
  T.Correr() pintar()
  v = G.Vista(P.Vivo() + 1)
  REVISA(v and v.metas[1].tipo == "hacer" and v.metas[1].mision == 681 and v.metas[2].tipo == "entregar", "la escena no trae la entrega enseguida")
  local s = Rs.Piezas().siguientes[1]
  REVISA(s:IsShown() and s.Texto:GetText():find("^Luego: Entrega “Arpías del cañón”"), "«Luego» repite la que estás haciendo: " .. tostring(s.Texto:GetText()))
  T.metas[681] = nil
  H.Terminar(true) RUN_TIMERS(2)
end)

PASO("lo que pide, en cualquier caso", function()
  local function pide(g, op)
    g.t, g.quest = g.t or "complete", g.quest or 691
    local t, sola = Rs.LoQuePide(g, op or { compacta = true, tope = 4 })
    return t and limpio(t), sola
  end
  local function o(texto, cur, mx) return { texto = texto, cur = cur, max = mx, hecho = cur >= mx } end
  local t, sola = pide({ lineas = { o("3/8 Canyon Harpy slain", 3, 8) } })
  REVISA(t == "Canyon Harpy" and sola and sola.cur == 3 and sola.max == 8, "con una sola: " .. tostring(t))
  t, sola = pide({ lineas = { o("Habla con el vigía", 0, 1), o("Colmillo: 2/5", 2, 5), o("Piel: 5/5", 5, 5) } })
  REVISA(t == "Habla con el vigía\n2/5  Colmillo" and sola == false, "lo de una sola vez no lleva cuenta: " .. tostring(t))
  t = pide({ lineas = { o("Colmillo: 2/5", 2, 5), o("Piel: 0/5", 0, 5), o("Garra: 0/3", 0, 3), o("Ojo: 0/2", 0, 2) } }, { compacta = true, tope = 2 })
  REVISA(t == "2/5  Colmillo\n0/5  Piel\ny 2 más", "con muchas: " .. tostring(t))
  t = pide({ lineas = { o("Colmillo: 2/5", 2, 5), o("Piel: 0/5", 0, 5) } }, { compacta = true, tope = 4, linea = "Lo suelta el lobo", bajo = 1 })
  REVISA(t == "2/5  Colmillo\nLo suelta el lobo\n0/5  Piel", "de dónde sale no va bajo lo suyo: " .. tostring(t))
  t = pide({ lineas = { o("", 2, 5), o("Piel: 0/5", 0, 5) }, parte = 1, nombre = "Lobo gris" })
  REVISA(t == "Lobo gris", "si el juego aún no lo dice, el nombre de Alfa: " .. tostring(t))
  REVISA(pide({ lineas = { o("", 2, 5), o("", 0, 5) } }) == nil, "sin nombres no hay nada que decir")
  REVISA(pide({ lineas = { o("Piel: 0/5", 0, 5) }, fallida = true }) == nil and pide({ t = "turnin", lineas = { o("Piel: 0/5", 0, 5) } }) == nil, "una fallida o una entrega no piden nada")
  local Cl = N.Cliente
  REVISA(Cl.EtiquetaObjetivo("已杀死峡谷鹰身人\239\188\1543/8") == "已杀死峡谷鹰身人", "los dos puntos anchos del chino")
  t = pide({ quest = 691, lineas = { o("Cabezas de ogro: 1/4", 1, 4) } })
  REVISA(t == nil, "dice dos veces lo mismo que el título: " .. tostring(t))
end)

PASO("de quién sale, bajo lo que aún te falta", function()
  local D = Ru.DeDonde
  T.Poner({ 691 }) T.Diario()
  local function meta(a, b) return { t = "complete", quest = 691, lineas = { { texto = "Cabeza", cur = a, max = 10, hecho = a >= 10 }, { texto = "Bruto", cur = b, max = 4, hecho = b >= 4 }, { texto = "Kor'gresh", cur = 0, max = 1 } } } end
  local i1, k1 = D.ObjetoDeMeta(meta(2, 0))
  local i2, k2 = D.ObjetoDeMeta(meta(10, 0))
  local i3, k3 = D.ObjetoDeMeta(meta(10, 4))
  REVISA(i1 == 4503 and k1 == 1 and i2 == 4522 and k2 == 2 and i3 == 5040 and k3 == 3, "sigue con lo que ya juntaste: " .. table.concat({ tostring(i1), tostring(i2), tostring(i3) }, ", "))
end)

PASO("una entrega que aún no se puede: lo que falta se dice una sola vez, y entero", function()
  T.TITULOS[663] = "Tierra a la vista"
  T.metas[663] = { { "Arpía del cañón", 7, 10, "item" }, { "Cristal de la ruina del norte, aún tibio", 8, 10, "item" },
    { "Colmillo de acechador de la garganta de los vientos", 10, 12, "item" }, { "Cabeza de ogro", 0, 12, "item" } }
  T.Poner({ 663 }) T.Diario()
  H.Elegir("entregar", true) H.Elegir("cerca", true) H.Empezar() T.Correr()
  local function juntas()
    local hace, entrega
    for _, o in ipairs(G.Vista(P.Vivo()).objetivos) do
      if o.mision == 663 and o.tipo == "hacer" then hace = true elseif o.mision == 663 and o.tipo == "entregar" then entrega = true end
    end
    return hace and entrega
  end
  for _ = 1, 20 do if H.Ruta() and not juntas() then H.Saltar() T.Correr() end end
  if not REVISA(H.Ruta() and juntas(), "la escena no llegó a la parada donde se entrega") then return end
  for _, compacta in ipairs({ false, true }) do
    vista(compacta)
    for _, ancho in ipairs({ 260, 300, 344, 440 }) do
      N.PonerAjuste("rutas.rastreadorAncho", ancho) RUN_TIMERS(1) pintar()
      local donde = "ancho " .. ancho .. (compacta and ", compacta" or ", amplia")
      sano(donde)
      REVISA(veces("Arpía del cañón") == 1 and veces("Cabeza de ogro") == 1 and not dice("te falta"), donde .. ": lo que falta no sale una sola vez: " .. lineas())
    end
  end
  T.Foto("recuadro-entrega-aun-no")
  -- sola en su paso (una guía que la hace en otro lugar): entonces sí dice qué le falta
  vista(false)
  local vista0, vivo = G.Vista, P.Vivo()
  CON(G, { Vista = function(i)
    local v = vista0(i)
    if i ~= vivo or not v then return v end
    local copia, l = {}, {}
    for k, x in pairs(v) do copia[k] = x end
    for _, g in ipairs(v.goals) do if g.t == "turnin" then l[#l + 1] = g end end
    copia.goals, copia.current = l, l[1].index
    return copia
  end }, function()
    for _, ancho in ipairs({ 260, 300, 344, 440 }) do
      N.PonerAjuste("rutas.rastreadorAncho", ancho) RUN_TIMERS(1) pintar()
      sano("sola, ancho " .. ancho)
      REVISA(veces("te falta") == 1 and dice("Arpía del cañón (7/10)"), "sola, ancho " .. ancho .. ": no dice qué le falta: " .. lineas())
    end
  end)
  T.metas[663] = nil
  N.PonerAjuste("rutas.rastreadorAncho", nil) H.Terminar(true) vista(true)
end)

PASO("el destello de una cuenta que sube no se queda prendido", function()
  T.metas[681] = { { "Arpía del cañón", 3, 8, "item" } }
  T.Poner({ 681, 691 }) T.Diario()
  H.Elegir("entregar", true) H.Elegir("cerca", true) H.Empezar() T.Correr()
  for _ = 1, 20 do if H.Ruta() and not filaDe(681) then H.Saltar() T.Correr() end pintar() end
  local f = select(4, filaDe(681))
  if not REVISA(f, "la escena no trae la fila") then return end
  local function sube() T.metas[681][1][2] = T.metas[681][1][2] + 1 T.Diario() end
  local va = false -- (el banco no mueve las animaciones: aquí se dice si va a la mitad)
  f.Destello.ag.IsPlaying = function() return va end
  f.Destello.ag.Play = function() va = true end
  f.Destello.ag.Stop = function() va = false end
  sube()
  REVISA(va and f.Destello:GetAlpha() > 0.2, "subió la cuenta y no destella")
  pintar()
  REVISA(va and f.Destello:GetAlpha() > 0.2, "repintar lo corta a la mitad")
  va = false pintar() -- (el recuadro se escondió a la mitad: el juego la paró sin avisar)
  REVISA(f.Destello:GetAlpha() == 0, "se quedó prendido")
  sube()
  REVISA(va, "ya no destella")
  T.Poner({ 691 }) T.Diario() H.Terminar(true) T.Correr() pintar() -- (la misma fila, ahora de otra misión)
  REVISA(f.alfaMeta.quest ~= 681 and f.Destello:GetAlpha() == 0, "la fila es de otra misión y sigue prendida")
  T.metas[681] = nil
end)

PASO("la experiencia de una entrega: junto a ella si cabe; si no, en su renglón, sin un punto colgando", function()
  T.Poner({ { 322, true }, 204 }) T.Diario()
  H.Elegir("cerca", false) H.Elegir("entregar", true)
  local junto, abajo, largo = 0, 0, 0
  local function ver(ancho)
      N.PonerAjuste("rutas.rastreadorAncho", ancho) RUN_TIMERS(1) pintar()
      local t, _, _, f = filaDe(322)
      if not REVISA(t, "no sale la entrega") then return end
      local arriba, xp = t:match("^(.-)\n(%+.+)$")
      if arriba then
        abajo = abajo + 1
        REVISA(xp == "+720 XP" and not arriba:find("\194\183", 1, true), "ancho " .. ancho .. ": «" .. t .. "»")
        if f.Texto:GetNumLines() > 2 then largo = largo + 1 end -- (un título de dos renglones)
      else
        junto = junto + 1
        REVISA(t:find("  \194\183  +720 XP", 1, true), "ancho " .. ancho .. ": la experiencia se perdió: «" .. t .. "»")
        REVISA(f.Texto:GetNumLines() == 1, "ancho " .. ancho .. ": cuelga un punto: «" .. t .. "»")
      end
      pintar()
      sano("la entrega, ancho " .. ancho)
  end
  for _, titulo in ipairs({ "Brazo bendito", "El brazo bendito del capitán", "El brazo bendito del capitán que nunca volvió de las ruinas" }) do
    T.TITULOS[322] = titulo
    CON(Ru, { TituloMision = function(q) return T.TITULOS[q] or "Una misión" end }, function()
      H.Olvidar()
      REVISA(H.Empezar(), "no empezó la ruta")
      T.Correr() pintar()
      for _, ancho in ipairs({ 300, 344, 440 }) do ver(ancho) end
      H.Terminar(true)
    end)
  end
  print("PRUEBA: la experiencia, junto: " .. junto .. "; en su renglón: " .. abajo .. "; con un título de dos: " .. largo)
  REVISA(junto > 0 and abajo > 0 and largo > 0, "la prueba no pasó por los tres casos")
  T.TITULOS[322] = "Brazo bendito"
  N.PonerAjuste("rutas.rastreadorAncho", nil) RUN_TIMERS(1) pintar()
end)

PASO("una nota larga: frases enteras, en cualquier idioma", function()
  local fs = N.Kit.Texto(F, "nota", "textoSuave")
  fs:SetWordWrap(true)
  local function queda(texto, ancho, tope) Rs.Frases(fs, texto, ancho, tope) return fs:GetText(), fs:GetNumLines() end
  local corta = "Compra el hilo. Luego cose."
  REVISA(queda(corta, 300, 4) == corta, "una corta no se toca")
  -- («aprox. 82 %» y «3.5» no son el final de una frase)
  local t, n = queda("Lo suelta la arpía, aprox. 82 % de las veces, y hacen falta unas 3.5 por pieza. La flecha te lleva. Ándate con ojo: hay más de una cerca del puente del norte.", 250, 3)
  REVISA(t == "Lo suelta la arpía, aprox. 82 % de las veces, y hacen falta unas 3.5 por pieza. La flecha te lleva." and n <= 3, "corta mal: «" .. t .. "» (" .. n .. ")")
  t = queda("1. Habla con el Sr. Smite en la cubierta del barco grande. Luego baja por la rampa de la izquierda y cruza el puente hasta el otro lado.", 250, 3)
  REVISA(t == "1. Habla con el Sr. Smite en la cubierta del barco grande.", "una abreviatura no es el final: «" .. t .. "»")
  -- la primera va entera aunque no quepa
  local larga = "Dan puntos aquí: " .. ("Filón de estaño (naranja hasta 90, amarillo hasta 115); "):rep(5) .. "y nada más."
  t, n = queda(larga .. " Otra frase.", 250, 3)
  REVISA(t == larga and n > 3, "la primera no va entera: «" .. t .. "»")
  -- por renglones y en chino
  REVISA(queda("Uno\nDos\nTres\nCuatro\nCinco", 250, 3) == "Uno\nDos\nTres", "no corta por renglones: " .. fs:GetText())
  t = queda("先买线。再去缝制这件衣服。箭头会带你去。\n还有一行很长的字，说明在哪里能找到材料。", 90, 3)
  REVISA(t:sub(-3) == "\227\128\130", "en chino no corta en su punto: " .. t)
  REVISA(queda("Без точки в конце", 250, 1) == "Без точки в конце", "sin punto final se perdió algo")
  fs:Hide()
end)

-- Cada paso de cada guía (las de nivel de las dos facciones y las de oficio), en las dos vistas y en el recuadro más
-- angosto: nada cortado, y ninguna fila dice lo mismo que otra («Ve a Filón de plata», doce veces). BANCO_TODOS=1: todos;
-- si no, uno de cada tantos.
PASO("los pasos de todas las guías: nada se corta y nada se repite", function()
  local salto = os.getenv("BANCO_TODOS") and 1 or 11
  local COSAS = { "Filete de salmón", "Barra de hierro", "Cuero medio curtido", "Poción de sanación superior", "Hilo fino", "Gema de jade", "Seda bordada" }
  local function nombre(id) id = tonumber(id) or 0 return COSAS[id % #COSAS + 1] .. " " .. id end -- (cada cosa, el suyo)
  local guia, nivel, total, cortes, repes, alto = G.Actual().id, T.nivel, 0, 0, 0, 0
  T.Poner({}) T.Diario()
  T.nivel = 1
  N.PonerAjuste("rutas.rastreadorAncho", 260)
  CON(C_Item, { GetItemNameByID = nombre, GetItemInfo = nombre }, function()
    for _, compacta in ipairs({ true, false }) do
      vista(compacta)
      for _, f in ipairs(G.Lista({ todas = true })) do
        G.Abrir(f.id) RUN_TIMERS(1)
        if Ru.OficiosGuia.LineaDe(f.id) then -- (1.7.2: se arma en el fondo; antes, su ficha de espera también cabe)
          Rs.Pintar()
          for _, x in ipairs(T.Textos(F)) do if x.fs:IsTruncated() then cortes = cortes + 1 NOTE("recuadro", f.id .. ", esperando: se corta «" .. limpio(x.t) .. "»") end end
          T.Correr()
        end
        local va = 1
        CON(G, { Indice = function() return va end, PasoVivo = function() return va, G.Vista(va) end }, function()
          for i = 1 + total % salto, G.Total() or 0, salto do
            va = i
            Rs.Pintar()
            total = total + 1
            local donde = ("%s, paso %d, %s"):format(f.id, i, compacta and "compacta" or "amplia")
            for _, x in ipairs(T.Textos(F)) do
              if x.fs:IsTruncated() then cortes = cortes + 1 if cortes <= 5 then NOTE("recuadro", donde .. ": se corta «" .. limpio(x.t) .. "»") end end
            end
            local dichas = {}
            local function filas(m)
              for _, h in ipairs({ m:GetChildren() }) do
                if h.alfaMeta and h.Pide and h:IsVisible() then
                  local t = limpio(h.Texto:GetText())
                  if dichas[t] and not h.alfaMeta.quest then repes = repes + 1 if repes <= 5 then NOTE("recuadro", donde .. ": dos veces «" .. t .. "»") end end
                  dichas[t] = true
                else filas(h) end
              end
            end
            filas(F)
            alto = math.max(alto, F:GetHeight())
            -- («Luego: Ve a Depósito de hierro y 12 más»: doce veces el mismo lugar no son doce cosas)
            local distintas, cuantas = {}, 0
            for _, g in ipairs(G.Vista(va).objetivos) do
              local cual = g.mision and (g.tipo .. g.mision) or g.texto or g -- (dos misiones son dos cosas, aunque el banco no sepa cómo se llaman)
              if not distintas[cual] then distintas[cual], cuantas = true, cuantas + 1 end
            end
            local mas = tonumber(Rs.QueHacer(G.Vista(va)):match(" y (%d+) más$"))
            if mas and mas >= cuantas then repes = repes + 1 if repes <= 5 then NOTE("recuadro", donde .. ": son " .. cuantas .. " cosas y dice «" .. Rs.QueHacer(G.Vista(va)) .. "»") end end
          end
        end)
      end
    end
  end)
  T.nivel = nivel
  N.PonerAjuste("rutas.rastreadorAncho", nil) vista(true)
  G.Abrir(guia) RUN_TIMERS(2)
  print(("PRUEBA: %d pasos de todas las guías en el recuadro: %d cortes, %d repetidos; el más alto, %d"):format(total, cortes, repes, alto))
  REVISA(total > 1000 and cortes == 0 and repes == 0, "hay pasos que se cortan o se repiten")
end)

PASO("la línea de arriba en una guía de oficio: si no cabe, sobran los pasos, no el tiempo", function()
  local c = Rs.Piezas().cab
  REVISA(Ru.OficiosGuia.Abrir(185), "no abrió la guía de Cocina")
  T.Correr() pintar()
  local largo, _, sinPasos = Rs.AvanceTexto(G.Avance())
  REVISA(largo:find("pasos", 1, true) and largo:find("≈", 1, true) and sinPasos == largo:match("pasos  \194\183  (.+)$"), "«" .. tostring(largo) .. "» sin los pasos da «" .. tostring(sinPasos) .. "»")
  local vistos = {}
  for _, ancho in ipairs({ 440, 344, 310, 285, 260 }) do
    N.PonerAjuste("rutas.rastreadorAncho", ancho) RUN_TIMERS(1) pintar()
    local t = c.Sub:GetText()
    vistos[ancho] = t
    print("PRUEBA: ancho " .. ancho .. ", la cabecera de Cocina: " .. t)
    REVISA(N.Kit.AnchoTexto(c.Sub) <= c.alfaAnchoTitulo, "ancho " .. ancho .. ": «" .. t .. "» no cabe")
    REVISA(t:find("≈", 1, true), "ancho " .. ancho .. ": se fue el tiempo antes que los pasos: «" .. t .. "»")
  end
  REVISA(vistos[440] == largo and vistos[285] == sinPasos, "con menos lugar no dejó el % y el tiempo: " .. tostring(vistos[285]))
  N.PonerAjuste("rutas.rastreadorAncho", nil) RUN_TIMERS(1)
  pintar()
end)

PASO("sin guía, plegado y en la pelea", function()
  local p = Rs.Piezas()
  T.Poner({ { 322, true }, { 691, true }, 1275, 204 }) T.Diario() pintar()
  REVISA(p.aviso:IsShown(), "la escena no trae una sugerencia")
  Rs.Plegar(true) pintar()
  sano("plegado")
  REVISA(not p.aviso:IsShown() and not p.pieLinea:IsVisible(), "plegado sigue trayendo lo demás")
  T.Foto("recuadro-plegado")
  Rs.Plegar(false) pintar()
  -- en la pelea la sugerencia no toma el ratón
  REVISA(p.aviso:IsShown() and p.aviso.Cerrar:IsMouseEnabled(), "fuera de la pelea la X no se puede tocar")
  local lock = InCombatLockdown
  FIRE_EVENT("PLAYER_REGEN_DISABLED") InCombatLockdown = function() return true end
  pintar()
  REVISA(not p.aviso:IsShown() or not (p.aviso:IsMouseEnabled() or p.aviso.Cerrar:IsMouseEnabled()), "en la pelea la sugerencia toma el ratón")
  InCombatLockdown = lock FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(1) pintar()
  for i = #G.Pestanas(), 1, -1 do G.CerrarPestana(i, true) end
  pintar()
  sano("sin guía", false)
  REVISA(p.vacio:IsShown(), "sin guía no dice qué hacer")
  local h, t = G.Avance()
  REVISA(h == 0 and t == 0 and (p.cab.Sub:GetText() or "") == "", "cerraste tu guía y la cabecera sigue con su cuenta: " .. tostring(p.cab.Sub:GetText()))
  T.Foto("recuadro-sin-guia")
end)
PRUEBA_FIN()
