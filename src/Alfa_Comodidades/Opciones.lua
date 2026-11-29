-- Alfa - Comodidades: los ajustes de las comodidades de la guía y la API para los demás (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Los interruptores de siempre («qol.*»). Mientras el motor siga cargado, su
-- página ya los tiene: aquí solo se registran los que ninguna página trae
-- (se mira al entrar, en AlfaBase.Paginas), así nunca salen dos veces.
--
-- AlfaComodidades (además de lo de Calidad.lua):
--   .Experiencia() -> datos | nil      .ReiniciarExperiencia()    .Descanso() -> { texto, ... }
--   .ConsejoMuerte() -> consejo | nil  (Fantasma.lua: el de «¿Cuerpo o ángel?»)
--   .Vuelo() -> casilla | nil, nombre  (el destino marcado en el mapa de vuelo abierto)
--   .Oferta() -> { id, link, slot, pct } | nil ; .Ponerla() ; .NoEsta() ; .Cerrar()
--   .LineaEquipo(enlace) -> izq, der, r, g, b | nil
--   .MejorRecompensa() -> indice, "upgrade" | "value" | nil, "esperar"
--   .FuenteRaros(nombre, fn)           fn() -> { nombre de raro, ... } para el botón de raros
--   .Botones()                         { item, piedra, blanco, raro, tecla } (los marcos)
--   .TeclaDe(boton) -> texto           su tecla en corto («F», «cM4»; "" sin tecla)
--   .Reponer: Cantidad, PonerCantidad, CantidadObjeto, PonerCantidadObjeto
--   .BitacoraLlena() -> bool           (Misiones.lua: no aceptar con la bitácora llena; avisa una vez)

local ADDON, M = ...
local N, L = M.N, M.L
local Ca = M.Calidad

local type, ipairs, pairs, pcall, rawget = type, ipairs, pairs, pcall, rawget

local Op = {}
M.Opciones = Op

local function apagado(clave) return function() return not Ca.On(clave) end end

local function iconos()
	local l = {}
	for i = 1, 8 do
		l[i] = { value = tostring(i), label = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. i .. ":0|t " .. (rawget(_G, "RAID_TARGET_" .. i) or i) }
	end
	l[9] = { value = "cycle", label = L["Uno nuevo en cada clic"] }
	return l
end

local function deslizadorReponer(tipo, etiqueta, paso, ayuda)
	local Co = M.Compras
	return { kind = "slider", label = etiqueta, min = 0, max = Co.LIMITES[tipo], step = paso,
		format = function(v) return v > 0 and tostring(math.floor(v + 0.5)) or L["No"] end,
		get = function() return Co.Cantidad(tipo) end, set = function(v) Co.PonerCantidad(tipo, v) end,
		disabled = apagado("restock"), help = ayuda }
end

-- { page, key, tab, section, controls }
function Op.Secciones()
	local Bt = M.Botones
	return {
		{ "questing", L["Botones"], L["Botones de acción"], {
			{ kind = "toggle", key = "qol.itemButton", label = L["Botón del objeto de misión"],
				help = L["Un botón con el objeto que pide el paso, con su cuenta, su recarga y si estás a su alcance. Puedes ponerle tecla."] },
			{ kind = "toggle", key = "qol.targetButton", label = L["Botón para apuntar"],
				help = L["Apunta a los bichos del paso por su nombre o, si no hay, a sus PNJ. Cada clic pasa al siguiente nombre. Puedes ponerle tecla."] },
			{ kind = "toggle", key = "qol.targetPlate", label = L["Ver a quién apunta"], child = true, disabled = apagado("targetButton"),
				help = L["El nombre junto al botón, del color de lo que es: verde un PNJ, rojo un bicho."] },
			{ kind = "toggle", key = "qol.targetAnnounce", label = L["Decir los nombres en el chat"], child = true, disabled = apagado("targetButton"),
				help = L["Cuando cambian los nombres del botón, una línea en tu chat. Solo tú la ves."] },
			{ kind = "toggle", key = "qol.rareButton", label = L["Botón de raros"],
				help = L["Un botón que apunta al raro que Alfa vio cerca, hasta que muere o se aleja. Puedes ponerle tecla."] },
			{ kind = "toggle", key = "qol.hearthButton", label = L["Botón de la piedra de hogar"],
				help = L["Tu piedra de hogar mientras la guía dice volver con ella. Puedes ponerle tecla."] },
			{ kind = "toggle", key = "qol.markTarget", label = L["Marcar a quien apuntan"],
				help = L["El botón para apuntar y la tecla del paso le ponen un ícono de banda. En un grupo que no diriges, solo a quien no tiene uno."] },
			{ kind = "toggle", key = "qol.pingTarget", label = L["Señalar a quien apuntan"],
				help = L["Le hacen una señal para que tu grupo lo vea. Nunca en una banda en la que no mandas."] },
			{ kind = "dropdown", key = "qol.markMob", label = L["Ícono en los bichos"], choices = iconos, disabled = apagado("markTarget") },
			{ kind = "dropdown", key = "qol.markNpc", label = L["Ícono en los PNJ"], choices = iconos, disabled = apagado("markTarget") },
			{ kind = "slider", key = "qol.buttonScale", label = L["Tamaño de los botones"], min = 0.6, max = 1.6, step = 0.05,
				format = function(v) return math.floor(v * 100 + 0.5) .. " %" end, help = L["Arrastra uno para moverlos todos."] },
			{ kind = "dropdown", key = "qol.buttonTextSide", label = L["Dónde va el nombre"],
				choices = { { value = "right", label = L["Derecha"] }, { value = "left", label = L["Izquierda"] }, { value = "above", label = L["Arriba"] }, { value = "below", label = L["Abajo"] } } },
			{ kind = "button", icon = "reset", button = L["Restablecer"], label = L["Los botones a su lugar"],
				help = L["Vuelven a su lugar de siempre."], onClick = function() if Bt then Bt.Restablecer() end end },
		} },
		{ "questing", L["Recompensas y equipo"], L["Recompensas de misión"], {
			{ kind = "toggle", key = "qol.rewardHighlight", label = L["Marcar las recompensas"],
				help = L["Una flecha verde en cada mejora, un marco en la que conviene y una moneda en la que más vale al venderla."] },
			{ kind = "toggle", key = "qol.rewardAutoPick", label = L["Tomar la mejor recompensa"],
				help = L["La elige por ti al entregar. Mantén Mayús para elegir tú."] },
			{ kind = "toggle", key = "qol.rewardEquip", label = L["Ponerme las recompensas que son mejora"],
				help = L["Lo que te da una entrega y es mejor que lo tuyo se pone en cuanto llega a tus bolsas, fuera de combate. Mayús al entregar: nada."] },
			{ kind = "toggle", key = "qol.wearOffer", label = L["Ofrecerme piezas mejores"],
				help = L["Si una pieza de botín o de un comerciante es mejor, Alfa te la ofrece. Nada se pone sin tu clic."] },
		} },
		{ "comodidades", L["Viajes"], L["Maestros de vuelo"], {
			{ kind = "toggle", key = "qol.flightAutoOpen", label = L["Abrir el mapa de vuelo"], help = L["Al hablar con un maestro de vuelo se abre el mapa. Mayús: la charla."] },
			{ kind = "toggle", key = "qol.flightHighlight", label = L["Marcar el destino de la ruta"], help = L["Marca en el mapa adonde vuela la ruta. El vuelo lo eliges tú."] },
			{ kind = "toggle", key = "qol.flightAutoTake", label = L["Tomar el vuelo marcado"], child = true, disabled = apagado("flightHighlight"),
				help = L["Al abrirse el mapa, vuela al destino marcado. Mayús al hablar: eliges tú."] },
		} },
		{ "comodidades", L["Viajes"], L["Piedra de hogar"], {
			{ kind = "toggle", key = "qol.autoBind", label = L["Vincular la piedra en la posada de la guía"],
				help = L["Cuando el paso pide tu hogar y hablas con su posadero, tu piedra queda ahí. Nunca en otra posada. Mayús: nada."] },
		} },
		{ "comodidades", L["Viajes"], L["Al morir"], {
			{ kind = "toggle", key = "qol.deathHelper", label = L["¿Cuerpo o ángel?"],
				help = L["Como fantasma, la flecha te lleva a lo más rápido: tu cuerpo o el Espíritu sanador más cercano."] },
		} },
		{ "comodidades", L["Misiones"], L["Charla"], {
			{ kind = "toggle", key = "qol.skipGossip", label = L["Saltar la charla de una sola opción"],
				help = L["Elige la única opción de un PNJ sin misiones. Mayús para leerla."] },
			{ kind = "toggle", key = "qol.stepGossip", label = L["Elegir lo que pide el paso"],
				help = L["Con el PNJ del paso, elige la opción que dice la guía o abre lo que vende o lo que enseña. Mayús: eliges tú."] },
		} },
		{ "comodidades", L["Comerciantes"], L["Comprar"], {
			{ kind = "toggle", key = "qol.buyGoals", label = L["Comprar lo que pide la guía"],
				help = L["Si el paso pide comprar algo y este comerciante lo vende, lo compra después de vender y reparar. Lo opcional y lo que pase de 50 de oro lo dejas tú. Mayús: nada."] },
			{ kind = "toggle", key = "qol.restock", label = L["Botón para reponer"],
				help = L["Bajo la ventana del comerciante, un botón que repone hasta las cantidades de abajo (de este personaje). Nada se compra sin tu clic."] },
			deslizadorReponer("drink", L["Bebida"], 5, L["Cuánta bebida llevar. Se compra la mejor para tu nivel."]),
			deslizadorReponer("food", L["Comida"], 5, L["Cuánta comida llevar. Se compra la mejor para tu nivel."]),
			deslizadorReponer("ammo", L["Munición"], 100, L["Cuántas flechas o balas para el arco, la ballesta o el arma que llevas."]),
		} },
		{ "comodidades", L["Experiencia"], L["Experiencia"], {
			{ kind = "toggle", key = "qol.xpTracker", label = L["Cuenta de experiencia"], help = L["XP por hora, cuánto falta para subir y lo que te tomó cada nivel (/alfa xp)."] },
			{ kind = "toggle", key = "qol.xpTargetMark", label = L["La meta de la guía en la barra"], help = L["Una rayita en tu barra de experiencia con el nivel que quiere la guía."] },
			{ kind = "toggle", key = "qol.boostedRest", label = L["Descanso de la fogata"], help = L["Cuánto te queda de Descanso reforzado y la recarga del saco de dormir."] },
			{ kind = "button", icon = "reset", button = L["Reiniciar"], label = L["Empezar la sesión de cero"],
				onClick = function() if M.Experiencia then M.Experiencia.Reiniciar() end end },
		} },
	}
end

local NOMBRE = { questing = "Questing", comodidades = "Comodidades" }

-- Lo que ya registró alguien (la página del motor, mientras siga).
local function yaEstan()
	local B = rawget(_G, "AlfaBase")
	local hay = {}
	for _, spec in ipairs(type(B) == "table" and B.Paginas and B.Paginas() or {}) do
		for _, c in ipairs(type(spec.controls) == "table" and spec.controls or {}) do
			if type(c) == "table" and type(c.key) == "string" then hay[c.key] = true end
		end
	end
	return hay
end

Op.registradas = {}
function Op.Registrar()
	local hay = yaEstan()
	for _, s in ipairs(Op.Secciones()) do
		local controles = {}
		for _, c in ipairs(s[4]) do
			local propio = c.kind == "slider" and c.key == nil
			local mia = c.key and Ca.PROPIAS[c.key:sub(5)] or c.key == "qol.xpTracker" or propio or c.kind == "button"
			if mia and not (c.key and hay[c.key]) and not (propio and hay["qol.restock"]) then controles[#controles + 1] = c end
		end
		-- Una sección con solo botones (sin ningún ajuste nuestro) no se registra.
		local alguno = false
		for _, c in ipairs(controles) do if c.kind ~= "button" then alguno = true end end
		if alguno then
			local spec = { page = NOMBRE[s[1]], key = s[1], tab = s[2], section = s[3], controls = controles }
			local ok = N.Pagina(spec)
			if ok then Op.registradas[#Op.registradas + 1] = spec end
		end
	end
end
N.AlConectar(function() N.LlamarProtegido(Op.Registrar) end)

---------------------------------------------------------------------------
-- La API para los demás módulos (sin pasar por el motor)
---------------------------------------------------------------------------
local C = AlfaComodidades
C.Experiencia = function() return M.Experiencia.Datos() end
C.ReiniciarExperiencia = function() M.Experiencia.Reiniciar() end
C.Descanso = function() return M.Experiencia.Descanso() end
C.ConsejoMuerte = function() return M.Fantasma.Consejo() end
C.Vuelo = function()
	local MV = M.MapaVuelo
	local s = MV.Marcado()
	if not s then return nil end
	local n = rawget(_G, "TaxiNodeName")
	return s, type(n) == "function" and N.Leer(n(s)) or nil
end
C.Oferta = function() return M.Mejoras.Oferta() end
C.Ponerla = function() M.Mejoras.Ponerla() end
C.NoEsta = function() M.Mejoras.NoEsta() end
C.Cerrar = function() M.Mejoras.Cerrar() end
C.LineaEquipo = function(enlace) return M.Mejoras.Linea(enlace) end
C.FlechaEquipo = function(enlace) return M.Mejoras.Flecha(enlace) end
C.FuenteRaros = function(nombre, fn) M.Botones.FuenteRaros(nombre, fn) end
C.Botones = function()
	local Bt = M.Botones
	return { item = Bt.item, piedra = Bt.piedra, blanco = Bt.blanco, raro = Bt.raro, tecla = Bt.tecla }
end
C.ObjetoDelPaso = function() return M.Botones.Objeto() end
C.TeclaDe = function(b) return M.Botones.TeclaDe(b) end
C.Reponer = {
	Cantidad = function(t) return M.Compras.Cantidad(t) end, PonerCantidad = function(t, n) M.Compras.PonerCantidad(t, n) end,
	CantidadObjeto = function(id) return M.Compras.CantidadObjeto(id) end, PonerCantidadObjeto = function(id, n) M.Compras.PonerCantidadObjeto(id, n) end,
}
