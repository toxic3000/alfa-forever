-- banco: BANCO_FIEL=1
-- banco: BANCO_CHAT=1
-- Prueba de la 1.9.6 (8): voy de tanque o voy de daño.
--
-- Alfa decidía tu papel por la actitud del momento, y pedía grupo sin decir de qué vas.
--   R1  un guerrero sin elegir y sin talentos: todo como antes (el texto para pedir grupo no presume un papel)
--   R2  en «Antes de entrar», un clic: «Voy de tanque»; queda guardado en ESTE personaje y el papel de Alfa es ese
--   R3  dice lo que falta: escudo, arma de una mano y actitud defensiva; lo que va en las bolsas, «ponerte…»
--   R4  pedir grupo dice de qué vas, cabe en 255 letras, queda en TU caja y nunca se manda; el que falta sale de ahí
--   R5  por defecto, según talentos; quien cambia «Tu papel» en Ajustes manda
--   R6  una clase con un solo papel no ve nada
--   R7  sin tocar el renglón, si el renglón dice «Voy de tanque» (por Ajustes, tu rol en el grupo o la actitud), el mensaje también
dofile("tools/banco/equipo177.lua")
PRUEBA_AREA("1.9.6 voy de tanque o de daño")
JUGADOR_TOXIC()
Q177.Nivel(39)
UnitLevel = function() return 39 end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local MM = NS_OF("Alfa_Mazmorras")
local D, Ct, Ev = MM.D, MM.Cotejo, MM.EnVivo
local Pg = N.PedirGrupo
local SM = "scarlet-monastery"
local mandados = 0
local send = rawget(_G, "SendChatMessage")
SendChatMessage = function(...) mandados = mandados + 1 if send then return send(...) end end
AlfaDatos.Cargar()
if C_SpellBook then C_SpellBook.IsSpellKnown = function(id) return Q177.SABE[id] == true end end
local rama, fuente = "arms", "fabrica"
local rama0 = N.Equipo.Rama
N.Equipo.Rama = function() return rama, rama, fuente end
Q177.Objeto(990001, "INVTYPE_2HWEAPON", 2, 1, 30)
Q177.Objeto(990002, "INVTYPE_WEAPON", 2, 7, 30)
Q177.Objeto(990003, "INVTYPE_SHIELD", 4, 6, 30)
Q177.Poner(16, 990001)
Q177.Bolsa({})
local function fila() for _, x in ipairs(Ct.Lista(SM)) do if x.clave == "papel" then return x end end end
local function texto() return Pg.Texto({ mazmorra = "Monasterio Escarlata", zona = "Claros de Tirisfal" }) end

PASO("R1: sin elegir ni talentos, como antes", function()
  local t = Pg.Texto({ mazmorra = "Monasterio Escarlata", zona = "Claros de Tirisfal" })
  REVISA(not t:find("voy de", 1, true), "presume un papel que nadie eligió: " .. t)
  REVISA(fila(), "«Antes de entrar» no deja escoger de qué vas")
end)

PASO("R2: un clic, y es de este personaje", function()
  local f = fila()
  if not f then return end
  REVISA(f.accion.texto == "Voy de tanque" and f.texto:find("Voy de daño", 1, true), "de daño no ofrece ir de tanque: " .. f.texto .. " / " .. f.accion.texto)
  AlfaMazmorras.Abrir(SM)
  TIEMPO(3)
  local boton
  local function busca(b, prof)
    if prof > 16 or boton then return end
    if b.Click and b:IsShown() and b.Titulo and b.Titulo.GetText and tostring(b.Titulo:GetText()):find("^Voy de daño") then boton = b return end
    for _, h in ipairs({ b:GetChildren() }) do if h:IsShown() then busca(h, prof + 1) end end
  end
  busca(UIParent, 0)
  if REVISA(boton, "la página de la mazmorra no lo muestra") then boton:Click("LeftButton") end
  TIEMPO(1)
  REVISA(Ev.Papel() == "tanque", "tras el clic, el papel de Alfa es " .. tostring(Ev.Papel()))
  REVISA(N.DatosPersonaje("mazmorras").papel == "tanque", "no quedó guardado en el personaje")
  REVISA(fila().accion.texto == "Voy de daño", "ya de tanque no deja volver a daño")
end)

PASO("R3: lo que te falta para tanquear", function()
  if not MM.Papel then return end
  local t = fila().texto
  print("   " .. t)
  REVISA(t:find("un escudo", 1, true) and t:find("un arma de una mano", 1, true) and t:find("actitud defensiva", 1, true), "no dice las tres cosas: " .. t)
  REVISA(fila().hecho == false, "sale palomeado y le faltan tres cosas")
  Q177.Bolsa({ 990003, 990002 })
  Q177.Sabe(71, true)
  t = fila().texto
  print("   " .. t)
  REVISA(t:find("ponerte el escudo que llevas", 1, true) and t:find("ponerte el arma de una mano que llevas", 1, true), "con todo en las bolsas no dice que se lo ponga: " .. t)
  REVISA(not t:find("aprender", 1, true), "ya sabe la actitud y la pide: " .. t)
  Q177.Poner(16, 990002) Q177.Poner(17, 990003) Q177.Bolsa({})
  REVISA(fila().hecho and #MM.Papel.Falta() == 0, "ya con todo, falta: " .. fila().texto)
end)

PASO("R4: pedir grupo dice de qué vas", function()
  local t = texto()
  print("   " .. t)
  REVISA(t:find("voy de tanque", 1, true) and t:find("nivel 39", 1, true) and t:find("Monasterio", 1, true), "el texto no lo dice: " .. t)
  REVISA(#t <= 255, "no cabe: " .. #t)
  REVISA(#Pg.Texto({ mazmorra = "Monasterio Escarlata", zona = string.rep("Claros ", 40) }) <= 255, "un nombre larguísimo no cabe")
  CHAT_ABIERTO = nil
  Pg.Escribir({ mazmorra = "Monasterio Escarlata", zona = "Claros de Tirisfal" })
  TIEMPO(1)
  REVISA(tostring(CHAT_ABIERTO):find("voy de tanque", 1, true), "no quedó en tu caja: " .. tostring(CHAT_ABIERTO))
  REVISA(mandados == 0, "mandó un mensaje solo")
  if MM.Papel then MM.Papel.Elegir("dano") end
  REVISA(texto():find("voy de daño", 1, true), "de daño no lo dice: " .. texto())
  -- con un sacerdote y de daño, falta el tanque (antes daba por hecho que el guerrero tanqueaba)
  local uc, ig, sub, rol = UnitClass, IsInGroup, GetNumSubgroupMembers, UnitGroupRolesAssigned
  UnitClass = function(u) if u == "party1" then return "Sacerdote", "PRIEST", 5 end return uc(u) end
  IsInGroup = function() return true end
  GetNumSubgroupMembers = function() return 1 end
  UnitGroupRolesAssigned = function() return "NONE" end
  REVISA(Pg.Falta() == "tanque", "vas de daño con un sacerdote y dice que falta: " .. tostring(Pg.Falta()))
  UnitClass, IsInGroup, GetNumSubgroupMembers, UnitGroupRolesAssigned = uc, ig, sub, rol
end)

PASO("R5: por defecto, tus talentos; Ajustes manda", function()
  if not MM.Papel then return end
  N.DatosPersonaje("mazmorras").papel = nil
  rama, fuente = "protection", "talentos"
  REVISA(Ev.Papel() == "tanque" and texto():find("voy de tanque", 1, true), "con talentos de protección no va de tanque")
  rama = "fury"
  REVISA(texto():find("voy de daño", 1, true), "con furia no va de daño: " .. texto())
  MM.Papel.Elegir("tanque")
  REVISA(Ev.Papel() == "tanque", "lo que eliges debía ganarle a los talentos")
  N.PonerAjuste("mazmorras.enVivoRol", "dano")
  REVISA(Ev.Papel() == "dano" and N.DatosPersonaje("mazmorras").papel == nil, "cambiar «Tu papel» en Ajustes no manda")
  N.PonerAjuste("mazmorras.enVivoRol", "auto")
end)

PASO("R6: quien solo tiene un papel no ve nada", function()
  local uc = UnitClass
  UnitClass = function(u) if u == "player" then return "Mago", "MAGE", 8 end return uc(u) end
  REVISA(fila() == nil, "a un mago le ofrece escoger")
  REVISA(not texto():find("voy de", 1, true), "al mago le cambia el texto: " .. texto())
  UnitClass = uc
end)

PASO("R7: el renglón y el mensaje dicen lo mismo", function()
  N.DatosPersonaje("mazmorras").papel = nil
  rama, fuente = "arms", "talentos"
  local rol, forma = UnitGroupRolesAssigned, GetShapeshiftForm
  local function iguales(como)
    local f = fila()
    REVISA(f and f.texto:find("Voy de tanque", 1, true), como .. ": el renglón no dice tanque: " .. tostring(f and f.texto))
    REVISA(texto():find("voy de tanque", 1, true), como .. ": el renglón dice «Voy de tanque» y el mensaje: " .. texto())
  end
  N.PonerAjuste("mazmorras.enVivoRol", "tanque")
  iguales("«Tu papel» en tanque")
  N.PonerAjuste("mazmorras.enVivoRol", "auto")
  UnitGroupRolesAssigned = function() return "TANK" end
  iguales("rol de tanque en el grupo")
  UnitGroupRolesAssigned = function() return "NONE" end
  GetShapeshiftForm = function() return 2 end
  iguales("en actitud defensiva")
  GetShapeshiftForm = function() return 1 end
  REVISA(texto():find("voy de daño", 1, true), "sin nada de eso mandan los talentos: " .. texto())
  UnitGroupRolesAssigned, GetShapeshiftForm = rol, forma
end)

PASO("el ratón sigue siendo del jugador", function() N.Equipo.Rama = rama0 TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
