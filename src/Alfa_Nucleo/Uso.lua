-- Alfa - Núcleo: qué páginas y botones de Alfa usas (1.7.0, E5; 1.7.1, U1: todas). toxic3000 / La Jauría. GPL-3.0.
--
-- Para saber qué se usa y qué sobra sin adivinar. Solo en tu PC (nada sale de ella), en
--   N.Datos("nucleo").uso = { desde = time, v = versión, entradas = n, aperturas = n,
--       p = { [página] = { n = visitas, t, desde?, b = { [clave] = { n, t } } } } }
-- y lo dicen `/alfa rendimiento` (pocas líneas: lo que más y lo que nunca) y `/alfa uso` (página por página).
--
-- 1.7.1 (U1): cada página de la ventana de Alfa cuenta sus visitas con el aviso de la ventana
-- (ALFA_PAGINA), sin importar quién la armó: antes solo las cuatro de Oficios y oro. Una visita es
-- abrir la ventana en esa página o cambiar a ella; repintar la que ya ves no cuenta otra vez.
-- `entradas` (entrar al juego, sin /reload) y `aperturas` (abrir la ventana) dicen si una página sin
-- visitas es que no la abriste o que Alfa no contó: en la 1.7.0, Oficios y oro salía vacío y no
-- había cómo saberlo (P3).
--
-- Los botones: cada botón del Kit (K.Boton, K.BotonIcono y las tarjetas K.Tarjeta que se pueden
-- clicar) dice su clic a N.Uso.Clic, que sube hasta su página; la primera vez que ves una página en
-- la sesión se anotan los suyos (con 0 si nunca se tocan). Las filas de las listas (elegir un objeto)
-- no son botones: no se cuentan. Planes (Us.EXPLICITAS) cuenta sus botones con sus propias claves
-- (Alfa_Rutas/UsoPlanes.lua): el clic del Kit ahí no suma.
--
-- La clave de un botón: b.alfaUso (o el `uso` de los datos de una tarjeta) si la tiene; si no, su
-- texto (de una tarjeta, su título; sin colores ni números: «Armar la ruta con 5» y «… con 7» son el
-- mismo botón) o su ícono. Hasta Us.TOPE claves por página y Us.TOPE_TOTAL en todas (lo demás, «otros»).
--
--   N.Uso.Clic(boton) ; N.Uso.Vigilar(vista, pagina) ; N.Uso.Datos() ;
--   N.Uso.Pagina(p) -> { n, b } ; N.Uso.Anotar(p, clave) (un botón, a mano) ; N.Uso.Sembrar(p, claves) (con 0) ;
--   N.Uso.Nombrar(p, fn) (fn(clave) -> cómo se lee) ; N.Uso.Lineas() (cortas) ; N.Uso.Detalle() ; N.Uso.Olvidar()

local N = AlfaNucleo
local type, pairs, ipairs, format, sort, concat, tostring, rawget, min = type, pairs, ipairs, string.format, table.sort, table.concat, tostring, rawget, math.min

local Us = {}
N.Uso = Us

Us.TOPE = 60
Us.TOPE_TOTAL = 800
-- 1.7.7 (mejora 16): el recuadro de tu guía no es una página, pero cuenta igual: sus controles con sus claves
-- (Alfa_Rutas/Rastreador.lua, Rs.USO_CLAVES; los botones del paso, Alfa_Comodidades/Botones.lua).
-- 1.7.7 (mejora 40): los avisos de equipo («Ponte esto»: ofrecida, puesta, «Esta no», ignorada, tirada; N.Equipo.Anotar).
Us.EXPLICITAS = { planes = true, recuadro = true, ["equipo.avisos"] = true }
local OTROS = "otros"
local nombres = {} -- [página] = fn(clave) -> texto (Us.Nombrar)

local function ahora() return time and time() or 0 end
local function version()
	local v = rawget(_G, "C_AddOns") and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("Alfa", "Version")
	return type(v) == "string" and v or nil
end

function Us.Datos()
	local d = N.Datos("nucleo")
	local u = d.uso
	if type(u) ~= "table" or type(u.p) ~= "table" then
		u = { desde = ahora(), v = version(), p = {} }
		d.uso = u
	end
	return u
end

function Us.Pagina(p)
	local u = Us.Datos()
	local x = u.p[p]
	if type(x) ~= "table" or type(x.b) ~= "table" then
		x = { n = 0, b = {} }
		u.p[p] = x
	end
	return x
end

function Us.Olvidar() N.Datos("nucleo").uso = nil end

-- La clave de un botón (nil: no se puede decir cuál es).
function Us.Clave(b)
	if type(b) ~= "table" then return nil end
	if type(b.alfaUso) == "string" and b.alfaUso ~= "" then return b.alfaUso end
	local tarjeta = rawget(b, "alfaTarjeta")
	local d = tarjeta and b.alfaDatos
	if type(d) == "table" and type(d.uso) == "string" and d.uso ~= "" then return d.uso end
	local fs = tarjeta and b.Titulo or b.Texto
	local s = fs and fs.GetText and fs:GetText()
	if type(s) == "string" and not (issecretvalue and issecretvalue(s)) and s ~= "" then
		s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
		-- Rangos a mano: «%d» y «%s» pueden tomar un byte de una letra rusa, coreana o
		-- china; y el corte, siempre antes de una letra entera (nunca a la mitad).
		s = s:gsub("[0-9][0-9%.,]*", "#"):gsub("[ \t\r\n]+", " "):gsub("^ ", ""):gsub(" $", "")
		local fin = 48
		while #s > fin and fin > 0 do
			local sig = s:byte(fin + 1)
			if sig < 128 or sig > 191 then break end
			fin = fin - 1
		end
		if s ~= "" then return s:sub(1, fin) end
	end
	if type(b.alfaIcono) == "string" then return "[" .. b.alfaIcono .. "]" end
	return nil
end

-- ¿Lo cuenta N.Uso? Los botones del Kit y las tarjetas que hacen algo al clic.
function Us.EsBoton(f)
	if type(f) ~= "table" then return false end
	if rawget(f, "alfaBoton") then return true end
	if rawget(f, "alfaTarjeta") then
		local d = f.alfaDatos
		return type(d) == "table" and d.alClic ~= nil
	end
	return false
end

-- La página en la que está un marco (sube por sus padres). -> clave | nil
local function paginaDe(f)
	for _ = 1, 40 do
		if type(f) ~= "table" then return nil end
		local p = rawget(f, "alfaPagina")
		if type(p) == "string" then return p end
		f = f.GetParent and f:GetParent() or nil
	end
	return nil
end

-- Cuántas claves hay guardadas entre todas (se cuentan una vez y luego se suma: no en cada botón nuevo).
local contadas, deQuien = 0, nil
local function total(u)
	if deQuien ~= u then
		deQuien, contadas = u, 0
		for _, x in pairs(u.p) do
			if type(x) == "table" and type(x.b) == "table" then for _ in pairs(x.b) do contadas = contadas + 1 end end
		end
	end
	return contadas
end

-- Lo guardado de un botón (nuevo: con 0; pasado el tope, el de «otros»).
local function entrada(p, clave)
	local x = Us.Pagina(p)
	if type(x.b[clave]) == "table" then return x.b[clave] end
	local enLaPagina, entreTodas = 0, total(Us.Datos())
	for _ in pairs(x.b) do enLaPagina = enLaPagina + 1 end
	if enLaPagina >= Us.TOPE or entreTodas >= Us.TOPE_TOTAL then
		clave = OTROS
		if type(x.b[clave]) == "table" then return x.b[clave] end
	end
	x.b[clave] = { n = 0 }
	contadas = contadas + 1
	return x.b[clave]
end

-- Un botón contado a mano (Planes: su clave propia).
function Us.Anotar(p, clave)
	if type(p) ~= "string" or type(clave) ~= "string" or clave == "" then return end
	local e = entrada(p, clave)
	e.n, e.t = (e.n or 0) + 1, ahora()
end

-- Los botones de una página que aún no se tocan (con 0), para saber cuáles sobran.
function Us.Sembrar(p, claves)
	for _, clave in ipairs(type(claves) == "table" and claves or {}) do entrada(p, clave) end
end

function Us.Nombrar(p, fn) nombres[p] = type(fn) == "function" and fn or nil end

-- Un clic en un botón del Kit.
function Us.Clic(b)
	local p = paginaDe(b)
	if not p or Us.EXPLICITAS[p] then return end
	local clave = Us.Clave(b)
	if not clave then return end
	Us.Anotar(p, clave)
end

-- Anota los botones que se ven en la página (con 0 si son nuevos).
local function anotarVistos(vista, p)
	local function recorrer(f, nivel)
		if nivel > 12 then return end
		local hijos = { f:GetChildren() }
		for _, h in ipairs(hijos) do
			if type(h) == "table" and h.IsShown and h:IsShown() then
				if Us.EsBoton(h) then
					local clave = Us.Clave(h)
					if clave then entrada(p, clave) end
				end
				recorrer(h, nivel + 1)
			end
		end
	end
	recorrer(vista, 1)
end

-- La vista sabe de qué página es (N.Modulo lo hace con cada página propia): así un clic sube hasta ella.
function Us.Vigilar(vista, p)
	if type(vista) ~= "table" or type(p) ~= "string" then return end
	vista.alfaPagina = p
end

---------------------------------------------------------------------------
-- Las visitas (ALFA_PAGINA: la ventana de Alfa ya enseña esa página)
---------------------------------------------------------------------------
local aLaVista -- la página que ves ahora (nil: la ventana está cerrada)
local enganchada = false
local sembradas = {} -- páginas con sus botones anotados en esta sesión

local function alVerPagina(clave)
	if type(clave) ~= "string" then return end
	local V = N.Ventana
	local marco = type(V) == "table" and V.Marco and V.Marco() or nil
	if type(marco) == "table" then
		if not enganchada then
			enganchada = true
			marco:HookScript("OnHide", function() aLaVista = nil end)
		end
		if not marco:IsShown() then return end
	end
	local vista = type(V) == "table" and V.Vista and V.Vista() or nil
	if type(vista) == "table" and rawget(vista, "alfaPagina") == nil then vista.alfaPagina = clave end
	if aLaVista == clave then return end -- (repintar la que ya ves no es otra visita)
	local u = Us.Datos()
	if aLaVista == nil then u.aperturas = (u.aperturas or 0) + 1 end
	aLaVista = clave
	local x = Us.Pagina(clave)
	x.n, x.t = (x.n or 0) + 1, ahora()
	if type(vista) ~= "table" or sembradas[clave] or Us.EXPLICITAS[clave] then return end
	-- Sus botones, una vez por sesión y fuera de pelea (las filas se llenan al refrescar: un momento después).
	sembradas[clave] = true
	local function ver()
		if type(vista) == "table" and vista:IsVisible() then anotarVistos(vista, clave) else sembradas[clave] = nil end
	end
	if N.Una then N.Una("uso.vistos." .. clave, 0.5, ver, { fueraDeCombate = true }) else ver() end
end
Us.AlVerPagina = alVerPagina -- (para el banco)
if N.Escuchar then N.Escuchar("ALFA_PAGINA", alVerPagina) end

-- Cuántas veces entraste al juego con la cuenta viva (un /reload no suma).
if N.Evento then
	N.Evento("PLAYER_ENTERING_WORLD", function(_, inicial, recarga)
		if inicial == true and recarga ~= true then
			local u = Us.Datos()
			u.entradas = (u.entradas or 0) + 1
		end
	end)
end

---------------------------------------------------------------------------
-- Lo que dice
---------------------------------------------------------------------------
-- Los nombres de las páginas como los ves en la ventana. -> { [clave] = nombre }, { clave, ... } (las que se ven)
local function paginas()
	local de, lista = {}, {}
	local V = N.Ventana
	local ok, l = N.Intentar("uso.paginas", type(V) == "table" and V.Paginas or nil)
	for _, p in ipairs(ok and type(l) == "table" and l or {}) do
		if type(p) == "table" and type(p.key) == "string" then
			de[p.key] = type(p.name) == "string" and p.name ~= "" and p.name or p.key
			if not (N.PaginaVisible and not N.PaginaVisible(p.key)) then lista[#lista + 1] = p.key end
		end
	end
	return de, lista
end
local function nombreDe(de, p) return de[p] or p end
local function claveDe(p, clave)
	local f = nombres[p]
	if not f then return clave end
	local ok, s = N.Intentar("uso.nombre", f, clave)
	return ok and type(s) == "string" and s ~= "" and s or clave
end
local function fechaDe(t) return (date and type(t) == "number" and t > 0) and date("%d/%m", t) or "?" end
local function lista(t, tope)
	local out = {}
	for i = 1, min(tope, #t) do out[i] = t[i] end
	local s = concat(out, " · ")
	return #t > tope and format(N.Kit.L["%s y %d más"], s, #t - tope) or s
end

-- Pocas líneas para `/alfa rendimiento`: lo que más abres, lo que nunca, tus botones y los que sobran.
function Us.Lineas()
	local L = N.Kit.L
	local u = Us.Datos()
	local de, todas = paginas()
	local abiertas, botones, sin = {}, {}, {}
	for p, x in pairs(u.p) do
		if type(x) == "table" and type(x.b) == "table" then
			local n = tonumber(x.n) or 0
			if n > 0 then abiertas[#abiertas + 1] = { p, n } end
			local usados, hay = 0, 0
			for clave, e in pairs(x.b) do
				if clave ~= OTROS and type(e) == "table" then
					hay = hay + 1
					if (e.n or 0) > 0 then
						usados = usados + 1
						botones[#botones + 1] = { p, clave, e.n }
					end
				end
			end
			if n > 0 and hay > usados then sin[#sin + 1] = { p, hay - usados, hay } end
		end
	end
	sort(abiertas, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
	sort(botones, function(a, b) if a[3] ~= b[3] then return a[3] > b[3] end if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
	sort(sin, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
	local out, partes = {}, {}
	for i, a in ipairs(abiertas) do partes[i] = format("%s %d", nombreDe(de, a[1]), a[2]) end
	out[1] = format(L["Desde el %s: entradas al juego, %d; Alfa abierta, %d. Lo que más ves: %s"], fechaDe(u.desde), u.entradas or 0,
		u.aperturas or 0, #partes > 0 and lista(partes, 6) or L["nada aún"])
	local nunca = {}
	for _, p in ipairs(todas) do
		local x = u.p[p]
		if not (type(x) == "table" and (tonumber(x.n) or 0) > 0) then nunca[#nunca + 1] = nombreDe(de, p) end
	end
	if #nunca > 0 then out[#out + 1] = format(L["Lo que nunca abriste: %s"], lista(nunca, 8)) end
	if #botones > 0 then
		partes = {}
		for i, b in ipairs(botones) do partes[i] = format("%s: %s %d", nombreDe(de, b[1]), claveDe(b[1], b[2]), b[3]) end
		out[#out + 1] = format(L["Los botones que más usas: %s"], lista(partes, 5))
	end
	if #sin > 0 then
		partes = {}
		for i, s in ipairs(sin) do partes[i] = format(L["%s %d de %d"], nombreDe(de, s[1]), s[2], s[3]) end
		out[#out + 1] = format(L["Botones sin tocar en lo que abres: %s"], lista(partes, 5))
	end
	return out
end

-- Página por página (`/alfa uso`): «Juntar, desde el 10/12: 12 visitas; 4 de 9 botones usados (Llévame 6 · …); sin usar: …»
function Us.Detalle()
	local L = N.Kit.L
	local u = Us.Datos()
	local de = paginas()
	local orden = {}
	for p, x in pairs(u.p) do if type(x) == "table" and type(x.b) == "table" then orden[#orden + 1] = p end end
	sort(orden, function(a, b)
		local na, nb = tonumber(u.p[a].n) or 0, tonumber(u.p[b].n) or 0
		if na ~= nb then return na > nb end
		return a < b
	end)
	local out = {}
	for _, p in ipairs(orden) do
		local x = u.p[p]
		local usados, sin = {}, {}
		for k, e in pairs(x.b) do
			if type(e) == "table" and (e.n or 0) > 0 then usados[#usados + 1] = { k, e.n } else sin[#sin + 1] = claveDe(p, k) end
		end
		sort(usados, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return tostring(a[1]) < tostring(b[1]) end)
		sort(sin, function(a, b) return tostring(a) < tostring(b) end)
		local partes = {}
		for i, e in ipairs(usados) do partes[i] = format("%s %d", claveDe(p, e[1]), e[2]) end
		local s = format(L["%s, desde el %s: %d visitas; %d de %d botones usados"], nombreDe(de, p), fechaDe(tonumber(x.desde) or u.desde),
			tonumber(x.n) or 0, #usados, #usados + #sin)
		if #partes > 0 then s = s .. " (" .. concat(partes, " · ") .. ")" end
		if #sin > 0 then s = s .. "; " .. format(L["sin usar: %s"], concat(sin, ", ")) end
		out[#out + 1] = s
	end
	return out
end

if N.Medidas and N.Medidas.AgregarLineas then
	N.Medidas.AgregarLineas(function() return Us.Lineas() end)
end

N.Comando("uso", function()
	local l = Us.Detalle()
	if #l == 0 then N.Imprimir(N.Kit.L["Aún no hay nada contado: abre Alfa y úsala un rato."]) return end
	for _, s in ipairs(l) do N.Imprimir(s) end
end, N.Kit and N.Kit.L["qué páginas y botones de Alfa usas más y cuáles nunca (solo en tu PC)"] or nil)
