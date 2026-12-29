-- Alfa - Bienvenida: la página "Estilo y sonido" en Ajustes (toxic3000 / La
-- Jauría). GPL-3.0.
--
-- Un Tablero del Kit:
--   1. tu estilo de ahora, con "Mi configuración" (el asistente, en su resumen);
--   2. los estilos para cambiar en un clic (y, salvo en Alfa y Clásico WoW,
--      el acento);
--   3. «¿Cuánto ruido?» (1.5.9: lo único a la vista; el aullido, los anuncios y
--      los tipos de aviso, cosa por cosa, con «Más»);
--   4. (1.3.0) para leer mejor (letra grande, colores para daltonismo,
--      «¿Qué es esto?»), la pantalla limpia y tus atajos (Teclas.lua);
--   5. la configuración, lo nuevo de la versión y "Reportar".
--   6. (1.7.9, 67) tus perfiles, los respaldos y los errores, plegados bajo «Copias, perfiles y errores» (con «Más»).

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ID = M.ID
local ESP = K.ESP

local format = string.format

local function estado()
	local e = K.DatosEstilo()
	return {
		icono = e and e.icono or "ic-apariencia", tono = "acento", sobre = L["Tu estilo"],
		titulo = K.NombreEstilo(K.Estilo()) or "",
		texto = e and L[e.texto] or nil,
		accion = { texto = L["Mi configuración"], icono = "ic-ajustes", alClic = function() M.Abrir("pedido", "asistente") end },
		-- La letra, su tamaño, los bordes y la flecha siguen en Ajustes > Apariencia (del motor).
		-- 1.3.6: el botón dice qué hay detrás y que es para quien quiere afinar.
		secundaria = { texto = L["Colores, letra y ventanas (avanzado)"], alClic = function() N.Abrir("appearance") end },
	}
end

-- 1.7.2: 19-38 ms (toda la página): en el cuadro que sigue al clic, y una sola vez.
local function rehacer() M.alCambiar() end

local function bloqueEstilos(ui, padre)
	local b = K.Pila(padre, { espacio = ESP.m })
	b.Seccion = b:Agregar(K.Seccion(b, L["Elige tu estilo"]))
	b.Selector = b:Agregar(K.SelectorEstilo(b, { min = 220, alCambiar = function() K.PorCuadro(rehacer) end }))
	b.SecAcento = b:Agregar(K.Seccion(b, L["Tu color de acento"]), { espacio = ESP.l })
	b.Acento = b:Agregar(K.SelectorAcento(b, {}), { espacio = ESP.s })
	function b:Refrescar()
		-- El acento se elige en Cristal y en los estilos de la casa con el suyo (1.3.0).
		local conAcento = K.EligeAcento()
		K.Mostrar(self.SecAcento, conAcento)
		K.Mostrar(self.Acento, conAcento)
		self.Selector:Leer()
		self.Acento:Leer()
	end
	return b
end

-- 1.9.1 (41): lo que de verdad se cambia, en 8 renglones (Toxic la abrió varias veces y no tocó ninguno de sus 31
-- botones). Los otros ajustes siguen aquí, por tema, detrás de «Más ajustes» (en esta sesión) o al llegar desde el buscador.
local function completa(si)
	if (M.masResto == true) == si then return end
	M.masResto = si
	M.alCambiar()
end

local function grupoCorto(padre)
	local g = K.GrupoAjustes(padre, {})
	local estilo = g:Fila({ titulo = L["Estilo de Alfa"], texto = "",
		control = function(fila)
			g.BotonEstilo = K.Boton(fila, L["Cambiar"], function()
				M.verEstilos = not M.verEstilos
				M.alCambiar()
			end, { tipo = "secundario", uso = "estilo.cambiar" })
			return g.BotonEstilo
		end })
	g:Fila({ titulo = L["Letra más grande"], texto = L["Todo el texto de Alfa, un poco más grande."],
		control = function(fila) return K.Interruptor(fila, { clave = "nucleo.letraGrande" }) end })
	g:Fila({ titulo = L["Cómo ves Alfa"], texto = L["Sencillo: todo el menú, con menos ajustes y menos avisos. Completo: todo a la vista."],
		control = function(fila) return K.Desplegable(fila, { opciones = M.OPCIONES_MODO(), clave = ID .. ".modo", ancho = 150 }) end })
	if N.FilaSonidos then N.FilaSonidos(g) end
	if rawget(_G, "AlfaLya") ~= nil and N.Ajuste("lya.mostrar") ~= nil then
		g:Fila({ titulo = L["Que Lya te acompañe"], texto = L["Apagada, descansa hasta que la llames."],
			control = function(fila) return K.Interruptor(fila, { clave = "lya.mostrar" }) end })
	end
	g:Fila({ titulo = L["Anuncios animados"], texto = L["Zonas, barcos, raros y mazmorras, en grande."],
		control = function(fila) return K.Interruptor(fila, { clave = ID .. ".anuncios" }) end })
	g:Fila({ titulo = L["Reportar un error, una mejora o un comentario"], texto = L["Le llega directo al desarrollador de Alfa."],
		control = function(fila) return K.Boton(fila, L["Reportar"], function() M.AbrirReporte() end, { tipo = "secundario" }) end })
	g:Fila({ titulo = L["Más ajustes"], texto = L["Los avisos, la letra, la pantalla, tus atajos, tus copias y la ayuda, por tema."],
		control = function(fila)
			g.BotonMas = K.Boton(fila, L["Ver"], function() completa(not M.masResto) end, { tipo = "secundario", uso = "resto.mas" })
			return g.BotonMas
		end })
	local refrescar = g.Refrescar
	function g:Refrescar()
		estilo.alfaDatos.texto = K.NombreEstilo(K.Estilo()) or ""
		self.BotonEstilo:SetTexto(M.verEstilos and L["Ocultar"] or L["Cambiar"])
		self.BotonMas:SetTexto(M.masResto and L["Ver menos"] or L["Ver"])
		refrescar(self)
	end
	return g
end

local function grupos(ui, padre)
	local corto = grupoCorto(padre)
	-- 1.5.9: a la vista queda solo «¿Cuánto ruido?»; lo demás, cosa por cosa, con «Más».
	local ruido = K.GrupoAjustes(padre, { titulo = L["Avisos y sonido"] })
	local sonido = K.GrupoAjustes(padre, { titulo = L["Sonido"] })
	-- 1.4.9 (U6): cuánto ruido hace Alfa, de un clic y con «Deshacer» (Perfiles.lua).
	local Pf = M.Perfiles
	if Pf and Pf.RUIDO then
		ruido:Fila({ titulo = L["¿Cuánto ruido?"],
			texto = L["Tranquilo (como viene): solo lo urgente, lo que pides y lo que es ahora o nunca. Normal: también los avisos de cada día. Todo: además los avisos al entrar y la plática de Lya. Lo puedes deshacer."],
			control = function(fila)
				local s = K.Segmentos(fila, { estilo = "segmentos", opciones = Pf.OpcionesRuido(), valor = Pf.RuidoActual(),
					alCambiar = function(v) N.FueraDeCombate("bienvenida.ruido", function() Pf.Ruido(v) end) end })
				-- Lo que tienes ahora (nada marcado si lo cambiaste cosa por cosa).
				function s:Leer() self:SetValor(Pf.RuidoActual()) end
				return s
			end })
	end
	-- Tras actualizar a la 1.5.9 (Alfa_Nucleo/Momentos.lua, migración 14): lo de antes, de un clic.
	local filaAntes = ruido:Fila({ titulo = L["Alfa ahora habla menos"], hija = true,
		texto = L["¿Lo quieres como lo tenías antes de actualizar?"],
		control = function(fila) return K.Boton(fila, L["Déjalo como estaba"], function()
			if N.DejarComoEstaba then N.DejarComoEstaba() end
			M.alCambiar()
		end, { tipo = "secundario" }) end })
	local botonMas
	ruido:Fila({ titulo = L["Cosa por cosa"],
		texto = L["El aullido, el lobo que te recibe, los anuncios de las zonas y qué partes de Alfa te avisan."],
		control = function(fila)
			botonMas = K.Boton(fila, L["Más"], function()
				M.masRuido = not M.masRuido
				M.alCambiar()
			end, { tipo = "secundario" })
			return botonMas
		end })
	local refrescarRuido = ruido.Refrescar
	function ruido:Refrescar()
		K.Mostrar(filaAntes, N.RuidoAntes ~= nil and N.RuidoAntes() ~= nil)
		botonMas:SetTexto(M.masRuido and L["Menos"] or L["Más"])
		refrescarRuido(self)
	end
	sonido:Fila({ titulo = L["Aullido al abrir Alfa"],
		texto = L["Un aullido de lobo, del propio juego, la primera vez que abres Alfa en cada sesión."],
		control = function(fila) return K.Interruptor(fila, { clave = ID .. ".aullido" }) end })
	sonido:Fila({ titulo = L["El lobo te recibe al entrar"],
		texto = L["La intro del lobo y la luna te da la bienvenida al entrar al juego. Un clic o Esc la saltan."],
		control = function(fila) return K.Interruptor(fila, { clave = ID .. ".introSiempre" }) end })
	-- 1.5.9: cada vez que entras, de fábrica.
	sonido:Fila({ titulo = L["Cuándo te recibe"], hija = true, activa = function() return N.Get(ID, "introSiempre") ~= false end,
		control = function(fila) return K.Desplegable(fila, { clave = ID .. ".introCada", ancho = 200, opciones = {
			{ valor = "dia", texto = L["Una vez al día"] }, { valor = "siempre", texto = L["Cada vez que entras"] } } }) end })
	-- (1.9.1, 41: «Anuncios animados» y «Sonidos de Alfa», arriba)
	-- 1.3.5: para equipos modestos (Alfa_Nucleo/Reloj.lua, N.Ligero). 2.0.0: Automático, Siempre o Nunca (Cuadros.lua).
	sonido:Fila({ titulo = L["Modo ligero"],
		texto = L["Lo que Alfa revisa en segundo plano va a la mitad de velocidad, Lya se anima más despacio y los anuncios salen como tarjeta. En «Automático» entra solo si tu juego va lento varios minutos (menos de unos 25 cuadros por segundo) y sale solo al recuperarse; un límite de cuadros que tú pusiste no cuenta."],
		control = function(fila) return K.Desplegable(fila, { clave = "nucleo.ligero", get = N.LigeroModo, set = N.PonerLigeroModo, ancho = 150, opciones = M.OPCIONES_LIGERO() }) end })
	sonido:Fila({ titulo = L["Escuchar el aullido"], texto = L["Suena ahora, aunque el aullido esté apagado."],
		control = function(fila) return K.Boton(fila, L["Escuchar"], function() M.Aullar(true) end, { tipo = "secundario", icono = "ic-lobo" }) end })
	-- 1.3.7: «Sonidos de Alfa» y No molestar (Alfa_Nucleo/Momentos.lua).
	if N.FilasMomentos then N.FilasMomentos(sonido, true) end
	-- 1.3.9 (67): el Centro de avisos (Momentos.lua): cada tipo con su interruptor y «Probar».
	local centro = N.GrupoCentroAvisos and N.GrupoCentroAvisos(padre) or nil

	-- 1.3.0: para leer mejor (Kit/Tokens.lua, Kit/Ayuda.lua).
	local leer = K.GrupoAjustes(padre, { titulo = L["Para leer mejor"] })
	-- 1.4.0 (66): alto contraste (Kit/Tokens.lua, un retoque del tema).
	leer:Fila({ titulo = L["Alto contraste"],
		texto = L["Texto blanco, fondos opacos y bordes marcados en todas las ventanas de Alfa, en cualquier estilo. Se suma a la letra grande y a los colores para daltonismo."],
		control = function(fila) return K.Interruptor(fila, { clave = "nucleo.altoContraste" }) end })
	leer:Fila({ titulo = L["Colores para daltonismo"],
		texto = L["Lo bueno en azul, los avisos en amarillo y el peligro en naranja, y los perjuicios con colores que se distinguen sin el rojo y el verde."],
		control = function(fila) return K.Interruptor(fila, { clave = "nucleo.daltonico" }) end })
	leer:Fila({ titulo = L["«¿Qué es esto?»"],
		texto = L["Deja esta tecla abajo y pasa el ratón por cualquier cosa de Alfa: te digo para qué sirve."],
		control = function(fila) return K.Desplegable(fila, { opciones = M.OPCIONES_AYUDA(), clave = "nucleo.ayudaTecla", ancho = 150 }) end })
	-- 1.3.8: la escala de las ventanas de Alfa (Kit/Estilos.lua).
	leer:Fila({ titulo = L["Tamaño de las ventanas de Alfa"],
		texto = L["Agranda o achica las ventanas de Alfa enteras, aparte de la escala del juego. La ventana principal de Alfa tiene la suya en Apariencia."],
		control = function(fila)
			local d = K.Deslizador(fila, { min = 0.8, max = 1.3, paso = 0.05, clave = "nucleo.escalaVentanas",
				formato = function(v) return ("%d %%"):format(math.floor((v or 1) * 100 + 0.5)) end })
			d.alfaAnchoFila = 220
			return d
		end })
	-- 1.4.3 (81): el tamaño de cada ventana por separado (Kit/Ventanas.lua).
	leer:Fila({ titulo = L["El tamaño de cada ventana"], hija = true,
		texto = L["Con Ctrl apretado, mueve la rueda del ratón sobre la barra de arriba de una ventana de Alfa: solo esa crece o se achica, y lo recuerda. Ctrl + clic derecho la regresa."],
		control = function(fila) return K.Boton(fila, L["Todas a 100 %"], function()
			if K.EscalasDeFabrica then K.EscalasDeFabrica() end
			K.Aviso({ titulo = L["Listo"], texto = L["Cada ventana volvió a su tamaño de siempre."], icono = "ic-exito" })
		end, { tipo = "secundario", icono = "ic-ventana" }) end })
	-- 1.4.3 (83): leer en voz alta lo importante (Alfa_Nucleo/Voz.lua).
	leer:Fila({ titulo = L["Leer en voz alta lo importante"],
		texto = L["Los avisos importantes de Alfa (bolsas llenas, equipo roto, te atacan) los lee la voz del juego. La voz y su idioma se eligen en las opciones de accesibilidad del juego."],
		activa = function() return N.HayVoz and N.HayVoz() end,
		control = function(fila) return K.Interruptor(fila, { clave = "nucleo.voz" }) end })
	leer:Fila({ titulo = L["Probar la voz"], hija = true, texto = L["Escucha cómo suena, aunque esté apagada."],
		activa = function() return N.HayVoz and N.HayVoz() end,
		control = function(fila) return K.Boton(fila, L["Escuchar"], function()
			if not (N.Hablar and N.Hablar(L["Hola, soy Alfa. Así te leo lo importante."], { forzar = true })) then
				K.Aviso({ titulo = L["Sin voz"], texto = L["Tu juego no tiene la voz de texto a voz prendida o disponible."], icono = "ic-aviso", tono = "aviso" })
			end
		end, { tipo = "secundario", icono = "ic-info" }) end })
	-- 1.3.8: el adorno de temporada (Kit/Estilos.lua).
	leer:Fila({ titulo = L["Adornos de temporada"],
		texto = L["En Noche de Brujas, Fiesta de Invierno, Amor en el aire y el Fuego del Solsticio, un detalle chiquito de la fiesta en cada ventana de Alfa."],
		control = function(fila) return K.Interruptor(fila, { clave = "nucleo.temporada" }) end })
	-- 1.3.9: la temática por bando (Kit/Bando.lua).
	if N.FilasBando then N.FilasBando(leer) end
	-- 1.3.9 (53, 55): la franja de la primera vez en cada página y el Modo aprendiz.
	leer:Fila({ titulo = L["Para qué sirve cada página"],
		texto = L["La primera vez que abres una página, una línea abajo te dice para qué sirve, con «Enséñame» para un recorrido de 3 pasos."],
		control = function(fila) return K.Interruptor(fila, { clave = ID .. ".primeraVez" }) end })
	leer:Fila({ titulo = L["Modo aprendiz"],
		texto = L["La primera vez que sale cada aviso, Lya te cuenta de dónde viene y dónde se apaga."],
		control = function(fila) return K.Interruptor(fila, { clave = ID .. ".aprendiz" }) end })
	-- 1.3.6: un interruptor que dice si el modo ayuda está prendido (Kit/Ayuda.lua).
	leer:Fila({ titulo = L["Modo ayuda"], hija = true,
		texto = L["Sin tener una tecla abajo: lo prendes o lo apagas con su atajo, o aquí."],
		control = function(fila) return K.Interruptor(fila, {
			get = function() return K.ModoAyuda and K.ModoAyuda() or false end,
			set = function(v) if K.AlternarAyuda then K.AlternarAyuda(v and true or false) end end }) end })

	-- 1.3.1: acomodar con el ratón lo de Alfa en tu pantalla (Acomodar.lua).
	local acomodar = K.GrupoAjustes(padre, { titulo = L["Acomodar la pantalla"] })
	acomodar:Fila({ titulo = L["Mueve lo de Alfa con el ratón"],
		texto = L["La flecha y sus placas, tu guía, los avisos, los anuncios, Lya, la pesca, Combate, Curación y más: los arrastras a donde quieras, con imán a la rejilla. También con /alfa acomodar."],
		control = function(fila) return K.Boton(fila, L["Acomodar [pantalla]"], function()
			if N.CerrarVentana then N.CerrarVentana() elseif N.Ventana and N.Ventana.frame then N.Ventana.frame:Hide() end
			if M.Acomodar then M.Acomodar.Abrir() end
		end, { tipo = "secundario", icono = "ic-ventana" }) end })
	-- 1.4.0 (78): moverlo directo, por personaje y las placas de la flecha (Kit/Movible.lua).
	acomodar:Fila({ titulo = L["Mayús + arrastrar"],
		texto = L["Fuera de combate, con Mayús apretada arrastras cualquier cosa de Alfa sin entrar a «Acomodar la pantalla»."],
		control = function(fila) return K.Interruptor(fila, { clave = "acomodar.conMayus" }) end })
	acomodar:Fila({ titulo = L["Cada personaje con su acomodo"],
		texto = L["Lo que acomodes se guarda solo para este personaje. La flecha ya recuerda su lugar en cada uno."],
		control = function(fila) return K.Interruptor(fila, { clave = "acomodar.porPersonaje" }) end })
	acomodar:Fila({ titulo = L["Las placas van con la flecha"],
		texto = L["«Llegaste», «Usa tu piedra de hogar» y los viajes salen donde está la flecha. Apágalo para ponerlas en otro lugar."],
		control = function(fila) return K.Interruptor(fila, {
			get = function() local p = N.Ajuste("nav.placasPos") return not (type(p) == "table" and p.point) end,
			set = function(v)
				if v then N.PonerAjuste("nav.placasPos", nil) return end
				-- 1.5.0: la flecha propia (N.Viaje.Flecha), sin el motor.
				local V = N.Viaje
				local okF, Ar = false, nil
				if type(V) == "table" and type(V.Flecha) == "function" then okF, Ar = pcall(V.Flecha) end
				Ar = okF and Ar or nil
				if type(Ar) == "table" and Ar.SepararPlacas then Ar.SepararPlacas() end
			end }) end })

	-- 1.3.0: la pantalla limpia (Alfa_Nucleo/Limpia.lua).
	local Pl = N.PantallaLimpia
	local limpia = K.GrupoAjustes(padre, { titulo = L["Pantalla limpia"] })
	limpia:Fila({ titulo = L["Tu tecla de pantalla limpia"],
		texto = L["Con una tecla escondes lo del juego que no necesitas y quedan Alfa, tu rastreador y Lya. Otra pulsación lo devuelve todo."],
		control = function(fila) return K.Atajo(fila, { accion = "ALFA_PANTALLA_LIMPIA", titulo = L["Pantalla limpia"], ancho = 150 }) end })
	limpia:Fila({ titulo = L["Probar la pantalla limpia"], texto = L["También con /alfa limpia."],
		control = function(fila) return K.Boton(fila, L["Probar"], function() if Pl then Pl.Alternar() end end, { tipo = "secundario", icono = "ic-lobo", tecla = "ALFA_PANTALLA_LIMPIA" }) end })
	-- 1.3.8: el modo Zen (Zen.lua).
	limpia:Fila({ titulo = L["Modo Zen"],
		texto = L["Una tecla esconde todo Alfa menos la flecha, para explorar o tomar capturas. Otra pulsación lo devuelve. También con /alfa zen."],
		control = function(fila) return K.Atajo(fila, { accion = "ALFA_ZEN", titulo = L["Modo Zen"], ancho = 150 }) end })
	limpia:Fila({ titulo = L["Probar el modo Zen"], hija = true, texto = L["Para volver: otra vez tu tecla, /alfa zen o el lobo del minimapa."],
		control = function(fila) return K.Boton(fila, L["Probar"], function()
			if N.CerrarVentana then N.CerrarVentana() end
			if M.Zen then M.Zen.Alternar(true) end
		end, { tipo = "secundario", icono = "ic-flecha", tecla = "ALFA_ZEN" }) end })
	for _, g in ipairs(Pl and Pl.GRUPOS or {}) do
		limpia:Fila({ titulo = K.L[g.nombre], hija = true,
			texto = (g.id == "Barras" or g.id == "Retratos") and L["Si estás en combate, espera a que termine."] or nil,
			control = function(fila) return K.Interruptor(fila, { clave = "nucleo.limpia" .. g.id }) end })
	end

	-- 1.3.7: la ventana de Alfa (Ventana.lua).
	local vent = K.GrupoAjustes(padre, { titulo = L["La ventana de Alfa"] })
	vent:Fila({ titulo = L["Atajos de teclado en la ventana"],
		texto = L["Con la ventana abierta: Ctrl y un número cambian de sección, Ctrl+← y Ctrl+→ de página, Ctrl+F busca y Alt+← vuelve a donde estabas."],
		control = function(fila) return K.Interruptor(fila, { clave = ID .. ".atajosVentana" }) end })
	vent:Fila({ titulo = L["Recordar su alto y su lugar"],
		texto = L["La esquina de abajo a la derecha la hace más alta. Alfa la abre donde la dejaste y del alto que la dejaste."],
		control = function(fila) return K.Interruptor(fila, { clave = ID .. ".recordarVentana" }) end })
	vent:Fila({ titulo = L["La ventana como venía"], hija = true,
		texto = L["Vuelve a su alto de siempre, en el centro de la pantalla."],
		control = function(fila) return K.Boton(fila, L["Devolverla"], function()
			if M.Ventana then M.Ventana.Restablecer() end
		end, { tipo = "secundario", icono = "ic-ventana" }) end })

	-- 1.3.0: tus atajos (Teclas.lua).
	local atajos = K.GrupoAjustes(padre, { titulo = L["Tus atajos"] })
	atajos:Fila({ titulo = L["Tus atajos de Alfa"],
		texto = L["Todas las teclas de Alfa en un lugar, para cambiarlas ahí mismo. También con /alfa teclas."],
		control = function(fila) return K.Boton(fila, L["Abrir"], function() M.Teclas.Abrir() end, { tipo = "secundario", icono = "ic-ajustes" }) end })

	-- 1.3.6: la ayuda va hasta arriba de la página (construir la pone antes de los estilos).
	local bienvenida = K.GrupoAjustes(padre, { titulo = L["Configuración y ayuda"] })
	-- 1.2.9: Alfa sencillo o completo (Alfa_Nucleo/Modo.lua).
	-- 1.3.6: dice «Mundo», como la página.
	-- 1.4.3 (23): «Solo lo básico» de un clic (Alfa_Nucleo/Seguro.lua), con Deshacer.
	bienvenida:Fila({ titulo = L["Solo lo básico"], hija = true,
		texto = L["¿Te abruma? Deja la flecha, tus misiones y tus bolsas, y Alfa se calla lo demás. Nada se borra: lo prendes cuando quieras. También con /alfa basico."],
		control = function(fila) return K.Boton(fila, L["Dejar solo lo básico"], function()
			local cambios = N.CambiosBasico and N.CambiosBasico() or {}
			if #cambios == 0 then
				K.Aviso({ titulo = L["Solo lo básico"], texto = L["Ya tienes solo lo básico: no había nada que callar."], icono = "ic-exito" })
				return
			end
			K.Dialogo({ titulo = L["¿Dejar solo lo básico?"], icono = "ic-huella",
				texto = N.Plural(#cambios, L["Callo %d cosa de más. Tendrás 10 segundos para deshacerlo, y después lo prendes cuando quieras."],
					L["Callo %d cosas de más. Tendrás 10 segundos para deshacerlo, y después lo prendes cuando quieras."]),
				aceptar = L["Dejar solo lo básico"], alAceptar = function() N.SoloLoBasico() end })
		end, { tipo = "secundario", icono = "ic-huella" }) end })
	-- 1.4.3 (8): el modo seguro (Alfa_Nucleo/Seguro.lua).
	local botonSeguro
	local function pintarSeguro()
		if not botonSeguro then return end
		botonSeguro:SetTexto((N.EnModoSeguro and N.EnModoSeguro()) and L["Devolver lo nuevo"] or L["Apagar lo nuevo"])
	end
	bienvenida:Fila({ titulo = L["Modo seguro"],
		texto = format(L["Si algo nuevo de la %s te estorba (en una banda, por ejemplo), lo apago todo de un clic. Otro clic lo devuelve como estaba. También con /alfa seguro."], N.VersionBase and N.VersionBase() or ""),
		control = function(fila)
			botonSeguro = K.Boton(fila, L["Apagar lo nuevo"], function()
				N.FueraDeCombate("bienvenida.seguro", function()
					local activo = N.EnModoSeguro()
					local n, v = N.Seguro(not activo)
					if N.DecirSeguro then N.DecirSeguro(not activo, n, v) end
					pintarSeguro()
				end)
			end, { tipo = "secundario", icono = "ic-alerta" })
			pintarSeguro()
			return botonSeguro
		end })
	local refrescarBienvenida = bienvenida.Refrescar
	function bienvenida:Refrescar()
		pintarSeguro()
		refrescarBienvenida(self)
	end
	bienvenida:Fila({ titulo = L["Tu configuración de Alfa"],
		texto = L["El idioma, el estilo, lo que Alfa hace sola por ti y La Jauría, con «Cambiar» en cada cosa. También con /alfa bienvenida."],
		control = function(fila) return K.Boton(fila, L["Abrir"], function() M.Abrir("pedido", "asistente") end, { tipo = "secundario" }) end })
	bienvenida:Fila({ titulo = L["El recorrido por Alfa"],
		-- 1.3.6: el recorrido ya no tiene 5 pasos fijos (depende de lo que tengas a la vista).
		texto = L["Lya te enseña la ventana de Alfa paso a paso. También con /alfa recorrido."],
		control = function(fila) return K.Boton(fila, L["Ver"], function() if M.Recorrido then M.Recorrido.Empezar() end end, { tipo = "secundario", icono = "ic-lobo" }) end })
	bienvenida:Fila({ titulo = L["Revisar Alfa"],
		texto = L["Busca addons que chocan con Alfa, partes apagadas y ajustes raros, con el arreglo a un clic. También con /alfa diagnostico."],
		control = function(fila) return K.Boton(fila, L["Revisar"], function() M.Diagnostico.Abrir() end, { tipo = "secundario", icono = "ic-buscar" }) end })
	-- 1.8.3 (44): «Lo nuevo en Alfa» ya no sale aquí: vive en un solo lugar, la franja de novedades de Inicio.
	local function desplegarResto() completa(true) end
	-- 1.2.7: tus perfiles y la copia de tus ajustes (Perfiles.lua).
	local Pf = M.Perfiles
	local perfiles = K.GrupoAjustes(padre, { titulo = L["Tus perfiles"] })
	local function elegir(boton, alElegir)
		local ops = {}
		for _, n in ipairs(Pf.Lista()) do ops[#ops + 1] = { valor = n, texto = n, icono = "ic-ajustes" } end
		if #ops == 0 then
			K.Aviso({ titulo = L["Aún no tienes perfiles"], texto = L["Guarda tu configuración como perfil primero."], icono = "ic-info" })
			return
		end
		K.Menu(boton, ops, nil, alElegir, 240)
	end
	perfiles:Fila({ titulo = L["Guardar mi configuración"],
		texto = L["Guarda cómo tienes Alfa ahora con el nombre de tu personaje, para volver a ella con un clic. Útil si juegas con varios personajes."],
		control = function(fila) return K.Boton(fila, L["Guardar"], function()
			local n = Pf.NombreSugerido()
			-- 1.4.3 (UX-A23): si ya había uno con ese nombre, lo dice (se puso al día, no es uno nuevo).
			local habia = false
			for _, x in ipairs(Pf.Lista()) do if x == n then habia = true end end
			Pf.Guardar(n)
			K.Aviso({ titulo = habia and L["Perfil al día"] or L["Perfil guardado"],
				texto = format(habia and L["Actualicé «%s» con lo que tienes ahora."] or L["Tu configuración quedó guardada como «%s»."], n), icono = "ic-exito" })
		end, { tipo = "secundario", icono = "ic-exito" }) end })
	perfiles:Fila({ titulo = L["Usar un perfil"],
		texto = L["Pone los ajustes de un perfil que guardaste. Algunas cosas se ven completas al recargar."],
		control = function(fila)
			local b
			b = K.Boton(fila, L["Elegir"], function()
				elegir(b, function(n)
					if Pf.Aplicar(n) then
						-- 1.4.3 (UX-A18): dice dónde quedó lo de antes.
						local antes = n ~= L[Pf.ANTES or ""] and format(L["Lo de antes quedó como el perfil «%s»."], L[Pf.ANTES or ""]) or nil
						K.Aviso({ titulo = format(L["Usas el perfil «%s»"], n), texto = L["Algunas cosas se ven completas al recargar."] .. (antes and ("\n" .. antes) or ""), icono = "ic-exito",
							accion = { texto = L["Recargar ahora"], alClic = function() if ReloadUI then ReloadUI() end end } })
					end
				end)
			end, { tipo = "secundario" })
			return b
		end })
	perfiles:Fila({ titulo = L["Borrar un perfil"], texto = L["Quita un perfil que ya no usas. Tus ajustes de ahora no cambian."],
		control = function(fila)
			local b
			b = K.Boton(fila, L["Borrar"], function()
				elegir(b, function(n)
					-- 1.4.1: borrar un perfil no se deshace: antes se pregunta (como en Curación).
					K.Dialogo({ titulo = format(L["¿Borrar «%s»?"], n), texto = L["El perfil se borra para siempre. Tus ajustes de ahora no cambian."],
						aceptar = L["Borrar"], peligro = true, alAceptar = function()
							Pf.Borrar(n) K.Aviso({ titulo = format(L["Borraste «%s»"], n), icono = "ic-cerrar" })
						end })
				end)
			end, { tipo = "secundario" })
			return b
		end })
	perfiles:Fila({ titulo = L["Exportar mis ajustes"], texto = L["Tu configuración como texto: guárdalo de respaldo o pásaselo a la manada."],
		control = function(fila) return K.Boton(fila, L["Exportar"], function() Pf.MostrarExportar() end, { tipo = "secundario" }) end })
	perfiles:Fila({ titulo = L["Importar ajustes"], texto = L["Pega el texto de «Exportar» para traer esa configuración. Lo de ahora queda guardado como perfil por si acaso."],
		control = function(fila) return K.Boton(fila, L["Importar"], function() Pf.AbrirImportar() end, { tipo = "secundario" }) end })
	-- 1.4.3 (29): los perfiles de La Jauría con su código corto.
	perfiles:Fila({ titulo = L["Perfiles de La Jauría"],
		texto = L["Un código corto que comparte La Jauría en Discord, como JAURIA-BANDA. Elígelo aquí, pégalo en «Importar» o escribe /alfa perfil."],
		control = function(fila)
			local b
			b = K.Boton(fila, L["Elegir"], function()
				local ops = {}
				for _, c in ipairs(Pf.ListaCodigos()) do
					local x = Pf.CODIGOS[c]
					ops[#ops + 1] = { valor = c, texto = Pf.PREFIJO .. c .. " · " .. L[x.nombre], icono = "ic-manada" }
				end
				K.Menu(b, ops, nil, function(c) N.FueraDeCombate("bienvenida.perfil", function() Pf.UsarCodigo(c) end) end, 300)
			end, { tipo = "secundario", icono = "ic-manada" })
			return b
		end })
	perfiles:Fila({ titulo = L["Memoria de Alfa"], texto = L["Cuánta memoria usa cada parte de Alfa ahora, y suelta la que ya no ocupa. También con /alfa rendimiento."],
		control = function(fila) return K.Boton(fila, L["Revisar"], function()
			Pf.Rendimiento()
			if M.Rendimiento then M.Rendimiento.Abrir() end
		end, { tipo = "secundario" }) end })
	-- 1.2.9: los respaldos de cada semana (Respaldos.lua y Alfa_Nucleo/Respaldos.lua).
	local Rs = M.Respaldos
	local respaldos = K.GrupoAjustes(padre, { titulo = L["Respaldos"] })
	respaldos:Fila({ titulo = L["Respaldo de tus ajustes"],
		texto = L["Alfa guarda una copia de tus ajustes y perfiles cada semana y antes de cada actualización. Quedan las últimas 3."],
		control = function(fila) return K.Boton(fila, L["Respaldar ahora"], function() Rs.Ahora() end, { tipo = "secundario", icono = "ic-exito" }) end })
	local filasRespaldo = {}
	for i = 1, 3 do
		filasRespaldo[i] = respaldos:Fila({ titulo = "", texto = "",
			control = function(fila) return K.Boton(fila, L["Restaurar"], function() Rs.Restaurar(fila.alfaIndice) end, { tipo = "secundario", icono = "ic-reloj" }) end })
	end
	-- 1.4.3 (UX-A21): sin respaldos todavía, una línea que lo explica (antes, nada).
	local filaSinRespaldo = respaldos:Fila({ titulo = L["Aún no hay respaldos"],
		texto = L["El primero se hace solo esta semana, o ahora mismo con «Respaldar ahora»."] })
	local refrescarRespaldos = respaldos.Refrescar
	function respaldos:Refrescar()
		local lista = Rs.Lista()
		K.Mostrar(filaSinRespaldo, #lista == 0)
		for i, fila in ipairs(filasRespaldo) do
			-- El más nuevo arriba.
			local j = #lista - i + 1
			local r = lista[j]
			fila.alfaIndice = j
			fila.alfaDatos.titulo = r and (i == 1 and L["El más reciente"] or format(L["Respaldo %d"], i)) or ""
			fila.alfaDatos.texto = r and Rs.Texto(r) or ""
			K.Mostrar(fila, r ~= nil)
		end
		refrescarRespaldos(self)
	end

	-- 1.2.9: los errores de Alfa que se atraparon (Alfa_Nucleo/Errores.lua).
	local errores = K.GrupoAjustes(padre, { titulo = L["Errores atrapados"] })
	local filaErrores = errores:Fila({ titulo = L["Errores de Alfa"], texto = "",
		control = function(fila) return K.Boton(fila, L["Copiar"], function() Rs.CopiarErrores() end, { tipo = "secundario" }) end })
	errores:Fila({ titulo = L["Borrar la lista"], texto = L["Empieza de cero, por ejemplo después de mandar tu reporte."],
		control = function(fila) return K.Boton(fila, L["Borrar"], function()
			-- 1.4.1: son justo lo que sirve para un reporte: antes se pregunta.
			K.Dialogo({ titulo = L["¿Borrar la lista de errores?"], texto = L["Si aún no mandas tu reporte, primero usa «Reportar»: los lleva solos."],
				aceptar = L["Borrar"], peligro = true, alAceptar = function() Rs.BorrarErrores() end })
		end, { tipo = "secundario", icono = "ic-cerrar" }) end })
	local refrescarErrores = errores.Refrescar
	function errores:Refrescar()
		filaErrores.alfaDatos.texto = Rs.ResumenErrores() .. " " .. L["«Reportar» ya los lleva."]
		refrescarErrores(self)
	end
	-- 1.7.9 (67): tus perfiles, los respaldos y los errores (25 botones que casi nadie toca) van plegados bajo un
	-- renglón con la cuenta de errores; «Reportar» sigue a la vista arriba, en «Configuración y ayuda». Se
	-- despliegan con «Más» (en esta sesión) o al llegar a uno desde el buscador (g.alfaDesplegar).
	local copias = K.GrupoAjustes(padre, {})
	local botonCopias
	local filaCopias = copias:Fila({ titulo = L["Copias, perfiles y errores"], texto = "",
		control = function(fila)
			botonCopias = K.Boton(fila, L["Más"], function()
				M.masCopias = not M.masCopias
				M.alCambiar()
			end, { tipo = "secundario", uso = "copias.mas" })
			return botonCopias
		end })
	local refrescarCopias = copias.Refrescar
	function copias:Refrescar()
		local n = N.Errores and #N.Errores() or 0
		filaCopias.alfaDatos.texto = n > 0 and N.Plural(n, L["Tus perfiles, los respaldos de cada semana y %d error atrapado."],
			L["Tus perfiles, los respaldos de cada semana y %d errores atrapados."])
			or L["Tus perfiles, los respaldos de cada semana y los errores atrapados (ninguno: todo en orden)."]
		if botonCopias then botonCopias:SetTexto(M.masCopias and L["Menos"] or L["Más"]) end
		refrescarCopias(self)
	end
	local function desplegarCopias()
		if M.masCopias and M.masResto then return end
		M.masCopias, M.masResto = true, true
		M.alCambiar()
	end
	for _, g in ipairs({ perfiles, respaldos, errores }) do
		local refrescar = g.Refrescar
		g.alfaDesplegar = desplegarCopias
		function g:Refrescar()
			K.Mostrar(self, M.masResto == true and M.masCopias == true)
			if M.masCopias then refrescar(self) end
		end
	end
	-- 1.3.6: «Configuración y ayuda» primero.
	-- 1.3.7 anuncios: un interruptor y «Probar» por tipo (Alfa_Nucleo/Zonas.lua), después del sonido.
	-- 1.3.8: «Lo más usado» hasta arriba (Usados.lua; sin nada usado, no sale).
	local lista = { corto }
	lista.ayuda = corto
	if M.Usados then lista[#lista + 1] = M.Usados.Grupo(padre) end
	-- 1.7.9 (65): «Tu menú, a tu medida» (Alfa_Nucleo/Modo.lua): las páginas que no abres, para esconderlas; sin nada, no sale.
	if N.TarjetaMenu then lista[#lista + 1] = N.TarjetaMenu(padre, function() M.alCambiar() end) end
	lista[#lista + 1] = bienvenida
	lista[#lista + 1] = ruido
	-- 1.9.1 (41): en corto, ninguno de estos sale (cada uno decide además si tiene algo que mostrar).
	local conResto = {}
	for i = 2, #lista do conResto[i - 1] = lista[i] end
	for _, g in ipairs({ leer, acomodar, limpia, vent, atajos, copias }) do conResto[#conResto + 1] = g end
	for _, g in ipairs(conResto) do
		local refrescar = g.Refrescar
		g.alfaDesplegar = g.alfaDesplegar or desplegarResto
		function g:Refrescar()
			K.Mostrar(self, M.masResto == true)
			if M.masResto and refrescar then refrescar(self) end
		end
	end
	-- 1.5.9: cosa por cosa, solo con «Más».
	-- 1.7.9 (67): el buscador despliega lo que encuentra (g.alfaDesplegar; motor/Alfa/UI/Options.lua, O.IrAlAjuste).
	local function desplegarRuido()
		if M.masRuido and M.masResto then return end
		M.masRuido, M.masResto = true, true
		M.alCambiar()
	end
	for _, g in ipairs({ sonido, N.GrupoAnuncios and N.GrupoAnuncios(padre) or false, centro or false }) do
		if g then
			lista[#lista + 1] = g
			local refrescar = g.Refrescar
			g.alfaDesplegar = desplegarRuido
			function g:Refrescar()
				K.Mostrar(self, M.masResto == true and M.masRuido == true)
				if M.masRuido then refrescar(self) end
			end
		end
	end
	-- 1.8.3 (24): «Acomodar la pantalla» y «La ventana de Alfa» no estaban en la lista (se armaban y nunca se acomodaban):
	-- ahora van con lo plegado de «Más ajustes».
	for _, g in ipairs({ leer, acomodar, limpia, vent, atajos, copias, perfiles, respaldos, errores }) do lista[#lista + 1] = g end
	return lista
end

local function construir(view)
	local ui = {}
	local t = K.Tablero(view, { margen = N.MargenPagina(), accion = "estado" })
	-- 1.3.6: «Configuración y ayuda» (el recorrido, reportar, revisar) hasta
	-- arriba; luego los estilos y lo demás.
	local estilos = bloqueEstilos(ui, t.Extra)
	ui.grupos = grupos(ui, t.Extra)
	for i, g in ipairs(ui.grupos) do
		t:AgregarBloque(g, { espacio = i == 1 and ESP.xl or ESP.l })
		if g == ui.grupos.ayuda then ui.estilos = t:AgregarBloque(estilos, { espacio = ESP.xl }) end
	end
	K.EnPagina(view, t, function()
		t:SetAccion(M.masResto and estado() or nil)
		local ver = (M.masResto or M.verEstilos) and true or false
		K.Mostrar(ui.estilos, ver)
		if ver then ui.estilos:Refrescar() end
		for _, g in ipairs(ui.grupos) do g:Refrescar() end
	end)
	M.vista = view
end

-- Algo cambió (el estilo, el acento): la página se rehace si está a la vista.
function M.alCambiar()
	local view = M.vista
	if view then N.RehacerPagina(view) end
end
K.AlRepintar(rehacer, true)

-- «¿Qué es esto?»: la tecla que se deja abajo (nucleo.ayudaTecla).
function M.OPCIONES_LIGERO()
	return { { valor = "auto", texto = L["Automático"] }, { valor = "siempre", texto = L["Siempre"] }, { valor = "nunca", texto = L["Nunca"] } }
end
function M.OPCIONES_AYUDA()
	return {
		{ valor = "ALT", texto = L["Alt"] }, { valor = "CTRL", texto = L["Ctrl"] }, { valor = "SHIFT", texto = L["Mayús"] },
		{ valor = "NO", texto = L["Solo su atajo"] },
	}
end

-- Para la búsqueda de ajustes de la ventana de Alfa (la página es propia):
-- el aullido y los botones de arriba. El estilo y el acento no van: son
-- ui.skin, ui.accent y ui.classAccent, que la búsqueda ya encuentra en
-- Ajustes > Apariencia (cada ajuste sale una sola vez).
local CONTROLES = {
	{ kind = "toggle", key = ID .. ".aullido", label = L["Aullido al abrir Alfa"],
		help = L["Un aullido de lobo, del propio juego, la primera vez que abres Alfa en cada sesión."], search = "howl, wolf sound, sound, opening sound" },
	{ kind = "toggle", key = ID .. ".introSiempre", label = L["El lobo te recibe al entrar"],
		help = L["La intro del lobo y la luna te da la bienvenida al entrar al juego. Un clic o Esc la saltan."],
		search = "intro, wolf, moon, login animation, welcome animation" },
	-- 1.4.9 (U11)
	{ kind = "dropdown", key = ID .. ".introCada", label = L["Cuándo te recibe"],
		help = L["Una vez al día: la primera vez que entras cada día. Cada vez que entras: como antes."],
		choices = function() return { { value = "dia", label = L["Una vez al día"] }, { value = "siempre", label = L["Cada vez que entras"] } } end,
		search = "intro, once a day, every login, daily, una vez al día" },
	-- 1.3.3: la entrada en silencio (Alfa_Nucleo/Entrada.lua).
	{ kind = "dropdown", key = ID .. ".alEntrar", label = L["Al entrar al juego"],
		help = L["Solo la animación: lo demás (tu sesión anterior, avisos, lo nuevo) te espera en Inicio y con Lya. Animación y avisos: como antes."],
		choices = function()
			return { { value = "silencio", label = L["Solo la animación"] }, { value = "avisos", label = L["Animación y avisos"] } }
		end, search = "login, startup, silent, quiet, notifications, popups, entrada, silencio, avisos al entrar" },
	{ kind = "button", label = L["Escuchar el aullido"], button = L["Escuchar"], icon = "info",
		help = L["Suena ahora, aunque el aullido esté apagado."], onClick = function() M.Aullar(true) end, search = "howl, play sound, test sound" },
	{ kind = "button", label = L["Tu configuración de Alfa"], button = L["Abrir"], icon = "info",
		help = L["El idioma, el estilo, lo que Alfa hace sola por ti y La Jauría, con «Cambiar» en cada cosa. También con /alfa bienvenida."],
		onClick = function() M.Abrir("pedido", "asistente") end, search = "setup, welcome, wizard, language, configuration, ayuda, help, tutorial" },
	-- 1.3.6: el recorrido también sale en el buscador.
	{ kind = "button", label = L["El recorrido por Alfa"], button = L["Ver"], icon = "info",
		help = L["Lya te enseña la ventana de Alfa paso a paso. También con /alfa recorrido."],
		onClick = function() if M.Recorrido then M.Recorrido.Empezar() end end,
		search = "recorrido, ayuda, tutorial, help, tour, guided tour, how to use, como usar, primeros pasos, empezar" },
	{ kind = "button", label = L["Reportar un error, una mejora o un comentario"], button = L["Reportar"], icon = "info",
		help = L["Cuéntanos qué pasó y dale «Enviar»: le llega directo al desarrollador de Alfa. También con /alfa reportar."],
		onClick = function() M.AbrirReporte() end, search = "bug report, feedback, suggestion, discord, reportar, ayuda, help" },
	-- 1.3.2: noReset: «Restablecer página» no lo toca (lo de fábrica, sencillo, es para quien empieza).
	{ kind = "dropdown", key = ID .. ".modo", label = L["Cómo ves Alfa"], noReset = true,
		help = L["Sencillo: todo el menú, con menos ajustes y menos avisos. Completo: todo a la vista."],
		choices = function()
			local out = {}
			for i, o in ipairs(M.OPCIONES_MODO()) do out[i] = { value = o.valor, label = o.texto } end
			return out
		end, search = "simple mode, full mode, basic, advanced, beginner, sidebar, sencillo, completo" },
	-- 1.3.0
	{ kind = "toggle", key = "nucleo.letraGrande", label = L["Letra más grande"],
		help = L["Todo el texto de Alfa un poco más grande, en cada ventana. Se suma al tamaño de Ajustes > Apariencia."],
		search = "bigger text, large font, accessibility, readability, letra grande, accesibilidad" },
	-- 1.4.0 (66)
	{ kind = "toggle", key = "nucleo.altoContraste", label = L["Alto contraste"],
		help = L["Texto blanco, fondos opacos y bordes marcados en todas las ventanas de Alfa, en cualquier estilo. Se suma a la letra grande y a los colores para daltonismo."],
		search = "high contrast, contrast, accessibility, readability, alto contraste, accesibilidad, leer mejor, vista" },
	-- 1.3.8
	-- 1.4.0 (62): tu escala de Alfa no se pierde al restablecer la página (noReset).
	{ kind = "slider", key = "nucleo.escalaVentanas", label = L["Tamaño de las ventanas de Alfa"], min = 0.8, max = 1.3, step = 0.05, noReset = true,
		format = function(v) return ("%d %%"):format(math.floor((v or 1) * 100 + 0.5)) end,
		help = L["Agranda o achica las ventanas de Alfa enteras, aparte de la escala del juego. La ventana principal de Alfa tiene la suya en Apariencia."],
		search = "window scale, size, bigger windows, smaller, zoom, escala, tamaño, ventanas grandes" },
	{ kind = "toggle", key = "nucleo.temporada", label = L["Adornos de temporada"],
		help = L["En Noche de Brujas, Fiesta de Invierno, Amor en el aire y el Fuego del Solsticio, un detalle chiquito de la fiesta en cada ventana de Alfa."],
		search = "holiday, seasonal, halloween, winter veil, christmas, love is in the air, midsummer, temporada, fiesta, navidad" },
	-- 1.3.9 (Kit/Bando.lua)
	{ kind = "toggle", key = "nucleo.bando", label = L["Temática de tu bando"],
		help = L["Alfa se viste de tu bando: colores, emblema y adornos en las ventanas, los anuncios, Inicio y el marcador."],
		search = "faction theme, horde, alliance, red, blue, emblem, bando, horda, alianza, facción" },
	{ kind = "button", label = L["Modo Zen"], button = L["Probar"], icon = "info",
		help = L["Una tecla esconde todo Alfa menos la flecha, para explorar o tomar capturas. Otra pulsación lo devuelve. También con /alfa zen."],
		onClick = function() if M.Zen then M.Zen.Alternar(true) end end,
		search = "zen, screenshot, hide alfa, only arrow, minimal, capturas, esconder, solo la flecha" },
	-- 1.4.3
	{ kind = "toggle", key = "nucleo.voz", label = L["Leer en voz alta lo importante"],
		help = L["Los avisos importantes de Alfa (bolsas llenas, equipo roto, te atacan) los lee la voz del juego. La voz y su idioma se eligen en las opciones de accesibilidad del juego."],
		search = "text to speech, tts, voice, read aloud, accessibility, voz, leer en voz alta, accesibilidad" },
	{ kind = "button", label = L["Solo lo básico"], button = L["Dejar solo lo básico"], icon = "info",
		help = L["¿Te abruma? Deja la flecha, tus misiones y tus bolsas, y Alfa se calla lo demás. Nada se borra: lo prendes cuando quieras. También con /alfa basico."],
		onClick = function() if N.SoloLoBasico then N.SoloLoBasico() end end,
		search = "basic, simple, overwhelmed, less, quiet, básico, sencillo, abruma, menos" },
	{ kind = "button", label = L["Modo seguro"], button = L["Cambiar"], icon = "info",
		help = L["Apaga de un clic todo lo nuevo de la última versión (otro clic lo devuelve). También con /alfa seguro."],
		onClick = function()
			N.FueraDeCombate("bienvenida.seguro", function()
				local activo = N.EnModoSeguro()
				local n, v = N.Seguro(not activo)
				if N.DecirSeguro then N.DecirSeguro(not activo, n, v) end
			end)
		end,
		search = "safe mode, new features, raid, turn off new, modo seguro, lo nuevo, apagar lo nuevo, banda" },
	-- 1.3.5
	{ kind = "dropdown", key = "nucleo.ligero", label = L["Modo ligero"], get = N.LigeroModo, set = N.PonerLigeroModo,
		choices = function()
			local out = {}
			for i, o in ipairs(M.OPCIONES_LIGERO()) do out[i] = { value = o.valor, label = o.texto } end
			return out
		end,
		help = L["Lo que Alfa revisa en segundo plano va a la mitad de velocidad, Lya se anima más despacio y los anuncios salen como tarjeta. En «Automático» entra solo si tu juego va lento varios minutos (menos de unos 25 cuadros por segundo) y sale solo al recuperarse; un límite de cuadros que tú pusiste no cuenta."],
		search = "light mode, low end, performance, fps, lag, slow computer, modo ligero, rendimiento, lento" },
	-- 1.3.9 (53, 55)
	{ kind = "toggle", key = ID .. ".primeraVez", label = L["Para qué sirve cada página"],
		help = L["La primera vez que abres una página, una línea abajo te dice para qué sirve, con «Enséñame» para un recorrido de 3 pasos."],
		search = "first time, page intro, tutorial, onboarding, help, primera vez, recorrido, para qué sirve" },
	{ kind = "toggle", key = ID .. ".aprendiz", label = L["Modo aprendiz"],
		help = L["La primera vez que sale cada aviso, Lya te cuenta de dónde viene y dónde se apaga."],
		search = "apprentice, beginner, newbie, learn, explain notices, aprendiz, principiante, nuevo, explicar avisos" },
	{ kind = "toggle", key = "nucleo.daltonico", label = L["Colores para daltonismo"],
		help = L["Lo bueno en azul, los avisos en amarillo y el peligro en naranja, y los perjuicios con colores que se distinguen sin el rojo y el verde."],
		search = "colorblind, color blind, colour blind, deuteranopia, protanopia, accessibility, daltonismo, debuff colors" },
	{ kind = "dropdown", key = "nucleo.ayudaTecla", label = L["«¿Qué es esto?»"],
		help = L["Deja esta tecla abajo y pasa el ratón por cualquier cosa de Alfa: te digo para qué sirve."],
		choices = function()
			local out = {}
			for i, o in ipairs(M.OPCIONES_AYUDA()) do out[i] = { value = o.valor, label = o.texto } end
			return out
		end, search = "help, what is this, tooltip, hover help, context help, ayuda" },
	{ kind = "button", label = L["Pantalla limpia"], button = L["Probar"], icon = "info",
		help = L["Con una tecla escondes lo del juego que no necesitas y quedan Alfa, tu rastreador y Lya. Otra pulsación lo devuelve todo."],
		onClick = function() if N.PantallaLimpia then N.PantallaLimpia.Alternar() end end,
		search = "clean screen, hide ui, minimal ui, screenshot mode, immersion, pantalla limpia" },
	-- 1.3.7: la ventana de Alfa (Ventana.lua).
	{ kind = "toggle", key = ID .. ".atajosVentana", label = L["Atajos de teclado en la ventana"],
		help = L["Con la ventana abierta: Ctrl y un número cambian de sección, Ctrl+← y Ctrl+→ de página, Ctrl+F busca y Alt+← vuelve a donde estabas."],
		search = "keyboard shortcuts, hotkeys, ctrl, navigation, atajos, teclado, teclas, secciones, volver, back" },
	{ kind = "toggle", key = ID .. ".recordarVentana", label = L["Recordar su alto y su lugar"],
		help = L["La esquina de abajo a la derecha la hace más alta. Alfa la abre donde la dejaste y del alto que la dejaste."],
		search = "window size, resize, taller, position, remember, tamaño, alto, agrandar, ventana, lugar" },
	{ kind = "button", label = L["La ventana como venía"], button = L["Devolverla"], icon = "info",
		help = L["Vuelve a su alto de siempre, en el centro de la pantalla."],
		onClick = function() if M.Ventana then M.Ventana.Restablecer() end end,
		search = "reset window, window size, position, center, ventana, tamaño, centro" },
	{ kind = "button", label = L["Tus atajos de Alfa"], button = L["Abrir"], icon = "info",
		help = L["Todas las teclas de Alfa en un lugar, para cambiarlas ahí mismo. También con /alfa teclas."],
		onClick = function() M.Teclas.Abrir() end, search = "keybindings, key bindings, hotkeys, shortcuts, keys, teclas, atajos" },
	{ kind = "button", label = L["Revisar Alfa"], button = L["Revisar"], icon = "info",
		help = L["Busca addons que chocan con Alfa, partes apagadas y ajustes raros, con el arreglo a un clic. También con /alfa diagnostico."],
		onClick = function() M.Diagnostico.Abrir() end, search = "diagnostics, conflicts, addon conflict, troubleshoot, compatibility, revisar, ayuda, help, problemas" },
	{ kind = "button", label = L["Respaldar ahora"], button = L["Respaldar ahora"], icon = "info",
		help = L["Alfa guarda una copia de tus ajustes y perfiles cada semana y antes de cada actualización. Quedan las últimas 3."],
		onClick = function() M.Respaldos.Ahora() end, search = "backup, restore, settings backup, respaldo" },
	{ kind = "button", label = L["Errores atrapados"], button = L["Copiar"], icon = "info",
		help = L["Los errores de Alfa que se atraparon, para copiarlos en tu reporte."], onClick = function() M.Respaldos.CopiarErrores() end, search = "errors, lua errors, bugs, copy errors" },
}

-- 1.3.7: los de los momentos (Alfa_Nucleo/Momentos.lua), para la búsqueda.
for _, c in ipairs(N.ControlesMomentos and N.ControlesMomentos() or {}) do CONTROLES[#CONTROLES + 1] = c end

N.Modulo({
	id = ID, nombre = L["Estilo y sonido"], icono = "ic-apariencia", orden = 90, seccion = "ajustes",
	-- 1.3.6: subtítulo corto (la ventana esconde los de más de 60 letras).
	subtitulo = L["Tu estilo, el sonido, la ayuda y tus atajos."],
	comando = "estilo",
	ajustes = { aullido = true, idioma = "", introSiempre = true,
		-- "siempre" (1.5.9, de fábrica: cada vez que entras) | "dia" (la primera entrada de cada día)
		introCada = "siempre",
		-- 1.3.3: "silencio" (al entrar, solo la animación) | "avisos" (como antes)
		alEntrar = "silencio",
		-- 1.2.7: los avisos de viaje y de raros como un anuncio animado (Kit/Anuncio.lua)
		anuncios = true,
		-- 1.2.9: "sencillo" (lo esencial a la vista) | "completo" (todo Alfa).
		-- Quien ya tenía Alfa queda en completo (migración 3, Pasos.lua).
		modo = "sencillo",
		-- 1.3.7: la ventana de Alfa (Ventana.lua): sus atajos y recordar su alto y lugar.
		atajosVentana = true, recordarVentana = true },
	controles = CONTROLES,
	construir = construir,
	-- 1.8.3 (44): el punto de las novedades sin ver ya no va aquí: lo avisa la franja de Inicio.
	-- 1.3.2: «Restablecer página» devuelve también el estilo y su color de
	-- acento (los que se eligen arriba, en las tarjetas) y dice exactamente qué
	-- vuelve; «Cómo ves Alfa» no cambia (noReset).
	restablecer = {
		texto = function(etiquetas)
			local lista = {}
			for i, e in ipairs(etiquetas or {}) do lista[i] = "«" .. e .. "»" end
			local unidas = #lista > 1 and (table.concat(lista, ", ", 1, #lista - 1) .. L[" y "] .. lista[#lista]) or (lista[1] or "")
			return format(L["Vuelven a como venían el estilo Alfa con su color, %s. «%s» y tus perfiles no cambian."], unidas, L["Cómo ves Alfa"])
		end,
		fn = function()
			-- El acento propio que recordaba cada estilo (Kit/Tokens.lua) se olvida
			-- primero: si no, al cambiar de estilo volvería el suyo.
			local d = N.Datos("kit")
			d.acentos = {}
			N.PonerAjuste("ui.skin", nil)
			N.PonerAjuste("ui.classAccent", nil)
			N.PonerAjuste("ui.accent", nil)
			if K.Repintar then pcall(K.Repintar) end
		end,
	},
})

-- 1.3.0: Lya sabe contar lo de leer mejor, la pantalla limpia y los atajos.
N.AlConectar(function()
	local Lya = rawget(_G, "AlfaLya")
	if not (type(Lya) == "table" and type(Lya.Ensenar) == "function") then return end
	for _, p in ipairs({
		{ id = "bienvenida.leer", icono = "ic-info", pregunta = L["Me cuesta leer Alfa, ¿qué hago?"],
			respuesta = L["En Ajustes > Estilo y sonido prende «Letra más grande» y, si confundes el rojo con el verde, «Colores para daltonismo»."] },
		{ id = "bienvenida.quees", icono = "ic-info", pregunta = L["¿Para qué sirve cada botón?"],
			respuesta = L["Deja Alt abajo y pasa el ratón por cualquier cosa de Alfa: te digo para qué sirve. La tecla se cambia en Estilo y sonido."] },
		{ id = "bienvenida.limpia", icono = "ic-lobo", pregunta = L["¿Puedo ver el mundo sin tanta cosa en pantalla?"],
			respuesta = L["Sí: con /alfa limpia, o con tu tecla de pantalla limpia, escondo el chat, el minimapa y lo demás que elijas. Otra vez y vuelve todo."] },
		{ id = "bienvenida.teclas", icono = "ic-ajustes", pregunta = L["¿Cómo cambio las teclas de Alfa?"],
			respuesta = L["Escribe /alfa teclas: ahí están todas, y con un clic pulsas la que quieras."] },
	}) do
		p.modulo = M.ID
		pcall(Lya.Ensenar, p)
	end
end)
