-- Alfa - Reemplazos: qué ventanas y avisos del motor toma Alfa (toxic3000 / La Jauría). GPL-3.0.
--
-- 1.5.0: escrito de nuevo para Alfa (paquete 2). La lista de claves y quién
-- abre cada una está en docs/KIT.md («Reemplazos»).
--
--   AlfaBase.Reemplazos = Rz
--   Rz.Reemplazar(clave, fn, visible) -> true | false, por qué
--       fn(pedido) atiende la ventana o el aviso `clave` (nil la devuelve);
--       visible() -> true mientras la ventana de Alfa está a la vista.
--   Rz.Reemplazo(clave) -> fn | nil
--   Rz.Visible(clave) -> true | false | nil (nil: nadie la reemplaza)
--   Rz.Llamar(clave, pedido) -> true si la atendió Alfa (si falla, el error se
--       anota y esa vez se muestra la del motor: nada se queda sin abrir)
--   Rz.Activas() -> { clave, ... } en orden
--   Rz.TipoDeAviso(m), Rz.Aviso(m), Rz.AvisoFuera(m)   las tarjetas del motor
--
-- Los mensajes que abren ventanas (SHOW_*) se desvían con AlfaBase.Desviar
-- antes de llegar a quien los escucha. Lo de la tarjeta del motor
-- (UI/ClassToast.lua) y la ventana de guía son del motor: se leen solo en el
-- bloque de compatibilidad del final, que se va con él.

local _, ns = ...
local B = AlfaBase

local type, pairs, pcall, sort = type, pairs, pcall, table.sort

local Rz = {}
B.Reemplazos = Rz

local tomadas = {} -- clave -> { fn, visible }

local function sinNada() return {} end

-- Cada clave: los mensajes que se desvían (y cómo se arma su pedido) y lo que
-- hay que avisar al tomarla o soltarla.
local CLAVES = {
	SHOW_PICKER = { desvios = { SHOW_PICKER = sinNada, TOGGLE_PICKER = function() return { alternar = true } end } },
	SHOW_LOOKUP = { desvios = { SHOW_LOOKUP = function(q, k, id) return { buscar = q, tipo = k, id = id } end } },
	SHOW_DUNGEON = { desvios = { SHOW_DUNGEON = function(key) return { mazmorra = key } end } },
	SHOW_TALENTS = { desvios = { SHOW_TALENTS = sinNada } },
	SHOW_RARES = { desvios = { SHOW_RARES = function(kind, id) return { tipo = kind, id = id } end } },
	SHOW_ALTS = { desvios = { SHOW_ALTS = sinNada } },
	SHOW_IMPORT = { desvios = { SHOW_IMPORT = sinNada } },
	SHOW_WELCOME = { desvios = { SHOW_WELCOME = function()
		return { motivo = "asked", Listo = function() B.Emitir("WELCOME_CLOSED") end }
	end } },
	SHOW_WHATSNEW = { desvios = { SHOW_WHATSNEW = function() return { motivo = "asked" } end } },
	-- La ventana de guía: al tomarla o soltarla se vuelve a decidir si se ve.
	GUIDE_FRAME = { alCambiar = function() if Rz.AlCambiarGuia then Rz.AlCambiarGuia() end end },
	HEADS_UP = {}, CLASS_TOAST = {}, SPELL_CARDS = {}, DUNGEON_TOAST = {}, UPDATE_CARD = {},
	CLASS_CARD = {}, GUIDE_END = {}, ROUTE_CHOICE = {}, LEVEL_TIP = {}, WHILE_HERE = {},
}
Rz.CLAVES = CLAVES

function Rz.Llamar(clave, pedido)
	local t = tomadas[clave]
	if not t then return false end
	local bien, err = pcall(t.fn, pedido or {})
	if bien then return true end
	B.Error(err)
	return false
end

function Rz.Reemplazar(clave, fn, visible)
	local c = CLAVES[clave]
	if not c then return false, "Reemplazar: no hay ventana del motor con la clave " .. tostring(clave) end
	if fn ~= nil and type(fn) ~= "function" then return false, "Reemplazar: fn debe ser una funcion (o nil)" end
	if visible ~= nil and type(visible) ~= "function" then return false, "Reemplazar: visible debe ser una funcion (o nil)" end
	if fn then tomadas[clave] = { fn = fn, visible = visible } else tomadas[clave] = nil end
	for msg, pedido in pairs(c.desvios or {}) do
		local desvio = nil
		if fn then desvio = function(...) return Rz.Llamar(clave, pedido(...)) end end
		B.Desviar(msg, desvio)
	end
	if c.alCambiar then c.alCambiar() end
	B.Emitir("ALFA_REEMPLAZO", clave, fn ~= nil)
	return true
end

function Rz.Reemplazo(clave)
	local t = tomadas[clave]
	return t and t.fn or nil
end

function Rz.Visible(clave)
	local t = tomadas[clave]
	if not t then return nil end
	if not t.visible then return false end
	local bien, v = pcall(t.visible)
	return (bien and v) and true or false
end

function Rz.Activas()
	local lista = {}
	for clave in pairs(tomadas) do lista[#lista + 1] = clave end
	sort(lista)
	return lista
end

---------------------------------------------------------------------------
-- Las tarjetas del motor (su modelo m): la de misión de clase, las de
-- hechizos y rangos, la de mazmorra y la de versión. Cada tipo tiene su
-- clave; si nadie la tomó, va a HEADS_UP (si alguien la tomó).
---------------------------------------------------------------------------
function Rz.TipoDeAviso(m)
	if m.update then return "UPDATE_CARD" end
	if m.dungeon then return "DUNGEON_TOAST" end
	if m.kind == "levelUp" or m.kind == "oldRanks" then return "SPELL_CARDS" end
	return "CLASS_TOAST"
end

local function quienAtiende(m)
	local tipo = Rz.TipoDeAviso(m)
	if tomadas[tipo] then return tipo, tipo end
	if tomadas.HEADS_UP then return "HEADS_UP", tipo end
	return nil, tipo
end

-- La tarjeta del motor que la muestra (Rz.Tarjeta la pone el bloque de abajo).
-- -> true cuando una ventana de Alfa la muestra en su lugar.
function Rz.Aviso(m)
	if type(m) ~= "table" then return false end
	local clave, tipo = quienAtiende(m)
	local CT = clave and Rz.Tarjeta and Rz.Tarjeta()
	if not CT then return false end
	-- La tarjeta del motor la da por mostrada antes de llamar: sus acciones
	-- leen CT.current.
	local antes = CT.current
	m.alfaReemplazo, CT.current = clave, m
	local hecho = Rz.Llamar(clave, {
		accion = "mostrar", tipo = tipo, modelo = m,
		Actuar = CT.Act, Mas = CT.More, Apagar = CT.Off, Despues = CT.Later,
		Abrir = CT.Open, Mostrarme = CT.ShowMe, Cerrar = CT.Hide,
	})
	if not hecho then m.alfaReemplazo, CT.current = nil, antes end
	return hecho
end

-- La tarjeta `m` se fue (la cerró el jugador o el motor).
function Rz.AvisoFuera(m)
	if type(m) ~= "table" or not m.alfaReemplazo then return end
	local clave = tomadas[m.alfaReemplazo] and m.alfaReemplazo or (tomadas.HEADS_UP and "HEADS_UP") or nil
	if clave then Rz.Llamar(clave, { accion = "ocultar", tipo = Rz.TipoDeAviso(m), modelo = m }) end
end

---------------------------------------------------------------------------
-- COMPATIBILIDAD CON EL MOTOR (1.5.0): se va con él. El motor (sus parches de
-- tools/parches.py, UI/GuideFrame.lua, UI/Picker.lua, UI/Options.lua y el
-- puente) todavía pregunta por estos nombres; y la tarjeta y la ventana de
-- guía son suyas.
---------------------------------------------------------------------------
ns.Reemplazos = Rz -- (Llamar, Aviso, AvisoFuera, Activas, CLAVES: los mismos nombres)
ns.Reemplazar, ns.Reemplazo, ns.ReemplazoVisible = Rz.Reemplazar, Rz.Reemplazo, Rz.Visible
Rz.Tarjeta = function() return ns.UI and ns.UI.ClassToast end
Rz.AlCambiarGuia = function()
	local GF = ns.UI and ns.UI.GuideFrame
	if GF and GF.ApplyVisibility and B.Conectado and B.Conectado() then GF.ApplyVisibility() end
end
