-- Alfa - Comodidades: los ajustes de las comodidades de la guía y la API para los demás (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Los interruptores de siempre («qol.*»). Mientras el motor siga cargado, su
-- página ya los tiene: aquí solo se registran los que ninguna página trae
-- (se mira al entrar, en AlfaBase.Paginas), así nunca salen dos veces.
--
-- 1.5.6 (L6): menos pestañas en Comodidades. Antes eran nueve de aquí (Viajes,
-- Misiones, Bolsas, Entrenadores, Al nadar, Comerciantes, Social, Pantalla,
-- Experiencia), varias con uno o dos ajustes; ahora cinco: Comerciantes y
-- bolsas · Misiones · Viajes · Social · Pantalla.
-- 1.5.6 (B11): las líneas de los globos que no salían en ninguna página
-- (qol.quest*, lookup.*, gear.*): Op.Registrar dejaba pasar solo las claves de
-- Ca.PROPIAS; ahora toda clave con valor de fábrica que ninguna página trae.
-- Los consejos de equipo (gear.*) van en Misiones > Recompensas y equipo.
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
local function apagadoAjuste(ruta) return function() return N.Ajuste(ruta) == false end end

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
			{ kind = "toggle", key = "qol.buttonDock", label = L["Dentro del recuadro de tu guía"],
				help = L["Apuntar, usar el objeto y lo que empieza una misión van en el recuadro, en la línea «Ahora», y se guardan con él (su tecla sigue sirviendo). Apagado, sueltos en la pantalla."] },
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
			{ kind = "toggle", key = "qol.questLoot", label = L["Lo que empieza una misión"], child = true, disabled = apagado("itemButton"),
				help = L["Si llevas un objeto que empieza una misión que puedes tomar, sale en el botón del objeto, brillando, mientras el paso no pida otro."] },
			{ kind = "toggle", key = "qol.stepInteract", label = L["La tecla del paso habla y despoja"],
				help = L["Con un PNJ del paso o el cadáver de uno de sus bichos, la tecla del paso interactúa; con su ventana de misión, la acepta o la entrega. Usa tu tecla de «Interactuar con el blanco»."] },
			{ kind = "toggle", key = "qol.bagGlow", label = L["Que brille en tus bolsas lo que pide el paso"],
				help = L["El objeto que pide el paso brilla en las bolsas de Alfa."] },
			{ kind = "toggle", key = "qol.hearthButton", label = L["Botón de la piedra de hogar"],
				help = L["Tu piedra de hogar mientras la guía dice volver con ella. Puedes ponerle tecla."] },
			{ kind = "toggle", key = "qol.healButton", label = L["Botón para curarte"],
				help = L["La mejor poción de vida o venda que llevas, junto a los botones del paso. En pelea se usa con un clic o su tecla; no se arma durante la pelea. Si no llevas nada, no se ve."] },
			{ kind = "toggle", key = "qol.readyButton", label = L["Botón de comida y filo"],
				help = L["Fuera de pelea, lo que llevas y no traes puesto: comida que da un beneficio, y piedra, contrapeso, aceite o veneno para tu arma. Un clic por cosa. Si no llevas nada que te sirva, no se ve."] },
			{ kind = "toggle", key = "qol.markTarget", label = L["Marcar a quien apuntan"],
				help = L["El botón para apuntar y la tecla del paso le ponen un ícono de banda. En un grupo que no diriges, solo a quien no tiene uno."] },
			{ kind = "toggle", key = "qol.pingTarget", label = L["Señalar a quien apuntan"],
				help = L["Le hacen una señal para que tu grupo lo vea. Nunca en una banda en la que no mandas."] },
			{ kind = "dropdown", key = "qol.markMob", label = L["Ícono en los bichos"], choices = iconos, disabled = apagado("markTarget") },
			{ kind = "dropdown", key = "qol.markNpc", label = L["Ícono en los PNJ"], choices = iconos, disabled = apagado("markTarget") },
			{ kind = "slider", key = "qol.buttonScale", label = L["Tamaño de los botones"], min = 0.6, max = 1.6, step = 0.05,
				format = function(v) return math.floor(v * 100 + 0.5) .. " %" end, help = L["Cuando van sueltos. Arrastra uno para moverlos todos."] },
			{ kind = "dropdown", key = "qol.buttonTextSide", label = L["Dónde va el nombre"],
				choices = { { value = "right", label = L["Derecha"] }, { value = "left", label = L["Izquierda"] }, { value = "above", label = L["Arriba"] }, { value = "below", label = L["Abajo"] } } },
			{ kind = "button", icon = "reset", button = L["Restablecer"], label = L["Los botones a su lugar"],
				help = L["Vuelven a su lugar de siempre."], onClick = function() if Bt then Bt.Restablecer() end end },
		} },
		-- 1.5.6 (B11): las líneas de equipo de los globos y las bolsas (Alfa_Builds/Puntaje.lua,
		-- Mejoras.lua, Rutas/Recompensa.lua) no tenían página desde la 1.5.0.
		{ "questing", L["Recompensas y equipo"], L["Consejos de equipo"], {
			{ kind = "toggle", key = "gear.enabled", label = L["Consejos de equipo"],
				help = L["Alfa compara cada pieza con la tuya según tu clase y tu rama. Apagado, nada de lo de abajo."],
				search = "gear advice, upgrade, item comparison, equipo, mejora" },
			{ kind = "toggle", key = "gear.tooltip", label = L["Mejora en el globo"], child = true, disabled = apagadoAjuste("gear.enabled"),
				help = L["En el globo de cada objeto: «+12 % · Cabeza» si te sirve más que lo tuyo, o por qué no te sirve."] },
			{ kind = "toggle", key = "gear.bagArrows", label = L["Flecha verde en tus bolsas"], child = true, disabled = apagadoAjuste("gear.enabled"),
				help = L["Una flecha verde en lo que es mejora para ti."] },
			{ kind = "toggle", key = "gear.pickTooltip", label = L["«La mejor elección» en las recompensas"], child = true, disabled = apagadoAjuste("gear.enabled"),
				help = L["En una misión con recompensas a elegir, marca la que más te sirve."] },
			{ kind = "toggle", key = "gear.rewards", label = L["La recompensa que conviene, en la guía"], child = true, disabled = apagadoAjuste("gear.enabled"),
				help = L["La guía te dice qué recompensa tomar al entregar."] },
			{ kind = "toggle", key = "gear.useBags", label = L["Comparar también con lo de tus bolsas"], child = true, disabled = apagadoAjuste("gear.enabled"),
				help = L["Una pieza mejor que ya llevas en las bolsas cuenta como tuya."] },
			{ kind = "slider", key = "gear.minUpgrade", label = L["Mejora mínima"], min = 0, max = 10, step = 1, child = true,
				disabled = apagadoAjuste("gear.enabled"), format = function(v) return math.floor(v + 0.5) .. " %" end,
				help = L["Lo que gana menos que esto no se marca como mejora."] },
			{ kind = "toggle", key = "gear.hideForPawn", label = L["Con Pawn, sus flechas"], child = true, disabled = apagadoAjuste("gear.enabled"),
				help = L["Si usas Pawn, las flechas de tus bolsas las pone él y Alfa no."] },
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
		{ "comodidades", L["Viajes"], L["En vuelo"], {
			{ kind = "toggle", key = "maps.flightTimer", label = L["Cronómetro de vuelo"],
				help = L["Mientras vuelas, de dónde a dónde vas, cuánto falta y cuánto dura todo el vuelo. Arrástralo para moverlo."] },
		} },
		{ "comodidades", L["Viajes"], L["Equitación"], {
			{ kind = "toggle", key = "qol.ridingReminder", label = L["Recordar la equitación"],
				help = L["Al nivel 40 y al 60, dónde está tu instructor de equitación y cuánto cuesta. Una vez por personaje."] },
		} },
		{ "comodidades", L["Viajes"], L["Piedra de hogar"], {
			{ kind = "toggle", key = "qol.autoBind", label = L["Vincular la piedra en la posada de la guía"],
				help = L["Cuando el paso pide tu hogar y hablas con su posadero, tu piedra queda ahí. Nunca en otra posada. Mayús: nada."] },
		} },
		{ "comodidades", L["Viajes"], L["Al morir"], {
			{ kind = "toggle", key = "qol.deathHelper", label = L["¿Cuerpo o ángel?"],
				help = L["Como fantasma, la flecha te lleva a lo más rápido: tu cuerpo o el Espíritu sanador más cercano."] },
		} },
		{ "comodidades", L["Viajes"], L["Aire"], {
			{ kind = "toggle", key = "qol.breathWarning", label = L["Avisar cuando se acaba el aire"],
				help = L["Un borde rojo, un sonido y el parpadeo del juego cuando te quedan 10 y 4 segundos de aire."] },
		} },
		{ "comodidades", L["Misiones"], L["Charla"], {
			{ kind = "toggle", key = "qol.skipGossip", label = L["Saltar la charla de una sola opción"],
				help = L["Elige la única opción de un PNJ sin misiones. Mayús para leerla."] },
			{ kind = "toggle", key = "qol.stepGossip", label = L["Elegir lo que pide el paso"],
				help = L["Con el PNJ del paso, elige la opción que dice la guía o abre lo que vende o lo que enseña. Mayús: eliges tú."] },
		} },
		{ "comodidades", L["Misiones"], L["Mazmorras"], {
			{ kind = "toggle", key = "qol.instanceTrack", label = L["En una mazmorra, solo sus misiones"],
				help = L["Dentro de una mazmorra o banda, la lista de misiones que sigues se queda con las de ahí. Al salir vuelve la de antes."] },
		} },
		-- 1.5.7 (P1): un solo umbral, el del aviso de Bolsas (bolsas.avisoLibres; adiós qol.bagsLow).
		{ "comodidades", L["Comerciantes y bolsas"], L["Casi llenas"], {
			{ kind = "toggle", key = "qol.bagSpace", label = L["Botón para hacer lugar"],
				help = L["Cuando Bolsas te avisa que se están llenando, un botón con lo mismo que nombra el aviso para tirarlo con dos clics. Puedes ponerle tecla."],
				search = "bag space, make room, destroy, hacer lugar, tirar, bolsas llenas" },
		} },
		{ "comodidades", L["Pantalla"], L["Hechizos"], {
			{ kind = "toggle", key = "qol.levelUpSpells", label = L["Hechizos nuevos al subir"],
				help = L["Al subir de nivel, lo que tu instructor de clase tiene para ti (cuando Alfa ya lo conoce)."] },
			{ kind = "toggle", key = "qol.oldRanks", label = L["Rangos viejos en tus barras"],
				help = L["Te dice si un botón de tus barras tiene un rango viejo y lo cambia por el nuevo con un clic."] },
		} },
		{ "comodidades", L["Comerciantes y bolsas"], L["Comprar"], {
			{ kind = "toggle", key = "qol.buyGoals", label = L["Comprar lo que pide la guía"],
				help = L["Si el paso pide comprar algo y este comerciante lo vende, lo compra después de vender y reparar. Lo opcional y lo que pase de 50 de oro lo dejas tú. Mayús: nada."] },
			{ kind = "toggle", key = "qol.restock", label = L["Botón para reponer"],
				help = L["Bajo la ventana del comerciante, un solo botón que repone hasta las cantidades de abajo y lo de «Siempre a la mano» de Comercio (de este personaje). Nada se compra sin tu clic."] },
			deslizadorReponer("drink", L["Bebida"], 5, L["Cuánta bebida llevar. Se compra la mejor para tu nivel."]),
			deslizadorReponer("food", L["Comida"], 5, L["Cuánta comida llevar. Se compra la mejor para tu nivel."]),
			deslizadorReponer("ammo", L["Munición"], 100, L["Cuántas flechas o balas para el arco, la ballesta o el arma que llevas."]),
		} },
		-- 1.5.0, oleada 3 (A): las comodidades de Calidad.lua que tenían su fila en la página del motor.
		{ "comodidades", L["Comerciantes y bolsas"], L["Vender y reparar"], {
			{ kind = "toggle", key = "qol.sellJunk", label = L["Vender lo gris"],
				help = L["Al hablar con un comerciante, vende solo lo gris de tus bolsas (lo que marcaste para guardar se queda). Mayús al hablar: esa vez no vende."],
				search = "sell junk, grey, gray, vendor, vender, basura" },
			{ kind = "toggle", key = "qol.autoRepair", label = L["Reparar solo"],
				help = L["Al hablar con un comerciante que repara, deja tu equipo como nuevo."], search = "repair, reparar, durability" },
			{ kind = "toggle", key = "qol.repairGuild", label = L["Con el dinero de la hermandad"], child = true, disabled = apagado("autoRepair"),
				help = L["Si tu hermandad te deja, la reparación sale de su banco; si no, de tu bolsa."] },
			{ kind = "toggle", key = "qol.itemMarks", label = L["Marcas en tus bolsas"],
				help = L["Una marquita en lo que se vende solo y en lo que marcaste para guardar."] },
		} },
		{ "comodidades", L["Misiones"], L["Misiones más rápidas"], {
			{ kind = "toggle", key = "qol.instantQuestText", label = L["Texto de misión al instante"],
				help = L["El texto de las misiones sale completo de una vez, sin escribirse letra por letra."] },
			{ kind = "toggle", key = "qol.fastLoot", label = L["Botín rápido"],
				help = L["Recoge todo el botín en cuanto abres el cuerpo, sin esperar a la ventana."], search = "fast loot, auto loot, botin" },
		} },
		{ "comodidades", L["Social"], L["Peticiones"], {
			{ kind = "toggle", key = "qol.acceptPartyFriends", label = L["Aceptar grupos de amigos y hermandad"],
				help = L["Una invitación a grupo de un amigo o de alguien de tu hermandad se acepta sola."] },
			{ kind = "toggle", key = "qol.acceptSummon", label = L["Aceptar invocaciones"],
				help = L["Una invocación se acepta sola, fuera de combate."] },
			{ kind = "toggle", key = "qol.acceptResurrect", label = L["Aceptar resurrecciones"],
				help = L["Si alguien te revive, se acepta solo (fuera de combate)."] },
			{ kind = "toggle", key = "qol.autoReleasePvP", label = L["Liberar el espíritu en campos de batalla"],
				help = L["Al morir en un campo de batalla, tu espíritu vuelve solo al cementerio."] },
		} },
		{ "comodidades", L["Social"], L["Bloquear"], {
			{ kind = "toggle", key = "qol.declineDuels", label = L["Rechazar duelos"], help = L["Los retos a duelo se rechazan solos."] },
			{ kind = "toggle", key = "qol.declineGuildInvites", label = L["Rechazar invitaciones de hermandad"],
				help = L["Las invitaciones a una hermandad se rechazan solas."] },
			{ kind = "toggle", key = "qol.declinePartyStrangers", label = L["Rechazar grupos de desconocidos"],
				help = L["Una invitación a grupo de alguien que no es tu amigo ni de tu hermandad se rechaza sola."] },
		} },
		{ "comodidades", L["Pantalla"], L["Menos ruido"], {
			{ kind = "toggle", key = "qol.hideErrors", label = L["Ocultar los errores rojos"],
				help = L["Los avisos rojos del juego («No puedes hacer eso todavía») no salen en medio de la pantalla."] },
			{ kind = "toggle", key = "qol.hideQuestTracker", label = L["Ocultar el seguimiento de misiones del juego"],
				help = L["El de Alfa ya te dice lo que sigue; el del juego se esconde. En una mazmorra vuelve, con solo sus misiones, si el de Alfa no está a la vista."] },
		} },
		-- 1.5.0, oleada 3 (B3): lo que hacía la base de misiones del motor (MisionesDatos/Globo/Avisos/Nivel/Tiempo.lua)
		{ "comodidades", L["Misiones"], L["Tu registro a la mano"], {
			{ kind = "toggle", key = "qol.questDB", label = L["Usar lo que pide tu registro"],
				help = L["Lo que tus misiones piden, para los globos y los avisos de abajo. Apagado, nada de esto."] },
			{ kind = "toggle", key = "qol.questTooltips", label = L["Tus misiones en los globos"], child = true, disabled = apagado("questDB"),
				help = L["En el bicho, el objeto o lo que usas: la misión y lo que te falta («Matar Kobold 3/10»)."] },
			{ kind = "toggle", key = "qol.questLevels", label = L["Nivel antes del título"], child = true, disabled = apagado("questDB"),
				help = L["«[12]» antes de cada misión en la charla, el saludo y la misión abierta (el registro ya lo trae)."] },
			{ kind = "toggle", key = "qol.questSellWarning", label = L["¿Lo recompras?"], child = true, disabled = apagado("questDB"),
				help = L["Si vendes algo que una misión todavía pide, te ofrece recomprarlo. Nada se compra sin tu clic."] },
			{ kind = "toggle", key = "qol.questTimerAlerts", label = L["Avisos de las misiones con tiempo"],
				help = L["Una línea y un sonido a los 5 minutos, al minuto y si se acaba el tiempo."] },
			{ kind = "toggle", key = "ui.newInForever", label = L["Marcar lo nuevo de Forever"],
				help = L["Un ∞ pequeño tras las misiones que trajo Forever."] },
		} },
		{ "comodidades", L["Misiones"], L["De dónde sale"], {
			{ kind = "toggle", key = "lookup.tooltip", label = L["De dónde sale, en el globo"],
				help = L["Las una o dos mejores fuentes de un objeto para este personaje, con su zona o su probabilidad."] },
			{ kind = "toggle", key = "lookup.mounts", label = L["La montura de otros"],
				help = L["El nombre de la montura de otro jugador en su globo (/alfa montura)."] },
		} },
		{ "comodidades", L["Pantalla"], L["Experiencia"], {
			{ kind = "toggle", key = "qol.xpTracker", label = L["Cuenta de experiencia"], help = L["XP por hora, cuánto falta para subir y lo que te tomó cada nivel (/alfa xp)."] },
			{ kind = "toggle", key = "qol.xpTargetMark", label = L["La meta de la guía en la barra"], help = L["Una rayita en tu barra de experiencia con el nivel que quiere la guía."] },
			{ kind = "toggle", key = "qol.boostedRest", label = L["Descanso de la fogata"], help = L["Cuánto te queda de Descanso reforzado y la recarga del saco de dormir."] },
			-- 1.5.7 (P2): reinicia la única cuenta (N.Experiencia: la barra, /alfa xp, Hoy y Rutas) y lo dice.
			{ kind = "button", icon = "reset", button = L["Reiniciar"], label = L["Empezar la sesión de cero"],
				help = L["La experiencia por hora vuelve a contar desde ahora, en todo Alfa."],
				onClick = function() if M.Experiencia then M.Experiencia.Reiniciar(true) end end },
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
			-- 1.5.6 (B11): toda clave con valor de fábrica (antes solo las de
			-- Ca.PROPIAS: los globos de misiones, de dónde sale y el equipo se quedaban fuera).
			-- (las de otras páginas, como ui.*, no: su página llega después y saldrían dos veces)
			local suya = c.key and (c.key:sub(1, 4) == "qol." or c.key:sub(1, 7) == "lookup." or c.key:sub(1, 5) == "gear."
				or c.key == "maps.flightTimer")
			local mia = (suya and N.AjusteDeFabrica and N.AjusteDeFabrica(c.key) ~= nil) or propio or c.kind == "button"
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
-- 1.7.0: los botones del paso dentro del recuadro de tu guía (Rutas/Rastreador.lua).
-- 1.7.7 (R): razon = "pelea" si el recuadro se escondió solo por la pelea; Tenue, el recuadro atenuado; Estado,
-- dónde andan («dentro», «guardados», «quietos», «sueltos»); AhoraNo/Apartados/Volver, lo que empieza una misión.
C.Acoplar = function(marco, x, y, razon) return M.Botones.Acoplar(marco, x, y, razon) end
C.OfertaTecla = function() return M.Botones.OfertaTecla() end -- 1.8.2 (9)
C.PonerTecla = function(o) return M.Botones.PonerTecla(o) end
C.RespondioTecla = function(como) return M.Botones.RespondioTecla(como) end
C.BotonesTenue = function(si) M.Botones.Tenue(si) end
C.EstadoBotones = function() return M.Botones.Estado() end
C.EmpiezaAhoraNo = function() return M.Empieza.AhoraNo() end
C.EmpiezaApartados = function() return M.Empieza.Apartados() end
C.EmpiezaVolver = function() return M.Empieza.Volver() end
C.EmpiezaActual = function() return M.Empieza.Actual() end
C.Acciones = function() return M.Botones.Acciones() end
C.TeclaDe = function(b) return M.Botones.TeclaDe(b) end
C.Reponer = {
	Cantidad = function(t) return M.Compras.Cantidad(t) end, PonerCantidad = function(t, n) M.Compras.PonerCantidad(t, n) end,
	CantidadObjeto = function(id) return M.Compras.CantidadObjeto(id) end, PonerCantidadObjeto = function(id, n) M.Compras.PonerCantidadObjeto(id, n) end,
}
