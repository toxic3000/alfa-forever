-- Serie 1.5.0, escenario 6: las carpetas del motor que quedaron en AddOns.
--
-- Quien copió la 1.5.0 encima de una 1.4.x a mano todavía tiene Alfa_Codex, Alfa_Guides,
-- Alfa_Guides_Horde, Alfa_Nav, Alfa_esMX... encendidas (y Alfa_Guides hasta carga al entrar).
-- tools/serie150.py corre esta escena dos veces con las mismas variables guardadas:
--   fase 1: al entrar, Alfa las apaga todas (src/Alfa_Nucleo/Viejas.lua) y lo dice UNA vez;
--           una carpeta con nombre parecido de otro autor no se toca; Alfa sigue funcionando;
--   fase 2: tras reiniciar siguen en la carpeta pero apagadas: no lo vuelve a decir; aparece
--           otra vieja (Alfa_deDE) encendida: la apaga y avisa solo de esa.
-- (La limpieza del instalador, tools/instalar.py, la revisa tools/serie150.py en Python.)
-- Falla con HEAD (tools/falla_antes.py): no había Viejas.lua.
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local S = SERIE
local FASE = os.getenv("BANCO_FASE") or "1"
S.Escenario(6, "carpetas viejas, fase " .. FASE)

local VIEJAS = { "Alfa_Codex", "Alfa_Codex_Objetos", "Alfa_Guides", "Alfa_Guides_Horde", "Alfa_Guides_Orc", "Alfa_Nav",
  "Alfa_Nav_Kalimdor", "Alfa_QuestDB", "Alfa_ItemDB", "Alfa_esMX" }
local NUEVA_EN_2 = "Alfa_deDE"
local AJENA = "Alfa_Codex_Extra" -- (un addon de otro autor con nombre parecido)
local apagadas, llamadas = {}, {}
-- Lo que el juego recuerda de la sesión anterior (AddOns.txt): en la fase 2, las de la fase 1 apagadas.
local antes = type(AlfaNucleoDB) == "table" and type(AlfaNucleoDB.serie150) == "table" and AlfaNucleoDB.serie150.apagadas or {}
for n in pairs(antes) do apagadas[n] = true end
local function poner(nombre, autor)
  ADDON_META[nombre] = { Title = nombre, Author = autor or "Alfa", Version = "1.4.9", Interface = "16001" }
end
for _, n in ipairs(VIEJAS) do poner(n) end
poner(AJENA, "Otro Autor")
if FASE == "2" then poner(NUEVA_EN_2) end
LOADED.Alfa_Guides = not apagadas.Alfa_Guides or nil -- (la vieja Alfa_Guides cargaba al entrar)
local CA = C_AddOns
local estado0 = CA.GetAddOnEnableState
CA.GetAddOnEnableState = function(n, ...) if apagadas[n] then return 0 end return estado0(n, ...) end
CA.DisableAddOn = function(n) llamadas[#llamadas + 1] = n apagadas[n] = true end
DisableAddOn = CA.DisableAddOn

PRUEBA_ENTRAR()
local N = AlfaNucleo
local function avisosViejas()
  local l = {}
  for _, a in ipairs(S.avisos) do if a.titulo:find("al día", 1, true) or a.texto:find("pieza", 1, true) then l[#l + 1] = a end end
  for _, c in ipairs(S.chat) do if c:find("pieza", 1, true) and c:find("vieja", 1, true) then l[#l + 1] = { titulo = "", texto = c } end end
  return l
end

if FASE == "1" then
  PASO("1. apaga cada carpeta vieja de Alfa, y solo esas", function()
    for _, n in ipairs(VIEJAS) do REVISA(apagadas[n], "no apagó " .. n) end
    REVISA(not apagadas[AJENA], "apagó " .. AJENA .. ", que es de otro autor")
    local vistas = {}
    for _, n in ipairs(llamadas) do
      REVISA(not vistas[n], "apagó " .. n .. " dos veces")
      vistas[n] = true
    end
    REVISA(not apagadas.Alfa or not apagadas.Alfa_Nucleo, "apagó la Alfa de ahora")
    for n in pairs(LOADED) do REVISA(not apagadas[n] or n == "Alfa_Guides", "apagó una carpeta de la 1.5.0: " .. n) end
  end)
  PASO("2. lo dice una vez, con calma", function()
    local l = avisosViejas()
    REVISA(#l == 1, #l .. " avisos de piezas viejas (debe ser uno)")
    REVISA(l[1] and l[1].texto:find("piezas viejas", 1, true), "con varias carpetas no habla en plural: " .. tostring(l[1] and l[1].texto))
    REVISA(l[1] and l[1].texto:find("reiniciar", 1, true), "no dice que se van al reiniciar")
  end)
else
  PASO("1. tras reiniciar: no vuelve a avisar de las de antes; solo la nueva", function()
    REVISA(next(antes) ~= nil, "la fase 1 no dejó lo apagado (¿corrió?)")
    for _, n in ipairs(llamadas) do REVISA(n == NUEVA_EN_2, "volvió a apagar " .. n) end
    REVISA(apagadas[NUEVA_EN_2], "no apagó " .. NUEVA_EN_2)
    local l = avisosViejas()
    REVISA(#l == 1 and l[1].texto:find("una pieza vieja", 1, true), "por una carpeta nueva no avisó una vez en singular: " .. #l .. " " .. tostring(l[1] and l[1].texto))
  end)
end

PASO("3. Alfa sigue funcionando con ellas ahí", function()
  REVISA(type(rawget(_G, "AlfaGuia")) == "table" and N.Viaje and N.Ventana, "falta una pieza de la 1.5.0")
  N.Ventana.Abrir("inicio")
  TIEMPO(1)
  REVISA(N.Ventana.Marco() and N.Ventana.Marco():IsShown(), "la ventana de Alfa no abre")
  N.Ventana.Cerrar()
  N.Viaje.Destino(1411, 50, 50, "Prueba")
  TIEMPO(2)
  REVISA(N.Viaje.DestinoActual(), "la flecha no funciona")
  N.Viaje.Borrar()
  REVISA(#S.bloqueos == 0, "bloqueos: " .. table.concat(S.bloqueos, "; "))
end)

AlfaNucleoDB.serie150 = { apagadas = apagadas }
FIRE_EVENT("PLAYER_LOGOUT")
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
S.Fin(#llamadas .. " apagadas")
