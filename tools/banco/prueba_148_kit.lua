-- Prueba de la 1.4.8: la interfaz de Alfa en el Kit y la capa propia (AlfaCapa).
--
-- Los módulos dejan de pedirle al motor sus colores, letras, animaciones, la
-- ventanita de copiar y su capa: todo eso vive en el Kit y en la base de Alfa.
-- Para el jugador: «Ocultar Alfa» esconde lo mismo de antes y la flecha se
-- queda si así lo pidió; lo guardado (AlfaCharDB.hidden, .hideKeepsArrow) es
-- el de siempre; Esc no cierra ventanas que no se ven; con la interfaz de mando,
-- Alfa no toca la lista de Esc ni abre el mapa; un marco bajo una ventana del
-- juego se crea sin padre (la regla del mando). Ayudantes: tools/banco/comun.lua.
PRUEBA_AREA("1.4.8 kit")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local B = rawget(_G, "AlfaBase")

local function con(cambios, fn)
  local antes = {}
  for i, c in ipairs(cambios) do antes[i] = { c[1], c[2], rawget(c[1], c[2]) } rawset(c[1], c[2], c[3]) end
  local ok, e = pcall(fn)
  for i = #antes, 1, -1 do rawset(antes[i][1], antes[i][2], antes[i][3]) end
  if not ok then error(e, 0) end
end

PASO("la API nueva existe", function()
  for _, n in ipairs({ "Color", "ColorClase", "Acento", "Legible", "Letra", "PonerCara", "Contorno", "Medio", "Pixel",
      "AlCambiarEstilo", "MarcoBajo", "CerrarConEsc", "Copiar", "Animar", "PararAnimacion", "Animando" }) do
    REVISA(type(K[n]) == "function", "falta K." .. n)
  end
  for _, n in ipairs({ "ArrastreBloqueado", "MandoActivo", "MarcoBajo", "CerrarConEsc", "Oculto", "Ocultar",
      "OcultoConFlecha", "OcultarConFlecha", "FlechaOculta" }) do
    REVISA(type(N[n]) == "function", "falta N." .. n)
  end
  REVISA(type(K.RAPIDO) == "number" and type(K.ANIM) == "table", "faltan las duraciones de la casa (K.RAPIDO, K.ANIM)")
  REVISA(type(N.Ventana) == "table" and type(N.Ventana.Abrir) == "function" and type(N.Ventana.Seleccionar) == "function",
    "falta N.Ventana")
end)

---------------------------------------------------------------------------
-- La capa
---------------------------------------------------------------------------
PASO("AlfaCapa es la capa de Alfa (la del Kit y la del motor)", function()
  local capa = rawget(_G, "AlfaCapa")
  REVISA(capa ~= nil and N.Capa == capa, "no hay AlfaCapa (o N.Capa no es ella)")
  if not capa then return end
  REVISA(K.Raiz() == capa, "K.Raiz() no es AlfaCapa")
  REVISA(A.UIParent == capa, "el motor no cuelga sus ventanas de AlfaCapa (ns.UIParent)")
  REVISA(A.SetHidden == N.Ocultar and A.SetHideKeepsArrow == N.OcultarConFlecha and A.ArrowHidden == N.FlechaOculta,
    "el motor no usa lo oculto de la base")
  REVISA(A.CloseOnEscape == N.CerrarConEsc and A.GamepadUI == N.MandoActivo and A.CreateFrameUnder == N.MarcoBajo
    and A.DragLocked == N.ArrastreBloqueado, "el motor no usa la capa, el mando o el arrastre de la base")
  local v = K.Ventana({ nombre = "AlfaPrueba148Ventana", ancho = 300, alto = 200 })
  REVISA(v:GetParent() == capa, "una ventana del Kit no cuelga de AlfaCapa")
  v:Hide()
end)

PASO("Ocultar Alfa: esconde la capa, guarda lo de siempre y la flecha se queda si se pide", function()
  local capa = rawget(_G, "AlfaCapa")
  if not capa then REVISA(false, "no hay AlfaCapa") return end
  local avisos = {}
  local h1 = N.Escuchar("ALFA_HIDDEN", function(on) avisos[#avisos + 1] = "oculto:" .. tostring(on) end)
  local h2 = N.Escuchar("GUIDE_SHOWN", function(on) avisos[#avisos + 1] = "guia:" .. tostring(on) end)
  N.OcultarConFlecha(true)
  N.Ocultar(true)
  REVISA(N.Oculto() == true and not capa:IsShown(), "Ocultar Alfa no escondió la capa")
  REVISA(AlfaCharDB.hidden == true and AlfaCharDB.hideKeepsArrow == true, "no se guardó en AlfaCharDB.hidden / .hideKeepsArrow")
  REVISA(N.FlechaOculta() == false, "con «la flecha se queda», ocultar se llevó la flecha")
  REVISA(avisos[1] == "oculto:true", "no avisó ALFA_HIDDEN(true)")
  local guia = false
  for _, a in ipairs(avisos) do if a == "guia:false" then guia = true end end
  REVISA(guia, "no avisó GUIDE_SHOWN(false) (lo que va con la guía se queda a la vista)")
  -- La flecha del motor la sigue (Nav/Arrow.lua lee la base). Un punto a
  -- unas yardas, como prueba_145_opt (el mundo del banco no tiene posiciones).
  local Nav, Cp = A.Nav, A.Compat
  local flecha = rawget(_G, "AlfaNavArrow")
  if Nav and Nav.SetTarget and flecha then
    local mapa, pos = Cp.MapToWorld, Cp.GetPlayerWorldPosition
    Cp.MapToWorld = function(_, x, y) return 1, x * 40, y * 40 end
    Cp.GetPlayerWorldPosition = function() return 1, 50 * 40 - 900, 40 * 40 - 300 end
    local ok, e = pcall(function()
      Nav.SetTarget(1411, 50, 40, "Prueba 1.4.8")
      local alCuadro = rawget(flecha, "_scripts").OnUpdate
      for _ = 1, 5 do alCuadro(flecha, 1 / 30) end
      REVISA(flecha:IsShown(), "con «la flecha se queda», la flecha se escondió")
      N.OcultarConFlecha(false)
      for _ = 1, 5 do alCuadro(flecha, 1 / 30) end
      REVISA(N.FlechaOculta() == true, "sin «la flecha se queda», N.FlechaOculta() no dijo que sí")
      REVISA(not flecha:IsShown(), "sin «la flecha se queda», la flecha siguió a la vista")
    end)
    Cp.MapToWorld, Cp.GetPlayerWorldPosition = mapa, pos
    if Nav.ClearTarget then Nav.ClearTarget() end
    if not ok then error(e, 0) end
  end
  N.Ocultar(false)
  REVISA(N.Oculto() == false and capa:IsShown(), "mostrar Alfa no trajo la capa")
  REVISA(AlfaCharDB.hidden == nil and AlfaCharDB.hideKeepsArrow == nil, "al mostrar, lo guardado no volvió a su valor de fábrica")
  N.Soltar(h1) N.Soltar(h2)
end)

PASO("Esc: no cierra lo que no se ve; con la interfaz de mando, no se toca la lista", function()
  local f = CreateFrame("Frame", "AlfaPrueba148Esc", N.Capa)
  local fuera = CreateFrame("Frame", "AlfaPrueba148EscFuera", UIParent)
  local function enLista(n) for _, x in ipairs(UISpecialFrames) do if x == n then return true end end return false end
  K.CerrarConEsc("AlfaPrueba148Esc")
  K.CerrarConEsc("AlfaPrueba148EscFuera")
  K.CerrarConEsc("AlfaPrueba148Esc")
  local veces = 0
  for _, x in ipairs(UISpecialFrames) do if x == "AlfaPrueba148Esc" then veces = veces + 1 end end
  REVISA(veces == 1, "la misma ventana quedó " .. veces .. " veces en la lista de Esc")
  N.Ocultar(true)
  REVISA(not enLista("AlfaPrueba148Esc"), "con Alfa oculto, Esc todavía cerraría una ventana que no se ve")
  REVISA(enLista("AlfaPrueba148EscFuera"), "una ventana fuera de la capa salió de la lista de Esc")
  N.Ocultar(false)
  REVISA(enLista("AlfaPrueba148Esc"), "al mostrar Alfa, la ventana no volvió a la lista de Esc")
  con({ { B, "ConMando", function() return true end } }, function()
    REVISA(N.MandoActivo() == true, "N.MandoActivo no sigue a la interfaz de mando")
    K.CerrarConEsc("AlfaPrueba148EscMando")
    REVISA(not enLista("AlfaPrueba148EscMando"), "con la interfaz de mando, Alfa puso una ventana en la lista de Esc")
    REVISA(N.Cliente.PuedeAbrirMapa() == false, "con la interfaz de mando, Alfa ofrece abrir el mapa")
  end)
  f:Hide() fuera:Hide()
end)

PASO("K.MarcoBajo: se crea sin padre y luego se cuelga (la regla del mando)", function()
  local padre = CreateFrame("Frame", nil, UIParent)
  local padres = {}
  local crear = CreateFrame
  con({ { _G, "CreateFrame", function(tipo, nombre, p, ...) padres[#padres + 1] = p return crear(tipo, nombre, p, ...) end } }, function()
    local f = K.MarcoBajo("Frame", nil, padre)
    REVISA(padres[1] == nil, "K.MarcoBajo creó el marco ya colgado de una ventana del juego")
    REVISA(f:GetParent() == padre, "K.MarcoBajo no lo colgó después")
    REVISA(K.MarcoBajo == N.MarcoBajo, "K.MarcoBajo no es N.MarcoBajo")
  end)
end)

PASO("arrastre bloqueado: con «Fijar la interfaz» solo con Mayús", function()
  local antes = N.Ajuste("ui.lockHud")
  N.PonerAjuste("ui.lockHud", true)
  REVISA(N.ArrastreBloqueado() == true, "con la interfaz fija, se puede arrastrar sin Mayús")
  con({ { _G, "IsShiftKeyDown", function() return true end } }, function()
    REVISA(N.ArrastreBloqueado() == false, "con Mayús no se puede arrastrar")
  end)
  N.PonerAjuste("ui.lockHud", false)
  REVISA(N.ArrastreBloqueado() == false, "sin la interfaz fija, el arrastre sigue bloqueado")
  N.PonerAjuste("ui.lockHud", antes)
end)

---------------------------------------------------------------------------
-- Colores, letra y texturas
---------------------------------------------------------------------------
PASO("colores, letra y texturas del aspecto", function()
  local T = A.Theme
  local r, g, b = K.ColorClase("DRUID")
  REVISA(type(r) == "number" and type(g) == "number" and type(b) == "number", "K.ColorClase(\"DRUID\") no dio un color")
  local r1, g1, b1 = T.ClassColor("DRUID")
  REVISA(r == r1 and g == g1 and b == b1, "K.ColorClase no es el color del aspecto")
  REVISA(type((K.ColorClase())) == "number", "K.ColorClase() sin clase no dio la tuya")
  local ar, ag, ab = K.Acento()
  local tr, tg, tb = T.Accent()
  REVISA(ar == tr and ag == tg and ab == tb, "K.Acento no es el acento en uso")
  local lr, lg, lb = K.Legible(0.05, 0.05, 0.05)
  local er, eg, eb = T.Legible(0.05, 0.05, 0.05)
  REVISA(type(lr) == "number" and lr == er and lg == eg and lb == eb, "K.Legible(r, g, b) no es Theme.Legible")
  REVISA(lr > 0.05, "K.Legible no aclaró un color casi negro")
  local x = K.Legible({ 0.2, 0.2, 0.2 }, { { 0, 0, 0, 1 } }, 4.5)
  REVISA(type(x) == "table" and x[1] > 0.2, "K.Legible(color, fondos, mínimo) dejó de andar")
  local archivo, tam = K.Letra("body")
  local a2, t2 = T.FontSpec("body")
  REVISA(archivo == a2 and tam == t2, "K.Letra(rol) no es la letra del aspecto")
  local fs = UIParent:CreateFontString(nil, "OVERLAY")
  REVISA(K.Letra(fs, "title") == fs, "K.Letra(texto, rol) no devolvió el texto")
  REVISA(type(K.Medio("ic-lobo")) == "string" and K.Medio("ic-lobo") == T.Media("ic-lobo"), "K.Medio no da la ruta del aspecto")
  REVISA(type(K.Pixel(UIParent)) == "number", "K.Pixel no dio un número")
  local veces = 0
  K.AlCambiarEstilo(function() veces = veces + 1 end)
  -- 1.5.0 (puente): el aspecto lo cambia el Kit (K.Refrescar), ya no el tema del motor.
  K.Refrescar()
  REVISA(veces >= 1, "K.AlCambiarEstilo no avisó al cambiar el aspecto")
end)

---------------------------------------------------------------------------
-- Animar y copiar
---------------------------------------------------------------------------
PASO("K.Animar: llega al final, avisa una vez y respeta «Menos movimiento»", function()
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(100, 50)
  local fin = 0
  REVISA(K.Animar(f, "alpha", 0, 1, 0.2, "out", function() fin = fin + 1 end), "K.Animar no empezó")
  REVISA(K.Animando(f, "alpha"), "K.Animando no la ve")
  TIEMPO_CORTO(0.1)
  local a = f:GetAlpha()
  REVISA(a > 0 and a < 1, "a la mitad no iba a la mitad (" .. tostring(a) .. ")")
  TIEMPO_CORTO(0.3)
  REVISA(f:GetAlpha() == 1 and fin == 1 and not K.Animando(f), "no llegó a 1 o no avisó una vez al terminar")
  K.Animar(f, "width", 100, 200, 1)
  K.PararAnimacion(f, "width")
  REVISA(not K.Animando(f, "width"), "K.PararAnimacion no la paró")
  local antes = N.Ajuste("ui.reduceMotion")
  N.PonerAjuste("ui.reduceMotion", true)
  K.Animar(f, "width", 100, 240, 1)
  REVISA(f:GetWidth() == 240 and not K.Animando(f, "width"), "con «Menos movimiento», el ancho no saltó al final")
  N.PonerAjuste("ui.reduceMotion", antes)
  REVISA(K.Animar(f, "nada", 0, 1, 1) == false, "K.Animar aceptó una propiedad que no existe")
end)

PASO("K.Copiar: la ventanita con el texto seleccionado; Esc la cierra", function()
  local v = K.Copiar("Mi enlace", "https://discord.gg/hUNjA6BJwh", { pista = "Cópialo" })
  REVISA(v and v:IsShown(), "K.Copiar no abrió la ventanita")
  if not v then return end
  REVISA(v.Caja:GetText() == "https://discord.gg/hUNjA6BJwh", "la caja no trae el texto")
  REVISA(v:GetParent() == N.Capa, "la ventanita no cuelga de la capa de Alfa")
  local v2 = K.Copiar("Varias", "uno\ndos\ntres")
  REVISA(v2 == v and v.Caja:GetText() == "uno\ndos\ntres", "la segunda vez no reusó la ventanita con el texto nuevo")
  local esc = rawget(v.Caja, "_scripts") and v.Caja._scripts.OnEscapePressed
  if esc then esc(v.Caja) end
  REVISA(not v:IsShown(), "Esc en la caja no cerró la ventanita")
  local ok = pcall(K.Copiar, "Secreto", SECRETO("x"))
  REVISA(ok, "un texto secreto hizo tronar K.Copiar")
  if v:IsShown() then v:Hide() end
end)

PASO("N.Ventana: la ventana de Alfa con nombres de Alfa", function()
  local V = N.Ventana
  REVISA(A.UI.Options == V, "el motor no ve la misma ventana (ns.UI.Options)")
  V.Abrir()
  REVISA(V.Abierta() and V.Marco() ~= nil and V.Marco():IsShown(), "N.Ventana.Abrir no abrió la ventana")
  REVISA(type(V.PaginasDe("hoy")) == "table", "N.Ventana.PaginasDe no dio una lista")
  REVISA(type(V.MenuItems(UIParent)) == "table", "N.Ventana.MenuItems no dio el menú")
  V.Cerrar()
  REVISA(not V.Abierta(), "N.Ventana.Cerrar no la cerró")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
