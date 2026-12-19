-- Alfa - Rutas: avisos que ahora son UNA línea del recuadro (1.8.5, frente «recuadro»). toxic3000 / La Jauría. GPL-3.0.
--
-- Toxic, 12 al 19/12: de los avisos de misiones, «¡Lista para entregar!» solo se tocó 1 de 4 veces; los demás se
-- fueron solos (lo mismo «Tu registro va lleno» y «Nivel 12: misiones nuevas»). Si el recuadro está a la vista, ya
-- es el lugar donde miras: el aviso que iba a la campanita pasa a ser su línea de sugerencia (una sola, con su X),
-- que se queda hasta que deja de valer (entregaste la misión, soltaste una del registro) y nunca tapa lo de ahora.
-- Con el recuadro escondido, plegado, en «Tu ruta» o apagado, el aviso sale como siempre: nadie se queda sin saberlo.
--
--   Ln.ALaVista() -> true si el recuadro enseña sus líneas ahora (a la vista, no plegado, fuera de «Tu ruta»)
--   Ln.Poner(clave, d, vale)   d = la sugerencia { tono, icono, titulo, uno, dos } (como Rs.Sugerencia); vale() -> bool
--       mientras siga sirviendo (sin vale, hasta Ln.Quitar o d.hasta segundos)
--   Ln.Quitar(clave)           Ln.Hay(clave) -> bool
--   Ln.Siguiente(soloAltas) -> d | nil   la primera que sirve (la pide el recuadro, Rastreador.lua). Las de d.alta
--       (lo urgente: dos caídas en el mismo paso) pasan antes que las sugerencias de tu guía; las demás, después
--       de ellas y antes de «Para ti».
--   Ln.Olvidar()               (el banco)

local ADDON, M = ...
local N = M.N

local Ln = {}
M.Lineas = Ln

local type, ipairs, pcall = type, ipairs, pcall

local lista = {} -- { { clave, d, vale, hasta } } en el orden en que llegaron

local function reloj() return GetTime and GetTime() or 0 end

function Ln.ALaVista()
	local Rs = M.Rastreador
	if not (Rs and Rs.Visible and Rs.Visible()) then return false end
	if N.Oculto and N.Oculto() then return false end
	if Rs.Plegada and Rs.Plegada() then return false end
	if Rs.EnRuta and Rs.EnRuta() then return false end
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

function Ln.Hay(clave)
	for _, x in ipairs(lista) do if x.clave == clave then return true end end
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

local function sirve(x)
	if x.hasta and reloj() > x.hasta then return false end
	if type(x.vale) ~= "function" then return true end
	local ok, si = pcall(x.vale)
	return ok and si and true or false
end

function Ln.Siguiente(soloAltas)
	local i = 1
	while i <= #lista do
		local x = lista[i]
		if not sirve(x) then
			table.remove(lista, i)
		elseif soloAltas and not x.d.alta then
			i = i + 1
		else
			return x.d
		end
	end
	return nil
end

function Ln.Olvidar() lista = {} end
