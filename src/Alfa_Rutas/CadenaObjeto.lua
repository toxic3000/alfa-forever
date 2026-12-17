-- Alfa - Rutas: de un objeto a las misiones que lo dan, con su cadena (1.8.1). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, 17/12: «si entro a la Enciclopedia y busco un objeto (la bolsa, el saco de dormir), que me salga la cadena
-- de misiones que debo hacer para conseguirlo». Esta es la única cuenta: la ficha del objeto (Enciclopedia), la
-- pestaña «Para ti» y lo que venga después la leen; nadie la vuelve a calcular (regla «nada repetido» de la 1.8.1).
--
-- De dónde sale:
--   * qué misiones lo dan: AlfaDatos.FuentesDe(item).mision (fijo) y .elegir (a elegir), de VMaNGOS y CMaNGOS,
--     con lo que Alfa aprendió en Forever ya sumado (Alfa_Nucleo/Aprende.lua: lo que el juego enseña en la ventana
--     de la misión, y lo que te dio al entregarla; .aprendidas);
--   * la cadena de cada una: Disponible.lua (Disp.Faltan, con su memoria), la misma que siguen «Llegar a X»
--     (Previas.lua) y AlfaRuta.Desbloquear. Lo ya hecho de la cadena, de sus previas (Disp.Ficha).
--
-- Se calcula una vez por objeto y se guarda hasta que algo cambie la respuesta (Disp.version: misión tomada,
-- entregada o quitada, tu nivel, tus profesiones, los datos al cargar) o Alfa aprenda otra recompensa. Nunca carga
-- datos en combate: entonces responde «espera» y no guarda nada.
--
--   AlfaRuta.CadenaDeObjeto(item) -> r      (= M.CadenaObjeto.De)
--   r = { item, estado, opciones = { op, ... }, mejor = opciones[1] | nil, aprendido = true | nil }
--     estado: "listo" | "espera" (los datos no están: pelea o sin cargar; pregunta otra vez) | "sin" (Alfa no sabe
--             de ninguna misión que lo dé: lo de Forever que nadie ha visto todavía)
--   op = { mision = qid (la que lo da), elegir = true (a elegir) | nil, aprendido = true (de Forever) | nil,
--          puede = bool, razon = texto | nil (por qué no: «Es de la otra facción», «Ya la hiciste»...),
--          motivo = el de Disp.Estado | nil, primera = qid | nil (la primera que te falta: «Seguir esta cadena»),
--          faltan = n (las que te faltan, ella incluida), hechas = n, nivel = n | nil (el que pide si es más que
--          el tuyo), zona = uiMapID | nil (donde se toma la primera que te falta, o ella),
--          pasos = { paso, ... } (las hechas primero, en orden, y ella al final) }
--   paso = { qid, nivel, min, zona, estado, faltaNivel = n | nil, razon = texto | nil, da = true (la que lo da) | nil }
--     estado: "hecha" | "registro" (en tu registro) | "falta" | "nivel" (te falta nivel) | "no" (no la puedes hacer)
--   Orden de las opciones: las que puedes hacer primero; luego la de menos misiones que te faltan, la de menos
--   nivel que te falta, la fija antes que la de elegir y la de número menor.
--   Co.Olvidar()   (el banco: otro jugador u otros datos)
--   Co.Medir() -> { calculos, memoria }   cuántas veces se calculó de verdad y cuántas salió de la memoria

local ADDON, M = ...
local N = M.N
local Co = {}
M.CadenaObjeto = Co

local type, ipairs, pairs, tonumber, rawget = type, ipairs, pairs, tonumber, rawget
local sort = table.sort

Co.MAX_MISIONES = 40   -- misiones que lo dan que se miran, como mucho (un objeto común a elegir en muchas)
Co.MAX_HECHAS = 30     -- de lo ya hecho de cada cadena, como mucho
Co.MAX_PROFUNDO = 10   -- previas de previas (como Disponible.lua)

local medida = { calculos = 0, memoria = 0 }
function Co.Medir() return { calculos = medida.calculos, memoria = medida.memoria } end

local function AD()
	local d = rawget(_G, "AlfaDatos")
	return type(d) == "table" and d or nil
end
local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end
local function CP() return N.Cliente end
local function hecha(q) local C = CP() return C and C.MisionHecha and C.MisionHecha(q) or false end
local function enRegistro(q) local C = CP() return C and C.EnMision and C.EnMision(q) or false end
local function miNivel()
	local C = CP()
	local j = C and C.Jugador and C.Jugador() or {}
	return M.num(j.level, 1)
end
local function Ap() return N.Aprende end

---------------------------------------------------------------------------
-- Qué misiones lo dan
---------------------------------------------------------------------------
-- -> { { mision, elegir, aprendido } }, aprendido (alguna es de lo aprendido) | nil (los datos no están)
local function quienesLoDan(item)
	local D = AD()
	if not (D and D.Listo and D.Listo()) then return nil end
	-- (el catálogo con las fuentes de cada objeto: se carga al pedirlo, nunca en pelea)
	if D.ObjetosListos and not D.ObjetosListos() and enCombate() then return nil end
	local out, ya = {}, {}
	local function poner(q, elegir, aprendido)
		q = tonumber(q)
		if not q or ya[q] or #out >= Co.MAX_MISIONES then return end
		ya[q] = true
		out[#out + 1] = { mision = q, elegir = elegir or nil, aprendido = aprendido or nil }
	end
	-- (AD.FuentesDe ya suma lo aprendido de Forever: aprendidas = { [qid] = true }, Alfa_Nucleo/Aprende.lua)
	local ok, f = pcall(D.FuentesDe or function() end, item)
	f = ok and type(f) == "table" and f or nil
	local apr = f and type(f.aprendidas) == "table" and f.aprendidas or {}
	local alguno = false
	for _, q in ipairs(f and f.mision or {}) do poner(q, false, apr[q]) if apr[q] then alguno = true end end
	for _, q in ipairs(f and f.elegir or {}) do poner(q, true, apr[q]) if apr[q] then alguno = true end end
	return out, alguno
end

---------------------------------------------------------------------------
-- Un paso
---------------------------------------------------------------------------
local function paso(q, estado, nivelYo)
	local BD = M.BD
	local m = BD and BD.Mision and BD.Mision(q)
	local p = { qid = q, nivel = m and m.level or nil, min = m and m.minLevel or nil, zona = m and m.zone or nil, estado = estado }
	if estado == "falta" then
		if enRegistro(q) then
			p.estado = "registro"
		elseif p.min and p.min > nivelYo then
			p.estado, p.faltaNivel = "nivel", p.min - nivelYo
		end
	end
	return p
end

-- Lo ya hecho de la cadena de qid (sus previas, de las de antes a las de después), sin repetir.
local function hechasDe(qid, out, vistas, prof)
	if prof > Co.MAX_PROFUNDO or #out >= Co.MAX_HECHAS then return end
	local Disp = M.Disp
	local f = Disp and Disp.Ficha and Disp.Ficha(qid)
	if not f then return end
	local previas = {}
	for _, p in ipairs(f.preAll or {}) do previas[#previas + 1] = p end
	for _, g in ipairs(f.preAnyG or {}) do
		-- (de «una de», la que hiciste; si ninguna, la que siga la cadena ya la pone Disp.Faltan)
		for _, p in ipairs(g) do if hecha(p) then previas[#previas + 1] = p break end end
	end
	for _, p in ipairs(previas) do
		if not vistas[p] then
			vistas[p] = true
			hechasDe(p, out, vistas, prof + 1)
			if hecha(p) and #out < Co.MAX_HECHAS then out[#out + 1] = p end
		end
	end
end

---------------------------------------------------------------------------
-- Una opción: la cadena de una misión que lo da
---------------------------------------------------------------------------
local function opcion(x, nivelYo)
	local Disp = M.Disp
	local q = x.mision
	local o = { mision = q, elegir = x.elegir, aprendido = x.aprendido, pasos = {}, faltan = 0, hechas = 0, puede = true }
	local que, d = Disp.Faltan(q)
	d = d or {}
	-- Lo hecho de su cadena, arriba.
	local hechas, vistas = {}, { [q] = true }
	hechasDe(q, hechas, vistas, 0)
	for _, h in ipairs(hechas) do o.pasos[#o.pasos + 1] = paso(h, "hecha", nivelYo) end
	o.hechas = #hechas
	if que == "no" then
		o.puede, o.razon, o.motivo = false, d.texto, d.motivo
		if d.motivo == "hecha" or hecha(q) then
			local pq = paso(q, "hecha", nivelYo)
			pq.da = true
			o.pasos[#o.pasos + 1] = pq
			o.hechas = o.hechas + 1
		else
			local b = tonumber(d.bloquea)
			if b and b ~= q then
				local pb = paso(b, "no", nivelYo)
				pb.razon = d.texto
				o.pasos[#o.pasos + 1] = pb
			end
			local pq = paso(q, "no", nivelYo)
			pq.razon, pq.da = (not b or b == q) and d.texto or nil, true
			o.pasos[#o.pasos + 1] = pq
		end
		return o
	end
	local faltan = {}
	if que == "faltan" then for _, p in ipairs(d.previas or {}) do faltan[#faltan + 1] = p end end
	faltan[#faltan + 1] = q
	for i, p in ipairs(faltan) do
		local pp = paso(p, "falta", nivelYo)
		if i == #faltan then pp.da = true end
		o.pasos[#o.pasos + 1] = pp
	end
	o.faltan = #faltan
	o.primera = faltan[1]
	o.nivel = d.nivel
	if que == "nose" then o.nose = true end -- (los datos no dicen qué pide: se enseña sola, sin cadena)
	local primera = o.pasos[#o.pasos - #faltan + 1]
	o.zona = primera and primera.zona or nil
	return o
end

local function nivelQueFalta(o, nivelYo)
	local n = 0
	for _, p in ipairs(o.pasos) do if p.faltaNivel and p.faltaNivel > n then n = p.faltaNivel end end
	if o.nivel and o.nivel - nivelYo > n then n = o.nivel - nivelYo end
	return n
end

local function ordenar(ops, nivelYo)
	local falta = {}
	for _, o in ipairs(ops) do falta[o] = nivelQueFalta(o, nivelYo) end
	sort(ops, function(a, b)
		if a.puede ~= b.puede then return a.puede end
		if a.faltan ~= b.faltan then return a.faltan < b.faltan end
		if falta[a] ~= falta[b] then return falta[a] < falta[b] end
		if (a.elegir and 1 or 0) ~= (b.elegir and 1 or 0) then return not a.elegir end
		return a.mision < b.mision
	end)
end

---------------------------------------------------------------------------
-- La función
---------------------------------------------------------------------------
local memo = {}      -- item -> { r, ver, aver, nivel }
local ESPERA = {}

local function versionAprendido()
	local aprendido = Ap()
	return aprendido and aprendido.recompensasVersion or 0
end

function Co.De(item)
	item = tonumber(item)
	if not item then return { item = item, estado = "sin", opciones = {} } end
	local Disp = M.Disp
	local nivelYo = miNivel()
	local m = memo[item]
	local ver, aver = Disp and Disp.version or 0, versionAprendido()
	if m and m.ver == ver and m.aver == aver and m.nivel == nivelYo then
		medida.memoria = medida.memoria + 1
		return m.r
	end
	-- Los datos: nunca en combate.
	local D = AD()
	if not (D and D.Listo and D.Listo()) then
		if enCombate() or not (Disp and Disp.Cargar and Disp.Cargar()) then
			return { item = item, estado = "espera", opciones = ESPERA }
		end
	end
	local lista, aprendido = quienesLoDan(item)
	if not lista then return { item = item, estado = "espera", opciones = ESPERA } end
	medida.calculos = medida.calculos + 1
	local r = { item = item, estado = #lista > 0 and "listo" or "sin", opciones = {}, aprendido = aprendido or nil }
	for _, x in ipairs(lista) do
		local ok, o = pcall(opcion, x, nivelYo)
		if ok and o then r.opciones[#r.opciones + 1] = o
		elseif not ok and N.Error then N.Error("rutas.cadenaObjeto", o) end
	end
	ordenar(r.opciones, nivelYo)
	r.mejor = r.opciones[1]
	-- (Disp.version puede haber subido mientras: lo que se guarda es lo de esta cuenta)
	memo[item] = { r = r, ver = Disp and Disp.version or ver, aver = aver, nivel = nivelYo }
	return r
end

function Co.Olvidar() memo = {} medida.calculos, medida.memoria = 0, 0 end

-- Lo aprendido de Forever cambia: la cuenta de ese objeto se rehace al pedirla (versionAprendido).
-- El contrato público, junto a los demás de AlfaRuta (Contrato.lua).
local R = rawget(_G, "AlfaRuta")
if type(R) == "table" then
	R.CadenaDeObjeto = Co.De
end
