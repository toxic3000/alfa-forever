-- Prueba de la 1.4.5: experiencia (agente ux), mejoras 17 a 24 de docs/PLAN-1.4.4.md.
--
-- 17 Esc borra el buscador de la ventana de Alfa; 18 los menús del Kit con
-- flechas y Enter, solo abiertos y nunca en combate (sin tragarse teclas del
-- juego); 19 «¡Copiado!» con Ctrl+C; 20 pestañas que miden su texto real en
-- ruso/alemán; 22 la misión gris dicha en el cuadro del registro; 23 Mayús+clic
-- pega un objeto en Encargos; 24 «Lo nuevo para ti» con todo lo de la versión.
-- (La 21, «Precio sugerido», es del agente de oro: docs/notas-1.4.5/ux.md.)
PRUEBA_AREA("1.4.5 ux")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit

---------------------------------------------------------------------------
PASO("17: Esc borra lo que buscabas en la ventana de Alfa", function()
  A.UI.ShowOptions("inicio")
  local win = rawget(_G, "AlfaOptions")
  local s = win and win.Search
  REVISA(s, "la ventana de Alfa no tiene buscador")
  if not s then return end
  s:SetFocus()
  s:SetText("pesca")
  TIEMPO(1)
  local esc = s:GetScript("OnEscapePressed")
  esc(s)
  REVISA((s:GetText() or "") == "", "el primer Esc no borró «pesca» del buscador (solo salía del campo)")
  REVISA(s:HasFocus(), "el primer Esc sacó del campo: debía borrar y dejarte escribir")
  esc(s)
  REVISA(not s:HasFocus(), "el segundo Esc no salió del buscador")
end)

---------------------------------------------------------------------------
-- El teclado del menú: el banco no guarda EnableKeyboard; se anota aquí.
local menu
local function prepararMenu()
  local d = K.Desplegable(UIParent, { opciones = { { valor = 1, texto = "Uno" }, { separador = true }, { valor = 2, texto = "Dos" }, { valor = 3, texto = "Tres", apagada = true } }, valor = 1 })
  d:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  d:GetScript("OnClick")(d)
  menu = rawget(_G, "AlfaKitMenu")
  if menu and not menu.alfaPruebaTeclado then
    menu.alfaPruebaTeclado = true
    function menu:EnableKeyboard(on) self._teclado = on and true or false end
    function menu:IsKeyboardEnabled() return self._teclado == true end
    function menu:SetPropagateKeyboardInput(on) self._propaga = on and true or false end
    function menu:GetPropagateKeyboardInput() return self._propaga ~= false end
  end
  K.CerrarMenu()
  d:GetScript("OnClick")(d)
  return d
end

PASO("18: los menús se manejan con flechas y Enter, sin tragarse tus teclas", function()
  local d = prepararMenu()
  REVISA(menu and menu:IsShown(), "el menú del desplegable no se abrió")
  if not (menu and menu:IsShown()) then return end
  REVISA(menu:IsKeyboardEnabled(), "con el menú abierto, las flechas no lo manejan (no toma el teclado)")
  local tecla = menu:GetScript("OnKeyDown")
  REVISA(tecla, "el menú no escucha las teclas")
  if not tecla then return end
  -- Una tecla del juego (caminar) sigue de largo.
  tecla(menu, "W")
  REVISA(menu:GetPropagateKeyboardInput(), "con el menú abierto, la W ya no te deja caminar (el menú se traga las teclas)")
  tecla(menu, "1")
  REVISA(menu:GetPropagateKeyboardInput(), "con el menú abierto, la tecla 1 de tu barra no llega al juego")
  -- ↓ salta el separador; ↓ otra vez salta la apagada y vuelve a la primera.
  tecla(menu, "DOWN")
  REVISA(menu.lista.alfaCursor == 3, "↓ no pasó de «Uno» a «Dos» saltando el separador (cursor " .. tostring(menu.lista.alfaCursor) .. ")")
  REVISA(not menu:GetPropagateKeyboardInput(), "la flecha también le llegó al juego (giraría la cámara)")
  tecla(menu, "DOWN")
  REVISA(menu.lista.alfaCursor == 1, "↓ en la última que se puede elegir no volvió a la primera (saltando la apagada)")
  tecla(menu, "UP")
  REVISA(menu.lista.alfaCursor == 3, "↑ no subió de la primera a la última")
  tecla(menu, "ENTER")
  REVISA(d:Valor() == 2, "Enter no eligió «Dos» (quedó " .. tostring(d:Valor()) .. ")")
  REVISA(not menu:IsShown(), "Enter no cerró el menú")
  REVISA(not menu:IsKeyboardEnabled(), "al cerrar el menú se quedó con el teclado: tus flechas no moverían la cámara")
  -- Esc cierra sin elegir.
  d:GetScript("OnClick")(d)
  tecla(menu, "ESCAPE")
  REVISA(not menu:IsShown() and not menu:IsKeyboardEnabled(), "Esc no cerró el menú o se quedó con el teclado")
  REVISA(d:Valor() == 2, "Esc cambió lo elegido")
end)

PASO("18: en combate el menú nunca toma el teclado", function()
  local d = prepararMenu()
  REVISA(menu:IsKeyboardEnabled(), "fuera de combate el menú no tomó el teclado")
  local real = InCombatLockdown
  InCombatLockdown = function() return true end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(not menu:IsShown(), "al empezar la pelea el menú siguió abierto")
  REVISA(not menu:IsKeyboardEnabled(), "al empezar la pelea el menú se quedó con el teclado")
  -- Un menú abierto YA en combate (el clic derecho de Lya) va sin teclado.
  d:GetScript("OnClick")(d)
  REVISA(menu:IsShown(), "en combate el menú no se abrió")
  REVISA(not menu:IsKeyboardEnabled(), "un menú abierto en combate tomó el teclado: tus teclas de pelea no llegarían")
  local tecla = menu:GetScript("OnKeyDown")
  menu._propaga = nil
  tecla(menu, "DOWN")
  REVISA(menu._propaga == nil, "en combate el menú llamó a SetPropagateKeyboardInput (el juego lo bloquea en combate)")
  K.CerrarMenu()
  InCombatLockdown = real
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
end)

---------------------------------------------------------------------------
PASO("19: «¡Copiado!» al hacer Ctrl+C en un cuadro para copiar", function()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(300, 40)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, -120)
  local e = CreateFrame("EditBox", nil, f)
  e:SetAllPoints(f)
  e:SetText("Mi temporada en Alfa")
  REVISA(type(K.AlCopiar) == "function", "no hay «¡Copiado!» en el Kit")
  if type(K.AlCopiar) ~= "function" then return end
  K.AlCopiar(e, f)
  local antes = K.CopiasVistas()
  local ctrl = IsControlKeyDown
  IsControlKeyDown = function() return true end
  e:SetFocus()
  FIRE(e, "OnKeyDown", "C")
  REVISA(K.CopiasVistas() == antes + 1, "Ctrl+C no dijo «¡Copiado!»")
  -- Solo Ctrl+C (no la C sola, no sin el foco, no con el cuadro vacío).
  IsControlKeyDown = function() return false end
  FIRE(e, "OnKeyDown", "C")
  IsControlKeyDown = function() return true end
  e:ClearFocus()
  FIRE(e, "OnKeyDown", "C")
  e:SetFocus()
  e:SetText("")
  FIRE(e, "OnKeyDown", "C")
  REVISA(K.CopiasVistas() == antes + 1, "«¡Copiado!» salió sin Ctrl, sin el foco o con el cuadro vacío")
  IsControlKeyDown = ctrl
  e:ClearFocus()
  -- Los cuadros de copiar de la ventana (W.CopyBox) lo traen.
  local W = NS_OF("Alfa").Widgets
  local caja = W.CopyBox(f)
  REVISA(rawget(caja, "alfaAlCopiar"), "el cuadro de copiar de la ventana de Alfa no dice «¡Copiado!»")
  TIEMPO(2)
  f:Hide()
end)

---------------------------------------------------------------------------
PASO("20: las pestañas miden su texto real en ruso y alemán", function()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(600, 60)
  f:SetPoint("CENTER")
  local seg = K.Segmentos(f, { estilo = "segmentos", opciones = {
    { valor = "a", texto = "Ошибка" }, { valor = "b", texto = "Комментарий" }, { valor = "c", texto = "Umgebung" }, { valor = "d", texto = "Оружие" } }, valor = "a" })
  seg:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  seg:Acomodar(600)
  local tam = K.Tamano("insignia")
  -- Lo que miden de verdad con la letra de Alfa (Inter, medido): ~0,64 del
  -- tamaño por letra rusa; el banco calcula 0,57, el código de antes 0,5.
  for i, b in ipairs(seg.botones) do
    local t = b.Texto:GetText() or ""
    local n = #(t:gsub("[\128-\191]", ""))
    local real = (t:byte(1) or 0) >= 0xD0 and math.floor(n * tam * 0.64) or 0
    if real > 0 then
      REVISA(b.Texto:GetWidth() >= real, "la pestaña «" .. t .. "» mide " .. tostring(b.Texto:GetWidth()) .. " y su texto pide " .. real .. ": sale cortada en ruso")
    end
  end
  -- Un cuadro después, si el juego mide más, se acomoda sola.
  local b2 = seg.botones[2]
  local medido = b2.Texto.GetUnboundedStringWidth
  local avisado = false
  seg.alRemedir = function() avisado = true end
  seg:Acomodar(600)
  -- (el juego, ya dibujada, la mide más ancha que al armarla)
  b2.Texto.GetUnboundedStringWidth = function() return 140 end
  TIEMPO(0.5)
  REVISA(b2.Texto:GetWidth() >= 140, "cuando el juego midió la pestaña más ancha, no se volvió a acomodar")
  REVISA(avisado, "quien puso las pestañas no supo que se volvieron a acomodar")
  b2.Texto.GetUnboundedStringWidth = medido
  REVISA(K.AnchoEstimado("Мои маршруты", 11) > K.AnchoEstimado("Mis rutas", 11), "el ancho por letras no cuenta el ruso más ancho")
  f:Hide()
end)

---------------------------------------------------------------------------
PASO("22: una misión gris lo dice en el cuadro del registro", function()
  local Rt = NS_OF("Alfa_Rutas")
  local Gr = Rt and Rt.Grises
  REVISA(Gr and Gr.AlCuadro, "Rutas no tiene la línea de las misiones grises en el registro")
  if not (Gr and Gr.AlCuadro) then return end
  local registro = rawget(_G, "QuestScrollFrame") or CreateFrame("Frame", "QuestScrollFrame", UIParent)
  local fila = CreateFrame("Button", nil, registro)
  fila.questID = 4321
  local fuera = CreateFrame("Button", nil, UIParent)
  fuera.questID = 4321
  local soltable = Gr.EsSoltable
  Gr.EsSoltable = function(q) return q == 4321 end
  local lineas = {}
  local tip = GameTooltip
  local addLine = tip.AddLine
  tip.AddLine = function(self, t, ...) lineas[#lineas + 1] = t return addLine(self, t, ...) end
  local function pasar(dueno)
    lineas = {}
    tip:Hide()
    tip:SetOwner(dueno, "ANCHOR_RIGHT")
    tip:SetText("Una misión")
    tip:Show()
    return lineas
  end
  local function dice(l) for _, t in ipairs(l) do if tostring(t):find(Rt.L["Misión gris: ya casi no te da experiencia"], 1, true) then return true end end return false end
  REVISA(dice(pasar(fila)), "al pasar el ratón por una misión gris del registro, su cuadro no dice que puedes soltarla")
  REVISA(#lineas == 2, "la línea de la gris salió " .. #lineas .. " veces (debía salir una vez con su pista)")
  REVISA(not dice(pasar(fuera)), "la línea de la gris salió en un cuadro que no es del registro")
  Gr.EsSoltable = function() return false end
  REVISA(not dice(pasar(fila)), "la línea salió en una misión que no es gris")
  -- En combate, nada.
  Gr.EsSoltable = function(q) return q == 4321 end
  local real = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(not dice(pasar(fila)), "en combate se tocó el cuadro de la misión")
  InCombatLockdown = real
  tip:Hide()
  tip.AddLine = addLine
  Gr.EsSoltable = soltable
end)

---------------------------------------------------------------------------
PASO("23: Mayús+clic pega un objeto en Encargos", function()
  local Ma = NS_OF("Alfa_Manada")
  local En = Ma and Ma.Encargos
  REVISA(En and En.Pegar, "Encargos no sabe pegar un objeto")
  if not (En and En.Pegar) then return end
  -- Como la página de La Jauría: el bloque con .Que (el campo) y .Preguntar.
  local b = CreateFrame("Frame", nil, UIParent)
  local c = CreateFrame("Frame", nil, b)
  local e = CreateFrame("EditBox", nil, c)
  c.Campo, b.Que, b.Preguntar = e, c, CreateFrame("Button", nil, b)
  local otro = CreateFrame("EditBox", nil, UIParent)
  local foco = GetCurrentKeyBoardFocus
  local link = "|cff1eff00|Hitem:2575::::::::60:::::|h[Camisa roja]|h|r"
  e:SetText("capa")
  e:SetFocus()
  GetCurrentKeyBoardFocus = function() return e end
  REVISA(En.Pegar(link), "con el campo de Encargos con el foco, Mayús+clic no pegó el objeto")
  REVISA(e:GetText() == link, "el campo de Encargos no quedó con el enlace del objeto")
  local q, id = En.LeerPregunta(e:GetText())
  REVISA(id == 2575 and q == "Camisa roja", "el enlace pegado no se lee como el objeto (salió " .. tostring(q) .. ", " .. tostring(id) .. ")")
  -- Otro campo con el foco (el chat, un buscador): no se toca.
  otro:SetText("hola")
  otro:SetFocus()
  GetCurrentKeyBoardFocus = function() return otro end
  REVISA(not En.Pegar(link) and otro:GetText() == "hola", "Mayús+clic pegó en un campo que no es el de Encargos")
  -- Sin foco, nada.
  GetCurrentKeyBoardFocus = function() return nil end
  REVISA(not En.Pegar(link), "sin ningún campo con el foco, Encargos se quedó con el objeto")
  -- Un texto que no es objeto, tampoco.
  GetCurrentKeyBoardFocus = function() return e end
  REVISA(not En.Pegar("|Hspell:133|h[Bola de fuego]|h"), "Encargos pegó un hechizo (solo objetos)")
  GetCurrentKeyBoardFocus = foco
  e:ClearFocus()
  otro:ClearFocus()
  b:Hide()
end)

---------------------------------------------------------------------------
PASO("24: «Lo nuevo para ti» con todo lo de la versión", function()
  local Ly = rawget(_G, "AlfaLya")
  REVISA(Ly and Ly.LoNuevoAgregar and Ly.LoNuevoTodos, "Lya no recibe los puntos de los demás módulos")
  if not (Ly and Ly.LoNuevoTodos) then return end
  local v = tostring(N.version or ""):match("^(%d+%.%d+%.%d+)")
  -- Ya no se cuelan los puntos de la 1.4.3 en «Lo nuevo de la 1.4.5».
  local todos = Ly.LoNuevoTodos(v)
  local deOtra = false
  for _, p in ipairs(todos) do if p.version and p.version ~= v then deOtra = true end end
  REVISA(not deOtra, "en «Lo nuevo para ti» de la " .. tostring(v) .. " salen puntos de otra versión")
  REVISA(#todos >= 2, "«Lo nuevo para ti» de la " .. tostring(v) .. " no trae los puntos de esta versión (" .. #todos .. ")")
  -- La Bienvenida pasa sus notas de una versión (la 1.4.0 tiene seis).
  local de140 = Ly.LoNuevoTodos("1.4.0")
  local deBienvenida = 0
  for _, p in ipairs(de140) do if p.fuente == "bienvenida" then deBienvenida = deBienvenida + 1 end end
  REVISA(deBienvenida >= 6, "las notas de la Bienvenida no llegan a «Lo nuevo para ti» (" .. deBienvenida .. " de la 1.4.0)")
  -- Un módulo cualquiera puede pasar los suyos, con etiquetas.
  Ly.LoNuevoAgregar("prueba145", function(ver)
    if ver ~= v then return {} end
    return {
      { icono = "ic-oro", texto = "Punto de prueba para todos", peso = 50 },
      { icono = "ic-pesca", texto = "Punto de prueba de un módulo que no existe", modulo = "noexiste", peso = 60 },
      { icono = "ic-curacion", texto = "Punto de prueba para sanadores", sanador = true, peso = 70 },
    }
  end)
  local para = Ly.LoNuevoParaTi(nil, 10)
  local function hay(t) for _, p in ipairs(para) do if p.texto == t then return true end end return false end
  REVISA(hay("Punto de prueba para todos"), "un punto que otro módulo le pasó a Lya no sale en «Lo nuevo para ti»")
  REVISA(para[1] and para[1].texto == "Punto de prueba para todos", "el punto con más peso no salió primero")
  REVISA(not hay("Punto de prueba de un módulo que no existe"), "salió un punto de un módulo que no tienes")
  local perfil = NS_OF("Alfa_Lya").LoNuevo.Perfil()
  REVISA(hay("Punto de prueba para sanadores") == (perfil.sanador == true), "un punto para sanadores no respetó tu clase")
  Ly.LoNuevoAgregar("prueba145", function() return {} end)
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
