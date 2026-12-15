-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9 (mejora 29): el objeto de misión no se pierde con el recuadro cerrado.
--
-- En el juego, /alfa confirmar dijo «NO» (ningún botón del paso con tecla) y el objeto de misión se usó 0 veces:
-- con el recuadro cerrado los botones del paso se guardan y, sin tecla, no hay cómo usarlos. Además sus atajos
-- estaban perdidos en «Para toda Alfa», en una lista larga. Ahora:
--   1. La primera vez que un paso pide un objeto con el recuadro cerrado y sin tecla: un aviso con «Abrir el
--      recuadro» o «Ponerle una tecla». Una vez por cuenta, nunca en la pelea.
--   2. «Ponerle una tecla» abre Tus atajos con la fila del objeto esperando la tecla; si la tecla ya tiene dueño,
--      lo dice (no la pisa a la primera).
--   3. En Tus atajos, los botones del paso van arriba en su propio grupo, «Botones del paso».
PRUEBA_AREA("1.7.9 el objeto de misión con el recuadro cerrado")
dofile("tools/banco/ruta170.lua")
local T = R170
T.bolsa[3] = { id = 5880, nombre = "Antorcha del explorador" }    -- el objeto que pide el paso
AlfaDB = { settings = { ui = { shown = false } } }                 -- entra con el recuadro cerrado, como Toxic
local N = T.Entrar()
local K = N.Kit
local Co, Bv = NS_OF("Alfa_Comodidades"), NS_OF("Alfa_Bienvenida")
local Bt, Pa, Tc = Co.Botones, Co.Paso, Bv and Bv.Teclas

-- Las teclas del juego, de mentira: { [tecla] = acción }
local teclas = { F = "JUMP" }
GetBindingKey = function(a) for k, v in pairs(teclas) do if v == a then return k end end return nil end
GetBindingAction = function(k) return teclas[k] or "" end
SetBinding = function(k, a) teclas[k] = a return true end
SaveBindings = function() end
BINDING_NAME_JUMP = "Saltar"

-- El paso pide usar la antorcha (y la llevas).
local paso = { id = "prueba179" }
local pide = true
local antes = { Actual = Pa.Actual, Abiertos = Pa.Abiertos }
Pa.Actual = function() return pide and paso or antes.Actual() end
Pa.Abiertos = function(p) if p == paso then return { { tipo = "usar", objeto = 5880 } } end return antes.Abiertos(p) end
local cuenta = N.Cliente.CuantosObjetos
N.Cliente.CuantosObjetos = function(id) if id == 5880 then return 1 end return cuenta and cuenta(id) or 0 end

local avisos = {}
local avisoAntes = K.Aviso
K.Aviso = function(o)
  if type(o) == "table" and o.id == "comodidades.teclaObjeto" then avisos[#avisos + 1] = o end
  return avisoAntes(o)
end
local candado, lock = false, InCombatLockdown
InCombatLockdown = function() return candado or lock() end
local function repasar() Bt.Repasar() RUN_TIMERS(1) TIEMPO(3) RUN_TIMERS(1) end
local function accion(o, texto)
  for _, a in ipairs(o and o.acciones or {}) do if a.texto == texto then return a end end
  return nil
end

PASO("1. En la pelea no se ofrece nada", function()
  candado = true
  repasar()
  REVISA(#avisos == 0, "en plena pelea salió el aviso de la tecla")
  candado = false
end)

PASO("2. Recuadro cerrado, el paso pide un objeto y no tiene tecla: un aviso con dos salidas", function()
  repasar()
  REVISA(Bt.Estado() == "guardados", "la escena no tiene los botones guardados (recuadro cerrado): " .. tostring(Bt.Estado()))
  REVISA(_G.AlfaQuestItemButton and _G.AlfaQuestItemButton:GetAttribute("item") == "item:5880", "el botón del objeto no lleva la antorcha")
  REVISA(#avisos == 1, "con el recuadro cerrado y sin tecla, no se ofreció nada (" .. #avisos .. " avisos): el objeto se queda sin usar")
  local o = avisos[1]
  REVISA(accion(o, "Abrir el recuadro") and accion(o, "Ponerle una tecla"), "el aviso no trae «Abrir el recuadro» y «Ponerle una tecla»")
  for _, x in ipairs({ o and o.titulo, o and o.texto }) do REVISA(N.Letras == nil or N.Letras(x) <= 200, "un texto pasa de 200 letras") end
end)

PASO("3. Una sola vez: otro paso con objeto no lo repite", function()
  pide = false repasar()
  pide = true repasar()
  REVISA(#avisos == 1, "el aviso salió " .. #avisos .. " veces (debía ser una por cuenta)")
end)

PASO("4. «Ponerle una tecla»: Tus atajos, la fila del objeto esperando; si la tecla tiene dueño, lo dice", function()
  local a = accion(avisos[1], "Ponerle una tecla")
  if not (a and Tc) then REVISA(false, "falta la salida «Ponerle una tecla» o Tus atajos") return end
  a.alClic()
  RUN_TIMERS(1)
  REVISA(Tc.Visible(), "no abrió Tus atajos")
  local g = Tc.GruposVistos()[1]
  REVISA(g and g.id == "paso" and g.titulo == "Botones del paso", "el primer grupo de Tus atajos no es «Botones del paso»: " .. tostring(g and g.titulo))
  REVISA(g and g.filas[1] and g.filas[1].alfaAccion == Bt.TECLA_OBJETO, "el primer atajo del grupo no es el del objeto de misión")
  local at = Tc.Atajo and Tc.Atajo(Bt.TECLA_OBJETO)
  REVISA(at and at.alfaEsperando, "la fila del objeto no quedó esperando la tecla")
  -- La F ya es «Saltar»: lo dice y no la pisa.
  FIRE(_G.AlfaTeclaEspera, "OnKeyDown", "F")
  REVISA(teclas.F == "JUMP", "pisó la tecla de Saltar sin avisar")
  REVISA(at and at.alfaArmada == "F" and tostring(at.Texto and at.Texto:GetText() or ""):find("Saltar", 1, true), "no dijo que la F ya la usa «Saltar»")
  -- Otra libre: se pone (pasados 5 s, el clic ya no confirma la F).
  TIEMPO(6) RUN_TIMERS(1)
  REVISA(not at.alfaArmada, "la F sigue armada pasados 5 s")
  at.alClic(at, "LeftButton")
  FIRE(_G.AlfaTeclaEspera, "OnKeyDown", "G")
  REVISA(teclas.G == Bt.TECLA_OBJETO, "la tecla nueva no quedó en el objeto de misión")
  REVISA(#Bt.ConTecla() >= 1, "la sonda sigue diciendo que ningún botón del paso tiene tecla")
  rawget(_G, "AlfaTeclas"):Hide()
end)

PASO("5. «Abrir el recuadro» lo abre", function()
  local a = accion(avisos[1], "Abrir el recuadro")
  if not a then return end
  a.alClic()
  RUN_TIMERS(2)
  REVISA(N.Ajuste("ui.shown") ~= false, "«Abrir el recuadro» no lo abrió")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
