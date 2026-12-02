-- Alfa - La Jauría: la manada en el mapa del mundo y el minimapa.
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Dos capas de pines del motor (Alfa.Pins.SetLayer):
--   manada.grupo    tu grupo o banda (posiciones del juego): una marca de
--                   mapa de Alfa (el medallón de la casa) con el alfiler del
--                   color de la clase
--   manada.jauria   los usuarios de Alfa que comparten su ubicación contigo
--                   (andar en manada): una huella de lobo pequeña, más chica
--                   que las marcas de tu grupo, del color de su clase (o el
--                   verde de Alfa), sobre un disco oscuro. Solo sale quien
--                   aceptó compartir.
-- El nombre va en la etiqueta del pin. El cuadro al pasar el ratón dice
-- nombre, su insignia (Insignias.lua), nivel, clase, zona, distancia y hace
-- cuánto se supo; un clic lo sigue (Seguir.lua). Una posición de más de un
-- minuto se dibuja tenue. A quien sigues se le ve más grande y con un halo.
-- 1.4.9 (R37): tras un /reload, la manada de antes vuelve tenue hasta que
-- cada lobo vuelve a hablar (Gente.lua, f.recordado).
-- Quien tiene insignia lleva además un aro del color de su rango (oro los
-- Alfas, verde La Jauría) y queda encima de los demás.
-- Con Alfa_Mundo, las dos capas se registran en su control de capas
-- (AlfaMundo.RegistrarCapa); apagar una allí apaga el ajuste aquí y al revés.

local ADDON, M = ...
local N = AlfaNucleo
local U = M.U
local L = M.L
local ID = M.ID

local Mapa = {}
M.Mapa = Mapa

-- icono: el de la capa en el control de Alfa_Mundo.
local CAPAS = {
	grupo = { id = "manada.grupo", ajuste = "capaGrupo", nombre = "Tu grupo", icono = "ic-personajes" },
	manada = { id = "manada.jauria", ajuste = "capaJauria", nombre = "La Jauría", icono = "ic-manada" },
}
local ORDEN = { "grupo", "manada" }
Mapa.CAPAS, Mapa.ORDEN = CAPAS, ORDEN

local function themeRGB(nombre)
	local T = N.Kit
	local ok, r, g, b
	if nombre == "accent" then ok, r, g, b = pcall(T.Acento) else ok, r, g, b = pcall(T.Color, nombre) end
	if ok and type(r) == "number" then return r, g, b end
	return 0.545, 0.878, 0.306
end

-- El nombre corto para la etiqueta del pin: el nombre sin el apellido, como
-- mucho 12 letras.
local function corto(nombre)
	local n = U.Texto(nombre) or "?"
	n = n:match("^(%S+)") or n
	local out, letras = {}, 0
	for c in n:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
		letras = letras + 1
		if letras > 12 then break end
		out[letras] = c
	end
	return table.concat(out)
end
Mapa.Corto = corto

local function media(nombre)
	local T = N.Kit
	local ok, p = pcall(T.Medio, nombre)
	if ok and type(p) == "string" then return p end
	return "Interface\\AddOns\\Alfa\\Media\\UI\\" .. nombre
end

-- El color de una huella: el de su clase o, si no se sabe, el verde de Alfa.
local function colorHuella(clase)
	if type(clase) == "string" and clase ~= "" then
		local ok, r, g, b = pcall(N.Kit.ColorClase, clase)
		if ok and type(r) == "number" then return r, g, b end
	end
	local v = M.Insignias.VERDE
	return v[1], v[2], v[3]
end
Mapa.ColorHuella = colorHuella

---------------------------------------------------------------------------
-- El cuadro del pin
---------------------------------------------------------------------------

local function lineaNivel(f)
	local partes = {}
	if f.nivel then partes[#partes + 1] = L["Nivel %d"]:format(f.nivel) end
	local clase = U.NombreClase(f.clase)
	if clase then partes[#partes + 1] = clase end
	return #partes > 0 and table.concat(partes, " · ") or nil
end
Mapa.LineaNivel = lineaNivel

local function cuadro(f, capa)
	return function(tip)
		local G = M.Gente
		local r, g, b = U.ColorTexto(f.clase)
		tip:SetText(f.nombre or "?", r, g, b)
		local ins = M.Insignias.DeFila(f)
		if ins then M.Insignias.AgregarLinea(tip, ins) end
		local nivel = lineaNivel(f)
		if nivel then tip:AddLine(nivel, 1, 1, 1) end
		local map, x, y, edad = G.PosicionDe(f)
		if map then
			local zona = U.NombreMapa(U.ZonaDe(map))
			local yd, otro = U.Distancia(map, x, y)
			local lugar = zona or ""
			if yd then
				lugar = lugar .. "  ·  " .. U.TextoDistancia(yd)
			elseif otro then
				lugar = lugar .. "  ·  " .. L["otro continente"]
			end
			if lugar ~= "" then tip:AddLine(lugar, 0.8, 0.8, 0.8) end
			if capa ~= "grupo" and edad and edad >= 20 then tip:AddLine(L["Ubicación de %s"]:format(U.Hace(edad)), 0.6, 0.6, 0.6) end
			if capa ~= "grupo" and f.recordado then tip:AddLine(L["De antes de recargar: lo confirmo en cuanto vuelva a dar su rastro."], 0.6, 0.6, 0.6, true) end
		end
		-- 1.2.7: su guarida (lo último que dijo, si es de tu zona; Guaridas.lua).
		local Gu = M.Guaridas
		local v = Gu and N.Get(ID, "guaridaVisible") ~= false and Gu.DeLobo(f.envio or f.nombre)
		if v then
			local mia = Gu.Actual()
			local t = L["En la %s"]:format(Gu.Etiqueta(v.capa))
			if mia and mia.capa == v.capa then t = t .. " " .. L["(la tuya)"]
			elseif v.abierta then t = t .. " " .. L["(puerta abierta)"] end
			tip:AddLine(t, 0.55, 0.88, 0.31)
		end
		local ar, ag, ab = themeRGB("accent")
		tip:AddLine(capa == "grupo" and L["Tu grupo"] or L["La Jauría"], ar, ag, ab)
		if M.Seguir.Sigue(f.clave) then
			tip:AddLine(L["Lo estás siguiendo."], themeRGB("success"))
		else
			tip:AddLine(L["Clic: seguir con la flecha"], themeRGB("success"))
		end
	end
end

---------------------------------------------------------------------------
-- Las capas
---------------------------------------------------------------------------

-- Sin valor guardado cuenta como encendida (de fábrica lo están): la capa se
-- registra al cargar el archivo, antes de que Manada.lua ponga sus valores
-- por omisión, y Alfa_Mundo guarda como "de fábrica" lo primero que recibe.
local function capaActiva(capa) return N.Get(ID, CAPAS[capa].ajuste) ~= false end

local hecho = -1     -- G.version dibujada
local sigHecho       -- a quién se seguía al dibujar
local ultimoDibujo = -math.huge

---------------------------------------------------------------------------
-- 1.2.7: los llamados de ayuda (Llamado.lua, 1A) en el mapa: una marca
-- distinta (el lobo de la manada en el color de aviso, con halo) en el lugar
-- del llamado, LLAMADO_DURA segundos. Clic: la flecha te lleva.
---------------------------------------------------------------------------

local LLAMADOS = "manada.llamados"
local LLAMADO_DURA = 180
local llamados = {} -- quien -> { map, x, y, quien, que, at, hasta }
local firmaLlamados

function Mapa.Llamado(map, x, y, quien, que)
	if type(map) ~= "number" or type(x) ~= "number" or type(y) ~= "number" then return end
	quien = quien or "?"
	local ahora = U.Ahora()
	llamados[quien] = { map = map, x = x, y = y, quien = quien, que = que, at = ahora, hasta = ahora + LLAMADO_DURA }
	Mapa.PintarLlamados(true)
end

-- Para el banco: los llamados a la vista.
function Mapa.Llamados()
	local out = {}
	for _, l in pairs(llamados) do out[#out + 1] = l end
	return out
end

local function cuadroLlamado(l)
	return function(tip)
		local wr, wg, wb = themeRGB("warning")
		tip:SetText(L["%s pidió ayuda aquí"]:format(l.quien), wr, wg, wb)
		if l.que then tip:AddLine(L["Pide ayuda con %s."]:format(l.que), 1, 1, 1) end
		local hace = U.Hace(U.Ahora() - l.at)
		if hace then tip:AddLine(hace, 0.6, 0.6, 0.6) end
		tip:AddLine(L["Clic: la flecha te lleva aquí."], themeRGB("success"))
	end
end

function Mapa.PintarLlamados(forzar)
	local P = N.Pines
	if not (P and P.Capa) then return end
	local ahora = U.Ahora()
	local pins, firma = {}, {}
	local mini = N.Get(ID, "minimapa") and true or false
	local wr, wg, wb = themeRGB("warning")
	for quien, l in pairs(llamados) do
		if ahora >= l.hasta then
			llamados[quien] = nil
		else
			pins[#pins + 1] = {
				map = l.map, x = l.x, y = l.y,
				icon = media("ic-manada"), color = { wr, wg, wb, 1 }, backdrop = true, glow = true,
				ring = { wr, wg, wb, 0.9 },
				size = 16, minimapSize = 13, priority = 20,
				badge = corto(l.quien),
				tooltip = cuadroLlamado(l),
				onClick = function(button)
					if button ~= "LeftButton" and button ~= nil then return end
					local Nav = N.Viaje
					if Nav and Nav.Destino then
						Nav.Destino(l.map, l.x, l.y, l.quien)
						N.EmpezarRuta()
					end
				end,
			}
			firma[#firma + 1] = ("%s%d:%.1f:%.1f"):format(quien, l.map, l.x, l.y)
		end
	end
	table.sort(firma)
	firma = (mini and "m" or "-") .. table.concat(firma, "|")
	-- 1.5.6: forzar con la capa vacía y sin cambios no vuelve a publicarla (antes, cada limpieza).
	if (forzar and #pins > 0) or firma ~= firmaLlamados then
		firmaLlamados = firma
		pcall(P.Capa, LLAMADOS, pins, { world = true, minimap = mini, edge = false })
	end
	pcall(P.Visible, LLAMADOS, N.Get(ID, "llamados") ~= false)
end

-- Rehace los pines si algo cambió (o con `forzar`).
function Mapa.Refrescar(forzar)
	local P = N.Pines
	if not (P and P.Capa) then return end
	Mapa.PintarLlamados(forzar) -- 1.2.7 (barato: solo si cambió o caducó)
	local G = M.Gente
	local sigue = M.Seguir.Actual()
	local ahora = U.Ahora()
	-- Las posiciones envejecen solas: se redibuja al menos cada 20 s.
	if not forzar and hecho == G.version and sigHecho == (sigue and sigue.clave) and ahora - ultimoDibujo < 20 then return end
	hecho, sigHecho, ultimoDibujo = G.version, sigue and sigue.clave, ahora
	local I = M.Insignias
	local huella = media("ic-huella")
	local porCapa = { grupo = {}, manada = {} }
	for _, p in ipairs(G.ParaElMapa()) do
		local f, capa = p.fila, p.capa
		local alfa = (capa ~= "grupo" and (f.recordado or (f.edad and f.edad > G.VIEJA))) and 0.55 or 1
		local seguido = sigue and sigue.clave == f.clave
		local ins = I.DeFila(f)
		local lista = porCapa[capa]
		local pin = {
			map = f.map, x = f.x, y = f.y,
			badge = corto(f.nombre),
			state = seguido and "focus" or nil,
			glow = seguido or nil,
			tooltip = cuadro(f, capa),
			onClick = function(button)
				if button == "LeftButton" or button == nil then M.Seguir.A(f) end
			end,
			alfaInsignia = ins,
		}
		local base
		if capa == "grupo" then
			local r, g, b = U.ColorClase(f.clase)
			pin.icon, pin.color = "map:pin-small", { r, g, b, alfa }
			pin.size, pin.minimapSize = 15, 13
			base = 2
		else
			-- La huella de quien anda en manada: más chica que tu grupo.
			local r, g, b = colorHuella(f.clase)
			pin.icon, pin.color, pin.backdrop = huella, { r, g, b, alfa }, true
			pin.size, pin.minimapSize = seguido and 13 or 11, 10
			base = 1
		end
		-- Una insignia: el aro de su rango y encima de los demás.
		if ins then
			local ir, ig, ib = I.Color(ins)
			pin.ring = { ir, ig, ib, 0.95 * alfa }
			base = base + (ins == "alfa" and 2 or 1)
		end
		pin.priority = seguido and 10 or base
		lista[#lista + 1] = pin
	end
	local mini = N.Get(ID, "minimapa") and true or false
	for _, capa in ipairs(ORDEN) do
		local c = CAPAS[capa]
		-- Solo se rehace la capa que cambió (el mapa abierto no parpadea).
		local firma = { mini and "m" or "-" }
		for i, pin in ipairs(porCapa[capa]) do
			firma[i + 1] = ("%s%d:%.1f:%.1f:%s:%s:%s"):format(tostring(pin.badge), pin.map, pin.x, pin.y, tostring(pin.color[4]),
				pin.glow and "g" or "", pin.alfaInsignia or "")
		end
		firma = table.concat(firma, "|")
		if (forzar and #porCapa[capa] > 0) or c.firma ~= firma then
			c.firma = firma
			pcall(P.Capa, c.id, porCapa[capa], { world = true, minimap = mini, edge = false })
		end
		pcall(P.Visible, c.id, capaActiva(capa))
	end
end

-- Un ajuste de capa cambió: se ve o se esconde ya.
function Mapa.AlCambiarAjustes()
	local P = N.Pines
	if P and P.Visible then
		for _, capa in ipairs(ORDEN) do pcall(P.Visible, CAPAS[capa].id, capaActiva(capa)) end
	end
	Mapa.Refrescar(true)
	Mapa.AvisarMundo()
end

---------------------------------------------------------------------------
-- Alfa_Mundo: un solo control de capas para todo el mapa
---------------------------------------------------------------------------

local function mundo()
	local AM = _G and rawget(_G, "AlfaMundo")
	return type(AM) == "table" and AM or nil
end

local registradas = false
function Mapa.RegistrarEnMundo()
	if registradas then return true end
	local AM = mundo()
	if not (AM and type(AM.RegistrarCapa) == "function") then return false end
	registradas = true
	for _, capa in ipairs(ORDEN) do
		local c = CAPAS[capa]
		pcall(AM.RegistrarCapa, {
			id = c.id, grupo = L["La Jauría"], nombre = L[c.nombre], icono = media(c.icono),
			activa = capaActiva(capa),
			alCambiar = function(activa)
				if (N.Get(ID, c.ajuste) and true or false) ~= (activa and true or false) then
					N.Set(ID, c.ajuste, activa and true or false)
				end
			end,
		})
	end
	return true
end

-- Cuando una capa cambia desde esta página, se le dice a Alfa_Mundo (si
-- ofrece cómo: AlfaMundo.ActivarCapa(id, activa)).
function Mapa.AvisarMundo()
	local AM = mundo()
	if not (registradas and AM and type(AM.ActivarCapa) == "function") then return end
	for _, capa in ipairs(ORDEN) do pcall(AM.ActivarCapa, CAPAS[capa].id, capaActiva(capa)) end
end

Mapa.RegistrarEnMundo()
