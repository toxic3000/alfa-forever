-- Prueba de la 2.0.0 (carril jugador, 1): qué sigue al llegar al 60.
--
-- Al 60, «Camino al 60» se iba de «Cómo voy» y su ventana solo decía «¡Ya llegaste al 60!». Ahora la tarjeta sigue, con «Ver qué
-- sigue», y la ventana trae tus accesos, tu pieza más floja y el oro de la épica, cada uno con su botón.
--   * solo lo que el juego confirma: una llave o misión que este cliente no conoce no sale (ni «Requisito», ni nada por confirmar)
--   * lo que ya tienes no sale; el que menos misiones pide, primero; tres accesos como mucho
--   * si un nombre llega después, la ventana lo pone sola; sin nada que decir, la felicitación de siempre
--   * antes del 60, todo igual
-- Falla con la 1.9.9.
PRUEBA_AREA("2.0.0 qué sigue al 60")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local MI = NS_OF("Alfa_Inicio")
local P, C = MI.Pagina, N.Cliente
local VC = P.Camino
local nivel = 60
UnitLevel = function() return nivel end
GetMoney = function() return 400 * 10000 end

-- Lo que este cliente conoce: el sello de la Cumbre, la llave de Stratholme, el amuleto y la misión del Núcleo
local OBJ = { [12344] = "Sello de ascensión", [12382] = "Llave de la ciudad", [16309] = "Amuleto de Draco" }
local MIS = { [7848] = "Sintonía con el Núcleo" }
local tengo, pedidos = {}, {}
C.NombreObjeto = function(id) return OBJ[id] end
C.PedirObjeto = function(id, fn) pedidos[id] = fn or pedidos[id] end -- (como el de verdad: quien ya espera sigue esperando)
C.TituloMision = function(q) return MIS[q] end
C.MisionHecha = function() return false end
C_Item.GetItemCount = function(id) return tengo[id] and 1 or 0 end
C_Item.IsEquippedItem = function() return false end
local clic = 0
AlfaBuilds.PiezaFloja = function() return { icono = "ic-personaje", texto = "Hombros: tu pieza más floja. La siguiente: Hombreras, de un jefe.", boton = "Llévame", alClic = function() clic = clic + 1 end } end
C.RangoOficio = function(id) return id == 762 and 75 or 0 end

local function sigue()
  local t = {}
  for _, e in ipairs(VC.rejSigue and VC.rejSigue:IsShown() and VC.rejSigue.elementos or {}) do t[#t + 1] = e end
  return t
end
local function abrir()
  P.AbrirCamino() RUN_TIMERS(2)
  local t, todo = sigue(), {}
  for i, e in ipairs(t) do todo[i] = tostring(e.Titulo:GetText()) .. " = " .. tostring(e.Texto:GetText()) end
  todo = table.concat(todo, "\n")
  print(todo)
  return t, todo
end

PASO("«Cómo voy» guarda la tarjeta y su botón abre la ventana", function()
  N.Abrir("dia") RUN_TIMERS(3)
  REVISA(P.camino:IsShown(), "al 60 la tarjeta del camino desaparece")
  local b = P.camino.Tarjeta.Accion
  if REVISA(P.camino:IsShown() and b and b:IsShown(), "la tarjeta no trae botón") then
    b:Click() RUN_TIMERS(2)
    REVISA(VC.v and VC.v:IsShown(), "el botón no abre la ventana")
  end
end)

PASO("la ventana trae accesos, tu pieza floja y la épica, cada uno con botón", function()
  local t, todo = abrir()
  REVISA(#t == 5, "trae " .. #t .. " cosas (3 accesos, tu equipo y tu montura)")
  REVISA(todo:find("Sello de ascensión", 1, true) and todo:find("Hombros", 1, true) and todo:find("montura épica", 1, true), "falta algo")
  REVISA(not todo:find("Requisito", 1, true) and not todo:find("confirmar", 1, true), "enseña algo sin confirmar")
  for i, e in ipairs(t) do REVISA(e.Accion and e.Accion:IsShown(), "la número " .. i .. " no trae botón") end
  if t[4] then t[4].Accion:Click() end
  REVISA(clic == 1, "«Llévame» de tu pieza no hizo lo suyo")
end)

PASO("«Guíame» arma la ruta de la misión de acceso", function()
  local pedida
  CON(AlfaRuta, { Desbloquear = function(q) pedida = q end }, function()
    for _, e in ipairs(sigue()) do
      if e.Accion:IsShown() and e.Accion.Texto and e.Accion.Texto:GetText() == "Guíame" then e.Accion:Click() break end
    end
  end)
  TIEMPO(2) -- (al empezar la ruta, la ventana se va)
  REVISA(pedida ~= nil, "«Guíame» no pidió la ruta")
end)

PASO("lo que ya tienes no sale; lo que el juego trae después, sí", function()
  tengo[12344] = true
  local t, todo = abrir()
  REVISA(not todo:find("Sello de ascensión", 1, true), "te falta una llave que ya tienes")
  REVISA(not todo:find("Llave esqueleto", 1, true), "sale una que el juego aún no conoce")
  OBJ[13704] = "Llave esqueleto"
  if pedidos[13704] then pedidos[13704](13704, true) end
  TIEMPO(2)
  local hay
  for _, e in ipairs(sigue()) do if tostring(e.Texto:GetText()):find("Llave esqueleto", 1, true) then hay = true end end
  REVISA(hay, "llegó el nombre de la llave y la ventana no la puso")
end)

PASO("sin nada confirmado, la felicitación sola; antes del 60, lo de siempre", function()
  OBJ, MIS = {}, {}
  AlfaBuilds.PiezaFloja = function() return nil end
  C.RangoOficio = function() return 150 end
  local t = abrir()
  REVISA(#t == 0 and not (VC.secSigue and VC.secSigue:IsShown()), "sin nada confirmado enseña " .. #t)
  nivel = 39
  t = abrir()
  REVISA(#t == 0 and VC.rejTramos:IsShown(), "al 39 la ventana cambió")
  VC.v:Cerrar()
end)

PASO("una llave que el juego no conoce se pide una vez: la ventana no se rehace sin parar", function()
  nivel = 60
  AlfaBuilds.PiezaFloja = function() return nil end
  local T6, veces, van = MI.Tras60, 0, {}
  C.PedirObjeto = function(id, fn) -- (el juego contesta que no existe)
    van[id] = (van[id] or 0) + 1
    if fn then N.Despues(1, function() fn(id, false) end) end
    return false
  end
  local antes = T6.Renglones
  T6.Renglones = function(...) veces = veces + 1 return antes(...) end
  P.AbrirCamino()
  for _ = 1, 60 do TIEMPO(1) end
  T6.Renglones = antes
  print("   en 60 s: " .. veces .. " veces")
  REVISA(veces <= 3, "quieta, la ventana se rehizo " .. veces .. " veces en 60 s")
end)

PASO("una llave cuya misión ya hiciste no ofrece «Guíame»: no hay a dónde", function()
  nivel = 60
  OBJ[12344], tengo[12344] = "Sello de ascensión", nil
  local hecha = C.MisionHecha
  C.MisionHecha = function(q) return q == 4743 end
  local _, todo = abrir()
  REVISA(todo:find("Sello de ascensión", 1, true), "no sale la llave que te falta")
  for _, e in ipairs(sigue()) do
    if tostring(e.Texto:GetText()):find("Sello de ascensión", 1, true) then
      REVISA(e.Accion:IsShown() and e.Accion.Texto:GetText() == "Ver la mazmorra", "ofrece «" .. tostring(e.Accion.Texto:GetText()) .. "»")
    end
  end
  -- (y si se pide de todos modos, nadie dice que la ruta empezó)
  local D = NS_OF("Alfa_Mazmorras").D
  REVISA(D.GuiarRequisito({ quests = { 4743 } }) == false, "dice que armó la ruta de una misión ya hecha")
  C.MisionHecha = hecha
end)

PASO("con todo listo, ni la ventana ni la tarjeta prometen algo que no hay", function()
  OBJ, MIS = {}, {}
  C.RangoOficio = function() return 150 end
  AlfaBuilds.PiezaFloja = function() return nil end
  local t = abrir()
  REVISA(#t == 0, "enseña " .. #t)
  REVISA(tostring(VC.resumen.Texto:GetText()):find("No encontré nada pendiente", 1, true), "la ventana no lo dice: " .. tostring(VC.resumen.Texto:GetText()))
  VC.v:Cerrar()
  N.Abrir("inicio") RUN_TIMERS(1) N.Abrir("dia") RUN_TIMERS(3)
  local c = P.camino.Tarjeta
  REVISA(P.camino:IsShown() and not (c.Accion and c.Accion:IsShown()), "la tarjeta sigue con «Ver qué sigue»")
  REVISA(not tostring(c.Texto:GetText()):find("mira qué te falta", 1, true), "la tarjeta sigue prometiendo: " .. tostring(c.Texto:GetText()))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN("2.0.0 qué sigue al 60")
