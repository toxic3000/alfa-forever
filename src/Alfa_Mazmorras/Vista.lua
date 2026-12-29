-- Alfa - Mazmorras: la página en la ventana de Alfa, hecha con el Kit
-- (toxic3000 / La Jauría). GPL-3.0.
--
-- Desde la 1.0 es la única vista de las mazmorras: el diario del motor
-- (SHOW_DUNGEON) y su tarjeta de mazmorra abierta (DUNGEON_TOAST) se
-- reemplazan por esta página y por avisos del Kit (Reemplazos.lua).
--
--   Inicio      «Para tu nivel ahora» en grande: una mazmorra recomendada y su
--               botón «Prepárame» (recoge sus misiones que ya puedes tomar y te
--               lleva a la entrada). Debajo, todas por rango en tarjetas con el
--               arte de su zona, y tu progreso en corto si ya tienes.
--   Mazmorra    cabecera (arte, rango, zona, jefes vencidos) y pestañas:
--               Resumen   qué hacer ahora, sus datos, requisitos y atajos
--               Jefes     cada jefe con su estado, consejos, botín y misiones
--               Botín     por jefe, con lo que te sirve, lo que tienes y las mejoras
--               Misiones  cada una con lo que le falta (Plan.lua)
--               Consejos  antes de entrar (solo si la mazmorra los tiene)
--   Progreso    lo que llevas: mazmorras, jefes y botín (por personaje).
-- Una pestaña sin contenido no se muestra; una sección vacía tampoco, o dice
-- qué hacer para llenarla. Los ajustes viven en Ajustes > Descubrir >
-- Mazmorras (Ajustes.lua).

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = N.Textos(M.EN)
local D, P, Pz = M.D, M.P, M.Pz
local ID = D.ID

local type, pairs, ipairs, tostring, tonumber = type, pairs, ipairs, tostring, tonumber
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local format, concat, sort = string.format, table.concat, table.sort
local ESP = K.ESP
local DOT = Pz.DOT
local GUION = "\226\128\147"

local llamar = D.Llamar

local V = {}
M.V = V

local estado = {
	vista = "inicio",     -- inicio | mazmorra | progreso | tiradas | tirada (1.8.0, VistaTiradas.lua)
	clave = nil,          -- la mazmorra abierta
	pestana = "resumen",  -- resumen | jefes | botin | misiones | consejos
	rango = nil,          -- el rango elegido en Inicio
	spoiler = {},         -- key:jefe -> sus consejos a la vista sin descubrirlo
	extra = {},           -- key:jefe -> su botín poco probable a la vista
	hechas = false,       -- Misiones: las hechas a la vista
	tirada = nil,         -- 1.8.0: la tirada abierta (Ti.Clave)
	tiradasVer = nil,     -- 1.8.0: cuántas tiradas a la vista (de 20 en 20)
}
V.estado = estado

local vista, ui -- la vista de la página y sus piezas


---------------------------------------------------------------------------
-- Ayudas
---------------------------------------------------------------------------

local function rango(lo, hi)
	if type(lo) ~= "number" then return nil end
	if type(hi) ~= "number" or hi == lo then return tostring(lo) end
	return lo .. GUION .. hi
end

local function niveles(lo, hi)
	if type(lo) ~= "number" then return nil end
	if type(hi) ~= "number" or hi == lo then return format(L["Nivel %d"], lo) end
	return format(L["Niveles %s"], rango(lo, hi))
end

local function unir(lista, sep)
	local t = {}
	for _, s in ipairs(lista) do if type(s) == "string" and s ~= "" then t[#t + 1] = s end end
	return concat(t, sep or DOT)
end

local function cuantas(n, una, varias) return n == 1 and una or format(varias, n) end

local function decimal(v)
	local s = format("%.1f", v)
	if N.espanol then s = s:gsub("%.", ",") end
	return s
end

local function fecha(t)
	if type(t) ~= "number" or t <= 0 or not date then return nil end
	return date("%d/%m/%Y", t)
end

-- El color de una misión según tu nivel, como lo pinta el juego.
local function tonoNivel(nivelMision, nivel)
	if type(nivelMision) ~= "number" then return "neutro" end
	local d = nivelMision - nivel
	if d >= 5 then return "peligro" end
	if d >= 3 then return "aviso" end
	if d >= -2 then return "oro" end
	if d >= -8 then return "exito" end
	return "neutro"
end

-- 1.4.9: propias (D.EntradaEnemiga / D.CapitalEnemiga), sin el motor.
local function enemiga(key) return D.EntradaEnemiga(key) end

local function capitalEnemiga(key, lado)
	return lado and D.CapitalEnemiga(key, lado) and true or false
end

-- 1.5.0: propio (D.MejorNivel), sin Dungeons.BestAt.
local function mejorNivel(key)
	local b = D.MejorNivel(key)
	return type(b) == "number" and b or nil
end

-- Para tu nivel: dentro de su rango (desde un nivel antes) y con la entrada
-- fuera de la capital del otro bando.
local function paraTuNivel(d, nivel, lado)
	local lo, hi = d.minLevel or 1, d.maxLevel or d.minLevel or 60
	if nivel < lo - 1 or nivel > hi then return false end
	return not capitalEnemiga(d.key, lado)
end

local function sirve(e)
	if not N.Get(ID, "meSirve") then return true end
	return D.MeSirve(e.id) ~= false
end

local function abrirAjustes() if M.Ajustes then M.Ajustes.Abrir() end end

---------------------------------------------------------------------------
-- La recomendada
---------------------------------------------------------------------------

-- 1.3.7: qué tan lejos queda su entrada de donde estás, en segundos de
-- camino (la medida directa, sin armar rutas). Otro continente: una hora.
-- nil: no se puede medir (dentro de una instancia, sin entrada).
-- 1.4.9: la medida es propia (D.Lejania), ya no la del motor.
local OTRO_CONTINENTE = D.OTRO_CONTINENTE or 3600
local function lejania(d, aqui)
	local en = d.entrance
	if not (aqui and type(en) == "table" and en.map and en.x and en.y) then return nil end
	local s = D.Lejania(aqui, en)
	return type(s) == "number" and s or nil
end
V.Lejania = lejania

-- Lo que resta la distancia: otra isla pesa como dos niveles y medio; en tu
-- continente, un punto por minuto de camino (hasta 15).
local function castigoLejos(d, aqui)
	local s = lejania(d, aqui)
	if not s then return 0 end
	if s >= OTRO_CONTINENTE then return 25 end
	return min(15, s / 60)
end

local function aquiEstas() return D.Aqui() end

local function quedaAlgo(key)
	local Pm = M.ParaMi
	if Pm and Pm.CuentaGuardada and (Pm.CuentaGuardada(key) or 0) > 0 then return true end
	local e = P.Estado(key)
	return #e.recoger + e.llevas - e.listas > 0 -- (una lista para entregar afuera no pide volver)
end

local function puntaje(d, nivel, aqui)
	local lo, hi = d.minLevel or 1, d.maxLevel or d.minLevel or 60
	local best = mejorNivel(d.key) or floor((lo + hi) / 2)
	local s = -abs(best - nivel) * 10 - castigoLejos(d, aqui)
	-- (1.9.6: una ya hecha solo pierde lugar si no te queda nada ahí: ni mejoras, ni misiones)
	if D.Hecha(d.key) and not quedaAlgo(d.key) then s = s - 30 end
	local v = D.CuentaSiempre(d.key)
	if v > 0 and not D.Hecha(d.key) then s = s + 8 end
	local lado = D.Lado()
	if lado and d.quests and (d.quests[lado] or 0) > 0 then s = s + 4 end
	return s
end

-- -> d, modo ("dentro" | "nivel" | "pronto"), mejoras (1.7.7: las contadas para ti | nil) | nil
-- faltan (1.7.7, 35): lista donde se apuntan las candidatas que aún no tienen su cuenta de mejoras.
local function recomendada(lista, nivel, lado, faltan)
	local aqui = D.MazmorraActual()
	if aqui then
		for _, d in ipairs(lista) do if d.key == aqui then return d, "dentro" end end
		-- (1.9.6: adentro sin saber en qué parte: la mazmorra entera, que no va en la lista)
		if M.Partes.Partes(aqui) then return D.Info(aqui), "dentro" end
	end
	local cerca = aquiEstas()
	for _, tipo in ipairs({ "dungeon", "raid" }) do
		local cand = {}
		for _, d in ipairs(lista) do
			N.Respiro() -- (1.9.1: Planes la pide al abrirse: 20 ms de un jalón en el juego)
			if d.kind == tipo and paraTuNivel(d, nivel, lado) then cand[#cand + 1] = { d = d, p = puntaje(d, nivel, cerca) } end
		end
		if #cand > 0 then
			-- Las tres mejores por nivel ganan por lo que ya puedes recoger
			-- en ellas: «Prepárame» sirve más ahí.
			sort(cand, function(a, b) return a.p > b.p end)
			for i = 1, min(3, #cand) do
				-- 1.5.0 (paridad con la 1.4.6): solo entre las que te quedan a tu nivel (a 2 de su
				-- mejor nivel o menos). Con los datos de Alfa, las Cuevas de los Lamentos (mejor a 20)
				-- ganaban a nivel 23 al Castillo de Colmillo Oscuro (mejor a 23) por 6 misiones.
				N.Respiro()
				local d = cand[i].d
				local best = mejorNivel(d.key) or floor(((d.minLevel or 1) + (d.maxLevel or d.minLevel or 60)) / 2)
				if abs(best - nivel) <= 2 then
					local e = P.Estado(d.key)
					cand[i].p = cand[i].p + min(#e.recoger, 6) * 6 + (e.listas > 0 and 10 or 0)
					-- 1.7.7 (35): y por lo que cae para ti, con el mismo peso que las misiones. Solo lo ya contado
					-- (ParaMi.lua, con la firma de tu equipo): pintar Hoy nunca carga datos ni cuenta botín.
					local Pm = M.ParaMi
					local n = Pm and Pm.CuentaGuardada and Pm.CuentaGuardada(d.key)
					if n then
						cand[i].mejoras = n
						cand[i].p = cand[i].p + min(n, 6) * 6
					elseif faltan then
						faltan[#faltan + 1] = d.key
					end
				end
			end
			local mejor = cand[1]
			for i = 2, min(3, #cand) do if cand[i].p > mejor.p then mejor = cand[i] end end
			return mejor.d, "nivel", mejor.mejoras
		end
	end
	-- La siguiente: la que se abre primero; entre las que se abren con uno o
	-- dos niveles de diferencia, la más cercana (1.3.7).
	local sig, sigP
	for _, d in ipairs(lista) do
		if d.kind == "dungeon" and (d.minLevel or 0) > nivel and not capitalEnemiga(d.key, lado) then
			local p = -(d.minLevel or 0) * 10 - castigoLejos(d, cerca)
			if not sig or p > sigP then sig, sigP = d, p end
		end
	end
	if sig then return sig, "pronto" end
	return nil
end
-- 1.5.0 (rendimiento): Hoy pregunta esto al pintarse. Los datos de Alfa
-- (Alfa_Datos) no se cargan en ese cuadro (eran 50-100 ms y 10 MB la primera
-- vez que abrías Alfa): se piden un momento después, fuera de combate, y Hoy se
-- rehace al llegar (ALFA_DATOS_LISTOS, Inicio.lua).
local pidioDatos = false
-- (1.9.1: la cuenta puede seguir en otro cuadro; si en medio pasó algo que la cambia, no se guarda)
local genReco = 0
local function olvidarReco() V.memoRecomendada, genReco = nil, genReco + 1 end
V.Recomendada = function()
	local AD = rawget(_G, "AlfaDatos")
	if type(AD) == "table" and type(AD.Listo) == "function" and not AD.Listo() then
		-- (en pelea nada; y solo si la ventana de Alfa sigue abierta un momento después)
		local enPelea = InCombatLockdown and InCombatLockdown()
		-- 1.7.8 (22): cargar AlfaDatos (~10 MB) espera un momento libre (N.AlLibre, carril «pesado»), protegido
		-- y medido; antes iba con un C_Timer.After suelto a 1 s, aunque estuvieras saqueando.
		if not pidioDatos and not enPelea and N.Despues then
			pidioDatos = true
			local function cargar()
				pidioDatos = false
				local O = N.Ventana
				local f = O and O.Marco and O.Marco()
				if not (f and f.IsShown and f:IsShown()) then return end
				if not (InCombatLockdown and InCombatLockdown()) and type(AD.Cargar) == "function" then pcall(AD.Cargar) end
			end
			N.Despues(1, function()
				if N.AlLibre then N.AlLibre("mazmorras.datos", cargar, 4, { tipo = "pesado" }) else cargar() end
			end)
		end
		return nil
	end
	if not D.Listo() then return nil end
	-- 1.5.0 (rendimiento): Hoy la pregunta dos veces al pintarse (su tarjeta y «Una
	-- hora de caza») y cada una recorría las mazmorras de tu nivel con sus jefes: la
	-- misma respuesta se guarda unos segundos (mientras no cambie tu nivel, tu bando,
	-- dónde estás ni la mazmorra en la que estás).
	local nivel, lado = D.Nivel(), D.Lado()
	local aqui = D.MazmorraActual()
	local ahora = GetTime and GetTime() or 0
	local mapa
	if C_Map and C_Map.GetBestMapForUnit then
		local ok, v = pcall(C_Map.GetBestMapForUnit, "player")
		mapa = ok and N.LeerNumero and N.LeerNumero(v) or nil
	end
	local m = V.memoRecomendada
	if m and m.nivel == nivel and m.lado == lado and m.aqui == aqui and m.mapa == mapa and ahora - m.t < 10 then
		return m.d, m.modo, m.mejoras
	end
	local faltan, gen = {}, genReco
	local d, modo, mejoras = recomendada(D.Lista(), nivel, lado, faltan)
	if gen == genReco then V.memoRecomendada = { nivel = nivel, lado = lado, aqui = aqui, mapa = mapa, t = ahora, d = d, modo = modo, mejoras = mejoras } end
	-- 1.7.7 (35): las que aún no tienen su cuenta, después, fuera de combate y en pedazos (nunca en este cuadro).
	if #faltan > 0 and M.ParaMi and M.ParaMi.PrepararCuentas and N.Una then
		N.Una("mazmorras.cuentasRecomendada", 2.6, --[[1.8.8: su turno]] function() M.ParaMi.PrepararCuentas(faltan) end, { fueraDeCombate = true })
	end
	return d, modo, mejoras
end
N.Escuchar("ALFA_MAZMORRAS_CUENTAS", function()
	olvidarReco()
	if V.Visible and V.Visible() and estado.vista == "mazmorra" and estado.pestana == "resumen" then V.RefrescarPronto(0.1) end
end)
-- (lo que cambia la respuesta la olvida al momento)
for _, ev in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "PLAYER_LEVEL_UP", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
	N.Evento(ev, olvidarReco)
end
N.Escuchar("ALFA_DATOS_LISTOS", olvidarReco)

---------------------------------------------------------------------------
-- Tarjetas de mazmorra
---------------------------------------------------------------------------

local function datosTarjeta(d, nivel, lado, meta)
	local ins = {}
	local h = D.Hecha(d.key)
	local v, total = D.CuentaSiempre(d.key)
	if paraTuNivel(d, nivel, lado) then ins[#ins + 1] = { L["Tu nivel"], "acento" } end
	if h then
		ins[#ins + 1] = { (h.veces or 0) > 1 and format(L["Hecha %d veces"], h.veces) or L["Hecha"], "exito" }
	elseif v > 0 and total > 0 then
		ins[#ins + 1] = { format(L["%d de %d jefes"], v, total), "acento" }
	end
	if d.kind == "raid" then ins[#ins + 1] = { L["Banda"], "mazmorra" } end
	if d.forever then ins[#ins + 1] = { L["De Forever"], "mazmorra" } end
	if enemiga(d.key) then ins[#ins + 1] = { L["Entrada enemiga"], "aviso" } end
	local q = lado and d.quests and d.quests[lado] or 0
	return {
		key = d.key, nombre = d.name or d.key, insignias = ins, avance = not h and { v, total } or nil,
		meta = meta or unir({ niveles(d.minLevel, d.maxLevel), d.zoneName }),
		ayuda = q > 0 and cuantas(q, L["1 misión para tu bando."], L["%d misiones para tu bando."]) or nil,
		alClic = function() V.AbrirMazmorra(d.key) end,
	}
end

-- Llena una rejilla con tarjetas de mazmorra (su reserva: rej.tarjetas).
local function llenarTarjetas(rej, datos)
	rej.tarjetas = rej.tarjetas or {}
	local elems = {}
	for i, d in ipairs(datos) do
		local c = rej.tarjetas[i] or Pz.TarjetaMazmorra(rej)
		rej.tarjetas[i] = c
		c:Set(d)
		c:Show()
		elems[i] = c
	end
	for i = #datos + 1, #rej.tarjetas do rej.tarjetas[i]:Hide() end
	rej:SetElementos(elems)
	K.Mostrar(rej, #datos > 0)
end

---------------------------------------------------------------------------
-- Inicio
---------------------------------------------------------------------------

local RANGOS = {
	{ valor = "10", lo = 0, hi = 19, texto = "10" .. GUION .. "20" },
	{ valor = "20", lo = 20, hi = 29, texto = "20" .. GUION .. "30" },
	{ valor = "30", lo = 30, hi = 39, texto = "30" .. GUION .. "40" },
	{ valor = "40", lo = 40, hi = 49, texto = "40" .. GUION .. "50" },
	{ valor = "50", lo = 50, hi = 99, texto = "50" .. GUION .. "60" },
}

-- El rango de una mazmorra: el de la mitad de sus niveles (Castillo de
-- Colmillo Oscuro, 18-26, va con las de 20 a 30, donde uno la busca).
local function rangoDe(d)
	if d.kind == "raid" then return "bandas" end
	local lo = d.minLevel or 1
	local m = floor((lo + (d.maxLevel or lo)) / 2)
	for _, r in ipairs(RANGOS) do if m >= r.lo and m <= r.hi then return r.valor end end
	return "50"
end

local function rangoDeNivel(nivel)
	for _, r in ipairs(RANGOS) do if nivel >= r.lo and nivel <= r.hi then return r.valor end end
	return "50"
end

-- 1.8.8 (5, mazmorras): «unos 45 min dentro» / «tu mejor: 35 min dentro» | nil (la cuenta es AlfaMazmorras.Duracion)
function V.TiempoTexto(key)
	local Rs = M.ResumenVuelta
	if not (Rs and Rs.Duracion) then return nil end
	local seg, de = Rs.Duracion(key)
	if not seg then return nil end
	return format(de == "mejor" and L["tu mejor: %s dentro"] or L["unos %s dentro"], N.Duracion(seg, true))
end

-- 1.8.8 (7, mazmorras): lo que de verdad te rinde en mazmorras («Su hora», N.SuHora: la única cuenta) | nil mientras
-- no lo hayas medido (10 min o más): nada inventado. Y si rinde 2 veces o más que tus misiones, lo dice.
function V.RitmoTexto()
	local Sh = N.SuHora
	local r = type(Sh) == "table" and Sh.Ritmo and Sh.Ritmo("mazmorra") or nil
	if not (r and r.medido and (tonumber(r.xpHora) or 0) > 0) then return nil end
	local veces = Sh.Veces and Sh.Veces("mazmorra", "misiones") or nil
	if veces and veces >= 2 then
		return format(L["Tú: %s XP por hora, %d veces más que en misiones"], N.Numero(r.xpHora), floor(veces + 0.5))
	end
	return format(L["Tú: %s XP por hora"], N.Numero(r.xpHora))
end

local function accionInicio(d, modo, nivel, mejoras)
	local abrir = function() V.AbrirMazmorra(d.key) end
	local t = { icono = "ic-mazmorra", tono = "acento", titulo = d.name or d.key, alClic = abrir, lineas = 4 }
	local best = mejorNivel(d.key)
	local meta = unir({ d.zoneName, niveles(d.minLevel, d.maxLevel), best and format(L["mejor a nivel %d"], best) or nil })
	local ins = {}
	local h = D.Hecha(d.key)
	local v, total = D.CuentaSiempre(d.key)
	if modo == "dentro" then
		t.sobre = Pz.Mayus(L["Estás aquí"])
		t.texto = meta .. "\n" .. L["Mira a sus jefes y sus consejos antes de cada pelea."]
		t.accion = { texto = L["Ver sus jefes"], icono = "ic-seguir", alClic = function() V.AbrirMazmorra(d.key, "jefes") end }
	elseif modo == "pronto" then
		t.sobre = Pz.Mayus(L["Tu siguiente mazmorra"])
		local faltan = max(1, (d.minLevel or 0) - nivel)
		-- 1.3.7: con N.Plural («te falta 1 nivel»).
		t.texto = meta .. "\n" .. format(L["Se abre a nivel %d: %s. Mientras, sigue tu ruta."], d.minLevel or 0,
			N.Plural(faltan, L["te falta %d nivel"], L["te faltan %d niveles"]))
		t.accion = { texto = L["Ver la mazmorra"], icono = "ic-seguir", alClic = abrir }
		-- 1.3.7: si ya hay misiones suyas que puedes tomar, recogerlas desde ya.
		local e = P.Estado(d.key)
		if #e.recoger > 0 then
			t.texto = t.texto .. " " .. L["Algunas de sus misiones ya se pueden tomar: recógelas desde ahora."]
			t.accion = { texto = L["Recoger sus misiones ya"], icono = "ic-seguir", alClic = function() P.Preparar(d.key) end }
			t.secundaria = { texto = L["Ver la mazmorra"], alClic = abrir }
			ins[#ins + 1] = { N.Plural(#e.recoger, L["%d misión para recoger"], L["%d misiones para recoger"]), "acento" }
		end
	else
		local e = P.Estado(d.key)
		t.sobre = Pz.Mayus(L["Para tu nivel ahora"])
		if e.listas > 0 then
			t.texto = meta .. "\n" .. cuantas(e.listas, L["Terminaste 1 de sus misiones: entrégala y recoge las que siguen."],
				L["Terminaste %d de sus misiones: entrégalas y recoge las que siguen."])
			t.accion = { texto = L["Entregar misiones"], icono = "ic-seguir", alClic = function() P.Entregar(d.key) end }
		else
			t.texto = meta .. "\n" .. P.Frase(e)
			t.accion = { texto = #e.recoger > 0 and L["Prepárame"] or L["Llévame a la entrada"], icono = "ic-seguir",
				alClic = function() P.Preparar(d.key) end }
		end
		t.secundaria = { texto = L["Ver la mazmorra"], alClic = abrir }
		if #e.recoger > 0 then ins[#ins + 1] = { cuantas(#e.recoger, L["1 misión para recoger"], L["%d misiones para recoger"]), "acento" } end
		if #e.esperan > 0 then ins[#ins + 1] = { cuantas(#e.esperan, L["1 para después"], L["%d para después"]), "aviso" } end
		-- 1.7.7 (35): lo que cae para ti, si ya se contó («4 mejoras para ti»).
		if (mejoras or 0) > 0 then ins[#ins + 1] = { N.Plural(mejoras, L["%d mejora para ti"], L["%d mejoras para ti"]), "exito" } end
		-- 1.8.8 (5, mazmorras): lo que tardas tú dentro (tus vueltas; nada si aún no la haces completa)
		local tiempo = V.TiempoTexto(d.key)
		if tiempo then ins[#ins + 1] = { tiempo, "acento" } end
		local ritmo = V.RitmoTexto()
		if ritmo then ins[#ins + 1] = { ritmo, "exito" } end
	end
	if h then
		ins[#ins + 1] = { L["Ya la completaste"], "exito" }
	elseif v > 0 and total > 0 then
		ins[#ins + 1] = { format(L["%d de %d jefes"], v, total), "acento" }
	end
	if enemiga(d.key) then ins[#ins + 1] = { L["Entrada enemiga"], "aviso" } end
	t.insignias = ins
	return t
end

-- Tus números, solo los que ya tienen algo.
local function numeros(hechas, jefes, objetos, veces)
	local t = {}
	local function poner(n, icono, titulo)
		if (n or 0) > 0 then t[#t + 1] = { variante = "compacta", icono = icono, titulo = titulo, valor = tostring(n) } end
	end
	poner(hechas, "ic-mazmorra", L["Mazmorras hechas"])
	poner(jefes, "ic-huella", L["Jefes vencidos"])
	poner(objetos, "ic-bolsas", L["Objetos obtenidos"])
	poner(veces, "ic-exito", L["Veces completadas"])
	return t
end

local function construirInicio(padre)
	local t = K.Pila(padre, { espacio = ESP.l })
	t.Accion = t:Agregar(K.Tarjeta(t, { variante = "accion" }))
	-- 1.3.7: el límite de instancias por hora del juego (Cronometro.lua).
	t.Hora = t:Agregar(Pz.Nota(t, "nota", "textoSuave"), { espacio = ESP.m })
	t.Seccion = t:Agregar(K.Seccion(t, L["Todas las mazmorras"]))
	t.Rangos = t:Agregar(K.Segmentos(t, { estilo = "pildoras", alCambiar = function(v)
		estado.rango = v
		V.Refrescar()
	end }), { espacio = ESP.m })
	t.Rangos.alfaAnchoPropio = true
	t.Rejilla = t:Agregar(K.Rejilla(t, { min = 300, gap = ESP.m }), { espacio = ESP.base })
	t.SecProgreso = t:Agregar(K.Seccion(t, L["Tu progreso"], { enlace = { texto = L["Ver todo"], alClic = function() V.Ir("progreso") end } }))
	t.Progreso = t:Agregar(K.Rejilla(t, { min = 200, gap = ESP.m, variante = "compacta" }), { espacio = ESP.m })
	t.Pie = t:Agregar(Pz.Botones(t))
	t.Pie:Set({ K.Boton(t.Pie, L["Ajustes de mazmorras"], abrirAjustes, { tipo = "fantasma", tam = "chico", icono = "ic-ajustes" }) })
	return t
end

local function llenarInicio(t)
	local lista = D.Lista()
	local nivel, lado = D.Nivel(), D.Lado()
	D.RevisarTodo()
	local d, modo, mejoras = recomendada(lista, nivel, lado)
	if d then
		local datos = accionInicio(d, modo, nivel, mejoras)
		t.Accion:Set(datos)
		Pz.ArteEnTarjeta(t.Accion, d.key)
	end
	K.Mostrar(t.Accion, d ~= nil)
	local linea, tono
	if M.Crono then linea, tono = M.Crono.Linea() end
	if linea then
		t.Hora:Set(tono == "aviso" and K.Tenir("aviso", linea) or linea)
	end
	K.Mostrar(t.Hora, linea ~= nil)
	-- Los rangos con mazmorras, y sus tarjetas.
	local cuenta = {}
	for _, x in ipairs(lista) do
		local r = rangoDe(x)
		cuenta[r] = (cuenta[r] or 0) + 1
	end
	local opciones = {}
	for _, r in ipairs(RANGOS) do
		if cuenta[r.valor] then opciones[#opciones + 1] = { valor = r.valor, texto = r.texto, cuenta = cuenta[r.valor] } end
	end
	if cuenta.bandas then opciones[#opciones + 1] = { valor = "bandas", texto = L["Bandas"], cuenta = cuenta.bandas } end
	if not estado.rango or not cuenta[estado.rango] then
		estado.rango = (d and rangoDe(d)) or rangoDeNivel(nivel)
		if not cuenta[estado.rango] then estado.rango = opciones[1] and opciones[1].valor end
	end
	t.Rangos:SetOpciones(opciones)
	t.Rangos:SetValor(estado.rango)
	local datos = {}
	-- 1.3.8: lo de tu facción primero: las de entrada enemiga, al final (marcadas).
	local alFinal = {}
	for _, x in ipairs(lista) do
		if rangoDe(x) == estado.rango then
			N.Respiro()
			local dt = datosTarjeta(x, nivel, lado)
			if enemiga(x.key) then alFinal[#alFinal + 1] = dt else datos[#datos + 1] = dt end
		end
	end
	for _, dt in ipairs(alFinal) do datos[#datos + 1] = dt end
	llenarTarjetas(t.Rejilla, datos)
	K.Mostrar(t.Seccion, #opciones > 0)
	K.Mostrar(t.Rangos, #opciones > 1)
	-- Tu progreso, en corto (solo si ya hay).
	local hechas, jefes, objetos = D.Resumen()
	local hay = hechas + jefes + objetos > 0
	K.Mostrar(t.SecProgreso, hay)
	K.Mostrar(t.Progreso, hay)
	if hay then
		t.Progreso:Llenar(numeros(hechas, jefes, objetos))
	end
end

---------------------------------------------------------------------------
-- Una mazmorra: la acción de ahora y el resumen
---------------------------------------------------------------------------

local function siguienteJefe(key)
	for i, j in ipairs(D.Jefes(key)) do
		if not j.rol and not D.Vencido(key, j.id) then return j, i end
	end
	return nil
end
V.SiguienteJefe = siguienteJefe

-- 1.3.7: los jefes en el orden en que se encuentran, para el mapa de jefes.
local function datosMapa(key)
	local _, sig = siguienteJefe(key)
	local out = {}
	for i, jf in ipairs(D.Jefes(key)) do
		local desc = D.Descubierto(key, jf)
		-- (1.7.8: un jefe sin nombre todavía es «Jefe 2», no «?»)
		-- (1.7.8, mapa: su PNJ para su cara, el de los datos o el aprendido al pelear con él)
		local Pj = M.PinJefe
		local npc = desc and Pj and Pj.Npc and Pj.Npc({ jefe = jf, nombre = jf.nombre }) or nil
		-- (1.7.8, mapa: a qué minuto de esta vuelta cayó, y su id para buscarlo en el plano)
		local Bj = M.Brujula
		local seg = Bj and Bj.CuandoCayo and Bj.CuandoCayo(key, jf)
		out[#out + 1] = { n = i, nombre = desc and (jf.nombre or format(L["Jefe %d"], i)) or format(L["Jefe %d"], i), oculto = not desc,
			vencido = D.Vencido(key, jf.id) ~= nil, siguiente = i == sig, final = jf.final, npc = npc,
			id = jf.id, jefe = jf, cayo = seg and Bj.Reloj and Bj.Reloj(seg) or nil }
	end
	return out
end
V.DatosMapa = datosMapa

local function accionMazmorra(key, d, e, nivel)
	local t = { icono = "ic-mazmorra", tono = "acento" }
	local h = D.Hecha(key)
	if D.MazmorraActual() == key then
		local j, i = siguienteJefe(key)
		t.titulo = L["Estás dentro"]
		-- 1.5.7 (P1, P5): los de esta vuelta; sin saber cuántos tiene, Alfa aún los aprende.
		local Vu = M.Vuelta
		local nv, _, aprendiendo = 0, nil, false
		if Vu then nv, _, aprendiendo = Vu.Cuenta(key) end
		if j then
			local nombre = D.Descubierto(key, j) and j.nombre or format(L["el jefe %d"], i)
			t.texto = format(L["Sigue: %s. Lee sus consejos antes de la pelea."], nombre or "?")
		elseif aprendiendo then
			t.texto = nv > 0 and format(L["Alfa aprende sus jefes al pelear con ellos: llevas %d."], nv) or L["Alfa aprende sus jefes al pelear con ellos."]
		else
			t.texto = L["Ya vencieron a todos sus jefes. Si tienes misiones listas, entrégalas al salir."]
		end
		-- 1.3.7: cuánto llevas en esta vuelta y tu récord.
		local Cr = M.Crono
		local c = Cr and Cr.Estado().dentro
		if c and c.key == key then
			local rec = Cr.Record(key)
			t.texto = t.texto .. "\n" .. (rec and format(L["Llevas %s aquí; tu récord es %s."], N.Duracion(c.seg), N.Duracion(rec))
				or format(L["Llevas %s aquí."], N.Duracion(c.seg)))
		end
		t.estado = { texto = L["Dentro"], tono = "mazmorra" }
		t.accion = { texto = L["Ver los jefes"], icono = "ic-seguir", alClic = function() V.Pestana("jefes") end }
		-- 1.3.9: el mapa por dentro (MapaDentro.lua).
		-- (1.5.7, plano H1: solo si hay un plano que enseñar)
		if M.MapaDentro and M.MapaDentro.HayPlano and M.MapaDentro.HayPlano(key) then t.secundaria = { texto = L["Mapa por dentro"], alClic = function() M.MapaDentro.Abrir() end } end
	elseif e.listas > 0 then
		t.tono = "exito"
		t.titulo = cuantas(e.listas, L["Tienes 1 misión lista para entregar"], L["Tienes %d misiones listas para entregar"])
		t.texto = L["Te llevo a quien recibe cada una y recoges las que siguen."]
		t.estado = { texto = L["Para entregar"], tono = "exito" }
		t.accion = { texto = L["Entregar misiones"], icono = "ic-seguir", alClic = function() P.Entregar(key) end }
		t.secundaria = { texto = L["Ver las misiones"], alClic = function() V.Pestana("misiones") end }
	elseif nivel < (d.minLevel or 1) - 1 then
		t.tono = "aviso"
		t.titulo = L["Todavía es pronto"]
		local partes = { format(L["Es para niveles %s y vas en el %d: te faltan %d niveles."], rango(d.minLevel, d.maxLevel) or "?", nivel, (d.minLevel or 1) - nivel) }
		local w = P.FrasesEspera(e)
		if w then partes[#partes + 1] = w end
		t.estado = { texto = format(L["Desde nivel %d"], d.minLevel or 1), tono = "aviso" }
		t.secundaria = { texto = L["Llévame a la entrada"], alClic = function() P.Entrada(key) end }
		-- 1.3.7: lo que ya se puede tomar se recoge desde ahora.
		if #e.recoger > 0 then
			partes[#partes + 1] = format(L["Ya puedes tomar %d de sus misiones."], #e.recoger)
			t.accion = { texto = L["Recoger sus misiones ya"], icono = "ic-seguir", alClic = function() P.Preparar(key) end }
		end
		t.texto = concat(partes, " ")
	else
		local n = #e.recoger
		if n > 0 then
			t.titulo = L["Prepárate para entrar"]
			t.estado = { texto = cuantas(n, L["1 para recoger"], L["%d para recoger"]), tono = "acento" }
		elseif h then
			t.titulo = L["Ya la completaste"]
			t.estado = { texto = L["Hecha"], tono = "exito" }
		else
			t.titulo = L["Lista para entrar"]
		end
		t.texto = P.Frase(e)
		if h and n == 0 then t.texto = t.texto .. " " .. L["Repítela por su botín o para ayudar a tu manada."] end
		t.accion = { texto = n > 0 and L["Prepárame"] or L["Llévame a la entrada"], icono = "ic-seguir", alClic = function() P.Preparar(key) end }
		if n > 0 then t.secundaria = { texto = L["Solo la entrada"], alClic = function() P.Entrada(key) end } end
	end
	-- 1.9.6 (6): las que se quedan grises al subir (sin otro aviso: aquí y en su renglón de Mis misiones)
	local gris = D.MazmorraActual() ~= key and P.FraseGris(key) or nil
	if gris then t.texto = (t.texto or "") .. "\n" .. K.Tenir("aviso", gris) end
	local en = enemiga(key)
	if en then t.texto = (t.texto or "") .. "\n" .. K.Tenir("aviso", en) end
	t.lineas = 5
	return t
end

local NOMBRE_REQ = { attunement = L["Requisito"], key = L["Llave"], item = L["Objeto"] }

local function construirResumen(padre)
	local r = K.Pila(padre, { espacio = ESP.l })
	r.Estado = r:Agregar(K.Tarjeta(r, { variante = "estado" }))
	-- 1.3.9: la lista de cotejo de «Prepárame» (Cotejo.lua), que se va marcando.
	r.SecCotejo = r:Agregar(K.Seccion(r, L["Antes de entrar"]))
	r.Cotejo = r:Agregar(K.Rejilla(r, { min = 300, gap = ESP.s, variante = "compacta" }), { espacio = ESP.s })
	-- 1.3.7: el camino de sus jefes (dentro, o si ya venciste alguno).
	r.Mapa = r:Agregar(Pz.MapaJefes(r))
	r.Datos = r:Agregar(K.Rejilla(r, { min = 260, gap = ESP.m, variante = "compacta" }))
	-- 1.5.7 (P4): tus últimas vueltas aquí, completas o no (Resumen.lua).
	r.SecVueltas = r:Agregar(K.Seccion(r, L["Tus vueltas"]))
	r.Vueltas = r:Agregar(K.Rejilla(r, { min = 300, gap = ESP.s, variante = "compacta" }), { espacio = ESP.s })
	r.SecReq = r:Agregar(K.Seccion(r, L["Requisitos y llaves"]))
	r.Req = r:Agregar(K.Rejilla(r, { min = 300, gap = ESP.m }), { espacio = ESP.m })
	r.Botones = r:Agregar(Pz.Botones(r))
	local B = r.Botones
	-- 1.3.9: el botón tenía el mismo nombre que el mapa de los jefes (r.Mapa) y lo
	-- tapaba: el camino de los jefes nunca salía en el resumen.
	r.VerMapa = K.Boton(B, L["Ver en el mapa"], function()
		local k = estado.clave
		-- (U26) el mapa del juego no se abre en combate: al terminar la pelea.
		if InCombatLockdown and InCombatLockdown() and N.FueraDeCombate then
			N.FueraDeCombate("mazmorras.verMapa", function() D.VerEntradaEnMapa(k) end)
			if K.Aviso then K.Aviso({ titulo = L["Lo abro en cuanto termine la pelea."], icono = "ic-reloj", tono = "neutro", duracion = 6 }) end
			return
		end
		D.VerEntradaEnMapa(k)
	end,
		{ tipo = "fantasma", tam = "chico", icono = "ic-mapa" })
	r.Antes = K.Boton(B, L["Ya la hice antes"], function()
		local k = estado.clave
		K.Dialogo({ titulo = L["¿Ya hiciste esta mazmorra?"], lobo = "atento",
			texto = format(L["Se descubren todos los jefes de %s, como si la hubieras terminado. Si te equivocas, puedes olvidar tu progreso aquí."], D.Nombre(k)),
			aceptar = L["Sí, ya la hice"], alAceptar = function() D.MarcarAntes(k) end })
	end, { tipo = "fantasma", tam = "chico", icono = "ic-exito" })
	r.Olvidar = K.Boton(B, L["Olvidar mi progreso aquí"], function()
		local k = estado.clave
		K.Dialogo({ titulo = L["¿Olvidar tu progreso?"], peligro = true,
			texto = format(L["Se borran los jefes vencidos, las veces completada y el botín anotado de %s para este personaje."], D.Nombre(k)),
			aceptar = L["Olvidar"], alAceptar = function() D.Olvidar(k) end })
	end, { tipo = "fantasma", tam = "chico", icono = "ic-cerrar" })
	-- 1.2.9: «Listo para la mazmorra» de Alfa_Inicio (equipo, bolsas, comida, lo de tu clase).
	r.Revisar = K.Boton(B, L["Revisar"], function()
		local I = rawget(_G, "AlfaInicio")
		if type(I) == "table" and type(I.RevisarMazmorra) == "function" then llamar(I.RevisarMazmorra, D.Nombre(estado.clave)) end
	end, { tipo = "fantasma", tam = "chico", icono = "ic-lista",
		ayuda = L["Mira si llevas lo que hace falta: el equipo reparado, espacio, comida y lo de tu clase."] })
	-- 1.7.9 (54): «Lo que cae aquí»: lo que sueltan sus enemigos y jefes en la Enciclopedia (por datos, no por los
	-- globos secretos de adentro). Antes eran 3-4 clics en la Enciclopedia. En pelea, al terminar.
	r.Botin = K.Boton(B, L["Lo que cae aquí"], function() V.BotinDe(estado.clave) end, { tipo = "fantasma", tam = "chico", icono = "ic-raros",
		ayuda = L["Lo que sueltan sus enemigos y jefes, de lo más probable a lo menos."] })
	B:Set({ r.Botin, r.Revisar, r.VerMapa, r.Antes, r.Olvidar })
	return r
end

-- 1.3.9: la lista de cotejo, como tarjetas chicas: lo hecho con su palomita,
-- lo que falta con su botón (todo con tu clic).
-- 1.7.9 (54): el botín de toda la mazmorra (sus enemigos), en la Enciclopedia. -> true si se pudo
local function botinRef(key)
	local mapa = D.MapaDe(key)
	local E = rawget(_G, "AlfaEnciclopedia")
	if not (mapa and type(E) == "table" and type(E.BotinZona) == "function") then return nil end
	return "m" .. mapa, E
end
V.BotinRef = botinRef
function V.BotinDe(key)
	local ref, E = botinRef(key)
	if not ref then return false end
	if InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("mazmorras.botinAqui", function() N.Intentar("mazmorras.botinAqui", E.BotinZona, ref) end)
		if K.Aviso then K.Aviso({ titulo = L["Lo abro en cuanto termine la pelea."], icono = "ic-reloj", tono = "neutro", duracion = 6 }) end
		return true
	end
	local ok = N.Intentar("mazmorras.botinAqui", E.BotinZona, ref)
	return ok and true or false
end

local function tarjetasCotejo(key)
	local Ct = M.Cotejo
	if not Ct then return {}, 0, 0 end
	local out = {}
	for _, x in ipairs(Ct.Lista(key)) do
		local ac = x.accion
		local toca = ac and (not x.hecho or x.siempre) -- (1.9.6, 8: «Voy de tanque» se cambia aunque no te falte nada)
		out[#out + 1] = { variante = "compacta", icono = x.hecho and "ic-exito" or "ic-reloj", tono = x.hecho and "exito" or "acento",
			titulo = x.texto, valor = toca and ac.texto or nil,
			alClic = toca and ac.alClic or nil,
			ayuda = toca and ((x.ayuda and (x.ayuda .. "\n") or "") .. format(L["Clic: %s."], ac.texto)) or nil }
	end
	return out, Ct.Progreso(key)
end
V.TarjetasCotejo = tarjetasCotejo

local function llenarResumen(r, key, d, e, nivel, lado)
	r.Estado:Set(accionMazmorra(key, d, e, nivel))
	local dentro = D.MazmorraActual() == key
	local cot, hechos, total = {}, 0, 0
	if not dentro then cot, hechos, total = tarjetasCotejo(key) end
	r.Cotejo:Llenar(cot)
	r.SecCotejo:Set(L["Antes de entrar"], { cuenta = #cot > 0 and format(L["%d de %d"], hechos, total) or nil })
	K.Mostrar(r.SecCotejo, #cot > 0)
	K.Mostrar(r.Cotejo, #cot > 0)
	local v, total = D.Cuenta(key)
	local h = D.Hecha(key)
	local verMapa = total > 1 and (D.MazmorraActual() == key or v > 0)
	if verMapa then r.Mapa:Set(datosMapa(key)) end
	K.Mostrar(r.Mapa, verMapa)
	-- Sus datos: solo los que dicen algo y no están ya en la cabecera (rango,
	-- mejor nivel, jefes vencidos).
	local datos = {}
	local tuyas = 0
	for _, f in ipairs(e.lista) do if f.grupo ~= "otras" and f.grupo ~= "hechas" then tuyas = tuyas + 1 end end
	if tuyas > 0 then
		datos[#datos + 1] = { variante = "compacta", icono = "ic-misiones", titulo = L["Misiones para ti"], valor = tostring(tuyas),
			texto = #e.recoger > 0 and cuantas(#e.recoger, L["1 para recoger ahora"], L["%d para recoger ahora"]) or nil }
	end
	-- 1.9.6 (5): lo que te mejora aquí, junto: seguro (misiones) y por suerte (jefes). Si aún no se cuenta, se cuenta
	-- aparte, en pedazos, y la página se rehace al terminar.
	local Pm = M.ParaMi
	local n, seguras = nil, 0
	if Pm and Pm.CuentaGuardada then n, seguras = Pm.CuentaGuardada(key) end
	if Pm and not n then
		N.Una("mazmorras.cuentasPagina", 0.5, function() Pm.PrepararCuentas({ key }) end, { fueraDeCombate = true })
	elseif (n or 0) > 0 then
		local azar = n - seguras
		local de = seguras > 0 and N.Plural(seguras, L["%d segura por misión"], L["%d seguras por misión"]) or nil
		local por = azar > 0 and N.Plural(azar, L["%d de jefe, por suerte"], L["%d de jefes, por suerte"]) or nil
		datos[#datos + 1] = { variante = "compacta", icono = "ic-raros", titulo = L["Mejoras para ti"], valor = tostring(n),
			texto = unir({ de, por }), ayuda = L["Clic: cuáles son y quién las da."], alClic = function() V.Pestana("botin") end }
	end
	local xs = D.XPMisiones(key)
	if type(xs) == "table" and not xs.maxed and (xs.levels or 0) >= 0.1 then
		datos[#datos + 1] = { variante = "compacta", icono = "ic-nivel", titulo = L["Sus misiones dan"], valor = format(L["+%s niveles"], decimal(xs.levels)) }
	end
	if h and (h.veces or 0) > 0 then
		datos[#datos + 1] = { variante = "compacta", icono = "ic-exito", titulo = L["Veces completada"], valor = tostring(h.veces) }
	end
	-- 1.3.7: tu récord (Cronometro.lua).
	local cr = M.Crono and M.Crono.Datos(key)
	if cr and cr.mejor then
		datos[#datos + 1] = { variante = "compacta", icono = "ic-reloj", titulo = L["Tu récord"], valor = N.Duracion(cr.mejor),
			texto = cr.ultima and cr.ultima ~= cr.mejor and format(L["La última: %s"], N.Duracion(cr.ultima)) or nil }
	end
	-- 1.4.3 (50): el botín que te tocó en tus vueltas aquí (Resumen.lua).
	local hv = M.ResumenVuelta and M.ResumenVuelta.Historial and M.ResumenVuelta.Historial(key)
	if hv and (hv.objetos or 0) > 0 then
		local ult = hv.botin and hv.botin[1] and D.Objeto({ id = hv.botin[1] })
		datos[#datos + 1] = { variante = "compacta", icono = "ic-bolsas", titulo = L["Tu botín aquí"], valor = tostring(hv.objetos),
			texto = ult and ult.nombre and format(L["Lo último: %s"], ult.nombre) or nil }
	end
	if M.Rendir then datos[#datos + 1] = M.Rendir.Tarjeta(key) end -- (1.9.6)
	r.Datos:Llenar(datos)
	K.Mostrar(r.Datos, #datos > 0)
	-- 1.5.7 (P4): «Tus vueltas»: las últimas 5, con fecha, tiempo, jefes, si quedó completa y tus caídas.
	local vueltas = { M.Rendir and M.Rendir.Abierta(key) } -- (1.9.6: la que sigue abierta, primero)
	local Rv = M.ResumenVuelta
	for _, u in ipairs(hv and hv.ultimas or {}) do
		local titulo, texto, completa = Rv.LineaVuelta(u)
		if titulo then
			vueltas[#vueltas + 1] = { variante = "compacta", icono = completa and "ic-exito" or "ic-reloj", tono = completa and "exito" or "neutro",
				titulo = titulo ~= "" and titulo or L["Una vuelta"], texto = texto }
		end
	end
	-- 1.9.6: las vueltas de antes, cuando el Monasterio (o La Masacre) se contaba entero: no se pierden ni se reparten.
	local entera = M.Partes.Madre(key)
	local antes = entera and Rv and Rv.LineaHistorial(entera)
	if antes then
		vueltas[#vueltas + 1] = { variante = "compacta", icono = "ic-reloj", tono = "neutro", titulo = D.Nombre(entera) or entera,
			texto = format(L["Antes, con todas sus partes juntas: %s"], antes) }
	end
	r.Vueltas:Llenar(vueltas)
	r.SecVueltas:Set(L["Tus vueltas"], { cuenta = hv and (hv.n or 0) > #vueltas and tostring(hv.n) or nil })
	K.Mostrar(r.SecVueltas, #vueltas > 0)
	K.Mostrar(r.Vueltas, #vueltas > 0)
	-- Requisitos y llaves (sobre todo de las bandas).
	local reqs = {}
	-- 1.5.0: los requisitos propios (D.Requisitos), sin Dungeons.Attunements.
	for _, a in ipairs(D.Requisitos(key, lado)) do
		local st = D.EstadoRequisito(a)
		local listo = type(st) == "table" and st.done
		local falta = type(st) == "table" and st.left or nil
		reqs[#reqs + 1] = {
			icono = a.kind == "key" and "ic-exito" or "ic-ruta", tono = listo and "exito" or "aviso",
			sobre = Pz.Mayus(listo and L["Ya lo tienes"] or (falta and falta > 0 and cuantas(falta, L["Te falta 1 paso"], L["Te faltan %d pasos"]) or L["Pendiente"])),
			titulo = a.name or "?", texto = a.note,
			insignias = { { NOMBRE_REQ[a.kind] or L["Requisito"], "neutro" } },
			secundaria = not listo and falta ~= 0 and a.quests and a.quests[1] and { texto = L["Guíame"], alClic = function()
				-- (sin "x and f()": el and se queda solo con el primer valor y perdía el porqué)
				local ok, porque = D.GuiarRequisito(a)
				if ok then if N.EmpezarRuta then N.EmpezarRuta() else N.PonerAjuste("ui.shown", true) end
				elseif porque == "combat" and N.FueraDeCombate then
					N.FueraDeCombate("mazmorras.requisito", function() if D.GuiarRequisito(a) and N.EmpezarRuta then N.EmpezarRuta() end end)
					if K.Aviso then K.Aviso({ titulo = L["Lo hago en cuanto termine la pelea."], icono = "ic-reloj", tono = "neutro", duracion = 6 }) end
				elseif porque ~= "dicho" and K.Aviso then K.Aviso({ titulo = L["No pude armar esa guía"], icono = "ic-alerta", tono = "aviso" }) end
			end } or nil,
		}
	end
	r.Req:Llenar(reqs)
	K.Mostrar(r.SecReq, #reqs > 0)
	K.Mostrar(r.Req, #reqs > 0)
	-- Atajos pequeños.
	r.Antes:SetShown(D.Historia() and not h and total > 0)
	r.Olvidar:SetShown(h ~= nil or (D.CuentaSiempre(key)) > 0)
	r.VerMapa:SetShown(d.entrance ~= nil)
	r.Botin:SetShown(botinRef(key) ~= nil) -- (1.7.9, 54)
	local I = rawget(_G, "AlfaInicio")
	r.Revisar:SetShown(type(I) == "table" and type(I.RevisarMazmorra) == "function")
	K.Mostrar(r.Botones, r.Botones:Hay())
end

---------------------------------------------------------------------------
-- Jefes
---------------------------------------------------------------------------

local ROL_JEFE = { rare = { L["Raro"], "raro" }, event = { L["Evento"], "neutro" }, optional = { L["Opcional"], "neutro" } }

-- Los títulos de las misiones de un jefe que son tuyas.
local function misionesDeJefe(key, j, tuyas)
	local t = {}
	for _, q in ipairs(type(j.misiones) == "table" and j.misiones or {}) do
		local f = type(q) == "table" and tuyas[q.id]
		if f and f.grupo ~= "otras" then
			t[#t + 1] = P.Citar(f.q.title) .. (f.grupo == "hechas" and (" " .. K.Tenir("exito", "\226\156\147")) or "")
		end
	end
	if #t == 0 then return nil end
	return format(#t == 1 and L["Misión: %s"] or L["Misiones: %s"], concat(t, ", "))
end

local function construirJefes(padre)
	local j = K.Pila(padre, { espacio = ESP.m })
	j.Nota = j:Agregar(Pz.Nota(j, "nota", "textoSuave"))
	-- 1.3.6: apagar el modo historia ahí mismo (antes decía «en Ajustes»).
	j.Apagar = j:Agregar(K.Boton(j, L["Apagar el modo historia"], function() N.Set(ID, "historia", false) end,
		{ tipo = "secundario", tam = "chico", icono = "ic-ajustes" }), { espacio = ESP.s })
	j.Mapa = j:Agregar(Pz.MapaJefes(j), { espacio = ESP.s })
	j.Lista = j:Agregar(K.Pila(j, { espacio = ESP.m }))
	j.jefes = {}
	return j
end

local function llenarJefes(j, key, e)
	local jefes = D.Jefes(key)
	local tuyas = {}
	for _, f in ipairs(e.lista) do tuyas[f.q.id] = f end
	if #jefes > 1 then j.Mapa:Set(datosMapa(key)) end
	K.Mostrar(j.Mapa, #jefes > 1)
	local ocultos = 0
	for i, jf in ipairs(jefes) do
		local b = j.jefes[i]
		if not b then
			b = j.Lista:Agregar(Pz.BloqueJefe(j.Lista))
			j.jefes[i] = b
		end
		local desc = D.Descubierto(key, jf)
		local venc = D.Vencido(key, jf.id) ~= nil
		local llave = key .. ":" .. jf.id
		local ins = {}
		if jf.final and desc then ins[#ins + 1] = { L["Jefe final"], "mazmorra" } end
		local rol = ROL_JEFE[jf.rol or ""]
		if rol then ins[#ins + 1] = rol end
		if venc then ins[#ins + 1] = { L["Vencido"], "exito" } end
		local datos = {
			n = i, oculto = not desc, vencido = venc, insignias = ins,
			nombre = desc and (jf.nombre or "?") or format(L["Jefe %d por descubrir"], i),
			nivel = desc and type(jf.nivel) == "number" and jf.nivel or nil,
		}
		local ver = desc or estado.spoiler[llave]
		if not desc then
			ocultos = ocultos + 1
			datos.nota = jf.rol and L["Los jefes opcionales y raros se descubren al terminar la mazmorra."]
				or L["Vence a este jefe para descubrir su nombre y su botín."]
			if jf.consejos and not ver then
				datos.verConsejos = function()
					estado.spoiler[llave] = true
					V.Refrescar()
				end
			end
		end
		if ver and jf.consejos then datos.consejos = jf.consejos end
		if desc then
			local principal = D.BotinDe(key, jf)
			local iconos = {}
			for _, it in ipairs(principal) do
				if sirve(it) then iconos[#iconos + 1] = { id = it.id, calidad = it.calidad } end
			end
			if #iconos > 0 then
				datos.botin = iconos
				datos.alMas = function() V.Pestana("botin") end
			elseif not jf.npc and not jf.objeto then
				datos.nota = L["Es un grupo: cada uno suelta su propio botín."]
			end
			datos.misiones = misionesDeJefe(key, jf, tuyas)
			-- 1.5.7 (H8): tu historial con este jefe (Intentos.lua): «Lo venciste 4 veces · caíste 2».
			local Iv = M.Intentos
			local hi = Iv and Iv.Historial and Iv.Historial(key, jf.id, jf.encuentro)
			local gan, cae = hi and tonumber(hi.victorias) or 0, hi and tonumber(hi.caidas) or 0
			if gan + cae > 0 and not datos.nota then
				local partes = {}
				if gan > 0 then partes[#partes + 1] = N.Plural(gan, L["Lo venciste %d vez"], L["Lo venciste %d veces"]) end
				if cae > 0 then partes[#partes + 1] = N.Plural(cae, L["caíste %d vez"], L["caíste %d veces"]) end
				datos.nota = table.concat(partes, " \194\183 ")
			end
		end
		b:Set(datos)
		K.Mostrar(b, true)
	end
	for i = #jefes + 1, #j.jefes do K.Mostrar(j.jefes[i], false) end
	if ocultos > 0 then
		-- 1.3.6: sin «en Ajustes»: el botón de abajo lo apaga.
		j.Nota:Set(cuantas(ocultos, L["Modo historia: 1 jefe por descubrir. Vence a cada uno para ver su nombre y su botín."],
			L["Modo historia: %d jefes por descubrir. Vence a cada uno para ver su nombre y su botín."]))
	end
	K.Mostrar(j.Nota, ocultos > 0)
	K.Mostrar(j.Apagar, ocultos > 0)
end

---------------------------------------------------------------------------
-- Botín
---------------------------------------------------------------------------

-- Lo que muestra una celda de un objeto del botín.
local function datosCelda(e, key, nombreJefe, jefe)
	local o = D.Objeto(e)
	-- Sin huecos: unir() va con ipairs, y un objeto sin ranura (receta, de
	-- misión) dejaba { nil, tipo } y perdía el tipo, el nivel y el jefe.
	local sub = {}
	if o.ranura then sub[#sub + 1] = o.ranura end
	if o.tipo then sub[#sub + 1] = o.tipo end
	if type(o.req) == "number" and o.req > 1 then sub[#sub + 1] = format(L["Niv. %d"], o.req) end
	if nombreJefe then sub[#sub + 1] = nombreJefe end
	-- 1.5.0 (C8): lo que viste tú, junto al % de los datos.
	local salio, abiertos = D.Visto(tonumber(e.jefe), e.id)
	if abiertos then sub[#sub + 1] = format(L["visto por ti: %d de %d"], salio, abiertos) end
	local c = { id = e.id, nombre = o.nombre, calidad = o.calidad, icono = o.icono, sub = unir(sub), chance = e.chance }
	if D.Obtenido(e, key) then
		c.marca = "tienes"
	else
		local mejora, _, nivel = D.Mejora(e.id)
		if mejora then
			c.marca = "mejora"
		elseif nivel then
			c.marca, c.marcaTexto = "luego", format(L["Desde nivel %d"], nivel)
		end
		-- 1.9.9 (6): una que te mejora la puedes perseguir: va a tus Planes y se cuentan tus intentos.
		local Pg = M.Perseguir
		if Pg and jefe and (c.marca or Pg.Busco(e.id)) then Pg.Celda(c, e, key, jefe) end
	end
	return c
end

local function llenarCeldas(rej, lista)
	rej.celdas = rej.celdas or {}
	local elems = {}
	for i, c in ipairs(lista) do
		local x = rej.celdas[i] or Pz.Celda(rej)
		rej.celdas[i] = x
		x:Set(c)
		x:Show()
		elems[i] = x
	end
	for i = #lista + 1, #rej.celdas do rej.celdas[i]:Hide() end
	rej:SetElementos(elems)
	K.Mostrar(rej, #lista > 0)
end

local function construirBotin(padre)
	local b = K.Pila(padre, { espacio = ESP.l })
	b.Filtro = b:Agregar(K.Segmentos(b, { estilo = "pildoras", alCambiar = function(v) N.Set(ID, "meSirve", v == "mio") end }))
	b.Filtro.alfaAnchoPropio = true
	b.Lista = b:Agregar(K.Pila(b, { espacio = ESP.l }))
	b.grupos = {}
	b.Nota = b:Agregar(Pz.Nota(b, "nota", "textoTenue"))
	b.Vacio = b:Agregar(K.Vacio(b, { lobo = "vacio" }))
	return b
end

local function grupoBotin(b, i)
	local g = b.grupos[i]
	if g then return g end
	g = b.Lista:Agregar(K.Pila(b.Lista, { espacio = ESP.s }))
	g.Seccion = g:Agregar(K.Seccion(g, ""))
	g.Rejilla = g:Agregar(K.Rejilla(g, { min = 280, gap = ESP.s }))
	b.grupos[i] = g
	return g
end

local function llenarBotin(b, key)
	local jefes = D.Jefes(key)
	local todos, mios, ocultos = 0, 0, 0
	local esperan = false -- 1.9.1: algún objeto sin datos todavía
	local grupos = {}
	local meSirve = N.Get(ID, "meSirve") and true or false
	for _, jf in ipairs(jefes) do
		local principal, extra = D.BotinDe(key, jf)
		if D.Descubierto(key, jf) then
			local vis, ext = {}, {}
			for _, it in ipairs(principal) do
				todos = todos + 1
				local si, por = D.MeSirve(it.id)
				local ok = si ~= false
				if por == "espera" then esperan = true end
				if ok then mios = mios + 1 end
				if not meSirve or ok then vis[#vis + 1] = it end
			end
			for _, it in ipairs(extra) do
				if sirve(it) then ext[#ext + 1] = it
				elseif select(2, D.MeSirve(it.id)) == "espera" then esperan = true end
			end
			if #vis + #ext > 0 then grupos[#grupos + 1] = { j = jf, vis = vis, ext = ext } end
		else
			ocultos = ocultos + #principal
		end
	end
	-- 1.9.6 (5): lo seguro, primero: lo que te dan sus misiones y te mejora (los jefes sueltan por suerte, con su %).
	local premios = M.ParaMi and M.ParaMi.Premios and M.ParaMi.Premios(key) or {}
	if #premios > 0 then
		local vis = {}
		for i, p in ipairs(premios) do vis[i] = { id = p.id, segura = format(L["Segura, por %s"], P.Citar(p.q.title)) } end
		todos, mios = todos + #vis, mios + #vis
		table.insert(grupos, 1, { j = { id = "misiones", nombre = L["Recompensas de sus misiones"] }, vis = vis, ext = {} })
	end
	-- Si algo no llega nunca, al vencer la espera se repinta sin él.
	if esperan then N.Una("mazmorras.botinEspera", D.ESPERA_DATOS + 0.5, function() V.Refrescar() end) end
	b.Filtro:SetOpciones({
		{ valor = "todo", texto = L["Todo"], cuenta = todos },
		{ valor = "mio", texto = L["Lo que me sirve"], cuenta = not esperan and mios or nil,
			ayuda = L["Solo lo que tu clase puede usar y le conviene a tu especialización."] },
	})
	b.Filtro:SetValor(meSirve and "mio" or "todo")
	K.Mostrar(b.Filtro, todos > 0)
	local sePuede = false
	for i, g in ipairs(grupos) do
		local x = grupoBotin(b, i)
		local llave = key .. ":" .. g.j.id
		local abierto = estado.extra[llave]
		local enlace
		if #g.ext > 0 then
			enlace = { texto = abierto and L["Ocultar lo poco probable"] or format(L["Poco probable (%d)"], #g.ext), alClic = function()
				estado.extra[llave] = not estado.extra[llave] or nil
				V.Refrescar()
			end }
		end
		x.Seccion:Set(g.j.nombre or "?", { cuenta = #g.vis, enlace = enlace })
		local celdas = {}
		for _, it in ipairs(g.vis) do celdas[#celdas + 1] = datosCelda(it, key, it.segura, not it.segura and g.j or nil) end
		if abierto then for _, it in ipairs(g.ext) do celdas[#celdas + 1] = datosCelda(it, key, nil, g.j) end end
		for _, c in ipairs(celdas) do if c.alClic then sePuede = true end end
		llenarCeldas(x.Rejilla, celdas)
		K.Mostrar(x, true)
	end
	for i = #grupos + 1, #b.grupos do K.Mostrar(b.grupos[i], false) end
	K.Mostrar(b.Lista, #grupos > 0)
	local nota = {}
	if sePuede then nota[1] = L["Clic en una que te mejora: la pongo en tus Planes y cuento tus intentos."] end
	if ocultos > 0 and #grupos > 0 then
		nota[#nota + 1] = cuantas(ocultos, L["1 objeto más es de un jefe que aún no descubres."], L["%d objetos más son de jefes que aún no descubres."])
	end
	if #nota > 0 then b.Nota:Set(table.concat(nota, " ")) end
	K.Mostrar(b.Nota, #nota > 0)
	if #grupos == 0 then
		if meSirve and esperan then
			b.Vacio:Set({ lobo = "dormido", titulo = L["Cargando…"],
				accion = { texto = L["Ver todo"], alClic = function() N.Set(ID, "meSirve", false) end } })
		elseif meSirve and todos > 0 then
			b.Vacio:Set({ lobo = "vacio", titulo = L["Nada de esto le sirve a tu clase"], texto = L["Cambia a «Todo» para ver su botín completo."],
				accion = { texto = L["Ver todo"], alClic = function() N.Set(ID, "meSirve", false) end } })
		elseif ocultos > 0 then
			-- 1.3.6: con el botón que apaga el modo historia.
			b.Vacio:Set({ lobo = "dormido", titulo = L["Su botín está por descubrir"], texto = L["Vence a sus jefes para ver lo que sueltan, o apaga el modo historia."],
				accion = { texto = L["Apagar el modo historia"], alClic = function() N.Set(ID, "historia", false) end } })
		else
			b.Vacio:Set({ lobo = "vacio", titulo = L["No se conoce su botín"], texto = L["Los datos de Alfa no traen botín propio de sus jefes."] })
		end
	end
	K.Mostrar(b.Vacio, #grupos == 0)
	return todos + ocultos
end

-- Cuánto botín tiene (para saber si su pestaña se muestra).
local function hayBotin(key)
	for _, jf in ipairs(D.Jefes(key)) do
		local principal, extra = D.BotinDe(key, jf)
		if #principal + #extra > 0 then return true end
	end
	return false
end

---------------------------------------------------------------------------
-- Misiones
---------------------------------------------------------------------------

local GRUPOS = {
	{ clave = "recoger", titulo = L["Para recoger ahora"] },
	{ clave = "registro", titulo = L["En tu registro"] },
	{ clave = "cadena", titulo = L["Piden otras antes"] }, -- (1.9.6, 4)
	{ clave = "despues", titulo = L["Todavía no"] },
	{ clave = "otras", titulo = L["No son para ti"] },
	{ clave = "hechas", titulo = L["Hechas"], compacta = true },
}

local function construirMisiones(padre)
	local m = K.Pila(padre, { espacio = ESP.l })
	m.Nota = m:Agregar(Pz.Nota(m, "nota", "textoSuave"))
	m.grupos = {}
	for _, g in ipairs(GRUPOS) do
		local x = m:Agregar(K.Pila(m, { espacio = ESP.m }))
		x.Seccion = x:Agregar(K.Seccion(x, g.titulo))
		x.Rejilla = x:Agregar(K.Rejilla(x, { min = g.compacta and 260 or 300, gap = ESP.m, variante = g.compacta and "compacta" or "normal" }))
		m.grupos[g.clave] = x
	end
	return m
end

-- 1.9.6 (5): «Te da X: mejora +12 % para ti» | nil
local function textoPremio(q)
	local Pm = M.ParaMi
	local p
	for _, x in ipairs(Pm and Pm.PremiosDe and Pm.PremiosDe(q) or {}) do
		if not p or (x.mejora and not p.mejora) then p = x end
	end
	if not p then return nil end
	local que = p.elegir and L["Elige %s"] or L["Te da %s"]
	local s = format(que, tostring(p.nombre))
	if p.mejora then
		return K.Tenir("exito", s .. ": " .. ((p.pct or 0) >= 1 and format(L["mejora +%d %% para ti"], floor(p.pct + 0.5)) or L["mejora para ti"]))
	end
	return s .. ": " .. format(L["mejora desde nivel %d"], p.nivel or 0)
end

local function llenarMisiones(m, key, e, nivel)
	local por = {}
	for _, g in ipairs(GRUPOS) do por[g.clave] = {} end
	-- En cada grupo: lo de ahora primero (f.orden), luego por nivel.
	local filas = {}
	for i, f in ipairs(e.lista) do filas[i] = { f = f, i = i } end
	sort(filas, function(x, y)
		local ox, oy = x.f.orden or 9, y.f.orden or 9
		if ox ~= oy then return ox < oy end
		local nx, ny = x.f.q.level or 0, y.f.q.level or 0
		if nx ~= ny then return nx < ny end
		return x.i < y.i
	end)
	for _, fila in ipairs(filas) do
		local f = fila.f
		local q = f.q
		local lista = por[f.grupo] or por.despues
		if f.grupo == "hechas" then
			lista[#lista + 1] = { icono = "ic-exito", tono = "exito", titulo = q.title or "?", valor = q.level and tostring(q.level) or nil }
		else
			-- 1.9.6 (5): la recompensa que te mejora, en la misma tarjeta (ParaMi.lua)
			local texto = P.Texto(f)
			local premio = f.grupo ~= "otras" and textoPremio(q) or nil
			if premio then texto = (type(texto) == "string" and texto ~= "") and (premio .. "\n" .. texto) or premio end
			lista[#lista + 1] = {
				icono = "ic-misiones", tono = f.tono, sobre = Pz.Mayus(f.estado), titulo = q.title or "?", texto = texto, lineas = premio and 4 or 3,
				insignias = q.level and { { format(L["Nivel %d"], q.level), tonoNivel(q.level, nivel) } } or nil,
				secundaria = f.llevame and { texto = L["Llévame"], alClic = function() P.Llevame(f.llevame, f.etiqueta) end }
					or f.pasos and { texto = L["Hacer lo que falta"], alClic = function() P.Cadena(q.id) end } or nil,
			}
		end
	end
	for _, g in ipairs(GRUPOS) do
		local x = m.grupos[g.clave]
		local lista = por[g.clave]
		local enlace
		if g.clave == "recoger" and #lista > 0 then
			enlace = { texto = L["Prepárame"], alClic = function() P.Preparar(key) end }
		elseif g.clave == "registro" and e.listas > 0 then
			enlace = { texto = L["Entregar"], alClic = function() P.Entregar(key) end }
		elseif g.clave == "hechas" and #lista > 0 then
			enlace = { texto = estado.hechas and L["Ocultar"] or L["Ver"], alClic = function() estado.hechas = not estado.hechas V.Refrescar() end }
		end
		x.Seccion:Set(g.titulo, { cuenta = #lista, enlace = enlace })
		local ver = g.clave ~= "hechas" or estado.hechas
		x.Rejilla:Llenar(ver and lista or {})
		K.Mostrar(x.Rejilla, ver and #lista > 0)
		K.Mostrar(x, #lista > 0)
	end
	local partes = {}
	if #e.recoger > 0 then
		partes[1] = L["«Prepárame» recoge solo las que ya puedes tomar y te lleva a la entrada."]
	end
	if #(e.cadena or {}) > 0 then partes[#partes + 1] = L["Las que piden otras antes llevan su propio plan: «Hacer lo que falta»."] end
	if #e.esperan > 0 then partes[#partes + 1] = L["A las demás les dice qué les falta: tu nivel o una misión antes."] end
	m.Nota:Set(concat(partes, " "))
	K.Mostrar(m.Nota, #partes > 0)
end

---------------------------------------------------------------------------
-- Consejos
---------------------------------------------------------------------------

local function construirConsejos(padre)
	local c = K.Pila(padre, { espacio = ESP.l })
	c.Seccion = c:Agregar(K.Seccion(c, L["Antes de entrar"]))
	c.Lista = c:Agregar(Pz.Consejos(c), { espacio = ESP.m })
	c.Avisos = c:Agregar(K.Tarjeta(c, { variante = "normal" }))
	return c
end

local function llenarConsejos(c, key)
	local general = D.Consejos(key) or {}
	c.Lista:Set(general)
	c.Seccion:Set(L["Antes de entrar"], { cuenta = #general })
	local Av = M.Avisos
	local linea = Av and Av.LineaActiva()
	local ins = {}
	if linea == true then ins[1] = { L["Línea de tiempo prendida"], "exito" }
	elseif linea == false then ins[1] = { L["Línea de tiempo apagada"], "neutro" } end
	c.Avisos:Set({
		icono = "ic-aviso", tono = "acento", titulo = L["En la pelea, el juego te avisa"],
		texto = L["La línea de tiempo de Blizzard dice qué ataque viene y cuándo, y los mensajes grandes, lo peligroso. Alfa no inventa avisos: los prendes y ajustas en Ajustes."],
		insignias = ins, secundaria = { texto = L["Ajustar los avisos"], alClic = abrirAjustes },
	})
end

---------------------------------------------------------------------------
-- La página de una mazmorra
---------------------------------------------------------------------------

local PESTANAS = {
	{ valor = "resumen", texto = L["Resumen"] },
	{ valor = "jefes", texto = L["Jefes"] },
	{ valor = "botin", texto = L["Botín"] },
	{ valor = "misiones", texto = L["Misiones"] },
	{ valor = "consejos", texto = L["Consejos"] },
}

local function construirMazmorra(padre)
	local p = K.Pila(padre, { espacio = ESP.l })
	p.Cabecera = p:Agregar(Pz.Cabecera(p, function() V.Ir("inicio") end))
	p.Pestanas = p:Agregar(K.Segmentos(p, { estilo = "segmentos", alCambiar = function(v)
		estado.pestana = v
		V.Refrescar(true)
	end }))
	p.Pestanas.alfaAnchoPropio = true
	p.tabs = {
		resumen = p:Agregar(construirResumen(p)),
		jefes = p:Agregar(construirJefes(p)),
		botin = p:Agregar(construirBotin(p)),
		misiones = p:Agregar(construirMisiones(p)),
		consejos = p:Agregar(construirConsejos(p)),
	}
	return p
end

local function llenarMazmorra(p)
	local key = estado.clave
	local d = D.Info(key)
	local nivel, lado = D.Nivel(), D.Lado()
	D.RevisarMisiones(key)
	local e = P.Estado(key)
	local jefes = D.Jefes(key)
	-- (1.9.1: en pelea no se cargan los consejos: al salir, la página se llena otra vez con ellos)
	if jefes.sinConsejos and InCombatLockdown and InCombatLockdown() then
		N.FueraDeCombate("mazmorras.consejos", function() V.RefrescarPronto() end)
	end
	local v, total = D.Cuenta(key)
	local h = D.Hecha(key)
	-- Cabecera
	local sobre = d.kind == "raid" and L["Banda"] or L["Mazmorra"]
	if d.forever then sobre = sobre .. " \194\183 " .. L["De Forever"] end
	local best = mejorNivel(key)
	local ins = {}
	if D.MazmorraActual() == key then ins[#ins + 1] = { L["Estás aquí"], "mazmorra" } end
	if h then
		ins[#ins + 1] = { (h.veces or 0) > 1 and format(L["Hecha %d veces"], h.veces) or ((h.veces or 0) == 0 and L["Ya la habías hecho"] or L["Hecha"]), "exito" }
	elseif D.Historia() and total > 0 then
		ins[#ins + 1] = { L["Modo historia"], "mazmorra" }
	end
	if paraTuNivel(d, nivel, lado) then ins[#ins + 1] = { L["Tu nivel"], "acento" } end
	if enemiga(key) then ins[#ins + 1] = { L["Entrada enemiga"], "aviso" } end
	p.Cabecera:Set({
		key = key, sobre = sobre, titulo = d.name or key, insignias = ins,
		meta = unir({ niveles(d.minLevel, d.maxLevel), best and format(L["mejor a nivel %d"], best) or nil, d.zoneName,
			type(d.players) == "number" and format(L["%d jugadores"], d.players) or nil }),
		avance = total > 0 and { v, total, format(L["%d de %d jefes vencidos"], v, total) } or nil,
	})
	-- Pestañas: solo las que tienen algo.
	local tiene = {
		resumen = true,
		jefes = #jefes > 0,
		botin = hayBotin(key) or (M.ParaMi ~= nil and M.ParaMi.Premios ~= nil and #M.ParaMi.Premios(key) > 0),
		misiones = #e.lista > 0,
		consejos = D.Consejos(key) ~= nil,
	}
	local cuenta = { jefes = #jefes > 0 and #jefes or nil, misiones = #e.lista > 0 and #e.lista or nil }
	local opciones = {}
	for _, t in ipairs(PESTANAS) do
		if tiene[t.valor] then opciones[#opciones + 1] = { valor = t.valor, texto = t.texto, cuenta = cuenta[t.valor] } end
	end
	if not tiene[estado.pestana] then estado.pestana = "resumen" end
	p.Pestanas:SetOpciones(opciones)
	p.Pestanas:SetValor(estado.pestana)
	K.Mostrar(p.Pestanas, #opciones > 1)
	for clave, bloque in pairs(p.tabs) do K.Mostrar(bloque, clave == estado.pestana) end
	local t = estado.pestana
	if t == "jefes" then llenarJefes(p.tabs.jefes, key, e)
	elseif t == "botin" then llenarBotin(p.tabs.botin, key)
	elseif t == "misiones" then llenarMisiones(p.tabs.misiones, key, e, nivel)
	elseif t == "consejos" then llenarConsejos(p.tabs.consejos, key)
	else llenarResumen(p.tabs.resumen, key, d, e, nivel, lado) end
end

---------------------------------------------------------------------------
-- Tu progreso
---------------------------------------------------------------------------

local function construirProgreso(padre)
	local g = K.Pila(padre, { espacio = ESP.l })
	g.Volver = g:Agregar(Pz.Botones(g))
	g.Volver:Set({ Pz.Volver(g.Volver, L["Todas las mazmorras"], function() V.Ir("inicio") end) })
	g.Enc = g:Agregar(K.Encabezado(g, { icono = "ic-huella", titulo = L["Tu progreso"],
		subtitulo = L["Lo que este personaje lleva en las mazmorras: se guarda solo al vencer jefes y recoger botín."] }), { espacio = ESP.base })
	g.Numeros = g:Agregar(K.Rejilla(g, { min = 180, gap = ESP.m, variante = "compacta" }))
	g.SecMaz = g:Agregar(K.Seccion(g, L["Por mazmorra"]))
	g.Maz = g:Agregar(K.Rejilla(g, { min = 300, gap = ESP.m }), { espacio = ESP.m })
	g.SecBotin = g:Agregar(K.Seccion(g, L["Botín obtenido"]))
	g.Botin = g:Agregar(K.Rejilla(g, { min = 280, gap = ESP.s }), { espacio = ESP.m })
	-- 1.3.7: el botín de tu grupo, con quién se lo llevó y su tirada (BotinGrupo.lua).
	-- 1.8.0: «Tiradas», con todos los que tiraron (Tiradas.lua); un clic abre el detalle (VistaTiradas.lua).
	g.SecGrupo = g:Agregar(K.Seccion(g, L["Tiradas"]))
	g.NotaGrupo = g:Agregar(Pz.Nota(g, "pequeno", "textoTenue"), { espacio = ESP.s })
	g.NotaGrupo:Set(L["Quién eligió dado, moneda o pasó en cada objeto de tu grupo, con su número. Solo lo ves tú: Alfa no anuncia nada."])
	g.Grupo = g:Agregar(K.Rejilla(g, { min = 280, gap = ESP.s, variante = "compacta" }), { espacio = ESP.m })
	g.Vacio = g:Agregar(K.Vacio(g, { lobo = "dormido", titulo = L["Todavía no hay progreso"],
		texto = L["Cuando venzas a tu primer jefe, tu progreso aparecerá aquí."],
		accion = { texto = L["Ver la de tu nivel"], alClic = function() V.Ir("inicio") end } }))
	return g
end

local function llenarProgreso(g)
	D.RevisarTodo()
	local hechas, jefes, objetos, veces = D.Resumen()
	local hay = hechas + jefes + objetos > 0
	g.Numeros:Llenar(numeros(hechas, jefes, objetos, veces))
	K.Mostrar(g.Numeros, hay)
	-- Por mazmorra, la más reciente primero.
	local p = D.Progreso()
	local filas, vistas = {}, {}
	local function reciente(key)
		local t = 0
		local h = p.hechas[key]
		if type(h) == "table" then t = max(t, h.t or 0, h.desde or 0) end
		local js = p.jefes[key]
		if type(js) == "table" then for _, r in pairs(js) do if type(r) == "table" then t = max(t, r.t or 0) end end end
		return t
	end
	for key in pairs(p.hechas) do vistas[key] = true end
	for key in pairs(p.jefes) do vistas[key] = true end
	for key in pairs(vistas) do if M.Partes.YaRepartido(key) then vistas[key] = nil end end -- (1.9.6: salen sus partes)
	for key in pairs(vistas) do filas[#filas + 1] = { key = key, t = reciente(key) } end
	sort(filas, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.key < b.key end)
	local nivel, lado = D.Nivel(), D.Lado()
	local entradas = D.Entradas()
	local datos = {}
	for _, f in ipairs(filas) do
		local d = D.Info(f.key)
		if not d then
			local en = entradas[f.key]
			d = { key = f.key, name = (en and en.nombre) or f.key, minLevel = en and en.min, maxLevel = en and en.max, kind = en and en.tipo }
		end
		local v, total = D.CuentaSiempre(f.key)
		local h = D.Hecha(f.key)
		-- Los jefes y "hecha" ya van en sus insignias.
		local partes = {}
		if h and (h.veces or 0) > 0 then partes[1] = cuantas(h.veces, L["completada 1 vez"], L["completada %d veces"]) end
		partes[#partes + 1] = fecha(f.t)
		datos[#datos + 1] = datosTarjeta(d, nivel, lado, unir(partes))
	end
	g.SecMaz:Set(L["Por mazmorra"], { cuenta = #datos })
	llenarTarjetas(g.Maz, datos)
	K.Mostrar(g.SecMaz, #datos > 0)
	-- Botín obtenido, lo último primero (los 24 más recientes).
	local botin = {}
	for id, b in pairs(p.botin) do
		if type(b) == "table" and type(id) == "number" then botin[#botin + 1] = { id = id, k = b.k, j = b.j, t = b.t or 0 } end
	end
	sort(botin, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.id < b.id end)
	local celdas = {}
	for i, b in ipairs(botin) do
		if i > 24 then break end
		local nombreJefe
		for _, jf in ipairs(D.Jefes(b.k)) do if jf.id == b.j then nombreJefe = jf.nombre end end
		celdas[#celdas + 1] = datosCelda({ id = b.id, jefe = b.j }, b.k, nombreJefe or D.Nombre(b.k))
		celdas[#celdas].marca = nil
	end
	g.SecBotin:Set(L["Botín obtenido"], { cuenta = #botin })
	llenarCeldas(g.Botin, celdas)
	K.Mostrar(g.SecBotin, #celdas > 0)
	-- 1.8.0: las tiradas de tu grupo, las 6 más nuevas (todas en «Ver todas»).
	local VT, Ti = M.VT, M.Tiradas
	local cg = VT and VT.Datos(6) or {}
	local total = Ti and Ti.Cuantas() or 0
	g.SecGrupo:Set(L["Tiradas"], { cuenta = total, enlace = total > 0 and { texto = L["Ver todas"], alClic = function()
		if VT then VT.Abrir(nil) end
	end } or nil })
	g.Grupo:Llenar(cg)
	K.Mostrar(g.Grupo, #cg > 0)
	K.Mostrar(g.SecGrupo, #cg > 0)
	K.Mostrar(g.NotaGrupo, #cg > 0)
	K.Mostrar(g.Vacio, not hay and #cg == 0)
end

---------------------------------------------------------------------------
-- Sin datos todavía (los datos de Alfa se cargan fuera de combate)
---------------------------------------------------------------------------

local function llenarSinDatos(v, razon)
	if razon == "combat" then
		v:Set({ lobo = "dormido", titulo = L["Se carga al salir de combate"],
			texto = L["Los datos de las mazmorras se cargan fuera de combate. Esta página se llena sola al terminar la pelea."] })
		N.FueraDeCombate(function() V.RefrescarPronto() end)
	elseif razon == "off" then
		v:Set({ lobo = "dormido", titulo = L["El diario de mazmorras está apagado"],
			texto = L["Préndelo para ver jefes, botín, misiones y consejos de cada mazmorra."],
			accion = { texto = L["Prenderlo"], icono = "ic-seguir", alClic = function() N.PonerAjuste("dungeons.enabled", true) V.RefrescarPronto() end } })
	else
		v:Set({ lobo = "vacio", titulo = L["Faltan los datos de las mazmorras"],
			texto = L["No encontré los datos de Alfa (Alfa_Datos). Reinstala Alfa completo."] })
	end
end

---------------------------------------------------------------------------
-- La vista
---------------------------------------------------------------------------

local function render()
	if not (vista and ui) then return 80 end
	local margen, ancho = N.MargenPagina(), N.AnchoPagina()
	local raiz
	local listo, razon = D.Listo()
	-- 1.8.0: las tiradas no necesitan los datos de las mazmorras.
	if estado.vista == "tiradas" and ui.tiradas then
		raiz = ui.tiradas
		M.VT.Llenar(ui.tiradas)
	elseif estado.vista == "tirada" and ui.tirada then
		raiz = ui.tirada
		M.VT.LlenarDetalle(ui.tirada)
	elseif not listo then
		raiz = ui.sinDatos
		llenarSinDatos(ui.sinDatos, razon)
	elseif estado.vista == "mazmorra" and D.Info(estado.clave) then
		raiz = ui.mazmorra
		llenarMazmorra(ui.mazmorra)
	elseif estado.vista == "progreso" then
		raiz = ui.progreso
		llenarProgreso(ui.progreso)
	else
		estado.vista = "inicio"
		raiz = ui.inicio
		llenarInicio(ui.inicio)
	end
	for _, r in ipairs({ ui.inicio, ui.mazmorra, ui.progreso, ui.sinDatos, ui.tiradas, ui.tirada }) do r:SetShown(r == raiz) end
	raiz:ClearAllPoints()
	raiz:SetPoint("TOPLEFT", vista, "TOPLEFT", margen, -ESP.base)
	local h = raiz:Acomodar(ancho)
	raiz:SetWidth(ancho)
	return ESP.base + K.num(h, 0) + ESP.l
end

function V.Construir(view)
	vista = view
	ui = {
		inicio = construirInicio(view),
		mazmorra = construirMazmorra(view),
		progreso = construirProgreso(view),
		sinDatos = K.Vacio(view, { lobo = "dormido" }),
	}
	if M.VT then
		ui.tiradas = M.VT.Construir(view)
		ui.tirada = M.VT.ConstruirDetalle(view)
	end
	view.Refresh = function()
		local ok, h = N.LlamarCediendo(render) -- (1.7.2: un pcall que puede seguir en el otro cuadro)
		if not ok then
			N.Error(h)
			return 80
		end
		return h
	end
end

function V.Visible() return vista ~= nil and vista:IsVisible() and true or false end

-- Repinta en su lugar (arriba: vuelve al principio de la página).
function V.Refrescar(arriba)
	if not V.Visible() then return end
	N.RehacerPagina(vista)
	if arriba then N.SubirPagina() end
end

local pronto
function V.RefrescarPronto(seg)
	if pronto then return end
	pronto = true
	local function ya()
		pronto = false
		V.Refrescar()
	end
	if N.Despues then N.Despues(seg or 0.1, ya) else ya() end
end

local function abrir()
	if V.Visible() then V.Refrescar(true) else N.Abrir(ID) end
end

function V.Ir(cual)
	estado.vista = cual
	abrir()
end

function V.Pestana(p)
	estado.pestana = p
	V.Refrescar(true)
end

-- Abre la página en una mazmorra (desde el chat, el minimapa, un aviso o la lista).
function V.AbrirMazmorra(key, pestana)
	if type(key) ~= "string" then return V.Ir("inicio") end
	key = D.Elegir(key) -- (1.9.6: «el Monasterio» a secas: la parte donde estás o la que te toca)
	if estado.clave ~= key then estado.pestana = "resumen" end
	estado.vista, estado.clave = "mazmorra", key
	if pestana then estado.pestana = pestana end
	abrir()
end

---------------------------------------------------------------------------
-- Los avisos de la mazmorra (Datos.lua los pide: M.Anunciar)
---------------------------------------------------------------------------

-- 1.5.6 (N7): lo que te falta, en corto (AlfaInicio.Faltas: la lista de «Listo para la mazmorra»).
local FALTA_CORTO = { reparar = L["reparar tu equipo"], comida = L["comida"], agua = L["agua"], municion = L["munición"],
	componente = L["componentes"], bolsas = L["espacio en las bolsas"] }
local function faltasCorto()
	local I = rawget(_G, "AlfaInicio")
	if type(I) ~= "table" or type(I.Faltas) ~= "function" then return nil end
	local ok, faltas = pcall(I.Faltas)
	if not ok or type(faltas) ~= "table" or #faltas == 0 then return nil end
	local partes, ya = {}, {}
	for _, f in ipairs(faltas) do
		local t = type(f) == "table" and FALTA_CORTO[f.clave]
		if t and not ya[t] and #partes < 3 then ya[t] = true partes[#partes + 1] = t end
	end
	if #partes == 0 then return nil end
	local lista = #partes == 1 and partes[1] or format(L["%s y %s"], table.concat(partes, ", ", 1, #partes - 1), partes[#partes])
	return format(L["Te falta: %s."], lista)
end
V.FaltasCorto = faltasCorto

function M.Anunciar(tipo, key, a, b)
	local nombre = D.Nombre(key)
	if tipo == "entrada" then
		-- 1.5.6 (N7): al entrar, una sola tarjeta con lo útil: sus jefes, lo que hay para ti
		-- (ParaMi.lua, que ya no sale aparte) y lo que te falta; «Ver sus jefes» y «Ver el mapa».
		-- 1.5.7 (P1): la cuenta es la de esta vuelta (a = vencidos en ella): al empezar, «7 jefes · tu
		-- récord 13:09 · vuelta 2»; si vuelves a la misma vuelta, cuántos llevan. Sin saber cuántos
		-- tiene (Forever), Alfa los aprende al pelear.
		local Vu, Cr = M.Vuelta, M.Crono
		local aprendiendo = Vu and select(3, Vu.Cuenta(key)) or false
		local primera
		if (b or 0) > 0 and not aprendiendo and (a or 0) > 0 then
			primera = format(L["%s, %d vencidos."], N.Plural(b, L["%d jefe"], L["%d jefes"]), a)
		elseif (b or 0) > 0 and not aprendiendo then
			local partes = { N.Plural(b, L["%d jefe"], L["%d jefes"]) }
			local rec = Cr and Cr.Record and Cr.Record(key)
			if rec then partes[#partes + 1] = format(L["récord %s"], N.Duracion(rec)) end
			local n = Vu and Vu.Numero and Vu.Numero(key) or 1
			if n > 1 then partes[#partes + 1] = format(L["vuelta %d"], n) end
			primera = table.concat(partes, " \194\183 ")
		elseif (a or 0) > 0 then
			primera = format(L["Alfa aprende sus jefes al pelear con ellos: llevas %d."], a)
		else
			primera = L["Alfa aprende sus jefes al pelear con ellos."]
		end
		local lineas = { primera }
		local Pm = M.ParaMi
		if Pm and Pm.ParaLaEntrada then
			local ok, t = pcall(Pm.ParaLaEntrada, key)
			if ok and type(t) == "string" and t ~= "" then lineas[#lineas + 1] = t end
		end
		local falta = faltasCorto()
		if falta then lineas[#lineas + 1] = falta end
		local Md = M.MapaDentro
		K.Aviso({ id = "mazmorras.entrada", lobo = "atento", tono = "mazmorra", modulo = "mazmorras", duracion = 10,
			titulo = format(L["Entraste a %s"], nombre), texto = table.concat(lineas, "\n"),
			acciones = {
				{ texto = L["Ver sus jefes"], alClic = function() V.AbrirMazmorra(key, "jefes") end },
				-- (1.5.7, plano H1: «Ver el mapa» solo si hay un plano que enseñar)
				Md and Md.Abrir and Md.HayPlano and Md.HayPlano(key) and { texto = L["Ver el mapa"], alClic = function() Md.Abrir() end } or nil,
			} })
	elseif tipo == "jefe" then
		-- 1.5.6 (N7): con su nombre (el del jefe o el del encuentro); sin nombre, nada (Datos.lua).
		local nj = (type(a) == "table" and type(a.nombre) == "string" and a.nombre ~= "" and a.nombre) or (type(b) == "string" and b) or nil
		if not nj then return end
		K.Aviso({ icono = "ic-exito", tono = "exito", titulo = format(L["Descubriste a %s"], nj), texto = nombre,
			accion = { texto = L["Ver su botín"], alClic = function() V.AbrirMazmorra(key, "botin") end } })
	elseif tipo == "hecha" then
		P.Olvidar()
		local e = P.Estado(key)
		local veces = tonumber(a) or 1
		local texto = veces > 1 and format(L["Ya van %d veces. La manada aúlla contigo."], veces) or L["La manada aúlla contigo."]
		-- 1.3.7: cuánto tardaste (b = Crono.Fin).
		if type(b) == "table" and b.seg then
			local t = b.record and format(L["¡Nuevo récord: %s! (antes %s)"], N.Duracion(b.seg), N.Duracion(b.antes))
				or (b.antes and format(L["Tardaste %s (tu récord: %s)."], N.Duracion(b.seg), N.Duracion(b.antes)))
				or format(L["Tardaste %s."], N.Duracion(b.seg))
			texto = t .. " " .. texto
		end
		local accion = e.llevas > 0 and { texto = L["Entregar misiones"], alClic = function() P.Entregar(key) end }
			or { texto = L["Ver tu progreso"], alClic = function() V.Ir("progreso") end }
		-- 1.3.8: la tarjeta del resumen (Resumen.lua): tiempo, daño o curación, botín y récord.
		if M.ResumenVuelta and M.ResumenVuelta.Mostrar(key, b, veces, accion) then return end
		K.Aviso({ lobo = "aullando", tono = "acento", duracion = 10, titulo = format(L["¡Completaste %s!"], nombre),
			texto = texto, accion = accion })
	end
end

---------------------------------------------------------------------------
-- La página, el comando y lo que la repinta
---------------------------------------------------------------------------

N.Modulo({
	id = ID, nombre = L["Mazmorras"], icono = "ic-mazmorra", orden = 50, seccion = "aventura",
	-- 1.3.6: subtítulo corto (la ventana esconde los de más de 60 letras).
	subtitulo = L["La mazmorra para tu nivel: jefes, botín y consejos."],
	ajustes = { historia = true, avisoDescubrir = true, avisoEntrar = true, meSirve = false, capaEntradas = true,
		-- 1.2.9: la tarjeta del jefe en vivo (EnVivo.lua) y tu papel ("auto" | "tanque" | "cura" | "dano")
		enVivo = true, enVivoRol = "auto",
		-- 1.3.8: "linea" (lo más importante, compacto) | "tarjeta" (la de antes); el resumen al terminar (Resumen.lua)
		enVivoForma = "linea", resumenFin = true,
		-- 1.3.7: lo que te falta tomar antes de un jefe (Consumibles.lua) y el botín de tu grupo (BotinGrupo.lua)
		consumibles = true, historial = true,
		-- 1.8.0: la tarjeta junto a la ventana de tirada del juego (TarjetaTirada.lua)
		tarjetaTiradas = true,
		-- 1.3.9: el botón del mapa por dentro en el mapa del juego (MapaDentro.lua)
		mapaDentro = true,
		-- 1.4.0 (43): «¿Qué cae aquí para mí?» al entrar (ParaMi.lua)
		paraMi = true,
		-- 1.4.3: Lya dice lo de tu papel ante un jefe (42) y la calavera y la cruz (48) (AntesDelJefe.lua)
		lyaJefes = true, marcasJefe = true,
		-- 1.4.3: la brújula de la mazmorra y la tecla del mapa (Brujula.lua)
		brujula = true, mapaConM = true,
		-- 1.4.9 (R40): la revisión al llegar a la entrada (Cotejo.lua)
		revisarEntrada = true },
	construir = function(view) V.Construir(view) end,
})

-- Minúsculas y sin acentos, para buscar como uno escribe ("sima ignea").
local ACENTOS = {
	["\195\161"] = "a", ["\195\169"] = "e", ["\195\173"] = "i", ["\195\179"] = "o", ["\195\186"] = "u",
	["\195\188"] = "u", ["\195\177"] = "n", ["\195\129"] = "a", ["\195\137"] = "e", ["\195\141"] = "i",
	["\195\147"] = "o", ["\195\154"] = "u", ["\195\156"] = "u", ["\195\145"] = "n",
}
local function plano(s)
	return (tostring(s or ""):gsub("\195[\128-\191]", ACENTOS):lower():gsub("[^%w]+", " "):gsub("^ +", ""):gsub(" +$", ""))
end

-- -> key | nil: igual, luego al principio, luego en cualquier parte del nombre.
local function buscarMazmorra(texto)
	local q = plano(texto)
	if q == "" then return nil end
	local inicio, dentro
	for _, d in ipairs(D.Lista()) do
		local n = plano(d.name)
		if n == q or d.key == q then return d.key end
		if not inicio and n:sub(1, #q) == q then inicio = d.key end
		if not dentro and n:find(q, 1, true) then dentro = d.key end
	end
	local key = inicio or dentro
	if not key then return D.Buscar(texto) end
	-- (1.9.6: «Monasterio Escarlata» a secas, la parte que te toca; con su parte, esa)
	local madre = M.Partes.Madre(key)
	return madre and plano(D.Nombre(madre)):find(q, 1, true) and D.Elegir(madre) or key
end
V.Buscar = buscarMazmorra

-- /alfa mazmorras [nombre | progreso | ajustes]
N.Comando("mazmorras", function(rest)
	rest = type(rest) == "string" and rest:gsub("^%s+", ""):gsub("%s+$", "") or ""
	local p = plano(rest)
	if p == "ajustes" then return abrirAjustes() end
	if p == "progreso" then return V.Ir("progreso") end
	-- 1.4.3 (49, 50): «Listo para entrar» y tu historial, de la mazmorra donde
	-- estás, la que nombras o la última que viste.
	local sub, resto = p:match("^(%S+)%s*(.*)$")
	if sub == "listo" or sub == "historial" then
		local nombre = rest:match("^%S+%s+(.+)$")
		local key = (nombre and D.Listo() and buscarMazmorra(nombre)) or (D.MazmorraActual and D.MazmorraActual()) or estado.clave
		if not key then N.Imprimir(L["Entra a una mazmorra (o escribe su nombre) para ver qué te sirve."]) return end
		if sub == "listo" then
			if M.Cotejo and M.Cotejo.Avisar then M.Cotejo.Avisar(key) end
		else
			local t = M.ResumenVuelta and M.ResumenVuelta.LineaHistorial(key)
			N.Imprimir(t and format(L["%s: %s"], D.Nombre(key) or "?", t) or format(L["Todavía no terminas %s: aquí saldrán tus vueltas."], D.Nombre(key) or "?"))
		end
		return
	end
	-- 1.4.0 (diario, 91): reiniciar las mazmorras (solo o como líder).
	if p == "reiniciar" then
		if M.Reiniciar then M.Reiniciar.Reiniciar() end
		return
	end
	-- 1.5.7 (P8): tu vuelta y lo que dice el juego de tu copia (Vuelta.lua).
	if p == "estado" then
		local Vu = M.Vuelta
		if Vu and Vu.Sonda and not (InCombatLockdown and InCombatLockdown()) then pcall(Vu.Sonda, nil, "pedido") end
		for _, l in ipairs(Vu and Vu.Lineas and Vu.Lineas() or {}) do N.Imprimir(l) end
		return
	end
	-- 1.4.0 (43): lo que te sirve de la mazmorra donde estás (o de la que nombras).
	if p == "parami" or p:sub(1, 7) == "parami " then
		local Pm = M.ParaMi
		local resto = rest:match("^%S+%s+(.+)$")
		local key = (resto and D.Listo() and buscarMazmorra(resto)) or (D.MazmorraActual and D.MazmorraActual()) or estado.clave
		if Pm and key then Pm.Avisar(key, true) else N.Imprimir(L["Entra a una mazmorra (o escribe su nombre) para ver qué te sirve."]) end
		return
	end
	if rest ~= "" then
		local key = D.Listo() and buscarMazmorra(rest)
		if type(key) == "string" then return V.AbrirMazmorra(key) end
		N.Imprimir(format(L["No encontré una mazmorra llamada «%s»."], rest))
	end
	V.Ir("inicio")
end, L["La mazmorra para tu nivel; con un nombre, esa mazmorra (también: progreso, parami, listo, historial, estado, reiniciar, ajustes)"])

-- 1.3.7: lo que cambia con el botín (lo que recoges, el historial del grupo)
-- solo repinta donde se ve; el resto, siempre.
D.AlCambiar(function(que)
	if que == "botin" or que == "historial" then
		if estado.vista == "progreso" or (estado.vista == "mazmorra" and estado.pestana == "botin") then V.RefrescarPronto(0.5) end
		return
	end
	-- 1.8.0: una tirada nueva o que cambió (Tiradas.lua)
	if que == "tiradas" then
		if estado.vista == "progreso" or estado.vista == "tiradas" or estado.vista == "tirada" then V.RefrescarPronto(0.5) end
		return
	end
	if que == "crono" and estado.vista == "mazmorra" and estado.pestana ~= "resumen" then return end
	V.RefrescarPronto()
end)

N.Escuchar("SETTING_CHANGED", function(path)
	if type(path) == "string" and (path == "" or path == ID or path:sub(1, #ID + 1) == ID .. "." or path == "dungeons.enabled") then
		V.RefrescarPronto()
	end
end)
N.Escuchar("ALFA_EQUIPO", function() if estado.vista ~= "inicio" then V.RefrescarPronto(0.3) end end)
N.Evento("GET_ITEM_INFO_RECEIVED", function(_, id, exito)
	if exito == false then D.NoLlega(N.LeerNumero(id)) end
	if estado.vista ~= "inicio" and (estado.pestana == "botin" or estado.pestana == "jefes" or estado.vista == "progreso") then V.RefrescarPronto(0.5) end
end)
for _, ev in ipairs({ "PLAYER_LEVEL_UP", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED" }) do
	N.Evento(ev, function() V.RefrescarPronto(0.3) end)
end
-- 1.3.7: con cada botín llega QUEST_LOG_UPDATE; solo se repinta si cambió
-- tu registro (Plan.lua, P.Revisar) o si la pestaña Misiones está a la vista.
N.Evento("QUEST_LOG_UPDATE", function()
	if not V.Visible() then return end
	if estado.vista == "mazmorra" and estado.pestana == "misiones" then V.RefrescarPronto(1) return end
	if P.Revisar() then V.RefrescarPronto(1) end
end)
N.Evento("ZONE_CHANGED_NEW_AREA", function() V.RefrescarPronto(1) end)
