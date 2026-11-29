-- Alfa - Base: la capa propia de Alfa y lo que va con ella (1.4.8). toxic3000 / La Jauría. GPL-3.0.
--
--   N.Capa                        el marco «AlfaCapa»: del tamaño de la pantalla, al nivel
--                                 de UIParent. Lo que Alfa pone sobre la pantalla cuelga de
--                                 aquí; «Ocultar Alfa» es esconder esta capa (cada ventana
--                                 recuerda si estaba abierta y vuelve igual)
--   N.Oculto() / N.Ocultar(si)    Alfa oculto (el interruptor por personaje, AlfaCharDB.hidden)
--   N.OcultoConFlecha() / N.OcultarConFlecha(si)   «la flecha se queda al ocultar»
--                                 (AlfaCharDB.hideKeepsArrow)
--   N.FlechaOculta()              ocultar se lleva la flecha ahora (oculto y sin «se queda»)
--   N.CerrarConEsc(nombre)        Esc cierra esa ventana (UISpecialFrames); nunca con la
--                                 interfaz de mando; mientras Alfa está oculto, las ventanas
--                                 bajo la capa salen de la lista (Esc abre el menú del juego)
--   N.MandoActivo()               la interfaz de mando del juego está prendida (se lee al cargar)
--   N.MarcoBajo(tipo, nombre, padre, plantilla)   un marco de Alfa bajo un marco del juego:
--                                 se crea sin padre y luego se cuelga (la interfaz de mando
--                                 vigila CreateFrame, no SetParent)
--   N.ArrastreBloqueado()         con «Fijar la interfaz» (ui.lockHud) se arrastra solo con Mayús
--
-- Los nombres guardados son los de siempre (AlfaCharDB.hidden, .hideKeepsArrow):
-- quien ya jugaba sigue como estaba. Los avisos también: ALFA_HIDDEN(oculto) y
-- GUIDE_SHOWN(visible) cuando cambia lo que va con la guía (B.GuiaAbierta lo
-- dice el puente mientras la ventana de guía sea del motor).

local B = AlfaBase
local type, ipairs, pairs = type, ipairs, pairs

local capa = CreateFrame("Frame", "AlfaCapa", UIParent)
capa:SetAllPoints(UIParent)
if capa.SetFrameLevel and UIParent and UIParent.GetFrameLevel then capa:SetFrameLevel(UIParent:GetFrameLevel()) end
B.Capa = capa

local oculto, conFlecha = false, false

function B.Oculto() return oculto end
function B.OcultoConFlecha() return conFlecha end
function B.FlechaOculta() return oculto and not conFlecha end

-- La interfaz de mando (Opciones > Mando > Interfaz de mando): se lee una vez al
-- cargar, igual que /alfa (el juego recarga la interfaz cuando cambia).
function B.MandoActivo() return B.ConMando() end

function B.MarcoBajo(tipo, nombre, padre, plantilla)
	local f = CreateFrame(tipo, nombre, nil, plantilla)
	if padre then f:SetParent(padre) end
	return f
end

function B.ArrastreBloqueado()
	if not B.Ajuste("ui.lockHud") then return false end
	return not (IsShiftKeyDown and IsShiftKeyDown()) and true or false
end

-- ¿El marco cuelga (en algún nivel) de la capa?
local function bajoLaCapa(f)
	local n = 0
	while f and n < 64 do
		if f == capa then return true end
		f = f.GetParent and f:GetParent() or nil
		n = n + 1
	end
	return false
end

local conEsc, fueraDeEsc = {}, {}
function B.CerrarConEsc(nombre)
	if B.ConMando() or type(nombre) ~= "string" or type(UISpecialFrames) ~= "table" then return end
	conEsc[nombre] = true
	if oculto and bajoLaCapa(_G[nombre]) then
		fueraDeEsc[nombre] = true
		return
	end
	for _, n in ipairs(UISpecialFrames) do
		if n == nombre then return end
	end
	UISpecialFrames[#UISpecialFrames + 1] = nombre
end

local function aplicar()
	capa:SetShown(not oculto)
	local lista = not B.ConMando() and UISpecialFrames
	if type(lista) ~= "table" then return end
	if oculto then
		for i = #lista, 1, -1 do
			local n = lista[i]
			if conEsc[n] and bajoLaCapa(_G[n]) then
				table.remove(lista, i)
				fueraDeEsc[n] = true
			end
		end
	else
		for n in pairs(fueraDeEsc) do
			lista[#lista + 1] = n
			fueraDeEsc[n] = nil
		end
	end
end

-- Lo guardado del personaje (solo después de que el juego lo cargó).
local function guardado()
	if not B.Cargado() then return nil end
	if type(AlfaCharDB) ~= "table" then AlfaCharDB = {} end
	return AlfaCharDB
end

-- Lo que va con la guía (la ventana, los botones de acción...): visible si Alfa
-- no está oculto y la ventana de guía está prendida (B.GuiaAbierta, del puente).
function B.GuiaVisible()
	if oculto then return false end
	local f = B.GuiaAbierta
	if type(f) ~= "function" then return true end
	return f() and true or false
end

function B.Ocultar(si)
	si = si and true or false
	if si == oculto then return end
	local guia = B.GuiaVisible()
	oculto = si
	local s = guardado()
	if s then s.hidden = si or nil end
	aplicar()
	B.Emitir("ALFA_HIDDEN", si)
	if B.GuiaVisible() ~= guia then B.Emitir("GUIDE_SHOWN", not guia) end
end

function B.AlternarOculto() B.Ocultar(not oculto) end

function B.OcultarConFlecha(si)
	si = si and true or false
	if si == conFlecha then return end
	conFlecha = si
	local s = guardado()
	if s then s.hideKeepsArrow = si or nil end
	if oculto then B.Emitir("ALFA_HIDDEN", true) end
end

-- Los sonidos del motor (PlaySound/PlaySoundFile con su tercer valor «flecha»),
-- callados como los de Alfa: número = PlaySound, texto = PlaySoundFile.
function B.SonidoDelMotor(sonido, canal, flecha)
	if (flecha and B.FlechaOculta()) or (not flecha and oculto) then return false end
	local f = type(sonido) == "string" and PlaySoundFile or PlaySound
	if not f then return false end
	return f(sonido, canal)
end

-- Al cargar lo guardado, el estado del personaje (sin avisar: así era).
B.AntesDeCargar(function()
	local s = type(AlfaCharDB) == "table" and AlfaCharDB or nil
	oculto = s and s.hidden == true or false
	conFlecha = s and s.hideKeepsArrow == true or false
	if oculto then aplicar() end
end)

B.Publicar("Capa", "Oculto", "Ocultar", "OcultoConFlecha", "OcultarConFlecha", "FlechaOculta",
	"CerrarConEsc", "MandoActivo", "MarcoBajo", "ArrastreBloqueado")
