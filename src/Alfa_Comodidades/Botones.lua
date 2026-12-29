-- Alfa - Comodidades: los botones del paso, con código propio (1.5.0). toxic3000 / La Jauría. GPL-3.0.
--
-- Los botones de siempre, con sus mismos nombres (las teclas que ya tenías
-- asignadas siguen sirviendo: «CLICK AlfaQuestItemButton:LeftButton»...) y
-- sus mismos ajustes «qol.*». Escritos de cero contra la documentación del
-- juego (referencia/): el motor solo se leyó para saber qué hacía cada uno.
--
--   AlfaQuestItemButton  el objeto que pide el paso vivo (Paso.lua: un
--                        objetivo «usar», o el objeto especial de una misión
--                        del paso en tu bitácora). qol.itemButton
--   AlfaHearthButton     tu piedra de hogar mientras el paso (o el tramo de la
--                        ruta de la flecha) dice volver con ella. qol.hearthButton
--   AlfaTargetButton     /targetexact de los bichos del paso (los que cuentan
--                        para la misión y los que sueltan lo que juntas, de los
--                        datos de Alfa: AlfaDatos.Mision y AlfaDatos.Fuentes) o,
--                        sin bichos, de sus PNJ. Cada clic pasa al siguiente
--                        nombre. qol.targetButton (+ targetPlate, targetAnnounce)
--   AlfaRareButton       /targetexact de los raros cerca (AlfaComodidades.FuenteRaros). qol.rareButton
--   AlfaReadyButton      1.9.7: lo que ya llevas y no traes puesto, de una cosa a la vez: tu arma sin nada (piedra,
--                        contrapeso, aceite o veneno, directo a esa arma) y la comida que da un beneficio. Qué toca lo
--                        dice AlfaMazmorras.PorPoner (Alfa_Mazmorras/PorPoner.lua). Se guarda al empezar la pelea.
--                        qol.readyButton
--   AlfaStepButton       solo una tecla: lo primero que se puede hacer del paso
--                        (su objeto, la piedra, sus bichos o su PNJ).
--   qol.markTarget/markMob/markNpc: /tm al final; qol.pingTarget: /ping.
--
-- Cada cambio de atributo, de visibilidad o de lugar va por N.FueraDeCombate:
-- en combate el botón sigue haciendo lo de antes y se cambia al terminar. El
-- ícono, la cuenta, la recarga y el color de alcance son texturas: cambian
-- siempre. Arrastrar uno (fuera de combate; con la interfaz fija, Mayús)
-- mueve el juego entero; el lugar es por personaje (AlfaCharDB.qol.buttonPos,
-- el de siempre).
--
-- 1.7.0: con el recuadro de tu guía a la vista van dentro de él, en su fila
-- «Ahora» (qol.buttonDock, de fábrica); sin él, sueltos en su lugar.
-- 1.7.7: van con el recuadro: cerrado (o escondido en una mazmorra, o Alfa oculto), se guardan con él y su
-- tecla sigue sirviendo; solo la pelea los deja donde estaban. Aquí se decide todo (Bt.Estado).
--
--   Bt.Nombres() -> { nombre, ... }          los del botón de blanco (solo leer)
--   Bt.Macro(lista, primero, marca, ping) -> texto | nil
--   Bt.Objeto() -> itemID | nil              lo que lleva el botón del objeto
--   Bt.QuierePiedra() -> bool
--   Bt.Restablecer()                         los botones a su lugar de fábrica
--   Bt.Acoplar(marco, x, y, razon) -> acciones | nil   dentro del recuadro (nil: se escondió; razon "pelea": quietos)
--   Bt.Estado() -> "sueltos" | "guardados" | "dentro" | "quietos"      Bt.Tenue(si)  el recuadro atenuado
--   Bt.Acciones() -> { { clave, boton, texto }, ... } | nil   los que lleva ahí, de derecha a izquierda
--   Bt.Brillo(b, si, objeto)   Bt.SondaTecla(b)   Bt.ConTecla() -> { nombre, ... }
--   1.7.9 (mejora 29): Bt.OfrecerTecla(obj) -> bool   la primera vez que un paso pide un objeto con el recuadro
--                      cerrado y sin tecla para usarlo: un aviso (una vez por cuenta) con «Abrir el recuadro» o
--                      «Ponerle una tecla» (Tus atajos, esa fila esperando la tecla; si ya tiene dueño, lo dice).
--                      Nunca en la pelea. Bt.TieneTeclaObjeto() -> bool (la del objeto o la del paso)

local ADDON, M = ...
local N, L = M.N, M.L
local Ca, Pa = M.Calidad, M.Paso

local type, pairs, ipairs, pcall, rawget, tostring, tonumber = type, pairs, ipairs, pcall, rawget, tostring, tonumber
local concat, format = table.concat, string.format

local Bt = {}
M.Botones = Bt

local TAM, ESPACIO = 36, 44
local LUGAR = { "CENTER", "CENTER", 260, -140 }
local FILA = { AlfaHearthButton = 1, AlfaQuestItemButton = 0, AlfaTargetButton = -1, AlfaRareButton = -2, AlfaHealButton = 2, AlfaReadyButton = 3 }
local PIEDRA = 6948
local TOPE_MACRO = 255
local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

local function num(v) return N.LeerNumero(v) end
local function juego(n) local f = rawget(_G, n) return type(f) == "function" and f or nil end
local function enCombate() local f = juego("InCombatLockdown") return f and f() and true or false end
local function Cl() return N.Cliente or {} end

local function manda()
	return Ca.Manda("itemButton") or Ca.Manda("targetButton") or Ca.Manda("hearthButton") or Ca.Manda("rareButton") or Ca.Manda("healButton")
		or Ca.Manda("readyButton")
end

---------------------------------------------------------------------------
-- Los nombres y las macros
---------------------------------------------------------------------------

-- Un nombre que puede ir después de /targetexact: texto sin caracteres de
-- control (una línea nueva sería otra línea de la macro).
function Bt.NombreSeguro(n) return type(n) == "string" and n ~= "" and not n:find("[%z\1-\31\127]") end

-- Quién puede poner íconos de banda: solo, líder o ayudante de banda: «set»;
-- en un grupo sin mandar: «free» (solo a quien no tiene); en banda sin mando: nil.
local function bandera(f, ...)
	f = juego(f)
	if not f then return false end
	local ok, v = pcall(f, ...)
	if not ok or N.Secreto(v) then return nil end
	return v and true or false
end
function Bt.PuedeMarcar()
	local banda = bandera("IsInRaid")
	local grupo = banda or bandera("IsInGroup")
	if banda == false and grupo == false then return "set" end
	if bandera("UnitIsGroupLeader", "player") then return "set" end
	if banda == false then return "free" end
	return bandera("UnitIsGroupAssistant", "player") and "set" or nil
end

local MARCA_AJUSTE = { mob = "qol.markMob", npc = "qol.markNpc" }
local MARCA_FABRICA = { mob = 8, npc = 1 }
local OTRA = { mob = "npc", npc = "mob" }
local clics = 0
local function marcaDe(tipo)
	local v = N.Ajuste(MARCA_AJUSTE[tipo])
	if v == "cycle" then return v end
	v = tonumber(v)
	if v and v >= 1 and v <= 8 and v == math.floor(v) then return v end
	return MARCA_FABRICA[tipo]
end

-- La línea /tm del tipo («mob» o «npc»): «!» deja el ícono aunque vuelvas a
-- apretar; «~» solo lo pone en quien no tiene uno. «cycle»: uno nuevo por clic.
function Bt.LineaMarca(tipo)
	if not tipo or not Ca.On("markTarget") then return nil end
	local puede = Bt.PuedeMarcar()
	if not puede then return nil end
	local icono = marcaDe(tipo)
	if icono ~= "cycle" then return "/tm [@target] " .. (puede == "set" and "!" or "~") .. icono end
	local otra, libres = marcaDe(OTRA[tipo]), {}
	for i = 1, 8 do if i ~= otra then libres[#libres + 1] = i end end
	return "/tm [@target] ~" .. libres[clics % #libres + 1]
end

function Bt.LineaPing()
	local c = rawget(_G, "SLASH_PING1")
	if type(c) ~= "string" or not c:find("^/[^%s%c]+$") then return nil end
	return c .. " [@target]"
end
local function pingMision()
	if not Ca.On("pingTarget") or not Bt.PuedeMarcar() then return nil end
	return Bt.LineaPing()
end

-- La macro: fuera de combate empieza sin blanco; cada nombre solo si aún no
-- hay blanco vivo; los cadáveres se sueltan. Lo que no cabe en 255 letras se
-- quita del final (el primero, la marca y el ping se quedan).
function Bt.Macro(lista, primero, marca, ping)
	local n = #lista
	if n == 0 then return nil end
	local orden = {}
	for k = 0, n - 1 do
		local nombre = lista[((primero or 1) - 1 + k) % n + 1]
		if Bt.NombreSeguro(nombre) then orden[#orden + 1] = nombre end
	end
	local cuantos = #orden
	if cuantos == 0 then return nil end
	local cola = (ping and ("\n" .. ping) or "") .. (marca and ("\n" .. marca) or "")
	local texto
	repeat
		local l = { "/cleartarget [nocombat]" }
		for k = 1, cuantos do
			l[#l + 1] = (k == 1 and "/targetexact " or "/targetexact [noexists] ") .. orden[k]
			l[#l + 1] = "/cleartarget [dead]"
		end
		texto = concat(l, "\n") .. cola
		cuantos = cuantos - 1
	until #texto <= TOPE_MACRO or cuantos == 0
	if #texto > TOPE_MACRO then return nil end
	return texto
end

---------------------------------------------------------------------------
-- Lo que pide el paso
---------------------------------------------------------------------------
local function AD() local D = rawget(_G, "AlfaDatos") return type(D) == "table" and D or nil end

local function nombrePnj(id, dado)
	if Bt.NombreSeguro(dado) then return dado end
	local D = AD()
	if not (D and D.Nombre and id) then return nil end
	local ok, s = pcall(D.Nombre, "pnj", id)
	return ok and Bt.NombreSeguro(s) and s or nil
end

Bt.NombrePnj = nombrePnj -- (1.7.1: BlancoFlecha.lua)

local function cuantos(id)
	local f = Cl().CuantosObjetos
	return f and (num(f(id)) or 0) or 0
end

local function enVuelo()
	local f = Cl().EnVuelo
	return f and f() and true or false
end

-- Los datos de Alfa de una misión (nunca en combate: cargarlos pesa).
local function datosMision(q)
	local D = AD()
	if not (D and D.Mision and q) or enCombate() then return nil end
	if D.Listo and not D.Listo() then return nil end
	local ok, m = pcall(D.Mision, q)
	return ok and type(m) == "table" and m or nil
end

local function lista(q)
	local f = Cl().ListaParaEntregar
	return f and f(q) and true or false
end

-- El objeto especial de una misión de tu bitácora (GetQuestLogSpecialItemInfo).
local function objetoDelDiario(q)
	local Q, especial = rawget(_G, "C_QuestLog"), juego("GetQuestLogSpecialItemInfo")
	if not (type(Q) == "table" and Q.GetLogIndexForQuestID and especial) then return nil end
	local ok, i = pcall(Q.GetLogIndexForQuestID, q)
	if not ok or not num(i) then return nil end
	local okE, enlace = pcall(especial, i)
	enlace = okE and N.Leer(enlace)
	return type(enlace) == "string" and tonumber(enlace:match("item:(%d+)")) or nil
end

function Bt.Objeto()
	if enVuelo() then return nil end
	local paso = Pa.Actual()
	if not paso then return nil end
	local abiertos = Pa.Abiertos(paso)
	for _, o in ipairs(abiertos) do
		if o.tipo == "usar" and o.objeto and cuantos(o.objeto) > 0 then return o.objeto end
	end
	for _, o in ipairs(abiertos) do
		if o.mision and o.tipo ~= "aceptar" then
			local id = objetoDelDiario(o.mision)
			if id and cuantos(id) > 0 then return id end
			local m = o.tipo == "hacer" and datosMision(o.mision)
			local ob = m and m.objetivos
			if type(ob) == "table" then
				for i = 1, #ob - 1, 3 do
					if ob[i] == 3 and type(ob[i + 1]) == "number" and cuantos(ob[i + 1]) > 0 then return ob[i + 1] end
				end
			end
		end
	end
	return nil
end

function Bt.QuierePiedra()
	if cuantos(PIEDRA) <= 0 or enVuelo() then return false end
	if Pa.Hay("piedra") then return true end
	local V = N.Viaje
	if V and V.Tramos then
		local ok, tramos, i = pcall(V.Tramos)
		local t = ok and type(tramos) == "table" and i and tramos[i]
		if type(t) == "table" and (t.kind == "hearth" or t.tipo == "piedra") then return true end
	end
	return false
end

local VERBO_PNJ = { aceptar = true, entregar = true, hablar = true, entrenar = true, comprar = true, posada = true, volar = false }
local nombres, tipos, vistos = {}, {}, {}

local function agregar(n, tipo)
	if not Bt.NombreSeguro(n) or vistos[n] then return end
	vistos[n] = true
	nombres[#nombres + 1] = n
	tipos[#nombres] = tipo
end

-- -> nombres, tipos («mob» | «npc»): los bichos del paso; sin bichos, sus PNJ.
function Bt.Nombres(paso)
	for k = #nombres, 1, -1 do nombres[k], tipos[k] = nil, nil end
	for k in pairs(vistos) do vistos[k] = nil end
	paso = paso or Pa.Actual()
	if not paso then return nombres, tipos end
	local abiertos = Pa.Abiertos(paso)
	local D = AD()
	for _, o in ipairs(abiertos) do
		if o.tipo == "hacer" then
			if type(o.nombres) == "table" then for _, n in ipairs(o.nombres) do agregar(n, "mob") end end
			if o.mision and not lista(o.mision) then
				local m = datosMision(o.mision)
				local ob = m and m.objetivos
				if type(ob) == "table" then
					for i = 1, #ob - 1, 3 do
						local t, id = ob[i], ob[i + 1]
						if t == 1 then
							agregar(nombrePnj(id), "mob")
						elseif t == 2 and D and D.Fuentes and type(id) == "number" then
							local okF, f = pcall(D.Fuentes, id)
							local pnj = okF and type(f) == "table" and f.pnj or nil
							for j = 1, math.min(type(pnj) == "table" and #pnj or 0, 3) do agregar(nombrePnj(pnj[j].id), "mob") end
						end
					end
				end
			end
		end
	end
	if #nombres == 0 then
		for _, o in ipairs(abiertos) do
			if VERBO_PNJ[o.tipo] and o.pnj then agregar(nombrePnj(o.pnj, o.nombre), "npc") end
		end
	end
	return nombres, tipos
end

---------------------------------------------------------------------------
-- Los botones
---------------------------------------------------------------------------
local base, item, piedra, blanco, raro, tecla, curar, poner
local juego_ = {}

local function lugarGuardado()
	local p = Ca.Estado().buttonPos
	return type(p) == "table" and p or LUGAR
end

local function escala() return tonumber(N.Ajuste("qol.buttonScale")) or 1 end

local LADOS = { right = { "LEFT", "RIGHT", 8, 0 }, left = { "RIGHT", "LEFT", -8, 0 }, above = { "BOTTOM", "TOP", 0, 4 }, below = { "TOP", "BOTTOM", 0, -4 } }
local function ponerEtiqueta(b)
	local a = LADOS[N.Ajuste("qol.buttonTextSide")] or LADOS.right
	if a == LADOS.above and b == raro then a = LADOS.below end
	b.Etiqueta:ClearAllPoints()
	b.Etiqueta:SetPoint(a[1], b, a[2], a[3], a[4])
end

---------------------------------------------------------------------------
-- 1.7.0: dentro del recuadro de tu guía
---------------------------------------------------------------------------
-- Toxic: «que no esté flotando todo por todos lados». Con el recuadro a la
-- vista van en su fila «Ahora», de derecha a izquierda y sin huecos (hasta la
-- 1.7.6, sin él andaban sueltos: ver abajo, 1.7.7). Siguen siendo hijos de la pantalla: un botón seguro dentro del
-- recuadro lo volvería protegido, y en la pelea el juego no lo dejaría ni
-- estirarse. El recuadro (Rutas/Rastreador.lua) dice dónde va su fila y aquí se
-- ponen, siempre fuera de combate: lo que cambie en la pelea se acomoda al salir.
--
-- 1.7.7 (frente R): Toxic, 13/12: «cuando quito el recuadro, el ícono se queda en la pantalla; que vaya ligado a
-- él». Hasta aquí había dos dueños: el recuadro decía dónde y, al esconderse, los soltaba; esto solo miraba
-- N.Oculto(). Ahora aquí se decide todo y el recuadro solo informa (Bt.Acoplar). Los estados, en orden:
--   sueltos    «Dentro del recuadro de tu guía» (qol.buttonDock) apagado, o no hay recuadro: como siempre
--   guardados  Alfa oculto, Zen, el recuadro cerrado (la ×, su tecla, /alfa guia), una mazmorra con «Ocultar»,
--              entrar con él cerrado: escondidos SIN borrar lo que hacen (su tecla sigue sirviendo)
--   dentro     el recuadro a la vista dio su fila «Ahora»
--   quietos    el recuadro se escondió SOLO por la pelea (ui.combat = «Ocultar»): se quedan donde los usas
-- «Lleva algo» (b.alfaLleva) no es «se ve»: lo que llevan lo ponen ponerObjeto/ponerBlanco/ponerRaro, y solo
-- ponerVista los enseña o esconde (por N.FueraDeCombate, la misma clave: gana lo último). En la pelea el juego no
-- deja esconder un botón de acción: guardados a destiempo se quedan donde estaban, a media luz (SetAlpha no es
-- protegido), y se esconden ahí mismo al terminar, sin brincar. Atenuado el recuadro (ui.combat = «Atenuar»),
-- también a media luz. Nunca por debajo de 0,5 mientras se puedan clicar; con el ratón encima, enteros.
local TAM_DENTRO, SEP_DENTRO, NIVEL_DENTRO = 28, 4, 25
local MEDIA_LUZ = 0.5
Bt.TAM_DENTRO, Bt.SEP_DENTRO = TAM_DENTRO, SEP_DENTRO
local orden = {}              -- de derecha a izquierda: apuntar, el objeto, la piedra, el raro
local dentro = nil            -- { marco, x, y }: donde los quiere el recuadro
local adentro = false         -- ¿ya están ahí? (lo de verdad: en combate puede ir atrasado)
local puesto = {}             -- lo último que se puso, para no volver a ponerlo igual
local quieto = false          -- el recuadro se escondió solo por la pelea
local alcance                 -- (más abajo: el color de alcance del objeto)
local tenue = false           -- el recuadro, atenuado en la pelea (Rastreador.lua, Rs.Atenuar)

-- ¿Hay un recuadro que los lleve? (Alfa_Rutas apagado: sueltos, como siempre)
local function hayRecuadro()
	local R = rawget(_G, "AlfaRuta")
	return type(R) == "table" and type(R.AbrirRastreador) == "function"
end

-- -> "sueltos" | "guardados" | "dentro" | "quietos"
local function estadoBotones()
	if not Ca.On("buttonDock") or not hayRecuadro() then return "sueltos" end
	if N.Oculto() then return "guardados" end
	local F = dentro and dentro.marco
	if F and F.IsVisible and F:IsVisible() then return "dentro" end
	if quieto then return "quietos" end
	return "guardados"
end
Bt.Estado = estadoBotones

local function sueltos()
	local p, s = lugarGuardado(), escala()
	base:SetScale(s)
	base:ClearAllPoints()
	base:SetPoint(p[1], UIParent, p[2], p[3], p[4])
	for _, b in ipairs(juego_) do
		b:SetScale(s)
		b:SetSize(TAM, TAM)
		N.Kit.LetraRecarga(b.Recarga, TAM)
		b:ClearAllPoints()
		b:SetPoint("CENTER", base, "CENTER", 0, (FILA[b:GetName()] or 0) * ESPACIO)
	end
end

-- -> true si cambió algo
local function enElRecuadro(F, der, arr)
	local e, nivel = F:GetEffectiveScale() / UIParent:GetEffectiveScale(), F:GetFrameLevel() + NIVEL_DENTRO
	local vistos, bit = 0, 1
	for _, b in ipairs(orden) do
		if b.alfaLleva then vistos = vistos + bit end
		bit = bit * 2
	end
	local p = puesto
	if adentro and p.der == der and p.arr == arr and p.e == e and p.nivel == nivel and p.vistos == vistos
		and p.x == dentro.x and p.y == dentro.y then return false end
	p.der, p.arr, p.e, p.nivel, p.vistos, p.x, p.y = der, arr, e, nivel, vistos, dentro.x, dentro.y
	local k = 0
	-- (con «Dos pantallas» la esquina de la pantalla no es el cero: Bienvenida/Escritorio.lua)
	local ox, oy = (UIParent:GetLeft() or 0) / e, (UIParent:GetBottom() or 0) / e
	for _, b in ipairs(orden) do
		b:SetScale(e)
		b:SetSize(TAM_DENTRO, TAM_DENTRO)
		N.Kit.LetraRecarga(b.Recarga, TAM_DENTRO)
		b:SetFrameLevel(nivel)
		b:ClearAllPoints()
		b:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", der - ox - dentro.x - k * (TAM_DENTRO + SEP_DENTRO), arr - oy - dentro.y)
		if b.alfaLleva then k = k + 1 end
	end
	return true
end

-- La media luz: lo único que cambia al momento (también en la pelea). Solo el marco del botón, nunca sus texturas.
local function ponerAlfa()
	if not base then return end
	local e = estadoBotones()
	local media = e == "guardados" or (e == "dentro" and tenue)
	for _, b in ipairs(juego_) do
		local a = (media and not b.encima) and MEDIA_LUZ or 1
		if b:GetAlpha() ~= a then b:SetAlpha(a) end
	end
end

-- Guardado, el del objeto sigue midiendo su alcance (sin dibujar): la tarjeta del detalle lo lee.
local function vigilarAlcance()
	if item and item.alfaLleva and not item:IsShown() then
		N.Cada("comodidades.botones.alcance", 0.5, function()
			if not (item.alfaLleva and not item:IsShown()) then N.Quitar("comodidades.botones.alcance") return end
			alcance(item, 0.5)
		end)
	else
		N.Quitar("comodidades.botones.alcance")
	end
end

-- La única que enseña o esconde los botones y los pone en su lugar (siempre fuera de combate).
local function ponerVista()
	if not base then return end
	local e = estadoBotones()
	local ver = e ~= "guardados"
	for _, b in ipairs(juego_) do
		local si = (ver and b.alfaLleva) and true or false
		if si ~= b:IsShown() then if si then b:Show() else b:Hide() end end
	end
	if e == "dentro" then
		local F = dentro.marco
		local der, arr = F:GetRight(), F:GetTop()
		if der ~= nil and arr ~= nil then
			if enElRecuadro(F, der, arr) or not adentro then
				adentro = true
				for _, b in ipairs(juego_) do
					b.alfaDentro = true
					b.Etiqueta:SetShown(false) -- (en el recuadro, lo que hace lo dice la fila)
					ponerEtiqueta(b)
				end
			end
		end
	elseif e == "sueltos" then
		sueltos()
		adentro = false
		for _, b in ipairs(juego_) do
			b.alfaDentro = nil
			b.Etiqueta:SetShown(true)
			ponerEtiqueta(b)
		end
	elseif e == "guardados" then
		adentro = false -- (no se mueven: al volver el recuadro se ponen en su fila)
	end
	ponerAlfa()
	vigilarAlcance()
end

local function acomodar()
	if not base then return end
	ponerAlfa()
	N.FueraDeCombate("comodidades.botones.lugar", ponerVista)
end

-- El recuadro dice dónde: la esquina de arriba a la derecha de la fila, a `x` de su lado
-- derecho y a `y` de su borde de arriba. Sin marco: el recuadro se escondió, y `razon` = "pelea" si fue solo
-- por la pelea (se quedan donde los usas); cualquier otra, se guardan. Se llama en cada pintada: si nada
-- cambió, no cuesta nada. -> las acciones que ya están ahí (Bt.Acciones) | nil
function Bt.Acoplar(marco, x, y, razon)
	if marco and not Ca.On("buttonDock") then marco = nil end
	if marco then
		quieto = false
		if not dentro then dentro = {} end
		dentro.marco, dentro.x, dentro.y = marco, x or 0, y or 0
		acomodar()
	else
		local q = razon == "pelea"
		if dentro or q ~= quieto then
			dentro, quieto = nil, q
			acomodar()
		end
	end
	return Bt.Acciones()
end

-- El recuadro, atenuado en la pelea (o ya no): los botones con él.
function Bt.Tenue(si)
	si = si and true or false
	if si == tenue then return end
	tenue = si
	ponerAlfa()
end

-- Lo que hace cada botón, en palabras.
local function nombreObjeto(id)
	local f = Cl().NombreObjeto
	local ok, s = false, nil
	if f and id then ok, s = pcall(f, id) end
	return ok and type(s) == "string" and s ~= "" and s or nil
end
local function dice(b)
	if b.alfaClave == "objeto" then
		-- (la etiqueta ya trae «Antorcha · 2 de 5»: Rutas/ObjetoMision.lua)
		local t = b.Etiqueta:GetText()
		if b.alfaEmpieza or type(t) ~= "string" or t == "" then t = nombreObjeto(b.id) end
		if b.alfaEmpieza then return t and format(L["Empieza una misión: %s"], t) or L["Empieza una misión"] end
		return t and format(L["Usar: %s"], t) or L["El objeto del paso"]
	elseif b.alfaClave == "piedra" then
		return L["Usa tu piedra de hogar"]
	elseif b.alfaClave == "curar" then
		-- 1.8.2 (37): lo mejor que llevas para curarte
		local n = nombreObjeto(b.id)
		return n and format(L["Curarte: %s"], n) or L["Curarte"]
	elseif b.alfaClave == "poner" then
		-- 1.9.7 (10): lo que llevas y no traes puesto
		local n = nombreObjeto(b.id) or "?"
		if b.alfaToca == "comida" then return format(L["Comer: %s"], n) end
		return format(b.alfaToca == "otra" and L["En tu otra arma: %s"] or L["En tu arma: %s"], n)
	end
	local t = b.Etiqueta:GetText() or ""
	if b.alfaClave == "raro" then return format(L["Raro cerca: %s"], t) end
	return format(L["Apuntar a %s"], t)
end

-- 1.8.2 (37): la mejor poción o venda que llevas (Alfa_Inicio/Comida.lua cuenta lo que llevas; aquí solo se lee) | nil
function Bt.MejorCurar()
	local I = rawget(_G, "AlfaInicio")
	if type(I) ~= "table" or type(I.MejorCurar) ~= "function" then return nil end
	local ok, id = pcall(I.MejorCurar)
	return ok and num(id) or nil
end

-- El que mejor explica la fila: lo que no esperabas va primero.
local PESO = { raro = 3, piedra = 2, objeto = 1, blanco = 0, curar = 0, poner = 0 }
local acciones = {}
function Bt.Acciones()
	if not adentro then return nil end
	local n, primera, peso = 0, nil, -1
	for _, b in ipairs(orden) do
		if b.alfaLleva then
			n = n + 1
			local a = acciones[n]
			if not a then
				a = {}
				acciones[n] = a
			end
			a.boton, a.clave, a.texto = b, b.alfaClave, dice(b)
			local p = b.alfaEmpieza and 4 or PESO[b.alfaClave] or 0
			if p > peso then primera, peso = a, p end
		end
	end
	for k = #acciones, n + 1, -1 do acciones[k] = nil end
	acciones.primera = primera
	return n > 0 and acciones or nil
end
function Bt.Dentro() return adentro end

-- Cambió qué botones se ven o qué dicen: se acomodan y el recuadro se entera (ALFA_BOTONES).
local firmaVista = ""
local function cambioLoQueSeVe()
	if not base then return end
	local s = ""
	for _, b in ipairs(orden) do
		if b.alfaLleva then s = s .. b.alfaClave .. "\1" .. tostring(b.id or b.Etiqueta:GetText()) .. (b.alfaEmpieza and "!" or "") .. "\2" end
	end
	if s == firmaVista then return end
	firmaVista = s
	acomodar()
	N.Emitir("ALFA_BOTONES")
end

local moviendo
local function soltar()
	if not moviendo then return end
	moviendo:StopMovingOrSizing()
	local a, _, b, x, y = moviendo:GetPoint(1)
	moviendo = nil
	if a then Ca.Estado().buttonPos = { a, b, x, y } end
end

local function teclaDe(b)
	local f = juego("GetBindingKey")
	local k = f and f("CLICK " .. b:GetName() .. ":LeftButton")
	if type(k) ~= "string" or k == "" then return "" end
	local mods, resto = "", k
	local CORTO = { ALT = "a", CTRL = "c", SHIFT = "s", META = "m" }
	while true do
		local m, r = resto:match("^(%u+)%-(.+)$")
		if not (m and CORTO[m]) then break end
		mods, resto = mods .. CORTO[m], r
	end
	local nb = resto:match("^BUTTON(%d+)$")
	if nb then return mods .. "M" .. nb end
	if resto == "MOUSEWHEELUP" then return mods .. "MwU" end
	if resto == "MOUSEWHEELDOWN" then return mods .. "MwD" end
	local t = juego("GetBindingText")
	local s = t and t(resto, true)
	return mods .. ((type(s) == "string" and s ~= "") and s or resto)
end

Bt.TeclaDe = teclaDe -- la tecla de un botón, en corto («F», «cM4»): Rutas/ObjetoMision.lua

local function pintar(b)
	local K = N.Kit
	local r, g, bl = K.Color("panel")
	b.Fondo:SetVertexColor(r, g, bl, 0.95)
	b.Cuenta:SetTextColor(K.Color("texto"))
	b.Tecla:SetTextColor(K.Color("textoSuave"))
	if not b.colorEtiqueta then b.Etiqueta:SetTextColor(K.Color("textoSuave")) end
	if b.Borde then M.BordeFino(b, b.encima and "acento" or "lineaFuerte", 1, "BORDER") end
end

local function nuevo(nombre, globo)
	local K = N.Kit
	local b = CreateFrame("Button", nombre, UIParent, "SecureActionButtonTemplate")
	b:SetSize(TAM, TAM)
	b:SetFrameStrata("MEDIUM")
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:RegisterForDrag("LeftButton")
	b:Hide()
	b.Fondo = b:CreateTexture(nil, "BACKGROUND")
	b.Fondo:SetColorTexture(1, 1, 1, 1)
	b.Fondo:SetAllPoints(b)
	b.Icono = b:CreateTexture(nil, "ARTWORK")
	b.Icono:SetPoint("TOPLEFT", 2, -2)
	b.Icono:SetPoint("BOTTOMRIGHT", -2, 2)
	b.Icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local luz = b:CreateTexture(nil, "HIGHLIGHT")
	luz:SetColorTexture(1, 1, 1, 0.08)
	luz:SetAllPoints(b.Icono)
	b.Recarga = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.Recarga:SetAllPoints(b.Icono)
	K.LetraRecarga(b.Recarga, TAM)
	b.Recarga:HookScript("OnCooldownDone", function() b.Cuenta:Show() b.Tecla:Show() end)
	b.Cuenta = b:CreateFontString(nil, "OVERLAY")
	K.Fuente(b.Cuenta, "insignia")
	b.Cuenta:SetPoint("BOTTOMRIGHT", -3, 3)
	b.Tecla = b:CreateFontString(nil, "OVERLAY")
	K.Fuente(b.Tecla, "pequeno")
	b.Tecla:SetPoint("TOPLEFT", 3, -3)
	b.Tecla:SetPoint("TOPRIGHT", -3, -3)
	b.Tecla:SetJustifyH("LEFT")
	b.Tecla:SetWordWrap(false)
	b.Etiqueta = b:CreateFontString(nil, "OVERLAY")
	K.Fuente(b.Etiqueta, "pequeno")
	-- Los nombres de siempre del botón, para quien le suma algo encima
	-- (Rutas/ObjetoMision.lua): Label = la etiqueta, Icon = el ícono,
	-- itemID = el objeto que lleva, tint = "near" | "far" | nil (alcance).
	b.Label, b.Icon = b.Etiqueta, b.Icono
	b.Borde = true
	K.Pintar(b, pintar)
	-- (los scripts de ratón: los botones sí toman el clic)
	b:SetScript("OnEnter", function(self)
		self.encima = true
		if self:GetAlpha() < 1 then self:SetAlpha(1) end -- (a media luz: con el ratón encima, entero)
		pintar(self)
		local T = rawget(_G, "GameTooltip")
		if T and globo then
			T:SetOwner(self, "ANCHOR_RIGHT")
			globo(self, T)
			if not self.alfaDentro then
				local fijo = N.Ajuste("ui.lockHud")
				T:AddLine(fijo and L["Mayús y arrastra para moverlos."] or L["Arrastra para moverlos."], 0.6, 0.6, 0.6)
			end
			T:Show()
		end
		if self.alfaDentro then N.Emitir("ALFA_BOTON_SOBRE", self) end
	end)
	b:SetScript("OnLeave", function(self)
		self.encima = nil
		ponerAlfa()
		pintar(self)
		local T = rawget(_G, "GameTooltip")
		if T and T.GetOwner and T:GetOwner() == self then T:Hide() end
		if self.alfaDentro then N.Emitir("ALFA_BOTON_SOBRE", nil) end
	end)
	b:SetScript("OnDragStart", function(self)
		if enCombate() or self.alfaDentro then return end -- (en el recuadro se mueven con él)
		if N.ArrastreBloqueado and N.ArrastreBloqueado() then return end
		moviendo = base
		base:StartMoving()
	end)
	b:SetScript("OnDragStop", soltar)
	b:SetScript("OnHide", function() if moviendo then soltar() end end)
	b.Tecla:SetText(teclaDe(b))
	return b
end

local function pintarObjeto(b)
	local id = b.id
	if not id then return end
	local Cc = Cl()
	b.Icono:SetTexture((Cc.IconoObjeto and Cc.IconoObjeto(id)) or "Interface\\Icons\\INV_Misc_QuestionMark")
	local n = cuantos(id)
	b.Cuenta:SetText(n > 1 and tostring(n) or "")
	local f = (rawget(_G, "C_Container") or {}).GetItemCooldown or (rawget(_G, "C_Item") or {}).GetItemCooldown
	local ok, ini, dur = false, 0, 0
	if type(f) == "function" then ok, ini, dur = pcall(f, id) end
	ini, dur = ok and num(ini) or 0, ok and num(dur) or 0
	local cd = b.Recarga
	-- (1.9.1: con la recarga corriendo, su número va solo: la cuenta y la tecla quedaban encimadas debajo)
	local corre = dur > 2 and ini + dur > GetTime()
	b.Cuenta:SetShown(not corre)
	b.Tecla:SetShown(not corre)
	if dur and dur > 0 then
		if cd.SetCooldown then cd:SetCooldown(ini, dur) end
	elseif cd.Clear then
		cd:Clear()
	elseif cd.SetCooldown then
		cd:SetCooldown(0, 0)
	end
	local usable = true
	local CI = rawget(_G, "C_Item")
	if type(CI) == "table" and CI.IsUsableItem then
		local okU, si = pcall(CI.IsUsableItem, id)
		usable = not okU or N.Leer(si) ~= false
	end
	b.Icono:SetDesaturated(n == 0 or not usable)
end

-- El color de alcance: solo mientras se ve, cada 0,2 s y nunca en combate
-- (el juego no deja preguntar el alcance a un addon en combate).
alcance = function(b, dt)
	b.t = (b.t or 0) + dt
	if b.t < 0.2 then return end
	b.t = 0
	local CI = rawget(_G, "C_Item")
	local lejos, tinte = false, nil
	if b.id and not enCombate() and type(CI) == "table" and CI.IsItemInRange and juego("UnitExists") and UnitExists("target") then
		local ok, si = pcall(CI.IsItemInRange, b.id, "target")
		local v = ok and N.Leer(si)
		lejos = v == false
		tinte = (v == true and "near") or (v == false and "far") or nil
	end
	if lejos ~= b.lejos or tinte ~= b.tint then
		-- (b.tint antes del color: quien engancha SetVertexColor ya lee el nuevo)
		b.lejos, b.tint = lejos, tinte
		if lejos then b.Icono:SetVertexColor(N.Kit.Color("peligro")) else b.Icono:SetVertexColor(1, 1, 1, 1) end
	end
end

-- ranura (1.9.7): el arma (16 o 17) donde va lo que se usa; el botón seguro del juego lo pone ahí (target-slot).
local function ponerObjeto(b, id, ranura)
	b.quiere, b.quiereRanura = id, ranura
	N.FueraDeCombate("comodidades.botones." .. b:GetName(), function()
		local x = b.quiere
		b:SetAttribute("type", x and "item" or nil)
		b:SetAttribute("item", x and ("item:" .. x) or nil)
		if b.quiereRanura or b.ranura then
			b.ranura = x and b.quiereRanura or nil
			b:SetAttribute("target-slot", b.ranura)
		end
		b.id, b.itemID, b.lejos, b.tint = x, x, nil, nil
		b.alfaLleva = x ~= nil or nil
		if x then pintarObjeto(b) end
		cambioLoQueSeVe()
	end)
	if b.id then pintarObjeto(b) end
end

local function globoObjeto(b, T)
	if b.id and T.SetItemByID then T:SetItemByID(b.id) end
end

local estado = { lista = {}, tipos = {}, firma = nil, ciclo = 1 }
local raros = { lista = {}, firma = nil, ciclo = 1 }
local pasoTecla = { tipo = nil, valor = nil, lista = {}, firma = nil, ciclo = 1 }

-- 1.7.0: el de apuntar, solo donde sirve. A quien está al otro lado del mapa no se le puede apuntar, y su
-- ícono ahí nada más estorbaba: un PNJ, cerca de donde está; un bicho, en su zona. Sin saber dónde están
-- (o dentro de una mazmorra), como siempre. Su tecla sigue sirviendo en todos lados.
local ALCANCE = { npc = 200, mob = 400 } -- yardas
local function sirveAhora()
	local Cc = Cl()
	local c, x, y
	if N.MiPosicionMundo and not (Cc.EnInstancia and Cc.EnInstancia()) then c, x, y = N.MiPosicionMundo() end
	c, x, y = num(c), num(x), num(y)
	if not (c and x and y) then return true end
	local mapa = N.MiPosicion and num((N.MiPosicion())) or nil
	local lejos = false
	for _, o in ipairs(Pa.Abiertos()) do
		local tipo = (o.tipo == "hacer" and "mob") or (VERBO_PNJ[o.tipo] and "npc") or nil
		if tipo and (tipo == estado.tipos[1]) then
			local p = o.mundo
			local wx, wy = type(p) == "table" and num(p.wx), type(p) == "table" and num(p.wy)
			if not (wx and wy and p.c) then return true end
			if p.c == c then
				if tipo == "mob" and mapa and o.mapa == mapa then return true end
				local d = ALCANCE[tipo] + (num(p.r) or 0)
				if (wx - x) * (wx - x) + (wy - y) * (wy - y) <= d * d then return true end
			end
			lejos = true
		end
	end
	return not lejos
end

local COLOR_TIPO = { mob = "peligro", npc = "exito" }
local function ponerBlanco(b)
	N.FueraDeCombate("comodidades.botones.blanco", function()
		local tipo = estado.tipos[estado.ciclo]
		local texto = Bt.Macro(estado.lista, estado.ciclo, Bt.LineaMarca(tipo), tipo == "mob" and pingMision() or nil)
		b:SetAttribute("type", texto and "macro" or nil)
		b:SetAttribute("macrotext", texto)
		local frente = estado.lista[estado.ciclo]
		b.Etiqueta:SetText(frente or "")
		local plato = Ca.On("targetPlate")
		b.colorEtiqueta = plato and COLOR_TIPO[tipo] or nil
		if b.colorEtiqueta then b.Etiqueta:SetTextColor(N.Kit.Color(b.colorEtiqueta)) else b.Etiqueta:SetTextColor(N.Kit.Color("textoSuave")) end
		b.sirve = sirveAhora()
		b.alfaLleva = (texto and b.sirve) and true or nil
		cambioLoQueSeVe()
	end)
end
-- Mientras haya a quién apuntar, cada 2 s: ¿ya llegaste (o ya te fuiste)?
local function revisarAlcance()
	if #estado.lista == 0 then N.Quitar("comodidades.blanco") return end
	if enCombate() or not Bt.blanco then return end
	if sirveAhora() ~= Bt.blanco.sirve then ponerBlanco(Bt.blanco) end
end

local function globoBlanco(b, T)
	T:SetText(L["Apuntar a lo que pide el paso"])
	for i, n in ipairs(estado.lista) do
		local r, g, bl = N.Kit.Color(i == estado.ciclo and "texto" or "textoSuave")
		T:AddLine(n, r, g, bl)
	end
	T:AddLine(L["Otro clic: el siguiente nombre."], 0.6, 0.6, 0.6)
end

-- 1.5.0 (oleada 3): el brillo del objeto que empieza una misión (qol.questLoot):
-- un borde del acento que late (una animación del juego, sin OnUpdate).
-- 1.7.7 (mejora 3): late unos segundos cuando llega un objeto nuevo y luego queda el borde quieto (antes latía
-- sin fin, y volvía a empezar en cada repaso: algo que siempre late enseña a no mirarlo). `id`: el objeto.
Bt.LATIDO = 10 -- segundos
function Bt.Brillo(b, si, id)
	if not b then return end
	b.alfaEmpieza = si and true or nil
	if not si then
		if b.Brillo then b.Brillo.Latido:Stop() b.Brillo:Hide() end
		b.alfaBrilloDe = nil
		N.Quitar("comodidades.botones.latido")
		return
	end
	if not b.Brillo then
		local g = CreateFrame("Frame", nil, b)
		g:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 3)
		g:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
		g:EnableMouse(false)
		M.BordeFino(g, "acento", 1, "OVERLAY", 2)
		local a = g:CreateAnimationGroup()
		a:SetLooping("BOUNCE")
		local f = a:CreateAnimation("Alpha")
		f:SetFromAlpha(1)
		f:SetToAlpha(0.25)
		f:SetDuration(0.6)
		g.Latido = a
		b.Brillo = g
	end
	b.Brillo:Show()
	if b.alfaBrilloDe == (id or true) then return end -- (el mismo objeto: no vuelve a latir)
	b.alfaBrilloDe = id or true
	if N.Ajuste("ui.reduceMotion") then return end
	b.Brillo.Latido:Play()
	N.Una("comodidades.botones.latido", Bt.LATIDO, function() if b.Brillo then b.Brillo.Latido:Stop() end end)
end

-- 1.5.0 (oleada 3): el mismo botón para quien arma otro (EspacioBolsas.lua: AlfaBagButton).
Bt.Nuevo = nuevo
Bt.PintarObjeto = function(b) pintarObjeto(b) end

local fuentesRaros = {}
-- Otro módulo (o el puente) dice qué raros hay cerca: fn() -> { nombre, ... }
function Bt.FuenteRaros(nombre, fn)
	if nombre == nil then return end
	fuentesRaros[nombre] = type(fn) == "function" and fn or nil
	Bt.Pronto()
end
local function rarosCerca()
	local out, visto = {}, {}
	for _, fn in pairs(fuentesRaros) do
		local ok, l = pcall(fn)
		for _, n in ipairs(ok and type(l) == "table" and l or {}) do
			if Bt.NombreSeguro(n) and not visto[n] then visto[n] = true out[#out + 1] = n end
		end
	end
	table.sort(out)
	return out
end

local function ponerRaro(b)
	N.FueraDeCombate("comodidades.botones.raro", function()
		local texto = Bt.Macro(raros.lista, raros.ciclo, nil, Bt.LineaPing())
		b:SetAttribute("type", texto and "macro" or nil)
		b:SetAttribute("macrotext", texto)
		b.Etiqueta:SetText(raros.lista[raros.ciclo] or "")
		b.alfaLleva = texto ~= nil or nil
		cambioLoQueSeVe()
	end)
end
local function globoRaro(b, T)
	T:SetText(L["Apuntar al raro"])
	for _, n in ipairs(raros.lista) do T:AddLine(n, 1, 1, 1) end
	T:AddLine(L["Otro clic: el siguiente nombre."], 0.6, 0.6, 0.6)
end

-- La tecla del paso: lo primero que se puede hacer.
function Bt.AccionPaso()
	local MV = M.MapaVuelo
	local nodo = MV and MV.NodoParaTomar and MV.NodoParaTomar()
	if nodo then return "vuelo", nodo end
	local paso = Pa.Actual()
	if not paso then return nil end
	for _, o in ipairs(Pa.Abiertos(paso)) do
		if not o.opcional then
			if o.tipo == "usar" and o.objeto and cuantos(o.objeto) > 0 and not enVuelo() then return "objeto", o.objeto end
			if o.tipo == "piedra" and not o.fijar and Bt.QuierePiedra() then return "objeto", PIEDRA end
			if o.tipo == "hacer" then
				local l = Bt.Nombres(paso)
				if #l > 0 and tipos[1] == "mob" then return "blanco", l end
			end
			if VERBO_PNJ[o.tipo] then
				local n = nombrePnj(o.pnj, o.nombre)
				if n then return "pnj", n end
			end
		end
	end
	local id = Bt.Objeto()
	if id then return "objeto", id end
	return nil
end

local function ponerTecla(b)
	N.FueraDeCombate("comodidades.botones.tecla", function()
		local texto, obj
		if pasoTecla.tipo == "blanco" then
			texto = Bt.Macro(pasoTecla.lista, pasoTecla.ciclo, Bt.LineaMarca("mob"), pingMision())
		elseif pasoTecla.tipo == "pnj" then
			texto = Bt.Macro({ pasoTecla.valor }, 1, Bt.LineaMarca("npc"))
		elseif pasoTecla.tipo == "objeto" then
			obj = "item:" .. pasoTecla.valor
		end
		b:SetAttribute("type", obj and "item" or texto and "macro" or nil)
		b:SetAttribute("item", obj)
		b:SetAttribute("macrotext", texto)
	end)
end

local function siguienteMarca(tipo)
	if not tipo or not Ca.On("markTarget") or marcaDe(tipo) ~= "cycle" or not Bt.PuedeMarcar() then return false end
	clics = clics + 1
	return true
end

---------------------------------------------------------------------------
-- 1.7.7 (R5, T3/T4): ¿la tecla llega a un botón guardado? Solo el juego lo dice (S: el juego hace clic en el
-- botón por su nombre sin mirar si se ve; AlfaStepButton ya depende de eso desde la 1.5.0). Una sonda callada:
-- un clic que llega a un botón escondido es su tecla, salvo el de la tarjeta del objeto del recuadro o del
-- detalle (hace clic en el mismo botón: Rutas/Rastreador.lua la anota en b.alfaTarjetas y b.alfaClicTarjeta).
---------------------------------------------------------------------------
local function deLaTarjeta(b)
	local t0 = tonumber(b.alfaClicTarjeta)
	if t0 and GetTime and GetTime() - t0 < 0.2 then return true end
	for _, t in ipairs(type(b.alfaTarjetas) == "table" and b.alfaTarjetas or {}) do
		if t.IsVisible and t:IsVisible() and t.IsMouseOver and t:IsMouseOver() then return true end
	end
	return false
end
function Bt.SondaTecla(b)
	if not b or b:IsShown() or deLaTarjeta(b) then return end
	if N.FaltaProbar and N.FaltaProbar("recuadro.tecla") then
		N.Probado("recuadro.tecla", "si", L["La tecla usó un botón del paso con el recuadro cerrado."])
	end
end

-- -> { clave, ... } de los botones del paso que tienen tecla (solo leer)
function Bt.ConTecla()
	local f, out = juego("GetBindingKey"), {}
	if not f then return out end
	for _, n in ipairs({ "AlfaQuestItemButton", "AlfaTargetButton", "AlfaHearthButton", "AlfaRareButton", "AlfaHealButton" }) do
		local ok, k = pcall(f, "CLICK " .. n .. ":LeftButton")
		if ok and type(k) == "string" and k ~= "" then out[#out + 1] = n end
	end
	return out
end

---------------------------------------------------------------------------
-- 1.8.2 (9): «Ponle una tecla a este botón». Ningún botón del paso tenía tecla (/alfa confirmar: NO). Una sola vez,
-- en el recuadro, una línea con una tecla LIBRE (nada asignado en el juego: GetBindingAction) para el botón que
-- más explica la fila: «Usar esa» la pone (SetBinding y SaveBindings, fuera de pelea: K.Teclas.Poner), «Otra» abre
-- «Tus atajos» esperando la tecla y «No» (la X) no vuelve a preguntar. Si ya hay una tecla en cualquiera de los
-- botones del paso, no sale. Nunca en pelea.
--   Bt.OfertaTecla() -> { tecla, texto, accion, boton } | nil     Bt.PonerTecla(o)     Bt.RespondioTecla(como)
---------------------------------------------------------------------------
-- (en este orden: Mayús, Alt y Ctrl con letras que el juego casi nunca usa; nunca una tecla sola)
Bt.TECLAS_LIBRES = { "SHIFT-E", "SHIFT-Q", "SHIFT-R", "SHIFT-F", "SHIFT-G", "SHIFT-X", "ALT-E", "ALT-Q", "ALT-R", "ALT-F",
	"ALT-G", "CTRL-E", "CTRL-Q", "CTRL-R" }
local libreEn, libreK = -1e9, nil -- (el recuadro se pinta seguido: la búsqueda vale 3 s)
local function teclaLibre()
	local f = juego("GetBindingAction")
	if not f then return nil end
	local t = GetTime and GetTime() or 0
	if libreK and t - libreEn < 3 then
		local ok, a = pcall(f, libreK, true)
		if ok and (a == nil or a == "") then return libreK end
	end
	libreEn, libreK = t, nil
	for _, k in ipairs(Bt.TECLAS_LIBRES) do
		local ok, a = pcall(f, k, true)
		if ok and (a == nil or a == "") then libreK = k return k end
	end
	return nil
end
-- 1.8.9 (1): la misma tecla libre le sirve a «Abrir Alfa» (Alfa_Bienvenida/Teclas.lua): una sola búsqueda de teclas libres.
if type(AlfaComodidades) == "table" then AlfaComodidades.TeclaLibre = function() return teclaLibre() end end
function Bt.RespondioTecla(como)
	local d = N.Datos("comodidades")
	d.teclaPasoRespuesta = como or "no"
end
function Bt.OfertaTecla()
	if enCombate() or not juego("SetBinding") then return nil end
	if N.Datos("comodidades").teclaPasoRespuesta then return nil end
	local acc = Bt.Acciones()
	local p = acc and acc.primera
	local b = p and p.boton
	if not (b and b.GetName and b:GetName()) or p.clave == "poner" then return nil end -- (1.9.7: ese va y viene, sin tecla)
	if #Bt.ConTecla() > 0 or Bt.TieneTeclaObjeto() then return nil end
	local k = teclaLibre()
	local Te = N.Kit and N.Kit.Teclas
	if not (k and Te and Te.Poner) then return nil end
	return { tecla = k, texto = Te.Nombre(k) or k, accion = "CLICK " .. b:GetName() .. ":LeftButton", boton = b }
end
function Bt.PonerTecla(o)
	if type(o) ~= "table" then return false end
	Bt.RespondioTecla("si")
	N.FueraDeCombate("comodidades.teclaPaso", function()
		local Te = N.Kit and N.Kit.Teclas
		if Te and Te.Poner then Te.Poner(o.accion, o.tecla) end
	end)
	return true
end

---------------------------------------------------------------------------
-- 1.7.9 (mejora 29): el objeto de misión no se pierde con el recuadro cerrado. /alfa confirmar dijo «NO» (ningún
-- botón del paso con tecla) y el objeto se usó 0 veces: cerrado el recuadro, el botón se guarda y sin tecla no hay
-- manera de usarlo. La primera vez que pasa, se ofrece una de las dos salidas; una vez por cuenta.
---------------------------------------------------------------------------
local TECLA_OBJETO = "CLICK AlfaQuestItemButton:LeftButton"
Bt.TECLA_OBJETO = TECLA_OBJETO
function Bt.TieneTeclaObjeto()
	local f = juego("GetBindingKey")
	if not f then return false end
	for _, a in ipairs({ TECLA_OBJETO, "CLICK AlfaStepButton:LeftButton" }) do
		local ok, k = pcall(f, a)
		if ok and type(k) == "string" and k ~= "" then return true end
	end
	return false
end
local function recuadroCerrado()
	return hayRecuadro() and Ca.On("buttonDock") and N.Ajuste("ui.shown") == false and not N.Oculto()
end
local function quiereOfrecer(obj)
	if not obj or enCombate() or not recuadroCerrado() or estadoBotones() ~= "guardados" then return false end
	if N.Datos("comodidades").teclaObjetoOfrecida then return false end
	return not Bt.TieneTeclaObjeto()
end
if N.SirveSi then
	-- (en «Lo que me perdí» sirve mientras el recuadro siga cerrado, sin tecla y el paso pida un objeto)
	N.SirveSi("comodidades.teclaObjeto", function()
		return recuadroCerrado() and not Bt.TieneTeclaObjeto() and Bt.Objeto() ~= nil
	end)
end
function Bt.OfrecerTecla(obj)
	if not quiereOfrecer(obj) then return false end
	-- (se mira otra vez en un momento: al entrar el recuadro aún no se pinta)
	N.UnaSiNo("comodidades.teclaObjeto", 2, function()
		local ahora = Bt.Objeto()
		if not quiereOfrecer(ahora) then return end
		-- (mientras se entra en silencio se guardaría sin verse: la otra vuelta de Repasar lo vuelve a intentar)
		if N.Entrando and N.Entrando() then return end
		N.Datos("comodidades").teclaObjetoOfrecida = true
		N.Kit.Aviso({ id = "comodidades.teclaObjeto", icono = "ic-misiones", prioridad = 2, sirve = "comodidades.teclaObjeto",
			titulo = L["Tu objeto de misión, a la mano"],
			texto = L["Este paso pide usar un objeto y tu recuadro está cerrado. Ábrelo para ver su botón o ponle una tecla y úsalo sin abrirlo."],
			acciones = {
				{ texto = L["Abrir el recuadro"], alClic = function()
					local R = rawget(_G, "AlfaRuta")
					if type(R) == "table" and type(R.AbrirRastreador) == "function" then R.AbrirRastreador() end
				end },
				{ texto = L["Ponerle una tecla"], alClic = function()
					local Bv = rawget(_G, "AlfaBienvenida")
					if type(Bv) == "table" and type(Bv.Teclas) == "function" then Bv.Teclas({ tecla = TECLA_OBJETO }) end
				end },
			} })
	end)
	return true
end

local function armar()
	if base then return end
	base = CreateFrame("Frame", nil, UIParent)
	base:SetSize(TAM, TAM)
	base:SetMovable(true)
	base:SetClampedToScreen(true)
	base:SetClampRectInsets(0, 0, ESPACIO, -2 * ESPACIO)
	item = nuevo("AlfaQuestItemButton", globoObjeto)
	item:SetScript("OnUpdate", function(self, dt) alcance(self, dt) end)
	item:HookScript("PostClick", function(self, _, abajo)
		if abajo or not self.alfaEmpieza then return end
		if M.Empieza and self.id then M.Empieza.Usado(self.id) end
	end)
	piedra = nuevo("AlfaHearthButton", globoObjeto)
	blanco = nuevo("AlfaTargetButton", globoBlanco)
	blanco.Icono:SetTexture(MEDIA .. "com-mira")
	blanco.Icono:SetTexCoord(0, 1, 0, 1)
	N.Kit.Pintar(blanco.Icono, function(t) t:SetVertexColor(N.Kit.Color("peligro")) end)
	blanco:HookScript("PostClick", function(_, _, abajo)
		if abajo then return end
		local n = #estado.lista
		local tipo = estado.tipos[estado.ciclo]
		if n > 1 then estado.ciclo = estado.ciclo % n + 1 end
		if siguienteMarca(tipo) or n > 1 then ponerBlanco(blanco) ponerTecla(tecla) end
	end)
	raro = nuevo("AlfaRareButton", globoRaro)
	raro.Icono:SetTexture(MEDIA .. "com-mira")
	raro.Icono:SetTexCoord(0, 1, 0, 1)
	N.Kit.Pintar(raro.Icono, function(t) t:SetVertexColor(N.Kit.Color("raro")) end)
	raro:HookScript("PostClick", function(_, _, abajo)
		if abajo then return end
		local n = #raros.lista
		if n > 1 then raros.ciclo = raros.ciclo % n + 1 ponerRaro(raro) end
	end)
	tecla = CreateFrame("Button", "AlfaStepButton", UIParent, "SecureActionButtonTemplate")
	tecla:RegisterForClicks("AnyUp", "AnyDown")
	tecla:Hide()
	tecla:HookScript("PostClick", function(_, _, abajo)
		if abajo then return end
		if pasoTecla.tipo == "vuelo" then
			local MV = M.MapaVuelo
			if MV and MV.Tomar then MV.Tomar() end
			return
		end
		local n = #pasoTecla.lista
		if pasoTecla.tipo == "blanco" and n > 1 then pasoTecla.ciclo = pasoTecla.ciclo % n + 1 end
		if siguienteMarca(pasoTecla.tipo == "pnj" and "npc" or pasoTecla.tipo == "blanco" and "mob" or nil) or n > 1 then
			ponerTecla(tecla)
			ponerBlanco(blanco)
		end
	end)
	-- 1.8.2 (37): el de curarte, la mejor poción o venda que llevas (se arma fuera de pelea, como todos)
	curar = nuevo("AlfaHealButton", globoObjeto)
	-- 1.9.7 (10): lo que llevas y no traes puesto. Con el clic, esa cosa calla mientras hace efecto y sigue la otra.
	poner = nuevo("AlfaReadyButton", globoObjeto)
	poner:HookScript("PostClick", function(self, _, abajo)
		if abajo or enCombate() or not (self.id and self.alfaToca) then return end
		local z = rawget(_G, "AlfaMazmorras")
		if type(z) == "table" and z.PorPonerUsado then z.PorPonerUsado(self.alfaToca) end
		N.Una("comodidades.poner.sigue", 1, Bt.PonerListo)
	end)
	juego_ = { piedra, item, blanco, raro, curar, poner }
	piedra.alfaClave, item.alfaClave, blanco.alfaClave, raro.alfaClave, curar.alfaClave = "piedra", "objeto", "blanco", "raro", "curar"
	poner.alfaClave = "poner"
	orden[1], orden[2], orden[3], orden[4], orden[5], orden[6] = blanco, item, piedra, raro, curar, poner
	for _, b in ipairs(juego_) do
		b:HookScript("OnShow", function() for _, o in ipairs(juego_) do ponerEtiqueta(o) end end)
		b:HookScript("PostClick", function(self, _, abajo)
			if abajo then return end
			Bt.SondaTecla(self)
			-- 1.7.7 (mejora 16): cuántas veces usas cada uno (solo en tu PC; Nucleo/Uso.lua, la página «recuadro»)
			local U = N.Uso
			if U and U.Anotar and self.alfaClave then U.Anotar("recuadro", "boton." .. self.alfaClave) end
		end)
	end
	Bt.item, Bt.piedra, Bt.blanco, Bt.raro, Bt.tecla, Bt.curar, Bt.poner = item, piedra, blanco, raro, tecla, curar, poner
	acomodar()
	N.Emitir("ALFA_BOTONES") -- (el recuadro, ya pintado, les da su lugar)
end

local function firmaMarca()
	if not Ca.On("markTarget") then return (pingMision() or "") .. "\n" end
	return tostring(marcaDe("mob")) .. " " .. tostring(marcaDe("npc")) .. " " .. tostring(Bt.PuedeMarcar()) .. "\n" .. (pingMision() or "") .. "\n"
end

-- 1.9.7 (10): qué toca poner ahora (Alfa_Mazmorras/PorPoner.lua), sin lo que guardas (marca, candado, lo que pide una
-- misión o tu guía). Mientras lleves algo de esto se mira cada 10 s (lo que traes puesto se acaba solo); sin nada, nunca.
local PONER_CADA = 10
local function sePuedeGastar(id) return not Ca.Protegido(id) end
function Bt.PonerListo()
	if not poner then return end
	local z = rawget(_G, "AlfaMazmorras")
	z = type(z) == "table" and z.PorPoner and z or nil
	local va = z and Ca.Activa("readyButton") and not N.Oculto()
	local x, hay
	if va then N.LlamarProtegido(function() x, hay = z.PorPoner(sePuedeGastar), z.LlevaPorPoner() end) end
	local id, ranura = x and x.id, x and x.ranura
	if id ~= poner.quiere or ranura ~= poner.quiereRanura then
		poner.alfaToca = x and x.clave or nil
		ponerObjeto(poner, id, ranura)
	end
	if hay then
		if not poner.alfaMira then
			poner.alfaMira = true
			N.Cada("comodidades.poner", PONER_CADA, Bt.PonerListo)
		end
	elseif poner.alfaMira then
		poner.alfaMira = nil
		N.Quitar("comodidades.poner")
	end
end

function Bt.Repasar()
	if not manda() then
		if item then
			ponerObjeto(item, nil)
			ponerObjeto(piedra, nil)
			ponerObjeto(curar, nil)
			ponerObjeto(poner, nil)
			N.Quitar("comodidades.poner")
			estado.lista, estado.firma = {}, nil
			ponerBlanco(blanco)
			raros.lista, raros.firma = {}, nil
			ponerRaro(raro)
		end
		return
	end
	-- Los botones seguros se crean fuera de combate (un /reload en una pelea:
	-- se arman al terminar).
	if not base and enCombate() then
		N.FueraDeCombate("comodidades.botones.armar", Bt.Pronto)
		return
	end
	armar()
	local visible = not N.Oculto()
	local paso = Pa.Actual()
	-- Lo del paso primero; sin nada, lo que empieza una misión (Empieza.lua), brillando.
	local obj, empieza = Ca.Activa("itemButton") and visible and Bt.Objeto() or nil, nil
	if not obj and Ca.Activa("itemButton") and visible and not enVuelo() and M.Empieza then
		obj = M.Empieza.Actual()
		empieza = obj ~= nil
	end
	Bt.Brillo(item, empieza, empieza and obj or nil)
	ponerObjeto(item, obj)
	if obj and not empieza then Bt.OfrecerTecla(obj) end
	ponerObjeto(piedra, Ca.Activa("hearthButton") and visible and Bt.QuierePiedra() and PIEDRA or nil)
	-- 1.8.2 (37): lo mejor que llevas para curarte (Alfa_Inicio/Comida.lua: la misma cuenta de «lo que llevas»)
	ponerObjeto(curar, Ca.Activa("healButton") and visible and Bt.MejorCurar() or nil)
	Bt.PonerListo()

	local l, t = {}, {}
	if Ca.Activa("targetButton") and visible and paso then l, t = Bt.Nombres(paso) end
	local nombresFirma = concat(l, "\n")
	local firma = firmaMarca() .. nombresFirma
	if firma ~= estado.firma then
		estado.firma = firma
		local cl, ct = {}, {}
		for i = 1, #l do cl[i], ct[i] = l[i], t[i] end
		if nombresFirma ~= estado.nombresFirma then
			estado.nombresFirma = nombresFirma
			if #cl > 0 and Ca.On("targetAnnounce") then N.Imprimir(format(L["Apuntando a: %s"], concat(cl, ", "))) end
		end
		estado.lista, estado.tipos, estado.ciclo = cl, ct, 1
		ponerBlanco(blanco)
		if #cl > 0 then N.Cada("comodidades.blanco", 2, revisarAlcance) else N.Quitar("comodidades.blanco") end
	else
		revisarAlcance() -- (el mismo nombre en otro lugar)
	end

	local r = (Ca.Activa("rareButton") and visible) and rarosCerca() or {}
	local fr = concat(r, "\n")
	if fr ~= raros.firma then
		raros.firma, raros.lista, raros.ciclo = fr, r, 1
		ponerRaro(raro)
	end

	local tipo, valor = Bt.AccionPaso()
	local copia = {}
	if tipo == "blanco" then for i = 1, #valor do copia[i] = valor[i] end end
	local ft = firmaMarca() .. tostring(tipo) .. "\n" .. (tipo == "blanco" and concat(copia, "\n") or tostring(valor))
	if ft ~= pasoTecla.firma then
		pasoTecla.firma, pasoTecla.tipo, pasoTecla.ciclo, pasoTecla.lista = ft, tipo, 1, copia
		pasoTecla.valor = tipo ~= "blanco" and valor or nil
		ponerTecla(tecla)
	end
end

local pendiente = false
function Bt.Pronto()
	if pendiente then return end
	pendiente = true
	N.Despues(0, function()
		pendiente = false
		N.LlamarProtegido(Bt.Repasar)
	end)
end

function Bt.Restablecer()
	Ca.Estado().buttonPos = nil
	acomodar()
end

local function repintarObjetos()
	if item and item.id then pintarObjeto(item) end
	if piedra and piedra.id then pintarObjeto(piedra) end
	if curar and curar.id then pintarObjeto(curar) end
	if poner and poner.id then pintarObjeto(poner) end
end

Pa.AlCambiar(Bt.Pronto)
N.AlConectar(Bt.Pronto)
N.Evento("PLAYER_REGEN_DISABLED", soltar)
-- (1.9.7: al empezar la pelea ya no se come ni se afila: ese botón se guarda antes de que el juego los cierre)
N.Evento("PLAYER_REGEN_DISABLED", function()
	if poner and poner.quiere then poner.alfaToca = nil ponerObjeto(poner, nil) end
end)
for _, ev in ipairs({ "PLAYER_REGEN_ENABLED", "PLAYER_UPDATE_RESTING", "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP" }) do
	N.Evento(ev, function() if poner then N.UnaSiNo("comodidades.poner.pronto", 1, Bt.PonerListo) end end)
end
N.Evento("BAG_UPDATE_DELAYED", function() repintarObjetos() Bt.Pronto() end)
N.Evento("BAG_UPDATE_COOLDOWN", repintarObjetos)
N.Evento("GROUP_ROSTER_UPDATE", Bt.Pronto)
N.Evento("PARTY_LEADER_CHANGED", Bt.Pronto)
N.Evento("PLAYER_CONTROL_LOST", Bt.Pronto)
N.Evento("PLAYER_CONTROL_GAINED", Bt.Pronto)
N.Evento("UPDATE_BINDINGS", function()
	for _, b in ipairs(juego_) do b.Tecla:SetText(teclaDe(b)) end
end)
N.Escuchar("RARE_NEARBY", Bt.Pronto)
N.Escuchar("QUEST_LOOT_CHANGED", Bt.Pronto)
N.Escuchar("FLIGHT_MARK_CHANGED", Bt.Pronto)
N.Escuchar("ALFA_HIDDEN", function() acomodar() Bt.Pronto() end)
N.Escuchar("SETTING_CHANGED", function(ruta)
	if type(ruta) ~= "string" then return end
	if ruta == "" or ruta == "qol" or ruta == "qol.buttonScale" or ruta == "qol.buttonTextSide" then acomodar() end
	if ruta == "" or ruta == "qol" or ruta == "qol.buttonDock" then
		if not Ca.On("buttonDock") then Bt.Acoplar(nil) end
		acomodar() -- (prendido con el recuadro cerrado: guardados)
		N.Emitir("ALFA_BOTONES") -- (prendido, el recuadro los vuelve a pedir)
	end
	if ruta == "" or ruta == "qol" or ruta:sub(1, 4) == "qol." then
		estado.firma, pasoTecla.firma = nil, nil
		Bt.Pronto()
	end
end)

-- 1.7.7 (R): lo que solo el juego contesta, en /alfa confirmar. Uno a la vista (que se van con el recuadro) y dos
-- sondas calladas: si la tecla llega a un botón guardado (T4) y qué botones tienen tecla (T3).
if N.PorProbar then
	N.PorProbar({ id = "recuadro.botones", modulo = "comodidades", orden = 1, minutos = 2, version = "1.7.7", titulo = L["Los botones se van con tu recuadro"],
		paso = L["Con un objeto o un enemigo del paso a la vista, cierra el recuadro con su ×. Luego ábrelo con /alfa guia."],
		ojo = { pregunta = L["¿Los botones se fueron con el recuadro y volvieron a su línea al abrirlo?"], si = L["Sí, van con él"], no = L["No, se quedaron"] } })
	N.PorProbar({ id = "recuadro.tecla", modulo = "comodidades", orden = 60, callado = true, sonda = true,
		titulo = L["La tecla de un botón del paso con el recuadro cerrado"],
		paso = L["Con el recuadro cerrado, usa la tecla que le pusiste al objeto de misión."],
		aplica = function()
			if #Bt.ConTecla() > 0 then return true end
			return false, L["No tienes tecla para ningún botón del paso."]
		end })
	N.PorProbar({ id = "recuadro.teclas", modulo = "comodidades", orden = 61, callado = true, titulo = L["Tus teclas de los botones del paso"],
		paso = L["Se marca sola al entrar."],
		hecho = function()
			local n = #Bt.ConTecla()
			if n > 0 then return "si", format(L["%d botones del paso tienen tecla."], n) end
			return "no", L["Ningún botón del paso tiene tecla: con el recuadro cerrado solo los usas abriéndolo."]
		end })
end
