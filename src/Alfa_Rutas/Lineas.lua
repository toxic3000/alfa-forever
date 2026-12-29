-- Alfa - Rutas: avisos que ahora son UNA línea del recuadro (1.8.5, frente «recuadro»). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, 12 al 19/12: de los avisos de misiones, «¡Lista para entregar!» solo se tocó 1 de 4 veces; los demás se
-- fueron solos (lo mismo «Tu registro va lleno» y «Nivel 12: misiones nuevas»). Si el recuadro está a la vista, ya
-- es el lugar donde miras: el aviso que iba a la campanita pasa a ser su línea de sugerencia (una sola, con su X),
-- que se queda hasta que deja de valer (entregaste la misión, soltaste una del registro) y nunca tapa lo de ahora.
-- Con el recuadro escondido, plegado, en «Tu ruta» o apagado, el aviso sale como siempre: nadie se queda sin saberlo.
--
-- 1.9.5 (9): UNA sola regla para esa línea. Antes el orden estaba repartido en el código del recuadro, y cada cosa nueva
-- que quería decir algo peleaba por el mismo lugar. Ahora todo lo que la pide es de una clase de Ln.REGLA, y ahí se lee:
--   * quién gana: la lista va de lo que más importa a lo que menos; solo sale una;
--   * dónde sale: en tu guía (g), con una misión elegida (m) o en «Tu ruta» y la tanda (r);
--   * cuántas veces: lo que a Alfa se le ocurre ofrecer tiene su tope por sesión y uno entre todos (Ln.TOPE). Lo que ya
--     salió y sigue valiendo no se cuenta otra vez; lo tuyo (una misión lista, una caída) no tiene tope;
--   * en la pelea no sale nada (salvo lo que habla de donde estás: «siempre»); al terminar, vuelve si aún vale;
--   * lo que cierras con la X no vuelve en Ln.CALLA segundos, aunque recargues; y lo nuevo de su clase espera un rato (calla).
-- Para decir algo nuevo: su clase en Ln.REGLA y una de estas dos:
--   Ln.Poner("clase", d, vale, segundos)   cuando algo pasó. d.clave = de qué se trata («vender:1453»): la X calla esa.
--   Ln.Fuente("clase", fn)                 si se sabe al mirar: fn({ v, live }) -> d | nil, barato (corre en cada pintada).
--   Ln.Puede("clase", clave) -> bool       ¿saldría? (para no pensar de más: false cerrada, con el tope o sin lugar)
--   Ln.Elegir(cx) -> d | nil               la que sale. cx = { v, live, ruta, mision, pelea } (la pide el recuadro)
--       d.alVerse() (opcional): se llama solo si esa línea ganó, no al armarla: la fuente no sabe si va a salir
--   Ln.Ahora() -> clase, clave             la que se ve ahora
--   Ln.Callar(clase, clave)                lo mismo que la X
--
--   Ln.ALaVista(clase) -> true si el recuadro enseña sus líneas ahora (a la vista, no plegado, y fuera de «Tu ruta» o de una
--       clase que sí sale ahí)
--   Ln.Poner(clave, d, vale)   d = la sugerencia { tono, icono, titulo, uno, dos } (como Rs.Sugerencia); vale() -> bool
--       mientras siga sirviendo (sin vale, hasta Ln.Quitar o d.hasta segundos)
--   Ln.Quitar(clave)           Ln.Hay(clave) -> bool
--   Ln.Siguiente() -> d | nil  de las que se pusieron, la primera que sirve, por el orden de la regla
--   Ln.Olvidar()               (el banco)   Ln.OlvidarCerradas()   (solo la X y los topes)

local ADDON, M = ...
local N = M.N

local Ln = {}
M.Lineas = Ln

local type, ipairs, pairs, pcall, tostring, tonumber = type, ipairs, pairs, pcall, tostring, tonumber

-- { clase, dónde sale, tope por sesión | nil, calla = segundos que espera su clase tras la X, siempre = también en la pelea }
Ln.REGLA = {
	{ "historia", "gmr" },                 -- la que entregaste abre otra (Seguida.lua)
	{ "cercana", "gmr" },
	{ "grupo", "gm" },                     -- una de élite, compartir, la ruta de tu grupo
	{ "muertes", "gm" },                   -- caíste seguido aquí
	{ "alarga", "gmr", 4, calla = 1800 },  -- este paso se alarga (Alarga.lua)
	{ "vender", "gmr", 4, calla = 1800 },  -- vender, reparar o entrenar, cuando hace falta
	{ "dia40banco", "gm" },                -- con el banco abierto: sacar lo que vale (1.9.8: antes que la de la ciudad, que sigue ahí)
	{ "ciudad", "gm", 6 },                 -- 1.9.8: al entrar a una ciudad, lo que tienes pendiente ahí (Ciudad.lua)
	{ "piedra", "g", 3 },                -- 1.9.9: en un pueblo, si dejar aquí la piedra ahorra 5 minutos o más (Posada.lua)
	{ "oferta", "r" },                     -- lo que tomaste y cabe en tu ruta (Ajustar.lua)
	{ "camino", "gmr", 6, calla = 1200 },  -- algo de camino, en un viaje largo
	{ "caidas", "gm" },                    -- tu camino pasa por donde caes
	{ "alLado", "m", 10, calla = 900 },    -- lo que otras misiones piden aquí mismo (AlLado.lua)
	{ "tecla", "gm" },
	{ "juntar", "gmr", 8 },
	{ "minivel", "g" },
	{ "comprar", "g" },
	{ "vuelta", "g" },
	{ "oficios", "g" },
	{ "peligro", "g", siempre = true },    -- (estas tres hablan de lo de ahora: van arriba, no son la línea de abajo)
	{ "grifo", "g", 6 },
	{ "nivel", "g", siempre = true },
	{ "mazmorra", "g", siempre = true },
	{ "calma", "g", 6, calla = 3600 },    -- 1.9.9: tu guía deja lo peligroso para el final, o ya solo queda eso (AlDia.lua)
	{ "lista", "gm" },
	{ "registro", "gm" },
	{ "alSubir", "gm" },
	{ "cadena", "gm" },
	{ "dia40", "gm" },
	{ "otra", "gm", 6 },                   -- (una clase que no está aquí)
	{ "oro", "gm", 3 },
	{ "ritmo", "gmr", 3, calla = 3600 },   -- vas lento: algo que rinde más (en la tanda, si va a menos de la mitad)
	{ "parati", "g", 10 },
}
Ln.TOPE = 20          -- de las que tienen tope, distintas por sesión entre todas
Ln.CALLA = 3 * 3600   -- segundos que se calla lo que cierras
Ln.CERRADAS = 40      -- las que se recuerdan, como mucho

local deClase, fuentes = {}, {}
for i, r in ipairs(Ln.REGLA) do deClase[r[1]] = r r.i = i end
-- «vender:1453» es de la clase «vender»
local function reglaDe(clave)
	local c = tostring(clave)
	return deClase[c] or deClase[c:match("^[^:]+") or ""] or deClase.otra
end

local lista = {} -- { { clave, d, vale, hasta } } en el orden en que llegaron

local function reloj() return GetTime and GetTime() or 0 end
local function hora() return time and time() or 0 end

local vistas, cuantas, total = {}, {}, 0 -- lo que ya salió en la sesión: { [clave] = true }, por clase y entre todas
local espera = {} -- clase -> hasta cuándo no trae nada nuevo (cerraste una)
local ahora -- { clase, clave }

local function cerradas()
	local p = M.Personaje()
	if type(p.lineasCerradas) ~= "table" then p.lineasCerradas = {} end
	return p.lineasCerradas
end
function Ln.Cerrada(clave)
	local t = clave and tonumber(cerradas()[tostring(clave)])
	return t ~= nil and hora() - t < Ln.CALLA and hora() >= t
end
function Ln.Callar(clase, clave)
	local r = clase and deClase[clase]
	if r and r.calla then espera[clase] = reloj() + r.calla end
	if not clave then return end
	local c, n, vieja = cerradas(), 0, nil
	c[tostring(clave)] = hora()
	for k, t in pairs(c) do
		if hora() - (tonumber(t) or 0) >= Ln.CALLA then c[k] = nil
		else
			n = n + 1
			if not vieja or t < c[vieja] then vieja = k end
		end
	end
	if n > Ln.CERRADAS then c[vieja] = nil end
end
function Ln.OlvidarCerradas()
	vistas, cuantas, total, espera, ahora = {}, {}, 0, {}, nil
	M.Personaje().lineasCerradas = nil
end

-- ¿Le queda lugar? La que ya salió, sí; una nueva, mientras no se junten demasiadas.
local function cabe(r, clave)
	if Ln.Cerrada(clave) or reloj() < (espera[r[1]] or 0) then return false end
	if not r[3] or (clave and vistas[clave]) then return true end
	return (cuantas[r[1]] or 0) < r[3] and total < Ln.TOPE
end
function Ln.Puede(clase, clave) return Ln.ALaVista(clase) and cabe(reglaDe(clase), clave) end
function Ln.Ahora() if ahora then return ahora[1], ahora[2] end end

-- Lo que sigues ahora: "r" tu ruta o tanda, "m" una misión elegida, "g" tu guía.
local function donde()
	local Rs = M.Rastreador
	return Rs.EnRuta and Rs.EnRuta() and "r" or Rs.EsMision(M.Guia.Actual()) and "m" or "g"
end

function Ln.ALaVista(clase)
	local Rs = M.Rastreador
	if not (Rs and Rs.Visible and Rs.Visible()) then return false end
	if N.Oculto and N.Oculto() then return false end
	if Rs.Plegada and Rs.Plegada() then return false end
	if clase then
		if not reglaDe(clase)[2]:find(donde(), 1, true) then return false end
	elseif Rs.EnRuta and Rs.EnRuta() then return false end
	if AlfaRuta and AlfaRuta.RecuadroVisible and not AlfaRuta.RecuadroVisible() then return false end
	return true
end

local function repintar()
	local Rs = M.Rastreador
	if Rs and Rs.Luego then Rs.Luego() end
end

function Ln.Quitar(clave)
	for i, x in ipairs(lista) do
		if x.clave == clave then table.remove(lista, i) repintar() return true end
	end
	return false
end

local function sirve(x)
	if x.hasta and reloj() > x.hasta then return false end
	if type(x.vale) ~= "function" then return true end
	local ok, si = pcall(x.vale)
	return ok and si and true or false
end

function Ln.Hay(clave)
	for _, x in ipairs(lista) do if x.clave == clave then return sirve(x) end end
	return false
end

function Ln.Poner(clave, d, vale, segundos)
	if type(d) ~= "table" or not clave then return false end
	d.clave = d.clave or clave
	-- la X la quita (si llega otra cosa nueva con la misma clave, vuelve a salir); lo que cierra por su cuenta, se respeta
	if d.cerrar == nil then d.cerrar = function() Ln.Quitar(clave) end end
	local hasta = segundos and (reloj() + segundos) or nil
	for _, x in ipairs(lista) do
		if x.clave == clave then x.d, x.vale, x.hasta = d, vale, hasta repintar() return true end
	end
	lista[#lista + 1] = { clave = clave, d = d, vale = vale, hasta = hasta }
	repintar()
	return true
end

-- La primera de esa clase que sirve, de las que se pusieron (las que ya no, fuera).
local function puesta(r)
	local i = 1
	while i <= #lista do
		local x = lista[i]
		if reglaDe(x.clave) ~= r then i = i + 1
		elseif sirve(x) then return x.d
		else table.remove(lista, i) end
	end
	return nil
end

function Ln.Siguiente()
	for _, r in ipairs(Ln.REGLA) do
		local d = puesta(r)
		if d then return d end
	end
	return nil
end

function Ln.Fuente(clase, fn)
	if deClase[clase] then fuentes[clase] = fn end
end

local function suNo(d) return type(d.dos) == "table" and d.dos[1] == M.L["Ahora no"] and d.dos[2] or nil end

-- La X (o su «Ahora no») calla lo que cierra, y además hace lo suyo.
local function conSuX(r, clave, d)
	if d.alfaRegla or d.cerrar == false then return d end
	d.alfaRegla = true
	local suya, propia = d.cerrar, d.clave ~= nil or d.cerrar == nil
	local function callar() Ln.Callar(r[1], propia and clave or nil) end
	d.cerrar = function() callar() if type(suya) == "function" then suya() end end
	local no = suNo(d)
	if no then d.dos = { d.dos[1], function() callar() no() end, d.dos[3] } end
	return d
end

function Ln.Elegir(cx)
	cx = cx or {}
	local pelea = cx.pelea or (InCombatLockdown and InCombatLockdown()) or false
	local donde = cx.ruta and "r" or cx.mision and "m" or "g"
	ahora = nil
	for _, r in ipairs(Ln.REGLA) do
		if r[2]:find(donde, 1, true) and (r.siempre or not pelea) and reloj() >= (espera[r[1]] or 0) then
			local d = puesta(r)
			if not d and fuentes[r[1]] then d = fuentes[r[1]](cx) end
			if type(d) == "table" then
				-- (con su propio «Ahora no» y sin clave, de qué se trata es lo que dice: 3 misiones listas no son 4)
				local clave = d.clave or (not suNo(d) and type(d.uno) == "table" and d.uno[1]) or d.titulo
				if cabe(r, clave) then
					if r[3] and clave and not vistas[clave] then
						vistas[clave], cuantas[r[1]], total = true, (cuantas[r[1]] or 0) + 1, total + 1
					end
					ahora = { r[1], clave }
					if d.alVerse then d.alVerse() end
					return conSuX(r, clave, d)
				end
			end
		end
	end
	return nil
end

function Ln.Olvidar()
	lista = {}
	Ln.OlvidarCerradas()
end

Ln.Fuente("calma", M.AlDia.LineaCalma)
