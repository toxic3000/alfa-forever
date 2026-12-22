-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (revisión antes de instalar): el buscador, «Mi manada» corta y los avisos que dice Lya.
--
-- Lo que se veía:
--   1: con «Mi manada» corta (nadie más con Alfa), buscar «Que la manada vea a mi personaje» o «También en el minimapa»
--      te dejaba en la página corta, sin la fila.
--   2: recién entrando, buscar un aviso de «Cómo voy» te dejaba en la página sin él (sus filas se arman al abrirlos),
--      y «Tu tiempo de juego» resaltaba una fila escondida.
--   3: al pasar el minuto, la tarjeta «Hoy eres el único lobo por aquí» se cambiaba sola por la de la página completa.
--   4: lo que Lya decía sin ningún botón se callaba a la tercera «por no tocarlo».
--   5: «Tu tiempo de juego» apagado o con un plan en marcha: el buscador decía que llegó (a una fila escondida), y
--      buscar eso o algo que no está en la página te dejaba «Cómo voy» completa para siempre.
--   6: cualquier otro ajuste: si el buscador dice que llegó, la fila se ve y está resaltada.
PRUEBA_AREA("1.9.1 revision: paginas")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local N, O = AlfaNucleo, Alfa.UI.Options
local K = N.Kit
local MN, MI = NS_OF("Alfa_Manada"), NS_OF("Alfa_Inicio")
local Pm, Pi = MN.Pagina, MI.Pagina

-- (el reloj del juego avanza con TIEMPO: en el banco, time y GetServerTime van con el de la PC)
local reloj0, server0, base, g0 = time, GetServerTime, time(), GetTime()
time = function(t) if t then return reloj0(t) end return math.floor(base + GetTime() - g0) end
GetServerTime = function() return time() end

local function fila(f, clave, titulo, prof)
  for _, h in ipairs({ f:GetChildren() }) do
    local c, d = rawget(h, "Control"), rawget(h, "alfaDatos")
    if type(c) == "table" and ((clave and rawget(c, "alfaClave") == clave) or (type(d) == "table" and d.titulo == titulo)) then return h end
    local r = (prof or 0) < 12 and fila(h, clave, titulo, (prof or 0) + 1)
    if r then return r end
  end
end
-- La fila quedó a la vista: armada, visible, resaltada y dentro de lo que enseña la ventana.
local function llego(ok, clave, titulo)
  local w = O.view and fila(O.view, clave, titulo)
  REVISA(ok, "el buscador no llegó a «" .. titulo .. "»")
  if not REVISA(w ~= nil and w:IsVisible(), "buscaste «" .. titulo .. "» y su fila no se ve") then return end
  REVISA(O.resaltado == w, "el resaltado no cayó en «" .. titulo .. "»")
  local sc = O.frame.Scroll
  local y = (O.view:GetTop() or 0) - (w:GetTop() or 0) - sc:GetVerticalScroll()
  REVISA(y >= -1 and y < sc:GetHeight(), "«" .. titulo .. "» quedó fuera de la vista: a " .. math.floor(y) .. " de " .. math.floor(sc:GetHeight()))
end
-- Cuántas veces se rehace la página mientras corre fn (que abrir lo guardado no dé vueltas).
local function rehechas(fn)
  local r0, n = N.RehacerPagina, 0
  N.RehacerPagina = function(...) n = n + 1 return r0(...) end
  local r = fn()
  N.RehacerPagina = r0
  return n, r
end

local function manadaCorta()
  local R = MN.Red
  if R.OlvidarCerca then R.OlvidarCerca() end
  if R.diag then R.diag.recibidoEn = nil end
  Pm.verCompleta = nil
  N.Abrir("inicio") TIEMPO(1)
  N.Abrir("manada") TIEMPO(1)
  return REVISA(Pm.Corta(MN.Gente.Manada()) and Pm.ui.corto:IsVisible(), "«Mi manada» no salió corta: la prueba no prueba nada")
end

PASO("1: con «Mi manada» corta, el buscador abre la completa y enseña el ajuste", function()
  for _, x in ipairs({ { "manada.compartir", "Que la manada vea a mi personaje en el mapa" }, { "manada.minimapa", "También en el minimapa" } }) do
    if not manadaCorta() then return end
    -- (con «Ver» y con Enter)
    local n, ok = rehechas(function() return O.IrAlAjuste({ key = x[1], label = x[2] }, "manada", "") end)
    TIEMPO(1)
    llego(ok, x[1], x[2])
    REVISA(n <= 1, "abrir la completa rehizo la página " .. n .. " veces")
    manadaCorta()
    ok = O.IrAlMejor(x[2])
    TIEMPO(1)
    llego(ok, x[1], x[2])
  end
  -- (lo que no está en la página no la abre)
  manadaCorta()
  REVISA(O.IrAlAjuste({ key = "manada.noExiste", label = "Esto no existe" }, "manada", "") == false, "llegó a un ajuste que no existe")
  REVISA(not Pm.verCompleta, "buscar algo que no existe abrió la página completa")
  Pm.verCompleta = nil
end)

local function diaDeFabrica()
  N.Set("inicio", "diaTodo", false) N.Set("inicio", "verAjustes", false)
  Pi.horaOtro, Pi.horaElegida = nil, nil
  N.Abrir("inicio") TIEMPO(1)
end

PASO("2: recién entrando, el buscador llega a un aviso de «Cómo voy»", function()
  REVISA(not (Pi.ajustes and Pi.ajustes.grupos), "los avisos ya estaban armados: la prueba no prueba nada")
  diaDeFabrica()
  local n, ok = rehechas(function() return O.IrAlAjuste({ key = "inicio.recDurabilidad", label = "Avisarme cuando mi equipo se gaste" }, "dia", "") end)
  TIEMPO(1)
  llego(ok, "inicio.recDurabilidad", "Avisarme cuando mi equipo se gaste")
  REVISA(n <= 1, "abrir tus avisos rehizo la página " .. n .. " veces")
  -- (ya armados y otra vez plegados)
  diaDeFabrica()
  ok = O.IrAlMejor("equipo se gaste")
  TIEMPO(1)
  llego(ok, "inicio.recDurabilidad", "Avisarme cuando mi equipo se gaste")
  diaDeFabrica()
  n, ok = rehechas(function() return O.IrAlAjuste({ key = "inicio.noExiste", label = "Esto no existe" }, "dia", "") end)
  REVISA(ok == false and n <= 1, "con algo que no existe: " .. tostring(ok) .. ", " .. n .. " veces rehecha")
end)

PASO("2: «Tu tiempo de juego» sale con su barra", function()
  diaDeFabrica()
  local n, ok = rehechas(function() return O.IrAlAjuste({ key = "inicio.horaMin", label = "Tu tiempo de juego" }, "dia", "") end)
  TIEMPO(1)
  llego(ok, "inicio.horaMin", "Tu tiempo de juego")
  REVISA(n <= 1, "abrir tu tiempo rehizo la página " .. n .. " veces")
  diaDeFabrica()
  ok = O.IrAlMejor("tu tiempo de juego")
  TIEMPO(1)
  llego(ok, "inicio.horaMin", "Tu tiempo de juego")
  diaDeFabrica()
end)

PASO("5: si «Tu tiempo de juego» no sale hoy, el buscador no dice que llegó ni cambia tu página", function()
  local TM = MI.Tiempo
  local function igual(que)
    TIEMPO(1)
    REVISA(N.Get("inicio", "diaTodo") == false, que .. ": te dejó «Cómo voy» completa")
    REVISA(N.Get("inicio", "verAjustes") == false, que .. ": te dejó abiertos los ajustes de «Cómo voy»")
  end
  local function ninguno(que)
    REVISA(O.IrAlAjuste({ key = "inicio.horaMin", label = "Tu tiempo de juego" }, "dia", "") == false, que .. ": dice que llegó a «Tu tiempo de juego»")
    igual(que)
  end
  diaDeFabrica()
  N.Set("inicio", "horaPlan", false)
  TIEMPO(1)
  ninguno("apagado")
  N.Set("inicio", "horaPlan", true)
  diaDeFabrica()
  -- (el plan, puesto con lo mismo que «Empezar»)
  REVISA(TM.Empezar({ total = 60, pasos = { { tipo = "guia", min = 30 }, { tipo = "final", min = 30 } } }) ~= false and TM.Actual(), "no empezó el plan (el caso no vale)")
  TIEMPO(1)
  ninguno("con un plan en marcha")
  TM.Dejar()
  diaDeFabrica()
  -- (lo que no está en la página: con la build de antes de la revisión también pasaba bien; se rompió a medio arreglo)
  REVISA(O.IrAlAjuste({ key = "inicio.noExiste", label = "Esto no existe" }, "dia", "") == false, "llegó a un ajuste que no existe")
  igual("algo que no existe")
  -- (y ya sin plan, llega)
  local ok = O.IrAlAjuste({ key = "inicio.horaMin", label = "Tu tiempo de juego" }, "dia", "")
  TIEMPO(1)
  llego(ok, "inicio.horaMin", "Tu tiempo de juego")
  diaDeFabrica()
end)

-- Todo lo que el buscador encuentra con palabras de siempre, uno por uno. Lo que vive en un grupo plegado que no sabe abrirse
-- (Comodidades, Combate, Mundo) da false: aquí solo se cuenta.
PASO("6: de cientos de ajustes, ninguno «llega» a una fila escondida, y los de siempre siguen llegando", function()
  local vistos, lista = {}, {}
  for _, q in ipairs({ "a", "e", "de", "mi", "aviso", "tiempo", "mapa", "sonido", "color", "bolsa", "flecha", "pesca", "lya", "cura", "mazmorra", "chat", "barra", "comida", "letra" }) do
    for _, g in ipairs((O.Search(q))) do
      for _, c in ipairs(g.controls) do
        local k = table.concat({ g.pageKey, tostring(g.tabName), tostring(c.key or c.psClave), tostring(c.label) }, "|")
        if not vistos[k] then vistos[k] = true lista[#lista + 1] = { k, c, g.pageKey, g.tabName } end
      end
    end
  end
  local porPagina, bien, falsos, malos = {}, 0, 0, {}
  for _, e in ipairs(lista) do
    N.Set("inicio", "diaTodo", false) N.Set("inicio", "verAjustes", false)
    local c = e[2]
    if c.psFilaKit then c = { key = c.psClave, label = c.label } end -- (lo mismo que su «Ver»)
    if O.IrAlAjuste(c, e[3], e[4]) then
      local w = O.resaltado
      if w and w:IsVisible() and w.psResalte:IsVisible() then
        bien = bien + 1
        porPagina[e[3]] = (porPagina[e[3]] or 0) + 1
      else malos[#malos + 1] = e[1] end
    else falsos = falsos + 1 end
  end
  local paginas = 0
  for _ in pairs(porPagina) do paginas = paginas + 1 end
  print("KPI buscador: " .. #lista .. " ajustes, " .. bien .. " a la vista en " .. paginas .. " páginas, " .. falsos .. " sin llegar, " .. #malos .. " escondidos")
  REVISA(#malos == 0, #malos .. " ajustes «llegan» a una fila que no se ve: " .. table.concat(malos, "; ", 1, math.min(4, #malos)))
  REVISA(bien >= 600 and paginas >= 12, "el buscador llega a menos ajustes: " .. bien .. " en " .. paginas .. " páginas")
  diaDeFabrica()
end)

local function textos(f, l, prof)
  l, prof = l or {}, prof or 0
  if not f:IsVisible() or prof > 6 then return l end
  for _, r in ipairs({ f:GetRegions() }) do if r.GetText and r:IsVisible() and (r:GetText() or "") ~= "" then l[#l + 1] = r:GetText() end end
  for _, h in ipairs({ f:GetChildren() }) do textos(h, l, prof + 1) end
  return l
end
-- Sin hermandad y mientras Alfa entra a su canal (hasta 40 s al llegar): ahí las dos tarjetas miden lo mismo, y la de la
-- página completa («Buscando a la manada…») se quedaba puesta.
PASO("3: pasa el minuto y «Mi manada» corta conserva su tarjeta", function()
  local canal0, clan0, unir0 = GetChannelName, IsInGuild, rawget(_G, "JoinTemporaryChannel")
  JoinTemporaryChannel = function() end -- (el juego recibe el pedido y tarda en contestar)
  GetChannelName = function(n) if type(n) == "string" and n:find("^AlfaJauria") then return 0 end return canal0(n) end
  IsInGuild = function() return false end
  N.Set("manada", "compartir", false)
  TIEMPO(5)
  if manadaCorta() then
    local function ve() return table.concat(textos(Pm.ui.tablero.Accion), " / ") end
    TIEMPO(8)
    base = base + (56 - time() % 60) -- (al minuto le quedan 4 s; la página se revisa cada 15)
    N.Set("manada", "compartir", true)
    TIEMPO(1)
    local viva, visto = Pm.ui.firmaViva, nil
    REVISA(ve():find("Hoy eres el único lobo por aquí", 1, true), "la corta no salió con su tarjeta: " .. ve())
    local entrando = false
    for _ = 1, 8 do
      TIEMPO(1)
      if Pm.ui.firmaViva ~= viva and select(2, MN.Red.Via()) == "entrando" then entrando = true end
      if not ve():find("Hoy eres el único lobo por aquí", 1, true) then visto = visto or ve() end
    end
    REVISA(entrando, "no pasó ningún minuto entrando al canal: la prueba no prueba nada")
    REVISA(not visto, "al pasar el minuto, la tarjeta de la corta cambió a: " .. tostring(visto))
    REVISA(Pm.ui.corto:IsVisible(), "la página dejó de ser la corta")
  end
  GetChannelName, IsInGuild, JoinTemporaryChannel = canal0, clan0, unir0
end)

PASO("4: lo que Lya dice sin botón no se calla por no tocarlo; con botón, sí", function()
  O.frame:Hide()
  local antes = N.Get("lya", "frecuencia")
  N.Set("lya", "frecuencia", "muchos")
  N.ReactivarTodos()
  TIEMPO(130)
  local porLya, dijo = K.AvisoPorLya, nil
  K.AvisoPorLya = function(o) dijo = porLya(o) return dijo end -- (la de verdad; solo se apunta si lo dijo)
  local function tres(id, con)
    local l = {}
    for i = 1, 3 do
      dijo = nil
      local r = K.Aviso({ id = id, titulo = "Zona de la prueba", texto = "Dato " .. i .. " de " .. id, accion = con })
      l[i] = r == false and "callado" or dijo and "Lya" or "tarjeta"
      TIEMPO(130)
    end
    return table.concat(l, ", ")
  end
  local sin = tres("prueba.sinBoton")
  local con = tres("prueba.conBoton", { texto = "Ver", alClic = function() end })
  K.AvisoPorLya = porLya
  print("KPI sin botón: " .. sin .. "; con botón: " .. con)
  REVISA(sin == "Lya, Lya, Lya", "un aviso sin nada que tocar se calló por no tocarlo: " .. sin)
  REVISA(con == "Lya, Lya, callado", "uno con botón, sin tocarlo dos veces, tenía que callarse: " .. con)
  N.ReactivarTodos()
  N.Set("lya", "frecuencia", antes)
end)

time, GetServerTime = reloj0, server0
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
