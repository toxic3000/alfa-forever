-- Prueba de la 1.9.1 (huecos): poner, seguir y compartir un marcador desde el mapa de Alfa.
--   Clic derecho en el mapa -> la ficha -> «Guardar»; Ctrl+clic pone la flecha; el pin (clic y Mayús+clic); el menú de
--   cualquier pin; y «Compartir con el grupo» con todo lo que puede salir mal.
PRUEBA_AREA("1.9.1 marcadores desde el mapa")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K, V = N.Kit, N.Viaje
local Mu = NS_OF("Alfa_Mundo")
local Mk, Geo = Mu.Marcadores, Mu.Geo

local dichos = {}
local imprimir = N.Imprimir
N.Imprimir = function(...) dichos[#dichos + 1] = table.concat({ ... }, " ") return imprimir(...) end
local decir = Mu.Decir
Mu.Decir = function(t, ...) dichos[#dichos + 1] = t return decir(t, ...) end
local function dicho(t) for _, x in ipairs(dichos) do if x:find(t, 1, true) then return true end end return false end
local function olvida() dichos = {} end

local vista
local function buscaVista(f)
  if f.GetScript and f:GetScript("OnMouseWheel") and f:GetScript("OnMouseDown") and f:GetScript("OnMouseUp") then vista = vista or f end
  for _, h in ipairs({ f:GetChildren() }) do buscaVista(h) end
end
-- El cursor en un punto de la vista (0..1), y un clic ahí.
local function clic(fx, fy, boton, teclas)
  local s = vista:GetEffectiveScale()
  local cambios = { GetCursorPosition = function() return (vista:GetLeft() + vista:GetWidth() * fx) * s, (vista:GetTop() - vista:GetHeight() * fy) * s end }
  for k in pairs(teclas or {}) do cambios[k] = function() return true end end
  CON(_G, cambios, function()
    vista:GetScript("OnMouseDown")(vista, boton)
    vista:GetScript("OnMouseUp")(vista, boton)
  end)
end
local function ficha() return rawget(_G, "AlfaMundoMarcador") end
local nuevo

PASO("el clic derecho en el mapa abre la ficha y «Guardar» lo deja puesto ahí", function()
  Mu.Ventana.Abrir(1411)
  TIEMPO(2)
  buscaVista(AlfaMundoMapa)
  REVISA(vista and vista:GetWidth() > 0, "no encontré la vista del mapa")
  clic(0.5, 0.5, "RightButton")
  local F = ficha()
  REVISA(F and F:IsShown(), "el clic derecho no abrió la ficha")
  F.Nombre.Campo:SetText("Mi cueva")
  F.Nota.Campo:SetText("Trae antorcha")
  for _, b in ipairs(F.colores) do if b.alfaClave == "texto" then b:Click() end end
  local antes = Mk.Cuantos()
  F.Guardar:Click()
  nuevo = Mk.Lista()[1]
  REVISA(not F:IsShown() and Mk.Cuantos() == antes + 1, "«Guardar» no lo puso o no cerró la ficha")
  REVISA(nuevo.nombre == "Mi cueva" and nuevo.nota == "Trae antorcha" and nuevo.color == "texto", "no guardó lo escrito")
  REVISA(dicho("Marcador puesto: Mi cueva"), "no dijo que lo puso")
  local u, v = Geo.DePin({ map = nuevo.mapa, x = nuevo.x, y = nuevo.y })
  local cu, cv = Mu.Ventana.Vista()
  REVISA(math.abs(u - cu) < 0.001 and math.abs(v - cv) < 0.001, "un clic en el centro no lo puso en el centro de la vista")
end)
PASO("Ctrl+clic pone la flecha ahí, y Mayús+clic en un pin tuyo la pone y la quita", function()
  clic(0.5, 0.5, "LeftButton", { IsControlKeyDown = true })
  local t = V.DestinoActual()
  local lugar = ("(%.1f, %.1f)"):format(nuevo.x, nuevo.y)
  REVISA(V.DestinoPropio() and t and t.label:find(lugar, 1, true), "Ctrl+clic no puso la flecha en el lugar del clic: " .. tostring(t and t.label))
  Mu.Ventana.Abrir()
  CON(_G, { IsShiftKeyDown = function() return true end }, function()
    Mk.AlClicPin(nuevo.id, "LeftButton", UIParent)
    REVISA(Mk.Siguiendo(nuevo.id), "Mayús+clic en el pin no lo sigue")
    Mk.AlClicPin(nuevo.id, "LeftButton", UIParent)
    REVISA(not Mk.Siguiendo(nuevo.id) and not V.DestinoPropio(), "otra vez Mayús+clic no lo suelta")
  end)
end)
PASO("el menú de cualquier pin: guardarlo o seguirlo, con el nombre que enseña", function()
  local opciones, elegir
  local pin = { map = nuevo.mapa, x = nuevo.x, y = nuevo.y, tooltip = "|cffffffffPosada de prueba|r\nabierta" }
  CON(K, { Menu = function(_, o, _, fn) opciones, elegir = o, fn end }, function() Mk.MenuPin(UIParent, pin) end)
  REVISA(opciones and #opciones == 2, "no abrió el menú")
  elegir("guardar")
  local F = ficha()
  REVISA(F:IsShown() and F.Nombre:Texto() == "Posada de prueba", "la ficha no trae el nombre del pin: " .. tostring(F.Nombre:Texto()))
  F.Cerrar:Click()
  elegir("seguir")
  local t = V.DestinoActual()
  REVISA(V.DestinoPropio() and t and t.label == "Posada de prueba", "«Seguir» no puso la flecha en el pin")
  Mk.Dejar()
end)

-- El grupo y el servidor, a mano.
local grupo, banda, instancia, respuestas, mandados = false, false, false, {}, {}
IsInGroup = function() return grupo end
IsInRaid = function() return banda end
N.Cliente.EnInstancia = function() return instancia end
C_ChatInfo.SendAddonMessage = function(pre, texto, canal)
  if texto:sub(1, 2) ~= "1|" or not texto:find("|" .. nuevo.mapa .. "|", 1, true) then return 0 end
  local r = table.remove(respuestas, 1) or 0
  mandados[#mandados + 1] = { texto = texto, canal = canal, r = r }
  return r
end
local function comparte() -- (el botón de su ficha)
  olvida() mandados = {}
  Mk.AlClicPin(nuevo.id, "LeftButton", UIParent)
  local F = ficha()
  REVISA(F:IsShown() and F.Nombre:Texto() == nuevo.nombre, "el clic en el pin no abre su ficha")
  F.Compartir:Click()
  REVISA(not F:IsShown(), "compartir no cierra la ficha")
end
PASO("compartir: sin grupo lo dice; en grupo y en banda llega el lugar exacto", function()
  comparte()
  REVISA(#mandados == 0 and dicho("Únete a un grupo"), "sin grupo no dijo por qué no")
  grupo = true
  comparte()
  local m = mandados[1]
  REVISA(#mandados == 1 and m.canal == "PARTY" and dicho("Compartiste Mi cueva con tu grupo."), "en grupo no lo mandó")
  local esperado = table.concat({ "1", nuevo.mapa, math.floor(nuevo.x * 100 + 0.5), math.floor(nuevo.y * 100 + 0.5), nuevo.icono, "texto", "Mi cueva" }, "|")
  REVISA(m.texto == esperado, "mandó otra cosa: " .. m.texto)
  banda = true
  comparte()
  REVISA(mandados[1].canal == "RAID", "en banda no usa la banda")
  banda = false
end)
PASO("compartir: si el servidor frena, prueba otra vez; si vuelve a frenar, lo dice", function()
  respuestas = { 3, 0 }
  comparte()
  REVISA(not dicho("Compartiste"), "dijo que lo compartió y el servidor no lo dejó")
  TIEMPO(3)
  REVISA(#mandados == 2 and dicho("Compartiste Mi cueva"), "no lo intentó otra vez")
  respuestas = { 3, 3 }
  comparte()
  TIEMPO(3)
  REVISA(#mandados == 2 and not dicho("Compartiste") and dicho("El juego no dejó compartir"), "falló dos veces y no lo dijo")
end)
PASO("compartir: una cuenta de prueba no puede, y dentro de una instancia sale solo al salir", function()
  CON(_G, { IsTrialAccount = function() return true end }, function() comparte() end)
  REVISA(#mandados == 0 and dicho("Las cuentas de prueba no pueden compartir"), "con cuenta de prueba no dijo por qué no")
  instancia = true
  comparte()
  REVISA(#mandados == 0 and dicho("se compartirá con tu grupo al salir"), "en una instancia no avisó")
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  REVISA(#mandados == 0, "lo mandó aún dentro")
  instancia = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  REVISA(#mandados == 1 and dicho("Compartiste Mi cueva"), "al salir no lo mandó")
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  REVISA(#mandados == 1, "lo mandó dos veces")
end)
PASO("el ratón sigue siendo del jugador", function() Mk.Borrar(nuevo.id, true) Mu.Ventana.Cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
