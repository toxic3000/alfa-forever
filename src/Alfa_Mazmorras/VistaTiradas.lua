-- Alfa - Mazmorras: «Tiradas», la lista de lo que se tiró en tu grupo y su detalle (1.8.0).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Antes «Botín de tu grupo» (Tu progreso) decía solo quién se llevó cada cosa. Ahora:
--   * Tu progreso > Tiradas: las más nuevas, con quién ganó y con qué; «Ver todas».
--   * La vista «tiradas»: todas, lo más nuevo primero (de 20 en 20), y «Borrar».
--   * La vista «tirada»: un objeto con cada jugador, lo que eligió y su número.
--   * /alfa tiradas abre la lista (un paso desde fuera de Alfa; antes eran tres).
-- Los nombres de los demás solo están en lo guardado de este personaje; aquí solo se enseñan.
--   VT.Construir(padre) / VT.Llenar(g)              la lista
--   VT.ConstruirDetalle(padre) / VT.LlenarDetalle(g) el detalle (estado.tirada = Ti.Clave(e))
--   VT.Datos(n) -> datos de K.Tarjeta compacta      (Tu progreso los usa)
--   VT.Resumen(e) -> «Ganó Ana con Necesidad 87»    VT.Abrir(e)

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
local D = M.D
local K = N.Kit
local Pz = M.Pz
local Ti = M.Tiradas

local type, ipairs, tostring, format = type, ipairs, tostring, string.format
local concat = table.concat

local VT = {}
M.VT = VT

local ESP = K.ESP
local DOT = " \194\183 "
local PAGINA = 20

local ICONO_DE = {
	n = "Interface\\Buttons\\UI-GroupLoot-Dice-Up", s = "Interface\\Buttons\\UI-GroupLoot-Dice-Up",
	t = "Interface\\Buttons\\UI-GroupLoot-Coin-Up", c = "Interface\\Buttons\\UI-GroupLoot-Coin-Up",
	d = "Interface\\Buttons\\UI-GroupLoot-DE-Up", p = "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
}

local function V() return M.V end

local function unir(lista)
	local t = {}
	for _, s in ipairs(lista) do if type(s) == "string" and s ~= "" then t[#t + 1] = s end end
	return concat(t, DOT)
end

local function fecha(t)
	if type(t) ~= "number" or t <= 0 or not date then return nil end
	return date("%d/%m/%Y %H:%M", t)
end

local function nombreObjeto(e)
	local o = e.id and D.Objeto({ id = e.id }) or {}
	local nombre = e.link and e.link:match("|h%[(.-)%]|h") or o.nombre or L["Objeto"]
	return nombre, o.icono
end

-- «Ganó Ana con Necesidad 87» / «Todos pasaron» / «Se está tirando»
function VT.Resumen(e)
	if e.sr then return format(L["%s se lo llevó, sin tirada"], e.g or "?") end
	if e.tp then return L["Todos pasaron"] end
	if e.g then
		if e.ge and e.gx then return format(L["Ganó %s con %s %d"], e.g, Ti.TextoEleccion(e.ge), e.gx) end
		if e.ge then return format(L["Ganó %s con %s"], e.g, Ti.TextoEleccion(e.ge)) end
		return format(L["Ganó %s"], e.g)
	end
	if not e.fin then return L["Se está tirando"] end
	return L["Sin ganador a la vista"]
end

-- «3 tiraron · 2 pasaron»
local function cuentas(e)
	local tiran, pasan = 0, 0
	for _, p in ipairs(Ti.Jugadores(e)) do
		if p.el == "p" then pasan = pasan + 1 elseif p.el then tiran = tiran + 1 end
	end
	local t = {}
	if tiran > 0 then t[#t + 1] = tiran == 1 and L["1 tiró"] or format(L["%d tiraron"], tiran) end
	if pasan > 0 then t[#t + 1] = pasan == 1 and L["1 pasó"] or format(L["%d pasaron"], pasan) end
	return unir(t)
end

function VT.Abrir(e)
	local Vi = V()
	if not Vi then return end
	Vi.estado.tirada = e and Ti.Clave(e) or nil
	Vi.Ir(e and "tirada" or "tiradas")
end

function VT.Dato(e)
	local nombre, icono = nombreObjeto(e)
	return {
		variante = "compacta", icono = icono or "ic-bolsas", tenir = icono == nil and nil or false,
		titulo = nombre,
		texto = unir({ VT.Resumen(e), cuentas(e), e.k and D.Nombre(e.k) or nil, fecha(e.t) }),
		alClic = function() VT.Abrir(e) end,
	}
end

function VT.Datos(n)
	local out = {}
	for _, e in ipairs(Ti.Lista(n)) do out[#out + 1] = VT.Dato(e) end
	return out
end

---------------------------------------------------------------------------
-- La lista
---------------------------------------------------------------------------
function VT.Construir(padre)
	local g = K.Pila(padre, { espacio = ESP.l })
	g.Volver = g:Agregar(Pz.Botones(g))
	g.Volver:Set({ Pz.Volver(g.Volver, L["Tu progreso"], function() V().Ir("progreso") end) })
	g.Enc = g:Agregar(K.Encabezado(g, { icono = "ic-lista", titulo = L["Tiradas"],
		subtitulo = L["Quién eligió dado, moneda o pasó en cada objeto de tu grupo, con su número. Solo lo ves tú: Alfa no anuncia nada."] }), { espacio = ESP.base })
	g.Sec = g:Agregar(K.Seccion(g, L["Las más nuevas"]))
	g.Lista = g:Agregar(K.Rejilla(g, { min = 300, gap = ESP.s, variante = "compacta" }), { espacio = ESP.m })
	g.Mas = g:Agregar(Pz.Botones(g))
	g.Mas:Set({ K.Boton(g.Mas, L["Ver más"], function()
		local Vi = V()
		Vi.estado.tiradasVer = (Vi.estado.tiradasVer or PAGINA) + PAGINA
		Vi.Refrescar()
	end, { tipo = "secundario", tam = "chico" }) })
	g.Vacio = g:Agregar(K.Vacio(g, { lobo = "dormido", titulo = L["Todavía no hay tiradas"],
		texto = L["Cuando tu grupo tire por un objeto, aquí verás quién eligió necesidad, codicia o pasó, y con qué número."],
		accion = { texto = L["Tu progreso"], alClic = function() V().Ir("progreso") end } }))
	return g
end

function VT.Llenar(g)
	local Vi = V()
	local ver = (Vi and Vi.estado.tiradasVer) or PAGINA
	local total = Ti.Cuantas()
	local datos = VT.Datos(ver)
	g.Sec:Set(L["Las más nuevas"], { cuenta = total, enlace = total > 0 and { texto = L["Borrar"], alClic = function()
		K.Dialogo({ titulo = L["¿Borrar las tiradas?"], peligro = true,
			texto = L["Se borra la lista de quién tiró qué. Tu propio botín se queda."],
			aceptar = L["Borrar"], alAceptar = function() Ti.Borrar() end })
	end } or nil })
	g.Lista:Llenar(datos)
	K.Mostrar(g.Sec, #datos > 0)
	K.Mostrar(g.Lista, #datos > 0)
	K.Mostrar(g.Mas, total > #datos)
	K.Mostrar(g.Vacio, #datos == 0)
end

---------------------------------------------------------------------------
-- El detalle de una tirada
---------------------------------------------------------------------------
function VT.ConstruirDetalle(padre)
	local g = K.Pila(padre, { espacio = ESP.l })
	g.Volver = g:Agregar(Pz.Botones(g))
	g.Volver:Set({ Pz.Volver(g.Volver, L["Todas las tiradas"], function() VT.Abrir(nil) end) })
	g.Cab = g:Agregar(K.Tarjeta(g, { variante = "normal" }), { espacio = ESP.base })
	g.Sec = g:Agregar(K.Seccion(g, L["Quién tiró"]))
	g.Lista = g:Agregar(K.Rejilla(g, { min = 240, gap = ESP.s, variante = "compacta" }), { espacio = ESP.m })
	g.Nota = g:Agregar(Pz.Nota(g, "pequeno", "textoTenue"))
	g.Vacio = g:Agregar(K.Vacio(g, { lobo = "vacio", titulo = L["Esa tirada ya no está"],
		texto = L["Se borró o ya es de las más viejas (Alfa guarda las 100 más nuevas)."],
		accion = { texto = L["Todas las tiradas"], alClic = function() VT.Abrir(nil) end } }))
	return g
end

local function nombreEnColor(p)
	if type(p.c) ~= "string" or p.c == "" then return p.n end -- (K.ColorClase(nil) daría tu clase)
	local r, gg, b = K.ColorClase(p.c)
	if not r then return p.n end
	r, gg, b = K.Legible(r, gg, b)
	return format("|cff%02x%02x%02x%s|r", r * 255, gg * 255, b * 255, p.n)
end

function VT.LlenarDetalle(g)
	local Vi = V()
	local e = Vi and Vi.estado.tirada and Ti.Buscar(Vi.estado.tirada)
	K.Mostrar(g.Vacio, e == nil)
	K.Mostrar(g.Cab, e ~= nil)
	K.Mostrar(g.Sec, e ~= nil)
	K.Mostrar(g.Lista, e ~= nil)
	K.Mostrar(g.Nota, e ~= nil)
	if not e then return end
	local nombre, icono = nombreObjeto(e)
	g.Cab:Set({ icono = icono or "ic-bolsas", tenir = icono == nil and nil or false, titulo = nombre,
		texto = unir({ VT.Resumen(e), cuentas(e) }) .. "\n" .. unir({ e.k and D.Nombre(e.k) or nil, fecha(e.t) }),
		insignias = e.emp and { { L["Empate"], "aviso" } } or nil })
	local datos = {}
	for _, p in ipairs(Ti.Jugadores(e)) do
		local texto = Ti.TextoEleccion(p.el)
		if p.g then texto = texto .. DOT .. L["ganó"] end
		datos[#datos + 1] = { variante = "compacta", icono = ICONO_DE[p.el] or "ic-reloj", tenir = ICONO_DE[p.el] and false or nil,
			titulo = nombreEnColor(p), texto = texto, valor = p.x and tostring(p.x) or nil }
	end
	g.Sec:Set(L["Quién tiró"], { cuenta = #datos })
	g.Lista:Llenar(datos)
	K.Mostrar(g.Lista, #datos > 0)
	local f = Ti.Fuentes(e)
	g.Nota:Set(f ~= "" and format(L["Lo supe por: %s."], f) or "")
	K.Mostrar(g.Nota, f ~= "")
end

---------------------------------------------------------------------------
-- /alfa tiradas
---------------------------------------------------------------------------
N.Comando("tiradas", function()
	local Vi = V()
	if Vi then Vi.estado.tiradasVer = nil VT.Abrir(nil) end
end, L["quién tiró qué en el botín de tu grupo, con su número"])
