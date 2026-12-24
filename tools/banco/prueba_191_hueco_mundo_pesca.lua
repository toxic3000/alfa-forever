-- Prueba de la 1.9.1 (huecos): los menús de la barra de pesca, tus metas y tu tecla.
--   Equipo (ponértelo y volver al tuyo), cebos (el preferido), juguetes, las metas desde «+» hasta «Meta cumplida»,
--   «Pescar N más» del menú y la captura de la tecla del modo pesca.
PRUEBA_AREA("1.9.1 menús de pesca")
-- El juego: una espada puesta y, en la mochila, una caña, un gorro de pesca, un cebo y un juguete.
local CANA, ESPADA, GORRO, CEBO, YELMO = 6256, 25, 1000, 6530, 1001
local NOMBRES = { [CANA] = "Caña de pescar", [ESPADA] = "Espada corta", [GORRO] = "Gorro de pesca", [CEBO] = "Lombrices", [YELMO] = "Yelmo" }
local INFO = { [CANA] = { "INVTYPE_2HWEAPON", 2, 20 }, [ESPADA] = { "INVTYPE_WEAPON", 2, 7 }, [GORRO] = { "INVTYPE_HEAD", 4, 1 },
  [YELMO] = { "INVTYPE_HEAD", 4, 1 }, [CEBO] = { "", 0, 8 } }
local BONO = { [CANA] = 5, [GORRO] = 7 }
local function enlace(id) return "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. (NOMBRES[id] or ("#" .. id)) .. "]|h|r" end
local function idDe(l) return tonumber(tostring(l):match("item:(%d+)")) end
Enum.ItemClass = { Weapon = 2, Armor = 4, Consumable = 0 }
Enum.ItemWeaponSubclass = { Fishingpole = 20 }
C_Item.GetItemInfoInstant = function(x)
  local id = tonumber(x) or idDe(x)
  local i = id and INFO[id]
  if i then return id, "", "", i[1], 134400, i[2], i[3] end
end
C_Item.GetItemNameByID = function(id) return NOMBRES[id] end
local puesto, bolsa = { [16] = enlace(ESPADA), [1] = enlace(YELMO) }, { CANA, GORRO, CEBO }
GetInventoryItemLink = function(_, r) return puesto[r] end
GetInventoryItemID = function(_, r) return puesto[r] and idDe(puesto[r]) end
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end
C_Container.GetContainerItemLink = function(b, s) return b == 0 and bolsa[s] and enlace(bolsa[s]) or nil end
C_Item.GetItemCount = function(id) local n = 0 for s = 1, 16 do if bolsa[s] == id then n = n + (id == CEBO and 12 or 1) end end return n end
local function bono(id) return { lines = BONO[id] and { { leftText = "Equipado: Pesca aumentada en +" .. BONO[id] .. "." } } or {} } end
C_TooltipInfo = C_TooltipInfo or {}
C_TooltipInfo.GetBagItem = function(b, s) return bono(b == 0 and bolsa[s]) end
C_TooltipInfo.GetInventoryItem = function(_, r) return bono(puesto[r] and idDe(puesto[r])) end
C_Item.EquipItemByName = function(l, r)
  local id = idDe(l)
  for s = 1, 16 do if bolsa[s] == id then bolsa[s] = puesto[r] and idDe(puesto[r]) or nil break end end
  puesto[r] = enlace(id)
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", r, false)
  FIRE_EVENT("BAG_UPDATE_DELAYED")
end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local P = NS_OF("Alfa_Pesca")
local Eq, B, Me, R = P.Eq, P.Barra, P.Metas, P.R

local avisos = {}
local aviso = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return aviso(o) end
local menu -- el último K.Menu: { ops, elegir }
local menuDe = K.Menu
K.Menu = function(_, ops, _, fn) menu = { ops = ops, elegir = fn } end
local function opcion(valor) for _, o in ipairs(menu.ops) do if o.valor == valor then return o end end end
local function boton(id) for _, b in ipairs(AlfaPescaBarra.botones) do if b.alfaId == id then return b end end end
-- El menú de la barra: el marco con su título, sus filas y sus botones de abajo.
local function abre(id)
  local f
  boton(id):Click()
  for _, x in ipairs(P.VISIBLES) do if x.filas and x.pie then f = x end end
  return f
end
local function filas(f) local t = {} for _, x in ipairs(f.filas) do if x:IsShown() then t[#t + 1] = x end end return t end
local function pie(f, texto) for _, x in ipairs(f.pie) do if x:IsShown() and x.Texto:GetText() == texto then return x end end end

PASO("el menú del equipo: lo que llevas, ponértelo y volver al tuyo", function()
  N.Set("pesca", "restaurarEquipo", false)
  P.AbrirModo(true)
  TIEMPO(2)
  P.Previa.Cerrar()
  TIEMPO(2)
  local m = abre("equipo")
  REVISA(m and m:IsShown() and m.Titulo:GetText() == "Equipo de pesca", "no abrió el menú del equipo")
  local f = filas(m)
  REVISA(#f == 2 and f[1].Nombre:GetText() == "Caña de pescar" and f[1].Valor:GetText() == "+5" and f[2].Valor:GetText() == "+7", "las piezas: " .. #f .. " " .. tostring(f[1] and f[1].Valor:GetText()))
  REVISA(m.Nota:GetText():find("2 piezas mejores", 1, true), "la nota: " .. tostring(m.Nota:GetText()))
  REVISA(not pie(m, "Volver a mi equipo"):IsEnabled(), "ofrece volver a tu equipo sin haberlo cambiado")
  pie(m, "Ponerme lo de pesca"):Click()
  TIEMPO(3)
  REVISA(idDe(puesto[16]) == CANA and idDe(puesto[1]) == GORRO, "no te puso la caña y el gorro")
  REVISA(not m:IsShown(), "el botón no cerró el menú")
  m = abre("equipo")
  f = filas(m)
  REVISA(f[1].Valor:GetText() == "+7 puesto" or f[1].Valor:GetText() == "+5 puesto", "puesta y no lo dice: " .. f[1].Valor:GetText())
  REVISA(not pie(m, "Ponerme lo de pesca"):IsEnabled(), "con todo puesto sigue ofreciendo ponértelo")
  pie(m, "Volver a mi equipo"):Click()
  TIEMPO(4)
  REVISA(idDe(puesto[16]) == ESPADA and idDe(puesto[1]) == YELMO, "no volvió a tu equipo")
  REVISA(not Eq.HayNormal(), "con tu equipo puesto sigue recordando que falta devolverlo")
  -- (el mismo botón cierra el menú)
  m = abre("equipo") boton("equipo"):Click()
  REVISA(not m:IsShown(), "el segundo clic no cierra el menú")
end)
PASO("el menú de los cebos: apagado sin caña, y el clic derecho elige el de siempre", function()
  local m = abre("cebo")
  local f = filas(m)
  REVISA(#f == 1 and f[1].Nombre:GetText() == "Lombrices" and f[1].Valor:GetText():find("×12", 1, true), "el cebo: " .. tostring(f[1] and f[1].Valor:GetText()))
  REVISA(f[1].alfaDato.apagada and f[1].alfaDato.motivo == "Ponte la caña primero.", "sin caña no dice por qué no")
  C_Item.EquipItemByName(enlace(CANA), 16)
  boton("cebo"):Click()
  m = abre("cebo")
  f = filas(m)
  REVISA(f[1].alfaDato.seguro and f[1].alfaDato.seguro.macrotext1 == "/use Lombrices\n/use 16", "el clic no lo pone en la caña")
  f[1].alfaTrasClic(f[1], "RightButton")
  REVISA(Eq.CeboElegido() == CEBO and not m:IsShown(), "el clic derecho no lo eligió")
  m = abre("cebo")
  REVISA(filas(m)[1].Valor:GetText():find("preferido", 1, true), "el elegido no lo dice")
  pie(m, "Usar siempre el mejor"):Click()
  REVISA(Eq.CeboElegido() == 0, "«Usar siempre el mejor» no quitó el elegido")
end)
PASO("las metas: de «+» a «Meta cumplida»", function()
  P.BorrarTodo()
  boton("metas"):Click()
  local f = Me.Marco()
  REVISA(f:IsShown(), "el botón no abrió las metas")
  local function agrega(tipo, cuanto)
    f.Mas:Click()
    menu.elegir(tipo, opcion(tipo))
    RUN_TIMERS(1)
    local o = opcion(cuanto)
    menu.elegir(cuanto, o)
    return o.texto
  end
  REVISA(agrega("capturas", 10) == "10" and agrega("tiempo", 3600) == "1 h", "cómo se leen las cantidades")
  local metas = P.MetasGuardadas()
  REVISA(#metas == 2 and metas[1].tipo == "capturas" and metas[1].objetivo == 10 and metas[2].objetivo == 3600, "no se guardaron")
  -- (un pez de tu diario)
  P.Diario()[6289] = { n = 3, nombre = "Pargo de barro crudo", zonas = {} }
  f.Mas:Click() menu.elegir("pez", opcion("pez")) RUN_TIMERS(1)
  REVISA(#menu.ops == 1 and menu.ops[1].valor == 6289, "no ofrece los peces que pescas")
  menu.elegir(6289, menu.ops[1]) RUN_TIMERS(1) menu.elegir(5, opcion(5))
  local function fila(tipo) for _, r in ipairs(f.filas) do if r:IsShown() and r.alfaMeta.tipo == tipo then return r end end end
  REVISA(fila("pez") and fila("capturas") and fila("pez").Cifra:GetText() == "0/5", "la ventana no enseña las metas")
  for i = 1, 4 do R.Captura({ { id = 6289, nombre = "Pargo de barro crudo", cantidad = 1 } }) end
  TIEMPO(1)
  REVISA(fila("pez").Cifra:GetText() == "4/5" and fila("capturas").Cifra:GetText() == "4/10", "no cuenta lo que pescas: " .. fila("pez").Cifra:GetText())
  avisos = {}
  R.Captura({ { id = 6289, nombre = "Pargo de barro crudo", cantidad = 3 } })
  TIEMPO(1)
  local dicho
  for _, a in ipairs(avisos) do if a.titulo == "Meta cumplida" then dicho = a.texto end end
  REVISA(dicho and dicho:find("5 de 5", 1, true), "no festejó la meta: " .. tostring(dicho))
  REVISA(fila("pez").Cifra:GetText() == "5/5" and fila("capturas").Cifra:GetText() == "5/10", "la cifra se pasó de la meta")
  -- (clic derecho: empezar de cero y quitar)
  fila("pez"):GetScript("OnClick")(fila("pez"), "RightButton")
  menu.elegir("reiniciar") TIEMPO(1)
  REVISA(fila("pez").Cifra:GetText() == "0/5", "«Empezar de cero» no la reinició")
  fila("pez"):GetScript("OnClick")(fila("pez"), "RightButton")
  menu.elegir("quitar") TIEMPO(1)
  REVISA(#P.MetasGuardadas() == 2 and not fila("pez"), "«Quitar la meta» no la quitó")
  P.BorrarTodo()
  f.Cerrar:Click()
  REVISA(not f:IsShown(), "la X no cierra las metas")
end)
PASO("tu tecla: clic, pulsar con Mayús, Esc cancela y el clic derecho la quita", function()
  P.CerrarModo()
  N.Abrir("pesca")
  TIEMPO(2)
  local control
  local function busca(x)
    if x.alfaClave == "tecla" and x.Capturar then control = control or x end
    for _, h in ipairs({ x:GetChildren() }) do busca(h) end
  end
  busca(UIParent)
  REVISA(control, "no encontré el botón de la tecla en la página")
  control:Click()
  local c = AlfaPescaTeclaCaptura
  REVISA(c:IsShown() and control.Texto:GetText() == "Pulsa una tecla…", "el clic no espera tu tecla")
  c:GetScript("OnKeyDown")(c, "LSHIFT")
  REVISA(c:IsShown(), "tomó Mayús sola como tecla")
  CON(_G, { IsShiftKeyDown = function() return true end }, function() c:GetScript("OnKeyDown")(c, "F") end)
  REVISA(not c:IsShown() and N.Get("pesca", "tecla") == "SHIFT-F", "no guardó Mayús+F: " .. tostring(N.Get("pesca", "tecla")))
  REVISA(control.Texto:GetText() == P.TextoTecla("SHIFT-F"), "el botón no enseña la tecla")
  control:Click() c:GetScript("OnKeyDown")(c, "ESCAPE")
  REVISA(not c:IsShown() and N.Get("pesca", "tecla") == "SHIFT-F", "Esc cambió la tecla")
  control:Click() c:GetScript("OnMouseDown")(c, "Button4")
  REVISA(N.Get("pesca", "tecla") == "BUTTON4", "no tomó un botón del ratón")
  -- (nunca se queda tapando la pantalla: una pelea o 8 segundos la cierran)
  control:Click() FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(not c:IsShown(), "al empezar una pelea sigue tomando el teclado")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  control:Click() TIEMPO(9)
  REVISA(not c:IsShown() and N.Get("pesca", "tecla") == "BUTTON4", "a los 9 segundos sigue tomando el teclado")
  control:Click("RightButton")
  REVISA(N.Get("pesca", "tecla") == "" and control.Texto:GetText() == "Sin tecla", "el clic derecho no la quitó")
end)
PASO("el ratón sigue siendo del jugador", function() K.Menu = menuDe N.CerrarVentana() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
