-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Prueba de la 1.7.0 (R17): tu meta a largo plazo (tu montura, un objeto, oro, un oficio, una mazmorra) en el mismo
-- recuadro.
--
-- Toxic, 10/12: «que sea de ayudar a los usuarios… sobre todo en objetivos a largo plazo como objetos, oro, montura…
-- pero que sea muy intuitivo». El plan que sigues salía en otra tarjeta con marco y dos botones debajo de tu misión, decía
-- «Juntar 100» sin decir cuánto llevas, se quedaba ahí al cumplirlo y, al dejarlo, la flecha te seguía llevando.
PRUEBA_AREA("1.7.0 plan")
dofile("tools/banco/ruta170.lua")
local T = R170
T.Poner({ { 322, true }, 1275, 204, 1199, 303, 657, 691, 642, 651 })
local N = T.Entrar()
local Ru = T.Ru
local G, Rs, Pl, Vt, L = Ru.Guia, Ru.Rastreador, Ru.Planes, Ru.Vuelta, Ru.L
local V = N.Viaje
Rs.Mostrar()
dofile("tools/banco/recuadro170.lua")
local C = R170C
local pintar, vista, letras, caja, cuerpo, dice, lineas = C.pintar, C.vista, C.letras, C.caja, C.cuerpo, C.dice, C.lineas
local arribaDe, sano, quieto, boton = C.arribaDe, C.sano, C.quieto, C.boton
local ORO = 184512
GetMoney = function() return ORO end
local function limpio(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T[^|]*|t", "")) end

local guias = {} -- (las pestañas de tu guía, para volver a abrirla)
for _, p in ipairs((G.Pestanas())) do guias[#guias + 1] = p.id end
local function sinGuia() for i = #G.Pestanas(), 1, -1 do G.CerrarPestana(i, true) end T.Correr() pintar() end
local function conGuia() if #G.Pestanas() == 0 then G.Abrir(guias[1]) end T.Correr() pintar() end
local function seguir(pl) REVISA(pl and Pl.Seguir(pl.id), "no pudo seguir el plan") T.Correr() pintar() return pl end
local function nuevo(nombre, metas) return seguir(Pl.Nuevo(nombre, metas)) end
-- Lo que dice la fila del plan -> nombre, lo que toca, cuenta | nil, lo demás | nil, el botón | nil
local function fila()
  local b = Rs.Piezas().plan
  if not b:IsVisible() then return nil end
  local function t(fs) return fs and fs:IsVisible() and limpio(fs:GetText() or "") or nil end
  return t(b.Nombre), t(b.Titulo), t(b.Cuenta), t(b.Texto), b.Boton and t(b.Boton.Texto)
end

---------------------------------------------------------------------------
PASO("con una guía: una fila más, con lo que llevas; no otra tarjeta", function()
  REVISA(#guias > 0, "la escena no trae guía")
  Pl.Dejar() T.Correr() pintar()
  local p = Rs.Piezas()
  REVISA(not p.plan:IsShown(), "sin plan, algo ocupa su lugar")
  local solaC = T.Recuadro():GetHeight()
  seguir(Pl.DesdePlantilla("montura"))
  local nombre, toca, cuenta, mas, bot = fila()
  print("PRUEBA: la fila del plan: " .. tostring(nombre) .. " | " .. tostring(toca) .. " | " .. tostring(cuenta) .. " | " .. tostring(mas) .. " | " .. tostring(bot))
  REVISA(nombre == "Mi primera montura", "no dice cuál plan: " .. tostring(nombre))
  REVISA(toca and toca:find("^Juntar 100"), "no dice qué toca: " .. tostring(toca))
  REVISA(cuenta == "18/100", "no dice cuánto llevas: " .. tostring(cuenta))
  REVISA(bot == "Cómo hacer oro", "no dice cómo hacerlo: " .. tostring(bot))
  REVISA(p.plan.caja == nil and not p.plan.Uno:IsShown() and not p.plan.Dos:IsShown(), "sigue siendo otra tarjeta, con sus botones")
  local alto = T.Recuadro():GetHeight() - solaC
  REVISA(alto <= 72, ("ocupa %d px de más (antes eran 102)"):format(alto))
  REVISA(p.cab.Titulo:GetText() ~= "Mi primera montura", "la cabecera ya no dice tu guía")
  for _, compacta in ipairs({ true, false }) do
    vista(compacta)
    local donde = "con guía, " .. (compacta and "compacta" or "amplia")
    sano(donde) quieto(donde)
    local sig = p.siguientes[1]
    REVISA(sig:IsShown() and arribaDe(p.plan) < arribaDe(sig), donde .. ": el plan va antes que lo que haces ahora")
    T.Foto("plan-guia-" .. (compacta and "compacta" or "amplia"))
  end
  vista(true)
  -- con una sugerencia: el plan primero, la sugerencia al final
  T.Poner({ { 322, true }, { 691, true }, { 642, true }, 1275, 204 }) T.Diario() T.Correr() pintar()
  REVISA(p.aviso:IsShown() and arribaDe(p.aviso) < arribaDe(p.plan), "la sugerencia no va abajo de todo: " .. lineas())
  sano("con una sugerencia") quieto("con una sugerencia")
  T.Foto("plan-guia-sugerencia")
  T.Poner({ { 322, true }, 1275, 204, 1199, 303, 657, 691, 642, 651 }) T.Diario() T.Correr() pintar()
end)

PASO("cuánto llevas y cuánto te falta, en cada clase de meta", function()
  local function ver(metas) nuevo("Mi plan", metas) local _, toca, cuenta, mas, bot = fila() return toca, cuenta, mas, bot end
  ORO = 184512
  local toca, cuenta, mas = ver({ { tipo = "oro", cobre = 1000000 } })
  REVISA(cuenta == "18/100" and mas == nil, "oro: " .. tostring(cuenta) .. " · " .. tostring(mas))
  CON(AlfaComercio, { OroPorHora = function() return { segundos = 5400, porHora = 120000 } end }, function()
    _, cuenta, mas = ver({ { tipo = "oro", cobre = 1000000 } })
    REVISA(cuenta == "18/100" and mas and mas:find("^≈ .+ a tu ritmo$"), "oro, con tu ritmo: " .. tostring(cuenta) .. " · " .. tostring(mas))
  end)
  -- (un oro que no es redondo: la cuenta de cobre no dice nada; va la frase)
  _, cuenta, mas = ver({ { tipo = "oro", cobre = 1234567 } })
  REVISA(cuenta == nil and mas and mas:find("^Tienes "), "oro que no es redondo: " .. tostring(cuenta) .. " · " .. tostring(mas))
  toca, cuenta = ver({ { tipo = "nivel", nivel = 40 } })
  REVISA(toca == "Llegar a nivel 40" and cuenta == "36/40", "nivel: " .. tostring(toca) .. " · " .. tostring(cuenta))
  toca, cuenta = ver({ { tipo = "prof", linea = 186, nivel = 150 } })
  REVISA(toca and toca:find("a 150$") and cuenta == "122/150", "oficio: " .. tostring(toca) .. " · " .. tostring(cuenta))
  _, cuenta, mas = ver({ { tipo = "prof", linea = 197, nivel = 1 } })
  REVISA(cuenta == nil and mas == "Aún no la aprendes", "un oficio sin aprender: " .. tostring(cuenta) .. " · " .. tostring(mas))
  _, cuenta = ver({ { tipo = "objeto", item = 2772, cantidad = 20 } })
  REVISA(cuenta and cuenta:find("^%d+/20$"), "objeto: " .. tostring(cuenta))
  local _, _, texto = ver({ { tipo = "nota", texto = "Arma tu grupo" } })
  REVISA(texto == "Márcala cuando la hagas" and select(3, fila()) == nil, "nota: " .. tostring(texto))
  toca = ver({ { tipo = "lugar", modo = "servicio", servicio = "repair", nombre = L["Reparar tu equipo"] } })
  REVISA(toca == "Reparar tu equipo", "un lugar que ya dice qué hacer: " .. tostring(toca))
  toca = ver({ { tipo = "lugar", modo = "servicio", servicio = "class", nombre = L["Tu entrenador de clase"] } })
  REVISA(toca == "Ir a: Tu entrenador de clase", "un lugar: " .. tostring(toca))
  Pl.Dejar()
end)

PASO("si es lo único que sigues, el recuadro entero es tu plan", function()
  sinGuia()
  local p = Rs.Piezas()
  REVISA(p.vacio:IsShown(), "sin guía ni plan no dice qué hacer")
  seguir(Pl.DesdePlantilla("montura"))
  sinGuia()
  for _, compacta in ipairs({ true, false }) do
    vista(compacta)
    local donde = "solo el plan, " .. (compacta and "compacta" or "amplia")
    REVISA(p.cab.Titulo:GetText() == "Mi primera montura", donde .. ": la cabecera dice «" .. tostring(p.cab.Titulo:GetText()) .. "»")
    REVISA((p.cab.Sub:GetText() or ""):find("^0 de %d metas$"), donde .. ": no dice cuántas llevas: " .. tostring(p.cab.Sub:GetText()))
    REVISA(p.cab.Avance:IsShown(), donde .. ": sin la barra de su avance")
    local nombre, toca, cuenta = fila()
    REVISA(nombre == nil and toca and toca:find("^Juntar 100") and cuenta == "18/100", donde .. ": " .. lineas())
    REVISA(p.plan.Uno:IsVisible() and p.plan.Uno.Texto:GetText() == "Cómo hacer oro" and p.plan.Dos:IsVisible(), donde .. ": sus botones no están a la vista")
    REVISA(dice("Luego: Llegar a nivel 40"), donde .. ": no dice qué sigue: " .. lineas())
    REVISA(not p.vacio:IsShown() and not p.fin:IsShown(), donde .. ": sigue el cuadro vacío")
    sano(donde) quieto(donde, true)
    T.Foto("plan-solo-" .. (compacta and "compacta" or "amplia"))
  end
  vista(true)
  -- cumples la primera: avanza sola y lo dice la cabecera
  ORO = 1200000 FIRE_EVENT("PLAYER_MONEY") RUN_TIMERS(3) T.Correr() pintar()
  local _, toca, cuenta = fila()
  REVISA(toca == "Llegar a nivel 40" and cuenta == "36/40" and (p.cab.Sub:GetText() or ""):find("^1 de "), "ya tienes el oro y no avanzó: " .. lineas())
  ORO = 184512
  -- plegado: solo lo de ahora
  Rs.Plegar(true) pintar()
  REVISA(not p.plan.Uno:IsVisible() and not dice("Luego:"), "plegado sigue trayendo lo demás: " .. lineas())
  sano("solo el plan, plegado")
  Rs.Plegar(false) pintar()
  -- una nota: el botón es marcarla
  nuevo("Mi plan", { { tipo = "nota", texto = "Arma tu grupo de 5 (buscador de grupos o tu manada)." }, { tipo = "nivel", nivel = 40 } })
  sinGuia()
  REVISA(p.plan.Uno:IsVisible() and p.plan.Uno.Texto:GetText() == "Ya la hice" and not p.plan.Dos:IsShown(), "una nota no se puede marcar")
  sano("una nota") quieto("una nota", true)
  boton(p.plan.Uno) T.Correr() pintar()
  REVISA(select(2, fila()) == "Llegar a nivel 40", "marcada y sigue ahí: " .. lineas())
  -- sin metas: lo dice y te lleva a ponerle una
  nuevo("Mi plan", {}) sinGuia()
  REVISA(dice("Tu plan no tiene metas") and p.plan.Uno:IsVisible() and p.plan.Uno.Texto:GetText() == "Ver mi plan", "sin metas: " .. lineas())
  sano("sin metas")
  Pl.Dejar() conGuia()
end)

PASO("cumplido, desaparece", function()
  local p = Rs.Piezas()
  conGuia()
  Pl.Dejar() T.Correr() pintar()
  local h0 = T.Recuadro():GetHeight()
  local pl = nuevo("Mi plan", { { tipo = "nivel", nivel = 40 } })
  REVISA(p.plan:IsShown(), "la escena no trae plan")
  Pl.MarcarHecha(pl, pl.metas[1], true) T.Correr() pintar()
  REVISA(not p.plan:IsShown() and math.abs(T.Recuadro():GetHeight() - h0) < 1, "el plan cumplido sigue ocupando el recuadro: " .. lineas())
  sinGuia()
  REVISA(p.vacio:IsShown() and not p.plan:IsShown(), "cumplido y sin guía no dice qué hacer: " .. lineas())
  Pl.Dejar() conGuia()
end)

PASO("la flecha que puso una meta se va con ella", function()
  local function lugar() return { tipo = "lugar", modo = "servicio", servicio = "repair", nombre = L["Reparar tu equipo"] } end
  local function ahi(pl) -- ¿la flecha va a la meta de ese plan?
    local t, mapa, x, y = V.DestinoActual(), Pl.Destino(pl.metas[1])
    return t ~= nil and mapa ~= nil and t.map == mapa and math.abs(t.x - x) < 0.3 and math.abs(t.y - y) < 0.3
  end
  for _, caso in ipairs({
    { "la marcas", function(pl) Pl.MarcarHecha(pl, pl.metas[1], true) end },
    { "dejas el plan", function() Pl.Dejar() end },
    { "sigues otro", function() nuevo("Otro plan", { { tipo = "nivel", nivel = 40 } }) end },
    { "borras el plan", function(pl) Pl.Borrar(pl.id) end },
    { "quitas la meta", function(pl) Pl.QuitarMeta(pl.id, pl.metas[1].uid) end },
  }) do
    for _, con in ipairs({ true, false }) do
      Pl.Dejar()
      local pl = nuevo("Mi plan", { lugar(), { tipo = "nivel", nivel = 40 } })
      if con then conGuia() else sinGuia() end
      if not ahi(pl) then Pl.Ir(pl.metas[1]) T.Correr() pintar() end
      REVISA(ahi(pl), caso[1] .. ": la escena no puso la flecha en la meta")
      local copia = { metas = { pl.metas[1] } }
      caso[2](pl) T.Correr() pintar()
      REVISA(not ahi(copia), caso[1] .. (con and ", con guía" or ", sin guía") .. ": la flecha sigue yendo a " .. tostring(V.DestinoActual() and V.DestinoActual().label))
      if con then REVISA(G.EsMiDestino(V.DestinoActual()), caso[1] .. ": la flecha no volvió a tu guía") end
    end
  end
  -- lo que pusiste tú a mano no se toca
  Pl.Dejar()
  local pl = nuevo("Mi plan", { lugar() })
  V.Destino(1417, 30, 30, "A mano") T.Correr()
  Pl.Dejar() T.Correr()
  REVISA(V.DestinoActual() and V.DestinoActual().label == "A mano", "se llevó la flecha que pusiste tú")
  V.Soltar()
  -- la distancia, una sola vez: si la flecha va ahí, la dice ella
  conGuia()
  pl = nuevo("Mi plan", { lugar() })
  REVISA(ahi(pl) and select(4, fila()) == nil, "con la flecha ahí, la fila repite la distancia: " .. lineas())
  REVISA(dice("La flecha va a:"), "no dice a dónde va la flecha: " .. lineas())
  sinGuia()
  REVISA(ahi(pl) and select(4, fila()) == nil and not dice("La flecha va a:"), "solo el plan: lo dice dos veces: " .. lineas())
  sano("de camino") quieto("de camino", true)
  V.Soltar() T.Correr() pintar()
  REVISA(select(4, fila()) ~= nil, "sin la flecha, no dice dónde queda: " .. lineas())
  Pl.Dejar() conGuia()
end)

PASO("su clic, su botón y su menú", function()
  local p = Rs.Piezas()
  conGuia()
  local pl = nuevo("Mi plan", { { tipo = "nivel", nivel = 40 }, { tipo = "oro", cobre = 1000000 } })
  local VP = Ru.VistaPlanes
  p.plan:Click("LeftButton") RUN_TIMERS(1)
  REVISA(VP.Mostrando(pl.id), "el clic no abre tu plan")
  p.plan:Click("LeftButton") RUN_TIMERS(1)
  REVISA(not VP.Mostrando(pl.id), "otro clic con tu plan ya abierto no hace nada")
  local hizo
  CON(Pl, { Ir = function(m) hizo = m end }, function()
    pintar()
    p.plan.Boton:Click("LeftButton")
    REVISA(hizo and hizo.uid == pl.metas[1].uid, "el botón no hace lo que dice")
  end)
  local op
  CON(Ru.K, { Menu = function(dueno, lista, _, elegir) op = { dueno = dueno, lista = lista, elegir = elegir } end }, function() p.plan:Click("RightButton") end)
  REVISA(op and #op.lista == 4, "el clic derecho no trae su menú") if not op then return end
  local por = {}
  for _, o in ipairs(op.lista) do por[o.texto] = o.valor end
  REVISA(por["Cómo subir"] and por["Ya la hice"] and por["Ver mi plan"] and por["Dejar de seguirlo"], "al menú le falta algo")
  op.elegir(por["Ver mi plan"]) op.elegir(por["Ver mi plan"]) RUN_TIMERS(1)
  REVISA(VP.Mostrando(pl.id), "«Ver mi plan», con el plan ya abierto, lo cierra")
  VP.Alternar(pl.id) RUN_TIMERS(1)
  op.elegir(por["Ya la hice"]) T.Correr() pintar()
  REVISA(select(2, fila()) and select(2, fila()):find("^Juntar 100"), "«Ya la hice» no pasa a la que sigue: " .. lineas())
  op.elegir(por["Dejar de seguirlo"]) T.Correr() pintar()
  REVISA(Pl.Activo() == nil and not p.plan:IsShown(), "«Dejar de seguirlo» no lo quitó")
  REVISA(Ru.EnCurso.PuedeDeshacer and Ru.EnCurso.PuedeDeshacer() ~= false, "no se puede deshacer")
end)

PASO("nombres largos, en cada ancho y en las dos vistas: nada se corta ni se encima", function()
  local LARGO = "Todo lo que me falta para entrar con mi hermandad a la Torre de la Espiral Negra"
  local PLANES = {
    { "Mi primera montura", Pl.DesdePlantilla("montura").metas },
    { LARGO, { { tipo = "oro", cobre = 12000000 }, { tipo = "nota", texto = "Arma tu grupo de 5 (buscador de grupos o tu manada) y avisa a qué hora salen." } } },
    { "Preparar la mazmorra", Pl.DesdePlantilla("mazmorra").metas },
    { LARGO, { { tipo = "nota", texto = "Arma tu grupo de 5 (buscador de grupos o tu manada) y avisa a qué hora salen." }, { tipo = "oro", cobre = 12000000 } } },
    { LARGO, { { tipo = "lugar", modo = "punto", mapa = 1417, x = 40, y = 40, nombre = "La entrada de la Fortaleza de la Roca Negra, del lado de Las Estepas Ardientes" }, { tipo = "nivel", nivel = 60 } } },
    { "Subir mis profesiones", Pl.DesdePlantilla("oficios").metas },
    { "Cocina", { { tipo = "objeto", item = 2772, cantidad = 1500 }, { tipo = "nivel", nivel = 60 } } },
  }
  local n, total = 0, 0
  for _, con in ipairs({ true, false }) do
    if con then conGuia() else sinGuia() end
    for i, d in ipairs(PLANES) do
      local pl = Pl.Nuevo(d[1], d[2])
      Pl.Seguir(pl.id) T.Correr()
      if not con then sinGuia() end
      for _, compacta in ipairs({ true, false }) do
        vista(compacta)
        for _, ancho in ipairs({ 300, 344, 440 }) do
          N.PonerAjuste("rutas.rastreadorAncho", ancho) RUN_TIMERS(1) pintar()
          local donde = ("plan %d, %s, %s, ancho %d"):format(i, con and "con guía" or "solo", compacta and "compacta" or "amplia", ancho)
          total = total + 1
          local bien = sano(donde)
          -- el botón chico no tapa el nombre, y se puede tocar
          local b = Rs.Piezas().plan
          if con then
            local l1, _, r1 = caja(b.Boton)
            local _, _, r2 = letras(b.Nombre)
            if not (b.Boton:IsVisible() and l1 >= r2 - 0.6 and r1 <= select(3, caja(T.Recuadro())) + 0.6) then bien = false NOTE("plan", donde .. ": el botón tapa el nombre o se sale") end
            REVISA(b.Boton:GetWidth() >= 18, donde .. ": el botón no se puede tocar")
          end
          if bien then n = n + 1 end
        end
      end
      Pl.Borrar(pl.id)
    end
  end
  N.PonerAjuste("rutas.rastreadorAncho", nil) vista(true)
  print("PRUEBA: " .. n .. " de " .. total .. " planes bien")
  REVISA(n == total, "alguno se corta, se sale o se encima")
end)

PASO("en la pelea: se repinta sin mover tus botones ni tocar el ratón", function()
  conGuia()
  -- (1.7.9, 38: «Empezar» renueva el de la plantilla que tenías, con lo hecho; aquí va uno nuevo)
  for _, x in ipairs(Pl.Lista()) do if x.plantilla == "montura" then Pl.Borrar(x.id) end end
  seguir(Pl.DesdePlantilla("montura"))
  local p, lock = Rs.Piezas(), InCombatLockdown
  local arriba = arribaDe(p.ahora)
  FIRE_EVENT("PLAYER_REGEN_DISABLED") InCombatLockdown = function() return true end
  ORO = 250000 FIRE_EVENT("PLAYER_MONEY") RUN_TIMERS(3) pintar()
  REVISA(select(3, fila()) == "25/100", "en la pelea la cuenta no sube: " .. tostring(select(3, fila())))
  REVISA(math.abs(arribaDe(p.ahora) - arriba) < 0.6, "el plan movió lo de ahora en plena pelea")
  InCombatLockdown = lock FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(2) pintar()
  Pl.Dejar() pintar()
end)
PRUEBA_FIN()
