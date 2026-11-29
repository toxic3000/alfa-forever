-- Prueba de la 1.5.0: la ventana de Alfa sin el motor y sus mejoras (paquete 2).
--
-- Qué se revisa:
--   * la ventana (Options.lua) ya no llama a los Widgets ni al tema del motor:
--     se arma, cambia de página y busca solo con el Kit (Piel, Piezas, Armazón);
--   * U37 «Lo que cambiaste»: junta lo que no está como venía y lo vuelve con un clic;
--   * U18 una sola escala para la ventana principal y las demás (si se pide);
--   * U25 Tab / Mayús+Tab / Espacio en una ventana del Kit con el ratón encima;
--   * U29 tres cierres con la X del mismo módulo -> «¿Callo estos?» una vez;
--   * U30 la ventana de avisos con pestañas por de dónde vino;
--   * U10 «Enséñame» señala un control de verdad de la página.
-- Ayudantes: tools/banco/comun.lua.
PRUEBA_AREA("1.5.0 ventana")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local O = N.Ventana

local function cerrarTodo()
  if O and O.Cerrar then O.Cerrar() end
end

PASO("la ventana se arma y navega sin los Widgets ni el tema del motor", function()
  local W, T = A.Widgets, A.Theme
  local llamadas = {}
  local viejos = {}
  for _, tabla in ipairs({ W, T }) do
    if type(tabla) == "table" then
      for k, f in pairs(tabla) do
        if type(f) == "function" then
          viejos[#viejos + 1] = { tabla, k, f }
          tabla[k] = function(...)
            -- (solo lo que la ventana pide directo: no lo que piden las páginas del motor que arma)
            local quien = debug.getinfo(2, "S")
            local src = quien and (quien.source or quien.short_src) or ""
            if src:find("Options.lua", 1, true) then llamadas[#llamadas + 1] = (tabla == W and "Widgets." or "Theme.") .. k end
            return f(...)
          end
        end
      end
    end
  end
  local ok, err = pcall(function()
    O.Abrir("comodidades")
    TIEMPO_CORTO(0.5)
    for _, pagina in ipairs({ "appearance", "bienvenida", "guide", "cambios", "about", "inicio" }) do
      O.Seleccionar(pagina)
      TIEMPO_CORTO(0.3)
    end
    if O.SetQuery then O.SetQuery("flecha") end
    TIEMPO_CORTO(0.5)
    if O.SetQuery then O.SetQuery("") end
    O.MenuAlfa(O.Marco(), nil)
    TIEMPO_CORTO(0.3)
  end)
  for _, v in ipairs(viejos) do v[1][v[2]] = v[3] end
  REVISA(ok, "la ventana tronó al armarse o navegar: " .. tostring(err))
  REVISA(#llamadas == 0, #llamadas .. " llamadas de la ventana al motor: " .. table.concat(llamadas, ", ", 1, math.min(#llamadas, 12)))
  REVISA(O.Marco() and O.Marco():IsShown(), "la ventana no quedó abierta")
  cerrarTodo()
end)

PASO("U37: «Lo que cambiaste» junta lo cambiado y lo vuelve a como venía", function()
  REVISA(type(O.Cambiados) == "function", "no hay «Lo que cambiaste» (O.Cambiados)")
  if type(O.Cambiados) ~= "function" then return end
  N.PonerAjuste("ui.reduceMotion", nil)
  N.PonerAjuste("ui.reduceMotion", not N.AjusteDeFabrica("ui.reduceMotion"))
  local _, claves = O.Cambiados()
  local esta = false
  for _, c in ipairs(claves) do if c == "ui.reduceMotion" then esta = true end end
  REVISA(esta, "un ajuste cambiado (Menos movimiento) no sale en «Lo que cambiaste»")
  O.Abrir("cambios")
  TIEMPO_CORTO(0.5)
  local p = O.Pagina and O.Pagina()
  REVISA(p and p.key == "cambios", "la página «Lo que cambiaste» no abre")
  local v = O.Vista and O.Vista()
  local fila = false
  for _, w in pairs(v and v.cache or {}) do
    if w.psControl and w.psControl.key == "ui.reduceMotion" and w:IsShown() then fila = true end
  end
  REVISA(fila, "la fila de Menos movimiento no se ve en la página")
  local n = O.VolverComoVenia()
  REVISA(type(n) == "number" and n >= 1, "«Volver a como venía» no devolvió nada")
  REVISA(N.Ajuste("ui.reduceMotion") == N.AjusteDeFabrica("ui.reduceMotion"), "Menos movimiento no volvió a como venía")
  local _, quedan = O.Cambiados()
  REVISA(#quedan == 0, "tras «Volver a como venía» quedan " .. #quedan .. " cambiados: " .. table.concat(quedan, ", "))
  cerrarTodo()
end)

PASO("U18: con «mismo tamaño», las dos escalas van juntas", function()
  REVISA(N.AjusteDeFabrica("nucleo.escalaJunta") == false, "nucleo.escalaJunta no viene apagado de fábrica")
  N.PonerAjuste("nucleo.escalaVentanas", 1.1)
  N.PonerAjuste("ui.menuScale", 0.9)
  REVISA(math.abs((N.Ajuste("nucleo.escalaVentanas") or 0) - 1.1) < 0.001, "apagado, mover una escala movió la otra")
  N.PonerAjuste("nucleo.escalaJunta", true)
  REVISA(math.abs((N.Ajuste("ui.menuScale") or 0) - 1.1) < 0.001, "al prenderlo, la ventana principal no tomó la escala de las demás")
  N.PonerAjuste("nucleo.escalaVentanas", 1.2)
  REVISA(math.abs((N.Ajuste("ui.menuScale") or 0) - 1.2) < 0.001, "mover la de las ventanas no movió la principal")
  N.PonerAjuste("ui.menuScale", 1.4)
  REVISA(math.abs((N.Ajuste("nucleo.escalaVentanas") or 0) - 1.3) < 0.001, "mover la principal no movió las demás (con su tope de 130 %)")
  N.PonerAjuste("nucleo.escalaJunta", nil)
  N.PonerAjuste("nucleo.escalaVentanas", nil)
  N.PonerAjuste("ui.menuScale", nil)
end)

PASO("U25: Tab, Mayús+Tab y Espacio en una ventana del Kit", function()
  REVISA(type(K.TeclaVentana) == "function", "no hay teclado en las ventanas del Kit (K.TeclaVentana)")
  if type(K.TeclaVentana) ~= "function" then return end
  local v = K.Ventana({ nombre = "AlfaPruebaTeclado150", titulo = "Teclado", ancho = 400, alto = 300 })
  v:Abrir()
  local clics = {}
  local b1 = K.Boton(v.Cuerpo, "Uno", function() clics[#clics + 1] = 1 end)
  b1:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", 20, -20)
  local b2 = K.Boton(v.Cuerpo, "Dos", function() clics[#clics + 1] = 2 end)
  b2:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", 20, -80)
  local lista = K.Enfocables(v.Cuerpo)
  local i1, i2
  for i, b in ipairs(lista) do if b == b1 then i1 = i elseif b == b2 then i2 = i end end
  REVISA(i1 and i2 and i1 < i2, "los botones no salen en orden de lectura")
  v.IsMouseOver = function() return false end
  REVISA(K.TeclaVentana(v, "TAB") == false, "con el ratón fuera, Tab se lo quedó Alfa (debe ser del juego)")
  v.IsMouseOver = function() return true end
  -- Tab hasta llegar a b2, Espacio lo pulsa.
  local llegó = false
  for _ = 1, 12 do
    REVISA(K.TeclaVentana(v, "TAB") == true, "con el ratón encima, Tab no movió el foco")
    if K.Enfocado(v) == b2 then llegó = true break end
  end
  REVISA(llegó, "Tab nunca llegó al segundo botón")
  REVISA(K.TeclaVentana(v, "SPACE") == true and clics[#clics] == 2, "Espacio no pulsó el botón con el foco")
  local viejo = IsShiftKeyDown
  IsShiftKeyDown = function() return true end
  K.TeclaVentana(v, "TAB")
  IsShiftKeyDown = viejo
  REVISA(K.Enfocado(v) ~= b2, "Mayús+Tab no fue hacia atrás")
  REVISA(K.TeclaVentana(v, "W") == false, "una tecla cualquiera dejó de ser del juego")
  local vc = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(K.TeclaVentana(v, "TAB") == false, "en combate, Tab se lo quedó Alfa")
  InCombatLockdown = vc
  v:Cerrar()
  REVISA(K.Enfocado(v) == nil, "al cerrar la ventana, el foco se quedó")
end)

PASO("U29: tres cierres con la X del mismo módulo preguntan «¿Callo estos?» una vez", function()
  REVISA(type(K.CerroConX) == "function", "no hay pregunta tras cerrar avisos (K.CerroConX)")
  if type(K.CerroConX) ~= "function" then return end
  N.PonerAjuste("nucleo.avisos.bolsas", nil)
  local d = N.Datos("kit")
  if type(d.preguntoCallar) == "table" then d.preguntoCallar.bolsas = nil end
  local function pregunta()
    for _, a in ipairs(K.Avisos()) do
      if a.alfaVivo and a:IsShown() and a.alfaO and a.alfaO.alfaPreguntaCallar then return a end
    end
  end
  for i = 1, 3 do
    local a = K.Aviso({ titulo = "Bolsas " .. i, texto = "prueba", firma = "bolsas", pedido = true, lya = false })
    REVISA(type(a) == "table", "el aviso " .. i .. " no salió")
    if type(a) == "table" then a.BotonCerrar:Click() end
    TIEMPO_CORTO(0.2)
    if i < 3 then REVISA(pregunta() == nil, "preguntó antes del tercer cierre") end
  end
  local q = pregunta()
  REVISA(q ~= nil, "tras tres cierres con la X no preguntó «¿Callo estos?»")
  if q and q.Boton then q.Boton:Click() end
  TIEMPO_CORTO(0.2)
  REVISA(N.Ajuste("nucleo.avisos.bolsas") == false, "«Sí, cállalos» no calló los avisos de Bolsas")
  N.PonerAjuste("nucleo.avisos.bolsas", nil)
  for i = 1, 3 do
    local a = K.Aviso({ titulo = "Otra " .. i, texto = "prueba", firma = "bolsas", pedido = true, lya = false })
    if type(a) == "table" then a.BotonCerrar:Click() end
  end
  TIEMPO_CORTO(0.2)
  REVISA(pregunta() == nil, "volvió a preguntar por el mismo módulo")
end)

PASO("U30: la ventana de avisos con pestañas por de dónde vino", function()
  REVISA(N.VerAvisos ~= nil, "no hay ventana de avisos")
  if N.AvisoReciente then
    N.AvisoReciente({ titulo = "Al entrar 150", texto = "prueba" }, "entrada")
    N.AvisoReciente({ titulo = "Otro 150", texto = "prueba" }, "aviso")
  end
  N.VerAvisos("deentrada")
  TIEMPO_CORTO(0.3)
  REVISA(N.FiltroAvisos() == "deentrada", "la pestaña «Al entrar» no está (quedó en «" .. tostring(N.FiltroAvisos()) .. "»)")
  N.VerAvisos("todos")
  local v = rawget(_G, "AlfaPerdidos")
  if v and v.Cerrar then v:Cerrar() end
end)

PASO("U10: «Enséñame» señala un control de verdad de la página", function()
  REVISA(type(O.ControlPrincipal) == "function", "la ventana no da su control principal (O.ControlPrincipal)")
  if type(O.ControlPrincipal) ~= "function" then return end
  O.Abrir("comodidades")
  TIEMPO_CORTO(0.5)
  local f, nombre = O.ControlPrincipal()
  REVISA(f ~= nil and f:IsVisible(), "no encontró un control a la vista en Comodidades")
  REVISA(type(nombre) == "string" and nombre ~= "", "el control señalado no tiene nombre")
  -- «Enséñame» (Alfa_Bienvenida/PrimeraVez.lua) señala ese mismo control en su paso 2.
  local Bv = NS_OF("Alfa_Bienvenida")
  local Pv = Bv and Bv.PrimeraVez
  REVISA(Pv and type(Pv.ControlPrincipal) == "function" and Pv.ControlPrincipal() == f,
    "«Enséñame» no señala el control de verdad de la página")
  cerrarTodo()
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
