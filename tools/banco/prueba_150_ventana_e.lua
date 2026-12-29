-- Prueba de la 1.5.0 (paquete 2, ventana, herramientas): el inglés a pedido (O19)
-- y la tecla de una acción con la captura propia de Alfa (K.Atajo, sin el motor).
--
-- O19: en español, ningún módulo debe leer su inglés (~1,4 MB): va en el paquete
-- a pedido Alfa_Ingles y solo se carga cuando Alfa no está en español. En inglés
-- y en alemán (que cae al inglés) los textos siguen saliendo igual.
PRUEBA_AREA("1.5.0 ventana e")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local DIST = (os.getenv and os.getenv("ALFA_DIST")) or "dist"

local function cargar(ruta, ...)
  local f = loadfile(DIST .. "/" .. ruta)
  if not f then return nil end
  local ok, e = pcall(f, ...)
  if not ok then return nil, e end
  return true
end

-- Corre el cargador del núcleo como al entrar en el idioma `loc`.
local function entrarEn(loc)
  local antes = rawget(_G, "AlfaIdioma")
  AlfaIdioma = function() return loc end
  AlfaNucleoIngles = nil
  LOADED["Alfa_Ingles"] = nil
  local ok = cargar("Alfa_Nucleo/Ingles.lua")
  AlfaIdioma = antes
  return ok
end

PASO("en español no se lee el inglés de ningún módulo", function()
  REVISA(not LOADED["Alfa_Ingles"], "al entrar en español se cargó Alfa_Ingles")
  REVISA(rawget(_G, "AlfaNucleoIngles") == nil, "al entrar en español hay tablas en inglés en memoria")
  -- Cada Textos.lua del juego ya no trae su tabla: se ve en lo que pesa.
  local total = 0
  for _, m in ipairs({ "Alfa_Bolsas", "Alfa_Rutas", "Alfa_Nucleo", "Alfa_Inicio", "Alfa_Manada" }) do
    local f = io.open(DIST .. "/" .. m .. "/Textos.lua", "rb")
    REVISA(f ~= nil, "no está " .. m .. "/Textos.lua")
    if f then total = total + #f:read("*a") f:close() end
  end
  REVISA(total < 24000, "los Textos.lua de 5 módulos todavía pesan " .. total .. " bytes en español") -- (2.0.0: eran 20 000; sin su tabla, son renglones vacíos y comentarios, y crecen con cada versión)
  REVISA(entrarEn("esMX") and not LOADED["Alfa_Ingles"], "el cargador pidió el inglés en esMX")
  REVISA(entrarEn("esES") and not LOADED["Alfa_Ingles"], "el cargador pidió el inglés en esES")
  -- Los textos en español siguen saliendo igual.
  local L = NS_OF("Alfa_Bolsas").L or N.Textos({})
  REVISA(L["Separar"] == "Separar", "en español «Separar» salió como " .. tostring(L["Separar"]))
end)

for _, loc in ipairs({ "enUS", "deDE" }) do
  PASO("en " .. loc .. " el inglés llega antes que los módulos", function()
    REVISA(entrarEn(loc), "no hay cargador del inglés (Alfa_Nucleo/Ingles.lua)")
    REVISA(LOADED["Alfa_Ingles"], "en " .. loc .. " no se cargó Alfa_Ingles")
    local I = rawget(_G, "AlfaNucleoIngles")
    REVISA(type(I) == "table" and type(I.Alfa_Bolsas) == "table", "el paquete no trae el inglés de Bolsas")
    -- Un módulo al cargar (como en el juego, con el paquete ya en memoria).
    local M2 = {}
    REVISA(cargar("Alfa_Bolsas/Textos.lua", "Alfa_Bolsas", M2), "Bolsas/Textos.lua no carga")
    REVISA(type(M2.EN) == "table" and M2.EN["Separar"] == "Sort out", "«Separar» no está en inglés: " .. tostring(M2.EN and M2.EN["Separar"]))
    REVISA(M2.EN["¡Casilla comprada!"] == "Slot bought!", "falta un texto de la tabla grande de Bolsas")
    local M3 = {}
    REVISA(cargar("Alfa_Nucleo/Textos.lua", "Alfa_Nucleo", M3) and type(M3.EN) == "table" and next(M3.EN) ~= nil,
      "el núcleo no tiene su inglés")
    -- Todos los módulos: lo del paquete es lo mismo que traía su Textos.lua.
    local f = io.open("src/Alfa_Rutas/Textos.lua", "rb")
    local src = f and f:read("*a") or ""
    if f then f:close() end
    local Mr = {}
    local fr = loadstring(src)
    if fr then pcall(fr, "Alfa_Rutas", Mr) end
    local Mp = {}
    cargar("Alfa_Rutas/Textos.lua", "Alfa_Rutas", Mp)
    local faltan, n = 0, 0
    for k, v in pairs(Mr.EN or {}) do
      n = n + 1
      if (Mp.EN or {})[k] ~= v then faltan = faltan + 1 end
    end
    REVISA(n > 100 and faltan == 0, "Rutas: " .. faltan .. " de " .. n .. " textos en inglés no llegaron igual")
    AlfaNucleoIngles = nil
    LOADED["Alfa_Ingles"] = nil
  end)
end

---------------------------------------------------------------------------
-- La tecla de una acción (K.Atajo) sin el servicio de teclas del motor.
---------------------------------------------------------------------------
-- Las teclas del juego, simuladas: tecla -> acción, guardadas o no.
local teclas, guardadas = {}, 0
local antes, NOMBRES = {}, { "SetBinding", "GetBindingKey", "GetBindingAction", "SaveBindings", "GetCurrentBindingSet",
  "GetBindingText", "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown" }
for _, n in ipairs(NOMBRES) do antes[n] = rawget(_G, n) end
SetBinding = function(k, a)
  if k == "F13" then return false end -- una tecla que el juego no acepta
  teclas[k] = a
  return true
end
GetBindingKey = function(a)
  local out = {}
  for k, x in pairs(teclas) do if x == a then out[#out + 1] = k end end
  table.sort(out)
  return unpack(out)
end
GetBindingAction = function(k) return teclas[k] or "" end
SaveBindings = function() guardadas = guardadas + 1 end
GetCurrentBindingSet = function() return 2 end
GetBindingText = function(k) return k end
local mayus = false
IsShiftKeyDown = function() return mayus end
IsControlKeyDown = function() return false end
IsAltKeyDown = function() return false end
BINDING_NAME_JUMP = "Saltar"
local motorTeclas = Alfa.Gamepad
Alfa.Gamepad = nil -- sin el motor: la captura y el guardado son de Alfa

local function espera() return rawget(_G, "AlfaTeclaEspera") end
local function pulsar(tecla)
  local e = espera()
  REVISA(e and e:IsShown(), "no está esperando una tecla")
  if e and e:IsShown() then FIRE(e, "OnKeyDown", tecla) end
end
local function clic(b, boton) FIRE(b, "OnClick", boton or "LeftButton", false) end

local padre = CreateFrame("Frame", nil, UIParent)
padre:SetSize(300, 60)
padre:SetPoint("CENTER")
local b = K.Atajo(padre, { accion = "ALFA_ZEN", titulo = "Modo Zen", ancho = 150 })

PASO("la tecla de una acción: elegir, con Mayús, Esc cancela", function()
  REVISA(b.Texto:GetText() == K.L["Sin tecla"], "sin tecla dice «" .. tostring(b.Texto:GetText()) .. "»")
  clic(b)
  REVISA(b.Texto:GetText() == K.L["Pulsa una tecla…"], "al clicar no pide la tecla: " .. tostring(b.Texto:GetText()))
  pulsar("ESCAPE")
  REVISA(not (espera() and espera():IsShown()), "Esc no canceló la espera")
  REVISA(teclas.ESCAPE == nil and b.Texto:GetText() == K.L["Sin tecla"], "Esc se guardó como tecla")
  clic(b)
  pulsar("LSHIFT") -- un modificador solo no es una tecla
  REVISA(espera() and espera():IsShown(), "Mayús sola terminó la espera")
  mayus = true
  pulsar("Z")
  mayus = false
  REVISA(teclas["SHIFT-Z"] == "ALFA_ZEN", "Mayús+Z no quedó para la acción")
  REVISA(guardadas > 0, "no se guardaron las teclas (SaveBindings)")
  REVISA(tostring(b.Texto:GetText()):find("Z", 1, true) ~= nil, "el botón no dice la tecla: " .. tostring(b.Texto:GetText()))
  REVISA(espera() and espera():IsMouseEnabled() == false, "la espera de tecla toma el ratón")
end)

PASO("una tecla de otra acción pide un segundo clic y la toma", function()
  teclas.J = "JUMP"
  clic(b)
  pulsar("J")
  REVISA(b.alfaArmada == "J", "no avisó que «J» ya tiene dueño")
  REVISA(b.Texto:GetText() == string.format(K.L["Ya la usa «%s»: clic otra vez"], "Saltar"),
    "el aviso del botón: " .. tostring(b.Texto:GetText()))
  REVISA(teclas.J == "JUMP", "la tomó sin el segundo clic")
  local titulo = K.Teclas and K.Teclas.Conflicto("J", b.alfaQuien)
  REVISA(type(titulo) == "string" and titulo:find("Saltar", 1, true), "el globo no dice quién la usa")
  clic(b)
  REVISA(teclas.J == "ALFA_ZEN" and teclas["SHIFT-Z"] == nil, "el segundo clic no la cambió (y quitó la de antes)")
  -- La que el juego no acepta.
  clic(b)
  pulsar("F13")
  REVISA(b.Texto:GetText() == K.L["El juego no aceptó esa tecla."], "no dijo que el juego no la aceptó")
  REVISA(teclas.J == "ALFA_ZEN", "al fallar se perdió la tecla de antes")
end)

PASO("clic derecho la quita; nada en combate", function()
  b.alfaDice = nil
  clic(b, "RightButton")
  REVISA(teclas.J == nil and b.Texto:GetText() == K.L["Sin tecla"], "clic derecho no quitó la tecla")
  local ic = InCombatLockdown
  InCombatLockdown = function() return true end
  clic(b)
  REVISA(not (espera() and espera():IsShown()), "en combate se puso a esperar una tecla")
  InCombatLockdown = ic
  -- Entrar en combate mientras espera la cancela.
  clic(b)
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(not (espera() and espera():IsShown()), "al entrar en combate siguió esperando")
  REVISA(not b.alfaEsperando, "el botón se quedó en «Pulsa una tecla…»")
end)

Alfa.Gamepad = motorTeclas
for _, n in ipairs(NOMBRES) do rawset(_G, n, antes[n]) end
padre:Hide()

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
