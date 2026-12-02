-- Alfa - Comercio: los materiales de una receta que aún no abres (1.4.5, plan 14).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- «Un plan para conseguir…» desarma lo que se fabrica con las recetas que Alfa
-- vio en el juego. Hasta la 1.4.4 solo las de los oficios que abriste con este
-- personaje (y las guías del motor). Ahora, sin la base de datos de Polestar:
--   1. tu cuenta: las recetas que Comercio guardó al abrir un oficio con
--      CUALQUIERA de tus personajes (d.catalogo, por línea de oficio);
--   2. tu manada: le preguntas a tu hermandad y el Alfa de quien tiene la receta
--      (en su cuenta) te contesta qué lleva; se guarda (con tope) y el plan se
--      rehace solo;
--   3. el juego: con el número de la receta, C_TradeSkillUI.GetRecipeSchematic
--      confirma los materiales (lo mismo que lee Recetas.lua).
-- Si nadie lo sabe, se dice claro (nada inventado).
--
-- Mensajes (AlfaManada.Red, tipo «f»; nada sale al chat):
--   1f|?|<item>                              por la hermandad: ¿qué lleva esto?
--   1f|s|<item>|<receta>|<rinde>|<m1,n1,m2,n2...>   por susurro oculto: esto lleva
--
--   Rm.Materiales(item) -> { item, spell, rinde, reagents = { { item, count } }, fuente, quien } | nil
--   Rm.Preguntar(item) -> ok, motivo ("hermandad" | "espera" | "red" | "sabes")
--   Rm.Lista() -> lo aprendido de la manada
--   AlfaComercio.MaterialesDe(item), .PreguntarMateriales(item), .RecetasManada()

local _, M = ...
local N = AlfaNucleo
local L = M.L

local type, ipairs, pairs, tonumber, tostring, pcall, format, floor = type, ipairs, pairs, tonumber, tostring, pcall, string.format, math.floor

local Rm = {}
M.RecetasManada = Rm

Rm.TIPO = "f"
Rm.TOPE = 300            -- recetas aprendidas de la manada
Rm.MAX_REAGENTES = 8
Rm.CADA_PREGUNTA = 15    -- segundos entre dos preguntas tuyas
Rm.MISMA = 300           -- la misma cosa, una vez cada 5 min
Rm.CADA_RESPUESTA = 5    -- a la misma persona
Rm.ESPERA = 20           -- sin respuesta en esto, se dice que nadie la sabe

local function ahora() return GetTime and GetTime() or 0 end
local function num(v, tope)
	v = tonumber(v)
	if not v or v ~= floor(v) or v < 1 or v > (tope or 10000000) then return nil end
	return v
end

local function datos()
	local d = M.Datos()
	d.manadaRecetas = type(d.manadaRecetas) == "table" and d.manadaRecetas or {}
	return d
end

-- 1. Tu cuenta: la primera receta de cualquier oficio que dé ese objeto.
local function deLaCuenta(item)
	local d = datos()
	for linea, c in pairs(type(d.catalogo) == "table" and d.catalogo or {}) do
		if type(c) == "table" then
			for spell, e in pairs(c) do
				if type(e) == "table" and e.o == item and type(e.r) == "table" and #e.r >= 2 then
					local re = {}
					for i = 1, #e.r - 1, 2 do re[#re + 1] = { item = e.r[i], count = e.r[i + 1] } end
					return { item = item, spell = spell, linea = linea, rinde = e.q or 1, reagents = re, fuente = "cuenta" }
				end
			end
		end
	end
	return nil
end

-- 3. El juego: los materiales de una receta por su número (si los da).
function Rm.DelJuego(spell, item)
	local TS = rawget(_G, "C_TradeSkillUI")
	if not (type(TS) == "table" and type(TS.GetRecipeSchematic) == "function" and num(spell)) then return nil end
	local ok, sch = pcall(TS.GetRecipeSchematic, spell, false)
	if not (ok and type(sch) == "table") then return nil end
	local salida = N.Leer(sch.outputItemID)
	if item and salida ~= nil and salida ~= item then return nil end
	local re = {}
	for _, s in ipairs(type(sch.reagentSlotSchematics) == "table" and sch.reagentSlotSchematics or {}) do
		local r1 = type(s) == "table" and type(s.reagents) == "table" and s.reagents[1]
		local id = type(r1) == "table" and num(N.Leer(r1.itemID))
		local n = num(N.Leer(s.quantityRequired), 1000)
		if s.required ~= false and id and n then re[#re + 1] = { item = id, count = n } end
	end
	if #re == 0 then return nil end
	local q = num(N.Leer(sch.quantityMin), 1000) or 1
	return { item = item or salida, spell = spell, rinde = q, reagents = re, fuente = "juego" }
end

-- El oficio de una receta (línea de habilidad: 171 Alquimia...) | nil
function Rm.LineaDe(spell)
	local TS = rawget(_G, "C_TradeSkillUI")
	if not (type(TS) == "table" and type(TS.GetProfessionInfoByRecipeID) == "function" and M.LineaDeProfesion) then return nil end
	local ok, info = pcall(TS.GetProfessionInfoByRecipeID, spell)
	return ok and M.LineaDeProfesion(info) or nil
end

function Rm.Materiales(item)
	item = num(item)
	if not item then return nil end
	local r = deLaCuenta(item)
	if r then return r end
	local m = datos().manadaRecetas[item]
	if type(m) == "table" and type(m.r) == "table" and #m.r >= 2 then
		-- Lo que diga el juego de esa receta manda sobre lo que llegó por la red.
		local j = Rm.DelJuego(m.s, item)
		local re = {}
		for i = 1, #m.r - 1, 2 do re[#re + 1] = { item = m.r[i], count = m.r[i + 1] } end
		return { item = item, spell = m.s, linea = Rm.LineaDe(m.s), rinde = j and j.rinde or m.q or 1, reagents = j and j.reagents or re, fuente = "manada", quien = m.de }
	end
	return nil
end

function Rm.Lista()
	local out = {}
	for item in pairs(datos().manadaRecetas) do
		local r = Rm.Materiales(item)
		if r and r.fuente == "manada" then out[#out + 1] = r end
	end
	table.sort(out, function(a, b) return a.item < b.item end)
	return out
end

---------------------------------------------------------------------------
-- 2. La manada
---------------------------------------------------------------------------

local function red() local m = rawget(_G, "AlfaManada") return type(m) == "table" and type(m.Red) == "table" and m.Red or nil end
local function enHermandad()
	if not IsInGuild then return false end
	local ok, v = pcall(IsInGuild)
	return ok and v == true
end

local function aviso(o)
	local K = N.Kit
	o.icono, o.lya = o.icono or "ic-oficios", false
	if K and K.Aviso then K.Aviso(o) else N.Imprimir(o.titulo .. " " .. (o.texto or "")) end
end

-- 1.5.6 (B4, equipo «ruido»): el aviso de una sola vez lleva el nombre del
-- objeto, nunca «#1234» ni «Objeto 1234»: si el juego aún no lo trae, lo
-- espera (N.ObjetoListo, hasta 3 s); si no llega, un título sin número.
local function nombreSiSe(item)
	local Cl = N.Cliente
	local n = Cl and Cl.NombreObjeto and Cl.NombreObjeto(item)
	if type(n) == "string" and n ~= "" then return n end
	local X = rawget(_G, "AlfaDatos")
	if type(X) == "table" and type(X.Nombre) == "function" then
		local ok, v = pcall(X.Nombre, "objeto", item)
		if ok and type(v) == "string" and v ~= "" then return v end
	end
	return nil
end
local function avisoConNombre(item, o)
	local listo = false
	local function decir()
		if listo then return end
		listo = true
		o.titulo = nombreSiSe(item) or L["Recetas que buscas"]
		aviso(o)
	end
	if nombreSiSe(item) or not N.ObjetoListo then return decir() end
	pcall(N.ObjetoListo, item, decir)
	if not listo then N.Despues(3, decir) end
end

local ultimaPregunta = -math.huge
local preguntado = {}   -- item -> GetTime()
local esperando = {}    -- item -> true mientras no llega respuesta

function Rm.Preguntar(item)
	item = num(item)
	if not item then return false, "red" end
	if Rm.Materiales(item) then return false, "sabes" end
	if not enHermandad() then return false, "hermandad" end
	local R = red()
	if not (R and type(R.EnviarHermandad) == "function") then return false, "red" end
	local t = ahora()
	if t - ultimaPregunta < Rm.CADA_PREGUNTA or t - (preguntado[item] or -math.huge) < Rm.MISMA then return false, "espera" end
	local ok = pcall(R.EnviarHermandad, "comercio:mat:" .. item, Rm.TIPO, "?|" .. item)
	if not ok then return false, "red" end
	ultimaPregunta, preguntado[item], esperando[item] = t, t, true
	N.Una("comercio.materiales." .. item, Rm.ESPERA, function()
		if not esperando[item] then return end
		esperando[item] = nil
		avisoConNombre(item, { id = "comercio.materiales",
			texto = L["Nadie de tu manada con Alfa conectado sabe esa receta. Ábrela una vez en tu oficio (con cualquiera de tus personajes) y Alfa la aprende."] })
	end)
	return true
end

-- -> el texto para el jugador de lo que pasó al preguntar
function Rm.TextoMotivo(motivo)
	if motivo == "hermandad" then return L["Para preguntarle a tu manada necesitas una hermandad."] end
	if motivo == "espera" then return L["Ya le pregunté a tu manada hace poco: espera su respuesta."] end
	if motivo == "sabes" then return L["Alfa ya sabe qué lleva."] end
	return L["Ahora no se puede hablar con la manada. Prueba en un rato."]
end

local respondidoA = {}  -- remitente -> GetTime()

local function oir(_, remitente, campos)
	if type(campos) ~= "table" then return end
	local que = campos[1]
	if que == "?" then
		-- Alguien pregunta: contesto solo si mi cuenta tiene esa receta.
		if N.Get and N.Get("manada", "encargos") == false then return end
		local item = num(campos[2])
		local r = item and deLaCuenta(item)
		if not (r and remitente) then return end
		local t = ahora()
		if t - (respondidoA[remitente] or -math.huge) < Rm.CADA_RESPUESTA then return end
		respondidoA[remitente] = t
		local partes = {}
		for i = 1, math.min(#r.reagents, Rm.MAX_REAGENTES) do
			partes[#partes + 1] = r.reagents[i].item .. "," .. r.reagents[i].count
		end
		local R = red()
		if R and type(R.EnviarLibre) == "function" then
			pcall(R.EnviarLibre, "comercio:matr:" .. item, Rm.TIPO,
				format("s|%d|%d|%s|%s", item, r.spell, tostring(floor((r.rinde or 1) * 10 + 0.5) / 10), table.concat(partes, ",")), remitente)
		end
	elseif que == "s" then
		local item, spell = num(campos[2]), num(campos[3])
		local q = tonumber(campos[4])
		if not (item and spell) then return end
		if not (type(q) == "number" and q >= 1 and q <= 100) then q = 1 end
		local r = {}
		for x in tostring(campos[5] or ""):gmatch("[^,]+") do
			r[#r + 1] = num(x)
			if not r[#r] or #r > Rm.MAX_REAGENTES * 2 then return end
		end
		if #r < 2 or #r % 2 ~= 0 then return end
		for i = 1, #r, 2 do if r[i] == item then return end end
		local d = datos()
		local nombre = type(remitente) == "string" and remitente:gsub("%-.*$", "") or nil
		d.manadaRecetas[item] = { s = spell, q = q, r = r, de = nombre, t = floor((time and time() or 0) / 86400) }
		-- Tope: se van las más viejas.
		local lista = {}
		for k, v in pairs(d.manadaRecetas) do lista[#lista + 1] = { k, type(v) == "table" and v.t or 0 } end
		if #lista > Rm.TOPE then
			table.sort(lista, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1] < b[1] end)
			for i = 1, #lista - Rm.TOPE do d.manadaRecetas[lista[i][1]] = nil end
		end
		local ya = esperando[item]
		esperando[item] = nil
		if N.Emitir then N.Emitir("ALFA_MATERIALES", item) end
		if ya then
			avisoConNombre(item, { id = "comercio.materiales", tono = "exito",
				texto = format(L["%s te dijo qué lleva: tu plan ya lo desarma."], nombre or "?") })
		end
	end
end
Rm.Oir = oir

local puesto = false
local function escuchar()
	if puesto then return true end
	local R = red()
	if R and type(R.Escuchar) == "function" then
		local ok, si = pcall(R.Escuchar, Rm.TIPO, oir, true)
		puesto = ok and si and true or false
	end
	return puesto
end
-- Alfa_Manada puede cargar después: al entrar.
if not escuchar() and N.AlConectar then N.AlConectar(escuchar) end

AlfaComercio = type(rawget(_G, "AlfaComercio")) == "table" and rawget(_G, "AlfaComercio") or {}
AlfaComercio.MaterialesDe = function(item) return Rm.Materiales(item) end
AlfaComercio.PreguntarMateriales = function(item)
	local ok, motivo = Rm.Preguntar(item)
	return ok, motivo, not ok and Rm.TextoMotivo(motivo) or nil
end
AlfaComercio.RecetasManada = function() return Rm.Lista() end

if N.Confirmar then
	N.Confirmar("comercio", {
		{ id = "materialesManada", area = L["Comercio"], titulo = L["Los materiales de una receta que no has abierto"],
			texto = L["1. Con alguien de tu hermandad con Alfa que sepa la receta, escribe /alfa conseguir y algo que tú no fabricas.\n2. Toca «Preguntar a mi manada».\nFunciona si: en unos segundos llega «… te dijo qué lleva» y el plan se rehace con sus materiales; si nadie la sabe, Alfa te lo dice."] },
	})
end
